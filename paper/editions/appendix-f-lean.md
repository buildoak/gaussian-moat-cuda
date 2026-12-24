# Appendix F. The mathematical statements in Lean

## F.1. From the lattice to the frontier

Theorem 14 equates the final bit of the scan with the existence of a prime path across the full annulus. In `formal/TileOp/Theorem.lean` the scan uses the grid and the local reports. The definition of `crossing` uses only the primes, the two circles and the jump limit, with no tiling or restriction to an octant.

We prove the equivalence first for mathematical reports, then for their representation by 256-byte packets. Applying the result to a run requires evidence about the packets received and the computation performed on them.

**The mathematical reports.** In the namespace `TileOp`, the structure `Annulus` contains $K,r,R,S$, where $r$ and $R$ stand for $R_{\mathrm{in}}$ and $R_{\mathrm{out}}$. It requires $0<r<R$, $K\ge0$ and both geometric conditions in (4.1). Lean expresses these conditions by integer comparisons. The function `normSq` gives the Gaussian norm. For nonnegative arguments `SqrtSumLE x y z` expresses $\sqrt x\le\sqrt y+\sqrt z$.

For an annulus `a`, a family `a.Reports` includes the local data from which we form the reports. It supplies exact halo and strip bitmaps, the complete ordered strip components, their positions and a representative from each. The coordinate axes used for ordering agree on opposite faces. Local labels must distinguish different halo roots referenced by ports in one tile. In `Theorem.lean`, `ideal` constructs such a family from the mathematical prime sets. For *any* such family `A`, `exact_verdict` states
$$
\mathtt{(a.scan\ A\ a.columns).span}\quad\Longleftrightarrow\quad
\mathtt{a.crossing}.
$$
The bit is set if and only if a prime path crosses the full annulus. A set bit after a prefix of complete columns already suffices to prove a crossing (`positive`). If the bit is clear after the complete scan, every point reachable from zero has radius strictly less than $R-\sqrt K$ (`barrier`).

**Joining local paths.** `Gaussian.lean` proves the classification of §1.1 from divisibility in the Gaussian integers. For Lemma 1, `Local.lean` treats bitmap rank, edge enumeration and the two component calculations. Opposite faces have the same ordered list of ports, even when their labels differ. This is `Survey.face_lists_eq` in `Ports.lean`.

`Grid.lean` and `Towers.lean` give the integer sections, row intervals and enumeration in Lemma 2 and Corollary 3. For a prime common to two diagonal halos, `corner_transfer` supplies the intermediate tile of Lemma 4. By Lemma 5 the two endpoints of every permitted jump in the octant annulus lie in a common halo.

It follows that two represented primes are connected precisely when their ports are connected (Lemma 6, `Survey.port_prime_iff`). The first exit argument excludes a crossing in a group without a port. `Host.lean` gives the contraction to local groups and `Radial.lean` relates the integer tests to the collar definitions.

**The frontier after a partial scan.** After a column has been processed, a crossing may cease to meet the frontier. Its existence must still be recorded. In `Frontier.lean`, `invariant` identifies the connections and marks on the frontier with those induced by the processed graph. The bit records a crossing anywhere in that graph.

The region decided by a prefix of $n>0$ columns extends to abscissa $nS+C$, including the margin (`scan_corridor_iff` in `Columns.lean`). In `LastColumn.lean`, `exact_prefix` gives a sufficient condition for this region to cover the whole octant annulus. In Corollary 11 seven of eight columns already do so (`seven_of_eight`).

In general a zero bit at a cut does not give a negative answer for the whole annulus. In the first exercise at the end of `Read.lean` the bit is zero after three complete columns and one after the fourth. The second exercise replaces the complete column count `a.columns` in the negative hypothesis by an arbitrary natural number $n$. The proof of confinement then lacks the required coverage.

