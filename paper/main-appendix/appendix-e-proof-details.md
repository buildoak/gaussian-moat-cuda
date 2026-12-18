# Appendix E. Arithmetic, collars and the size of the frontier

Section 4 contains the connectivity and barrier proofs. This appendix gives the local arithmetic dependencies and the counterexample that separates radial collars from outside lattice witnesses. The last two arguments concern the size of the grid and of the retained state.

## E.1. Exact local operations and radial tests

The Gaussian-prime criterion in §1.1 determines each halo's vertices. In the described sieve, the sufficient condition $R_{\mathrm{inner}}>100$ makes every retained off-axis norm larger than every sieving prime. Residue exclusions therefore remove only composite norms. On the axis, the separate coordinate test and the exception to the $3\pmod4$ sieve rule preserve the eligible axis primes. Exact clipping and a correct primality routine in its supported numerical domain then give $V(G_{\mathrm{tile}})$. The routine's prescribed table and arithmetic bounds are dependencies of the implementation, not consequences of the connectivity proof.

Bitmap rank counts all earlier set bits, so it bijectively renames occupied sites by consecutive indices. The jump-offset table contains one orientation of each permitted nonzero displacement; the halo loop therefore enumerates every undirected edge once. Union–find merges those endpoints, and the strip loop does the same on each induced strip graph. Concurrent operations must realize those merges and complete before the labels are consumed. The stage ordering, working arrays and report capacities are specified in Appendix A.

For Lemma 4.7, let $n=\|p\|^2$ and let $r$ be either boundary radius. If $r\ge\sqrt K$, then
$$
\begin{aligned}
(n-r^2-K)^2\le4r^2K
&\iff -2r\sqrt K\le n-r^2-K\le2r\sqrt K\\
&\iff(r-\sqrt K)^2\le n\le(r+\sqrt K)^2\\
&\iff r-\sqrt K\le\|p\|\le r+\sqrt K.
\end{aligned}
$$
At $r=R_{\mathrm{inner}}$, annulus membership already gives $\|p\|\ge r$, leaving exactly the inner-collar upper bound. At $r=R_{\mathrm{outer}}$, it gives $\|p\|\le r$, leaving the outer-collar lower bound. Negating the expression before squaring yields the displayed outer test in (4.6).

A successful comparison satisfies
$$
|n-r^2-K|\le2r\sqrt K\le2r\lceil\sqrt K\rceil+1.
$$
Thus rejecting a candidate above the last bound is conservative. Rounding up is appropriate for this prefilter; rounding down supplies the separate integer-coordinate jump bound $C$. The norm, signed difference, prefilter and squared products must each be representable. For example, $4r^2K=9.216\cdot10^{17}$ at $r=80\,000\,000$, $K=36$; this scale alone does not validate the arithmetic used to obtain it.

The radial definitions remain valid below the squared test's sufficient domain. At $K=36$, $R_{\mathrm{inner}}=1$, the prime $(0,3)$ lies in the inner radial collar, but $(9-1-36)^2>4\cdot1\cdot36$. Such inputs require direct exact marking or another justified formula. They are not covered by the described optimized CUDA configuration.

## E.2. Why BZ does not establish witness equality

The operational BZ check considers
$$
\begin{aligned}
\mathrm{BZ}_I&=\bigl((\sqrt{R_{\mathrm{inner}}^2-1}+\sqrt K)^2,
                         (R_{\mathrm{inner}}+\sqrt K)^2\bigr],\\
\mathrm{BZ}_O&=\bigl[(R_{\mathrm{outer}}-\sqrt K)^2,
                         (\sqrt{R_{\mathrm{outer}}^2+1}-\sqrt K)^2\bigr).
\end{aligned}
$$
We can enumerate the candidate norms exactly. Put $a=R_{\mathrm{inner}}^2$, $b=R_{\mathrm{outer}}^2$ and $q(x)=\lfloor\sqrt{4Kx}\rfloor$. The two **inclusive integer** intervals, in the same order, are
$$
\begin{aligned}
&[a+K+q(a-1),\ a+K+q(a)],\\
&[b+K-q(b),\ b+K-q(b+1)].
\end{aligned}
$$
An interval with the endpoints reversed is empty. The first integer strictly above the open inner endpoint is its floor plus one. The last integer strictly below the open outer endpoint is its ceiling minus one. This is also why the formulas work when a square root is integral.

Their endpoints account for integer squared radii just across a circle. Prime-freeness of these intervals does not establish that an allowed integer displacement reaches the required side from each collar prime.

An exact counterexample is
$$
K=36,\qquad R_{\mathrm{inner}}=1000,\qquad
R_{\mathrm{outer}}=2000,\qquad p=(322,953).
$$
Its squared radius $1\,011\,893$ is prime and below $1006^2$, so $p\in\mathrm{geo}_I$. Among all 113 integer displacements of squared length at most 36, including zero, the minimum destination norm is
$$
319^2+948^2=1\,000\,465>1000^2,
$$
attained at displacement $(-3,-5)$. Hence $p\notin\mathrm{geo}_{I\_w}$. The two BZ intervals contain only the candidate norms $1\,012\,035$, $1\,012\,036$ and $3\,976\,036$, none a Gaussian-prime norm. BZ-clean therefore does not imply radial/witness equality.

