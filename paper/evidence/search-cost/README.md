# Finding the lower K = 36 annulus

At inner radius 72,739,560 and width 32,768, the May 8 scan took **318.397 seconds**.

Where on earth did 72,739,560 come from?

On May 7, 2026, we moved the whole annulus inwards. Keep the step at 6 ($K=36$). Keep the width fixed. Ask the same question at each stop. Can you find a chain of Gaussian primes from the inner collar to the outer one?

Look at three consecutive rows in [the log](runs.csv).

| May 7 row | Inner radius | Detector answer |
|---:|---:|---|
| 47 | 73,000,000 | Crossing |
| 48 | 72,875,000 | No crossing |
| 49 | 72,625,000 | Crossing |

This was a warning against binary search. A detector answer does not give us the coordinates of a walk. Can we exhibit an actual crossing on each side of a negative at this same width?

On May 8 we ran those three cases again, then narrowed the gaps. The steps on the lower side went from 8,192 to 1,024 to 128 to 64. Row 31 gave us 72,739,560. Row 32 went **back** 64 units to 72,739,496 and the detector found a crossing. Sixty-three integer starting radii between those two were still untested. That makes 72,739,560 the lowest inner radius with a negative answer **in these two logs**.

## What we can now say about the 63 missing positions

Move the inner circle out by one unit from 72,739,544. The outer circle moves from 72,772,312 to 72,772,313. The answer changes. Here is how to check it.

* **At 72,739,544.** Open [this walk](translate.json) of 36,954 jumps, found in December. It starts well inside our new inner circle. Count from zero. Throw away points 0 through 41. From point 42 onwards the entire walk stays in our annulus. Its last point, number 36,954, lies in the outer collar.
* **At 72,739,545.** The annulus now contains the entire band from 72,739,560 to 72,772,313. To cross our annulus one has to cross this band. The [independent CPU sweep](../../../verification/direct-annulus/evidence/lower.json) reports an upper bound on the norm of every site connected to the inner collar in a larger graph. The outer collar of the band begins at a norm greater by $45{,}055{,}488$. This exclusion depends on the CPU bound.

For any earlier position down to 72,739,432, stop the long walk when it first reaches the outer collar in question. Read backwards from there until stepping inside the inner circle or running out of points. Keep the part in the annulus. Each jump is at most six, so we cannot miss the inner collar. For any later position up to 72,739,560, the band we cannot cross still lies inside the annulus.

| Inner radius, inclusive | Positions | Of these, between May rows 32 and 31 | What establishes the answer |
|---|---:|---:|---|
| 72,739,432 through 72,739,544 | 113 | 48 | A piece of the walk |
| 72,739,545 through 72,739,560 | 16 | 15 | The bound on the smaller band |

[Another walk](../witnesses/k36-r73339843-w32768.json) crosses at inner radius 73,339,843 and the same width. We now have a positive on either side of a negative, conditional on the negative bound. These three annuli differ from the three May 7 detector tests. No global first or last position follows.

Run from the repository root. The last command creates a new file with the start and end indices of each of the 113 walks. Both indices are included.

~~~sh
python3 -B paper/evidence/search-cost/translate.py
python3 -B paper/evidence/search-cost/test_translate.py
python3 -B paper/evidence/search-cost/translate.py --tsv positions.tsv
~~~

The [checker](translate.py) tests primality and all jumps of the long walk once. For each subwalk it checks the collars and the entire retained interval. The 16 exclusions use the recorded bound without repeating the sweep. The [Lean proofs](../../../formal/paths/README.md) separate these two steps. To recover the coordinates from scratch use the [backwards search](../../../verification/direct-annulus/thresholds/walk.cpp).

~~~sh
c++ -O3 -std=c++17 verification/direct-annulus/thresholds/walk.cpp -o walk
./walk translate > new-walk.json
cmp new-walk.json paper/evidence/search-cost/translate.json
~~~

## How long did that take?

| Scope | Scans | No crossing | Tiles ingested | Engine seconds | Elapsed |
|---|---:|---:|---:|---:|---:|
| May 7 | 60 | 11 | 1,694,011,240 | 18,635.019 | 5 h 36 min 06 s |
| May 8 | 79 | 5 | 2,163,661,936 | 23,847.790 | 7 h 15 min 02 s |
| **Both campaigns** | **139** | **16** | **3,857,673,176** | **42,482.809** | **12 h 51 min 08 s** |
| Within May 8, through row 31 | 31 | 3 | 894,325,263 | 9,855.311 | 2 h 51 min 07 s |

