# Appendix C. Experiments and verification

## C.1. Varying the radii

Keep $K$ and $R_{\mathrm{in}}$ fixed. A single crossing gives us crossings at every smaller width $W>2\sqrt K$.

Take a walk across the wider annulus. Let $R_1$ be the outer radius of the narrower one. The walk starts at radius at most $R_{\mathrm{in}}+\sqrt K<R_1-\sqrt K$. Stop at the first prime of radius at least $R_1-\sqrt K$. The preceding prime was more than one jump short of the nearer circle, so the new prime is still inside it. We have crossed the narrower annulus.

Given a crossing and a negative at a greater width, we can therefore use binary search to find the greatest integer width admitting a crossing.

Moving *both* circles changes the starting primes. Take $K=4$ and a fixed width of twelve. For each integer inner radius $r$ from 35 to 46 we enumerate the primes in the annular octant. Starting from every prime in the inner collar, we follow every jump of length at most two. The crossing disappears and then returns.
$$
\begin{array}{c|ccc}
r&35&36,37,\ldots,42&43,44,45,46\\
\hline
\text{Crosses from }r\text{ to }r+12&\text{yes}&\text{no}&\text{yes}
\end{array}
$$

At $r=35$ we reach 34 primes from nine possible starts. The farthest of them, $(17,42)$, has radius $\sqrt{2053}\simeq45.31$. It lies in the outer collar, which begins at 45.

At $r=36$ we still have nine starts. Five of the 34 primes now lie inside the inner circle. The only new start previously out of reach is $(23,30)$. From there we can also reach $(23,32)$. Thus we reach $34-5+2=31$ of the 66 primes. The farthest is still $(17,42)$, but the outer collar now begins at 46.

**Checking all seven negatives.** For $36\le r\le38$ every path across $[r,r+12]$ would have to cross $[38,48]$. Follow it to its first prime of radius at least 46. If the path went below 38, keep only the part after its last such visit. The jump limit puts the first remaining prime in the inner collar of $[38,48]$ and the last in its outer collar. For $39\le r\le42$ the same argument applies to $[42,51]$.

Starting from all the primes in the inner collar, we reach 22 of the 57 primes in $[38,48]$ and 24 of the 53 in $[42,51]$. The respective farthest primes, $(17,42)$ and $(32,37)$, both fall short of the outer collar. A single walk establishes the last four positives.
$$
\begin{aligned}
 &(23,38),(23,40),(23,42),(22,43),(21,44),\\
 &(21,46),(20,47),(20,49),(20,51),(20,53).
\end{aligned}
$$
This walk crosses from 43 to 58. For each of the four annuli, stop when we first reach its outer collar and begin after the last visit inside its inner circle, if any. Testing only the two extremes, 35 and 46, would have missed all seven negatives.

In the larger searches we therefore record the order of the tests, the rule for choosing the next annulus and the stopping limit, if any. A change of answer between successive tests need not be the only change between their radii.

## C.2. Arithmetic, storage and boundary checks

The host checks that the annulus is wide enough to omit components without ports. Squaring the lower bound on the width and rounding the remaining square root upwards gives the sufficient integer test
$$
W^2>2S^2+4S\lceil\sqrt{2K}\rceil+4K.
$$
Rounding can exclude a width admissible in the proof (§B.2.1). Even when the width passes, the radii themselves must lie within the range of the sieve.

**A lower limit on the radius.** At $K=36$ the annulus from 48 to 450 passes the width test and requires only four tiles. Among its $8\,948$ octant primes there is a path of 75 jumps from $(10,53)$ to $(218,387)$. The norm of the first prime is $2\,909$. A sieve that crosses out every multiple of $2\,909$ removes the prime itself.

In fact the sieve of §3.2.1 would remove **all 40 possible starts**. Their off-axis norms lie between $48^2$ and $54^2$, well within the sieve limit of $10\,000$. No integer from 48 to 54 is a prime congruent to 3 modulo 4. In the accompanying source both the application and the routine that uploads constants to the GPU reject $R_{\mathrm{in}}<100$. All the December measurements already meet this lower bound. Equality is safe because $100^2$ is composite. The application also requires $R_{\mathrm{in}}>\sqrt{2K}$.

