# Did I get the right 512 bytes?

I had drawn one of the tiles in full. Then I had to go back to the GPU. I didn't have the letter for that particular tile.

Take the two neighbours from Figure 17 of [the paper](../../paper/main-appendix/paper.pdf). In the December [captures](../../paper/evidence/release/HARDWARE.md) their names are `T` and `right`. In the paper they are T and U. Start by reading just six bytes, in decimal.

| Port on their common fence | 5 | 6 | 7 |
|---|---:|---:|---:|
| T, offsets 67–69 | **5** | **5** | 23 |
| U, offsets 48–50 | 22 | **19** | **19** |

The fives let me walk from port 5 to port 6. The nineteens let me walk from 6 to 7. How can I be sure that the farmers meant the same thing by 6?

[Farm.lean](Farm.lean) has three useful places to stop.

* `six` gives the address of the first prime in port 6. T calls it prime 542 and U calls it prime 540. They have put it in groups 5 and 174 respectively.
* `matching` identifies every prime in each of the sixteen ports on one list with exactly the primes in the corresponding port on the other list.
* `combined` takes us from the first prime of port 5 to the only prime of port 7. Neither farmer can do this on his own land. Both have to leave the common strip to do their part of the job. See `via_six`.

Look at the green circle in Figure 17. Did we visit it? [Drawing.lean](Drawing.lean) checks the 20 jumps shown there. Both farmers can see the three green jumps. Make them just once. Cross out landing 11 to get a shortest walk. Now insist on meeting at the representative. We will need 21 jumps.

## Please pass the pencil back

Can we put two walks together by having the farmers meet at a single prime? I rather liked [the idea in March](../../reference/tileop-history.md). [Try all ten places](../../paper/evidence/handover/) where two farmers could meet in the little drawing in §3.4.1.

* [SmallMeeting.lean](SmallMeeting.lean) checks all 23 dots and the three ports. Read `walk_iff` and `meeting_iff`. With the same two pieces of land, the least squared jump bound is 10 if we can change hands as often as we like, 16 if we can change only once. Even the number of jumps on the two drawings is optimal. Try `shortest_at_ten` and `shortest_meeting`.
* [MeetingPrices.lean](MeetingPrices.lean) works out what each of the ten possible meeting places would cost. Look at `table` and `each`. Why bother with the first prime when you can also meet at the second? The two numbers are (2,16) and (10,16). They cost the same if you have to use one impala for both halves.
* [Rectangle.lean](Rectangle.lean) gives the general rule. Think of the two lists of numbers as row and column indices in a table. Put a mark in the cell for each port. Do any three corners of a rectangle give you the fourth? In `criterion` this is both necessary and sufficient for every connected pair of groups on opposite sides to share a port directly.

Try Figure 17 now. Here are all sixteen pairs. See `read` and `positions` in [ReadBoth.lean](ReadBoth.lean).

~~~text
Port   1  2  3  4  5  6  7  8       9 10 11 12 13 14 15 16
T      5 19 20 21  5  5 23 26      28 25 31 25 34 41 46 48
U     14  1 21 23 22 19 19 19      19 25 26 19 28 19 34 36
~~~

Look at columns 12, 6 and 5. We can go from T's 25 to U's 19, back to T's 5, and on to U's 22. Where is (25,22)?

[FirstMeeting.lean](FirstMeeting.lean) goes all the way back to the primes. Start in T's 25 outside the strip. Finish in U's 22 outside it. The theorem `populations` checks that we have 948 choices at one end and 7 at the other. In `between_groups` we can connect the two primes, but no single meeting works. Assign each jump to a farmer who can see both ends. There is always such a farmer. By `forced`, every assignment of every such walk changes hands in ports 12, 6 and 5 in that order. There may be other changes in between. All of this concerns walks confined to these two halos.

## Rebuild the proof

From the repository root, with Lean **4.22.0** and Python 3.11 or later, run

```sh
python3 -B formal/farm/replay.py
```

The temporary files are removed on exit. To keep the proof, add `--out` followed by the path of a **new** directory. Add `--sources` with `--out` to inspect just the sources. That last command checks no Lean proofs. The replay needs the Python and Lean standard libraries and the files in this repository. No GPU or network access is required. Allow time for the two censuses.

