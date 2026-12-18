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
  - '\setcounter{figure}{24}'
---

# 4. Analytical correctness

Section 3 described how local reports and their moving frontier compute an annular crossing answer. We now prove that these reductions preserve connectivity and that a complete negative answer bounds the component reachable from the origin.

## 4.1. Definitions and assumptions

**Graph and boundary sets.** Fix positive integers $K,S,R_{\mathrm{inner}},R_{\mathrm{outer}}$, with $R_{\mathrm{inner}}<R_{\mathrm{outer}}$, and put
$$
C=\lfloor\sqrt K\rfloor,\qquad W=R_{\mathrm{outer}}-R_{\mathrm{inner}}.
$$
Define the lattice annulus and its canonical octant by
$$
\begin{aligned}
A&=\{(x,y)\in\mathbb Z^2:R_{\mathrm{inner}}^2\le x^2+y^2\le R_{\mathrm{outer}}^2\},\\
R&=\{(x,y)\in A:0\le x\le y\}.
\end{aligned}
$$
The graphs $G_{\mathrm{full}}|_A$ and $G_{\mathrm{full}}|_R$ have the Gaussian primes of the indicated region as vertices; distinct vertices are adjacent exactly when their squared distance is at most $K$. Until §4.6, $G_{\mathrm{full}}$ means $G_{\mathrm{full}}|_R$. Define
$$
\begin{aligned}
I_A&=\{p\in V(G_{\mathrm{full}}|_A):\|p\|\le R_{\mathrm{inner}}+\sqrt K\},\\
O_A&=\{p\in V(G_{\mathrm{full}}|_A):\|p\|\ge R_{\mathrm{outer}}-\sqrt K\},\\
I=\mathrm{geo}_I=I_R&=I_A\cap R,\qquad
O=\mathrm{geo}_O=O_R=O_A\cap R.
\end{aligned}
$$
These are radial collar sets. In Section 3, $R_{\mathrm{in}},R_{\mathrm{out}}$ denote these same radii, $G_A$ is $G_{\mathrm{full}}|_A$, and its $I,O$ are $I_A,O_A$. Section 3 uses $A$ for the annular *prime set*; here $A$ includes all lattice points.

**Connectivity and labels.** Write $u\sim v$ for finite-path connectivity, specifying the graph when it is not $G_{\mathrm{full}}$. For sets, $I\sim O$ means that some $u\in I$ connects to some $v\in O$; $I\not\sim O$ means that none does. Let $\mathrm{ufs}_{\mathrm{global}}(u)$ label the component of $u$, and extend it to sets by collecting their labels. Then
$$
\begin{aligned}
u\sim v&\iff \mathrm{ufs}_{\mathrm{global}}(u)=\mathrm{ufs}_{\mathrm{global}}(v),\\
I\sim O&\iff
\mathrm{ufs}_{\mathrm{global}}(I)\cap
\mathrm{ufs}_{\mathrm{global}}(O)\ne\varnothing.
\end{aligned}
$$
For $G_{\mathrm{local}}\subseteq G_{\mathrm{full}}$, define $\mathrm{ufs}_{\mathrm{local}}(u;G_{\mathrm{local}})$ in the same way. A single local connectivity group is an entire component of that subgraph. Its vertices share one global label, since every local path is also a global path. The global labels specify the reference answer; the algorithm need not construct them.

**Tiles and geometry.** Use the zero-offset closed squares
$$
T_{i,j}=[iS,(i+1)S]\times[jS,(j+1)S],\qquad i,j\ge0,
$$
selecting a tile exactly when its proper square contains a lattice point of $R$. For origin $(t_x,t_y)$, set
$$
\begin{aligned}
\mathrm{halo}(T)&=[t_x-C,t_x+S+C]\times[t_y-C,t_y+S+C],\\
G_{\mathrm{tile}}(T)&=G_{\mathrm{full}}[V(G_{\mathrm{full}})\cap\mathrm{halo}(T)].
\end{aligned}
$$
These are Section 3's $H_T,G_T$; write $G_{\mathrm{tile}}$ when the tile is fixed. Require
$$
2C<S,\qquad W>S\sqrt2+2\sqrt K. \tag{4.1}
$$
The first condition limits halo overlap to neighbouring tiles. The second separates the collars and excludes a crossing inside a component without ports.

**Execution assumptions.** The finite construction uses exact, representable arithmetic, primality routines within their stated domains, completed local operations, lossless capacity-valid reports, correct tile identities and complete-column ingestion in increasing column and row order. Appendix A gives the bounded implementation; Appendix B gives execution conditions and checks; Appendix E supplies the arithmetic details used below. The large $K=36$ and $K=40$ CUDA scans and the $K=32$ reproduction use $S=256$, the sieve safeguard $R_{\mathrm{inner}}>100$ and the implementation guard $R_{\mathrm{inner}}>\sqrt{2K}$. The latter is not needed by the direct folding proof. Section 5 addresses evidence that a particular execution satisfies this contract.

