# How many letters should I have received?

A video card has just told me that it has done 2,689,814,835 jobs. How
would you check the last three digits? You need the two radii and a
grid of side 256. We are going to count **corners**.

![The same ten squares counted first by their corners and then by their contents](../../paper/figures/ten.svg)

Try it on the little ring, radii 11 and 12, side two. For each of
the 20 grid corners in our octant of the outer disk issue one job to
the square which starts there. For each of the 17 corners strictly
inside the inner circle cancel the job of the square which ends there.

I cancelled six jobs I hadn't issued. The vertical axis can't be the
right edge of one of my squares. And I missed a square entirely. Its
only point in the octant is its top left corner at (8,8). That gives
me 20 − 17 + 6 + 1 = 10.

How did the blue square get in? Its bottom left corner qualifies for
the first count. Its top right escapes the second. Start at the bottom
left and walk up and then to the right in unit steps. You cannot go
from a radius less than 11 to a radius greater than 12 in one step.
I need a lattice point in the ring. I don't need a corner in the ring.

[Twelve.lean](Twelve.lean) has the picture. In [Corners.lean](Corners.lean)
read `occupied`, `prefix_count` and `count`. The general count uses
positive integer radii $r<R$ and positive integer side $S$. There is no
jump length in it. In units of one tile, count corners with squared
distance at most $\lfloor R^2/S^2\rfloor$ and
$\lfloor(r^2-1)/S^2\rfloor$ respectively. [Circle.lean](Circle.lean)
checks the two sums in pieces by following the top of the disk.

From the repository root use Lean 4.22.0 and Python 3.10 or later.
No packages, network access or GPU are needed.

~~~sh
python3 -B formal/corners/run.py --small
python3 -B formal/corners/run.py --timing
python3 -B formal/corners/run.py
python3 -B formal/corners/run.py --all
~~~

Choose one line. The first gives the little examples, including 28
letters for radii 35 and 47 and the first 259 jobs in the question
below. The second adds the five matched pairs from Table 6.2. The third
also gives the count for the big K40 run in Appendix C.4.

$$
4{,}383{,}073{,}341{,}249 - 4{,}380{,}386{,}866{,}982
 + 3{,}339{,}844 + 724 = 2{,}689{,}814{,}835.
$$

The fourth covers all 25 geometries in the 38 rows of
[runs.csv](../../paper/evidence/runs.csv). To inspect the generated
sources, add `--out` followed by a new directory outside the repository.
Look at `Ledger.lean`. Adding `--sources` as well stops **before** the
kernel check. The coordinate replays below accept the same options.

## And how many did I open?

Take the K40 pair at 60,000,000. The saved record of the early exit
gives us a column count of two. The first two columns have 130 and 129 jobs.
In [Early.lean](Early.lean), `axis_only` identifies the single lattice
site responsible for the extra square at the top of the first column.
The six extra units **around** each square enter only after we have
given out the jobs.

[Chunks.lean](Chunks.lean) checks the second count. With a budget of
200,000 jobs the longest batch of whole columns we can start with is
1,550 columns. They take 199,958 letters. At 1,551 we would need
200,087. Read `early40` in `Ledger.lean`. The same test of maximality
works on each intervening batch when the answer comes later.

The number of columns read is an **input** to this calculation.
For the 60,000,000 example we can do better.

## How far have I paid for?

~~~sh
python3 -B formal/corners/join.py --last
~~~

After $n>0$ complete columns, with exact reports, the bit answers the
crossing question with the extra restriction $x\le nS+\lfloor\sqrt K\rfloor$
in the octant. See `scan_corridor_iff` in [Columns.lean](Columns.lean).
Both endpoints of a jump may lie to the right of the last seam. Try
drawing this case before reading `beyond`. The point that gives us a
square on the seam needn't be prime.

Put $K=4$, $S=5$ and take the ring from 41 to 53. We have **eight**
columns, but after seven we have already checked through $x=37$. The
entire octant fits. [LastColumn.lean](LastColumn.lean) proves a negative
there, including the fact that the eighth column really contains a job.
For our production audits we still require the whole schedule.

## Did we really need the second column?

![A belt of 4,112 lattice sites with just one prime in it](../../paper/figures/belt.svg)

At $K=40$, $S=256$, the first column takes us to 262. Two take us to
518. For the ring from 60,000,000 to 60,032,768 we need exactly 450.
In fact every crossing with $x\le450$ has three prescribed consecutive
landings. [Here are the two jumps](../../paper/evidence/columns/).

~~~sh
python3 -B formal/corners/crossing.py
python3 -B formal/corners/crossing.py --narrow
python3 -B formal/corners/step49.py
python3 -B formal/corners/join.py
~~~

