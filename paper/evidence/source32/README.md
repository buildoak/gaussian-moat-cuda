# Counting primes reachable from zero at K = 32

[Tsuchimura's 2004 report](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf#page=10) gives the number of primes reachable with jumps of length at most $\sqrt{32}$. Set the outer circle just beyond the point where his impala stopped. Can the impala cross this annulus? The ordinary run answers no. Recovering the number 103,711,268,594 requires more information.

## Give each prime an owner

Both tiles use a shared prime to determine connectivity. Only one should count it. Assign $(a,b)$ to the square with indices $(\lfloor a/256\rfloor,\lfloor b/256\rfloor)$. On a separate sheet, for each group in a tile's report, record how many primes it owns and which of them is farthest from zero. When two different groups join, add the counts and keep the farther of the two primes. If there's a second bridge between them, don't add the numbers again.

Can we really start at any point in the inner collar? Put the inner circle at 101. At this particular radius we can prove that we can. There are 634 primes strictly inside the circle and 59 in the collar. Even if the impala is never allowed to get closer to zero, it can reach every one of the 693. See the [finite proof](../../../formal/TileOp/Source32Data.lean#L218).

We scan out to radius 2,823,061. All 59 starting points give the same component. It never touches the outer collar. A walk leaving the disk would have to traverse the shell, even if it kept coming back to the little disk. Take the last visit to the little disk before it left.

| What the program counted | Primes |
|---|---:|
| Shell including both circles | 138,994,660,106 |
| In the joined group containing the 59 | 103,711,267,960 |
| Inside 101 | 634 |
| **Reachable from zero in the folded plane** | **103,711,268,594** |

We count Gaussian primes once in $0\le a\le b$, including the axis. Zero gets no vote. The last prime is $1{,}879{,}505+2{,}106{,}442i$, of norm $7{,}969{,}636{,}944{,}389$. Up to reflection these are Tsuchimura's two answers. The complete disk contains 76,390 more primes than his reported total. The GPU annulus omits the inner 634. [Where did they come from?](../k32-coverage/README.md)

## Can we afford one bit per prime?

Take all 47,772,405 [ordinary reports](../../../tiles-maxxing/cpp-campaign-v2/include/campaign/tileop.h). Count the unused entries and padding too. They give us $47{,}772{,}405\times256\times8 = 97{,}837{,}885{,}440$ bits. There are **more primes than bits** in the shell. We can afford 0.704 bits per prime.

Write down all 138,994,660,106 primes. Put a tick next to each one we can reach and a cross next to each one we can't. We haven't left you room for the ticks and crosses. What we can give you is a list of contacts. Several thousand different primes on a tile may have the same answer to the question you want to ask at the next cut.

Where does the denominator come from? We had to count the primes separately. Attach the [extra table](../../../tiles-maxxing/cpp-campaign-v2/include/campaign/source32.h) to each report and we now have 4.971 bits per prime. Here are [both copies back to the host](../../../tiles-maxxing/cuda-campaign-v2-sqrt-36/src/host_driver.cpp#L1600-L1612). These figures divide the fixed report payload by the number of distinct shell primes. We exclude the small disk, job coordinates, samples, other transfers and temporary storage. The reports alone cannot reconstruct a list of the primes.

## What happens to a prime with no label?

Take tile (0,6). The first labelled group owns no prime. The second owns 5,643. The total in the field `owned` is 5,644. [Find the missing vote](one.py) with `python3 -B paper/evidence/source32/one.py`. This also unpacks the maximum and compares the entire table with the three samples containing the tile.

The first group has four members. All four lie below the bottom fence and belong to a different owner. The prime (242,1655) cannot reach another prime in one jump. The squared distance to its nearest neighbour is 34 and we only allow 32. The owner counts this prime once. The collector can forget it when asking about the origin component. Had we tried to use the labelled groups to count all the primes in the shell we would already have been one short on this tile alone.

## Timing the two programs

Table D.6 in §D.5 compares the ordinary crossing test with the census. The [source archive](../tested-source/) identifies the median runs as `replay32/replay32-run2` and `census/replay32-run1`. For each rate we divide the 138,994,660,106 distinct primes in the closed octant annulus by the corresponding median engine time. This gives 272.23 and 246.84 million primes per second. A prime seen in several tiles counts only once. Table 6.6 gives the answer to the different question of how many primes we can reach from zero.

Before we look at the clock, there is now a [second computation](../../../verification/whole32/evidence/disk.json). It sees 3,129,685,838,517 lattice sites in the disk, sieves all the way up to the necessary prime divisors and follows the connections on a CPU. It recovers the same population, the same number of reachable primes and the same last prime. [Try it first at radius 768.](../../../verification/whole32/) You will miss one prime.

| Engine seconds | Warm-up | First | Second | Third | Median after warm-up |
|---|---:|---:|---:|---:|---:|
| Just the crossing | 510.371 | 509.587 | 510.584 | 510.692 | **510.584** |
| Crossing and count | 563.791 | 563.102 | 563.064 | 563.287 | **563.102** |

Everything in the first row ran first. Then we rebuilt the program, checked it on four small disks and ran the second row. Same machine throughout. Intel Core i9-13900KF, one GeForce RTX 4090, CUDA 12.4, driver 610.57.04, GCC 11.4.0, CMake 3.22.1. The executable's clock runs from entry into `main` through writing the samples and the extra census, if requested. Writing the final profile and the separate checks come later. From outside the program, the two median times were 510.669 and 563.186 seconds. The first wrapper also ran GNU `time` and sampled process-group memory. The second timed the child directly. We used the engine clock for the comparison. All eight runs completed 47,772,405 tiles without a reported overflow. All eight answered no.

That's an extra 10.3% on the median engine time. A new GPU pass took about 1.65 seconds. Joining the counts on the CPU took another 45 seconds. The program also transferred another 1,552 bytes per tile. This changed how much work would fit in one device slab. Both builds made 244 batches, with 2,923 and 2,936 slabs respectively. These timers measure different parts of a running system. Adding or subtracting them won't isolate the cost of every change.

The 2004 report gives about 80 hours on 38 Pentium III processors. That's about 510 times our elapsed time for the second experiment. The hardware, algorithm and stopping rule all differ. These times cannot isolate the effect of any one change.

## What if you gave us all the primes?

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

Suppose that each time we ask for a batch of tiles, you hand us the bitmaps which the first two lines of the table produce. We would still have to work out which of the primes in it are connected. In the last column the first two intervals together come to 39.25% of the elapsed time. The table has two different clocks. The [CUDA events](../../../tiles-maxxing/cuda-campaign-v2-sqrt-36/src/host_driver.cpp) mark intervals in the compute stream. The program clock also covers work such as counting, transfers and joining tiles on the host. Some operations can overlap. The last line is measured separately. To price a different way of finding primes we would have to run it.

Run `python3 -B paper/evidence/source32/timers.py` at the repository root to see all six timed scans. It reads [the ordinary reports](../release/measurements/records.json) and [the census reports](measurements/records.json). Look for `k1_sieve` and `mr` in `cuda_stage_timings_seconds`.

## What you can check without a GPU

From the repository root with CMake 3.22+, a C++20 compiler with 128-bit integers and Python 3.10+, run

~~~sh
cmake -S verification -B build/verify -DCMAKE_BUILD_TYPE=Release
cmake --build build/verify --parallel 2 --target \
    tile_sample_check span_cert_check postflight_check bz_exact_check source32_check
python3 -B paper/evidence/source32/replay.py --build build/verify
~~~

CMake fetches nlohmann/json 3.11.3 unless supplied locally. The replay uses only the Python standard library. It checks these files and the corresponding [ordinary scans](../release/measurements/runs.csv).

* At radii 478, 768, 2,048 and 8,192 the [checker](../../../verification/source32/CHECKER.md) recomputes the entire answer. It checks every one of the 501 tile reports across the four runs and all four paths. At radius 768 there are 24,220 primes. We got to 24,219. [Can you find the missing prime?](../../../verification/whole32/README.md)
* At radius 2,823,061 it checks the little disk, the reported summary for consistency and the weights on 512 sampled tiles per run. The first four columns use four seeds. They cover 1,797 distinct locations, including 77 visited in every run. The weights agree wherever a location recurs. The corresponding ordinary report files are identical in the two rows, so each is stored only once. The saved ordinary reports omit the 27 reserved bytes of the 256-byte structure. The [seven worked examples](../release/HARDWARE.md) check all 256 bytes.
* The regular postflight check grades the **annulus result**. The extra file says `DIAGNOSTIC_NON_CLAIM`. Somebody could have made a mistake in an unexamined group. Checking the samples cannot establish the full count. The [independent CPU calculation](../../../verification/whole32/README.md) searches the disk from the centre without any of the tile reports.

[The table](measurements/runs.csv) is derived from the [compact records](measurements/records.json). These keep the build revision, executable digest, device, seeds, times, counters, sample manifest and, for the large runs, the postflight report. Each census, sample and control path is stored by the SHA-256 of the original bytes, compressed with gzip. File paths in manifests are reduced to basenames. Hashes of original profiles and logs are for identification. The profiles and logs themselves are not all included. Use the [build and measurement instructions](../../../verification/source32/README.md) to make new ones.
