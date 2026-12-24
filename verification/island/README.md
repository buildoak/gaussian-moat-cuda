# The island of 215,967,229 primes

The walk locates one prime in the component. The boundary check rules out escape. A separate census supplies the count. All three calculations use jumps of at most six.

## How did the impala get to the first prime?

I can show you [62,636 Gaussian primes](../../paper/evidence/supplement/measurements/85c874da5c9fa858aa7765d1335bc46bb5694134ff5b63be66b8ff390b389779.path.gz), in order, taking the impala across an annulus 65,536 units wide. You can check every single jump. The longest is six.

The [original GPU receipts](../../paper/evidence/supplement/) identify both walks. For a proof of separation entirely in the Lean kernel, see the [archived alternative drawing](../../paper/evidence/supplement/README.md#historical-checks). For a shorter exercise, [let the impala make one jump of squared length 40](../../paper/evidence/supplement/exercises/split.html). The new island has just four primes.

Here is the beginning of the walk.

```text
(40589, 66869520)
(40589, 66869526)
(40590, 66869531)
```

Six up. Then one to the right and five up. Fine.

**How did I get the impala to `(40589, 66869520)`?**

I put it there.

This is a perfectly legal thing to do in my annulus experiment. I can start at any prime in the inner collar. But what if I had asked it to walk there from zero?

## Seven seconds

Reading [John Tinsman's paper](https://doi.org/10.20944/preprints202612.0779.v1), in particular §§3.7–3.9 on moat curves, prompted this check. I chose the inner radius 66,869,528 after seeing his result. The two walks and the calculation below are reproducible from the files here.

The answer for this particular starting point is **no**. Here is the whole separation check, run from this directory on Linux or macOS with a C++17 compiler supporting unsigned 128-bit integers.

```sh
c++ -O3 -std=c++17 check_cut.cpp -o /tmp/check-cut
/tmp/check-cut island.cut > /tmp/checked.json
cmp /tmp/checked.json checked.json
```

It took 7.2 seconds on one Apple silicon core in my first check. The time on your machine will vary. The two files needed for the calculation are [the checker](check_cut.cpp) and [841,805 bytes of data](island.cut). The output to compare against is [here](checked.json).

## How far apart can two consecutive primes be?

Here are four more points to try, in order of distance from zero.
I have skipped some primes between B and C.

| Point | Coordinates | Squared distance | Can I get there from one and one? |
|:---:|---:|---:|:---:|
| A | (33,128,478, 58,085,963) | 4,471,475,152,233,853 | Yes |
| B | (34,036, 66,869,081) | 4,471,475,152,233,857 | No |
| C | (25,266, 66,869,101) | 4,471,477,306,918,957 | No |
| D | (33,128,500, 58,085,969) | 4,471,477,306,918,961 | Yes |

What have I skipped between A and B? **Nothing.** The norms
of all the Gaussian primes this far out leave remainder one on division by
four. The same goes for C and D. In each pair the two radii agree to
within three hundred-millionths of a unit. The points themselves are
more than 34 million units apart.

First get to [Tinsman's six-unit endpoint](https://doi.org/10.20944/preprints202612.0779.v1)
by [this road](../origin-walk/). Now walk down the first 416 lines
of [a short file](from-tip.txt). The first line gives your current
position, so you have made 415 jumps. Line 417 takes you to A.
Go back to line 416 and follow lines 418 to 422. You are at D.
As for B and C, try giving the previous checker a different point.

```sh
/tmp/check-cut island.cut 34036 66869081
/tmp/check-cut island.cut 25266 66869101
python3 -B verify.py
```

Neither point can be reached from the origin. The same drawing works
for all three questions. We need no upper bound on the reach from the origin.

Can B get to C? Can either get to the prime at which we started this whole
exercise? We have a road [from B to C](to-c.txt) in 6,751 jumps and one
[from B to the starting prime](to-seed.txt) in 3,423. They coincide for the
first 194 jumps. To get from A to D we need only the last six jumps
described above, going back one and then forward five.

You can therefore check that the four primes belong to two different
components **without** first walking out here from the origin. Start at
A and try to get to B. The point at A is outside the drawing. To get to B
you would have to make a jump which the drawing rules out.

The Python check proves primality on these walks by recursive certificates.
See the [archived Lean version](../../paper/evidence/supplement/README.md#historical-checks). For the two roads on the
island, try the breadth-first search in [roads.cpp](roads.cpp).

```sh
c++ -O3 -std=c++17 roads.cpp -o /tmp/roads
/tmp/roads C    | cmp to-c.txt -
/tmp/roads seed | cmp to-seed.txt -
```

To find the two pairs yourself try `python3 -B adjacent.py`. It
looks for prime neighbours in the list of possible norms and asks
whether the two squares land in our drawing.

## What is in those 841,805 bytes?

A drawing on squared paper.

Put a little square around each lattice point. Its centre is the point. Colour some of the squares. Colour the first prime of our walk and leave $1+i$ uncoloured. Now try every possible jump from a coloured square to an uncoloured one.

If even one such jump joins two Gaussian primes, the drawing fails. Otherwise, how is the impala going to change colour?

There is an annoying number of coloured squares, 5,391,421,281. Luckily, a prime sitting twenty units inside the drawing cannot possibly jump out. We can forget about it.

Work in the octant $0\le x\le y$. Taking absolute values and sorting the two coordinates preserves primality and can only shorten a jump. Consecutive points that coincide after folding can be collapsed. This is why a walk in the plane cannot sneak round the drawing by going to negative $x$. The drawing is far above the diagonal.

Read each column as a list of half-open intervals. On the axis, for instance, the entire list is $[66\,899\,195,66\,949\,285)$. Those are the ordinates of the coloured squares. Here is the actual rule for deciding which ones to examine.

| Horizontal distance $a$ | 0 | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---:|---:|---:|---:|---:|---:|---:|
| Largest vertical distance $d$ with $a^2+d^2\le36$ | 6 | 5 | 5 | 5 | 4 | 3 | 0 |

Say the impala wants to jump four units to the right. Look at the coloured intervals **four columns to the right**. Shorten each one by four at both ends. If the impala's present height is still in one of these intervals, every landing spot in that column is coloured.

Do that for the thirteen possible signed horizontal offsets, skipping negative target columns. Keep a starting square if it could jump out for at least one offset. This leaves **17,142,398** squares.

The checker can afford to be quite generous with the word “prime”.

* On the axis it checks that the ordinate is prime by trial division and is 3 modulo 4.
* Elsewhere it takes $n=x^2+y^2$. It rejects even $n$, tries every odd divisor from 3 through 79, and requires $2^{n-1}\equiv1\pmod n$. Every norm here exceeds 79.

All Gaussian primes in the strip survive. Some composites can survive too. That only makes the test harder to pass.

Of the starting squares, 689,311 survive. For each, take the 112 nonzero integer offsets with squared length at most 36 and keep just the jumps out of the coloured set in the folded octant. Of the resulting **21,176,032 pairs**, zero have a surviving landing spot.

That is the whole argument. In the archived [Island.lean](../../paper/evidence/supplement/README.md#historical-checks), `Outline.probe_keeps` proves why the arithmetic is safe, `Outline.runs_cover` and `Outline.in_band` justify the interval reduction and `Outline.cut` gives the separation once the check has passed.

We also [ran this test in Lean](../../paper/evidence/supplement/README.md#historical-checks). The compiled checker reads the same packed drawing. It accepts the original and rejects a drawing with just one square erased, the one at $66\,899\,419i$. In [IslandCheck.lean](../../paper/evidence/supplement/README.md#historical-checks) the kernel proves what acceptance means for any drawing. The Boolean result on this particular file comes from running the program.

## Draw it yourself

`island.cut` starts with the ASCII line `gaussian-cut-v1 29891 66960015 3367064` followed by a newline. Begin at the corner $(29891,66960015)$. Read 3,367,064 steps, four per byte, **least significant two bits first**. The codes 0, 1, 2, 3 mean east, north, west and south. Subtract $1/2$ from both corner coordinates when plotting the drawing on top of the primes.

For a horizontal step from $x$ to $x'$ at height $y$, toggle the endpoint $y$ in column $\min(x,x')$. Two toggles at the same height cancel. Sort the remaining endpoints and pair them in order, including the lower end and excluding the upper one. The result is 829,875 intervals. This definition also works when the pencil retraces a segment.

[outline.py](outline.py) reads the drawing with the Python standard library. Try a single column, or import the functions and use them to draw the outline.

```sh
python3 outline.py --column 0
```

```python
from outline import corners, decode, intervals, contains

columns = decode()
print(contains(columns, (40589, 66869520)))
print(sum(hi - lo for x, lo, hi in intervals(columns)))
vertices = ((x - 0.5, y - 0.5) for x, y in corners())
```

## How to repair a hole by making it bigger

Erase the square at $66\,899\,419i$. The checker finds a jump from the square four units above it. Was that a way to reach my walk from zero?

![The eleven primes, with one and then all eleven uncoloured. The same five edges change colour at one endpoint only in the middle drawing.](../../paper/evidence/supplement/figures/puncture.svg)

Take the jumps from that prime until you run out of places to go. There are just eleven. The [archived proof in `Puncture.lean`](../../paper/evidence/supplement/README.md#historical-checks) checks the entire component in the full plane, including every possible way out. We have managed to break the certificate a long way from either of the two primes we were trying to separate.

Now leave that square alone. Uncolour the other ten primes in its component. The very same test passes. In the folded drawing this means erasing seven squares in all, three on the axis and four to its right.

```sh
python3 -B puncture.py
```

The [experiment](puncture.py) checks that only these squares changed. It tries both variants with the C++ checker. To try them with the Lean program too, build it using [the archived instructions in `formal/island/README.md`](../../paper/evidence/supplement/README.md#historical-checks) with `--save /tmp/island-check`. Then run `python3 -B puncture.py --lean /tmp/island-check`.

## Where I got the drawing

I started with a rectangle. The first attempt ended at $x=98\,303$. The component got to the right edge of it. So I made the rectangle wider.

The next time the last point of the component in the horizontal direction had $x=107\,864$. The scan went on to $107\,871$. Seven empty columns, as far as our component was concerned. Six would have been enough.

Then I needed a way of showing you the result without asking you to repeat the entire search. [generate.cpp](generate.cpp) paints the sites and the line segments joining them on small pieces of squared paper. It starts at the top of the square around $(29891,66960014)$ and follows the outside of the painted region. It took **223,151,856** pencil strokes to get round it.

This is where it pays to be lazy. If the pencil comes back to the same connected patch of blank paper in a $128\times128$ square, can I erase the detour? I keep track of how many times, modulo two, it has crossed a ray from the starting prime. I want the prime to stay inside. I can then join the two ends locally by a short route along the grid. This got the drawing down to **3,367,064** strokes.

The checker receives only the drawing. Give it a drawing made by an entirely different method and it will ask the same question about all possible jumps out.

## One small excursion to the axis

Take point number 43,533 of the longer walk, counting the first point as one. It is $(310,66903267)$. In [another 91 jumps](axis-branch.json) we can reach $(0,66903163)$.

Reflect the whole thing in the imaginary axis. The impala can walk to the axis and walk back along the reflection. The two copies have exactly one common point. From this walk and its branch alone we have $2(62\,636+91)-1=125\,453$ distinct sites in a connected set. The drawing puts that set on an island.

Both the [shorter walk](../../paper/evidence/supplement/measurements/a3952f22de7cd0d5a42427bb5037976f2b9f9cdc85529c8c1754ffbca2842146.path.gz) and the longer one start at the same prime. The last thirty primes of the shorter walk are new. Keep them and their reflections. Now we have **125,513** different primes in the same component. [Check the lists](#repeat-the-checks). The same cut works for both walks. It says nothing about where the component of the origin ends.

## Count this particular island

The cut tells us the impala is stuck. How much room has it got?

I counted twice in a smaller rectangle, $0\le x\le107\,871$, $66\,845\,884\le y\le66\,960\,022$. Both runs use [measure.cpp](measure.cpp). The program sweeps the rectangle column by column. A jump changes $x$ by at most six. So periodically I can throw away every column except the last six, keeping the connections, counts and extreme points of the components that still touch them. When the starting component disappears from those six columns, I am done.

This is 12,312,402,208 lattice sites. The [first run](upper.json) uses the larger graph from the [direct annulus check](../direct-annulus/), including the small-divisor sieve through 4,096 and the base-2 Fermat test. Axis primality is exact in both runs. The [second run](primes.json) gives every surviving off-axis norm the strong Miller–Rabin test to the first twelve prime bases, from 2 through 37.

There is a reason for the number twelve. The smallest composite that passes all twelve is $318\,665\,857\,834\,031\,151\,167\,461$ by [Sorenson and Webster, Theorem 1.1](https://arxiv.org/pdf/1509.00864#page=2). Our norms are below $2^{54}$. This use of the [published threshold](https://doi.org/10.1090/mcom/3134) belongs to the count. The separation check above uses no such result.

| What I counted | Larger graph | Primes |
|---|---:|---:|
| Sites retained in the rectangle | 434,997,661 | 434,997,656 |
| Sites connected to the starting point | 107,983,663 | 107,983,662 |
| Of those, on the imaginary axis | 95 | 95 |
| After reflection in that axis | 215,967,231 | 215,967,229 |

The last row needs a little care. Both searches stay between $y=66\,845\,892$ and $y=66\,960\,014$, with $x\le107\,864$. No six-unit jump from there can reach a diagonal or get out through any of the three exposed sides of the rectangle. In the full plane a walk starting here therefore stays in the sector $y>|x|$. Its fold is simply $(|x|,y)$. The two copies meet on the imaginary axis, so they belong to one component. Count each of the 95 shared points once.

In other words, **215,967,229 sites in this one component**. This is the result of the additional enumeration and its primality tests. The smaller checker establishes separation without counting the island. Neither the number of coloured squares nor the length of the outline measures the number of primes in the component.

The [five composites](pseudoprimes.json) that survived the first test in this rectangle deserve a look. Here is one of them.

$$
28\,769^2+66\,947\,160^2
=4\,481\,923\,059\,720\,961
=22\,962\,689\cdot195\,182\,849.
$$

That norm passes the base-2 Fermat test. Try looking at just two rows.

```sh
c++ -O3 -std=c++17 -pthread measure.cpp -o /tmp/measure-island
/tmp/measure-island --upper 28770 66947159 66947160 28770 66947159
/tmp/measure-island --primes 28770 66947159 66947160 28770 66947159
```

The five arguments after the mode are the last column, the two inclusive ordinates and the starting point. Look at `seed_component`. Six sites become five when we take the extra landing spot away. Both runs say `isolated: false` because we deliberately cut the example down to two rows.

Was that particular composite on **our** island? I ran the larger graph once more in the original rectangle, starting at the composite itself.

```sh
/tmp/measure-island --upper 107871 66845884 66960022 28769 66947160
```

Look at `nearest` in [this run](composite-seed.json) and [the first one](upper.json). From both starting points I got to the very same site, $(51793,66845892)$. That puts the composite in our larger component. Removing all five composites from the rectangle took just one point out of this component. Now we know which one.

There is a nice shortcut here. Take the larger component and cross out that one composite. Cross out its reflection too. We have already brought the **upper bound** down to $215\,967\,231-2=215\,967\,229$. For this direction I only need the larger count, the two searches reaching the same point and one factorization.

The archived [IslandCount.lean](../../paper/evidence/supplement/README.md#historical-checks) spells out exactly what goes into the arithmetic.

* `TileOp.Island.Census.measured_erase` proves that shortcut. The file also checks the five factorizations and the six-versus-five example in the two rows.
* `TileOp.Island.Census.full_count` gives $2n-a$ for a complete list of the folded component with no repetitions or extra points, within the stated bounds and touching the imaginary axis. Here $n$ counts the folded sites and $a$ counts those on the axis.
* `TileOp.Island.Census.measured_exact` gives equality for the reported $n=107\,983\,662$ and $a=95$. It assumes the filtered enumeration is complete and correct within those bounds, and that an odd number between 37 and $2^{54}$ passing all twelve strong tests is prime. The enumeration comes from the CPU run. The last implication comes from Sorenson and Webster. Both are explicit inputs to this theorem.

## Repeat the checks

Use Python 3.10 or newer. There are no third-party Python dependencies. The C++ commands use `CXX` if supplied.

```sh
python3 -B verify.py
python3 -B test_cut.py -v
python3 -B ../../paper/evidence/supplement/verify.py --walks
```

The first command runs the separation check, reads the intervals again in Python, checks the recorded walk hashes and geometry, checks that both walks are inside and verifies recursive Lucas certificates for the branch. The tests compare against explicit sets of lattice points, try corrupt drawings and include a jump of length exactly six. The last command checks primality and both collars for the two long walks, along with a third walk from the calibration run.

To repeat the longer calculations, add one of these options.

```sh
python3 -B verify.py --rebuild
python3 -B verify.py --census
```

The first rebuilds the drawing byte for byte. The second repeats both component counts and the extra search from the composite. The generator and the counts reuse the [direct CPU sieve](../direct-annulus/direct.cpp). The boundary checker has its own arithmetic and needs neither the sieve nor the GPU code.
