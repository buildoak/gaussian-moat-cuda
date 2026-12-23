# Appendix D. Additional results and performance measurements

## D.1. Time and memory in a complete scan

In six complete May scans we more than doubled the number of tiles, from $15\,452\,696$ to $31\,735\,020$. Time rose in almost the same proportion, from $194.408$ to $398.857$ seconds. We kept $K=36$ and the inner radius at $80\,000\,000$ and moved the outer circle.

The six widths were $15\,790$, $17\,000$, $18\,000$, $19\,000$, $20\,000$ and $32\,768$. All six scans ran to completion on an RTX 4090 and reported no crossing. Their rates ranged from $79\,224$ to $79\,590$ tiles per second, to the nearest tile. At width $15\,782$ the program reported a crossing. Here the $256.438$ seconds include the additional work of constructing the path.

![At left, six complete May scans at fixed inner radius, one observation per width. At right, a September scan at inner radius $72\,739\,560$ on an RTX 4090. The first bar gives the engine total. The two shorter bars measure parts of that time on the host.](../figures/module6-full-scan-cost.svg){width=100%}

**Producing and joining reports.** The September scan at inner radius $72\,739\,560$ took $351.761$ seconds (Figure 56). The host spent $263.307$ of these in CUDA dispatch calls, including allocations, transfers and synchronisation, and $69.205$ consuming columns. Overlap between device production and host composition was disabled.

Device events show how much work remained after we found the primes. Sieving took $41.199$ seconds and primality testing $104.539$, the most expensive kernel stage. Local union–find took a further $45.704$ seconds and face encoding $33.950$, before the host could join the reports.

At $K=40$ and inner radius $855\,000\,001$, engine time fell from $32\,931.843$ seconds in May to $31\,018.998$ in December. Host composition fell from $6\,297.730$ to $4\,608.562$ seconds, the largest measured change. Time in CUDA dispatch rose from $25\,007.044$ to $25\,175.179$ seconds. Both the build and the host changed. At $K=36$ we can compare builds on the same machine (§D.3).

**Memory for a path.** For the September scan GNU `time` recorded a maximum resident set of $332\,648$ KiB, or $324.9$ MiB, for the entire process on the RTX 4090 host. To return a path we must also be able to trace a connection through columns which have left the frontier.

Two complete scans of the positive annulus in §6.5.1 on one H100 NVL host used the same source revision, compilation target and device workspace. With profiling alone the peak was $0.329$ GiB and the time $211.286$ seconds. With samples and a coordinate path the peak was $10.439$ GiB and the time $260.987$ seconds. The difference includes both kinds of evidence. Only the second scan supplied an accepted path.

## D.2. Early exit and comparisons across machines

How much work a crossing saves depends on where it first appears and how far ahead the GPU has worked. On one H100 NVL host we timed five pairs of legacy scans, each with and without early stopping.

Within each pair the profiles agree on geometry, source revision, compilation target, device workspace settings and grid identity. We set a target of $200\,000$ tiles per batch and enabled profiling. Device production and host composition ran without overlap. Neither mode collected samples or coordinate certificates.

\begin{center}
\small
\setlength{\tabcolsep}{4pt}
\renewcommand{\arraystretch}{1.2}
\begin{tabular}{@{}r r r r r r@{}}
\hline
$K$ & $R_{\mathrm{in}}$ & $W$ & Full grid $N$ & Early produced & Early ingested\\
\hline
26 & $1\,015\,639$ & $22\,682$ & $283\,219$ & $199\,968$ & $13\,874$\\
32 & $2\,823\,055$ & $50\,112$ & $1\,721\,784$ & $599\,461$ & $489\,915$\\
34 & $79\,999\,488$ & $1\,024$ & $1\,294\,191$ & $199\,996$ & $58\,743$\\
36 & $80\,000\,000$ & $15\,782$ & $15\,444\,897$ & $1\,799\,777$ & $1\,644\,732$\\
40 & $60\,000\,000$ & $32\,768$ & $23\,802\,929$ & $199\,958$ & $259$\\
\hline
\end{tabular}
\end{center}

*Table D.1. Each complete scan produced and consumed all $N$ reports. The two rightmost columns give the work done with early exit enabled. All ten scans reported a crossing and zero overflow. All ten received `REJECT` for missing audit evidence. For nonsquare $K$ the built-in boundary check was also overridden. We use them only to time a detector decision.*

![Engine times for the pairs in Table D.1 on a logarithmic scale. Each point represents one execution. The labels give seconds and the ratio of full to early time.](../figures/module6-early-exit.svg){width=100%}

At $K=36$ the host consumed $10.65\%$ of the grid. Time fell from $211.286$ to $24.943$ seconds (Figure 57). At $K=40$ the host used only 259 reports, by which time the GPU had produced $199\,958$ (§C.5). The factor of $108.3$ for this early exit comes from the recorded times, $324.185544306/2.992411759=108.33587\ldots$. Dividing the rounded labels $324.186$ and $2.992$ would give $108.4$.

In the May search at $K=40$, $R_{\mathrm{in}}=840\,000\,000$ and $W=720\,896$, the detector reported a crossing after about $19.86$ hours. The host had consumed $5\,595\,879\,483$ of $7\,263\,478\,353$ reports, about $77.0\%$. The GPU had produced another $143\,876$. An attempt at width $786\,432$ reached its two-hour limit without a verdict. Neither record in `paper/evidence/summaries` supplies a path or a complete negative.

**Complete runs on different hosts.** At inner radius $72\,739\,560$ we repeated the six-unit scan on four GPU types. Each processed the same $28\,855\,587$ tiles and returned a negative. The four audits examined the same 512 addresses. Three machines also completed the calibration positive at inner radius $80\,000\,000$, supplying a path each time.

\begin{center}
\small
\setlength{\tabcolsep}{5pt}
\renewcommand{\arraystretch}{1.18}
\begin{tabular}{@{}l l r r@{}}
\hline
GPU & Build / target & Engine (s) & Host RSS (GiB)\\
\hline
\multicolumn{4}{@{}l}{Negative at $72\,739\,560$, full scan and 512-tile audit [S]}\\
RTX 4090 & A / sm89 & $351.761$ & $0.317$\\
RTX 3090 & B / sm86 & $561.411$ & $0.318$\\
H100 NVL & C / sm90 & $396.498$ & $0.327$\\
A100 SXM4 & C / sm80 & $599.152$ & $0.324$\\
\hline
\multicolumn{4}{@{}l}{Positive at $80\,000\,000$, $W=15\,782$, full scan, samples and path [P]}\\
RTX 4090 & A / sm89 & $264.582$ & $10.432$\\
H100 NVL & C / sm90 & $260.987$ & $10.439$\\
A100 SXM4 & C / sm80 & $371.172$ & $10.432$\\
\hline
\end{tabular}
\end{center}

*Table D.2. Legacy measurements at $K=36$, one complete scan per row. A, B and C denote revisions `87e4a4c`, `3f424f9` and `59c23d6`. All three predate the CUDA repairs (§D.3). [S] and [P] record the sample audits and path checks made on those builds. Host memory is the maximum resident set reported by GNU `time`, in GiB ($2^{30}$ bytes).*

The last two devices used the same source with different native targets. Host CPU allocations, compiler settings and drivers also varied across the runs. The times therefore compare complete configurations.

**The legacy measurements.** The 38 profiles selected in October (`paper/evidence/runs.csv`) cover 25 annuli, with 33 complete scans and five early exits. Six also appear among the 139 May scans of §6.1.1. All 19 profiles naming a source revision precede the repair described below. For the other 19 profiles the revision is unknown. Table 6.2 uses only the December repetitions.

## D.3. Repetition after corrections to the CUDA implementation

To measure the cost of the two repairs in §5.2, we repeated the three six-unit scans on the same RTX 4090. The first two rows of Table D.3 use the same annuli, seeds, sample selection and stopping rules. The second build made all concurrent parent accesses atomic and gave each group a separate word for the collar marks (§§A.2 and A.4).

\begin{center}
\small
\setlength{\tabcolsep}{4pt}
\renewcommand{\arraystretch}{1.18}
\begin{tabular}{@{}l l r r r@{}}
\hline
Device & Experiment & $80$M, $W=15\,782$ & $80$M, $W=15\,790$ & Lower shell\\
\hline
4090 & Before repair & 197.975 & 163.396 & 308.022\\
4090 & After repair & 206.384 & 171.140 & 319.821\\
4090 & Revised sample & 205.276 & 172.093 & 319.006\\
A100 & Revised sample & 383.933 & 332.632 & 626.066\\
\hline
\end{tabular}
\end{center}

*Table D.3. December engine seconds for complete $K=36$ scans. The first two annuli start at $80\,000\,000$. The third starts at $72\,739\,560$ and has width $32\,768$. Each row gave positive, negative, negative, in that order. Each entry has a 512-tile audit. The first timing column includes construction of the path.*

**Repeating the measurements.** After the repair the three sample files and the path agreed byte for byte with the originals. All three scans took longer. In the third annulus the device time for local union–find rose from $47.680$ to $62.124$ seconds. Agreement on these inputs alone could not have ruled out either race.

