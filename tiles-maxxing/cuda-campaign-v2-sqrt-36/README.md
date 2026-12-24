# CUDA implementation of the tile operator

Each active tile sends a 256-byte report to the host. The host joins
reports across shared faces and asks whether a component meets both radial
collars of an annulus. The directory name refers to the first campaign.
Each build fixes the squared jump limit `K_SQ`. The optional K = 32 census
also counts reachable primes and records a farthest point.

## Checks on a CPU

Run all commands from this directory. With Python 3.10 or later, compute the
seven expected K = 36 reports offline. This needs no CUDA, compiler or FJ64
table.

```sh
python3 -B scripts/check_tile_capture.py --reference-only
```

Expect `CPU_REFERENCE_ONLY` and seven tiles, including the worked example
and its four neighbours. A C++20 compiler suffices to check deterministic
sampling across all 16 intervals.

```sh
set -eu
checks=$(mktemp -d)
c++ -std=c++20 -O2 -Iinclude tests/test_sample_rank.cpp -o "$checks/test_sample_rank"
"$checks/test_sample_rank"
```

The integer boundary test also runs on the CPU, but it compiles the
campaign primality code. [Restore the separate FJ64 table](../../distribution/README.md)
first and use a compiler supporting `__int128`. Expect two tests and `OK`.

```sh
python3 -B ../../distribution/prepare_table.py --check
python3 -B tests/test_integer_bz.py
```

## Compare CPU and GPU reports

The [FJ64 setup](../../distribution/README.md) applies to both builds.
Keep restored headers out of Git and release archives. The
CUDA build includes the [CPU library](../cpp-campaign-v2/README.md) with
GoogleTest disabled. Use CMake 3.22 or later, OpenMP, a C++20 host compiler
with `__int128`, Python 3.11 or later with `mpmath==1.3.0` and an unpacked
nlohmann/json 3.11.3 source tree. Use a compatible NVIDIA GPU, driver and
CUDA toolkit. The [recorded builds](../../paper/evidence/tested-source/README.md)
used CUDA 12.4 and GCC 11.4. Set `arch` to a single architecture number,
such as 89 for an RTX 4090.

Use a clean checkout so the capture identifies the code that actually ran.
A source archive without a verified revision can still run the one-tile
comparison. For that case, replace the three Git lines below with
`revision=archive`, keep the archive digest separately and skip the
revision-bound capture. Never borrow a revision from a historical run.

```sh
set -eu
python3 -B ../../distribution/prepare_table.py --check
test "$(git rev-parse --show-prefix)" = tiles-maxxing/cuda-campaign-v2-sqrt-36/
test -z "$(git status --porcelain)"
revision=$(git rev-parse --verify HEAD)
work=$(mktemp -d)
echo "$work"
arch=89
json=/path/to/json-3.11.3
configure_tiles() {
    cmake -S . -B "$work/k$1" -DK_SQ="$1" -DSOURCE32="$2" \
        -DCMAKE_BUILD_TYPE=Release -DCMAKE_CUDA_ARCHITECTURES="$arch" \
        -DFETCHCONTENT_FULLY_DISCONNECTED=ON \
        -DFETCHCONTENT_SOURCE_DIR_NLOHMANN_JSON="$json" \
        -DUV_EXECUTABLE=OFF -DPython3_EXECUTABLE="$(command -v python3)" \
        -DGAUSSIAN_MOAT_GIT_COMMIT="$revision"
}
configure_tiles 36 OFF
cmake --build "$work/k36" --parallel 2 --target cuda_vs_cpu_diff
"$work/k36/cuda_vs_cpu_diff" --r-inner 80000000 --r-outer 80015782 --tile 0,312499
"$work/k36/cuda_vs_cpu_diff" --r-inner 80000000 --r-outer 80015782 --tile 0,312499 --k5
```

Only one axis tile is processed per command. Look for `K1-K4 parent parity`
and then `K1-K5 full TileOp parity`. Both comparisons put CPU sieve results
in bitmap order. The first compares parent arrays and the second compares
the entire report. The standalone CPU program sorts by coordinates, which
can assign different local labels. Use `cuda_vs_cpu_diff` for byte parity
across devices. On a mismatch, rerun the failing command with `--verbose`
and keep the tile coordinates and first difference.

For the seven-tile comparison, continue in the same shell with the clean
Git checkout. The capture target exists only for K = 36.

```sh
cmake --build "$work/k36" --parallel 2 --target cuda_tile_capture
"$work/k36/cuda_tile_capture" > "$work/tiles.json"
python3 -B scripts/check_tile_capture.py "$work/tiles.json" --commit "$revision"
```

Expect `DIAGNOSTIC_TILE_COMPARISON_PASS`. The independent Python calculation
checks intermediate arrays, all 256 bytes per report and the contact order
across four shared faces. Keep the original capture, compiler, device and
revision records together. The checker accepts a 12- or 40-digit lowercase
hexadecimal commit ID. For a wrong ID, check the checkout and configure a
fresh directory. If CMake cannot find `nvcc`, check the toolkit installation
and `CUDAToolkit_ROOT`. A driver alone is insufficient.

