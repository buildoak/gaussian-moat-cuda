# What does a tile report contain?

Two tiles, side five. Give each a margin of two units on every side. Find the Gaussian primes in each halo between radii 35 and 47. Allow jumps of at most two units.

[Open the experiment](index.html) in a browser after downloading it. It needs no network or libraries. Or start with the drawing.

![Three ports in a common strip. A short detour explains the repeated 2 in the list on the right.](../../figures/letters.svg)

## The two 2s

Start at (16,35). Can you get to (17,38) without leaving the common strip?

You can’t. Now go two units to the right. The prime (18,35) is one unit beyond the edge of the left halo. The right halo contains it, and (18,37), and all three highlighted jumps.

Look at the two columns of numbers. Neither tile report tells us the coordinates of a single prime. The right report says **2** and **2**. That is enough to tell us that groups 2 and 3 on the left can be joined.

Are all three jumps compulsory? Take a pencil and try to get round the middle one via (19,36). Now try to get round either of the other two. You may use the entire right halo, and take as many jumps as you please.

## Move the outer circle by one

Each tile produces a 256-byte report. Move the outer radius from 47 to 48. Just one byte changes in each report. It is the very same byte.

| Tile | Prime | Local group | Outer marks at 47 | Outer marks at 48 |
|---|---|---:|---:|---:|
| (2,7) | (17,42) | 3 | 00000100 | 00000000 |
| (3,7) | (17,42) and (20,41) | 2 and 4 | 00001010 | 00000000 |

Find byte 212 in each report, numbering from zero. Start at offset 208 and go four places to the right. Here the reports are printed in hexadecimal, so 10 will look like 0A.

In both halos all the primes, all the jumps and every entry in the four lists have stayed put. The outer band used to begin at 45. It now begins at 46. Other reports change too. We even have to compute two more tiles.

## Which ring produced these numbers?

Choose **Sweep** and go one column to the right, to column four. We have read everything in columns zero to four, thrown out the reports, and kept this.

| Row | Classes on the right, in port order |
|---:|:---|
| 8 | 5 |
| 7 | 4, 5 |
| 6 | 1, 2, 3, 4 |
| 5 | 1, 2, 3 |
| 4 | 1 |

Classes 1 and 4 can get to the inner band. Class 5 can get to the outer one. Classes 2 and 3 have neither mark. The numbers are assigned afresh on each edge, starting from the bottom.

Which of the two rings is this?

Either. We have left one bit off the page. On the smaller ring we got across in column three. That particular component is now gone from the right edge and will never reappear. This is why we save the result as soon as it occurs. On the larger ring we got no crossing in column three and there won't be one in columns four, five or six either.

Even these eleven matching positions do not always refer to exactly the same landings. In the last port of row eight, (23,42) has joined the other three primes at radius 48. You cannot pass the edge of one calculation to the next column of another just because the lists look alike.

## Two reports or 27?

Choose **Pick**. We have 28 tile reports. Select just A and B. We can get across.

Now open all 27 except A. The crossing is still there. Why can't we detect it?

![One seven-jump walk, then the four local groups containing (15,34) and the side ports that can join them.](../../figures/latch.svg)

All four halos contain (15,34). On B and D we can reach it from (15,32). On A we can get from there to (17,42). On C we can also see (17,42), but it is in a different group. We need that detour to the right.

If we have A and B, we match their first ports. If you give us A and D, the path in the picture is still there. But A and D have no common side, and we have no coordinates. Put C back. The second port between D and C puts the inner mark on group 2 of C. The first port between C and A passes it to group 2 of A, which has the outer mark.

Try the two successes. Then withhold A, or both B and C, or both B and D. Each time open everything else. The remaining reports never establish a crossing. These five experiments settle it for all 268,435,456 choices. Once we can join the marks, adding more correct reports cannot hurt. Taking more away cannot help.

[`Latch.which`](../../../formal/TileOp/Latch.lean) proves this for any set of available reports. You can put any bytes you like in the omitted reports. The theorem concerns only what the matching rule can establish. A failed attempt with reports missing never entitles us to declare a moat.

## Check it

Run these from the repository root with Node.js 20 or later.

~~~sh
node paper/evidence/letters/replay.mjs
node paper/evidence/letters/build.mjs --check
~~~