## 4.2. Local groups and shared ports

The faces $\mathrm{face}_I,\mathrm{face}_O,\mathrm{face}_L,\mathrm{face}_R$ are bottom, top, left and right. Their $I,O$ labels do not denote radial collars. Let $\mathrm{face\_f\_primes}$ contain the primes of $G_{\mathrm{tile}}$ within perpendicular distance $C$ of face $f$'s boundary line, including halo corners. Define
$$
G_{\mathrm{facestrip}\_f}=G_{\mathrm{full}}[\mathrm{face\_f\_primes}],
\qquad
\operatorname{Ports}(\mathrm{face\_f\_primes})
=[\mathrm{port}_1,\ldots,\mathrm{port}_{N_f}],
$$
where the ports are the nonempty components of this strip graph in canonical order.

In tile-relative coordinates $\mathrm{col}=x-t_x$, $\mathrm{row}=y-t_y$, use $(h,p_\perp)=(\mathrm{col},\mathrm{row})$ on bottom/top and $(h,p_\perp)=(\mathrm{row},\mathrm{col})$ on left/right. The representative of a port is its lexicographically least member; sort ports by these representatives. Record
$$
\mathrm{face\_f\_groups}[k]
=\mathrm{ufs}_{\mathrm{local}}(w;G_{\mathrm{tile}})
\quad(w\in\mathrm{port}_k).
$$
The tile subscript in $\mathrm{face\_f\_groups}_T[k]$ identifies its owner. Section 3's packed list $L_{T,f}[k]$ is this list after injective renaming of retained labels.

**Lemma 4.1 (local fidelity and matching ports).** The local procedures compute the halo and strip component partitions. Every port is contained in one halo component, so its recorded label is well-defined. Full-face neighbours produce identical ordered ports.

*Proof.* Exact prime generation gives the vertices. Bitmap rank bijectively indexes them, and the jump-offset table $\mathcal J_K$ contains exactly one orientation of every permitted nonzero offset. Thus the halo loop visits every edge once. Union–find starts with singletons and merges precisely edge endpoints: each merge preserves true connectivity, and every edge is eventually joined. The strip all-pairs loop gives its component partition by the same argument. Appendix E.1 records the arithmetic dependencies.

Since $G_{\mathrm{facestrip}\_f}\subseteq G_{\mathrm{tile}}$, a strip component is contained in one halo component; it need not exhaust that component. Full-face neighbours' halos intersect in exactly their shared strip, clipped by the same $R$. Their strip graphs are therefore identical. Their $h$ coordinates agree and their $p_\perp$ coordinates differ only by the constant $S$, preserving representatives and their order. Subtracting $S$ on top/right gives Section 3's signed coordinate $d_f$, with the same ordering. Distinct ports have distinct representatives. Neither prime indices nor halo labels determine port identity. Finally, injective relabelling preserves group equalities, and a capacity-valid record loses no entries. $\square$

The port graph $G_{\mathrm{ports}\_T}$ has one vertex $(f,k)$ per port of $T$, with an edge between distinct vertices exactly when their $\mathrm{face\_f\_groups}$ values agree. Its components are the ports of individual halo groups. The grid graph $G_{\mathrm{ports\_grid}}$ is their tile-tagged disjoint union, with bridges
$$
(T_{i,j},R,k)\;-\;(T_{i+1,j},L,k),\qquad
(T_{i,j},O,k)\;-\;(T_{i,j+1},I,k)
$$
on every active shared face. Lemma 4.1 makes bridge endpoints copies of the same prime set. Within-tile edges encode local paths; bridges identify contacts.

## 4.3. From the grid to global connectivity

We first prove that the selected grid covers every prime path and permits each change of tile to pass through a shared face. Activity requires an integer point; positive continuous area alone would not suffice.

**Lemma 4.2 (integer sections and towers).** Here it suffices to have integer radii $0\le R_{\mathrm{inner}}<R_{\mathrm{outer}}$ and an integer $S\ge1$. Let $\mathrm{Tower}_i=\{j\ge0:T_{i,j}\text{ is active}\}$. Active columns are exactly $0\le i\le\lfloor X/S\rfloor$, where $X=\lfloor R_{\mathrm{outer}}/\sqrt2\rfloor$. Each tower is an integer interval; adjacent towers share a row and their endpoints each differ by at most one.