**The other end of the range.** A closed square can begin on the outer circle. Its halo extends a full side and the margin $C=\lfloor\sqrt K\rfloor$ beyond that point. In the zero-offset grid the exact upper-coordinate check for the signed 32-bit sieve arithmetic is
$$
 \left\lfloor R_{\mathrm{out}}/S\right\rfloor S+S+C\le 2^{31}-1.
$$
The lower end is at least $-C$. Necessity follows from the tile on the axis containing $(0,R_{\mathrm{out}})$ and beginning at ordinate $\lfloor R_{\mathrm{out}}/S\rfloor S$. At $S=256$, $C=6$, the largest admitted outer radius by this test is $2\,147\,483\,391$. The sum of the two squared coordinates fits in a signed 64-bit integer. The differences and products in the collar tests have their own range requirements (§E.1).

**Errors in primality testing.** A composite can create a crossing. If we keep every prime and every permitted jump, it cannot destroy one. A complete negative on the larger graph therefore excludes a prime crossing. To apply §4 each job must see exactly the restriction of this graph to its halo. In particular, copies of a shared strip must contain the same vertices, and all edges and radial marks must be computed within the storage limits.

An odd prime $p$ passes every round of the strong probable-prime test. Write $p-1=2^s d$ with $d$ odd. For a base $a$ coprime to $p$, start with $a^d$ and square $s$ times, all modulo $p$. By Fermat's little theorem we end at 1. Either we started at 1, or the first 1 was preceded by a square root of 1 different from 1. Modulo a prime this can only be $-1$. These are precisely the two ways to pass the test for such a base.

If a positive base is a multiple of the prime, the code accepts the round. All $262\,144$ table entries are positive, the smallest being 3. The argument assumes that the sieve preserved the prime and that the arithmetic stays within range (§F.1).

A composite in one of our annuli shows the use of the second base. Between radii $855\,000\,001$ and $855\,262\,145$ the site $(175\,926\,686,836\,802\,521)$ has norm
$$
 n=731\,188\,657\,998\,898\,037=9\,046\,733\cdot80\,823\,503\,689.
$$
It survives the small sieve. Write $n-1=4d$. Then $2^{2d}\equiv-1\bmod n$, so the first strong test passes. The table supplies 491, which rejects $n$. At $K=40$ the extra point would join $(175\,926\,685,836\,802\,526)$ to $(175\,926\,691,836\,802\,520)$ in two jumps of squared length 26 each. Their direct squared distance is 72.

Before upload the program checks the table's SHA-256 digest. To check the values themselves we repeated the comparison described by [Tinsman, §3.2](https://doi.org/10.20944/preprints202612.0779.v1) against the [Feitsma–Galway enumeration](https://web.archive.org/web/20250716032931/https://www.cecm.sfu.ca/Pseudoprimes/). The [base-two strong pseudoprime list](https://miller-rabin.appspot.com/#links) contains $31\,894\,014$ composites below $2^{64}$. All failed on the selected second base using direct double-width arithmetic. For the $23\,355\,139$ below $2^{63}$ we also ran the device formulas as host code. This comparison relies on the completeness of the enumeration. It does not test an execution on the GPU.

**Bounded storage.** The four limits apply at different stages. The CUDA configuration allows $16\,384$ sieve candidates before geometric clipping and $8\,192$ prime records per tile. The exported report can hold 128 retained groups and 192 ports. We require zero device capacity counters and clear overflow bits in every report received by the host.

**Ordering and boundaries.** The caller supplies complete columns in increasing order, with the rows of each column in increasing order. We can reconstruct the expected row intervals from the two radii. Two reports interchanged within a column can pass both the workload check and every face count (§B.1.2). In the recorded scans we rely on the producer and the transfer of each batch to put each report in its assigned slot.

