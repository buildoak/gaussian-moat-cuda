#!/usr/bin/env bash
# Run with bash. No package installation, cloud API calls, or secret handling.
# Requires Linux CUDA development image: nvcc, compatible g++, CMake >=3.22,
# Python >=3.10 with mpmath==1.3.0, git (CMake FetchContent), GNU /usr/bin/time, and network access
# to fetch the pinned nlohmann/json dependency during configure.
set -euo pipefail
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
repo_dir="$(cd -- "$script_dir/../../.." && pwd)"
export PYTHONDONTWRITEBYTECODE=1
exec "${REENTRY_PYTHON:-python3}" "$repo_dir/verification/postflight/k36_reentry.py" "$@"
