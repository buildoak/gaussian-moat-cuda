# Give the impala a few extra places to land

Suppose I missed a prime somewhere in the middle of the ring. A walk that went through it could disappear. My program could announce a moat where there was none.

Now suppose I made the opposite mistake. I let the impala land on a composite. Quite a few composites, actually. If it **still** cannot get across, I have my answer.

That is the idea behind this second computation. It starts with the two radii and the permitted jump. It reads no TileOps, uses no primality witness table and shares no code with the CUDA campaign. A conventional CPU is enough. A fast one helps.

## The last jump

At inner radius 80,000,000, the [saved walk](../../paper/evidence/witnesses/k36-r80000000-w15782.json) stops at `(6707371, 79734156)`. You can take one more step.

```text
(6707371, 79734156) + (−1, +5) = (6707370, 79734161)
```

Its squared length is 26. The limit is 36. The squared distance of the new point from the origin is 6,402,525,242,690,821.

What would happen if we tried every other route? The [full CPU sweep](evidence/high.json) started from **every** candidate in the inner collar. It examined 992,212,885,574 lattice sites and kept 34,711,155,427 vertices. The farthest reachable point it found was the one above.

There are two pieces of evidence here. The real-prime walk gets us there. The larger graph puts a ceiling on how far *any* such walk could get. For this fixed inner radius, the last outer radius touched by the six-unit collar is

$$
  \sqrt{6\,402\,525\,242\,690\,821}+6
  = 80\,015\,787.210276395076\ldots
$$

That gives integer widths **15,787** and **15,788** on either side of the cut. The octant, the closed collars and the starting set matter. This experiment starts on the inner collar. Whether a walk from the origin reaches that collar is a separate question.

## Fifteen units off the second ring

Run the same experiment from 72,739,560. The original outer radius was 72,772,328. This time the [CPU sweep](evidence/lower.json) kept 65,848,680,155 vertices. Its farthest inner-connected point was `(2533144, 72728205)`. A separate search worked backwards from that point and found a walk on actual Gaussian primes.

Look at the [24,197 coordinates](../direct-walk/lower.json) in order from inside to outside. On 7,823 jumps the impala moves **closer** to the origin. So much for the very tempting idea of letting it jump only outwards.

| Inner radius | Witness at width | First excluded integer width | Largest $x^2+y^2$ reachable from the inner collar |
|---:|---:|---:|---:|
| 80,000,000 | [15,787](../direct-walk/calibration.json) | 15,788 | 6,402,525,242,690,821 |
| 72,739,560 | [32,752](../direct-walk/lower.json) | 32,753 | 5,295,808,621,046,761 |

The original 32,768-unit shell could therefore be shortened by 15 units and still give a negative answer. Removing one more unit lets the second walk touch the outer collar. The [walk verifier](../direct-walk/verify.py) checks both paths and matches their endpoints to the two records here.

The positive extension argument is in [WalkExtension.lean](../../formal/TileOp/WalkExtension.lean). [Overgraph.lean](../../formal/TileOp/Overgraph.lean) proves the mathematical implications, including the sharp cut given a route and an upper bound. The CPU sweep supplies the numerical upper bound. Lean does not execute or verify each instruction of this C++ program.

## What happens when the impala gets across?

Start at radius 66,869,528. The [CPU sweep](evidence/edge65536.json) looked at 3,443,585,271,100 lattice sites. It found a way through its enlarged graph at widths 32,768 and 65,536. The answer printed by the program is `INCONCLUSIVE_SUPERGRAPH_CROSSING`. Fair enough. I gave the impala permission to cheat.

Did it need to? Here are the [42,908 points](../../paper/evidence/release/measurements/a3952f22de7cd0d5a42427bb5037976f2b9f9cdc85529c8c1754ffbca2842146.path.gz) of the shorter walk and the [62,636 points](../../paper/evidence/release/measurements/85c874da5c9fa858aa7765d1335bc46bb5694134ff5b63be66b8ff390b389779.path.gz) of the longer one. Both use actual Gaussian primes. Both start at `(40589, 66869520)`. Can we get to that first point from the origin? The [small separation check](../island/) says no.

## You may visit a prime without finishing there

Take $K=40$ and put the inner circle at 855,000,001. Give me the last prime I can get to. Then put it back and let me **visit** it as often as I like. Where else can I finish?

![The 64 pieces before joining and three endings of one walk](../../paper/figures/ends.svg)

We cut the octant into 64 pieces and numbered them from zero, starting at the vertical axis. Most of the work is in [the interiors](evidence/k40.manifest.json). Here is how to check the joins without repeating those searches.

~~~sh
python3 -B cuts.py
python3 -B change_farms.py
python3 -B edge_replay.py
python3 -B except_two.py
python3 -B ../direct-walk/verify.py --match-k40-sweep
python3 -B ../direct-walk/three_jumps.py --match-sweep
~~~

