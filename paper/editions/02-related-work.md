# 2. Previous methods and the computational challenge

Give the impala jumps of at most six units. How far can it get? Can we give it a fixed jump allowance large enough to travel arbitrarily far?

## 2.1. Reachability, barriers and analytical arguments

The analytical solution of the general problem tells us that every fixed jump allowance has its limit. Where is it? We can search outwards from zero, look for a barrier farther out, or do as Tinsman did and exhibit a walk and a barrier which agree on the very last prime. Each approach tells us something different about the intervening primes.

**Search from the origin.** Begin at $(0,0)$ and make a list of the primes within one jump. From each prime on the list try every permitted jump, adding each new prime once. Even a single loop admits infinitely many walks, but revisiting an already checked prime cannot reveal a new continuation. When the search terminates, no permitted jump leads out of the set we have found. Its farthest point gives the exact reach. At $K=1$ there is no first jump and this point is the origin itself.

**Search for an outer barrier.** Start from a distant cut or band covering every possible arrival from the interior. Presume for the test that every starting prime is connected to the origin. This is a deliberate overestimate. Ask whether any can cross the region beyond. If none can cross, neither can a route from the origin. We obtain an **upper bound** without exploring the interior. A crossing alone gives no lower bound, because its presumed connection to the origin may not exist.

