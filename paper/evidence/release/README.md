# What changed when I ran it again?

Start with a small question. I have 149 different tiles in a sample. How many columns do you think they came from?

**Five.** You can check this in [coverage.csv](measurements/coverage.csv). Look for `baseline,k36-span,v1,deterministic_random`. The whole run has 221,015 columns. The 149 tiles sit between columns 68,925 and 68,931, with two columns skipped.

Why 149? I had reserved 85 places each for the inner collar, outer collar, axis, diagonal and high-pressure tiles. That left 87 out of 512. But this annulus had only 63 axis tiles and 45 diagonal tiles. The unused places went back into the general pool. So I got 87 + 22 + 40 = 149.

I could have changed the seed. In fact I *had* changed the seed. In the [older experiment](../README.md) the same class occupied seven columns, this time at 165,590–165,597. So I had moved the cluster.

The old ranking function carried the coordinates through a few shifts and additions. Nearby inputs could still have very similar ranks. And I was taking the *smallest* ranks. Across all 21 historical files the class called `deterministic_random` occupies between three and sixteen columns per file. The other five classes target the two collars, the axis, the diagonal and tiles with many ports or marks.

[The revised sampler](../../../tiles-maxxing/cuda-campaign-v2-sqrt-36/include/cuda_campaign/sample_rank.h) packs the two coordinates into one 64-bit integer. It takes the seed, sample class and radii into account and applies the SplitMix64 finalizer. Its two odd multiplications and three xor-shifts are invertible on 64-bit words. Distinct tiles in a class get distinct ranks. How far the selected tiles spread is still an empirical question. Neither rule gives independent statistical trials.

I kept the December seed and changed the ranking rule. Now those 149 tiles occupy **149 distinct columns**, from 906 to 219,745. Of the whole 512, 190 locations recur and 322 are new. The coordinate path is identical.

## Follow one computation

Open [runs.csv](measurements/runs.csv). Each line is one full scan with early exit disabled, a clean built-in integer boundary check, zero reported overflows and 512 emitted reports. `external_s` is the elapsed time of the campaign process. `engine_s` is the program's own timer. `uf_s` measures the GPU union-find stage.

The first two sets of runs isolate a different change. In the CUDA union-find I had ordinary reads of entries that other threads could change atomically. I corrected the concurrent accesses and the way threads accumulate component flags. I kept the same three geometries, machine, seeds and original sampler for this comparison.

| K = 36 | Before the fix | After the fix | Saved result |
|---|---:|---:|---|
| 80,000,000 to 80,015,782 | 198.34 s | 206.74 s | 10,332-point crossing |
| 80,000,000 to 80,015,790 | 163.51 s | 171.26 s | Negative scan, sampled audit |
| 72,739,560 to 72,772,328 | 308.15 s | 319.95 s | Negative scan, sampled audit |

The external times are single observations. All three sample files and the entire coordinate file agree byte for byte across these builds. The 1,536 sampled positions include 585 from the earlier historical samples on the same annuli, leaving 951 new locations. The second pass on those very same positions adds no coverage. The first build is here to document the comparison. Agreement cannot establish that its concurrent accesses were safe.

Then I changed the sampler. Here is the exact coverage of those three experiments. I count each tile index once within its annulus. Moving a circle changes the input even when the tile coordinates stay the same.

| Inner radius | Width | December, both rank rules | Already in the historical file | Union including the historical file |
|---:|---:|---:|---:|---:|
| 80,000,000 | 15,782 | 834 | 187 | 1,159 |
| 80,000,000 | 15,790 | 837 | 191 | 1,158 |
| 72,739,560 | 32,768 | 811 | 234 | 1,089 |
| **Total** | | **2,482** | **612** | **3,406** |

I repeated the revised selection on a second machine, an A100 on RunPod. Compare `spread` on the RTX 4090 with `a100`. The three sample files and the coordinate file agree byte for byte. That is useful evidence about reproducibility across machines. It adds zero new locations to this table. The later width probes below have their own seeds and are counted separately.

A saved sample contains the 229 bytes of defined fields in the report. The last 27 bytes of the 256-byte layout are reserved and absent from these JSON records. The separate seven-tile diagnostics retain all 256 bytes, along with intermediate data. One of the seven is the worked tile from Appendix A. [The hardware checks](HARDWARE.md) show two more problems I found while comparing the CPU and GPU and how to repeat the tests.

