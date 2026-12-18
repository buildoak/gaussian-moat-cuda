---
header-includes:
  - '\usepackage{float}'
  - '\floatplacement{figure}{H}'
  - '\usepackage[font=small,labelfont=it,textfont=it]{caption}'
  - '\usepackage{needspace}'
  - '\clubpenalty=10000'
  - '\widowpenalty=10000'
  - '\setcounter{figure}{8}'
---

# 3. The algorithm

I had spent a fair amount of time thinking about how to divide a ring into smaller rings, arcs of rings and stripes running across rings. On 7 April I asked a much simpler question. Why don't we just cover the whole thing with squares of side 256?

We will have to pay for the parts of a square that stick out of the ring. We will also do some of the work twice. In return I should like to ask for four things.

1. **Independent computation.** Each job must find primes and their local connections without waiting for another job's results.
2. **Bounded working memory.** Each job must process a limited region with a controlled amount of temporary storage. Increasing the search radius should add jobs, not enlarge the graph each job must hold.
3. **Compact reports.** Minimise the information each job exports, retaining only what the composition stage needs to recover connectivity across regions.
4. **Faithful composition.** Combining those reports must preserve the connectivity needed for the annular crossing question: neither inventing connections nor losing routes that pass through several regions.

The first two are quite easy. We could meet the fourth by sending a list of all the primes and all the jumps between them. Much of the work in this section is in meeting the last two at the same time.

[^tiles]: Mostly a joke: GPUs do not require square geometry. Yet this change of viewpoint genuinely helped the author find the construction. The annular region remains; it is the unit of local work that becomes square.

[^irs]: Also known as Impala Reporting Service.

## 3.1. Algorithm overview

We begin by giving §1.4 the mathematical detail needed to specify the computation; Figure 9 illustrates the sets below. Recall from §1.1 that reflections across the axes and diagonals preserve Gaussian primes and distances. The question is defined on the full annulus. The computation uses its canonical octant, $0\le a\le b$, retaining every prime there and every permitted jump between them. Section 4 justifies recovering the full-annulus crossing answer from this symmetry reduction.

Fix the squared jump limit $K$. Choose radii $0<R_{\mathrm{in}}<R_{\mathrm{out}}$, with $R_{\mathrm{out}}-R_{\mathrm{in}}>2\sqrt K$. The primes in the tested annulus and its two collars are

$$
\begin{aligned}
A&=\{p\in\mathcal P:R_{\mathrm{in}}\le |p|\le R_{\mathrm{out}}\},\\
I&=\{p\in A:|p|\le R_{\mathrm{in}}+\sqrt K\},\\
O&=\{p\in A:|p|\ge R_{\mathrm{out}}-\sqrt K\}.
\end{aligned}
$$

Let $G_A$ be the finite graph with vertex set $A$, joining distinct primes $p,q$ whenever $|p-q|^2\le K$. Our main question is whether

$$
\exists\,p\in I,\quad \exists\,q\in O:\qquad p\longleftrightarrow_{G_A}q,
$$

Here $p\longleftrightarrow_{G_A}q$ means that there is a finite sequence $p=p_0,p_1,\ldots,p_m=q$ of primes in $A$, with $0<|p_{j+1}-p_j|^2\le K$ at every step. Connectivity therefore allows a sequence of permitted jumps, not just one jump.

The definitions above specify the crossing question. Our implementation imposes additional conditions on tile size, annulus width and numerical range. We introduce each where it becomes necessary and collect them in Appendix B.2.1.

\needspace{8\baselineskip}

The computational task is to answer the following question efficiently in parallel: **does any prime in the inner collar connect to any prime in the outer collar?** One connected pair is enough for a positive answer; a negative answer must rule out every such pair.

Recall our impala: it may jump no farther than $\sqrt K$. We allow it to start at **any prime in the inner collar** and ask whether it can reach the outer collar. The starting prime may be unreachable from the origin. If no such crossing exists, the annulus establishes a moat; a crossing alone does not establish a route from the origin.

![The sets A, I and O in the canonical octant of a small example. Dots are actual Gaussian primes; the shaded bands locate the collars, each of radial width $\sqrt K$. The highlighted path is one checked positive answer for this example, not a campaign result. Its connection to the origin is not tested.](../figures/module3-annulus-question.svg){width=94%}

How can we organise this computation into independent jobs? We first explain the design intuition; the following subsections specify its components, and Section 4 proves correctness.

Gaussian primes give us a useful freedom: we can generate every prime in a bounded region without exploring any other region. For the fixed-$K$ problem considered here, the jump rule is the same at every radius. Each region's local graph and connected groups can therefore also be computed independently. What remains unknown is how these local groups connect through other regions.

These regions give us independent jobs for the GPU. The annular searches of Section 2 suggest rings; here, the GPU “thinks in tiles.”[^tiles] Fixed-size squares provide regular pieces of the integer lattice, each with a bounded number of positions to examine.

The impalas now encounter an agricultural revolution: we divide their land into square plots and assign each plot to a farmer (Figure 10). No land in the tested region is left unallocated. Squares along the curved boundaries extend beyond the annulus to keep the grid aligned; these extra portions do not enlarge the graph being tested. Each farmer surveys independently and reports to the Inter-plot Reachability Service (IRS).[^irs] The IRS must determine whether the annulus can be crossed, without repeating the surveys or asking the farmers to negotiate with their neighbours.

Independent surveys must account for connections across plot boundaries. A farmer looking only within its own plot could miss a jump whose landing point lies just outside. Each farmer therefore also surveys a margin of neighbouring land, wide enough to include every possible landing point in the tested region for a jump from its plot. The extension is $\lfloor\sqrt K\rfloor$ units in each coordinate direction: coordinate differences are integers, and neither can exceed $\sqrt K$. This margin is the **tile collar**; the square and its margin together form the **halo**. The local graph contains the Gaussian primes that lie in both the halo and the annulus; when computing the canonical octant, it also excludes primes outside $0\le a\le b$.

For both $K=36$ and $K=40$, the tile collar is six units wide. Although $\sqrt{40}\approx6.325$, a coordinate difference of seven already gives squared distance at least $49>40$. The annulus's radial collars are different: their width remains $\sqrt K$, without rounding down.

The difficult part is the **report contract**: how little information can a farmer send while preserving the connections the IRS needs? The report must let the IRS combine local connections into routes across plots, including routes that leave a plot and return, and determine whether they reach $I$ or $O$. We aim to retain only what this decision requires, not the whole local graph.

