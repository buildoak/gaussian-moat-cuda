---
header-includes:
  - '\usepackage{float}'
  - '\floatplacement{figure}{H}'
  - '\usepackage[font=small,labelfont=it,textfont=it]{caption}'
  - '\usepackage{needspace}'
  - '\clubpenalty=10000'
  - '\widowpenalty=10000'
  - '\setlength{\parskip}{2pt plus 1pt}'
  - '\setlength{\intextsep}{6pt plus 1pt minus 1pt}'
  - '\setcounter{figure}{31}'
---

# Appendix D. Additional results and performance measurements

The detailed measurements below accompany Section 6's principal results. Their exact run identities, source bindings and arithmetic checks are retained in the Section 6 evidence map.[^additional-results-data]

## D.1. Where execution time and memory go

At fixed inner radius the tile count cannot decrease as we widen the annulus. It may stay put. For instance, with inner radius 101 and $S=256$, outer radii 478 and 479 both require four tiles. The recovered K36 negative series at $R_{\mathrm{inner}}=80\,000\,000$ makes that dependence visible without mixing it with early stopping. Widths $15\,790$, $17\,000$, $18\,000$, $19\,000$, $20\,000$ and $32\,768$ were all scanned completely on an RTX 4090. The endpoints processed $15\,452\,696$ and $31\,735\,020$ tiles in $194.408$ and $398.857$ s respectively. Figure 56A shows the individual observations.

Across these six rows, complete-scan rates range from about $79\,224$ to $79\,590$ tiles/s. Thus the elapsed cost in this particular campaign is approximately proportional to the work processed. Each point is one observation, and the original binary revision is unknown. The near-constant rates support a descriptive result for this fixed-radius series; they do not establish a universal scaling law across radii, $K$, builds or devices. The adjacent certificate-producing positive is excluded because its additional work changes the comparison.

![Full-scan measurements with distinct scopes. A: six individual K36 negatives from the May fixed-radius campaign; labels give annular width. The source revision is unknown. B: the source-identified September lower-K36 audit on RTX 4090, showing the engine total and two narrower host timers as separate bars. No CPU/compositor overlap was enabled. The bars are not an additive decomposition, and no uncertainty bars or fitted scaling law are implied.](../figures/module6-full-scan-cost.svg){width=100%}

For the source-identified runs, inspection of their retained revisions fixes the timing boundary. The **engine total** starts at entry to the application and ends after requested sample and coordinate-certificate files are written, before profile serialization. It includes preparation, device production, host composition and any requested witness construction. Independent postflight checks, compilation and rental setup occur outside that timer. External process wall time also includes startup, profile writing and shutdown.

Figure 56B uses the September lower-K36 RTX 4090 run. Its total is $351.761$ s. The host timer around CUDA dispatch calls accumulates $263.307$ s, and column ingestion accumulates $69.205$ s. Dispatch includes allocations, transfers and synchronization; it is not just kernel execution. Grid construction takes $0.228$ s. The remaining elapsed time includes other application work, and is not identified as a separately measured stage by subtraction.

Device-event measurements provide a more local view of the same run. Sieving accumulates $41.199$ s, primality testing $104.539$ s, local union–find $45.704$ s, and face encoding $33.950$ s. Compaction and face sorting accumulate $1.529$ and $0.331$ s; the timed report downloads accumulate $0.481$ s. Primality testing is the largest of these measured kernel stages. Nevertheless, a prime-generation benchmark alone would omit connectivity, encoding and host composition. Transfer and compute streams can overlap, and the event intervals are nested within dispatch elapsed time, so these values must not be added to the host timers to reconstruct a total.

The memory records tell a similarly concrete story. For the lower-K36 audit, GNU `time` records a maximum process resident set of $332\,648$ KiB, or $324.9$ MiB, on the RTX 4090 host. The corresponding measurements on the other hosts range up to $335.1$ MiB (Table 6.3). This is the process high-water mark, including more than the logical frontier; it is not a measurement of GPU memory.

Producing a path changes the host's storage task. In the complete K36 positive audits at $80\,000\,000$ with $W=15\,782$, the application retains tracing information and reconstructs a coordinate witness. Those runs peak at about $10.4$ GiB of host RSS despite having fewer tiles than the lower negative. This is compatible with streaming the detector's connectivity state: preserving the history needed to exhibit a route is additional work. These observations compare evidence-producing modes at different geometries; they do not isolate the marginal memory cost of tracing by a controlled ablation.

The profile's device fields named `phase1_peak_bytes` and `phase2_peak_bytes` are computed allocation estimates. We do not reinterpret them as measured device peaks. Nor do observed port/group maxima prove that the fixed report capacities suffice at arbitrary radii. For example, the September lower-K36 scan observed at most 85 retained groups and 116 total ports in a report, within its 128-group and 192-port limits. The zero-overflow records apply to the jobs actually run; the capacities remain execution obligations on future annuli.

## D.2. Early exit, hardware observations and limits