**Confinement.** `Folding.lean` and `Barrier.lean` give Lemmas 12 and 13. The proof of Lemma 13 in §4.7 looks back from a first visit to the outer collar. In Lean we proceed forwards by induction. The argument in `strict_barrier_from` applies to every starting vertex strictly inside the inner circle. In the absence of a crossing each new landing stays strictly below the outer collar. If the landing lies in the annulus, `SafePrefix` also supplies a path to it from an inner-collar prime. Each fresh entry starts such a path again.

For $K\ge2$, starting at zero or at $1+i$ gives the same set of nonzero destinations. This is `origin_iff_seed` in `Barrier.lean`. When $K<2$ only zero is reachable from zero. See `Boundary.lean` for the two collar examples in §E.2 and `Shift.lean` for the five landings in §C.4.

These proofs are independent of the general theorem in §1.3. In `Background.lean` a separate argument assumes a uniform bound $B$ on the number of primes in each component. Then `origin_radius` bounds the distance attainable from zero by $B\sqrt K$ and `crossing_width` bounds the width of any annulus admitting a crossing by $(B+1)\sqrt K$. The same file proves the graph reductions behind the earlier searches in §2, including `BFS.run_exact` for the two most recent levels, `band_exact` for the moving band and `MSF.threshold_iff` for a minimum spanning forest.

**The size of a column and its frontier.** `Height.lean` proves the upper bound of Theorem 15 and the three numerical maxima. `HeightSharp.lean` proves that the bound can be attained at arbitrarily large radii. At inner radius $80\,000\,000$, width $15\,782$ and tile side 256, exactly three columns have height 90. They are numbered $220\,563$, $220\,564$ and $220\,565$ from zero (`calibration_height_iff` in `ThreeColumns.lean`). For Proposition 16, `LiveBound.lean` proves that two representatives on the right strip within one jump of each other already belong to the same class and gives the counts in §E.4. `LivePorts.lean` bounds the number of entries, including repeated labels.

**Information at a cut.** In §E.5 we allow every undirected continuation on the named contacts and two terminals. In `Interface.lean`, `terminals` relates a crossing to a path between the two terminals. The theorem `project` replaces excursions into the processed graph by connections in its partition at the cut. By `observations`, two processed graphs give the same answer for every continuation exactly when both have already joined the terminals or their partitions of the shared names agree. The interiors may have different vertex sets.

In `TwoContacts.lean`, `enough` and `necessary` check the eleven possibilities for two contacts, and `bits` gives the exact fixed width of four bits. The independent calculation in `paper/evidence/interface` tries all $64\times64$ pairs of simple graphs on the four names. For an arbitrary number of contacts, `sharp` in `Messages.lean` gives the least number of messages, `formula` gives the count in §E.5 and `fixed_width` the cost in bits.

`read_rank` and `write_back` in `Numbering.lean` prove that numbering and decoding a partition are inverse operations. In `formal/farm/Farm.lean`, `five_bytes` checks that the two five-byte numbers in §E.5 reproduce every equality between names in the respective recorded lists. For every further join on these names, `all_joins` gives the same verdict. In `FourLists.lean`, `capacity` checks the 903-bit bound including the four lengths and the failure symbol. The lower bound survives the 128-class restriction in `limit_128`. These counts allow partitions and continuations which the geometry of a tile may exclude.

**Connections between faces.** Take $K=4$, $S=5$ and radii 45 and 57. In `ThreeRows.lean`, `three` gives a crossing through three rows of tiles and `neutral` checks the unmarked middle group. By `endpoints`, every octant crossing joins $(23,40)$ to $(20,53)$. No two consecutive rows of halos contain both endpoints, even if the intermediate primes may lie outside those rows (`split_fails`).

In `Faces.lean`, `lost` shows that the crossing disappears if we keep all matches, marks and equalities within a face but omit comparisons between different faces of every tile. Restoring just the comparison supplied by the jump from $(20,47)$ to $(20,49)$ suffices (`restore`). There is another route if we omit such comparisons on tile $(4,9)$ alone and keep every other report intact (`detour`).

