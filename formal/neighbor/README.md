# Eight units to the left of J

Take the impala to J, the prime at (98,423,873, 849,525,442).
Now walk eight units to the left. You are standing on another prime.
Call it W.

We have cheated already. At $K=40$ the impala can jump only
$\sqrt{40}$ units. But if W is such a good place to finish, surely
we can get there by going round?

Keep the outer radius at 855,208,012. Here are four primes in order
of distance from the origin. Coordinates in this drawing are relative
to J. Add $\sqrt{40}$ to the distance of a prime from the origin
to get the last circle it can touch.

| Prime | Offset from J | Last circle, rounded down | Touches our circle? |
|:--|--:|--:|--:|
| H | (20, −4) | 855,208,011 | No |
| W | (−8, 0) | 855,208,012 | Yes |
| L | (14, −2) | 855,208,013 | Yes |
| J | (0, 0) | 855,208,013 | Yes |

Give me a pencil and let me start at W. Draw a disk of radius
$\sqrt{40}$ around it. There are two other primes in this disk.
Draw a disk around each of them. Keep going until there is nobody
left to draw a disk around.

We stop at 24 primes, with 49 pairs within jumping distance of
each other. The disks cover 981 lattice sites between them. We have
allowed ourselves the whole plane. We have yet to get to J.

## Can W ever finish a crossing?

The prime nearest the origin in our little group is
C = J + (−34, −26). Its radius is 855,207,977.344383… .
None of the 24 primes can get an inner mark with the starting radius
of 855,000,001 used in the large calculation.

How far do we have to move the inner circle? Subtract $\sqrt{40}$
from the radius of C. We get 855,207,971.019827… .

Stop at 855,207,971. We still cannot start. Go one unit further.
The 24 primes and the 49 edges are all still there.
Now we can start at C and finish at W.

Here is one of the four shortest walks. Read from left to right.
The first point is where we start, so there are eight jumps.

```text
(−34,−26)   (−36,−20)   (−31,−17)   (−26,−14)   (−25,−9)
            (−23, −5)   (−19, −1)   (−14, −2)   ( −8, 0)
```

Did you notice that the next to last jump takes us *closer* to the
origin? It costs us about 0.418 in radius.

Very well. Allow me a ninth jump. Or a thousand. Can I avoid going
inwards?

Look at W and its two immediate neighbors, (−14, −2) and
(−10, −4). There is precisely one way into this group. We have to jump
from (−19, −1) to (−14, −2). So that inconvenient step occurs on
**every** walk from C to W, even if we take away both circles.

One last detail. With this outer circle, W can finish a crossing
at every integer inner radius from 855,207,972 through 855,208,006,
inclusive, and at no other nonnegative integer radius. Once the
inner circle cuts into our walk, start again at the first landing
after the last visit inside the new circle. Eventually the circle
overtakes W itself. This calculation concerns walks finishing at W.
There may be perfectly good crossings elsewhere.

## Check the drawing

From the repository root, with Python 3.10 or later, run

```sh
python3 -B formal/neighbor/verify.py
```

The [script](verify.py) starts at W with no list of neighbors and
no prescribed box. It opens the disks in turn. At each new site it
checks the parity of the norm and the base-two Fermat congruence.
Every survivor needs a primality proof. The script takes the Lucas
witnesses and factorizations from the two Lean source files and checks
them afresh with Python integers. All the sites here are off the axes.

Add `--save /tmp/neighbor.json` for a new file with the coordinates
relative to J, the 49 edges, the 981 lattice sites, the four walks and
the obligatory inward step. The only absolute coordinate pair in the
file is the field `origin`, which gives J.

## Check the proof

The [Lean proof](../TileOp/Neighbor.lean) takes a different route to
the same drawing. Enclose all 24 disks in a rectangle 49 sites wide
and 39 high. The kernel checks the contents three rows at a time.
`mem_sites`, `landings` and `component` establish the exact set of
reachable primes. `choices`, `complete` and `four` account for the
shortest walks. `forced` applies to any directed graph of allowed
jumps. `changed` proves what happens when we move the inner circle
by one unit. `finish_iff` proves the whole interval.

With Lean 4.22.0, run the ordinary library check from the repository root.

```sh
python3 -B formal/check.py
```

All these local statements are kernel-checked. There is no input
from a full scan and no separate compiled evaluation to accept.
