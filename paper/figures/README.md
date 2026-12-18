# Which of the dots are real?

In [Figure 17](module323-real-mapping.svg) try going from the blue circle to the red one without leaving the grey strip. You can't. Try it again using the two squares on either side.

![Paths through two adjacent tiles join three ports in their common strip.](module323-real-mapping.svg)

There are five primes in the first highlighted port, thirty in the second and one in the last. Both tiles arrive at these numbers independently. The left one supplies a path between two of the ports. Its neighbour supplies the other path. You can [check the captured reports](../evidence/release/HARDWARE.md) without inferring the connections from a drawing.

The figures are built from code. Some show actual primes, some isolate a step of the argument and a few show individual measurements. The distinction is in the captions. Use the **Figures** page of the [PDF](../main-appendix/paper.pdf) for the complete index.

## Rebuild and check

From this directory, with Node 20 or newer and a C++17 compiler with 128-bit integers, run

```sh
node replay.mjs
```

No packages or network access are required. The script puts fresh copies of the drawing programs in a temporary directory, gives them access to the evidence and the reference implementation, and runs each one. It checks exact agreement with every saved SVG. It leaves the sources alone. To update the illustrations after editing the programs use `node replay.mjs --write`. The real-tile check uses `c++` or the executable named by `CXX`. Run the script from a full checkout on Linux or macOS.

The paper itself builds directly from the saved SVGs. [figure-ids.json](../main-appendix/figure-ids.json) assigns the numbers. The [three worked examples](../main-appendix/examples.json) have captions of their own. Text, paths and geometry are vector graphics. The overview of the [island](island.svg) has a raster layer giving coverage in 64 by 64 blocks. Its walk and the magnified boundary are drawn separately.

## A few places to check the arithmetic

