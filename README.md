# OpenMS-MetaProSIP

MetaProSIP detects labeled peptides in protein-SIP (stable isotope probing) experiments
and infers their stable isotope incorporation (relative isotope abundance, RIA, and
labeling ratio), for elemental flux analysis in (meta)proteomics. It supports ¹³C, ¹⁵N, ²H and ¹⁸O labeling.

MetaProSIP is a TOPP tool of [OpenMS](https://github.com/OpenMS/OpenMS). Up to OpenMS 3.6
it was part of OpenMS itself; it now lives in this repository as an **add-on**, like
[OpenMS-TOPP-GUI](https://github.com/OpenMS/OpenMS-TOPP-GUI):

- it is built against an **installed OpenMS of the same version** (an OpenMS built from
  source and installed, or the OpenMS SDK), and
- it is installed **into the OpenMS prefix** (the same `bin/` and `share/OpenMS`). It
  registers itself in the TOPP tool registry with its own
  `share/OpenMS/TOOLS/MetaProSIP.tsv`, next to the core's `OpenMS.tsv`.

The file history of MetaProSIP was imported from OpenMS (`git log --follow
src/topp/MetaProSIP.cpp` goes back to 2014).

## Building

Requirements: CMake 3.24+, Ninja (or pass another generator to `-G`), a C++23 compiler (the minimum versions of OpenMS), the Boost
headers (MetaProSIP uses Boost.Math; Boost is private to the OpenMS library), and an
OpenMS installation of the version in `CMakeLists.txt` that does **not** contain MetaProSIP
itself (OpenMS after the move).

```bash
cmake -S . -B ../OpenMS-MetaProSIP-build -G Ninja \
      -DCMAKE_PREFIX_PATH="<OpenMS prefix or SDK>" \
      -DOPENMS_TOPP_BIN_DIR="<OpenMS installation with TOPP tools>/bin"
```

```bash
cmake --build ../OpenMS-MetaProSIP-build -j
```

```bash
ctest --test-dir ../OpenMS-MetaProSIP-build --output-on-failure
```

`OPENMS_TOPP_BIN_DIR` points to the TOPP tools of the core; the tests use its `FuzzyDiff`.
It defaults to the `bin/` of the OpenMS installation. The SDK has no TOPP tools: the
tests that compare output files are then left out (with a message), the others still run.

### Installing

```bash
cmake --install ../OpenMS-MetaProSIP-build --prefix <the OpenMS prefix>
```

Install into the prefix of the OpenMS installation it was built against: libOpenMS finds
the shared data and the tool registry relative to the executable.

### Packages

`-DPACKAGE_TYPE=deb` or `rpm` builds a package (`cpack` or the target `dist`) that
installs on top of the `openms` package of exactly the same version. `nsis` (Windows) and
`pkg` (macOS) build installers that install MetaProSIP into the installation of the OpenMS
installer of exactly the same version (adapted from the installers of
[OpenMS-TOPP-GUI](https://github.com/OpenMS/OpenMS-TOPP-GUI)): the Windows installer finds
it in the registry, has its own uninstaller (`uninstall-metaprosip.exe`, which the OpenMS
uninstaller runs first) and its own entry in the list of installed programs; the macOS
installer installs into `/Applications/OpenMS-<version>` and refuses a volume without it.
Combined packages and installers of OpenMS and its add-ons are built by
[OpenMS-Distribution](https://github.com/OpenMS/OpenMS-Distribution).

### Runtime payload

CI on Linux x64 also publishes the artifact `MetaProSIP-payload-Linux-X64`, which
OpenMS-Distribution can install instead of building MetaProSIP again
(`tools/ci/payload.py`): the install component `MetaProSIP` (executable, tool registry,
license), stripped, with the RUNPATH of an installation (`$ORIGIN/../lib/`), and a JSON file
with the commit that was built (on a pull request the merge commit, and the head of the
pull request), the platform, the file inventory with checksums, the payload checksum,
and the core it was built against (version and the GNU build IDs of the core libraries the
executable links). Before it is uploaded, CI installs it into the prefix of that core and
reproduces the reference CSVs with the installed tool (`tools/ci/test_installed.sh`).

The payloads of the nightlies and releases are published on the archive server next to
the OpenMS installers they were built against (`.github/workflows/release.yml`):
`https://archive.openms.de/openms/OpenMSInstaller/<channel>/<folder>/OpenMS-MetaProSIP-<core>-Linux-<x86_64|aarch64>-payload.tar.gz`
and `.json`, where `<channel>/<folder>` is `nightly/<date>` or `release/<X.Y.Z>` and `<core>`
the full version string of that OpenMS. These payloads also contain the documentation
(`share/doc/html-metaprosip`). The Windows and macOS installers are published in the same
folder (`OpenMS-MetaProSIP-<core>-Win64.exe`, `OpenMS-MetaProSIP-<core>-macOS-Silicon.pkg`),
after a smoke test that installs them after the OpenMS installer of that folder, runs the
installed MetaProSIP and, on Windows, uninstalls it again. Next to each installer, its record
(`<installer>.json`) names the OpenMS installer it was built against (file, URL, sha256; the
build checks that the SDK it compiles against and that installer are one build): a folder can
hold a later build of OpenMS of the same day under the same name, and OpenMS-Distribution
combines an installer only with the OpenMS installer of its record. The nightly payloads and
installers are made when OpenMS has uploaded its nightly installers (it sends the
`openms-core-nightly` dispatch); a release is made by pushing the tag `vX.Y.Z` once OpenMS
X.Y.Z is published. A pull request that changes the packaging runs the same workflow against
the latest nightly without uploading anything.

### Documentation

With doxygen installed, the target `doc` builds the documentation of MetaProSIP
(`<build>/doc/html-metaprosip/index.html`), linked to the OpenMS documentation through the
tag file of the core (`OPENMS_DOXYGEN_TAGFILE`).

The documentation of the nightlies and releases is published next to the OpenMS
documentation of the same version, e.g.
[nightly/latest/html-metaprosip](https://www.openms.de/doxygen/nightly/latest/html-metaprosip/index.html),
which `MetaProSIP --help` links.

## Usage

```bash
MetaProSIP -in_mzML <centroided spectra>.mzML -in_fasta <database>.fasta \
           -in_featureXML <features with peptide IDs>.featureXML \
           -out_csv <results>.csv -out_peptide_centric_csv <peptide results>.csv
```

`MetaProSIP --help` lists the common parameters, `MetaProSIP --helphelp` all of them (including the advanced ones such as `qc_output_directory`). The plots of the optional quality report are
made with R (`-r_executable`, packages `gplots`), whose scripts MetaProSIP writes itself.

## Citation

T. Sachsenberg, F.-A. Herbst, M. Taubert, R. Kermer, N. Jehmlich, M. von Bergen, J. Seifert,
O. Kohlbacher: *MetaProSIP: Automated Inference of Stable Isotope Incorporation Rates in
Proteins for Functional Metaproteomics.* J. Proteome Res. 14(2), 619–627 (2015).

## License

BSD 3-Clause, as OpenMS (see [LICENSE](LICENSE)).
