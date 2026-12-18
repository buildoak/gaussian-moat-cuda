# One jump would ruin the whole thing

John Tinsman gives the impala a destination and gives us something much more interesting. A line. Start just below the real axis, go up, left, right or down, one unit at a time, and stop on the diagonal. For $K=40$ the instructions take 12,522,627,569 moves.

Now the question is *where can I jump across it?*

The line is [Tinsman’s](https://doi.org/10.5281/zenodo.24600452). I wrote a separate checker for his six upper certificates. It reads his data, uses the definitions in Sections 2–5 of his format description and has no dependency on his search or checking programs. His [preprint](https://doi.org/10.20944/preprints202612.0779.v1) gives the construction. Checking it and finding it are two different jobs.

## The one I want you to look at

If you want to see why I am so particular about the words *looks prime*, take $K=26$. After the cheap tests on the takeoff points I had 19,600,351 possible jumps to check. After the same tests on the landings I had **one**.

$$
(968433,270458) \longrightarrow (968430,270461).
$$

Three to the left, three up. The squared length is 18. Row 270458 has an inside interval $[968431,973402]$. In row 270461 the neighboring inside intervals are $[967686,967824]$ and $[968431,973403]$. The impala lands on the very last outside cell before the second interval starts.

The landing point has prime norm 1,011,005,817,421. Look at the place the impala took off from.

$$
n = 968433^2 + 270458^2 = 1{,}011{,}010{,}005{,}253.
$$

The strong test to base 2 lets it through. In fact $2^{(n-1)/2}\equiv -1 \pmod n$. Here is the problem.

$$
n=710989\cdot1421977.
$$

The impala was standing on a composite. Run the checker with `--k 26`. It prints the surviving pair and the inside and outside intervals in both rows before trial division settles it.

## The one cell at $K=36$

Start at Tinsman’s endpoint $(58086090,33129139)$. Move one to the right and one down. This tiny move puts us **farther** from the origin while we are still on the inside of his line. Out of that entire region, this is the only lattice point past the endpoint’s norm.

$$
58086091^2 + 33129138^2 = 4{,}471{,}533{,}752{,}283{,}325.
$$

You can see the divisor immediately.

## Six jumps to two places

By the time we get to $K=40$ the picture has flipped. On the inside 1,889,739,176 points close enough to jump out survive the preliminary test. From them we have 69,645,160,115 possible landings outside, counting each takeoff and landing as a pair. After testing the landing I have six pairs left. Look where they end.

| Jumps | Landing | Norm of the landing |
|---:|---|---|
| 4 | $(823965983,131917880)$ | $646369369 \cdot 1077282281$ |
| 2 | $(822837949,136656170)$ | $681046841 \cdot 1021570261$ |

At $K=26$ and $K=36$ we had to look at where the impala was standing. Here the ground disappears on the other side.

[All eight candidate jumps](pairs.json) fit on a page. Each includes one proper divisor. This is a detail of *this* checker’s choice of preliminary tests. It says nothing about how many false positives occurred in Tinsman’s own computation.

## What exactly has to be true

The line can touch itself. Imagine sitting on a lattice point and counting how many vertical sides lie to your right. Count repetitions. Odd means inside. The corner called $(i,j)$ is really at $(i+1/2,j+1/2)$, so its vertical side lies between columns $i$ and $i+1$.

Work in the octant $x\geq b\geq 0$, with $b$ the row number. Apply the parity rule in the prescribed norm band. Everything below the band belongs to the inside, everything at or above its upper limit belongs to the outside. This gives a set $I$. There is no need to decide whether the curve is simple.

1. The point $1+i$ belongs to $I$ because its norm is 2 and the lower limit exceeds 2. Check that the named endpoint $P$ is a Gaussian prime in $I$.
2. Check every possible jump between the two sides. For each one at least one end has to be composite or otherwise fail to be a Gaussian prime.
3. In every inside interval, start at its right end. While $x^2+b^2>N(P)$, check the point by trial division and step left. This works because the norm increases in $x$ here. At $K=40$ the number of cells to check this way is **three**.

I have given the impala every prime on the inside as a possible starting point for that last jump, including the ones it might never reach. The first jump taking a walk outside would contradict step 2. The third step bounds the norm of every prime inside. To prove equality one also needs the [walk to the endpoint](../compare-paths/).

Why only one octant? Take absolute values and put the larger coordinate first. This preserves the norm and Gaussian primality. Taking absolute values contracts distances. Matching large with large and small with small maximizes the dot product, so sorting also cannot increase the distance. A jump between the two sides anywhere would therefore produce a jump between the two sides here. This deals with both the axis and the diagonal.

## Where to spend the work

Fix a row $b$ inside and a possible landing row $r\geq0$ with $(r-b)^2\leq K$. The horizontal allowance is

$$
d=\left\lfloor \sqrt{K-(r-b)^2} \right\rfloor.
$$

Take an outside interval $[l,h]$ in row $r$. A point in row $b$ can land there exactly when its column lies in $[l-d,h+d]$. Subtract all these expanded intervals from the inside intervals, for all landing rows. What survives the subtraction is safe. Go back to the points we removed. These are the only ones that can cause trouble.

For each such point that survives the primality filter, intersect every outside interval with $[x-d,x+d]$ and check the possible landings. The final outside interval extends beyond every reachable column. A sliding window of 13 rows is enough, since the largest vertical displacement is six. The two-worker option assigns even and odd starting rows separately. Both workers reconstruct the entire sequence of rows and must agree on its hash.

The filter is deliberately one-sided. A small proper divisor or a failed strong test to base 2 proves a norm composite. Every prime passes the latter since a nonzero residue raised to $n-1$ is 1 modulo a prime $n$, and the only square roots of 1 are $\pm 1$. Repeated squaring from the odd part of $n-1$ therefore starts at 1 or visits $-1$ before the first 1. A pass merely keeps the cell. If both ends survive, trial division settles the pair. On the real axis the test is on the coordinate itself, which must be prime and 3 modulo 4.

The fast squaring in `curve.cpp` works modulo odd $n<2^{62}$ with $R=2^{64}$. If $p$ is the square of a residue, choose $q=-p/n \pmod R$ using the inverse of $n$. Then $p+qn$ is a multiple of $R$, fits in 128 bits, and dividing by $R$ gives a number below $2n$. One subtraction suffices. [The small tests](unit.cpp) compare this code with plain modular exponentiation.

## Reproduce the check

Get `moat_curve_r20-r36.zip` and `moat_curve_r40.zip` from the [Zenodo record](https://doi.org/10.5281/zenodo.24600452) and leave them zipped. The first file is enough for every case through $K=36$. The two files together occupy about 1.61 GB. The source is John Tinsman’s [*Gaussian Prime Moat Certificates: K20–K40*](https://doi.org/10.5281/zenodo.24600452), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). I transcribed the expected fields and hashes into [claims.json](claims.json) and derived the example rows, individual cells and counts from the curves. [below.txt](below.txt) is a new intersection of the exterior of his $K=36$ region with the disk of radius 66,294,379, with the axes exchanged. No archive is bundled here.

Use Python 3.10 or later, a C++17 compiler with unsigned 128-bit integers, `pkg-config`, zstd and OpenSSL libcrypto. From this directory run

```sh
work=$(mktemp -d)
c++ -std=c++17 -O3 -pthread curve.cpp -o "$work/curve" $(pkg-config --cflags --libs libzstd libcrypto)
c++ -std=c++17 -O3 -pthread unit.cpp -o "$work/unit" $(pkg-config --cflags --libs libzstd libcrypto)
"$work/unit"
python3 -B test_check.py "$work/curve"
python3 -B check.py --receipt-only
python3 -B pairs.py
```

Those commands need no deposited data. The tiny curve encloses $8+7i$. Change the permitted squared distance from 1 to 2 and the test has to find a jump from $8+3i$ to $9+4i$. Their norms are 73 and 97.

To replay a small case and then all six, set `data` to the directory with the original ZIPs.

```sh
python3 -B check.py "$data" "$work/curve" --k 32
python3 -B check.py "$data" "$work/curve" --jobs 2 2>"$work/trace.log"
python3 -B pairs.py "$work/trace.log"
```

With no arguments, `pairs.py` checks the jump lengths, base-2 screens, proper divisors and pair counts in the saved data. With the log of a fresh six-curve run it also checks that the *same pairs* were found. The sweep itself checks which side each endpoint lies on.

For the [small drawing](../../paper/figures/build-escape.mjs) and [its Lean companion](../../formal/TileOp/ApparentExit.lean), there is a quicker check. It uses the smaller ZIP and the `zstd` command. The 11 rows at $K=26$, three example side lists across the two curves and the one cell past the cap at $K=36$ can all be recovered in seconds.

```sh
python3 -B details.py "$data" --sources ../.. > "$work/details.json"
cmp details.json "$work/details.json"
```

[details.py](details.py) reads the moves independently. To find the extra cell it keeps every vertical side whose column $x$ and row $b$ satisfy $x\geq b\geq 0$ and $x^2+b^2>N(P)$. For a cell beyond the cap only such sides can be to its right. Counts of right and up moves bound both coordinates throughout each block. Skipping a block is safe if the box misses the requested rows and cannot contribute a side beyond the cap. The script checks the local data used by the figure and proofs. It does not test the whole region for jumps.

To recover the three $K=40$ cells above the cap, use just the larger ZIP. This reads all 12.5 billion moves and looks only for the tail beyond $P$. It avoids the more expensive jump test.

```sh
python3 -B details.py "$data" --k40-tail > "$work/tail40.json"
cmp tail40.json "$work/tail40.json"
```

Where along that rather long curve are the three cells? All in one column. Start at $P=(825296609,125815370)$ and go straight up one, two and three squares. The three norms end in 2, 5 and 0. That takes care of all three.

The harness pins the archive and index hashes. Before use, each part must match the SHA-256 in the index. The first pass checks every frame, move, segment join, bounding box and corner extremum. Subsequent passes rebuild the vertical sides in row bands, checking each reused frame against its first-pass digest. The specified binary64 operations reproduce the two norm-band limits in [claims.json](claims.json). All tests on the resulting region use integer comparisons. The canonical SHA-256 covers the v1 header and every maximal in-band interval in order, with duplicate sides cancelled. It is checked against the published value.

[receipt.json](receipt.json) records the observed counts. The `--receipt-only` command compares the recorded results with the published fields and checks count consistency. Only the commands with the downloaded archives repeat the upper-bound calculation.

The $K=40$ run took 12,063 seconds on a shared Mac using two workers at low priority. Peak resident memory was 1.31 GB. Allow several hours. The ZIPs stay compressed on disk.

## Outside

What happens if we start at the **other** end of the problem? At six units, keep the impala within one jump of radius 66,869,534 to begin with. Send it in towards zero. I have [a walk](../direct-walk/inlet36.json.gz) I can read backwards. It gets to the two primes

| In our usual coordinate order | Norm |
|---|---:|
| Q = (39,436,265, 53,289,076) | 4,394,944,618,084,001 |
| P = (39,436,262, 53,289,077) | 4,394,944,488,044,573 |

Could we get to a third one this close to zero in the octant? I'll give you as many jumps as you like. You may go outside the disk, fold, come back, do anything you please.

Tinsman's line gives us a head start. Every prime on the inside has norm at most 4,471,533,702,369,421. Even the inner edge of the starting band has squared radius 4,471,533,774,942,784. We have to be on the outside. And we have already checked that we can't cross the line.

How much of the outside do we have to worry about near P?

![The two groups of squares through radius 66,294,379, drawn on different scales. Each red prime is isolated.](../../paper/figures/below.svg)

Here are the [386 intervals](below.txt). Each row lists the first coordinate followed by an inclusive interval of second coordinates. Stop reading wherever you like in [the script](below.py) and change the question.

| On the outside | Sites | Of which primes |
|---|---:|---:|
| Strictly below the norm of P | 31,667 | 1,006 |
| Through 66,294,378² | 31,825 | 1,013 |
| Through the norm of Q | 31,977 | 1,023 |
| Through 66,294,379² | 32,144 | 1,030 |

Cross P and Q off the last list. At each remaining prime, follow **every** possible jump, even when you leave the blue squares. Stop only when you have accounted for all the neighbours of every prime you reached. I get [55 components](below.json), with 87,058 primes altogether. The greatest norm among them is 4,395,362,597,806,417. This settles the question in the negative. We can dispense with the [large sweep](../direct-annulus/#inwards) for this check.

Using the four rows in turn, we can bound the norm, predict the first prime, identify the next one and even say exactly when we gain the second choice. Only P can get across the ring of width 575,162. We have **one** possible first prime in the octant. Move the inner circle out by one unit and now I can start by making the first jump on our walk or by omitting it. These are all the choices. [Here are the 81 different candidates](starts.csv) from the outside in the three starting collars put together. A blank in the last two columns means we have a walk to the rim. For the others the size and greatest norm of the whole component are given.

Where does the figure 4,395,362,597,806,417 come from? Take the **second** nearest prime on the list. Follow [this road](../../formal/enclosure/road.csv), or [make it one jump shorter](../../paper/evidence/runner/). The norm of its last prime is the number in question. For a proof that none of the 1,028 can do better, start with the same 386 intervals and [draw a much smaller picture](../../formal/enclosure/). At this point you can put the large ZIP away.

To run the small search, use

~~~sh
python3 -B test_below.py
python3 -B below.py
~~~

This assumes the interval list. To derive it too, set `data` to the directory containing the smaller ZIP. Use the same C++ and library setup as above. These commands also check all the possible exits across the original line and the positions on the new walk.

~~~sh
work=$(mktemp -d)
c++ -std=c++17 -O3 -pthread curve.cpp -o "$work/curve" $(pkg-config --cflags --libs libzstd libcrypto)
c++ -std=c++17 -O3 -pthread below.cpp -o "$work/below" $(pkg-config --cflags --libs libzstd libcrypto)
python3 -B check.py "$data" "$work/curve" --k 36
python3 -B below.py --extract "$data" "$work/below"
python3 -B ../direct-walk/inlet.py
~~~

[The extractor](below.cpp) rebuilds the canonical region. While reading each row it intersects the gaps with the disk of radius 66,294,379. Every coordinate in that intersection is printed, by intervals. The Python search uses integer arithmetic, 112 nonzero displacements and the twelve prime bases of the walk checker. Every tested neighbourhood stays off the axes and in the octant. The even norms encountered here exceed two. The digest in `below.json` covers the sorted list of distinct reached points, one pair per line in decimal with a space between the coordinates and a final LF on each line.

[The proof in Lean](../../formal/TileOp/Below.lean) explains which checks are necessary. For the nearest prime on the outside, try `isolated`. For the distinction between the two starting primes see `forced`, `one_more` and `three`.