**The 256-byte representation.** We now replace the local reports by packets of bytes and perform the collar tests with machine words. The theorem `word_complete` gives the crossing equivalence for the decoded packets constructed in this model. In addition to the geometry and valid mathematical reports it requires
$$
K\le40,\qquad K\le r^2,\qquad
R<S\left\lfloor\frac{2^{31}-1-C}{S}\right\rfloor .
$$
The last condition, `Sieve.Supported`, keeps the signed halo coordinates in range. In `HaloGuard.lean`, `all_halos_fit_iff` proves necessity as well as sufficiency for this purpose. At $S=256$, $C\le6$ it gives $R\le2\,147\,483\,391$. The predicate `prior` records whether the earlier operations succeeded at a tile. It must hold at every tile. The four face lists together must use at most 192 positions, with at most 128 retained groups. `Thickness.lean` also checks that the rounded width condition in the application implies the exact inequality in (4.1).

**A recorded answer.** The proposition `Reported` asserts agreement with a scan of valid reports in correctly ordered batches. To derive it by `reported_of_packets` we need $K\le r^2$. At each address in the processed prefix the received bytes must agree with the mathematical packet and the status must indicate success. The recorded bit must agree with the scan of the decoded packets. In particular `lower36_bound` and `selected40_bound` in `Theorem.lean` take the respective complete negatives as hypotheses. The evidence for those negatives comes from the computations.

**The primality tests.** For equality with the prime graph, `Sieve.tile_iff` requires supported coordinates, $r\ge100$, correct residue roots and a correct final primality decision on its domain. That domain consists of odd integers $100<n<2^{63}$ with no prime divisor from 3 through 41. For $R\ge100$, `sharp_inner_radius` in `SieveEdge.lean` shows that the lower limit 100 on $r$ is sharp for correctness at every representable site. For row lengths 267 and 269, `CudaBarrett.lean` and `CudaRow.lean` account for the residue calculations and all 288 bits in the nine output words, including the padding, given the specified tables.

For confinement a weaker guarantee suffices. We may include extra vertices provided we keep every prime and every permitted jump between primes. Every prime path then remains a path in the enlarged graph, so a negative answer there rules out a prime crossing (`NoMiss.lean`).

In `CudaMontgomery.lean`, `Input.masks` relates the word model of both strong tests to the resulting bitmaps. For each ordinary prime $p\le10\,000$ with $p\equiv1\pmod4$, `Sieve.ValidRoots` requires the smaller positive root $r_p$, satisfying $0<2r_p<p$ and $r_p^2\equiv-1\pmod p$. The second table must contain positive 16-bit witnesses. Given these tables, the three numerical restrictions above, $r\ge100$, correct accepted packets for the enlarged graph and a negative final bit, `Input.barrier` gives the same strict bound for the origin component of genuine primes.

The check on the actual entries is separate. From `formal` run `python3 -B table/replay.py`. The file `table/Table.lean` defines `referenceInput` by combining a proved search for the roots with the $262\,144$ entries read from the two headers. The theorem `keeps_primes` proves that every prime in the test domain passes.

The axis prime $(0,103)$ illustrates why the witnesses must be positive. It uses the entry 111 in slot $233\,033$. Replace 111 by 206. Since $206\ge103$, the routine reduces the base modulo 103, obtains zero and accepts. If we put zero in the slot directly, the routine skips the reduction. Every power it tests is then zero and we lose the prime. The theorem `one_word` checks both changes.

The upper bound on the modulus matters too. Take the point
$$
p=(1\,576\,450\,879,3\,995\,190\,446),\qquad N(p)=2^{64}-59.
$$
In `OutsideDomain.lean` we check both that $N(p)$ is prime and that the model of the arithmetic rejects it at base two, before using the table.

**A separate CPU calculation.** The independent check of three negative answers in §D.4 uses a sieving limit of $4\,096$ and a Fermat test to base two for off-axis candidates. In `Overgraph.lean`, `coverage` gives the inclusion of the prime vertices. The theorems `wide36`, `lower36` and `selected40` require an upper bound on the norm of every vertex reached from the inner collar in that larger graph. The bound must lie strictly below the threshold for the outer collar. To use the maximum found by the search we must account for every reached vertex.