For the last two rows we revised the sample selection (§C.4) and corrected two diagnostics. We compiled for each GPU and used the same annuli, seeds, batch limit and stopping rule on both. The three pairs of sample files and the two paths again agreed byte for byte.

Rows one and two used revisions `f961b9cd` and `3d9342a1`. The last two used `9380e08b`, as did the $K=40$ scan of Table 6.2. See `paper/evidence/release/measurements` for the revisions and executable digests.

All eight selected profiles for the calibration crossing, four December and four legacy, refer to the same $10\,332$ coordinates. A file digest links each profile to the path. The path itself contains no run identifier.

**Coverage of the checks.** Combining the legacy sample with the two December selection rules gives $1\,159$, $1\,158$ and $1\,089$ distinct addresses in the three annuli. Changing the machine alone added none. At $K=40$ the May sample and the sample from the December run in Table 6.2 together cover 939 addresses (§C.4).

The encoding experiment of §E.5 counts reports with repetitions. The twelve scans in Table D.3, four ordinary crossing tests at $K=32$ and the December scan at $K=40$ supply $17\times512=8\,704$ entries. The files contain the defined fields. We supply zeros for the 27 reserved bytes.

**The two diagnostics.** On the first tile at inner radius $80\,000\,000$ the CPU gave parent 0 for the prime at index 1 and the GPU gave parent 1. The two programs had assigned index 1 to different primes.

The CPU was counting by columns. Its second prime was $(5,80\,000\,004)$, one jump from the first, $(4,80\,000\,001)$. The GPU was counting by rows. Its first two primes, $(19,80\,000\,000)$ and $(59,80\,000\,000)$, belong to different components in this halo. Both answers were correct. We now put the CPU list in bitmap order and check the coordinates at every index before comparing parents.

The other diagnostic copied whole arrays after writing only the occupied entries. The initialisation check on the seven tiles of §A.5 reported $8\,055$ errors. After we filled unused entries with values outside the index range it reported none. This check concerns the diagnostic copies. The separate test for races in shared memory cannot exclude one in the global parent array. See `paper/evidence/release/HARDWARE.md`.

**Allowances for ports.** For the capacity test in §6.4.1 we need the largest sum of the four lengths in any one report. The maximum length of an individual face list would answer a different question.

\begin{center}
\small
\setlength{\tabcolsep}{6pt}
\renewcommand{\arraystretch}{1.16}
\begin{tabular}{@{}r r r r r r@{}}
\hline
$K$ & $R_{\mathrm{in}}$ & Width & Mean entries & Maximum & Above 112\\
\hline
36 & $80\,000\,000$ & $15\,782$ & 73.617 & 118 & 8\\
36 & $80\,000\,000$ & $15\,790$ & 73.617 & 118 & 8\\
36 & $72\,739\,560$ & $32\,768$ & 73.891 & 116 & 17\\
40 & $855\,000\,001$ & $262\,144$ & 68.384 & 113 & 1\\
32 & $101$ & $2\,822\,960$ & 78.074 & 128 & 466\\
\hline
\end{tabular}
\end{center}

*Table D.4. Entries in the four port lists together. The last column counts reports. We use statistics from the full histograms from the four scans in Table 6.2 and a fifth complete crossing test at $K=32$ on the same type of GPU.*

The scan with the most tiles had the smallest maximum. At $K=32$ an allowance of 112 would have been insufficient for 466 reports. A single uncorrected overflow would invalidate a negative result.

The two December scans at $K=40$ agree in the full histograms of the number of groups, the largest count on a face and the total number of ports. In the two samples of 512 reports, 84 positions occur in both. All 229 defined bytes agree for every one of the 84. The union of these two samples and the sample of 16 May contains $1\,342$ distinct tiles.

## D.4. Independent CPU searches and matching bounds

For each negative in Table 6.2 we measured how far a walk could get from the inner collar even with some extra landings allowed. The CPU calculation of §6.1.3 uses neither the tile grid nor the primality witness table.

On the axis we take ordinary primes congruent to 3 modulo 4, using trial division. Off the axis we keep odd norms, remove multiples of primes up to $4\,096$ and retain the survivors $n$ for which
$$
 2^{n-1}\equiv1\pmod n.
$$
In these three annuli every off-axis prime norm is odd and exceeds $4\,096$. By Fermat's little theorem each survives. We allow every permitted jump between the retained sites and take every site of the inner collar as a possible start. Any crossing on primes would thus be present in the larger graph.

**Testing for a crossing.** In successive columns of lattice points a horizontal displacement of $h$ permits a vertical displacement of at most $\lfloor\sqrt{K-h^2}\rfloor$. For both jump limits we keep the current column and its six predecessors, preserving connections through earlier columns. Each component carries an inner mark and a farthest point. Even an unmarked component needs that point. A later join may make it reachable long after its column has gone.

Let $M$ be the greatest norm reached from the inner collar in this graph. We update it at each marked singleton and after every join giving a marked component, retaining it even after the component retires. With no starts the program records $M=0$ and no farthest point. For $R=R_{\mathrm{out}}$ the first integer norm in the outer collar is
$$
 L_O=\left\lceil(R-\sqrt K)^2\right\rceil
     =R^2+K-\left\lfloor\sqrt{4KR^2}\right\rfloor.
$$
Thus a complete scan gives a negative precisely when $M<L_O$. The last column below counts all retained sites, including any composites.

\begin{center}
\small
\setlength{\tabcolsep}{5pt}
\renewcommand{\arraystretch}{1.2}
\begin{tabular}{@{}r r r r r@{}}
\hline
$K$ & $R_{\mathrm{in}}$ & $W$ & Lattice points & Retained vertices\\
\hline
36 & $80\,000\,000$ & $15\,790$ & $992\,212\,885\,574$ & $34\,711\,155\,427$\\
36 & $72\,739\,560$ & $32\,768$ & $1\,872\,441\,692\,494$ & $65\,848\,680\,155$\\
40 & $855\,000\,001$ & $262\,144$ & $176\,060\,727\,311\,663$ & $5\,449\,751\,079\,571$\\
\hline
\end{tabular}
\end{center}

All three maxima fell short. In the order of the rows, the differences $L_O-M$ in squared distance from zero were $446\,443\,835$, $2\,228\,224\,923$ and $92\,590\,470\,080\,074$.

We can use the maximum to locate the change of answer between the two outer circles in §6.5.1. For the first annulus the CPU reported
$$
 (6\,707\,370,79\,734\,161),\qquad M=6\,402\,525\,242\,690\,821.
$$
The last prime of the walk in §6.5.1 was $(6\,707\,371,79\,734\,156)$. Move one unit to the left and five up. The squared length of this jump is 26 and we arrive at the point above. A single additional primality certificate for $M$ now lets us reach the reported maximum on primes alone.

**Two consecutive outer radii.** With the inner radius fixed at $80\,000\,000$ we have
$$
 80\,015\,781^2<M<80\,015\,782^2.
$$
Put the outer circle at $80\,015\,787$. Its collar begins at $80\,015\,781$, so the extended walk crosses. Move the circle out by one. The collar now begins at $80\,015\,782$. Any walk reaching it would also lie in the larger annulus scanned to $80\,015\,790$, where the CPU found no arrival of so great a norm.

In `formal/paths/Calibration.lean` we check the additional prime, the extended walk and the crossing at $80\,015\,787$. For the negative at $80\,015\,788$ we prove the implication just used, taking the upper bound $M$ from the scan. The two consecutive radii concern one fixed inner circle. The walk still begins more than eighty million units from zero.

**Reaching the other two maxima.** For the remaining annuli the reported farthest points themselves give us a place to start searching for a walk on primes.

In the order of the last two rows, the points were
$$
 (2\,533\,144,72\,728\,205)\qquad\text{and}\qquad (98\,423\,873,849\,525\,442).
$$
We searched backwards to the inner collar. We allowed only Gaussian primes in the annulus and never exceeded the starting norm $M$. Of the primes awaiting examination we took the one nearest the origin first, keeping the others. A walk need not approach the origin at every step. Read the resulting walk at $K=40$ outwards from the inner collar. Of its $307\,611$ jumps, $129\,317$ take us *nearer* the origin.

Both searches reached the inner collar. Thus, subject to the three scans, the extra sites made no difference to the greatest norm reachable in any of the three annuli.

**The last outer circle we can reach.** For a fixed inner circle put $T=\lfloor\sqrt M+\sqrt K\rfloor$. Every prime on the walk lies inside the circle of radius $T$, the last one in its collar. Move that circle out by one and the collar begins at radius $T+1-\sqrt K>\sqrt M$.

\begin{center}
\small
\setlength{\tabcolsep}{6pt}
\renewcommand{\arraystretch}{1.18}
\begin{tabular}{@{}r r r r r@{}}
\hline
$K$ & Inner radius & Jumps & Crossing at $T$ & No crossing at $T+1$\\
\hline
36 & $80\,000\,000$ & $10\,332$ & $80\,015\,787$ & $80\,015\,788$\\
36 & $72\,739\,560$ & $36\,305$ & $72\,772\,312$ & $72\,772\,313$\\
40 & $855\,000\,001$ & $307\,611$ & $855\,208\,013$ & $855\,208\,014$\\
\hline
\end{tabular}
\end{center}

