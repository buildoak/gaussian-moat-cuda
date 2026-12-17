---
header-includes:
  - '\usepackage{float}'
  - '\floatplacement{figure}{H}'
  - '\usepackage[font=small,labelfont=it,textfont=it]{caption}'
  - '\usepackage{needspace}'
  - '\clubpenalty=10000'
  - '\widowpenalty=10000'
  - '\setlength{\parskip}{2pt plus 1pt}'
  - '\setlength{\intextsep}{6pt plus 1pt minus 1pt}'
  - '\setcounter{figure}{5}'
---

# 2. Previous methods and the computational challenge

This section reviews earlier approaches to the Gaussian moat problem and the computational limits that motivate our method. We distinguish **exhaustive origin searches**, which determine exact reach when they terminate, from **upper-bound searches** following the mental model of §1.4. Analytical approaches seek general conclusions or predictions without tracing each route individually.

## 2.1. Reachability, barriers and analytical arguments

**Search from the origin.** Begin at $(0,0)$ and account for every permitted jump from every reachable prime. Keep adding newly reached primes until there are none left to explore. This exhausts all possible routes: revisiting an already checked prime cannot reveal a new continuation. When the search terminates, its farthest reached point gives the exact maximum distance reachable. No permitted jump leaves the completed component, so a moat surrounds it.

**Search for an outer barrier.** Start from a distant cut or band covering every possible arrival from the interior. Presume for the test that every starting prime is connected to the origin. This is a deliberate overestimate, not an established fact. Ask whether any can cross the region beyond, following the mental model of §1.4. If none can cross, neither can a route from the origin: we obtain an upper bound without exploring the interior. A crossing alone gives no lower bound, because its presumed connection to the origin may not exist.