*Proof.* At integer $0\le a\le X$, the available heights are exactly
$$
\begin{aligned}
J(a)&=[L(a),U(a)]\cap\mathbb Z,\\
L(a)&=\max\{a,\lceil\sqrt{\max(0,R_{\mathrm{inner}}^2-a^2)}\rceil\},\\
U(a)&=\lfloor\sqrt{R_{\mathrm{outer}}^2-a^2}\rfloor.
\end{aligned} \tag{4.2}
$$
There is no section for $a>X$. Every displayed section is nonempty: for $a\le R_{\mathrm{inner}}/\sqrt2$, the unrounded separation is
$$
\frac{R_{\mathrm{outer}}^2-R_{\mathrm{inner}}^2}
{\sqrt{R_{\mathrm{outer}}^2-a^2}+\sqrt{R_{\mathrm{inner}}^2-a^2}}
\ge W\ge1.
$$
For $a\ge R_{\mathrm{inner}}/\sqrt2$, the integer point $(a,a)$ meets both radial bounds.

The real functions
$$
y_{\mathrm{lower}}(x)=\max\{x,\sqrt{\max(0,R_{\mathrm{inner}}^2-x^2)}\},
\qquad y_{\mathrm{upper}}(x)=\sqrt{R_{\mathrm{outer}}^2-x^2}
$$
are 1-Lipschitz on the relevant octant interval: the lower function follows the inner arc only to its diagonal intersection, then follows $y=x$; the outer arc also has slope magnitude at most one. Rounding at consecutive integer arguments gives
$$
|L(a+1)-L(a)|\le1,\qquad |U(a+1)-U(a)|\le1. \tag{4.3}
$$
Consequently consecutive sections cannot skip an integer height. They need not intersect at width one. With radii 6 and 7, for instance, $J(3)=\{6\}$ and $J(4)=\{5\}$. Their union over
$$
D_i=[iS,\min\{(i+1)S,X\}]\cap\mathbb Z
$$
is $[m_i,M_i]\cap\mathbb Z$, where $m_i=\min_{a\in D_i}L(a)$ and $M_i=\max_{a\in D_i}U(a)$. Closed row bands meet it exactly for
$$
j_{\mathrm{low}}(i)=\max\{0,\lceil m_i/S\rceil-1\},
\qquad j_{\mathrm{high}}(i)=\lfloor M_i/S\rfloor. \tag{4.4}
$$
The minus one retains boundary-only intersections. Nonempty $D_i$ give the stated column range.

Adjacent domains share the integer seam $a=(i+1)S$; a point of its nonempty section supplies a common active row. Every integer of either domain lies within $S$ of an integer of the other. Equation (4.3) therefore gives $|m_{i+1}-m_i|\le S$ and $|M_{i+1}-M_i|\le S$; the floors and ceilings in (4.4) change by at most one. This includes a shortened last column, even one consisting only of its left boundary. $\square$

**Corollary 4.3 (exact enumeration).** The necessary row bracket and endpoint trimming in §3.3 enumerate precisely the active tiles.

*Proof.* A witnessing point in $T_{i,j}\cap R$ satisfies
$$
((i+1)S)^2+((j+1)S)^2\ge R_{\mathrm{inner}}^2,\qquad
(iS)^2+(jS)^2\le R_{\mathrm{outer}}^2,\qquad j\ge i-1.
$$
These are the necessary corner and octant bounds defining the candidate row bracket; none excludes an active tile. Testing whether $J(a)$ meets $[jS,(j+1)S]$ for some integer $a$ in the tile is exact. Trimming inactive endpoints finds the true first and last active rows, and Lemma 4.2 supplies every row between them. The enclosing column range $0\le i\le\lfloor R_{\mathrm{outer}}/S\rfloor$ contains all active columns. $\square$

**Lemma 4.4 (corner transfer).** Two active diagonal tiles have an active common face neighbour whose halo contains their entire halo overlap.

*Proof.* Suppose $T_{i,j}$ and $T_{i+1,j+1}$ are active but both common face neighbours are inactive. Tower contiguity then puts every row in column $i$ at or below $j$, and every row in column $i+1$ at or above $j+1$, contradicting their common row. For a downward diagonal the inequalities reverse. The halo overlap is the coordinate-$C$ square around the shared corner. Either common face neighbour's halo contains it, and its two relevant strips contain every point of that overlap. Common clipping to $R$ preserves these facts. $\square$

![Integer occupancy and corner transfer. Left: closed row bands include boundary-only intersections; the $S=4$, radii 5 and 16 fixture shows lattice geometry, not prime data. Right: an active intermediate tile contains the diagonal overlap in both relevant strips. The schematic shared prime $w$ need not be the lattice point that witnesses tile activity.](../figures/module4-grid-corner.svg){width=100%}

**Lemma 4.5 (prime and edge coverage).** Every prime lies in an active proper square, every edge lies in an active halo graph, and distinct overlapping halos belong only to face or diagonal neighbours.