The penultimate column can be checked from the coordinates. The last also requires the upper bound from the wider scan. A walk to the collar at $T+1$ would occur in that scan and reach a norm greater than $M$. Any walk crossing a still wider annulus would do the same. Stop it at the first landing of radius at least $T+1-\sqrt K$. Its preceding point was below that radius, so this landing is inside the circle of radius $T+1$.

Conversely, stop the walk to $T$ on its first arrival in a nearer outer collar. We require a positive gap between the two closed radial intervals, $W>2\sqrt K$. For both jump limits the smallest such integer width is 13. Thus for each fixed inner radius $r$, subject to the corresponding scan and this width restriction, the integer outer radii for which we can cross are exactly
$$
 r+13,\ r+14,\ \ldots,\ T.
$$

Why specify the intervals? At $K=36$ and width 12 they touch at $r+6$. In both $K=36$ rows this is an even integer greater than two. No Gaussian prime has that radius. Off the axes its norm would be a square, and on an axis the coordinate would be composite. The two sets of collar primes are therefore already disjoint. We can cross in a single jump in each case,
$$
\begin{aligned}
(46,80\,000\,001)&\longrightarrow(49,80\,000\,006),\\
(2,72\,739\,565)&\longrightarrow(3,72\,739\,570).
\end{aligned}
$$
The squared lengths are 34 and 26. Both examples lie outside the range of widths just specified.

The same bound $M$ applies to the norm of every prime reachable from zero. On entering the annulus from inside, a walk must land in the inner collar. Until it returns inside, its norm cannot exceed $M$, which is too small for a jump past the outer circle of the wider scan. The argument applies afresh at each entry.

For each row `formal/paths/link.py` checks two results in Lean. The first establishes the crossing at $T$ and arrival at norm $M$ on primes. The second deduces the cutoff and the bound from zero given the CPU result that no greater norm is reachable from the inner collar even in the larger graph. See `Thresholds.lean` and `Endpoints.lean` in the same directory.

**Moving both circles.** The middle row of the table also settles the last 15 missing positions in Figure 26. Write $[a,b]$ for the closed annulus of inner radius $a$ and outer radius $b$. On the left below we move both circles out by one unit. Notice the directions of the inclusions.
$$
\begin{aligned}
{}[72\,739\,544,72\,772\,312] &\subset [72\,739\,432,72\,772\,312],\\
{}[72\,739\,545,72\,772\,313] &\supset [72\,739\,560,72\,772\,313].
\end{aligned}
$$
The upper line gives a crossing. In December we found a walk of $36\,954$ jumps across the wider annulus on the right. Counting the starting prime as the first, primes 42 and 43 have radii $72\,739\,542.409$ and $72\,739\,546.406$ to three decimal places. Start at the 43rd, now in the inner collar on the left. All $36\,912$ remaining jumps stay in the narrower annulus.

The lower line gives an exclusion. A crossing on the left would give one on the right. Even allowing every start in the inner collar on the right, the greatest radius found by the CPU is $72\,772\,306.690\ldots$. The outer collar begins at $72\,772\,307$.

For inner radii $72\,739\,432$ through $72\,739\,544$ we can shorten the same walk at both ends. Stop on first reaching the required outer collar. Read backwards until the preceding point is inside the inner circle or we run out of points. Keep just this part of the walk. The jump limit puts the new endpoints in the two collars. From $72\,739\,545$ through $72\,739\,560$ every annulus contains the band excluded by the middle row.

The program `formal/paths/may.py` checks the walk and the deductions in Lean. The 113 crossings follow from the coordinates. The 16 exclusions use the CPU bound. Of the 63 positions missed in May, 48 belong to the first interval and 15 to the second.

**Dividing the work.** The two $K=36$ sweeps took $342.692$ and $683.525$ seconds on an AMD EPYC 9575F with 32 workers and slabs 256 columns wide. On an Apple M4 Pro we repeated both with three workers and slabs of 128 columns, then four workers and slabs of 64.

We also divided each annulus into 64 pieces, using six workers and slabs of 96 columns. We saved the two end strips of each piece and joined the pieces afterwards. All four methods gave the same two result files, byte for byte.

At $K=40$ the elapsed times of 64 pieces sum to $88\,302.598$ seconds across four hosts. Some pieces ran concurrently. The sum excludes the final joins and gives no single elapsed time for the calculation. At the cuts we examined $3\,319\,251$ edges, of which $797\,934$ joined groups that were still distinct.

Taking the greatest of the 64 separate maxima at $K=40$ would have given **exactly the same result**. To check the joins we therefore need to look at the groups which actually met across a cut.

**Checking the joins.** Every jump across a cut has both ends within six columns of it. Each piece supplies two end strips of that width. We name each group by its farthest point in the piece, settling ties by the least first coordinate and then the least second coordinate.

In the saved lists no group name occurs on both end strips of the same piece. To cross two successive cuts a walk would have to get from one strip to the other within the intervening piece. We can therefore treat the cuts separately, allowing any number of crossings of the same cut.

Among the groups meeting a cut, compare the greatest norm reachable from the inner collar before and after restoring all jumps across it. At $K=40$ this maximum increased at 26 of the 63 cuts. Yet after the joins it still fell short of the maximum already reached in *each* of the two whole pieces at every cut.

In the two $K=36$ repetitions the corresponding maximum increased at 28 and 26 cuts respectively. In all three cases we can repeat every join from the saved strips in `verification/direct-annulus`. This checks the assembly of the pieces given the connections found inside them.

### D.4.1. A path requiring seven crossings of one cut

One of the 28 increases in the first $K=36$ calculation illustrates why a walk may need to return many times across a cut. Take the annulus from $80\,000\,000$ to $80\,015\,790$. Number the pieces from zero. Piece 60 ends at column $53\,927\,533$ and piece 61 begins at $53\,927\,534$. We count a change of side whenever the truth value of $a<53\,927\,534$ changes.

Among the groups meeting the two six-column strips, the most distant point reported reachable from the inner collar after joining was
$$
 Q=(53\,927\,703,\ 59\,097\,070).
$$
The calculation which suggested $Q$ allowed some composites. On Gaussian primes alone we can give an exact answer. **Seven changes of side are necessary and sufficient** to reach $Q$ from the inner collar in this octant annulus. We may choose any starting prime in the collar and make as many jumps of length at most six as we please.

![A walk on Gaussian primes to $Q$. Read upwards. The middle drawing enlarges a short stretch of the walk. After jump 437 we make two jumps on the right before returning to the left. The norm of $V$ ends in 5, so we cannot land there. At right the numbers between the arrow shafts identify the jumps across the cut. The other numbers count jumps wholly on one side.](../figures/seven.svg){width=100%}

**Sufficiency.** The walk in Figure 66 starts at $(53\,926\,705,59\,092\,396)$. Its $2\,075$ jumps change sides at jumps 378, 430, 437, 440, 520, 753 and $1\,996$. At jump 430 we arrive on the left. Six jumps on that side, and jump 437 takes us back to the right. On our next two visits to the left we make 79 and $1\,242$ jumps respectively. We can compute all the connections on the left without knowing in which order we shall use them.

The file of $2\,076$ coordinates uses outer radius $80\,004\,131$, the least integer radius enclosing $Q$. This lets us use the path checker of §C.3. Every point still lies in the annulus when we restore the original outer radius. We have reached $Q$, well short of the original outer collar.

**Necessity.** Work backwards from $Q$. Jumps on the right cost us no change of side. The first jump to the left costs one. We shall account for every landing possible with at most six changes.

For this purpose we give seven sets $A_0,\ldots,A_6$ of lattice sites, allowing composites. The sets with even indices are on the right and those with odd indices on the left. We check the following conditions.

1. $Q\in A_0$. Every set lies strictly beyond radius $80\,000\,006$.
2. From a site in $A_j$ every permitted prime landing on the same side belongs to $A_j$.
3. From $A_j$ with $j<6$ every permitted prime landing across the cut belongs to $A_{j+1}$ or, when $j>0$, to $A_{j-1}$.

By induction, after at most six changes we are in some $A_j$ with $j$ at most the number of changes so far. We cannot have reached the inner collar. A jump from $A_6$ to the opposite side would already cost the seventh change.

We need to exclude a potential landing only if it lies outside the sets allowed by these rules. The checked rectangle lies entirely off the axes. A proper divisor of the norm greater than one therefore suffices for each exclusion.

For instance, at the end of jump 437 we are at $(53\,927\,534,59\,093\,251)$ in $A_4$. Try jumping six units to the left, to $V$ in Figure 66. We should have to find it in $A_3$ or $A_5$. It is in neither. The last digits of its coordinates are 8 and 1. Its norm ends in 5. We can strike out this jump.

The certificate supplies $426\,644$ such divisors. Its 180 separate checks each cover 30 rows of possible destinations. Only sites at most six rows above and below can contribute, and the rectangle leaves room at the edges for every possible jump. In `formal/seven` the Lean theorem `seven` combines the checked walk with the lower bound. The large CPU calculation suggested the point and the cut. The theorem requires no assumption about that calculation.

