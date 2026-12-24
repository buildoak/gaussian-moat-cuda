# Two crossings at six units

At inner radius 80,000,000 and width 15,636, can a walk from one crossing reach the other if we let it leave the annulus? We traced the two components in the plane. They stay separate.

## Check the saved counts

From this directory in the editable paper sources, run the following command with Python 3.8 or later. It uses the standard library.

```sh
python3 -B check.py
```

The last line should read `PASS`. The [arithmetic check](check.py) reads [the search output](rectangles.log), checks the seed and extremal norms, recomputes the margins and the intervals of inner radii, and compares the crossing components, successful starts and reachable finishes with the [octant scan](../../diagrams/data/survival.tsv) at five widths. It also checks the two one-jump examples at width 12 and the placement count for the [larger island](../../diagrams/data/island/primes.json). It takes the recorded component sizes and fragment counts as inputs.

At width 15,636 the two components contain 772 primes in the inner collar. From 203 of them we can cross within the annulus. The remaining 569 can reach a finish only by going inside the inner circle at some point. For the example $U$ in §6.5.6 the first jump must already take us inside. On the way out, a jump of at most six cannot skip the finishing collar.

## Repeat the search

An independent Astra Pro review supplied the two seeds, one starting prime in each component and the interval argument. We checked the components by a separate [rectangular sieve and graph search](rectangles.cpp). The saved run used GCC 15.2 on Linux. This step visits 393,059,002 lattice sites across two rectangles and uses four threads for sieving. It needs a C++17 compiler with 128-bit integer support and the GNU trailing-zero intrinsic.

```sh
g++ -Wall -Wextra -O3 -std=c++17 -pthread rectangles.cpp -o rectangles
./rectangles > fresh.log
diff -u rectangles.log fresh.log
```

A complete run ends with `BOTH_CHECKS_COMPLETE` and the comparison should print nothing. A failed guard makes the result inconclusive.

The search tests surviving norms with the first twelve prime bases in the deterministic range given in Appendix D.10. From every prime reached, it tries all 112 possible nonzero displacements of length at most six. Neither search comes within six units of a rectangle edge. The two disjoint rectangles therefore contain the two components in full.

Only then do we remove primes outside each annulus. Fragment zero contains the supplied start. In particular, the [walk to F](../../diagrams/data/A.xy) starts in this fragment at width 15,636, although F itself lies outside that annulus. The program searches every remaining fragment, prints any further crossing and checks that together the fragments account for every retained prime.