![Conceptual farmland in the canonical octant, not a campaign layout. The grid covers the tested region. One farmer's plot and tile collar are highlighted; together they form its halo. The top point $(0,112)$ is already covered. The exact job list in §3.3 also includes the square touching it from above.](../figures/module3-snapped-grid.svg){width=100%}

\Needspace{9\baselineskip}

This division of work gives four steps: assign overlapping surveys, compute local groups, compress their connections, and combine the reports to decide whether $I$ connects to $O$. The next subsections define the report format and how the IRS combines it.

1. **Assign the land.** Cover the tested region with aligned squares, allowing boundary plots to extend beyond the annulus. Give each farmer one square and its tile collar to survey, counting only primes in the tested region. The overlapping surveys capture jumps across plot boundaries.

2. **Find the local connections.** Each farmer generates the primes in its survey and groups them using permitted jumps. Two primes belong to the same local group when a sequence of jumps through the surveyed primes connects them. These are the local **connected components**. Separate local groups may still connect through land this farmer has not surveyed; no other farmer's results are needed to compute them.

3. **Report to the IRS.** Farmers near the annulus boundaries have an additional responsibility. Wherever a survey meets an inner or outer collar, the farmer identifies its primes and marks the local groups containing them as reaching $I$ or $O$. Every farmer then sends a compact description of the local connections needed to combine surveys, together with any such marks. The report preserves distinctions between groups, not the list of jumps within each one. This is the **tile operator**, or TileOp.

\Needspace{9\baselineskip}

4. **Recover the crossing answer.** The IRS determines which reported local groups belong to the same connected group across the tested region. When groups join, the combined group retains their $I$ and $O$ marks. Thus an inner-collar mark can become connected to an outer-collar mark through a chain of reports. A group with both marks establishes a crossing; if all required reports have been combined and none has both, there is no crossing. The IRS works with these summaries, without surveying the primes again.

A farmer cannot report only “my plot can be crossed.” One plot may contain several disconnected groups, and their identities matter. Equally, two groups separate within one survey may connect through a neighbour's land: an impala can leave the surveyed region and return elsewhere. The IRS must recover such routes without merging groups that have no connecting path.

The GPU executes the independent tile jobs; the host composes their reports. Later subsections define the survey margins, shared contacts and report construction. Section 4 proves that composition preserves the crossing answer and justifies using the canonical octant from §1.1.

## 3.2. The Tile Operator (TileOp)

Each square plot of land in §3.1 is a **tile** $T$: a closed, axis-aligned square in the complex plane, with integer-coordinate corners and fixed side length $S$. We call this square, including its boundary but excluding the surrounding collar, the **tile proper**. One independent job takes its position and size, the squared jump limit $K$, and the annulus bounds; it generates the Gaussian primes in its survey, computes their local connections, and returns a compact record. We call this computation the **Tile Operator**, or **TileOp**, and denote its result by $\operatorname{TileOp}(T)$. The snapped grid in §3.3 fixes the tile's position and aligns its interfaces with neighbouring jobs.

The survey includes the tile proper and a surrounding margin of $C=\lfloor\sqrt K\rfloor$ coordinate units, together called the **halo**, $H_T$. A permitted jump changes either integer coordinate by at most $C$, so this margin includes every possible landing point for a jump from the square; $C=6$ for both $K=36$ and $K=40$. Using the annular prime set $A$ and graph $G_A$ from §3.1, the job's local graph is

$$
V_T=\{p=a+bi\in A\cap H_T:0\le a\le b\},
\qquad G_T=G_A[V_T].
$$

Here $G_A[V_T]$ retains precisely these primes and every permitted edge between them. The job generates $V_T$ and uses union–find to compute the connected components of $G_T$. Two primes share a local group precisely when a sequence of permitted jumps through surveyed primes connects them. A **halo-group label** is a tile-local number identifying one such group. Common read-only arithmetic tables are shared, but no job needs another job's primes or connectivity results. Separate local groups may still connect through regions outside this survey.

The square has four **faces**: its four boundary line segments. For each face, we define a **strip** within the halo: it extends $C$ units to either side of the face's line and along the full halo, including its corners. We require side-adjacent tiles to meet full face to full face, with no shifted or partial-face joins (§3.3). Their strip is then the overlap of their halos; both jobs retain the same primes after clipping to the tested region (Figure 12). Each job performs a separate union–find calculation on the strip's primes, joining pairs within the jump limit. The resulting connectivity groups use only primes in that strip; each group is a **port**. Applying the same connectivity and ordering rules gives both jobs identical ordered ports without exchanging data: one entry represents a whole strip group. Full-face alignment therefore supports both reproducible interfaces and compact reports: matching ports by their positions in the ordered lists removes the need to transmit port coordinates.

Ports provide the shared interface for combining independently computed local graphs. Each port is reported with the halo-group label of the group containing it. Two distinct ports receive the same label precisely when a route in $G_T$ connects them (Figure 11), even if no route within their strip does. The algorithm that determines whether the annulus can be crossed matches corresponding ports across neighbouring tiles and merges the local groups they represent. The group numbers themselves need not agree between tiles: shared port positions identify the connection, while group numbers describe connectivity within each tile.

Tiles near either annular boundary have an additional task. Recall that the annular collars contain the primes within radial distance $\sqrt K$ of the inner and outer boundaries:

$$
I=\{p\in A:|p|\le R_{\mathrm{in}}+\sqrt K\},
\qquad O=\{p\in A:|p|\ge R_{\mathrm{out}}-\sqrt K\}.
$$

Geometry determines whether a tile halo can meet either collar, even when the tile proper does not. The overlapping area may contain no Gaussian primes; a group receives a collar mark only when one of its primes belongs to $I$ or $O$. The job therefore checks the surveyed primes for this membership and marks their entire local groups within the tile. A group's $I$ mark means that it contains at least one inner-collar prime; its ports need not themselves contain that prime. The same rule applies to $O$. Composition retains these marks when groups join, allowing a chain of reports to connect the two collars.

The implementation packs the result into a fixed-capacity record (Appendix A.4), containing four ordered lists of port-to-group labels and the retained groups' $I/O$ marks. Prime coordinates and individual jumps are omitted: the report preserves which shared contacts connect through the halo and which collars their groups reach. Figure 11 follows this transformation from area to record. The next four subsections explain prime generation, local connectivity, shared-port construction, and marking and packing, including the validity conditions. Section 3.3 supplies the grid geometry; Section 4 proves that the reports compose faithfully under its assumptions.

I originally had radii above $10^8$ in mind. Taking the same program inwards is an interesting way to break it. On average the primes get denser, while the number of places in a report stays exactly the same. For example, a full diagnostic scan at $K=32$ from $4\,823\,055$ to $4\,855\,823$ processed $1\,919\,509$ tiles with zero reported overflows and saved 512 reports for comparison. This is one observation. There is no radius in this paper above which we promise that every report fits. The program checks the capacities as it goes. A single overflow invalidates the run.

\clearpage

![One independent TileOp computation. The first three panels show the same square and halo, with 50 actual Gaussian primes forming groups of 49 and 1. Panel 2 distinguishes bottom-strip ports $P_1$ and $P_3$ but joins them through the halo, giving $[1,2,1]$. Its faint edges form a spanning forest, not the full edge set. Step 3 marks every group containing an $I/O$ prime; groups without collar primes remain unmarked. Here both groups meet $I$, neither meets $O$. Illustrative $K=36$, $S=24$; production uses $S=256$.](../figures/module32-intuition.svg){width=100%}

![Two independent jobs construct the same interface. Their halos overlap in the shared face strip. Each job computes connectivity using only this strip's primes, then orders the groups by their first prime in a common coordinate order. The 36 actual Gaussian primes give the same two ports, of 22 and 14 primes. Each face report needs two group-label entries, not 36 prime entries. Colours denote ports and the edges show spanning forests. Here $K=36$, $S=24$. The two squares start at $(24,2072)$ and $(48,2072)$ on a common grid translated up by 8. The production grid in §3.3 has zero offset.](../figures/module32-shared-port-construction.svg){width=100%}

\clearpage

### 3.2.1. Generating the primes in a tile

The first step is to find the vertices $V_T$ of the local graph; Figure 13 follows the geometry, sieve and resulting bitmap. For a tile whose lower-left corner is $(t_a,t_b)$, the closed halo is

$$
H_T=[t_a-C,t_a+S+C]\times[t_b-C,t_b+S+C].
$$

We seek every Gaussian prime in this rectangle that also belongs to the tested annular octant.

Because both endpoints are included, the halo contains $(S+2C+1)^2$ lattice sites (points $a+bi$ with $a,b\in\mathbb Z$) before clipping. With $S=256$ and $K=36$ or $40$, this is $269^2=72\,361$ sites. The bound depends on tile size and jump limit, not on distance from the origin. We can therefore allocate the same working layout to every tile.

Testing primality separately at every site would repeat much arithmetic. We first use a sieve to remove candidates with small divisors, then test the survivors. Before processing tiles, the host enumerates the ordinary primes through $10\,000$. For each prime $p\equiv1\pmod4$, it also finds a root $r_p$ satisfying $r_p^2\equiv-1\pmod p$. These read-only tables are prepared once and shared by every job.

Geometrically, imagine the halo's lattice as a sheet of graph paper. For each vertical column, the sieve fixes $a$ and marks exclusions among its integer positions along $b$. The columns can be processed independently; a marked position is excluded from the candidate list.

The exclusions follow the arithmetic of $n=a^2+b^2$. First, equal-parity coordinates give an even norm, so an alternating mask removes them. For odd primes, there are two cases:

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

The first case marks two regularly spaced sequences of positions along the line; coincident sequences are marked once. The second marks multiples of $p$ only when $a$ is itself a multiple of $p$. A small table entry therefore identifies many exclusions without dividing every candidate norm separately.

For example, take $p=5$ and fix $a=42$. One square root of $-1$ is 2. Take $b=84$ and step up and down by five. Do the same from $-84$. We have just marked all positions in the column whose heights leave remainder 4 or 1 on division by five. Try column 45. Both lists now mark exactly the same positions. For $p=3$ we mark every third position in these two columns, and none at all in the two columns between them. You can move the column yourself in `paper/evidence/sieve/`. There will be a reason for including 409 in this little exercise (§6.15).

This optimized sieve does not restore small prime norms removed by these rules. We take $R_{\mathrm{in}}>100$, so every retained norm exceeds the sieve limit $10\,000$.[^generation-domain]

How close can we come? At radius 100 the only new possibility at or below the limit is $100^2$, which is composite. At radius 99 we are in trouble. The norm of $(57,82)$ is $9\,973$, the last prime in our sieve table. The sieve would cross out the point for being divisible by its own norm. We have found exactly where this particular shortcut stops working. Appendix C.2 shows a case where it would change the answer.

The axis requires separate treatment. In the canonical octant it is $a=0$, where $bi$ is Gaussian prime precisely when $b$ is an ordinary prime congruent to $3\pmod4$. Its norm $b^2$ is composite. The sieve therefore skips the $p\equiv3\pmod4$ exclusion rule on this axis, preserving possible axis primes for a separate test.

All arithmetic-sieve survivors are collected into a bounded candidate list, before geometric clipping. A second GPU stage rejects positions outside the octant or the closed annulus, using

$$
0\le a\le b,
\qquad
R_{\mathrm{in}}^2\le a^2+b^2\le R_{\mathrm{out}}^2.
$$

After clipping, an off-axis survivor is accepted when its norm $a^2+b^2$ is an ordinary prime. On the axis, where $a=0$, the job instead tests $b$ for ordinary primality and requires $b\equiv3\pmod4$; testing $b^2$ would reject valid axis primes. Both branches use the primality construction described next. The off-axis branch relies on the preceding sieve for small-factor screening; the axis branch additionally trial-divides $b$ by a short list of small primes.

The primality routine follows Forišek and Jančina's **FJ64\_262k** construction. After small-factor screening, it applies a base-2 strong probable-prime test. A fixed hash of the surviving integer then selects the base for a second test. The published construction chooses these bases to reject the remaining composites in its bounded 64-bit domain. This exchanges a reusable lookup table for at most two modular-exponentiation tests per survivor.[^fj64]

Do we actually need the second test? In the selected $K=40$ annulus of §6.3 we can point to $2\,644$ places in one octant where stopping at base two would give us a landing on a composite norm. Figures 53 and 54 show what happens in two of these places. We shall have to ask the primality routine the very same question twice.

Each accepted point sets its corresponding bit in the tile's **prime bitmap**. The bitmap uses rows along $b$ and columns along $a$, transposing the sieve's temporary line arrangement. It records the vertices needed for local connectivity in §3.2.2, without storing a coordinate pair for every lattice site.

![Prime generation in an illustrative halo. Each fixed-$a$ column is sieved using an exclusion mask. Unmarked positions become candidates; clipping and primality tests determine the final bitmap, whose rows follow $b$ and columns follow $a$. The highlighted column leaves five candidates: two outside the annulus, two composite and one accepted prime. Only divisors 2, 3 and 5 are illustrated; the production sieve uses every ordinary prime through 10,000. Trial division and an independent Eratosthenes sieve agree on all 289 sites and the 28 retained Gaussian primes. This is a checked mathematical illustration, not a CUDA execution trace.](../figures/module321-generation.svg){width=100%}

Candidate-capacity overflow invalidates the tile; a partial candidate list is not a usable prime set. Appendix A.1 gives the prime-generation schedule, CUDA execution and storage.

[^generation-domain]: The sieve does not restore norm $2$, or an off-axis prime norm equal to a sieving prime. The condition $R_{\mathrm{in}}>100$ excludes all these cases; it is sufficient, not a necessary lower limit for every valid input. All halo coordinates must fit the sieve's signed 32-bit arithmetic, excluding the signed minimum. Retained nonnegative coordinates then give norms below $2^{63}$, stored in 64-bit integers; squared annulus bounds must also be representable. Candidate-capacity overflow invalidates the tile. The cited primality construction does not itself certify the CUDA arithmetic or table used in an execution; implementation verification belongs to Section 5.

[^fj64]: Michal Forišek and Jakub Jančina, [*Fast Primality Testing for Integers That Fit into a Machine Word*](https://ceur-ws.org/Vol-1326/020-Forisek.pdf), 2015, §§2.2–3.

\needspace{8\baselineskip}

### 3.2.2. Computing local connectivity

The prime bitmap of a tile covers its whole halo—the tile proper and its surrounding margin—with primes outside the tested annular octant excluded. We turn these primes into connectivity groups by first assigning each prime a compact record, then applying union–find. Starting with one group per prime, we inspect nearby bitmap positions for permitted jumps and merge the groups whenever a jump connects them. After all such pairs have been checked, two primes belong to the same group exactly when a sequence of permitted jumps connects them through the surveyed primes; the computation includes the halo margin, not just the tile proper.


**From bits to prime indices.** Figure 14 shows how a bitmap position becomes a compact prime index. Write $h=S+2C+1$, and let $B[y,x]$ be the bit at halo-relative row $y$ and column $x$, as in §3.2.1. Count the set bits in each row, then form their exclusive prefix sums:

$$
q_y=\sum_{x=0}^{h-1}B[y,x],\qquad
P_y=\sum_{v=0}^{y-1}q_v,\qquad n=P_h.
$$

Thus $P_y$ is the number of primes in earlier rows, and $n$ is the number in the halo. For an occupied site, its zero-based compact index is

$$
\operatorname{index}(y,x)
=P_y+\sum_{u=0}^{x-1}B[y,u].
$$

This numbers primes by increasing $b$, then increasing $a$: first count the primes below the point, then those to its left on the same row. Each occupied point writes its packed position $hy+x$ into the resulting list. The index counts primes; the packed position counts lattice points (points with integer coordinates). Dividing the latter by $h$ recovers the row, and its remainder recovers the column.

The implementation obtains these counts with *population count*, the number of set bits in a machine word. For a neighbour lookup, it first tests the requested bit. If the bit is set, it adds $P_y$, the population counts of preceding words on that row, and the count of bits preceding $x$ in its own word. There is no search through a coordinate list and no separate integer-to-record table covering every lattice site.

\needspace{7\baselineskip}

In data-structure terms, this is a bitset plus a dense array of prime positions. Counting set bits before a position—its *rank*—converts coordinates into an array index; the array converts that index back into coordinates. The same indices address the union–find parent array. We therefore keep a single occupancy bit for each grid point, but allocate connectivity entries only to primes, without a coordinate hash table.

![From an occupied lattice site to its compact prime record. The bitmap is the actual 50-prime halo of Figure 11. Row 33 starts after 41 primes; its occupied columns are 2, 28, 32 and 34. Looking up column 34 gives index $41+2+1=44$: two set bits in the preceding word and one earlier bit in the current word. The target bit itself is not counted. Bits are drawn in increasing coordinate order, with the least significant bit on the left.](../figures/module322-connectivity.svg){width=100%}

**Finding every permitted jump.** Figure 15 (left) shows the neighbour checks around one prime. To find these neighbours, we use a **precomputed jump-offset table**, denoted by $\mathcal J_K$. Each entry specifies a horizontal and vertical displacement within the jump limit.

Computationally, this is a nested loop over prime records and a short, reusable array of offsets. For each prime assigned to it, a thread adds each offset to the prime's coordinates and checks the corresponding bitmap bit. This generates neighbours by direct lookup, rather than comparing the prime with every other prime in the halo.

We retain only offsets to earlier grid positions—below the current point, or to its left on the same row—so each pair of neighbouring primes is checked once. This avoids duplicate checks; it does not restrict the direction of travel. Formally, the table contains the offsets

$$
\mathcal J_K=
\left\{(\delta_x,\delta_y)\in\mathbb Z^2:
\begin{array}{l}
0<\delta_x^2+\delta_y^2\le K,\\
\delta_y<0\ \text{or}\ (\delta_y=0\ \text{and}\ \delta_x<0)
\end{array}\right\}.
$$

The table depends on $K$, not on the tile's position or prime density, and is shared by every tile job.

For each offset, the job checks that the destination remains in the halo, tests its bitmap bit, and obtains its compact index if occupied. Section 3.2.1 has already excluded points outside the annulus or the canonical octant: their bitmap bits remain zero, even if those points are Gaussian primes. Neighbour lookup therefore cannot add an outside prime to the local graph. A successful lookup supplies one edge directly to union–find; the implementation never builds an edge list. The number of candidate neighbour positions checked is bounded by

$$
\text{neighbour checks}\;\le\;n\,\cdot\,\bigl|\mathcal J_K\bigr|.
$$

The bars denote the number of offsets. For $K=36$, the table contains 56 offsets, giving at most 56 checks per prime; for $K=40$, it contains 64. This bounds neighbour discovery, not the additional work of following parent chains and retrying concurrent updates.

**Joining the local groups.** Figure 15 (right) shows how parent records represent the resulting groups. Initially, every prime is its own group: $\mathrm{parent}[i]=i$. Following parent pointers reaches a root, whose index identifies the group. For each discovered edge $\{i,j\}$, the job finds both roots. If they differ, it links the larger root index to the smaller one.

After all neighbour checks and unions finish, a final pass follows each prime's parent chain and replaces its parent by the root. Each component then has the smallest compact index among its primes as its root. Equal final roots mean equal halo groups, regardless of the order in which the edges were found.

A parent pointer records membership, not a jump. Union–find can link representatives that are far apart, and compression can point a prime directly to a root beyond its jump range. The permitted edges justify the merges; the stored pointers retain only their connectivity consequence. Figure 15 separates these two kinds of line. Root indices are tile-local component identifiers; the compact, consecutive labels used in the report are assigned to retained groups in §3.2.4.

![Permitted jumps and component records are different objects. Left: the jump-offset table applied at prime 44 in the Figure 11 tile. Four occupied offsets give earlier neighbours 35, 39, 42 and 43; positions beyond the halo are rejected. Right: after all halo edges have been processed, the compressed records point to root 0 for the 49-prime group and root 5 for the isolated prime. Only selected records are drawn, in schematic positions. The dashed pointer $44\to0$ is not a jump: its squared geometric length is 1684, exceeding $K=36$.](../figures/module322-groups.svg){width=100%}

\needspace{7\baselineskip}

In graph-algorithm terms, we compute connected components of an **implicit graph**: the prime array stores its vertices, while the bitmap and offset table generate edges on demand. Each discovered edge is immediately consumed by union–find rather than stored in an adjacency list. After compression, the parent array is a component-ID array: two prime indices have the same ID exactly when they connect through the surveyed halo. This answers connectivity queries without retaining the routes themselves.

An empty bitmap gives an empty partition. Exceeding the prime-record capacity, or any earlier candidate overflow, invalidates the TileOp; a truncated partition is not a local-connectivity answer. Appendix A.2 gives the schedule, synchronization and working-memory details.

### 3.2.3. Constructing shared ports

Sections 3.2.1–3.2.2 have produced three pieces of working data for each tile:

1. A **prime bitmap**, identifying the Gaussian primes in the halo within the tested annular octant.
2. A **compact prime list**, storing those primes' positions under consecutive indices.
3. A **compressed parent array**, assigning each prime the root of its halo connectivity group.

The goal of §3.2 is to turn this working data into a compact TileOp report: which shared ports connect through the tile's halo, and which local groups contain primes from the annulus's inner collar $I$ or outer collar $O$. These two kinds of information will let composition answer the $I$-to-$O$ crossing question. We now construct the ordered port lists; §3.2.4 completes the collar information and encoding.

Recall the shared strips introduced in §3.2 and Figure 12. Full-face neighbours survey the same strip, so a separate connectivity calculation within that strip gives both jobs the same ports. We now specify that calculation and its ordering rule. It reads the existing compact prime list and halo roots: no primes are generated again, and the bitmap need not be rescanned. Figure 16 follows the tile from Figure 11 and its neighbour immediately below.

For each of the four faces, the procedure has four steps:

1. **Select the strip primes** from the compact list using their coordinates.
2. **Build the ports** with a fresh union–find calculation using only strip primes—not the whole-halo unions from §3.2.2.
3. **Order the ports** by a fixed coordinate rule that both neighbours can reproduce.
4. **Associate each port with its halo group**, using the completed parent array.

We first explain these four steps. Appendix A.3 gives the corresponding CUDA schedule and storage.

**1. Select the strip primes.** For a prime $p=a+bi\in V_T$, write

$$
u=a-t_a,\qquad v=b-t_b.
$$

These coordinates are relative to the lower-left corner of the tile proper. The halo-relative column and row used in §3.2.2 are $x=u+C$ and $y=v+C$. For each face $f$, define an along-face coordinate $h_f$ and a signed perpendicular displacement $d_f$:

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

The signed displacement increases with the corresponding coordinate: upward on both horizontal faces and rightward on both vertical faces. It is not an outward-pointing distance. Consequently, full-face neighbours assign the same $(h_f,d_f)$ coordinates to every point of their shared strip, even though one job calls that face top and the other calls it bottom (or right and left).

Along the face, the whole halo range $-C\le h_f\le S+C$ remains eligible; we do not restrict it to the proper square's side. Thus the strip includes halo corners, and a corner prime may occur on two faces. The rectangular strip contains $(2C+1)(S+2C+1)$ integer lattice points, counting both endpoints in each direction. We retain only primes inside the tested annulus and canonical octant: this restriction is what *clipping* means here. It is already enforced by membership in $V_T$; no new primality test is needed.

![Exact strip selection and canonical representatives for the Figure 11 tile and its neighbour below. The common face is $b=1\,000\,008$, with $-6\le d\le6$ and $-6\le h\le30$. Hatching excludes points below the annulus; the remaining 12 actual Gaussian primes form three ports of sizes 5, 1 and 6. Rings mark their lexicographically first primes. Colours identify ports, and the drawn edges form a spanning forest. Coordinates $(a,b)$ are absolute; $(h,d)$ are relative to the common face. Illustrative $S=24$, $K=36$.](../figures/module323-order.svg){width=100%}

**2. Build the ports.** Recall that a port is a connectivity group formed using only primes in one strip. For each face, initialise a fresh union–find structure on $F_{T,f}$ and merge two records exactly when their primes satisfy $|p-q|^2\le K$. Its components are the ports. The whole-halo parent array from §3.2.2 is kept separately: using its roots to merge strip primes would admit routes outside the strip and could give neighbouring jobs different interfaces.

The implementation checks every unordered pair in the strip. For $m_f$ strip primes, this gives $m_f(m_f-1)/2$ distance tests, distinct from the **precomputed jump-offset table** $\mathcal J_K$ used for whole-halo connectivity.

\needspace{10\baselineskip}

**3. Order the ports.** Giving the same ports the same positions in both reports is essential: it lets the later composition job join independently computed tiles by matching list entries. Union–find roots identify the strip components internally, but their numerical values are not port identities. Instead, for every strip component $P$ choose the representative

$$
\rho_f(P)=\underset{p\in P}{\operatorname{arg\,min}}\;
                  (h_f(p),d_f(p)),
$$

where the minimum is lexicographic: compare $h_f$ first, then $d_f$ if the first coordinates tie. Sort the components by these representative pairs and number them $P_{f,1},\ldots,P_{f,N_f}$. A vertical face is ordered bottom to top, breaking ties left to right; a horizontal face is ordered left to right, breaking ties bottom to top. This rule may select a different representative from the smallest row-major prime index. Figure 16's third port, for example, is represented by $(2417,1\,000\,012)$ even though it also contains the lower prime $(2428,1\,000\,007)$.

For full-face neighbours, the shared strip, its clipped primes and its permitted edges are identical. The keys above also agree exactly. If $U$ is immediately below $T$, then $t_b^U=t_b^T-S$, so its top-face displacement is

$$
d_{U,\mathrm{top}}(p)=b-t_b^U-S=b-t_b^T
                    =d_{T,\mathrm{bottom}}(p),
$$

and both jobs have $h(p)=a-t_a$. The same calculation applies to a right/left join. Using absolute along-face coordinates would add a constant to every key and leave the ordering unchanged. Consequently, both jobs identify the same first port, second port, and so on, even though their compact prime indices and whole-halo roots may differ. The grid condition is specified in §3.3; Section 4 gives the interface and coverage arguments, including corners.

**4. Associate each port with its halo group.** Let $g_T(p)$ be the final halo root of prime $p$ from §3.2.2. Every path used to construct a port is also a path in $G_T$, so all members of a port have the same $g_T$ value. One representative lookup therefore supplies the ordered list

$$
R_{T,f}[k]=g_T\bigl(\rho_f(P_{f,k})\bigr),\qquad 1\le k\le N_f.
$$

The position identifies a shared port. The value identifies its group within this halo. Several positions may carry the same value. Figure 17 uses a full-size tile near radius 73 million and its right neighbour. Three consecutive shared ports, $P_5,P_6,P_7$, have roots $[5,5,746]$ in $T$ and $[301,174,174]$ in $U$. Thus $T$ joins $P_5$ to $P_6$, while $U$ joins $P_6$ to $P_7$. Neither halo alone connects $P_5$ to $P_7$, but combining both reports recovers that connection. The numbers address different local arrays. After packing, entries 5 to 7 read $[5,5,23]$ and $[22,19,19]$. We match position 6 to position 6.

![Two actual neighbours near radius 73 million. The circles mark the representatives of three of the sixteen shared ports. From the blue circle make the blue jump. Follow the dark path in $T$. Its last dot and the first dot of the dark path in $U$ are different primes of $P_6$. Make the three green jumps in either picture, then follow the dark path in $U$ to the red circle. Both dark paths leave the strip. We reconstructed the routes from the primes. We check both GPU letters in Appendix A.5.](../figures/module323-real-mapping.svg){width=100%}

We have taken $1+10+3+6=20$ jumps. Did we visit the representative of $P_6$? There are thirty primes in that port. Let us keep just two of them and erase the other twenty-eight. Can you choose the two so that the impala can still get from the blue circle to the red one? We shall return to these farms in Appendix A.6.

An empty strip gives an empty list. A prime near a corner may occur on two faces. Both entries then refer to the same halo group. Once the list is in order we can discard the coordinates.

Appendix A.3 gives the shared-port pseudocode and its CUDA realization.

### 3.2.4. Packing the TileOp report

We have generated the halo's primes, computed their local connectivity groups, and constructed an ordered port list for each face. Every port is associated with its halo group. We now finish the report through two distinct procedures:

- **Connectivity encoding:** replace the retained halo roots with compact group labels and store those labels in port order. Repeated labels record connections between ports.
- **Collar marking:** record whether each retained group contains a prime from $I$ or $O$, the collars of the whole annulus. Both lie within the annulus: $I$ next to its smaller radius $R_{\mathrm{in}}$, and $O$ next to its larger radius $R_{\mathrm{out}}$. Each is $\sqrt K$ units thick radially; neither is a margin around an individual tile.

The first preserves how contacts connect; the second identifies which groups reach the two sets in the crossing question. Both enter the same report. We explain marking first because it also determines which groups without ports must be retained. Appendix A.4 maps these logical procedures to their kernels.

\needspace{7\baselineskip}

**Collar-marking procedure.** Figure 18 shows why the marks belong to whole groups: a port may connect to an inner-collar prime elsewhere in the halo, even when none of the port's own primes belongs to $I$. The port list alone does not preserve that fact. For a connected component $Q$ of $G_T$, define

$$
m_I(Q)=\mathbf 1\{Q\cap I\ne\varnothing\},\qquad
m_O(Q)=\mathbf 1\{Q\cap O\ne\varnothing\}.
$$

Each mark is one bit: it records whether at least one prime in the group belongs to the corresponding collar. Every prime in $V_T$ participates, including primes outside all face strips. A geometric face name or the exposure of a tile boundary does not determine either bit. Conversely, intersecting a collar geometrically is insufficient if that intersection contains no prime of the group.

\needspace{7\baselineskip}

The membership tests use exact integer arithmetic. For a retained prime with squared radius $n=a^2+b^2$, the current implementation evaluates

$$
\begin{aligned}
p\in I&\iff (n-R_{\mathrm{in}}^2-K)^2\le4R_{\mathrm{in}}^2K,\\
p\in O&\iff (n-R_{\mathrm{out}}^2-K)^2\le4R_{\mathrm{out}}^2K.
\end{aligned}
$$

These are the radial tests of §3.1 without computing square roots per prime, in the supported domain where $R_{\mathrm{in}}\ge\sqrt K$ and $p\in A$. The signed differences and norm calculations remain subject to §3.2.1's arithmetic domain. Appendix A.4 gives the conservative prefilter and wide-product implementation.

**Connectivity-encoding procedure.** With collar membership specified, we select the groups that the report must preserve and give them compact names. The report retains a halo group if it contains at least one port or has either collar mark. A group with neither can be omitted from this interface. Equivalently, a retained group contains a prime in a face strip, in $I$, or in $O$; knowing this does not require the strip connectivity calculation to have finished.

The compact prime indices from §3.2.2 determine a reproducible numbering. First identify every retained root. Then scan *all* prime records in increasing index order, assigning the next label $1,2,\ldots,g$ when a retained root first appears. This second scan is not restricted to the primes that made their group visible: the first prime in a retained group may itself lie away from every strip and collar. Zero is reserved for omitted groups and unused report entries. These **report labels** are consecutive, one-based names for retained halo groups; they are distinct from raw union–find roots and from a port's position in a face list.

Replace each port's raw root with its report label, leaving the port order unchanged. In the 50-prime example of Figure 11, roots $0$ and $5$ become labels $1$ and $2$. The bottom-face list is $[1,2,1]$: its first and third ports share a halo group, while the middle port belongs to the isolated prime. Collar marking supplies separate information: both groups meet $I$, and neither meets $O$. Figure 18 brings the two procedures together. The top-face list is $[1]$; its strip contains no inner-collar primes, but its group carries the $I$ mark.

![Component-wide marking in the actual 50-prime tile of Figure 11. Green rings identify inner-collar primes; point colours distinguish the two halo groups. The top strip contains no such witness, but its port inherits the mark of the 49-prime group. The component table renumbers raw roots 0 and 5 as report labels 1 and 2; all four ordered lists use these labels. The forest edges are permitted jumps, not parent pointers. Illustrative $S=24$, $K=36$.](../figures/module324-marks.svg){width=100%}

The report retains groups containing ports or collar primes. A collar-marked group may therefore appear in the report without appearing in any port list. The current compositor creates nodes only for groups referenced by ports; it does not use such a group's stored mark on its own. Under the stated width condition

$$R_{\mathrm{out}}-R_{\mathrm{in}}>S\sqrt2+2\sqrt K,$$

such a group cannot hide an inner-to-outer crossing. Without a face-strip prime it cannot leave its tile's survey, and its members lie inside the tile proper. Their separation is at most $S\sqrt2$, whereas any $I$–$O$ pair is farther apart. Section 4 proves why this omission is safe through the exit and coverage arguments. This is a condition for the present port-based computation, not a claim that arbitrary thin annuli are supported or that an entire halo can meet at most one collar.

**The report contract.** The output contains the four ordered port-label lists, the retained groups' two collar marks, and a validity status. Port entries and retained groups have separate finite capacities; the candidate and prime-record capacities were checked earlier. Exceeding any checked capacity invalidates the TileOp. The implementation's conservative overflow-induced \texttt{SPANNING} status is not a crossing witness.

A valid report with no ports contributes no host nodes. An empty-prime report and a nonempty report whose groups are all omitted are both valid cases; neither is an overflow or a negative answer for the annulus. Appendix A.4 gives the 256-byte representation, exact capacities, kernel responsibilities and report-contract pseudocode. Appendix A.5 follows the entire construction through a checked production-size tile, including all primes, edges, ports and report bytes.

### 3.2.5. Opening two letters

I should like to open two of these reports before turning to the problem of reading several billion of them.

Go back to the very small example of §1.5. The radii are 35 and 47. Allow jumps of length two.

How big shall we make the farms? Take four units off our twelve for the two collars. I want the diagonal of a farm to be shorter than the eight units left over (§3.2.4). So six is too big. Give each farmer two extra units on each side. I also want the margins of two farmers with a whole farm between them to miss one another (§3.3). Four is too small.

That leaves five. At these radii I shall give the farmers the exact primes (§1.1) and have them fill in the usual reports. The squares in the picture have lower left corners $(10,35)$ and $(15,35)$. Between the two farmers they have found 23 different primes. Ten belong to the common strip.

![The vertical fence is at 15. The numbered dots are the first primes of the three ports. The right farmer can use two primes at 18, one unit beyond the end of the left farmer's margin. The table gives the facing lists. The labels ‘Left’ and ‘Right’ refer to the two farmers.](../figures/letters.svg){width=100%}

The first two ports belong to groups 2 and 3 of the left farmer. The right farmer writes 2 and 2. That is enough. I can now connect the two groups of the left farmer. And I can do so without knowing that $(18,35)$ is a prime.

One jump in red is quite dispensable. From $(18,35)$ go by way of $(19,36)$ to $(18,37)$. What about the first and the last jump? You can spend all day wandering about the right farm. If you get from the first port to the second you will have made both.

What if we moved the outer circle out by one unit? I can put all four letters on the table. Where do they differ?

**In byte 212.** I am numbering from zero. There are four counts, 192 places for labels and 16 bytes for the inner marks. So $4+192+16=212$ is where the outer marks begin (Appendix A.4). Group one gets the low bit, group two the next, and so on. At radius 47 the left farmer has $(17,42)$ in his third group. He has sent me $2^2=4$. The right farmer has the same prime in his second group and the prime $(20,41)$ in his fourth. He has sent me $2+8=10$.

The two primes have norms $2\,053$ and $2\,081$. Both are between $45^2$ and $46^2$. The outer band used to start at 45. It now starts at 46. Both farmers send me a zero. Compare the remaining 255 bytes of each letter with the ones we had before. Every one agrees.

There are other farmers, of course. I am going to ask two more of them. How many of the four letters do we actually need? I have left out one rather important bit which we will come to in §3.4.2.

## 3.3. The snapped grid

We cover the annulus's octant with equal-sized squares (Figure 20). A fixed grid determines their positions; we retain the squares containing lattice points of the tested region. Squares along the curved boundary may extend beyond it, but their jobs use only primes inside the tested region. Each selected square, together with its halo, supplies one independent job.

The C++ host constructs and numbers the grid on the CPU, using geometry alone, before launching the TileOp CUDA kernels; tile coordinates are then supplied to the GPU in batches. We introduced TileOps first to explain each job, but execution starts with grid construction.

\needspace{7\baselineskip}

Formally, fix an integer side length $S$ and one integer offset $(o_a,o_b)$ for the whole grid, with $0\le o_a,o_b<S$. The tile at index $(i,j)\in\mathbb Z^2$ is

$$
T_{i,j}=[o_a+iS,o_a+(i+1)S]\times[o_b+jS,o_b+(j+1)S].
$$

Thus every tile begins at a common grid intersection; columns cannot slide independently. The current implementation fixes $S=256$ and $(o_a,o_b)=(0,0)$, with integer radii. With this zero offset, indices $i,j\ge0$ suffice to cover the octant, including its axis; this is the convention used below and in Figure 20. The general formula does not imply that arbitrary offsets are supported by this implementation. Each tile receives the halo defined in §3.2, with $C=\lfloor\sqrt K\rfloor$. We use $2C<S$, so halos of tiles separated by two or more rows or columns do not overlap. For the annular verdict we also require $R_{\mathrm{out}}-R_{\mathrm{in}}>S\sqrt2+2\sqrt K$, as in §3.2.4; the coverage and composition arguments belong to Section 4.

**Selecting the jobs.** Among these tiles, a tile is active when its closed square contains at least one lattice point $(a,b)$ satisfying

$$
0\le a\le b,\qquad R_{\mathrm{in}}^2\le a^2+b^2\le R_{\mathrm{out}}^2.
$$

This selection needs no prime computation. An active square may contain no Gaussian primes, and even its halo may yield an empty prime set; it remains an enumerated job. Shared edges and corners belong to every incident square within our index convention, so some primes are deliberately processed by more than one job. A single boundary lattice point is sufficient: the topmost square in Figure 20 is retained solely because it contains $(0,112)$.

The selected rows in each column form a vertical stack, or **tower**. Following the annulus from left to right changes the row range, producing a staircase along the arcs and the diagonal. Nothing has moved: neighbouring columns still use the same row boundaries. We now describe how the host constructs this finite table without testing every square in an enclosing box.

**From circles to row intervals.** For the zero-offset grid, every active column lies in the finite range $0\le i\le\lfloor R_{\mathrm{out}}/S\rfloor$. The implementation searches inward from the ends of this range for the first and last columns with an active tile, denoted $i_{\min}$ and $i_{\max}$. In particular $i_{\min}=0$: the integer point $(0,R_{\mathrm{in}})$ lies in the tested region.

For a column $i$, write $x_i=iS$. The inner and outer circles give the necessary bounds

$$
\begin{aligned}
L_i&=\left\lceil\sqrt{\max\{0,R_{\mathrm{in}}^2-(x_i+S)^2\}}\right\rceil,
&U_i&=\left\lfloor\sqrt{R_{\mathrm{out}}^2-x_i^2}\right\rfloor,\\
j^-_i&=\max\left\{0,\ i-1,\ \left\lceil\frac{L_i-S}{S}\right\rceil\right\},
&j^+_i&=\left\lfloor\frac{U_i}{S}\right\rfloor.
\end{aligned}
$$

The upper-right corner must reach the inner radius, the lower-left corner must not exceed the outer radius, and the square's top must reach $b\ge a$. These conditions give the candidate rows $j^-_i,\ldots,j^+_i$. The term $i-1$ is intentional: row $i-1$ can touch the octant at the single corner $(iS,iS)$. Requiring $j\ge i$ would discard it. If $j^-_i>j^+_i$, the candidate interval is empty.

These bounds only screen possible jobs. To confirm a candidate $T_{i,j}$ exactly, scan its integer columns $a=iS,\ldots,(i+1)S$. Skip $a$ if $a^2>R_{\mathrm{out}}^2$; otherwise its admissible integer rows are bounded by

$$
\begin{aligned}
b_{\min}(a)&=\max\left\{jS,\ a,\ \left\lceil\sqrt{\max\{0,R_{\mathrm{in}}^2-a^2\}}\right\rceil\right\},\\
b_{\max}(a)&=\min\left\{(j+1)S,\ \left\lfloor\sqrt{R_{\mathrm{out}}^2-a^2}\right\rfloor\right\}.
\end{aligned}
$$

The tile is active exactly when some scanned column has $b_{\min}(a)\le b_{\max}(a)$; then $(a,b_{\min}(a))$ is a witness. Floor and ceiling square roots are evaluated by integer comparisons, using wide products. No floating-point tolerance or positive-area assumption enters this test.

Starting at $j^+_i$, the builder removes inactive endpoint rows downward; starting at $j^-_i$, it removes them upward. It stores the surviving endpoints as $j_{\mathrm{low}}(i)$ and $j_{\mathrm{high}}(i)$ and includes every row between them. Thus the production construction confirms the endpoints and fills the interval; it does not independently test every interior row. Its justification requires the exact discrete tower-contiguity and coverage arguments in Section 4, including boundary-only tiles. The runtime checks on tower shape, endpoint shifts and diagonal neighbours are additional checks, not a substitute for those arguments.

**Tile identities and order.** Enumerate columns by increasing $i$, and rows within each tower by increasing $j$. If $h_i=\max\{0,j_{\mathrm{high}}(i)-j_{\mathrm{low}}(i)+1\}$ and $q_i=\sum_{k=i_{\min}}^{i-1}h_k$, the zero-based job number is

$$
\operatorname{id}(i,j)=q_i+j-j_{\mathrm{low}}(i).
$$

The pair $(i,j)$ identifies the square; this number identifies its position in the campaign's ordered job list. The host retains the position and passes the lower-left corner $(iS,jS)$ to TileOp. No coordinate field is needed in the report (Appendix A.4). This ordering organises computation; it does not restrict the direction of paths in the prime graph. Figure 20 connects the geometric selection to this order: column 3 starts at row 2 and job 16, so tile $(3,5)$ is job $16+(5-2)=19$.

![From geometry to a finite job list. Left: the 24 active closed squares over the tested annular octant, with zero-based job numbers. Blue lies inside the region; tan is square area outside it. Black points mark the three squares whose only tested lattice point lies on a boundary: jobs 5, 16 and 21. Right: the same selection as five tower intervals, enumerated column first and then bottom to top. Tile $(3,5)$ is job 19. The circles, axis and bisector remain the graph boundaries; the staircase fixes jobs, not extra vertices. Checked illustrative $S=16$, radii 48 and 112, not production $S=256$; halos and primes are omitted.](../figures/module33-grid.svg){width=100%}

**Clipping at the boundaries.** A square may protrude beyond either circle or the bisector $a=b$. The first column touches the imaginary axis $a=0$, and its halos extend across it. Every halo remains the full rectangle specified in §3.2, while its graph retains only primes satisfying the closed annulus and octant inequalities. Near the imaginary axis, negative-$a$ halo positions are discarded and valid axis primes remain. Along the entire bisector, positions with $b<a$ are discarded, including portions of squares in many columns. A protruding square is an ordinary clipped job; a capacity overflow is a separate failure that invalidates its report (§3.2.4).

**Why alignment matters.** Two active tiles adjacent in the same row share a complete left/right face; tiles adjacent in the same column share a complete top/bottom face. Their halos contain the same strip around that face, clipped to the same tested region. Both jobs therefore find the same ordered ports independently (§3.2; Figure 12). The composition stage can match the first port with the first, the second with the second, and so on. It needs neither the ports' prime coordinates nor communication between the jobs.

In indices, right/left matching joins $(i,j)$ to $(i+1,j)$, and top/bottom matching joins $(i,j)$ to $(i,j+1)$, whenever both jobs exist. A face whose neighbour is absent is **exposed**: it supplies no cross-tile match. Exposure does not set an $I$ or $O$ mark; only collar-prime membership does. The computation adds no reflected jobs or artificial links across $a=0$ or $a=b$. The symmetry argument relating this clipped-octant computation to the full-annulus question is a separate obligation in Section 4.

**What if one of us moves?** In April I was quite keen on letting each tower slide up and down to fit the circle. Let us try it on the ring we just failed to cross in §3.2.5. Leave the circles at 35 and 48. Take two squares of side five with lower left corners at $(20,30)$ and $(25,30)$. Give each farmer two extra units all round.

The common fence is at $a=25$. Have a look at columns 23 to 27 inclusive, from row 28 to row 37. There are seven primes in four ports. Call the ports $A,B,C,D$ from the bottom up. The farmer on the left can take us from $(20,31)$ in $I$ to $D$. The farmer on the right can take us from $C$ to $(29,36)$ in $O$. We are one port short of a crossing.

Now let the farmer on the left move up one unit. He loses $A$, the single prime $(25,28)$, and acquires $E$, the pair $(23,38),(25,38)$. Both farmers can still make exactly the journeys I asked them to make.

![Columns 23 to 27 after the move. Blue-grey shading shows the common part of the strips. The green and orange rows belong to just one strip each. Read the two lists upwards. A filled entry has a route to a collar. Each cross joins two different ports. The heavy lines on the map are the two walks.](../figures/slide.svg){width=100%}

Ask them to send their reports. I get $[1,3,2,5]$ and $[1,2,4,6]$. Both lists have four entries. In the first, group 2 has the inner mark. In the second, group 4 has the outer mark. Both are in position three. We have got across!

What jump have I just given the impala? Even the closest pair, $(26,35)$ in $D$ and $(27,32)$ in $C$, have squared distance ten. We allow four. Both farmers can see **all four primes**. They agree on every jump among them. They even agree that their respective third ports contain two primes apiece.

Lift the other square one unit as well. The two third ports are now both $D$. The crossing disappears.

An early version of our program sent coordinates along the fence as well as labels and translated them when matching overlapping faces. The mistake above would be to keep the freedom of moving the towers separately after taking the coordinates out of the report. In the end I kept the freedom of moving the whole grid. For the experiment and its proof see `paper/evidence/slide/` and `Slide.lean`.

**Corner connections.** Diagonally adjacent tiles share a corner, and their halos overlap in a square around it. This corner region lies in the face strips because those strips extend through the halo corners. If an active tile shares a face with each diagonal tile, its halo also contains the overlap. A prime in that overlap then appears on both of the intermediate tile's relevant faces; its common halo-group label joins the two contacts. Two ordinary face matches can therefore carry the connection without a separate diagonal link. Section 4 must establish the required active intermediate tile and the resulting coverage under the supported geometry. Alignment alone does not establish either this corner property or the octant reduction. With those dependencies made explicit, the grid supplies the finite jobs and matching interfaces needed for composition.

## 3.4. Composing the tile reports

Each report is a compressed local map: it records which shared contacts connect through one halo and which local groups reach the annular collars. A map stops at the region surveyed. Two groups that are separate there may belong to one longer route that leaves the halo and later re-enters it. Identifying the same contacts in neighbouring maps recovers these connections without reconstructing the underlying prime graphs.

The same idea lets composition discard old reports. After a complete column, later columns can attach to the processed region only through the current right-face ports. What matters is which of these contacts the entire processed region connects, and which collar marks those connections have acquired. The frontier retains these relations induced by the discarded past; it does not retain that past's prime graph.

For valid reports satisfying §§3.2–3.3, the CPU performs three operations:

1. Match corresponding face-port positions and join the tile-local groups they name.
2. Combine the groups' collar marks; a component carrying both marks gives a crossing.
3. After each complete column, retain the connections and marks at its right-face ports.

### 3.4.1. Joining reports and detecting a crossing

A report label names a group only within its own tile. The host identifies a group by $(T,\ell)$, its tile and local label. Repeated occurrences of $\ell$ on any of that tile's faces refer to the same node. Write $L_{T,f}[k]$ for the label at port position $k$ on face $f$, whose list has length $N_{T,f}$. The labels that create nodes are precisely

$$
\Lambda_T=\{L_{T,f}[k]:f\text{ is a face},\ 1\le k\le N_{T,f}\}.
$$

Thus a group with several ports creates one node. A stored collar-marked group with no port creates none: its mask bit is not read independently. The width condition and exit argument in §3.2.4 make this omission safe for the crossing question.

For active neighbours $T,U$ sharing faces $f,\bar f$, the host requires equal list lengths and joins

$$
(T,L_{T,f}[k])\ \sim\ (U,L_{U,\bar f}[k]),
\qquad 1\le k\le N_{T,f}=N_{U,\bar f}.
$$

Port positions identify shared contacts; label values identify groups within each tile. Equal counts alone would not justify matching arbitrary lists: correspondence comes from the common strip and canonical order in §3.2.3. These matches define the **report graph**, with tile-qualified groups as vertices. CPU union–find computes its components without storing an edge list or changing the reports.

**Can we save six entries?** Take the tile in Figure 17 again, this time with the neighbour below it. There are 118 primes in their common strip, forming 22 ports. Each tile uses just 16 different labels on this face. Here are the first six entries of the two reports.

\begin{center}
\begin{tabular}{@{}l r r r r r r@{}}
\hline
Port & 1 & 2 & 3 & 4 & 5 & 6\\
\hline
Above & 12 & 1 & 13 & 14 & 14 & 2\\
Below & 20 & 17 & 9 & 21 & 22 & 9\\
\hline
\end{tabular}
\end{center}

Keep only the first occurrence of each number. Both tiles still send lists of equal length. Who is fifth now? Above, it is group 2. Below, group 22. We have made a connection. A direct search of all $3\,440$ primes in the two halos puts these groups in **different** components, of 63 and 21 primes.

We have also lost a connection. Put the second 9 back. From port 3 we can get to port 6 through the lower halo in eight jumps, joining groups 13 and 2 of the upper tile. What I was trying to save space on was the answer. Using all 22 positions recovers the correct answer for every one of the $118\times118$ pairs of shared primes. The program `paper/evidence/release/repeats.py` checks this example against the actual reports.

\clearpage

**Please pass the pencil back.** In March I [asked GPT-5.4 Pro](https://github.com/buildoak/gaussian-moat-cuda/blob/64efd42a789af4e5eaef36b77dbb9a4c9960ad25/research/2026-03-20-og-ideas.md#L32-L48) what I could change about the problem while leaving connectivity intact. It suggested keeping the connections between the boundary primes. Very good. How do we put two tiles together?

Give the left farmer a pencil. Ask him to draw a walk from $u$ to a prime $v$ he shares with his neighbour. Hand the pencil to the neighbour to finish the walk to $w$. Let $\beta_T$ be the least jump bound that connects two primes in $V_T$. Applied to our two fixed square surveys, the rule in [§5.4 of the March notes](https://github.com/buildoak/gaussian-moat-cuda/blob/64efd42a789af4e5eaef36b77dbb9a4c9960ad25/research/2026-03-20-gpt54pro-pto-analysis.md#L153-L197) reads

$$
\min_{v\in V_T\cap V_U}\max\{\beta_T(u,v),\ \beta_U(v,w)\}.
$$

Try all ten meeting places below. Three require a jump of $4$, the other seven $\sqrt{26}$. The impala can get there with $\sqrt{10}$.

![All 23 primes. Use $S=7$, $C=3$ and lower left corners $(8596,8659)$ and $(8603,8659)$. Keep both surveys fixed. Blue jumps belong to the left farmer and green ones to the right. The three numbered dots tell us where we change hands and in which port.](../figures/handover.svg){width=100%}

At $K=10$ the ten primes in the overlap form three ports of sizes 3, 3 and 4. From $u$ the left farmer can reach only port 1. Working backwards from $w$, his neighbour can reach only port 3. Where are they to meet? Let the neighbour have the pencil at 1. He can get around to 2. Now **give it back**. The first farmer can get from 2 to 3. The neighbour takes over again and finishes the walk.

Below $\sqrt{10}$ we cannot get past the first two dots. Above it the next possible jump length here is $4$ (squared distances are even sums of two squares). The broken line then lets the neighbour finish unaided from 1.

When would one handover suffice for every connected pair of groups on opposite sides? Give each left group a row and each right group a column. Mark a cell if the groups share a port. **Any three marked corners of a rectangle must imply the fourth.** The three marks give us a walk, $A,B,C,D$ in the drawing. A single handover would require a mark at $(A,D)$. Conversely, given this rule, replace the first three handovers by one. A walk between opposite sides has an odd number of handovers. Repeat until one remains.

Try Figure 17 again. Read entries 12, 6 and 5 of the two letters. We have exactly the same three marks, $(25,19),(5,19),(5,22)$, and no $(25,22)$. Start in group 25 of $T$ and finish in group 22 of $U$, both endpoints outside the strip. There are $948\times7$ such pairs. Cross out the other groups with just one neighbour. All that remains of this component is our chain. Among the handovers on any such walk we must find 12, 6 and 5 in that order. See `formal/farm`.

\clearpage

Every node starts with its group's reported collar bits. A merge combines the bits by logical OR, so each component $D$ has

$$
m(D)=\bigvee_{(T,\ell)\in D}\bigl(m_I(T,\ell),m_O(T,\ell)\bigr),
\qquad
\mathit{span}\iff\exists D:\ m(D)=(1,1).
$$

A component can acquire $I$ from one tile and $O$ from another. The host combines existing marks; it does not perform new radial membership tests.

Let us put three reports, $A,B,C$, in one row. Figure 22 below shows what we keep after each join. For the individual report entries see Figure 51 in Appendix B. The lists facing each other between $A$ and $B$ are $[1,2,1,3]$ and $[2,2,3,1]$. The first two matches connect $A$'s distinct groups 1 and 2 through $B$'s group 2. The third connects $B$'s groups 2 and 3 through $A$'s group 1. The fourth joins $A$'s group 3 to $B$'s group 1 in a separate component. Equal label numbers across tiles have no special meaning.

Group 1 of $A$ carries $I$. Although $B$ has no collar marks, both entries of its right-face list $[2,3]$ now belong to that same $I$-marked component. The next tile, $C$, presents left-face labels $[1,2]$, with $O$ on group 1. Matching the two positions connects the collars. This example also shows why routes need not move rightward or radially outward: each tile can supply a connection between groups in an earlier tile. Appendix B.1.1 gives the complete report table and joins.

If the return to an earlier tile looks contrived, here are the first two joins on the chain we used for one of the crossings at eighty million. From group 7 of a tile, go to group 3 of its upper neighbour. Come straight back to group 17 of the first tile. Appendix D.4 shows the 157 tiles we used to find a prime path and what happened when we let the impala visit one more.

A missing neighbour supplies no cross-tile edge. Ports on an exposed face still create their local nodes and load their marks; they may connect through another face. Exposure itself gives no collar mark. The grid's active intermediate tiles carry corner connections through ordinary face matches (§3.3), without reflected reports or artificial boundary links.

### 3.4.2. Keeping the live frontier

After composing column $i$, retain its right-face entries

$$
F_i=\{(j,k):T_{i,j}\text{ is active},\ 1\le k\le N_{T_{i,j},\mathrm{right}}\}.
$$

The retained state is a partition of $F_i$, with two collar bits per component. Its invariant is precise: two frontier entries share a component exactly when **all reports processed so far** connect them, including through earlier columns; each component retains all marks acquired along those connections. All frontier components survive this compression, including those with neither mark. Later reports may attach collar-bearing groups to different contacts of an unmarked component and need the connection it preserves.

In the example, keeping only $B$'s local labels $[2,3]$ would lose the connection supplied by $A$. Instead, both entries point to one retained component carrying $I$. A later report can enter through either port and use that connection even after $A$'s internal nodes have gone.

![One frontier transition in the same schematic example. After A, four right ports reference three components. Absorbing B merges the first two old components and connects B's distinct groups 2 and 3 through A's group 1. The component containing A:3 and B:1 has no B right port and retires. Compaction keeps two frontier entries pointing to one I-marked component. When C is subsequently ingested, that component acquires O and retires too; the positive flag remains true. Arrows indicate processing steps, not directed paths.](../figures/module34-frontier.svg){width=100%}

To advance, create the new column's port-referenced groups, load their marks, and join vertical neighbours. Match its left ports to the previous frontier at equal rows and port positions. Then replace the composed graph by its partition and marks on **all** current right ports, including exposed ones. A component with no current right port cannot meet a later report and may retire. A complete empty column clears the frontier; no match skips across the gap. Reports must be supplied as complete columns in grid order, with correct increasing-row placement.

For valid inputs, a component with both marks establishes a crossing that later joins cannot undo. A separate Boolean $\mathit{span}$ therefore remains true even after that component retires. For a negative we read every scheduled column. Even if our frontier is empty, a later column may contain a crossing. Corollary 4.11 gives the precise region we have checked so far.

The implementation names these outcomes \texttt{SPANNING} and, after complete ingestion without a crossing, \texttt{MOAT}. Their annular meaning depends on the stated validity conditions; the overflow-induced positive status is not a witness. A valid collar crossing still gives no route from the origin. Section 4 proves the composition and frontier arguments; Section 5 distinguishes detector outcomes from accepted execution evidence.

**Can we save that one bit?** Finish column four of the little calculation in §3.2.5, starting at column zero. Number the surviving classes from one, in order of first appearance from the bottom up. Here is the entire list. Each bracket is one tile's right edge, starting at row four.
$$
[1]\quad[1,2,3]\quad[1,2,3,4]\quad[4,5]\quad[5].
$$
Classes 1 and 4 carry the inner mark. Class 5 carries the outer mark. Classes 2 and 3 have neither. Which of the two calculations am I doing?

Either. At radius 47 I got a crossing in column three. By the time I wrote down this list, the component which gave me the crossing had disappeared from the frontier. At radius 48 I had no crossing and was never going to get one. In both cases the very last list, after column six, is empty. We had better keep the bit.[^letters]

**How few letters could we have got away with?** At 47 there are 28 letters. Give me the letter from the right-hand farmer in §3.2.5 and the one immediately below it. I can give you the answer. Take the first of these two letters away from me and give me all the remaining 27. I can no longer give you the answer.

Call these farmers $A$ and $B$. Call their respective neighbours on the left $C$ and $D$. Look at Figure 62 if you would like to try it. All four see the prime $(15,34)$. Farmer $A$ can go from there to the outer collar. Both $B$ and $D$ can take me there from the inner collar, in one jump from $(15,32)$. So why would the letters from $A$ and $D$ alone be insufficient?

I have just told you something I did not put in the letters. The two farmers see the *same prime*. With neither a coordinate nor a common side to go by, the reader of the letters has no way of knowing this. Put $C$ back. Match port two on $D$'s top edge to port two on $C$'s bottom edge. Now match port one on $C$'s right edge to port one on $A$'s left edge. The reader can get across. Appendix F.2 determines all the ways of doing this with a subset of the letters.

**What did we actually keep?** I can give you the whole first column of one of our largest experiments. Let the impala jump six units. Start the annulus at radius $80\,000\,000$ and give it a width of $15\,782$. All 63 reports of column zero happen to fit in the sample that we save for verification.

There are $144\,964$ primes in the union of these halos. Of them $7\,333$ lie in the strip along our right edge. The 63 tiles send $1\,175$ right entries, referring to 847 groups when we distinguish the tiles they came from. Put the reports together. There are now 714 classes on the frontier. Two have touched the inner collar. Two others have touched the outer collar. We have to remember the other **710** too.

Move the outer circle out by eight. There are now 84 more primes in this column. How much did our message to the next column change?

Every one of the $1\,175$ entries agrees. Number the classes in order of first appearance. In both cases the very last entry, port 11 of tile $(0,312561)$, says “component 713, outer collar”. In one experiment the port contains 28 primes. In the other it contains 32. The same thing has happened on the left of our neighbour. He will know which primes we are talking about because we gave him the same *geometry*.

This first message is identical at all nine integer widths from $15\,782$ to $15\,790$. Yet the answers to the annular question differ. The calculation has another $221\,014$ columns to go. At the far end, for the first width, we have no classes left at all. The answer is yes. We have kept the bit.

The example can be repeated in a few seconds by direct enumeration and by reading the saved reports (`paper/evidence/frontier`). Section 4.7 bounds the size of the frontier. Appendix B.1 gives the transition pseudocode, caller obligations and host storage.

## 3.5. Executing the complete computation

The grid specifies the jobs, TileOp produces their reports, and the frontier combines them. The CPU first constructs the ordered grid and prepares the shared arithmetic tables. The GPU computes independent tiles in batches with bounded working storage; the CPU consumes returned reports at their prescribed tile positions, as complete columns in grid order. Production may divide a column into smaller units, but composition receives the whole column, including empty scheduled columns. Appendix B.2 gives the supported execution conditions, CUDA schedule, storage lifetimes and complete-run pseudocode.

On a valid crossing we can stop after a complete column. For a negative the program requires every column and tile report. Reports already produced beyond a positive may remain unused. An interruption before either valid completion is incomplete, while detected capacity or execution failures invalidate the affected evidence; the implementation's conservative overflow-induced \texttt{SPANNING} status is not a crossing witness. Section 4 proves the construction under its assumptions. Section 5 specifies how an actual run is checked, including an independent coordinate path for an accepted positive; a negative detector audit is not an independent negative certificate.

[^letters]: See `paper/evidence/letters/` for the two letters and all seven columns in each calculation. The lists here record the partition and marks. Even when these agree, the primes can differ. In the last port of row eight, $(23,42)$ joins three other primes when we go out to 48.
