# The day a moat became a candidate

[History](README.md) · 20 March 2026

One of the most consequential changes to the program fitted on a line.

```diff
-    pub moat_found: bool,
+    pub candidate_found: bool,
```

Give the impala a long, narrow strip of the plane. Try every allowable jump between the primes in it. If the impala gets to the far end, you can draw that same walk on a map of the whole plane.

What can you draw if it gets stuck?

## Widen the strip

The first Python probe, `0109fbe`, tracked the component of the origin in successive slices near an axis. `fdfa42b` put several strips beside one another and allowed routes between them. At K = 10 each strip had width seven. Read the answers saved by `prototype/multi_strip_probe.py`.

```sh
rev=$(python3 legacy/resolve.py fdfa42b) &&
git show "$rev:prototype/multistrip_data.json" |
python3 -B -c 'import json, sys
for row in json.load(sys.stdin)["k10"]:
    print(row["n_strips"], row["moat_r"])'
```

| Adjacent strips | 1 | 5 | 10 | 20 | 50 | 100 | 200 | 350 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Reported radius | 36 | 204 | 228 | 532 | 968 | 992 | 992 | 992 |

With one strip we would have stopped looking at 36. Even three identical readings at 992 tell us only about the windows tried. The impala can leave through the side, go round the obstruction and come back in. The table reproduces the recorded readings. It does not validate the old search.

## Change the verdict

The Rust pipeline at `bcdc2a7` composed tiles and asked whether the origin component still touched the far face. See what changed at `836ead7`.

```sh
rev=$(python3 legacy/resolve.py 836ead7) &&
git show --format= "$rev" -- tile-probe/src/probe.rs tile-probe/src/main.rs |
grep -E '^[+-].*(pub .*found:|assert!\(result\.|Result: CANDIDATE)'
```

The new field shows up in both the result and its test. The printed answer becomes `CANDIDATE`. The search has found a place to investigate.

The same distinction explains why [§4 of Paper I](../paper/editions/04-correctness.md) needs coverage. To get past the outer circle from inside, a walk must cross the band. We need to account for every way it might do that, including a jump between computational tiles.

[Next · Compare separate probes with a joined strip](stripes.md)
