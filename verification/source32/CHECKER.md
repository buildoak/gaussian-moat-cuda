# Who counts a prime sitting on a fence?

Suppose the prime is $(256,b)$. The two neighbouring tiles will both find it, both use it to connect other primes and both report the connection. How many times should we count it?

Once. The tile on the right gets to count it. On a horizontal fence the tile above gets the vote. At a corner both rules apply. That gives the point $(a,b)$ to tile $(\lfloor a/256\rfloor,\lfloor b/256\rfloor)$. We still solve the connectivity problem in the **whole halo**.

The [checker](check.cpp) asks whether we did this correctly. It runs without the CUDA or campaign code.

## Try it

From the repository root with CMake, a C++20 compiler supporting 128-bit integer arithmetic, and Python 3.10 or newer, run

~~~sh
cmake -S verification -B /tmp/moat-check -DCMAKE_BUILD_TYPE=Release
cmake --build /tmp/moat-check --target source32_check
python3 verification/source32/test_check.py /tmp/moat-check/source32_check -v
~~~

The build uses the verification suite's nlohmann/json dependency. The Python tests need only the standard library. They create fixtures in temporary storage and check that changing a count, dropping a marked group with no port, altering a label or switching the sample order causes rejection.

To check an experiment, give the outside radius separately. For example, with the two output files in the current directory, run

~~~sh
/tmp/moat-check/source32_check --outer 2823061 \
  --census source32.json --samples samples.tiles.jsonl
~~~

Success prints one JSON object and exits with code zero. This is a supplementary check. Keep the ordinary profile, manifest, tile sample and positive path checks.

## Start with the small disk

Can we start at any prime in the first collar? At this radius and jump size we can actually check. The [direct search](oracle.hpp) sieves ordinary primes, enumerates the Gaussian primes in one closed octant and starts with the primes one jump from zero. It includes $1+i$ and the primes on the axis. Every one of the 693 primes with Gaussian norm at most

$$
101^2+32+\lfloor\sqrt{128\cdot101^2}\rfloor
$$

is reached. Of these, 634 are strictly inside the circle of radius 101. The other 59 are the seeds for the shell computation. All 59 already lie in a single component in the halo of tile $(0,0)$. The checker verifies this on the first tile. We add the 634 **once** when comparing with a count starting at zero. The shell count in the file excludes them.

## Small experiments we can repeat in full

For integer outside radii from 478 through 16,384 the checker also searches the entire shell directly. It visits lattice sites using the allowed jump offsets. Neither tiles nor shared contacts enter this second search. The table gives counts in the shell alone, starting at radius 101.

| Outside radius | Active tiles | All primes | Reached | Farthest reached prime $(a,b)$ |
|---:|---:|---:|---:|---:|
| 478 | 4 | 9,545 | 9,545 | (87, 470) |
| 768 | 9 | 23,586 | 23,585 | (488, 593) |
| 2,048 | 37 | 147,462 | 147,453 | (726, 1,915) |
| 8,192 | 451 | 1,978,378 | 1,977,248 | (1,014, 8,129) |
| 16,384 | 1,707 | 7,315,546 | 7,306,472 | (11,215, 11,944) |

Each row reaches its outer collar. The farthest prime here is the farthest in the truncated search. The impala may be able to continue outside the disk.

## The large experiment

At radius 2,823,061 there are 47,772,405 active tiles. The checker reconstructs the grid size and checks the full population against the [independent octant counts](../../paper/evidence/k32-coverage/). It verifies that the reported endpoint is an annular Gaussian prime with the stated norm and outer-collar status. It requires a predecessor and rules out a larger neighbour in the shell.

For **each of the 512 sampled tiles** it enumerates the halo primes again, finds their local components, computes the four strip partitions and checks the report. The exact numbering matters. We assign a label on encountering the first member of a retained group in increasing $b$, then increasing $a$. A permutation that leaves the crossing verdict alone can move a count to the wrong slot.

The checker compares every one of the 128 counts and packed maxima, including zeros. Each nonempty slot stores the largest Gaussian norm in its upper bits and the two local coordinates in the low 16 bits. Components with a collar mark and no port still have a label. A component with neither a port nor a mark contributes its owned points to the shell population only. The first-exit argument in [the counting experiment](../../paper/evidence/source32/) explains why.

The result carries the status **`DIAGNOSTIC_NON_CLAIM`**. For the large experiment, `direct_shell_check` is false. The checker has neither the other 47,771,893 reports nor the full list of reachable primes. It cannot verify the entire sum, construct a path to the reported endpoint or exclude every longer route. The large component count and maximum are experimental results to compare with Tsuchimura's published values.
