# What would you put in the letter?

Two squares, side five. I gave each farmer two extra units on each side and asked them to find the primes in their respective pieces of land. This is the ring from 35 to 47 and I am allowing jumps of length two.

[Open the experiment](index.html) in a browser after downloading it. It needs no network or libraries. Or start with the drawing.

![Three ports in a common strip. A short detour explains the repeated 2 in the right farmer's list.](../../figures/letters.svg)

## The two 2s

Start at (16,35). Can you get to (17,38) without leaving the green strip?

You can't. Now go two units to the right. The farmer on the left knows nothing about (18,35). It is a unit beyond the edge of his margin. Fortunately his neighbour has found the prime. And (18,37). And the three jumps in red.

Look at the two columns of numbers. Neither of the two farmers tells us the coordinates of a single prime. The right farmer says **2** and **2**. That is enough to tell me that groups 2 and 3 of the left farmer can be joined.

Are all three jumps compulsory? Take a pencil and try to get round the middle one via (19,36). Now try to get round either of the other two. You may use the entire right farm, including its margin, and take as many jumps as you please.

## Move the outer circle by one

Each sends a letter of 256 bytes. On one letter just a single byte has changed. On the other likewise. It is the very same byte.

| Tile | Prime | Local group | Outer marks at 47 | Outer marks at 48 |
|---|---|---:|---:|---:|
| (2,7) | (17,42) | 3 | 00000100 | 00000000 |
| (3,7) | (17,42) and (20,41) | 2 and 4 | 00001010 | 00000000 |

Find byte 212 in each letter, numbering from zero. Start at offset 208 and go four places to the right. Here the letters are printed in hexadecimal, so 10 will look like 0A.

In both these farms all the primes, all the jumps and every entry in the four lists have stayed put. The outer band used to begin at 45. It now begins at 46. Other letters have changed too. We even have to write to two more farmers.

## I have both your answers in front of me

Choose **Sweep** and go one column to the right, to column four. I have read everything in columns zero to four, thrown out the letters, and kept this.

| Row | Classes on the right, in port order |
|---:|:---|
| 8 | 5 |
| 7 | 4, 5 |
| 6 | 1, 2, 3, 4 |
| 5 | 1, 2, 3 |
| 4 | 1 |

Classes 1 and 4 can get to the inner band. Class 5 can get to the outer one. Classes 2 and 3 have neither mark. The numbers are assigned afresh on each edge, starting from the bottom.

Which of my two rings is this?

Either. I have left one bit off the page. On the smaller ring I got across in column three. That particular component is now gone from the right edge and I shall never see it again. Fortunately I wrote the answer down. On the larger ring I got no crossing in column three and there won't be one in columns four, five or six either.

Even these eleven matching positions do not always refer to exactly the same landings. In the last port of row eight, (23,42) has joined the other three primes at radius 48. You cannot pass the edge of one calculation to the next column of another just because the lists look alike.

## Two letters or 27?

Choose **Pick**. You are a postman with 28 letters. Let me read just A and B. Thank you. I can get across.

Now keep A and give me the other 27. I can't tell you whether I can get across. I've just demonstrated that I can. What have I lost?

![One seven-jump walk, then the four local groups containing (15,34) and the side ports that can join them.](../../figures/latch.svg)

All four farmers see (15,34). On B and D we can reach it from (15,32). On A we can get from there to (17,42). On C we can also see (17,42), but it is in a different group. We need that detour to the right.

If I have A and B, I match their first ports. If you give me A and D, the path in the picture is still there. But A and D have no common side, and I have no coordinates. Put C back. The second port between D and C puts the inner mark on group 2 of C. The first port between C and A passes it to group 2 of A, which has the outer mark.

Try the two successes. Then withhold A, or both B and C, or both B and D. Each time let me have everything else. I get nowhere. These five experiments settle it for all 268,435,456 choices. Once I can join the marks, giving me more correct letters cannot hurt. Taking more away cannot help.

[`Latch.which`](../../../formal/TileOp/Latch.lean) proves this for any pile of open letters. You can put any bytes you like in the unopened ones. The theorem concerns only what the matching rule can establish. A failed attempt with letters missing never entitles me to declare a moat.

## Check it

Run these from the repository root with Node.js 20 or later.

~~~sh
node paper/evidence/letters/replay.mjs
node paper/evidence/letters/build.mjs --check
~~~

* [The calculation](model.js) starts afresh on each square, finds the primes by trial division and forms groups by trying pairs. The numbered marks follow the row order of §3.2. The second half starts with `decode`. It gets just the addresses and the 256-byte letters. Only the current frontier and the answer so far are needed between calls to `openColumn`. The viewer records the sequence so you can run it backwards too.
* [The other calculation](replay.mjs) uses a sieve, all twelve jump offsets, and the union of all the halos visited so far. It checks the partitions and every byte, reverses the order of arrival, and compares the answer and the live lists after each column. This last direct check is for these examples. The proof of the general frontier invariant concerns the graph of processed reports. The checker also runs the [twelve positions of a ring of width 12](../four/). Including the ring from 35 to 48 that gives 392 letters and 102 checks of a column.
* [FourCut](../../../formal/TileOp/FourCut.lean) and [FixedWidth](../../../formal/TileOp/FixedWidth.lean) prove the crossing answers. The [CUDA program](../../../tiles-maxxing/cuda-campaign-v2-sqrt-36/) uses side 256. Running that sieve at radius 35 would be [a bad idea](../lost-crossing/).

To redraw the example, run `node paper/figures/build-letters.mjs` and then `node paper/evidence/letters/build.mjs`. The same [drawing code](art.js) produces the paper illustration and the live experiment.

## Let Lean read my post

[Letters.lean](../../../formal/TileOp/Letters.lean) starts with the two squares and the rules of the game. Look at `facing` for the ten primes and the two ordered lists. Look at `forced` and `alternative` for the jumps you could and couldn't do without. Then try `single_byte`. This last statement compares all the bytes, including the ones I never used.

And are these the letters my program actually writes? From the repository root, with [Lean 4.22.0](../../../formal/) installed, try

~~~sh
cd formal
lake build TileOp.Letters
node ../paper/evidence/letters/lean.mjs > Reader.lean
lake env lean --trust=0 -j1 -DwarningAsError=true Reader.lean
~~~

Open the file you just made. Seven comparisons per letter. The first checks each prime, the marks and the number I gave its group. The second checks the jumps. Next come the groups, the ports, the lists on all four faces and the marks on the groups. Finally we give Lean the whole letter. The JavaScript contributed the numbers on the right of each equality. You can even put a mistake in one of them.

~~~sh
node ../paper/evidence/letters/lean.mjs --damage > Damaged.lean
lake env lean --trust=0 -j1 -DwarningAsError=true Damaged.lean
~~~

This one should fail. I have turned a 4 into a 5 in the first letter. The comparisons check these four particular outputs. The proof of what the mathematics requires works independently of the JavaScript.
