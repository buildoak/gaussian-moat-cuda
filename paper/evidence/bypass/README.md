# Give me four bytes

[Open the experiment.](index.html) Pick a number, a destination and a stretch of the walk. Change the stretch using the arrows. Both ends of it will stay put. The page works offline. Under **Where are these primes?** you can get the coordinates for your particular walk.

![Two apparent jumps, and all the shortest routes around the bad landing.](../../figures/bypass.svg)

The little cross would let us do it in two jumps. I found it on my way from one and one to the last prime reachable with a step of six. A pity about the two factors of its norm.

The two pictures use the [same data](../../../verification/origin-walk/bypass.json) as the experiment. The [search](../../../verification/origin-walk/bypass.py) gives the list of all 179 primes on shortest routes to A or B. The start and the two destinations are included. The numbers in `xy` are offsets from S. `layer` gives the number of jumps and `links` gives the indices of the dots we can use next.

## How do I know which walk you mean?

Suppose you have asked me for number 38,881 to A. I have arranged the walks in dictionary order, comparing the first pair of coordinates where they differ, smaller horizontal coordinate first, then smaller vertical coordinate. At jump 56 all the walks go through M. For any way of getting to M there are exactly 38,880 ways of continuing to A. So you would like the **second** way to M and the **first** way from M to A.

Do this at each fork. I put a one at A and a zero at B and work backwards. At each dot I write the sum of the numbers at the dots I could hop to next. On the way out I use the numbers to skip whole sets of walks. [It takes a few lines.](routes.mjs)

One more check. Enumerate the routes between each pair of consecutive compulsory dots. Discard stretches where there is no choice. You should be left with sixteen very small lists. Choose one entry from each. You can check the walk number without using the backwards sums at all.

~~~sh
python3 -B ../../../verification/origin-walk/bypass.py
node build.mjs --check
~~~

The first command runs the two searches from §6.15 and a third one all the way out to 123 jumps. The second compares both numbering methods, tests every alternative on each stretch and rebuilds the page in memory. Drop `--check` to write it. Python 3.10+ and Node.js 20+ will do.

I have used four bytes for the number of a walk **once you have chosen the destination**, with the list of dots and jumps already to hand. There are more walks to A than a signed 32-bit integer can count. Use an unsigned one.
