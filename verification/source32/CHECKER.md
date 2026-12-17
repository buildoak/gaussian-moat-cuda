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
/tmp/moat-check/source32_check --k-sq 34 --outer 24289458 \
  --census source34.json --samples samples.tiles.jsonl
~~~

Success prints one JSON object and exits with code zero. This is a supplementary check. Keep the ordinary profile, manifest, tile sample and positive path checks.

The first command uses the default $K=32$. The second one selects $K=34$. The name of the executable comes from the first experiment.

## Start with the small disk

Can we start at any prime in the first collar? At this radius and jump size we can actually check. The [direct search](oracle.hpp) sieves ordinary primes, enumerates the Gaussian primes in one closed octant and starts with the primes one jump from zero. It includes $1+i$ and the primes on the axis. At $K=32$ every one of the 693 primes through norm

$$
101^2+32+\lfloor\sqrt{128\cdot101^2}\rfloor
$$

is reached. Of these, 634 are strictly inside the circle of radius 101. The other 59 are the seeds for the shell computation. All 59 already lie in a single component in the halo of tile $(0,0)$. The checker verifies this on the first tile. We add the 634 **once** when comparing with a count starting at zero. The shell count in the file excludes them.

At $K=34$ the cutoff becomes $101^2+34+\lfloor\sqrt{136\cdot101^2}\rfloor=11412$. This gives us one more seed, $(28,103)$. All 694 primes are reachable from zero. As before there is just one local group containing the seeds. We add the same 634 when we want a disk count.

## Small experiments we can repeat in full

For integer outside radii from 478 through 16,384 the checker also searches the entire shell directly. It visits lattice sites using the allowed jump offsets. The first table gives counts in the shell alone, starting at radius 101, with $K=32$.

| Outside radius | Active tiles | All primes | Reached | Farthest reached prime $(a,b)$ |
|---:|---:|---:|---:|---:|
| 478 | 4 | 9,545 | 9,545 | (87, 470) |
| 768 | 9 | 23,586 | 23,585 | (488, 593) |
| 2,048 | 37 | 147,462 | 147,453 | (726, 1,915) |
| 8,192 | 451 | 1,978,378 | 1,977,248 | (1,014, 8,129) |
| 16,384 | 1,707 | 7,315,546 | 7,306,472 | (11,215, 11,944) |

Now allow $(3,5)$ and its reflections and rotations. This is $K=34$. At radius 768 we can finally reach the one dot we missed. It is $563i$, and we can step there from $3+568i$.

| Outside radius | Active tiles | All primes | Reached | Farthest reached prime $(a,b)$ |
|---:|---:|---:|---:|---:|
| 478 | 4 | 9,545 | 9,545 | (87, 470) |
| 768 | 9 | 23,586 | 23,586 | (488, 593) |
| 2,048 | 37 | 147,462 | 147,461 | (726, 1,915) |
| 8,192 | 451 | 1,978,378 | 1,978,159 | (1,014, 8,129) |
| 11,319 | 838 | 3,638,486 | 3,637,881 | (5,372, 9,963) |
| 16,384 | 1,707 | 7,315,546 | 7,313,476 | (11,215, 11,944) |

Each row reaches its outer collar. The farthest prime here is the farthest in the truncated search. The impala may be able to continue outside the disk.

Why 11,319? It has 45 tiles on the axis. In a 512-tile audit, two of the 45 have already been selected for the collars. Drawing the other 43 exhausts the axis. Count a tile once in the sample and once in every class it covers. [This test](../test_coverage.py) tries ten inconsistent ways of reporting the numbers.

## The large experiments

At $K=32$ and radius 2,823,061 there are 47,772,405 active tiles. The checker reconstructs the grid size and checks the full population against the [independent octant counts](../../paper/evidence/k32-coverage/). It verifies that the reported endpoint is an annular Gaussian prime with the stated norm and outer-collar status. It requires a predecessor and rules out a larger neighbour in the shell.

For **each of the 512 sampled tiles** it enumerates the halo primes again, finds their local components, computes the four strip partitions and checks the report. The exact numbering matters. We assign a label on encountering the first member of a retained group in increasing $b$, then increasing $a$. A permutation that leaves the crossing verdict alone can move a count to the wrong slot.

The checker compares every one of the 128 counts and packed maxima, including zeros. Each nonempty slot stores the two local coordinates in the low 16 bits. The upper 48 hold the largest norm for $K=32$. For $K=34$ they hold the quotient after division by four. The remainder is always one. [Two primes sharing a port](wrap/) show why we need both bits back.

For the larger disk at $K=34$ I used the farthest point in [Tinsman's Table 3](https://doi.org/10.20944/preprints202612.0779.v1) to choose the outside radius. The first integer more than one jump beyond it is 24,289,458. This takes 3,535,361,206 tiles. The independent [count of all the primes](../../paper/evidence/k32-coverage/) gives 8,944,826,920,731, so the checker expects exactly 8,944,826,920,097 after removing the inner disk. It takes the reach count and maximum from the run. It has no expected endpoint in the acceptance test. It does expect a negative for the ordinary crossing question.

Try [the five controls on the GPU](README.md#now-let-the-impala-jump-three-across-and-five-up), or [run the replay](../../paper/evidence/source34/REPLAY.md) to see how the extra checks at 34 fit together. The two schedules use different batch sizes on the controls. At radius 11,319 we get the same test of the axis quota in both schedules.

Components with a collar mark and no port still have a label. A component with neither a port nor a mark contributes its owned points to the shell population only. The first-exit argument in [the method](../../methodology/source32.md) explains why. There is a [worked example](turn/) with both kinds of bookkeeping.

The result carries the status **`DIAGNOSTIC_NON_CLAIM`**. For both large experiments, `direct_shell_check` is false. The checker sees 512 reports out of millions or billions. It cannot verify the entire sum, construct a path to the reported endpoint or exclude every longer route. At $K=32$ we also have a [separate CPU calculation over the entire disk](../whole32/). That is a different check.
