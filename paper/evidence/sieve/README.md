# Sieving by five

[Open the experiment](index.html) in your browser. Each button tries one prime on the same 169 points. The little circle stays in the same place.

![A split prime, an inert prime and the divisor that catches the dot in the middle.](positions.svg)

In column 42 we start with 42 times two, because two squared gives $-1$ modulo five. Go to height 84 and keep adding five. And do the same from height $-84$. Which dots will we cross out in this little picture? Try moving the green column three steps to the right. The two lists become one.

For three, the sum of two squares can be divisible by three only if both coordinates are. Try columns 42 and 43.

Finally try 409. At $(45,1118)$ the norm is $1,251,949=409\cdot3061$. The test up to 250 misses that divisor.

This illustration runs one divisor at a time. Every point in it lies off the axes and has norm greater than the trial divisors. [Here](../lost-crossing/) is what happens if we ignore the second condition.

Run `node build.mjs --check` with Node 20 or later. The test compares the rule with direct division for every pair of residues modulo each of the four primes and every point drawn. Run `node build.mjs` to regenerate both pictures.
