# Appendix E. Local arithmetic, radial collars and frontier bounds

## E.1. Exact local operations, coverage and radial tests

**The lower limit for the sieve.** Lemma 1 starts with the Gaussian primes of the clipped halo. To obtain them by sieving, we must be sure that every prime survives to the final test.

At $R_{\mathrm{in}}\ge100$ every off-axis norm in the annulus is at least $10\,000$, greater than any prime in the sieve. Thus any divisor found by the sieve is proper. On the axis we test the coordinate itself. Omitting the $3\bmod 4$ exclusions there preserves the eligible axis primes. With the correct residue tables, exact clipping and a correct final primality test on its numerical domain, we obtain precisely the vertices specified in §4.2.

The lower limit is sharp. For any outer radius of at least 100, reducing the inner radius to 99 admits $(57,82)$. Its norm $57^2+82^2=9\,973$ is prime. The sieve crosses out the site as a multiple of its own norm, so the final test never sees it. At $K=36$ and radii 48 and 450 the same error would remove every possible start of a crossing (§C.2).

**Local connectivity.** The rank of an occupied site is the number of set bits preceding it in the bitmap. These ranks give consecutive indices starting at zero. We keep just the offsets of squared length at most $K$ to a lower row or to the left on the same row. This selects one of the two orientations of each permitted jump. Hence we encounter each halo edge once and have a pair of indices to join. For a strip we retain just those edges with both endpoints in the strip. Lemma 1 uses the partition after all these unions have taken effect. In particular, concurrent updates of the same entries must preserve every required union.

**Keeping all the primes and losing the crossing.** In §4.4 we lost a jump by omitting a tile without a mark. Could this change the answer even if we recognised every copy of a prime anywhere in the grid?

Take $K=4$, $S=5$, zero offset and radii 6 and 23. Enumerate the Gaussian primes directly in the closed octant. We find 46, with five in the inner collar and six in the outer. There are 16 jobs. The one at $(5,10)$ has halo $[3,12]\times[8,17]$. Even its nearest corner has squared distance $73>8^2$ and its farthest has squared distance $433<21^2$. All 21 of its primes are therefore unmarked.

![The closed octant between radii 6 and 23. Dots give primes and the lines give all 57 permitted jumps. One jump is visible only to the shaded survey. Try to find a path from a ring to a square without it.](../figures/coverage.svg){width=100%}

Omit that job. Let any two primes be joined if they are within two units of one another and some remaining halo contains both. Give ourselves free passage between *all* copies of the same prime. We still have 46 primes. Of the 57 jumps we recover 56. The missing one, $(7,12)$ to $(8,13)$, belongs to every crossing.

To check this by hand, start at each ring in Figure 77 and follow every available line except the broken one. No square can be reached. Restore that one jump and we can go from $(5,6)$ to $(10,19)$ in nine jumps. The condition on the *proper square* in §3.3 kept this job before we knew how many primes its halo would contain.

**Rounding in the two tests.** A jump changes each coordinate by an integer. Its absolute change in either coordinate is therefore at most $C=\lfloor\sqrt K\rfloor$. In the collar test we also use an integer bound, this time to exclude candidates before squaring.

In Lemma 7 put $n=\|p\|^2$ and let $r\ge\sqrt K$ be the radius being tested. At the inner boundary membership in the annulus gives $\|p\|\ge r$. At the outer boundary it gives $\|p\|\le r$. Thus in each case only one side of
$$
(r-\sqrt K)^2\le n\le(r+\sqrt K)^2
$$
requires a test. The sign of $n-r^2-K$ can be reversed before squaring, as in the outer test in (4.6). A successful comparison satisfies
$$
|n-r^2-K|\le2r\sqrt K\le 2r\lceil\sqrt K\rceil+1.
$$
If the absolute value exceeds the last bound we can reject the candidate. Rounding up in this preliminary comparison preserves every possible success. The remaining candidates still have to satisfy (4.6).

