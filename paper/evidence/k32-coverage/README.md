# How many Gaussian primes did those K32 runs cover?

I wanted to put the old timings next to ours. The first problem was the unit. Tsuchimura counted Gaussian primes. My program counts tiles. Two neighboring tiles can look at the same prime, and a tile can finish without keeping any record of a prime in its interior.

So I counted the points in the region separately. Each prime gets counted once, no matter how many GPU threads saw it. The same calculation also gives a small check on Tsuchimura's reported total.

## The historical count

[Tsuchimura's 2004 report, §§3.2 and 4](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf#page=10) gives a farthest point of $2{,}106{,}442 + 1{,}879{,}505i$ at jump length $\sqrt{32}$. Its norm is $N=7{,}969{,}636{,}944{,}389$.

Imagine standing on that prime. There may still be a prime one jump farther out that you could reach. If you visit primes in order of increasing radius, the moment the next prime is **more than** one jump beyond the farthest point in your component, that possibility is gone. You can stop.

The last integer norm inside that band is

$$
L = \left\lfloor(\sqrt{N}+\sqrt{32})^2\right\rfloor
  = N+32+\left\lfloor\sqrt{128N}\right\rfloor
  = 7{,}969{,}668{,}883{,}637.
$$

In one closed octant there are **138,994,584,349** Gaussian primes through $L$. The next one has norm $7{,}969{,}668{,}883{,}661=966{,}419^2+2{,}652{,}490^2$. Including that point gives **138,994,584,350**, exactly the number Tsuchimura reports generating. This check takes his farthest point as input. It checks how the prime count fits the stopping rule. It leaves the connectivity calculation to his original work.

## The six measurements

These are all six full-scan sample-audit repeats from the May 7, 2026 K32 wide-annulus experiment. Each uses one RTX 4090, a 256-unit tile side, zero grid offset, the full octant and no early exit. The two outer radii are the ceiling of the historical radius and that value plus 16. Both annulus boundaries are included.

| Inner radius | Outer radius | Width | Distinct octant primes | Engine seconds | Million primes covered per second |
|---:|---:|---:|---:|---:|---:|
| 2,673,055 | 2,823,055 | 150,000 | 13,901,069,162 | 59.342 | 234.25 |
| 2,673,071 | 2,823,071 | 150,000 | 13,901,145,101 | 59.081 | 235.29 |
| 2,623,055 | 2,823,055 | 200,000 | 18,377,348,769 | 78.447 | 234.27 |
| 2,623,071 | 2,823,071 | 200,000 | 18,377,449,612 | 78.484 | 234.15 |
| 2,573,055 | 2,823,055 | 250,000 | 22,774,773,820 | 98.266 | 231.77 |
| 2,573,071 | 2,823,071 | 250,000 | 22,774,900,233 | 97.839 | 232.78 |

Tsuchimura reports 80 hours on 38 Pentium III processors. Dividing his generated count by that time gives about 482,620 primes per second. The six coverage rates above are roughly **480–488 times** that historical rate. The denominator inherits the precision of the reported 80 hours.

What does the comparison buy us? It puts two working systems on a common scale of points in an octant per second. The earlier system explored the origin component, found the farthest point and counted the component. Our runs each tested connectivity across a preselected annulus. The hardware, regions, algorithms, output requirements and timer boundaries all differ. This comparison cannot tell us how much faster either algorithm would run on the same hardware or how long TileOp would take to reproduce the historical endpoint.

The point counts are exact for the specified domains. The timings come from the saved executions. The profiles do not record every prime seen on the device. The rates describe the mathematical region covered per engine second, conditional on faithful execution. They include the cost of local connectivity, report generation, host composition and sample writing. The [engine timer](https://github.com/buildoak/gaussian-moat-cuda/blob/fc52edce6f48d312220f1f4082fc17dee332be56/tiles-maxxing/cuda-campaign-v2-sqrt-36/apps/campaign_main_cuda.cpp#L2145) begins at entry to the application and [stops before profile serialization](https://github.com/buildoak/gaussian-moat-cuda/blob/fc52edce6f48d312220f1f4082fc17dee332be56/tiles-maxxing/cuda-campaign-v2-sqrt-36/apps/campaign_main_cuda.cpp#L2662). External checks, compilation, provisioning and the search for these radii fall outside it.

## Taking the scan almost to the origin

How much difference does the choice of region make? I took 101, the first integer covered by the sufficient condition in §3.2.1. At the other end I took the first integer radius strictly past $\sqrt N+\sqrt{32}$, namely 2,823,061. The new region misses 634 Gaussian primes at the centre. It includes 76,390 primes beyond the last one counted by Tsuchimura.

The [two counts](counts/replay32.tsv) give

$$
G(2{,}823{,}061^2)-G(101^2-1)=138{,}994{,}660{,}740-634=138{,}994{,}660{,}106.
$$

In the [ordinary scan](../release/measurements/runs.csv) I asked whether any prime on the inner collar connects to any prime on the outer collar. Four complete runs gave the same negative. With the warm-up set aside, the median engine time was 510.584 seconds. That is still only the crossing question.

Then I ran the [same disk with counting turned on](../source32/README.md). Can we get to the first 59 primes in the collar from zero? Yes, all 59. How many primes belong to the component, including those 634 in the little disk? **103,711,268,594**. The median was 563.102 seconds. This time we can compare both the size and the farthest point with §4 of the 2004 report.

## Counting without estimating density

Let $\pi_j(x)$ count ordinary primes at most $x$ congruent to $j$ modulo 4. In a closed octant, each ordinary prime $1\bmod4$ gives one off-axis point by the two-squares theorem and uniqueness up to signs and permutation. Each ordinary prime $3\bmod4$ gives one axis point, with norm $p^2$. The point $1+i$ contributes once. Thus the number through norm $x$ is

$$
G(x) = {\bf 1}_{x\ge 2}+\pi_1(x)+\pi_3(\lfloor\sqrt x\rfloor).
$$

The inclusive annulus $[a,b]$ contains $G(b^2)-G(a^2-1)$ points. Counting the octant this way avoids both tile overlap and an assumption about local prime density.

- `prime-count.cpp` keeps counts of odd candidates in residue classes 1 and 3 for the distinct quotients $\lfloor x/i\rfloor$ and small integers. At each odd prime $p$, it removes composites with least prime factor $p$. For a cutoff $u\ge p^2$, the cofactors range from $p$ through $\lfloor u/p\rfloor$ among the previous survivors. Multiplication by $p\equiv3\bmod4$ exchanges the two classes. Updating from large $u$ to small $u$ keeps the previous counts available until they have been used.
- `meissel.cpp` takes a second route. It directly sieves the odd integers through 400 million. For each large cutoff here it counts the odd integers coprime to all odd primes up to 20,000 by inclusion and exclusion. Every cutoff is below $20{,}000^3$. The survivors are 1, primes above 20,000 and products of two primes above 20,000. Removing 1 and those products, including prime squares, and restoring the small odd primes gives the counts in each residue class.
- `boundary.cpp` directly sieves five short intervals covering the historical stopping band and the 16-unit shifts of the four relevant radii. It also finds the first point past $L$. A separate small test enumerates lattice points directly through norm one million.

Both main counters agree at the 11 historical cutoffs and at the new outer cutoff. For 10,200 we compare against direct enumeration. In `counts/*.tsv` the columns are $x$, $\pi_1(x)$, $\pi_3(x)$, $\pi_3(\lfloor\sqrt x\rfloor)$, and $G(x)$. The first row is a control at $10^{12}$.

## What would the next line of Tsuchimura's table cost?

Take $E=(3587889,24023000)$ from [Tinsman, Table 3](https://doi.org/10.20944/preprints202612.0779.v1), with coordinates exchanged. I want to do the same calculation for $\sqrt{34}$. I don't have to believe that this is the last prime. I can simply ask how many dots there are up to this one, how many there are one jump farther out and how many I will pay for if I round the radius up.

| Stop at | Largest norm allowed | Gaussian primes in one octant |
|---|---:|---:|
| $E$ | 589,977,476,476,321 | 8,944,822,606,178 |
| One more jump, measured radially | 589,977,759,737,606 | 8,944,826,770,470 |
| Radius 24,289,458 | 589,977,769,933,764 | 8,944,826,920,731 |

The extra step adds **4,164,292** primes. Rounding up adds **150,261** more. The first of these last 150,261 primes is $7207575+23195444i$. Its norm exceeds the middle cutoff by just 155. You could count it as one extra prime generated by a sweep in order of distance. Here we work in squares and take the whole last row of this table.

Both [counts by residue class](counts/disk34.tsv) agree, including the 762,326 axial primes. For the second count I set the sieve limit to 7,100,000,000 and remove primes through 84,000. The largest cutoff is below $84000^3$. A [third check](counts/tail34.txt) marks multiples directly in the two intervening intervals. These are counts of all primes in the region. To count the ones we can **get to** we still have to [follow the connections](../../../verification/source32/CHECKER.md).

Check just the differences with `sh check-34.sh --tail`. Run `sh check-34.sh` for all three calculations. The latter needs about a gigabyte of memory and takes several minutes on one core.

## Checking the K32 evidence

Use a 64-bit Unix shell, a C++17 compiler with `__builtin_popcountll`, and Node.js. These checks run locally without a GPU or a network connection.

```sh
sh check.sh
```

The command recalculates the counts and rates, checks the selected timing and validity fields against the summary, and tests the bad-zone candidates using exact integer endpoints and trial division. For a fresh independent regeneration of the 512 sampled reports per run, pass the path to the repository's compiled `tile_sample_check` executable.

```sh
sh check.sh /path/to/verification/build/tile_sample_check
```

The archived K32 executable used `--allow-uncertified-boundary-band`. Its embedded check was disabled. The separate historical boundary checks passed. The exact checks here also recover all the logged candidate integers and rule out Gaussian prime norms among them. A sample tests local reports. It cannot certify the entire graph or produce a path from the origin.

The six [timing records](counts/timings.json) contain the fields used here and the SHA-256 of each original profile. With the campaign directory available, run `node timing-records.mjs path/to/sampled-audits` to regenerate them. The `records/` files are the original sample sets, manifests, check logs, external boundary logs and summary from `results/k32-tsuchimura-style-widew-20260507/sampled-audits/`. The build ID is `fc52edce6f48`, target `sm_89`. Full-precision timings, the ratios and the source file hashes are in [k32-coverage.json](k32-coverage.json).
