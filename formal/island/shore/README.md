# How many jumps do you want?

![Four nearby primes. A single way in, and 41 ways of trying to get there in two shorter jumps.](../../../paper/figures/split.svg)

Let me start you at the blue prime U. Can you get to V with jumps
of length at most six? You may go anywhere in the plane.

[Try it.](../../../paper/evidence/split/) If you are checking the paper,
start with this example. You can do the whole calculation on squared
paper 17 by 17. We shall get to the drawing with five billion sites
in a minute.

## Turn round

The four green primes form a rectangle. The squared lengths of its
sides are 2 and 18. Even the diagonals cost only 20. Once we are at
any one of them we can get to all four.

Where could I go **from** any of the four? Be generous. Allow a jump
of squared length 40. Take the union of the four closed disks. There
are 203 lattice sites including the four primes. I can give you a
divisor for 198 of the norms.

That leaves one prime. It is U itself.

Of the four primes only V is within reach of U and we need the whole
allowance of 40. This rules out every route at six. It also tells us
which way every route must enter at $\sqrt{40}$, even if it starts
on the other side of the world. See `enter`, `no_entry` and `exactly`
in [Pebble.lean](Pebble.lean). If two jumps were all you wanted,
read `choices` and `all_composite` in the same file.

With Python 3.10 or later and Lean 4.22.0 on the path, from the root
of the repository

```sh
python3 -B formal/island/shore/run.py --four
```

## How did the impala get to U?

If you came here looking for the jump from **P** in Figure 28,
[here is the answer to that question](../tickets/). We had to
get to P first. We get to U by a completely different road.

Recall the mirror in §6.8. We can get to the prime $(0,66\,903\,163)$.
From there we tried to find a prime we could reach with ordinary
jumps, with a further jump of squared length 40 to a prime outside
the green drawing below. [The search](find.cpp) gave us
[these 1,605 jumps](exit.txt). The very last one went from U to V.

```sh
python3 -B formal/island/shore/run.py --mirror
```

Start on the mirror for this check. [Last.lean](Last.lean) gives
you the 1,604 ordinary jumps and the one we had to pay for separately.
The full check starts at $(40\,589,66\,869\,520)$ and follows the
longer crossing of §6.8 for 43,532 jumps. Another 91 take us to the
mirror. Now add the 1,605. The answer is 45,228 jumps.

Look at the coordinates again. We have been going back over our
own footsteps. At jump 1,217 from the mirror we are back at
$(1\,750,66\,901\,137)$, the very same prime we visited after
42,035 jumps on our original crossing. We can go straight on from
here. That leaves 387 ordinary jumps and one last jump. We get
there in **42,423**. We make no claim to have minimised this number.

In [Bridge.lean](Bridge.lean), `two_islands` gives the *least jump
allowance* between **any** two primes, one in each of the two
six-unit components. In `new_ground` we need not even name the
second prime. The first increase of the component of our starting
prime occurs at squared limit 40. We have found one way of leaving
it. There can be many others. The uniqueness is at the small end
of the jump.

## What if you have to start at zero?

Now we need the big drawing. Take a look at
[the original line](../../../verification/island/). The short CPU
check works directly on the colours it gives us. There is also a
[compiled Lean check](../). For the kernel I wanted to give the
computer less work to do at each square. I had to change the picture
a little.

Make two drawings, one on top of the other. The first shows where
the impala may take off. Colour those squares green. The second
is a sheet of paper covering all squares on which the impala could
possibly land from a green square. Allow **every** lattice jump
of length at most six. Here we have already folded the plane. We
need only consider landings with nonnegative first coordinate.

Give me a reason why every square on the sheet outside the green
cannot carry a prime. We are done. From a green prime we must land
on the sheet, and as we must land on a prime we must be back on
green.

| Drawing | Intervals | Sites |
| --- | ---: | ---: |
| Original colour | 829,875 | 5,391,421,281 |
| Green | 935,932 | 5,387,259,419 |
| Whole sheet | 937,421 | 5,404,264,416 |
| Sheet outside green | 1,873,353 | 17,004,997 |

Take column 1,473. Near our last jump the sheet reaches down to
66,900,093. The square immediately below is V. Compare `one_row`
with `off_the_page` in [Two.lean](Two.lean).

Twelve of the 17,004,997 squares are on the imaginary axis.
For nine of these the ordinate is in the wrong residue class.
For three we supply a proper divisor of the ordinate. Everywhere
else we supply one proper divisor of the norm. We need neither a
prime census nor a fast primality test.

### Where did the two drawings come from?

[propose.cpp](propose.cpp) reads the old line. First we look for
possible primes just outside the old drawing. Take out the squares
on the inside from which a jump might reach one of them. Of what
remains, keep the union of all the nine by nine squares that fit.
This saves a great many little intervals. Restore the deep interior
of the old drawing and every possible prime in it. Expand by the
jump disk to get the sheet. Colour green every square where the
whole jump disk will fit on that sheet.

All of this, including the very rough primality test used here, is
a way of **suggesting** an answer. If I lose a prime that matters,
the proof will fail.

### Check the big drawing

You will also need a C++17 compiler with unsigned 128-bit integers.
No GPU or Lake build is required. The two full checks below take
hours. Each needs a fresh output directory outside the repository.

```sh
python3 -B formal/island/shore/run.py --boundary --out /tmp/boundary
python3 -B formal/island/shore/run.py --out /tmp/island
```

The second includes the first. It also runs the search from the
mirror again. Omit `--out` for temporary files. Add `--sources` to
generate and read back the input without checking a proof.

* In [Shore.lean](Shore.lean), `Good` says what we have to prove in
  each column. The [geometry](../../enclosure/Dilation.lean) checks
  whole intervals at once. [Axis.lean](Axis.lean) takes care of
  column zero. The other columns use
  [Defence.lean](../../enclosure/Defence.lean).
* [Land.lean](Land.lean) proves that the component of our starting
  prime is finite and unreachable from zero. In [Pairs.lean](Pairs.lean)
  two more columns give the two negative answers in §6.18.
* [Across.lean](Across.lean) puts the 62,636 distinct primes of the
  longer crossing in that component. `at_least` counts the two short
  branches as well as the reflection. We get at least 125,513 primes.
  The count of 215,967,229 in §6.8 still belongs to the enumeration.
* [Two.lean](Two.lean) puts the two ends of our last jump together.
  At six, **neither** can be reached from zero. At $\sqrt{40}$ they
  can reach each other. This last statement says nothing about
  getting to either one from zero at the new limit.

For each run we generate ordinary Lean source. The driver reads the
coordinates, intervals and divisors back, builds the full import
closure with `--trust=0` and audits the axiom dependencies of all
named theorems. The kernel does not have to take the word of the
C++ program about any one of the divisions.

### The two pairs of §6.18

If you also ran [the four local walks](../../adjacent/) with
`--with-tip --save /tmp/neighbours` and kept the boundary as above,
you can combine those proofs. From the repository root

```sh
cd formal
LEAN_PATH=/tmp/neighbours:/tmp/boundary lake env lean --trust=0 -j1 island/shore/Joined.lean
```

In [Joined.lean](Joined.lean), `two_components` needs no more input.
The theorem `order` still asks you for the walk from $1+i$ to
Tinsman's endpoint. Checking a boundary is not a way of getting
the impala there.
