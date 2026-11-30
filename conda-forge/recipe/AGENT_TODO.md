# conda-forge implementation checklist (issue #143)

This document is a handover plan for preparing `pylibCZIrw` for conda-forge. The draft recipe in this directory is not yet a validated conda package recipe. Complete the phases in order and update this checklist with findings, test logs, and decisions.

## Goal and expected release flow

For each new `pylibCZIrw` release published to PyPI, conda-forge should be able to build a corresponding package from the release source. Once the feedstock exists, conda-forge's version-update bot should propose recipe updates; maintainers review/merge those updates, after which the package is built and published. This is not an automatic direct upload to Anaconda at PyPI publish time.

## Phase 0 — Confirm the inputs

- [ ] Confirm the canonical upstream repo is `ZEISS/pylibczirw` and the package name is `pylibCZIrw` (conda package name normalized to `pylibczirw`).
- [ ] Confirm release `7.0.0` exists on PyPI and upstream GitHub, and record its PyPI source-distribution URL and SHA-256. Do not rely on an unverified tag or guessed checksum.
- [ ] Download the PyPI sdist and inspect its contents. Confirm it includes `CMakeLists.txt`, `_pylibCZIrw/`, `libs/libCZIrw/`, `libs/pybind11/`, `pylibCZIrw/`, setup metadata, and the license files. The repository uses Git submodules; PyPI packaging must provide their source content for an offline conda build.
- [ ] If the sdist is missing any required source, fix upstream packaging (`MANIFEST.in`/release process), publish or prepare a test sdist, and verify it before proceeding.
- [ ] Record the exact Python support policy from `setup.py` (`>=3.11,<3.15` at time of writing) and choose platforms only after native build feasibility is established.

