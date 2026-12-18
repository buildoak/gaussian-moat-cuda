# Can you check the crossing on your laptop?

Yes. Take the annulus starting at 80,000,000. With a step of at most 6 and a width of 15,782 I can give you all [10,332 points of a crossing](witnesses/k36-r80000000-w15782.json). Start with the first point. Is it in the inner collar? Is it a Gaussian prime? Is the next prime close enough? Repeat until you get to the outer collar. You can throw away the whole CUDA program for this part.

Now move the outer circle out by **eight**. The program reports `MOAT`. What would I have to give you to check that *every* possible crossing fails? This is where the two answers become very different to verify.

For a smaller question, use [just two farms and a pencil](handover/). We can try all ten places where the two farmers could meet. The best answer is 4. Why can we do it with a shorter jump?

Here are the two paths, the saved tile reports and the numbers behind Sections 5–6 and Appendices C–D. The independent CPU code checks both paths and rebuilds the sampled reports. An unsampled tile or a mistake while joining tiles could still change a negative answer. The full scans remain computations with the execution assumptions in Section 4.

For the December experiments you can [check longer walks](../../verification/direct-walk/), [find the one compulsory jump near the last prime](exit/), [check a boundary around an island of primes](../../verification/island/) or [repeat the complete CPU sweeps](../../verification/direct-annulus/). The two paths below belong to the earlier selection of runs.

If you have two minutes, try [inventing a road between two isolated primes](witness-table/). You can settle this one on 256 lattice sites. Now ask what happens when we meet the *same integer* somewhere else in the octant. [Try to tell the two sets of letters apart](witness-table/letters/). You can also replay the test on all 31,894,014 entries in a published list of composites.

Here is a smaller example. [Cross out the multiples of 409](sieve/). This catches a real mistake on a proposed [walk from one and one](../../verification/origin-walk/). We kept the starting point fixed when we repeated the search with full primality tests.

Or [lift the left farm by one unit](slide/). Have we done anything to the primes? How on earth have we managed to get across?