There are two different comparisons here. When the same tile comes up in two GPU runs on the same annulus, I compare all 229 saved bytes. When I regenerate a tile on the CPU, component 3 on one machine can be component 17 on the other. The [independent checker](../../../verification/src/tile_sample_check.cpp) compares the four port counts, which ports and collar marks belong together, and the tile flags. The numbers I gave the components can differ.

## What did I get for five more runs?

One more prime.

At this point I had a crossing at width 15,782 and a negative scan at 15,790. I kept the inner radius at 80,000,000 and started moving the outer circle one unit at a time.

At 15,782 the saved path stops at (6,707,371, 79,734,156). I opened the file for 15,783. Same first 10,332 points. Then (6,707,370, 79,734,161). One to the left, five up. The squared length of the jump is 26 and I am allowed 36.

At widths 15,784 through 15,787 I got that same list of 10,333 points every time. The files have different hashes because each one carries the radius of its own outer circle.

Why does the extra point buy me exactly five units? Take its squared distance from zero, 6,402,525,242,690,821. To count as a crossing, the last prime has to come within six units of the outer circle.

| Width | Where the outer collar begins | Squared distance from zero minus the square of that radius |
|---:|---:|---:|
| 15,787 | 80,015,781 | +33,650,860 |
| 15,788 | 80,015,782 | −126,380,703 |

So this particular path stops working at 15,788. Could some other path make it?

My first attempt at 15,788 gave me **no answer**. After 135 seconds the process group crossed the 40 GiB limit I had set for host memory. The recorded peak was 43,078,610,944 bytes. There was no completed profile, sample or verdict. Four scheduled widths never started. The six preceding paths still have their own coordinates, sample files and individual checks.

For the next attempt I separated two jobs. First run the entire scan without keeping the extra information needed to reconstruct a path. If it finds a crossing, run the same geometry and seed again with tracing enabled. Check that the two runs agree, compare both sample files byte for byte and verify the path. I included 15,787 again so I could try both steps on a case where I knew the answer.

[probe.csv](measurements/probe.csv) has a line for each process and for each width that did not start. Follow `probe-start` for the interrupted attempt. A detector that finds a crossing gets no grade of its own. The trace run has to supply the path. [runs.csv](measurements/runs.csv) has one line per completed audit. Its time covers the graded process alone. For the total campaign time of a two-pass audit, add the two `external_s` entries in the probe table.

Here is what happened on the next attempt. At 15,787 the detector used 329 MiB of host memory and the trace run used 10.44 GiB, measured as peak sampled process-group RSS. All 10,333 points were identical to the first attempt. At 15,788 the detector finished with a peak of 329 MiB. It ingested all 15,450,740 tiles and reported no crossing.

| Inner radius | Width | What the detector found | What I can replay |
|---:|---:|---|---|
| 80,000,000 | 15,787 | Crossing | 10,333 points |
| 80,000,000 | 15,788 | Negative | 512 sampled reports |
| 80,000,000 | 15,789 | Negative | 512 sampled reports |
| 80,000,000 | 15,790 | Negative | 512 sampled reports |
| 66,869,528 | 32,768 | Crossing | 42,908 points |
| 66,869,528 | 65,536 | Crossing | 62,636 points |

Each crossing also has 512 sample reports. Each trace run reproduced the corresponding detector’s sample and manifest byte for byte. The last two rows start from a different circle. Neither crossing says how to get to that circle from the origin.

Across `baseline`, `corrected`, `spread`, `a100`, `probe-start` and `probe` I have 24 completed audits on 12 annuli. That is 12,288 sample reports in the graded rows. Count a location only once per annulus and I get 7,732. The 13 positive rows contain eight distinct coordinate files. The other 11 rows are negative scans with sampled audits.

## Twice around the big ring

Try typing 855,000,001. That is where I started the ring of width 262,144 for jumps up to √40 in [May](../../../reference/archive/campaign-ledgers/k40-w524288-fine-and-855000001-audit-20260516.md). The GPU program couldn't check the two boundary intervals for this jump size. There was a separate calculation and a command line switch to let the job run.

So I made the program check them and did the whole job again. The two candidates are 731,025,012,524,989,651 and 731,473,325,851,695,567. Divide each by four. Both leave a remainder of three. You can settle that part in your head.

