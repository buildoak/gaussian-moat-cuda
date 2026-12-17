# What do we have to give Lean?

Start with the two circles of radii 35 and 47. Give the impala a maximum jump of two. It gets across. Now add one to 47.

[FourCut.lean](TileOp/FourCut.lean) contains two theorems called `packed_span` and `packed_moat`. There is a reason I like this pair. The input fits on a sheet of paper. We can [draw the entire graph](../paper/evidence/four/). We can also prove what the packed reports give in each case. Lean checks that the ideal reports fit, that decoding and composing them preserves the crossing answer, and that the two graphs give opposite answers. This avoids simulating the CUDA kernels.

Now try the same thing at eighty million. For a positive answer I can still show Lean every single prime. For a negative I have considerably more explaining to do.

## Read §4 with Lean

[Read.lean](Read.lean) opens the definitions and asks for the statements as you encounter them in the paper. Look at `Annulus.reported_of_packets`. What do I have to give you besides a sequence of 256-byte answers before you will believe the last bit? Can I get away with sending you fewer tiles if the bit is set?

To try just this part with Lean **4.22.0**, start at the repository root and run

```sh
cd formal
lake build TileOp.Theorem TileOp.HeightSharp TileOp.LivePorts TileOp.Latch
lake env lean Read.lean
```

There are two exercises at the end. In the first, three columns have told me nothing yet. What happens if I read one more? [Latch.lean](TileOp/Latch.lean) lets me do something even better. [Choose any subset of 28 letters](../paper/evidence/letters/). Two will do if you pick the right two. You may run out of luck with 27.

The other asks what we can deduce when we have the negative answer. Try removing the condition that we've accepted all the columns.

## Run the proofs

Use Lean **4.22.0** and Python 3.9 or newer. The library uses only Lean and its standard library. With the pinned toolchain available, the checks need no network connection, GPU, CUDA compiler or Python packages. From the repository root run

```sh
cd formal
lean --version
python3 -B check.py
python3 -B verify_positivity.py ..
```

Add `--statements` to `check.py` to see the same statements as in the shorter guide. The two exercises are checked either way.

[check.py](check.py) starts in a new temporary directory and builds each module from source. It checks that [TileOp.lean](TileOp.lean) imports the full library. It passes `--trust=0 -j1 -DwarningAsError=true` to Lean and asks for the axiom dependencies of every named theorem and lemma, including private ones. It accepts only `propext`, `Classical.choice` and `Quot.sound`. Add `--verbose` to read the individual replies. The last hash identifies the Lean sources that went into this check.

The second command examines a data assumption. Both the CPU and GPU headers contain 262,144 positive witness values. It checks the range, the equality of the tables and a digest of their little-endian words. It cannot tell you which bytes were actually uploaded on a particular day.

For ordinary interactive use, `lake build` in this directory builds the library. To see the central statements, save these lines as a Lean file and run `lake env lean` on it after the build.

```lean
import TileOp
#check TileOp.Annulus.exact_verdict
#check TileOp.Annulus.barrier
#check TileOp.Annulus.reported_of_packets
#print axioms TileOp.Annulus.exact_verdict
```

## Which statement should I read?

The [paper](../paper/main-appendix/paper.pdf) gives the argument in §4 and a guide in Appendix F. These are useful places to interrupt it.

