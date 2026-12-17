# How far out do I have to go to reach a prime just outside my circle?

Take jumps of length at most two. I have stopped at radius 16. I would quite like to get to $1+16i$.

[Open the experiment](index.html) after downloading the file. Or start with the drawing. The green strip is the last two units of the old disk. Four primes lie in it in this octant.

![The path from A through the new band and back into the old disk on the way to Q.](../../figures/seam.svg)

The blue prime has norm 257. I can fit it into the calculation at once by taking the squared radius from 256 to 257. It will take me until **373** to get there.

## What do I have to keep?

* Four coordinates.
* The information that (4, 15), (2, 15) and (1, 14) could already get to one another.
* One mark. I could get to (8, 13) from zero.

Now add every prime in the next band and every legal jump with at least one new endpoint. Compare the four ways of starting up again.

| What I do when I restart | Am I at Q by radius 19? | By radius 20? |
|---|---|---|
| Keep the contacts, partition and mark | No | Yes |
| Start at all four contacts | Yes | Yes |
| Keep only the one I had reached | No | No |
| Keep all four and the mark but forget the old connections | No | No |

The same wrong rule can be right in the next column of the table. Try a few different limits. At 373 we can land on (7, 18). It is the first point that lets us jump into this little group from the outside.

$$
(2,13),\ (1,14),\ (2,15),\ (4,15),\ (1,16),\ (2,17),\ (5,16),\ (5,18).
$$

In the last row of the table we could in principle have rediscovered some connections by testing old jumps again. I deliberately asked the program to look only at jumps with a new endpoint. We had saved the answer to the old question. Then I threw it out.

## Check it

From the repository root, run these with Node.js 20 or later.

~~~sh
node paper/evidence/seam/replay.mjs
node paper/evidence/seam/build.mjs --check
~~~

[The little calculator](model.js) starts in a disk, saves just the contacts, partition and marks and searches in the extended graph. To draw actual steps, it can expand a saved connection by going back to the first disk. [The check](replay.mjs) tries all 144 integer norm limits from 257 through 400 in the octant and the whole plane. It verifies the list of exits, the four variants and every displayed route. Use `node paper/figures/build-seam.mjs` followed by `node paper/evidence/seam/build.mjs` to redraw the illustration and the experiment.

[BandExample](../../../formal/TileOp/BandExample.lean) proves the threshold in the whole plane. Even an arbitrarily large new band cannot repair the missing connections in the last two rows. [Bands](../../../formal/TileOp/Bands.lean) proves the general rule for passing individual coordinates over successive cuts. A TileOp port can straddle a cut. See the separate [handoff specification](../../../methodology/source-propagation-band-stitching.md) before trying this with ports.
