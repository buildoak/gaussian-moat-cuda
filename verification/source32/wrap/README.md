# The two primes on port three

What happens if I take the counting program for $\sqrt{32}$, remove the check on the radius and run it at $\sqrt{34}$?

Take two primes. Please tell me which of them is farther from zero.

$$
P=(262199,16775166),\qquad Q=(262200,16775167).
$$

We got to $Q$ by increasing both coordinates. I think we can manage this one without a GPU.

| Prime | Squared distance | Difference from $2^{48}$ | Local coordinates |
|---|---:|---:|---|
| P | 281,474,942,643,157 | −34,067,499 | (55,254) |
| Q | 281,474,976,717,889 | +7,233 | (56,255) |

For each group I have left myself one unsigned 64-bit number for the maximum. The low 16 bits tell me where in the square to look. I put the squared distance in the remaining 48. This works throughout the smaller disk. At $Q$ I would be recording **7,233**.

| Prime | If I kept the old layout | With the two fixed bits omitted |
|---|---:|---:|
| P | 18,446,741,841,061,951,486 | 4,611,685,460,265,482,238 |
| Q | 474,036,479 | 4,611,686,018,545,891,583 |

The first column picks $P$. The second picks $Q$. Every prime in this ring has squared distance $1$ modulo $4$. So the last two bits of the squared distance are always 01. We check this, put the quotient after division by four in the upper 48 bits, and recover the distance squared by multiplying that quotient by four and adding one.

## Are they on the report?

One jump of squared length two joins the pair. Look at the 126 lattice sites within a jump of length $\sqrt{34}$ of either one. There are exactly two primes. We have the entire component.

The shared horizontal edge of tiles (1024,65527) and (1024,65528) is at $y=16775168$. The strip runs five units either way. Both primes are already inside it. There are **114 primes** in the strip. Connected within the strip, they make 13 ports. This pair is number three on both sides, counting from one.

| Tile and face | Primes with margin | Visible groups | Group in x-first order | Group in y-first order | Count supplied by this tile |
|---|---:|---:|---:|---:|---:|
| (1024,65527), top | 2,760 | 38 | 19 | 36 | 2 |
| (1024,65528), bottom | 2,699 | 41 | 12 | 7 | 0 |

The CPU reference labels groups in x-first order. The CUDA bitmap uses y-first order. The face order agrees throughout. The lower square owns both primes. The upper one reports its connection with zero weight and zero key. This isolated pair cannot affect the maximum reached from the origin. It shows the error in a single local report if the old layout were used beyond its range.

## Try it

Each program is a standalone C++17 file. Neither needs a GPU or the rest of the repository.

~~~sh
c++ -O3 -std=c++17 pair.cpp -o pair
./pair
./pair --csv > sites.csv
c++ -O3 -std=c++17 ports.cpp -o ports
./ports
~~~

[The short check](pair.cpp) computes the two maxima, tests both points by trial division, and gives [a least divisor](pair.csv) for all 124 composite norms. The value zero marks a prime. [The longer check](ports.cpp) generates the primes in both squares and their margins by trial division, groups them by flood fill, then computes the three label orders. Both calculations are exact. The second takes a few seconds.

For a different check, follow [the pair](../../../formal/TileOp/CarryPair.lean) into [the ordered list of ports](../../../formal/TileOp/TwoFarmCarry.lean) in Lean. To compare the words on a device, use [the four-tile experiment](../turn/#check-the-numbers).