* [The calculation](model.js) starts afresh on each square, finds the primes by trial division and forms groups by trying pairs. The numbered marks follow the row order of §3.2. The second half starts with `decode`. It gets just the addresses and the 256-byte reports. Only the current frontier and the answer so far are needed between calls to `openColumn`. The viewer records the sequence so you can run it backwards too.
* [The other calculation](replay.mjs) uses a sieve, all twelve jump offsets, and the union of all the halos visited so far. It checks the partitions and every byte, reverses the order of arrival, and compares the answer and the live lists after each column. This last direct check is for these examples. The proof of the general frontier invariant concerns the graph of processed reports. The checker also runs the [twelve positions of a ring of width 12](../four/). Including the ring from 35 to 48 that gives 392 reports and 102 checks of a column.
* [FourCut](../../../formal/TileOp/FourCut.lean) and [FixedWidth](../../../formal/TileOp/FixedWidth.lean) prove the crossing answers. The [CUDA program](../../../tiles-maxxing/cuda-campaign-v2-sqrt-36/) uses side 256. Running that sieve at radius 35 would be [a bad idea](../lost-crossing/).

To redraw the example, run `node paper/figures/build-letters.mjs` and then `node paper/evidence/letters/build.mjs`. The same [drawing code](art.js) produces the paper illustration and the live experiment.

## What if the reports arrive backwards?

For the ring from 35 to 47, the seven columns have 4, 4, 4, 4, 5, 4 and 3 reports. The compositor must read column zero first. Which column would you like to receive last? [Try choosing the order yourself](../delivery/).

From the repository root, with Node.js 20 or later, try

```sh
node paper/evidence/letters/order.mjs --trace
node paper/evidence/letters/order.mjs --check
```

![Unread reports at each delivery, in three different orders.](../../figures/delivery.svg)

Four worker threads receive the addresses of the tiles in one column. Each job computes one tile report. The return message contains the 256 bytes alone. The caller already knows the address. When the batch is complete we deliver it, count the unread reports and read as many complete consecutive columns as we can, starting at the next one required.

In the middle experiment column 1 arrives first. We have to wait. When column 0 arrives, eight reports are waiting. We can now read them all. By the time column 4 arrives, nine reports are waiting. Can you work out why?

| Columns in delivery order | Most reports waiting | Reports delivered at first positive | Most classes on the frontier |
|---|---:|---:|---:|
| 0 1 2 3 4 5 6 | 5 | 16 | 5 |
| 1 0 3 2 5 4 6 | 9 | 16 | 5 |
| 6 5 4 3 2 1 0 | 28 | 28 | 5 |

We detect the crossing as soon as we read column 3. In the middle experiment the delivery which makes this possible is column 2. In the last one it is column 0. We keep working for the sake of comparison. All three computations read all 28 reports. If we stop after column 3, what would we actually save?

Move the outer circle out by one. The same orders now require room for 5, 10 and 30 reports. The maximum number of live classes is still five. This time we have to finish reading to exclude a crossing.

The [program](order.mjs) records a digest of the reports in reading order. With `--check` it compares the states after every column with the serial calculation, including another ordering with the even columns first. It checks both one and four workers and rejects missing, duplicate, misplaced and invalid examples. `--json` supplies the data used in the drawing. The bars count reports waiting for composition. The thread runtimes, storage for addresses, verification data and unused memory in the process lie outside that count. This small example measures no speedup.

## Checking the reports in Lean

[Letters.lean](../../../formal/TileOp/Letters.lean) starts with the two tiles and the jump rule. Look at `facing` for the ten primes and the two ordered lists. Look at `forced` and `alternative` for the jumps you could and couldn't do without. Then try `single_byte`. This last statement compares all the bytes, including the ones we never used.

And are these the reports our program actually writes? From the repository root, with [Lean 4.22.0](../../../formal/) installed, try

~~~sh
cd formal
lake build TileOp.Letters
node ../paper/evidence/letters/lean.mjs > Reader.lean
lake env lean --trust=0 -j1 -DwarningAsError=true Reader.lean
~~~

Open the file you just made. Seven comparisons per report. The first checks each prime, the marks and the number we gave its group. The second checks the jumps. Next come the groups, the ports, the lists on all four faces and the marks on the groups. Finally we give Lean the whole report. The JavaScript contributed the numbers on the right of each equality. You can even put a mistake in one of them.

~~~sh
node ../paper/evidence/letters/lean.mjs --damage > Damaged.lean
lake env lean --trust=0 -j1 -DwarningAsError=true Damaged.lean
~~~

This one should fail. We have turned a 4 into a 5 in the first report. The comparisons check these four particular outputs. The proof of what the mathematics requires works independently of the JavaScript.
