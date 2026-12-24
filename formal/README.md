# Checking the Gaussian moat proof in Lean

Suppose we kept every Gaussian prime in an annulus and found all the connected components. Would any component meet both collars? **Theorem 14** says that we get exactly the same answer by computing the tiles independently, combining their reports and retaining only the frontier and the crossing bit.

Start with [Read.lean](Read.lean) and [§4.7 of the paper](../paper/manuscript.pdf#page=65). Compare the two sides of `Annulus.exact_verdict` in [Theorem.lean](TileOp/Theorem.lean).

```lean
(a.scan A a.columns).span ↔ a.crossing
```

On the left we scan valid reports in column order. On the right we ask for a prime path across the full annulus. The right side mentions neither tiles nor an octant. To apply the equivalence to a recorded answer, we still need evidence that the run produced and combined the right reports ([§4.9](#from-a-scan-to-a-recorded-answer)).

## Run the proofs

With **Lean 4.22.0** and **Python 3.10 or later** installed, run this from the repository root.

```sh
python3 -B formal/check.py --statements
```

The [library](TileOp.lean) and [reading guide](Read.lean) use only files in `formal/` and the standard libraries. You can run this offline without a GPU, a Lake build, mathlib, FJ64 or any saved measurements. Elan reads the [pinned toolchain](lean-toolchain) from this directory.

Look for `PASS Read.lean (statements and exercises)`, `Modules 76 including dependencies`, `Theorems 1930` and the final axiom audit. The first exercise asks whether we can stop when the bit is still clear after three columns. In the example it changes on the fourth. The second asks what we can conclude from a complete negative.

For work in an editor, run `lake build` in `formal/` followed by `lake env lean Read.lean`. The [checker](check.py) builds in a fresh temporary directory even if Lake has already built the library.

### Separate checks

The main command omits the following proofs. Run each from the repository root.

| Question | Command | Input beyond the library |
|---|---|---|
| How do globally named contacts work in other graphs (§§4.10 and 7.6)? | `python3 -B formal/contacts/replay.py` | [Three Lean files](contacts/) in `formal/contacts/` |
| Do the two recorded reports match the graphs, down to all 512 bytes (§A.5)? | `python3 -B formal/farm/replay.py` | [Two saved captures](../paper/evidence/release/measurements/) from the RTX 4090 and A100. See [the shared face](farm/). |
| Does the actual second-base table keep every prime in the test domain (§F.1)? | `python3 -B formal/table/replay.py` | [Prepare the FJ64 headers](table/README.md) first. This is the only replay here that needs the separate table. |

These three scripts and the main checker use one Lean thread, trust level zero and warnings treated as errors. For any of the three supplements, append `--out` and the path of a new directory to keep the generated files. Adding `--sources` as well stops before Lean checks the proofs.

### Walks and exclusions

The six `formal/paths/check_*.py` scripts use only files under `formal/`. For the longer proofs we supply actual coordinates from [the two §C.3 walks](../paper/evidence/witnesses/), [the May interval](../paper/evidence/search-cost/translate.json) or [the additional §D.4 walks](../verification/direct-annulus/thresholds/). All these inputs are included.

The [two complete walks at K = 36](paths/README.md) give a separate way to check the positives in §C.3. With Python alone, `python3 -B formal/paths/test_verify.py -v SourceTests.test_recorded_walks` compares both saved lists with [their recorded counts and digests](paths/checked.csv). This leaves primality and the jumps to be proved.

With Lean installed, try the first three points with `python3 -B formal/paths/test_verify.py -v LeanTests.test_calibration_prefix`. To check all 10,332 and 30,340 points, run the two commands below. Allow at least tens of minutes per walk. Each uses two Lean threads for the generated proofs.

```sh
python3 -B formal/paths/verify.py calibration
python3 -B formal/paths/verify.py appendix
```

Python compares the generated list with the saved coordinates in order. Lean checks primality, the jumps, the collars and the absence of repeated points. These proofs require no hypothesis about the detector or a connection to the origin.

Two experiments explain why the starting point matters. At the cut in §2.3, [six primes](paths/Cut.lean) admit a jump across the line but cannot be reached from zero. Run `python3 -B formal/paths/check_cut.py`. For the [129 positions in §D.4](paths/README.md#can-we-fill-the-gaps-in-the-may-search), `python3 -B formal/paths/check_translate.py` checks the deductions. The longer `may.py` run supplies the actual walk for all 113 positive positions. The 16 exclusions use a bound from a CPU scan.

[Section D.4](paths/README.md) also puts a walk on primes beside an upper bound from a larger graph. The [arithmetic and the implications](paths/Thresholds.lean) can be checked separately with `python3 -B formal/paths/check_thresholds.py`. To check the two additional walks themselves, see [the commands for the long walks](paths/README.md#reach-the-reported-points-on-primes-alone).

The calibration check then appends [one more jump](paths/Calibration.lean). With the inner radius fixed at 80,000,000 it proves a crossing at outer radius 80,015,787. For 80,015,788 it checks the exclusion given the reported upper bound on reachable norms in the wider scan (§D.4).

To connect each checked walk directly to the theorem about **all** integer outer radii with disjoint collars, use the [three complete applications](paths/README.md#put-the-walk-and-the-bound-together). Each final theorem states the remaining assumption about its wider CPU calculation.

Why did a shift of one unit make the boundary check pass? The [five possible landings](paths/README.md#why-move-both-circles-by-one) of §C.4 also tell us what a clean result leaves undecided.

The [seven changes of side in §D.4.1](seven/) need both kinds of proof. One [route with 2,075 jumps](../paper/evidence/seven/walk.json) suffices to show that seven changes are possible. To rule out six we check [the exclusions](seven/rows.xz) separately in 180 jobs. Run `python3 -B formal/seven/replay.py --jobs 3` to check both parts.

## What the checks establish

Follow [§4](../paper/editions/04-correctness.md) alongside [Appendix F](../paper/editions/appendix-f-lean.md). The Lean names below are in the namespace `TileOp`. Some source comments use earlier section numbers. This guide follows the current PDF.

For inner radius $r$, outer radius $R$, tile side $S$ and squared jump limit $K$, [`Annulus`](TileOp/Theorem.lean) assumes $0<r<R$, $K\ge 0$ and the two conditions in (4.1). With $C=\lfloor\sqrt K\rfloor$, these are $2C<S$ and $R-r>S\sqrt 2+2\sqrt K$. The paper takes $K$ positive. Lean also allows zero.

Each valid report specifies the exact halo and strip bitmaps, ordered strip components, their positions and representatives, and local labels that distinguish the referenced roots. The construction `Annulus.ideal` supplies one such family. The equivalence holds for every valid family.

| Paper | What to look for in Lean |
|---|---|
| §4.3 · Lemma 1 | [Local](TileOp/Local.lean) computes components separately in the halo and each strip. In [Ports](TileOp/Ports.lean), `Survey.face_lists_eq` gives both neighbours the same ordered ports. Their local labels may differ. |
| §4.4 · Lemmas 2, 4–6 and Corollary 3 | [Grid](TileOp/Grid.lean) and [Towers](TileOp/Towers.lean) give the active rows, `corner_transfer` and `edge_coverage`. [`Survey.port_prime_iff`](TileOp/Ports.lean) relates port connectivity to paths between primes. |
| §4.5 · Lemmas 7–8 and Proposition 9 | [Radial](TileOp/Radial.lean) justifies integer collar tests when $K\le r^2$. A port inherits the marks of its whole halo group. [Ports](TileOp/Ports.lean) rules out a crossing in a group without ports. [Host](TileOp/Host.lean) contracts ports into local groups. |
| §4.6 · Lemma 10 and Corollary 11 | [`Frontier.invariant`](TileOp/Frontier.lean) keeps both connectivity and the crossing bit. After $n>0$ columns [`Annulus.scan_corridor_iff`](TileOp/Columns.lean) covers the octant through $x=nS+C$. See [`exact_prefix`](TileOp/LastColumn.lean) for the coverage test. |
| §4.7 · Lemmas 12–13 and Theorem 14 | [Folding](TileOp/Folding.lean) reduces the full annulus to an octant. [Barrier](TileOp/Barrier.lean) proves confinement. In [Theorem](TileOp/Theorem.lean) read `Annulus.exact_verdict`, `positive`, `barrier` and `finite` together. |
| §4.8 · Theorem 15 and Proposition 16 | [Height](TileOp/Height.lean), [HeightSharp](TileOp/HeightSharp.lean) and [ThreeColumns](TileOp/ThreeColumns.lean) count tiles. [LiveBound](TileOp/LiveBound.lean) counts distinct classes and [LivePorts](TileOp/LivePorts.lean) counts right-face entries, including repeated labels. |
| §4.9 · Recorded answers | [`word_complete` and `reported_of_packets`](TileOp/Theorem.lean) have different hypotheses. See [the run requirements](#from-a-scan-to-a-recorded-answer). |
| §4.10 · Lemma 17 | The separate [`Cover.correct`](contacts/Contacts.lean) proof gives each shared vertex a single name wherever it occurs. The paper proves the more general version in which neighbours agree on ordered groups of vertices. |

A crossing detected in a prefix persists. If the scan covers the octant and finds no crossing, every point reachable from zero has radius strictly less than $R-\sqrt K$, where $R$ is the outer radius. The run protocol reads every column for a negative. In the mathematical model, the first seven columns can already cover every prime in an octant with eight columns (`seven_of_eight`). A positive annular crossing alone does not establish reachability from zero. [Four](TileOp/Four.lean) gives a finite example.

## From a scan to a recorded answer

* **Capacity and arithmetic.** `Annulus.word_complete` assumes the geometry of `Annulus`, valid reports, $K\leq 40$, $K\leq r^2$ and `Sieve.Supported`. Here $r$ is the inner radius. For side 256 and margin at most six, [HaloGuard](TileOp/HaloGuard.lean) gives the outer radius limit 2,147,483,391. The earlier tile operations must have succeeded. Each report may contain at most 192 port positions in all and at most 128 retained groups.
* **Recorded answer.** To use `Annulus.reported_of_packets`, supply $K\leq r^2$, equality with the expected packet at each address read, accepted status there and agreement between the decoded scan and the recorded bit.
* **Primality.** The large-radius sieve requires $r\geq 100$. [SieveEdge](TileOp/SieveEdge.lean) gives the counterexample at 99. [CudaBarrett](TileOp/CudaBarrett.lean) and [CudaRow](TileOp/CudaRow.lean) check the row arithmetic and the nine words. [NoMiss](TileOp/NoMiss.lean) and [CudaMontgomery](TileOp/CudaMontgomery.lean) treat a graph that can contain additional vertices. A negative on this larger graph implies a negative on the genuine primes, given correct root congruences, positive witness words, the stated numerical bounds and correct accepted packets. A positive needs its own evidence. The [header check](table/README.md) supplies one concrete choice of the tables.
* **Large runs.** The section numbers in the two comments in [Theorem.lean](TileOp/Theorem.lean) refer to an earlier draft. In this edition see §6.1.1 for K = 36 and §6.1.2 for K = 40. `Annulus.lower36_bound` and `Annulus.selected40_bound` require the corresponding complete negatives in §§6.1.1–6.1.3. In [Overgraph](TileOp/Overgraph.lean), `lower36` and `selected40` instead assume bounds on the norms reached in the specified enlarged graph. Neither implication proves a run supplied its premise. The Lean sources do not verify a compiler, concurrent execution, device memory or transfers.

## Other questions to try

| Question | Where to look |
|---|---|
| Does a walk of 33 jumps prove that we cannot go farther? | [Certificates](TileOp/Certificates.lean) checks the walk in §2.6 and the set admitting no exit separately, including the 363 other possible landing sites. |
| Which lattice sites become vertices? | [Gaussian](TileOp/Gaussian.lean) derives the prime classification. [Sieve](TileOp/Sieve.lean) gives the exact mask under a correctness hypothesis on the final primality test. |
| Which differences can a future join detect (§E.5)? | [Interface](TileOp/Interface.lean) characterises indistinguishable partitions under arbitrary undirected continuations. [TwoContacts](TileOp/TwoContacts.lean) gives the exact four-bit cost when there are two contacts. The geometry of an annulus may exclude some of these continuations. |
| Where can a walk pass from one halo to the next? | [Surveys](TileOp/Surveys.lean) recovers a shortest walk on the 19 regenerated sites (§B.2.4) and checks the prime seen by four tiles in §6.2.1. The rectangle criterion for a single handover is `Handover.once` in [Interface](TileOp/Interface.lean). |
| Can crossings of two overlapping annuli belong to different components? | [LastEntry](paths/LastEntry.lean) uses the nine starts from §1.5. [FixedWidth](TileOp/FixedWidth.lean) proves `separate_crossings` in §7.5. The lemma `strict_barrier_from` in [Barrier](TileOp/Barrier.lean) applies to walks starting at any vertex strictly inside the inner circle. |
| How does one more unit of radius change a verdict (§F.2)? | [FourCut](TileOp/FourCut.lean) proves the two packed answers at inner radius 35. [Letters](TileOp/Letters.lean) compares two pairs of complete reports and [Latch](TileOp/Latch.lean) identifies every subset sufficient to establish the crossing. |

## What is the smallest message?

In §E.5 we allow arbitrary undirected graphs on both sides of a cut. The two sides share $n$ named contacts and two terminals. We want only the crossing verdict after **any** continuation on these names. There is one message for a crossing already made. If the two terminals are still separate, which partitions can we afford to confuse?

* [Messages](TileOp/Messages.lean) answers the question for all $n$. See `sharp`, `formula` and `fixed_width`. For two contacts we need eleven messages, or four bits at fixed width. For sixteen, five bytes suffice and 39 bits can fail.
* [Numbering](TileOp/Numbering.lean) proves that reading and writing a partition in order are inverse operations. The [two captured lists](farm/) illustrate the calculation with real groups.
* [ThreeRows](TileOp/ThreeRows.lean) gives a crossing we lose if we number unmarked groups afresh on each face. Look for `endpoints`, `split_fails`, `three` and `neutral`. The impossibility proof even allows an excursion to escape the two rows between its endpoints. [Faces](TileOp/Faces.lean) works with the ports themselves. In `lost` we omit the connections between faces within each tile. One comparison within the middle tile is enough to recover the crossing (`restore`). The theorem `detour` shows how to get across if the faces are separate on (4,9) alone.
* [FourLists](TileOp/FourLists.lean) counts the states when a message must give the four list lengths, even on success, and distinguish failure. It allows all partitions with up to 192 positions, including some that can never occur. See `exact_size` and `capacity`. The lower bound of 903 bits still holds if we charge even the two terminal classes against the allowance of 128 groups (`limit_128`). The resulting 113 bytes suffice for crossing information. The minimum for a real tile with its geometry is a separate question.

[Try the examples in §E.5](../paper/evidence/messages/) and compare the decoded answers with the recorded samples. The GPU measurements in the paper use 256-byte tile reports.

## Can we check the cuts one at a time?

Take the [64 CPU pieces in §D.4](../verification/direct-annulus/CUTS.md). A local group touching one cut might also touch the next. If none does, a walk can use at most one distinct cut. It can cross that cut many times.

[Separate.lean](TileOp/Separate.lean) gives a test on the representatives of the groups. Under its hypotheses, `below_iff` reduces the bound on all reached points to a bound inside each piece and a check at each cut. The theorem `two_cuts` shows what goes wrong if the test is dropped. The computation supplies the groups and the representatives.

## When can the host decide a crossing?

In [Delivery.lean](TileOp/Delivery.lean), complete columns may arrive out of order. After each delivery the host processes as many consecutive columns as it can, beginning with the first one still required. See [the experiment in §7.2](../paper/evidence/delivery/).

* `gap` identifies the first unread column after any list of deliveries. `state` proves that the batches actually read give the same frontier as the corresponding prefix in order. `packets` gives the crossing equivalence for any permutation of all the complete, correct, accepted columns.
* Under the window rule in `Within`, `capacity` bounds the number of reports waiting at each delivery, including those just received. For the $K=40$ scan in §6.1.3, `four_columns` gives an upper bound of 1,484,800 bytes with a window of four columns. This counts only the buffered reports.
* `piles` checks the six peak counts for the two small annuli. `delayed` shows what happens when column 2 arrives just after column 3. At outer radius 47, `sixteen` and `tight` show that delaying the answer until the last delivery requires room for at least sixteen reports, and that sixteen suffice.

## Do the reports determine the length of a shortest crossing?

[Pin.lean](TileOp/Pin.lean) compares the two graphs in §7.4. Begin with the crossing between radii 46 and 58. Remove the single site $(19,46)$. Both graphs admit a crossing.

* `sites_iff` checks the 79 Gaussian primes in the original octant annulus. `five`, `six` and `minimum` give the two shortest lengths.
* `same` proves that even the least coordinates of the groups and ports, the incidences and the collar marks agree at every address. `no_distance` rules out any reader that must give the shortest length on both graphs from just this information. A reader who can ask for the sites again is outside this statement.
* The [two numerical calculations](../paper/evidence/pin/) compare all 8,704 bytes in each set of reports. The two computations use the same primality test. The second excludes one site.

## What can the same reports tell us in another graph? (§7.6)

The [contact argument](contacts/) allows a job to contain a whole component that never meets another job. For a finite network with a given rational solution of Kirchhoff’s equations, the reports decide whether the effective conductance is positive. Doubling every conductance preserves all the connections and doubles the current. Run `python3 -B formal/contacts/replay.py` to check these statements together.

## Counting at K = 32 (§§6.2.1 and F.3)

[Source32Data](TileOp/Source32Data.lean) checks the initial disk, including the 59 primes in the inner collar. [Source32](TileOp/Source32.lean) assigns each prime to a single owner. [Retirement](TileOp/Retirement.lean) and [Streaming](TileOp/Streaming.lean) explain when its contribution can be counted exactly once.

[Recorded32](TileOp/Recorded32.lean) separates three claims.

* `ReportCount.jobs` checks the 7,798 columns, giving 47,772,405 jobs. It checks each proposed top row against both radial inequalities and uses the exact active interval to count that column.
* `ReportCount.traffic` takes two ordinary-prime counts as hypotheses for the denominator. The 256-byte reports use 12,229,735,680 bytes. Including the additional 1,552 bytes per tile gives 86,372,508,240 bytes. The two divisions in the statement truncate the average bits per prime after seven decimal places.
* `Streaming.recorded32` takes correct reports, correct ownership summaries, valid representatives and the measured annular count and maximum. It gives 103,711,268,594 reachable octant primes and the unique farthest prime in that octant, $(1{,}879{,}505, 2{,}106{,}442)$. The origin is excluded. The low maximum also implies a negative for the annulus.

[Whole32](TileOp/Whole32.lean) gives the corresponding conditional result for the separate disk method. The two numerical executions supply evidence, distinct from the proofs of these implications.

## Auditing the sources

Compare the library, table and farm checks with [the replay counts and digests](replays.csv). Each row includes all dependencies of its root module, so the rows overlap. The first includes 75 proof modules and the umbrella module that imports them.

Each of the three prints a SHA-256 digest. Sort the module names, including their dependencies in this repository. For each, hash the name, one zero byte, the original Lean source bytes and one zero byte, in that order. The reading guide is run separately. It is outside the library digest.

Append `--verbose` to show the axiom dependencies of each explicitly named theorem, definition, abbreviation, structure and inductive type, including private declarations. In the farm replay, the generated Lucas certificates are grouped in lists of up to 128 for these queries. Each list depends on all its entries. Every named theorem still receives its own query. The [checker](check.py) asks Lean for these dependencies in each defining module. It accepts only `propext`, `Classical.choice` and `Quot.sound`. Its source index expects the declaration syntax used here. Anonymous instances and the two exercises are compiled but receive no separate entry in the index.