To check the cuts between pieces separately, assign a common representative to the vertices of each local group. At each cut list the representatives of all incident groups. To pass from one cut to another a walk must use a group on both lists. If no representative occurs on two lists, a walk can use at most one distinct cut, possibly many times (`of_labels` and `below_iff` in `Separate.lean`). We can then check the bound within the pieces and at one cut at a time. The computation must supply complete lists. The theorem `two_cuts` gives a three-vertex counterexample if we drop the condition on the representatives.

**Checking the proofs.** The accompanying `formal/Read.lean` collects the statements in the order of the argument. From the `formal` directory, run `python3 -B check.py --statements` with Lean 4.22.0. The script builds the library in an empty directory with trust level zero. It checks the axiom dependencies of the indexed declarations, allowing only propositional extensionality, classical choice and soundness of quotient types. The option `--verbose` shows the dependencies by declaration. The witness table, the pair of recorded reports and the two complete walks in §C.3 have separate checks.

The proofs concern the operations defined in the model. The compiler's translation, the contents of device memory, concurrent execution and the transfer of the answers remain outside it.

## F.2. Two complete small computations

In §1.5 we could cross at outer radius 47 but not at 48. In §3.2.5 we followed two reports. Here we check both complete scans in Lean. Take $K=4$, $S=5$ and inner radius 35. At outer radii 47 and 48 we have the same nine starting primes in the octant, seven of them outside the component of the origin. Each grid has seven columns. The first has 28 tiles, the second 30.

At 47 a single walk suffices to prove a crossing. The proof checks the seven jumps from $(15,32)$ to $(17,42)$ in Figure 62. In `Surveys.lean`, `Recovery.seven` and `at_least_seven` also show that this walk is shortest in the union of the two clipped halos used to recover it in §B.2.4.

At 48 we must exclude every crossing. The proof checks all 71 primes of the octant annulus. A list of 34 primes contains every start, every listed prime is reachable, and no permitted jump leads from a listed prime to an unlisted prime in the octant annulus. The largest norm on the list is $2\,053<46^2$, so the outer collar is never reached.

**The packed reports.** At these radii the large-radius sieve is outside its domain. We form the masks from the exact prime sets and take the operations preceding packing to have succeeded. To apply the result for the 256-byte representation we must still check the two capacity limits.

The halo has $10\times10$ sites. Split it into 25 squares of $2\times2$ sites. Any two sites in the same square are at squared distance at most 2. All the primes in that square therefore belong to one halo group and those in any one face strip to at most one port of that strip. Thus there are at most 25 halo groups and $4\cdot25$ ports, within the respective limits of 128 and 192. Applying `word_complete` now gives the two packed verdicts, `packed_span` and `packed_moat` in `FourCut.lean`.

**The reports needed for a crossing.** At 47 let the host use any subset of the 28 reports. It identifies groups by their labels within each tile and matches ports whenever it has both reports on a common face. Four particular tiles determine whether this procedure can establish a crossing. They all contain $(15,34)$ in their halos (Figure 62).

![At left, the seven-jump walk uses the first shared port of $B$ and $A$. The dashed lines meet at $(15,35)$. At right, each tile shows the group containing $(15,34)$ and the ports containing this prime. The alternative $D,C,A$ uses two face matches through $C$ without an extra jump.](../figures/latch.svg){width=100%}

Write $A,B,C,D$ for the presence of the reports from tiles $(3,7),(3,6),(2,7),(2,6)$ respectively. The host can establish a crossing exactly when
$$
A\land\bigl(B\lor(C\land D)\bigr).
$$
In $A$ the group reaches the outer collar. In $B$ and $D$ it reaches the inner collar. The host can join $A$ directly to $B$. The diagonal pair $A,D$ has no common face, but $C$ supplies the two matches required to join them.

