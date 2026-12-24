# Can we just take the best of the 64 answers?

Take the ring from radius 855,000,001 to 855,262,145 and let $K=40$. We cut the octant into 64 pieces. Give one farmer columns 0 through 9,449,399 and let his neighbour start at column 9,449,400. Neither knows anything of the other's impala.

Now give us the most distant point each farmer could get to from the inner collar. Take the best of the 64 answers. What have we forgotten?

The impala can change farms.

In this particular calculation, putting all the pieces back together gives us **the very same point**. In fact, the most distant point in *each* of the 64 pieces stays the same. Here is how to check why, and how much trouble this shortcut could have got us into.

## A small calculation

From this directory try

```sh
python3 cuts.py
python3 cuts.py --python --verbose
python3 test_cuts.py
```

The first command reads the [64 original receipts and their logs](evidence/k40-cuts.tar.xz), checks them against the [manifest](evidence/k40.manifest.json), and asks the C++ program to join the pieces again in order. The resulting [whole-annulus report](evidence/k40.json) has to agree byte for byte. The second command also puts the pieces together a different way. Allow several minutes on one CPU. Both use Python 3.10 or later and a C++17 compiler as in the [build instructions](CHECKPOINTS.md).

The test uses a much smaller ring. Give the impala all the points at once. Then give it the same points in four pieces. A direct walk through the graph checks our answers before and after the joins. Another test gives the program a region where it **must refuse** the shortcut below.

## What can get across a cut?

Draw a line just before column $c$. A jump cannot move seven units horizontally. Mark the last six columns on the left and the first six on the right. If a jump goes across this line, both ends are in the marked strips.

Each farmer sends us the points in his two strips, grouped by connectivity **anywhere in his piece**. For each group we get two more things. Did its component touch the inner collar? Where is the most distant point of that component? This point can be quite a way from the strip. If several tie at the same distance, we take the smallest first coordinate and then the smallest second coordinate.

Now comes the shortcut. **Does any one of the 64 farmers have a group touching both of his strips?** We can tell without asking him again. Suppose he did. The same farthest point would appear as the representative on both sides. Two different components cannot give us the same point.

The answer in these 64 receipts is no. So take any walk using edges across two distinct cuts. Between two successive changes of piece at different cuts, the impala would have had to travel from one strip of a piece to the other, staying in that piece. A contradiction. Crossing the *same* cut a hundred times is quite all right.

Consequently each cut can be dealt with separately. Reconstruct all points in the twelve columns, check the labels against the connections visible on either side, then insert every edge across the cut. Follow these edges between groups until no new group can be reached. Keep all the groups connected to an inner mark. Keep also the farmers' original answers, including the components which never touched a strip.

For the 63 internal cuts we get

| What was counted | Count |
|---|---:|
| Strip sites on the two sides | 6,809,658 |
| Groups before joining | 1,147,330 |
| Edges across the cuts | 3,319,251 |
| Decrease in the number of components | 797,934 |

At every cut the farthest point of any reached group falls short of **both** neighbouring pieces' original records. That is the check we needed. If a newly reachable point is in one of these pieces, follow the path from its last crossing of the cut. The point belongs to a group touching the strip. Even if we allow the impala to leave the piece and come back, the record there cannot improve.

## Where the answer changed

Now give the impala a jump of six units. We repeated the whole calculation at each of the two radii of §D.4. For each repeat we used the same 64-piece division rule as above. Try

~~~sh
python3 cuts.py --case high --python --verbose
python3 cuts.py --case lower --python --verbose
~~~

Each row below gives the total for the 63 cuts between the 64 pieces. A group may include points a long way from the cut. Count an increase only if the largest Gaussian norm reached among these groups increases when we restore the jumps across this cut.

| Saved pieces | Strip sites | Groups | Jumps across cuts | Successful unions | Cuts with an increase |
|---|---:|---:|---:|---:|---:|
| [80,000,000](evidence/high-cuts.tar.xz) | 461,967 | 78,784 | 206,925 | 52,875 | 28 |
| [72,739,560](evidence/lower-cuts.tar.xz) | 964,964 | 158,238 | 430,794 | 107,012 | 26 |
| [855,000,001](evidence/k40-cuts.tar.xz) | 6,809,658 | 1,147,330 | 3,319,251 | 797,934 | 26 |

No group spans both end strips of its piece in any of the three calculations. The strict comparison with both neighbouring records holds at 61, 62 and 63 cuts respectively. So we used the strict comparison above only for the last row. The [proof of the rule](../../formal/TileOp/Separate.lean) explains why we need to check for a spanning group first.

Try finding the line beginning `060/061` for the first row. Among the groups at this cut the farthest point reached changes from (53,927,389, 59,093,356) to (53,927,703, 59,097,070). That is how we came to ask [the question about seven changes of side](../../paper/evidence/seven/). The coordinates let us ask the question again independently of both the code and the saved pieces.

## Rebuilding the archive

Each of the 64 original jobs produced a `.seam` file and a progress log. The other necessary data, including the exact integer counters, are in the manifest. Given the original files, put them in a directory under names `000.seam`, `000.log` through `063.seam`, and run

```sh
python3 cuts.py --pack /path/to/pieces --archive /tmp/cuts.tar.xz
python3 cuts.py --archive /tmp/cuts.tar.xz --python
```

For the other two archives select `--case high` or `--case lower`. Their original single-run manifests end in `.manifest.json`. The repeat manifests in the [evidence directory](evidence/) end in `.cuts.json`. A new set of runs will have new timings. Supply `--evidence /path/to/merge` as well for the corresponding manifest and record made by [reproduce.py](reproduce.py). The archive is a standard XZ-compressed USTAR file. Only receipt bytes and numerical progress lines are included. The reader checks the order, exact names, regular-file headers, sizes, padding, hashes and timing counters without extracting any paths from the archive.