| Complete scan | May | December |
|---|---:|---:|
| Source | `7ddbc3f25d7f` | `9380e08b4d70` |
| Columns read | 2,362,351 | 2,362,351 |
| Tiles made and read | 2,689,814,835 | 2,689,814,835 |
| Seconds in the engine | 32,931.843 | 31,018.998 |
| Reports rebuilt independently | 512 | 512 |
| General selections / different columns | 87 / 16 | 87 / 87 |
| Crossing detected | No | No |

Both used an RTX 4090. The hosts and builds differ. Both the seed and the ranking rule changed. Use the K36 example above to see what happens with the seed fixed.

How many different locations did we check? Of the 85 shared by both files, 67 came from the pressure class, nine from the axis and nine from the diagonal. All 85 pairs of reports agree. That leaves us with 939 different locations. The other 2,689,813,896 could still harbour a mistake.

```sh
python3 -B paper/evidence/release/overlap.py
```

The last five lines in [runs.csv](measurements/runs.csv) are four [K32 repetitions](../source32/) and this K40 run. That brings this file to 29 runs on 14 annuli. Of the 14,848 sampled reports, 10,041 refer to distinct combinations of annulus and tile address. We have 13 positive rows with eight different coordinate files, and 16 negative scans with samples. The [weighted counts](../source32/) have their own records.

## Can you read two letters backwards?

In Figure 17 the two farmers tell me I can get from port 5 to port 7 via port 6. Fine. Give me the coordinates.

The letters don't have them. I can go back to the original problem, regenerate all the dots and check [why the two letters say what they say](../../../formal/farm/). Now I have coordinates. I can use them to ask [which two dots I would keep](thirty/) if you made me erase 28 of the 30 primes in port 6. Or you can [cancel an appointment](thirty/#where-shall-we-meet) with a pencil.

## Can we save six entries?

Take the worked tile from Appendix A.5 and the one below it. The 22 ports on the common face have only 16 distinct labels on either side. What if I drop all but the first occurrence of each number?

![Both lists still have the same length. On the right the fifth match has joined two different components.](ports/comparison.svg)

I get a connection between groups 2 and 22 which doesn't exist. I also lose a perfectly good route from 13 to 2. Those two 9s on the bottom row did have something to tell me after all.

Download the [little experiment](ports/index.html) and open it locally. To check it from scratch, run `python3 -B paper/evidence/release/repeats.py`. It enumerates the 3,440 primes, compares the reports against the captures and tests every pair of primes in the strip. `python3 -B paper/evidence/release/ports/build.py` also rebuilds both drawings and the offline page.

## Why would I leave a tile and come straight back?

Look at the first two links in the saved trace at width 15,787. Call tile (26186, 311400) A and the one immediately above it B. Their shared strip has 133 primes. Connect the primes in the strip at squared distance at most 36. You get 15 components, or ports.[^ports]

| Port | First prime in that port | Group in A | Group in B |
|---:|---|---:|---:|
| 5 | (6,703,724, 79,718,651) | 7 | 3 |
| 14 | (6,703,874, 79,718,661) | 17 | 3 |

In A, groups 7 and 17 have 16 and 3 primes respectively. They are disconnected. Look at those same two ports from B. Both belong to group 3, which has 389 primes. I can walk from the first representative to the second in 44 points. This walk goes 28 units above the shared line, well beyond the six units of A’s halo.

So the trace begins **A7 → B3 → A17**. I am back in A, in a part of it I could never have reached by staying in A. Imagine what happens if I keep just one bit per tile saying that I have visited it.

By the time the two sides met in column 26,202 the [compositor](../../../tiles-maxxing/cpp-campaign-v2/src/streaming_compositor.cpp) had saved 54,719,679 links. This is a counter in the original profile. The recovered chain uses 144 links from the inner side, one final bridge and 44 from the outer side. Those 189 links visit 190 groups on 157 distinct tiles. The compositor stops adding to the trace as soon as it finds a crossing. With no crossing it would have to keep the trace for the entire scan.

For the actual coordinate file I took the union of those 157 tiles with their clipped halos. There are 369,688 distinct primes here. Start a breadth-first search from all 103 on the inner collar, and stop at the first of the 48 on the outer collar. This gives a shortest path **inside that union**. It has 10,333 points and happens to bypass both of the representatives in the table. The trace told me where to search. I was free to use any prime in that region.

