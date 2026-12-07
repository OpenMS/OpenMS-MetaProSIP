#!/usr/bin/env python3
# Copyright (c) 2002-present, OpenMS Inc. -- EKU Tuebingen, ETH Zurich, and FU Berlin
# SPDX-License-Identifier: BSD-3-Clause
#
# --------------------------------------------------------------------------
# $Maintainer: Timo Sachsenberg $
# $Authors: Timo Sachsenberg $
# --------------------------------------------------------------------------
"""The runtime payload of MetaProSIP: what an installer of OpenMS and its add-ons
(OpenMS/OpenMS-Distribution) takes from this repository instead of building it again.

  payload.py create --build-dir <build> --out-dir <dir> [--name <name>] [--components <c>...]
                    [--tool-commit ...] [--tool-pr-head ...] [--core-commit ...]
                    [--core-fullstring ...] [--core-channel ...] [--core-folder ...] [--run-url ...]
      Installs the CMake install component MetaProSIP of <build> (and the further --components,
      e.g. doc_metaprosip, as far as they were built) stripped into a fresh directory, sets the
      RUNPATH of the executables to the libraries of the prefix it is installed into
      ($ORIGIN/../lib/), and writes
        <dir>/<name>-payload.tar.gz   the files, relative to the installation prefix
        <dir>/<name>-payload.json     what they are and what they were built against
      <name> is MetaProSIP by default; the release workflow names the payloads it uploads to
      the archive server after the core and platform (OpenMS-MetaProSIP-<core>-Linux-<arch>).
      --core-channel/--core-folder: the folder of the archive server the core was taken from
      (e.g. nightly 2026.12.07), recorded for whoever looks for that core.
      The core the payload was built against is identified by the GNU build IDs of the core
      libraries the executables link (libOpenMS.so, libOpenMS_CLI.so, ...): a build ID names
      one link of a library and survives stripping, so the SDK and the installer of one build
      of OpenMS have the same IDs, and any other build has different ones.

  payload.py check-core --payload-json <json> --core-prefix <prefix>
      Exits non-zero unless the core libraries in <prefix>/lib are the ones the payload was
      built against (same GNU build IDs).

Linux (ELF) only; uses readelf (binutils).
"""

import argparse
import hashlib
import json
import os
import platform
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile

COMPONENT = "MetaProSIP"
PAYLOAD_FORMAT = 1
RUNPATH = "$ORIGIN/../lib/"


def run(cmd, **kwargs):
    return subprocess.run(cmd, check=True, text=True, capture_output=True, **kwargs).stdout


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()


def is_elf(path):
    with open(path, "rb") as f:
        return f.read(4) == b"\x7fELF"


def build_id(path):
    """The GNU build ID of an ELF file, or None."""
    m = re.search(r"Build ID:\s*([0-9a-f]+)", run(["readelf", "-n", path]))
    return m.group(1) if m else None


def dynamic_entries(path, tag):
    """Values of a dynamic-section tag (NEEDED, RUNPATH, RPATH) of an ELF file."""
    out = run(["readelf", "-d", path])
    return re.findall(r"\(" + tag + r"\)\s+[^\[]*\[([^\]]*)\]", out)


def core_prefix_of(build_dir):
    """The OpenMS installation the build used: OpenMS_DIR is <prefix>/lib/cmake/OpenMS."""
    with open(os.path.join(build_dir, "CMakeCache.txt")) as f:
        for line in f:
            if line.startswith("OpenMS_DIR:"):
                openms_dir = line.split("=", 1)[1].strip()
                return os.path.normpath(os.path.join(openms_dir, "..", "..", ".."))
    sys.exit(f"ERROR: no OpenMS_DIR in {build_dir}/CMakeCache.txt")


def core_build_ids(executables, core_lib_dir):
    """The build IDs of the core libraries the executables link (NEEDED entries found in
    the core's lib directory)."""
    ids = {}
    for exe in executables:
        for needed in dynamic_entries(exe, "NEEDED"):
            lib = os.path.join(core_lib_dir, needed)
            if os.path.exists(lib):
                bid = build_id(os.path.realpath(lib))
                if not bid:
                    sys.exit(f"ERROR: the core library {lib} has no GNU build ID")
                ids["lib/" + needed] = bid
    if not ids:
        sys.exit(f"ERROR: the executables link no library of the core in {core_lib_dir}")
    return ids


