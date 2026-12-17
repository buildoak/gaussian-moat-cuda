# Which prime did the impala miss?

Give the impala jumps of length at most $\sqrt{32}$. Let it start at zero. Keep it inside a disk of radius 768, fold the disk into one octant and count.

| What did we count? | How many? | Sum of squared distances from zero |
|---|---:|---:|
| Gaussian primes in the disk | 24,220 | 6,825,391,969 |
| Primes the impala can reach | 24,219 | 6,825,075,000 |
| Difference | 1 | 316,969 |

One.

Did I lose a prime somewhere between two strips of the disk? This is where I like having the third column. $316{,}969 = 563^2$. Go to $563i$ and have a look around.

The nearest other Gaussian prime in this octant is $3+568i$. Three units to the right, five up. $3^2+5^2=34$. The impala can't get there from $563i$. For exactly the same reason, it can't get **to** $563i$ from anywhere else.

Here is a small version of the whole calculation you can run. Start in this directory with a POSIX shell, a C++20 compiler supporting unsigned 128-bit integers, and a filesystem that supports hard links. Set `CXX` to select the compiler.

```sh
out=$(mktemp -d)
BUILD="$out/bin" sh build.sh
BUILD="$out/bin" sh test.sh
"$out/bin/whole32" --radius 768 --parts 5 --jobs 2 --dir "$out/five"
```

The JSON goes to standard output. The progress log goes to standard error. The two counts in the table are `primes` and `source_primes`. The two sums are `sum_norm_sq` and `source_sum_norm_sq`.

## Why count the whole disk?

The [annulus experiment](../../paper/evidence/k32-coverage/README.md) can start at radius 101 and give every possible starting point on the inner collar a chance. That's useful if I want to rule out crossings. Now I want to know how far I can get **from zero** and how many primes I can reach on the way. So this time I start at zero, include the centre of the disk and keep track of the size of every component.

I count one representative with $0\le x\le y$ for each orbit under rotations and reflections. I include the axis and the diagonal. Zero is the starting point and contributes nothing to the prime count. Once the radius is at least six, the entire menu of first jumps in this octant is

$$
3i,\quad 1+i,\quad 1+2i,\quad 1+4i,\quad 2+3i,\quad 2+5i.
$$

Each of the other five primes is within one jump of $1+i$. The program follows the component containing $1+i$ and checks that all six first steps end up in it. The edge count is for unordered pairs of distinct primes, excluding jumps from zero.

## What can I throw away?

At radius 2,823,061 there are 3,129,685,838,517 lattice sites to consider. The entire left edge of the octant is one column. The last column contains just a few sites. For each $x$ I visit the integers

$$
x \le y \le \left\lfloor\sqrt{R^2-x^2}\right\rfloor.
$$

[The sieve](primes.hpp) gives me the primes in this column, in increasing order of $y$. On the axis I take ordinary primes congruent to 3 modulo 4. Elsewhere I test $x^2+y^2$. A factor table handles norms up to $R$, including $1+i$. For larger norms every composite has a proper prime divisor at most $R$. After removing even norms there are two cases.

* For $p\equiv1\pmod4$ I check a root $t^2\equiv-1\pmod p$ and strike the two lines $y\equiv\pm tx\pmod p$.
* For $p\equiv3\pmod4$ a divisor of the norm must divide both coordinates. I factor $x$ and strike the corresponding multiples of each such $p$.

[The graph calculation](graph.hpp) joins consecutive points in a column whenever their gap is at most five. If two points farther apart in that list are within jumping distance, all intervening gaps are small enough too. The program counts every edge, including the ones whose endpoints are already connected.

Now try to jump to an earlier column. The horizontal displacement tells us exactly how far to look up and down.

| Horizontal displacement | 1 | 2 | 3 | 4 | 5 | 6 or more |
|---|---:|---:|---:|---:|---:|---:|
| Largest allowed vertical displacement | 5 | 5 | 4 | 4 | 2 | impossible |

That last entry is what makes the calculation fit. Keep five columns behind the current one. A path can disappear far to the left and come back somewhere else. I can forget the points in the middle of that path **if I remember which points in the five columns are connected**. Each component also carries its population, sum of squared distances, farthest point and the first jumps it contains.

