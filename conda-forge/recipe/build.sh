#!/usr/bin/env bash
set -euxo pipefail

export CONDA_BUILD=1
${PYTHON} -m pip install . --no-deps --no-build-isolation -vv
