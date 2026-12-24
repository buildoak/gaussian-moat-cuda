# 4. Analytical correctness

We can afford to do this calculation because we throw away almost everything we calculate. Each job discards its primes as soon as it has made its report. The host in turn discards whole columns of reports. **We shall prove analytically that both reductions preserve the answer to the crossing question.**

Give us a walk across the octant. We must be able to follow it through the reports, however often it leaves a tile and comes back. Now give us a connection made by the host. We must be able to go the other way and exhibit a walk on primes for every part of that connection.

There is a further difficulty in discarding a column. A crossing may pass through it even though we have yet to see *either end* of the crossing.

We first worked out the argument on paper.[^fountain] The analytical proof below follows that construction. In December we formalised it in Lean 4 and strengthened the result for a partial scan. Section 4.10 isolates the hypotheses needed to join independent pieces of an arbitrary finite undirected graph.

## 4.1. Overview of the analytical proof

Suppose we had room for a single union–find over all the primes in our octant of the annulus. Give every prime the number of its connected component. Write down the numbers we see in the inner collar, then those we see in the outer collar. **Does any number occur on both lists?** This is the calculation with which we shall compare TileOp.

Figure 72 follows one crossing through four equivalent tests. The two reductions take place in the octant.

1. **From primes to reports.** On the grid of §4.2, neighbours list the same ports in the same order (§4.3). Every jump belongs to some halo. Where two successive jumps are seen by different jobs, we can transfer the intervening prime from one to the other, even across a corner (§4.4). Marking whole halo groups then gives the same crossing test as the single union–find (§4.5).
2. **From reports to the frontier.** Every connection from a processed column to a later, unprocessed one must pass through a right-face port of the last column read. It suffices to know how these ports are connected through the columns already read, which collars their components meet and whether we have already found a crossing (§4.6).

Folding a path into the octant completes the equivalence. The argument which gives us the upper bound goes one way only. Any walk from zero reaching the outer collar would contain a crossing (§4.7, Theorem 14).

![The four tests for a crossing. At $K=4$, $S=5$ and radii 35 and 47 we can follow the same seven jumps through the calculation. The second panel enlarges the path after reflection in the imaginary axis. The first prime moves from $(-15,32)$ to $(15,32)$ in the octant $0\le x\le y$. The two groups in tiles $(3,6)$ and $(3,7)$ meet at the first port of their shared face. The flag remains set after column 3. The last line gives the one-way implication for the annulus with outer radius 48.](../figures/proof-chain.svg){width=100%}

The original argument tells us what the frontier and the crossing flag preserve about the reports read so far (Lemma 10). The stronger result identifies exactly which part of the prime graph we have tested (Corollary 11).

We bound the size of a column and of the frontier in §4.8 and compare the two proofs in §4.9.

[^fountain]: Yes, real paper and a fountain pen. For ten consecutive days, some time around April, I worked out the argument by hand before typing it up in Markdown. I very nearly wrote a blog post on analytical mathematics being the most mind-bending occupation on Earth.

## 4.2. The graph, the grid and the local computations

**Graph and boundary sets.** Fix positive integers $K,S,R_{\mathrm{in}},R_{\mathrm{out}}$, with $R_{\mathrm{in}}<R_{\mathrm{out}}$, and put
$$
C=\lfloor\sqrt K\rfloor,\qquad W=R_{\mathrm{out}}-R_{\mathrm{in}}.
$$
The lattice annulus $\mathcal A$ and its canonical octant $R$ are
$$
\begin{aligned}
\mathcal A&=\{(x,y)\in\mathbb Z^2:R_{\mathrm{in}}^2\le x^2+y^2\le R_{\mathrm{out}}^2\},\\
R&=\{(x,y)\in\mathcal A:0\le x\le y\}.
\end{aligned}
$$
Let $\mathcal P$ consist of the lattice points of ordinary prime norm off the axes, together with the points on the axes whose absolute nonzero coordinate is a prime congruent to $3$ modulo $4$ (§1.1). Thus $A=\mathcal P\cap\mathcal A$ is the set of Gaussian primes in the annulus. Its graph $G_A$ joins distinct primes at squared distance at most $K$. We shall decompose the graph of all the octant primes,
$$
G_R=G_A[A\cap R].
$$
The brackets denote an induced subgraph. In particular we keep every edge of $G_A$ with both endpoints in $R$. Writing $\|p\|=|p|$ for distance from the origin, define the full-annulus collars $I,O$ and their restrictions $I_R,O_R$ by
$$
\begin{aligned}
I&=\{p\in A:\|p\|\le R_{\mathrm{in}}+\sqrt K\},\\
O&=\{p\in A:\|p\|\ge R_{\mathrm{out}}-\sqrt K\},\\
I_R&=I\cap R,\qquad O_R=O\cap R.
\end{aligned}
$$

**Connectivity and labels.** Write $u\sim v$ for connectivity by a finite path, specifying the graph when it differs from $G_R$. A path of length zero is allowed. For sets, $I_R\sim O_R$ means that some $u\in I_R$ connects to some $v\in O_R$. Write $I_R\not\sim O_R$ when none does.

Let $g(u)$ label the component of $u$ in the single union–find of §4.1, and $g(D)$ the set of labels appearing on a set $D$. Thus
$$
u\sim v\iff g(u)=g(v),\qquad
I_R\sim O_R\iff g(I_R)\cap g(O_R)\ne\varnothing.
$$
These labels specify the reference answer. Our algorithm never has to compute them.

**Tiles and geometry.** Use the zero-offset closed squares
$$
T_{i,j}=[iS,(i+1)S]\times[jS,(j+1)S],\qquad i,j\ge0,
$$
selecting a tile exactly when its proper square contains a lattice point of $R$. Thus a tile may be active even if it contains no prime. For a tile whose lower-left corner is $(t_x,t_y)$, set
$$
\begin{aligned}
H_T&=[t_x-C,t_x+S+C]\times[t_y-C,t_y+S+C],\\
V_T&= A\cap R\cap H_T,\qquad G_T=G_R[V_T].
\end{aligned}
$$
Take $T=T_{3,6}$, the lower tile in the crossing in Figure 72. The shaded square in Figure 76 selects the job. Its margin determines the vertices we must examine. For instance, $(18,35)$ belongs to the square. The permitted jump to $(18,37)$ takes us outside it. Both primes and the jump between them belong to $G_T$.

![The lower tile of a crossing at $K=4$, $S=5$ and radii 35 and 47. The proper square has lower-left corner $(15,30)$. The dashed boundary encloses its halo $H_T$. Of the hundred lattice sites in the halo, 73 lie in $R$. The ten primes among them form the vertex set $V_T$. The nine edges give components of six and four primes.](../figures/halo-graph.svg){width=100%}

We use two geometric conditions.
$$
2C<S,\qquad W>S\sqrt2+2\sqrt K. \tag{4.1}
$$
The first condition limits halo overlap to neighbouring tiles, including diagonal neighbours. To separate the radial collars it suffices to have $W>2\sqrt K$. The stronger inequality in (4.1) puts any two primes in opposite collars farther apart than the diagonal of a tile. We shall need precisely this fact when omitting groups with no ports.