* The first command checks 8,415 jumps. The impala touches $x=510$ twice.
  See [At510](At510.lean).
* The second checks 8,426 jumps, reaching $x=450$ just once.
  See [At450](At450.lean). The two modules use the same name in separate
  builds. For either walk we check the collars, each landing by recursive
  Lucas certificates and each jump. For the shortest **crossing** lengths
  we have [a separate search](../../paper/evidence/columns/columns.cpp)
  and [a proof that we can do no better](eight/).
* The third checks the shortest **detour** from P to Q with Z forbidden,
  even on the whole plane. It needs neither long walk. Read `lower`,
  `number`, `sites` and `jump30` in [Step49.lean](Step49.lean).
* The last command checks the second and third parts together with
  Corollary 4.11 and the proof of necessity. In [Fence.lean](Fence.lean)
  and [Erased.lean](Erased.lean) the theorem called `forced` applies
  to walks of arbitrary length. [Tight](Tight.lean) gives 450,
  [TwoColumns](TwoColumns.lean) gives the first positive answer for
  every exact family of reports and [OneFurther](OneFurther.lean)
  gives 497 after erasing Z.

Both timing records still say `REJECT`. A proof about what the first
two columns of correct reports must tell us cannot recover the bytes
read by that particular program. Nor does it give us a way of getting
to the start of the crossing from zero.

## Can I see all 307,200 walks?

[Pick a pixel](../../paper/evidence/columns/index.html). Erase Z, move
the red line to 497, and ask for the screen.

![Each of 640 ways into U works with each of the 480 finishes from V](../../paper/figures/forty-nine.svg)

I have a choice of 640 ways of making the first 29 jumps and a choice
of 480 ways of making the last 19. In between I have no choice at all.
Read the first half backwards from U and the second forwards from V,
trying neighbours in increasing order of $x$, breaking ties by $y$.
[The little program](../../paper/evidence/columns/screen.mjs) puts
one approach in each column of pixels and one finish in each row.

On move 28 you can tell which of two primes you'll be on from the
column alone. On move 31 you can tell which of three from the row
alone. Try guessing the picture on the screen a move earlier.

Why did I get two stripes of different widths? The two ways of
coming into U have 384 and 256 histories. The three ways out of V
have 240, 144 and 96 possible endings. See `bands` in
[Step49Screen.lean](Step49Screen.lean), checked by either of the
last two commands. `shows` gives you a shortest walk for every
pixel, `find_pixel` gives you a pixel for every shortest walk and
`unique` says you can't have two pixels for the same walk. Number
both from zero, starting at the top left.

## Where do those 47 jumps go?

Move the start back to A and the finish on to B. This time we have
a choice about how early to leave the old road.

| Point | Real part | Imaginary part |
| --- | ---: | ---: |
| A | 444 | 60,010,405 |
| B | 442 | 60,010,533 |
| Z | 450 | 60,010,451 |
| U | 497 | 60,010,428 |
| V | 497 | 60,010,432 |
| D | 455 | 60,010,478 |

Give me any Gaussian primes in the plane. From A to B we need 34
jumps. At jump 15 we are at Z. There are 48 ways of getting there.
The next jump takes us to $(449,60\,010\,454)$. Then we can pick any
one of 1,616 ways of finishing. That makes 77,568 shortest walks.

Take Z away. Now the seventeenth jump goes from U to V, the very
same jump we had to make on the detour between P and Q. We have
20 ways of getting to U and 160 ways of finishing from V. There
are 3,200 shortest walks. Each one takes 42 jumps. We paid eight
extra jumps for the missing prime. For the two fixed ends P and Q
immediately beside Z, we paid 47.

Pick a shortest walk uniformly. What are the chances of visiting D? Before
erasing Z we get 192 approaches of 22 jumps each, followed by
four choices of finish. Exactly **one in 101**. With Z gone we
visit D on jump 30 on every shortest walk.

[Counter.lean](Counter.lean) asks both questions. `withZ` and
`withoutZ` give the lower bounds in the whole plane. `land34` and
`land42` check the ring and the octant for every shortest walk.
All the old ones have $x\le459$ and all the new ones $x\le497$.
The statements `all34` and `all42` give the counts with $x\le518$.
They concern the piece from A to B. To draw a conclusion about
all crossings of the two columns we need to know whether any
shortest crossing can avoid A or B.

Run `python3 -B formal/corners/counter.py` from the repository root.
The generator uses the argument and the arithmetic checks for the
49-jump detour with new endpoints and new sheets. Lean checks each
instance and the explicit statements for A and B.

The answer for the entire crossing is in [eight/](eight/).
You can [try every old middle](../../paper/evidence/columns/reunion/).
