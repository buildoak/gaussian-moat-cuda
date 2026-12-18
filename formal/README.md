# What do we have to give Lean?

Start with the two circles of radii 35 and 47. Give the impala a maximum jump of two. It gets across. Now add one to 47.

[FourCut.lean](TileOp/FourCut.lean) contains two theorems called `packed_span` and `packed_moat`. There is a reason I like this pair. The input fits on a sheet of paper. We can [draw the entire graph](../paper/evidence/four/). We can also prove what the packed reports give in each case. Lean checks that the ideal reports fit, that decoding and composing them preserves the crossing answer, and that the two graphs give opposite answers. This avoids simulating the CUDA kernels.

Now try the same thing at eighty million. For a positive answer I can still show Lean every single prime. For a negative I have considerably more explaining to do.

If you've got Lean installed and ten minutes to spare, [start with four dots](REPLAY.md). Each small experiment lets you try one of the checks we use on the large ones.

## Read §4 with Lean

For the arithmetic I use `Radial.normSq`. This is the square of the
Euclidean distance from zero, $a^2+b^2$. In §1.1 I call the same
integer the Gaussian norm. Thus the prime $(2,1)$ has `normSq` five.

[Read.lean](Read.lean) opens the definitions and asks for the statements as you encounter them in the paper. Look at `Annulus.reported_of_packets`. What do I have to give you besides a sequence of 256-byte answers before you will believe the last bit? Can I get away with sending you fewer tiles if the bit is set?

To try just this part with Lean **4.22.0**, start at the repository root and run

```sh
cd formal
lake build TileOp.Theorem TileOp.HeightSharp TileOp.LivePorts TileOp.Latch
lake env lean Read.lean
```

There are two exercises at the end. In the first, three columns have told me nothing yet. What happens if I read one more? [Latch.lean](TileOp/Latch.lean) lets me do something even better. [Choose any subset of 28 letters](../paper/evidence/letters/). Two will do if you pick the right two. You may run out of luck with 27.

The other asks what we can deduce when we have the negative answer. Try removing the condition that we've accepted all the columns.

How far have we got after the first seven? [Corollary 4.11](corners/Columns.lean) answers this for every nonempty prefix. On the little ring from 41 to 53 we can actually [leave the eighth column unread](corners/LastColumn.lean). From the repository root run `python3 -B formal/corners/join.py --last` with Python 3.10 or later. This separate replay includes the exact cut and the negative example.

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