*Proof.* A prime $(a,b)$ belongs to $T_{\lfloor a/S\rfloor,\lfloor b/S\rfloor}$ and witnesses its activity. Each integer coordinate difference of an allowed jump is at most $C$, since $(C+1)^2>K$. A neighbour of a prime in the proper square therefore lies in its halo. Both endpoints are in $R$, so clipping retains the edge. If indices differ by at least two in either coordinate, the halo intervals have a gap of at least $S-2C>0$. $\square$

**Lemma 4.6 (port/prime equivalence).** For primes $u,v$ and any tile-tagged ports $\mathrm{port}_u,\mathrm{port}_v$ containing them,
$$
u\sim v\text{ in }G_{\mathrm{full}}
\iff
\mathrm{port}_u\sim\mathrm{port}_v
\text{ in }G_{\mathrm{ports\_grid}}. \tag{4.5}
$$
This also preserves connectivity between arbitrary primes of port-bearing halo components.

*Proof.* A within-tile port edge supplies a halo path between any primes in its two ports. A bridge identifies a nonempty shared port. Connecting representatives along a port walk, then attaching $u,v$ inside their ports, gives a prime walk.

For the converse, first consider two active halos containing the same prime $w$. By Lemma 4.5 their tiles are equal, face neighbours or diagonal neighbours. In one tile, ports containing $w$ share its halo label. Face neighbours transfer $w$ through matching shared-strip ports. For diagonal neighbours, Lemma 4.4 provides an active intermediate tile whose two relevant ports contain $w$ and hence have the same halo label. Two bridges and a within-tile connection transfer $w$. In either transfer, any specified port of the component containing $w$ connects to the required shared-face port inside $G_{\mathrm{ports}\_T}$.

Now assign each edge of a prime path $u=p_0,\ldots,p_n=v$ to an active covering halo. Consecutive edges assigned to one tile connect their entry and exit ports within that halo. At a change of tile, the shared path vertex transfers by the preceding argument. Apply the same argument between the specified endpoint tiles and the first and last edge tiles. This attaches the requested ports even when they lie on different faces from the transfer ports. If $n=0$, the same-prime argument alone applies. Concatenation gives the port walk, without restricting path direction or repeated visits to tiles.

Finally, any prime in a port-bearing halo component connects locally to a prime of one of its ports. Attaching those local paths at both ends proves the extension. $\square$

**Host contraction.** Contract each component of each $G_{\mathrm{ports}\_T}$ to $(T,g)$, where $g$ is its halo label. Bridges become exactly the host's joins between tile-qualified groups. A port walk projects to a host walk; a host walk lifts by connecting entry and exit ports inside each contracted component. Thus contraction preserves connectivity. Repeated labels create one host node. A group without ports creates none, even if its flags are stored. An exposed-face port still creates a node; only its bridge to an absent neighbour is missing.

## 4.4. Marks and the crossing verdict

For each halo-group label $g$, define marks on the *whole component*:
$$
\begin{aligned}
\mathrm{inner\_flag}_T(g)=1
&\iff \exists w\in V(G_{\mathrm{tile}}(T))\cap\mathrm{geo}_I:
\mathrm{ufs}_{\mathrm{local}}(w;G_{\mathrm{tile}}(T))=g,\\
\mathrm{outer\_flag}_T(g)=1
&\iff \exists w\in V(G_{\mathrm{tile}}(T))\cap\mathrm{geo}_O:
\mathrm{ufs}_{\mathrm{local}}(w;G_{\mathrm{tile}}(T))=g.
\end{aligned}
$$
Testing all local primes and taking OR within each group computes these marks. Define
$$
\begin{aligned}
I_{\mathrm{ports}}&=\{(T,f,k):\mathrm{inner\_flag}_T(\mathrm{face\_f\_groups}_T[k])=1\},\\
O_{\mathrm{ports}}&=\{(T,f,k):\mathrm{outer\_flag}_T(\mathrm{face\_f\_groups}_T[k])=1\}.
\end{aligned}
$$
The witnessing prime need not be in the port. Face exposure and face names do not determine membership. All ports contracted into one host node have identical flags; OR under subsequent joins preserves their existential meaning.

**Lemma 4.7 (integer radial tests).** If $p\in V(G_{\mathrm{full}})$, $n=\|p\|^2$ and $R_{\mathrm{inner}}\ge\sqrt K$, then
$$
\begin{aligned}
p\in\mathrm{geo}_I
&\iff(n-R_{\mathrm{inner}}^2-K)^2\le4R_{\mathrm{inner}}^2K,\\
p\in\mathrm{geo}_O
&\iff(R_{\mathrm{outer}}^2-n+K)^2\le4R_{\mathrm{outer}}^2K.
\end{aligned} \tag{4.6}
$$
The same tests characterize $I_A,O_A$ in the full annulus. Their derivation and conservative prefilter are in Appendix E.1. The extra radius condition belongs to these optimized tests; the radial definitions do not require it.

