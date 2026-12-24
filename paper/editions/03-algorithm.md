# 3. The algorithm

We wish to divide an annular connectivity calculation into a large number of independent jobs. Each must fit in a limited amount of memory and leave behind enough information for us to decide whether the two collars are connected.

There is a difficulty. A path may leave a square and subsequently return to it. Two groups quite separate in our square may therefore turn out to be one. We shall ask four things of our algorithm.

1. **Independent computation.** Each job must find primes and their local connections without waiting for another job's results.
2. **Bounded working memory.** Each job must process a limited region with a controlled amount of temporary storage. As the search radius increases we should be able to keep this bound fixed and add more jobs.
3. **Compact reports.** Minimise the information each job exports, retaining only what the composition stage needs to recover connectivity across regions.
4. **Faithful composition.** Combining those reports must preserve the connectivity needed for the annular crossing question. We must neither invent connections nor lose routes that pass through several regions.

We could satisfy the fourth requirement by sending every prime and every permitted jump to the computer that combines the answers. How much of this can we leave out?

[^tiles]: Mostly a joke. GPUs do not require square geometry. Yet this change of viewpoint genuinely helped us find the construction. The annular region remains. It is the unit of local work that becomes square.

[^irs]: Also known as Impala Reporting Service.

## 3.1. Algorithm overview

**Does any prime in the inner collar connect to any prime in the outer collar?** One connected pair is enough for a positive answer. A negative answer must rule out every such pair.

Reflections across the axes and diagonals preserve Gaussian primes and distances (§1.1). The question is defined on the full annulus. The computation uses its canonical octant, $0\le a\le b$, retaining every prime there and every permitted jump between them. Section 4 justifies recovering the full-annulus crossing answer from this symmetry reduction.

Fix the squared jump limit $K$. Choose positive integer radii $R_{\mathrm{in}}<R_{\mathrm{out}}$, with $R_{\mathrm{out}}-R_{\mathrm{in}}>2\sqrt K$. Write $A$ for the primes in the closed annulus and $I$ and $O$ for those within one jump length of the respective circles (Figure 9). Thus

$$
\begin{aligned}
A&=\{p\in\mathcal P:R_{\mathrm{in}}\le |p|\le R_{\mathrm{out}}\},\\
I&=\{p\in A:|p|\le R_{\mathrm{in}}+\sqrt K\},\\
O&=\{p\in A:|p|\ge R_{\mathrm{out}}-\sqrt K\}.
\end{aligned}
$$

Let $G_A$ be the finite graph with vertex set $A$, joining distinct primes $p,q$ whenever $|p-q|^2\le K$. In these terms we ask whether

$$
\exists\,p\in I,\quad \exists\,q\in O:\qquad p\longleftrightarrow_{G_A}q.
$$

Here $p\longleftrightarrow_{G_A}q$ means that there is a finite sequence $p=p_0,p_1,\ldots,p_m=q$ of primes in $A$, with $0<|p_{j+1}-p_j|^2\le K$ at every step. The sequence may turn back towards the origin as often as needed.

The definitions above specify the crossing question. Our implementation imposes additional conditions on tile size, annulus width and numerical range. We introduce each where it becomes necessary and collect them in §B.2.1.

Recall that our impala may jump no farther than $\sqrt K$. We allow it to start at **any prime in the inner collar** and ask whether it can reach the outer collar. The starting prime may be unreachable from the origin. If no such crossing exists, the annulus establishes a moat. A crossing alone does not establish a route from the origin.

![The sets $A$, $I$ and $O$ in the canonical octant of a small example. Dots are actual Gaussian primes. The shaded bands locate the collars, each of radial width $\sqrt K$. The ten jumps from $p$ to $q$ give one checked positive answer for this example. We have not tested its connection to the origin.](../figures/module3-annulus-question.svg){width=94%}

Let us first see how much of the computation we can do independently.

Gaussian primes give us a useful freedom. We can generate every prime in a bounded region without exploring any other region. For the fixed-$K$ problem considered here, the jump rule is the same at every radius. Each region's local graph and connected groups can therefore also be computed independently. What remains unknown is how these local groups connect through other regions.

The annular searches of §2 suggest dividing the region into rings. Here, the GPU “thinks in tiles.”[^tiles] Fixed-size squares give us regular pieces of the integer lattice, each with a bounded number of positions to examine.

The impalas now encounter an agricultural revolution. We divide their land into square plots and assign each plot to a farmer (Figure 10). No land in the tested region is left unallocated. Squares along the curved boundaries extend beyond the annulus to keep the grid aligned. These extra portions do not enlarge the graph being tested.

Each farmer conducts an independent survey and sends the result in **one letter** to the Inter-plot Reachability Service (IRS).[^irs] This letter is the tile's report. The IRS must determine whether the annulus can be crossed without repeating the surveys or asking the farmers to consult one another.

Independent surveys must account for connections across plot boundaries. A farmer looking only within its own plot could miss a jump whose landing point lies just outside. Each farmer therefore also surveys a margin of neighbouring land, wide enough to include every possible landing point in the tested region for a jump from its plot. The extension is $\lfloor\sqrt K\rfloor$ units in each coordinate direction. Coordinate differences are integers, and neither can exceed $\sqrt K$. This margin is the **tile collar**. The square and its margin together form the **halo**. The local graph contains the Gaussian primes that lie in both the halo and the annulus. When computing the canonical octant, it also excludes primes outside $0\le a\le b$.

For both $K=36$ and $K=40$, the tile collar is six units wide. Although $\sqrt{40}\approx6.325$, a coordinate difference of seven already gives squared distance at least $49>40$. The annulus's radial collars are different. Their width remains $\sqrt K$, without rounding down.