Adding a correct report cannot undo a connection. This reduces the $2^{28}$ possible tests to five. The two subsets $\{A,B\}$ and $\{A,C,D\}$ suffice. Now take all reports except $A$, all except $B,C$, and all except $B,D$. Each of these three collections fails. Every subset contains one of the two successful collections or lies inside one of the three unsuccessful ones.

Five choices among the four displayed reports work. The remaining 24 reports are arbitrary, giving $5\cdot 2^{24}=83\,886\,080$ successful subsets. In `Latch.lean` the declaration named `which` requires correct bytes only at the addresses used. For complete columns processed in order, `latch` gives the first positive on finishing column 3, the fourth column. Failure to join the marks with a subset alone gives no negative answer for the whole annulus.

**Moving the outer circle.** When the radius increases from 47 to 48, tiles $C$ and $A$ retain exactly the same halo primes and jumps (`unchanged` in `Letters.lean`). The theorem `facing` identifies the ten shared primes in ports of sizes 2, 6 and 2. The change is in the outer marks. Only byte 212 of each report changes, from 4 to 0 on the left and from 10 to 0 on the right (`single_byte`).

**Errors in the local data.** Consider the graph in our octant. At outer radius 47, deleting the edge from $(17,40)$ to $(17,42)$ removes every crossing in this graph. The deletion is made in the graph itself. Losing just one copy of an edge surveyed by several tiles need have no such effect. At radius 48, admitting the composite site $(19,42)$ produces a crossing even if the final landing must be prime. Both assertions are checked in `FourLoss.lean`. In the misaligned example of Figure 21, `Slide.false_positive` in `Slide.lean` shows how matching by position can give a false crossing when the strips differ.

A separate example tests the restriction on the sieve. At $K=36$ and radii 48 and 450 there are $8\,948$ primes in the octant annulus (`SmallCounts.lean`). The true graph admits a 75-jump crossing, yet sieving outside the prescribed domain eliminates all 40 possible starts (`LostCrossing.lean`). `OracleRange.lean` checks the boundary-interval arithmetic and the example with $1+i$ in §C.4.

**A crossing beyond the reach of the origin.** At $K=4$ the annulus from radius 46 to 58 admits the walk of §1.5. In `Illustrations.lean` the minimum squared distance from the origin component to the six primes of the walk is 8. In particular, no prime of that walk is reachable from zero. `Four.lean` proves the crossing, including its packed verdict, and the maximum distance attainable from the origin at $K=4$. For the twelve translated annuli of width 12 in §C.1, see `packed_pattern` in `FixedWidth.lean`.

**Two reports from the device.** For the two full-size neighbours of §3.2.3 we can check all 512 recorded bytes. From `formal` run `python3 -B farm/replay.py`. In `farm/Farm.lean` the statement `matching` identifies the prime sets on both sides of each of the 16 shared positions. At position 6 the representative is $(20\,000\,001,70\,207\,030)$ on both sides. Its local indices are 542 and 540, its roots 5 and 174, and its reported labels 5 and 19 (`six`). The statement `combined` proves that the union of the two halos connects the representatives of ports 5 and 7, although each halo taken separately fails to connect them.

Two details of the underlying prime lists illustrate the checks. In the same file, `first_dot` verifies the first prime and `gap` justifies the omission of $(19\,999\,887,70\,207\,028)$. The point survives the small sieve, but its norm factors as $72\,551\,933\cdot73\,451\,141$ (`sieve_survivor` and `factor`). In `tie`, positions 13 and 14 along the bottom of $T$ have the same first coordinate in the ordering key, 133. Their second coordinates, $-4$ and $4$, decide their order.

For a sample of many tiles the choice of addresses also matters. In §C.4, for fixed radii, seed and sampling class, `inverse_rank` in `SampleRank.lean` recovers both signed coordinates from a rank under the revised rule. This excludes ties. The number of different columns selected is still a measurement.