Useful inspection commands after installing `twine` (or use PyPI's JSON API to locate the sdist and digest):

```bash
python -m pip download --no-deps --no-binary=:all: pylibCZIrw==7.0.0
python -m tarfile -l pylibCZIrw-7.0.0.tar.gz
sha256sum pylibCZIrw-7.0.0.tar.gz  # Linux
shasum -a 256 pylibCZIrw-7.0.0.tar.gz  # macOS
```

Compare the calculated digest against the digest published by PyPI; use the PyPI-published SHA-256 in the recipe.

## Phase 1 — Make upstream build conda-forge compatible

The existing `setup.py` CMake build selects platform-specific Homebrew/vcpkg paths and can attempt to build/download native dependencies. A conda-forge build must instead use only source already in the sdist and libraries/toolchains declared as recipe dependencies; it must not access the network or invoke Homebrew/vcpkg.

- [ ] Add a clear conda build path to the extension build (or refactor the build to be package-manager agnostic). It must honor conda build variables such as `CMAKE_ARGS`, `CMAKE_PREFIX_PATH`, `CC`, `CXX`, `AR`, `RANLIB`, `CFLAGS`, and `CXXFLAGS`, and must not overwrite compiler/toolchain settings set by conda-build.
- [ ] Configure libCZI to consume conda-provided Eigen, curl, OpenSSL, and zlib where applicable. Audit the actual CMake options in the pinned libCZI submodule revision rather than assuming options or target names.
- [ ] Keep bundled source dependencies (libCZI/pybind11) from the sdist offline, or switch to conda-forge dependencies only where CMake integration and ABI compatibility are verified. Do not clone or download dependencies during the build.
- [ ] Ensure CMake installs/places `_pylibCZIrw` into the Python package's expected import location and uses the active build interpreter. The extension is currently produced by CMake as `_pylibCZIrw`; verify imports from `pylibCZIrw.czi` and its native binding.
- [ ] Check shared-library linkage and runtime search paths on each platform. Avoid bundling or linking system libraries contrary to conda-forge policy. Use conda-forge's compiler activation and packaging conventions.
- [ ] Remove or conditionalize platform-specific assumptions (Homebrew, vcpkg, POSIX-only PATH construction, direct dependency builds) in the conda build path without regressing existing PyPI wheel builds.
- [ ] Add a reliable test/build switch so package tests are not built unnecessarily in the conda package, if required by the CMake project. Ensure tests can still be run separately in CI.
- [ ] Update documentation and add tests for the conda-specific build path. Preserve the existing wheel build matrix.

**Phase 1 acceptance:** a clean conda-build environment can build from the unpacked PyPI sdist with network access disabled; logs show conda compilers/dependencies were used; no vcpkg, Homebrew, or dependency downloads are invoked; the installed extension imports.

## Phase 2 — Adapt the feedstock recipe for PyPI releases

The source recipe should follow the PyPI source distribution, not the upstream Git repository tag, so it matches the package artifact being released and has a stable checksum. Use the current conda-forge staged-recipes conventions and inspect nearby accepted Python/C++ recipes before finalizing syntax.

- [ ] In `meta.yaml`, use a version variable and PyPI sdist URL pattern, for example `https://pypi.io/packages/source/{{ name[0] }}/{{ name }}/{{ name }}-{{ version }}.tar.gz` (confirm the exact URL for this package/name on PyPI).
- [ ] Add the verified PyPI SHA-256 for the current version. When the version changes, update the digest with the new PyPI sdist digest; never use a placeholder digest.
- [ ] Declare build, host, and run dependencies in the correct sections. Build dependencies should include conda compilers, CMake, and build tools; host dependencies should include Python, pip/setuptools and native libraries needed at compile/link time; run dependencies should include actual runtime Python packages and shared libraries.
- [ ] Reconcile dependencies against `setup.py`. `cmake` is required to build from source but likely should not be a runtime dependency when installing a pre-built conda binary; validate whether any runtime shared libraries are needed. Do not list pybind11/Eigen/curl/OpenSSL/zlib as runtime dependencies unless the built package dynamically needs them.
- [ ] Set Python constraints consistent with upstream metadata. Use the staged-recipes' current supported Python matrix and skip selectors only when needed.
- [ ] Declare the correct SPDX-compatible license identifier and license file(s), and ensure LGPL license/copyright notices and bundled third-party license obligations are satisfied for the built artifact.
- [ ] Add tests: import `pylibCZIrw` and native-backed `pylibCZIrw.czi`; add a small API smoke test that creates and reopens a temporary CZI (or use a small checked-in fixture if creation is not deterministic). Keep tests bounded and not dependent on external network/data.
- [ ] Specify supported OS/architecture coverage explicitly if not all conda-forge platforms can be built initially; explain exclusions in the recipe.
- [ ] Add the correct recipe maintainer GitHub handle(s). Do not assume a maintainer account without their agreement.
- [ ] Remove the temporary `conda-forge/recipe/build.sh` if the final staged-recipes convention can express the build directly in `meta.yaml`; keep a script only if necessary and include it in the staged PR.

## Phase 3 — Test before submission

Use a current conda-forge tool environment and build from the actual source recipe. Commands vary with tool versions; use the current conda-forge docs if syntax differs.

```bash
# Create a tooling environment
mamba create -n cf-recipe -c conda-forge -y conda-build boa conda-smithy
mamba activate cf-recipe

# Lint the staged recipe (run this from an appropriate checkout/context)
conda smithy recipe-lint recipes/pylibczirw

# Build locally (boa wraps conda-build)
boa build recipes/pylibczirw
```

- [ ] Run a Linux build first, save full logs, and fix all build/test failures.
- [ ] Build/test on macOS and Windows, either locally or through staged-recipes CI. Do not claim support for a platform until native dependency discovery and package tests pass there.
- [ ] Verify package metadata and dependency linkage (`conda inspect linkages` where supported); ensure there are no undeclared external libraries.
- [ ] Install the resulting local package into a clean environment and run import plus CZI create/read smoke tests.
- [ ] Run the recipe's tests through conda-build, not only an import against the source tree. Confirm the test imports the installed package.
- [ ] Review license contents, package file list, Python compatibility, and channel resolution.
- [ ] Commit the validated recipe to the fork of `conda-forge/staged-recipes` under `recipes/pylibczirw/` and open a PR against `conda-forge/staged-recipes`. Link ZEISS issue #143 and report tested platforms and known limitations.

Example clean-environment check after building (adapt output path to the build tool):

```bash
mamba create -n pylibczirw-check -c ./output -c conda-forge -y pylibczirw
mamba run -n pylibczirw-check python -c "from pylibCZIrw import czi; print(czi)"
```

## Phase 4 — Establish and verify PyPI-to-conda-forge updates

- [ ] During staged-recipes review, confirm the recipe uses the PyPI source URL and SHA-256 and that the feedstock migration/configuration enables conda-forge's version-update bot to discover new PyPI releases. Ask conda-forge reviewers if a `conda-forge.yml` setting or bot configuration is needed; do not assume publishing is a direct GitHub Actions upload from ZEISS.
- [ ] After recipe acceptance, locate the generated `conda-forge/pylibczirw-feedstock` repository and confirm the recipe and bot configuration migrated correctly.
- [ ] Confirm maintainers have feedstock write access or are added through the normal conda-forge maintainer process. Feedstock updates are reviewed/merged according to conda-forge policy.
- [ ] Validate that the bot can identify version `7.0.0` and that the recipe source/checksum matches the PyPI artifact. If the package is already at 7.0.0 during staging, do not expect an update PR for that same version; validate on the next release or ask conda-forge maintainers how to trigger/check the update bot.
- [ ] For the next PyPI release, observe the conda-forge bot's version-update PR. Review the version, source URL, checksum, release notes, and CI matrix; merge only after builds pass.
- [ ] Verify that conda-forge has published the package for the intended platforms and that the installation command works from conda-forge. Add the conda installation instructions and badge/link to the upstream README only after the package is available.
- [ ] Document ownership/response expectations for future bot PRs so a new PyPI release is not mistaken for an immediately available conda package: bot PR + passing CI + merge are still required.

## Final completion criteria

- [ ] A staged-recipes PR is accepted and a feedstock exists.
- [ ] The current PyPI version is built and installable from conda-forge on every platform claimed by the recipe.
- [ ] The feedstock's version-update mechanism is verified or its expected maintainer action is documented.
- [ ] README install instructions point users to the published conda-forge package.
- [ ] ZEISS issue #143 is updated with recipe/feedstock links, build matrix, and any remaining limitations.
