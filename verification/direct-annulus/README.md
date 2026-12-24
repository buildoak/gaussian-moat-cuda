# Can the impala cross if we let it land on some composites?

Missing one prime could break a crossing. Adding extra sites has the opposite effect. A negative answer in a graph containing every Gaussian prime and every permitted jump also rules out a crossing in the prime graph. A positive answer would need a separate check.

This CPU calculation starts with the radii and the jump limit. It reads no tile reports, uses no primality witness table and shares no code with the CUDA campaign. All three saved searches report `NO_CROSSING_IN_SUPERGRAPH`.

| Record | Lattice sites | Sites retained | Largest squared distance reached from the inner collar |
|---|---:|---:|---:|
| [K = 36, calibration](evidence/high.json) | 992,212,885,574 | 34,711,155,427 | 6,402,525,242,690,821 |
| [K = 36, lower annulus](evidence/lower.json) | 1,872,441,692,494 | 65,848,680,155 | 5,295,808,621,046,761 |
| [K = 40](evidence/k40.json) | 176,060,727,311,663 | 5,449,751,079,571 | 731,380,735,381,615,493 |

These are results for finite annuli. The conclusion depends on the correctness of the searches. For each row, the [64 saved pieces](CUTS.md) let us check every join between pieces again. Try following a single point across [the cut between pieces 60 and 61](../../paper/evidence/seven/) of the first row.

Did the extra sites help? We can [walk to all three reported points on primes alone](thresholds/). For each fixed inner circle the walk and the upper bound from the wider search put the change of answer between two consecutive integer outer radii (§D.4).

## Check records and controls

Run the following commands here on Linux or macOS. The scripts use Python 3.10 or newer, its standard library, `patch`, a POSIX shell, and a C++17 compiler with unsigned 128-bit integer support. Set `CXX` to pick the compiler.

```sh
python3 verify.py --controls
python3 test_records.py
python3 cuts.py --case high
python3 cuts.py --case lower
python3 cuts.py --case k40
```

`verify.py` checks the attached records, recomputes the number of lattice sites independently and verifies the recorded endpoint, threshold arithmetic and run metadata. With `--controls` it also compiles the initial and shared implementations and compares their output on small and high-radius regions. These checks leave the contents of the large components to a full rerun.

For a small end-to-end example, use a fresh output directory each time.

```sh
python3 reproduce.py --mode single --case demo --out /tmp/moat-one
python3 reproduce.py --mode chunks --case demo --chunks 8 --all-chunks --out /tmp/moat-parts
python3 reproduce.py --mode merge --case demo --chunks 8 --merge-dir /tmp/moat-parts --out /tmp/moat-joined
cmp /tmp/moat-one/demo.json /tmp/moat-joined/demo.json
```

The demonstration returns `INCONCLUSIVE_SUPERGRAPH_CROSSING`. You have just seen why the method works in one direction. If somebody claims a crossing, ask to see the walk and check every prime.

## Repeat a full sweep

These jobs cover hundreds of billions to hundreds of trillions of sites. Pick a case and a thread count appropriate for your machine.

| Case | Squared jump | Inner radius | Outer radius | Other outer radii checked in the same sweep |
|---|---:|---:|---:|---|
| `high` | 36 | 80,000,000 | 80,015,790 | 80,015,782 and 80,015,788 |
| `lower` | 36 | 72,739,560 | 72,772,328 | |
| `k40` | 40 | 855,000,001 | 855,262,145 | |

For a single machine, run

```sh
python3 reproduce.py --mode single --case high --jobs 8 --slab 64 --out /tmp/moat-high
python3 verify.py --dir /tmp/moat-high
```

For several machines, assign each chunk number from 0 through 63 exactly once. Here is a worker taking two of them.

```sh
python3 reproduce.py --mode chunks --case k40 --jobs 32 --slab 64 \
  --machine host-a --chunks 64 --chunk 0 --chunk 2 --out /tmp/moat-host-a
```

After copying the numbered files from all the workers into one directory, use

```sh
python3 reproduce.py --mode merge --case k40 --chunks 64 \
  --merge-dir /tmp/moat-collection --out /tmp/moat-result
python3 verify.py --dir /tmp/moat-result
```

You can check the first worker's result while the others run. The first of 64 chunks at K40 covers columns 0 through 9,449,399. Rebuild its two cuts locally and compare its summary.

```sh
sh build.sh 40
./direct40 --inner 855000001 --outer 855262145 --cutoff 4096 \
  --x-begin 0 --x-end 9449400 --merge /tmp/moat-host-a/000.seam > /tmp/moat-first.json
cmp /tmp/moat-first.json /tmp/moat-host-a/000.json
```

A worker writes `.json`, `.machine.json`, `.log`, `.seam` and `.sha256` files for each chunk. The collector also accepts one `machines.json` mapping the zero-padded chunk numbers to the machine records. A machine record contains a short label `machine`, thread count `jobs` and slab width `slab`. Optional fields are `cpu`, `compiler`, `binary_sha256`, `started_utc` and `finished_utc`. Supply UTC times in ISO 8601. See [the receipt format and direct commands](CHECKPOINTS.md).

The wrapper compares a fresh complete output byte for byte with the published JSON whenever the case has an attached result. Read the integers with an arbitrary-precision parser. Some of them exceed the exact range of a JavaScript number.

## How a site gets in

Write $n=x^2+y^2$. The sweep takes all integer points with $0\le x\le y$ and $r^2\le n\le R^2$. At fixed $x$ this is one closed interval in $y$. Integer roots give the ends. [geometry.cpp](geometry.cpp) recounts the sites by subtracting two disks, following the upper ordinate down one step at a time.