* `cuts.py` uses the C++ program to reassemble the [64 original sets of contacts](evidence/k40-cuts.tar.xz). The [answer](evidence/k40.json) has to agree byte for byte. With `--python --verbose` it also checks all 63 cuts independently. This takes several minutes.
* [Why send the strips at all?](CUTS.md) The impala starts and finishes on the right. Let it jump a fence once, anywhere. It cannot get to the prime I have in mind. Twice will do. `change_farms.py` finds the two jumps on a walk of 170,698.
* `edge_replay.py` asks for a finish in the last piece, at $x\ge595\,312\,262$ after folding. It checks [the last join three times](evidence/one-jump.json). With the original graph we get T. Removing one edge gives U. Replacing the edge and ignoring T, U and V only when updating the maximum gives D. At this cut, even a walk that enters the last piece from elsewhere cannot improve any of these answers.
* `except_two.py` asks for a finish anywhere. This is where we get J in piece 10. [Ignore J and L when taking the maximum](evidence/except-two.json) and we get H. The script reconstructs the changed contact file, checks it with a separately compiled reader and repeats the Python check of all 63 cuts.
* The last two commands check [the actual routes](../direct-walk/) to the reported primes. Try `last_metre.py` in that directory for the entries U, V and D.

Taken together, the [walk to J](../direct-walk/far40.json) and the enlarged graph give a last integer width of **208,012**. This is a statement about starting anywhere in the specified inner collar. The upper bound depends on having computed the interior components correctly.

To repeat the three modified searches use the ordinary collection of 64 pieces described below and fresh directories for the repetitions. Each search covers trillions of lattice sites. The final line checks the new piece 10 against the other pieces distributed with this version.

~~~sh
python3 -B one_edge.py --jobs 8 --out /tmp/no-jump
python3 -B one_edge.py --jobs 8 --other-ends --out /tmp/other
python3 -B edge_replay.py --parts /tmp/moat-collection --altered /tmp/no-jump \
  --other /tmp/other --out /tmp/moat-result
python3 -B except_two.py --jobs 8 --run /tmp/except-two
python3 -B except_two.py --collect /tmp/except-two
~~~

## Suppose somebody has told me the answer