**Lemma 4.8 (first exit and portless components).** A halo component with no port is a whole component of $G_{\mathrm{full}}$, lies in the proper square and cannot meet both collars.

*Proof.* If a path from a halo component $Q$ leaves $G_{\mathrm{tile}}(T)$, take its first exiting edge $p\to q$. Its preceding subpath stays in $Q$. Both vertices belong to $G_{\mathrm{full}}$, so $q$ leaves the halo, not the clipped graph's domain. For example, $q_x>t_x+S+C$ implies
$$
t_x+S<q_x-C\le p_x\le t_x+S+C,
$$
making $p$ a right-face prime in $Q$. The other exits give the other faces. Thus a portless $Q$ cannot leave the halo or reach a different local component: it is a whole global component.

Every halo point outside the proper square belongs to a face strip. A portless $Q$ therefore has diameter at most $S\sqrt2$. But for $u\in\mathrm{geo}_I$, $v\in\mathrm{geo}_O$,
$$
\|v-u\|\ge\|v\|-\|u\|\ge W-2\sqrt K>S\sqrt2. \tag{4.7}
$$
Such endpoints cannot both lie in $Q$. The bound concerns the portless component, not the whole halo. $\square$

**Proposition 4.9 (exact octant verdict).** Under (4.1),
$$
\begin{aligned}
\mathrm{geo}_I\sim\mathrm{geo}_O\text{ in }G_{\mathrm{full}}
&\iff I_{\mathrm{ports}}\sim O_{\mathrm{ports}}
       \text{ in }G_{\mathrm{ports\_grid}}\\
&\iff \text{a host component has both flags}.
\end{aligned} \tag{4.8}
$$

*Proof.* Connected boundary ports carry collar witnesses in their halo components. Lemma 4.6 connects those witnesses, so their common $\mathrm{ufs}_{\mathrm{global}}$ label belongs to both collar-label sets.

Conversely, choose $u\in\mathrm{geo}_I$, $v\in\mathrm{geo}_O$ with a common global label. By Lemma 4.5 each lies in an active proper tile. Its halo component must have a port: otherwise Lemma 4.8 would make it the entire global component and rule out the crossing. These two represented components carry the required marks and connect by Lemma 4.6. Host contraction preserves their connections and flags. $\square$

Thus omitting portless groups, including stored marked groups, loses no crossing. Empty reports and valid reports without ports contribute no host vertex.

## 4.5. The frontier preserves the answer

After complete column $i$, let $G_{\mathrm{ports\_grid}}^{\le i}$ contain all processed tiles and their port edges. Let $F_i$ be the last column's right-face ports $(T_{i,j},R,k)$, keyed by row and ordinal. The retained state is their connectivity partition, two bits per class and a persistent Boolean $\mathit{span}$.

**Lemma 4.10 (frontier invariant).** After every complete valid column:

1. Two entries of $F_i$ have the same representative exactly when they connect in $G_{\mathrm{ports\_grid}}^{\le i}$.
2. Each retained class carries the OR of all flags in its entire processed component, including retired ports.
3. $\mathit{span}$ is true exactly when some processed component has both marks, including components no longer meeting $F_i$.

*Proof.* Initially the graph and frontier are empty and $\mathit{span}$ is false. Assume the invariant after column $i-1$. Every edge from that prefix to a future column passes through a right-face port of column $i-1$; face bridges cannot skip columns. Replacing each prefix component meeting $F_{i-1}$ by its retained class therefore preserves all possible attachments and their marks.

Add the new column's port-referenced host nodes, its top/bottom matches and its left matches to the old right frontier. Union–find takes exactly the resulting transitive closure, with OR of component flags. Latch any component with both bits before retiring it. Existing positives persist because adding graph edges cannot disconnect their witnesses. Finally, restrict to current right-face entries, retaining one node per distinct root with its flags. A component absent from that frontier can acquire no future edge. These operations establish all three clauses for $i$. $\square$

Retain unmarked classes too: two later marked groups can connect through an earlier unmarked component. Processing columns in order does not require prime paths to move in that direction.

![Why an unmarked frontier class must survive. Two later groups carrying opposite collar marks attach to contacts already connected through the processed prefix. Preserving that old connection produces the crossing. The nodes are schematic contracted port components, not Gaussian-prime geometry.](../figures/module4-neutral-frontier.svg){width=100%}

I have read one column of side 256. Have I answered the crossing question up to $x=256$? At $K=40$ I have paid for six units more. I should like to have them.

