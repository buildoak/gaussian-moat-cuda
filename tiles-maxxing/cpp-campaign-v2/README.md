# CPU reference for the tile operator

Can a chain of Gaussian primes cross an annulus in jumps of at most six?
The example below cuts one octant into 102 active tiles. Each tile reports
which contacts connect inside it. The host joins those reports and asks
whether any component meets both radial collars. The starting prime need
not be reachable from zero.

## Run a small annulus offline

Use this directory for all commands. First [restore the FJ64 witness
table](../../distribution/README.md) from the separate upstream file.
Keep the generated headers private. CMake does not check them at configure
time.

Use a POSIX shell, CMake 3.22 or later, a C++20 compiler with `__int128` and OpenMP, and
Python 3.11 or later with `mpmath==1.3.0`. Set `json` and `gtest` to the
absolute paths of two unpacked source trees, each containing its own
`CMakeLists.txt`. The settings below disable downloads and use the active
Python environment for the boundary check.

```sh
set -eu
python3 -B ../../distribution/prepare_table.py --check
python3 -B scripts/bz_check.py --k-sq 36 --r-inner 10000 --r-outer 10500
json=/path/to/json-3.11.3
gtest=/path/to/googletest-1.15.2
work=$(mktemp -d)
echo "$work"
configure_cpu() {
    cmake -S . -B "$work/cpu$1" -DK_SQ="$1" -DSOURCE32="$2" \
        -DCMAKE_BUILD_TYPE=Release -DFETCHCONTENT_FULLY_DISCONNECTED=ON \
        -DFETCHCONTENT_SOURCE_DIR_NLOHMANN_JSON="$json" \
        -DFETCHCONTENT_SOURCE_DIR_GOOGLETEST="$gtest" \
        -DUV_EXECUTABLE=OFF -DPython3_EXECUTABLE="$(command -v python3)"
}
configure_cpu 36 OFF
cmake --build "$work/cpu36" --parallel 2 --target campaign_main compare_snapshots
OMP_NUM_THREADS=2 "$work/cpu36/campaign_main" --k-sq 36 \
    --r-inner 10000 --r-outer 10500 --region full-octant \
    --snapshot-out "$work/cpu.snapshot.bin"
```

Expect a boundary `PASS`, `n_tiles=102` and `VERDICT: SPANNING`.
Keep `cpu.manifest.json` beside `cpu.snapshot.bin`. The binary has a
120-byte header and 102 reports of 256 bytes each. The CPU program holds
all active reports in memory, so keep this example small.

A capacity overflow can also produce `SPANNING`. Check the
[flag byte](include/campaign/tileop.h) in every report before interpreting
the result. Continue in the same shell.

```sh
python3 -B - "$work/cpu.snapshot.bin" <<'PY'
from pathlib import Path
import sys
data = Path(sys.argv[1]).read_bytes()
if data[:4] != b"CMV2" or len(data) != 120 + 102 * 256:
    raise SystemExit("Unexpected snapshot format or length")
if any(flags & 1 for flags in data[120 + 228::256]):
    raise SystemExit("Tile overflow")
print("102 reports without overflow")
PY
```

Check the same annulus independently in the same shell. The
[global checker](../../verification/src/exact_global_uf.cpp) enumerates
the primes and joins them directly, without reading the tile reports.

```sh
cmake -S ../../verification -B "$work/verify" -DCMAKE_BUILD_TYPE=Release \
    -DFETCHCONTENT_FULLY_DISCONNECTED=ON \
    -DFETCHCONTENT_SOURCE_DIR_NLOHMANN_JSON="$json"
cmake --build "$work/verify" --parallel 2 --target exact_global_uf
"$work/verify/exact_global_uf" --k-sq 36 --r-inner 10000 --r-outer 10500 --expect SPANNING
```

Expect exit status zero and `"verdict":"SPANNING"` in the JSON. This
confirms a crossing between the two collars. Reachability from zero
remains a separate question. To test the GPU implementation,
[compare CPU and CUDA reports](../cuda-campaign-v2-sqrt-36/README.md#compare-cpu-and-gpu-reports).

## Run the CPU tests

Repeat the example with one thread. Expect `102 tiles identical` and
`0 tiles differ` before running the suite.

```sh
OMP_NUM_THREADS=1 "$work/cpu36/campaign_main" --k-sq 36 \
    --r-inner 10000 --r-outer 10500 --region full-octant \
    --snapshot-out "$work/serial.snapshot.bin"
"$work/cpu36/compare_snapshots" "$work/cpu.snapshot.bin" "$work/serial.snapshot.bin"
cmake --build "$work/cpu36" --parallel 2
TMPDIR="$work" ctest --test-dir "$work/cpu36" --output-on-failure
```

The tests include port mismatches, conservative overflow handling and
deterministic snapshots. Expect `Golden5Tile.HistoricalGridOffset` to
skip. The historical [K = 36](goldens/5tile-spec.json) and
[K = 40](goldens/5tile-k40-spec.json) fixtures use offset `(1, 1)`.
The [current grid](include/campaign/constants.h) uses `(0, 0)`, so
the same tile indices cover different points.

If OpenMP detection fails, choose an OpenMP-enabled
compiler via `CXX` before configuring a fresh directory. For a missing
`mpmath` module, check the interpreter selected by `command -v python3`.
With downloads enabled, CMake can fetch the pinned dependencies and use
`uv` for the boundary script. Omit the three `FETCHCONTENT` options and
the two Python environment options in that case.

The executable requires `--k-sq` to match the build. For a new annulus,
repeat `bz_check.py` with both actual radii. The build itself checks only
the radii in [bz_config.json](scripts/bz_config.json). Stop if either
boundary contains a Gaussian-prime norm in the reported interval.

## Read a tile report

The [sieve](src/sieve.cpp) and [tile processor](src/process_tile.cpp)
use the following rules to [encode the result](src/tileop.cpp).

* `EMPTY_BIT` means the halo clipped to the octant and annulus contains
  no Gaussian primes. It can still contain lattice points.
* A group is visible if any member lies in a face strip or carries an
  inner or outer mark. Only visible groups receive labels, in order of
  their first prime in lexicographic `(a, b)` order. A 129th visible group
  or a 193rd port across all faces triggers overflow.
* A face strip includes signed perpendicular offsets from `-C` through
  `C`. Each port takes its smallest `(h, p⊥)` pair, ordered first along
  the face and then perpendicular to it. The CPU comparator uses the
  group label only if both coordinates tie. Distinct ports on one face
  cannot share a representative prime, so the label never decides their
  order. The [permutation test](tests/test_tileop.cpp) shuffles distinct
  input points and checks that all 256 bytes stay identical.

## Test the K = 32 count and maximum

Reuse the shell function above with a separate build directory.

```sh
configure_cpu 32 ON
cmake --build "$work/cpu32" --parallel 2 --target test_source32_reduce
"$work/cpu32/test_source32_reduce"
```

The [test](tests/test_source32_reduce.cpp) compares the [column reducer](src/source32_reduce.cpp)
with direct flood fill on two complete disks. At radius 768 it counts
23,586 primes in the shell and reaches 23,585. At radius 1,025 the counts
are 40,484 and 40,483. In each disk the missing prime is 563i. Expect
`PASS source32` after the synthetic joins, retirements and invalid inputs.
The [full census](../../paper/evidence/source32/README.md) uses an extra GPU report for each tile.
