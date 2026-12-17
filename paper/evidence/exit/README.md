# Four primes and one way in

I have lost the first 162,855 points of my walk. I do remember the last one.

$$
T = 599\,595\,644 + 609\,775\,515i.
$$

Allow me jumps of length six. Where could I have come from?

![Four primes A, B, C and T form a whole component for jumps of six. The first possible entrance is from P to A, at squared distance 40. At 50 a second entrance opens from Q to C.](../../figures/last-four.svg)

Download [index.html](index.html) and open it offline. Try 39, then 40. Click on any dot. You will get its actual coordinates and, in most cases, a small factor of a rather large number.

At 25 even T is on its own. At 26 we can do the three jumps A → B → C → T. At 39 those four primes are still an entire component. No restriction on the starting point. Take as many jumps as you like.

**At 40 the only way in is P → A.** You have to make this particular jump if you came from anywhere else. This holds until 50, when Q can also get to C.

## How to check all of it

Centre a disk of squared radius 40 at each of the four primes. You have 274 lattice points to inspect, including the centres. A point may be in more than one disk. Count it once. We are far from either axis, so the only question is whether the sum of the two squares is prime.

The [little file](../../../verification/direct-walk/exit.csv) has one line per position. Add the first two numbers to the coordinates of T. On 269 of the lines the last number divides the resulting norm. The other five positions are A, B, C, T and P. Only A is close enough to P.

Suppose we increase the squared jump limit again. Two primes in this neighbourhood have odd norms, hence the sum of their two coordinates changes by an even number. Their squared distance must be even. Try writing 42, 44, 46 or 48 as the sum of two squares. At 50 you finally get $5^2+5^2$. This takes us from Q to C.

[LastFour.lean](../../../formal/TileOp/LastFour.lean) checks the primes, divisors, full-plane component and forced jump. It also finds both shortest ways of finishing from P. The [actual walk](../../../verification/direct-walk/k40.json) uses P → A → B → T. We could equally well have gone via C.

From this directory, with Node 20 or newer, run

~~~sh
node build.mjs --check
~~~

The [drawing program](../../figures/last-four.mjs) reads the list, visits the lattice sites independently, checks every division, runs twelve strong primality tests on the six primes, checks the last four coordinates in the long walk and adds 50 sites for the larger disks. The command checks the page against that data, tries five damaged lists and counts the entrances for every limit in the slider. To rebuild after editing, use `node ../../figures/build-last-four.mjs` followed by `node build.mjs`.

This local argument says what anybody arriving at **this** prime has to do. Suppose I simply ask you to cross the ring. Are we still obliged to make this jump? [Try moving the finish.](../finish/)