def create(args):
    build_dir = os.path.abspath(args.build_dir)
    out_dir = os.path.abspath(args.out_dir)
    os.makedirs(out_dir, exist_ok=True)
    core_prefix = core_prefix_of(build_dir)

    if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._+-]*", args.name):
        sys.exit(f"ERROR: --name {args.name!r} is not a plain file name")
    components = [COMPONENT] + [c for c in args.components if c != COMPONENT]

    stage = tempfile.mkdtemp(prefix="metaprosip-payload-")
    try:
        for component in components:
            run(["cmake", "--install", build_dir, "--component", component, "--prefix", stage, "--strip"])

        files = sorted(
            os.path.relpath(os.path.join(root, name), stage)
            for root, _, names in os.walk(stage)
            for name in names
        )
        if not any(f.startswith("bin/") for f in files) or not any(
            f.startswith("share/OpenMS/TOOLS/") and f.endswith(".tsv") for f in files
        ):
            sys.exit(f"ERROR: the install component {COMPONENT} has no executable or no tool registry: {files}")

        # The executables find the core's libraries next to their own bin/ in the prefix
        # they are installed into; nothing of the build machine is left in the RUNPATH.
        executables = [os.path.join(stage, f) for f in files if is_elf(os.path.join(stage, f))]
        for exe in executables:
            script = os.path.join(stage, ".rpath.cmake")
            with open(script, "w") as s:
                s.write(f'file(RPATH_SET FILE "{exe}" NEW_RPATH "{RUNPATH}")\n')
            run(["cmake", "-P", script])
            os.remove(script)
            paths = dynamic_entries(exe, "RUNPATH") + dynamic_entries(exe, "RPATH")
            if paths != [RUNPATH]:
                sys.exit(f"ERROR: {exe}: RUNPATH/RPATH is {paths}, expected [{RUNPATH}]")

        inventory = []
        for f in files:
            p = os.path.join(stage, f)
            entry = {"path": f, "sha256": sha256(p), "size": os.path.getsize(p)}
            if is_elf(p):
                entry["build_id"] = build_id(p)
            inventory.append(entry)

        tarball = os.path.join(out_dir, f"{args.name}-payload.tar.gz")

        def normalize(info):
            info.uid = info.gid = 0
            info.uname = info.gname = "root"
            info.mtime = 0
            return info

        with tarfile.open(tarball, "w:gz", format=tarfile.PAX_FORMAT) as tar:
            for f in files:
                tar.add(os.path.join(stage, f), arcname=f, filter=normalize, recursive=False)

        tool = {
            "repository": os.environ.get("GITHUB_REPOSITORY", "OpenMS/OpenMS-MetaProSIP"),
            # the commit that was built (on a pull request: the merge commit refs/pull/N/merge)
            "commit": args.tool_commit,
            "ref": os.environ.get("GITHUB_REF", ""),
        }
        if args.tool_pr_head:
            tool["pull_request_head"] = args.tool_pr_head
        core = {
            "commit": args.core_commit,
            "version_fullstring": args.core_fullstring,
        }
        if args.core_channel or args.core_folder:
            core["archive"] = {"channel": args.core_channel, "folder": args.core_folder}
        core["build_ids"] = core_build_ids(executables, os.path.join(core_prefix, "lib"))
        metadata = {
            "format": PAYLOAD_FORMAT,
            "component": COMPONENT,
            "install_components": components,
            "tool": tool,
            "platform": {"os": platform.system(), "arch": platform.machine()},
            "core": core,
            "files": inventory,
            "payload": {"file": os.path.basename(tarball), "sha256": sha256(tarball)},
            "run": args.run_url,
        }
        with open(os.path.join(out_dir, f"{args.name}-payload.json"), "w") as f:
            json.dump(metadata, f, indent=2)
            f.write("\n")
        print(json.dumps(metadata, indent=2))
    finally:
        shutil.rmtree(stage)


def check_core(args):
    with open(args.payload_json) as f:
        metadata = json.load(f)
    mismatches = []
    for rel, expected in metadata["core"]["build_ids"].items():
        lib = os.path.join(args.core_prefix, rel)
        actual = build_id(os.path.realpath(lib)) if os.path.exists(lib) else None
        if actual != expected:
            mismatches.append(f"{rel}: payload built against {expected}, {args.core_prefix} has {actual}")
    if mismatches:
        sys.exit("ERROR: the core is not the build the payload was built against:\n  " + "\n  ".join(mismatches))
    print(f"The core in {args.core_prefix} is the build the payload was built against.")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="command", required=True)
    c = sub.add_parser("create")
    c.add_argument("--build-dir", required=True)
    c.add_argument("--out-dir", required=True)
    c.add_argument("--name", default=COMPONENT, help="the payload files are <name>-payload.tar.gz/.json")
    c.add_argument("--components", nargs="*", default=[],
                   help=f"install components to add to {COMPONENT} (installed as far as they were built)")
    c.add_argument("--tool-commit", default="", help="the commit that was built")
    c.add_argument("--tool-pr-head", default="", help="on a pull request: its head commit (informational)")
    c.add_argument("--core-commit", default="")
    c.add_argument("--core-fullstring", default="")
    c.add_argument("--core-channel", default="", help="the archive channel of the core (nightly, release, rc<N>)")
    c.add_argument("--core-folder", default="", help="the archive folder of the core (a date YYYY.MM.DD or X.Y.Z)")
    c.add_argument("--run-url", default="")
    k = sub.add_parser("check-core")
    k.add_argument("--payload-json", required=True)
    k.add_argument("--core-prefix", required=True)
    args = parser.parse_args()
    create(args) if args.command == "create" else check_core(args)


if __name__ == "__main__":
    main()
