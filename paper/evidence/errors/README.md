# How a single jump or landing changes a crossing

Open [index.html](index.html) offline. Press the map or the button below it to change the graph. The same control undoes the edit. Switch rings to begin again with every real jump and every real prime. [comparison.svg](comparison.svg) shows both edits on one page.

Start on all nine primes between radii 35 and 37. Each jump can go up to two units. We count an undirected jump once. The close-up shows where the answer changes. The search always covers the entire octant.

| Ring | Edit | Dots | Jumps | Dots reached | Real primes reached in the finish band |
| --- | --- | ---: | ---: | ---: | ---: |
| 35–47 | None | 63 | 50 | 34 | 1 of 12 |
| 35–47 | Erase one jump both ways | 63 | 49 | 33 | 0 of 12 |
| 35–48 | None | 71 | 59 | 34 | 0 of 14 |
| 35–48 | Allow one composite | 72 | 62 | 37 | 1 of 14 |

At 47 the jump disappears from the entire graph. A second tile reporting the same jump could save it if only one copy went missing.

At 48 the extra landing (19, 42) is itself in the blue band. We count it in the 37 reached dots. Keep going two units up and you land on (19, 44), a real prime. The false crossing survives even if you insist on finishing on a prime.

## Rebuild

Run these commands in this directory with Node.js. There are no packages to install.

~~~sh
node build.mjs
node test.mjs
~~~

The build combines `graph.mjs`, `drawing.mjs` and `page.in`. The test checks the generated files, reconstructs the graph using a second sieve and a list of jump offsets, and exercises the inline script with a minimal substitute for the page and its enclosing frame. To check the two explicit Lean point lists too, pass the path to `formal/TileOp/FourCut.lean` as the first argument to `test.mjs`.

The proofs of the edits are in `formal/TileOp/FourLoss.lean`. See `damaged`, `no_detour`, `gained_iff` and `genuine_finish`. The Lean results concern the graphs. The JavaScript and the illustrations have their own tests.

When embedded, the page reports its height in a message of type `moat-errors-height`. The parent should check that the sender is the corresponding frame.