The same annulus supplies an example at the other boundary. Put $q=(729,1856)$. Its squared radius $3\,976\,177$ is prime and exceeds $1994^2=3\,976\,036$, placing $q$ in $\mathrm{geo}_O$. The **largest** destination norm among the same 113 displacements is
$$
732^2+1861^2=3\,999\,145<2000^2,
$$
attained at $(3,5)$. Thus $q$ cannot jump outside the outer circle even if we allow it to land on a composite. The obstruction in both examples is the direction of the available lattice steps. Bounding the length of a step does not give a step of that length in the radial direction.

The mathematical construction retains the radial collars actually tested and uses only the witness-to-radial inclusions (4.10). This correction changes no operational acceptance rule and establishes neither a failure of a historical moat result nor inequality at a particular large-radius deployment. Execution-specific BZ evidence remains part of Section 5 and Appendix C.

## E.3. Why three?

I would have been quite happy with a two in Theorem 4.15. Have a look at Figure 56.

![Column 28 of the annulus from 205 to 217 with $S=5$. In the enlargement every dark green dot is a lattice point of the annulus in this column. The red dots are two more such points. $P=(145,145)$ and $Q=(140,165)$ are the only witnesses for the bottom and top squares. Counts include both edges of a square, so a dot may count twice. Primality plays no part in selecting these jobs.](../figures/height.svg){width=100%}

We go up 20 units, or four tile sides, from $P$ to $Q$. The farmer below $P$ and the one above $Q$ both have work to do. We have six jobs and $\lfloor12\sqrt2/5\rfloor=3$.

**Can we do this at any scale?** Fix positive integers $W,S$ and put $q=\lfloor\sqrt2\,W/S\rfloor$. We need $q+3$ rows of one column. To get the bottom square for the price of a single point I would like to put that point right on the diagonal, at a corner $(nS,nS)$. It must be just outside the inner circle. Take $r=mS$. How close can we make $2n^2$ to $m^2$?

The pairs
$$
(m,n)=(1,1),(7,5),(41,29),\ldots,\qquad
(m,n)\longmapsto (3m+4n,2m+3n)
$$
give $2n^2-m^2=1$ by direct substitution. In column $n-1$ take
$$
P=(nS,nS),\qquad Q=((n-1)S,(n+q+1)S).
$$
Both are in the octant. We have $r^2<|P|^2=r^2+S^2\le |Q|^2$, and
$$
(r+W)^2-|Q|^2
=2S(mW-nqS)+W^2-S^2(q^2+2q+3).
$$
Since $m/n\to\sqrt2$ and $qS<\sqrt2\,W$, this is positive for all sufficiently large pairs. The two corners activate rows $n-1$ and $n+q+1$. Every intervening row is active by the interval argument of Lemma 4.2. It needs only $W\ge1$ here. A closed interval of length one already contains an integer. We get exactly $q+3$ jobs, and $r$ tends to infinity.

For an integer check of “sufficiently large”, write $a=qS$ and $c=S^2(q^2+2q+3)$. Once $n>2ac+c^2+W^2$,
$$
(na+c)^2+W^2\le n^2(a^2+1)\le 2n^2W^2=(mW)^2+W^2.
$$
Thus $mW-na\ge c$. This deliberately wasteful cutoff proves existence. The third pair already works in Figure 56.

## E.4. Neighbours already joined

Let the current right face have abscissa $b$. All its strips use the same horizontal interval $[b-C,b+C]$. Take two primes on those lists at distance at most $\sqrt K$, allowing two copies of the same prime. We want to put both of them in a single right strip.

Pick a row whose proper vertical interval contains the first ordinate. If necessary, move its index to the nearest end of the contiguous active tower. In the first case, expanding the interval by $C$ covers the second ordinate too. In the second case the first ordinate lies beyond the proper tower, say below it. The second lies no lower than the bottom of the expanded tower and no higher than $C$ above the bottom of the proper tower. The bottom row sees both. The case above the top is symmetric.

In this common row the two primes belong to the same right port. Any other row listing either prime is adjacent to the common row since $2C<S$. The same prime then lies on both sides of their shared horizontal strip. The vertical matches transfer its connection. These matches are all complete when the frontier is taken, including for rows with no right neighbour. Thus two distinct classes cannot supply such a pair.

One can choose boxes to suit the jump. For $K=36$ or 40 the thirteen abscissae in the strip split into groups of five, five and three. Take six consecutive heights at a time. The only offsets in a five by six box longer than $\sqrt{34}$ have absolute coordinates $(4,5)$. Both primes have odd coordinate sum, which excludes those offsets. Indeed $b-C\ge S-C>1$, so a prime of norm two is impossible. Taking $D=4$ in Theorem 4.15 gives at most
$$
                   3\left(1+\left\lfloor(L+4)/6\right\rfloor\right)
$$
classes. At widths $32\,768$ and $262\,144$ this gives $23\,175$ and $185\,367$. For $K=40$ we can use seven heights on the last three abscissae, since $2^2+6^2=40$. At the second width this reduces the bound to
$$
 2(1+\lfloor(L+4)/6\rfloor)+1+\lfloor(L+2)/7\rfloor=176\,540.
$$
These are upper bounds on the number of classes alive at any cut. The number left after the very last column can be zero.