## I said shortest. How come I have a shorter one?

Take the same final prime, (6,707,370, 79,734,161), and [walk backwards](../../../verification/direct-walk/reverse36.cpp). I let the search use any prime in the octant between the inner circle and the radius of that final prime. I gave it no list of tiles.

Here is the [other walk](../../../verification/direct-walk/calibration.json). Same two circles. Same allowed jump. Same final prime. **9,093 points.**

Where did it get out of my 157 tiles?

At point 1. Read from the inner collar outwards, it starts at (6,703,509, 79,718,654). The nearest edge of the combined halos is 101 units to its right. The walk first enters them at point 67, then leaves and comes back four more times. Counting points from 1 and including both ends, the stretches outside are 1–66, 1,648–1,715, 2,759–2,820, 4,512–4,890 and 7,519–7,561.

That makes 618 primes the first search could never have visited. The two paths share 7,638 primes, all in the same order. From (6,706,967, 79,733,672) onwards the last 221 points agree one for one.

Line up the common primes. Count jumps from the start of each walk to the first common prime and then between consecutive common primes. Only five pairs of counts differ.

| Jumps in the 157 tiles | Jumps in the other walk | Jumps saved | Primes outside the 157 halos |
|---:|---:|---:|---:|
| 196 | 146 | 50 | 66 |
| 280 | 153 | 127 | 68 |
| 178 | 174 | 4 | 62 |
| 1,028 | 545 | 483 | 379 |
| 753 | 177 | 576 | 43 |
| | | **1,240** | **618** |

Look at that last line. Between (6,707,576, 79,730,841) and (6,707,227, 79,731,368) I can save 576 jumps. All 43 missing primes fit strictly inside one more tile, (26201, 311449).

So I added just that tile with its halo and ran the search again. I got 2,296 more primes. Same 103 inner and 48 outer marks. The shortest crossing now takes **9,756 jumps**, down from 10,332. Even its endpoints stayed the same. If I take the original walk and substitute just that last shortcut, I also get 9,756 jumps. The two 9,757-point walks share 9,719 points.

The replay below regenerates each of the 157 tile reports, checks every port and collar connection on the chain, and recovers all 10,333 coordinates in order. It checks the shorter walk too. For each of its points the C++ program asks whether it was among the 369,688 enumerated primes. The Python program tests membership in the 157 closed rectangles. Both programs have to agree at every point.

```sh
mkdir -p build/verify
c++ -std=c++17 -O3 paper/evidence/release/stitch_tiles.cpp -o build/verify/stitch_tiles
python3 -B paper/evidence/release/stitch.py --checker build/verify/stitch_tiles
```

[^ports]: With `a` to the right and `b` up, I, O, L, R mean bottom, top, left, right. Here A’s O meets B’s I. These letters name faces. The radial collar marks are separate. I count ports from 1 on each face. On horizontal faces I sort the components by their least (a,b) pair, on vertical faces by their least (b,a) pair. Group numbers also start at 1, afresh in each tile. The same strip has the same port numbers on both sides. Its group numbers can differ.

## Run the checks

From the repository root, Python 3.10 or newer can check the data inventory, seeds, column counts, exact boundary intervals, tower hashes, sample metadata and seven-tile diagnostics.

```sh
python3 -B paper/evidence/release/verify.py --inventory
```

For actual CPU regeneration of the 512 reports, coordinate paths and postflight decisions, use CMake 3.22 or newer and a C++20 compiler with 128-bit integers. The [build notes](../README.md) also cover an offline copy of nlohmann/json v3.11.3.

```sh
cmake -S verification -B build/verify -DCMAKE_BUILD_TYPE=Release
cmake --build build/verify --parallel 2 --target bz_exact_check tile_sample_check span_cert_check postflight_check
c++ -std=c++17 -O3 paper/evidence/release/check_ranks.cpp -o build/verify/check_ranks
python3 -B paper/evidence/release/verify.py --build build/verify --ranks build/verify/check_ranks
python3 -B paper/evidence/release/hardware.py
python3 -B paper/evidence/release/test_verify.py --build build/verify --ranks build/verify/check_ranks
```