For the boundary check (BZ) in §5.2 we look for primes too far from the inner circle to have come from strictly inside it, or too far from the outer circle to jump strictly beyond it. The two intervals of squared radii are given in §E.2. The original integer check required square $K$. With `--exact-integer-bz` the application evaluates both intervals by integer comparisons for nonsquare $K$ as well. We keep the application's record and any separate boundary evidence used in the audit. The confinement argument in §4.7 needs only the inclusion of all possible crossing endpoints in the radial collars.

## C.3. Two complete path certificates

To verify a crossing we can start with the two radii, the jump limit and a list of coordinates. Here the jump limit is six in both cases, so $K=36$. The two files in `paper/evidence/witnesses` give the primes in the order of the walk.

| $R_{\mathrm{in}}$ | $R_{\mathrm{out}}$ | Points | Jumps |
|---:|---:|---:|---:|
| $80\,000\,000$ | $80\,015\,782$ | $10\,332$ | $10\,331$ |
| $73\,339\,843$ | $73\,372\,611$ | $30\,340$ | $30\,339$ |

The second walk runs from $(38\,515\,728,62\,412\,115)$ to $(38\,544\,823,62\,432\,650)$. The independent checker `span_cert_check` requires the full octant, at least two coordinate pairs and distinct consecutive points. It checks that each point is prime and in the prescribed region, each jump is within range and the two endpoints belong to the appropriate collars. Both files passed.

**Checking the two walks in Lean.** We can prove the primality of the individual points without the GPU sieve or its table of witnesses. The two builds in `formal/paths/README.md` start from the same coordinate files.

For an off-axis point the program proposes a Lucas certificate for the norm $n$, giving a base and a complete factorisation of $n-1$ into primes with their own proofs. We can reuse the proof for a repeated factor. The two calculations use $35\,586$ and $94\,367$ such certificates respectively. The proof of the criterion and its arithmetic is in `PrimeCertificate.lean`.

We divide each walk into pieces of at most 256 jumps. The last point of one must be the first of the next. In each build `TileOp.PaperRoute.route` checks the walk and `span` establishes the crossing. We read the coordinates back in Python and compare them in order with the file.

**Distinct visits.** A crossing may revisit a prime. Neither of these two does. For each walk we give a function that takes the squared distance of a point from zero and returns its index, starting at zero. Lean checks every position (`ordered`). Two visits to one prime would require two values for the same argument (`different`).

## C.4. Coverage of the independent checks

For each positive above we checked one entire walk. For a negative we have to account for every route a walk could have taken. At $K=40$ and inner radius $855\,000\,001$ this meant combining $2\,689\,814\,835$ reports.

The host must consume every scheduled column with valid reports in their correct positions. In particular, we check the equality
$$
N_{\mathrm{ingested}}=N_{\mathrm{produced}}=N,
$$
where $N$ is the scheduled number of tiles. The program records how many reports the host ingested and how many the GPU produced. We also check the parameters, build identity, boundary evidence and overflow counters. The scope of an independent check depends on how much of the graph we reconstruct.

**A complete comparison.** Two programs that agree on every tile could still have missed the same jump across a corner. When the entire graph fits in memory we can dispense with the grid. The reference program `exact_global_uf` enumerates the Gaussian primes, finds all permitted neighbours and constructs the component partition directly.

A small test exposed an omission in the reference program itself. Take $K=1$ and radii 1 and 3. Here the collars touch, outside the width conditions of Theorem 14. The octant contains $(1,1),(1,2),(0,3)$. The first two are a unit apart. One is in the inner collar and the other in the outer collar. An earlier version returned `MOAT`. It allowed the exceptional norm 2 when testing a number but overlooked it when testing a point.

The separate boundary check also missed $1+i$. Its inner interval contains $2,3,4$. The old program started looking eight places below the upper endpoint. The unsigned subtraction wrapped round and the program examined no numbers at all. The revised programs find a crossing and a failed boundary check. No large annulus here includes this prime.

