# Give me the coordinates

The impala claims to have crossed the annulus. How much of my code do
you have to trust?

Here are its first two jumps in the [calibration path](../../paper/evidence/witnesses/k36-r80000000-w15782.json).

```text
 (6703874, 79718621)
 (6703871, 79718626)
 (6703870, 79718631)
```

Three units left and five up. Squared length 34, so we are within the
limit of 36. Then one left and five up. Squared length 26. Easy enough.

There is a slight inconvenience. Is the first dot a Gaussian prime?
Both coordinates are nonzero, so this comes down to the primality of

$$
N = 6{,}703{,}874^2 + 79{,}718{,}621^2 = 6{,}400{,}000{,}460{,}749{,}517.
$$

And after that one we still have 10,331 dots to go.

## Try the short walk first

The three dots above already cross a much thinner shell. Leave the inner
radius at 80,000,000 and put the outer one at 80,000,018. The first dot
lies within six of the inner circle and the third within six of the outer
circle. This is a statement about the graph. Such a thin shell is outside
the production grid's supported widths.

Run the small tests from the repository root with Python 3.9+ and the Lean
toolchain pinned in [lean-toolchain](../lean-toolchain). There are no Python
packages to install.

```sh
cd formal
python3 -B paths/test_verify.py -v
```

One test checks the three points. Others check the six-point crossing at
$K=4$ and a path through an axis prime. Try replacing the middle point
$(19,46)$ of a two-jump stretch $(19,44),(19,46),(20,47)$ with $(20,45)$.
Both new jumps are legal. But $20^2+45^2=2425$, and Lean rejects the
altered walk. Other tests change the distance, join, step count, collars,
primality evidence and position in the list separately.

## Check the two historical walks

From `formal/`, run each proof separately. These are substantial CPU jobs.
Allow tens of minutes or more per command on a laptop. Some of the
longer December walks below can take several hours.

```sh
python3 -B paths/verify.py calibration --count --cut
python3 -B paths/verify.py appendix --count
```

| Name | Inner radius | Outer radius | Points | Jumps | Pieces |
| --- | ---: | ---: | ---: | ---: | ---: |
| [calibration](../../paper/evidence/witnesses/k36-r80000000-w15782.json) | 80,000,000 | 80,015,782 | 10,332 | 10,331 | 41 |
| [appendix](../../paper/evidence/witnesses/k36-r73339843-w32768.json) | 73,339,843 | 73,372,611 | 30,340 | 30,339 | 119 |

Each command starts with the saved JSON and its SHA-256. For a compressed
release witness you can pass the full `path_sha256` from the release
measurements instead of a name. This digest is over the decompressed bytes.
To inspect every generated theorem, add `--save` followed by a **new**
directory outside the repository. Otherwise the generated files live only
for the duration of the check.

The two rows describe the original files. There is one more jump in the
December check. I want to show you this one in full.

## What if the impala jumps once more?

Take the **last** point in the calibration file. Subtract one from its
first coordinate. Add five to the second.

```text
 (6707371, 79734156)
 (6707370, 79734161)
```

Squared length 26. The new point is prime. Where did we land?

$$
80{,}015{,}781^2 < 6{,}402{,}525{,}242{,}690{,}821 < 80{,}015{,}782^2.
$$

We are still **inside the old annulus**. Yet we have just bought five
more units of width. How?

To cross we only have to get within six of the outer circle. Put that
circle at radius 80,015,787. The new point is close enough. Move it one
more unit, to 80,015,788, and the same point falls short.

Could I have picked a better last jump? There are 112 possible nonzero
lattice displacements. From the old endpoint exactly one gets far enough
for the wider collar. Go straight up by six. Now look at the norm.

$$
6{,}707{,}371^2+79{,}734{,}162^2
=6{,}402{,}525{,}415{,}573{,}885
=5\cdot1{,}280{,}505{,}083{,}114{,}777.
$$

That last digit is a problem.

