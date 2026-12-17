# Where did the crossing go?

Take a jump of length at most 6. Put the inner circle at 48 and the outer one at 450. There is a crossing in 75 jumps. Now apply the same small-prime sieve that lets us do the large searches quickly. Every single starting point disappears.

You can see the problem in the first point of the path. Its coordinates are (10, 53).

$$
10^2+53^2=2909.
$$

2909 is prime. That qualifies the point for our walk. It also puts 2909 in the list of sieving primes. And 2909 divides 2909.

## Try it

Run the checker from this directory with Python 3.8 or later. The standard library is enough.

```sh
python3 check.py
```

```text
Both boundary bands are clean.
8948 primes, 40 starts, 230 ends. Shortest crossing in 75 jumps.
After the sieve, 8506 primes and 0 starts. No crossing.
```

The checker builds the graph by trial division in the closed octant $0\le x\le y$. It starts a breadth-first search from every prime between radii 48 and 54. It stops on reaching any prime between 444 and 450. The first and last points of [one shortest path](path.txt) are (10, 53) and (218, 387). Each line gives one pair of coordinates. The checker tests every point and every jump separately from its search.

Then it draws the sieve's forbidden residue lines using ordinary modular arithmetic, removes the marked points and repeats the search. Only the set of allowed landing sites has changed.

## Why all forty?

Every off-axis prime in the inner collar has prime norm at most $54^2=2916$. The sieve crosses out multiples of primes through 10000, including those primes themselves. For the first point, $878^2\equiv-1\pmod{2909}$ and $53\equiv878\cdot10\pmod{2909}$. The point lies exactly on one of the two forbidden lines.

On the axis we would need an ordinary prime congruent to 3 modulo 4. The only integer of that form from 48 to 54 is 51. It is divisible by 3. The checker even tries every lattice point in the inner collar, composites included. After the sieve and the axis congruence check, no point remains for the primality test.

The annulus is wide enough. The boundary bands contain only 2915, 2916 and 197136, none a Gaussian prime norm. Those checks address different questions. They cannot restore a deleted vertex.

## Where the cutoff belongs

At inner radius 99 the point (57, 82) still gets crossed out by its own prime norm, 9973. At radius 100 every off-axis prime in the annulus has norm greater than 10000, since 10000 itself is composite. The axis has a separate rule. This is why the CUDA campaign requires an inner radius of at least 100.

This exercise asks whether the two collars are connected. It makes no claim that the path starts at the origin. It reproduces the mathematical effect of using the sieve outside its range. The current CUDA program rejects these radii before launching a kernel.