Early exit changes how much of a positive annulus must be consumed. The most complete matched cohort consists of five full-scan/early-exit pairs on one H100 NVL host. Within each pair, the profiles agree on geometry, source revision `59c23d6`, target architecture, device workspace settings and grid identity. Both modes use a $200\,000$-tile host target, profiling enabled and no CPU/compositor overlap. They do not produce sample or coordinate-certificate artifacts. The comparison therefore measures time to the recorded positive decision, not time to its independent certification.

Table 6.2 gives the exact workloads and the early run's two work counts. The full member of every pair produces and ingests all $N$ tiles. Figure 57 gives the times. Each mode was observed once for each case: these are individual measurements, without a measured variance or a claim about average speedup.

\needspace{17\baselineskip}

\begin{center}
\small
\setlength{\tabcolsep}{4pt}
\renewcommand{\arraystretch}{1.2}
\begin{tabular}{@{}r r r r r r@{}}
\hline
$K$ & $R_{\mathrm{inner}}$ & $W$ & Full grid $N$ & Early produced & Early ingested\\
\hline
26 & $1\,015\,639$ & $22\,682$ & $283\,219$ & $199\,968$ & $13\,874$\\
32 & $2\,823\,055$ & $50\,112$ & $1\,721\,784$ & $599\,461$ & $489\,915$\\
34 & $79\,999\,488$ & $1\,024$ & $1\,294\,191$ & $199\,996$ & $58\,743$\\
36 & $80\,000\,000$ & $15\,782$ & $15\,444\,897$ & $1\,799\,777$ & $1\,644\,732$\\
40 & $60\,000\,000$ & $32\,768$ & $23\,802\,929$ & $199\,958$ & $259$\\
\hline
\end{tabular}
\end{center}

*Table 6.2. One matched H100 pair per specified annulus. All ten detector outcomes are positive and record zero overflow. These timing runs have saved postflight `REJECT` grades because required audit artifacts are absent, with additional BZ failures for nonsquare $K$. They are timing evidence with those limitations, not accepted path proofs. The cases have different geometries and must not be read as a controlled curve in $K$.*

![Matched full and early-positive engine times for the five annuli in Table 6.2. Dots show one execution per mode; labels give seconds and the ratio of full to early time. The logarithmic axis accommodates both short and long jobs. All pairs use the same H100 host and source revision; they are profiling-mode detector observations, without sample or path production.](../figures/module6-early-exit.svg){width=100%}

For K36, early stopping reduces time from $211.286$ to $24.943$ s, a factor of $8.47$, while the compositor consumes $10.65\%$ of the grid. It consumes complete columns, so work already produced beyond the successful column is left unused. The K40 case makes that granularity especially clear: the positive is found after just 259 ingested tiles, but the device has produced $199\,958$ reports. Its $324.186$-to-$2.992$ s reduction is a factor of $108.3$ in **time to this positive**, not a multiplier of full-scan throughput. Most of the speed difference comes from avoiding the rest of the annulus. Conversely, the late K40 positive in §6.3 required most of its grid before the same stopping rule could help.

The K26, K32 and K34 cases also show the detector operating at other jump limits and widths. They do not inherit K36's evidence grade. The older diagnostic records extend below the few-million-radius history mentioned in §3.2: the selected K32 examples include $R_{\mathrm{inner}}=323\,055$, $W=61\,440$ and $R_{\mathrm{inner}}=4\,823\,055$, $W=32\,768$. Both have full-count, zero-overflow records and 512 emitted samples, with unknown profile build identity. These are exact examples of operating history, not a lower support cutoff, a verified efficiency crossover or a promise that every annulus at those radii fits the allocations. The original high-radius design statement remains design provenance.

**Portability and whole-program cost.** Table 6.3 reports later complete K36 executions with identified sources. The lower-negative group has the same $28\,855\,587$-tile workload on four GPU types. The positive group has the same $15\,444\,897$-tile workload on three, with sample collection and witness construction enabled. All retained audit records passed their respective sample or path checks. Times include production of that evidence; the independent checks themselves are outside the engine timer.

\needspace{22\baselineskip}

\begin{center}
\small
\setlength{\tabcolsep}{5pt}
\renewcommand{\arraystretch}{1.18}
\begin{tabular}{@{}l l r r@{}}
\hline
GPU / host cohort & Source / target & Engine (s) & Host RSS (GiB)\\
\hline
\multicolumn{4}{@{}l}{Lower K36 negative: full scan and 512-tile audit [S]}\\
RTX 4090 / Vast & \texttt{87e4a4c} / sm89 & $351.761$ & $0.317$\\
RTX 3090 / Runpod Flex & \texttt{3f424f9} / sm86 & $561.411$ & $0.318$\\
H100 NVL / Runpod Community & \texttt{59c23d6} / sm90 & $396.498$ & $0.327$\\
A100 SXM4 / Runpod Secure & \texttt{59c23d6} / sm80 & $599.152$ & $0.324$\\
\hline
\multicolumn{4}{@{}l}{K36 positive at $80\,000\,000$, $W=15\,782$: full scan, samples and path [P]}\\
RTX 4090 / Vast & \texttt{87e4a4c} / sm89 & $264.582$ & $10.432$\\
H100 NVL / Runpod Community & \texttt{59c23d6} / sm90 & $260.987$ & $10.439$\\
A100 SXM4 / Runpod Secure & \texttt{59c23d6} / sm80 & $371.172$ & $10.432$\\
\hline
\end{tabular}
\end{center}

