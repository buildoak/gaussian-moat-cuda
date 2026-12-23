# What did the report forget?

[History](README.md) · December 2026

At K = 34 the first computer found the farthest prime before the second had sent a single answer. Even after one exchange, a count of the reachable primes came out short by 667,933,670.

Where were they? Most were on the **first** computer.

## One missing vote

A shared prime is supposed to appear on both sheets. To count it exactly once we give it one owner, the tile containing the point when each coordinate is divided by 256 and rounded down. Add weights only when **different** groups join. Carry the farthest point too.

The census at `b44a789` added this information alongside the ordinary report. Try one K = 32 tile.

```sh
python3 -B paper/evidence/source32/one.py
```

Tile (0, 6) owns 5,644 primes. The labelled groups own zero and 5,643. The missing prime is (242, 1655). Its closest neighbour costs 34 squared units. The tile counts the isolated prime but the collector has no use for its label when tracing the origin component. See [the ownership rule](../paper/evidence/source32/).

Counting from zero needs a starting argument. At radius 101 the small disk and collar supply 634 interior primes and 59 accessible starts for K = 32. Adding 634 to the reachable shell count gives 103,711,268,594 primes in one octant. A [separate CPU computation](../verification/whole32/) agrees.

## A million meetings on one line

`fffa720` extended the census to K = 34. The [first full measurement](../paper/evidence/source34/measurements/runs.csv) records 6,712,781,530,440 reachable primes. The later two-device experiment in [§6.3](../paper/editions/06-results-performance.md) cut the disk at x = 5,419,264 and matched 1,329,392 ports. The left side alone contained the farthest prime (3,587,889, 24,023,000). Only one group at the cut had a starting mark.

In the graph of the two summaries, measure distance in crossings of the cut. Count the primes in groups at distance zero and one. Then allow every return.

```sh
python3 -B - <<'PY'
import json
from pathlib import Path
root = Path("paper/evidence/connectivity/split34")
r = json.loads((root / "recovery.json").read_text())
counts = {int(d): n for d,n in r["primes_by_distance"].items()}
once = r["strict_prefix"] + counts[0] + counts[1]
total = r["strict_prefix"] + sum(counts.values())
assert total == r["total_reached"]
print(once, total, total - once)
print(sum(n for d,n in counts.items() if d >= 2 and d % 2 == 0))
print(max(counts), counts[max(counts)])
PY
```

Expect 6,712,113,596,770 on one passage and 6,712,781,530,440 with all the returns. Of the difference, **632,553,411** belong to the left half. The last seven votes need fourteen changes of side. Follow [one chain](../paper/evidence/connectivity/split34/chain.json) or inspect the [joined record](../paper/evidence/connectivity/split34/joined.json). The arithmetic trusts the saved distance classes. The two full calculations remain measurements with assumptions about the local counts and joins.

## Change the question once more

We can forget the interior of a tile when asking which contacts connect. What if we want the shortest walk, or let a walk leave a ring and come back?

```sh
python3 -B paper/evidence/components/check.py
```

For the six-unit ring at 80 million and width 15,636, look for 203 starts that cross and 569 more that require an inward detour. At 15,637 only 51 starts cross within the ring. The [two-component experiment](../paper/evidence/components/) checks the recorded arithmetic. It gives the search program separately.

The impala in the [two small fields](rectangles.md) needed to change sheets three times. We kept the connections in both directions for the same reason at a cut with more than a million contacts. To ask how many jumps the journey takes, [put a price on a visit to one particular prime](../paper/evidence/bridge/).

[Back to the history](README.md) · [Read Paper I](../paper/manuscript.pdf) · [How the research was done](../research-process/)
