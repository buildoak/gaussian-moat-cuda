# What went wrong in the GPU checks?

The very first tile failed. At entry 1 the CPU gave me parent 0, the GPU gave me parent 1.

Which prime was I calling number 1?

On the annulus starting at 80,000,000 the first tile has indices (0, 312499). The CPU sieve lists primes by the first coordinate, then the second. The GPU reads the bitmap a row at a time, so the second coordinate comes first. Here are the first two entries, counting from zero.

| Index | CPU sieve | Bitmap |
|---:|---|---|
| 0 | (4, 80000001) | (19, 80000000) |
| 1 | (5, 80000004) | (59, 80000000) |

The CPU pair is a single jump apart, with squared distance 10. The two primes on the right belong to different components in the clipped halo. You have to traverse the graph to check the second statement. Simply measuring their distance would miss the possibility of a detour. Both arrays were giving the correct answer to the question I had asked of them.

The [union-find repair](https://github.com/buildoak/gaussian-moat-cuda/commit/3d9342a1d1ff0d8d64934b081045c02e56fe2e1d) changed concurrent parent accesses and the reduction of collar marks. I then ran two additional experiments. Both found problems in the **diagnostic code**.

* The CPU sieve could return the same primes in a different order from the bitmap on the GPU. Comparing root indices in those two orders failed on the very first tile of both test annuli. The [revised comparison](../../../tiles-maxxing/cuda-campaign-v2-sqrt-36/apps/cuda_vs_cpu_diff.cpp) puts the CPU primes in packed position order and compares the coordinates at every index before checking roots. It also builds the CPU report from its own primes and marks.
* The debug code downloaded fixed-size arrays even when only a prefix had been written. Compute Sanitizer reported 8,055 errors in the initialization check. The [debug driver](../../../tiles-maxxing/cuda-campaign-v2-sqrt-36/src/host_driver.cpp) now fills unused prime-position and parent slots with out-of-range values. It also bounds the separate overflow dump.

Here is the comparison on the RTX 4090. The first column of observations comes from [3d9342a](https://github.com/buildoak/gaussian-moat-cuda/commit/3d9342a1d1ff0d8d64934b081045c02e56fe2e1d). The second comes from [9380e08](https://github.com/buildoak/gaussian-moat-cuda/commit/9380e08b4d708d683f4cd5c57147b9548f88840f). The [sampler change between them](https://github.com/buildoak/gaussian-moat-cuda/commit/e21df5c4f91c3684a87e17357e558bde9bbb7da6) affects production audits. The diagnostics below use a separate selection rule.

| Check | Before fixing diagnostics | After fixing diagnostics |
|---|---|---|
| Parent indices | First tile failed in both annuli | 512 matched in each |
| Compact primes and collar flags | 512 matched in each | 512 matched in each |
| Full 256-byte reports | 512 matched in each using GPU prime input | 512 matched in each using CPU prime input |
| Initialization check on the seven worked tiles | 8,055 errors | 0 errors |
| Memory access and synchronization checks | 0 reported errors | 0 reported errors |
| Shared-memory race check | 0 reported hazards | 0 reported hazards |

For the first three rows, divide the ordered list of active tiles into 511 equal intervals and round the 512 endpoints to the nearest tile index. Run all three checks on these same 512 addresses. The two annuli are 80,000,000 to 80,015,782 and 72,739,560 to 72,772,328. These debug comparisons use the campaign's CPU library. The [independent check](../../../verification/src/tile_sample_check.cpp) instead regenerates the published production samples.

For the last three rows, all four tools ran on `cuda_tile_capture`. Each produced the same JSON bytes as its corresponding uninstrumented run, including the earlier run that raised the initialization errors. The [seven-tile checker](../../../tiles-maxxing/cuda-campaign-v2-sqrt-36/scripts/check_tile_capture.py) independently regenerates the expected observations. Racecheck covers shared memory here. It cannot establish race freedom for global parent accesses. This instrumentation covers seven fixtures.

Where did 8,055 come from? The worked tile has 8,192 slots and 2,506 primes. That leaves 5,686 unwritten positions at four bytes apiece and the same number of unwritten parent indices at two bytes apiece. Count the 32-byte sectors touched by either tail, rounding each up separately. This one tile gives 711 + 356. Across all seven tiles I get 5,368 + 2,687 = 8,055. The count agrees with the tool's summary. Only the first 100 detailed errors were printed.

## The larger run

I repeated the three 512-tile comparisons at K = 40 with radii 855,000,001 and 855,262,145. [All three passed](hardware/k40-cuda_vs_cpu_diff.json). This is one set of 512 evenly spaced jobs examined in three ways. The [separate production sample](README.md#twice-around-the-big-ring) selects its own addresses, including tiles on the collars and high-pressure tiles. The debug program asks the campaign's CPU code for the answers. The production sample goes through a different implementation.

## Check the saved observations on a CPU

```sh
python3 -B paper/evidence/release/hardware.py
```

The [receipts](hardware/) retain binary identities, exit codes, summaries and original log hashes. The script matches the binary and capture hashes against the corresponding run records, reconstructs both parent-index discrepancies and counts the unused sectors. It expects the three earlier nonzero exits. Full stack traces and addresses are omitted.

## Repeat on a CUDA machine

These commands start from a clean Git checkout of the revised code. I used a compute capability 8.9 device and CUDA 12.4. Select the matching architecture for your device.

```bash
set -eu
src=tiles-maxxing/cuda-campaign-v2-sqrt-36
build=$(mktemp -d)
revision=$(git rev-parse HEAD)
cmake -S "$src" -B "$build" -DCMAKE_BUILD_TYPE=Release -DK_SQ=36 \
  -DCMAKE_CUDA_ARCHITECTURES=89 -DGAUSSIAN_MOAT_GIT_COMMIT="$revision"
cmake --build "$build" --parallel 2 --target cuda_vs_cpu_diff cuda_tile_capture

for ri in 80000000 72739560; do
    if test "$ri" = 80000000; then ro=80015782; else ro=72772328; fi
    "$build/cuda_vs_cpu_diff" --sample 512 --r-inner "$ri" --r-outer "$ro"
    "$build/cuda_vs_cpu_diff" --sample 512 --r-inner "$ri" --r-outer "$ro" --geo-flags
    "$build/cuda_vs_cpu_diff" --sample 512 --r-inner "$ri" --r-outer "$ro" --k5
done

"$build/cuda_tile_capture" > "$build/plain.json"
python3 -B "$src/scripts/check_tile_capture.py" "$build/plain.json" --commit "$revision"
for tool in memcheck synccheck racecheck initcheck; do
    compute-sanitizer --tool "$tool" --error-exitcode 33 --log-file "$build/$tool.log" \
      "$build/cuda_tile_capture" > "$build/$tool.json"
    cmp "$build/plain.json" "$build/$tool.json"
    tail -n 2 "$build/$tool.log"
done
```

To reproduce the old failures, build the earlier revision in a separate checkout and run the commands individually. The earlier default comparison exits with code 1 and the initialization check with code 33.