**Corollary 4.11 (where the frontier ends).** After the first $n>0$ complete valid columns, $\mathit{span}$ is true if and only if there is a path from $I$ to $O$ in $R$ using only primes with
$$
x\le nS+C.
$$
The collars stay where they were. A positive answer is final. Both answers are final as soon as $nS+C\ge X$, where $X=\lfloor R_{\mathrm{outer}}/\sqrt 2\rfloor$.

*Proof.* Every processed halo ends at or before this cut. By Lemma 4.10 a positive supplies a connection through processed groups. Following the local paths and matching ports as in Lemma 4.6 gives a walk on the required side of the cut.

Conversely, take a crossing on that side. Who saw each jump? If either endpoint is strictly to the left of $x=nS$, a processed proper square contains it. Its halo sees both endpoints.

The difficulty is a jump **entirely in the extra six units**. In general both abscissae lie in $[nS,nS+C]$. Let $y$ be the lower height. There is a lattice point $(nS,h)$ of $R$ with $y\le h\le y+C$. Indeed $U(nS)\ge y$ and by (4.3) $L(nS)\le y+C$. Take $h=\max\{y,L(nS)\}$. The point need not be prime. It gives us an active square in column $n-1$. Both ends of the jump are within $C$ of this point in each coordinate.

We can therefore make every change of tile in the proof of Lemma 4.6 within the prefix. At a diagonal change both possible intermediate tiles are in the same two columns as the original tiles. And the groups at the two ends of our walk must have ports by Lemma 4.8. The two marks reach a common processed component. Apply Lemma 4.10.

At $nS+C\ge X$ we have included every prime in $R$. Independent production in any batches gives the same transitions provided the reports are consumed in the prescribed order. $\square$

Try the ring from 41 to 53 in Appendix C.1. At $S=5$, $K=4$ it has eight columns. After seven we have reached $7\cdot5+2=37=X$. We know there is no crossing. I can leave the last column unread. In general, write $X=qS+t$ with $0\le t<S$. This test saves the last column exactly when $q>0$ and $t\le C$.

Our program still asks for **every** column before it will issue a negative. An empty frontier alone would not justify stopping. The index and count checks do not validate an arbitrary row permutation. An overflow can also set the bit. Appendix B gives the execution rules. In Appendix C.5 we shall find out why a computation with over twenty-three million tiles stopped after two columns.

## 4.6. From the octant to a Gaussian moat

**Lemma 4.12 (octant folding).** The map
$$
F(a,b)=\bigl(\min\{|a|,|b|\},\max\{|a|,|b|\}\bigr)
$$
preserves Gaussian primality and radius and satisfies $\|F(p)-F(q)\|\le\|p-q\|$. Hence
$$
I_A\sim O_A\text{ in }G_{\mathrm{full}}|_A
\iff
I_R\sim O_R\text{ in }G_{\mathrm{full}}|_R. \tag{4.9}
$$

*Proof.* Absolute values and coordinate exchange preserve primality and norm. Absolute values contract coordinate differences. Sorting nonnegative pairs in the same order cannot increase squared distance: for $x_1\le x_2$, $y_1\le y_2$,
$$
[(x_1-y_2)^2+(x_2-y_1)^2]
-[(x_1-y_1)^2+(x_2-y_2)^2]
=2(x_2-x_1)(y_2-y_1)\ge0.
$$
Fold every vertex of a full-annulus path. Successive distances remain at most $\sqrt K$ and collar membership is unchanged. Delete consecutive repeated images, which otherwise would give zero-length pairs rather than graph edges. The remaining octant walk connects the same collars; their disjointness prevents collapse to one vertex. Conversely, an octant path is already a full-annulus path. $\square$

**Radial collars and witnesses.** Suppose the impala is within six units of a circle and can jump six. Can it get to a lattice point on the other side, even if we let it land on a composite?

Among primes $p\in V(G_{\mathrm{full}}|_R)$, define $\mathrm{geo}_{I\_w}$ by the existence of a lattice point $q$ with $\|q\|<R_{\mathrm{inner}}$ and $\|p-q\|\le\sqrt K$, and define $\mathrm{geo}_{O\_w}$ using $\|q\|>R_{\mathrm{outer}}$. The witness need not be prime. Triangle inequality gives
$$
\mathrm{geo}_{I\_w}\subseteq\mathrm{geo}_I,\qquad
\mathrm{geo}_{O\_w}\subseteq\mathrm{geo}_O. \tag{4.10}
$$
The full-annulus witness sets use the same conditions with $p\in V(G_{\mathrm{full}}|_A)$ and are contained in $I_A,O_A$. Can we reverse the inclusions?