There is another catch. Stand on the new prime and check all 112 jumps
again. The only one that lands on a Gaussian prime takes you right back
to the old endpoint. [WalkExtension.lean](../TileOp/WalkExtension.lean)
proves both facts. For the second one, it checks proper divisors at the
other 111 lattice sites.

So **15,787 is the exact limit for one extra jump from that particular
endpoint**. A path could turn earlier. It could start somewhere else
altogether. Ruling those out is where the full scan comes in.

The five December paths for widths 15,783 through 15,787 all contain
exactly these same 10,333 coordinates in the same order. Only one proof
of their jumps and primality is needed.

### How far does the conclusion go?

* The generated `Longer.lean` appends the jump to the original walk.
  `same_vector` keeps every coordinate. `wider` proves a crossing at
  width 15,787. `through` proves a crossing at every integer width from
  13 to 15,787 with the same inner radius, by shortening the path as
  necessary. These are graph statements.
* `--cut` adds a separate theorem in `Cut.lean`. **If** the complete
  mathematical scan at 15,788 is negative, then 15,787 is the last
  crossing width among all integer widths above 12 at this fixed inner
  radius. Any wider crossing could be shortened to one at 15,788.
  [WalkThreshold.lean](../TileOp/WalkThreshold.lean) specifies the
  hypothesis precisely. The program proves the implication. It does
  not verify the negative GPU computation.

### How many tiles should there have been?

At width 15,788 the detector [reported](../../paper/evidence/release/measurements/runs.csv)
`MOAT`. Its counters agree on 15,450,740 tiles produced and ingested.
The CPU check regenerated a sample of 512. Here is a separate question
we can settle all the way to the last tile.

```sh
python3 -B paths/verify_grid.py
```

Imagine a vertical stack of tiles. Give me the bottom and top active
rows. I can check those two and the ones immediately outside them.
[Contiguity](../TileOp/Grid.lean) takes care of every row in between.

What is the test for a tile? Clip the square to the octant. If nothing
remains, discard it. The lowest corner has to be inside or on the outer
circle and the highest one outside or on the inner circle. Now walk
from the low corner straight up and then right to the high one. The
squared radius can only increase. A unit step cannot skip
the whole annulus between distinct integer radii.
[WalkGrid.lean](../TileOp/WalkGrid.lean) proves this with integers.

The script uses three bits per column to suggest how the two rows moved
from the previous column. Lean checks the endpoints at **all 221,015
columns** and adds the heights. It gets 15,450,740. The short tests also
rebuild the table of row numbers and offsets and match its digest to
the profile. To certify the negative result we would still need to
verify what the tiles returned.

The SHA-256 of the generated `TileCount.lean` is
`d1ec342b4d51a03afa2da118eaf788bfc36d1b85c65646064d3d487b32ea721e`.
Use `--save` with a new directory if you want to inspect it.

## Start at the other end

We now have a very particular point, $(6{,}707{,}370,79{,}734{,}161)$.
Suppose we start there and search **backwards** for the inner collar,
using an ordinary search through prime neighbours. Would we retrace
the same path?

Run these from `formal/` to check the two
[independent walks](../../verification/direct-walk/).

```sh
python3 -B paths/verify.py direct-calibration --count
python3 -B paths/verify.py direct-lower --count
```

The first walk has 9,093 points. The extended archive has 10,333.
Reading both from the inner collar outwards, they start at different
points and agree on the last 221, right down to the order of the jumps.

Why does this last point deserve so much attention? Suppose its squared
norm is $M$. Put the outer circle at $\sqrt{M}+6$. The point is exactly
on the inner edge of the outer collar. We can check that the impala gets
there even when the radius falls between two integers.

| Walk | Inner radius $r$ | Final squared norm $M$ | Attained width $\sqrt{M}+6-r$, approximately |
| --- | ---: | ---: | ---: |
| [direct-calibration](../../verification/direct-walk/calibration.json) | 80,000,000 | 6,402,525,242,690,821 | 15,787.210276395 |
| [direct-lower](../../verification/direct-walk/lower.json) | 72,739,560 | 5,295,808,621,046,761 | 32,752.690435208 |