*Table 6.3. Descriptive completion times and GNU `time` maximum process RSS; one selected execution per row. GiB means $2^{30}$ bytes. Sources and native compilation targets are shown to identify the executions, not to imply identical builds or host conditions. [S] and [P] have the meanings in Table 6.1.*

The RTX 4090 lower-negative execution finished sooner than the selected H100 and A100 executions. That observation concerns the whole program on these hosts. CPU allocation, compiler settings, device target, driver and provider conditions were not held fixed across them, and there are no repeated trials isolating those effects. The table demonstrates successful execution across the configurations; it does not rank GPU architectures or cloud providers. Missing or failed attempts are not substituted with another mode to form extra pairs.

For the December K40 repetition in §6.3, the external clock gave $31\,019.701$ s. Of $31\,018.998$ s in the engine, $25\,175.179$ s were spent in CUDA dispatches and $4\,608.562$ s in composition. Peak resident memory of the process group was $448.65$ MiB on the host. The two RTX 4090 observations, in May and December, agree on the shell. Their time difference mixes changes in source and host.

The same boundary applies to monetary cost. An engine timer excludes setup, building, verification, idle time and unsuccessful attempts, all of which can contribute to a rental bill. The recovered account changes span several activities and cannot be assigned cleanly to individual results. We therefore report measured runtime and host memory without manufacturing a per-result price. Earlier restricted-region or prime-generation microbenchmarks likewise remain separate from these complete pipeline measurements.

These comparisons concern the October selection of static annuli. We found no completed search following the origin component to its end there and no executed $K>40$ result. Section 6.9 describes the later reproduction at $K=32$. Within the present scope, the distinction between a complete scan and an early positive is decisive: the former measures the cost of accounting for every tile; the latter measures how soon a particular crossing makes the remaining work unnecessary.

## D.3. Taking the same tiles apart on two machines

Table D.1 gives engine seconds in the three December K36 tests. Every entry includes production and ordered ingestion of the whole grid. The first column of timings also includes construction of the coordinate certificate. Separate verification time is excluded. Each row represents one set of executions.

\begin{center}
\small
\setlength{\tabcolsep}{4pt}
\renewcommand{\arraystretch}{1.18}
\begin{tabular}{@{}l l r r r@{}}
\hline
Device & Revision & $80$M, $W=15\,782$ & $80$M, $W=15\,790$ & Lower shell\\
\hline
4090 & \texttt{f961b9c} & 197.975 & 163.396 & 308.022\\
4090 & \texttt{3d9342a} & 206.384 & 171.140 & 319.821\\
4090 & \texttt{9380e08} & 205.276 & 172.093 & 319.006\\
A100 & \texttt{9380e08} & 383.933 & 332.632 & 626.066\\
\hline
\end{tabular}
\end{center}

*Table D.1. $80$M denotes the fixed inner radius $80\,000\,000$. The lower shell has $R_{\mathrm{inner}}=72\,739\,560$ and $W=32\,768$. All four rows gave positive, negative, negative in that order. Each entry has an independent 512-tile audit.*

The first change fixes the device accesses discussed in Appendix A.2. For the second we changed the sample selection and repaired a diagnostic program (§C.3). The two last rows have the same source, radii, seeds, chunk limit and stopping rule. Both builds target the native architecture. They give us $3\times512$ pairs of reports we can put side by side. In all three cases even the serialized sample files agree byte for byte. The coordinate certificates agree as well. The seven full records in Appendix A.5 add a check on the bytes omitted from the samples. Agreement across architectures would of course be quite compatible with an error in the common algorithm.

## D.4. Why a negative used more memory than a positive

What do we need if we wish to print a route? Two bits tell us that some route exists. To find it again the implementation can save a forest of the joins it makes between tile groups. At the first crossing it knows the two collar sources and the join which united their components. It can now find its way back through this forest. It stops adding edges to it even if we have asked for a complete sweep.

At width $15\,787$ the first bridge appeared in column $26\,202$ of the grid, numbered from zero. By then we had kept $54\,719\,679$ stitch edges. The route we wanted used just $144+1+44=189$ of them. The middle edge is the bridge. The 190 visits to tile groups involve only 157 different tiles. We will come back to those numbers in a moment.

At $15\,788$ the process passed its 40 GiB resident-memory limit about 135 seconds into the run. This attempt gave no answer. We changed the order in which we asked for things. First do a full scan with the ordinary frontier, without storing the forest. If it reports a crossing, repeat the scan with path construction. Check that the two verdicts and both sets of saved sample bytes agree, and verify the full coordinate path independently. This way a negative never needs the forest. A late positive could still be too large to reconstruct in this manner.

We repeated $15\,787$ as a control. Detection alone took $160.190$ engine seconds. Repeating it with reconstruction took a further $189.702$ seconds. Peak sampled process-group RSS was $329$ MiB in the first pass and $10.44$ GiB in the second. The samples matched, and the certificate was identical to the one obtained before the change. At $15\,788$ detection took $160.191$ seconds and the observed peak was $329$ MiB. The scans used the same RTX 4090 host. These are observations of separate runs. The difference between the first two timers is not a measurement of a kernel.