### D.4.2. Upper bounds that meet the walks

Now put the outer circle just beyond the destination of a walk from $1+i$ (§6.2.2). The same enlarged graph may give us an exact upper bound. The outer mark begins at integer norm
$$
H=R_{\mathrm{out}}^2+K-\lfloor 2R_{\mathrm{out}}\sqrt K\rfloor .
$$
We need both $M<H$ and a walk on primes from $1+i$ to norm $M$. The first inequality keeps the origin component inside the outer circle. The last-entry argument above bounds its norm by $M$. The walk then attains the bound. Here are the two successful comparisons.
$$
\begin{array}{rrrrr}
K &R_{\mathrm{in}}&R_{\mathrm{out}}&M&H-M\\
34 &24\,027\,314&24\,289\,458&589\,977\,476\,476\,321&10\,196\,155\\
36 &66\,269\,534&66\,869\,534&4\,471\,533\,702\,369\,421&72\,573\,363
\end{array}
$$
For $K=36$ the earlier choice $R_{\mathrm{in}}=66\,607\,390$ admits a crossing from $(12\,421\,548,65\,438\,905)$ to $(12\,460\,245,65\,698\,378)$ at the same outer radius. The final two primes of this walk both lie farther from zero than the proposed destination. The 24 pieces of the wider CPU search give the second row above on joining their stored boundary data. Repeating the join still relies on each piece having been computed correctly.

**Recovering the two walks.** We began with the destinations at $K=34$ and $36$ in Table 6.4 and worked towards $1+i$, preferring smaller norms among pending primes. We could save a stretch of the walk and start afresh. From the walk thus obtained we kept the squares of side 128 visited and their immediate neighbours. A new search in this region in order of number of jumps could shorten the walk. Restricting the search can hide a shorter route.

Read either resulting file from $1+i$. For each byte divide by $2C+1$, where $C=\lfloor\sqrt K\rfloor$. Subtract $C$ from both quotient and remainder to get the two displacements. Check the new point, both displacement bounds and the exact squared jump limit. Check every norm for primality with the independent twelve-base test, using the axis rule where appropriate. Require the last byte to land us at the proposed destination. The tests in `verification/origin-walk` and the maxima in `verification/direct-annulus` are separate from the two checkers of Tinsman’s supplied certificates.

## D.5. The annular tests and the two censuses

At $K=32$ on 7 May we tested three widths with the outer circle at the first integer radius beyond Tsuchimura's farthest prime. The detector reported three crossings. With both circles sixteen units farther out it reported none (Table D.5). Each run used a separate boundary check and a 512-tile audit. These runs predate the repairs of §D.3. We have no coordinate walks for these positives.

\begin{center}
\small
\setlength{\tabcolsep}{6pt}
\renewcommand{\arraystretch}{1.16}
\begin{tabular}{@{}r r r r r@{}}
\hline
 & \multicolumn{2}{c}{$R_{\mathrm{out}}=2\,823\,055$} & \multicolumn{2}{c}{$R_{\mathrm{out}}=2\,823\,071$}\\
Width & Primes & Seconds & Primes & Seconds\\
\hline
$150\,000$ & $13\,901\,069\,162$ & $59.342$ & $13\,901\,145\,101$ & $59.081$\\
$200\,000$ & $18\,377\,348\,769$ & $78.447$ & $18\,377\,449\,612$ & $78.484$\\
$250\,000$ & $22\,774\,773\,820$ & $98.266$ & $22\,774\,900\,233$ & $97.839$\\
\hline
\end{tabular}
\end{center}

*Table D.5. Six complete annular tests with sampling on an RTX 4090 on 7 May. The times are engine seconds. We counted the distinct Gaussian primes in each annular octant separately.*

The widest annulus on the left contains nearly 23 billion primes. The ordinary reports let us test for a crossing. They give no count of the primes reachable from zero. For that we used a separate annulus together with the small disk of §6.2.1.

**The starting primes at $K=32$.** Our sieve requires an inner radius of at least 100. We chose 101. The octant contains 634 primes strictly inside this circle and 59 in its inner collar. By direct search from zero we can reach all 693 without going beyond the collar. In fact we can visit the 59 in order of increasing $a/b$, from $103i$ to $72+73i$. All 58 jumps fit. For this particular collar we have earned the right to start at any of its primes.

**Counting the population independently.** We can count the primes in the annular octant without finding their coordinates. Let $\pi_j(x)$ count ordinary primes up to $x$ congruent to $j$ modulo 4. In one closed octant we have $1+i$ for $x\ge2$, one off-axis point for each ordinary prime $1\bmod4$ through $x$, and one axis prime for each ordinary prime $3\bmod4$ through $\lfloor\sqrt{x}\rfloor$. By uniqueness up to symmetry in the sum of two squares, the number through squared radius $x$ is
$$
 G(x)={\bf 1}_{x\ge2}+\pi_1(x)+\pi_3(\lfloor\sqrt{x}\rfloor).
$$
Each annular count in Table D.5 is $G(R_{\mathrm{out}}^2)-G(R_{\mathrm{in}}^2-1)$. The subtraction includes primes on the inner circle.

**The extra $76\,390$ primes.** Our count of reachable primes agrees with Tsuchimura's, yet we examined more primes. The farthest reachable prime in §6.2.1 has squared radius $N=7\,969\,636\,944\,389$. The last integer norm within one jump in radial distance is
$$
 L=\left\lfloor(\sqrt N+\sqrt{32})^2\right\rfloor
   =N+32+\lfloor\sqrt{128N}\rfloor
   =7\,969\,668\,883\,637.
$$
The two ordinary prime counts give $G(L)=138\,994\,584\,349$. This is **one short** of the number Tsuchimura reports generating.

A sweep in order of increasing radius can detect that the next prime lies too far away by reading it. The first such prime here is
$$
 (966\,419,2\,652\,490),\qquad
 966\,419^2+2\,652\,490^2=L+24.
$$
Including this prime gives exactly the published $138\,994\,584\,350$. Thus the totals agree with a sweep stopping at that first prime. This is a reconstruction from the counts.

In our calculation the outer radius was fixed in advance at the first integer more than one jump beyond the endpoint. Counting through the whole disk gives
$$
\begin{aligned}
 G(2\,823\,061^2)&=1+138\,994\,558\,173+102\,566\\
                 &=138\,994\,660\,740.
\end{aligned}
$$
This accounts for the difference of $76\,390$. Subtracting the 634 primes strictly inside the inner circle gives the $138\,994\,660\,106$ primes in the GPU scan.

**Checking the count on small disks.** At outer radii 478, 768, $2\,048$ and $8\,192$ we compared the census with a direct search in the truncated disk, covering 501 tiles in all. In the annulus from 101 to 768 we reached $23\,585$ of $23\,586$ primes. Including the small disk gives $24\,219$ of $24\,220$. A difference of one lets us identify the missing prime.

The CPU search keeps the sum of the norms in each component as well as its population. In this disk the sums over all primes and over reachable primes are $6\,825\,391\,969$ and $6\,825\,075\,000$. Their difference gives the missing norm, $316\,969=563^2$. The missing prime is $(0,563)$. Its nearest prime neighbour in the octant is $(3,568)$, at squared distance 34. We can reach every one of the 59 primes in the inner collar and still miss a prime on the axis.

**The extra table.** To send the count and farthest point we allow a 32-bit count and a 64-bit maximum for each of 128 labels. For a prime of norm $n$ and coordinates $(x,y)$ relative to its owner's square, we compare the integers
$$
                2^{16}n+256x+y.
$$
The ownership convention makes 255 the largest possible relative coordinate. An increase of one in the norm therefore outweighs any change in the coordinates. The norm fits in the upper 48 bits, since $n\le 2\,823\,061^2<2^{43}$. The two low bytes recover the position. Zero means that the group owns no prime. Four further 32-bit fields bring the size to $1\,552$ bytes per tile, in addition to the usual 256. They give the total number of owned primes, the number of these in the inner collar, an error flag and a reserved zero.

A prime can belong to a group with no label. Thus the total number of primes owned by a tile can exceed the sum of the 128 counts.

Take tile $(0,6)$. There are two labels. The first group has four members, all below the bottom edge of the tile proper. It owns none of them. The second group owns $5\,643$ primes. The tile owns $5\,644$.

The remaining prime is $(242,1655)$. Its nearest neighbour is at squared distance 34. It cannot reach a strip and has no collar mark. It counts towards the population of the annulus all the same.

The last two bytes of the maximum for the second label are 254 and 255. Add these to the lower left corner $(0,1536)$ to get $(254,1791)$. Its norm is $3\,272\,197$. The entire table can be checked in `paper/evidence/source32`.

While the host still has the address of the tile, it restores absolute coordinates from the two offsets and checks the norm. It widens the counts to 64 bits before adding them. The table is temporary. Counts and maxima survive with the frontier groups (§4.6). When a group retires, we add its count to the reachable total if it has an inner mark. We update the farthest point at the same time.

**Timing the census.** In the first timed pair the census added more than fifty seconds. Only $1.648$ seconds went on the extra device pass. Most of the additional time went on combining the counts on the host.