### Reading the CUDA tests

CTest marks the first three tests below as skipped (exit 77) when their
GPU comparisons are unavailable. A failed CPU check still fails the test.
Use `ctest -V` to see which parts of a comparison ran.

| Test | Checks performed by the current build |
|---|---|
| `test_k3k4_parent_parity`, `test_dense_remap_adversarial` | CPU fixtures only. The GPU fixture functions are unavailable. |
| `test_full_tileop_parity` | CPU report padding on 1,024 tiles, byte comparison and CLI diagnostics. Full GPU report comparisons are skipped. |
| `test_face_groups_parity` | GPU empty and overflow fixtures, CPU/GPU face indices, roots and representatives on 100 tiles, and CPU padding. The final face payload comparison on those tiles is skipped. |
| `test_geo_i128_sweep` | CPU/GPU flag agreement near radii 1,000 and 2,000. This smoke test does not exercise large products or independently verify the predicates. |

For a full CPU/GPU report comparison, run the `cuda_vs_cpu_diff --k5`
command above.

## Count from zero at K = 32

Define this helper once in the same shell. Each call creates a fresh
directory with the profile, sample manifest and sampled reports. Start
with the nine-tile control.

```sh
run_tile_scan() {
    k=$1
    inner=$2
    outer=$3
    seed=$4
    out="$work/$5"
    shift 5
    mkdir "$out"
    "$work/k$k/campaign_main_cuda" --k-sq "$k" --r-inner "$inner" --r-outer "$outer" \
        --region full-octant --chunk-size 200000 --no-early-exit --exact-integer-bz \
        --telemetry audit --profile "$out/profile.json" --sample-seed "$seed" \
        --tile-sample-count 512 --sample-manifest "$out/samples.manifest.json" \
        --tile-sample-out "$out/samples.tiles.jsonl" "$@"
}
configure_tiles 32 ON
cmake --build "$work/k32" --parallel 2 --target campaign_main_cuda
run_tile_scan 32 101 768 32 control \
    --source32 --source32-out "$work/control/source32.json" \
    --emit-span-cert-if-spanning "$work/control/span-cert.json"
```

Look for `summary.source_primes` of 23,585 in `control/source32.json`.
The [initial disk](apps/source32_run.h) reaches 634 primes strictly inside
radius 101 and all 59 inner marks. Add the 634 once to obtain 24,219
reachable primes in this disk, excluding zero. The [extra report](../cpp-campaign-v2/include/campaign/source32.h)
counts a point only in its owner tile. A positive `summary.meets_outer`
limits the conclusion to the finite disk. [Check the census and walk](../../verification/source32/README.md)
separately. This diagnostic requires a full octant, inner radius 101 and
outer radius from 478 to 2,823,061.

## Repeat selected scans

**These are full GPU runs.** The two K = 36 scans each exceed 15 million
tiles. The K = 40 scan processes 2,689,814,835 tiles. The K = 32 census
processes 47,772,405. Choose the intended run only after the small checks
above. The commands reuse both shell functions and the corresponding
build directories.

```sh
cmake --build "$work/k36" --parallel 2 --target campaign_main_cuda
run_tile_scan 36 80000000 80015782 4932124965346020578 crossing \
    --emit-span-cert "$work/crossing/span-cert.json"
run_tile_scan 36 80000000 80015790 13186525448709156880 barrier
```

```sh
configure_tiles 40 OFF
cmake --build "$work/k40" --parallel 2 --target campaign_main_cuda
run_tile_scan 40 855000001 855262145 17564399373017656491 large
```

```sh
run_tile_scan 32 101 2823061 4342401204238741835 census \
    --source32 --source32-out "$work/census/source32.json"
```

Inspect each `profile.json`. For a complete scan, `tiles.active`,
`tiles.produced` and `tiles.ingested` must agree. Require
`early_exit_taken=false`, `bz.clean=true`, zero `overflow_counters` and
zero `host_tileop_counters.emitted_overflow_bit_count`. An overflow can
force `SPANNING`. [Verify any crossing path](../../verification/AGENTS.md)
and identify its start. A sample of 512 reports leaves the remaining
tiles unchecked. The current sieve rejects inner radii below 100 because
it could otherwise [discard a sieving prime](../../paper/evidence/lost-crossing/README.md).

## Historical comparisons

These commands produce new observations. They use atomic parent reads in
the union kernel, the integer boundary check and the `tile-rank-v2` sample
order. A seed from the older sampler cannot reproduce its sample with this
program. Use the [preserved records](../../paper/evidence/AGENTS.md) to
check those measurements. The older launch scripts and separate inter-band
handoff experiment are outside these checks.