**Local groups and their composition.** A port can inherit a mark from a prime elsewhere in its halo group. For the 50 primes of Figure 11, `Worked.lean` checks the 110 edges, the two components and this inheritance by a port containing no marked prime. In `Examples.lean`, `four_rows` checks the column of Figure 23 and `after_C` checks the result of combining the three reports of Figure 22.

**One change of tile.** For two neighbouring tiles we can characterise exactly when every connection from one to the other can be made with just one change of tile. In a matrix mark $(i,j)$ when left group $i$ and right group $j$ share a port. The condition is that three marked corners of any rectangle imply the fourth (`Handover.once` in `Interface.lean`). The three corners give a walk, and the fourth shortens three changes of tile to one. Repeating this reduction proves sufficiency. If the fourth corner is missing, the three others already give a counterexample.

## F.3. Counting each reachable prime once

A prime may occur in four halos. The count in §6.2 must include exactly one copy if the prime is reachable from zero, and none otherwise. We first identify the set to be counted, then assign each contribution to a tile and to a column of the scan.

**The starting disk.** At $K=32$ all 693 primes in the octant through squared radius $11\,375$ are reachable from zero (`Source32Data.lean`). Of these, 634 lie strictly inside radius 101 and 59 form the inner collar. In `Collar32.lean`, `one_label` places all 59 in one group of the first tile.

Every annular path from one of these 59 primes can be prefixed by a path from zero. Conversely, if there is no crossing from 101 to $2\,823\,061$, a walk from zero stays inside the outer circle. If it ends in the annulus, its last entry supplies an inner-collar prime. Thus the reachable octant primes are the disjoint union of the 634 in the smaller disk and the annular primes reachable from the inner collar (`split` in `Source32.lean`).

**Ownership.** The rule in `Source32.lean` assigns each annular prime $(a,b)$ to tile $(\lfloor a/S\rfloor,\lfloor b/S\rfloor)$. For $S=256$ and outer radius at most $2\,823\,061$, `unpack` recovers the norm from the 64-bit value. Add the two eight-bit offsets to the lower-left corner of the owning tile to recover the coordinates. The comparison of packed values preserves the order by norm (`packed_le`).

For $P=(256,261)$, `Surveys.lean` checks the four tiles of Figure 63. Tile $(1,0)$ contains $P$ in two strips and owns no prime at all. Tile $(1,1)$ owns $P$ and records offsets 0 and 5.

**Retiring a class.** A later column may still connect an unmarked class to the inner collar. We retire the class when it has no right port facing an active tile in the next column. Its contribution then enters the total if the class has an inner mark. A group with an inner mark and no ports contributes in its own column. This is the earliest safe retirement. The crossing compositor (§B.1) keeps even exposed right ports until the next compaction. No future match can use them.

`Retirement.lean` follows the contribution of a group as its class joins others. In `Streaming.lean`, `point_once` and `point_unique` identify exactly one column in which each reached prime is counted. The theorem `census` gives the count and maximum for the annular calculation.

**What does the final maximum establish?** At outer radius $2\,823\,061$ the first integer satisfying the outer norm test is $7\,969\,641\,470\,464$. By `criterion32`, the maximum norm reached from the inner collar lies strictly below this threshold if and only if the annular answer is negative. To apply `replay32` we supply four facts.

1. Each ordinary report agrees with the mathematical packet and passes its status check.
2. Each pair of tile and label occurs once in the companion table, including the empty slots among the 128 slots per tile. Each entry gives the correct count and maximum for the primes owned by that group.
3. At each step the reduction uses one representative per live class.
4. The maximum returned by the reduction is $7\,969\,636\,944\,389$.

These four facts imply a negative answer and identify a farthest reachable prime. For the count in the whole octant we add the 634 primes strictly inside radius 101. Given also the measured annular count $103\,711\,267\,960$, `Streaming.recorded32` in `Recorded32.lean` gives $103\,711\,268\,594$ reachable primes in the octant and identifies $(1\,879\,505,2\,106\,442)$ as the unique farthest one there.