\begin{center}
\small
\setlength{\tabcolsep}{4pt}
\renewcommand{\arraystretch}{1.2}
\begin{tabular}{@{}l r r r r@{}}
\hline
Seconds & Warm-up & Run 1 & Run 2 & Run 3\\
\hline
Crossing only & $510.371$ & $509.587$ & $510.584$ & $510.692$\\
Crossing and census & $563.791$ & $563.102$ & $563.064$ & $563.287$\\
\quad Extra device pass & $1.648$ & $1.648$ & $1.648$ & $1.647$\\
\quad Extra host reduction & $45.543$ & $45.397$ & $45.481$ & $45.412$\\
\hline
\end{tabular}
\end{center}

*Table D.6. Engine seconds on the same RTX 4090 and Intel Core i9-13900KF. The indented timers are inside the second row. Both builds collected samples with the same seed in each column. The entire first sequence preceded the second.*

The crossing test used revision `32a1c4f9`, with the same program sources as `9380e08b` compiled for $K=32$. Revision `b44a7898` added the census. The engine times include writing the requested samples and census output. They exclude the final profile, compilation and independent verification.

For the historical comparison we timed the census program from outside (§C.5). The three times were $563.186$, $563.153$ and $563.366$ seconds. The median of $563.186$ seconds and the engine median of $563.102$ seconds both round to 9.4 minutes. The separate calculation establishing access to the inner collar is outside both intervals.

Both builds made 244 batches. The extra table reduced the number of tiles that would fit in a device slab from $16\,785$ to $16\,642$ and increased the number of slabs from $2\,923$ to $2\,936$. The $10.3\%$ increase in median engine time includes these changes, extra transfers and both indented operations.

In the $510.584$-second run the GPU spent $221.114$ seconds sieving and testing the survivors ($43.31\%$ of engine time), $118.641$ joining primes within tiles and $66.332$ encoding and packing reports. The host spent $71.191$ seconds combining them. These timings use different clocks and can overlap (§C.5).

With the census, sieving and primality testing took almost exactly as long, $220.999$ seconds in the $563.102$-second run. Their share of the longer run fell to $39.25\%$.

For $47\,772\,405$ ordinary reports we transferred $12\,229\,735\,680$ bytes. Adding $1\,552$ bytes per tile gives $86\,372\,508\,240$ bytes. Section 6.4.1 divides the size in bits of these arrays alone by the number of distinct annular primes, excluding job descriptions, samples, other transfers and temporary storage.

In a sparser region the same report can cost more than a bit per prime. At $K=40$, even if every site retained in §D.4 were prime, the ordinary reports alone would require
$$
 \frac{2\,689\,814\,835\times256\times8}{5\,449\,751\,079\,571}
 =1.0108\ldots\quad\text{bits per prime}.
$$

**Checking the weights.** All eight scans in Table D.6 finished without reported overflow or a crossing. In each column the two ordinary sample files, each with 512 entries, agreed byte for byte. A separate check of counts and maxima covered $1\,797$ distinct tiles across four seeds. All four censuses gave the same answers.

An ordinary comparison permits a consistent renaming of the groups. In the census the count and maximum must follow the new name. The checker reconstructs the labels in row order and compares all 128 counts and maxima on the sampled tiles, including the zeros. The extra record and the separate CPU disk summary both carry the status `DIAGNOSTIC_NON_CLAIM`. The ordinary audit grades the crossing verdict. Its acceptance gives no guarantee for an unsampled weight.
**Checking the whole disk.** To check the totals we followed the primes directly in a separate computation on the CPU. The six possible first landings in the octant are
$$
 (1,1),\ (0,3),\ (1,2),\ (2,3),\ (1,4),\ (2,5).
$$
All five alternatives are within one jump of $(1,1)$. We can follow just that component and check that it contains all six.

Every composite off-axis norm in the disk has a prime divisor at most $2\,823\,061$. We sieve with all these primes, taking care to keep primes divisible by themselves. On the axis we use the ordinary primes congruent to $3\bmod4$. This calculation uses no witness table.

Divide the octant into 64 disjoint vertical strips. In one column consecutive primes with a gap of at most five belong to the same group. A jump over intervening primes in the column can be replaced by successive shorter jumps. For displacements of one to five columns the vertical allowances are respectively five, five, four, four and two units. Six columns is already too far. Keep five columns behind the current one, preserving connections through earlier columns. Use the same jump table at cuts between strips.

The scan visited $3\,129\,685\,838\,517$ lattice points and counted $283\,113\,108\,247$ undirected edges between distinct primes, even between primes already known to be connected. We used unsigned 128-bit integers for the sums of norms. At radius $2\,823\,061$ we obtained the following totals.

\begin{center}
\small
\setlength{\tabcolsep}{6pt}
\begin{tabular}{@{}lrr@{}}
\hline
& Primes & Sum of norms \\
\hline
Whole octant disk & $138\,994\,660\,740$ & $543\,839\,847\,249\,081\,686\,374\,413$\\
Reachable from zero & $103\,711\,268\,594$ & $351\,029\,319\,499\,945\,502\,681\,863$\\
\hline
\end{tabular}
\end{center}

We can check the first sum without generating a single Gaussian prime. Write $r$ for the disk radius. Using the same correspondence as for $G$, we obtain
$$
 2+\sum_{\substack{p\le r\\p\equiv3\bmod4}}p^2+
   \sum_{\substack{p\le r^2\\p\equiv1\bmod4}}p ,
$$
where $p$ runs over ordinary primes. The three summands are $2$, $258\,648\,791\,262\,404\,182$ and $543\,839\,588\,600\,290\,423\,970\,229$. Their sum checks the total for the disk. It leaves open which primes belong to the component of $1+i$.

All six first landings belonged to that component. Its farthest prime agreed with §6.2.1. Its largest norm, $7\,969\,636\,944\,389$, falls short of the first integer norm in the outer collar, $7\,969\,641\,470\,464$. A walk leaving the disk would first have to reach that collar.

The scan and first merge took $7\,720.54$ seconds with four workers on an Apple M4 Pro shared with other computations. Joining the saved cuts a second time took $12.35$ seconds and gave a byte-for-byte identical result.

We also read all the saved cuts into memory together. The separate reader finds $27\,782\,059$ jumps joining $5\,781\,567$ pairs of labels. Breadth-first search from the label of $1+i$ visits $4\,101\,836$ of $7\,827\,962$ labels. Their weights recover the second row and the same farthest prime. Both ways of joining the cuts use the calculations inside the strips.

**Changing the inner radius.** At $K=26$ we tried the same inner radius of 101. The boundary check found $(21,104)$ of norm $11\,257$. We moved the inner circle out by one. We then had 644 primes strictly inside it and 52 starts. The direct calculation in the whole disk of radius $1\,015\,645$ examined $405\,083\,621\,946$ lattice points, finding $19\,374\,286\,259$ primes. The component reached from $1+i$ contained every first landing from zero. Joining the eight stored strips gave the same $14\,542\,615\,005$ reachable primes as the GPU census. The greatest norm was $1\,031\,522\,101\,121$, below the first outer mark at $1\,031\,524\,408\,464$.

On 22 December the two complete T4 censuses at $K=26$ and $K=32$ took $465.54$ and $3\,508.47$ engine seconds. The ordinary scan at $K=32$ took $3\,148.93$ seconds. The $K=26$ build adapted the jump and geometry constants. The $K=32$ measurements in Table 6.6 use a further four scans with one executable. For the population rates in the text we use the medians on the RTX 4090 in Table D.6.

## D.6. What changes between two timed runs?

**The cost of keeping only the frontier.** We saved the reports on three smaller grids and gave the same sequence to two CPU programs, one keeping the full graph of groups and the other keeping the frontier. We made them read to the end even if they already knew the answer.

\begin{center}
\small
\setlength{\tabcolsep}{9pt}
\renewcommand{\arraystretch}{1.16}
\begin{tabular}{@{}rrrrr@{}}
\hline
Reports & All, ms & Frontier, ms & All, MiB & Frontier, MiB\\
\hline
$1\,899$ & 0.551 & 0.855 & 11.53 & 10.03\\
$27\,216$ & 8.750 & 13.848 & 33.23 & 10.11\\
$107\,490$ & 67.160 & 129.111 & 102.24 & 12.14\\
\hline
\end{tabular}
\end{center}

*Table D.7. Reading and joining saved reports at $K=36$. Each entry is a median of eight single-threaded trials after warm-up on a shared Apple M4 Pro. “All” retains the full calculation. “Frontier” compacts after each column. Memory is peak process resident size.*

The answers and the columns at which the first crossing was detected agreed. On the largest grid the full calculation used 8.42 times as much peak memory. The streaming one took 1.92 times as long. Rebuilding the frontier costs time.

**Number of CPU workers.** In the first experiment of Table D.7 we also timed generation of the $1\,899$ reports. At $K=36$ and radii $65\,536$ and $67\,584$, median times with one, two and four workers were $30.627$, $14.496$ and $9.169$ seconds. We warmed up each configuration once and rotated the order for three rounds. Two further four-worker trials assigned the jobs in reverse and in shuffled order. Both gave the same bytes in grid order. The clock covers the parallel loop, including thread startup. The separate composition trials of Table D.7 include initialisation, reading the saved bytes and joining the reports, with a fresh process each time.