Here are the first two edges. Call tile $(26\,186,311\,400)$ $A$, and the tile immediately above it $B$. The numbers following the tile letters are local group labels.
$$
 A(7) \ \mathop{\longrightarrow}^{5}\ B(3)
 \ \mathop{\longrightarrow}^{14}\ A(17).
$$
The numbers over the arrows are port numbers on the common horizontal strip, starting at one and counting from the left. That strip contains 133 primes in 15 ports. In $A$ the two ports lead to groups of 16 and three primes respectively. In $B$ both lead to the same group of 389 primes. In two steps we have left a tile and come back to it somewhere we could not get to while staying in its halo. This was one of the reasons for going to the trouble of defining a TileOp in the first place.

**What do we do with 157 tiles?** Take the union of their clipped halos, enumerate every Gaussian prime in it, and do an ordinary breadth-first search from all the inner-collar primes there. There are $369\,688$ distinct primes in this small piece of the annulus, 103 possible starts and 48 possible finishes. We independently reproduced the 10,333 points this way. We can speak of a shortest path in this union. A shorter one may exist elsewhere in the annulus.

The route in tile groups tells us where to look. It does not prescribe the route in primes. Once we have the halos we can freely use any edges we find inside their union, including shortcuts missed by the original tree. In particular, the coordinate path need not visit either of the two primes we used to name ports 5 and 14. In this example it visits neither. The files under `paper/evidence/release` reproduce both calculations.

There is now a rather good check on the qualification “in this union”. Start the backwards search of §6.7 at $T$, allowing the whole octant between the inner circle and radius $|T|$. We get from $(6\,703\,509,79\,718\,654)$ to the very same $T$ in $9\,092$ jumps. This saves $1\,240$ jumps. The new route visits 618 primes outside the 157 halos. Its *first* prime is already 101 units to the left of the nearest halo.

You may object that I let the second impala start somewhere else. Very well. Keep both endpoints.

The two routes have $7\,638$ primes in common, in the same order. Pick two of these primes, $X$ and $Y$ in Figure 58,
$$
(6\,707\,576,79\,730\,841)\quad\text{and}\quad
(6\,707\,227,79\,731\,368).
$$
It took the first impala 753 jumps to get from one to the other. The second did it in 177. We can simply cut out those 753 jumps and put in the 177. And all 43 primes on this shortcut which were outside the union fit in **one more tile**, $(26\,201,311\,449)$.

Add its halo and repeat the search. The number of available primes goes up from $369\,688$ to $371\,984$. The possible starts and finishes are unchanged. The minimum is now $9\,756$ jumps, exactly the $10\,332-753+177$ we have just constructed. So the 157 tiles were quite sufficient for the question we asked of them. If we had asked for the least possible number of jumps across the annulus, we would have got the wrong answer.

![Two walks to $T$, read upwards. At left, the five savings in jumps, starting with the two routes to the first common prime. In the middle, a shortcut of 177 jumps from $X$ to $Y$ replaces 753. At right, all 43 primes of the shortcut outside the union of the 157 halos. They lie in a single additional tile. The scale bars give distances in lattice units.](../figures/two-routes.svg){width=100%}


**Could I have saved one more jump?** Give me permission to write a number on each prime in the drawing. I promise to write zero at every possible start. On every jump in either direction the number may increase by at most one. Here are four entries from my two drawings.
\begin{center}
\begin{tabular}{@{}lrr@{}}
\hline
 & 157 halos & 158 halos\\
\hline
Our starting prime & 0 & 0\\
$X$ & $8\,154$ & $8\,154$\\
$Y$ & $8\,907$ & $8\,331$\\
$T$ & $10\,332$ & $9\,756$\\
\hline
\end{tabular}
\end{center}

I have written at least $10\,332$ on **every** possible finish in the first drawing and at least $9\,756$ on every finish in the second. Start at any of the 103 primes in the inner collar and stay in the drawing. After a hundred jumps you cannot be at a prime with a number larger than a hundred. This proves both lower bounds, subject to checking what I have written on the primes.

How did I get the numbers? Write down the level at which the breadth-first search first reaches the prime. On the second drawing, for example, stop after level $9\,755$. Write $9\,756$ on everything left over, even the primes we can never reach.

It proves two more. Subtract the number on $X$ from the one on $Y$. Even for the little piece we cut out and replaced, 753 and 177 were the best we could do on the respective pieces of land. To check all four bounds we made just two drawings. Appendix F.3 describes how to check that no prime has been left out.

Which number goes on the prime four units above $Y$? It is our very next stop on the original walk and on the one we made by replacing just the stretch from $X$ to $Y$. I have no choice. If I lose even one unit on a jump I can never make it up. I must write $8\,908$ on one drawing and $8\,332$ on the other. And if you can get to any of our remaining stops sooner, please do. I will lend you the rest of the walk.

## D.5. Putting the two computations on the same disk