To run several strips at once I keep the first five columns of each strip that has a left neighbour. I keep the last five if it has a right neighbour. The columns belong to exactly one strip each. At a cut I try all permitted jumps from one side to the other using the same table. A component touching neither open side can be counted and put away for good. That's the entire job of the reducer.

## A second way to get the third column

Write $D_R$ for the Gaussian primes in our closed octant disk. Each ordinary prime $p\equiv1\pmod4$ up to $R^2$ contributes one point with $x^2+y^2=p$. Each axis prime contributes its **square**. And $1+i$ contributes two. For $R\ge2$, summing over ordinary primes $p$ on the right, we get

$$
\sum_{x+iy\in D_R} (x^2+y^2)
=2+\sum_{\substack{p\le R\\p\equiv3\pmod4}}p^2
  +\sum_{\substack{p\le R^2\\p\equiv1\pmod4}}p.
$$

[An independent calculation](norm_sum.cpp) works with the ordinary primes in these two residue classes. It never constructs a column or looks at a connected component.

```sh
"$out/bin/norm_sum" 768 65536 2823061
```

The five fields are radius, diagonal, axis, off-axis contribution excluding the diagonal, and total. For the large disk the answer should be

```text
2 + 258648791262404182 + 543839588600290423970229
  = 543839847249081686374413
```

Compare that with `sum_norm_sq`, and compare `primes` with the [separate count](../../paper/evidence/k32-coverage/counts/replay32.tsv) of 138,994,660,740. Use a reader that preserves arbitrary-size JSON integers. The two norm sums use unsigned 128-bit arithmetic. Only the auxiliary field `moment_mod_2_64`, the sum of $(x^2+1)(y^2+1)$, wraps by design. A count and a sum are useful checks on the set of vertices. An erroneous connection could leave both untouched.

## The full disk

I asked the GPU to give me two numbers. By the time I had them I had acquired an awful lot of machinery for producing one of them. I wanted to ask the same question of a program which had never heard of a tile.

| One octant, radius 2,823,061 | Primes | Sum of squared distances |
|---|---:|---:|
| All | 138,994,660,740 | 543,839,847,249,081,686,374,413 |
| Reachable from zero | 103,711,268,594 | 351,029,319,499,945,502,681,863 |

The [four GPU runs](../../paper/evidence/source32/) and the [CPU run](evidence/disk.json) gave the same population, reachable count and last prime, $(1{,}879{,}505,2{,}106{,}442)$. Only the CPU calculated the two sums above. It visited 3,129,685,838,517 lattice points, found 283,113,108,247 edges between primes and finished with 3,489,354,017 components. All six starting primes ended up in one of them.

On 17 December 2026 the scan and first merge took 7,720.54 seconds on an Apple M4 Pro with four workers under a shared load. A second merge took 12.35 seconds. This is a cross-check. Both machines were doing different jobs and they ran with different timing arrangements. I wouldn't use these times to estimate the speed of a GPU relative to a CPU.

The [record](evidence/) includes the executable hashes from Apple Clang 17, the strip plan, event streams from the two merges, the original result and a checksum for each strip. The `DIAGNOSTIC_NON_CLAIM` label on the result is intentional. Whether the code produced the correct groups and weights is a separate question from whether the conclusion follows from those groups and weights.

### Start with the records

```sh
python3 -B replay.py
python3 -B replay.py --arithmetic
```

The first command needs Python 3.10 or newer. It counts lattice points in each strip again, checks the two journals and compares the disk with the four GPU results. It reads the GPU [results table](../../paper/evidence/source32/measurements/runs.csv). To regenerate that table from its own measurements, see [the GPU replay](../../paper/evidence/source32/). The second command also compiles the code and recalculates the sum over ordinary primes.

To join the original strips with your own compiler, unpack the supplementary archive `tileop-k32-cuts.tar.xz`. From here run `python3 -B replay.py --cuts /path/to/tileop-k32-cuts`. This checks all 64 files against the [hashes](evidence/strips.sha256) before decoding them. We get the same disk summary with Clang 17 and GCC 15.

### Put the cuts on the table all at once