**Valid reports.** A report is valid *for a particular tile*. The job uses all and only the primes and permitted jumps of its clipped halo. It completes the local operations and encodes the resulting ordered lists and marks without loss. The marks here have their radial definitions. The integer tests in (4.6) require $K\le R_{\mathrm{in}}^2$. A valid column contains exactly one such report for each active tile, at that tile's address, and no others.

The jobs may finish in any order. The host reads complete columns in order of increasing column index, and their reports in order of increasing row index.

A mathematical report can have as many entries as its local graph requires. To realise one on the GPU we also need arithmetic and primality tests correct on the domain of the calculation and sufficient capacity in the working arrays and report. We separate these requirements from the geometric argument.

## 4.3. Local groups and shared ports

On a common face the host joins group 5 in one tile to group 19 in its neighbour because both labels occur in sixth position. We must prove that the two entries refer to the same primes.

In Figure 73 there are thirty such primes. The first, $(20\,000\,001,70\,207\,030)$, has indices 542 and 540 in the two tiles. Its halo roots are 5 and 174, renumbered 5 and 19 in the reports (§3.2.3).

![The sixth port on the right of $T$ and the left of $U$. We plot the strip with $h$ increasing to the right. The ring marks the first of the thirty primes of $P_6$ in $(h,d)$ order. The lines give enough jumps to connect all thirty. The square is a prime of another port. The two jobs agree on the position of $P_6$ even though they assign different indices to its first prime and different labels to its halo group.](../figures/proof-overlap.svg){width=100%}

Write $f$ for a face, named bottom, top, left or right. The set $F_{T,f}$ consists of the primes of $V_T$ within perpendicular distance $C$ of the line containing $f$. It includes the extensions at the corners. The ports $P_{T,f,k}$ are the nonempty components of $G_T[F_{T,f}]$, ordered by the least pair $(h_f,d_f)$ in each component. The first coordinate runs along the face, the second is the signed displacement from its line (§3.2.3).

Let $g_T(w)$ label the component of $w$ in the halo graph $G_T$. Every path in the halo is a path in the octant. Hence for $u,v\in V_T$,
$$
g_T(u)=g_T(v)\quad\Longrightarrow\quad g(u)=g(v).
$$
The converse can fail. A path may leave the halo and come back to a different local group.

Before the final renumbering the entry at position $k$ is
$$
R_{T,f}[k]=g_T(w)\qquad(w\in P_{T,f,k}).
$$
Renaming the retained groups injectively gives the packed list $L_{T,f}$.