Here are two of [John Tinsman's last primes](https://doi.org/10.20944/preprints202612.0779.v1).
I would like to check the distances with as little of the disk as possible.
Go one jump past each prime and take the next integer radius. To put the
other circle down, come back 262,144 units. Start on **everything** in
the inner collar that survives our tests, including any composites.

| $K$ | Proposed last prime in our octant | Inner circle | Outer circle | Did we get farther? |
|---:|---|---:|---:|---|
| 34 | (3587889, 24023000) | 24,027,314 | 24,289,458 | [No](evidence/tip34.json). Exact agreement in squared distance. |
| 36 | (33129139, 58086090) | 66,607,390 | 66,869,534 | [Yes](evidence/tip36.json). We even got across. |

```sh
python3 -B tips.py --k 34 --match-tip
python3 -B tips.py --k 36
python3 -B ../direct-walk/guest.py --match
```

At 34 the maximum misses the outside collar. Any walk from zero would
have to get to that collar before it could leave the disk. Go back to
the last time it was strictly inside the inner circle. We allowed its
next landing as a start. So our maximum is an upper bound for that
walk, provided the search is correct. For the other inequality we have
to [get there from one and one](../origin-walk/).

At 36 the same argument breaks. One would be quite entitled to
suspect a composite. Try the third command. We get across on primes
alone. At least one of the free starts has cost us the answer.
`--match-tip` deliberately fails on this run.

These checks read results. To repeat either large computation use a
fresh directory and, for example,

```sh
python3 -B tips.py --k 34 --jobs 8 --run /tmp/ring-34 --match-tip
python3 -B tips.py --k 36 --jobs 8 --run /tmp/ring-36
```

The two runs visit 4,973,907,893,750 and 13,740,609,721,452 lattice sites.
See [Tips](../../formal/TileOp/Tips.lean) for the argument and its premises.

## Inwards

Give me the same outside circle as in the second row. This time, instead
of lending me the primes at the other end, put me down on **any** prime
in the last six units. How far in can I get?

I would hate to have to do the calculation twice. Suppose we have
coloured a group of primes red if it touches the inner band, blue if
it touches the outer one. All along I have kept the farthest prime of
each group, just in case its colour changes to red on somebody else's
farm. Keep the nearest prime too. Whenever a group turns blue I want a
look at that one. A group may of course acquire both colours.

The [two changes to the sweep](wide-direct.cpp.patch) let us do this
and widen the ring to 600,000. The [changes to the file](wide-seam.hpp.patch)
preserve these low points when we move a piece of the calculation
from one machine to another. There is no need to record a second set
of connections. A group touches the outer band if and only if its
highest point does.

The inner circle now has radius 66,269,534. Suppose the lowest blue
point is more than six units outside that circle. Then the impala
cannot go farther in by *leaving* the ring. To leave on the inside
it would first have to come within six units of the circle. What
about leaving on the outside and coming back somewhere else? We
already coloured the point where it comes back blue.

Here are both answers from the [same calculation](evidence/wide36.ends.json).
I had read Tinsman's result when I chose how far in to put the inner
circle. The search starts with the two radii and the jump limit.

| Free start | Which way? | Last point in the enlarged graph | Can I actually get there? |
|---|---|---|---|
| Inner collar | Out | (33,129,139, 58,086,090) | [29,341,098 jumps from one and one](../origin-walk/) |
| Outer collar | In | (39,436,262, 53,289,077) | [860,103 jumps, read in reverse](../direct-walk/#inwards) |

The first point agrees with the proposed last prime at six. The
second is P in §6.19. On the inside the radius is 66,269,534. The
[whole ring](evidence/wide36.json) contains 31,370,154,358,687 lattice
sites. We kept 1,108,645,094,150 of them. Of the 2,909,834 edges across
the 23 cuts, 712,710 joined groups which were still separate.

~~~sh
python3 -B wide36.py --python
python3 -B ../direct-walk/inlet.py --match
~~~

The first command builds the modified program and joins the 24 pieces.
It also makes the joins independently in Python. The second checks a
walk one prime at a time. As before, the joins let us check what we
did with the pieces. The upper and lower bounds still depend on what
we computed inside each of them. There is [a different way of getting
the lower bound](../compare-curves/#outside) using John Tinsman's line.
It will also tell you what happens if I take away just one unit of
the width. [Have a go.](../../paper/evidence/bet/)

To repeat the large calculation itself, choose a fresh place to work.
You can give separate machines different `--chunk` numbers from 0 to 23
instead of asking one to do them all. Bring the files back into the
same directory before the merge.

~~~sh
D=$(mktemp -d)
python3 -B wide36.py --stage "$D/src"
python3 -B "$D/src/reproduce.py" --case wide36 --mode chunks --chunks 24 \
  --all-chunks --slab 64 --jobs 8 --out "$D/parts"
python3 -B "$D/src/reproduce.py" --case wide36 --mode merge --chunks 24 \
  --merge-dir "$D/parts" --out "$D/results"
python3 -B wide36.py --evidence "$D/results" --pack "$D/parts" --python
~~~

## A check you can run in a minute

Run the following commands here on Linux or macOS. The scripts use Python 3.10 or newer, its standard library, `patch`, a POSIX shell, and a C++17 compiler with unsigned 128-bit integer support. Set `CXX` to pick the compiler.

```sh
python3 verify.py --controls
python3 test_records.py
python3 ../direct-walk/verify.py --case calibration --replay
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
| `edge32768` | 36 | 66,869,528 | 66,902,296 | |
| `edge65536` | 36 | 66,869,528 | 66,935,064 | 66,902,296 |
| `k40` | 40 | 855,000,001 | 855,262,145 | |

The table lists runnable configurations. [The evidence directory](evidence/) contains the results actually attached to this release. The tests at 66,869,528 followed [John Tinsman's result](../../reference/tileop-history.md).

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

sites can reach the graph in a single K40 slab. The four six-column strips in a merge need at most $24\cdot185364=4\,448\,736$ entries. In the original K36 sweeps the widest shell had 65,536 units of radial width. A 128-column slab plus five extra columns holds at most $133\cdot46341=6\,163\,353$ opposite-parity candidates.

For the new ring of width 600,000 these bounds must change. There are
at most 424,265 opposite-parity candidates in a column. This number is
divisible by five. Even using only the sieve at 5 leaves at most 339,412
of them. The axis contributes at most 150,001. Thus `--slab 19`, even
with five extra columns, fits by inspection. The same bound of
$24\cdot339412=8\,145\,888$ covers the four strips. We used a wider
slab of 64 with the capacity check in force. The [execution manifests](evidence/)
record observed timing and memory separately.

## Which source ran

The initial K36 sweeps used a standalone program. The shared version adds K40, persistent cuts and merging. One [reverse patch](evidence/k36-original.patch) recovers the exact earlier C++ source. The verifier checks the patch hash and both source identities. The K36 source is identified by its SHA-256, and the shared source by the SHA-256 of `direct.cpp`, `seam.hpp` and `sha256.hpp` concatenated in that order.

Use `--original-k36` with `--mode single` to repeat the initial calculation. The control replays compare selected outputs across both programs. They establish agreement on those inputs only. Checksums detect changes to the recorded artifacts. Checking all the component joins requires rerunning the computation.

A full `NO_CROSSING_IN_SUPERGRAPH` result is independent computational evidence for the negative static-annulus claim. A partial run emits `SLICE_ONLY`. The campaign's [existing verification rules](../README.md) remain unchanged.
