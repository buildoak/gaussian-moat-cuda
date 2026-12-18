# Add up the component while joining the reports

If I tell you I saw the same prime on four tiles, how much bigger did the component just get?

For the idea and results start with [the counting experiment](../../paper/evidence/source32/README.md). For a CPU check of the data, start with [the checker](CHECKER.md). The command below is for doing the experiment again **on a GPU**.

## What changes in the program?

Nothing in the usual 256-byte report. `SOURCE32` enables a second output. I have kept the name of the first experiment. We can now use it at squared jump **32 or 34**. Both use the closed octant, zero offset, side 256 and inner radius 101. The ordinary host compositor still answers the crossing question. The second reducer follows the same ports, carries the count and the maximum, and counts each finalized component touching the inner collar once. Both the build flag and the command-line request are needed.

Two guards matter before you try to make the example smaller. The small disk and its collar have been checked for this particular inner radius. Also the ordinary campaign enforces a minimum width. At $K=32$ it tests $W^2>139{,}392$. So the ordinary minimum is 374. The counting variant accepts outer radii 478 through 2,823,061. Its smallest width is 377.

## Reproduce a control first

The recorded runs at 32 used revision [`b44a789`](https://github.com/buildoak/gaussian-moat-cuda/tree/b44a78984a5035bac3587dbc26d32e0bb7a47005) and the same RTX 4090 as the [ordinary scans](../../paper/evidence/release/README.md). Use a clean checkout so `git rev-parse` identifies the actual sources. All commands below start at the repository root. This recipe uses CMake 3.22+, CUDA 12.4, a C++20 host compiler with 128-bit integers, Python 3.11 and `mpmath==1.3.0` for the separate boundary check. CMake fetches nlohmann/json 3.11.3 unless given a local source directory. Use the exact GPU name and corresponding architecture in [the measurement harness](../postflight/broad_reentry.py#L39-L53). Its CUDA 12.4 profile check recognises the listed Ampere, Ada and Hopper devices.

~~~bash
set -eu
work=$(mktemp -d)
git_id=$(git rev-parse HEAD)
gpu='NVIDIA GeForce RTX 4090'
arch=89

python3.11 -m venv "$work/env"
py="$work/env/bin/python"
"$py" -m pip install mpmath==1.3.0

cmake -S tiles-maxxing/cuda-campaign-v2-sqrt-36 -B "$work/gpu" \
  -DCMAKE_BUILD_TYPE=Release -DK_SQ=32 -DSOURCE32=ON \
  -DCMAKE_CUDA_ARCHITECTURES="$arch" -DGAUSSIAN_MOAT_GIT_COMMIT="$git_id" \
  -DPython3_EXECUTABLE="$py"
cmake --build "$work/gpu" --parallel 4 --target campaign_main_cuda test_source32_reduce
cmake -S verification -B "$work/checks" -DCMAKE_BUILD_TYPE=Release \
  -DPython3_EXECUTABLE="$py"
cmake --build "$work/checks" --parallel 4 --target \
  source32_check tile_sample_check span_cert_check postflight_check
"$work/gpu/cpp_campaign_v2_build/test_source32_reduce"
"$py" -B verification/source32/test_check.py "$work/checks/source32_check" -v

measure_source32_case() {
  "$py" -B verification/source32/measure.py "$1" \
    --driver "$work/gpu/campaign_main_cuda" --checks "$work/checks" \
    --source-sha "$git_id" --gpu "$gpu" --out "$work/results"
}
for case_id in r478 r768 r2048 r8192; do
  measure_source32_case "$case_id"
done
~~~

The four controls are positive. Each should produce a checked crossing, a complete set of reports, a direct search of the small shell, a prefix check and the weighted count. At radius 768 the answer is 24,219, of which 634 lie inside 101. You can also check this number by [counting the entire disk](../whole32/README.md) from the origin.

## The large disk at 32

The following runs are much larger. Each scans 47,772,405 tiles. On the machine above the four runs took about 38 minutes on the engine clock. Use the same shell and the same two binaries.

~~~bash
for case_id in warmup run1 run2 run3; do
  measure_source32_case "$case_id"
done
~~~

Each measurement needs a fresh directory for its case. The driver allows 5,400 seconds per case by default. `--stop-unix` sets an absolute time limit instead. It bounds the child processes. It does not release a rented machine.

The result for each case is in `$work/results/$case_id/measurement.json`. Keep the whole directory. The requested driver arguments, build identity, ordinary report, samples and census are part of the experiment. A passing postflight report on the large disk applies only to the ordinary annular scan. The census has its own status, `DIAGNOSTIC_NON_CLAIM`.

## Now let the impala jump three across and five up

What do I have to change? A rather surprising amount for two more units of squared distance. First there is [one more starting prime](CHECKER.md). Then the norm of a prime can take two more bits than I have left. Try [the two primes on port three](wrap/) before increasing the radius.

Use this release for the next experiment. Keep the Python environment, CPU build and variables in the first block. Use a **separate** CUDA build. The compile-time flag is still `SOURCE32`, the driver option is now `--source34`, and the report is `source34.json`. The Python harness selects both from `--k-sq 34`.

~~~bash
build="$work/gpu34"
cmake -S tiles-maxxing/cuda-campaign-v2-sqrt-36 -B "$build" \
  -DCMAKE_BUILD_TYPE=Release -DK_SQ=34 -DSOURCE32=ON \
  -DCMAKE_CUDA_ARCHITECTURES="$arch" -DGAUSSIAN_MOAT_GIT_COMMIT="$git_id" \
  -DPython3_EXECUTABLE="$py"
cmake --build "$build" --parallel 4 --target \
  campaign_main_cuda test_source32_reduce cuda_vs_cpu_diff
"$build/cpp_campaign_v2_build/test_source32_reduce"
"$py" -B verification/source32/test_disk.py -v
"$py" -B verification/test_coverage.py "$work/checks/tile_sample_check"

measure_source34_case() {
  variant=$1
  item=$2
  shift 2
  "$py" -B verification/source32/measure.py "$item" --k-sq 34 "$@" \
    --driver "$build/campaign_main_cuda" --checks "$work/checks" \
    --source-sha "$git_id" --gpu "$gpu" --out "$work/results34/$variant"
}
for item in r478 r768 r2048 r8192 r11319; do
  measure_source34_case serial "$item"
  measure_source34_case overlap "$item" --overlap
done
~~~

The first time through each disk I wait for the GPU, join the reports and then ask for more. The second time I ask for the next batch while joining the last one. For the controls I give the second program a target of only sixteen tiles per batch to make it do this frequently. Both programs must give me [the same counts](CHECKER.md), the same sampled reports and the same crossing.

There are [four particular tiles](turn/#check-the-numbers) I would also like to see. The instructions there use the same `build`. Compare all the numbers on them, then check the intermediate stages and the ordinary reports.

~~~bash
for site in 14015,93839 14014,93839 1024,65527 1024,65528; do
  "$build/cuda_vs_cpu_diff" --r-inner 101 --r-outer 24289458 --tile "$site" --k5
  "$build/cuda_vs_cpu_diff" --r-inner 101 --r-outer 24289458 --tile "$site" --dump-tile
done
~~~

## The large disk at 34

See [the results](../../paper/evidence/source34/) and [the CPU checks](../../paper/evidence/source34/REPLAY.md) before submitting this job. The December run took just over nine hours on an RTX 4090.

This time it takes **3,535,361,206** tiles to get to the outside, about 74 times as many as at 32. It can take many hours. The harness requires an absolute stopping time in seconds since the Unix epoch. Set `stop_unix` to your deadline for the entire measurement, including the CPU checks. As before, arrange shutdown separately if you are paying for a machine.

~~~bash
measure_source34_case overlap run1 --overlap --stop-unix "${stop_unix:?set a deadline first}"
~~~

The results go to `$work/results34/overlap/run1`. The ordinary crossing test, the total number of primes, and the number the impala can actually get to are three separate questions. Keep the raw files even when they all agree. See [how much the replay can check](../../paper/evidence/source34/REPLAY.md).

## A replay of the recorded data at 32

The [CPU replay](../../paper/evidence/source32/replay.py) is deliberately tied to the December builds, machine description and sampling seeds. It checks the compact published files against one another and against independent CPU results. The optional `--collect` mode makes that compact representation from the eight original directories and requires a fresh destination. It checks agreement with the saved ordinary runs. Use `measure.py` and the standalone checkers above for new builds, timings or devices.