**Bits per prime.** `ReportCount.jobs` derives the $47\,772\,405$ tiles from the grid alone. For the denominator we need all primes in the octant annulus, including those unreachable from zero. Write $\pi_j(x)$ for the number of ordinary primes up to $x$ congruent to $j$ modulo 4. Given $\pi_1(2\,823\,061^2)=138\,994\,558\,173$ and $\pi_3(2\,823\,061)=102\,566$ as in §D.5, `ReportCount.traffic` checks the denominator, both report volumes and their quotients in bits per prime, truncated to seven decimal places.

In `OctantCount.lean`, `disk_count` proves the formula for $G(x)$, the number of octant primes of norm at most $x$. At the cutoff $L$ of §D.5, `next_iff` identifies the unique octant prime with norm in $(L,L+24]$. Thus `increment` gives $G(L+24)=G(L)+1$ without evaluating either large count.

**The independent disk calculation.** For the search from $1+i$, `Whole32.from_strips` requires correct factor and root tables, the specified partition into strips and correct local labels. The selected groups must be exactly those connected to $1+i$, each counted once with its correct count and maximum. Given a maximum below the same threshold and a prime attaining it, we recover the count and a farthest prime of the origin component. In both calculations the execution supplies the local data and the measured totals.

## F.4. The cost of visiting a port representative

In §7.4 we changed the set of permitted landings. Here we keep the prime graph and the endpoints fixed. A representative determines the position of a port in a list. Requiring the walk to visit that particular prime can cost two extra jumps.

Take the two adjacent tiles of Figure 17 at $K=36$. The first connects ports $P_5$ and $P_6$, the second $P_6$ and $P_7$. We fix the representatives of $P_5$ and $P_7$ as our endpoints. In the coordinates of the drawing they are $(-1,38)$ and $(3,74)$. The representative of $P_6$ is $R=(1,54)$. Add $(20\,000\,000,70\,206\,976)$ to recover the original coordinates.

The walk in Figure 17 takes twenty jumps. The first ten bring us to $X=(-8,61)$ and the last six start at $Y=(6,59)$. In between we jump from $X$ to $A=(-6,59)$ and take three more jumps within $P_6$ to reach $Y$ (Figure 68).

![We vary the walk from $X$ to $Y$. Each total includes ten jumps before $X$ and six after $Y$. The shading shows the common strip, the ring the representative of $P_6$ and the cross the missing midpoint.](../figures/bridge.svg){width=100%}

The distance from $A$ to $Y$ is twelve. Two jumps of length at most six would require a landing at the midpoint $M=(0,59)$. Its actual coordinates $(20\,000\,000,70\,207\,035)$ are both divisible by five.

We can, however, omit $A$ altogether. From $X$ we jump straight to $(-4,63)$, at squared distance $4^2+2^2=20$, then to $(1,60)$ and on to $Y$. This gives nineteen jumps in all. If we require a visit to $R$, we can go from $(1,60)$ to $R$, then to $(4,55)$ and on to $Y$. It takes thirteen jumps to reach $R$ and eight to finish.

**Lower bounds in the full plane.** Search from each endpoint to a depth of nine jumps, allowing every Gaussian prime in the plane. Including the starting points, we obtain lists of 52 and 45 primes. They have no prime in common. Any walk of at most eighteen jumps would have a point on both lists. Thus nineteen jumps are necessary and sufficient.

Repeat the test from the start and $R$ with allowances of nine and three jumps. The lists of sizes 52 and 18 are disjoint. From $R$ and the finish the allowances of three and four give disjoint lists of sizes 18 and 14. Hence the two parts require at least thirteen and eight jumps respectively. Visiting the representative raises the minimum from nineteen to twenty-one.

In `farm/Bridge.lean`, `next_point` accounts for every possible landing up to the required depths. The statements `picture`, `three`, `shortcut` and `with_name` check the walks and bounds. The independent check in `paper/evidence/bridge` uses primality certificates for 97 sites and a proper divisor for each of $2\,609$ excluded norms.