Our program checks two short intervals of squared radii for Gaussian-prime norms. We called these intervals the *bad zones* (BZ). Try circles of radii $1\,000$ and $2\,000$. Neither interval contains a Gaussian-prime norm. Yet even the best of the 112 jumps from $(322,953)$ leaves us outside the smaller circle. Appendix E.2 gives the arithmetic and a counterexample at the other boundary as well. We kept the check in the run protocol (§C.2). For the proof we need only the inclusions in (4.10).

**Lemma 4.13 (strict barrier bound).** If $R_{\mathrm{inner}}>0$, $W>2\sqrt K$ and $I_A\not\sim O_A$ in $G_{\mathrm{full}}|_A$, every point reachable from the origin in $G_K$ has radius strictly below $R_{\mathrm{outer}}-\sqrt K$.

*Proof.* Suppose an origin route $p_0=0,p_1,\ldots$ reaches radius at least $B=R_{\mathrm{outer}}-\sqrt K$. Stop at its first such vertex $p_t$. Since its predecessor has radius below $B$,
$$
B\le\|p_t\|\le\|p_{t-1}\|+\sqrt K<R_{\mathrm{outer}},
$$
so $p_t\in O_A$. Take the last preceding index $s$ with $\|p_s\|<R_{\mathrm{inner}}$, which exists since $p_0=0$. Then
$$
R_{\mathrm{inner}}\le\|p_{s+1}\|
\le\|p_s\|+\sqrt K<R_{\mathrm{inner}}+\sqrt K.
$$
Thus $p_{s+1}\in I_A$ and $s+1<t$, because $B>R_{\mathrm{inner}}+\sqrt K$. Between these endpoints all vertices are prime and have radius at least $R_{\mathrm{inner}}$ by the last-exit choice, and below $R_{\mathrm{outer}}$ by the first-hit choice. This is an annular crossing, a contradiction. The argument excludes reaching $B$ itself, so the bound is strict. $\square$

![Extracting a crossing from a route that may move inward. Stop at the first visit to the outer collar. Look backwards for the last point strictly inside the inner circle. The intervening prime path would lie in the annulus and connect its collars. This schematic plots radius against route index; it is not a computed prime path.](../figures/module4-barrier.svg){width=100%}

**Theorem 4.14 (correctness of the finite TileOp computation).** Under §4.1's conditions, the exact local, port, encoding and ordered frontier procedures return positive upon complete composition if and only if $I_A\sim O_A$ in $G_{\mathrm{full}}|_A$. A valid positive prefix suffices. A valid complete negative implies
$$
\boxed{C_K(0)\subset\{z\in\mathbb Z[i]:|z|<R_{\mathrm{outer}}-\sqrt K\}.} \tag{4.11}
$$
The origin component is therefore finite and a Gaussian moat exists for this jump limit.

*Proof.* Lemmas 4.1–4.6 give exact grid enumeration, port connectivity and host contraction. Whole-component marks, Lemma 4.8 and Proposition 4.9 preserve the radial crossing question; Lemma 4.7 justifies the optimized tests in their stated domain. Lemma 4.10 and Corollary 4.11 give the frontier answer and stopping rules. Lemma 4.12 identifies the octant and full-annulus answers, and Lemma 4.13 gives the strict bound. A bounded lattice region contains finitely many vertices. $\square$

A positive annular crossing alone establishes no origin reachability. Applying the negative theorem to an execution requires evidence for its arithmetic, capacities, reports and completeness; Section 5 distinguishes the available checks from an independent negative certificate.

