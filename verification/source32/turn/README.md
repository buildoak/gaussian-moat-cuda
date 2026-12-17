# Can I leave the square and come back?

Start at $E=(3587889,24023000)$. Give the impala jumps of length at most $\sqrt{34}$. I would like to get to two primes. Both are on the same farm as $E$.

* $P$ is eight units to the right.
* $Z$ is 48 units to the left and 54 down.

Which one is easier?

I can get to $Z$ in 43 jumps. There are 720 ways of doing it in 43. I cannot get to $P$ at all.

I took $E$ from [John Tinsman's preprint, Table 3](https://doi.org/10.20944/preprints202612.0779.v1), exchanging the axes to put it in our octant. He reports it as a farthest prime reachable from the origin. Here I have put the impala directly on $E$. Everything below can be checked without knowing how to get there.

## Eight units to the right

Use offsets from $E$ throughout. From $P=(8,0)$ the only possible jump is to $Q=(9,-3)$. From $Q$ the only possible jump is back.

Draw a disk of radius $\sqrt{34}$ around each. Their union covers 146 lattice sites. For each of the other 144, [here is a divisor](pair34.csv) of its norm. We are far from the axes. That finishes the argument for the whole plane.

Why would either prime turn up in a tile report? Take the ring with radii 101 and 24,289,458. The smallest integer norm in its outer collar is 589,977,486,672,476.

| Prime | Offset | Norm | In the outer collar? |
|---|---|---:|---|
| $E$ | $(0,0)$ | 589,977,476,476,321 | No |
| $P$ | $(8,0)$ | 589,977,533,882,609 | Yes |
| $Q$ | $(9,-3)$ | 589,977,396,920,413 | No |

The pair has no port. The outer mark is its only reason to appear in the report.

## Forty-three jumps

Tile $(14015,93839)$ starts at $(3587840,24022784)$. Put the origin of our drawing back at $E$. The square runs from $-49$ to $207$ horizontally and from $-216$ to $40$ vertically. Give it a margin of five units on each side and clip it to the ring. This is the halo.

If I stay inside this halo, I can reach 184 primes, including $E$. I run out of new dots after 34 jumps. $Z=(-48,-54)$ is missing.

Take away every restriction on where I may go. Try all 108 nonzero displacements of squared length at most 34 from each prime when we first reach it. Stop expanding at distance 43. We have tested 7,031 distinct sites and reached 261 primes. $Z$ appears for the first time at step 43.

How many ways of getting there? Whenever we discover a new point, give it the number of ways of getting to its predecessor. If another predecessor at the same distance turns up, add its count. We process the whole layer before moving on to the next one.

Now go backwards from $Z$, taking only jumps which reduce the distance from $E$ by one. We have 60 different primes on shortest walks. Here are four that appear on every one of them.

| After this many jumps | Offset from $E$ | Inside the halo? |
|---:|---|---|
| 34 | $(-54,-42)$ | Yes |
| 35 | $(-59,-39)$ | No |
| 41 | $(-57,-55)$ | No |
| 42 | $(-52,-58)$ | Yes |

We have 120 ways of getting to the first of these points and six ways of finishing from it. All $120\times6=720$ routes are outside the halo at steps 35 through 41. Look at the jumps we use to get out and back in. Five to the left, three up. Then, seven jumps later, five to the right, three down.

## Suppose I don't mind going the long way round

Now forget about shortest walks to $Z$. Give **every** prime its distance from $E$, in jumps. As I walk, this number can go up by at most one per jump. Here is the rightmost point I can find on each of seven levels. I have kept all the dead ends too.

| Distance in jumps | 35 | 36 | 37 | 38 | 39 | 40 | 41 |
|---|---:|---:|---:|---:|---:|---:|---:|
| Largest horizontal offset | −59 | −61 | −65 | −66 | −64 | −59 | −57 |

The fence is at $-49$. The margin ends at $-54$.

On **any** walk to $Z$, stop the first time I get to a point at distance 42. Go back to the last time I was at distance 34. In between I have at least seven consecutive landings outside the margin. One of them has distance 38, so I must go at least **17** units to the left of the fence. Waiting, going in circles or using a prime outside the picture cannot help.

How much margin would let me make the whole trip in one report? Sixteen still fails. Seventeen lets through 480 of the 720 shortest walks. The other 240 need eighteen.

The five units in the program are enough. We only asked the farm to tell us which gates we could get to. The farmer next door gets a say too.

## What did the two neighbours tell us?

The two tiles share 94 primes in 17 ports. I have numbered the groups in the order used by the GPU, reading across each row of the bitmap. The CPU can give a group a different number. It must agree on the order of the ports.

In the left tile group 6 reaches five ports on its right side. Here is what the tile containing $E$ reports on the other side of the fence.

| Port | Group | Primes owned in that group |
|---:|---:|---:|
| 4 | 17 | 249 |
| 5 | 17 | 249 |
| 10 | 25 | 20 |
| 11 | 29 | 23 |
| 13 | 28 | 180 |

Group 28 contains $E$. Group 29 contains $Z$. The neighbour has joined them. Its group 6 owns another 836 primes. How many primes do we get to count?

$$
836+249+20+23+180=1308.
$$

There are indeed 1,317 primes in this component in the union of the two halos. Nine have owners elsewhere. I have been rather careful with the first two rows of the table. Counting the 249 twice would give 1,557.

## A dollar a jump

Walk back from $Z$ to $E$ and pay for each decrease in squared distance from zero. Can we have everything at once? Can the impala use the least land, take the fewest jumps and pay the smallest bill?

| Units over the fence | $11 | $12 | $13 | $14 |
| --- | ---: | ---: | ---: | ---: |
| 17 | 90 | 210 | 150 | 30 |
| 18 | 45 | 105 | 75 | 15 |

These are the 720 shortest walks. The 90 in the corner do all three. Every one of them has five payments in succession. Avoiding a sixth is the best we can do if the impala never revisits a prime.

Why can't a longer walk be cheaper? Start at $E$ and pay for jumping outwards. [These are our prices](retreat.json) for getting to each of 261 primes if we have to stop on reaching layer 43. The checker verifies every inequality for every jump out of layers 0 to 42. It also follows a chain of equalities back to $E$ for each price. The cheapest way of reaching layer 43 costs ten. But each of the six places we can reach for ten is closer to the origin than $Z$. Wherever we go from there, at least one more outward jump is still due.

Try [walking back](../../../paper/evidence/turn/) with the last switch on. The [proofs](../../../formal/TileOp/Retreat.lean) include both answers about consecutive payments. The proof of the price bound only needs inequalities.

## Check the numbers

From this directory, with Python 3.10 or newer and its standard library, run

```sh
python3 -B replay.py
python3 -B retreat.py
python3 -B test_replay.py -v
```

[The search](replay.py) uses [one row per tested site](landings.csv). The columns are the two offsets from $E$, the norm, the first distance in jumps, the number of shortest walks to that site and a divisor. For composites the distance is $-1$ and the count is zero. A zero in the divisor column asks us to verify primality. We recompute both neighbourhoods, the search layers and the counts. In the restricted search we insist on having data for every possible landing until there are no new primes left.

One shortcut for checking the primes. Multiply their proposed norms together to get $M$. Find all ordinary primes up to the square root of the largest norm by the sieve of Eratosthenes. Multiply those together too, reducing modulo $M$ as we go. The greatest common divisor of the two products is one. A composite in the first list would have contributed a common factor.

The tests also enumerate the 720 shortest walks individually. To get coordinates for a drawing, add `--draw-data FILE` to `replay.py` with a new filename. Only `E` is absolute. The arrays `layers` give all possible positions at each step of a shortest walk. Join points in consecutive layers whenever their squared distance is at most 34.

The [two-tile test](../test_check.py) independently constructs the reports and searches both halos together. It also checks the counts and maxima with the [C++ verifier](../check.cpp). With the executable built as in [the instructions](../CHECKER.md), run

```sh
python3 -B ../test_check.py /tmp/moat-check/source32_check \
  CheckerTests.test_k34_join CheckerTests.test_k34_large_keys -v
```

That last test uses 512 real tiles and a deliberately invented global reachable count. The sampled weights alone cannot establish that count. No run of the large experiment is needed for this example.

## Can I see the actual reports?

[Move the margin yourself](../../../paper/evidence/turn/). To print the four small reports used to check the implementation, start at the repository root. This first program uses only the CPU verifier and a C++20 compiler.

~~~sh
c++ -std=c++20 -O3 -Iverification/include verification/source32/turn/expected.cpp -o /tmp/expect34
/tmp/expect34 > /tmp/expected34.txt
~~~

There are two pairs of neighbours. The first two tiles contain the detour and the last two contain the [carry example](../wrap/). After each tile address come the total number of owned primes and the number of owned inner marks. Read the next line as the first 229 bytes of the ordinary report. Then each of the 128 rows gives a label, a count and a packed maximum, even if the last two are zero.

On a Linux CUDA machine with the campaign library already built at squared jump 34 with the census enabled, point `build` at that build directory. The following uses a default toolkit installation under `/usr/local/cuda`.

~~~sh
build=${build:-/tmp/build-k34}
gpu=tiles-maxxing/cuda-campaign-v2-sqrt-36
g++ -O3 -std=c++20 -DNDEBUG -DK_SQ=34 -DSOURCE32=1 \
    -I"$gpu/include" -Itiles-maxxing/cpp-campaign-v2/include -I/usr/local/cuda/include \
    "$gpu/apps/source34_windows.cpp" "$build/libcampaign_cuda.a" \
    "$build/cpp_campaign_v2_build/libcampaign.a" -L/usr/local/cuda/lib64 \
    -lcudart -fopenmp -ldl -lpthread -o /tmp/four34
/tmp/four34 > /tmp/device34.txt
cmp /tmp/expected34.txt /tmp/device34.txt
~~~

Compare with [the complete ordering of the ports and count in Lean](../../../formal/TileOp/TwoFarm.lean). The four calls to the CPU oracle and the separate device batch use fixed addresses. These four tiles are the examples I selected, independently of the 512-tile sample of the full scan.