The optional `--ranks` check visits *addresses*. It scans 7,627,405,435 addresses for the historical files alone. For each of the axis, diagonal and general classes it checks that every eligible tile ranked ahead of the last selection was taken in that class or an earlier one. Membership in the two collar classes and the high-pressure class depends on tile contents. For those three I can check eligibility and ordering among the saved reports. Reconstructing their complete populations would take another full computation.

## What the checks establish

* The boundary calculation uses integer square roots at both ends of both intervals. The replay checks every candidate list again in a separate C++ program, including the rows with irrational step lengths.
* Each positive row has a coordinate path. Its endpoints meet the collars within that annulus. Reaching its first point from the origin is a separate question. The path can be checked independently of which run found it. The saved postflight warning about the missing run binding is retained.
* The two unavailable distributions in the postflight warnings are candidate counts and prime counts. The emitted tile report does not retain either count.
* The `baseline`, `corrected` and `spread` builds each ran 13 campaign tests. All exited successfully. Four of the 13 still carry an incomplete GPU parity warning and nine have unassessed GPU coverage. The [separate comparisons](HARDWARE.md) record exactly what I checked on the GPU.
* The grid checks reproduce the scheduled positions and total counts. A negative result still depends on the generation and composition of **all** reports. The replay checks only the sampled reports and cannot rule out a missed crossing on its own.

[records.json](measurements/records.json) retains the projected measurements, sample manifests, reports, build identities and original file hashes. The replay builds a fresh postflight bundle in a temporary directory and compares the entire decision, including warnings. Original run directories and raw profiles remain outside the package. [SHA256SUMS](measurements/SHA256SUMS) covers the published data. Each gzip file's name gives the hash of its **uncompressed** bytes. Read seeds as unsigned 64-bit integers or use `seed_decimal` in the JSON.

## Separate regression run

The [RunPod matrix](diagnostics/rows.csv) used the older multi-K protocol on an A100. All eight required processes completed. Of the sixteen scheduled rows only **two** passed the scientific checks. Here are the saved grades. Blank cells in the file mean no corresponding measurement.

| Rows | Count | What survived |
|---|---:|---|
| K36 crossing | 1 | `SPAN_PROOF_PASS`. Same 10,332 coordinates as the older file. |
| K36 lower shell | 1 | `TILE_SAMPLE_AUDIT_PASS`. All tiles ingested, 512 reports checked. |
| K32 and K34 audits | 2 | `REJECT`. Each sample passed, but the runtime boundary override remained. |
| K26 audit | 1 | `REJECT`. Boundary override and a failed sample quota. |
| K26, K32 and K34 timing pairs | 6 | `REJECT`. Boundary overrides and deliberately omitted sample files. |
| K36 timing pair and K40 audit | 3 | `SKIPPED_BUDGET`. No observed verdict. |
| K40 timing pair | 2 | `BLOCKED_DEPENDENCY`. No completed audit to time against. |

The K26 case is good to look at. The grid has 63 tiles on the diagonal. I found all 63 in the file. But the sampler took (2805, 2805) for the inner collar first. It then labeled the remaining 62 as diagonal, compared 62 to the original population of 63 and failed to declare that it had run out of eligible tiles. The checker rightly rejected the manifest. All 512 reports agree with CPU regeneration if I remove the manifest. That last check is diagnostic only.

```sh
python3 -B paper/evidence/release/diagnostics.py --build build/verify
```

This checks the recorded grid and interval arithmetic, reconstructs the K26 overlap and replays the available sample and coordinate files. Identical historical files are reused. A separate interval calculation leaves the saved decisions unchanged.

## Collecting a new run

For a new [paper experiment](../../../verification/postflight/paper_reentry.py), unpack the checked archives first. Supply every run to include, using its own name. The collector checks the internal file set, hashes and original artifact ledgers. It creates a fresh directory after a successful replay.

```sh
python3 -B paper/evidence/release/collect.py --build build/verify \
  --ranks build/verify/check_ranks --out new-measurements \
  baseline=path/to/first-run corrected=path/to/second-run
```

The name `probe-start` is reserved for the one interrupted archive. Its 311-file manifest and the complete public projection each have a fixed SHA-256 in [verify.py](verify.py). The collector checks the command, build, exact status and set of files before admitting each completed row. It rejects every other interrupted archive. A later successful run of a width leaves the earlier failed entry intact.
