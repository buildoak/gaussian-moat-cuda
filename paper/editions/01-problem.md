# 1. The Gaussian moat problem

What, after all, is the Gaussian moat problem?

Mark the ordinary primes on the number line. Starting at 2, we can get as far as 89 by jumping from prime to prime, at most six units at a time. The next prime is 97. There is no way round the gap.

Now mark the Gaussian primes in the plane. What would it take to stop us here? A gap in one direction leaves us free to go round it. To put an upper bound on how far we can get, we must account for every possible detour.

For any fixed jump limit the set of points we can reach is finite (§1.3). How far does it extend? How many primes does it contain? Even a computation that gets the farthest prime exactly right can miss hundreds of millions of reachable primes (§6.3).

## 1.1. Gaussian primes

The Gaussian integers are
$$
\mathbb Z[i]=\{a+bi : a,b\in\mathbb Z\},\qquad i^2=-1.
$$
Writing $\mathbb P$ for the ordinary positive primes, the Gaussian primes are exactly
$$
\begin{aligned}
\mathcal P={}&\{a+bi\in\mathbb Z[i]:ab\ne0,\ a^2+b^2\in\mathbb P\}\\
&{}\cup\{\pm p,\pm ip:p\in\mathbb P,\ p\equiv3\pmod4\}.
\end{aligned}
$$

These numbers play the role of primes when both real and imaginary integer parts are allowed. Geometrically, $a+bi$ is the lattice point $(a,b)$. The **origin** is $(0,0)$.

For $z=a+bi$ we write $|z|$ for its distance from the origin and $N(z)=|z|^2=a^2+b^2$ for its Gaussian norm. Thus $N(2+i)=5$, whereas the distance of $2+i$ from the origin is $\sqrt5$.

The formula gives two tests. Away from the axes, a point is prime exactly when the sum of its squared coordinates is an ordinary prime. On either axis, its distance from the origin must be an ordinary prime that leaves remainder $3$ when divided by $4$, such as $3$, $7$ or $11$.

