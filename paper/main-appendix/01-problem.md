---
header-includes:
  - '\usepackage{float}'
  - '\floatplacement{figure}{H}'
  - '\usepackage[font=small,labelfont=it,textfont=it]{caption}'
  - '\usepackage{needspace}'
  - '\clubpenalty=10000'
  - '\widowpenalty=10000'
---

# 1. The Gaussian moat problem

Draw a dot at every prime. How long a jump do we need to get from one dot to another, and how far can we get if we keep jumping? We first need to say where to put the dots.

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

These numbers play the role of primes when both real and imaginary integer parts are allowed. Geometrically, $z=a+bi$ is the lattice point $(a,b)$. I write $|z|$ for its distance from the **origin** $(0,0)$, and $N(z)=|z|^2=a^2+b^2$ for its Gaussian norm. The distinction will matter when we move a circle by one unit.

The formula gives two tests. Away from the axes, a point is prime exactly when the sum of its squared coordinates is an ordinary prime. On either axis, its distance from the origin must be an ordinary prime that leaves remainder $3$ when divided by $4$, such as $3$, $7$ or $11$.

For example, $2+i$ is Gaussian prime because $2^2+1^2=5$ is an ordinary prime. The number $5$ (that is, $5+0i$) is not Gaussian prime, since
$$
5=(2+i)(2-i).
$$
Allowing complex integer factors therefore changes which numbers are prime: $5$ can now be factored, whereas $3$ remains prime. See [Conrad](https://kconrad.math.uconn.edu/blurbs/ugradnumthy/Zinotes.pdf) for this classification.

![Gaussian primes (dark dots) among the integer lattice points. The highlighted point is $2+i$; the origin is not prime.](../figures/01-prime-plane.svg){width=70%}

\Needspace{0.40\textheight}

**Symmetry.** Reflections across the axes and diagonals preserve Gaussian primality and Euclidean distances; in particular,
$$
a+bi\in\mathcal P\quad\Longrightarrow\quad
\pm a\pm bi,\ \pm b\pm ai\in\mathcal P.
$$
The prime pattern is therefore repeated in eight $45^\circ$ sectors, called *octants*. We use the octant $0\le a\le b$, immediately to the right of the positive imaginary axis.

![Reflection symmetry of actual Gaussian primes. The eight green points are the reflections of $(1,2)$; the shaded sector is our canonical octant, $0\le a\le b$.](../figures/05-symmetry.svg){width=70%}

## 1.2. Bounded jumps

Following [Tsuchimura](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf), define a graph $G_K$ on $\mathcal P\cup\{0\}$ for a fixed positive integer $K$. Distinct vertices $p=a+bi$ and $q=c+di$ are joined when
$$
|p-q|^2=(a-c)^2+(b-d)^2\le K.
$$

\Needspace{6\baselineskip}

Imagine an impala[^impala] that can jump no farther than $\sqrt K$. Each edge represents one permitted jump. Only the endpoints and the distance between them matter; a jump may pass over nonprime points.

Throughout the paper, $K$ denotes the **squared** jump limit; K36 means $K=36$. For $K=36$, the maximum jump length is $6$. From $(10,19)$, a jump to $(16,19)$ is exactly $6$ units long and is allowed, whereas $(10,27)$ is $8$ units away and cannot be reached in one jump. All three points are Gaussian primes. Figure 3 illustrates these two jumps.

![Actual Gaussian primes near $p=(10,19)$. The circle has radius $6$: the jump to $q=(16,19)$ is allowed, including its endpoint on the circle; the jump to $r=(10,27)$ is too long. Other primes within one-jump reach are green.](../figures/02-jumps.svg){width=90%}

## 1.3. Escape and moats

Start the impala at the origin, $(0,0)$, with jump limit $\sqrt K$. It may take any permitted route: a dead end along one path does not prevent it from trying another. Consider every point it could reach, however many jumps it takes. Can it reach arbitrarily far from the origin, or do all possible routes remain confined to a finite set?

Let $C_K(0)$ denote this reachable set, the **connected component of the origin**. Escape to infinity is possible for some finite jump limit exactly when
$$
\exists K\in\mathbb N_{>0}\;\forall R>0\;\exists p\in C_K(0):\quad |p|>R.
$$

The maximum length of a single jump stays fixed throughout. Jumping forever around a loop is not escape: the reachable points must extend arbitrarily far from the origin. If instead the entire reachable set is finite, no choice of route can lead out. This is the obstruction called a **moat**.

![Two schematic alternatives for a fixed jump limit, shown in the octant beside the positive imaginary axis. Left: every reachable route is blocked by a moat. Right: some routes end, but one continues without bound. Green points are reachable from the origin; gray points are not. Red rings mark selected branch ends. The theorem below rules out the right-hand case for Gaussian primes. Both panels are schematic.](../figures/03-infinity.svg){width=95%}

The moat need not be circular or a prime-free strip: it means that no permitted jump leads out of the finite reachable set. The **Gaussian moat problem** asks whether such a moat exists for **every finite** $K$—equivalently, whether
$$
\forall K\in\mathbb N_{>0},\qquad C_K(0)\text{ is finite}.
$$
The barrier may lie at a different distance for each $K$. Finding a moat for one jump limit therefore does not settle the problem. Basil Gordon posed the question in 1962. Erdős recalled hearing it from Theodore Motzkin the next year.[^history] The usual formulation allows the walk to start at any Gaussian prime.[^origin]

There is now an answer. In October 2026 OpenAI released a [proof of a stronger statement, Theorem 1.1](https://github.com/openai/math/blob/adc7f1241b42e322a6451854ab7e4b4c146bf78a/preprints/Bounded-Step-Walks-on-Gaussian-Primes-September-26-2026/paper.pdf), together with a [Lean formalization](https://github.com/openai/math/blob/adc7f1241b42e322a6451854ab7e4b4c146bf78a/lean/OAI/NumberTheory/GaussianMoat/Main.lean#L99-L103). For each fixed jump limit, a single finite number bounds the number of primes in **every** connected component. Adding the origin does not change finiteness. Only finitely many primes are within one jump of it.

What does this tell us about a particular computation? Write $B$ for the bound at jump length $\sqrt K$. A simple path within a prime component has at most $B-1$ jumps. Even allowing a first jump from zero, no prime we reach can be farther than $B\sqrt K$. We can use the same observation to bound the width of a ring that a walk can cross (§1.5). What we do not get from the theorem is a useful numerical radius at which to start looking.

[^history]: Gethner, Wagon and Wick, [p. 327](https://doi.org/10.1080/00029890.1998.12004889), and [Erdős, p. 69](https://www.renyi.hu/~p_erdos/1977-27.pdf#page=27). The question is catalogued as [Erdős problem 952](https://www.erdosproblems.com/952).

\clearpage

\setlength{\parskip}{2pt plus 1pt}
\setlength{\intextsep}{6pt plus 1pt minus 1pt}

## 1.4. A finite test for a moat

For $K=36$, [Tsuchimura (§4)](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf#page=11) proved that the impala cannot reach radius $80\,015\,782$ from the origin. This is an upper bound, not its exact reach. Enumerating the enclosed octant would involve roughly $88$ trillion primes.[^density] A surrounding barrier can establish a moat without that enumeration.

Choose two nonoverlapping concentric bands around the origin, separated by a positive gap (Figure 5). Each is $\sqrt K$ thick radially, so no permitted jump can skip it. The collars $I$ and $O$ contain all primes in the inner and outer bands. The full *annulus* includes both bands and the entire region between them. The test includes every prime in this annulus. A crossing is a path within it from some prime in $I$ to some prime in $O$.

**If no crossing exists, this annulus establishes a moat in the global graph.** Any escaping route would contain a crossing, even if it turns inward. Section 4 proves this implication and justifies the octant reduction; Section 3 gives the computation.

![Boundary sets and two possible outcomes. Green means connected to $I$, not necessarily to the origin; blue outlines mark $O$. Schematic points, not Gaussian-prime data, in one octant.](../figures/06-annular-test.svg){width=90%}

A crossing alone gives no lower bound on origin reach. Its $I$ prime may be unreachable from the origin. I found this surprisingly difficult to get used to. We can actually see it happen on a sheet of graph paper.

## 1.5. A crossing the impala cannot use

Allow jumps of length 2. Draw circles of radii 46 and 58. Here is a route between their collars, written as pairs of integer coordinates.

$$
(19,44),\ (19,46),\ (20,47),\ (20,49),\ (20,51),\ (20,53).
$$

All six points are Gaussian primes. Their consecutive squared distances are $4,2,4,4,4$. The first Gaussian norm is $2297$, between $46^2$ and $48^2$. The last is $3209$, between $56^2$ and $58^2$. We have answered the crossing question.

Now start at zero. Visit every prime within one jump. From each newly reached prime visit all its neighbours, until no new prime appears. In our octant this gives 92 primes. The farthest is $(17,42)$, with $N(17+42i)=2053<46^2$. We can check the stopping condition directly by trying all 12 nonzero integer steps of length at most 2 from each of the 92 primes and folding the destinations back into the octant (§4). Even the first point of the proposed route is out of reach.

![At $K=4$ the six squares cross from $I$ to $O$. The origin reaches 92 primes in this octant, all inside radius 46. The circle shows one jump from the farthest prime. The least squared distance from the reachable set to the highlighted path is $8>4$. Hollow dots show other primes through radius 58.](../figures/detached-example.svg){width=100%}

Let us see how little we have to change to get three quite different answers. Keep the jump length at 2.

| Radii | What happens |
|:------|:-------------|
| $35$ to $47$ | We can get from $(15,32)$ to $(17,42)$. This time the origin can reach the path. |
| $35$ to $48$ | Keep the same nine possible starts. Together they reach 34 primes. None gets as far as $48-2=46$. |
| $46$ to $58$ | The six points in the picture cross. We cannot get to them. |

At radius 47 the last landing at $\sqrt{2053}\simeq45.31$ is close enough to the outer circle. Move the circle out by one unit and we have a barrier. Move the *whole test* well past the barrier and we have a crossing again. In each of the three cases we can check the entire calculation, down to the reports that will be introduced in §3 (Appendix F). We shall return to the last case at a somewhat different scale, at radius $80\,000\,000$.

**Which mistake can we afford to make?** In [Remark 3.3 of the March draft](https://raw.githubusercontent.com/buildoak/gaussian-moat-cuda/a53ee9f17edcab31fc11314cf2b3bc2756651d42/research/2026-03-23-gpcto-methods.pdf#page=5) I got the word *conservative* precisely backwards. I said that missing connections would be conservative for proving disconnection.

Go back to the first row. There are 63 primes in the octant and 50 possible jumps, counting each pair once. Erase the jump from $(17,40)$ to $(17,42)$. I will even tell you where I have cheated. Try all nine starting points and take as many detours as you like. You can now reach 33 primes and none of them is in the outer collar. I have manufactured a barrier by rubbing out one line.

Give the impala back its jump and take the second row. This time let it land on one additional point, $(19,42)$. From $(17,42)$ go two to the right and two up. We are at $(19,44)$, the first prime of the six-point walk above. We have crossed. Unfortunately,
$$
19^2+42^2=2\,125=5^3\cdot17.
$$
Missing a connection can give us a false negative. Adding one can give us a false positive. **If we give the impala more places to land and it still cannot cross, we can trust the negative.** We will use precisely this observation in §6.6.

The general theorem gives an illuminating converse in terms of *width*. If a crossing exists, remove loops from it. It uses at most $B-1$ jumps. The first and last primes each lie at most $\sqrt K$ from the corresponding circle. Consequently the width $W$ must satisfy
$$
W\le \sqrt K+(B-1)\sqrt K+\sqrt K=(B+1)\sqrt K.
$$
Thus a sufficiently wide annulus anywhere will defeat even an impala allowed to choose its starting prime in $I$. The practical question is how to test one given annulus when $B$ is unavailable.

[^density]: [Tsuchimura, §2, p. 5](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf#page=7), gives the octant count $N(R)\sim R^2/(4\log R)$. Dividing by the sector's lattice-point estimate $\pi R^2/8$ gives density $2/(\pi\log R)$. At $R=80\,000\,000$, these leading estimates are $8.79\times10^{13}$ and $3.50\%$. They count all primes in the sector, not only those reachable from the origin, and are not exact counts.

[^impala]: An impala rather than a frog: a better long jumper, with adults capable of leaps up to 10 metres ([Zoo de La Palmyre](https://www.zoo-palmyre.fr/en/impala)). I have always wanted to tame an impala; teaching it to cross stepping stones seemed a good start.

[^origin]: The usual formulation asks for an infinite bounded-step sequence of distinct Gaussian primes, without fixing its starting point. The existence questions agree: enlarge the bound, if necessary, to include the first jump from the origin. Conversely, an unbounded origin component contains an infinite simple path because the graph has finite degree.