Let $\pi_j(x)$ count ordinary primes up to $x$ congruent to $j$ modulo 4. How many Gaussian primes are there in one closed octant through squared radius $x$? We have $1+i$ for $x\ge2$, one off-axis prime for each ordinary prime $1\bmod4$ through $x$, and one axis prime for each ordinary prime $3\bmod4$ through $\lfloor\sqrt{x}\rfloor$. The uniqueness up to symmetry in the sum of two squares is important here. Thus
$$
G(x)={\bf 1}_{x\ge2}+\pi_1(x)+\pi_3(\lfloor\sqrt{x}\rfloor).
$$

At the farthest point reported in §6.9 the squared radius is $N=7\,969\,636\,944\,389$. The last integer norm at most one jump farther out is
$$
L=N+32+\lfloor\sqrt{128N}\rfloor=7\,969\,668\,883\,637.
$$
The two counts in `paper/evidence/k32-coverage/` give $G(L)=138\,994\,584\,349$. This is **one short** of the number Tsuchimura reports generating.

How do you tell when to stop a sweep in order of increasing radius? Read the next prime. In this case it is
$$
(966\,419,2\,652\,490),\qquad
966\,419^2+2\,652\,490^2=L+24.
$$
Including it gives exactly the published $138\,994\,584\,350$. This is consistent with stopping at the first such prime. We do not have a trace of the original run.

Our static calculation goes all the way out to the next integer radius. The same count gives
$$
\begin{aligned}
G(2\,823\,061^2)&=1+138\,994\,558\,173+102\,566\\
                 &=138\,994\,660\,740.
\end{aligned}
$$
Subtract the 634 primes left to the prefix calculation and we get the $138\,994\,660\,106$ primes in the GPU scan. Keep them and compare with the historical count and we get the extra $76\,390$.

**Why just one mark?** Freeze the collar of §6.9, including its width $\sqrt{32}$. Shorten the jumps. At squared lengths 20 through 25 there are two components, with 20 and 39 primes. In the first, $a\le27$. In the second, $a\ge32$. At 26 there is exactly one way across,
$$
(27,98)\longleftrightarrow(32,97).
$$
To see why, look in the two columns. We have $b=98,100$ in the first and $b=97$ in the second. No other pair of columns can come close enough. The angular walk of §6.9 already works at 26. At 32 all the primes on this walk are in the halo of tile $(0,0)$ and in no other halo. So one local group gets the inner mark and nobody else gets one.

**An experiment before counting.** At outer radii 478, 768, $2\,048$ and $8\,192$ we checked the whole census against a direct search in the truncated disk. There are just 501 tiles between these four controls. The shell from 101 to 768 has $23\,586$ primes. We could get to $23\,585$. Include the small disk and the two numbers become $24\,220$ and $24\,219$. The missing one is $(0,563)$. Its closest prime neighbour is $(3,568)$, at squared distance 34. With $K=32$ we may start the impala at any of the 59 primes in the inner collar and still miss a prime on the axis.

**What the extra table costs.** For each of 128 group labels the table has a 32-bit count and a 64-bit maximum. We use the low 16 bits of the latter for two eight-bit coordinates relative to the owner's square. Four further 32-bit fields bring the size to $1\,552$ bytes per tile, in addition to the usual 256. The table is temporary. The quantities that survive the column are attached to the current groups as in §4.5. When a source group retires we include its count and maximum once. The extra work includes a device pass, transfers and a separate host reduction. The ordinary answer to the annular question is computed as before.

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

*Table D.2. The same disk on the same RTX 4090. The indented timers are inside the second row. Both builds collect samples, with the same seed in each column. The complete sequence in the first row preceded the sequence in the second.*

The engine clock starts on entering `main`. It includes writing the samples and, in the second build, the census. It stops before writing the profile. Timing the whole program from outside instead gives medians of $510.669$ and $563.186$ seconds. The first external timer also covers the memory monitor and GNU `time`. The second wraps the child directly. Neither clock includes compilation or the separate checks. Both programs used 244 batches. With the extra table we fit $16\,642$ tiles in a device slab in place of $16\,785$ and used $2\,936$ slabs in place of $2\,923$. The $10.3\%$ increase in median engine time includes all these changes.

In this experiment $47\,772\,405$ reports at 256 bytes each give $12\,229\,735\,680$ bytes. Include $1\,552$ extra bytes apiece and the total is $86\,372\,508\,240$ bytes, over seven times as much. We count the report arrays copied back to the host, excluding job descriptions, samples, other transfers and temporary storage. In both cases the denominator in §6.9 counts each prime in the shell exactly once. We could hardly hope to reconstruct their coordinates from the reports. We have paid for the answers to two very particular questions.

Where did the time go? Most of the extra time I can identify is in joining the counts on the CPU. The two stage timers do not by themselves account for the change in elapsed time.

All eight scans finished without an overflow or a crossing. Within each column the two files of 512 ordinary tile reports agree byte for byte. We also rebuilt the weights on each of the sampled tiles independently. All four censuses returned both numbers in §6.9. The sample check alone would still miss a wrong count in an unexamined group.


**How can we check the other tiles?** Dispense with the tiles.

