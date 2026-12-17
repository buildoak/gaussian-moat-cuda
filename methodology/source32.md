# Counting a component with overlapping tiles

Try to get two numbers from [Tsuchimura's §4](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf). With jumps of length at most $\sqrt{32}$, which prime is farthest from the origin in its component? How many primes are in that component in one closed octant?

This is a **source-origin** experiment on one full shell. The ordinary reports tell us who is connected to whom. To count, we need to know whose job it is to count each point. The experiment supplies an extra record to the side of each 256-byte report. It does not change any of its bytes.

## First, a small disk

The optimized sieve starts outside radius 100. Put the inner circle at 101. Count all folded primes for which

$$
a^2+b^2 \le 101^2+32+\lfloor\sqrt{128\cdot101^2}\rfloor.
$$

Of these, 634 are strictly inside radius 101 and 59 in the inner collar. Enumerate all 693 by trial division, using the axial prime rule and including $1+i$, and do an ordinary search from zero. All are reachable. This last fact is essential. It gives a **source bit** to each of these particular 59 points. A different starting radius or jump would require a fresh check.

Every point of a shell component containing one of the 59 can therefore be reached from zero. In the opposite direction, take the last entry into the shell of a walk from zero. It lands in that same list of 59. This argument assumes the walk cannot have been outside the outer circle. If the shell separates its two collars, a first exit on the far side is impossible. For a positive control we can still count the component in the disk truncated at the chosen outer radius. There is no conclusion about what happens outside it.

Count the union of all source components once in the shell and add 634. Do not add the origin. The two pieces are disjoint even at radius 101. Fold by signs and permutation as in the paper so that $0\le a\le b$.

## Who counts a shared prime?

Assign $(a,b)$ to tile $(\lfloor a/256\rfloor,\lfloor b/256\rfloor)$. That tile exists because its closed proper square contains the point. All the other squares can use it to find connections. Only the owner adds one to a counter. A point on four corners gets precisely one vote.

Within a tile, attach to each visible local group the number of points it owns and the largest norm it owns, with coordinates to break ties. Some groups own no points at all. Keep their connections. Count all owned sites also in a separate total, including the sites with no label. Such an unlabelled component has neither a radial mark nor a point in a face strip. It cannot be part of a source component. Indeed, the first step leaving it would either have to reach a strip, or stay in the tile halo and join two distinct local components. Both are impossible by construction.

## How to keep it counted once

Alongside the ordinary compositor, start one node per visible local group. Attach its count and maximum once, regardless of the number of ports which name it. Mark a source only on the authority of the checked prefix. Join the same ordered ports across shared faces. When two **different** components are joined, add their counts, take the greater maximum and disjoin their source and outer bits. A second bridge between nodes already joined changes nothing. A component touching no remaining edge to the future can be retired once, including groups with a mark and no ports. Preserve neutral components as long as they can receive a source signal. This is an ordinary column frontier with a sum and a maximum.

After any prefix the count on a live root is the number of points assigned to the processed tiles of that root. A site in two halos can join two components at a later step but is counted in at most one of them. On retirement no future tile can connect to the component, by the same shared-face argument as in §4 of the paper. Adding the retired source counts and taking their maximum therefore gives the desired two statistics. Independently compare the source/outer contact bit with the ordinary verdict and the sum over all owners with the number of primes in the annulus.

## Two primes on one farm

Why count a group just once, however many ports name it? Here is a [case you can check](../verification/source32/turn/) for squared jump 34. The owner of the square to my left tells me he can get between ports 4, 5, 10, 11 and 13, and owns 836 primes in the group. Here is my side of the fence.

| Port | 4 | 5 | 10 | 11 | 13 |
|---|---:|---:|---:|---:|---:|
| My group | 17 | 17 | 25 | 29 | 28 |
| Number of primes I own in that group | 249 | 249 | 20 | 23 | 180 |

Count once per port and we have 1,557 primes between us. Count once per group and we have 1,308. So how do I know which is right? Take the two squares with their margins, pool all the primes, and do a search directly on the points. I get 1,317.

Nine are owned by the tile just below my neighbour's square. We can step on those primes. Neither of us gets to count them.

## What changes at 34

The small disk stays the same. In the inner collar a sixtieth prime appears at $(28,103)$. It is a jump of squared length ten from $(27,100)$, one of the original 59. [Source34](../formal/TileOp/Source34.lean) proves the 694 routes out of the origin and the single initial label.

The norm at the other end can need 50 bits. In the earlier layout, the 16 bits left for the coordinates within a square would have put us two bits over budget. Try [this pair](../verification/source32/wrap/) with a 48-bit field. An extra step away from the origin makes the number smaller.

All prime norms in this annulus are congruent to one modulo four. Check that, store the quotient on division by four and restore the last two bits on reading. [PackedPeak](../formal/TileOp/PackedPeak.lean) proves that unsigned comparison still selects the farthest point. The slot for a group with no owned points remains zero.

## What a measurement tells us

The count output carries `DIAGNOSTIC_NON_CLAIM`. In the [32 experiment](../paper/evidence/source32/) the result agrees with Tsuchimura. It also agrees with a [second program](../verification/whole32/) which never reads a TileOp. The [CPU check](../verification/source32/CHECKER.md) for each experiment rebuilds the local counts and maxima on the sampled squares. A check of the ordinary crossing bit alone would miss an error involving a duplicated weight, an owner or a maximum.

Each calculation concerns a single shell with its own checked finite prefix. We cannot start a second shell by stamping a source bit on every inner prime. See the [separate band protocol](source-propagation-band-stitching.md) for what it would take to pass that information along.
