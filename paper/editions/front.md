## Abstract {-}

In 2004 Tsuchimura used 38 CPUs at 1.4 GHz\begingroup\renewcommand{\thefootnote}{\fnsymbol{footnote}}\footnote[1]{Each of the 19 machines had two single-core Intel Pentium III CPUs, giving 38 cores (\hyperref[tilesec:2.4]{\S2.4}).}\endgroup{} for about 80 hours to determine how far one could travel from zero among the Gaussian primes in steps of at most $\sqrt{32}$. On one RTX 4090 and its host CPU we recovered his farthest prime and his count of $103\,711\,268\,594$ reachable primes in one octant. Our fixed-radius census took **9.4 minutes**, a **roughly 500-fold difference in elapsed time** between the two systems.

Tsuchimura had parallelised prime generation. Connectivity was the bottleneck.

We show how to divide the connectivity calculation itself into independent jobs. Each job can generate its part of the graph, compute local connectivity and discard the graph before any neighbour has begun. Two neighbours independently find and order the connected groups in their common strip. Our **Tile Operator** reports how these groups connect within each job. We join the reports by matching list entries, without exchanging vertex coordinates or testing any further adjacencies in the original graph.

We ask whether a walk confined to an annulus can come within one jump length of both boundary circles. **We prove that the local and subsequent streaming reductions preserve the answer exactly** and formalise the proof in Lean 4. For the crossing test alone at $\sqrt{32}$, the GPU sent the host $12.23$ GB of tile reports for approximately $139$ billion distinct primes, an average of **0.704 bits per prime**.

For jumps of at most $\sqrt{40}$ we found a separating annulus in May 2026, giving the **upper bound** $|z|<855\,262\,145-\sqrt{40}$ for every point reachable from zero. Tinsman later found the farthest reachable prime at a distance of about $834\,831\,720$. Repeating our scan in December, we covered an estimated 5.45 trillion primes in 8.62 hours. The host processed 688.6 GB of reports as they arrived. Its observed peak resident memory stayed below 449 MiB.

We also use the method to explore the structure of connectivity beyond the reach of zero. With jumps of at most six units we found a walk starting just beyond that limit. We traced its entire component in the plane. **None of its $215\,967\,229$ primes is reachable from zero.** Yet the nearest lies some $23\,615$ units inside the circle through the farthest prime we can reach.
