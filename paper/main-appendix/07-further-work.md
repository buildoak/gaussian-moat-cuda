---
header-includes:
  - '\usepackage{needspace}'
  - '\clubpenalty=10000'
  - '\widowpenalty=10000'
  - '\setlength{\parskip}{2pt plus 1pt}'
---

# 7. Further work

The question I would go back to is what we lose when we throw out the coordinates. We can already answer one question about billions of tiles without keeping them. Can we change the question, or change the scale, and get away with keeping as little?

## 7.1. Larger jump limits

For the full Gaussian-prime graph the next interesting squared jump after 40 is 50 (§4.6). There is an amusing computational consequence. We can carry an origin bound over to nine more jump limits for free. We could waste a great deal of time rediscovering that fact by moving the collars.

Increasing $K$ also changes the local problem. The tile collar $C=\lfloor\sqrt K\rfloor$ grows in steps, enlarging the $(S+1+2C)^2$ lattice positions in a halo. The jump-offset table also gains possible neighbours, increasing the connectivity work per occupied position. More edges can merge formerly separate groups, however, so group and port counts need not increase monotonically with $K$.

A larger-$K$ configuration therefore needs a fresh assessment of temporary storage, interface occupancy, arithmetic bounds and kernel indexing. Smaller tiles reduce each job's working set but increase the number of jobs and repeated halo work. Larger buffers or reports relax capacities at a cost in memory and data movement. These choices should follow bounded capacity measurements and complete comparisons against an independent reference before a large campaign. Section 6 includes a local example at $K=50$. The large scans stop at 40. Their rates and capacity records give no assurance that the larger computation would fit.

## 7.2. Multi-GPU and distributed execution

Tile production is a natural unit of distribution: each job uses its own coordinates and common fixed inputs, without another tile's result. A first implementation could assign batches to several GPUs or hosts and return their reports to one collector. That collector would restore tile identities and the complete-column, increasing-row order required by §3.5. Unequal device speeds and job costs require load balancing and bounded buffering; a late batch must not cause the collector to skip a column.

The remaining limit is composition. Its cost is already visible in Appendix D.1, so increasing production capacity can move the bottleneck to collection and host unions. Parallel composition would require a further boundary-partition construction and its own correctness argument. The useful first measurement is end-to-end scaling on a fixed workload, including transfer, reordering and composition. Complete scans and early-positive searches should remain separate comparisons, with reports produced beyond the stopping point accounted for. Independent jobs provide an opportunity for parallelism, not a measured scaling factor.

## 7.3. Continuing across bands—and tracking the origin

A prolonged search could process successive radial bands while retaining the connections needed to continue into the next one. The principle is the same as the column frontier in §4.5: replace the processed interior by its effect on the boundary. An operational checkpoint records where execution stopped and which inputs were used. A mathematical **handoff** records the boundary connectivity established so far. Restarting at the next radius without that handoff starts a different computation.

The handoff needs three things: the contacts through which future work can attach, their partition into components connected through the processed prefix, and the accumulated reach flags of those components. It must retain unmarked components too. A later band may connect one of their contacts to the source and use another to continue; deleting the old connection would lose that route. For a stitched annular test, the flags refer to the global $\mathrm{geo}_I$ and $\mathrm{geo}_O$. Only the first band introduces inner reach, and only the final band introduces outer reach. An interior seam creates neither flag merely by being a local band boundary.

Successive bands must identify the same shared seam, use compatible grid and local-graph definitions, and account for every cross-cut connection. With coordinate contacts, a radial guard of width $\lceil\sqrt K\rceil$ is sufficient to retain possible future neighbours. A TileOp port represents a set of primes, so its carry rule must instead account for that port's geometric support, including valid overhang beyond the cut. Stable contact identities and exact boundary ownership are essential; a tile number or a transient union–find root does not identify an individual connection.

**For individual prime contacts we can give the whole rule.** Let $c\ge\sqrt K$ and take a first cut at $r>\sqrt K$. Give the old disk the circle of radius $r$ itself. Keep the primes with $r-c\le |p|\le r$, their partition by connectivity in the disk and the mark of each class. Add the new band $r<|p|\le R$ with every permitted edge having at least one new endpoint. Join the old classes, propagate the marks and keep the result on $R-c\le |p|\le R$.

Why does this suffice? A jump from an old prime $p$ to a new prime $q$ gives $|p|\ge |q|-\sqrt K>r-c$. Every time a walk goes back into the old disk and comes out again, the first and last old vertices are among the ones we kept. Replace this visit by their saved connection. An initial piece from the origin can be replaced by the mark at its last old vertex. Conversely, every saved connection and mark expands to an actual walk in the disk. We obtain precisely the partition and marks we should have found by doing the whole disk again. This works at every subsequent cut, even when the guards overlap. If no contact has the origin mark, a first exit from the disk is impossible.

**Why keep the ones I cannot get to?** Let the impala jump two units. Stop at radius 16. There are four primes in the octant between radii 14 and 16. I can get to $A=(8,13)$. The other three are connected to one another but I cannot get to any of them.

Just outside the cut is $Q=(1,16)$. It has norm 257. How far out do I have to let the impala go in order to get to it?

![A walk from the one marked contact $A$ to $Q$. The four circles show the old contacts. The route comes back through $(4,15)$ and $(2,15)$, which were already connected at the cut. The red point is $(7,18)$. The small open dots are primes outside the calculation.](../figures/seam.svg){width=100%}

