# How did I know where to put the annulus?

Give me the inner radius 72,739,560 and the width 32,768. My May 8 scan took **318.397 seconds**.

Where on earth did 72,739,560 come from?

On May 7, 2026, I moved the whole annulus inwards. Keep the step at 6 ($K=36$). Keep the width fixed. Ask the same question at each stop. Can you find a chain of Gaussian primes from the inner collar to the outer one?

Look at three consecutive rows in [the log](runs.csv).

| May 7 row | Inner radius | Detector answer |
|---:|---:|---|
| 47 | 73,000,000 | Crossing |
| 48 | 72,875,000 | No crossing |
| 49 | 72,625,000 | Crossing |

This is why I couldn't just do a binary search on the radius. Move both circles and a crossing can disappear and then come back.

On May 8 I ran those three cases again, then narrowed the gaps. The steps on the lower side went from 8,192 to 1,024 to 128 to 64. Row 31 gave me 72,739,560. Row 32 went **back** 64 units to 72,739,496 and the detector found a crossing. Sixty-three integer starting radii between those two were still untested. That makes 72,739,560 the lowest inner radius with a negative answer **in these two logs**.

## How long did that take?

| Scope | Scans | No crossing | Tiles ingested | Engine seconds | Elapsed |
|---|---:|---:|---:|---:|---:|
| May 7 | 60 | 11 | 1,694,011,240 | 18,635.019 | 5 h 36 min 06 s |
| May 8 | 79 | 5 | 2,163,661,936 | 23,847.790 | 7 h 15 min 02 s |
| **Both campaigns** | **139** | **16** | **3,857,673,176** | **42,482.809** | **12 h 51 min 08 s** |
| Within May 8, through row 31 | 31 | 3 | 894,325,263 | 9,855.311 | 2 h 51 min 07 s |

The May 8 clock started at 00:05:21 UTC. The driver recorded `checkpoint_entry_128` next to row 31 at 02:56:28 UTC. There were **48 more scans that day**. Quoting all 12 hours and 51 minutes as the time it took to get that particular answer would charge it for a lot of work I did afterwards.

The two clocks measure different things.

* **Engine seconds** sum each primary profile's `timings_seconds.total`. In the source named by both campaigns the timer [starts at entry to main](https://github.com/buildoak/gaussian-moat-cuda/blob/fc52edce6f48d312220f1f4082fc17dee332be56/tiles-maxxing/cuda-campaign-v2-sqrt-36/apps/campaign_main_cuda.cpp#L2145-L2146) and [stops after the sample files are written, before the profile is written](https://github.com/buildoak/gaussian-moat-cuda/blob/fc52edce6f48d312220f1f4082fc17dee332be56/tiles-maxxing/cuda-campaign-v2-sqrt-36/apps/campaign_main_cuda.cpp#L2652-L2668). This includes CPU work. Separate checker processes and certificate attempts sit outside these sums.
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

Every primary scan reports all active tiles produced and ingested, early exit disabled, no recorded overflow, clean boundary checks without an override, and 512 checked sample reports. For this release I reran the independent CPU checker against all 139 original manifests. It rebuilt and matched **71,168 reports**. Those checks include repeats. Each of the five annuli I scanned twice produced byte-identical sample files, leaving 134 distinct files.

These are historical detector answers for individual annuli. A local sample check cannot rule out an error on another tile or in the way two tiles were joined. A `SPANNING` entry here records the detector's answer. For an actual crossing you can check point by point, see [the separate path evidence](../README.md).

The full campaign directories are outside this compact release. With local copies of both originals you can compare all source hashes and row fields, then optionally rebuild every sampled report using the [CPU checker](../../../verification).

```sh
python3 -B paper/evidence/search-cost/verify.py --originals "$MAY7_DIR" "$MAY8_DIR"
python3 -B paper/evidence/search-cost/verify.py --originals "$MAY7_DIR" "$MAY8_DIR" \
  --checker build/verify/tile_sample_check
```

Each directory should contain its own `summary.tsv`, `GENERATOR.txt`, `DONE`, `driver.log`, `profiles`, `bz` and `samples`. The hashes let a reader with those files check the extraction. By themselves they cannot authenticate a historical clock.