| Question | Where to look |
|---|---|
| Why is 3 a Gaussian prime but 5 isn't? | [Gaussian integers, divisibility and primality](TileOp/Gaussian.lean) |
| Can I move both circles out and use binary search? | [FixedWidth](TileOp/FixedWidth.lean) checks all twelve positions on [the slider](../paper/evidence/four/). Read `packed_pattern`. |
| How far is the detached walk from the nearest reachable prime? | [Illustrations](TileOp/Illustrations.lean) proves the minimum over the full plane. It also checks the jump at the cut in §2.2. |
| What exactly is being compared? | [Theorem](TileOp/Theorem.lean). `Annulus.exact_verdict` relates the last bit of a scan of valid local reports to a crossing in the full plane. `barrier` gives a strict bound on walks from the origin. |
| What if a path leaves a tile at a corner? | [Grid](TileOp/Grid.lean), [Towers](TileOp/Towers.lean), [Ports](TileOp/Ports.lean) and [Host](TileOp/Host.lean). The intermediate face neighbour matters. |
| How can I forget all but the latest column? | [Frontier](TileOp/Frontier.lean). Inspect the induction step. A component without a collar mark can still be essential. |
| Does a column get taller forever as I increase the radius? | [Height](TileOp/Height.lean) and [the equality examples](TileOp/HeightSharp.lean). [LiveBound](TileOp/LiveBound.lean) counts classes. [LivePorts](TileOp/LivePorts.lean) counts entries, even repeated ones. |
| Are the 50 primes in Figure 11 really all there are? | [Fifty](TileOp/Fifty.lean) checks the enumeration. [Worked](TileOp/Worked.lean) checks the components. |
| Did only one byte change in each of the two letters? | [Letters](TileOp/Letters.lean) proves `single_byte` and `readback` for §3.2.5. Try [changing a bit in the reader's program](../paper/evidence/letters/#let-lean-read-my-post). |
| Can I check all 221,015 columns without iterating over them? | [ThreeColumns](TileOp/ThreeColumns.lean) proves that exactly three have 90 tiles. |
| Are there really 8,948 primes in the little ring that broke the sieve? | [SmallCounts](TileOp/SmallCounts.lean) checks this count and the 1,229 primes in the small table. |
| What can a 256-byte report express? | [Local](TileOp/Local.lean), [Packing](TileOp/Packing.lean) and the end of [Theorem](TileOp/Theorem.lean). The bounds on capacity and arithmetic appear in the hypotheses. |
| Can the sieve delete a prime? | [Sieve](TileOp/Sieve.lean), [the sharp lower limit](TileOp/SieveEdge.lean) and [a lost 75-jump crossing](TileOp/LostCrossing.lean). [Barrett reduction](TileOp/CudaBarrett.lean) and [the nine words of a row](TileOp/CudaRow.lean) follow the machine arithmetic. |
| What if a composite passes the test? | [NoMiss](TileOp/NoMiss.lean), [Montgomery arithmetic](TileOp/CudaMontgomery.lean) and [OutsideDomain](TileOp/OutsideDomain.lean). [FalseBridge](TileOp/FalseBridge.lean) gives two isolated primes that appear to be connected until we apply the second test. |
| Can two coordinates get the same rank in one sample class? | [SampleRank](TileOp/SampleRank.lean) actually inverts the rank function at fixed inputs. The [distribution across columns](../paper/evidence/release/) is a separate measurement. |
| Have we confused an extra edge with a longer walk? | [Threshold](TileOp/Threshold.lean) and [Collars](TileOp/Collars.lean). The edges, components and radial test can change at different times. |
| How can a very long walk be unreachable? | [Island](TileOp/Island.lean) proves the boundary test. [IslandCheck](TileOp/IslandCheck.lean) proves a checker sound. Run it on the packed drawing in [Lean](island/) or use the [C++ checker](../verification/island/). [IslandCount](TileOp/IslandCount.lean) accounts for the axis under reflection. |
| How did we count the same prime only once? | [Source32Data](TileOp/Source32Data.lean) checks the little disk. [Collar32](TileOp/Collar32.lean) puts all 59 starts in one local group. [Source32](TileOp/Source32.lean) assigns each prime to its owner. [Whole32](TileOp/Whole32.lean) gives the argument for a separate strip calculation. |
| Which part of the width limit needs a large search? | [Overgraph](TileOp/Overgraph.lean), [Sharp](TileOp/Sharp.lean) and [Sharp40](TileOp/Sharp40.lean). Read the hypotheses `Reached` and `Wide` separately. |
| What if we forbid the jump to A? | [OneJump](TileOp/OneJump.lean) describes the last branch. [LastMetre](TileOp/LastMetre.lean) gives two ways round it. [LastThree](TileOp/LastThree.lean) orders the finishes. [ExitCheck](TileOp/ExitCheck.lean) checks every site near the branch and gives a second way of bounding the answer after the cut. |

## Moving from 32 to 34

The radius of the innermost circle stays at 101. [Source34](TileOp/Source34.lean) proves the sixty interior marks lie in a single local group before the first merge. [Stopping34](TileOp/Stopping34.lean) shows how we already have the sixtieth mark at 33 even though no new jump is possible. It also finds the first prime beyond the cut one jump past the reported endpoint at 34. The position of this prime in the whole list uses two ordinary prime counts, which remain inputs.

Try [the two primes on the same farm](../paper/evidence/turn/). [OuterPair](TileOp/OuterPair.lean) settles one question in the whole plane. [Detour](TileOp/Detour.lean) answers the other, including how far beyond the fence we have to go, however long a walk we are willing to take.

Can we keep using 64 bits to store the maximum? [PackedPeak](TileOp/PackedPeak.lean) proves how to leave out two fixed bits for all the primes in this ring. [CarryPair](TileOp/CarryPair.lean) gives the two different answers on an actual pair. [See the two words.](../verification/source32/wrap/)

Now use both farms. [TwoFarm](TileOp/TwoFarm.lean) counts 1,317 primes in one connected component in the union of the two halos. [The two farms own 1,308 of them](../verification/source32/turn/). Where did the other nine land? Try `ownership`. Two ports lead to the same 249 primes. See `twice` to understand how we could have counted 1,557. For the other pair, [TwoFarmCarry](TileOp/TwoFarmCarry.lean) finds the third port among thirteen. In both examples we prove the order of the ports. The numbers we use to name a group inside one farm can be changed.

## When can we forget a group?

In [Retirement](TileOp/Retirement.lean) I can give any one row a mark of its own and follow it through the columns. Once the last reference to the row leaves the frontier it cannot come back. `final_sum` shows that a single representative per live class gives the same answer as following every mark individually.

[Streaming](TileOp/Streaming.lean) applies this to the decoded reports. `point_once` and `point_unique` identify the column in which each reached prime gets counted. `portless` deals with the case where none of the group's points ever appear on a port. `census` gives the count and maximum. The tests for a negative are `criterion32` and `Source34.grouped_census`.

What would I need to prove the last prime from these counts? Read the hypotheses of `Streaming.replay32` and `Streaming.replay34`. Every row must give the true count and maximum for its tile and label. We need a full family of correct reports, one representative per live class and the stated final maximum. A table reconstructed at 512 sampled tiles gives only part of that evidence.

## Why would I carry three primes the impala couldn't get to?

[Stop at radius 16](../paper/evidence/seam/). There are four primes to carry into the next calculation. I have reached just one of them. The [little example](TileOp/BandExample.lean) shows how I find, lose and invent ways to reach a prime just outside the circle.

[Bands](TileOp/Bands.lean) gives the general rule for passing individual coordinates between bands. `stitch` proves we get exactly the same contacts, partition and marks at the next cut as if we'd searched the whole disk again. `continuation` lets us keep doing this. `terminal` proves what follows when there are no marked contacts left. A port can have members on both sides of a cut. These proofs do not check that more complicated implementation.

## The long lists of primes

For the experiment with fixed endpoints in Appendix D.4, [exchange a section of one walk for a section of another](splice/). Lean checks the original coordinates, proves that the exchange saves 576 jumps and checks which landings require another tile. The [proof of the exchange](TileOp/WalkSplice.lean) makes no claim of optimality.

Those are separate, optional builds. [Try three dots first](paths/). The generator is free to suggest coordinates, factorizations and witnesses. Lean checks the certificates, the distances, the sequence of pieces and the collars. The [ledger](paths/checked.csv) identifies the individual proof inputs. Rechecking all the long walks takes substantial time.

A proof of what a faithful computation returns cannot check whether a particular GPU run was faithful. The operator theorem takes valid reports. The machine arithmetic results assume the indicated tables and operations. The large exclusions and counts need the full computations described in the paper. Neither the packet examples nor the positive paths establish them. The [general finiteness theorem](https://github.com/openai/math/blob/adc7f1241b42e322a6451854ab7e4b4c146bf78a/lean/OAI/NumberTheory/GaussianMoat/Main.lean#L99-L103) is OpenAI's separate result.