The May 8 clock started at 00:05:21 UTC. The driver recorded `checkpoint_entry_128` next to row 31 at 02:56:28 UTC. There were **48 more scans that day**. Quoting all 12 hours and 51 minutes as the time it took to get that particular answer would charge it for a lot of work we did afterwards.

The two clocks measure different things.

* **Engine seconds** sum each primary profile's `timings_seconds.total`. In the source named by both campaigns the timer [starts at entry to main](https://github.com/buildoak/gaussian-moat-cuda/blob/2d70b392223e1afb67fe027ff277544dc7abd1ae/tiles-maxxing/cuda-campaign-v2-sqrt-36/apps/campaign_main_cuda.cpp#L2145-L2146) and [stops after the sample files are written, before the profile is written](https://github.com/buildoak/gaussian-moat-cuda/blob/2d70b392223e1afb67fe027ff277544dc7abd1ae/tiles-maxxing/cuda-campaign-v2-sqrt-36/apps/campaign_main_cuda.cpp#L2652-L2668). This includes CPU work. Separate checker processes and certificate attempts sit outside these sums.
* **Elapsed** runs from the start in `GENERATOR.txt` to the finish in `DONE` for each day. These windows include time between scans, checks and any other activity during the window. The 3 h 41 min 21 s between campaigns is excluded. The prefix on the last line is already inside May 8.

The first two scans on May 7 were controls at radius 80,000,000 with widths 15,782 and 15,790. The other 137 scans used width 32,768. Five annuli appear twice, leaving 134 distinct geometries. The tile count includes every visit, including repeated and overlapping work. These two campaigns cover one part of the search.

## Check the arithmetic

From the repository root, run the following with Python 3.9 or newer. No GPU or package installation is needed.

```sh
python3 -B paper/evidence/search-cost/verify.py
```

[The two campaign records](campaigns.json) preserve the UTC windows, common settings and source file hashes. [The 139 rows](runs.csv) retain the summary order, geometry, verdict, counts, unrounded timer, saved checkpoints and SHA-256 digests of the original profiles, boundary logs, sample manifests, sample files and check logs. Empty checkpoint cells mean the driver recorded no separate timestamp for that row. The script checks the extracts and recomputes the table. Run [the negative controls](test_verify.py) with the same Python interpreter to see which edits the checker rejects.

For the search result itself, look up `P-140d5eca2c0a` in [the main evidence](../records.json). The suffix is the beginning of the original profile hash on May 8 row 31. Both generator records name `fc52edce`. Every profile reports its own build commit as `unknown`. The hardware recorded in all 139 profiles is an RTX 4090.

## What the checks cover

Every primary scan reports all active tiles produced and ingested, early exit disabled, no recorded overflow, clean boundary checks without an override, and 512 checked sample reports. An earlier independent CPU check read all 139 original manifests. It rebuilt and matched **71,168 reports**. Those checks include repeats. Each of the five annuli we scanned twice produced byte-identical sample files, leaving 134 distinct files.

These are historical detector answers for individual annuli. A local sample check cannot rule out an error on another tile or in the way two tiles were joined. A `SPANNING` entry here records the detector's answer. For an actual crossing you can check point by point, see [the separate path evidence](../README.md).

The full campaign directories are outside this compact release. With local copies of both originals you can compare all source hashes and row fields, then optionally rebuild every sampled report using the [CPU checker](../../../verification).

```sh
python3 -B paper/evidence/search-cost/verify.py --originals "$MAY7_DIR" "$MAY8_DIR"
python3 -B paper/evidence/search-cost/verify.py --originals "$MAY7_DIR" "$MAY8_DIR" \
  --checker build/verify/tile_sample_check
```

Each directory should contain its own `summary.tsv`, `GENERATOR.txt`, `DONE`, `driver.log`, `profiles`, `bz` and `samples`. The hashes let a reader with those files check the extraction. By themselves they cannot authenticate a historical clock.
