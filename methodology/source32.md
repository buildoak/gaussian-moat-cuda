# Counting a component with overlapping tiles

For jumps of length at most $\sqrt{32}$, how many Gaussian primes can we reach from zero in the closed octant $0\le a\le b$? Which one is farthest away? [Tsuchimura's §4](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf#page=10) gives both answers. [Paper §6.6](../paper/editions/06-results-performance.md) repeats the calculation with overlapping tiles.

An ordinary 256-byte report records connections and collar marks. To count, we need to know whose job it is to count each prime. We add a [separate table](../tiles-maxxing/cpp-campaign-v2/include/campaign/source32.h) of 1,552 bytes per tile. The ordinary report stays unchanged.

## First, a small disk

The CUDA sieve admits inner radii of 100 or more. Put the inner circle at 101 and the outer circle at 2,823,061. Count all folded primes for which

$$
a^2+b^2 \le 101^2+32+\lfloor\sqrt{128\cdot101^2}\rfloor.
$$

Of these, 634 are strictly inside radius 101 and 59 in the inner collar. Enumerate all 693 by trial division, using the axis rule and including $1+i$, and do an ordinary search from zero. [All are reachable](../formal/TileOp/Source32Data.lean). We can therefore give a **source bit** to each of these particular 59 points. A different starting radius or jump bound would require a fresh check.

Every point of a shell component containing one of the 59 can therefore be reached from zero. Conversely, suppose the shell has no radial crossing. By [§4.6](../paper/editions/04-correctness.md), a walk from zero stays strictly inside the outer circle. For a walk ending in the shell, take its last entry. It lands in that same list of 59. This [last-entry argument](../formal/TileOp/Source32.lean) works even if the walk has previously returned to the little disk. For a positive control we can still count the component inside the truncated disk. There is no conclusion about what happens outside it.

Count the union of all source components once in the shell and add 634. Do not add the origin. The two pieces are disjoint even at radius 101.

## Who counts a shared prime?

Assign $(a,b)$ to tile $(\lfloor a/256\rfloor,\lfloor b/256\rfloor)$. That tile exists because its closed proper square contains the point. Every square whose halo contains it can use it to find connections. Only the owner adds one to a counter. A point on four corners gets precisely one vote.

Within a tile, attach to each retained local group the number of primes it owns and the largest norm it owns, with coordinates to break ties. Keep groups that own no primes. They can still supply connections. Keep a separate total of all owned primes, including those in groups with no retained label.

A group without a retained label has neither a radial mark nor a port. By Lemma 4.8 it cannot leave its tile and is a whole component of the shell graph. Since it contains no start it contributes nothing to the source count. A group with an inner mark and no ports would contribute its full count. This is why we retain such groups even though we can ignore them when testing for a crossing.

## How to keep it counted once

Alongside the ordinary compositor, start one node per retained local group. Attach its count and maximum once, regardless of the number of ports which name it. Mark a source only on the authority of the checked prefix. Join the same ordered ports across shared faces. When two **different** components are joined, add their counts, keep the greater maximum and take the logical OR of each corresponding pair of flags. A second bridge between nodes already joined changes nothing. A component touching no remaining edge to the future can be retired once, including groups with a mark and no ports. Preserve neutral components as long as they can receive a source signal. See the [retirement](../formal/TileOp/Retirement.lean) and [streaming](../formal/TileOp/Streaming.lean) proofs.

After any prefix the count on a live root is the number of primes owned by the processed groups in that component. A site in two halos can join two components at a later step but is counted in at most one of them. On retirement no future tile can connect to the component, by the same shared-face argument as in §4 of the paper. After retiring the last live groups, sum the source counts and take the largest of the recorded norms. Independently compare the source/outer contact bit with the ordinary verdict and the sum over all owners with the number of primes in the annulus.

## What the calculation establishes

For 47,772,405 tiles the [recorded experiment](../paper/evidence/source32/README.md) found one joined group meeting the inner collar and none meeting both. Adding the small disk gives $103\,711\,267\,960+634=103\,711\,268\,594$ reachable primes. The farthest prime in the octant was $(1\,879\,505,2\,106\,442)$.

The count output carries `DIAGNOSTIC_NON_CLAIM`. The [sample checker](../verification/source32/CHECKER.md) reconstructs the counts and maxima on 512 sampled tiles per large run. An error elsewhere could escape this check. A [separate CPU search](../verification/whole32/README.md) over the entire disk agrees on the population, reachable count and farthest prime. It never reads a TileOp.

In [Recorded32.lean](../formal/TileOp/Recorded32.lean), `ReportCount.jobs` checks the tile count. Given two ordinary-prime counts, `ReportCount.traffic` gives the population of 138,994,660,106 annular primes and the sizes of the report arrays. These average about 0.704 bits per prime for the ordinary reports and 4.971 including the extra tables. `Streaming.recorded32` assumes correct reports, ownership summaries and representatives, along with the measured shell count and maximum. It proves the consequence for the origin under those hypotheses.

This calculation concerns a single shell with a checked finite prefix. We cannot start a second shell by stamping a source bit on every inner prime. See the [separate band protocol](source-propagation-band-stitching.md) for what it would take to pass that information along.