The second program takes the whole disk. Leave zero out. In the octant I can make my first jump to $(1,1)$, $(0,3)$, $(1,2)$, $(2,3)$, $(1,4)$ or $(2,5)$. All five alternatives are within one jump of $(1,1)$. We can label just that prime and check that all six get the same label. It divides the octant into 64 vertical strips of approximately equal numbers of lattice points. Within a strip it visits one column at a time. A displacement of six columns is already too much. If we move across by one, two, three, four or five columns, the vertical allowances are respectively five, five, four, four and two units. This gives a very small table with which to try all the jumps. It works at a cut between strips as well. There are no shared primes to count twice.

This time there is no witness table for primality either. Every composite norm in the disk has a prime divisor at most $2\,823\,061$. Sieve with them all. We handle the small norms separately so as to keep the primes divisible by themselves. On the axis we use the ordinary primes congruent to $3\bmod4$.

There is one detail of the implementation I like. All along, in addition to the number of primes, we have been keeping the sum of their norms. We can do this for each component. In the little disk of radius 768 the two sums are $6\,825\,391\,969$ and $6\,825\,075\,000$, over all primes and over the reachable ones. We know that we are missing exactly one prime. Subtract. We have just worked out its norm, $316\,969 = 563^2$. This is how one can find the prime on the axis without having to save a list of $24\,220$ primes.

Here is what the same operation gives at $2\,823\,061$.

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

I can get the first sum a different way, without generating a single Gaussian prime. Write $r$ for the disk radius and use the same correspondence as for $G$. This time add up
$$
  2+
  \sum_{\substack{p\le r\\p\equiv3\bmod4}}p^2+
  \sum_{\substack{p\le r^2\\p\equiv1\bmod4}}p ,
$$
where $p$ runs over ordinary primes. The three summands are $2$, $258\,648\,791\,262\,404\,182$ and $543\,839\,588\,600\,290\,423\,970\,229$. This checks the entire population in aggregate. I know of no corresponding sum over ordinary primes which will give me the second row. We have to try the jumps.

The CPU run visited $3\,129\,685\,838\,517$ lattice points and counted $283\,113\,108\,247$ undirected edges between distinct primes. All six primes one jump from zero belonged to the same component. Its farthest prime agreed with §6.9. The largest norm in it was $7\,969\,636\,944\,389$. The outer collar begins at $7\,969\,641\,470\,464$. Thus even a first jump out of the disk is impossible.

The run took $7\,720.54$ seconds with four workers on an Apple M4 Pro shared with other computations. Joining the saved cuts a second time took $12.35$ seconds and gave a byte-for-byte identical result. The second scan and the sum over rational primes are recorded in `verification/whole32/evidence/`.

We can also afford to keep all the cuts in memory at once. A separate reader finds $27\,782\,059$ jumps between strips, connecting $5\,781\,567$ different pairs of local labels. Starting at the label of $1+i$, breadth-first search visits $4\,101\,836$ of the $7\,827\,962$ labels on the cuts. Add up their weights. We get the second row of the table and the same last prime. This check in turn depends on the work inside the strips.

## D.6. A sixtieth starting prime

I had a program which counted at $\sqrt{32}$. What would I have to change to count at $\sqrt{34}$?

Let us go up by one first. There is no jump of squared length 33. A sum of two squares divisible by three is divisible by nine. There is, however, one extra prime on the inner collar at radius 101,
$$
(28,103),\qquad 28^2+103^2=11\,393.
$$
It was there all along. At $K=32$ the collar ended at squared radius $11\,375$ and we could already get to this prime from $(27,100)$ in one jump. It follows that the set reached from the inner collar stays exactly the same at 33, wherever we put the outer circle. A crossing could still depend on where the *outer* collar begins.

At 34 the inner collar ends at $11\,412$. We still have just the 60. They belong to one local group in the very first tile. We can get to all of them, and to all 634 primes below radius 101, by going strictly outwards from zero with $K=26$. This time there really are new jumps. We can get to $563i$ from $3+568i$. At radius 768 we now get to every prime. At radius $2\,048$ we get to all but one, $(632,1\,837)$. It has no neighbour even in the whole plane for $K\le39$.

**Where to put the other circle?** Take $E$ in §6.13. I am going to use Tinsman's point to decide which job to submit. If we have got to $E$, the outer circle must be strictly more than one jump beyond it for the answer to be negative. The calculation of Appendix D.5 now gives
$$
\begin{aligned}
N&=|E|^2=589\,977\,476\,476\,321,\\
L&=N+34+\lfloor\sqrt{136N}\rfloor=589\,977\,759\,737\,606.
\end{aligned}
$$
Take $R=24\,289\,458$. Here are the three populations, counting every prime in the octant once, including the ones we cannot get to.

\begin{center}
\small
\begin{tabular}{@{}lrr@{}}
\hline
Through squared radius & Primes & Added since previous row\\
\hline
$N$      & $8\,944\,822\,606\,178$ & \\
$L$      & $8\,944\,826\,770\,470$ & $4\,164\,292$\\
$R^2$    & $8\,944\,826\,920\,731$ & $150\,261$\\
\hline
\end{tabular}
\end{center}

