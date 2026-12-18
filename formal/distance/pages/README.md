# I will lend you the rest of the walk

![Two walks, a shortcut and the 43 primes we had to go off the old land to use](../../../paper/figures/two-routes.svg)

Look at the green shortcut in the middle. Take just that bit of the
second walk. As soon as we get back to $Y$ we are going to stick to
our old road all the way to the finish.

Here are the next five places on the vertical line through $Y$, starting
with $Y$ itself. Read upwards. Every number on the left has to work
with every other number on the left. Likewise on the right.

| At $x=6\,707\,227$ | 157 halos | 158 halos | Why no number? |
| ---: | ---: | ---: | --- |
| 79,731,372 | 8,908 | 8,332 | |
| 79,731,371 | | | even norm |
| 79,731,370 | | | norm divisible by 13 |
| 79,731,369 | | | even norm |
| 79,731,368 | 8,907 | 8,331 | |

I can jump four units in one go. So the two numbers on the same
sheet must differ by at most one. Try copying 8,907 onto the second
sheet and leaving 8,332 alone. The jump up looks wonderfully cheap.
Now jump back down.

From the root of the repository, with Lean 4.22.0 and Python 3.10
or later on the path, try

```sh
python3 -B formal/distance/pages/run.py --five
```

[Five.lean](Five.lean) runs the test above, including four wrong
submissions. It is the actual test we use on the big drawing. You can
try the middle square by hand. Its norm is $6\,402\,078\,256\,106\,429$.

## What is the least number I could put on the top prime?

Start wherever you like in the inner collar. Write zero on **all**
the possible starts and at least 10,332 on **all** possible finishes
on the first sheet. Do the same with 9,756 on the second. Keep the
rule about differences on every legal jump.

We have a walk of 10,332 jumps on the first sheet and one of 9,756
on the second. There is no room for a jump priced at zero on either
walk. Every jump has to take us up by exactly one.

So I had no choice of numbers for the top prime. And it really does
take that many jumps to get there. Suppose you could get there any
sooner. I will lend you the rest of my walk. We have just beaten a
lower bound.

Which primes in the drawing does this argument apply to? Try all
1,426 from $Y$ through the finish, inclusive. Their coordinates have
stayed put. Every single arrival time has gone down by 576.

## The whole check

You will also need a C++17 compiler with unsigned 128-bit integers.
The two short commands stop before Lean checks the full argument.
Use new directories outside the repository for `--out`.

```sh
python3 -B formal/distance/pages/run.py --numbers
python3 -B formal/distance/pages/run.py --sources --out /tmp/two-drawings
```

The next command takes hours. It checks the two price tables, the
two walks, the part we cut out and the part we put in. No Lake build,
GPU, saved label file or previous check is needed.

```sh
python3 -B formal/distance/pages/run.py --out /tmp/two-walks
```

For just the lower bounds on the crossings use `--lower`. Omit `--out`
to use a temporary directory. Each run builds its imports from source.
The checker uses `--trust=0` and asks for the axiom dependencies of
every named theorem. See [the driver](run.py) and the
[shared audit](../../enclosure/replay.py).

| What to read | What to check |
| --- | --- |
| [Cover.lean](Cover.lean) | Even the corners of every halo fit on the drawing. |
| [Book.lean](Book.lean) | Every prime gets a number. The two collars get the required prices. A jump can gain at most one. |
| `NoShorter.lean` in the output | The two lower bounds for these very drawings. These statements have no hypothesis about running a program. |
| [Segment.lean](Segment.lean) | How to borrow the rest of a walk, including the case of a stop at the very end. |
| [Meetings.lean](Meetings.lean) | `best` gives the two crossing lengths. `between_meetings` gives 753 and 177 from $X$ to $Y$. Try `every_stop` and `both_prices` for the remaining 1,426 primes. `two_rows` returns to the table at the top of this page. |

### Why do you have 4,280 starts?

In the [shorter computation](../) and Appendix D.4 we clip the
halos to the annulus. We get 103 starts and 48 finishes. For the
lower bounds here we have been more generous. We keep the entire
halos. Start anywhere in them up to radius 80,000,006. Finish
anywhere from 80,015,781 onwards. There are 4,280 and 1,053 marks
respectively in our tables. Even with this extra freedom we get no
improvement. The actual walks stay between the circles.

[draw.py](draw.py) proposes 374,870 and 377,166 marks in 5,133
columns. On the larger drawing there are 10,763,694 lattice sites.
For each of the 10,386,528 blanks it supplies a proper divisor of
the norm. We check the blanks once. On the old land we have to
carry every relevant mark back to the old sheet. We are free to
give it a different price.

These counts help us spot mistakes in preparing the tables. The
proof works even if I have put prices on some composite numbers.
For the two walks themselves we insist on a proof of primality at
every landing. [The splice](../../splice/) gives the original data
and explains which inputs we read back.

One last trap. Following the second walk in the figure **all the
way** would take us to the finish in 9,092 jumps from a different
start. It also uses 618 primes outside our original piece of land.
The minimum proved on the 158 halos says nothing against it.
