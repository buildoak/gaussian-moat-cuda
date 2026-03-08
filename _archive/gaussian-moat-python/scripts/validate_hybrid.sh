#!/bin/bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PYTHON_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
ROOT_DIR="$(cd "$PYTHON_DIR/../.." && pwd)"
RUST_DIR="$ROOT_DIR/gaussian-moat-solver"
EXPORT="$RUST_DIR/target/release/export_primes"
RUNNER="$PYTHON_DIR/src/hybrid_runner.py"
PYTHON="$PYTHON_DIR/.venv/bin/python"

echo 'Building Rust exporter...'
cd "$RUST_DIR" && cargo build --release --bin export_primes 2>/dev/null

echo '=== Validating Hybrid Pipe against Tsuchimura ==='
echo ''

PASS=0
FAIL=0

validate() {
    local k2=$1 norm_bound=$2 expected_point=$3 expected_dist=$4 expected_size=$5
    echo "--- k^2=$k2 (norm_bound=$norm_bound) ---"
    OUTPUT=$("$EXPORT" --norm-bound "$norm_bound" --k-squared "$k2" 2>/dev/null | \
              "$PYTHON" -u "$RUNNER" --k-squared "$k2" 2>/dev/null)
    echo "$OUTPUT"

    # Check if TRAPPED (but not NOT TRAPPED) appears
    if echo "$OUTPUT" | grep -q ' TRAPPED$'; then
        echo "  -> TRAPPED: OK"
    else
        echo "  -> TRAPPED: FAIL (not trapped)"
        FAIL=$((FAIL+1))
        return
    fi

    # Check farthest point
    if echo "$OUTPUT" | grep -q "farthest=($expected_point)"; then
        echo "  -> farthest point: OK"
    else
        echo "  -> farthest point: FAIL (expected $expected_point)"
        FAIL=$((FAIL+1))
        return
    fi

    # Check component size
    if echo "$OUTPUT" | grep -q "component_size=$expected_size"; then
        echo "  -> component_size: OK"
    else
        echo "  -> component_size: FAIL (expected $expected_size)"
        FAIL=$((FAIL+1))
        return
    fi

    PASS=$((PASS+1))
    echo ''
}

# Tsuchimura published results
validate 1 50000 '2, 1' 2.236 2
validate 2 50000 '11, 4' 11.705 14
validate 4 50000 '42, 17' 45.310 92
validate 8 50000 '84, 41' 93.472 380
validate 10 2000000 '976, 311' 1024.352 31221

echo "=== Results: $PASS passed, $FAIL failed ==="
if [ $FAIL -gt 0 ]; then
    exit 1
fi
