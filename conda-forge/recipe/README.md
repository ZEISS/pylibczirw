# Conda-forge recipe draft

This directory is a staging draft for
[ZEISS/pylibczirw#143](https://github.com/ZEISS/pylibczirw/issues/143).

It is **not yet submission-ready**. Before adding it to
`conda-forge/staged-recipes`, complete the following upstream work:

1. Confirm that tag `v7.0.0` and its source archive contain the required
   `libs/libCZIrw` and `libs/pybind11` submodule contents.
2. Replace or supplement Git-source handling with a release archive and SHA-256
   if that is more suitable for the conda-forge review process.
3. Make the CMake/setuptools build use conda-forge's compiler and packages
   instead of Homebrew/vcpkg or locally downloaded dependencies. The current
   `setup.py` has platform-specific dependency paths that may not work in
   conda-forge build environments.
4. Run recipe lint and a package build on Linux, macOS, and Windows as
   appropriate.

## Local test

Install a conda-forge build environment and run:

```bash
conda create -n pylibczirw-build -c conda-forge -y \
  conda-build conda-smithy boa
conda activate pylibczirw-build
conda mambabuild conda-forge/recipe --output-folder ./conda-output
conda recipe-lint conda-forge/recipe
```

Create a clean environment and install the local package:

```bash
conda create -n pylibczirw-test -c ./conda-output -c conda-forge -y \
  pylibczirw
conda run -n pylibczirw-test python -c \
  "from pylibCZIrw import czi; print(czi)"
```

The final submission should be placed in your fork of
`conda-forge/staged-recipes`, under `recipes/pylibczirw/`, and opened as a pull
request there. A feedstock will be created by conda-forge after acceptance.