The first of the last $150\,261$ is $(7\,207\,575,23\,195\,444)$. Its norm is $L+155$. Of the intervening integers just 38 are $1\bmod4$. All 38 have proper divisors, the largest least divisor being $403\,901$. The whole interval lies strictly between two successive squares. The code in `paper/evidence/k32-coverage/` counts the three disks in two ways and sieves the two differences directly.

**How much will fit in a word?** Take away the restriction on the size of the disk in the little program of Appendix D.5. Please tell me which of these two primes is farther from zero.
$$
X=(262\,199,16\,775\,166),\qquad Y=(262\,200,16\,775\,167).
$$
I have increased both coordinates by one. I would like to think I could do this without a GPU.

The program would have picked $X$.

The top 48 bits of my 64-bit word were for the squared distance. I needed the remaining 16 bits for the coordinates within the tile. Now
$$
|X|^2=2^{48}-34\,067\,499,\qquad |Y|^2=2^{48}+7\,233.
$$
So I would have been comparing the first number with $7\,233$. Can I have two more bits?

I can. Every prime in the annulus has norm $1\bmod4$. I have been dragging the same two bits `01` along from the first prime to the last. Check them, leave them out and put them back when decoding. This gives us room for every norm up to $R^2$.

These two primes really do occur in the same group. There are 126 lattice points at most one jump from either. The other 124 have composite norms. Both primes lie in the common strip of tiles $(1\,024,65\,527)$ and $(1\,024,65\,528)$. Both belong to the lower square. There are 114 primes in the strip making 13 ports. Port three, counting from one, is precisely our pair. The group containing this port has weight two below and zero above. We get to use this example to test the decoding and the ownership convention at the same time. This particular pair is quite safe from the impala. It has no way in.[^carry-example]

![Above, the whole common strip with port three in green. At left, all 126 sites within one jump of $X$ or $Y$ at $K=34$. At right, the larger value in each row is highlighted. Only the lower tile supplies the word at the bottom.](../figures/carry.svg){width=100%}

**What did the program say?** At radii $478$, $768$, $2\,048$, $8\,192$ and $11\,319$ we ran the calculation twice, once allowing the GPU to get ahead while the CPU joined the reports, once making it wait. The counts were the same. A direct search on the primes of the five disks agreed. The numbers of primes we could not reach, without leaving the respective disks, were $0,0,1,219$ and $605$. We also gave the GPU the two tiles in the last picture and the two of §6.13. The reported groups, counts and maxima agreed with the independent calculations.

I then asked for the whole disk of radius $24\,289\,458$.

One RTX 4090, $3\,535\,361\,206$ tiles, $32\,833.432$ seconds. One group meeting the inner collar. The farthest prime was $E$. As for the number we could get to, the program gave
$$
  6\,712\,781\,529\,806+634=6\,712\,781\,530\,440.
$$

How much of the difference between this number and the last line of our table can we put down to having gone past $E$? We counted $4\,314\,553$ primes past $E$. On this result we had already missed $2\,232\,041\,075\,738$ by the time we got to it.

I give the second answer as a measurement. This is where I have to stop the comparison with §6.9. At 32 I could count the whole component twice, the second time without tiles. At 34 I have a separate walk to $E$ and a separate calculation of an upper bound on the reach (§§6.15–6.16). Both could be perfectly correct if I had lost a million primes from the count.

The device clocks of §6.9 give $4\,863.806$ seconds for the sieve and $11\,837.903$ for the tests on the survivors. Their sum is $50.87\%$ of the elapsed time. The CPU was joining reports during this interval.[^census34]

[^census34]: The records in `paper/evidence/source34/` identify the build at `fffa720`. I used the extra table and ran the two stages concurrently. A separate program reconstructs the grid and 512 sampled reports, including their weights. The two warnings on the annulus check concern missing candidate and prime distributions. The census status `DIAGNOSTIC_NON_CLAIM` is retained. See `Disk34.missed` in Appendix F for the conditional calculation.

## D.7. Can I just take the best of the 64 answers?

For §6.11 we repeated the whole $K=40$ experiment of §6.3 by the direct method of §6.6. No CUDA tile record was used. The radii were $855\,000\,001$ and $855\,262\,145$. The $604\,761\,663$ columns in the folded octant were divided into 64 consecutive pieces, differing in length by at most one column. Two machines with EPYC 9575F processors ran 28 and 8 pieces respectively, an EPYC 7B12 ran 27 and a Mac ran one. At most three were working on these pieces at any one time. The sum of the 64 elapsed times is 24.53 hours. The sum of their process times is 605.01 CPU hours. From the earliest recorded start to the last finish took 9 hours 42 minutes. These figures exclude the joins after the 64 reports and the three repetitions below.

The direct search inspected $176\,060\,727\,311\,663$ lattice sites. After the tests of §6.6 it retained $5\,449\,751\,079\,571$ vertices and joined $11\,087\,114\,382\,738$ unordered pairs. The greatest squared distance connected to the inner collar was $731\,380\,735\,381\,615\,493$, at $J$. We are still giving the impala the benefit of every doubtful prime. For a positive answer we have to go back and find a walk on genuine primes.