You can now do this inside Lean as well. From the repository root run `python3 -B formal/locations/run.py --table` with Python 3.10 or later. Try [replacing a table entry](locations/#will-206-do) by a multiple of 103. Does zero work?

For ordinary interactive use, `lake build` in this directory builds the library. To see the central statements, save these lines as a Lean file and run `lake env lean` on it after the build.

```lean
import TileOp
#check TileOp.Annulus.exact_verdict
#check TileOp.Annulus.barrier
#check TileOp.Annulus.reported_of_packets
#print axioms TileOp.Annulus.exact_verdict
```

## Can we start with the bytes that came back from the GPU?

Yes. In Figure 17, take the second 5 and the first 19. One is at offset 68 in T, the other at offset 49 in U. Do they talk about the same thirty primes? And can you introduce me to one of them?

Try [two whole farms](farm/). From the `formal` directory run `python3 -B farm/replay.py`. This is a separate build. We check the dots, the blanks, all possible jumps, the ports and all 512 bytes in these two letters. Then have a look at `same_two` in [Pencil.lean](farm/Pencil.lean). Which two landings can I remove from every one of 56 walks?

And when you give the pencil to your neighbour, do you ever need it back? [Try ten different meeting places](../paper/evidence/handover/). In [Rectangle.lean](farm/Rectangle.lean), `criterion` tells you how to answer the question from the reports alone. In [FirstMeeting.lean](farm/FirstMeeting.lean), `forced` tells you in which port the pencil has to come back on the actual two farms.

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
| Why did the last timing in Table 6.2 stop after 259 letters? | [Count the corners](corners/). Then let the impala go 449 units to the right, and then 450. |
| Do I owe you 47 jumps for taking away one prime? | [Only eight](corners/eight/). Try counting the fastest crossings before and after the erasure. |
| Can I erase a prime and still get through in two columns? | [Give it 47 more units](corners/OneFurther.lean). We get exactly [307,200 shortest detours](corners/Step49.lean) between the two neighbours. |
| Does a column get taller forever as I increase the radius? | [Height](TileOp/Height.lean) and [the equality examples](TileOp/HeightSharp.lean). [LiveBound](TileOp/LiveBound.lean) counts classes. [LivePorts](TileOp/LivePorts.lean) counts entries, even repeated ones. |
| Are the 50 primes in Figure 11 really all there are? | [Fifty](TileOp/Fifty.lean) checks the enumeration. [Worked](TileOp/Worked.lean) checks the components. |
| How many of the 56 directions could never have worked? | [EvenStencil](TileOp/EvenStencil.lean) takes out 26 directions. `same_scan` gives the very same list of successful lookups, in order. Try `first_step` before using this near zero. |
| Did only one byte change in each of the two letters? | [Letters](TileOp/Letters.lean) proves `single_byte` and `readback` for §3.2.5. Try [changing a bit in the reader's program](../paper/evidence/letters/#let-lean-read-my-post). |
| Could both neighbours have four ports and still disagree on which is third? | [Lift one farm](../paper/evidence/slide/). In [Slide](TileOp/Slide.lean), `overlap` finds three common ports and `false_positive` shows how we could invent a crossing. |
| Can I check all 221,015 columns without iterating over them? | [ThreeColumns](TileOp/ThreeColumns.lean) proves that exactly three have 90 tiles. |
| Are there really 8,948 primes in the little ring that broke the sieve? | [SmallCounts](TileOp/SmallCounts.lean) checks this count and the 1,229 primes in the small table. |
| What can a 256-byte report express? | [Local](TileOp/Local.lean), [Packing](TileOp/Packing.lean) and the end of [Theorem](TileOp/Theorem.lean). The bounds on capacity and arithmetic appear in the hypotheses. |
| Can the sieve delete a prime? | [Sieve](TileOp/Sieve.lean), [the sharp lower limit](TileOp/SieveEdge.lean) and [a lost 75-jump crossing](TileOp/LostCrossing.lean). [Barrett reduction](TileOp/CudaBarrett.lean) and [the nine words of a row](TileOp/CudaRow.lean) follow the machine arithmetic. |
| How many reports did we expect? | [Count the corners](corners/) instead of repeating the search for tiles. The tile in the first column that we have to include for the sake of a single point is worth a look. |
| Could I invent roads between 205 pairs of primes without changing a single letter? | [Read both letters](locations/). Keep the extra dots but shrink the tiles to side 24. [Exactly two letters change](locations/TwoLetters.lean). |
| What if a composite passes the test? | [NoMiss](TileOp/NoMiss.lean), [Montgomery arithmetic](TileOp/CudaMontgomery.lean) and [OutsideDomain](TileOp/OutsideDomain.lean). [FalseBridge](TileOp/FalseBridge.lean) gives two isolated primes that appear to be connected until we apply the second test. |
| Can two coordinates get the same rank in one sample class? | [SampleRank](TileOp/SampleRank.lean) actually inverts the rank function at fixed inputs. The [distribution across columns](../paper/evidence/release/) is a separate measurement. |
| Have we confused an extra edge with a longer walk? | [Threshold](TileOp/Threshold.lean) and [Collars](TileOp/Collars.lean). The edges, components and radial test can change at different times. |
| How can a very long walk be unreachable? | [Island](TileOp/Island.lean) proves the boundary test. Run [compiled Lean](island/) or the [C++ checker](../verification/island/) on the original drawing. For a proof of separation in the kernel, [change the drawing](island/shore/). [IslandCount](TileOp/IslandCount.lean) accounts for the axis under reflection. |
| May I have one longer jump? | [Four primes](island/shore/Pebble.lean), one way in and [a walk to the point of departure](island/shore/Bridge.lean). Start with `python3 -B formal/island/shore/run.py --four` from the repository root. |
| What about the jump in Figure 28? | [Three ways in](island/tickets/). With one ticket only one works. With two all three work. Try `python3 -B formal/island/tickets/run.py`. |
| How did we count the same prime only once? | [Source32Data](TileOp/Source32Data.lean) checks the little disk. [Collar32](TileOp/Collar32.lean) puts all 59 starts in one local group. [Source32](TileOp/Source32.lean) assigns each prime to its owner. [Whole32](TileOp/Whole32.lean) gives the argument for a separate strip calculation. |
| Which part of the width limit needs a large search? | [Overgraph](TileOp/Overgraph.lean), [Sharp](TileOp/Sharp.lean) and [Sharp40](TileOp/Sharp40.lean). Read the hypotheses `Reached` and `Wide` separately. |
| What if we forbid the jump to A? | [OneJump](TileOp/OneJump.lean) describes the last branch. [LastMetre](TileOp/LastMetre.lean) gives two ways round it. [LastThree](TileOp/LastThree.lean) orders the finishes. [ExitCheck](TileOp/ExitCheck.lean) checks every site near the branch and gives a second way of bounding the answer after the cut. |

## Moving from 32 to 34

How many primes can we miss **inside** the distance of the last one we reach? [Disk34.missed](TileOp/Disk34.lean) separates the ordinary prime counts, the correctness of the local reports and the two numbers from the [measurement](../paper/evidence/source34/). They are all inputs. The last seven integer radii through 24,289,458 add no axial prime. Lean checks that part without the large counts.

The radius of the innermost circle stays at 101. [Source34](TileOp/Source34.lean) proves the sixty interior marks lie in a single local group before the first merge. [Stopping34](TileOp/Stopping34.lean) shows how we already have the sixtieth mark at 33 even though no new jump is possible. It also finds the first prime beyond the cut one jump past the reported endpoint at 34. The position of this prime in the whole list uses two ordinary prime counts, which remain inputs.

Try [the two primes on the same farm](../paper/evidence/turn/). [OuterPair](TileOp/OuterPair.lean) settles one question in the whole plane. [Detour](TileOp/Detour.lean) answers the other, including how far beyond the fence we have to go, however long a walk we are willing to take.

Now pay a dollar every time you jump towards zero. [Retreat](TileOp/Retreat.lean) proves that eleven dollars is the best we can do from Z to E. If the impala is allowed to visit a prime more than once, what changes? Look at `simple_run` and `with_repeats`. The proof of `eleven` still works.

Start at $1+i$. Can I check a walk from the bytes alone? [FromOne](TileOp/FromOne.lean) spells out the two inputs you still owe me, a check on the decoded jumps and primality of the landings. It proves the resulting walk reaches the specified prime, including in the full plane. The jump lower bounds in `lower34` and `lower36` are independent of the files. The answer to the exercise with all four minima is at the end, in `ninety`.

How many more jumps can I buy for five? [Five.lean](TileOp/Five.lean) gets another **329,186** for the walk to $(33\,129\,139,58\,086\,090)$ with a jump of six. For the trick try adding 18 four times to a height above seven and see which of the five heights you can divide by five. For the bound on all walks read `projected` and `lower`.

Can we keep using 64 bits to store the maximum? [PackedPeak](TileOp/PackedPeak.lean) proves how to leave out two fixed bits for all the primes in this ring. [CarryPair](TileOp/CarryPair.lean) gives the two different answers on an actual pair. [See the two words.](../verification/source32/wrap/)

Now use both farms. [TwoFarm](TileOp/TwoFarm.lean) counts 1,317 primes in one connected component in the union of the two halos. [The two farms own 1,308 of them](../verification/source32/turn/). Where did the other nine land? Try `ownership`. Two ports lead to the same 249 primes. See `twice` to understand how we could have counted 1,557. For the other pair, [TwoFarmCarry](TileOp/TwoFarmCarry.lean) finds the third port among thirteen. In both examples we prove the order of the ports. The numbers we use to name a group inside one farm can be changed.

## When can we forget a group?

In [Retirement](TileOp/Retirement.lean) I can give any one row a mark of its own and follow it through the columns. Once the last reference to the row leaves the frontier it cannot come back. `final_sum` shows that a single representative per live class gives the same answer as following every mark individually.

[Streaming](TileOp/Streaming.lean) applies this to the decoded reports. `point_once` and `point_unique` identify the column in which each reached prime gets counted. `portless` deals with the case where none of the group's points ever appear on a port. `census` gives the count and maximum. The tests for a negative are `criterion32` and `Source34.grouped_census`.

What would I need to prove the last prime from these counts? Read the hypotheses of `Streaming.replay32` and `Streaming.replay34`. Every row must give the true count and maximum for its tile and label. We need a full family of correct reports, one representative per live class and the stated final maximum. A table reconstructed at 512 sampled tiles gives only part of that evidence.

## Why would I carry three primes the impala couldn't get to?

[Stop at radius 16](../paper/evidence/seam/). There are four primes to carry into the next calculation. I have reached just one of them. The [little example](TileOp/BandExample.lean) shows how I find, lose and invent ways to reach a prime just outside the circle.

An earlier cut can lose an entire crossing before we have even started. Draw the circles of radii 11 and 19. Allow jumps of $\sqrt 2$. Give me only those starts which are already there at radius 12. In [ThinBand](TileOp/ThinBand.lean), `false_negative` reads the same partition twice. The result depends on whether the new prime $(7,10)$ gets its mark. Try `cutoff` to find out exactly how thick the first band would have to be in this example. `no_new_marks` gives a general condition for leaving the flags alone.

[Bands](TileOp/Bands.lean) gives the general rule for passing individual coordinates between bands. `stitch` proves we get exactly the same contacts, partition and marks at the next cut as if we'd searched the whole disk again. `continuation` lets us keep doing this. `terminal` proves what follows when there are no marked contacts left. A port can have members on both sides of a cut. These proofs do not check that more complicated implementation.

What if the guard is so wide that we have kept the origin itself? In [PrimeOnly](TileOp/PrimeOnly.lean), `prime_only` lets us drop that one record. We must first record all the connections and marks on the primes in the guard. Every jump from zero must land in the old disk. Even equality of the jump length and the radius will do, since the old disk owns the circle.

## Why did the best answer change?

At $K=40$ there are two versions of “how far did we get?” In one we have to finish in the last of the 64 pieces of the octant. In the other we can finish anywhere. [Try the last three jumps](../verification/direct-walk/three_jumps.py).

* In [Slice63](TileOp/Slice63.lean) both the positive route and the bound stay in the last piece. [SliceCollar](TileOp/SliceCollar.lean) moves the two circles. [SliceReturn](TileOp/SliceReturn.lean) allows the walk out of the piece, retaining the restriction on its **last** prime. For this we need a bound on whole components reaching the cut. Beware of applying an unrestricted result from `LastThree` or `MovingCollar` with only a local bound. The unrestricted premise at T is false.
* In [Cuts40](TileOp/Cuts40.lean), start with `of_representatives`. If no group occurs on both faces of a piece, a walk can use only one cut. `from_tables` then joins the bounds for 64 pieces and 63 cuts. `masked_tables` handles the repeat in piece 10. The proofs take the facts about the components in the reports as hypotheses. The [program that reads the reports](../verification/direct-annulus/cuts.py) is separate.
* [Farms](TileOp/Farms.lean) keeps a second distance. Give a jump across the [fence at column 453,571,247](../verification/direct-annulus/CUTS.md) a cost of one. You can make as many jumps on either side as you like for free. Given just the two neighbouring farmers' reports and a walk, `minimum` tells us that two is the lowest price we can pay.
* [PeakPair](TileOp/PeakPair.lean) proves the endpoint rule for J and L, including the real equality cases. The key inputs are a bound apart from those two points and a way to reach J. [CollarTransfer](TileOp/CollarTransfer.lean) proves why one upper bound still works when we move the inner circle. [PeakCollar](TileOp/PeakCollar.lean) takes us from no crossing at 47 to a crossing at 48 without changing any edge.
* [Neighbor](TileOp/Neighbor.lean) checks the entire component of a perfectly good prime W which lies farther out than H. We can prove it unreachable from our original collar without a single report. [Find all four shortest walks](neighbor/) and see which jump we have to make even if we take the long way round.

What if I tell you where to finish and insist that you start at zero? In [Tips](TileOp/Tips.lean), `example34` and `example36` combine two different checks. A walk gets us to the proposed prime. An upper bound from every possible entrance to the last annulus rules out anything farther away. The proofs require the checks on the landing sites and the bounds in the enlarged graphs. `bracket34` and `bracket36` tell us what remains if the bounds don't meet.

The two searches in `example36` and `too_short` have the **same outer radius**.
An actual [walk on primes](../verification/direct-walk/guest36.json.gz)
rules out the required upper bound in the narrower annulus. [Guest](TileOp/Guest.lean)
shows you the last three jumps. [Radii](TileOp/Radii.lean) asks how much
the distance from zero tells you about who got a lift. With the arrival,
upper bound and second walk supplied, all 262,138 integer bands in §6.16
contain a prime of each kind.

In [FromRim](TileOp/FromRim.lean) I keep the outer circle and go looking
for the **nearest** prime from which I can still reach its collar.
`lower` works with bounds on the extrema in the pieces. `global` lets the
walk leave the annulus. `threshold` also asks for a path achieving the
minimum. In return we get the answer for every admissible inner radius.

[RimRadius](TileOp/RimRadius.lean) asks whether a quarter of a millionth
is enough room to put a single prime in the annulus. Try a third of a
millionth. `millionth` proves both answers without reading any reports.
At the other end of the interval a thousandth is enough to lose a
crossing. `Wide.both_ends` needs the [large sweep](../verification/direct-annulus/#inwards)
and [one walk](../verification/direct-walk/inlet.py). The walk alone
suffices to include the upper endpoint. [Try it on two jumps](inlet/).
Then keep going for another 860,101. In [Inlet.lean](inlet/Inlet.lean),
compare `on_the_dot` with `given_sweep`. Only the second asks for a
bound on other walks.

Can we dispense with that sweep? [Below](TileOp/Below.lean) uses
[a line and 55 components](../verification/compare-curves/#outside)
to prove the same bounds. Look for `widths`. This time we can also
predict which prime **every** successful impala has to start on at width
575,162. Read `forced` and `one_more` together. One tells us about a
walk we have never seen. The other gives two possible starts when the
width decreases by one. `three` says these are the only choices. You can try `isolated` without any computation
on the data. We supply the factors of the norms of all 112 possible
landing sites around one prime.

Suppose I offered to deliver your impala to any of the other 1,028
primes. How far could you go? [Draw a second, much smaller region](enclosure/).
In `exact_peak` you can leave the ring and even the octant. In
`move_outer` you have to fit between the two circles again. For the
[shortest walks](enclosure/price/) we have to put numbers on some of
the dots in the drawing. I can go one jump faster if you let me choose
where to finish.

## What would it take to jump out of the drawing?

Pick a row outside the starting cell. In [Curve](TileOp/Curve.lean), `rectangle_iff` gives the range of columns in that row which the impala can reach. `dilation` turns the question round. If one particular interval of columns is outside, which starting cells in the first row do I have to examine? `must_test` shows we miss no possible departure. `together` joins the resulting exclusion to a proof of arrival. Both the check on the region and the walk itself are inputs.

Now try it on [eleven rows](../paper/figures/escape.svg) of John Tinsman's [deposited example](https://doi.org/10.5281/zenodo.24600452). [ApparentExit](TileOp/ApparentExit.lean) checks the two row lists, the jump length, the first strong test, the second witness and the primality of the landing site. It also exhibits the two factors that make the takeoff impossible. Go to `Six` in the same file for a second pair, this time in one row. The lists of sides come from the data.

At √40 there were [six more jumps](../verification/compare-curves/pairs.json) to check. Here we could take off every time. [TrySix](TileOp/TrySix.lean) proves that all six starting points are prime. You will find two landing sites, two factorisations and two more occasions on which we needed the second test. The [table check](verify_positivity.py) reads the four entries used in these examples from both implementations. It took a [separate calculation](../verification/compare-curves/) to establish that these were all the possibilities left by the first tests.

## Which prime comes next?

Put [four primes](../paper/figures/adjacent.svg) in order of their
distance from zero. In [Adjacent](TileOp/Adjacent.lean), `next_orbits`
rules out anything between A and B, and between C and D, even allowing
signs and exchange of coordinates. `six` takes you from A to D.
The [other walks](adjacent/) can be checked separately. To establish
that the two middle primes belong to a different component you need
a valid cut, with A outside. To say which component we can reach
from one and one we need a way of getting to the chosen endpoint as well.

## Two jumps, or 123?

Give me the two primes on either side of a bad landing. I can get from one to the other in [4,245,696,000 ways](../paper/evidence/bypass/) in 123 jumps. I cannot do it in 122. How can removing the composite have cost us only **one** more jump on the long walk? [Move the ends](bypass/). In `Conclusion.lean` compare `bypass` with `actual` and `added`. In the last of these we have to be careful to **keep** a point whose norm has a known proper divisor.

## The long lists of primes

How did two searches come to suggest the same composite at jumps 185 and 178? Look at [Eleven](TileOp/Eleven.lean). The point (410, 819) has norm $(4^{11}+1)/5$. Replace eleven by any prime greater than five. The proof of `family` shows why the integer is always composite and always passes the first strong test. For the result see [Crandall and Pomerance](https://doi.org/10.1007/0-387-28979-8), Theorem 3.5.10. At jump 6,147,977 of the second proposal we needed another entry in the table. `later` uses 75.

Jump 3,210 of [the walk to J](../verification/direct-walk/far40.json) is worth a detour. To certify one of the factors three levels down we tried twelve Fermat tests. All twelve accepted 410,041. [Go back one column.](../paper/evidence/twelve/) Then one more. [TwelveBases](TileOp/TwelveBases.lean) checks the table of remainders and recovers the three factors. [Twelve](TileOp/Twelve.lean) rules out any successful Lucas certificate for this composite and finishes the proof for the actual landing.

For the experiment with fixed endpoints in Appendix D.4, [exchange a section of one walk for a section of another](splice/). Lean checks the original coordinates, proves that the exchange saves 576 jumps and checks which landings require another tile. The [proof of the exchange](TileOp/WalkSplice.lean) makes no claim of optimality.

Could we have saved 577? The shortest crossing takes 10,332 jumps on 157 halos and 9,756 on 158. Between two specified primes the corresponding minima are 753 and 177. For the [two clipped drawings](distance/) we prove the reasoning in [Distance](TileOp/Distance.lean) and evaluate the checks with compiled Lean. For [a second proof](distance/pages/) we give the impala the entire halos and check even the divisions in the kernel. Try the five sites in the first jump after the two impalas meet again.

Those are separate, optional builds. [Try three dots first](paths/). The generator is free to suggest coordinates, factorizations and witnesses. Lean checks the certificates, the distances, the sequence of pieces and the collars. The [ledger](paths/checked.csv) identifies the individual proof inputs. Rechecking all the long walks takes substantial time.

A proof of what a faithful computation returns cannot check whether a particular GPU run was faithful. The operator theorem takes valid reports. The machine arithmetic results assume the indicated tables and operations. The large exclusions and counts need the full computations described in the paper. Neither the packet examples nor the positive paths establish them. The [general finiteness theorem](https://github.com/openai/math/blob/adc7f1241b42e322a6451854ab7e4b4c146bf78a/lean/OAI/NumberTheory/GaussianMoat/Main.lean#L99-L103) is OpenAI's separate result.