**Changing systems.** For the two annuli of Table 6.2 at eighty million we held the grid, revision, audit seed, target batch size of $4\,096$ and stopping rule fixed and ran each once on each of two systems. Colab supplied a T4, RunPod an RTX 4090. Both 512-tile samples and the walk agreed byte for byte between systems.

\begin{center}
\small
\setlength{\tabcolsep}{5pt}
\renewcommand{\arraystretch}{1.16}
\begin{tabular}{@{}rrlrrrr@{}}
\hline
Width & Tiles & Answer & T4 & 4090 & T4 join & 4090 join\\
\hline
$15\,782$ & $15\,444\,897$ & Yes & $1\,048.95$ & $349.86$ & $90.51$ & $62.21$\\
$15\,790$ & $15\,452\,696$ & No & $987.54$ & $300.42$ & $51.20$ & $29.34$\\
\hline
\end{tabular}
\end{center}

*Table D.8. Complete six-unit scans in seconds from inner radius $80\,000\,000$. Columns four and five are engine times. The last two are included in them. The positive runs include a walk of $10\,331$ jumps.*

The ratios $3.00$ and $3.29$ compare these runs. Both the host and the GPU build changed. In particular they do not isolate the effect of a change of GPU. On 22 December the RTX 4090 scan at radius $72\,739\,560$ took $349.05$ seconds. The pair at widths $15\,787$ and $15\,788$ used a larger batch target of $200\,000$ and took $243.41$ and $185.85$ seconds. Only the first of this pair includes path recovery.

**Changing the question.** For the four $K=32$ trials of Table 6.6 we used a single T4, the same binary, the same $4\,096$ target, and the order census, ordinary, ordinary, census. The increases over the ordinary time within pairs were $9.41\%$ and $9.38\%$. All four sample files matched. At $K=36$ and width $15\,787$ we held the hardware, build, samples and $200\,000$ target fixed and varied the request for a walk. The four increases in engine time lay between $25.4\%$ and $28.2\%$. Median time in dispatch changed from $149.25$ to $149.24$ seconds. Median time joining reports changed from $29.63$ to $61.23$ seconds.

**Changing the search for a walk.** The auxiliary $K=32$ search of §6.4.2 uses overlapping squares. Each spans five more lattice coordinates per side than the spacing of the grid lines. The search is single-threaded. Table D.9 uses one Linux host, Clang 22.1.3, libc++ and the same destination throughout. CUDA squares remain of side 256 in all the GPU scans.

\begin{center}
\small
\setlength{\tabcolsep}{9pt}
\renewcommand{\arraystretch}{1.16}
\begin{tabular}{@{}rrrrr@{}}
\hline
Spacing & Chain, s & Total, s & Peak MiB & Raw jumps\\
\hline
32 & 131.875 & 154.321 & 354 & $1\,915\,105$\\
64 & 118.120 & 147.240 & 180 & $1\,780\,119$\\
128 & 122.331 & 169.064 & 122 & $1\,709\,754$\\
256 & 162.218 & 250.780 & 103 & $1\,670\,620$\\
\hline
\end{tabular}
\end{center}

*Table D.9. Working back from the $K=32$ endpoint in a separate CPU search. Each numerical column gives its own median of three trials after a warm-up. Total time includes finding the chain and recovering a raw walk. It excludes shortening and verification.*

In a control at spacing 32, changing just the standard library changed the raw walk. At the 68th removal from the queue the same prime occurred in two squares of equal priority. The two libraries selected different squares. Specifying the order of equal priorities restored equality of the two outputs. Both earlier walks already passed the independent coordinate check.

In the first single-process run on a Mac, finding the chain took $62.292$ seconds and reconstruction brought the total to $72.669$ seconds. Shortening took another $0.89$ seconds and independent verification $12.75$ seconds. The shortened walk has $1\,745\,301$ jumps counting from zero. Table 6.4 omits the first jump to $1+i$. These times are separate from the controlled comparison in Table D.9.

## D.7. A census on two machines

### D.7.1. Meeting at the cut

Put $S=256$, $K=34$ and use radii 101 and $24\,289\,458$. For column $i$ we take rows
$$
\max(0,i-1)\quad\text{through}\quad
\left\lfloor\frac{\sqrt{24\,289\,458^2-(256i)^2}}{256}\right\rfloor.
$$
The lower limit takes account of the diagonal. The exclusion of the small disk does not remove any of these tiles. Columns 0 through $21\,168$ give $1\,767\,719\,271$ tiles. From $67\,090$ down to $21\,169$ we have $1\,767\,641\,935$ more. The union is the full grid. One side retains right ports, the other left ports. A partial answer from either machine is insufficient.

**Where do we put the extra two bits?** The farthest prime has norm $589\,977\,476\,476\,321$. This takes 50 bits. The record in §D.5 allows 48 for the norm and eight for each coordinate offset.

Every Gaussian prime in this annulus has odd norm. Off the axes one coordinate is even and the other odd. On an axis the norm is the square of an odd prime. Either way, the last two bits of the norm are always $01$. The tile checks this for every prime it owns. It can therefore use
$$
 q=\frac{n-1}{4},\qquad
 2^{16}q+256x+y
$$
in place of the key in §D.5. We have $q<2^{48}$ even at the outer radius. The order is unchanged. For a nonzero key the host recovers $4q+1$ and compares it with the norm calculated from the tile address and the two offsets. At the cut the files carry the full norm.

The two samples of 512 tiles gave $22\,901$ nonzero keys. In $15\,860$ cases the full norm would have exceeded 48 bits. Decoding all the keys in this way gave the squared distance calculated from the coordinates in every case.

**The two sweeps.** The left machine took $18\,841.85$ engine seconds and the right $18\,870.47$. Each overlapped part of the census reduction with GPU work. Of the $8\,944\,826\,920\,097$ distinct primes between the circles the left owned the $4\,532\,157\,378\,212$ with $a<5\,419\,264$ and the right the remaining $4\,412\,669\,541\,885$. The starting calculation in §6.3.1 gives access from zero to all 634 primes strictly inside radius 101 and all 60 in the inner collar.

**What the join reads.** Each file begins with a 120-byte header. A retired group can contribute to the answer only through the completed subtotal in this header. On both sides the subtotal of reachable primes was zero. The left retained $654\,645$ groups touching the cut and the right $668\,420$. Allow 28 bytes per group, eight each for the owned count and maximum norm, four each for the two coordinates and four for the two collar marks together. A group owning no prime has zero norm and coordinates. It still participates in the join.

Each of the $71\,322$ common rows carries a four-byte port count followed by one four-byte group index per port, in order. The integers are little-endian. The $1\,329\,392$ ports per side include repetitions of the same group. Thus the left file needs
$$
120+28\cdot654\,645+4(71\,322+1\,329\,392)=23\,933\,036
$$
bytes and the right $24\,318\,736$. The join also reads $1\,036\,011$ bytes of census data to check the headers. With the files already decompressed, five fresh processes after one warm-up gave join times from $6.31$ to $7.23$ seconds, median $6.47$. The median including process startup and shutdown was $6.69$ seconds and median peak resident memory $102.43$ MiB.

We enumerated the common strip separately on the CPU before receiving these files. The port counts agreed in every row. Overlap also forced $100\,813$ identifications between ports in successive rows. Both lists respected them. These tests leave some permutations undetected. Independent checks of counts and maxima covered $1\,024$ tiles, 512 per machine.

**Three ways of joining.** Match ports by row and position, then take the transitive closure. There were $1\,021\,810$ effective unions. Sum each local group's weight once in its resulting component. Only one group on the left carries the inner mark. Its component has weight $6\,712\,781\,529\,806$ and misses the outer collar. Add 634 once, since the 60 starts are already counted.

A breadth-first search in the graph of §6.3.1 used the same binary reader. A third calculation read the files afresh and propagated the mark one contact per round. All three use the same two GPU summaries. For a check on the distances, every reached group except the first has a neighbour one step nearer. Every contact joins either two unreached ends or two ends whose distances differ by one. The first test gives a route of the stated length, the second excludes a shorter one.