At $r=80\,000\,000$ and $K=36$, the right side $4r^2K$ in (4.6) is $9.216\cdot10^{17}$. For the model of the word operations we also need bounds on the norm, both signed subtractions, the preliminary comparison and the products. §F.1 gives the numerical hypotheses.

The radial definitions remain valid outside the range of the squared test. At $K=36$, $R_{\mathrm{in}}=1$, the prime $(0,3)$ lies in the inner radial collar, but $(9-1-36)^2>4\cdot1\cdot36$. Here $r-\sqrt K$ is negative. Squaring it introduces a lower bound on the norm that the radial definition never required.

## E.2. Radial collars and the limits of the boundary check

A walk entering the annulus from inside the smaller circle must land in the inner collar. Its previous position supplies a lattice point strictly inside that circle, within one jump of the landing. We call any such point a witness, allowing even a composite site. At $K=36$ the prime $(322,953)$ lies less than six units outside the circle of radius $1\,000$. Yet none of the 112 nonzero lattice steps of length at most six reaches its interior.

**The boundary check (BZ).** Suppose $R_{\mathrm{in}}\ge1$ and $R_{\mathrm{out}}>\sqrt K$. Put $a=R_{\mathrm{in}}^2$ and $b=R_{\mathrm{out}}^2$. A lattice point strictly inside the inner circle has squared radius at most $a-1$. One strictly outside the outer circle has squared radius at least $b+1$. By the triangle inequality an inner-collar prime with a witness has radius at most $\sqrt{a-1}+\sqrt K$. An outer-collar prime with a witness has radius at least $\sqrt{b+1}-\sqrt K$.

The program therefore checks for Gaussian-prime norms in the two parts of the collars excluded by these inequalities. In squared radii the intervals are
$$
\begin{aligned}
\mathrm{BZ}_I&=\bigl((\sqrt{R_{\mathrm{in}}^2-1}+\sqrt K)^2,
                         (R_{\mathrm{in}}+\sqrt K)^2\bigr],\\
\mathrm{BZ}_O&=\bigl[(R_{\mathrm{out}}-\sqrt K)^2,
                         (\sqrt{R_{\mathrm{out}}^2+1}-\sqrt K)^2\bigr).
\end{aligned}
$$
Put $q(x)=\lfloor\sqrt{4Kx}\rfloor$. The corresponding inclusive integer intervals are
$$
\begin{aligned}
&[a+K+q(a-1),\ a+K+q(a)],\\
&[b+K-q(b),\ b+K-q(b+1)].
\end{aligned}
$$
An interval with the endpoints reversed is empty. The first integer strictly above the open inner endpoint is its floor plus one. The last integer strictly below the open outer endpoint is its ceiling minus one. This is also why the formulas work when a square root is integral.

