# The 113th port in the K = 40 scan

Suppose we had allowed just 112 entries across the four port lists of a tile. Exactly one of the 2,689,814,835 reports in the last scan of Table 6.2 would have overflowed. Can we find the tile and reconstruct its report without the GPU?

Run the following command at the repository root on macOS or Linux with Python 3.10 or later. It uses the standard library and the files in this repository. Leave assertions enabled.

```sh
python3 -B paper/evidence/reports/check.py
```

## Reconstructing the report

The [full histogram](../release/measurements/records.json) counts reports by the number of entries. In the December scan at K = 40, adding the frequencies above 96 gives 99,795. Adding those above 112 gives one. The sample includes the report from column 1,688,645, row 2,882,105.

[occupancy.py](occupancy.py) enumerates the primes in that tile and its margin, joins them by the permitted jumps and starts afresh in each of the four strips. It finds 26, 29, 32 and 26 ports. The prime at (254, 261) relative to the tile corner comes last on both the top and the right. Look for entries 55 and 113. The saved report gives both the label 64.

To see these entries and the four other maximum-length reports in Table D.4, run the first command below. The second tries all 129 displacements in the one-unit experiment of §C.4.

```sh
python3 -B paper/evidence/reports/occupancy.py
python3 -B paper/evidence/reports/one.py
```

The five reports lie wholly inside the annulus and away from the axes and diagonal. We compare the partitions they give, allowing the names of the groups to change. The primality test uses the first twelve prime bases within the range of [Sorenson and Webster, Theorem 1.1](https://arxiv.org/pdf/1509.00864#page=2). Rebuilding one report per annulus leaves the frequencies dependent on the original scans.

## Follow the numbers

[check.py](check.py) also checks the calibration path, the [May search](../search-cost/), the six [K = 32 scans](../k32-coverage/) in Table D.5 and the two December timings in Table D.6. For the last comparison it counts the little disk directly and checks all 58 jumps round the inner collar.

The [whole disk](../../../verification/whole32/) has 138,994,660,740 primes in the octant. Take away the 634 strictly inside radius 101. Divide the remainder by the median engine seconds after each warm-up. This gives 272.23 million distinct shell primes per second for crossing alone and 246.84 million with the [extra table](../source32/). Each prime counts once, however many tiles contain it.

At K = 40 the [independent CPU search](../../../verification/direct-annulus/) gives us an upper bound on the number of primes. Dividing the number of bits sent by this upper bound gives a lower bound on the cost per prime.

These checks use the archived times, counts and outcomes. The [December program records](../tested-source/) identify the sources and executable digests for the runs in Tables 6.2 and D.6. The coordinate certificate by itself identifies the walk, with no reference to a run. None of these checks repeats the large scans.

[Check the five landings from §C.4 in Lean](../../../formal/paths/README.md#why-move-both-circles-by-one).