* On the axis, the coordinate itself must be a rational prime congruent to 3 modulo 4. Trial division decides this exactly.
* On the diagonal, keep only $(1,1)$.
* Elsewhere, the coordinates must have opposite parity. Strike out norms divisible by odd primes up to $\min(4096,r^2-1)$. A divisor in this range is strictly smaller than the norm.
* For these off-axis, off-diagonal sites keep each survivor for which $2^{n-1}\equiv1\pmod n$. Every remaining prime passes by Fermat's little theorem.

Try the point `(30530926, 73950135)` from the 80-million ring.

```python
n = 30530926**2 + 73950135**2
assert n == 56571901 * 113143801
assert pow(2, n-1, n) == 1
```

This is an actual extra landing place. The check deliberately leaves it in.

For a prime $p\equiv1\pmod{4}$, the sieve finds $t^2\equiv-1\pmod p$ and crosses out the progressions $y\equiv\pm tx\pmod p$. For $p\equiv3\pmod{4}$, divisibility requires both coordinates to vanish modulo $p$. The Fermat calculation uses Montgomery reduction with radix $2^{64}$. Even at the largest supported radius the norm is at most $10^{18}<2^{60}$, so $8n<2^{64}$. The [tests](test_direct.cpp) compare this implementation with ordinary modular arithmetic. They also construct small graphs by testing distances directly and walking adjacency lists. Try `sh test.sh 36` and `sh test.sh 40` to run them.

## How a component gets across

Split the octant into disjoint vertical slabs. For every pair of columns at horizontal distance $d\le6$, compare the sorted lists of retained ordinates. Join exactly those pairs with vertical difference at most $\lfloor\sqrt{K-d^2}\rfloor$. Within one column join every pair at most six units apart. This counts every undirected edge once.

Each component remembers whether it contains an inner-collar site and its farthest point. Equal norms are resolved by the lexicographically smaller coordinate. Every time two components meet, update both facts and the running maximum. That last step matters. A component can disappear from the working set without ever touching another slab.

A jump changes $x$ by at most six in both experiments. Six columns on each side of a cut therefore contain every possible endpoint of a cross-cut edge. The program saves **every retained coordinate** in these columns and the component it belongs to. A short final remainder of one to five columns is folded into the previous slab. A second pass can join whole chunks by precisely the same rule.

Call the maximum of $x^2+y^2$ in any inner-marked component $M$. It appears as `max_inner_connected_norm_sq` in the JSON. The radial tests are integer comparisons

$$
 n\le r^2+K+\lfloor\sqrt{4Kr^2}\rfloor,
 \qquad n\ge R^2+K-\lfloor\sqrt{4KR^2}\rfloor.
$$

For a smaller integer outer radius $r+13\le T\le R$, use the second test with $M$ and $T$. The two collars are disjoint. If a path from the inner collar first reaches radius at least $T-\sqrt K$, its predecessor was strictly inside that radius. One jump takes it to a point of radius less than $T$. The prefix therefore stays in the smaller shell. This is why a single sweep answers the nested questions. The supported integer widths start at 13.

## How much has to fit

A slab has a checked limit of 8,388,608 vertices. Exceeding the limit aborts the run. The default wrapper width of 64 is sufficient even for the wide K40 case. Two points on a vertical section of this octant differ in ordinate by at most $\sqrt2$ times their radial difference. At width 262,144 this gives at most 370,728 ordinates and 185,364 opposite-parity candidates per column.

Now use just the sieve at 5. If $5\mid x$, at most four of each five candidates survive. Otherwise at most three do. Among 69 consecutive columns, including a possible short remainder, at most 14 have $5\mid x$. The axis contributes at most 65,537 sites. Since $185364=5\cdot37072+4$, even the last incomplete group of five fits the bounds below. Consequently at most

$$
 14\cdot148292+55\cdot111219=8\,193\,133
$$

sites can reach the graph in a single K40 slab. The four six-column strips in a merge need at most $24\cdot185364=4\,448\,736$ entries. The same bound covers the narrower shells at K = 36 with this slab width.

## Which source ran

The initial K36 sweeps used a standalone program. The two repeats with 64 pieces used the shared program. The [first](evidence/high.cuts.json) and [second](evidence/lower.cuts.json) repeat each used six workers on a single Apple M4 Pro with slabs 96 columns wide. In both cases the final JSON agrees byte for byte with the standalone result. The manifests retain the different timings and source identities.

We also repeated both sweeps in one piece using four workers on an Apple M4 Pro and slabs of 64 columns. The shared program again gave the same two JSON files. See the complete progress logs for the [calibration](evidence/high.slab64.txt) and [lower annulus](evidence/lower.slab64.txt). The default check compares their digests, final counters and timings with the whole-sweep manifests. Other jobs were active during these repetitions. We use the runs to test agreement of the answers.

The standalone program covers just K36. The shared version adds K40, persistent cuts and merging. One [reverse patch](evidence/k36-original.patch) recovers the exact earlier C++ source. The verifier checks the patch hash and both source identities. The K36 source is identified by its SHA-256, and the shared source by the SHA-256 of `direct.cpp`, `seam.hpp` and `sha256.hpp` concatenated in that order.

Use `--original-k36` with `--mode single` to repeat the initial calculation. The control replays compare selected outputs across both programs. They establish agreement on those inputs only. Checksums detect changes to the recorded artifacts. Checking the connections inside all the pieces requires rerunning the computation.

A full `NO_CROSSING_IN_SUPERGRAPH` result is independent computational evidence for the negative static-annulus claim. A partial run emits `SLICE_ONLY`. The campaign's [existing verification rules](../README.md) remain unchanged.
