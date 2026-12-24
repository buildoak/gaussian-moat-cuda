# Where did we get the impala from?

Put your finger on $(3\,587\,889,24\,023\,000)$. It is a very nice Gaussian prime. I have no trouble telling you where to go from it. How are you going to get there in the first place?

I took this destination and a second one from [John Tinsman, Table 3](https://doi.org/10.20944/preprints202612.0779.v1), with the coordinates exchanged. I wanted to try the trips myself. In the files here each byte tells you where to put your finger next, starting at $(1,1)$. We used no part of his paths. We borrow the answers to decide which primes to look for.

| Jump limit | Where we are going | Jumps from $1+i$ | Of which towards zero | Longest uninterrupted run towards zero |
|---|---|---:|---:|---:|
| $\sqrt{34}$ | $(3\,587\,889,24\,023\,000)$ | [10,489,765](k34.steps.gz) | 2,017,100 | 111 |
| $6$ | $(33\,129\,139,58\,086\,090)$ | [29,341,098](k36.steps.gz) | 6,200,722 | 125 |

## Do the answers meet?

In this directory, try `python3 -B meeting.py` with Python 3.10 or later. We have given the impala a very generous head start. It can begin on **any** prime in the inner collar. We have even allowed it a few composite landing sites. The [search at 34](../../paper/evidence/supplement/sweeps/tip34.json) and the [one at 36](../../paper/evidence/supplement/sweeps/wide36.json) still report the very same last primes as the walks.

| K | Width | Largest norm reported from the inner collar | First norm in the outer collar |
|---:|---:|---:|---:|
| 34 | 262,144 | 589,977,476,476,321 | 589,977,486,672,476 |
| 36 | 600,000 | 4,471,533,702,369,421 | 4,471,533,774,942,784 |

Try using width 262,144 twice. In the second row we would have to put 4,471,534,577,369,269 in the third column. The inequality goes the wrong way. [Here is the walk which spoils the argument.](../direct-walk/guest.py)

The comparison reads the maximum, checks the first mark with an integer square root and identifies the two jump files. To verify the lower bounds, use the walks below. For the upper bounds see [the archived sweeps and replay instructions](../../paper/evidence/supplement/README.md#historical-checks). In particular, rejoining the 24 pieces at six checks what happened at their boundaries. We still rely on the computations in their interiors.

## Read the first jump

Uncompress [the walk](k34.steps.gz). Divide each unsigned byte by 11. Subtract five from the quotient and five from the remainder. You now have the two displacements.

```python
from gzip import open

x, y = 1, 1
with open("k34.steps.gz", "rb") as walk:
    for step in walk.read(10):
        u, v = divmod(step, 11)
        x += u - 5
        y += v - 5
        print(x, y, x*x + y*y)
```

On the vertical axis use the ordinary prime $y$ congruent to three modulo four. Away from it test $x^2+y^2$. The jump to $1+i$ from zero is understood. The first byte takes us **from** $1+i$. If you count the dots, remember to add one.

For [the second walk](k36.steps.gz) replace 11 by 13 and both fives by six. The first step which brings you closer to zero is number 2,212. The last is only five jumps from the end.

## Check the whole thing

Run the commands in this directory. No packages or GPU are needed. Python 3.10 or newer will do.

```sh
python3 -B verify.py --k 34
python3 -B verify.py --k 36
```

This reads a single gzip stream. It checks the digest of the decompressed bytes, the length of every jump, the octant, the cap on the norm, the primality of every landing, the last two coordinates and the [counts](k34.json). We know the starting point is prime. The primality check uses the first twelve prime bases, with Python's modular exponentiation. The relevant bound is Theorem 1.1 in [Sorenson and Webster](https://doi.org/10.1090/mcom/3134).

For a much faster check and a test that the landings are all different, use a C++17 compiler with 128-bit integers. The C++ code uses [a different set of bases and different arithmetic](../include/independent_moat.hpp). The Python reader still recomputes the geometry and compares all the counts.

```sh
c++ -std=c++17 -O3 check.cpp -o /tmp/check-walk
python3 -B verify.py --k 34 --native /tmp/check-walk
python3 -B verify.py --k 36 --native /tmp/check-walk
python3 -B test_origin.py -v
```

Why did we need the check? In searching I allowed a shortcut. If a possible off-axis landing got through trial division and a strong test to base two, I was willing to try it. I tested the landings again before saving the answer. Sometimes I had to throw the walk away and do the whole search again with full tests.

The two readers above have no such shortcut. Neither knows how the walk was found. Try replacing a byte by 60 in the first walk or 84 in the second. You have just asked the impala to stay where it is. The [first](k34.json) and [second](k36.json) sets of counts include a SHA-256 of each uncompressed walk.

## The 250th jump on a walk we threw away

Here is a way of seeing what went wrong without having to explore a large disk. Run just the last leg of the backwards search. The file begins with the innermost prime followed by one byte per jump, read outwards.

~~~
c++ -std=c++17 -O3 origin.cpp -o /tmp/from-one
/tmp/from-one 34 70786 494969 0 256 > /tmp/first-leg.jumps
~~~

Look for `Rejected at 250`. The proposed jump from $(42,1115)$ to $(45,1118)$ costs us 18 in squared distance. The second point has norm $1\,251\,949$. The small trial divisors all miss it. Raise two to the power 312,987 and take the remainder. It is 755,566. Square it and we get $-1$ modulo the proposed norm. Quite a convincing prime. Try dividing by **409**.

There is a second composite at jump 5,899. We end up throwing away the whole proposal of 145,675 jumps. The replacement we actually write to disk has 145,677 jumps. [The test](test_origin.py) checks the refusal and the digest of the replacement. [The archived proof in `FromOne.lean`](../../paper/evidence/supplement/README.md#historical-checks) checks the arithmetic at jump 250.

Would the residue sieve on our GPU have let it through? It goes all the way to 10,000. Take the row for 409. One square root of $-1$ is 143. Start at $45\times143$, subtract 409 thirteen times, and here we are at 1,118.

## Twice

Would you like to get two searches to make the same mistake? All you need from the long walk at six is the point $(434,855)$. Try to get there from $1+i$.

~~~sh
c++ -std=c++17 -O3 origin.cpp -o /tmp/from-one
work=$(mktemp -d)
/tmp/from-one 36 434 855 0 96 > "$work/first.jumps"
tail -c +5 "$work/first.jumps" > "$work/first.steps"
/tmp/from-one 36 434 855 0 96 128 "$work/first.steps" > "$work/shorter.jumps"
~~~

Here the first line occupies exactly four bytes, `1 1` and a line feed. For each subsequent byte use `divmod(step, 13)` and subtract six from each result. Watch the diagnostic output on the terminal.

| Which prime did I leave? | Jump | Where did I try to land? | Where was I going next? | Length before and after correction |
|---|---:|---|---|---:|
| (410, 813) | 185 | (410, 819) | (412, 823) | 195 |
| (409, 814) | 178 | (410, 819) | (412, 823) | 188 |

![Seven possible stops. Only the green one works.](../../paper/evidence/supplement/figures/twice.svg)

The innocent looking number $410^2+819^2$ is $(4^{11}+1)/5$. Replace eleven by any prime greater than five. The number is still composite and still passes the strong test to base two. See [Crandall and Pomerance, Theorem 3.5.10](https://doi.org/10.1007/0-387-28979-8) and [the archived proof in `Eleven.lean`](../../paper/evidence/supplement/README.md#historical-checks). The only prime we could have used for both intermediate stops was $(413,818)$. Both searches choose it on the second attempt. The [test](test_origin.py) repeats both failures and checks both replacements.

The short example uses the same two takeoffs and rejected site as the long calculation. The byte files written to disk by the search contain **only** the corrected walks.

## And the other one?

Jump 6,147,977 of the shorter proposal at six was to $(10\,618\,165,18\,503\,182)$. The norm has factors 8,709,317 and 52,255,897. How many jumps would it take to get from the takeoff to the very next prime, if we insisted on keeping both?

![The start has only one way out. Every shortest route to either destination has to go through M.](../../paper/evidence/supplement/figures/bypass.svg)

Try `python3 -B bypass.py`. Use the whole plane and all 112 possible displacements. From the takeoff mark everything within 56 jumps. From each of the other primes within six of the rejected dot mark everything within 67. There is only one meeting, and neither side can afford to lose a jump. Compare that answer with a third search out to 123 jumps.

For a fixed destination 85 of the 124 dots are compulsory, counting both ends. Between them there are sixteen stretches where we have a choice. [Choose a walk.](../../paper/evidence/supplement/exercises/bypass.html) The numbers in [bypass.json](bypass.json) are enough to draw any one of the shortest walks. They can be checked without either large file.

## One more

Try `python3 -B change.py`. Pick the primes after jumps 6,147,924 and 6,148,038 of [our corrected walk](k36.steps.gz). Allow one extra landing, on the composite X. The shortest route now takes 113 jumps. In the middle we find the two jumps of the last exercise. Remove X and the answer goes up by exactly one.

![All 136,249,344 shortest ways from U to V go through X. Without X it takes one jump more.](../../paper/evidence/supplement/figures/change.svg)

Walk from both ends towards the middle, counting the shortest routes. Try the following budgets in jumps. The two searches should find just one common dot, with both budgets exhausted.

| Allowed dots | From U | From V | Ways from U | Ways from V |
|---|---:|---:|---:|---:|
| Primes and X | 53 | 60 | 2,816 | 48,384 |
| Primes | 72 | 42 | 22,464,000 | 144 |

The script also tries every jump from U out to the full distance in each case, then works back through all the ways of arriving on time. Five dots occur on both lists. Our particular stretch of 114 jumps touches the upper routes only at the two ends.

**What about the proposal we actually threw away?** Read `near-128.log` from the run at six below. We went from S through X to A. Undo just two changes in the good file. Put the two old jumps back after jump 177. Put the 113 old jumps back between U and V. The other 29,340,982 bytes stay where they are relative to the ends of these stretches. In particular you can copy the last 23,193,060 straight across.

`change.py` gives the 115 bytes to put back. It checks the two stretches, then compares the SHA-256 of all 29,341,097 bytes with `92033d15a74ee7e463b9b4984846a9467abd25a09b09ce491254a2f9c21315a1`. This is the digest to look for in the log. Only the corrected walk goes to standard output. Use `verify.py` to check every landing in that file.

[The archived drawing script](../../paper/evidence/supplement/README.md#historical-checks) reads the [layer lists](change.json) and repeats the addition along every edge between consecutive layers. [The archived Lean proof](../../paper/evidence/supplement/README.md#historical-checks) checks the lengths, counts and compulsory meetings for both exercises. The comparison of the two byte strings is a separate check.

## Find it again

```sh
c++ -std=c++17 -O3 origin.cpp -o /tmp/from-one
python3 -B find.py --k 34 /tmp/from-one /tmp/trip34 --memory 3000 --narrow 128
python3 -B verify.py --k 34 --native /tmp/check-walk /tmp/trip34/near-128.steps
python3 -B find.py --k 36 /tmp/from-one /tmp/trip36 --memory 7400 --narrow 128
python3 -B verify.py --k 36 --native /tmp/check-walk /tmp/trip36/near-128.steps
```

Use a fresh directory for each trip. To continue the same calculation after an interruption add `--resume`. The budget is in MiB for the search. Leave extra space for the interpreter, the drawing of the squares and the output. A failure to find a path within the budget says nothing about reachability.

* Start at the proposed last prime. Put pending primes in order of distance from zero and take the nearest one next. At each break save the jumps, forget the search and start again from the prime we reached. An impala can go back out across a previous break. Only the original outer limit stays fixed.
* `first.steps` gives the resulting walk, written in the opposite direction. Two pieces can visit the same prime. That is quite all right.
* Put a square grid of side 128 over this route. Keep the squares we visited and the eight neighbours of each. Search again from the last prime, this time in order of the number of jumps. We can save a good many jumps this way. A better route could leave these squares. We make no shortest-path claim.
* On the odd part of the trip we need only jumps of even squared length. We can stop when we are within one legal jump of $1+i$. That last jump, the first one in the file, is special.

Intermediate `.jumps` files have a first line giving the inner coordinates. The `.steps` files are just the bytes. `verify.py` also takes a file of your own, raw or with a `.gz` extension. Without the metadata it still insists on the specified endpoint.

[The archived `FromOne.lean`](../../paper/evidence/supplement/README.md#historical-checks) proves the decoding argument and lower bounds on the length of **any** walk from $1+i$. The decompression, execution of the checks and primality tests on the millions of actual landings remain outside Lean.

This gives us a way in. For the other half of the argument go back to [the two inequalities](#do-the-answers-meet).