Give the two farmers in Figure 17 a meeting place. How much does the appointment cost? [Cross out two lines](release/thirty/#where-shall-we-meet) on each of 56 itineraries. Then find out how I can spare 28 of the 30 primes in the port.

How short could a walk be? [Try just four jumps](five/). I pay you one for going right and three for going up. Can you make 70?

The next time we jumped on a composite, I tried keeping the primes on either side of it. [Choose one of the 4,245,696,000 shortest ways round](bypass/). It takes 123 jumps.

A little later a proof failed on a prime which was perfectly all right. I had asked for the wrong column in [this table](twelve/). How many factors can you find by looking one or two columns to the left?

Give me two circles. [Can I predict your starting prime?](bet/) At a width of 575,162 I can. Try changing it by one unit in either direction.

Can a single jump take you from a component of 215 million primes to a component of four? [Try picking a middle square.](split/) The [little proof](../../formal/island/shore/Pebble.lean) of the only way into the four needs no large computation.

What if you want to start on one of the primes that didn't make it? [Try saving a jump.](runner/) I know how far you can go, to the last decimal place. I think I know how many jumps you need. Try charging me for one more.

How many primes can we get to? At [32](source32/) we have two computations of the entire component. At [34](source34/) we have a measurement and a check on 512 tiles.

For §6.17 I used [John Tinsman's certificates](https://doi.org/10.5281/zenodo.24600452). Run `python3 -B paper/evidence/endpoints.py` from the root to match the two endpoints for each jump limit, reassemble the counts and compare them with the table in the manuscript. This reads the saved results. To repeat the calculations on the files themselves see [the walks](../../verification/compare-paths/) and [the curves](../../verification/compare-curves/).

There is also [one small file with nine experiments](../experiments/). You can print the lot. If you have a pencil, try these in order.

1. [Move both circles, keeping their separation at twelve.](four/) We can get across at 35 and at 46. Can we throw away all the cases in between?
2. [Give me another twelve units of land.](turn/) It takes seventeen units of margin to see the connection in one square. How do two reports manage with five?
3. [Give me another two bits.](../../verification/source32/wrap/) I want to know which of two primes is farther out. One is immediately above and to the right of the other. I still managed to come up with a way of getting the answer wrong.

## Try it

[How far to the right do we need to go?](columns/) One pair of timings in Table 6.2 has no saved walks. The new check takes the same ring and constructs two. The [interactive drawing](columns/index.html) also lets you follow any of the 307,200 shortest detours after erasing one prime.

Or [pick one of the 77,568 original walks between A and B](columns/reunion/). I erase the same prime. Who said you had to go all the way to the break before changing course?

From the repository root, with Python 3.9 or later, run

```sh
python3 -B paper/evidence/replay.py --inventory
```

This checks the data hashes, the two witness tables used for primality testing, the profile summaries, the sample files and the exact boundary intervals. For the actual path and tile checks, use CMake 3.22 or later and a C++20 compiler with 128-bit integer support. The build fetches nlohmann/json v3.11.3 using Git. For an offline build, give CMake `-DFETCHCONTENT_SOURCE_DIR_NLOHMANN_JSON=/path/to/json` pointing to that version's source tree.

```sh
cmake -S verification -B build/verify -DCMAKE_BUILD_TYPE=Release
cmake --build build/verify --parallel 2 --target span_cert_check tile_sample_check
python3 -B paper/evidence/replay.py --build build/verify --grids
```

To check just the crossing in the opening paragraph after the build, run

```sh
build/verify/span_cert_check paper/evidence/witnesses/k36-r80000000-w15782.json
```

The longer replay uses the CPU tools in [verification](../../verification) without a GPU or a campaign executable. `--grids` reconstructs the integer sections from Lemma 4.2, checks the tile counts and stopping columns, and compares the newer tower hashes. Replace it with `--legacy-grids` to check the 19 older hashes too. That streams 2,200,593,523 coordinate pairs into SHA-256 and takes longer.

For a small independent test of the two integer formulas, run `python3 -B paper/evidence/test_replay.py`. It compares the grid with a point-by-point enumeration and the boundary intervals with exact inequalities.

## What survived the runs

Start with [runs.csv](runs.csv). Its 38 rows cover 25 annuli, 33 complete scans and five early exits. One calibration row doubles as the first point of the width series. An empty cell means the value is unavailable. Engine time includes any sample or path construction inside the run. Setup and the independent CPU checks are outside it. RSS is host memory in KiB.

| Saved check | Rows | What you can recover |
| --- | ---: | --- |
| `SPAN_PROOF_PASS` | 4 | The same 10,332 coordinates in four runs. All four saved reports warn that the certificate lacks a binding to the run. |
| `TILE_SAMPLE_AUDIT_PASS` | 12 | 512 local reports per run. Two K40 runs used separate boundary logs after a runtime override. |
| `REJECT` | 10 | The five pairs used to compare early stopping times. Their errors are preserved. |
| unavailable | 12 | A profile and samples survive. No saved postflight decision is assigned to these rows. |

Of the 28 sampled runs, four share the same calibration file. The May discovery at 72,739,560 and four later runs share another file. Repeating the same 512 tiles on several machines tells us about agreement across machines. It gives us exactly 512 tiles of coverage. In all there are **21 distinct files and 10,752 local reports**. The sample plan deliberately includes special places such as the axis and the diagonal.

The [other crossing](witnesses/k36-r73339843-w32768.json) is the 30,340-point example from Appendix C. Its [record](summaries/k36-path.json) is separate from the 38 rows. Both paths begin on an inner collar. Reaching either starting point from the origin is a further question.

Two K40 attempts starting at 840,000,000 have [summary records](summaries/sources.json) only.

* At width 720,896 the [saved output](summaries/late.stdout.txt) reports `SPANNING` after 5,595,879,483 of 7,263,478,353 tiles had been ingested. No coordinate path survives.
* At width 786,432 the [summary excerpt](summaries/timeout.tsv) records exit code 124 after 7,200 seconds. The verdict is empty. Zeroes in the counter and timing columns are placeholders.

## Follow one number back

Find `P-140d5eca2c0a` in [records.json](records.json). The 12 digits after `P-` are the first 12 hexadecimal digits of the original profile's SHA-256. At width 32,768 the inner radius 72,739,560 gives the outer radius 72,772,328. Subtract the allowed step of 6. **If the complete negative scan is faithful**, the radius of the origin component is strictly less than 72,772,322. The scan leaves the actual endpoint open.

The May run's generator record names `fc52edce`. Its profile records the build as `unknown`. The two fields answer different questions, so both are kept. The later repeats have explicit build revisions. Each profile summary also retains the timers, overflow counters, runtime boundary state, arguments with paths shortened to file names, and available postflight messages.

For K40 you can inspect the boundary arithmetic by itself.

```sh
python3 -B paper/evidence/bz.py 40 855000001 855262145
```

The two intervals each contain one integer, 731025012524989651 and 731473325851695567 respectively. Each is 3 modulo 4. A square is 0 or 1 modulo 4, so neither integer can be a sum of two squares. This calculation settles the two boundary intervals and leaves the saved runtime override visible. The script stops if an elementary exclusion fails.

## File identities

[SHA256SUMS](SHA256SUMS) covers the historical runs, records, samples, summaries and witnesses. The `source_sha256` fields identify historical originals, including files represented here only by a summary. The original profiles and full run directories are outside this package. Sample JSON Lines files are gzip-compressed without changing the uncompressed bytes. Their manifests retain the original sampling data and use local file names. Read the seeds as unsigned 64-bit integers. The summaries also carry them as decimal strings to avoid rounding.