When I process the strips in order I have to keep deciding which pieces of the graph I can throw away. Did I throw something away too early? Once we have finished the 64 strips we can afford to keep **all** their cuts. A [second reader](check_cuts.cpp) uses the same SHA-256 helper and its own decoder and graph search.

```sh
c++ -std=c++20 -O2 -DNDEBUG -Wall -Wextra -Werror check_cuts.cpp -o "$out/check_cuts"
"$out/check_cuts" /path/to/tileop-k32-cuts
```

The files give us 56,294,711 points and 7,827,962 labels. Draw every jump between neighbouring strips. There are 27,782,059 jumps but only 5,781,567 distinct pairs of labels. Now replace each label by a single vertex and run a breadth-first search. It visits 4,101,836 labels. Add their weights once each. The population, sum of squared distances and last prime agree with the streaming calculation. The search needs about half a gigabyte of memory.

Both readers have to believe what a label says about the inside of its strip. In particular, the same missing connection inside a strip could fool them both.

### Start with a blank disk

The following commands need hours of CPU time. Choose a durable directory and allow room for several hundred megabytes of checkpoints. Four jobs can run on one machine. Lower `--jobs` to reduce memory use.

```sh
run=$(mktemp -d "$HOME/whole32.XXXXXXXX")
printf '%s\n' "$run"
BUILD="$run/bin" sh build.sh
"$run/bin/whole32" --radius 2823061 --parts 64 --plan >"$run/plan.csv"
"$run/bin/whole32" --radius 2823061 --parts 64 --jobs 4 \
    --dir "$run/cuts" >"$run/disk.json" 2>"$run/scan.log"
"$run/bin/whole32" --radius 2823061 --parts 64 --merge \
    --dir "$run/cuts" >"$run/replay.json" 2>"$run/replay.log"
cmp "$run/disk.json" "$run/replay.json"
python3 -B replay.py --result "$run/disk.json"
```

If interrupted, repeat the scan line with `--resume` and fresh log names. Keep the same directory, radius, strip count and source version. A partial range such as `--begin 4 --end 8` computes strips 4 through 7 and prints `STRIPS_ONLY`. A full merge needs every strip.

[Each checkpoint](receipt.hpp) carries a source digest, strip identity, totals, every point on the open cuts with its component label, and the remaining weight of those components. The merger checks a SHA-256 trailer, regenerates the cut columns, tests all mandatory connections on the cuts and checks population and sum balances. It trusts the interior work. To repeat that work, run the scan in a new directory. Try a different number of strips. The JSON should be identical. The only code shared with the [annulus check](../direct-annulus/) is its SHA-256 helper.

## When can I stop?

Let $M$ be the largest squared distance reached in the disk. If $\sqrt M+\sqrt{32}<R$, even a jump straight outwards falls short. Suppose a path could leave the disk. Look at its first jump out. Where could the impala have stood to make that jump?

For $R=2{,}823{,}061$ the test is $M<7{,}969{,}641{,}470{,}464$, or `meets_outer: false`. A value of `true` leaves the question open at that radius. For example, the impala reaches the outer collar at 768. The field `last_outer_touched` is $\lfloor\sqrt M+\sqrt{32}\rfloor$, computed using integer square roots. It describes this measured component.

## Where the proof ends

In [Whole32.lean](../../formal/TileOp/Whole32.lean), `from_strips` assumes a correct factor table, verified modular roots, faithful labels within each strip, and an exact list of the distinct labels reachable across the cuts from $1+i$. Give it the correct size and maximum for each such label, a peak below the collar and a prime at that peak. It proves the count of reachable primes in the octant and the farthest-point statement in the full plane.

The two arithmetic checks are separate. The lemmas `norm_sum` and `checksum` explain the third column above. If we know we covered every prime, `exact_of_population` and `exact_of_checksum` tell us when we can rule out extra points. The lemma `ranges` bounds the whole sum by $2^{86}$.

The C++ run supplies the measurements. Lean does not verify the executable. The [sieve controls](test_primes.cpp) compare individual columns with an ordinary one-dimensional sieve and trial division. The [graph controls](test_graph.cpp) build small disks in memory, search every component by breadth-first traversal and compare the results with the streaming calculation.