In our [May description of the construction](https://github.com/buildoak/gaussian-moat-cuda/blob/6c174b777d8b642745c9a7737d893031ad2b3f0c/methodology/tile-operator-definition-v-claude.md#L327-L348) we took the absence of Gaussian-prime norms from these intervals to imply that every collar prime has a witness. That implication was wrong. The triangle inequality gives a necessary condition. A displacement in the radial direction need not have integer coordinates.

**Two strict inclusions.** For the inner boundary, take
$$
K=36,\qquad R_{\mathrm{in}}=1000,\qquad
R_{\mathrm{out}}=2000,\qquad p=(322,953).
$$
Its squared radius $1\,011\,893$ is prime and below $1006^2$, so $p\in I_R$. Among all 113 integer displacements of squared length at most 36, including zero, the minimum destination norm is
$$
319^2+948^2=1\,000\,465>1000^2,
$$
attained at displacement $(-3,-5)$. Hence $p\notin I_{\mathrm w}$. The two BZ intervals contain only the candidate norms $1\,012\,035$, $1\,012\,036$ and $3\,976\,036$. Each is greater than two and congruent to 0 or 3 modulo 4, whereas any Gaussian-prime norm greater than two is 1 modulo 4.

In the same annulus take $(729,1856)$. Its squared radius $3\,976\,177$ is prime and exceeds $1994^2=3\,976\,036$, placing this prime in $O_R$. The largest destination norm among the same 113 displacements is
$$
732^2+1861^2=3\,999\,145<2000^2,
$$
attained at $(3,5)$. Thus $p=(729,1856)$ belongs to $O_R$ but not to $O_{\mathrm w}$.

Both inclusions in (4.10) are strict in this annulus, although neither interval contains a Gaussian-prime norm. In a particular large annulus equality would require a separate check. For Lemma 13 the inclusions suffice. An actual entry or exit supplies its own witness.

## E.3. Attaining the bound on column height

Theorem 15 bounds the number of jobs in a column by $3+\lfloor\sqrt2\,W/S\rfloor$, independently of the radius. All three extra rows can be needed. With tile side $S=5$ and annulus width $W=12$, column 28 in Figure 61 contains six jobs.

![Column 28 of the annulus from 205 to 217 with $S=5$. The large dots in the enlargement mark the lattice points of the annulus in this column. The rings pick out $P=(145,145)$ and $Q=(140,165)$, the only witnesses for the bottom and top squares. Counts include both edges of a square, so a dot may count twice. Primality plays no part in selecting these jobs.](../figures/height.svg){width=100%}

From $P$ to $Q$ we move one tile side to the left and 20 units upwards. The horizontal extent of the column thus allows the ordinates to span four tile sides, although $\lfloor12\sqrt2/5\rfloor=3$. By Lemma 2 all four intervening rows meet the annulus. Since the squares are closed, the row immediately below $P$ and the one immediately above $Q$ count as well.

**An integer cutoff.** In the construction of Theorem 15, $q=\lfloor\sqrt2\,W/S\rfloor$ and $m^2+1=2n^2$. We need the upper point $Q$ to lie inside the circle of radius $mS+W$. Put $a=qS$ and $c=S^2(q^2+2q+3)$. The difference between the squared outer radius and the norm of $Q$ is $2S(mW-na)+W^2-c$. It suffices, in particular, to have $mW-na\ge c$.

Since $a<\sqrt2\,W$, we have $a^2+1\le2W^2$. Once $n>2ac+c^2+W^2$, the terms $2nac+c^2+W^2$ sum to less than $n^2$. Hence
$$
(na+c)^2+W^2\le n^2(a^2+1)\le 2n^2W^2=(mW)^2+W^2.
$$
Subtracting $W^2$ and taking square roots gives the required inequality. This cutoff is sufficient and quite generous. In Figure 61 the third pair in the recurrence, $(m,n)=(41,29)$, already works.

## E.4. Counting live classes at the campaign jump limits

In Proposition 16 we choose one prime from each live class in the right strip of the last processed column. Two such primes must be more than one jump apart. At $K=36$ and $40$ a parity argument allows us to use larger boxes in the count.

The strip has thirteen possible abscissae. Split them into groups of five, five and three. In each group take six consecutive heights at a time. A box of five by six lattice sites has opposite corners $\sqrt{41}$ units apart, just beyond either jump limit.

Only offsets with absolute coordinates $(4,5)$ in such a box have squared length greater than 34. These offsets change the parity of the coordinate sum. But the least possible abscissa in the right strip is $S-C>1$, excluding a prime of norm two. Every prime in the strip therefore has odd coordinate sum. Each box contains at most one of the chosen primes. For a group of abscissae of span $D$, Theorem 15 bounds the span of the ordinates by $L+D$, where $L=\lfloor\sqrt2\,W\rfloor$. Taking $D=4$ gives at most
$$
3\left(1+\left\lfloor(L+4)/6\right\rfloor\right)
$$
classes. At widths $32\,768$ and $262\,144$ this gives $23\,175$ and $185\,367$.

For $K=40$ we can use seven heights on the last three abscissae, since $2^2+6^2=40$. At the second width this reduces the bound to
$$
2\left(1+\left\lfloor(L+4)/6\right\rfloor\right)
   +1+\left\lfloor(L+2)/7\right\rfloor=176\,540.
$$
These are upper bounds on the number of classes alive at any cut. The number left after the last column can be zero.

## E.5. The minimum message for a prescribed set of contacts

The frontier retains connections between ports even when neither port carries a collar mark. A later column can attach the inner collar to one of them and the outer collar to the other. The answer can then depend on that one connection.

The minimum amount of information depends on which continuations are allowed. We shall count the distinguishable cases for arbitrary undirected graphs on either side of a cut.

**The question at a cut.** Add two vertices $s,t$, called terminals. Join $s$ to every group with an inner mark and $t$ to every group with an outer mark. A crossing gives a path from $s$ to $t$. Conversely, take a shortest such path. Neither terminal occurs twice. Removing the first and last edges therefore gives a walk between the marks, possibly of length zero. In particular, joining two groups to $s$ introduces no spurious crossing.

The two graphs on either side of the cut have in common just $n$ named contacts and the two terminals. Their interiors are arbitrary. The names are fixed in advance. One side sends a single message before it knows the other graph. From this message and the other graph we want to decide whether $s$ and $t$ are connected in the union. No path need be returned. Even for two contacts we shall need eleven distinct messages.

Comparing graphs by trying all continuations at the same named vertices is a familiar device (see [van Bevern et al., Definition 3.6](https://arxiv.org/pdf/1211.1299v5#page=13)). [Hajnal, Maass and Turán (§2, p. 187)](https://igi-web.tugraz.at/PDF/38.pdf#page=2) express the test in a matrix. The row gives the partition on one side, the column the partition on the other. An entry is 1 if the two terminals are connected after the join and 0 otherwise. Two rows can use the same message precisely when they agree in every column.

**The exact count.** If the terminals are already connected, one message suffices for every such graph. Otherwise we must distinguish precisely the partitions of the $n+2$ names induced by connectivity. Writing $B_m$ for the number of partitions of $m$ named objects, the minimum number of messages is
$$
M(n)=B_{n+2}-B_{n+1}+1.
$$

*Proof.* The partition suffices. Replace each excursion through the first graph by a connection between its endpoints in the partition. Conversely, expand each such connection into a path. This preserves the answer for every continuation.

For necessity, the continuation with no edges first distinguishes a crossing already present from all other cases. Suppose now that $s$ and $t$ are separate. Add just one edge $xt$ for a contact $x$. There is now a crossing exactly when $x$ was connected to $s$. Interchange $s$ and $t$ to test the other mark. These tests recover both terminal classes.

For any two remaining contacts $x,y$, add just the two edges $sx$ and $yt$. There is now a crossing exactly when $x$ and $y$ were connected. This is the role of the unmarked class in Figure 24. Each test uses a fresh copy of the original graph. Taken together the answers determine its entire partition on the shared names.

Every partition can be realised by connecting the members of each class. Of the $B_{n+2}$ partitions, exactly $B_{n+1}$ put $s$ and $t$ together, as we see by treating the two as one object. Replacing all of these by a single answer gives $M(n)$. $\square$

For two contacts, each can belong to the class of $s$, to the class of $t$, or to neither. This gives nine choices. When both contacts lie outside the terminal classes we have counted only one possibility. They may be connected or separate, giving one more choice. Finally include the case in which the terminals are already connected. Thus $M(2)=11$. Three bits distinguish only eight messages. Four suffice.

The frontier in Lemma 10 retains more information. For example, two groups meeting the inner collar could be distinct components before we attached $s$. The partition after adjoining $s$ identifies them. This distinction matters when we want to recover a route. Conversely, the geometry of a particular annulus may allow only some of the partitions and continuations used to prove necessity.

**Encoding one list.** Two neighbouring tiles agree on the order of their common ports. Their group labels are local to each tile. We can therefore renumber the groups as long as the list records exactly which ports belong together and which reach either terminal.

Take the sixteen shared ports of §3.2.3 as the only available contacts. Set aside one message for a crossing already present. Otherwise give the classes of $s$ and $t$ the numbers 0 and 1. Read the ports in order, numbering each new class on first occurrence, starting at 2.

The two tiles $T,U$ have no collar marks, so the first group of each list is numbered 2. On the right face of $T$ the original labels and the new numbers are
$$
\setlength{\arraycolsep}{3pt}\begin{array}{c|rrrrrrrrrrrrrrrr}
\text{Port}&1&2&3&4&5&6&7&8&9&10&11&12&13&14&15&16\\ \hline
\text{Sent}&5&19&20&21&5&5&23&26&28&25&31&25&34&41&46&48\\
\text{Renamed}&2&3&4&5&2&2&6&7&8&9&10&9&11&12&13&14
\end{array}
$$
At port 12 we recognise group 25. We gave it the number 9 at port 10. The two positions must retain the same name.

Suppose we have used $b$ names, counting the terminals. Write $D(r,b)$ for the number of ways to fill the next $r$ positions. At the next position we can use any of the $b$ names, or introduce just one new name. Hence
$$
 D(0,b)=1,\qquad D(r+1,b)=bD(r,b)+D(r,b+1).
$$
Here $D(n,2)$ counts partitions of $n+2$ objects in which the first two are in different classes. In the notation of [Mező](https://cs.uwaterloo.ca/journals/JIS/VOL14/Mezo/mezo9.pdf#page=2) this is the $2$-Bell number $B_{n,2}$. We have $M(n)=D(n,2)+1$.

For a list of total length $N$, send its position in lexicographic order, starting at zero. With $r+1$ positions left to fill, choosing $x\in\{0,\ldots,b\}$ skips $xD(r,b)$ lists. This holds even for $x=b$, since each preceding choice uses an existing name. Continue with $r$ positions, increasing $b$ by one just when $x=b$. The decoder reverses the procedure by locating the block containing the received number and subtracting the size of the preceding blocks. Reserve position $D(N,2)$ for a crossing already present.

For two contacts the lists in order are
$$
\underbrace{00,\ 01,\ 02}_{0,1,2},\quad
\underbrace{10,\ 11,\ 12}_{3,4,5},\quad
\underbrace{20,\ 21,\ 22,\ 23}_{6,7,8,9}.
$$
The last block has four possibilities because assigning 2 to the first contact makes one more name available to the second. Position 8 represents two connected unmarked contacts, position 9 two separate ones. Position 10 records a crossing.

For sixteen contacts we have $M(16)=599\,211\,936\,356$, between $2^{39}$ and $2^{40}$. The minimum fixed width is therefore 40 bits, or five bytes. Here are the two facing lists of §3.2.3, in hexadecimal, most significant byte first.
$$
\begin{array}{c|ccccc}
 T&\mathtt{7F}&\mathtt{B9}&\mathtt{ED}&\mathtt{1D}&\mathtt{23}\\
 U&\mathtt{8B}&\mathtt{20}&\mathtt{BD}&\mathtt{DC}&\mathtt{05}
\end{array}
$$
Decoding positions 5, 6 and 7 gives $2,2,6$ for $T$ and $6,7,7$ for $U$. The repeated 2 in $T$ connects ports 5 and 6. The repeated 7 in $U$ connects ports 6 and 7. We recover the connection between ports 5 and 7. The 6 in $T$ and the 6 in $U$ are local names and imply no connection across the reports.

**Why the four faces need common names.** Renumbering the groups of a tile preserves the connections between its ports. Renumbering each face independently can lose a crossing, even on the Gaussian prime graph.

Keep every bridge, every collar mark, every connection between ports on the same face and any crossing already present in a tile. The common terminals still connect groups carrying the same mark. We lose the information that two ports on different faces belong to the same unmarked group.

![A crossing through three tiles in the octant annulus from 45 to 57. At left are the primes of the three clipped halos and a walk of eight jumps. The middle panel gives the ordinates covered by each halo. At right are the original group labels on the four facing lists. Only the first entry on each list is needed for this walk.](../figures/three-rows.svg){width=100%}

Take $K=4$, $S=5$ and radii 45 and 57 (Figure 67). In the halo of tile $(4,8)$ we can get from $(23,40)$ to $(20,47)$. In that of $(4,10)$ we can finish the walk from $(20,49)$ to $(20,53)$. The intervening jump
$$
(20,47)\longrightarrow(20,49)
$$
lies in the halo of $(4,9)$. Its endpoints belong to group 1 of that tile, which carries neither mark. Group 1 occurs first on both the bottom and top lists. Numbering each face separately loses this connection.

It remains to exclude every alternative route. Among the 79 primes of the octant annulus there are twelve in the inner collar. Forming the components gives just one connected pair with one prime in each collar, namely $(23,40)$ and $(20,53)$. Their ordinates differ by 13. Two consecutive rows of halos cover a difference of 14, but their position matters.

With the faces numbered separately, a shortest path between the terminals can use at most one pair of facing lists, possibly several times. It cannot change faces at an unmarked class. At an outer mark it can finish, and at a further inner mark it could have started there instead. Hence the two collar primes witnessing a crossing would lie in at most two consecutive rows of halos. This also covers two tiles in the same row.

Two consecutive rows beginning at row $j$ cover ordinates from $5j-2$ to $5j+12$. To include 40 we need $j\le8$. To include 53 we need $j\ge9$. No such pair of rows exists. Restoring just the equality of the two initial entries on the bottom and top of $(4,9)$ suffices to recover the crossing.

Separating the faces of *that tile alone* has a different effect. The jump lies on $x=20$, which is also a boundary of column 3. At $(20,47)$ we can pass from tile $(4,8)$ to $(3,8)$ and then to $(3,9)$ using the same prime. We make the jump there, pass to $(3,10)$ at $(20,49)$ and finish the walk in that tile. Each of the three changes of tile uses the second port of its shared strip.

**The four-list count.** Concatenate the lists in bottom, top, left, right order. Number the classes once, continuing across each change of face. Suppose a valid message must also give all four lengths, even when the terminals are already connected. Allow all partitions at a given layout and any total $n\le192$. Give a failed job one separate message. There are $\binom{n+3}{3}$ ways of putting three dividers among $n$ entries, allowing empty lists. For each layout there are $M(n)$ distinguishable possibilities. The exact number of messages is therefore
$$
 L=1+\sum_{n=0}^{192}\binom{n+3}{3}M(n),\qquad 2^{902}<L<2^{903}.
$$
The recurrence above gives both inequalities by integer arithmetic. In a fixed-width field we need 903 bits, or 113 whole bytes. We can order the messages first by total length, then by the four lengths, then by the position calculated above.

The lower bound survives a limit on the number of classes. Keep only $n=192$ and partitions with at most 128 classes, counting even the two separate terminal classes against this allowance. Use the same recurrence for $D_{128}$, setting $D_{128}(0,b)=0$ for $b>128$ and 1 otherwise. We still have
$$
 \binom{195}{3}D_{128}(192,2)>2^{902}.
$$

Thus 903 bits are necessary in the abstract problem even with the restriction on the number of classes. For actual tiles this encoding gives an upper bound of 113 bytes for the crossing information, including all four lengths. A lower bound for tiles would have to take account of which partitions and continuations the geometry permits.

The shorter encoding discards the original group names and changes the cost of reading an individual entry. In the 256-byte format a sum of list lengths locates the sixth entry on the right of $T$ at byte 68. In the shorter format, to recover that entry by the procedure above, we have to decode all preceding entries as well.

In `paper/evidence/messages` we encode and read back the lengths and crossing information in all $8\,704$ sample entries of §D.3. On the 13 small annuli of §§1.5 and C.1 we can also check the answers after each complete column. All 102 agree. Erasing the unmarked connections between faces in every report changes the final answer in just the case in Figure 67. The CUDA timings in this paper all use the original report format.
