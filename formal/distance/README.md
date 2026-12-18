# Could the impala have saved one more jump?

Suppose I give you my walk of 9,756 jumps and you give me one of 9,755.
You win. How do I show you that you cannot possibly have such a walk?

Give me permission to write a number next to each prime.

* At **every** possible start I have to write zero.
* At **every** possible finish I have to write at least 9,756.
* On a jump from one prime to another the number can go up by at most one.

You can now start wherever you like in the inner collar. After a hundred
jumps the number next to you is at most a hundred. To finish you need
at least 9,756 jumps. It makes no difference how often you go backwards.

I have to let you inspect the numbers on all the primes on the land we
agreed to use. That last part of the bargain matters quite a bit.

## Which land?

In [Appendix D.4](../../paper/main-appendix/appendix-d-additional-results.md#d4-why-a-negative-used-more-memory-than-a-positive)
we have 157 squares, each with a margin of six. Take the union of these
closed halos. Keep the part in the octant $0\le x\le y$ between radii
80,000,000 and 80,015,787, including the circles. The two collars are
six units wide. The impala can jump up to six units in any direction.

Now add square (26,201, 311,449) with its margin. Same circles,
same collars, same jump. Does this give the impala a better place
to start or finish? The nearest corner of the new halo is already
past radius 80,012,576. Its farthest corner is still short of
80,012,866. The whole halo fits between the two collars, so it gives
us neither a new start nor a new finish (`Distance.same_collars`).

Here are four of the numbers in the two drawings.

| Prime | 157 halos | 158 halos |
|:--|--:|--:|
| Start (6,703,874, 79,718,621) | 0 | 0 |
| X (6,707,576, 79,730,841) | 8,154 | 8,154 |
| Y (6,707,227, 79,731,368) | 8,907 | 8,331 |
| Finish (6,707,370, 79,734,161) | 10,332 | 9,756 |

![Two walks with a common stretch of land. The shortcut from X to Y uses a single extra tile.](../../paper/figures/two-routes.svg)

One more question. Keep the land fixed. How many jumps does it
take to get from X to Y? Subtract.
In the first drawing we need at least $8{,}907-8{,}154=753$ jumps. In the
second we need at least $8{,}331-8{,}154=177$. The [two walks](../splice/)
take exactly that many. We can pay for all four answers with the same
two drawings.

Why do I know in advance what numbers will be written at X and Y?
On a walk that finishes in exactly the advertised number of jumps, the
number has to go up by one **every time**. Lose one anywhere and we
will arrive at the finish with less than the required number.

Give the impala the whole octant of this annulus and it can get across
in 9,092 jumps. That walk already starts outside both drawings.

## Reproduce the checks

Use Python 3.10 or later and the complete Lean 4.22.0 toolchain,
including `leanc`. Run from the repository root. No GPU, third-party
Python packages or project build cache are needed.

```sh
python3 -B formal/distance/verify.py
```

This checks the lower bounds. Look for both lines.

```text
TileOp.Distance.check tiles=157 jumps=10332 result=true
TileOp.Distance.check tiles=158 jumps=9756 result=true
```

For the two lower bounds **and** a fresh proof of the two actual walks,
run the following command instead. The long part is checking primality
along the walks.

```sh
python3 -B formal/distance/verify.py --with-splice
```

Add `--save /tmp/impala-distance` to either command to keep the sources,
theorem audits, `labels.txt`, `distance-check` and `checks.txt` in a
new directory outside the checkout. The longer version also keeps
the generated splice proof in `walks/`. Without `--save` the script
uses a temporary directory.

### Try to cheat

Each line of `labels.txt` contains four decimal integers separated by spaces.
The first two are the coordinates. The last two are the codes for the old
and new drawing, respectively. A positive code is one more than the
number written next to the prime. Code zero, or a missing row, means
we left the point out. This lets us distinguish a starting prime from
a missing one.

For instance, find X. Its two codes are 8155. Replace the first one by
zero in a copy of the file. In the directory saved above run

```sh
./distance-check labels-edited.txt
```

The first check should fail and the second should still pass. Exit 0 means
both passed, 1 indicates a failed check and 2 reports a bad argument
or malformed input.

The replay script also runs six controls. It gives the start a nonzero
number, erases X, raises the number at X by two, asks for one too many
jumps in each drawing and tries to keep the old numbers after adding
the extra tile. It puts a tile containing the error first to save time.
`repeat_tile` proves why that gives the same answer.

## Where the work enters

[Python](verify.py) recovers the tile list from the 190 visits in the
[archived chain](../../paper/evidence/release/measurements/records.json).
It compares the corresponding 157 distinct grid coordinates with the
literal list in [Distance.lean](../TileOp/Distance.lean). It proposes
numbers by breadth-first search from all the starts at once. It stops
increasing the numbers at the claimed bound. An unreachable point
can also have that number.

How do we know I did not quietly remove a prime? The [Lean checker](Main.lean)
tests every lattice site of every clipped halo. At an omitted site
off the axes it asks for a proper common divisor of the norm and a
fixed small product, or for a failed base-two Fermat congruence.
It disallows omissions on the axes. A composite can be given a number.
That only adds constraints. For each numbered site the checker tries
all displacements of squared length at most 36. A single function gives
the code at a point, however many tiles contain it.

The Lean kernel checks `Distance.sound` for **any** supplied numbers.
Its conclusion covers every prime walk in the union with the required
collars, including different endpoints and repeated points.
`Distance.code_at` and `Distance.shortest_segment` prove the assertion
about the two meeting places. `Distance.outside_needed` shows that every
faster crossing in the enlarged union must use a point outside all the
old halos.

The two `true` values above are measurements made by compiled Lean. We
rely on the compiler, runtime and machine to evaluate the Boolean checks
faithfully. The kernel does not reduce those millions of tests.
[Splice.lean](Splice.lean) combines the two checks with the generated
walk proofs. It identifies the two lists of squares by equality.
Its theorems `crossing_lengths` and `from_X_to_Y` retain the two Boolean
results as explicit premises. The theorem `impossible` uses just the two
walks to prove that the last three controls must fail, whatever numbers
we write down. The printed population of proposed sites
is a diagnostic. This proof of distance does not require a census of primes.

## Can we check the divisions in the kernel as well?

[Start with five squares.](pages/) Two of them contain primes. You
can do the three divisions yourself. This second proof allows use
of the full halos, checks the four minima without any premises about
the execution of a checker, and gives the first arrival time at all
1,426 primes from Y to the finish on both drawings.
