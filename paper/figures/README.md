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

The paper itself builds directly from the saved SVGs. [figure-ids.json](../main-appendix/figure-ids.json) assigns the numbers. The [six-prime crossing](detached-example.svg) has a caption of its own. Text, paths and geometry are vector graphics. The overview of the [island](island.svg) has a raster layer giving coverage in 64 by 64 blocks. Its walk and the magnified boundary are drawn separately.

## A few places to check the arithmetic

| Figure | How the drawing was made |
|---|---|
| [The worked example](detached-example.svg) | [Enumerate primes and try the jumps](build-detached-example.mjs). The [little experiment](../evidence/four/) also searches all eight octants from the origin. |
| [13](module321-generation.svg) | [Check 289 positions](build-module321-generation.mjs). The reduced sieve is small enough to follow one column by hand. |
| [14](module322-connectivity.svg) and [15](module322-groups.svg) | [Compare the stencil with all pairs](build-module322-connectivity.mjs). A pointer to the root of a tree can be much longer than one legal jump. |
| [17](module323-real-mapping.svg) and [33](module32-real-tile.svg) | [Select a tile, regenerate its neighbours and compare with C++](build-module32-real-tile.mjs). The C++ program [returns coordinates, marks and all 256 bytes](fixtures/check-reference.cpp). |
| [19](letters.svg) | [Read both farmers' letters](../evidence/letters/) on a very small example and [redraw the detour](build-letters.mjs). |
| [21](module34-frontier.svg) and [34](module34-composition.svg) | The [three reports](fixtures/composition.json) are schematic. The [builder](build-module34-composition.mjs) checks the matches before and after each join. |
| [25](module6-k36-neighborhood.svg), [37](module6-full-scan-cost.svg) and [38](module6-early-exit.svg) | [Observations](fixtures/scans.json) and [plotting code](build-module6-results.mjs). Connecting the observations would suggest we had measured the intervening radii too. |
| [26](last-jump.svg) | [Check the 10,333 points](last-jump-points.mjs) and [divide by trial](check-last-jump.mjs) in the neighbourhood of the last jump. |
| [27](island.svg) | [Decode the cut and trace both routes](build-island.mjs). Run the [boundary check](../../verification/island/) separately. |
| [28](last-four.svg) | [Check all 274 positions](last-four.mjs) at the end of the long walk and [try the jumps](../evidence/exit/). |
| [29](last-metre.svg) | [Follow the two forks](metre.mjs) and compare the three exact limits with [integer arithmetic](../../verification/direct-walk/last_metre.py). |
| [30](turn.svg) | [Enumerate the 720 shortest walks](turn.mjs) from the [checked neighbourhood](../../verification/source32/turn/). The [drawing](build-turn.mjs) includes the rightmost landing at each of seven distances, considering every walk. |
| [31](seam.svg) | [Restart from four primes](../evidence/seam/) and [draw the way back](build-seam.mjs). |
| [36](false-bridge.svg) | [Find the two isolated primes](build-false-bridge.mjs) and [check the second witness](../evidence/witness-table/). |
| [39](two-routes.svg) | [Compare the two coordinate lists](build-two-routes.mjs), locate the common points and plot the shortcut. |
| [40](carry.svg) | [Rebuild the common strip](build-carry.mjs), find the third port and compare two ways of storing the maximum in [64 bits](../../verification/source32/wrap/). |
| [41](height.svg) | [Draw every eligible lattice site](build-height.mjs). Removing either extreme corner would cost us a tile. |
| [42](latch.svg) | [Check all seven jumps and four shared ports](build-latch.mjs). Then [give the reader only two letters](../evidence/letters/). |
| [43](puncture.svg) | [Find the eleven primes](build-puncture.mjs), then [erase one or seven squares in the folded drawing](../../verification/island/puncture.py). |