To see why we need the red point or one still farther away, start with eight primes in the octant.
$$
(2,13),\ (1,14),\ (2,15),\ (4,15),\ Q,\ (2,17),\ (5,16),\ (5,18).
$$
Try the twelve possible jumps from each. The only ways out of the list are from $(5,18)$ to $(7,18)$ and $(6,19)$. Their norms are 373 and 397. Reversing the jumps gives the same restriction on entering. The route in the picture works at 373. By folding, going outside the octant cannot improve on this answer.

If we give the impala all four contacts for free, we get to $Q$ from $(1,14)$ the moment $Q$ appears. If we throw out the three unmarked contacts, we never get there. Even keeping them and adding just the new edges, having forgotten their old connections, fails. To get out of the little set $Q,(2,17),(1,14),(2,15)$ we need an edge with **both** ends in the old disk. We have to let the impala go out to $\sqrt{373}$ to get to $\sqrt{257}$.[^seam]

In §6.9 we could seed just one annulus and count all the way to the end. To continue across several annuli, tracking $C_K(0)$ adds a further meaning to the flags: each retained component must record whether it is connected to a **certified origin prefix**. A separate exact near-origin computation can supply this prefix and its links to the TileOp interfaces; the optimized sieve cannot simply be assumed valid at the origin. Subsequent bands inherit source reach through the incoming partition and propagate it through actual local connections. They must never reseed every prime in their own inner collar. Such reseeding would turn an origin question back into the more permissive annular crossing question.

A checked origin-connected path would establish a lower bound on reach. Establishing that the source has no continuation requires complete guarded processing, including all possible attachments across the cut. Locating the exact farthest source prime additionally requires coordinate evidence for retired components; port positions alone cannot supply it. A practical approach is to sweep with compact handoffs, retain the last live handoff, then refine the first band with no surviving source by targeted replay and richer local summaries. Detailed witness history need not be carried through every coarse step, although a radial cut can meet more and more sites as the radius grows. For the vertical cut across a fixed-width octant annulus we have just proved the opposite (§4.7).

We tried a small experiment on 9 June. Take a band beginning at $60\,000\,000$ with $K=36$. Compute it in one go with width $8\,192$. Now cut it in half, stop after $4\,096$ units, and pass what survived the cut to the second calculation. Both gave a crossing. What interested me more was that the two final handoffs had the same canonical digest. A single yes or no could have concealed a lost connection.

On 12 June we ran an origin continuation at $K=26$. By the end of chunk 45, at radius $385\,024$, the source was still alive. The time projection was $38\,101$ seconds against a budget of $14\,000$. The run was stopped for that reason.[^continuation] In particular we had observed the death of neither the source nor our need for a faster program.

Tinsman's construction (§6) takes another route. Its adaptive corridors seek paths from a specified source, and its exclusion test addresses the missing upper bound. For the walks of §6.15 we were told where to start looking. For the searches of §6.16 we were told where to stop. A good test of a continuation program would be to give it neither piece of information. How soon would it know it had finished?

## 7.4. Other finite-range connectivity problems

The reusable object is a local connectivity relation between shared contacts. A first transfer could replace Gaussian primality with reproducibly generated occupied lattice sites, retaining the same finite-range jump rule and asking whether two terminal sets connect. This gives a controlled percolation testbed without first materializing a global graph. Raster connectivity is another candidate: foreground pixels become vertices, with explicitly chosen four- or eight-neighbour adjacency. A bounded engineering use could ask whether two designated regions of a binary geometry connect before a more expensive analysis.

These adaptations require new occupancy and adjacency rules, matching interfaces, terminal marks and checked storage capacities. Arbitrary terminals can also connect inside a portless component, so the annular argument for omitting such a component does not transfer automatically. Dense or fragmented inputs may violate the present allocations. Three-dimensional use would require new interface geometry and coverage arguments, not merely another coordinate in the current record.

I would compare the total time with an efficient streaming union–find or flood fill on the same input, including the cost of generating or decoding the sites. For an application to materials, a connected passage is about all one could hope to infer from this calculation alone. One would still have to do the physics.

## 7.5. One more square

Let me finish with a question to one of the farmers.

Take the walk at eighty million and give it the extra jump to $T$ in §6.5. I now have $10\,333$ primes and $10\,332$ jumps. I can tell you which primes it visits, in order. I can prove that every one of them is prime. I can even tell you that in the piece of land I gave the impala there was no shorter crossing.

I give it one more square and its margin. Same start, same finish. It saves 576 jumps.

What on earth did the farmer in charge of that square put in his report?

Exactly what all the others did. He told us which of his ports were connected and which collars their groups reached. There is nowhere on the form to put 576. To discover the saving we had to go back and look at the primes (Appendix D.4).

I find this quite a satisfactory way of describing what we have built. We can give out all the squares on Monday morning. Nobody has to wait for the impala to arrive. By the time we ask whether it can get across, everybody may have forgotten every prime on their land. And we can still give the right answer.

One does have to be a little careful what one asks.

[^continuation]: See `paper/evidence/continuation/` in the accompanying repository for six diagnostic records, including the matched handoff and the reason for stopping. Neither exercise proves the general continuation procedure.

[^seam]: Try `paper/evidence/seam/`. In `Bands.lean`, `continuation` proves the statement for a succession of cuts with individual coordinate contacts. `BandExample.lean` proves the threshold in the whole plane and the three different failures at this cut. The port handoff used in the June experiment has further obligations.