For $0\le l\le h$ the CPU checker now decides $\sqrt h\le\sqrt l+\sqrt K$ by first asking if $h-l\le K$. If so, the answer is yes. Otherwise it compares $(h-l-K)^2$ with $4lK$ using unsigned 128-bit arithmetic within the checked range. Taking the sign into account before squaring also works close to zero.

**Reconstructing a sample.** The standard audit selects 512 distinct tiles. Five classes target the inner collar, the outer collar, the axis, the diagonal and reports with high scores. For a valid report we add the lengths of the four port lists and double the sum. Then we add one for each nonzero byte in the two 16-byte arrays of collar marks. The general class fills the remaining places. A tile may be eligible for several classes. We record the seed, ranking rule, quotas, assignments and population counts available for that run.

For each sampled tile the checker enumerates the halo's primes afresh. It computes the whole-halo groups and the separate strip components, orders the ports and derives the marks. It compares the four face counts, the partition of ordered entries, the associated collar marks and the status. For example, the same three positions may read $[5,5,23]$ on one machine and $[1,1,2]$ on another. If the marks correspond and the renaming holds throughout the report, both describe the same connections.

For two saved GPU samples we can go further and compare the representation byte for byte. Each entry contains the 229 defined bytes of the report. The 27 reserved bytes are omitted. The two separate captures of §A.5 retain all 256.

