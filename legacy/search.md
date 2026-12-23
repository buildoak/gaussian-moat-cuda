# Where should we put the circles?

[History](README.md) · May 2026

Take the circle at 80,015,790. We got a crossing. We also got a negative. Which answer should we keep?

First look at the other circle.

## The same number at opposite ends

In the [voided April sweep](docs-cuda-v1/supportive/2026-04-23-hard-negative-sweep-postmortem.md), `80,015,790` was the **inner** radius. The outer one was 80,023,982. The intended test began at 80,000,000 and **ended** at 80,015,790. The correction at `116fddc` explains the wrong input. Even the intended test allows a start anywhere in the inner collar. The old description of this as origin reachability goes too far.

A similar confusion spoiled the first K = 34 comparison with Tsuchimura. He had bounded what we can reach from zero. We [started a ring at that bound](../reference/archive/campaign-ledgers/sqrt34-gate-feasibility.md) and found crossings. See `9da3b15`. A second [comparison at K = 38](../reference/archive/campaign-ledgers/k38-k40-correctness-audit-2026-05-04.md) mixed a moving annulus with a fixed starting circle. To ask whether a longer jump helps, keep the geometry fixed.

## Move both circles

With a jump of six, keep the width at 32,768. Read lines 47–49 for 7 May in [the search log](../paper/evidence/search-cost/runs.csv).

```sh
python3 -B - <<'PY'
import csv
with open("paper/evidence/search-cost/runs.csv") as f:
    for r in csv.DictReader(f):
        if r["date"] == "2026-05-07" and 47 <= int(r["row"]) <= 49:
            print(r["r_inner"], r["width"], r["verdict"])
PY
python3 -B paper/evidence/search-cost/verify.py
```

Expect `SPANNING` at 73,000,000, `MOAT` at 72,875,000 and `SPANNING` at 72,625,000. Across both days the checker totals 139 scans, 16 negative readings and 134 distinct annuli. The profiles left their build revision unknown. The generators named `fc52edc`. `e4c1c86` records the refinement in `reference/k36-lowest-moat-refinement-20260508.md`.

A binary search in position could skip the middle answer. The lowest negative in those logs began at 72,739,560, with 63 unexplored positions between it and the neighbouring positive. The [December investigation](../paper/evidence/search-cost/) used a longer walk and a separate CPU bound to settle that local gap. No global first position follows.

## What did the clock tell us at √40?

At width 262,144 and radius 855,000,000 the scan timed out. A prime in a boundary interval would have disqualified the run anyway. Moving both radii out by one gave clean [external boundary checks](../paper/evidence/summaries/k40-r855000001-w262144.bz.txt). The May program needed an override for non-square K. It read the whole ring and returned a negative. See `49556e6` and the [May record](../reference/archive/campaign-ledgers/k40-w524288-fine-and-855000001-audit-20260516.md). The [December repeat](../paper/evidence/tested-source/rows.csv) applied the integer checks in the program itself.

There is a second, particularly instructive pair at 840 million.

```sh
python3 -B - <<'PY'
import csv
for name in ("timeout", "late"):
    with open("paper/evidence/summaries/" + name + ".tsv") as f:
        r = next(csv.DictReader(f, delimiter="\t"))
        print(r["width"], r["elapsed_s"], r["verdict"] or "no verdict")
PY
```

Expect `786432 7200 no verdict` and `720896 71494 SPANNING`. The second run found something after nearly twenty hours. It was a **different width** and ended early. Neither row settles the wider case. A detector reading alone cannot supply a coordinate path.

`1dc2fd5` preserves the [May ledger](../reference/cuda-band-results-ledger.md). `3b02932` added the historical map at `reference/ub-static-annulus-map.html`. For the distinction between selecting an experiment and checking its answer, read [§6.1](../paper/editions/06-results-performance.md).

[Next · Stop the calculation and try to start it again](continuation.md)
