# OpenMS-MetaProSIP Agent Notes

This file provides context and instructions for coding agents working on OpenMS-MetaProSIP.
It follows the [AGENTS.md](https://agents.md) standard.

## What this repository is

- The TOPP tool **MetaProSIP** (`src/topp/MetaProSIP.cpp`, namespace `OpenMS`), moved out of
  [OpenMS/OpenMS](https://github.com/OpenMS/OpenMS) with its history, its TOPP tests and test
  data (`src/tests/topp`). It registers itself in `share/OpenMS/TOOLS/MetaProSIP.tsv`.
- It is built against an **installed OpenMS of the same version** (`find_package(OpenMS <version>
  EXACT CONFIG COMPONENTS CLI)` in `cmake/find_openms.cmake`): the OpenMS SDK or an OpenMS built
  from source and installed. That OpenMS must not contain MetaProSIP itself.
- It is installed **into the OpenMS prefix** (same `bin/`, `share/OpenMS`): libOpenMS resolves the
  shared data and the tool registry relative to the executable.
- The conventions (layout, CMake, CI, packaging) follow
  [OpenMS-TOPP-GUI](https://github.com/OpenMS/OpenMS-TOPP-GUI), the first add-on of this kind.
- MetaProSIP writes and runs its R scripts (quality report plots) itself; they are kept inline in
  the C++ on purpose: separate script files under `share/` would have to be found next to the
  core's `share/OpenMS`, which libOpenMS picks from the core's compiled-in paths.

## Critical Constraints

**NEVER do these things:**
- Change the OpenMS core from here: a change of OpenMS API, tool registry or install layout needs a
  PR in OpenMS/OpenMS first (and a release of this add-on can only use what the OpenMS release of
  the same version has).
- Install or package anything the OpenMS core ships (its libraries, TOPP tools, share data).
- Commit secrets, credentials, or `.env` files
- Skip tests when making code changes

**Before opening a pull request, always build the changes locally and run the relevant tests.**

## Quick Commands

```bash
# Configure against an installed OpenMS (or the SDK)
cmake -S . -B ../OpenMS-MetaProSIP-build -G Ninja -DCMAKE_BUILD_TYPE=Debug \
      -DCMAKE_PREFIX_PATH="<OpenMS prefix>" \
      -DOPENMS_TOPP_BIN_DIR="<OpenMS installation with TOPP tools>/bin"   # for FuzzyDiff

# Build everything (includes tests)
cmake --build ../OpenMS-MetaProSIP-build -j$(nproc)

# Run tests with verbose output
ctest --test-dir ../OpenMS-MetaProSIP-build -R MetaProSIP -V

# Documentation (doxygen): ../OpenMS-MetaProSIP-build/doc/html-metaprosip/index.html
cmake --build ../OpenMS-MetaProSIP-build --target doc
```

## Repository Layout

```
OpenMS-MetaProSIP/
├── src/
│   ├── topp/                  # MetaProSIP.cpp, executables.cmake (tool declarations)
│   └── tests/topp/            # TOPP tests and their data, FuzzyDiff.ini, registry/INI checks
├── doc/                       # doxygen setup, main page, ToolDocumenter (generated .cli/.html)
├── cmake/                     # find_openms (compiler settings and TOPP tool macros come from the
│                              # OpenMS package, see below), install and package macros; Windows/
│                              # (NSIS script of the installer), MacOSX/ (signing, notarization),
│                              # Modules/ (the Distribution file of the macOS installer)
├── tools/ci/                  # dependency scripts for CI and users; payload.py (runtime payload for
│                              # OpenMS-Distribution), test_installed.sh (test of an installed MetaProSIP),
│                              # nightly_report.sh (the issues of failed nightly runs)
└── .github/                   # CI: openms-core action (provides the OpenMS core), build, workflows
```

## Gotchas

- **The tool registry**: TOPPBase refuses tools ToolHandler does not list. Running MetaProSIP from
  the build tree needs `OPENMS_TOOL_REGISTRY_PATH=<build>/share/OpenMS/TOOLS`; the tests set it.
- **FuzzyDiff** comes from the core (`OPENMS_TOPP_BIN_DIR`). The SDK has none: the output
  comparisons are left out with a configure message, not failed.
- **TOPP tool macros** (`openms_topp_tool()`, `openms_write_tool_registry()`,
  `openms_install_tool_registry()`) come from the OpenMS CMake package (`OpenMSToolMacros.cmake`,
  included by `find_package(OpenMS COMPONENTS CLI)`); there is no copy here.
- **Compiler minimums and flags** (`openms_add_executable_compiler_flags()`, `add_asan_to_target()`)
  are those of OpenMS: `cmake/find_openms.cmake` includes the build settings of the OpenMS package
  (`OPENMS_BUILD_SETTINGS_FILE`, `OpenMSBuildSettings.cmake`); there is no copy here.
- **CI core**: the published nightly SDK and installer of OpenMS (`.github/actions/openms-core`,
  default mode `sdk`). The nightly workflow (on the dispatch of each OpenMS nightly, and daily
  on its schedule as a backstop, which GitHub disables after 60 days without activity in the
  repository) and a dispatch with `core_ref` build OpenMS `develop` (or that ref) from source
  instead (`OPENMS_CORE_DEFAULT_REF` in `.github/workflows/test.yml`).
- **Nightly failures**: a failed scheduled run of `.github/workflows/nightly.yml`, or one
  dispatched by OpenMS, opens an issue (one per kind: the source build against OpenMS develop,
  the publishing on the OpenMS nightly) assigned to the logins in the repository variable
  `NIGHTLY_FAILURE_ASSIGNEES` (default `timosachsenberg`); further failures comment on it, the
  next successful run closes it (`tools/ci/nightly_report.sh`). A job that runs out of time
  counts as failed. Each kind is reported by its own job right after that kind's job, so a slow
  publishing does not hold back the report of the source build. The issue is found by a hidden
  marker in its body, so it may be renamed.
  A `workflow_dispatch`, a dispatch with `client_payload.ref` and runs in forks report nothing;
  a dispatch without it, also one sent by hand, reports like the one from OpenMS.
- **Publishing**: `.github/workflows/release.yml` builds against the SDK of one archive folder
  (`nightly/<date>` on the `openms-core-nightly` dispatch from the OpenMS release workflow,
  `release/X.Y.Z` for a tag `vX.Y.Z`) and uploads the Linux payloads (with documentation) and
  the Windows/macOS installers to `/OpenMSInstaller/<channel>/<folder>/` and the documentation
  to `/Documentation/<channel>/<folder>/html-metaprosip` (needs the `ARCHIVE_RRSYNC_*` secrets;
  the macOS installer is signed and notarized with the `APPLE_*` secrets, otherwise signed ad
  hoc). It never touches the `latest` links of the archive. A pull request that changes the
  packaging (`cmake/package_*.cmake`, `cmake/Windows`, `cmake/MacOSX`, ...) runs it against
  `nightly/latest` as a dry run, without uploads.
- **Installers** (`PACKAGE_TYPE` `nsis`, `pkg`) are add-ons to the OpenMS installer of the same
  version and install into its folder, like those of OpenMS-TOPP-GUI. The Windows uninstaller
  must stay `uninstall-<name>.exe`: the OpenMS uninstaller runs every `uninstall-*.exe` of its
  folder before it removes the core. Each published installer has a record `<installer>.json`
  (format 1, also written by OpenMS-TOPP-GUI) with the sha256 of the OpenMS installer whose SDK
  it was built against (the openms-core action compares the build identity of the core library
  in the SDK and the installation, `core_build_id.py`, because a folder can hold two builds of
  the same day with one version string); the smoke test installs exactly that one, and the
  bundles of OpenMS-Distribution check it.

## Guidelines

- When CI tests fail, always investigate the root cause first before patching reference files or
  test expectations. Never bulk-replace expected values or regenerate test outputs as a first approach.
- Prefer existing APIs of OpenMS over new helpers.
- Keep PR descriptions up to date with the current state of the PR.