For example, $2+i$ is Gaussian prime because $2^2+1^2=5$ is an ordinary prime. The number $5$ (that is, $5+0i$) is not Gaussian prime, since
$$
5=(2+i)(2-i).
$$
Allowing complex integer factors therefore changes which numbers are prime. $5$ can now be factored, whereas $3$ remains prime. See [Conrad, Theorem 9.9](https://kconrad.math.uconn.edu/blurbs/ugradnumthy/Zinotes.pdf#page=33) for this classification.

![Gaussian primes (large filled dots) among the integer lattice points. The ringed prime is $2+i$. The origin is not prime.](../figures/01-prime-plane.svg){width=70%}

\Needspace{0.40\textheight}

**Symmetry.** Reflections across the axes and diagonals preserve Gaussian primality and Euclidean distances. In particular,
$$
a+bi\in\mathcal P\quad\Longrightarrow\quad
\pm a\pm bi,\ \pm b\pm ai\in\mathcal P.
$$
The prime pattern is therefore repeated in eight $45^\circ$ sectors, called *octants*. We use the octant $0\le a\le b$, immediately to the right of the positive imaginary axis.

![Reflection symmetry of actual Gaussian primes. The eight ringed points are the images of $(1,2)$ under these symmetries. The shaded sector is our canonical octant, $0\le a\le b$.](../figures/05-symmetry.svg){width=70%}

## 1.2. Bounded jumps

Following [Tsuchimura](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf#page=3), define a graph $G_K$ on $\mathcal P\cup\{0\}$ for a fixed positive integer $K$. Distinct vertices $p=a+bi$ and $q=c+di$ are joined when
$$
|p-q|^2=(a-c)^2+(b-d)^2\le K.
$$

\Needspace{6\baselineskip}

Imagine an impala[^impala] that can jump no farther than $\sqrt K$. Each edge represents one permitted jump. Only the endpoints and the distance between them matter. A jump may pass over nonprime points.

Throughout the paper, $K$ denotes the **squared** jump limit. K36 means $K=36$. For $K=36$, the maximum jump length is $6$. From $(10,19)$, a jump to $(16,19)$ is exactly $6$ units long and is allowed, whereas $(10,27)$ is $8$ units away and cannot be reached in one jump. All three points are Gaussian primes. Figure 3 illustrates these two jumps.

![Actual Gaussian primes near $p=(10,19)$. A jump to $q=(16,19)$ on the circle of radius $6$ is allowed. The jump to $r=(10,27)$ is too long. Hollow dots lie beyond the jump limit.](../figures/02-jumps.svg){width=90%}

## 1.3. Escape and moats

Start the impala at the origin with jump limit $\sqrt K$. Allow it as many jumps as it likes and consider all the places it can reach. Can it get arbitrarily far from the origin?

Let $C_K(0)$ denote this reachable set, the **connected component of the origin**. Escape to infinity is possible for some finite jump limit exactly when
$$
\exists K\in\mathbb N_{>0}\;\forall R>0\;\exists p\in C_K(0):\quad |p|>R.
$$

The order of the quantifiers matters. We choose a single jump limit before we are told how far we must go. If the reachable set is finite, no choice of route leads out of it. We call this obstruction a **moat**.

![Two schematic alternatives for a fixed jump limit, shown in the octant beside the positive imaginary axis. On the left a moat blocks all routes. On the right some routes end, but one continues without bound. Filled dots mark points reachable from the origin. Rings mark selected branch ends. Neither panel shows computed Gaussian-prime data. The theorem below rules out the right-hand case for Gaussian primes.](../figures/03-infinity.svg){width=95%}

The moat need not be circular or a prime-free strip. It means that no permitted jump leads out of the finite reachable set. The **Gaussian moat problem** asks whether such a moat exists for **every finite** $K$.[^history] Equivalently, is it true that
$$
\forall K\in\mathbb N_{>0},\qquad C_K(0)\text{ is finite}\,?
$$
The barrier may lie at a different distance for each $K$. Finding a moat for one jump limit therefore does not settle the problem. The usual formulation allows the walk to start at any Gaussian prime.[^origin]

**A moat exists for every finite jump limit.** In [*Bounded-Step Walks on Gaussian Primes*, Theorem 1.1](https://github.com/openai/math/blob/adc7f1241b42e322a6451854ab7e4b4c146bf78a/preprints/Bounded-Step-Walks-on-Gaussian-Primes-September-26-2026/paper.pdf), OpenAI proves a stronger statement. Fix the jump limit and consider the graph on the Gaussian primes alone. There is a common finite bound $B$ on the number of primes in **every** connected component of this graph. The paper is accompanied by a [Lean formalisation](https://github.com/openai/math/blob/adc7f1241b42e322a6451854ab7e4b4c146bf78a/lean/OAI/NumberTheory/GaussianMoat/Main.lean#L99-L103).

In our graph we have added the origin. Only finitely many primes are within one jump of it, so it can join only finitely many of these components. Take a shortest route from the origin to any reachable prime. After its first jump it stays in one prime component, visiting each prime at most once. Hence the route has at most $B$ jumps and ends within $B\sqrt K$ of the origin. The paper does not state a numerical value of $B$ for jumps of six units.

[^history]: [Gethner, Wagon and Wick (p. 327)](https://doi.org/10.1080/00029890.1998.12004889) trace the question to Basil Gordon in 1962. [Erdős (p. 69)](https://web.archive.org/web/20241212042457id_/https://renyi.hu/~p_erdos/1977-27.pdf#page=27) recalled hearing it from Theodore Motzkin the next year. The question is catalogued as [Erdős problem 952](https://www.erdosproblems.com/952).

## 1.4. A finite test for a moat

Knowing that a moat exists leaves us to locate one. For six-unit jumps ($K=36$), [Tsuchimura (§4)](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf#page=11) placed the reach from zero below $80\,015\,782$. We may be stopped much sooner. Enumerating the enclosed octant would involve roughly $88$ trillion primes.[^density]

Consider just the closed *annulus* between two circles about zero (Figure 5). Along each circle take a *collar* of radial width $\sqrt K$, leaving a positive gap. No jump can skip a collar, since the radius changes by at most $\sqrt K$.

Let $I$ and $O$ contain all primes in the inner and outer collars respectively. The collars select primes by position, not by connectivity. Two primes in the same collar need not connect. We test every prime in $I$ as a possible starting point and every prime in $O$ as a possible destination.

Include every prime in the annulus, gap and collars alike. A *crossing* is a path within it from $I$ to $O$.

**If no crossing exists, a walk from zero must stay strictly inside the near edge of the outer collar.** Indeed, stop the walk when it first reaches that far. Its last entry into the annulus must have been in $I$, giving a crossing. We shall prove this even for walks that turn back towards the origin (§4.7).

![Boundary sets and two possible outcomes. Filled dots mark points connected to $I$. Points in the outer band belong to $O$. In the right-hand panel a single extra point, ringed, completes a crossing. The points in this octant are schematic. The interior has not been searched.](../figures/06-annular-test.svg){width=90%}

Ruling out all crossings gives an **upper bound**. A **lower bound** requires a route from zero. A crossing alone supplies none, since its starting prime may be unreachable.

## 1.5. A worked example with jumps of two units

We shall find exactly how far a walk from the origin can go, then exhibit a crossing entirely beyond its reach.

Take $K=4$. It suffices to work in the octant $0\le a\le b$. To see why, fold the plane along the axes and then the diagonal, taking absolute values and putting the smaller coordinate first. Each fold preserves distance from the origin and Gaussian primality. Folding cannot increase the distance between two points. A permitted jump therefore remains permitted, unless its ends coincide, in which case we omit it. Conversely, every route in the octant is already a route in the plane. Section 4.7 gives the general argument.

**Start at the origin.** Visit every prime within one jump. From each newly reached prime visit all its neighbours, until no new prime appears. In our octant this gives 92 primes. The farthest is $(17,42)$, with $N(17+42i)=2053<46^2$. We can check the stopping condition by trying all 12 nonzero integer steps of length at most two from each of the 92 primes and folding the destinations back into the octant.

**Start in a collar.** Draw circles of radii 46 and 58. Here is a crossing, written as pairs of integer coordinates.
$$
(19,44),\ (19,46),\ (20,47),\ (20,49),\ (20,51),\ (20,53).
$$
All six points are off the axes. Their squared distances from the origin are ordinary primes, so all six are Gaussian primes. Their consecutive squared distances are $4,2,4,4,4$. The first Gaussian norm is $2297$, between $46^2$ and $48^2$. The last is $3209$, between $56^2$ and $58^2$. The walk connects the two collars. Even its first point is out of reach from zero.

![At $K=4$ the six squares cross from $I$ to $O$. The origin reaches 92 primes in this octant, all inside radius 46. The circle shows one jump from the farthest prime. The least squared distance from the reachable set to the six squares is $8>4$. Hollow dots show other primes through radius 58.](../figures/detached-example.svg){width=100%}

**Move the circles.** Keep the jump length at two. Bring the two circles inwards to radii 35 and 47. The farthest reachable prime now lies in the outer collar. Move just the outer circle one unit farther out. The table compares these two tests with the one in the picture.

| Radii | What happens |
|:------|:-------------|
| $35$ to $47$ | We can get from $(15,32)$ to $(17,42)$. This time the origin can reach the path. |
| $35$ to $48$ | Keep the same nine possible starts. Together they reach 34 primes. None gets as far as $48-2=46$. |
| $46$ to $58$ | The six points in the picture cross. We cannot get to them from the origin. |

In the first row we can write out the route.
$$
\begin{aligned}
 &(15,32),\ (15,34),\ (16,35),\ (18,35),\\
 &(18,37),\ (17,38),\ (17,40),\ (17,42).
\end{aligned}
$$
Of the nine possible starts we can reach only two from zero, $(25,26)$ and $(15,32)$. Of all nine, only $(15,32)$ gets us across within the annulus.

Which of the eight primes on our route do we lose by increasing the outer radius to $48$? We keep all eight. There are even eight additional primes in the annulus. From the nine possible starts we still reach precisely the same 34 primes. What we lose is the right to stop at $(17,42)$.

The last landing is at distance $\sqrt{2053}\simeq45.31$ from the origin. It is within two units of the circle of radius 47. To reach the new outer collar we must get to radius 46. None of the 34 primes is that far out. Move *both* circles beyond this barrier and we have a crossing again.

**Which errors affect a negative answer?**[^correction]

Return to the first row of the table. In our octant the annulus contains $63$ primes and admits $50$ jumps, counting each pair once. Erase just the last jump of the displayed route, from $(17,40)$ to $(17,42)$. We are free to start again at any of the nine primes in $I$ and to take as many detours as we please. We now reach $33$ primes. None belongs to $O$. By erasing one jump in the octant we have manufactured a false negative.

Restore the jump and take the second row. This time allow a single additional landing at $(19,42)$. From $(17,42)$ jump two units to the right. We are already in the outer collar. We can even finish on a genuine prime. Two units up we find $(19,44)$, the first prime of the six-point walk above. We have manufactured a crossing. The extra landing fails the prime test since
$$
19^2+42^2=2\,125=5^3\cdot17.
$$

Omitting one jump can destroy every crossing. Adding vertices or edges preserves every path, provided we keep all original collar memberships. **If we allow more places to land and still cannot cross, we cannot cross on the primes alone.** We use this fact to check negative answers in very large annuli (§D.4). A positive answer on the enlarged graph requires a separate check. The small examples above can be checked in Lean (§F.2).

To find the last prime we must account for every continuation from zero. To put an upper bound on its distance we can give the walker a head start. The difference in the amount of work can be enormous.

[^correction]: This example corrects the direction of the implication in [Remark 3.3 of our early working draft](https://raw.githubusercontent.com/buildoak/gaussian-moat-cuda/a53ee9f17edcab31fc11314cf2b3bc2756651d42/research/2026-03-23-gpcto-methods.pdf#page=5).

[^density]: [Tsuchimura, §2, p. 5](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf#page=7), gives the octant count $N(R)\sim R^2/(4\log R)$. Dividing by the sector's lattice-point estimate $\pi R^2/8$ gives density $2/(\pi\log R)$. At $R=80\,000\,000$, these leading estimates are $8.79\times10^{13}$ and $3.50\%$. They count all primes in the sector, not only those reachable from the origin, and are not exact counts.

[^impala]: An impala rather than a frog: a better long jumper, with adults capable of leaps up to 10 metres ([Zoo de La Palmyre](https://www.zoo-palmyre.fr/en/impala)). I have always wanted to tame an impala; teaching it to cross stepping stones seemed a good start.

[^origin]: The usual formulation asks for an infinite bounded-step sequence of distinct Gaussian primes, without fixing its starting point. To start such a walk at the origin, enlarge the bound if necessary to include the first jump. Conversely, an unbounded origin component contains an infinite simple path because the graph has finite degree.
