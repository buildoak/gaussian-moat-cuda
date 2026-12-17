# Suppose I forget to put the pieces back together

Take the ring from radius 855,000,001 to 855,262,145 and let $K=40$. I cut the octant into 64 pieces. Give one farmer columns 0 through 9,449,399 and let his neighbour start at column 9,449,400. Neither knows anything of the other's impala.

Now give me the most distant point each farmer could get to from the inner collar. Take the best of the 64 answers. What have I forgotten?

The impala can change farms.

In this particular calculation, putting all the pieces back together gives me **the very same point**. In fact, the most distant point in *each* of the 64 pieces stays the same. Here is how to check why, and how much trouble this shortcut could have got me into.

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

Each farmer sends me the points in his two strips, grouped by connectivity **anywhere in his piece**. For each group I get two more things. Did its component touch the inner collar? Where is the most distant point of that component? This point can be quite a way from the strip. If several tie at the same distance, we take the smallest first coordinate and then the smallest second coordinate.

Now comes the shortcut. **Does any one of the 64 farmers have a group touching both of his strips?** I can tell without asking him again. Suppose he did. The same farthest point would appear as the representative on both sides. Two different components cannot give me the same point.

The answer in these 64 receipts is no. So take any walk using edges across two distinct cuts. Between two successive changes of piece at different cuts, the impala would have had to travel from one strip of a piece to the other, staying in that piece. A contradiction. Crossing the *same* cut a hundred times is quite all right.

Consequently each cut can be dealt with separately. Reconstruct all points in the twelve columns, check the labels against the connections visible on either side, then insert every edge across the cut. Follow these edges between groups until no new group can be reached. Keep all the groups connected to an inner mark. Keep also the farmers' original answers, including the components which never touched a strip.

For the 63 internal cuts we get

| What was counted | Count |
|---|---:|
| Strip sites on the two sides | 6,809,658 |
| Groups before joining | 1,147,330 |
| Edges across the cuts | 3,319,251 |
| Decrease in the number of components | 797,934 |

At every cut the farthest point of any reached group falls short of **both** neighbouring pieces' original records. That is the check we needed. If a newly reachable point is in one of these pieces, follow the path from its last crossing of the cut. The point belongs to a group touching the strip. Even if I allow the impala to leave the piece and come back, the record there cannot improve.

## What did I buy with 3,319,251 edges?

On 26 of the 63 cuts the farthest point in the reached groups touching that cut **does** move outwards. Look at pieces 047 and 048. The cut falls just before column 453,571,247. Restrict attention to components touching either of these two strips. Compare their answers before and after the join.

| Allowed to cross this cut? | Farthest point | Last integer width at this point |
|---|---|---:|
| No | $(453\,583\,638,724\,835\,065)$ | 57,891 |
| Yes | $(453\,587\,839,724\,926\,140)$ | 137,325 |

A change of 79,434 units. Neither farmer's overall record budged.

Where are these two points? Both to the **right** of the cut. The second one is 16,592 columns to the right of the first column on that side. One of the things a farmer has to remember about the six columns along his fence is a point sixteen thousand columns away.

The last column measures how wide I can make the ring with this particular point still in the outer collar. We are measuring its distance here. We still have to check separately that a walk to it fits in the thinner ring. For a point of norm $n=x^2+y^2$, it is $\lfloor\sqrt n+\sqrt{40}\rfloor-855\,000\,001$. The checker uses integer square roots throughout.

All these calculations refer to the larger graph in which some composites are allowed to survive. The program regenerates every site in the strips and checks the joins. It takes the interior connectivity and component summaries from the 64 searches. To verify the interiors independently, repeat the [searches](CHECKPOINTS.md). The [prime walks](../direct-walk/) check what can be done with genuine primes.

## How many times did it jump the fence?

I can start on the right, end on the right, and still spend **106,288 landings on the left**. Could I save myself the detour by starting somewhere else in the inner collar?

Call a group on the left L and one on the right R. Number them separately from zero, in order of first occurrence as we go through the six columns of each strip in increasing $x$ and then increasing $y$. Start with the groups already connected to the inner collar. We have seven on the left and just one on the right. Give me one crossing of the fence. I can add every group which has a neighbour on the list I started with. Repeat.

| Fence crossings allowed | Groups reached | Group with the farthest point | Width at that point |
|---:|---:|---|---:|
| 0 | 8 | R1 | 57,891 |
| 1 | 218 | L276 | 101,478 |
| 2 | 604 | R1460 | 137,325 |
| 10 | 1,978 | R1460 | 137,325 |

The group containing $(453\,587\,839,724\,926\,140)$ is R1460. This group has 475 sites in the strip. None of its 64 neighbouring groups on the left has an inner mark. We cannot get there in one crossing. With two crossings there is just one choice of groups, R1 to L276 to R1460. There are 107 individual jumps for the first transition and 14 for the second.

These are still groups in the larger graph. The lower bound of two depends on the two farmers' reports, including their finding that no component in either piece reaches the opposite strip. A third farmer cannot help.

Now try the [actual walk](evidence/two-crossings.steps.gz). Start at $(453\,571\,316,724\,774\,495)$. Jump 25,789 takes us to the left, jump 132,077 brings us back and jump 170,698 lands us on the required prime. Both crossings follow the predicted groups. This gives a **prime walk with exactly two crossings** in the ring of width 137,325.

```sh
python3 change_farms.py
python3 test_change_farms.py
```

The [checker](change_farms.py) reads the two reports, tests every landing and recovers the itinerary. To read the coordinates, add `--json /tmp/impala.json` with a fresh filename. To repeat the search as well, add `--replay`. To ask the native checker too, add `--span-checker /path/to/span_cert_check`.

There is one byte per jump after decompression. Divide it by 13 and subtract six from both quotient and remainder to get the two displacements. Try interchanging jumps two and three. Same three jumps. Same point after three jumps. The norm of the second landing is now divisible by 29.

## Rebuilding the archive

Each of the 64 original jobs produced a `.seam` file and a progress log. The other necessary data, including the exact integer counters, are in the manifest. Given the original files, put them in a directory under names `000.seam`, `000.log` through `063.seam`, and run

```sh
python3 cuts.py --pack /path/to/pieces --archive /tmp/cuts.tar.xz
python3 cuts.py --archive /tmp/cuts.tar.xz --python
```

A new set of runs will have new timings. Supply `--evidence /path/to/merge` as well for the corresponding manifest and record made by [reproduce.py](reproduce.py). The archive is a standard XZ-compressed USTAR file. Only receipt bytes and numerical progress lines are included. The reader checks the order, exact names, regular-file headers, sizes, padding, hashes and timing counters without extracting any paths from the archive.
