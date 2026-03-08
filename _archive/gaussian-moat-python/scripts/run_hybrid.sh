#!/bin/bash
set -euo pipefail
K2=${1:-20}
NORM_BOUND=${2:-1000000000}
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PYTHON_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
ROOT_DIR="$(cd "$PYTHON_DIR/../.." && pwd)"
RUST_DIR="$ROOT_DIR/gaussian-moat-solver"

echo "Hybrid moat search: k^2=$K2, norm_bound=$NORM_BOUND" >&2

# Build Rust exporter (suppress cargo output)
echo "Building Rust exporter..." >&2
cd "$RUST_DIR" && cargo build --release --bin export_primes 2>/dev/null

# Run the pipe
echo "Starting pipe..." >&2
"$RUST_DIR/target/release/export_primes" --norm-bound "$NORM_BOUND" --k-squared "$K2" | \
  "$PYTHON_DIR/.venv/bin/python" -u "$PYTHON_DIR/src/hybrid_runner.py" --k-squared "$K2"
