# Counting the component at squared jump limit 32

The ordinary 256-byte report answers the crossing question. In a separate stream, a tile can send the number of primes it owns in each reported group and its farthest such prime. The [weighted scan](../../paper/evidence/source32/) follows those groups through the same joins. [The checker](CHECKER.md) recomputes the small controls, including the 634 primes inside the circle at radius 101.

## Read the saved measurements

From the root of this repository, use a [verification build](../../paper/evidence/README.md) and run

```sh
python3 -B verification/source32/test_check.py build/verify/source32_check
python3 -B paper/evidence/source32/replay.py --build build/verify
python3 -B paper/evidence/source32/timers.py
```

The last two commands compare the weighted counts with the [ordinary runs](../../paper/evidence/release/measurements/runs.csv). The original engine timings are measurements from a particular machine. An ordinary postflight grade applies to the annulus verdict. The additional file records a diagnostic count. [A second implementation](../whole32/) starts in the centre of the disk and uses no tile reports.

## Repeat a control on CUDA

The following commands require an NVIDIA GPU and the [CUDA build tools](../../tiles-maxxing/cuda-campaign-v2-sqrt-36/). Select the architecture for your device. The recorded experiments used an RTX 4090 with CUDA 12.4 and architecture 89. Start from the repository root after building the CPU checks. Use a clean checkout with the [witness table restored](../../distribution/README.md).

```sh
set -eu
test "$(git rev-parse --show-toplevel)" = "$(pwd -P)"
test -z "$(git status --porcelain)"
revision=$(git rev-parse --verify HEAD)
cmake -S tiles-maxxing/cuda-campaign-v2-sqrt-36 -B build/count32 \
  -DCMAKE_BUILD_TYPE=Release -DK_SQ=32 -DSOURCE32=ON \
  -DCMAKE_CUDA_ARCHITECTURES=89 -DGAUSSIAN_MOAT_GIT_COMMIT="$revision"
cmake --build build/count32 --parallel 2 --target campaign_main_cuda
radius=768
seed=32
out=$(mktemp -d)
build/count32/campaign_main_cuda --k-sq 32 --r-inner 101 --r-outer "$radius" \
  --region full-octant --chunk-size 200000 --telemetry audit \
  --profile "$out/profile.json" --no-early-exit --tile-sample-count 512 \
  --sample-seed "$seed" --sample-manifest "$out/samples.manifest.json" \
  --tile-sample-out "$out/samples.tiles.jsonl" --exact-integer-bz \
  --source32 --source32-out "$out/source32.json" \
  --emit-span-cert-if-spanning "$out/span-cert.json"
build/verify/tile_sample_check --manifest "$out/samples.manifest.json" --samples "$out/samples.tiles.jsonl"
build/verify/source32_check --outer "$radius" --census "$out/source32.json" --samples "$out/samples.tiles.jsonl"
build/verify/span_cert_check "$out/span-cert.json"
```

At radius 768 look for `reported_summary.source_primes`. This counts 23,585 reachable primes in the annulus. Add the 634 inside radius 101 once to obtain 24,219 reachable primes in the disk. The other positive controls have outer radii 478, 2,048 and 8,192. Each needs a fresh output directory. Keep the profile alongside the samples and census.

For a full scan use radius 2,823,061 and **omit the request for a path**. The recorded verdict was negative and there is no path file to check. This is a much larger job, with 47,772,405 tiles per run. The warm-up and three later seeds, in order, were `13971103112691592130`, `4342401204238741835`, `9262621938632954292` and `2896008465357965691`. The original comparisons used a separate ordinary build without the counting option. The CPU replay reads the archived metadata and hashes. A newly built executable will have its own identity.
