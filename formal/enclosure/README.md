# I’ll give you 1,030 primes. Please leave two of them alone.

How far can we get with a jump of six?

In §6.19 I asked which of the 1,030 could get to the last six units of a disk of radius 66,869,534. Two could. We can do something rather more interesting with the other 1,028 than write down “no” 1,028 times.

I’ve put the starting squares in [this file](../../verification/compare-curves/below.txt). Each line gives $x$ and a closed interval of $y$’s. Start with the prime nearest to zero.

$$
(39\,409\,447,53\,308\,602).
$$

You can’t make a single jump. [Here are the 112 divisors](../TileOp/Below.lean).

Try the second nearest.

| Jump | First coordinate | Second coordinate |
|---:|---:|---:|
| 0 | 39,409,466 | 53,308,589 |
| 116 | 39,409,739 | 53,308,690 |
| 117 | 39,409,741 | 53,308,694 |
| 1,426 | 39,411,816 | 53,311,081 |

The [last prime on this walk](road.csv) has norm **4,395,362,597,806,417**. I claim you cannot do any better. Pick any of the 1,028. Take as many jumps as you like, anywhere in the plane. If you do manage to get as far as I did, I know both coordinates of your last prime.

The two exceptions are $P=(39\,436\,262,53\,289\,077)$ and $Q=(39\,436\,265,53\,289\,076)$. I only ask you to keep off them at the start.

## A minute with a pencil

I have two sets of squares, one inside the other. Call them $A$ and $B$. Here is my entire argument.

1. I have put every starting square, even the composite ones, in $B$, except for the two I asked you to leave alone.
2. Give yourself the most ridiculous advantage imaginable. Start anywhere in $A$, even on a composite. You cannot get out of $B$ in one jump.
3. Every square of $B$ outside $A$ has composite norm. They are all off the axes.

Start on a prime. You are in $B$, hence in $A$. Make a jump. You are in $B$, hence in $A$. Etc.

Look at the first column in [the drawing](shape.json). I have put one single square in $B$ there. Its coordinates are $(39\,408\,838,53\,309\,591)$. Its norm is $5$ times $878\,993\,801\,019\,505$. Why on earth am I keeping it?

Six columns to the right at the same height is a square in $A$. If you take out my composite, I can no longer make the second statement. If you keep it, the third one costs us a division by five.

To check all the jumps, consider a whole interval of $A$ in one column. What if the impala jumps five to the right? It has at most three units left vertically. Extend the interval by three at each end. Look for an interval of $B$ in the new column containing the whole thing. Do the same for all thirteen horizontal displacements from $-6$ to $6$.

We have $8\,339 \times 13=108\,407$ such checks. The two sets have 2,937,425 and 3,083,693 squares respectively. We owe the reader 146,268 [proper divisors](divisors.txt). And since the coordinates are positive we can find the farthest square of $A$ by looking only at the **top** of each of its intervals. It is precisely the square at the end of the walk.

## Run the small check

From the root of the repository with Python 3.10 or later, no extra packages.

~~~sh
python3 -B formal/enclosure/quick.py
python3 -B formal/enclosure/test_quick.py
~~~

Each line of the divisor file starts with the column number. The remaining entries are in increasing order of $y$, skipping every point in $A$. All the divisors work. For a second check, at every one of these sites $2^{n-1}$ leaves a remainder other than one modulo the norm $n$. A single failure suffices to throw a site out. The other implication would be a very bad idea. Try [410041](../../paper/evidence/twelve/).

Put the inner circle at 66,294,373. Keep the outer radius of §6.19 and go back to jump 117. Its distance from zero is strictly **between** the distances of $P$ and $Q$. I can deliver the impala to all three. Which two could get across?

Now put the inner circle at 66,294,371, 66,294,372 or 66,294,373. You can start at jump **116** in all three cases. The last 1,310 jumps work without ever going back inside the inner circle. If I let you move the outer circle, the last integer radius you can reach within six units of is **66,297,536**. Increase it by one. Even if you could start at any of the 1,028, you’d be stuck.