\begin{center}
\small
\setlength{\tabcolsep}{6pt}
\renewcommand{\arraystretch}{1.16}
\begin{tabular}{@{}rlrrr@{}}
\hline
Distance & Side & New groups & New primes & Reachable so far\\
\hline
$0$ & Left & 1 & $3\,638\,208\,922\,332$ & $3\,638\,208\,922\,966$\\
$1$ & Right & $212\,092$ & $3\,073\,904\,673\,804$ & $6\,712\,113\,596\,770$\\
$2$ & Left & $276\,719$ & $626\,828\,256$ & $6\,712\,740\,425\,026$\\
$3$ & Right & $91\,621$ & $32\,742\,987$ & $6\,712\,773\,168\,013$\\
$4$ & Left & $19\,967$ & $3\,376\,549$ & $6\,712\,776\,544\,562$\\
$5$ & Right & $5\,500$ & $2\,350\,798$ & $6\,712\,778\,895\,360$\\
$6$ & Left & $1\,508$ & $2\,228\,470$ & $6\,712\,781\,123\,830$\\
$7$ & Right & $597$ & $166\,240$ & $6\,712\,781\,290\,070$\\
$8$ & Left & $252$ & $107\,874$ & $6\,712\,781\,397\,944$\\
$9$ & Right & $158$ & $36\,784$ & $6\,712\,781\,434\,728$\\
$10$ & Left & $62$ & $12\,021$ & $6\,712\,781\,446\,749$\\
$11$ & Right & $33$ & $83\,383$ & $6\,712\,781\,530\,132$\\
$12$ & Left & $26$ & $234$ & $6\,712\,781\,530\,366$\\
$13$ & Right & $6$ & $67$ & $6\,712\,781\,530\,433$\\
$14$ & Left & $1$ & $7$ & $6\,712\,781\,530\,440$\\
\hline
\end{tabular}
\end{center}

*Table D.10. The cut graph at $K=34$. Distance counts matched ports. Travel within a group is free. The last column includes the 634 primes inside radius 101.*

**Who owns the last seven?** The last three groups of one shortest chain meet the cut in row $91\,303$. We recovered them by trial division, allowing the five-unit overlap on either side of the cut. Their sizes are 55, 72 and 8. They own 37, 65 and 7 primes respectively. Of the last eight, five also occur in the preceding group. A prime can be seen by both machines and still wait to be counted by the left one.

### D.7.2. A twelve-jump proof

Use the offsets in Figure 78. Form the component of $A$ after omitting one of $U,V,G$. It suffices to find a connected set containing $A$ and check every possible departure. The counts below allow all jumps of squared length at most 34 anywhere in the plane.
$$
\begin{array}{lrrrr}
\text{Omit}&\text{Size}&\text{Attempts}&\text{Destinations}&\text{Composite norms}\\
U &7&756&298&290\\
V &8&864&341&332\\
G &57&6\,156&1\,899&1\,841
\end{array}
$$
The check lists a proper factor for each composite. In every row the other destinations are the set itself and the omitted prime. The seven in the first row are precisely the seven primes owned by the final group. The second set adds $U$. The third contains the second and $V$. None contains $B$. Thus the first visits to $U,V,G$ are compulsory and occur in that order.

The squared distances $AU^2$ and $VG^2$ are both 170, greater than $4\cdot34$. Each stretch costs at least three jumps. From $U$ to $V$ takes at least one. From $G$ to $B$ we must move 20 units left. To do this in four jumps each would have to take us five units to the left. Consider the first.

The new abscissa would be $5\,419\,272$, even. The change in ordinate must be odd, of magnitude at most three. For changes $-3,-1,1,3$ the candidate norms have divisors $3,5,5,3$, respectively. Thus we cannot do it in four. Every walk from $A$ to $B$ takes at least $3+1+3+5=12$ jumps. Figure 78 attains both the minimum length and the minimum excursion to the right.

## D.8. Counting crossings at every width

**The first and last widths.** Put $r=80\,000\,000$ and write $N=\|p\|^2$. A prime $p$ is available from width
$$
t(p)=\max(13,\lceil\sqrt N\rceil-r).
$$
A jump $pq$ is available from $\max(t(p),t(q))$. Conversely, let $M$ be the maximum squared radius of any prime in a given inner component at width $15\,790$. Each of its starts succeeds exactly up to width $\lfloor\sqrt M\rfloor-r+6$ within the study. Indeed, a path to the maximum can be stopped on first entering any nearer finishing collar (§6.5.2). The integer thresholds in both directions require only square roots rounded with exact comparisons.

The large graph gives the last widths of the starts. To count the groups to which they belonged at an *earlier* width, we have to find when they joined.

**A second use for independent local computation.** Divide the octant into vertical strips, each at least six lattice columns wide. Retain every starting prime and all primes in the first and last six columns of each strip. Call these the terminals. Every jump across a cut has both ends among them.

Inside each strip take the jumps in order of first availability. On joining two groups which both contain terminals, record a connection between one terminal of each at that width. A union involving fewer than two such groups does not change the partition of the terminals. By induction after processing all jumps through a given width the recorded connections give the same equivalence on the terminals then present as the complete strip. Ties in width may change which individual joins are recorded. They cannot change the final partition at that width.

Now add the actual jumps between strips at their own first widths. Every path between starts breaks up into portions inside strips and jumps across cuts. Replace each inside portion by the recorded connections between its terminal ends. Conversely expand each recorded connection into a path available in the strip at that width. We have preserved the equivalence on all the starts. A recorded connection may stand for many jumps.

**Which groups can cross?** Let $b(w)$ be the number of groups touching the inner collar at width $w$, and $c(w)$ the number of these which cross. Let $\widehat c(w)$ count the successful groups at $w$ using the partition at the largest width $W_*$. In a group that already fails at $w$ no start can ever use a newly admitted vertex. To reach the first such vertex we should already have had to cross at $w$. Thus each failing group remains a distinct failing group in this comparison. Every group at $W_*$ whose maximum reaches the threshold at $w$ has all its starts successful at $w$. Subtracting the same number of failing groups from the two totals gives
$$
c(w)=\widehat c(w)+b(w)-b(W_*).
$$
For example at width 13 we obtain $1\,145\,348+3\,101\,685-2\,242\,158=2\,004\,875$. A histogram of last widths alone would have given the first term.

**Checks on the counts.** The largest ordinary scan used 64 strips. Ordinary scans at eleven widths, including $6\,162$, $6\,163$, $15\,636$ and $15\,637$, agree with the corresponding counts. At widths $8\,192$ and $15\,790$ we have $b=2\,242\,158$. Since inner groups cannot split, they have stopped joining by $8\,192$. Thus it suffices to find the joins in the first $8\,180$ widths. There were $859\,527$ binary unions of groups containing starts after width 13. Joining three groups at the same width counts as two unions.

**The two full scans at the transition.** For $K=36$ take $R=80\,015\,636$ or $80\,015\,637$. Split the $L=\lfloor R/\sqrt2\rfloor+1$ columns at $\lfloor iL/64\rfloor$ for $i=0,\ldots,64$. For $0\le i<64$ use a distinct output file for each strip. Substituting the outer radius, strip index and file name, run

\begin{center}
\small
\texttt{starts --inner 80000000 --outer R --jobs 4 --slab 128}\\
\texttt{--chunks 64 --chunk i --save file}
\end{center}

The two lines form one command. For the join replace the second line by one `--merge file` per strip in order.

Four concurrent strips with four workers each gave elapsed times including checks and join of $4\,417.52$ and $4\,045.03$ seconds respectively. Only $1.576$ and $1.736$ seconds went to the final merges. Repeating both merges from the saved boundaries gave identical results byte for byte. This repeats neither prime generation nor connectivity inside a strip.

Both scans found $13\,193\,215$ permitted starts in $2\,242\,158$ groups in the closed octant. At width $15\,636$ there were 203 successful starts in two groups. At $15\,637$ there were 51 in one.

**Checking the mergers.** For the separate calculation of the merger widths through $8\,192$, we divided the $56\,574\,336$ lattice columns first into $6\,906$ strips, then into $13\,815$. Only two internal cuts were in the same place. The counts agreed throughout. These calculations test the reduction and the positions of the cuts. The strip enumerations use the same primality routine.

For the last merger we also checked the two ends of the $7\,023$-jump walk and enumerated the component containing them at a larger width. At width $6\,162$ its two relevant parts had $198\,999$ and $322\,555$ vertices. At $6\,163$ the graph available for the test contained $521\,696$ vertices. With $M$ omitted, $199\,004+322\,564$ belonged to the two parts in question. With $M$ restored the joined component had $521\,569$ vertices. Other vertices in the test need not be reached at this width.

## D.9. Certifying the compulsory jumps and primes

**What must be checked besides the two walks?** At width $15\,787$ the count of successful starts in the closed octant gives 51. Beginning with $F$ of §6.5.5, we tested all allowed neighbours in the band at every site reached, using a separate twelve-base primality test. The resulting set of $1\,035\,893$ primes was the same with width increased to $15\,790$. Rebuilding the edges from this set gives $2\,162\,103$ unordered pairs at the smaller width and just one eligible finish. The 51 inner primes in the set exhaust the successful starts. Closure of this component and the count across the whole octant are distinct requirements.

The two walks in Figure 81 start at $(6\,703\,509,79\,718\,654)$ and $(6\,703\,874,79\,718\,621)$. To find them we gave capacity two to the jumps and primes thought to be compulsory, and capacity one to the others. An integral flow of two units supplied two paths. The check takes only the two resulting walks and the enumerated set of primes.

**Jumps.** Form the intersection of the two sets of unordered pairs. Remove the 811 edges in it and label the components of the remaining graph. Read these labels along the first walk, suppressing consecutive repetitions. Check that there are 812 different labels, each appearing once, that the first contains every start and the last contains $F$. Check every deleted edge against this order. Each successive pair of labels has just one such edge between them and there are no others. This proves necessity. The intersection proves sufficiency of the list, since for every edge outside it at least one walk avoids it.