| Figure | How the drawing was made |
|---|---|
| [The worked example](detached-example.svg) | [Enumerate primes and try the jumps](build-detached-example.mjs). The [little experiment](../evidence/four/) also searches all eight octants from the origin. |
| [13](module321-generation.svg) | [Check 289 positions](build-module321-generation.mjs). The reduced sieve is small enough to follow one column by hand. |
| [14](module322-connectivity.svg) and [15](module322-groups.svg) | [Compare the stencil with all pairs](build-module322-connectivity.mjs). A pointer to the root of a tree can be much longer than one legal jump. |
| [17](module323-real-mapping.svg) and [48](module32-real-tile.svg) | [Select a tile, regenerate its neighbours and compare with C++](build-module32-real-tile.mjs). The C++ program [returns coordinates, marks and all 256 bytes](fixtures/check-reference.cpp). |
| [19](letters.svg) | [Read both farmers' letters](../evidence/letters/) on a very small example and [redraw the detour](build-letters.mjs). |
| [Two farms](handover.svg) | [Find all 23 primes](build-handover.mjs). Allow one change of farm and see how far the impala must jump. [Check both answers in Lean](../../formal/farm/SmallMeeting.lean). |
| [21](slide.svg) | [Move one square by one unit](../evidence/slide/) and [check the resulting false crossing](../../formal/TileOp/Slide.lean). |
| [22](module34-frontier.svg) and [51](module34-composition.svg) | The [three reports](fixtures/composition.json) are schematic. The [builder](build-module34-composition.mjs) checks the matches before and after each join. |
| [26](module6-k36-neighborhood.svg), [56](module6-full-scan-cost.svg) and [57](module6-early-exit.svg) | [Observations](fixtures/scans.json) and [plotting code](build-module6-results.mjs). Connecting the observations would suggest we had measured the intervening radii too. |
| [27](last-jump.svg) | [Check the 10,333 points](last-jump-points.mjs) and [divide by trial](check-last-jump.mjs) in the neighbourhood of the last jump. |
| [28](island.svg) | [Decode the cut and trace both routes](build-island.mjs). Run the [boundary check](../../verification/island/) separately. |
| [29](last-four.svg) | [Check all 274 positions](last-four.mjs) at the end of the long walk and [try the jumps](../evidence/exit/). |
| [30](last-metre.svg) | [Follow the two forks](metre.mjs) and compare the three exact limits with [integer arithmetic](../../verification/direct-walk/last_metre.py). |
| [31](ends.svg) | [Compare the 64 pieces](build-ends.mjs) and [change the last three jumps](../../verification/direct-walk/three_jumps.py). |
| [32](neighbour.svg) | [Find the 24 neighbours](build-ends.mjs) and count the shortest routes between the two highlighted points. |
| [33](turn.svg) | [Enumerate the 720 shortest walks](turn.mjs) from the [checked neighbourhood](../../verification/source32/turn/). The [drawing](build-turn.mjs) includes the rightmost landing at each of seven distances, considering every walk. |
| [34](retreat.svg) | [Follow the prices and the compulsory jumps](build-retreat.mjs), then [try all 720 walks](../evidence/turn/). |
| [35](journey.svg) | [Read the jump file](build-journey.mjs) from [one and one](../../verification/origin-walk/) and measure every distance. |
| [36](five.svg) | [Three ways of gaining seventy in four jumps](build-five.mjs). Find the missing eighteen. [Lean proof](../../formal/TileOp/Five.lean). |
| [37](twice.svg) | [Can we fix both walks by moving one dot?](build-twice.mjs) The [small experiment](../../verification/origin-walk/#twice) needs fewer than two hundred jumps. |
| [38](bypass.svg) | [Choose any of the 4,245,696,000 routes](../evidence/bypass/) or [count them](../../verification/origin-walk/bypass.py). |
| [39](change.svg) | What did we have to change? [Read the actual jumps](../../verification/origin-walk/change.py) and [draw the alternatives](build-change.mjs). |
| [40](guest.svg) | Give the impala a lift. Which two of its 280,810 primes were farther out than the record from zero? |
| [41](detour.svg) | [Sample the walk](../../verification/compare-paths/draw40.py) and [plot it twice](build-detour.mjs). |
| [42](escape.svg) | [Try out the two bases](build-escape.mjs) on the only apparent exit left at K = 26. |
| [43](adjacent.svg) | [Two pairs of neighbours](../../verification/island/#how-far-apart-can-two-consecutive-primes-be). Six jumps on one component and 6,751 on the other. |
| [44](rim.svg) | [How thin is too thin?](build-rim.mjs) Two different ways of losing a crossing. |
| [45](below.svg) | [Plot the eight primes](build-below.mjs) and [check all 1,030](../../verification/compare-curves/#outside). |
| [46](seam.svg) | [Restart from four primes](../evidence/seam/) and [draw the way back](build-seam.mjs). |
| [49](thirty.svg) | [Erase 28 of the 30 primes](../evidence/release/thirty/). How many shortest walks survive? |
| [50](meeting.svg) | [Give the impala an appointment](build-meeting.mjs) and [cancel it with a pencil](../evidence/release/thirty/#where-shall-we-meet). |
| [53](false-bridge.svg) | [Find the two isolated primes](build-false-bridge.mjs) and [check the second witness](../evidence/witness-table/). |
| [54](twin.svg) | [Find the other place](build-twin.mjs) where the norm is the same. [Open both letters.](../evidence/witness-table/letters/) |
| [55](ten.svg) | [Count the ten squares](build-ten.mjs) and [try doing it with the corners](../../formal/corners/Twelve.lean). |
| [58](two-routes.svg) | [Compare the two coordinate lists](build-two-routes.mjs), locate the common points and plot the shortcut. |
| [59](carry.svg) | [Rebuild the common strip](build-carry.mjs), find the third port and compare two ways of storing the maximum in [64 bits](../../verification/source32/wrap/). |
| [60](farms.svg) | [Walk to the neighbour and back](build-farms.mjs). Count the [jumps over the fence](../../verification/direct-annulus/CUTS.md). |
| [61](height.svg) | [Draw every eligible lattice site](build-height.mjs). Removing either extreme corner would cost us a tile. |
| [62](latch.svg) | [Check all seven jumps and four shared ports](build-latch.mjs). Then [give the reader only two letters](../evidence/letters/). |
| [63](belt.svg) | [Read a pair of heights for every column](../evidence/columns/boundary.json). [Try to get round the orange](../evidence/columns/). |
| [64](forty-nine.svg) | [Check either drawing](build-belt.mjs) or [count the walks from P to Q](../evidence/columns/detour.py). |
| [Eight jumps](reunion.svg) | [Draw every fastest road from A to B](build-reunion.mjs). [Choose a walk](../evidence/columns/reunion/) and see how much of it you can keep. |
| [65](puncture.svg) | [Find the eleven primes](build-puncture.mjs), then [erase one or seven squares in the folded drawing](../../verification/island/puncture.py). |
| [66](split.svg) | [Break one jump into two](../evidence/split/). Or [check all 203 sites](../../formal/island/shore/Pebble.lean) to see why no detour works. |
| [67](tickets.svg) | [Three entrances](build-tickets.mjs). [Where will you spend your ticket?](../../formal/island/tickets/) |
| [68](runner.svg) | [Follow 1,426 jumps](../evidence/runner/) and [redraw the green region](../../formal/enclosure/draw.py). |
| [69](six-left.svg) | [Check each of the seventeen landings](build-runner.mjs) and [take out the composite at the extreme left](../../formal/enclosure/test_quick.py). |
| [70](two-shortcuts.svg) | [Erase one landing](../evidence/runner/), then [put a price on every jump](../../formal/enclosure/price/). |

Figures 41, 42 and 45 use data from John Tinsman,
[Gaussian Prime Moat Certificates, K20–K40](https://doi.org/10.5281/zenodo.24600452)
([CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)).
I sampled his path for the two plots. I redrew eleven rows of one region and enlarged two windows on the outside of another.