The generator reads the two captures made with CUDA revision [9380e08](https://github.com/buildoak/gaussian-moat-cuda/tree/9380e08b4d708d683f4cd5c57147b9548f88840f). It checks the file hashes, the device names, the bitmap against the list of sites and the production letters against the CPU and diagnostic copies. The RTX 4090 and the A100 agree. [table.py](table.py) also reads each list of bytes back from the generated Lean source and compares it with the capture.

[replay.py](replay.py) builds every imported module from source in an empty directory at `--trust=0`, treats warnings as errors and asks Lean for the axioms of every named theorem, including private results. It rejects dependencies outside `propext`, `Quot.sound` and `Classical.choice`. A successful build prints the source digest and a line for each module.

## Where do the numbers come from?

The side is 256. Add six units at each end and include both endpoints. That gives 269 possible coordinates in each direction.

| What the proof checks | T | U |
|---|---:|---:|
| Lattice sites including the margin | 72,361 | 72,361 |
| Gaussian primes | 2,506 | 2,540 |
| Blanks | 69,855 | 69,821 |
| Undirected jumps of length at most six | 4,850 | 4,987 |
| Connected components | 120 | 87 |
| Distinct primes on the strips | 461 | 442 |
| Ports, bottom, top, left, right | 22, 21, 16, 16 | 25, 15, 16, 10 |
| Occupied slots | 75 | 66 |
| Different labels | 53 | 40 |

The `Farm*.in` files are templates. Each becomes a Lean module twice, once under `Farm` and once under `East`.

1. **Dots and white space.** [sites.py](sites.py) supplies Lucas certificates for the norms of the proposed primes and proper divisors for the other norms. There are no axes here. [Sites](FarmSites.in) checks that the table contains all the primes exactly once and in the right order. Start at the bottom left of T's margin and count from zero along the rows. The first dot is at position 19. Try `gap` at position 15,751. Even dividing by every integer from 2 through 10,000 would have left it in. See `sieve_survivor` and `factor`.
2. **Jumps.** [roots.py](roots.py) proposes a way to get to the recorded roots. [Roots](FarmRoots.in) checks both directions of the claim that two dots are connected exactly when they have the same root. For exclusion it has to cover every possible jump. The little squares in this search have side six. `in_range` is why one square and its eight neighbours suffice.
3. **Ports.** [Ports](FarmPorts.in) does the connectivity test inside each strip. A path can leave the strip and rejoin it elsewhere on the same farm. Such a path cannot make two ports into one. [FarmCorner.lean](FarmCorner.lean) explains why T has 484 strip memberships for 461 primes. For the tie at 133 on its bottom fence, read `tie` in [Farm.lean](Farm.lean). The diagnostic list of representatives still needs sorting.
4. **Letters.** [Packet](FarmPacket.in), [Decode](FarmDecode.in) and [Letter](FarmLetter.in) relate the literal bytes to the mathematical result, including the order of the labels, vacant slots, marks, status and padding. Here both farms are clear of both collars. For nonzero marks try the little ring in [FourCut.lean](../TileOp/FourCut.lean). In the expanded sources, `TileOp.Farm.letter` and `TileOp.East.letter` give the two complete statements.

The provenance checks tell us which files we read. Lean checks what is true of the two lists of bytes in its input. We still depend on the record of how those files were obtained. This exercise covers two letters. It does not prove the CUDA implementation correct on other inputs or certify a whole negative scan.

## Could we have crossed out the prime used to name the port?

[Try an eraser](../../paper/evidence/release/thirty/) on the original thirty primes of port 6. A walk in this experiment may use the entire Gaussian plane.

* [ThirtyGeometry](ThirtyGeometry.lean) connects the coordinates with the captured ports. Before looking up possible landings, `captured` proves that the two censuses cover them.
* [ThirtyPaths](ThirtyPaths.lean) checks every shortest walk. [Distances](Distances.lean) proves that lists zero through eighteen are the exact distance classes from the finish. [ThirtyCuts](ThirtyCuts.lean) stops arbitrarily long walks and [Enclosures](Enclosures.lean) proves the sizes of the six remaining components on the finish side.
* [Thirty](Thirty.lean) gives the existence criterion in `answer` and the count of shortest walks in `number`. [Choices](Choices.lean) encodes all $2^{30}$ choices and checks the factorisation of the 120 walks at jumps 9 and 15. [Eraser](Eraser.lean) shows that there are five minimal sets to keep. If we keep just one of those sets, every dot in it is indispensable.
* [Shortcut](Shortcut.lean) proves something about **any** pair of other endpoints. No shortest walk between them needs to visit the representative. [Appointment](Appointment.lean) enumerates the 56 shortest walks obliged to visit it. Before opening [Pencil](Pencil.lean), try finding two lines you can cross out on every sheet.

[Here is an independent search](../../paper/evidence/release/thirty/check.py) using integer arithmetic. It also compares the two captures. Its lists of walks are not inputs to these proofs.