![Conceptual farmland in the canonical octant. The grid covers the tested region. The solid square bounds farmer A's plot. The dashed square encloses the plot and its tile collar. Together they form its halo. Every farmer surveys independently and reports to the IRS. The top point $(0,112)$ is already covered. A square touching it from above would also be included in the computation.](../figures/module3-snapped-grid.svg){width=100%}

The difficult part is the **report contract**. How little information can a farmer send while preserving the connections the IRS needs?

A farmer cannot report only “my plot can be crossed.” One plot may contain several disconnected groups, and their identities matter. Suppose two neighbours both report a crossing from west to east. The first route may end near the top of the common side and the second begin near the bottom. There may be no way of getting from one to the other.

The converse difficulty is just as important. Two groups separate within one survey may connect through a neighbour's land. The impala can leave the region surveyed by the first farmer and return to it elsewhere.

To distinguish these cases we divide the work into four steps.

1. **Assign the land.** Cover the tested region with aligned squares, allowing boundary plots to extend beyond the annulus. Give each farmer one square and its tile collar to survey, counting only primes in the tested region. The overlapping surveys capture jumps across plot boundaries.

2. **Find the local connections.** Each farmer generates the primes in the survey and groups them using permitted jumps. Two primes belong to the same local group when a sequence of jumps through the surveyed primes connects them. These are the local **connected components**. No other farmer's results are needed to compute them.

3. **Report to the IRS.** A farmer whose survey meets either radial collar marks each local group containing a prime of that collar. Each farmer sends a compact description of the local connections needed to combine the surveys, together with any $I$ and $O$ marks. We shall see how to preserve the distinctions between the groups without sending a list of primes or jumps. We call the computation that produces this report the **Tile Operator**, or TileOp.

4. **Recover the crossing answer.** The IRS identifies the groups which the reports connect. When groups join, the combined group retains their $I$ and $O$ marks. In this way an inner-collar mark can become connected to an outer-collar mark through a chain of reports. A group with both marks establishes a crossing. If all required reports have been combined and no group has acquired both marks, there is no crossing.

We call the plots **tiles** and the letters **reports**. The GPU executes the independent tile jobs. The host, running on the CPU, composes their reports. Let us first give the GPU one square and see exactly what it has to return.

## 3.2. The Tile Operator (TileOp)

Each square plot of land in §3.1 is a **tile** $T$, a closed, axis-aligned square in the complex plane with integer-coordinate corners and fixed side length $S$. We call the square itself, including its boundary, the **tile proper**. Given its position and size, $K$ and the two radii, the job must produce the report $\operatorname{TileOp}(T)$.

Write $H_T$ for the **halo**, obtained by extending the tile by $C=\lfloor\sqrt K\rfloor$ units on all four sides. Using the annular prime set $A$ and graph $G_A$ from §3.1, the job's local graph is

$$
V_T=\{p=a+bi\in A\cap H_T:0\le a\le b\},
\qquad G_T=G_A[V_T].
$$

Here $G_A[V_T]$ retains precisely these primes and every permitted edge between them. The job generates $V_T$ and uses union–find to compute the connected components of $G_T$. Give each component a number, its **halo-group label**. The jobs share read-only arithmetic tables. No job needs another's primes or connectivity results.

What can two jobs agree on before either has seen the other’s report?

Each of the four boundary line segments of a tile is a **face**. Place two tiles full face to full face. Their halos overlap in a **strip** extending $C$ units to either side of the line of the face and along the full halo, including its corners. Clipping both halos to the tested annular octant leaves exactly the same primes in this strip (Figure 12). Here is our first reason for insisting on a common grid (§3.3).

We could agree to list the strip primes in a fixed order. Each job would then report the halo-group label of every prime in the list. But if two of these primes are connected by a path entirely within the strip, the second entry tells us nothing new. In *either* halo the two labels must agree.

Each job therefore performs a separate union–find calculation confined to the strip. Each connected component of this smaller graph is a **port**. Read the agreed list of primes and write down each port the first time we encounter it. The two jobs must obtain the same list of ports without exchanging any data.

For each port write down the label of the halo group containing it. Two distinct ports receive the same label precisely when a route in $G_T$ connects them (Figure 11). Such a route may leave the strip. In that case the other job may quite correctly give the ports different labels.

This gives us one entry per port and dispenses with coordinates altogether. The position in the list identifies the shared port. The label tells us what connects to it within one halo. To join the reports the host need only join the two groups named at each position.

Tiles near either annular boundary have an additional task. Recall that

$$
I=\{p\in A:|p|\le R_{\mathrm{in}}+\sqrt K\},
\qquad O=\{p\in A:|p|\ge R_{\mathrm{out}}-\sqrt K\}.
$$

The halo may meet a collar even if the tile proper misses it. It may also meet the collar without containing a single prime of it. We give a local group an $I$ mark if any of its primes belongs to $I$, and similarly for $O$. A port can thus lead to the inner collar without containing an inner-collar prime.

We retain every group with a port or a collar mark. The implementation packs the four ordered lists of labels and the retained groups' $I/O$ marks into a fixed **256-byte record**. A group without a port can still leave a collar mark in the record. Only groups named in the four lists take part in the joins (§3.2.4). We can now discard every prime coordinate and every individual jump.

The fixed area of the survey bounds the number of sites to be examined. Do all the answers fit into 256 bytes? That depends on how the primes in a halo are connected. We know of no radius above which a fit is guaranteed. We test each report and reject the run on overflow.

To follow one tile from its primes to its report, take $K=36$, $S=24$ and the square with lower-left corner $(2\,400,1\,000\,008)$. The radii are $1\,000\,008$ and $1\,000\,200$. There are $50$ primes in the clipped halo.

Look at the bottom face of this tile in Figure 11. Its list reads $[1,2,1]$. The tile immediately below it reports $[1,3,2]$ on its top face.

Can we get from group 1 to group 2 in the lower tile? We can. Enter the upper tile through the first port and return through the third. Both belong to group 1 in the upper tile.

And the two groups numbered 2? This join leaves them separate. The 2 in the upper list faces the 3 in the lower one.

![One independent TileOp computation. The first three panels show the same square and halo, with 50 actual Gaussian primes forming groups of 49 and 1. Panel 2 distinguishes bottom-strip ports $P_1$ and $P_3$ but joins them through the halo, giving $[1,2,1]$. The edges drawn in panel 2 form a spanning forest. Step 3 marks every group containing a prime in $I$ or $O$. Groups without collar primes remain unmarked. Both groups meet $I$ and neither meets $O$. Here $K=36$ and $S=24$. Production uses $S=256$.](../figures/module32-intuition.svg){width=100%}

![Two independent jobs construct the same interface. Their halos overlap in the shared face strip. Each job computes connectivity using only this strip's primes, then orders the groups by their first prime in a common coordinate order. The 36 actual Gaussian primes give the same two ports, of 22 and 14 primes. Each face report needs two group-label entries, one for each port among the 36 primes. Circles mark $P_1$ and squares mark $P_2$. The edges show spanning forests. Here $K=36$, $S=24$. The two squares start at $(24,2072)$ and $(48,2072)$ on a common grid translated up by 8. The production grid in §3.3 has zero offset.](../figures/module32-shared-port-construction.svg){width=100%}

### 3.2.1. Generating the primes in a tile

The square and its margin in Figure 11 contain $37^2=1\,369$ lattice sites. Our first task is to find the 50 Gaussian primes among them.

These are the vertices $V_T$ of the local graph. Figure 13 follows the geometry, sieve and resulting bitmap. For a tile whose lower-left corner is $(t_a,t_b)$, the closed halo is

$$
H_T=[t_a-C,t_a+S+C]\times[t_b-C,t_b+S+C].
$$

We seek every Gaussian prime in this rectangle that also belongs to the tested annular octant.

Because both endpoints are included, the halo contains $(S+2C+1)^2$ lattice sites (points $a+bi$ with $a,b\in\mathbb Z$) before clipping. With $S=256$ and $K=36$ or $40$, this is $269^2=72\,361$ sites. The bound depends on tile size and jump limit, not on distance from the origin. We can therefore allocate the same working layout to every tile.

Testing primality separately at every site would repeat much arithmetic. We first use a sieve to remove candidates with small divisors, then test the survivors. Before processing tiles, the host enumerates the ordinary primes through $10\,000$. For each prime $p\equiv1\pmod4$, it also finds a root $r_p$ satisfying $r_p^2\equiv-1\pmod p$. These tables of odd primes and roots, together with reciprocal constants for fast remainder calculations, are uploaded to GPU constant memory and shared by every job.

In each vertical column of the halo we fix $a$ and mark exclusions among the integer values of $b$. Each column can be processed independently.

Off the axes the prime test is a test of the ordinary integer $n=a^2+b^2$. A small divisor of $n$ saves us a primality test provided $n$ exceeds the divisor. We shall deal with the axis separately. Equal-parity coordinates give an even norm, so an alternating mask removes them. For odd primes there are two cases.

$$
\begin{aligned}
p\equiv1\pmod4:\quad&
p\mid a^2+b^2
\iff b\equiv \pm r_pa\pmod p,\\
p\equiv3\pmod4:\quad&
p\mid a^2+b^2
\iff p\mid a\ \text{and}\ p\mid b.
\end{aligned}
$$

If $p$ does not divide $a$, divide the congruence by $a^2$. We are asking whether $(b/a)^2\equiv-1\pmod p$. For an odd prime, $-1$ has a square root precisely when $p\equiv1\pmod4$. If $p$ divides $a$, we simply need $p$ to divide $b$ as well.

The first case marks two regularly spaced sequences of positions along the line. Coincident sequences are marked once. The second marks multiples of $p$ only when $a$ is itself a multiple of $p$. A small table entry therefore identifies many exclusions without dividing every candidate norm separately.

For example, take $p=5$ and fix $a=42$. One square root of $-1$ modulo 5 is 2. Start at $b=84$ and step up and down by five. Do the same from $-84$. We have marked all positions in the column whose heights leave remainder 4 or 1 on division by five. In column 45 both sequences mark exactly the same positions. For $p=3$ we mark every third position in these two columns, and none at all in the two columns between them.

There is one danger in crossing out multiples of a prime. We may have found the prime itself. The optimised sieve does not restore small prime norms removed by these rules. The large experiments take $R_{\mathrm{in}}>100$, so every retained norm exceeds the sieve limit $10\,000$.[^generation-domain] The small examples near the origin use the exact prime sets of §1.1.

We can allow $R_{\mathrm{in}}=100$ since $100^2$ is composite. We cannot in general go down even one more unit. At inner radius 99 we may admit $(57,82)$, of norm $9\,973$, the last prime in our sieve table. The sieve would cross it out. The large-run sieve therefore requires $R_{\mathrm{in}}\ge100$. This restriction concerns arithmetic. The number of primes that fit in the allocated storage is a separate matter.

The axis requires separate treatment. In the canonical octant it is $a=0$, where $bi$ is Gaussian prime precisely when $b$ is an ordinary prime congruent to $3\pmod4$. Its norm $b^2$ is composite. The sieve therefore skips the $p\equiv3\pmod4$ exclusion rule on this axis, preserving possible axis primes for a separate test.

All arithmetic-sieve survivors are collected into a bounded candidate list, before geometric clipping. A second GPU stage rejects positions outside the octant or the closed annulus, using

$$
0\le a\le b,
\qquad
R_{\mathrm{in}}^2\le a^2+b^2\le R_{\mathrm{out}}^2.
$$

After clipping, an off-axis survivor is accepted when its norm $a^2+b^2$ is an ordinary prime. On the axis, where $a=0$, the job instead tests $b$ for ordinary primality and requires $b\equiv3\pmod4$. Testing $b^2$ would reject valid axis primes. Both branches use the primality construction described next. The off-axis branch relies on the preceding sieve for small-factor screening. The axis branch additionally trial-divides $b$ by the twelve odd primes through 41.

The primality routine follows Forišek and Jančina's **FJ64\_262k** construction. After small-factor screening, it applies a base-2 strong probable-prime test. A fixed hash of the surviving integer then selects the base for a second test. The table is designed to reject the remaining composites in the prescribed range. Our implementation stores its $262\,144$ 16-bit bases in a read-only 512 KiB device table shared by all jobs. This exchanges a reusable lookup table for at most two modular-exponentiation tests per survivor.[^fj64]

Each accepted point sets its corresponding bit in the tile's **prime bitmap**. We need no coordinate pair for an unoccupied lattice site.

Notice two changes. A set bit in the sieve excludes a site. A set bit in the prime bitmap identifies a prime. We also transpose the data. We sieved up a column of fixed $a$. We shall count primes along a row of fixed $b$.

![Prime generation in an illustrative halo. Each active thread sieves one fixed-$a$ column using a private exclusion mask. Unmarked positions become candidates. Clipping and primality tests determine the final bitmap, whose rows follow $b$ and columns follow $a$. The column at $a=51$ leaves five candidates. Two lie outside the annulus, two are composite and one is accepted. Only divisors 2, 3 and 5 are illustrated. The production sieve uses every ordinary prime through 10,000. Trial division and an independent Eratosthenes sieve agree on all 289 sites and the 28 retained Gaussian primes. The calculation illustrates the method independently of CUDA.](../figures/module321-generation.svg){width=100%}

The candidate buffer must hold the survivors *before* clipping. Candidate overflow invalidates the tile, even when many of those candidates would subsequently have been discarded. Section A.1 gives the division of this work among the GPU threads.

[^generation-domain]: The sieve omits norm $2$ and off-axis prime norms equal to a sieving prime. The arithmetic permits $R_{\mathrm{in}}=100$ since $100^2$ is composite. All halo coordinates must fit the sieve's signed 32-bit arithmetic, excluding the signed minimum. Retained nonnegative coordinates then give norms below $2^{63}$, stored in 64-bit integers. The squared annulus bounds and collar arithmetic must also be representable (§B.2.1). Applying the cited primality construction to a run requires checking the implementation and its table (§C.2).

[^fj64]: Michal Forišek and Jakub Jančina, [*Fast Primality Testing for Integers That Fit into a Machine Word*](https://ceur-ws.org/Vol-1326/020-Forisek.pdf#page=6), 2015, sections 2.2–3. For the table see [A. Epstein's implementation](https://github.com/Eppie/euler/blob/d45112ecb86e4cca7946d3062c4d30a129947168/bench/FJ64_262K.cc) and §C.2.

<!-- insert A.1 -->

### 3.2.2. Computing local connectivity

The set bits in the prime bitmap give us the vertices of the local graph (§3.2.1). These are the primes in the part of the halo inside the tested annular octant. We now wish to find the connected components of this graph. Starting with one group per prime, we inspect nearby bitmap positions for permitted jumps and merge the groups whenever a jump connects them. This is the local union–find calculation.

Two GPU routines, or *kernels*, perform the work. The first gives each prime a compact record. The second performs the unions. Each kernel assigns one cooperating thread block to each tile.

We could reserve a record at every lattice site. Adding a jump offset to the starting coordinates would then take us straight to a neighbour's record. In one full-size tile near radius 73 million we would set aside $72\,361$ records and use $2\,506$ of them. We should like to keep just the $2\,506$ without losing this convenience.

**From bits to prime indices.** Number the primes in the order in which we read the bitmap (Figure 14). Write $h=S+2C+1$, and let $B[y,x]$ be the bit at row $y$ and column $x$, counting from the lower-left corner of the halo. Count the set bits in each row, then form their exclusive prefix sums.

$$
q_y=\sum_{x=0}^{h-1}B[y,x],\qquad
P_y=\sum_{v=0}^{y-1}q_v,\qquad n=P_h.
$$

Thus $P_y$ is the number of primes in earlier rows, and $n$ is the number in the halo. For an occupied site, its zero-based compact index is

$$
\operatorname{index}(y,x)
=P_y+\sum_{u=0}^{x-1}B[y,u].
$$

This numbers primes by increasing $b$, then increasing $a$. First count the primes below the point, then those to its left on the same row. Each occupied point writes its packed position $hy+x$ into the resulting list. The index counts preceding *primes*. The packed position counts preceding *lattice sites*. Dividing the latter by $h$ recovers the row, and its remainder recovers the column.

The implementation obtains these counts with *population count*, the number of set bits in a machine word. For a neighbour lookup, it first tests the requested bit. If the bit is set, it adds $P_y$, the population counts of preceding words on that row, and the count of bits preceding $x$ in its own word. With $S=256$ and $C=6$, the $269$-column layout needs at most nine word counts. There is no search through a coordinate list and no separate integer-to-record table covering every lattice site.

In data-structure terms we have a bitset and a dense array of prime positions. The number of set bits before a position is its *rank*. It gives the array index directly. The array converts that index back into coordinates. The same indices address the union–find parent array. We use one occupancy bit per grid point and one connectivity entry per prime.

![From an occupied lattice site to its compact prime record. The bitmap is the actual 50-prime halo of Figure 11. Row 33 starts after 41 primes. Its occupied columns are 2, 28, 32 and 34. Looking up column 34 gives index $41+2+1=44$. We count two set bits in the preceding word and one earlier bit in the current word. The target bit itself is not counted. Bits are drawn in increasing coordinate order, with the least significant bit on the left.](../figures/module322-connectivity.svg){width=100%}

For instance, record 44 in Figure 14 contains $33\cdot37+34=1\,255$. Divide by $h=37$ to recover row 33 and column 34. Counting earlier set bits takes us from those coordinates to 44 again.

**Finding every permitted jump.** The last prime in our full-size tile has $2\,505$ earlier primes. With $K=36$ there are at most 56 earlier *lattice sites* within reach. Moreover, the list of possible displacements is the same for every prime in every tile.

We keep this list in a **precomputed jump-offset table**, denoted by $\mathcal J_K$. Each entry specifies a horizontal and a vertical displacement. Figure 15 (left) shows the resulting checks around one prime.

Each thread loops over the primes assigned to it and, for each prime, over this short table. We can thus find the neighbours by direct lookup in the bitmap without comparing a prime with every other prime in the halo.

We retain only offsets to earlier grid positions, either below the current point or to its left on the same row. Each pair of neighbouring primes is then checked once. This does not restrict the direction of travel. Formally, the table contains the offsets

$$
\mathcal J_K=
\left\{(\delta_x,\delta_y)\in\mathbb Z^2:
\begin{array}{l}
0<\delta_x^2+\delta_y^2\le K,\\
\delta_y<0\ \text{or}\ (\delta_y=0\ \text{and}\ \delta_x<0)
\end{array}\right\}.
$$

The table depends on $K$, not on the tile's position or prime density, and is shared in GPU constant memory.

For each offset, the job first checks that the destination is in the halo. It then tests the bitmap bit and obtains the compact index if the site is occupied. Points outside the annulus or the canonical octant already have zero bits, even when they are Gaussian primes. Each successful lookup supplies one edge to union–find. The number of candidate neighbour positions checked is bounded by

$$
\text{neighbour checks}\;\le\;n\,\cdot\,\bigl|\mathcal J_K\bigr|.
$$

The bars denote the number of offsets. For $K=36$, the table contains 56 offsets, giving at most 56 checks per prime. For $K=40$, it contains 64. Following parent chains and retrying concurrent updates require additional work.

**Joining the local groups.** Figure 15 (right) shows how parent records represent the resulting groups. Initially, every prime is its own group, with $\mathrm{parent}[i]=i$. Following parent pointers reaches a root, whose index identifies the group. For each discovered edge $\{i,j\}$, the job finds both roots. If they differ, it links the larger root index to the smaller one. The CUDA implementation uses atomic compare-and-swap. The link succeeds only if that record is still a root. If another thread has changed it, the union retries with newly found roots. Threads can therefore process different primes concurrently, including edges that meet the same growing component. The reads during these operations must also be atomic (§A.2).

Before extracting the final group identifiers, every thread in the tile's block waits at a barrier until all threads have finished their assigned neighbour checks and unions. The threads then divide a second pass over the primes. Each follows a parent chain to its root and replaces the prime's parent with that root. A second barrier ensures that all these writes are complete before later work reads the compressed array. These barriers coordinate one tile's threads. Different tile jobs remain independent. Each component then has the smallest compact index among its primes as its root. Equal final roots mean equal halo groups, regardless of the order in which threads found their edges.

A parent pointer records membership in a group. It can point well beyond jumping distance. In Figure 15, for example, prime 44 points to prime 0 after compression. A jump between the two would require $K\ge1\,684$. It was a succession of permitted jumps at $K=36$ that put them in the same group.

![Permitted jumps and component records are different objects. At left, the jump-offset table applied at prime 44 in the Figure 11 tile. Four occupied offsets give earlier neighbours 35, 39, 42 and 43. The arc joins 44 directly to 42. Positions beyond the halo are rejected. At right, after all halo edges have been processed, the compressed records point to root 0 for the 49-prime group and root 5 for the isolated prime. Only selected records are drawn, in schematic positions. The dashed pointer $44\to0$ would require a jump of squared length 1684, exceeding $K=36$.](../figures/module322-groups.svg){width=100%}

In graph-algorithm terms, we compute connected components of an **implicit graph**. The prime array stores its vertices, while the bitmap and offset table generate edges on demand. Each discovered edge is immediately consumed by union–find. We store no adjacency list. After compression, the parent array identifies each prime's component in one lookup.

The root numbers identify groups within this halo. We shall give the groups we retain consecutive labels for use in the report (§3.2.4). Recovering an actual path requires a separate search through the permitted jumps.

An empty bitmap gives an empty partition. Exceeding the prime-record capacity, or any earlier candidate overflow, invalidates the TileOp. We cannot use a truncated partition.

<!-- insert A.2 -->

### 3.2.3. Constructing shared ports

Two farmers find the same twelve primes in the strip they share. Using the whole of the first farm's survey we can connect eleven of them. Using the whole of the second we cannot. How many entries should each farmer put in the letter?

Sections 3.2.1–3.2.2 have produced three pieces of working data for each tile.

1. A **prime bitmap**, identifying the Gaussian primes in the halo within the tested annular octant.
2. A **compact prime list**, storing those primes' positions under consecutive indices.
3. A **compressed parent array**, assigning each prime the root of its halo connectivity group.

The jobs agree on every connection available *within the strip*. Once we allow a path to leave the strip and return, their answers may differ. We need to retain both answers and a way of matching the groups to which they refer.

We can construct the ordered port lists from the compact prime list and the halo roots. No primes are generated again, and the bitmap need not be rescanned. Figure 16 takes us back to the 50-prime tile $T$ of Figure 11 and adds its neighbour $U$ immediately below.

Two kernels carry out the work on the four faces, one for face encoding and one for sorting and packing. Section A.3 describes how they divide the work and store the results. We shall mark the groups that reach either collar in §3.2.4.

**1. Select the strip primes.** For a prime $p=a+bi\in V_T$, write

$$
u=a-t_a,\qquad v=b-t_b.
$$

These coordinates are relative to the lower-left corner of the tile proper.

The halo-relative column and row used in §3.2.2 are $x=u+C$ and $y=v+C$. Thus a prime in the first column of the halo has $u=-C$.

For each face $f$, define an along-face coordinate $h_f$ and a signed perpendicular displacement $d_f$.

| Face $f$ | $h_f(p)$ | $d_f(p)$ | Strip condition |
|:---|:---:|:---:|:---:|
| Bottom | $u$ | $v$ | $-C\le v\le C$ |
| Top | $u$ | $v-S$ | $S-C\le v\le S+C$ |
| Left | $v$ | $u$ | $-C\le u\le C$ |
| Right | $v$ | $u-S$ | $S-C\le u\le S+C$ |

In every case the strip-prime set is

$$
F_{T,f}=\{p\in V_T: -C\le d_f(p)\le C\}.
$$

The signed displacement increases upwards on *both* horizontal faces and rightwards on *both* vertical faces. If we measured outwards from each square, the two jobs would use opposite signs. With the convention above they assign the same $(h_f,d_f)$ coordinates to every point of their shared strip, even though one calls the face top and the other bottom, or one right and the other left.

Along the face we keep the full halo range $-C\le h_f\le S+C$. The strip therefore includes the halo corners, where a prime may occur on two faces. Clipping to the tested annulus and canonical octant has already been done in forming $V_T$. No new primality test is needed.

![Exact strip selection and canonical representatives for the Figure 11 tile and its neighbour below. The common face is at $b=1\,000\,008$, with $-6\le d\le6$ and $-6\le h\le30$ in the strip. Hatching excludes points below the inner circle. The remaining 12 Gaussian primes form three ports of sizes 5, 1 and 6. Rings mark their lexicographically first primes. The drawn edges form a spanning forest. Coordinates $(a,b)$ are absolute and $(h,d)$ are relative to the common face. Here $S=24$, $K=36$ and $C=6$.](../figures/module323-order.svg){width=100%}

Figure 16 shows the bottom strip of $T$ and the top strip of $U$. Both jobs select the same twelve primes.

The proper face extends from $a=2400$ to $a=2424$. The first prime of $P_1$ is at $a=2398$ and the rightmost prime of $P_3$ at $a=2430$. Restricting the search to the length of the proper face would omit both.

The rectangular strip contains $(2C+1)(S+2C+1)$ integer lattice points, counting both endpoints in each direction. Here we have thirteen rows and thirty-seven columns, or 481 sites. Only the twelve entries selected from the compact prime list enter the next calculation.

**2. Build the ports.** We can now see why the parent array by itself will not do.

Consider the five primes in $P_1$ and the six in $P_3$ in Figure 16. The parent array of $T$ assigns root 0 to all eleven. The remaining prime, the sole member of $P_2$, has root 5. Using these roots to group the twelve primes would give us two entries on the bottom face of $T$.

After clipping, these same twelve primes make up the entire prime set $V_U$ of the lower halo. Grouping them by their halo roots gives *three* entries on the top face of $U$.

A path from $P_1$ to $P_3$ in the halo of $T$ leaves the strip and returns to it (Figure 11). No such route exists in the halo of $U$. Using whole-halo connectivity to define the ports would therefore give the two jobs different partitions of the same twelve primes.

For each face we therefore initialise a fresh union–find structure on $F_{T,f}$ and join two records exactly when their distinct primes satisfy $|p-q|^2\le K$. Its components are the ports. In Figure 16 both jobs obtain three ports of sizes 5, 1 and 6. **Both reports need three entries on this face.**

For the whole halo we used the offset table $\mathcal J_K$. In the narrow strip the implementation checks every unordered pair of primes. For $m_f$ strip primes this gives $m_f(m_f-1)/2$ distance tests. In this example each job makes $12\cdot11/2=66$ tests.

The whole-halo parent array from §3.2.2 is kept separately. In step 4 it will allow us to report the connection between $P_1$ and $P_3$ in $T$.

**3. Order the ports.** It remains to put the same port in the same position in both lists. Union–find roots identify the strip components internally, but their numerical values are not port identities. For every strip component $P$ choose the representative

$$
\rho_f(P)=\underset{p\in P}{\operatorname{arg\,min}}\;
                  (h_f(p),d_f(p)),
$$

where the minimum is lexicographic. Compare $h_f$ first, then $d_f$ if the first coordinates tie. Sort the components by these representative pairs and number them $P_{f,1},\ldots,P_{f,N_f}$.

A vertical face is ordered bottom to top, breaking ties left to right. A horizontal face is ordered left to right, breaking ties bottom to top. This rule may select a different representative from the prime with the smallest row-major index. Figure 16's third port, for example, is represented by $(2417,1\,000\,012)$ even though it also contains the lower prime $(2428,1\,000\,007)$.

For full-face neighbours, the shared strip, its clipped primes and its permitted edges are identical. The keys above also agree exactly. If $U$ is immediately below $T$, then $t_b^U=t_b^T-S$, so its top-face displacement is

$$
d_{U,\mathrm{top}}(p)=b-t_b^U-S=b-t_b^T
                    =d_{T,\mathrm{bottom}}(p),
$$

and both jobs have $h(p)=a-t_a$. The same calculation applies to a right/left join. Using absolute along-face coordinates would add a constant to every key and leave the ordering unchanged.

For example, the first prime of $P_1$ is one unit below the bottom face of $T$ and 23 units above the bottom face of $U$. On its top face $U$ uses $d=23-24=-1$. Both jobs therefore assign this prime the pair $(-2,-1)$.

Consequently, both jobs identify the same first port, second port, and so on, even though their compact prime indices and whole-halo roots may differ. Section 3.3 specifies the grid alignment.

**4. Associate each port with its halo group.** Let $g_T(p)$ be the final halo root of prime $p$. Every path used to construct a port is also a path in $G_T$, so all members of a port have the same $g_T$ value. One lookup per port therefore supplies the ordered list

$$
R_{T,f}[k]=g_T\bigl(\rho_f(P_{f,k})\bigr),\qquad 1\le k\le N_f.
$$

The position identifies a shared port. The value identifies its group within this halo. Several positions may carry the same value.

In our twelve-prime example the bottom face of $T$ gives $[0,5,0]$ and the top face of $U$ gives $[0,5,2]$. The first and third positions remain distinct in both lists. The repeated zero records the connection through $T$ without requiring $U$ to find the route. These are still roots in the working arrays. Renumbering the groups for the reports gives $[1,2,1]$ and $[1,3,2]$ respectively.

Figure 17 shows a full-size tile $T$ near radius 73 million and its right neighbour $U$. Three consecutive shared ports, $P_5,P_6,P_7$, have roots $[5,5,746]$ in $T$ and $[301,174,174]$ in $U$. Replacing roots by consecutive labels for the groups we keep gives the following entries.

| Shared port | $P_5$ | $P_6$ | $P_7$ |
|:---|:---:|:---:|:---:|
| $T$, right face | $5$ | $5$ | $23$ |
| $U$, left face | $22$ | $19$ | $19$ |

Here we can see the danger of matching equal labels across two reports. Extend the table one position to the left. For $P_4$ we find 21 in $T$ and 23 in $U$. Matching the two occurrences of 23 would connect $P_4$ to $P_7$.

Among the sixteen entries on this face, 21 occurs only once in $T$ and 23 only once in $U$. Neither halo connects $P_4$ to any other port on the shared face. Nor can a jump go directly from the part belonging to $T$ alone to the part belonging to $U$ alone. It would have to clear the entire strip. The proposed match would introduce a connection that does not exist even in the union of the two halos.

We compare labels **within** each report and match positions **across** the reports. The repeated 5 connects $P_5$ to $P_6$ through $T$. The repeated 19 connects $P_6$ to $P_7$ through $U$. Taken together they connect $P_5$ to $P_7$, although neither halo alone does so.

![Shared ports, different halo connections. $P_5,P_6,P_7$ are three of the sixteen ports on the common right/left face of two $S=256$ tiles at $K=36$. Their sizes are 5, 30 and 1 primes. Rings mark the representatives. The path through $T$ leaves the strip on the left and the path through $U$ leaves it on the right. Both panels show the same three jumps within $P_6$. For $P_7$ the two roots 746 and 174 in the table give labels 23 and 19 in the reports. The drawing was reconstructed on the CPU. Section A.5 compares the reports with the bytes returned by two GPUs.](../figures/module323-real-mapping.svg){width=100%}

The path through the first halo reaches one prime of $P_6$. The path through the second starts at a different prime of $P_6$. By construction these two primes are connected within the shared strip. The inset in Figure 17 shows the three jumps which supply this part of the route.

In the $(d,h)$ coordinates of the drawing, the path through $T$ ends at $(-6,59)$ and the path through $U$ begins at $(6,59)$. The distance between them is twice the permitted jump length. Within $P_6$ we can take the following route.

$$
(-6,59)\to(-4,63)\to(1,60)\to(6,59).
$$

The squared jump lengths are $20$, $34$ and $26$, all at most $36$. Start at the representative of $P_5$, at $(-1,38)$. One jump takes us to $(-5,40)$ and ten more take us through $T$ to $(-6,59)$. Count the three jumps inside $P_6$ just once. Six more in $U$ bring us to the sole prime of $P_7$, at $(3,74)$. The walk shown uses $1+10+3+6=20$ jumps. It never visits the representative of $P_6$ at $(1,54)$.

The representative determines the position of a port in the list. To join the two walks it suffices that the last prime of one and the first prime of the other belong to the same port.

For example, $P_6$ contains thirty primes. Both jobs select $(20\,000\,001,70\,207\,030)$ as its representative. The same prime has compact index 542 in $T$ and 540 in $U$. Its port occupies the sixth position in both facing lists.

An empty strip gives an empty list. A prime near a halo corner can contribute to lists on two faces, with both entries referring to the same halo group.

Once the lists are in order we can discard the sort keys. We still need the positions of the primes to determine which groups reach the two collars.

<!-- insert A.3 -->

### 3.2.4. Packing the TileOp report

The bottom list $[0,5,0]$ of our 50-prime tile tells us that the first and third ports connect. To tell whether either port can reach the inner collar we have to look at the primes once more.

We shall give the groups that we retain consecutive labels in place of their halo roots. Which groups do we keep? That depends in part on the collar marks.

**Collar-marking procedure.** The top strip of the tile in Figure 18 contains no inner-collar prime. Yet from its only port we can reach the inner collar. The reason is that the same group contains primes elsewhere in the halo which belong to $I$. We therefore give the marks to the whole group. For a connected component $Q$ of $G_T$, define

$$
m_I(Q)=\mathbf 1\{Q\cap I\ne\varnothing\},\qquad
m_O(Q)=\mathbf 1\{Q\cap O\ne\varnothing\}.
$$

Each mark is one bit. Every prime in $V_T$ participates, including primes outside all four strips. The halo may overlap a collar yet contain no prime of that collar. In that case none of its groups receives the corresponding mark.

In the implementation both radii are integers. We can test membership of either collar without rounding $\sqrt K$. For a surveyed prime with squared radius $n=a^2+b^2$, the two integer comparisons are

$$
\begin{aligned}
p\in I&\iff (n-R_{\mathrm{in}}^2-K)^2\le4R_{\mathrm{in}}^2K,\\
p\in O&\iff (n-R_{\mathrm{out}}^2-K)^2\le4R_{\mathrm{out}}^2K.
\end{aligned}
$$

For a boundary radius $R\ge\sqrt K$, the comparison is equivalent to $(R-\sqrt K)^2\le n\le(R+\sqrt K)^2$. We already know that the prime lies in the annulus. At the inner circle only the upper bound remains to be checked, and at the outer circle only the lower one. The squared test allows both comparisons to be made in integer arithmetic. We assume $R_{\mathrm{in}}\ge\sqrt K$ and that the intermediate values are representable (§A.4).

**Connectivity-encoding procedure.** We retain a halo group if it contains at least one port or has either collar mark. Equivalently, we retain it if any of its primes lies in a face strip, in $I$ or in $O$. This last test can be made before the strip connectivity calculation has finished. A group meeting none of these sets can be omitted. An unmarked group that joins two ports can be indispensable.

We first identify every retained root. We then scan *all* prime records in increasing compact-index order, assigning the next label $1,2,\ldots,g$ when a retained root first appears. We must include primes away from every strip and collar in this second scan. One of them may be the first member of a retained group. Zero is reserved for omitted groups and unused report entries. These **report labels** are consecutive, one-based names for retained halo groups. They are distinct from raw union–find roots and from a port's position in a face list.

For example, record 877 in the full-size tile $T$ of Figure 17 is the first member of its group. We have to read as far as record $1\,550$ to find a member in any strip. Five more groups have appeared in the meantime. Numbering this group at its first strip prime would give it label 30. Scanning all primes after identifying retained roots gives label 25, the one in the actual report. Either numbering would do for connectivity. To reproduce the bytes we need to know which rule was used.

Replace each port's raw root with its report label, leaving the port order unchanged. In the 50-prime tile, roots $0$ and $5$ become labels $1$ and $2$. The bottom list becomes $[1,2,1]$. Its first and third ports belong to the 49-prime group and the middle port to the isolated prime. Both groups meet $I$ and neither meets $O$. The top list is $[1]$. Its sole entry gives us the $I$ mark of the 49-prime group even though the top strip itself contains no prime of $I$ (Figure 18).

![Component-wide marking in the actual 50-prime tile of Figure 11. Rings identify inner-collar primes. Solid circles and a diamond distinguish the two halo groups. The top strip contains no such witness, but its port inherits the mark of the 49-prime group. The component table renumbers raw roots 0 and 5 as report labels 1 and 2. All four ordered lists use these labels. The forest edges are permitted jumps, not parent pointers. Here $S=24$ and $K=36$.](../figures/module324-marks.svg){width=100%}

The report retains groups containing ports or collar primes. A collar-marked group may therefore appear in the report without appearing in any port list. The host program which combines the reports is the **compositor**. The current compositor creates nodes only for groups referenced by ports. It ignores the stored marks of groups without ports.

We must therefore rule out a crossing confined to a group with no port. For a tile of side $S$ we impose the stronger width condition

$$R_{\mathrm{out}}-R_{\mathrm{in}}>S\sqrt2+2\sqrt K.$$

Recall that the margin of the tile is $C=\lfloor\sqrt K\rfloor$ units wide. Every prime of a group without a port lies inside the tile proper, more than $C$ coordinate units from each face. A jump changes either coordinate by at most $C$, so the group cannot gain a connection outside its halo. Its members are at most $S\sqrt2$ apart. Under the width condition any prime in $I$ is farther than this from every prime in $O$. Thus the group cannot contain a crossing. The whole halo may still meet both collars.

**The report contract.** Each valid 256-byte report gives four ordered port-label lists, the retained groups' two collar marks, and a status byte. The limits are 192 ports across the four faces together and 128 retained groups. Repeating a label uses another port entry. It costs no additional group. Conversely, a marked group with no port uses a group label and no port entry.

A halo containing no primes and one whose groups are all omitted both give valid reports. Neither contributes any host nodes. Neither answers the crossing question on its own. Exceeding any checked capacity invalidates the TileOp. In fact, an overflow can force the internal crossing flag on as a precaution against returning a false negative. We reject the run whichever answer it prints.

With these rules we can take the $2\,506$ primes in a full-size halo and reproduce every byte of its report. For our first attempt at *using* a report we can manage with a much smaller example.

<!-- insert A.4 -->

<!-- insert A.5 -->

### 3.2.5. Joining two tile reports

Let us read two reports before reading several billion of them. Can we use the second to connect two groups in the first?

Take the annulus of radii 35 and 47 and allow jumps of at most two units. The collars leave a gap of eight. We require a tile diagonal shorter than eight to exclude a crossing in a group without a port. Six is already too large a side. We also want the halos of tiles separated by a whole tile to miss one another. Each halo extends two units beyond its tile, so a side of four would let them touch.

That leaves five. The tiles in Figure 19 have lower-left corners at $(10,35)$ and $(15,35)$. Their halos contain 23 distinct primes between them, ten in the common strip. These ten form three ports. Read the two facing lists $[2,3,5]$ and $[2,2,3]$ side by side. Can we get from the first port to the second?

![The common face lies at $a=15$. Read the table from the top down. Each row names a group in the left report (L) and one in the right (R). The three ports have 2, 6 and 2 primes. The numbered dots are their first primes in the common order. The two primes at $a=18$ lie one unit beyond the left halo. Below the table we have drawn the connections made at this face.](../figures/letters.svg){width=100%}

Put a finger on L3. Read across to R2. We can now go up a row, since both entries say R2. Read back across and we arrive at L2. We have joined two groups in the left tile without even knowing that $(18,35)$ is prime.

What about L3 and R3? Each tile numbers its own groups. R3 is in the third row and joins L5. We have finished with this face. Its three ports have given us two connected groups,
$$
\{\mathrm{L2},\mathrm{L3},\mathrm{R2}\}
\qquad\text{and}\qquad
\{\mathrm{L5},\mathrm{R3}\}.
$$

**Within a report we follow equal labels. Between facing lists we follow equal positions.**

On paper, give R2 the name A and R3 the name B throughout the right report, taking their marks with them. Try the calculation again.

Back in Figure 19 we can check how the first two ports came to be connected. From $(16,35)$ we jump two units right, two up, then diagonally back to $(17,38)$. Squared lengths $4,4,2$ suffice. The two middle primes lie beyond the left survey. The repeated R2 told us of the connection without telling us any of that.

Can we also reach the outer collar from the first port? Move the outer circle out by one unit. Of the 256 bytes in each report, just one changes. It is the same byte in both.

Byte 212 holds the first eight outer marks.[^bits] At radius 47 the prime $(17,42)$ gives group 3 on the left its outer mark and group 2 on the right its own. On the right, $(20,41)$ also marks group 4. The two bytes read $4$ and $2+8=10$.

The norms of these primes are $2\,053$ and $2\,081$. Both lie between $45^2$ and $46^2$. The outer collar used to begin at 45. It now begins at 46. Both bytes read zero. We can still get from the first port to the second. At 47 we could also reach the outer collar. At 48 the very same primes fall short of it. The left report has an inner mark on group 1. Neither report connects that group to the two ports we have just joined. We shall need other tiles to decide whether the annulus can be crossed.

[^bits]: Count from zero. Four counts, 192 label positions and 16 bytes of inner marks take us to byte $4+192+16=212$. The bit for group $\ell$ has value $2^{\ell-1}$ (§A.4).

## 3.3. The snapped grid

What entitled us to pass from L3 to R2 in Figure 19 simply by staying in the same row? We had placed the squares full face to full face. Both jobs found the same strip of primes and put its ports in the same order.

Let us now place *all* the squares needed to cover the annulus in our octant. We should like to choose the jobs before we find a single prime.

**Choosing the jobs.** Lay down one grid of equal squares. Retain a square if the square itself, including its boundary, contains at least one lattice point in the tested region. We call such a tile **active**. A point on a common side counts for both tiles.

Why is this sufficient? Take any permitted jump $p\to q$ in the region. Every square containing $p$ is active, and its halo contains $q$. Thus some job sees the jump. Merely seeing every prime in one survey or another would give us no such assurance. In §E.1 we can omit one unmarked job, retain all 46 primes and lose a jump every crossing needs.

Consider the right-hand tile $T$ of Figure 19. Its lower-left corner $(15,35)$ lies in both annuli. When we move the outer circle it loses its two outer marks and keeps its place on the list. It still connects the first two ports.

Moving the outer circle from 47 to 48 increases the number of jobs from **28 to 30** (Figure 75). One new square has lower-left corner $(15,45)$ and the other $(25,40)$. The latter contains just two lattice points of the enlarged region, $(25,40)$ and $(26,40)$. Their norms are $2225$ and $2276$. Neither is prime. We send the job all the same.

![Moving the outer circle one unit. On the left each square stands for one job. At right, the dashed outline encloses the halo of $T$. Its 17 primes stay put. The two ringed primes lie between the arcs of radii 45 and 46. Both lose their outer marks. The heavy path still connects two ports.](../figures/job-choice.svg){width=100%}

It is a lattice point in the *tile proper* that earns a job a place on the list. It takes a prime in the *halo* and in a radial collar to give a group a mark.

**Numbering the grid.**

Formally, fix an integer side length $S$ and one integer offset $(o_a,o_b)$ for the whole grid, with $0\le o_a,o_b<S$. The tile at index $(i,j)\in\mathbb Z^2$ is

$$
T_{i,j}=[o_a+iS,o_a+(i+1)S]\times[o_b+jS,o_b+(j+1)S].
$$

Thus every tile begins at a common grid intersection. Its four faces line up with those of its neighbours. This is what we mean by a **snapped grid**. In the implementation $S=256$ and the offset is $(0,0)$. With this zero offset, indices $i,j\ge0$ suffice to cover the octant, including its axis. We use this convention below.

The survey still extends $C=\lfloor\sqrt K\rfloor$ units beyond each side. As in our example, we require
$$
2C<S,\qquad R_{\mathrm{out}}-R_{\mathrm{in}}>S\sqrt2+2\sqrt K.
$$
The first condition keeps apart halos separated by a whole tile. The second excludes a crossing inside a group without a port. The selection rule itself needs neither inequality.

For a larger example take $S=16$ with radii 48 and 112 (Figure 20). The topmost square has only the single point $(0,112)$ in the tested region. Count this square as well. How many numbers do we need to specify all the jobs in a column?

![From geometry to a finite job list. At left, the 24 active closed squares over the tested annular octant, with zero-based job numbers. The shaded sector is the tested region. Hatching marks excess square area. Each large dot is the only tested lattice point of one square (jobs 5, 16 and 21). At right, the same selection as five tower intervals, enumerated column first and then bottom to top. Tile $(3,5)$ is job 19. The diagram shows job selection with $S=16$ and radii 48 and 112. It omits halos and primes.](../figures/module33-grid.svg){width=100%}

Two suffice. The selected rows in each column form a vertical stack, or **tower**. Following the annulus from left to right changes the row range, producing a staircase along the arcs and the diagonal. Neighbouring columns still use the same row boundaries. We need only the first and last row of each tower. We can find them without testing every square in an enclosing box.

**From circles to row intervals.** For the zero-offset grid, every active column lies in the finite range $0\le i\le\lfloor R_{\mathrm{out}}/S\rfloor$. The implementation searches inward from the ends of this range for the first and last columns with an active tile, denoted $i_{\min}$ and $i_{\max}$. In particular $i_{\min}=0$ because the integer point $(0,R_{\mathrm{in}})$ lies in the tested region.

For a column $i$, write $x_i=iS$. The inner and outer circles give the necessary bounds

$$
\begin{aligned}
L_i&=\left\lceil\sqrt{\max\{0,R_{\mathrm{in}}^2-(x_i+S)^2\}}\right\rceil,
&U_i&=\left\lfloor\sqrt{R_{\mathrm{out}}^2-x_i^2}\right\rfloor,\\
j^-_i&=\max\left\{0,\ i-1,\ \left\lceil\frac{L_i-S}{S}\right\rceil\right\},
&j^+_i&=\left\lfloor\frac{U_i}{S}\right\rfloor.
\end{aligned}
$$

The upper-right corner must reach the inner radius, the lower-left corner must not exceed the outer radius, and the square's top must reach $b\ge a$. These conditions give the candidate rows $j^-_i,\ldots,j^+_i$. The term $i-1$ is intentional. Row $i-1$ can touch the octant at the single corner $(iS,iS)$. Requiring $j\ge i$ would discard it. If $j^-_i>j^+_i$, the candidate interval is empty.

These bounds only screen possible jobs. To confirm a candidate $T_{i,j}$ exactly, scan its integer columns $a=iS,\ldots,(i+1)S$. Skip $a$ if $a^2>R_{\mathrm{out}}^2$. Otherwise its admissible integer rows are bounded by

$$
\begin{aligned}
b_{\min}(a)&=\max\left\{jS,\ a,\ \left\lceil\sqrt{\max\{0,R_{\mathrm{in}}^2-a^2\}}\right\rceil\right\},\\
b_{\max}(a)&=\min\left\{(j+1)S,\ \left\lfloor\sqrt{R_{\mathrm{out}}^2-a^2}\right\rfloor\right\}.
\end{aligned}
$$

The tile is active exactly when some scanned column has $b_{\min}(a)\le b_{\max}(a)$, in which case $(a,b_{\min}(a))$ is a witness. Floor and ceiling square roots are evaluated by integer comparisons, using wide products. No floating-point tolerance or positive-area assumption enters this test.

Starting at $j^+_i$, the builder removes inactive rows from the top. Starting at $j^-_i$, it removes them from the bottom. It stores the surviving endpoints as $j_{\mathrm{low}}(i)$ and $j_{\mathrm{high}}(i)$ and includes every row between them.

This saves testing the interior rows. It also leaves us something to prove. We selected squares by the presence of an *integer point*. Even if the arc passes through a square, what guarantees such a point in every intermediate row? Section 4 proves that there are no gaps in a tower under our assumptions, including at the boundaries. The program also checks tower shape, endpoint shifts and diagonal neighbours.

**Tile identities and order.** Enumerate columns by increasing $i$, and rows within each tower by increasing $j$. If $h_i=\max\{0,j_{\mathrm{high}}(i)-j_{\mathrm{low}}(i)+1\}$ and $q_i=\sum_{k=i_{\min}}^{i-1}h_k$, the zero-based job number is

$$
\operatorname{id}(i,j)=q_i+j-j_{\mathrm{low}}(i).
$$

The pair $(i,j)$ identifies the square. Its job number gives the position of the corresponding report in the ordered list. The host keeps that position and passes the lower-left corner $(iS,jS)$ to TileOp. No coordinate field is needed in the report (§A.4). This ordering places no restriction on the direction of a walk. In Figure 20, column 3 starts at row 2 and job 16, so tile $(3,5)$ is job $16+(5-2)=19$.

**Clipping at the boundaries.** A square may protrude beyond either circle or the bisector $a=b$. The first column touches the imaginary axis $a=0$, and its halos extend across it. Every halo remains the full rectangle specified in §3.2, while its graph retains only primes satisfying the closed annulus and octant inequalities. Near the imaginary axis, negative-$a$ halo positions are discarded and valid axis primes remain. Along the entire bisector, positions with $b<a$ are discarded, including portions of squares in many columns. A protruding square is an ordinary clipped job. A capacity overflow is a separate failure that invalidates its report (§3.2.4).

**Why alignment matters.** Two active tiles adjacent in the same row share a complete left/right face. Tiles adjacent in the same column share a complete top/bottom face. Their halos contain the same strip around that face, clipped to the same tested region. Both jobs therefore find the same ordered ports independently (Figure 12). The composition stage can match the first port with the first, the second with the second, and so on. It needs neither the ports' prime coordinates nor communication between the jobs.

In indices, right/left matching joins $(i,j)$ to $(i+1,j)$, and top/bottom matching joins $(i,j)$ to $(i,j+1)$, whenever both jobs exist. A face whose neighbour is absent is **exposed**. It supplies no cross-tile match. Exposure does not set an $I$ or $O$ mark. Only collar-prime membership does. The computation adds no reflected jobs or artificial links across $a=0$ or $a=b$. The symmetry argument relating this clipped-octant computation to the full-annulus question is a separate obligation in Section 4.

**A misaligned pair.** It is tempting to fit the grid a little closer to the arc by shifting individual columns. A displacement of one unit can already give a false crossing. Take the annulus of radii 35 and 48 with $K=4$, $S=5$ and $C=2$. A direct search finds no crossing. Put the lower-left corners of two neighbouring tiles at $(20,30)$ and $(25,30)$.

The common face lies at $a=25$. In columns 23 to 27 inclusive, from row 28 to row 37, the seven strip primes form four ports. Call them $A,B,C,D$ from the bottom up. In the left halo we can reach $D$ from $(20,31)$ in $I$. In the right halo we can reach $(29,36)$ in $O$ from $C$. These are different ports in both lists.

Now move just the left tile up one unit (Figure 21). Its strip loses $A$, the single prime $(25,28)$, and acquires $E$, the pair $(23,38),(25,38)$. Both paths to the collars survive. The two lists now refer to $B,C,D,E$ on the left and $A,B,C,D$ on the right.

![Columns 23 to 27 after the move. The shaded rows 29 to 37 belong to both strips. The hatched rows 28 and 38 belong to just one strip each. Read the two lists upwards. A filled entry has a route to a collar. Each cross joins two different ports. The heavy lines on the map are the two walks.](../figures/slide.svg){width=100%}

The reported labels are $[1,3,2,5]$ and $[1,2,4,6]$. In the first list group 2 carries the inner mark. In the second, group 4 carries the outer mark. Both occur in position three. Matching those entries would give us a crossing.

The third port on the left is $D$, and the third on the right is $C$. Even the closest pair of primes, $(26,35)$ in $D$ and $(27,32)$ in $C$, have squared distance ten. We allow four. Both jobs see all four primes in $C$ and $D$ and agree on every jump among them. Each list has four entries and each third port contains two primes. Even checking both counts would miss the error.

Lift the other square one unit as well. The two third ports are now both $D$. The spurious crossing disappears. Translating the grid as a whole preserves the correspondence. An earlier prototype allowed individual columns to move. It had to store coordinates along the face and translate them when matching overlapping faces. The snapped grid lets us dispense with those coordinates.

**Corner connections.** Diagonally adjacent tiles meet only at a corner. Their halos overlap in a square around that corner. We have included this square in the face strips by extending each strip through the halo corners.

Suppose an active tile shares a face with each diagonal tile. Its halo contains the same square. A prime in that square belongs to a port on each of the two relevant faces of the intermediate tile. Both ports carry the same halo-group label. Two ordinary face matches therefore carry the connection between the diagonal tiles. Section 4 establishes the existence of an active intermediate tile under our geometric assumptions.

## 3.4. Composing the tile reports

A tile report gives us the connections between its ports even after we have discarded the primes which provided them. We can make much the same saving a second time.

Suppose we have combined the reports up to and including one complete column. Any later column can attach to the region already processed only through the ports on the right of this column. Two of these ports may be connected by a route which goes back several columns. We should like to discard the earlier reports and keep the connection.

We therefore retain the right-hand ports, the connections between them through **all the columns processed so far**, and the collar marks acquired along the way. We call this the **live frontier**.

Given valid reports on the aligned grid, the host can do both calculations by union–find. We first describe the graph whose components we want.

### 3.4.1. Joining reports and detecting a crossing

A report label names a group only within its own tile. The host identifies a group by the pair $(T,\ell)$, its tile and local label. Repeated occurrences of $\ell$ on any of that tile's faces refer to the same node. Write $L_{T,f}[k]$ for the label at port position $k$ on face $f$, whose list has length $N_{T,f}$. The labels that create nodes are precisely

$$
\Lambda_T=\{L_{T,f}[k]:f\text{ is a face},\ 1\le k\le N_{T,f}\}.
$$

Thus a group with several ports creates one node. This includes a group whose only ports are on faces without neighbours. Its collar marks still belong to the group. A stored collar-marked group with no port creates no node. As we saw in §3.2.4, such a group cannot leave its tile and the gap between the collars exceeds the tile diagonal.

For active neighbours $T,U$ sharing faces $f,\bar f$, the host requires equal list lengths and joins

$$
(T,L_{T,f}[k])\ \sim\ (U,L_{U,\bar f}[k]),
\qquad 1\le k\le N_{T,f}=N_{U,\bar f}.
$$

These matches define the **report graph**. Its vertices are the pairs $(T,\ell)$ and each match joins two such vertices. The host checks that the counts agree. The common strip and the order of its ports justify matching the entries. A missing neighbour supplies no edge. At a corner the two ordinary face matches through the intermediate tile suffice.

As the host makes these matches it uses union–find to compute the connected components of the report graph. We need neither an edge list nor any change to the reports.

**Why keep repeated entries?** Take the full-size tile $T$ in Figure 17, this time with the neighbour below it. There are 118 primes in their common strip, forming 22 ports. Each tile uses just 16 different labels on this face. Here are the first six entries of the two reports.

| Port | 1 | 2 | 3 | 4 | 5 | 6 |
|:---|:---:|:---:|:---:|:---:|:---:|:---:|
| Upper tile | 12 | 1 | 13 | 14 | 14 | 2 |
| Lower tile | 20 | 17 | 9 | 21 | 22 | 9 |

Strike out every occurrence of a label after its first appearance in each list. Both lists now have 16 entries. The fifth entries have become 2 on the upper tile and 22 on the lower tile. A direct search of all $3\,440$ primes in the union of the two halos puts these groups in different components, of 63 and 21 primes. We have invented a connection.

We have also lost one. The second 9 told us that ports 3 and 6 connect through the lower halo. Indeed, we can go from one representative to the other in eight jumps. This connects groups 13 and 2 of the upper tile. It was the *repetition* we needed. Keeping all 22 positions recovers the direct answer for every one of the $118\times118$ pairs of shared primes.

**How often can a path change tiles?** To go from a prime $u$ in the left halo to a prime $w$ in the right we might try each shared prime $v$ in turn, looking for a path from $u$ to $v$ in the first halo and from $v$ to $w$ in the second. This would allow us to change tiles only once.

Take $u=(8599,8656)$ and $w=(8608,8667)$ in the example below. At $K=10$ the ten primes in the overlap form three ports of sizes 3, 3 and 4. From $u$ we can reach only port 1 within the left halo. Working backwards from $w$ within the right halo we can reach only port 3. There is no common prime at which to make the change.

![All 23 primes in two unclipped halos. The tiles have $S=7$, $C=3$ and lower-left corners $(8596,8659)$ and $(8603,8659)$. The path from $u$ to $w$ takes eleven jumps. Solid arrowheads mark the portion of the path in the left halo. Open arrowheads mark the portion in the right halo. At each numbered prime the path switches tiles through the indicated port. The broken line would require a jump of length four.](../figures/handover.svg){width=100%}

Yet we can go from port 1 to port 2 in the right halo. Return to the left halo at port 2 and we can reach port 3. There we change to the right halo once more and finish the walk. Taking connected components of the report graph allows all three changes. Each change uses a shared prime and costs no jump.

How much further would we have to jump if we insisted on changing tiles only once? In this example we should have to allow jumps of four units. There is even a test on the two lists alone for deciding whether a single change always suffices (§B.1.3).

**Combining the marks.** We can now follow connections through as many tiles as necessary, revisiting earlier tiles along the way. To decide whether any such route joins the collars, each node starts with its group's reported collar bits. A merge combines the bits by logical OR. Thus for each component $D$ of the report graph we have

$$
m(D)=\bigvee_{(T,\ell)\in D}\bigl(m_I(T,\ell),m_O(T,\ell)\bigr),
\qquad
\mathit{span}\iff\exists D:\ m(D)=(1,1).
$$

A component can acquire $I$ from one tile and $O$ from another. To combine the marks the host need never see the primes from which we computed them.

Let us follow all six matches in a row of three tiles, $A,B,C$ (Figure 51). Before reading the last report, try to say which of the two ports on the right of $B$ can already reach $I$.

| Tile | Left-face labels | Right-face labels | Collar marks |
|:---|:---|:---|:---|
| $A$ | $[\,]$ | $[1,2,1,3]$ | Group 1 meets $I$. |
| $B$ | $[2,2,3,1]$ | $[2,3]$ | None. |
| $C$ | $[1,2]$ | $[\,]$ | Group 1 meets $O$. |

All top and bottom lists are empty. Here we specify the reports directly to illustrate composition independently of prime generation.

At the $A$–$B$ interface, port 1 joins $(A,1)$ to $(B,2)$ and port 2 joins $(A,2)$ to that same node $(B,2)$. Consequently, groups 1 and 2 of $A$ become connected through $B$, although $A$'s own survey did not connect them. Port 3 joins $(A,1)$ to $(B,3)$, so groups 2 and 3 of $B$ also become connected, this time through $A$. Port 4 joins $(A,3)$ to $(B,1)$ in a separate component. In particular, $(A,1)$ and $(B,1)$ remain separate despite their equal numbers.

![Composing three schematic reports. Large nodes are tile-local groups, small squares are port-list entries, and dashed links match equal port positions across a shared face. Solid lines associate entries with their local groups. Neither kind of line depicts a geometric jump. The original marks are $I$ on A:1 and $O$ on C:1. The lower boxes give the two components after all six shared-port matches.](../figures/module34-composition.svg){width=100%}

Tile $B$ has no collar marks, yet it supplies an essential connection. After joining $A$ and $B$, the component containing $(A,1)$ carries the $I$ mark to both $(B,2)$ and $(B,3)$. The next two matches join these groups to $(C,1)$ and $(C,2)$. Since $(C,1)$ carries $O$, the resulting six-node component has both marks. The component containing $(A,3)$ and $(B,1)$ remains unmarked and separate. An unmarked group can be just as necessary to the crossing as the two groups supplying the marks.

Notice that $B$'s report still puts groups 2 and 3 in different components. This is correct within its halo. The connection between them belongs to the host's calculation. It goes through $A$, the very tile we should like to discard.

### 3.4.2. Keeping the live frontier

Stop just before adding $C$. The two ports on the right of $B$ have local labels $[2,3]$. If we kept only this list we would lose both the connection through $A$ and the inner mark.

Give this combined component the number 1. In place of $[2,3]$ the next column will see **$[1,1]$**, with a single inner mark on component 1. We retain both positions because the next tile may offer a different connection at each. The number 1 belongs to the frontier and can be chosen afresh at each column. We can now discard $A$.

The same rule works for a column of any height. Give each port on its right a pair $(j,k)$, where $j$ is the tile row and $k$ the position in that tile's right-face list. After column $i$ the set of these entries is

$$
F_i=\{(j,k):T_{i,j}\text{ is active},\ 1\le k\le N_{T_{i,j},\mathrm{right}}\}.
$$

Two entries of $F_i$ belong to the same class exactly when the reports processed so far connect them, possibly through earlier columns. This partitions $F_i$ into classes. Each class carries the two collar marks of its entire component. We keep even a class with neither mark. A later tile may bring the inner mark to one of its ports and another tile the outer mark to a second port.

In Figure 22 the component containing group 3 of $A$ and group 1 of $B$ has no port on the right of $B$. No later report can join it. We say that this component **retires**.

Now add $C$. Its first port supplies the outer mark. The component already carried the inner mark, so we have a crossing. Yet $C$ has no port on its right. This component retires too, leaving the frontier empty.

![One frontier transition in the three-tile example. After $A$, four right ports refer to three components. Joining $B$ merges the first two components and connects groups 2 and 3 of $B$ through group 1 of $A$. The third component retires. Both right ports of $B$ now lead to one component marked $I$. Tile $C$ adds $O$ and the last component retires. We have to remember the crossing even though the frontier is empty. The arrows indicate processing order. The paths are undirected.](../figures/module34-frontier.svg){width=100%}

**Remembering a crossing.** Suppose that in this schematic example $C$ had supplied the very same lists with no outer mark. We should have finished with exactly the same empty frontier. This time there would have been no crossing.

We therefore record a crossing before letting a component retire. We keep a Boolean variable $\mathit{span}$, initially false. As soon as a component acquires both marks we set $\mathit{span}$ to true. It remains true for the rest of the scan.

The frontier says how a future route can use the past. The bit says whether we have already succeeded. To advance one column we proceed as follows.

1. Read its tile reports in increasing row order. Create a node for each group named by a port, load its marks and join vertical neighbours.
2. Match the new left ports to the old frontier at the same rows and port positions wherever both tiles are present. In both steps, combine marks on every join and record any crossing before retiring components.
3. Keep one entry for every new right port, including those on exposed faces. Give entries in the same component a common number and retain that component's marks. All other components retire. Discard their marks along with them, even if they were the ones that set $\mathit{span}$.

A complete empty column clears the frontier. No match skips across the gap. An empty frontier with $\mathit{span}$ false tells us nothing about a crossing wholly in later columns. Our protocol requires every scheduled column for a negative answer.

With valid inputs we may stop at the end of the first column in which we find a crossing. If we stop, the positive answer itself records the fact. If we continue, one bit suffices to remember it irrespective of how many components retire. In addition to this mathematical state the host keeps the latest column of reports for the next matches.

**The same frontier with and without a crossing.** The distinction arises even with a nonempty frontier and actual Gaussian primes. Take $K=4$, tiles of side five and the same two annuli as before. Fix the inner radius at 35 and put the outer circle first at 47 and then at 48. Both grids have seven columns numbered 0 to 6. We continue both computations to the end.

At outer radius 47, two of the 28 reports suffice to establish a crossing. Keep the right-hand tile of Figure 19, but this time pair it with the one below it. Let $A$ be tile $(3,7)$ and $B$ the tile $(3,6)$ immediately below it. Their facing lists both read $[2,1]$. Matching the first entries joins group 2 of $B$, marked $I$, to group 2 of $A$, marked $O$.

The shared port contains $(15,34)$. In $B$ we can reach it in one jump from $(15,32)$ in the inner collar. In $A$ we can continue to $(17,42)$ in the outer collar. This is the seven-jump path of §1.5. Its last prime is at distance $\sqrt{2053}\simeq45.31$, just inside the outer collar, which starts at 45. The host first finds a crossing in column 3. At outer radius 48 the same path falls short, since the outer collar now starts at 46.

After column 4, number the frontier classes from one in order of first appearance, reading upwards. Here are the right-face lists in rows 4 to 8, **in both computations**.

$$
[1]\quad[1,2,3]\quad[1,2,3,4]\quad[4,5]\quad[5].
$$

Classes 1 and 4 carry the inner mark. Class 5 carries the outer mark. Classes 2 and 3 have neither. By now the component which joined the collars at radius 47 has retired. At radius 48 no crossing has been found. Thus the lists, their partition and every one of their marks agree, but the values of $\mathit{span}$ differ. After column 6 both frontiers are empty and the answers are still different.

The two annuli are different. Even the primes in corresponding ports may differ. In row 8, for instance, $(23,42)$ joins three other primes in the last port when the radius increases to 48. What agrees is precisely what we retained about the live connections. From that information alone we cannot tell whether an earlier component joined the collars.

**The role of the corner tile.** There is another way to follow the crossing at 47. Let $C=(2,7)$ and $D=(2,6)$ be the tiles immediately to the left of $A$ and $B$. All four halos contain $(15,34)$. We could make the first jump in $D$ and continue in $A$. The reports of $D$ and $A$ alone cannot tell us this.

The tiles meet only at a corner. With no coordinates in the reports and no common face, the host cannot identify the shared prime. Adding $C$ lets us match $D$ to $C$ and $C$ to $A$. Both matches use ports containing $(15,34)$. The connection costs two matches and no extra jump. Section F.2 checks exactly which subsets of the 28 reports suffice.

**Size of the frontier.** In a full-size example at $K=36$, take inner radius $80\,000\,000$ and width $15\,782$. All 63 reports of the first column are in the saved verification sample. A separate enumeration finds $144\,964$ distinct primes in the union of these halos, including $7\,333$ in the strip on the right.[^frontier-check]

The 63 reports give $1\,175$ right-face entries referring to 847 local groups. Joining vertical neighbours leaves 714 classes. Two carry the inner mark and two others the outer mark. The remaining 710 are unmarked. We keep all 714 for the next column.

[^frontier-check]: The direct enumeration and a separate reading of the saved reports in `paper/evidence/frontier` compare all $1\,175$ entries and their marks. The direct enumeration tests off-axis norms with the first twelve prime bases ([Sorenson and Webster, Theorem 1.1](https://arxiv.org/pdf/1509.00864#page=2)).

At fixed tile size and annulus width, the number of tiles in a column has a bound independent of radius (Theorem 15). With fixed report capacities this bounds the connectivity state that must pass from one column to the next. The grid table, working storage, reports waiting to be read and any information retained to reconstruct a path have their own costs.

<!-- insert B.1 -->

## 3.5. Executing the complete computation

We can produce the reports in any order. To use the frontier we must read them a complete column at a time, from left to right.

Before constructing the grid, the CPU checks the input ranges. Our standard runs can also reject a choice of radii on account of a prime near the edge of a collar (§5.2). This is an extra precaution in selecting the radii. The algorithm itself uses the full radial collars.

The CPU constructs the grid and prepares the shared arithmetic tables. To keep many GPU threads busy, we send the device a set of tile jobs at a time. We call this set a **batch**. A column is a unit of the grid. A batch is a unit of work. Even when the host requests several whole columns, the GPU may process only part of one at a time. The host puts each report in its prescribed position and gives the compositor complete columns in order, including any empty scheduled columns (§B.2).

With several devices a column may arrive out of order. We read consecutive complete columns up to the first missing index and set the rest aside. This gives us exactly the frontier we should have had if the reports had arrived in order. The cost is space for the waiting reports (§7.2).

On finding a crossing (`SPANNING`), we can stop at the end of the column and check a path of prime coordinates. In the runs reported here we require every scheduled tile and column before accepting a negative answer (`MOAT`, §4.6). An interruption before either conclusion leaves the question open.

Overflow invalidates the run even when the program reports `SPANNING`. A sample of local reports cannot certify a negative.

We have now explained how to carry out the calculation. It remains to prove that we may discard the primes, and then the earlier reports, without changing the answer (§4). Whether a particular run performed this calculation correctly is a separate question (§5).

<!-- insert B.2 -->