**Lemma 1 (local partitions and matching ports).** The local procedures compute the component partitions of $G_T$ and $G_T[F_{T,f}]$. Every port lies in one halo component, so the choice of $w$ in its recorded label is immaterial. If face $f$ of $T$ coincides with face $f'$ of its neighbour $U$, the two ordered lists of prime sets agree,
$$
N_{T,f}=N_{U,f'},\qquad
P_{T,f,k}=P_{U,f',k}\quad(1\le k\le N_{T,f}).
$$

*Proof.* Exact prime generation gives the vertices. Bitmap rank numbers them bijectively. The table $\mathcal J_K$ consists of the nonzero integer offsets of squared length at most $K$ leading to a lower row or to the left on the same row. Exactly one orientation of each edge satisfies this rule. The halo loop therefore visits every edge once. Union–find starts with singletons and joins the sets containing the two endpoints of each edge. Each merge preserves true connectivity and every edge is eventually joined. The same argument applies to the strip, where we test all pairs. Section E.1 gives the arithmetic details.

Since $G_T[F_{T,f}]\subseteq G_T$, a strip component is contained in one halo component. It need not exhaust that component.

The rectangular halos of two tiles sharing a complete face intersect in exactly the strip around that face. Both jobs restrict the primes to the same $R$. They therefore obtain identical strip graphs. On a horizontal face both measure $h_f$ to the right from the same abscissa and $d_f$ upwards from the same line. On a vertical face both measure $h_f$ upwards from the same ordinate and $d_f$ to the right from the same line. Every pair used in the ordering agrees.

Distinct ports have distinct representatives. Neither prime indices nor halo labels enter the ordering. Finally, injective relabelling preserves equality of groups, and a report within capacity loses no entries. $\square$

For example, positions 5, 6 and 7 read $[5,5,23]$ in $T$ and $[22,19,19]$ in $U$. Tile $T$ joins port 5 to port 6 and tile $U$ joins port 6 to port 7. The two paths may use *different* primes in port 6. By Lemma 1 a path in the strip joins these primes. Neither job need send their coordinates.

For the proof, first keep one vertex per port. In a tile $T$, the graph $\Gamma_T$ has a vertex $(f,k)$ for each port. Join two distinct vertices if their labels $L_{T,f}[k]$ agree. Each connected component of $\Gamma_T$ represents one halo group containing ports. To form the port graph $\Gamma$ take the disjoint union of these graphs, tagging each vertex with its tile. Add a bridge for every match
$$
(T,f,k)\;-\;(U,\bar f,k)
$$
between active neighbours with shared faces $f,\bar f$. A within-tile edge represents a halo path. A bridge identifies two copies of the same set of primes (Lemma 1). No jump is required.

## 4.4. From the grid to global connectivity

Consider two consecutive jumps of a path. One tile may have supplied the first jump and a diagonally adjacent tile the second. The intervening prime belongs to both halos, but the host makes no direct comparison between the two reports.

A third active tile sharing a face with each of the other two would suffice. We have to prove that the grid includes such a tile. Even a square cut by a circle need not contain a lattice point of our region. We first determine which rows of each column contain such points.

**Lemma 2 (integer sections and towers).** Here it suffices to have integer radii $0\le R_{\mathrm{in}}<R_{\mathrm{out}}$ and an integer $S\ge1$. Let $\mathrm{Tower}_i=\{j\ge0:T_{i,j}\text{ is active}\}$. The active tiles of a column have no gaps between them. More precisely, the active columns are exactly $0\le i\le\lfloor X/S\rfloor$, where $X=\lfloor R_{\mathrm{out}}/\sqrt2\rfloor$. Each active tower is an integer interval. Adjacent active towers share a row and their respective endpoints differ by at most one.

*Proof.* At integer $0\le a\le X$, the available heights are exactly
$$
\begin{aligned}
J(a)&=[L(a),U(a)]\cap\mathbb Z,\\
L(a)&=\max\{a,\lceil\sqrt{\max(0,R_{\mathrm{in}}^2-a^2)}\rceil\},\\
U(a)&=\lfloor\sqrt{R_{\mathrm{out}}^2-a^2}\rfloor.
\end{aligned} \tag{4.2}
$$
For $a>X$, any point with $y\ge a$ would have $a^2+y^2\ge 2a^2>R_{\mathrm{out}}^2$. Every displayed section is nonempty. For $a\le R_{\mathrm{in}}/\sqrt2$, the unrounded separation is
$$
\frac{R_{\mathrm{out}}^2-R_{\mathrm{in}}^2}
{\sqrt{R_{\mathrm{out}}^2-a^2}+\sqrt{R_{\mathrm{in}}^2-a^2}}
\ge W\ge1.
$$
A closed interval of length at least one contains an integer. For $a\ge R_{\mathrm{in}}/\sqrt2$, the integer point $(a,a)$ meets both radial bounds.

The real functions
$$
y_{\mathrm{lower}}(x)=\max\{x,\sqrt{\max(0,R_{\mathrm{in}}^2-x^2)}\},
\qquad y_{\mathrm{upper}}(x)=\sqrt{R_{\mathrm{out}}^2-x^2}
$$
are 1-Lipschitz on the relevant octant interval. The lower function follows the inner arc up to its diagonal intersection and then follows $y=x$. On either circular arc up to the diagonal the absolute value of the slope is $x/y\le1$. Translating a real number by one translates its floor and its ceiling by one. Hence at consecutive integer arguments
$$
|L(a+1)-L(a)|\le1,\qquad |U(a+1)-U(a)|\le1. \tag{4.3}
$$
The union of two consecutive sections therefore contains every integer height between their extremes. The sections need not intersect. At width one, with radii 6 and 7, for instance, $J(3)=\{6\}$ and $J(4)=\{5\}$.

The union of the sections over
$$
D_i=[iS,\min\{(i+1)S,X\}]\cap\mathbb Z
$$
is $[m_i,M_i]\cap\mathbb Z$ for every nonempty $D_i$, where $m_i=\min_{a\in D_i}L(a)$ and $M_i=\max_{a\in D_i}U(a)$. Closed row bands meet it exactly for
$$
j_{\mathrm{low}}(i)=\max\{0,\lceil m_i/S\rceil-1\},
\qquad j_{\mathrm{high}}(i)=\lfloor M_i/S\rfloor. \tag{4.4}
$$
The minus one retains boundary-only intersections. Nonempty $D_i$ give the stated column range.

Adjacent domains share the integer seam $a=(i+1)S$. A point of its nonempty section supplies a common active row. Every integer of either domain lies within $S$ of an integer of the other. Equation (4.3) therefore gives $|m_{i+1}-m_i|\le S$ and $|M_{i+1}-M_i|\le S$. The floors and ceilings in (4.4) change by at most one. This includes a shortened last column, even one consisting only of its left boundary. $\square$

For instance, in column 1 of Figure 23, with $S=4$, the left edge is at $x=4$ and the lowest point is $(4,4)$. That point alone activates row 0. Starting at $\lfloor m_i/S\rfloor=1$ would lose it. At the opposite end of column 0, only $(0,16)$ activates row 4. Neither point is prime. The host can decide whether to include these rows before the first sieve starts.

**Corollary 3 (exact enumeration).** It suffices to test candidates from either end of a column until the first active tile is found at each end. The bracket and trimming procedure of §3.3 returns precisely the rows $j_{\mathrm{low}}(i)\le j\le j_{\mathrm{high}}(i)$ of (4.4) in each active column, and none in any other column.

*Proof.* A witnessing point in $T_{i,j}\cap R$ satisfies
$$
((i+1)S)^2+((j+1)S)^2\ge R_{\mathrm{in}}^2,\qquad
(iS)^2+(jS)^2\le R_{\mathrm{out}}^2,\qquad j\ge i-1.
$$
These are the necessary corner and octant bounds defining the candidate row bracket. None excludes an active tile. Testing whether $J(a)$ meets $[jS,(j+1)S]$ for some integer $a$ in the tile is exact. Trimming inactive endpoints therefore finds the true first and last active rows or exhausts the bracket. Lemma 2 supplies every row between two surviving endpoints. The enclosing column range $0\le i\le\lfloor R_{\mathrm{out}}/S\rfloor$ contains all active columns. $\square$

For the diagonal pair we need just two conclusions of Lemma 2. Each tower is an interval, and adjacent towers have a row in common.

**Lemma 4 (corner transfer).** A prime common to two diagonal halos can always be transferred across two shared faces. If $T,U$ are active diagonal neighbours, there is an active tile $V$ sharing a face with each, with
$$
H_T\cap H_U\subseteq H_V.
$$
Every prime of the intersection lies in both of the corresponding strips of $V$.

*Proof.* Suppose $T_{i,j}$ and $T_{i+1,j+1}$ are active but both common face neighbours are inactive. Tower contiguity then puts every row in column $i$ at or below $j$, and every row in column $i+1$ at or above $j+1$, contradicting their common row. For a downward diagonal the inequalities reverse.

The halo overlap is the square extending $C$ units in each coordinate direction from the shared corner. Either common face neighbour's halo contains it, and its two relevant strips contain every point of that overlap. Common clipping to $R$ preserves these facts. $\square$

![Integer occupancy and corner transfer. At left, closed row bands include boundary-only intersections. The dots show lattice points for $S=4$ and radii 5 and 16, irrespective of primality. At right, the strips along the bottom and right sides of $V$ both contain the dark square where the halos of $T$ and $U$ overlap. The schematic shared prime $w$ need not be the lattice point that witnesses tile activity.](../figures/module4-grid-corner.svg){width=100%}

**Lemma 5 (prime and edge coverage).** Each permitted jump in the octant is examined by at least one job. More precisely, every prime of $R$ belongs to an active proper square. For every active tile $T$ and every edge $\{p,q\}$ of $G_R$,
$$
p\in T\quad\Longrightarrow\quad \{p,q\}\in E(G_T).
$$
Distinct overlapping halos belong only to face or diagonal neighbours.

*Proof.* A prime $(a,b)$ belongs to $T_{\lfloor a/S\rfloor,\lfloor b/S\rfloor}$ and witnesses its activity. Each integer coordinate difference of an allowed jump is at most $C$, since $(C+1)^2>K$. A neighbour of a prime in the proper square therefore lies in its halo. Both endpoints are in $R$, so clipping retains the edge. If indices differ by at least two in either coordinate, the halo intervals have a gap of at least $S-2C>0$. $\square$

Why include the edges in Lemma 5? At radii 35 and 48 remove the unmarked job with lower-left corner $(15,35)$ from Figure 75. We still see every one of the 71 primes. Yet no remaining survey sees *both* $(18,37)$ and $(17,38)$, so we lose a permitted jump. Even perfect identification of equal primes cannot restore that edge. In §E.1 we give a case in which such an omission reverses the verdict.

Now that we have a tile for each jump, we must show that a walk can change tiles at the intervening prime.

**Lemma 6 (equivalence of port and prime connectivity).** Two represented primes are connected exactly when their ports are connected. For primes $u,v$ and any tile-tagged ports $\mathrm{port}_u,\mathrm{port}_v$ containing them,
$$
u\sim v\text{ in }G_R
\iff
\mathrm{port}_u\sim\mathrm{port}_v
\text{ in }\Gamma. \tag{4.5}
$$
More generally, each endpoint may be any prime of the halo component containing its chosen port.

*Proof.* Start with a walk in the port graph. A within-tile edge supplies a halo path between any primes in its two ports. At each bridge choose the same prime in both copies of the shared port. Joining the local paths and attaching $u,v$ inside their respective ports gives a prime walk.

Conversely, first consider two active halos containing the same prime $w$. By Lemma 5 the tiles are equal, face neighbours or diagonal neighbours. In one tile, ports containing $w$ share its halo label. Face neighbours transfer $w$ through matching shared-strip ports. For diagonal neighbours, Lemma 4 supplies an active intermediate tile whose two relevant ports contain $w$ and hence have the same halo label. Two bridges and a within-tile connection transfer $w$. In either transfer, any specified port of the component containing $w$ connects to the required shared-face port inside $\Gamma_T$.

Now assign each edge of a prime path $u=p_0,\ldots,p_n=v$ to an active covering halo. Group consecutive edges assigned to the same tile into a single subpath. Its entry and exit primes have the same halo label. At a change of tile, the shared path vertex transfers by the preceding argument. Apply the same argument between the specified endpoint tiles and the first and last edge tiles. This attaches the requested ports even when they lie on different faces from the transfer ports. If $n=0$, the same-prime argument alone applies. Concatenation gives the port walk, without restricting path direction or repeated visits to tiles.

Finally, any prime in a port-bearing halo component connects locally to a prime of one of its ports. Attaching those local paths at both ends proves the extension. $\square$

The tile assigned to an edge need not contain either endpoint in its proper square. It is enough to have seen both in the halo. We shall use this freedom to determine how far the calculation extends beyond the last processed square.

**Host contraction.** The host uses one node for all the ports of a given group in a tile. Contract each component of each $\Gamma_T$ to $(T,\ell)$, where $\ell$ is its report label. The bridges become exactly the host's joins. A port walk projects to a host walk after consecutive repetitions are deleted. A host walk lifts by connecting entry and exit ports inside each contracted component. Thus contraction preserves connectivity. A group without ports creates no node, even if its marks are stored. An exposed-face port still refers to a node. Only its bridge to an absent neighbour is missing.

## 4.5. Collar marks and the crossing test

We can now follow a path between any two represented groups. A crossing may start or finish at a prime outside every face strip of its tile. We must still recognise its group as meeting a collar.

The top strip of our 50-prime tile contains no prime of the inner collar. Yet its only port belongs to a group of 49 primes, some of which lie in that collar. The mark records precisely this fact (Figure 18).

Write $Q_{T,f,k}$ for the component of $G_T$ containing $P_{T,f,k}$. A port inherits both marks from this *whole component*. In symbols the sets of marked ports are
$$
\begin{aligned}
I_{\mathrm{ports}}&=\{(T,f,k): Q_{T,f,k}\cap I_R\ne\varnothing\},\\
O_{\mathrm{ports}}&=\{(T,f,k): Q_{T,f,k}\cap O_R\ne\varnothing\}.
\end{aligned}
$$
Testing every prime in $V_T$ and taking the logical OR of the two bits separately within each group computes the required marks.
The witnessing prime need not belong to the port. Face exposure and face names do not determine membership. All ports contracted into one host node have the same marks. Taking their OR on joining nodes preserves the two existence conditions.

**Lemma 7 (integer radial tests).** Membership of either collar can be decided exactly by an integer comparison, even when the jump length is irrational. If $p\in V(G_R)$, $n=\|p\|^2$ and $R_{\mathrm{in}}\ge\sqrt K$, then
$$
\begin{aligned}
p\in I_R
&\iff(n-R_{\mathrm{in}}^2-K)^2\le4R_{\mathrm{in}}^2K,\\
p\in O_R
&\iff(R_{\mathrm{out}}^2-n+K)^2\le4R_{\mathrm{out}}^2K.
\end{aligned} \tag{4.6}
$$
The same tests characterise $I,O$ in the full annulus.

*Proof.* For either radius $r\ge\sqrt K$, taking square roots on both sides of $(n-r^2-K)^2\le4r^2K$ gives $|n-r^2-K|\le 2r\sqrt K$. This puts $n$ between $(r-\sqrt K)^2$ and $(r+\sqrt K)^2$, exactly the condition $r-\sqrt K\le\|p\|\le r+\sqrt K$. Annulus membership supplies one inequality at each boundary. All steps are reversible. $\square$

<!-- insert E.1 -->

The host never reads the marks of a group without ports. We must show that such a group can neither extend through another tile nor contain a crossing of its own. Recall the reason for requiring $W>S\sqrt2+2\sqrt K$ in (4.1). The two collars must be farther apart than the diagonal of a tile.

**Lemma 8 (first exit and portless components).** A path leaving a halo must meet a port before it leaves. Consequently a component $Q$ of $G_T$ with no port is a whole component of $G_R$, lies in $T$ and, under (4.1), satisfies
$$
Q\cap I_R=\varnothing\quad\text{or}\quad Q\cap O_R=\varnothing.
$$

*Proof.* If a path from a halo component $Q$ leaves $G_T$, take its first exiting edge $p\to q$. Its preceding subpath stays in $Q$. Both vertices belong to $G_R$, so the only way to leave the tile graph is to leave the halo. For example, $q_x>t_x+S+C$ implies
$$
t_x+S<q_x-C\le p_x\le t_x+S+C,
$$
making $p$ a right-face prime in $Q$. The other exits give the other faces. Thus a portless $Q$ cannot reach a vertex outside the halo or in a different local component. It is a whole component of $G_R$.

Every halo point outside the proper square belongs to a face strip. A portless $Q$ therefore has diameter at most $S\sqrt2$. But for $u\in I_R$, $v\in O_R$,
$$
\|v-u\|\ge\|v\|-\|u\|\ge W-2\sqrt K>S\sqrt2. \tag{4.7}
$$
Such endpoints cannot both lie in $Q$. The diameter estimate applies to the tile proper. The entire halo can meet both collars. $\square$

\Needspace{12\baselineskip}

**What if we drop the width condition?** Take $K=4$, $S=16$ and radii 131 and 140. Direct enumeration gives 129 primes in our octant, in 46 components. Only one crosses. Here it is in full.
$$
\underbrace{(5,132)}_{\text{inner collar}}
\; \longleftrightarrow \; (5,134)
\; \longleftrightarrow \; (5,136)
\; \longleftrightarrow \; \underbrace{(5,138)}_{\text{outer collar}}
$$
Each jump has length two. All four primes lie in the tile with lower-left corner $(0,128)$. The nearest face is four units away. With strips extending only two units into the tile, the group has no port. The report would carry both marks, yet the compositor would miss the only crossing component.

Move the outer circle to 160. Now $29>16\sqrt2+4$, and the same four primes still form a whole component. It meets only the inner collar. We can safely ignore it in the crossing test. How many primes can we reach from the inner collar? Leaving out these four would give us 45. The answer is 49.

**Proposition 9 (exact octant verdict).** A crossing in the octant exists exactly when an inner-marked port connects to an outer-marked port. This is equivalent to having a host component with both marks after all reports have been joined. Under (4.1),
$$
\begin{aligned}
I_R\sim O_R\text{ in }G_R
&\iff I_{\mathrm{ports}}\sim O_{\mathrm{ports}}
       \text{ in }\Gamma\\
&\iff \text{a host component has both marks}.
\end{aligned} \tag{4.8}
$$

*Proof.* Suppose two ports are connected, the first marked for the inner collar and the second for the outer. Choose a prime in each port. The connection between the ports supplies a path between the chosen primes (Lemma 6).

The primes which supplied the marks need not belong to the ports. Each lies in the same halo component as the corresponding port. Extend the path at either end, within that halo, to the prime which supplied the mark. We have a crossing. Its endpoints give a common $g$ label in the two collar lists.

Conversely, let $u\in I_R$ and $v\in O_R$ have a common global label. Each lies in the proper square of some active tile (Lemma 5). Each of the two halo components containing these endpoints must have a port. Otherwise it would be the entire global component and could not meet both collars (Lemma 8). Choose one port in each. They bear the required marks. From the first port we can reach $u$ inside its halo, follow the crossing to $v$ and proceed to the second port within its halo. Lemma 6 now connects the ports.

Contracting the local port components preserves both connectivity and marks, which gives the equivalence with the host test. $\square$

This covers both an empty clipped halo and a nonempty clipped halo with no ports. Neither contributes a host vertex.

## 4.6. The frontier and the region covered by a partial scan

We may discard the primes and keep the reports (Proposition 9). We must now justify discarding earlier columns of reports as well.

Two ports on the right of the current column may be connected only by a path through several earlier columns. We must retain this connection for later joins. A component with no remaining right port can take part in no further join, but may already have supplied a crossing. We must retain that answer too.

To see why we need both kinds of information, take the two annuli with inner radius 35, outer radii 47 and 48 and jump limit two. At 47 a crossing has been found in column 3. By the time column 4 is complete its component has disappeared from the frontier. At 48 there is no crossing. With $S=5$ we retain the same five lists at the right of column 4 in either case,
$$
[1]\quad[1,2,3]\quad[1,2,3,4]\quad[4,5]\quad[5].
$$
In both, 1 and 4 carry the inner mark and 5 the outer. Even retaining all these connections and marks would have lost the one bit on which the answers differ.

After processing column $i$, let $\Gamma^{\le i}$ be the subgraph induced by the ports in columns $0,\ldots,i$, including the bridges between those columns. Let $F_i$ consist of the last column's right-face ports $(T_{i,j},\mathrm{right},k)$, identified by row and position. The retained connectivity information is their partition into classes, two marks per class and a persistent Boolean $\mathit{span}$. The implementation also keeps the latest column of reports for matching (§B.1.2).

**Lemma 10 (frontier invariant).** After each complete valid column the retained data give the same connections at the frontier, the same marks and the same crossing answer as the entire graph processed so far.

1. Two entries of $F_i$ have the same representative exactly when they connect in $\Gamma^{\le i}$.
2. Each retained class carries the OR of all marks in its entire processed component, including retired ports.
3. $\mathit{span}$ is true exactly when some processed component has both marks, including components no longer meeting $F_i$.

*Proof.* Initially the graph and frontier are empty and $\mathit{span}$ is false. Suppose the invariant holds for the prefix preceding column $i$. If $i>0$, every edge from that prefix to a future column passes through a right-face port of column $i-1$. Face bridges cannot skip columns. Replacing each prefix component meeting the previous frontier by its retained class therefore preserves all possible attachments and their marks.

Add the nodes for groups named by ports in the new column. Join vertical neighbours and match the left ports to the old right frontier. Union–find takes exactly the resulting transitive closure, with OR of the component marks. Set $\mathit{span}$ if any resulting component has both marks, before retiring any component. An earlier crossing persists since adding edges cannot disconnect its endpoints.

Finally, restrict to the current right-face entries, retaining one node per distinct root with its marks. A component absent from this frontier can acquire no future edge. These operations establish all three clauses for $i$. $\square$

We must retain unmarked classes too. Two later groups carrying opposite marks may connect through such a class. Processing columns from left to right does not require the paths to move in that direction.

![Why an unmarked frontier class must survive. Two later groups carrying opposite collar marks attach to contacts already connected through the processed prefix. Preserving that old connection produces the crossing. The nodes represent contracted port components in a schematic graph.](../figures/module4-neutral-frontier.svg){width=100%}

After the last column the processed graph is $\Gamma$ itself. Clause 3 and Proposition 9 give the complete octant answer. A positive answer at any earlier stage is final since the remaining columns can only add connections. An empty frontier by itself says nothing about possible crossings in later columns.

**How far have we actually searched?** The preceding argument suffices for the complete calculation. It concerns the graph of *reports*. The following strengthening, obtained in December, identifies the exact region of the *prime graph* decided by a prefix of the scan.

For example, with $S=256$ and $K=40$, the first column of proper squares ends at $x=256$. Its halos extend to $x=262$. A jump could have *both* ends in those last six units. The coverage argument which starts with an endpoint in a proper square no longer suffices.

**Corollary 11 (exact region of a partial scan).** The scan accounts for every jump up to the right-hand edge of the processed halos. After the first $n>0$ complete valid columns, $\mathit{span}$ is true if and only if there is a path from $I_R$ to $O_R$ in $G_R$ using only primes with
$$
x\le nS+C.
$$
Both collars are those of the original annulus. Either answer settles the octant crossing question as soon as $nS+C\ge X$, where $X=\lfloor R_{\mathrm{out}}/\sqrt 2\rfloor$.

*Proof.* Every processed halo ends at or before this cut. By Lemma 10 a positive supplies a connection through processed groups. Following the local paths and matching ports as in Lemma 6 gives a walk on the required side of the cut.

Conversely, take a crossing on that side and consider any jump along it. If either endpoint is strictly to the left of $x=nS$, a processed proper square contains it. Its halo sees both endpoints.

Suppose instead that both abscissae lie in $[nS,nS+C]$. We need an active square in the last processed column. Recall that the admissible heights at $x$ are the integers of $J(x)=[L(x),U(x)]\cap\mathbb Z$. Write $(a,y)$ for the lower endpoint, choosing either in a tie. Then $nS\le a\le X$. Since $U$ is nonincreasing and $L$ satisfies (4.3),
$$
U(nS)\ge U(a)\ge y,\qquad L(nS)\le L(a)+C\le y+C.
$$
Put $h=\max\{y,L(nS)\}$. Since $J(nS)$ is nonempty and $y\le U(nS)$, we have $L(nS)\le h\le U(nS)$. Thus $(nS,h)$ belongs to $R$ and witnesses an active square in column $n-1$. Its primality is immaterial. Both ordinates and $h$ lie in $[y,y+C]$, so both endpoints lie in this square's halo.

We can therefore make every change of tile in the proof of Lemma 6 within the prefix. At a diagonal change both possible intermediate tiles are in the same two columns as the original tiles. The separated collars ensure there is at least one jump. In the halos assigned to the first and last jumps, the endpoint groups must have ports by Lemma 8, since each belongs to a global component meeting both collars. The two marks reach a common processed component. Apply Lemma 10.

At $nS+C\ge X$ we have included every prime in $R$. Independent production in any batches gives the same transitions provided the reports are consumed in the prescribed order. $\square$

Write $X=qS+t$ with $0\le t<S$. There are $q+1$ columns. The test $n>0$, $nS+C\ge X$ succeeds with the last column omitted exactly when $q>0$ and $t\le C$. For example, with radii 41 and 53, $S=5$ and $K=4$, there are eight columns. After seven we have reached $7\cdot5+2=37=X$. No crossing has been found. The eighth column is active, yet the seven already determine the negative answer. The companion proof `seven_of_eight` checks this example.

For the runs reported here we require **every** column for a negative. For a positive the host may stop at the end of any complete column, even in the middle of a batch.

In one timing run the GPU returned a batch of $1\,550$ complete columns and the host stopped after reading the first two. The timing includes the cost of producing the other $1\,548$ columns (§C.5).

## 4.7. From the octant to a Gaussian moat

A walk from zero may leave the octant, and it may enter and leave the annulus several times. We deal with these two freedoms separately. We can reflect successive vertices independently, and we can select a part of the walk lying entirely in the annulus.

**Lemma 12 (octant folding).** A crossing of the full annulus exists exactly when there is a crossing in the canonical octant. The map
$$
F(a,b)=\bigl(\min\{|a|,|b|\},\max\{|a|,|b|\}\bigr)
$$
preserves Gaussian primality and radius and satisfies $\|F(p)-F(q)\|\le\|p-q\|$. Hence
$$
I\sim O\text{ in }G_A
\iff
I_R\sim O_R\text{ in }G_R. \tag{4.9}
$$

*Proof.* Absolute values and coordinate exchange preserve primality and norm. Absolute values contract coordinate differences. Sorting nonnegative pairs in the same order cannot increase squared distance. For $x_1\le x_2$, $y_1\le y_2$,
$$
[(x_1-y_2)^2+(x_2-y_1)^2]
-[(x_1-y_1)^2+(x_2-y_2)^2]
=2(x_2-x_1)(y_2-y_1)\ge0.
$$
Fold every vertex of a full-annulus path. Successive distances remain at most $\sqrt K$ and collar membership is unchanged. Consecutive vertices with the same image give a step of length zero. Delete such repetitions. The remaining octant walk connects the same collars. The gap $W-2\sqrt K>0$ prevents collapse to one vertex. Conversely, an octant path is already a full-annulus path. $\square$

**Radial collars and lattice witnesses.** A jump into the annulus from inside the smaller circle must land in the inner collar. The converse can fail even if we allow the jump to start at any lattice point inside that circle.

Among primes $p\in V(G_R)$, define $I_{\mathrm w}$ by the existence of a lattice point $q$ with $\|q\|<R_{\mathrm{in}}$ and $\|p-q\|\le\sqrt K$, and define $O_{\mathrm w}$ using $\|q\|>R_{\mathrm{out}}$. The witness need not be prime. The triangle inequality gives
$$
I_{\mathrm w}\subseteq I_R,\qquad
O_{\mathrm w}\subseteq O_R. \tag{4.10}
$$
The full-annulus witness sets use the same conditions with $p\in V(G_A)$ and are contained in $I,O$.

The reverse inclusions can fail even after a check on the nearest integer squared radii. The program checks two short intervals of squared radii, the *bad zones* (BZ), for Gaussian-prime norms. At $K=36$ and radii $1\,000$ and $2\,000$ neither interval contains such a norm. Yet $(322,953)$ belongs to the inner collar and every one of its 112 possible nonzero lattice steps leaves it outside the smaller circle (§E.2).

For the barrier argument the inclusions in (4.10) suffice. An extra starting point can make it harder to prove a negative, but it cannot invalidate one.

<!-- insert E.2 -->

Suppose a walk from zero reaches the outer collar. Look back from its first visit to that collar to its last entry into the annulus. The step by which it entered supplies its own witness.

**Lemma 13 (strict barrier bound).** In the absence of a crossing, no walk from zero can even reach the beginning of the outer collar. If $R_{\mathrm{in}}>0$, $W>2\sqrt K$ and $I\not\sim O$ in $G_A$, then
$$
p\in C_K(0)\quad\Longrightarrow\quad |p|<R_{\mathrm{out}}-\sqrt K.
$$

*Proof.* Suppose an origin route $p_0=0,p_1,\ldots$ reaches radius at least $B=R_{\mathrm{out}}-\sqrt K$. Stop at its first such vertex $p_t$. We have $B>R_{\mathrm{in}}+\sqrt K>0$, so $t>0$. Since its predecessor has radius below $B$,
$$
B\le\|p_t\|\le\|p_{t-1}\|+\sqrt K<R_{\mathrm{out}},
$$
so $p_t\in O$. Take the last preceding index $s$ with $\|p_s\|<R_{\mathrm{in}}$, which exists since $p_0=0$. Then
$$
R_{\mathrm{in}}\le\|p_{s+1}\|
\le\|p_s\|+\sqrt K<R_{\mathrm{in}}+\sqrt K.
$$
Thus $p_{s+1}\in I$ and $s+1<t$, because $B>R_{\mathrm{in}}+\sqrt K$. Between these endpoints all vertices are prime and have radius at least $R_{\mathrm{in}}$ by the last-exit choice, and below $R_{\mathrm{out}}$ by the first-hit choice. This is an annular crossing, a contradiction. The argument excludes reaching $B$ itself, so the bound is strict. $\square$

The only property of the starting vertex used here was that it lay strictly inside the inner circle. The same bound therefore holds for a walk starting at *any vertex of $G_K$* strictly inside that circle.

![Extracting a crossing from a route that may move inward. Stop at the first visit to the outer collar. Look backwards for the last point strictly inside the inner circle. The intervening prime path would lie in the annulus and connect its collars. The schematic plots radius against the index of a vertex along the route.](../figures/module4-barrier.svg){width=100%}

**Theorem 14 (correctness of the finite TileOp computation).** The complete scan decides exactly whether a prime path crosses the full annulus. Under the geometric conditions (4.1), with valid reports in their proper places and all columns composed in the order of §4.2,
$$
\mathit{span}=\mathrm{true}
\quad\Longleftrightarrow\quad I\sim O\text{ in }G_A.
$$
A positive answer after any valid prefix of complete columns suffices to establish a crossing. A valid complete negative implies
$$
\boxed{C_K(0)\subset\{z\in\mathbb Z[i]:|z|<R_{\mathrm{out}}-\sqrt K\}.} \tag{4.11}
$$
The origin component is then finite and a Gaussian moat exists for this jump limit.

*Proof.* Lemma 1 gives the common ports. Lemma 2 and Corollary 3 give the exact grid. Lemmas 4–6 and the host contraction preserve connectivity between represented groups. Lemma 7 justifies the integer tests in their stated domain. Whole-component marks, Lemma 8 and Proposition 9 give the octant crossing equivalence.

By Lemma 10 the final answer agrees with that of the entire host graph. Any earlier positive persists. We need no estimate of the region covered by a partial scan for either conclusion. Lemma 12 identifies the octant and full-annulus answers, and Lemma 13 gives the strict bound. A bounded lattice region contains finitely many vertices. $\square$

The equivalence concerns the existence of a crossing. It gives no assurance that we can reach the start of a crossing from zero. The radius in (4.11) is an upper bound. To locate the farthest reachable prime we also need evidence that it can be reached.

**Starting at zero or at $1+i$.** For $K\ge2$ the four primes $(\pm1,\pm1)$ belong to one component. Even at $K=2$ we can get from $(1,1)$ to $(-1,1)$ via $(1,2),(0,3),(-1,2)$ and rotate this walk. For any nonzero lattice point $(x,y)$ the squared distance to the nearest of the four differs from its squared distance to zero by
$$
2-2(|x|+|y|)\le0.
$$
Every prime adjacent to zero therefore either is one of the four or lies within one jump of one of them. Conversely, we can jump from zero to $1+i$. Adjoining zero therefore adds precisely one vertex to the component of $1+i$. This explains the two starting conventions used in §6.2.

## 4.8. Bounds on the size of a column and its frontier

Discarding earlier columns would be of limited use if a single column could grow indefinitely with the radius. We first bound its height, then count the connections that must survive it.

**Theorem 15 (height of a tower).** For fixed tile side $S$ and annulus width $W$, every column contains at most
$$
                         H=3+\left\lfloor\frac{\sqrt2\,W}{S}\right\rfloor
$$
active tiles, independently of the radius. For every pair of positive integers $S,W$, the closed octant grid attains this bound at arbitrarily large integer inner radii.

*Proof.* Take two lattice points $(x,m),(z,M)$ of the octant annulus with $m\le M$ and $|x-z|\le D$. Call their distances from zero $u,v$, in that order. We do not know which is greater. We do know that $v-u\le W$ and, since $0\le x\le m$ and $0\le z\le M$, that $u+v\le\sqrt2(m+M)$. Consequently
$$
\begin{aligned}
(M-m)(M+m)&=(v-u)(v+u)+(x-z)(x+z)\\
           &\le(\sqrt2\,W+D)(M+m).
\end{aligned}
$$
Cancel $M+m$ when it is positive. If both heights vanish the inequality $M-m\le\sqrt2\,W+D$ holds directly. For the lowest and highest points of our column, take $D=S$. The first active row has index $\max\{0,\lceil m/S\rceil-1\}$ and the last has index $\lfloor M/S\rfloor$, since a point on a grid line belongs to both closed rows (4.4). Thus the number of rows is at most
$$
2+\lfloor(M-m)/S\rfloor\le 3+\lfloor\sqrt2\,W/S\rfloor.
$$
This argument needs only positive integer $S,W$.

To attain the bound we shall place two lattice points near the diagonal, one on each vertical side of a column. Put $q=\lfloor\sqrt2\,W/S\rfloor$. Starting from $(m,n)=(1,1)$, iterate $(m,n)\mapsto(3m+4n,2m+3n)$. Then $2n^2-m^2=1$, $n$ grows without bound and $m/n\to\sqrt2$. Choose inner radius $r=mS$. In column $n-1$ consider
$$
P=(nS,nS),\qquad Q=((n-1)S,(n+q+1)S).
$$
Both lie in the octant and $r^2<|P|^2=r^2+S^2\le |Q|^2$. Moreover,
$$
(r+W)^2-|Q|^2=2S(mW-nqS)+W^2-S^2(q^2+2q+3).
$$
Since $\sqrt2\,W$ is irrational and $qS$ is an integer, $qS<\sqrt2\,W$. Thus the right side is positive for all sufficiently large pairs. The two corners activate rows $n-1$ and $n+q+1$. Lemma 2 supplies every intervening row, giving $q+3$ active tiles. $\square$

<!-- insert E.3 -->

Section E.3 illustrates the two boundary contacts in this construction. We can also compare the bound with the actual grids of our computations.

At $S=256$ and width $15\,782$, no tower can have more than 90 tiles. At inner radius $80\,000\,000$, three of the $221\,015$ towers attain 90. Column $220\,563$ runs from row $221\,376$ to row $221\,465$, inclusive. For the annulus of inner radius $72\,739\,560$ and width $32\,768$ the bound gives 184, and the tallest tower has 183 tiles. At inner radius $855\,000\,001$ and width $262\,144$ the corresponding numbers are $1\,451$ and $1\,450$.

With our report format and no overflow, there are at most $192H$ right-face entries. Even if every report uses all 128 labels, there are at most $128H$ live classes. A different bound follows from the observation that two distinct live classes cannot have primes within jumping distance of one another on the right of the current column.

**Proposition 16 (size of the frontier).** The number of live classes and the number of right-face entries are each bounded in terms of the annulus width and the jump limit alone. Under (4.1), put $C=\lfloor\sqrt K\rfloor$, $d=\lfloor\sqrt{K/2}\rfloor$, $L=\lfloor\sqrt2\,W\rfloor$ and
$$
B=\left\lceil\frac{2C+1}{d+1}\right\rceil
  \left(1+\left\lfloor\frac{L+d}{d+1}\right\rfloor\right).
$$
At any cut there are at most $B$ live classes and $3B$ right-face entries, counting repeated labels. If $S>2C+d$ there are at most $2B$ entries. Both counts are $O(1+W/\sqrt K)$.

*Proof.* Choose one prime of a right port for each live class. The chosen primes of two different classes must be farther apart than $\sqrt K$. To see why, consider two right-port primes at distance at most $\sqrt K$, possibly two copies of the same prime. All right strips in this column use the same interval of abscissae before clipping to $R$. If the first ordinate lies in an active row's proper vertical interval, expanding the interval by $C$ includes the second ordinate as well.

Otherwise, by Lemma 2 the first ordinate lies strictly below or above the proper tower. Suppose it is below. Both ordinates are at least the bottom of the tower minus $C$, since both primes were listed. Their difference is at most $C$, so both lie at most $C$ above the bottom. The lowest active row therefore sees both. The case above the tower is symmetric.

In this common row the two primes belong to the same right port. Any other row listing either prime is adjacent to the common row because $2C<S$. A top/bottom match transfers that prime to the common row. Thus the two primes are already joined *within this column*.

It is essential here that the connection lies in the part of the graph already processed. Lemma 6 alone provides a connection somewhere in the grid. Such a connection might use a column we have yet to read.

Divide the $2C+1$ possible abscissae in the strip into blocks of $d+1$ consecutive integers, allowing a short last block. In each block take $D=d$ in the proof of Theorem 15. The ordinates span at most $L+d$. Divide these into blocks of $d+1$ as well. We obtain at most $B$ boxes. Each has squared diameter at most $2d^2\le K$, so it accommodates at most one chosen prime.

Now choose one prime from *each* right port. All representatives in one box from a single row must belong to the same port. The expanded intervals of rows three apart have a gap of $2S-2C>d$. At most three rows contribute to one box. If $S>2C+d$, even rows two apart have a gap greater than $d$, leaving at most two.

Finally $2C<3(d+1)$ bounds the first factor in $B$ by three. The second is $1+\lceil L/(d+1)\rceil\le1+\lceil2W/\sqrt K\rceil$, since $d+1>\sqrt{K/2}$. $\square$

<!-- insert E.4 -->

Section E.4 sharpens the count of classes at the jump limits used in the large scans. At fixed width, tile side and jump limit, increasing the radius gives us more columns without increasing the bound on the connectivity information passed from one column to the next. The grid table grows, coordinates need more bits and reconstructing a path has its own cost.

There remains a separate question. How much of the partition itself must we transmit if we want only the crossing answer? Section E.5 gives the minimum for a prescribed set of contacts when any further undirected connections are allowed. The geometry of a particular annulus may admit far fewer possibilities.

<!-- insert E.5 -->

## 4.9. The analytical proof and its formalisation in Lean

Theorem 14 identifies the final bit of the scan with the existence of a crossing in the full annulus. The corresponding statement in Lean is `Annulus.exact_verdict` in `formal/TileOp/Theorem.lean` (§F.1). The guide `formal/Read.lean` groups the statements by question. It begins with the annulus, the crossing predicate and the data required of a family of reports. The construction `ideal` supplies such a family directly from the prime sets. The equivalence holds for *any* valid family. The theorem `barrier` gives the strict bound (4.11) from a complete negative.

In Lemma 13 we stopped a walk at its first visit to the outer collar and looked backwards. In `Barrier.lean` we assume there is no crossing and proceed forwards by induction. After each jump the endpoint stays strictly below the outer collar. Either it lies inside the smaller circle or we have an annular path to it from the inner collar. Each fresh entry starts such a path again.

When applying the result to a particular calculation, we distinguish three kinds of evidence.

| Evidence supplied | What follows |
|:------------------|:-------------|
| Valid reports for a prefix of whole columns. Scanning them in order gives a positive verdict. | A crossing already exists on the processed side of the cut in Corollary 11. |
| Valid reports for every column. The complete ordered scan gives a negative verdict. | Every point reachable from zero has radius strictly less than $R_{\mathrm{out}}-\sqrt K$. |
| A path of primes in the annulus between the two collars, with all jumps checked. | A crossing exists, even if every report has been discarded. |

The first two lines use the hypotheses of §4.2. A mathematical report specifies the local partitions and their ordering. For the 256-byte representation, `word_complete` proves the crossing equivalence for the decoded packets constructed in the model, with the machine-word collar tests. It requires supported coordinates, $K\le40$, $K\le R_{\mathrm{in}}^2$, success of the preceding tile operations and room in every report for all retained groups and ports. The limits are 128 groups and 192 port positions in total across the four faces.

For a recorded answer, `reported_of_packets` gives one way to establish that the bit agrees with the mathematical scan. Besides $K\le R_{\mathrm{in}}^2$ it requires three facts about the execution. At *each tile address* in the processed columns the received packet must equal the packet constructed for that tile in the model. Its status must indicate success. The recorded bit must agree with the ordered scan of the decoded packets.

For the path certificate in the third row, the coordinates suffice. For the large negative results the distinction is particularly important. Lean proves what follows from a negative scan. Establishing that a particular GPU run performed that scan is a separate problem (§5).

For the two small annuli of Figure 72 we can check both verdicts in Lean (§F.2).

<!-- insert F.1 -->

<!-- insert F.2 -->

## 4.10. Connectivity in general implicit graphs

How much of the argument can we use if we take away the Gaussian primes? In Lemma 6 we had to follow a path from one halo to the next. Each time we changed jobs we had to recognise the same vertex in two different calculations.

Suppose one job sees the edge $av$ and another sees $vb$. We want to get from $a$ to $b$. If the two jobs have no way of telling us that they share $v$, we can see both edges and still lose the path. At a corner of our grid a third job can supply the missing connection (Lemma 4).

Must we give every shared vertex a name known to all the jobs which see it? It suffices for *neighbours* to agree, and they can agree on whole sets of vertices at once.

**Lemma 17 (joining independent pieces).** Let $G$ be a finite undirected graph and $A,B$ two sets of its vertices. Cover $G$ by finitely many subgraphs $G_i$, covering every vertex and every edge. For each pair of pieces choose a common subgraph $F_{ij}=F_{ji}$ of their intersection, possibly empty. Call it their interface. We require the following of each vertex $v$.

Among the pieces containing $v$, join $i$ to $j$ when $v$ belongs to $F_{ij}$. *The resulting graph must be connected.*

The components of $F_{ij}$ are its ports. Both jobs list them in the same order. Each job groups all its ports by connectivity in its own piece and marks each group according as its component meets $A$, $B$, both or neither. It reports success separately if a component with no port meets both sets.

Take the reports at their proper addresses. Unite the groups at matching positions on each interface, keeping all marks. **There is a path from $A$ to $B$ in $G$ if and only if some job reports success or a resulting group carries both marks.**

*Proof.* Assign each edge of a path to a piece containing it. At a change of piece at $v$, the condition gives a chain of interfaces all carrying $v$. In each intervening piece the incoming and outgoing ports belong to the same group, since both contain $v$. The portions of the path within pieces connect successive transfers and supply the two marks at the ends. A path lying in one piece, even one of length zero, gives either both marks on a group or a separate success.

Conversely, matching ports have a vertex in common. Choose one at each transfer. Within each group we can walk between the chosen vertices and, at either end, to a vertex supplying the mark. A separate success already gives the required path. $\square$

For our annulus the pieces are the halo graphs. We use their common strips on shared faces and leave the other interfaces empty. Lemma 5 gives coverage and Lemma 4 supplies the chain at a corner. Ports on exposed faces may be left unmatched. Under (4.1), Lemma 8 excludes a crossing in a component touching no strip.

For any such cover we could use all the common vertices and no edges in each interface. Each port would then be a single vertex. If we give each shared vertex the same name wherever it occurs, we recover the version proved by `Cover.correct` in `formal/contacts/Contacts.lean`. The proof above for ordered groups of vertices is on paper.

Lemma 17 tells us when we can join the reports. How small we can make them and how few we need to keep at once depend on the choice of pieces, their interfaces and the order in which we process them (§7.6).