Which jump would you leave out if you could start at the second prime again? [Try erasing a dot.](../../paper/evidence/runner/) Can you get to the finish any sooner if I let you change your last prime as well? [The race and the proof of the minimum](price/).

## How did you draw that thing?

We already had the [87,058 primes](../../verification/compare-curves/#outside) we could reach from the 1,028. Start with the 32,142 squares I promised you. Add a disk of radius six about each of the 87,058 primes. There are an awful lot of little holes. Every hole has a boundary we would have to check.

Draw a vertical line at $x=39\,420\,000$ in the empty space between the two windows. On the left we tried a block of 65 by 65 squares. Give each point the whole block centred on it, 32 squares on either side. Now keep only centres whose **whole** block lies in the enlarged drawing. Fill the holes that are still there. To find a hole we tried getting out of it, up, down, left and right, one square at a time.

Of course I might have just filled in a perfectly good road out of the picture. So at each point that could jump out, check for a prime. If there is one, remove it and every prime I could get to from it within the drawing. Now keep as $A$ only those centres where the disk of radius six still fits. On the right go straight to this last step. The two windows give us 2,937,312 and 113 green squares. Draw the disks about the centres we kept. That gives us $B$, once we also give it all the starting squares we promised.

Why 65? We tried a few sizes. The important thing is that you can tear out this entire paragraph and still check the answer.

To recover the drawing and the walk, run

~~~sh
python3 -B formal/enclosure/draw.py
~~~

The program compares both files byte for byte. Add `--out DIR` to put the reconstructions in a new directory.

## Have Lean check it

Install the version in [lean-toolchain](../lean-toolchain) and put `lean` on PATH. To check the census, the exclusion, the maximum, the two portions of the walk and the jump that puts them together, run

~~~sh
python3 -B formal/enclosure/replay.py
~~~

This builds in a new directory with no Lake cache. It uses the [Lucas generator](../paths/) to propose proofs of primality and audits the axioms of every named theorem. To keep the files, add `--out DIR` with a new directory. Add `--sources` as well to inspect the generated Lean files without running the proof. To check even the choice of the **least** divisor for every site on the margin add `--refactor`. The proof needs only a proper divisor.

| I’d like to see | Where to look |
|---|---|
| Which squares? | The generated `Windows.lean` gives `Here` as 386 explicit closed intervals. [Census](Census.lean) and [Footprint](Footprint.lean) check the 32,144 squares. We get 1,030 primes, the 54, 53 and 62 starts in the three collars and the 81 in their union. |
| Which jumps? | [Dilation](Dilation.lean) proves that thirteen interval comparisons suffice. [Defence](Defence.lean) uses the divisor at each square of the margin. [Check](Check.lean) proves what we can conclude about *any* walk. |
| Where did the walk start? | [Entry](Entry.lean) and [Seeds](Seeds.lean) connect the 386 intervals to the drawing. [Best](Best.lean) joins the two pieces of our walk and moves the circles. |
| Did I win? | [Result](Result.lean) gives `exact_peak` and `move_outer`, both with no assumptions about a search or a file. `two_only` restricts every successful trip from the 386 intervals to $P$ or $Q$. |

## The much longer walk

If you built the proof above with `--out` and have the result of the separate [860,103-jump replay](../inlet/), you can put the two together. Use the directories of the proofs you built yourself. For instance, on macOS or Linux, with the short proof in `/tmp/enclosure` and the long one in `/tmp/inlet`, run this from the repository root.

~~~sh
LEAN_PATH=/tmp/enclosure:/tmp/inlet lean --trust=0 -j1 -s262144 \
  -DautoImplicit=false -DwarningAsError=true formal/enclosure/Together.lean
~~~

In [Together](Together.lean), `in_the_list` now gives the *complete* answers for all the primes in the list. No successful starts in the first collar, one in the second, two in the third.

Why mention the list again? You have to check that the impala cannot get across Tinsman’s line, that no prime inside it gets as far as the outer collar and that we have accounted for every relevant prime on the outside. [Here is how](../../verification/compare-curves/#outside). The two assumptions about the line and the coverage are visible in `beyond_the_list` and `all_widths`. Neither the drawing nor the census makes them go away.