Both [Gethner–Wagon–Wick (§3)](https://doi.org/10.1080/00029890.1998.12004889) and [Tsuchimura (§3.2)](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf#page=8) use origin searches and outer-barrier searches; §§2.2–2.3 explain their implementations.

**Analytical and probabilistic approaches.** These ask what can be established without enumerating a particular large prime graph. [Gethner and Stark (1997)](https://doi.org/10.1080/10586458.1997.10504616) use divisibility to construct repeating obstructions, ruling out escape from any starting prime for jumps of at most two units. [Vardi (1998)](https://empslocal.ex.ac.uk/people/staff/mrwatkin/zeta/vardi2.pdf) instead replaces primes by random points of comparable density. *Percolation theory* studies when local links in such a random system form an unbounded component. The model predicts where barriers should appear, but is not a proof for actual primes. Another approach estimates the supply of primes in small discs: [Maynard and Merikoski (2022)](https://ems.press/content/serial-article-files/46986?nt=1#page=46) announced routes to infinity with a jump allowance that grows with radius. That differs from the fixed allowance in our problem. OpenAI's Theorem 1.2 (§1.3) goes back to divisibility. For each fixed jump limit, finitely many divisibility tests leave a periodic set with no infinite walk of distinct points. And what about the primes we have just crossed out as multiples of themselves? Proposition 2.1 puts them back and gives a uniform bound on the size of every component. We shall meet the very same exception when we write our sieve.

The difficulty is not merely finding gaps between primes. On a line, a sufficiently wide gap blocks every route; in a plane, a route may go around it. A computational moat claim must therefore account for every possible crossing of a surrounding barrier. Moreover, a result for one $K$ does not settle the question for all $K$.

The method in this paper is tailored to **upper-bound searches**. We return to the origin component in §6.9 by adding a small initial disk and keeping counts and maxima. Section 7 asks what we would have to carry between successive annuli. We first examine what previous methods achieved and what remains expensive.

## 2.2. Gethner–Wagon–Wick: explore by jumps, or start farther out

[Gethner, Wagon and Wick (1998, §3)](https://doi.org/10.1080/00029890.1998.12004889) begin at $1+i$, reachable from our origin in one jump for the limits considered here. Fix the jump limit $\sqrt K$. Put $L_{-1}=\varnothing$. Level $L_0$ contains the starting prime; $L_n$ contains primes whose **shortest route takes exactly $n$ jumps**. A level counts jumps, not radius: its primes need not lie on a circle, and a route may turn inward.

To build $L_{n+1}$, find all prime neighbours of $L_n$, remove those already in $L_{n-1}$ or $L_n$, and keep each remaining prime once. Why are older levels unnecessary? An edge can join only the same or consecutive levels. If a level-$n$ prime had a neighbour in $L_{n-2}$ or earlier, that neighbour would give it a route of at most $n-1$ jumps, contradicting its level. Thus two completed levels suffice while the next is formed ([Tsuchimura, §3.1](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf#page=7)). Once the next level is complete, discard the oldest. When the next level is empty, the whole component has been exhausted: its extent is exact.

![Three consecutive expansions of one schematic graph; $s$ represents $1+i$. Columns show shortest jump counts, not spatial positions. Faded vertices have been discarded; hollow vertices have not yet been found.](../figures/astra22-levels.svg){width=100%}

For $K=18$ the authors accounted for $2\,386\,129$ primes in one octant. They report retaining several hundred at a time. Nothing in the argument bounds the size of a level in advance.

For $K=26$ they moved the start of the calculation out to the line $x=4\,000\,000$, from the real axis to the diagonal. Each author took at least a million values of the other coordinate. Between them they examined $9\,631\,177$ primes in pursuing possible continuations from this cut. [Their Table 1](https://doi.org/10.1080/00029890.1998.12004889) gives $5\,586\,757$ as an upper bound on the reach from the origin (§3, pp. 330–332). The line itself is no such bound. The prime $(4\,000\,000,3\,999\,999)$ already lies farther out. We can even get to it from the inner side of the line in one jump, from $(3\,999\,998,3\,999\,997)$. What would be required is a route to that starting point.

## 2.3. Tsuchimura: scan by radius and retain a moving band

[Tsuchimura (2004, §3.2)](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf#page=9) used both an origin search for exact reach and a distant start for upper bounds. The latter fictitiously connects **every prime in the starting band** to the origin, covering all possible arrivals from the unexplored interior without claiming that the origin actually reaches them.

Picture a ring sweeping outward. Using symmetry (§1.1), the scan covers every prime at the scanned radii in a full $45^\circ$ octant, not selected routes or angular samples. Ordinary primes are sieved in batches and converted to Gaussian primes, which enter in increasing radius. Each new prime joins the groups of all earlier neighbours within one jump, $d=\sqrt K$. Without such neighbours, it starts a one-point group that later arrivals may join. Once the scan moves more than $d$ beyond the tracked group's farthest point, no later prime can join that group: a moat has been detected.

The groups are stored in a **union–find** structure: each prime's record holds its coordinates and a pointer towards its group's representative, the farthest point. Following pointers identifies the group; redirecting representatives to a new prime merges their groups. Records ending at the same representative are connected. The pointers record membership, not necessarily permitted jumps ([§3.2, p. 7](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf#page=9)).

Only the moving band $r-d\le |p|\le r$ needs to remain in memory. Points behind it cannot neighbour future arrivals. Their records can be deleted without losing earlier connections: pointers lead outward, so retained records never depend on deleted ones. Figure 7 shows B still linked to A after the intervening path has been discarded. The band stays $d$ units thick, but grows longer as radius $r$ increases.

![Five stages: C starts separately; N merges groups; old records retire; the tracked group stops while Q and T remain. Lines show selected jumps. The dashed circle shows N's jump range. Grey points are no longer stored. Synthetic geometry in the canonical octant, not Gaussian-prime data.](../figures/astra23-band.svg){width=100%}

On termination, the origin search gives exact reach; the enlarged distant start gives only an upper bound. Its survival alone supplies no origin-connected route.

The reported results distinguish exact reach from upper bounds ([§4](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf#page=11)):

| $K$ | Farthest prime $a+bi$ | Distance from origin | Result | Hours |
|:---|:---------------------------|:----------------------|:----------------|-------:|
| $26$ | $943\,460+376\,039i$ | $\approx1\,015\,638.765$ | Exact | $11$ |
| $32$ | $2\,106\,442+1\,879\,505i$ | $\approx2\,823\,054.542$ | Exact | $80$ |
| $34$ | — | $<24\,289\,452$ | Upper bound | $130$ |
| $36$ | — | $<80\,015\,782$ | Upper bound | $26$ |

*Elapsed hours on 19 dual-CPU machines: 38 Pentium III CPUs at 1.4 GHz, 1 GB RAM per machine, Gigabit Ethernet. Coordinates follow the source; exact-case distances are rounded. Dashes mean no farthest prime was reported.*

## 2.4. Tree compression and segmented search

[Prasad (2014, §§2.2.4–2.2.6)](https://arxiv.org/pdf/1412.2310#page=6) replaces a finite prime graph by a *minimum spanning tree*: a cycle-free graph joining every prime with the least total edge length. Construct it by considering edges from shortest to longest, retaining an edge only when it joins previously separate groups. This is Kruskal's algorithm.

Now remove tree edges longer than the jump limit $d=\sqrt K$. The remaining groups are exactly the components of the full allowed-jump graph. Discarding edges is safe because, whenever a short edge was rejected, its endpoints were already joined by equally short or shorter edges. It therefore supplied no new connection. One tree records connectivity for every jump limit, as the example shows.

![A checked Euclidean example, not Gaussian primes. At jump limit $\sqrt{10}$, both graphs give components $\{A,B,C\}$ and $\{D,E,F\}$. The tree's length-$4$ edge exceeds the limit.](../figures/astra24-tree.svg){width=100%}

To avoid considering all pairs, Prasad first triangulates the points so that no triangle's circumscribed circle contains another point inside. This *Delaunay triangulation* has linearly many edges and contains a minimum spanning tree. His Gaussian results extend through $K=18$ ([Table 1](https://arxiv.org/pdf/1412.2310#page=9)), alongside results in other imaginary quadratic integer rings. Finite cutoffs still need checking: a component farther than $d$ from each artificial boundary cannot jump to an omitted outside prime; closer to a boundary, we must either rule out the possible exits explicitly or enlarge the region.

There is a recent extension of the general theorem in this direction. [Popescu (2026, Theorem 1.1)](https://hexagonmath.org/pdf/2612.00582v1#page=2) gives a common finite bound on component sizes for a fixed jump limit among the irreducible integers of any one quadratic field, using the full Minkowski embedding. In a real quadratic field we have to keep both real coordinates. Even the operation of crossing out a prime and putting it back has become more interesting. A single prime can have infinitely many associates.

[Engberg's software](https://github.com/zebengberg/gaussian-integer-sieve/blob/7b9ddb39d7ba906789702f680571efd86b67c8f2/README.md#the-gaussian-moat-problem) instead limits the region processed at once. Its segmented search passes the primes on the far boundary, together with group labels and counts, to the next block. It keeps even groups which have yet to meet the origin. A route in the next block may double back into one of them. A separate vertical search uses contacts with the walls of one block to decide where to place the next.

## 2.5. Why build a different algorithm?

Earlier methods exposed **independent parallel jobs** at different stages. Gethner–Wagon–Wick distributed boundary searches. Tsuchimura used an estimated three dozen prime-generation workers feeding **one ordered connectivity calculation**.[^parallel-jobs] Their output was reordered before connectivity updates. As Tsuchimura himself noted after accelerating prime generation approximately twentyfold: “It seems difficult to parallelize the connectivity testing, which is now the bottleneck of the process” ([§4, p. 11](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf#page=13)).

This last observation comes very close to explaining why I built the program described in this paper. Suppose we have a million processors and a million pieces of the plane to give them. We can already ask each processor to find its primes. What else can it do while waiting to learn whether any of them can be reached?

**Let it find out what would happen for every possible way of entering its piece.** Two arrivals on the same piece may turn out to belong to one group. I can record this by giving both places of arrival the same number. In particular, a processor can finish the connectivity calculation for its piece before any of the neighbouring processors have even started. We still have to combine their answers.

There is a lovely precedent in percolation. [Moloney and Pruessner (2003, Figs. 1–2)](https://arxiv.org/pdf/cond-mat/0211240v2#page=2) solved independent patches and sent the groups on their borders to a collector. [Bader and JáJá (1995, §5)](https://davidbader.net/publication/1995-bj/1995-bj.pdf#page=4) used a border graph for labelling images. Local union–find and boundary merging on GPUs are also well established ([Chen et al., §II](https://arxiv.org/pdf/1708.08180v2#page=2)).

A Gaussian prime can jump over several rows of empty lattice sites and land in a diagonally adjoining piece. The route can come back. The region we wish to surround has a curved boundary which may cut through the middle of a piece. What exactly must two neighbours agree to report? How small can we make that report? And when can we throw it away? Sections 3 and 4 give our construction and proof. Section 6 counts the cost of doing the work and of putting the answers back together.

[^parallel-jobs]: Tsuchimura reports 19 dual-CPU machines (§4). Reserving the two machines assigned in his Figure 6 to connectivity and scheduling leaves $17\times2=34$ prime-generation CPU slots; actual occupancy is unspecified. This estimates concurrent workers, not total interval jobs. Gethner–Wagon–Wick report distributed sections, not a concurrent-job count, and envisage dozens or hundreds of participants (§3).
