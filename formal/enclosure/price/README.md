# The first to arrive

I'd like to save one jump on the way to the farthest prime. Two would be better still.

[Try erasing a dot.](../../../paper/evidence/runner/) You can leave out landing 116. If you would rather solve this one with a pencil, here are the three relevant dots of [the road](../road.csv).

| After how many jumps? | x | y | Number written on the dot |
|---:|---:|---:|---:|
| 115 | 39,409,735 | 53,308,694 | 1,310 |
| 116 | 39,409,739 | 53,308,690 | 1,310 |
| 117 | 39,409,741 | 53,308,694 | 1,309 |

What are the numbers in the last column for?

I am going to charge you one unit for every jump you make. I will take payment in advance. The most you can do in one jump is to bring the number on your dot down by one. The first time I get to charge you without doing you any good is on jump 116.

![The two choices. Erase the middle prime on the left. On the right, reaching F finishes the race. Continuing to H takes another jump.](../../../paper/figures/two-shortcuts.svg)

## I would like my money back

Start at prime number two in [the list](../), with no restriction on where you can go afterwards. The price there is 1,425. I have written zero at H, the farthest you can go. You have just taken out one of the original 1,426 jumps. Can I save you a second one?

Yes, if you let me change the question.

Imagine we have a race to the last six units of a disk of radius 66,297,536. There are exactly three primes there which we can reach from the 1,028. The price at F is one. I can let you off that last jump. You will arrive a little under a tenth of a unit into the finishing band.

| Finish | Prime | Price |
|---|---|---:|
| F | (39,411,812, 53,311,083) | 1 |
| G | (39,411,817, 53,311,080) | 0 |
| H | (39,411,816, 53,311,081) | 0 |

Put both circles back. The outer one stays at 66,297,536. You can have a lift to any of the 1,028 primes that fall in the first six units. Stay between the circles from then on.

| Where can I put you? | To F | To G | To H | Your quickest starts for any one finish |
|---|---:|---:|---:|---|
| Second prime, no circles | 1,424 | 1,425 | 1,425 | The one you were given |
| Inner circle at 66,294,371 | 1,309 | 1,310 | 1,310 | Four green dots in the left drawing |
| At 66,294,372 | 1,308 | 1,309 | 1,309 | 117 alone |
| At 66,294,373 | 1,308 | 1,309 | 1,309 | 117 alone |

The four dots are precisely the primes on our list a jump away from landing 117. Have a look at the prices. The cheapest of the 1,028 starts is number 117. The four dots tie for second place. At 66,294,371 I can't deliver your impala as far out as 117. An extra unit will do it.

## Check the prices

In the [green region](../) I put numbers on 106,036 squares. The following three facts give the lower bounds even if you are allowed to leave the annulus on the way.

1. Every blank has a composite norm. There are 2,831,389 proper divisors.
2. For any two marks at most six units apart the prices differ by at most one. There are 213,418 such unordered pairs.
3. The marks at the starts and finishes have the values used in the argument above.

I found the numbers by working backwards from **both** G and H. I wrote down zero on these two, one on their remaining neighbours, two on the new neighbours, etc. I wrote 1,700 on the other groups. I could show you how I made a queue, kept track of what I'd seen and decided when to stop. You don't have to believe any of it. Give me any numbers that pass those three checks.

From the repository root, with Python 3.10 or later and a C++17 compiler with 128-bit integers, try

~~~sh
python3 -B formal/enclosure/price/run.py --numbers
~~~

The program builds [a little divisor search](factors.cpp) in a temporary directory, runs it over the green intervals and checks the answers. You can set `CXX` to the compiler executable. [labels.py](labels.py) makes the table and tries all the jumps. It also tests all 1,425 possible single deletions from the walk.

The upper bounds take actual walks. We check primality at all the landings. For the lower bounds I don't even have to show that every site with a number on it contains a prime.

## Run the proof

Use Lean 4.22.0 as in [the enclosure](../). The first command checks the enclosure and the road and saves the proof in a new directory. If you've already done that, use the directory you built. The second command checks all columns of the price table and the conclusions. Allow time for this one.

~~~sh
python3 -B formal/enclosure/replay.py --out /tmp/enclosure
python3 -B formal/enclosure/price/run.py --enclosure /tmp/enclosure
~~~

To keep the 206 additional Lean files, add `--out DIR` with a new directory. To see the files without checking them run `python3 -B formal/enclosure/price/run.py --sources --out DIR`.

| I'd like to see | Where to look |
|---|---|
| The only removable dot | [Erase](Erase.lean), `only_116`, `shorter` and `hinge`. The order of the other landings is fixed. |
| All three finishes | [Ends](Ends.lean), `ends`, `fork` and `last_turn`. The first branch takes you to F. From there one more jump takes you to G or H. |
| The blanks | [Ledger](Ledger.lean), `fill`. Reuse the test for the margin. This time a marked interval consists of one point. |
| The test on a jump | [Gradient](Gradient.lean), `adjacent`. Check seven horizontal displacements. Each comparison covers both directions. |
| Can I get away with charging you 1,426? | [Trap](Trap.lean). Change the first number. Then change **all** the numbers. Which test catches me each time? |
| The proof for any walk | [Cost](Cost.lean), `charge`. It is enough that every visited prime has a price and that no jump can reduce it by more than one. |
| The three inner circles | [Race](Race.lean), `race` for the lower bound and `win` for the actual walks. |
| The table | [Bound](Bound.lean), `three`, `from_runner_start`, `lower` and `winners`. Here we have discharged the premise that the whole book of prices passed the test. |

The conclusion is about specified starts. In particular the first row does **not** tell you how to get to the second prime from zero.
