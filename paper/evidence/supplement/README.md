# Where did the first prime come from?

Look at the first three points of the [island walk](../../../verification/island/). We can check every one of its 62,635 jumps and still have no idea how to reach the first point from zero. The calculation with [the outline](../../../verification/island/island.cut) settles that question separately.

## Check the receipts

From the repository root, with Python 3.10 or later and its standard library, run

```sh
python3 -B paper/evidence/supplement/verify.py
python3 -B paper/evidence/supplement/verify.py --walks
```

The first command checks the file hashes and compares the 12 completed audit records with the saved walks and samples. It also checks the four inputs of the [island diagram](../../diagrams/island.py). The second also runs the [coordinate checker](../../../verification/direct-walk/verify.py) on the three walks below. It tests primality, both collars, distinctness and every jump. Neither command regenerates the sampled tiles or repeats a scan.

| Row in the completed probe | Inner radius | Width | What can I check? |
|---|---:|---:|---|
| `cal36-w15787` | 80,000,000 | 15,787 | [10,333 points](measurements/7eb6325923b75da11f741035675e2e62e7665e014e03aba7bd8ef1465bc16389.path.gz) |
| `cal36-w15788` | 80,000,000 | 15,788 | [512 sampled reports](measurements/3e4c9f7a659ec2d657e7cdbce1e76f7855d9a49822d0c4382d325f64dc36ba82.samples.gz) |
| `edge36-w32768` | 66,869,528 | 32,768 | [42,908 points](measurements/a3952f22de7cd0d5a42427bb5037976f2b9f9cdc85529c8c1754ffbca2842146.path.gz) |
| `edge36-w65536` | 66,869,528 | 65,536 | [62,636 points](measurements/85c874da5c9fa858aa7765d1335bc46bb5694134ff5b63be66b8ff390b389779.path.gz) |

All four use jumps of at most six. The long island walk is byte for byte the [file used to draw it](../../diagrams/data/island/crossing.json.gz). Compare [two other routes to the calibration endpoint](../../diagrams/witness.py) with the 10,333 points here. Different walks can end at the same prime.

## Why are there two entries at 15,788?

Read [the process table](measurements/probe.csv) in order. Both attempts ran on an RTX 4090. In `probe-start` (build `9380e08`) six walks passed. The host memory guard stopped the trace at 15,788 without a verdict. Four widths never started.

In `probe` (build `29c7f31`) a detector went first. Only a positive triggered a second process to recover the walk. At 15,787 we got the same coordinates as on the first attempt. At 15,788 the detector consumed all 15,450,740 reports and recorded no crossing. The sample can test individual reports. The negative still depends on the whole scan. See [the independent sweep](../../../verification/direct-annulus/) for a different calculation covering these widths.

[The completed audits](measurements/runs.csv) give the time of the graded process alone. Count both processes when timing a detector followed by a trace. Each graded process has a sample of 512 reports. [Coverage](measurements/coverage.csv) groups them by selection rule.

These are historical probes, separate from the [Paper I measurement inventory](../release/) and from the [CPU walks](../../../verification/direct-walk/). The source snapshot is `267ab1f`. It preserved results from the two earlier builds. From its `paper/evidence/release/measurements/` directory we retained the `probe-start` and `probe` objects of [records.json](measurements/records.json), their rows in the two summary tables, the complete process table and the associated compressed files. The [local inventory](measurements/SHA256SUMS) covers this selection. The long filenames give the SHA-256 of the uncompressed bytes.

## The other sweeps

Compare the [origin walks](../../../verification/origin-walk/) with [the result at $K=34$](sweeps/tip34.json) and [the wider result at $K=36$](sweeps/wide36.json). At $K=36$ the [narrower search](sweeps/tip36.json) reached the opposite collar. The wider one had [24 pieces](sweeps/wide36.manifest.json). Its [saved contacts](sweeps/wide36-cuts.tar.xz) let us repeat the joins in [both directions](sweeps/wide36.ends.json). The interiors of those pieces still depend on the scans. The [two starting points](sweeps/below.json) were also recorded in the separate outside check.

The [65,536-wide CPU sweep](sweeps/edge65536.json) admits some composite landing sites. Its [execution record](sweeps/edge65536.manifest.json) identifies the source and binary. A crossing in that graph alone would leave the question open. This is why we kept the prime walks. At $K=40$, the two modified calculations ask about [removing one jump](sweeps/one-jump.json) and [ignoring two possible finishes](sweeps/except-two.json).

The [sweep files](sweeps/SHA256SUMS) come from `verification/direct-annulus/evidence/` at the same snapshot, except for `verification/compare-curves/below.json`. The drawings come from `paper/figures/`. The four stand-alone exercises in [exercises](exercises/) were the corresponding `paper/evidence/<name>/index.html` files. Open a local copy in a browser.

## Historical checks

The files above work in a source snapshot. For the older checkers you also need Git with [the archived revision](../../../legacy/). From the repository root, inspect a file by its original path.

```sh
rev=$(python3 legacy/resolve.py 267ab1f) &&
git show "$rev:formal/TileOp/Island.lean"
```

| Question | Path at that revision |
|---|---|
| How do we decode the jumps? Why does the example with 11 work? | `formal/TileOp/FromOne.lean`, `formal/TileOp/Eleven.lean` |
| How many shortest detours are there? | `formal/bypass/README.md`, `paper/figures/build-change.mjs` |
| Why do the two six-unit starting points matter? | `formal/TileOp/Guest.lean`, `verification/compare-curves/README.md` under “Outside” |
| Can I reach the neighbouring prime near J? | `formal/neighbor/README.md` |
| How does the outline separate the primes? | `formal/TileOp/Island.lean`, `formal/TileOp/IslandCheck.lean`, `formal/island/README.md`, `formal/island/shore/README.md` |
| Which sites belong to this island? | `formal/TileOp/IslandCount.lean`, `formal/TileOp/Puncture.lean`, `formal/adjacent/README.md`, `formal/paths/README.md` |

For the old CPU checkers, keep the matching code and data together. This example uses a fresh directory, a POSIX shell, `tar`, `patch`, Python and a C++17 compiler with 128-bit integers.

```sh
rev=$(python3 legacy/resolve.py 267ab1f) &&
work=$(mktemp -d) &&
git archive -o "$work/source.tar" "$rev" verification/direct-annulus verification/direct-walk &&
tar -xf "$work/source.tar" -C "$work" &&
(cd "$work/verification/direct-annulus" &&
 python3 -B tips.py --k 34 --match-tip &&
 python3 -B tips.py --k 36 &&
 python3 -B wide36.py --python)
```

The last command independently joins the 24 pieces. The same archived directory contains `edge_replay.py` and `except_two.py` for the modified $K=40$ joins. See its README for the longer calculations and the original execution assumptions.
