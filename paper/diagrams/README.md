# Data and checks for the drawings

The SVG files in the adjacent directory are inputs to the document build. To repeat the twelve drawing programs and their small checks, use Python 3.12 with the standard library and assertions enabled. From the directory containing this file run

```sh
python3 -B grid.py
python3 -B halo.py
python3 -B coverage.py
python3 -B verify_gates.py data
python3 -B detour.py
python3 -B width.py
python3 -B changes.py
python3 -B neighborhood.py
python3 -B island.py
python3 -B witness.py
python3 -B inward.py
python3 -B placement.py
```

The first three enumerate small Gaussian-prime examples directly. The detour, width, verification and witness scripts check the local data and draw the graph for the compulsory excursion, the survival curves, the last merger and the two walks. The checks distinguish geometric containment, jump coverage and connectivity. The two walk files are coordinates in the closed octant. The steps in the last diagram are taken from those files. The chain of 812 pieces is schematic.

The drawing for §6.5.6 combines a route to scale with a schematic. The program `inward.py` tests all 112 possible landings from U. It checks the primes and lengths of all 9,297 jumps to the first finish, including 9,282 from `A.xy`. The program `placement.py` checks the schematic of the last entry and calculates the two integer intervals in §7.5 from the recorded extrema. For the full components, see [the enumeration and checks](../evidence/components/README.md).

## Joining the reports in Figure 19

Run `python3 -B join.py`. The example enumerates the two surveys and builds their labels independently. It uses the ordering in §3.2.3. Only the resulting lists and marks enter the join. It also gives the pair of neighbours in §3.4. The script does not pack the full record or run the GPU program.

## Checking the example after Lemma 8

Run `python3 -B portless.py`. It counts the components in each of the two small annuli before testing how close the four primes come to a tile face.

## Data

* `gates.csv`, `gates.log`, `last.csv` and `rounds.csv` record the three local exit checks, the route, the last three groups at the cut and all distances at the cut at K = 34.
* `survival.tsv` gives the 15,778 integer widths. The two component columns use different graphs. `crossing_components` uses the requested width. `components_in_wide_graph` counts the successful groups in the widest graph. A dash marks an unmeasured finish count. NA indicates that there is no crossing.
* `meeting.xy` gives the connecting walk at width 6,163. `A.xy` and `B.xy` are the witnesses at 15,787. `required-edges.tsv` and `required-interior.tsv` list the shared jumps and primes, omitting the finish from the latter. The list of compulsory jumps is undirected.
* `deletions.tsv` records the calculated maximum after each deletion. Its flag describes spot checks made by the first calculation. `flood.tsv` records the later exhaustive set of 2,423 deletion searches. `proof.log` gives the component counts from the full graph check.
* `campaign.csv` records the additional GPU scans. `comparison.json` gives the matched timings. Engine seconds on the two halves of the K34 scan include local assembly. Do not sum them as elapsed time.

Rechecking the intersections and the consequences of these thresholds does not repeat the enumeration of either large component. The full graph and the global count of successful starts are essential to the conclusion. See §§6.5, D.8 and D.9.

## The search and the island

The six rows in `neighborhood.py` show the 8 May 2026 trials in order of radius. Pass the path of `paper/evidence/search-cost/runs.csv` in the research repository as an optional argument to compare all six rows with the originals.

The folder `data/island` contains the original crossing walk for `edge36-w65536` and three files from `verification/island`. The script `island.py` checks the start, finish, radii, distinct points, lengths of jumps, reflection arithmetic and margins of the rectangle. It plots the crossing and the enclosing cut at the same scale, reducing detail for print. The cut encloses more than the primes in the component. Only the census supplies the exact count. The drawing script does not replicate either the primality tests or the graph search.