**An independent way to do the joins.** At a cut just before column $c$ take columns $c-6$ to $c-1$ on the left and $c$ to $c+5$ on the right. Each piece reports its sites in the two strips at its ends, grouped according to connectivity anywhere in the piece. For each group we know whether its component meets the inner collar and the coordinates of its farthest member. At equal distances we choose the same representative at both ends. We also keep the best inner-connected point of the piece, even if its group has disappeared.

Now try to find a group which occurs at both ends of one piece. In these 64 reports there is none. If there were one, we would find the same representative on both lists. This tells us something quite useful about **all** the walks. A walk may go backwards and forwards across one cut. But to cross a different cut it would have to get from one end of an intervening piece to the other.

Thus we may deal with the 63 cuts separately. For each one, regenerate the sites in the twelve columns, insert every permitted jump across the cut, propagate the marks between the groups on the two sides and look at the maxima of the groups reached. Remember that the maximum may be a long way from the twelve columns. Take the best of the original 64 answers and these 63 additional ones. The file `cuts.py` repeats the ordinary ordered join and, with `--python`, this alternative calculation. There were $6\,809\,658$ sites on these strips, in $1\,147\,330$ groups. Of the $3\,319\,251$ edges across the cuts, $797\,934$ joined groups which were still separate. When we had finished, the best answer **in each one of the 64 pieces** had stayed exactly where it was.

What did we buy with three million edges?

**A trip to the neighbour's farm.** Restrict your question to components touching the strips at a particular cut. A component can go as far from the cut as it likes. We shall measure how far out we can get on such a component from an inner mark. At 26 of the cuts the answer improves.

Take the cut between pieces 47 and 48, just before column $c=453\,571\,247$. Give the impala a budget of zero, one, two, or ten trips across the fence. The seven groups with an inner mark on the left and the one on the right cost us nothing. For one trip we may add all their neighbours. Repeat. In the last column below we give $\lfloor w_X\rfloor$ as in §6.11, where $X$ is the farthest point reached in these groups.
$$
\begin{array}{r r c r}
\text{Budget}&\text{Groups}&X&\lfloor w_X\rfloor\\
0&8&(453\,583\,638,724\,835\,065)&57\,891\\
1&218&(453\,555\,833,724\,903\,880)&101\,478\\
2&604&(453\,587\,839,724\,926\,140)&137\,325\\
10&1\,978&(453\,587\,839,724\,926\,140)&137\,325
\end{array}
$$
The group in the third line has 475 points in the six columns on the right. It has 64 neighbouring groups on the left. Not one of them has an inner mark. So we need at least two trips even if I let you start on either side.

![At left, one walk from the starting collar to the best point in the third line, drawn at the same scale in both directions. At right, the two jumps across the fence. On each grid the first column of piece 48 is numbered zero.](../figures/farms.svg){width=100%}

And on actual primes? Start at $(453\,571\,316,724\,774\,495)$. Jump $25\,789$ takes us from column $c+2$ to $c-4$. Jump $132\,077$ brings us back from $c-3$ to $c+2$. On jump $170\,698$ we reach the prime in the third line, staying in a ring of width $137\,325$. To gain $79\,434$ units the impala spent $106\,288$ landings on the neighbour's farm.

Run `change_farms.py` to check the reports and the walk. Exchange jumps two and three. Same destination after three jumps. Now try dividing the norm of the second landing by 29.

**Can we get round the missing jump?** All of $P,A,T,U,V,D$ are in the last piece. I can afford to repeat the following calculation twice if you let me start at column $595\,312\,262$.

1. Forbid the jump between $P$ and $A$ in both directions. One edge fewer, one extra component. The last piece now gives $U$.
2. Put the jump back. Skip $T,U,V$ only when comparing distances. We get $D$.

What can the first 63 pieces contribute? Before joining across the last cut we have $132\,427$ contact sites in $22\,560$ groups. Even the best reached group here gives a width under $18\,154$. A visit to the neighbour cannot help in any of the three calculations. The unrestricted answer remains $J$.

Can we predict the effect of the deletion? At the 274 positions in Figure 29 even the weaker test leaves precisely the five primes. The four beyond $P$ are outside the starting collar. Every excursion to them en route elsewhere starts and ends at $P$ and can be erased. Thus removing the jump loses $T$. We can get to $U$ avoiding $P$. The bound $D$ on everything except $T,U,V$ now gives us the answer $U$ without the first repetition.

**One more run.** Have piece 10 skip $J,L$ when comparing distances. The new answer is $H$. The contact lists, including group maxima, are byte for byte the same. All 63 other local answers and every reached group at a cut fall short of $H$.

See `edge_replay.py` and `except_two.py` in `verification/direct-annulus/`. We supply all 64 sets of contacts. For the interiors we still need the searches (Appendix F).

[^carry-example]: See `verification/source32/wrap/` for the two 64-bit words in each layout, the divisors and both ways of ordering the groups. The smaller disk used the original layout within its range.

[^additional-results-data]: See `paper/evidence/records.json`, `runs.csv` and the replay instructions in that directory. The December scans are tabulated separately so that the historical timings, checks and missing fields can still be read as recorded.
