# Encoding connectivity at a cut

Take the two lists of sixteen numbers in §3.2.3. The two farmers on either side of the fence would like to know what sort of reply we expect. Will we be coming back for the route, or do we just want to know whether we can get across?

[Open the experiment](index.html) locally. It is a single file and needs no network connection. Start with a smaller puzzle.

![Three farmers can make this crossing. To use the middle jump we have to know that the first entries on two faces lead to the same group.](../../figures/three-rows.svg)

## What did the farmer in the middle do?

The three farmers in the drawing can take the impala from (23,40) to (20,53). Read upwards from the 2 just above “Inner mark”. Stop at the first 1 in the letter from (4,9). The next entry on the way up is also a 1. These two entries **in the same letter** give us the jump from (20,47) to (20,49).

1. Read all 33 letters. The collector sees the crossing.
2. Number the faces of (4,9) separately. The collector can still find the same walk. Why? Try handing the pencil to the farmer on the left at (20,47).
3. Now number the faces of every tile separately. Keep every collar mark. The collector loses the crossing.
4. Put back just the connection between the two first entries on the bottom and top of (4,9). We can get across again.

[Faces.lean](../../../formal/TileOp/Faces.lean) checks all four answers on the mathematical port graph. [ThreeRows.lean](../../../formal/TileOp/ThreeRows.lean) explains why a height difference of 13 is too much for a pair of rows covering a difference of 14.

## Five bytes

The two lists in the second experiment are from the [GPU captures](../release/measurements/). Take just the shared strip of §3.2.3. Agree beforehand that the only further joins will be at these sixteen contacts and the two terminals.

| Farmer | Original group numbers at ports 5, 6, 7 | Position of the renamed list in hexadecimal | Names at ports 5, 6, 7 after reading |
|---|---|---|---|
| T | 5, 5, 23 | `7F B9 ED 1D 23` | 2, 2, 6 |
| U | 22, 19, 19 | `8B 20 BD DC 05` | 6, 7, 7 |

We have enough information to get from 5 to 7. Compare [the original reports](../../../formal/farm/) with the two equalities after decoding. There are 599,211,936,356 possible answers to distinguish when we allow arbitrary undirected continuations. To see where that number comes from, [start with two contacts](../interface/), then read [the count](../../../formal/TileOp/Messages.lean) and [the numbering](../../../formal/TileOp/Numbering.lean).

## All four lists

Read the bottom, top, left and right faces in order. Keep numbering across the changes of face. In the experiment the collector has to recover the four lengths even after a positive. Reserve the all-zero letter for failure. For each total from 0 through 192, take the four lengths in lexicographic order. Within each layout use the ordering in §E.5, with a crossing already made coming last. Send the resulting integer as 113 bytes, most significant byte first.

The [903-bit bound](../../../formal/TileOp/FourLists.lean) concerns arbitrary partitions and continuations. Even full letters with at most 128 classes, including both terminals, need this many bits in the worst case. Which partitions among these can really occur on a square of Gaussian primes? We leave this open.

The shorter letter deliberately forgets the original names. Classes carrying the same mark may now have a common name. It cannot tell us which path was taken. It also need not distinguish a valid empty job from another valid job with no contacts and no crossing. Check the address, execution status and matching lengths independently. The measured implementation uses the original 256 bytes.

## Run the checks

Run these commands in this directory with Python 3.10 or later and Node.js 20 or later. No other packages are needed.

```sh
python3 -B check.py --rings
node build.mjs --check
node test.mjs
```

[The Python check](check.py) compares [the encoding](letter.py) with the terminal and group equalities in the 8,704 sample entries of §D.3 and with the four GPU captures. It supplies 27 zero padding bytes for each sample. The four captures contain all the bytes. Each of the 13 small rings is checked at every complete column.

[The second encoder](numbers.mjs) starts from the ordinary [tile calculation](../letters/model.js). [The reader](read.js) receives the numbers and tile addresses alone. The check compares all 392 short letters from the two encoders and the verdicts on all 102 prefixes. Run `node build.mjs` to regenerate the page. The [control test](test.mjs) opens each of the two captured lists one place at a time, tries all four readings of the crossing and checks the count at each slider position from 0 to 192.