The generated `Endpoint.lean` proves `at_limit` and `through_limit` from
the coordinates alone. [Sharp.lean](../TileOp/Sharp.lean) gives the
statements used by both walks. The comparisons are exact. We compare
the radii by their rational upper bounds, so neither decimal in this
table goes into the crossing proof. If you want to check the rounding,
`High.decimal` and `Lower.decimal` in the same file bound the radii
between consecutive multiples of $10^{-12}$ using integer squares.

To call either width the **largest**, we also need the upper bound on
all points reachable from the inner collar. There is a separate
[CPU computation](../../verification/direct-annulus/) for that side.
It searches a larger graph that keeps all genuine primes and can admit
extra points. If even that graph cannot get beyond $M$, the prime graph
cannot either. The generated theorems `exact_real` and `exact_integer`
take that bound as an explicit hypothesis. A file reporting the bound
does not establish it in Lean.

At 80,000,000 we now have two ways to ask the upper-bound question.
`Cut.lean` uses a negative on the prime graph at width 15,788.
`Endpoint.lean` uses the maximum reached in the larger graph out to
width 15,790. Each theorem states its own premise.

## The first integer radius beyond the reported endpoint

Here is a different way of seeing why a crossing and an escape from
zero are two different questions.

[Tinsman's Table 3](https://doi.org/10.20944/preprints202612.0779.v1)
gives $(58{,}086{,}090,33{,}129{,}139)$ for $K=36$. Take the first
integer radius beyond this point, 66,869,528. Start a new impala in the
inner collar there. Can it cross a shell of width 32,768? How about
twice that?

```sh
python3 -B paths/verify.py a3952f22de7cd0d5a42427bb5037976f2b9f9cdc85529c8c1754ffbca2842146 --count
python3 -B paths/verify.py 85c874da5c9fa858aa7765d1335bc46bb5694134ff5b63be66b8ff390b389779 --count
```

Both [December walks](../../paper/evidence/release/measurements/runs.csv)
start at $(40{,}589,66{,}869{,}520)$. They agree for
**42,878 points**. Here is the moment they split.

```text
width 32,768    (892,66902183) → (893,66902188) → (889,66902190)
width 65,536    (892,66902183) → (888,66902183) → (883,66902180)
```

On the shorter crossing the next jump takes us one right and five up.
On the longer one we jump four left. Then five more left and three
down. To get farther out our impala starts by going **inwards**.
The two tails never meet again. The short tests compare the saved
coordinates directly.

The two crossing proofs use only the saved points. We can ask whether
the impala could get to the first point from zero without taking any
position on the reported upper bound either.

## Did we visit 10,333 different primes?

The impala could spend the whole day jumping between the same two dots.
Counting jumps alone tells us very little about the size of its component.

With `--count`, give every listed point a position, starting at zero.
Now hide the coordinates and ask for the position using just the squared
norm. If one function answers correctly at **every** step, the same point
cannot have occurred twice. It would need two different answers.

The lookup in `Positions.lean` is a binary tree. It can give complete
nonsense on norms we never visit. [WalkDistinct.lean](../TileOp/WalkDistinct.lean)
proves why this works. `Count.lean` checks the answers. In the extension,
the new point has only one neighbour. Had we landed there earlier, we
would already have visited the old endpoint twice.

Thus the extended walk exhibits **10,333 distinct sites** in one component.
The appendix gives **30,340**. The two walks just outside the reported
endpoint contain **42,908** and **62,636** distinct sites respectively.
None of these counts assumes a starting point at zero.

## Why subtract one?

Take the longer of the last two walks and stop after jump 43,532.
We are at $(310,66{,}903{,}267)$. Here is a
[branch](../../verification/island/axis-branch.json) from that point.
It gets us all the way to the imaginary axis.

```sh
python3 -B paths/verify_axis.py
```

This command checks two short proofs. Start with the one in
`ToAxis.lean`. The last two points are
$(1,66{,}903{,}160)$ and $(0,66{,}903{,}163)$. We change the primality
test on that last jump. On the axis the number we need to prove prime
is 66,903,163 itself. Its remainder upon division by four is three.

We can keep the other ending too. Remember the point where the two
walks split? In the shorter file there are thirty more jumps from
there. `ToFork.lean` checks those thirty. The two branches contribute
$91 + 30$ distinct sites beyond the 62,636 on the main walk.

What happens if we reflect the entire drawing in this axis? Every
jump still works. Every prime is still a prime. This time we know
where the two drawings touch. They have **one** point in common,
the prime on the axis.

$$
2(62{,}636+91+30)-1 = 125{,}513.
$$

The 65,536-wide walk's `--count` command checks both junctions, extends the
index test to the 121 additional sites and checks that no other site
is on the axis. The resulting `Reflection.lean` uses
[WalkFork.lean](../TileOp/WalkFork.lean) to put all 125,513 distinct
Gaussian primes in one component. The proof of `reflected` requires
no upper bound. Any uniform bound, if one exists, must be at least
that large. This argument stops at a lower bound. Counting every member
requires a separate [census](../TileOp/IslandCount.lean).

## Can I round the jump down to six?

Try it on two little primes, $(2,3)$ and $(4,9)$. Their norms are 13
and 97. Draw circles of radii 3 and 16. The impala gets one jump.

Two to the right and six up. Squared length **40**. We have changed
$K$, so we can make this jump. But do we get close enough to the
outer circle?

$$
\sqrt{97}+6 < 16 < \sqrt{97}+\sqrt{40} < 17.
$$

If I drop the fractional part of the jump when checking the collar,
I lose a perfectly good crossing. In `test_irrational_jump` we take
exactly these two points. Lean accepts the crossing at 16. Move the
circle to 17 and the collar test fails. Put it back at 16 and change
$K$ to 36. Lean can now reject the jump itself before it even gets
to the collars.

How often do we use those extra jumps in an actual search? Open the
[long walk](../../verification/direct-walk/k40.json). Here is jump 7.

```text
(599521906, 609588829)
(599521908, 609588835)
```

Of the 162,855 jumps, **38,672** have squared length 40.
Reading from the inner circle outwards, 58,061 of the jumps
take us closer to zero. These two groups can overlap. The little
counter in [StepCounts.lean](StepCounts.lean) starts at the first
prime with both totals at zero. In the generated file `Steps.lean`
we check the totals after each piece and then join the pieces.

```sh
python3 -B paths/verify.py direct-k40 --count
```

Allow several hours. Each of the 162,856 points gets a primality proof.
The last one has squared norm $M=731{,}341{,}114{,}997{,}289{,}961$. So how
wide a shell can this walk cross?

$$
\sqrt{M}+\sqrt{40}-855{,}000{,}001 \approx 184{,}847.915494815.
$$

For an integer outer radius $R$, put $D=R^2-M-40$. We are within reach
if $D \le 0$ or $D^2 \le 160M$. This is just the test
$R\le\sqrt{M}+\sqrt{40}$ with both square roots taken out.
Check the sign first. Squaring a negative number can make a true
inequality look false.

[Sharp40.lean](../TileOp/Sharp40.lean) handles the real radius too.
The theorem `decimal` places this width strictly between 184,847.915494814941
and 184,847.915494814942.
The exact expression and every smaller width with disjoint collars
admit a crossing. In particular that gives us all integer widths from
13 to 184,847. The converses in `exact_integer` and `exact_real`
need the independent upper bound `Radius.Forty.Wide`.

The whole walk lies outside the radius of $(825{,}296{,}609,125{,}815{,}370)$
in [Tinsman’s Table 3](https://doi.org/10.20944/preprints202612.0779.v1).
That comparison alone is arithmetic. To deduce that an impala starting
at $1+i$ cannot get to any of these dots, `under_reported40` takes
his upper bound as a hypothesis.

## How many different last dots?

Look at the last twenty jumps of the long walk. At jump 162,835
we are at $F=(599{,}595{,}626,609{,}775{,}445)$. If we follow the file,
we finish at $T$. But put your finger on $F$ and stop reading.
Can we get to the same collar some other way?

Keep **all** the jumps up to $F$. Add the first 23 from the
[short file](../../verification/direct-walk/last-metre.json). We are at
$G$. From here the file offers two endings. Pick twelve more jumps and
you get to $U$. Pick six and you get to $V$.

| Finish | Final point | Width | Jumps | Of squared length 40 | Inward |
| --- | --- | ---: | ---: | ---: | ---: |
| $T$ | (599595644, 609775515) | 184,847 | 162,855 | 38,672 | 58,061 |
| $U$ | (599595685, 609775474) | 184,847 | 162,870 | 38,676 | 58,068 |
| $V$ | (599595700, 609775459) | 184,847 | 162,864 | 38,674 | 58,065 |
| $D$ | (599595692, 609775465) | 184,845 | 162,866 | 38,675 | 58,066 |

Every one of the first three works at width **184,847**. Now go back
to the first walk. It ends $P \to A \to B \to T$. We could have
taken $P \to A \to C \to T$ instead.

What if I forbid just the jump $P \to A$? Can you still get to $T$
from the inner collar?

No. The four primes $A,B,C,T$ have
[exactly one way in](../TileOp/LastFour.lean).

Can you still cross the shell? Yes. The walks to $U$ and $V$ avoid
all four primes. They even avoid $P$.

What about the fourth row? Stop **one jump** before $V$. Instead of
taking that last jump, take [three others](../../verification/direct-walk/last_metre.py).
We land on $D$. Bring the outer circle in by two units and now all
four points work. You can even move that circle back out to
$\sqrt{N(D)}+\sqrt{40}$ and keep all four.

The same command checks each ending. `Exit.lean` takes the first
19 jumps of the final piece, exactly up to $F$. It uses
[LastMetre.lean](../TileOp/LastMetre.lean) for the two tails to $U$
and $V$. `FinalCount.lean` also checks that the earlier walk still
fits inside the smaller circle. [LastThree.lean](../TileOp/LastThree.lean)
gives the fourth ending.

How many different primes have we seen? Of the 35 jumps from $F$ to
$U$ and 29 from $F$ to $V$, the first 23 coincide. The two branches add
41 points. One more prime, $C$, is a jump from $T$ and appears on none
of these walks. We have reached

$$
162{,}856 + 35 + 29 - 23 + 1 = 162{,}898.
$$

Add three from the last turn towards $D$. That gives us at least
**162,901 distinct Gaussian primes** in the component of the starting
prime.

There is a fun little trick here. Ask the lookup table for the
position of $U$ on the original walk. It tells us 162,854.
Open the file at that index, counting from zero. That is $B$!

How is a wrong answer useful? We checked that the table gives the
right answer on **every dot in the original walk**. In particular
the first 162,817 dots give answers from 0 to 162,816. So $U$
cannot be among them. That leaves us just one short piece to
compare directly. We can do this for every new dot using the
same table. [FinalPiece.lean](FinalPiece.lean) proves the argument.

None of these positive statements requires a completed scan. To rule
out other possible finishes we would need an upper bound.

## What's inside

The prime $N$ above is a good place to start. We have

$$
N-1=2^2\cdot61\cdot622123\cdot42161293.
$$

Take $a=2$. Check that $a^{N-1}$ leaves remainder 1 modulo $N$.
Then divide the exponent by each distinct prime factor on the right in
turn. None of these four powers leaves remainder 1. So the powers of $a$
have period exactly $N-1$ modulo $N$. There are $N-1$ distinct invertible
residues. That leaves room only for zero outside them. A proper divisor
greater than one would give another noninvertible residue.

This is the Lucas primality test. The same argument checks the smaller
primes on the right, recursively down to 2. Lean proves the criterion
in [PrimeCertificate.lean](../TileOp/PrimeCertificate.lean). Python finds
the factors and proposes bases. A wrong proposal cannot establish a theorem.
The prime generation routine in the CUDA code is never called.

Now open a generated `Piece0.lean`. The list `xs0` gives the landing
sites in order. The first site is a separate argument. At most 256 jumps
go into one piece, a convenience for checking long lists. Neighbouring
pieces share exactly the join that the next proof needs. The end
coordinate of the first has to be the start coordinate of the second.
The operation [Checked.append](../TileOp/Walk.lean) joins them without
counting this point twice.

`Crossing.lean` puts these proofs together.

* `TileOp.PaperRoute.route` gives a walk with the stated first and last
  point, jump count and list of landings. Each point is a Gaussian prime
  in the closed annular octant. Each jump is nonzero and its squared
  length is at most $K$. A walk may revisit a point.
* `TileOp.PaperRoute.span` adds the two radial collar tests and proves
  `Radial.Crosses GPrime K ri ro` for the full annulus.

Both conclusions have no hypotheses about a detector run. The Python
reader, byte hashes and conversion of JSON to Lean literals are outside
the kernel. The mathematical statements concern those explicit literals.
The commands compile every generated module with `--trust=0`, treat Lean
warnings as errors, and check the printed axiom lists of the conclusions
against `propext`, `Classical.choice` and `Quot.sound`.

### Which bytes did we check?

[checked.csv](checked.csv) records the command arguments, input digest,
coordinate digest and digest of the generated source manifest. The
manifest itself is `SHA256SUMS` in the directory written by `--save`.
It covers the generated Lean files, in checking order. The imported
library is the source in [TileOp](../TileOp) at this revision.

The coordinate digest uses ASCII decimal pairs `a,b`, one per line, with
a final newline. The generator reads those coordinates back from the Lean
lists and compares them with the input. The short tests also check the
release files against the recorded digests. For rows marked `same_vector`
they compare every point against the historical calibration walk plus the
one jump above. You can check the shared proof once.

## Can it get to the first dot?

The crossing starts in the inner collar. Could an impala starting at zero
reach **any** of the listed points? If it could, it could also reach the
first one simply by following the jumps backwards.

For the two walks at 66,869,528 we can start with the dot itself,
$(40{,}589,66{,}869{,}520)$. Fold the plane into the octant and draw
a [closed outline](../../verification/island/) containing that point
and leaving $1+i$ outside. What do we have to check?

Imagine a jump across the outline. On at least one end we must be
able to rule out a Gaussian prime. Check every possible such jump.
If the check passes, a path from $1+i$ would need an impossible first
jump across the outline. There is no need to classify every dot in
the interior.

[Island.lean](../TileOp/Island.lean) gives this argument. The generated
`Isolation.lean` applies it to the two walks. Under the explicit premise
`Island.Outline.Checked columns`, the theorem `under_cut` rules out
every listed point. `all_orientations_under_cut` also rules out every
reflection and rotation of each one. The
[contour replay](../../verification/island/check_cut.cpp) is separate.
Its [report](../../verification/island/checked.json) gives 27,390,657
site tests. Lean does not run that replay.

There is one more conclusion under exactly the same premise.
`finite_island` in `Reflection.lean` gives a finite list covering the
whole component, proves that none of its members can be reached from
zero or $1+i$, and exhibits at least 125,513 distinct sites in it.

The optional conclusions in `Separation.lean` keep two other
hypotheses separate.
[WalkSeparation.lean](../TileOp/WalkSeparation.lean) proves each implication.

* **Under the lower K36 scan's full mathematical contract**, a negative at
  radii 72,739,560 and 72,772,328 confines origin reach strictly below
  72,772,322. Both historical walks begin farther out. No point of either is then
  reachable from zero or from $1+i$.
* **Under the upper-bound part of [Tinsman's Table 3](https://doi.org/10.20944/preprints202612.0779.v1)**,
  no point reachable from $1+i$ has a greater squared norm than
  $(58{,}086{,}090,33{,}129{,}139)$. The next integer radius is
  66,869,528. The same conclusion then holds for walks starting at
  this inner radius or farther out.

Checking the crossing supplies neither upper bound. You can discard both
hypotheses and the crossing proof stands.