**Primes.** Add a new vertex $s$ joined to every start. Mark $s$ and the $1\,612$ primes common to the walks, in order along the first walk ending at $F$. Temporarily remove all the marked vertices, including $s$ and $F$, together with their incident edges. For each remaining connected piece look up its neighbours among the marked vertices in the original graph. Each piece meets at most two marks. If it meets two, they are consecutive. Direct edges between marked vertices also join only consecutive marks. Thus an excursion through a piece can never skip a mark. Every walk from $s$ to $F$ visits them all. Drop $s$ from the count and include $F$.

**Earlier widths.** A jump or prime which one of these two walks avoids can still be avoided by stopping that walk earlier. We therefore have only $811+1\,612$ candidates to consider inside this component. For each candidate $e$ let $D_e$ be the largest norm still reachable from any remaining start after its deletion. For an integer width $w$ at which the component can cross, $e$ is compulsory for these starts exactly when
$$
 D_e<(80\,000\,000+w-6)^2.
$$
The proof by stopping at the first visit works just as well after deletion. We calculated the maxima from the ordered pieces and checked all $2\,423$ maxima by separate searches with one object removed each time. All agreed.

**From one component to the octant.** At width $15\,790$ enumerate the components of $F=(6\,707\,370,79\,734\,161)$ and $(45\,917\,485,65\,529\,274)$. To examine a smaller width retain only the vertices within its outer circle and the edges between them. Recompute the groups containing starts. In particular, $F$ itself lies outside the annulus of width $15\,636$. The 51 starts of its group have been connected since width 437, and the other 152 since width $1\,818$.

At width $15\,636$ the first component has 51 starts and 792 compulsory jumps. The second has 152 starts, one finish and 746 compulsory jumps. We checked the latter by deleting connections and testing which detours remained. The two components exhaust the 203 successful starts of §D.8. A pair breaking all crossings must take one compulsory jump from each, giving the product in §6.5.4. Truncating a crossing from each gives two disjoint crossings at every smaller width in the study.

At width $15\,637$ all 51 starts in the first component still succeed and the same 792 jumps are compulsory there. The second component falls short. The full scan counts exactly 51 successful starts, so the 792 jumps are compulsory throughout the closed octant. At $15\,788$ there are no crossings to compare.

**Scope.** The GPU walks show where to look. The strip calculation gives the counts over the whole octant. The two component enumerations give the graphs on which we can test individual deletions. These are computational results for the stated geometry. The Lean proof of the crossing test does not establish the output of these enumerations.

### D.9.1. Following the two components outside the annulus

At $K=36$ and width $15\,636$ (§6.5.6) we asked which primes in the inner collar can reach the outer collar if we allow the walk to leave the annulus. We may move freely in the plane. In particular there is no artificial vertex joining the starts.

An independent review with Astra Pro supplied the two seeds $F$ and $z$, two starts and the interval argument in §7.5. We repeated the enumeration by a different method. We sieved two entire lattice rectangles before searching for connections. Both lie strictly inside the octant. We removed sites with a known proper divisor of the norm and tested the remaining norms as in §D.10. For every prime reached from a seed we tried all 112 nonzero lattice displacements of length at most six.

\begin{center}
\small
\setlength{\tabcolsep}{6pt}
\renewcommand{\arraystretch}{1.14}
\begin{tabular}{@{}lrr@{}}
\toprule
& Through $F$ & Through $z$\\
\midrule
Seed $x$ & $6\,707\,370$ & $45\,917\,485$\\
Seed $y$ & $79\,734\,161$ & $65\,529\,274$\\
Start $x$ & $6\,703\,509$ & $45\,900\,709$\\
Start $y$ & $79\,718\,654$ & $65\,521\,946$\\
Rectangle, lower left & $(6\,701\,000,79\,717\,000)$ & $(45\,897\,000,65\,520\,000)$\\
Rectangle, upper right & $(6\,710\,000,79\,735\,000)$ & $(45\,918\,000,65\,531\,000)$\\
Least distance to a side & 265 & 257\\
Primes in the full component & $1\,054\,494$ & $1\,246\,219$\\
Least radius, rounded & $79\,999\,117.602$ & $79\,998\,229.090$\\
Greatest radius, rounded & $80\,015\,781.210$ & $80\,015\,630.846$\\
\midrule
Fragments in the annulus & 38 & 57\\
Meeting the inner collar & 35 & 57\\
Meeting both collars & 1 & 1\\
Primes in the crossing fragment & $1\,034\,866$ & $1\,131\,609$\\
Finishes in that fragment & 26 & 1\\
Starts in that fragment & 51 & 152\\
Starts in the other fragments & 174 & 395\\
\bottomrule
\end{tabular}
\end{center}

*Table D.11. Full components and their fragments at inner radius $80\,000\,000$ and width $15\,636$. The distance to a side is the minimum over all four sides and all primes reached from the seed. Both rectangles include their edges.*

**Why may we stop at a rectangle?** Suppose a walk from the seed escaped. The prime just before the first jump out would have been reached by the search inside. Every prime we reached is at least 257 units from the nearest side. A jump of six cannot take it out. The rectangles are disjoint.

**Which fragments did we count?** We first checked that each start belongs to the full component of its seed. We then removed all primes outside the annulus and searched the remaining graph afresh, beginning with the specified start. Starting instead at $F$ would fail. At this width $F$ itself is outside the outer circle.

Each full component supplies one crossing fragment. Together they account for both crossing components found in the octant (§D.8). A walk from any other inner-collar prime of the octant to a finish could be folded into the octant (§4.7). Stop the folded walk on first reaching the outer collar. Begin just after its last visit below the inner circle, or at the original start if it never went below. This gives a crossing in one of the two fragments. The original start would therefore belong to one of the two full components. This proves that the count of 772 exhausts the starts in our octant even when excursions are allowed.

## D.10. The component of the first prime

**The crossing.** At $K=36$ the scan with inner radius $66\,869\,528$ and width $65\,536$ used $52\,806\,644$ tile reports. The walk in §6.6 starts at $P=(40\,589,66\,869\,520)$ and ends at $(4\,747,66\,935\,058)$. The first radius is $66\,869\,532.319$ and the last $66\,935\,058.168$, rounded to three decimals. Thus the walk begins and ends in the required collars. In \texttt{paper/evidence/supplement}, the entry \texttt{edge36-w65536} links the scan to the $62\,636$ distinct primes on the walk. The walk locates a component. To count it we start again with just $P$.

**The census.** The program \texttt{measure.cpp} in \texttt{verification/island} sweeps the integer rectangle
$$
0\le x\le107\,871,\qquad 66\,845\,884\le y\le66\,960\,022
$$
one column at a time. A jump can change $x$ by at most six. After processing a column we can forget all but the last six columns, retaining the connections between the remaining primes, the counts and extrema of their groups and the mark identifying the group of $P$. In our first attempt the right edge lay at $98\,303$. Had we stopped there we could have missed both additional primes and connections through them.

The enlarged graph of §D.4 suffices to exclude escape. It would give us one prime too many in the half we counted. For the census we use the axis rule of §1.1 and subject the remaining off-axis norms to the strong probable-prime tests to the first twelve prime bases. Our norms are below $2^{54}$. The least composite passing all twelve tests exceeds this limit by [Sorenson and Webster, Theorem 1.1](https://arxiv.org/pdf/1509.00864#page=2). The records \texttt{upper.json} and \texttt{primes.json} give the two counts.

**Why have we got the whole component?** The group containing $P$ stays within
$$
x\le107\,864,\qquad 66\,845\,892\le y\le66\,960\,014.
$$
The margins to the right, below and above are $7,8,8$. No jump reaches outside through any of these sides. Across the axis we have the reflected rectangle. Fold any proposed jump by replacing $x$ at both ends by $|x|$. Primality is unchanged and the jump can only shorten or stay the same. If its two ends coincide after folding, there is nothing to check. Otherwise its destination must belong to the same group. Thus no jump leaves the union of the group and its reflection. The 95 shared axis primes connect the halves and count twice before subtraction (§6.6).

Of the primes in the right half, $(51\,793,66\,845\,892)$ and $(29\,895,66\,960\,014)$ attain the minimum and maximum radii. Reflection preserves both. This also rules out a connection to zero independently of the value of Tinsman’s endpoint.

**Checking separation alone.** Tinsman’s enclosing curves (§2.6) suggested a much shorter check. In the folded plane we enclose $P$ by the line in \texttt{island.cut}. For each offset of length at most six, \texttt{check\_cut.cpp} tests possible jumps from inside to outside. A prime must survive the preliminary tests on both ends. Of $21\,176\,032$ candidate jumps from surviving sites, none has a surviving destination. The drawing can enclose other components. This check proves separation subject to its execution. The figure shows the line at reduced resolution.

In \texttt{formal/TileOp/IslandCount.lean} the equality for the census assumes the correctness of the enumeration and the primality criterion. The separate proof of separation in \texttt{formal/island/shore} does not certify the census. Both are in revision \texttt{267ab1f} (see the supplement).
