# I can name three consecutive primes on your walk

The impala is standing at $(269,60\,000\,006)$. It can jump $\sqrt{40}$.
I would like it to get to $(175,60\,032\,762)$ without going to the
right of $x=450$. You may take as long as you like. In fact you may
change both my start and my finish, so long as you stay in the ring and
go from the inner collar to the outer one in the octant $0\le x\le y$.

At some point you will have to make these two jumps.

| | $x$ | $y$ | Cost of getting here |
|---|---:|---:|---:|
| $P$ | 449 | 60,010,446 | |
| $Z$ | 450 | 60,010,451 | $1^2+5^2=26$ |
| $Q$ | 449 | 60,010,454 | $1^2+3^2=10$ |

If I take one unit away from your allowance on the right, you cannot
get across at all. Look in [my walk](narrow.json). I used that last
unit **once**, on jump 2,687.

How did I come to be asking this question?

## A path was missing

The last pair of timings in Table 6.2 starts the ring at radius
60,000,000 and ends it at 60,032,768. I asked the GPU about
23,802,929 tiles. The host had an answer after **259**. I can show you
[the timing](../runs.csv) but neither run in the pair gave me a path.
So let us set the two runs aside and see how far the impala can get
in just those 259 tiles.

Why 259? The first two columns of tiles, with the extra six units to
the right, take us from $x=0$ to $x=518$. For every $x$ in that range,
$y$ can go from 60,000,000 to 60,032,767. To check both ends, try
putting $x=518$ and see what happens at one unit below each radius.
At $x=0$ we also have the single point $(0,60\,032\,768)$. It gives
us an entire extra tile. Squares have closed edges and their job
numbers are assigned before we know anything about primes.

There are 130 tiles in the first column and 129 in the second. The
first allows us to go as far right as 262. I tried all 63 possible
starts in that strip. The farthest I could get from zero was
$(155,60\,003\,998)$. Give me the second column as well and I can
[walk all the way across](two.json) in 8,415 jumps.

We have answered a question about the geometry. Both old timing
records keep their `REJECT` grades. And we have yet to give the
impala a way of getting to the inner circle from the origin.

## Check just the walks and the two jumps

From this directory, with Python 3.10 or newer, run

~~~sh
python3 -B check.py
python3 -B test_check.py -v
~~~