The independent sample checker uses direct enumeration, all-pairs distance checks, double-width modular multiplication and the [seven Miller–Rabin bases recorded by Jim Sinclair](https://miller-rabin.appspot.com/#records). It imports no campaign or CUDA headers. Several verification programs do share the same arithmetic routines. Comparisons against the campaign's own CPU routines, including the diagnostics on evenly spaced tiles, have an additional dependency on that code.

**Coverage along the scan.** At $K=36$ and radii $80\,000\,000$ and $80\,015\,782$ we reserved 85 places for each of the five special classes. There were only 63 axis tiles and 45 diagonal tiles. The general class therefore received $87+22+40=149$ places. In May all 149 came from seven columns. With a different seed in December they came from just five of the $221\,015$ columns.

We had been taking the smallest ranks under a function that could assign similar ranks to nearby tiles. The revised sampler packs the two 32-bit grid indices into one 64-bit word and applies a seeded permutation. With the December seed and quotas held fixed, the 149 places went to 149 different columns. The rule is deterministic. We assign no probability of detecting a defect to the sample.

The sample checker compares the declared counts with the submitted addresses, checks membership of the active grid and rejects duplicates. A missed quota requires declared exhaustion of the class. Since a tile may qualify for several classes but receives only one assignment, the count of assignments can fall short even when every eligible tile is present. A sample can be rejected on these grounds.

For fewer than 512 tiles the sample checker requires exhaustion of the general population. The checker for the whole run requires exhaustion of *all* requested classes. Neither independently enumerates all the selection populations on a large grid.

**Reading the verification record.** The detector records its answer to the crossing question. The following entries tell us which checks on that answer passed.

| Status | Meaning |
|:-------------------------------|:------------------------------------------|
| `REJECT` | A required check failed or required evidence was absent. |
| `RUN_CONTRACT_PASS` | The recorded run is consistent. No sample audit or path proof was accepted. |
| `TILE_SAMPLE_AUDIT_PASS` | Run checks and the independent sample audit passed. |
| `SPAN_PROOF_PASS` | A coordinate path and the applicable run checks passed. |
| `CLAIM_PROOF_MISSING` | A requested proof was missing from an otherwise valid record. |

A run submitted for acceptance as a positive without a valid coordinate certificate is rejected. For a negative, `MOAT_PROOF_PASS` is reserved for a complete independent certificate. The checker cannot issue this status.

Of the 38 legacy profiles selected in October, four have an accepted path, twelve passed the sample audit and ten were rejected. The remaining twelve have no saved decision. These grades record the checks made on the earlier runs. The sample audits could not rule out the two races we corrected in December (§D.3).

**Moving both circles by one.** At $K=40$ the inner boundary interval on 15 May contained the norm of the Gaussian prime $(494\,469\,694,697\,513\,249)$. No permitted jump from this prime lands inside the circle of radius $855\,000\,000$. Increase both radii by one. The prime remains in the inner collar. We can now jump to five lattice points inside the circle. All five have composite norms.

The new intervals contain only $731\,025\,012\,524\,989\,651$ and $731\,473\,325\,851\,695\,567$, respectively (§E.2). Both are $3\bmod4$. Neither can be a sum of two squares. The check therefore passes even though the starting prime still has no jump to a prime inside the circle.

On 16 May we overrode the boundary check on the RTX 4090 run because it required square $K$. The later audit used a separate calculation at 50 decimal digits. The entry `override_used = false` belongs to that audit. In December the application checked both intervals by integer arithmetic without an override.

The 87 general selections came from 16 columns in May and 87 in December. Both the seed and the rule changed. The samples shared 67 high-occupancy tiles, nine on the axis and nine on the diagonal. All 85 common reports agree. Independent CPU reconstruction thus covers $512+512-85=939$ distinct addresses across the two runs. Adding the second December scan brings the union to $1\,342$ (§D.3). Each run contributed just 512 reports for inspection.

**What to preserve.** To repeat a scan we need the geometry, build, device, command, schedule and stopping rule. To check what happened we need the completed columns, counts, overflow counters, boundary evidence, profiles, samples and any path. We link these records by file identity to the checker, its coverage, results and warnings. The accompanying data retain selected fields, samples, paths and original hashes where available. Most raw logs are omitted. A sample audit reconstructs the reports at the saved addresses. Repeating a final join requires the two cut files in §D.7 or the strip boundaries in §D.8. Neither operation repeats the underlying scan.

## C.5. Counts and timing intervals

In a legacy timing experiment the grid contained $23\,802\,929$ tiles. The GPU produced $199\,958$ reports. The host used 259. All three counts describe the same run at $K=40$, $R_{\mathrm{in}}=60\,000\,000$, $W=32\,768$ and $S=256$.

The detector stopped after $2.992411759$ seconds. Dividing the scheduled count by this time would give nearly eight million tiles per second. The rate of production over the same interval was about $66\,822$ reports per second.

The 259 reports fill just two columns. In these columns $0\le a\le512$. Since $512^2+(60\,000\,000-1)^2<60\,000\,000^2$, the ordinate of any lattice point in this part of the annulus lies between $60\,000\,000$ and $60\,032\,768$. These heights are grid lines 128 tile sides apart. Our squares are closed, so we include an extra row on each side. That makes 130. In the second column we lose the top row, whose only point was on the axis. Thus $130+129=259$.

With a target of $200\,000$ tiles, the first batch held $1\,550$ whole columns containing $199\,958$ tiles. One more column would have brought the count to $200\,087$. Stopping after two columns left $199\,699$ reports unused. A complete scan took $324.186$ seconds. Neither timing run supplied a path.

**Timing intervals.** The engine starts its timer at entry to `main` and stops after writing requested samples and certificates, before writing the profile. External process time also includes startup, profile writing and shutdown. For legacy measurements we use the intervals defined by the corresponding builds.

The field `cuda_k1_k5` uses a host clock around dispatcher calls, including allocation, transfers and synchronisation. Device events time individual stages. The host measures composition and snapshots separately. Adding overlapping intervals counts some of the time twice.

To isolate a change in the code we hold the workload and hardware fixed. We record the device, host, build, driver, batch and slab sizes, instrumentation and stopping rule. At $K=32$ (§6.4.2) we ran each program once to warm up the device and timed three further runs on the same machine. A single long run gives no estimate of run-to-run variation.

**Memory and cost.** Count the live entries to measure the frontier and the allocated slots to measure the space reserved for it. The operating system reports the resident memory of the entire process. On the device `phase1_peak_bytes` and `phase2_peak_bytes` estimate allocations. The compiler limit gives the permitted register count, the build report the number used by a kernel. Cost depends on the rate and the time actually billed, including any charge for provisioning or idle time.
