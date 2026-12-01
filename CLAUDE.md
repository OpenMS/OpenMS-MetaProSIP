# OpenMS-MetaProSIP Development

The TOPP tool MetaProSIP, an add-on built against an installed OpenMS of the same version and
installed into its prefix. See `AGENTS.md`.

- Build folder: `OpenMS-MetaProSIP-build/`
- Configure: `cmake -S . -B OpenMS-MetaProSIP-build -G Ninja -DCMAKE_PREFIX_PATH="<OpenMS prefix or SDK>"`
- Build: `cmake --build OpenMS-MetaProSIP-build -j$(nproc)`
- Test: `ctest --test-dir OpenMS-MetaProSIP-build --output-on-failure`
- Docs: `cmake --build OpenMS-MetaProSIP-build --target doc` (needs doxygen; output in `doc/html-metaprosip/`)

## Build Gotchas

- **OpenMS must have the same version** as `CMakeLists.txt` (`find_package(OpenMS ... EXACT)`) and must
  not contain MetaProSIP: a core whose tool registry lists MetaProSIP is refused.
- **CMAKE_PREFIX_PATH**: Use `;` separator with `-D` flag, `:` with env var on Unix.
- **FuzzyDiff** comes from OpenMS (`-DOPENMS_TOPP_BIN_DIR=<OpenMS>/bin`). The SDK has none: tests that
  need it are left out with a configure message, not failed.
- **Running MetaProSIP from the build tree** needs `OPENMS_TOOL_REGISTRY_PATH=<build>/share/OpenMS/TOOLS`.
- **Boost headers** are needed (Boost.Math); the OpenMS package does not provide them.

## Guidelines

- When CI tests fail, always investigate the root cause first before patching reference files or test expectations.
- Changes that need a change in OpenMS (API, tool registry, install layout) need a PR in OpenMS/OpenMS first.
- Keep PR descriptions up to date with the current state of the PR.