**What if we change the jump limit?** There is a rather tempting mistake here. Away from the four primes of norm two, every Gaussian prime has coordinates of opposite parity. The squared distance between two such primes is even and is a sum of two squares. For example, above 40 the next possible value is 50. See [Gethner, Wagon and Wick, pp. 329–330](https://doi.org/10.1080/00029890.1998.12004889) and [Tsuchimura, Fig. 8](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf).

In the full plane even the exceptions are manageable. The jump from $(1,1)$ to $(5,6)$ first becomes legal at $K=41$. But we could already get there via $(2,1)$, in jumps of squared lengths 1 and 34.

This trick always works. If the squared length $d$ of a jump between primes is odd and greater than one, exactly one endpoint has norm two. By symmetry let it be $(1,1)$ and let the other be $(x,y)$ with $|x-1|\ge2$. Such a coordinate exists since $d\ge5$. If $x\ge3$, go first to $(2,1)$. Otherwise go to $(-1,1)$. In either case the first jump has squared length at most four and the second is strictly shorter than the original jump. Both intermediate points are prime. Repeat with any new odd squared length greater than one. The lengths decrease, so this terminates.

Thus, once we allow unit jumps, the full-plane components of primes can merge only at an even sum of two squares. They stay the same throughout $36\le K\le39$ and again throughout $40\le K\le49$. The **edges** need not.

**Does it matter whether we start at zero or at $1+i$?** For $K\ge2$ the four primes $(\pm1,\pm1)$ belong to one component. Even at $K=2$ we can get from $(1,1)$ to $(-1,1)$ via $(1,2),(0,3),(-1,2)$ and rotate this walk. For any nonzero lattice point $(x,y)$ the squared distance to the nearest of the four differs from its squared distance to zero by
$$
2-2(|x|+|y|)\le0.
$$
Every prime we can jump to from zero already belongs to this component. Conversely, we can jump from zero to $1+i$. Adjoining zero therefore gives exactly one additional vertex in the component. In particular, a bound on the origin component at $K=40$ applies all the way to 49.

Can we also copy the answer for an annulus from one value of $K$ to the next? Consider $19\le |z|\le24$. Increase $K$ from 2 to 3. What new jump can the impala make? None. Three cannot be written as a sum of two integer squares. Yet the answer changes. At 2 direct enumeration gives no crossing. At 3 follow
$$
(3,20)\longrightarrow(4,21)\longrightarrow(5,22).
$$
The three squared radii are $409,457,509$, all prime. Both jumps have squared length 2. The first point was already in the inner collar. The last point falls $24-\sqrt{509}\simeq1.439$ short of the outer circle. This is just beyond $\sqrt2$ and within $\sqrt3$. The collar came to meet the impala.

## 4.7. How much of the past fits on one edge?

One point still bothers me. We have thrown away the previous column, retaining only the connections along its right edge. How do we know that the edge itself does not get longer and longer as we go further out?

**Theorem 4.15 (height of a tower).** Fix the tile side $S$ and annulus width $W$. Every column contains at most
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
Cancel $M+m$. For the lowest and highest points of our column, $D=S$. By (4.4) the number of rows is at most
$$
2+\lfloor(M-m)/S\rfloor\le 3+\lfloor\sqrt2\,W/S\rfloor.
$$
The same upper bound follows just by counting the closed row intervals meeting $[m,M]$, even without assuming (4.1). Appendix E.3 gives the equality construction. $\square$

At $S=256$, give me the width of our calibration annulus, $15\,782$, and I can tell you that no tower will have more than 90 tiles. Now tell me that the inner radius is $80\,000\,000$. There are $221\,015$ towers and three of them have 90 tiles. Column $220\,563$ goes from row $221\,376$ to row $221\,465$, inclusive. For the lower $K=36$ scan the bound gives 184 and the tallest tower has 183. For our selected $K=40$ scan the corresponding numbers are $1\,451$ and $1\,450$.

**What crosses the cut?** With our report format and no overflow, at most $192H$ right entries can remain. Even if every report uses all 128 labels, there are at most $128H$ live classes. This is a fact about an implementation. Can we give a bound without choosing a report format?

Choose one prime of a right port for each live class. Two chosen primes must be further apart than $\sqrt K$. Otherwise, as shown in Appendix E.4, they would already have been joined *in this column*. The distinction matters. Lemma 4.6 alone would let us make a detour through a column we have yet to process.

Put $d=\lfloor\sqrt{K/2}\rfloor$ and $L=\lfloor\sqrt2\,W\rfloor$. Divide the $2C+1$ possible abscissae along this cut into blocks of $d+1$ consecutive integers, allowing a short last block. In each block take $D=d$ in the proof above. Its ordinates span at most $L+d$. Divide those into blocks of $d+1$ as well. Each box has squared diameter at most $2d^2\le K$, so accommodates at most one chosen prime. Thus
$$
\#\{\text{live classes}\}\le
\left\lceil\frac{2C+1}{d+1}\right\rceil
\left(1+\left\lfloor\frac{L+d}{d+1}\right\rfloor\right)
=O(1+W/\sqrt K).
$$
Call the product on the right $B$. The first factor is at most three since $2C<3(d+1)$. The second is $1+\lceil L/(d+1)\rceil\le 1+\lceil2W/\sqrt K\rceil$.

**What about the lists themselves?** This time choose one prime from *each* right port. In one box all the primes from the same row already belong to a single port. How many rows can send a prime to that box? The expanded intervals of rows three apart have a gap of $2S-2C>d$. Thus we have at most $3B$ entries in all. If $S>2C+d$, as in our large runs, even rows two apart cannot both contribute. We have at most $2B$ entries. Again, the argument precedes the choice of byte capacities.

No estimate for the density of primes has entered either count. We make no claim of sharpness for these two bounds.

Think back to Tsuchimura's moving band. The farther out he goes, the longer it gets. We ask the impala to cross the ring and have the computer work its way *round* it. Make the radius ten times as large. What happens to our bound?

Nothing. The width has stayed the same. We do, of course, have more columns to compute and index. The grid table grows, coordinates need more bits and reconstructing a path has its own cost. What we have bounded is the connectivity information we need to carry from one column to the next.
