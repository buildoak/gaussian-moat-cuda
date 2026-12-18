# Which bit of the walk can I keep?

Open [index.html](index.html) from a local copy. Type **401**. Try one
jump earlier. Now try walk **385**. What happened at the fork?

![Blue through Z, green around it. The part in red can be used on either road.](../../../figures/reunion.svg)

On both walks I can follow your road from the prime at $(452,483)$ all
the way to the end. One jump earlier your impala on walk 401 happened
to be standing at $(455,478)$. Mine had no choice. We were standing on
the same prime. Add 60,010,000 to the heights.

## Numbering the walks

Go to the first fork after A. Ask each of the two primes in turn
how many of the 77,568 walks go through it. The first one takes the
first block of numbers, the second takes the rest. Do it again at the
next fork, counting just the walks with the beginning you have chosen.
At each step we ask the leftmost prime first, breaking ties by smaller
height. This is how the [reader](../reunion.mjs) can show you any one
of the walks without storing a list of them.

We only need 35 rows of dots. Go backwards first, writing down the
number of ways to finish from each dot. Then go forwards with your
number. When you pass over a block, subtract its size.

To check the drawing, run `node build.mjs --check` here with Node 20
or later. This goes through every choice, using exactly the function
embedded in the page. [A second calculation](../reunion.py) counts
the four groups without going through the walks one by one.

That calculation concerns the middle of a walk. Here is [why this middle
comes up](../#which-eight-jumps-did-i-pay-for) on the way across a ring.
