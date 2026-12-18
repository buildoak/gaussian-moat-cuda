# Could you move up just one unit?

Open [the two farms](index.html) and press **Left up one**. Has it become possible to cross the ring? Try **Right up one** as well. What happened to the crossing?

![Four entries on each side. The left third reaches the start and the right third reaches the finish.](../../figures/slide.svg)

This is the ring from 35 to 48 in [the first game](../four/). With a jump of two we can visit 34 of the 71 primes in our eighth of the ring, starting anywhere in the inner collar. None is in the outer collar.

The left farmer starts with the square from $(20,30)$ to $(25,35)$. His neighbour has the next square to the right. Both keep a margin of two. For each square in turn we allow its owner to move it up one unit.

## Read from the bottom

Take columns 23 to 27. At the lower position we use rows 28 through 37. At the higher one we use 29 through 38. Here are all the groups we will need.

| Name in the drawing | Primes | Lower list | Higher list |
|:--|:--|--:|--:|
| A | (25, 28) | 1 | |
| B | (23, 30), (23, 32) | 2 | 1 |
| C | (26, 31), (27, 32) | 3 | 2 |
| D | (24, 35), (26, 35) | 4 | 3 |
| E | (23, 38), (25, 38) | | 4 |

Try it with just the numbers you get in the letters. I have put the mark in bold.

| Farm | Lower | Higher |
|:--|:--|:--|
| Left, looking right | 1, 2, 4, **3** | 1, 3, **2**, 5 |
| Right, looking left | 1, 2, **4**, 6 | 1, **3**, 5, 6 |

The left farmer can always get from the start at $(20,31)$ to D. The right one can always get from C to the finish at $(29,36)$. With the left farm high and the right low, both marks arrive in position three. The closest the two alleged thirds come to one another is from $(26,35)$ to $(27,32)$. That would cost ten. We allow four.

Try **Match shared dots**. In this example both farmers have B, C and D intact. We can recover all three matches by comparing coordinates. In general a shifted side can meet several neighbours, and a group on one side can have several partners on the other. Our aligned grid in [§3.3](../../main-appendix/03-algorithm.md#33-the-snapped-grid) lets us omit the coordinates.

This is a December example of the mistake I would make if I kept the sliding columns and threw the coordinates away. The earlier program which allowed the columns to move kept coordinate information.

## Check it

Run `node build.mjs --check` here with Node 20 or newer. The [search](model.mjs) tests every lattice site in the octant up to radius 48. It finds the components of the whole ring, the two halos, each halo separately and the facing strips. For each of the four placements we check the two ways of joining. The [check](build.mjs) also asks the [earlier experiment](../letters/model.js) to write the four 256-byte reports. We deliberately give its reader two letters with the **same row number** even when only one farm has moved. Read those very bytes in position order. Only one placement gives the spurious crossing.

In [Slide.lean](../../../formal/TileOp/Slide.lean), `partitions`, `labels` and `marks` check the four local reports from the prime list. `overlap` checks exactly which primes are in the intersection after moving the left farm. `third` rules out a walk even if we give the impala the whole octant annulus. `false_positive` compares raising neither, only the left and both farms with the true answer for the ring. It uses mathematical reports. The byte comparisons are in the JavaScript check.