[The checker](check.py) reads the two coordinate lists. It asks about
every landing, every jump and both collars. Its primality check uses
the [first twelve prime bases](https://arxiv.org/pdf/1509.00864#page=2).
One of the tests moves $Z$ down a unit. Both jumps now cost 17.
What is the smallest prime factor of the new norm?

For the other direction I can give you much less to read. Keep the
restriction $0\le x\le450$. Draw two lines using [these heights](boundary.json).
In each column colour everything at or below $A[x]$ green. Colour the
next few squares up to and including $B[x]$ orange. There are 4,112
orange squares.

1. Every possible start is green. Every finish is above the orange.
2. From a green square even the best jump stays in the colours. Try
   going five to the left. You can go up only three. Check that
   $A[x]+3\le B[x-5]$ wherever the move is possible. Do the same
   for every horizontal displacement from $-6$ to $6$.
3. Of all the orange squares exactly **one** is a prime. There is
   [a proper divisor](divisors.txt) for each of the other 4,111
   except five places on the axis where the coordinate is not
   congruent to 3 modulo 4. For $(0,60\,010\,431)$ use 3.
4. [Look around that one orange prime](neighborhood.txt). In the strip,
   71 squares are within one jump of $Z$, including $Z$ itself.
   There are just two other primes. $P$ is green. $Q$ is above the
   colours.

Take the **first** landing above the colours. You came from $Z$, so
you are at $Q$. And to get to $Z$ you must have come from $P$. You
cannot have arrived from $Q$ since this was your first time out.
You can visit the same prime a thousand times. This argument still
works.

The divisors are in increasing order of $y$, one line per $x$,
beginning with $x$. Skip $Z$ and put a zero at each of the five axis
exceptions. The little disk uses columns 444 through 450 and heights
60,010,445 through 60,010,457. Zeros there mark the three primes and
the positions outside the disk.

## Where did the lines come from?

I took $Z$ away and tried to walk back from the outer collar. I could
get down to $(119,60\,010\,414)$. So I put the first line **seven**
units lower at 60,010,407. Start by colouring everything up to that
line green, including the composites. Add every site within one jump
in orange. If I have coloured a prime orange, raise the green in
that column until it covers the prime too. Repaint the orange and
continue, always leaving $Z$ alone.

Once the orange contains no other prime I go back again and ask
how high each column of green could have been without needing
a single extra orange square. Every orange square off the axis that I can repaint green
saves us a division.

## How much did we save by letting the impala go farther to the right?

| Largest allowed $x$ | Primes | Starts | Finishes | Reached from a start | Fewest jumps across |
|---:|---:|---:|---:|---:|---:|
| 262 | 306,080 | 63 | 52 | 33,327 | — |
| 449 | 523,954 | 109 | 100 | 156,738 | — |
| 450 | 525,067 | 109 | 100 | 491,701 | 8,426 |
| 509 | 593,686 | 126 | 109 | 557,951 | 8,417 |
| 510 | 594,884 | 126 | 109 | 559,161 | 8,415 |
| 518 | 603,952 | 128 | 111 | 567,787 | 8,415 |

Eleven jumps, for exactly the same start and finish in my two
walks. The short checks establish the walks and the necessary
detour through $Z$ in the narrow strip. The minima in the table
come from the full breadth-first searches.

To repeat those searches and regenerate all five files, run this
from the same directory on Linux or macOS with a C++20 compiler.

~~~sh
(
  set -e
  work=$(mktemp -d)
  echo "$work"
  "${CXX:-c++}" -std=c++20 -O2 columns.cpp -o "$work/columns"
  (cd "$work" && ./columns --write)
  for f in narrow.json two.json boundary.json divisors.txt neighborhood.txt
  do
    cmp "$f" "$work/$f"
  done
)
~~~

[The program](columns.cpp) starts from scratch. It sieves by **every**
ordinary prime up to 60,032,768. Any composite norm in the ring must
have a prime divisor in this list. No off-axis norm in the ring can
itself be one of the sieving primes. On the axis test the coordinate
itself and keep the 900 primes congruent to 3 modulo 4.

Take every starting prime at once and give it distance zero. Each
reached prime at positive distance must have a neighbour one step
closer. Along every edge the distances can change by at most one.
No edge goes from a reached prime to an unreached one. The program
checks these conditions after each search.

Clang 17 and GCC 15 produced identical walks, lines and divisors.

## I have one more question about this particular prime

Let me take $Z$ away.

The impala is standing at $P$. It can see $Q$. It is **eight units**
away, straight up. Previously it took us two jumps to get there.

How many now? Go as far to the right as you like.

**Forty-nine.**

I get 307,200 ways of doing it in forty-nine jumps. Between them
they use all of 73 primes, counting the two we started with.
By jump 29 every single impala is standing on $(497,60\,010\,428)$.
On jump 30 they all go straight up four units.

Back to our eighth of the ring, $0\le x\le y$. Forget $P$ and $Q$.
You can choose both your start in the inner collar and your finish
in the outer one. How far right must I let you go before even one
crossing is possible with $Z$ still missing?

I have to give you precisely those same 47 extra units, from $x=450$
to $x=497$. Two different questions. The 47 extra jumps were for
getting from $P$ to $Q$. You can save yourself quite a few of them
by never going to $P$ in the first place.

You can [try it](detour.py) with `python3 -B detour.py`.
Take the two lines out to $x=497$. We must also raise the upper line
by one at $x=450$. The new green site $(452,60\,010\,447)$ is within
one jump of $(450,60\,010\,453)$, one above the old orange. Try the
divisor 9,241 there. The new drawing has 4,478 orange squares.
This time I left two primes in the orange. One is $Z$, which I have
taken away. The other is $(497,60\,010\,432)$. There is exactly one
green prime you can jump to it from.

So even if I let you choose your own start, your own finish and take
as many jumps as you like, I can still tell you where you will make
that jump of four.

## Could I pick any one of the 307,200 walks?

[Here is a screen](index.html). Move the red line to 497 and erase
Z. After 28 jumps, ask for the screen. After 29, try moving along
a whole row. Now try it after 31. Switch to a different column. Why
did the first part of your walk change while the last part stayed
put?

I have 640 ways of getting to U and 480 ways of finishing from V.
Choose a column and a row of pixels. Whichever two pieces I give
you, that jump of four goes in between. The screen starts at (0,0)
in the top left. You can use the number boxes if the pixels are small.

To regenerate the page from scratch use Node 20 or newer. Run
`node build.mjs` to write it, or `node build.mjs --check` to
compare with the copy here. [The calculation](lines.mjs) builds the
two belts again, finds every shortest path from P to Q without Z
and checks how far right each of the two walks goes.
[The screen](screen.mjs) needs only the 73 dots and their jump numbers.

The [Lean proofs](../../../formal/corners/) include both the general
result about whole columns in Corollary 4.11 and this example. We have
left the timing records as we found them.

## Which eight jumps did I pay for?

[Pick a walk.](reunion/) Now see if you can guess how much of
the end of it I will let you keep. Try 401 and 385.

I have allowed the impala the first two columns, right up to $x=518$. I have
written down a fastest walk. You erase $Z$. At what point can I get back
to my old walk and stick to it for the rest of the journey?

Try [fastest.cpp](fastest.cpp) from this folder. It needs a C++17 compiler
with unsigned 128-bit integers. The program reads no files. Omit
`--numbers` if you do not particularly want to see two numbers with
a total of 1,602 digits.

~~~sh
work=$(mktemp -d)
"${CXX:-c++}" -O3 -std=c++17 fastest.cpp -o "$work/fastest" && "$work/fastest" --numbers
~~~

Take 60,010,000 off the heights. I have labelled two of the primes
$A=(444,405)$ and $B=(442,533)$. Here are the lengths of the three
parts, in jumps.

| | To A | A to B | From B | Total |
|---|---:|---:|---:|---:|
| With Z | 2,666 | 34 | 5,715 | 8,415 |
| Without Z | 2,666 | 42 | 5,715 | 8,423 |

Every fastest walk passes both $A$ and $B$. The choice of roads to $A$
is exactly the same in both drawings. So is the choice from $B$ onwards.
These choices have 252 and 545 digits respectively. You get two possible
starts and four possible finishes. At jump 2,682 I can tell you exactly
where you are. Before the erasure everybody is at $Q$. Afterwards
everybody is at $U$ and one jump later at $V$.

On the old drawing there are 77,568 quickest ways from $A$ to $B$. On
the new one just 3,200. Each fits between **any** of the beginnings
and **any** of the endings. Divide the two enormous numbers the program
printed for the entire trip. You should get $606/25$.

Now choose an old fastest walk uniformly. Can you pick a new fastest
walk that joins it again before $B$? The first chance comes at
$D=(455,478)$. You had 192 ways of getting from $A$ to $D$ in 22 jumps.
You now have 800 in 30 jumps. There are four ways of finishing the
middle piece from there. You can use any of the four in either drawing.

So you can make this particular exchange on $192\times4=768$ out
of the 77,568 old middle pieces. **One in 101.** For the rest I have
to look a little further along your road.

| First possible reunion after A, in old jumps | New jumps | Out of 101 |
|---:|---:|---:|
| 22 | 30 | 1 |
| 23 | 31 | 4 |
| 33 | 41 | 48 |
| 34 | 42 | 48 |

**How to check it.** Off the axis, let the impala keep even a composite
if it passes both Fermat tests. We only have to prove that every landing
on every shortest walk is prime. To find these landings, label each
dot twice. First give it the least number of jumps from any possible
start. Then turn the impala round and count from all the finishes.
Keep the dots whose numbers add up to the best crossing length.

For each surviving dot off the axis we factor its norm minus one by
trial division and verify a Lucas proof. On the axis we test the
height directly. Take the retained dots in order of their first
number. For each dot add the counts on its neighbours one step
earlier. This counts all fastest walks, including those with
different starts and finishes.

For the last table, look at a dot $j$ jumps after $A$ on the old
walk. Is it on any fastest new walk at step $j+8$ after $A$? If so
we can keep the old walk from this dot onwards. We look for the
first such dot on each of the 77,568 possibilities. All four rows
come after the old visit to $Z$ on step 15.

For just the middle piece, [reunion.py](reunion.py) takes about a second
with Python 3.10 or later. It allows the impala to leave both columns
and the annulus. We get exactly the same two lengths, 34 and 42, and
the same two counts. This little calculation on its own cannot tell us
that every fastest crossing visits $A$ and $B$.

For [the proof](../../../formal/corners/eight/) we ask a different
question. Could we put a number on every prime, allow a rise of at
most one on a jump, and make it impossible to be on time anywhere
but $A$ when we have made exactly 2,666 jumps?
