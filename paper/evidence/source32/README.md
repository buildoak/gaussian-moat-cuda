# How far can we get if we start at zero?

I wanted to compare this program with the one in [Tsuchimura's 2004 report](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf#page=10). So I took exactly the same jump limit, $\sqrt{32}$, a circle just beyond the point where his impala stopped, rented a 4090 and got my answer.

No.

Which is a perfectly good answer to the question I had asked the program. Can I get from one side of this annulus to the other? Unfortunately, it is rather difficult to compare “no” with “103,711,268,594”.

So I went back to the program.

## Give each prime an owner

If a prime is on both of our tiles I want both of us to use it. But only one of us should get to count it. Assign $(a,b)$ to the square with indices $(\lfloor a/256\rfloor,\lfloor b/256\rfloor)$. On a separate sheet, for each group in a tile's report, record how many primes it owns and which of them is farthest from zero. When two different groups join, add the counts and keep the farther of the two primes. If there's a second bridge between them, don't add the numbers again.

Can we really start at any point in the inner collar? Put the inner circle at 101. At this particular radius we can prove that we can. There are 634 primes strictly inside the circle and 59 in the collar. Even if the impala is never allowed to get closer to zero, it can reach every one of the 693. See the [finite proof](../../../formal/TileOp/Source32Data.lean#L218).

We scan out to radius 2,823,061. All 59 starting points give the same component. It never touches the outer collar. A walk leaving the disk would have to traverse the shell, even if it kept coming back to the little disk. Take the last visit to the little disk before it left.

| What the program counted | Primes |
|---|---:|
| Shell including both circles | 138,994,660,106 |
| In the joined group containing the 59 | 103,711,267,960 |
| Inside 101 | 634 |
| **Reachable from zero in the folded plane** | **103,711,268,594** |

We count Gaussian primes once in $0\le a\le b$, including the axis. Zero gets no vote. The last prime is $1{,}879{,}505+2{,}106{,}442i$, of norm $7{,}969{,}636{,}944{,}389$. Up to reflection these are Tsuchimura's two answers. We also processed 76,390 more primes than he did. [Where did they come from?](../k32-coverage/README.md)

## Can we afford one bit per prime?

Take all 47,772,405 [ordinary reports](../../../tiles-maxxing/cpp-campaign-v2/include/campaign/tileop.h). Count the unused entries and padding too. They give us $47{,}772{,}405\times256\times8 = 97{,}837{,}885{,}440$ bits. There are **more primes than bits** in the shell. I can afford 0.704 bits per prime.

Write down all 138,994,660,106 primes. Put a tick next to each one I can reach and a cross next to each one I can't. I haven't left you room for the ticks and crosses. What I can give you is a list of contacts. Several thousand different primes on a tile may have the same answer to the question you want to ask at the next cut.

And I cheated again. How did I get the number in the denominator? We had to count the primes separately. Attach the [extra table](../../../tiles-maxxing/cpp-campaign-v2/include/campaign/source32.h) to each report and we now have 4.971 bits per prime. Here are [both copies back to the host](../../../tiles-maxxing/cuda-campaign-v2-sqrt-36/src/host_driver.cpp#L1600-L1612). These figures divide the fixed report payload by the number of distinct shell primes. We exclude the small disk, job coordinates, samples, other transfers and temporary storage. The reports alone cannot reconstruct a list of the primes.

## What I timed

Before we look at the clock, there is now a [second computation](../../../verification/whole32/evidence/disk.json). It sees 3,129,685,838,517 lattice sites in the disk, sieves all the way up to the necessary prime divisors and follows the connections on a CPU. It recovers the same population, the same number of reachable primes and the same last prime. [Try it first at radius 768.](../../../verification/whole32/) You will miss one prime.

| Engine seconds | Warm-up | First | Second | Third | Median after warm-up |
|---|---:|---:|---:|---:|---:|
| Just the crossing | 510.371 | 509.587 | 510.584 | 510.692 | **510.584** |
| Crossing and count | 563.791 | 563.102 | 563.064 | 563.287 | **563.102** |

Everything in the first row ran first. Then I rebuilt the program, checked it on four small disks and ran the second row. Same machine throughout. Intel Core i9-13900KF, one GeForce RTX 4090, CUDA 12.4, driver 610.57.04, GCC 11.4.0, CMake 3.22.1. The executable's clock runs from entry into `main` through writing the samples and the extra census, if requested. Writing the final profile and the separate checks come later. From outside the program, the two median times were 510.669 and 563.186 seconds. The first wrapper also ran GNU `time` and sampled process-group memory. The second timed the child directly. I used the engine clock for the comparison. All eight runs completed 47,772,405 tiles without a reported overflow. All eight answered no.

That's an extra 10.3% on the median engine time. A new GPU pass took about 1.65 seconds. I spent another 45 seconds on the CPU joining up the counts. I also moved another 1,552 bytes per tile. This changed how much work would fit in one device slab. Both builds made 244 batches, with 2,923 and 2,936 slabs respectively. These timers measure different parts of a running system. Adding or subtracting them won't isolate the cost of every change.

The 2004 report gives about 80 hours on 38 Pentium III processors. That's about 510 times our elapsed time for the second experiment. Twenty-two years of changes to the machines alone would make this an interesting comparison. Add a different algorithm and a known place to stop and I can't tell you what fraction of the difference is due to any one of them.

## What if you gave me all the primes?

Take the middle time in each row above. Keep the very same executions, even for a stage where a different run might happen to have the middle time.

| Seconds | Crossing, run 2 | Crossing and count, run 1 |
|---|---:|---:|
| Cross out impossible positions in a row | 69.496 | 69.469 |
| Test the survivors | 151.618 | 151.530 |
| These two together | 221.114 | 220.999 |
| Compact the prime bitmap into a list | 3.278 | 3.275 |
| Join primes within the tiles | 118.641 | 118.667 |
| Make and pack the four sides | 66.332 | 66.335 |
| Elapsed on the program's clock | 510.584 | 563.102 |

Suppose that each time I ask for a batch of tiles, you hand me the bitmaps which the first two lines of the table produce. I would still have to work out which of the primes in it are connected. In the last column the first two intervals together come to 39.25% of the elapsed time. The table has two different clocks. The [CUDA events](../../../tiles-maxxing/cuda-campaign-v2-sqrt-36/src/host_driver.cpp) mark intervals in the compute stream. The program clock also covers work such as counting, transfers and joining tiles on the host. Some operations can overlap. The last line is measured separately. To price a different way of finding primes we would have to run it.

Run `python3 -B paper/evidence/source32/timers.py` at the repository root to see all six timed scans. It reads [the ordinary reports](../release/measurements/records.json) and [the census reports](measurements/records.json). Look for `k1_sieve` and `mr` in `cuda_stage_timings_seconds`.

## What you can check without a GPU

From the repository root with CMake 3.22+, a C++20 compiler with 128-bit integers and Python 3.10+, run

~~~sh
cmake -S verification -B build/verify -DCMAKE_BUILD_TYPE=Release
cmake --build build/verify --parallel 2 --target \
    tile_sample_check span_cert_check postflight_check source32_check
python3 -B paper/evidence/source32/replay.py --build build/verify
~~~

CMake fetches nlohmann/json 3.11.3 unless supplied locally. The replay uses only the Python standard library. It checks these files and the corresponding [ordinary scans](../release/measurements/runs.csv).

* At radii 478, 768, 2,048 and 8,192 the [checker](../../../verification/source32/CHECKER.md) recomputes the entire answer. It checks every one of the 501 tile reports across the four runs and all four paths. At radius 768 there are 24,220 primes. We got to 24,219. [Can you find the missing prime?](../../../verification/whole32/README.md)
* At radius 2,823,061 it checks the little disk, the reported summary for consistency and the weights on 512 sampled tiles per run. The first four columns use four seeds. They cover 1,797 distinct locations, including 77 visited in every run. The weights agree wherever a location recurs. The corresponding ordinary report files are identical in the two rows, so each is stored only once. The saved ordinary reports omit the 27 reserved bytes of the 256-byte structure. The [seven worked examples](../release/HARDWARE.md) check all 256 bytes.
* The regular postflight check grades the **annulus result**. The extra file says `DIAGNOSTIC_NON_CLAIM`. Somebody could have made a mistake in an unexamined group. Checking the samples cannot establish the full count. The [independent CPU calculation](../../../verification/whole32/README.md) searches the disk from the centre without any of the tile reports.

[The table](measurements/runs.csv) is derived from the [compact records](measurements/records.json). These keep the build revision, executable digest, device, seeds, times, counters, sample manifest and, for the large runs, the postflight report. Each census, sample and control path is stored by the SHA-256 of the original bytes, compressed with gzip. File paths in manifests are reduced to basenames. Hashes of original profiles and logs are for identification. The profiles and logs themselves are not all included. Use the [build and measurement instructions](../../../verification/source32/README.md) to make new ones.
