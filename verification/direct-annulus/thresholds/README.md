# Move the outer circle by one unit

Put a circle of radius 80,000,000 about the origin. We give you a walk which begins at a Gaussian prime just outside the circle. At the other end of the [list](../../../paper/evidence/witnesses/k36-r80000000-w15782.json) take one more jump, one unit to the left and five up. You are now at

$$
(6{,}707{,}370,\ 79{,}734{,}161).
$$

You can get within six units of the circle of radius 80,015,787. You miss the next one. This is easily checked. **How do we know that somebody else cannot reach it?**

[Move the circle](index.html) and watch the beginning of the finishing band. Choose one of the three walks. The last prime stays exactly where it was. The [six comparisons](radii.tsv) use integers. From this directory, run `python3 -B radii.py` to compare them with the walks and scan records, then `node test-radii.cjs` to exercise the controls.

## What the two calculations tell us

| $K$ | Fixed inner radius | Walk on primes | Jumps | Reached outer collar | Next outer radius | Outer radius of the wider CPU scan |
|---|---:|---|---:|---:|---:|---:|
| 36 | 80,000,000 | [one further jump](../../../formal/paths/Calibration.lean) | 10,332 | 80,015,787 | 80,015,788 | [80,015,790](../evidence/high.json) |
| 36 | 72,739,560 | [lower.json](lower.json) | 36,305 | 72,772,312 | 72,772,313 | [72,772,328](../evidence/lower.json) |
| 40 | 855,000,001 | [k40.json](k40.json) | 307,611 | 855,208,013 | 855,208,014 | [855,262,145](../evidence/k40.json) |

Each list starts in the inner collar. The entire walk stays in the annulus of the fifth column. The end is the farthest point on the list. Let its squared distance from zero be $M$.

The [separate CPU calculation](../) takes **all** the starting sites in the inner collar. In fact it allows some composites as well as the primes. It reports precisely the same maximum $M$ in the wider annulus in the last column. This is where the computational upper bound enters.

At outer radius $R$, we need a norm of at least

$$
L(R) = R^2+K-\lfloor\sqrt{4 K R^2}\rfloor.
$$

Write $T=\lfloor\sqrt{M}+\sqrt{K}\rfloor$. Our endpoint meets the collar at $T$. At $T+1$ we would need a norm **greater** than the recorded maximum. Every walk in the smaller annulus would also have been available in the wider one. Thus, given the bound reported by the CPU, no walk reaches the next collar. [Thresholds.lean](../../../formal/paths/Thresholds.lean) gives the implications for all three rows. [Endpoints.lean](../../../formal/paths/Endpoints.lean) joins them to the actual endpoints. To supply the walks, follow the [three applications](../../../formal/paths/README.md#put-the-walk-and-the-bound-together).

This changes one radius only. Moving *both* circles changes the set of starting primes. And all three walks start far from zero.

## Try the positive checks

Run these commands in this directory with Python 3.10 or later.

```sh
python3 -B check.py --case high
python3 -B test_thresholds.py -v
python3 -B check.py
```

[check.py](check.py) verifies the file digest and reconstructs the extra jump for the first row. It tests the coordinates, primality, every squared jump, the two collar conditions and distinctness. It tests off-axis norms using the first twelve prime bases through 37. All are below $2^{60}$, within [Sorenson and Webster's bound, Theorem 1.1](https://arxiv.org/pdf/1509.00864#page=2). For a point on the axis the prime coordinate must be 3 modulo 4. Only after checking a walk does the program open the corresponding scan record and compare the maximum.

With the executable built as in [verification](../../), run `python3 -B check.py --native /path/to/span_cert_check`. For each walk the C++ checker must accept its coordinates and then reject them when only the outer radius increases by one. The rejection shows that *this particular walk* falls short. To repeat all the work which excludes *every* walk, see the [full sweep instructions](../README.md#repeat-a-full-sweep).

## Recover the longer walks

Start at the most distant point reported by the CPU. Check it for primality. From there, find every adjacent prime in the annulus of norm at most $M$. Next examine the nearest to the origin of all the primes waiting to be examined. Remember where each came from. When we reach the inner collar, the links back to the starting point give the walk in the order we want.

The search is free to reverse course. Of the 307,611 jumps in the third row, 129,317 go inwards. The method promises no shortest path. It needs only one path to the reported point. The bound $M$ limits this search for a witness. It plays no part in checking primality or the jumps.

Use a C++17 compiler with 128-bit integers. Work in a fresh directory for the output. The second search can take several minutes and a few hundred MiB. The search stops with an error if the space set aside for it runs out.

```sh
work=$(mktemp -d)
c++ -std=c++17 -O3 -Wall -Wextra walk.cpp -o "$work/walk"
"$work/walk" lower > "$work/lower.json" && cmp lower.json "$work/lower.json"
"$work/walk" k40 > "$work/k40.json" && cmp k40.json "$work/k40.json"
```

[walk.cpp](walk.cpp) proposes paths. [check.py](check.py) and [span_cert_check](../../src/span_cert_check.cpp) read the coordinates independently. For a check using prime certificates in Lean, see [the formal proofs](../../../formal/paths/README.md).

## Keep the width fixed instead

Start the backwards search at the same prime as in the second row. This time continue until you get within six units of the circle of radius 72,739,432. This is the `translate` case in [walk.cpp](walk.cpp). The longer list gives 113 crossings at width 32,768. Combined with the bound from the very same CPU scan, it [settles all the gaps between rows 32 and 31](../../../paper/evidence/search-cost/) of the May 8 search.