Both [Gethner, Wagon and Wick (§3)](https://doi.org/10.1080/00029890.1998.12004889) and [Tsuchimura (§3.2)](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf#page=8) use origin searches and outer-barrier searches. We shall see how the choice of order, by number of jumps (§2.3) or by distance from the origin (§2.4), determines which primes may safely be forgotten.

**Analytical and probabilistic approaches.** How much can we establish without enumerating the graph? For any fixed jump limit, OpenAI rules out escape by considering divisibility by finitely many primes (§2.2).

[Vardi (1998)](https://empslocal.ex.ac.uk/people/staff/mrwatkin/zeta/vardi2.pdf) replaces primes by random points of comparable density. *Percolation theory* studies when local links in such a random system form an unbounded component. The model predicts where barriers should appear. Whether they occur there among the primes requires a separate argument. In the experiments of [Hammarsten et al. (2020)](https://topology.nipissingu.ca/tp/reprints/v56/tp56001.pdf#page=13), components merged at much the same rate in the models and among the primes as the jump limit increased. The agreement was poorer for the range of jump lengths over which loops persisted.

Another approach estimates the supply of primes in small discs. [Merikoski (2022), reporting joint work in progress with Maynard](https://ems.press/content/serial-article-files/46986?nt=1#page=47), announced routes to infinity when the jump allowance grows with radius.

**What must a search keep?** Prasad preserves connectivity for many jump limits with a single tree. This economy would cost us information if, like Florez and Cárdenas-Avendaño, we wanted a shortest path. Engberg passes on the connections made in one block of the plane before proceeding to the next (§2.5).

**Exact endpoints.** Tinsman exhibits a walk to a particular prime and a barrier which excludes every more distant prime (§2.6). The walk gives a lower bound. The barrier gives a matching upper bound.

Our starting point was the search for an outer barrier. We wanted to be able to put an annulus wherever we pleased and find *all* the groups of primes crossing it. How much of the work of finding these connections could we do in parallel (§2.7)?

## 2.2. OpenAI’s solution of the Gaussian moat problem

A graph may have arbitrarily large components, each of them finite. Consider, for instance, a graph consisting of disjoint paths, one of each finite length.

For Gaussian primes, can we make a component as large as we please simply by changing the starting prime? In [Theorem 1.1 of *Bounded-Step Walks on Gaussian Primes*](https://github.com/openai/math/blob/adc7f1241b42e322a6451854ab7e4b4c146bf78a/preprints/Bounded-Step-Walks-on-Gaussian-Primes-September-26-2026/paper.pdf), OpenAI proves that a single bound on component size suffices for **every starting prime**, including those on the axes, once we fix the maximum length of a jump. The preprint is dated 26 September 2026 and was [released on 6 October](https://openai.com/index/sharing-ai-progress-in-mathematics/).[^extensions]

**A periodic obstruction.** [Gethner and Stark (1997)](https://doi.org/10.1080/10586458.1997.10504616) used divisibility to construct repeating obstructions, ruling out escape from any starting prime for jumps of at most two units. [Vardi (1998, §§6–7)](https://empslocal.ex.ac.uk/people/staff/mrwatkin/zeta/vardi2.pdf#page=10) studied how such an obstruction gives a uniform bound. We can see the principle with a sheet of squared paper.

Recall that $5=(2+i)(2-i)$. Cross out every multiple of $2+i$ or $2-i$. Move the paper five units to the right or five units up. Each mark falls exactly on another mark. We could do the same with several ordinary primes congruent to $1$ modulo $4$, crossing out multiples of both Gaussian factors of each. The pattern repeats in both directions with period $Q$ equal to the product of the ordinary primes.

Imagine dividing the plane into squares of $Q$ rows and $Q$ columns of lattice points. Suppose we can walk on surviving points from one position in a square to the same position in another square. Translating the walk by the displacement between its ends lets us repeat it as often as we please and go arbitrarily far. Conversely, if no such walk exists, a connected group contains at most $Q^2$ points. There are only $Q^2$ different positions in one copy of the pattern.

**A finite sieve.** The difficult part is to show that, however large a jump we allow, **finitely many primes suffice** to prevent such a walk. This is [OpenAI’s Theorem 1.2](https://github.com/openai/math/blob/adc7f1241b42e322a6451854ab7e4b4c146bf78a/preprints/Bounded-Step-Walks-on-Gaussian-Primes-September-26-2026/build/main.tex#L106-L133).

The argument starts with a hypothetical infinite walk of distinct lattice points. Knowing its jumps can tell us something about its starting point. If the first jump is one unit to the right and we know that the walk avoids multiples of $2+i$, we can rule out every starting point congruent to $-1$ modulo $2+i$. Its very next landing would be forbidden.

Each subsequent jump allows another such test. For a fixed jump limit there are only finitely many possible displacements. This bounds the information that a single jump can convey. By sampling pieces of the walk at many different scales, OpenAI shows that avoiding all the chosen multiples would reveal more information about the starting residues of the sampled pieces, per jump, than this bound allows ([Proposition 7.1 and §8](https://github.com/openai/math/blob/adc7f1241b42e322a6451854ab7e4b4c146bf78a/preprints/Bounded-Step-Walks-on-Gaussian-Primes-September-26-2026/paper.pdf#page=24)). The walk is fixed. The randomness enters in the sampling and the choice of factors used in the argument.

**The missing primes.** In crossing out the multiples of $2+i$ we have crossed out $2+i$ itself. The only Gaussian primes lost in the sieve are the chosen factors and their associates, obtained by multiplication by $\pm1$ or $\pm i$. There are finitely many to put back. Each can join only a bounded number of groups, since there are only finitely many landing places within one jump. This gives the uniform bound for the primes ([OpenAI, Proposition 2.1](https://github.com/openai/math/blob/adc7f1241b42e322a6451854ab7e4b4c146bf78a/preprints/Bounded-Step-Walks-on-Gaussian-Primes-September-26-2026/paper.pdf#page=3)).

Restoring these few primes can make an appreciable difference. At jump limit $\sqrt2$, [Vardi (p. 285)](https://empslocal.ex.ac.uk/people/staff/mrwatkin/zeta/vardi2.pdf#page=11) reports a largest group of 71 points after sieving by the factors of 390. The largest group of actual primes has 100 members ([*Erdős Problem a Day*, problem 952, §3](https://erdosproblemaday.com/report/952)). All 24 primes removed by this sieve belong to that one group.[^small-sieve]

**A consequence for the annular search.** Fix the jump limit $\sqrt K$ and let $B$ bound the number of primes in every component. A shortest crossing visits each prime at most once, so it has at most $B-1$ jumps. Each jump changes the radius by at most $\sqrt K$. Each end of the path lies within $\sqrt K$ of its respective circle. The width $W$ of any annulus admitting a crossing must satisfy
$$
W\le \sqrt K+(B-1)\sqrt K+\sqrt K=(B+1)\sqrt K.
$$
A sufficiently wide annulus therefore admits no crossing, wherever we put it. For a particular pair of circles we still need a way to decide whether a crossing exists.

The theorem also guarantees that a search from zero will terminate, given enough time and memory.

[^extensions]: See also the extensions to irreducibles in [quadratic orders by Zhang](https://zenodo.org/records/23249743) and in [rings of integers of quadratic fields by Popescu](https://hexagonmath.org/2612.00582v1).

[^small-sieve]: Here $390=2\cdot3\cdot5\cdot13$. The exceptional primes are the associates of $1+i$, $3$, $2\pm i$ and $3\pm2i$. Every component avoiding them is contained in one of the sieved groups. The calculations are in `paper/evidence/periodic/check.py`. OpenAI’s proof can use primes congruent to $1$ modulo $4$ alone.

## 2.3. The two searches of Gethner, Wagon and Wick

Suppose we have just found all the primes which can first be reached in ten jumps. To find those which require eleven, we need keep only the primes first reached in nine or ten jumps. We may discard the earlier primes once we have recorded how far we got.

[Gethner, Wagon and Wick (1998, §3)](https://doi.org/10.1080/00029890.1998.12004889) begin at $1+i$, reachable from our origin in one jump for $K\ge2$. At $K=1$ the distinction matters. From $1+i$ we can jump to $2+i$. From zero we cannot move.

Fix the jump limit $\sqrt K$. Put $L_{-1}=\varnothing$. Level $L_0$ contains the starting prime. For $n>0$, $L_n$ contains primes whose **shortest route takes exactly $n$ jumps**. A level counts jumps. Its primes need not lie on a circle, and a route may turn inward.

To build $L_{n+1}$, find all prime neighbours of $L_n$, remove those already in $L_{n-1}$ or $L_n$, and keep each remaining prime once. Why are older levels unnecessary? An edge can join only the same or consecutive levels. If a level-$n$ prime had a neighbour in $L_{n-2}$ or earlier, that neighbour would give it a route of at most $n-1$ jumps, contradicting its level. Thus two completed levels suffice while the next is formed ([Tsuchimura, §3.1](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf#page=7)). Once the next level is complete, discard the oldest. When the next level is empty, the whole component has been exhausted and its extent is exact.

![Three consecutive expansions of one schematic graph. The vertex $s$ represents $1+i$. Columns give the minimum number of jumps from $s$. Squares mark the level being expanded. Rings identify new arrivals. Earlier levels to the left of the shaded pair have been discarded. Hollow vertices have not yet been found.](../figures/astra22-levels.svg){width=100%}

At $K=4$ we counted 92 reachable primes in our octant. [Bandara (2026, Table 1)](https://ccsenet.org/journal/index.php/jmr/article/download/0/0/53805/58804#page=6) gives 720 in a disc of radius 50. Of our 92 points, $1+i$, $3i$, $7i$ and $11i$ have four images apiece under the symmetries of §1.1. The other 88 have eight. Thus $4\cdot4+88\cdot8=720$. In this example even the farthest reached prime is more than one jump short of the edge of the disc.

For $K=18$, Gethner, Wagon and Wick report accounting for $2\,386\,129$ primes in one octant while retaining only several hundred at once. The two-level argument tells us how many levels to keep. It gives no bound in advance on the size of a level.

For $K=26$ the authors use the reflected octant $0\le y\le x$. Put $h=4\,000\,000$. Their cut runs up the line $x=h$ from the real axis to the diagonal. Take any walk from the origin ending to the right of this line. Consider its last jump from $x\le h$ to $x>h$. Whatever the walk did before that jump, the rest of it stays on the right. We can therefore allow every such arrival and exhaust the continuations on the right. If all of them die out, we have proved finiteness without exploring the interior. Separate sections could run on different computers. Each author took at least a million values of the other coordinate. Between them they examined $9\,631\,177$ primes in pursuing possible continuations from this cut. [Their account (§3, pp. 330–332)](https://doi.org/10.1080/00029890.1998.12004889) describes the test.

It matters here that a prime reached from the cut may be out of reach from the origin. Consider the following jump across the cut.
$$
 (3\,999\,999,3\,999\,964)\longrightarrow(4\,000\,001,3\,999\,964).
$$
Both primes are more than $5.65$ million units from zero. Yet the authors give $5\,586\,757$ as their upper bound ([their Table 1](https://doi.org/10.1080/00029890.1998.12004889)).

Put $c=(4\,000\,000,3\,999\,959)$. From $c$ we can jump to our two primes and to three others. Their displacements from $c$ are $(-1,5)$, $(1,5)$, $(4,2)$, $(0,-2)$ and $(-1,-3)$. All $213$ other lattice points within one jump of these six primes lie off the axes and have composite norm. These six primes form a component on their own. No walk starting at zero can use the displayed jump.[^cut-bound]

Thus the greatest radius seen from the cut alone cannot account for the smaller bound in the table. The authors mention refinements but give no derivation of their figure. Tsuchimura later computed the exact extent.

The savings in these two searches depend on where the primes lie. A level can contain many primes, and continuations from a cut too near the origin can be long.

[^cut-bound]: See `paper/evidence/cut` and the proof in `formal/paths/Cut.lean`.

## 2.4. Tsuchimura’s moving band

Order the primes by distance from the origin instead of the number of jumps. We can now draw the part of the plane we still need to keep.

[Tsuchimura (2004, §3.2, p. 8)](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf#page=10) used both an origin search for exact reach and a distant start for upper bounds. The latter fictitiously connects **every prime in the starting band** to the origin, covering all possible arrivals from the unexplored interior without claiming that the origin actually reaches them.

We keep every group still represented in the moving band. One group decides when the search stops. Initially it contains the origin or all the primes in the starting band.

Picture a ring sweeping outward. By symmetry (§1.1) we need scan only a $45^\circ$ octant, but we scan it from one edge to the other. Ordinary primes are sieved in batches and used to generate Gaussian primes, which enter in order of increasing radius. Each new prime joins the groups of all earlier neighbours within one jump, $d=\sqrt K$. Without such neighbours, it starts a one-point group that later arrivals may join. Once the scan moves more than $d$ beyond the tracked group's farthest point, no later prime can join that group. A moat has been detected.

The groups are stored in a **union–find** structure. Each prime's record holds its coordinates and a pointer towards its group's representative, the farthest point. Following pointers identifies the group. Redirecting representatives to a new prime merges their groups. Records ending at the same representative are connected. The pointers record membership, not necessarily permitted jumps ([§3.2, p. 7](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf#page=9)).

When the scan reaches radius $r$, only the moving band $r-d\le |p|\le r$ needs to remain in memory. Points behind it cannot neighbour future arrivals. Their records can be deleted without losing earlier connections. Pointers lead outward, so retained records never depend on deleted ones. Figure 7 shows B still linked to A after the intervening path has been discarded. The band stays $d$ units thick, but grows longer as radius $r$ increases.

![Five stages of the scan. C starts separately. N merges groups. Old records retire. The tracked group stops while Q and T remain. Lines show selected jumps. The dashed circle shows N's jump range. Points left behind the moving band are no longer stored. The geometry is synthetic, in the canonical octant.](../figures/astra23-band.svg){width=100%}

Consider the pointer $B\to A$ at $r=210$. The jump limit is 45. The distance from B to A is more than 65. Their route went by way of points at radius 155, already outside the band. We have discarded these points but retained the connection they established. At $r=218$ we can jump from A to N, and from N to C. So B is now connected to C as well. At $r=280$ even N is $280-218=62$ units behind the scan. The tracked group can grow no farther, although Q and T are still in the band.

On termination, the origin search gives exact reach. The enlarged distant start gives only an upper bound. Its survival alone supplies no origin-connected route. The following table gives the results reported by [Tsuchimura (§4)](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf#page=11).

| $K$ | Farthest prime $a+bi$ | Distance from origin | Result | Hours |
|:---|:---------------------------|:----------------------|:----------------|-------:|
| $26$ | $943\,460+376\,039i$ | $\approx1\,015\,638.765$ | Exact | $11$ |
| $32$ | $2\,106\,442+1\,879\,505i$ | $\approx2\,823\,054.542$ | Exact | $80$ |
| $34$ | $\text{–}$ | $<24\,289\,452$ | Upper bound | $130$ |
| $36$ | $\text{–}$ | $<80\,015\,782$ | Upper bound | $26$ |

*Elapsed hours on 19 dual-CPU machines with 38 Pentium III CPUs at 1.4 GHz, 1 GB RAM per machine, Gigabit Ethernet. Coordinates follow the source. Exact-case distances are rounded. Dashes mean no farthest prime was reported.*

At $K=26$ we can now see how much room the earlier upper bound left. Gethner, Wagon and Wick placed the reach below $5.6$ million. Starting at the origin, Tsuchimura found that we get only a little beyond one million. His distant starts at $K=34$ and $36$ left the corresponding exact distances to be found.

## 2.5. Tree compression and segmented search

A calculation made for one jump limit can sometimes serve for many others. On a given finite set of primes a single tree suffices for all of them.

[Prasad (2014, §§2.2.4–2.2.6)](https://arxiv.org/pdf/1412.2310v1#page=6) replaces a finite prime graph by a *minimum spanning tree*, a cycle-free graph joining every prime with the least total edge length. Construct it by considering edges from shortest to longest, retaining an edge only when it joins previously separate groups. This is Kruskal's algorithm.

Now remove tree edges longer than the jump limit $d=\sqrt K$. The remaining groups are exactly the components of the full allowed-jump graph. Discarding edges is safe because, whenever a short edge was rejected, its endpoints were already joined by equally short or shorter edges. It therefore supplied no new connection. One tree records connectivity for every jump limit, as the example shows.

![Six prescribed points, irrespective of primality. At jump limit $\sqrt{10}$ the edge of length $4$ drops out. We have the same groups $\{A,B,C\}$ and $\{D,E,F\}$ at left and right. On the left we can jump from $B$ to $C$ directly. On the right we must go by way of $A$.](../figures/astra24-tree.svg){width=100%}

To avoid considering all pairs, Prasad first triangulates the points so that no triangle's circumscribed circle contains another point inside. This *Delaunay triangulation* has linearly many edges and contains a minimum spanning tree. His Gaussian results extend through $K=18$ ([Table 1](https://arxiv.org/pdf/1412.2310v1#page=9)), alongside results in other imaginary quadratic integer rings. Finite cutoffs still need checking. A component farther than $d$ from each artificial boundary cannot jump to an omitted outside prime. Closer to a boundary, we must either rule out the possible exits explicitly or enlarge the region.

In Figure 8 it now takes two jumps to get from $B$ to $C$ instead of one. The tree preserves *which* points are connected. It can change *how many jumps* we need. [Florez and Cárdenas-Avendaño (2020)](https://doi.org/10.1007/978-3-030-61702-8_33) studied shortest paths in a graph of Gaussian primes, using backtracking to find the primes to include.

[Engberg's software](https://github.com/zebengberg/gaussian-integer-sieve/blob/7b9ddb39d7ba906789702f680571efd86b67c8f2/README.md#the-gaussian-moat-problem) limits the region processed at once. Its segmented search sieves a block, explores the components there and passes the primes on the far boundary, together with group labels and counts, to the next block. It keeps even groups which have yet to meet the origin. A route in the next block may double back into one of them. A separate vertical-strip search uses contacts with the walls of one block to decide where to place the next in testing for a barrier. Segmentation and boundary handoffs therefore already occur in Gaussian moat software.

## 2.6. Tinsman’s exact endpoints and certificates

For $K=34$ and $36$ Tsuchimura gave upper bounds. To establish the exact reach we can approach it from both sides. A walk from the starting point to a prime $P$ gives us a lower bound, however many jumps it takes. If we can also exclude *every* walk to a more distant prime, the two bounds agree.

John Tinsman did this for both jump limits and for $K=40$. His [certificates](https://doi.org/10.5281/zenodo.24600452) appeared on 27 November 2026 and his [preprint](https://doi.org/10.20944/preprints202612.0779.v1) on 8 December. He starts at $1+i$. For these jump limits, starting at the origin gives the same reachable primes (§4.7).

\begin{center}
\small
\setlength{\tabcolsep}{6pt}
\renewcommand{\arraystretch}{1.16}
\begin{tabular}{@{}r r r r@{}}
\hline
$K$ & Farthest prime $P$ & Distance from origin & Jumps in the walk\\
\hline
34 & $24\,023\,000+3\,587\,889i$ & $24\,289\,451.959$ & $14\,286\,844$\\
36 & $58\,086\,090+33\,129\,139i$ & $66\,869\,527.457$ & $31\,193\,632$\\
40 & $825\,296\,609+125\,815\,370i$ & $834\,831\,719.663$ & $550\,562\,822$\\
\hline
\end{tabular}
\end{center}

*Table 2.1. Tinsman’s endpoints and the walks in his deposit, starting at $1+i$. Coordinates follow his order $0\le b\le a$. Distances are rounded. For the number of jumps we count a shared endpoint of consecutive pieces only once.*

**Finding the walk.** Tinsman follows a connected group of primes through a narrow angular sector. If the group comes within one jump of a side, a continuation may lie just outside the sector. He widens or moves the sector to follow possible continuations. At selected radii he computes across the entire octant. At $K=36$ he reports about 11 minutes for a radial band of width $50\,000$ across the octant and an average of 2.6 seconds for the same width over $0.2^\circ$ ([Tinsman, §7](https://www.preprints.org/manuscript/202612.0779/v1)). The narrow calculation has much less ground to cover.

The walk found at $K=34$ is still available at $K=36$. Tinsman followed it outwards and extended it. Near the end he used twelve consecutive full-octant bands. Of all the groups entering from below, three were still represented in the last band. None got through. He connected the group reaching farthest back to a walk already known to come from $1+i$ ([Tinsman, §5.2](https://www.preprints.org/manuscript/202612.0779/v1)). The same idea at $K=40$ requires particular care. Some groups extend farther than $P$ and cannot be reached from $1+i$.

**Checking that we cannot go farther.** The search for a walk can afford to miss a branch. To prove an upper bound we have to account for every one of them. The second certificate describes a region containing $1+i$ and $P$. Tinsman specifies it by tracing a curve between lattice sites. Two facts suffice. No permitted jump leads from a prime inside the region to a prime outside it. No prime inside has greater norm than $P$. Any walk to a farther prime would therefore require a first jump out of the region. We can check these conditions without retracing the search for the curve ([Tinsman, §3.9](https://www.preprints.org/manuscript/202612.0779/v1)).

**Two certificates for the same prime.** The walk on the left takes us to $(17,42)$ in 33 jumps of at most two units each. Which jumps should we check to establish that we cannot go farther?

![On the left we need check only the primes on the walk and the lengths of the jumps. On the right we put a cross at every site outside our list to which a jump from the list might take us. We fold each landing into the octant and count it once.](../figures/certificates.svg){width=100%}

We could check all 33 and still have no idea whether we could go farther. Take the list on the right. It contains $(1,1)$. None of the 92 primes has norm greater than $2053$. None of the 363 crosses is a Gaussian prime. How then can we make the first jump off the list? At this scale we can afford to give the list itself. Tinsman uses a curve to specify his region.

The two parts can be checked quite separately. In `Certificates.lean`, `left_panel` checks the 33 jumps in order. The statements `crosses_iff` and `right_panel` account for all twelve possible jumps from each of the 92 dots and prove that none of the 363 crosses is prime.

**Our public implementation.** Since March 2026 we had been putting our code and results on GitHub as we went along, in the hope that somebody might come across them and find a use for them. On 17 December, while rereading our results, we found Tinsman’s paper. He had done precisely that.

In [§3.2 of his preprint](https://doi.org/10.20944/preprints202612.0779.v1) Tinsman credits our [sieve for a graphics processing unit (GPU)](https://github.com/buildoak/gaussian-moat-cuda/blob/6c174b777d8b642745c9a7737d893031ad2b3f0c/tiles-maxxing/cuda-campaign-v2-sqrt-36/src/kernel_sieve.cu). He reports that adopting this design sped up the sieve phase of his own program by a factor of approximately $3.5$.[^sieve] He also cites our [May results](https://github.com/buildoak/gaussian-moat-cuda/blob/6c174b777d8b642745c9a7737d893031ad2b3f0c/reference/cuda-band-results-ledger.md#L24-L58) for two annuli in which we found no crossing, at $K=36$ and $40$.

Tinsman’s own preliminary sieve already worked on tiles. He computes connected components independently within squares ([§3.4 of his preprint](https://doi.org/10.20944/preprints202612.0779.v1)). To join two squares he tests for jumps between vertices saved at their boundaries. To join adjacent radial bands he matches the coordinates of common primes.

Our March program for joining rectangles also involved testing jumps between them.[^development] By 2 May we were sending one [256-byte record per square](https://github.com/buildoak/gaussian-moat-cuda/blob/0559cfb2a45f59b902b2ef09d04315e0acb172b3/tiles-maxxing/cpp-campaign-v2/include/campaign/tileop.h#L46-L63). Each record contains [four ordered lists](https://github.com/buildoak/gaussian-moat-cuda/blob/0559cfb2a45f59b902b2ef09d04315e0acb172b3/methodology/tile-operator-definition-v-claude.md#L146-L187), one for each side. To join two neighbours we [match the two facing lists](https://github.com/buildoak/gaussian-moat-cuda/blob/0559cfb2a45f59b902b2ef09d04315e0acb172b3/tiles-maxxing/cpp-campaign-v2/src/compositor.cpp#L195-L228). The join requires neither a prime coordinate nor a further jump test.

We had put a [mathematical description of our method](https://github.com/buildoak/gaussian-moat-cuda/blob/6c174b777d8b642745c9a7737d893031ad2b3f0c/methodology/tile-operator-definition-v-claude.md) in the repository in May. By 7 October we had a complete draft which we had yet to publish. Finding that the code had already helped another researcher obtain new results gave us a particularly welcome reason to publish the mathematics behind it.

[^development]: By [15 March](https://github.com/buildoak/gaussian-moat-cuda/blob/547e9bfd89c700a8cb2ac0edd0ac7a66dfdf02f5/README.md#L14-L34) our CUDA sieve ran on the GPU. A separate program in Rust connected the primes on the CPU. On [20 March](https://github.com/buildoak/gaussian-moat-cuda/blob/1340eb07faf331efe1ed20656c205d880d56d973/tile-probe/src/tile.rs#L18-L41) we divided the region into rectangles and [tested jumps between them](https://github.com/buildoak/gaussian-moat-cuda/blob/1340eb07faf331efe1ed20656c205d880d56d973/tile-probe/src/compose.rs#L59-L69) using the coordinates of primes near their sides. A [working draft](https://raw.githubusercontent.com/buildoak/gaussian-moat-cuda/3a88e752dbdc9f0c3d41c06695bda35409029111/research/2026-03-23-gpcto-methods.pdf#page=5) followed on 25 March and [code for local connectivity on the GPU](https://github.com/buildoak/gaussian-moat-cuda/blob/d3ee09e1c8e37869413f60914d4ec6cf506cb35d/src/gpu_uf.cu#L104-L190) on 26 March.

[^sieve]: Tinsman specifies the same two rules for sieving with small primes and the same cutoff of $10\,000$ (§3.2.1). For the remaining candidates he reports using the same hash function and a byte-for-byte identical table to select a witness for the primality test. The underlying test is due to Forišek and Jančina. The timing compares Tinsman’s two sieves.

## 2.7. Why build another algorithm?

When we started in March 2026 the general problem was open and we knew of no upper bound at $K=40$. How far could we push the search by changing the way we organised the computation? Tsuchimura had put his finger on the difficulty twenty-two years earlier.

Tsuchimura had sped up prime generation approximately twentyfold.[^parallel-jobs] The machines could work on separate intervals quite independently. Their output had to be put back in order of increasing radius to feed **one connectivity calculation**. He wrote “It seems difficult to parallelize the connectivity testing, which is now the bottleneck of the process” ([§4, p. 11](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf#page=13)).

[Jordan and Rabung (1970, p. 223)](https://doi.org/10.1090/S0025-5718-1970-0256976-8) give an early illustration of the division of labour. An IBM 360 generated and plotted the Gaussian primes. The authors found the separating trails by inspecting the plot. They could not get the machine to do this part within their computing budget.

Gethner, Wagon and Wick had already divided a connectivity calculation among several computers. Each took a section of the cut and pursued the possible continuations as far as they went. How much work had we given each computer? We should have to wait and see.

**A whole band at a time.** For a GPU we wanted tens of thousands of jobs, each with a prescribed amount of ground to cover. Give each job a square. Let it find the primes there and decide which of them are connected within the square. What must we keep when the job finishes?

There is a useful precedent in percolation. [Moloney and Pruessner (2003, Figs. 1–2)](https://arxiv.org/pdf/cond-mat/0211240v2#page=2) solved independent patches of a lattice. They went clockwise round each patch, recording at each border site which cluster, if any, occupied it. A collector could then join clusters meeting across a border. The order of the sites told the collector which ones faced one another.

The same question arises in labelling the connected components of an image. [Bader and JáJá (1995, §5)](https://davidbader.net/publication/1995-bj/1995-bj.pdf#page=6) used a border graph for labelling images. [Štava and Beneš (2011, §35.3)](https://www.cs.purdue.edu/cgvlab/www/resources/papers/Stava-2011-Chapter_35_-_Connected_Component_Labeling_in_CUDA.pdf#page=4) used CUDA to label tiles independently and to merge their components at the borders. Rectangular GPU blocks, local union–find and boundary merging also appear in the algorithm of [Chen et al. (§II)](https://arxiv.org/pdf/1708.08180v2#page=2). For a survey see [Bolelli et al. (2026)](https://doi.org/10.1109/TPDS.2024.3434357).

In our graph a single jump can skip several rows of lattice sites. We could retain every prime within jumping distance of a boundary and leave it to the collector to test the possible jumps, as in §2.6.

**Could we arrange for the GPU to do *all* the jump tests? Could each job finish its work independently and leave behind a sufficiently small account of what it had found?**[^message]

[^message]: How much must each job tell the host? For a fixed set of named contacts and arbitrary undirected continuations, §E.5 gives an exact answer.

[^parallel-jobs]: Tsuchimura reports 19 dual-CPU machines ([§4](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf#page=11)). Reserving the two machines assigned in his [Figure 6](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf#page=12) to connectivity and scheduling leaves $17\times2=34$ prime-generation CPU slots. Actual occupancy is unspecified. This estimates concurrent workers. The same worker could take many successive interval jobs. Gethner–Wagon–Wick report distributed sections, not a concurrent-job count, and envisage dozens or hundreds of participants ([§3](https://doi.org/10.1080/00029890.1998.12004889)).
