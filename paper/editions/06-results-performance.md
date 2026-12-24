# 6. Results and performance

Where should we look for a moat? If we can cross an annulus, the natural thing to do is to try another farther out. But suppose we have already gone past the moat?

In our search of May 2026 we tried, among others, four annuli of width $262\,144$ with jumps of at most $\sqrt{40}$. Here are the detector readings in order of increasing radius.

$$
\begin{array}{lrrrr}
\text{Inner radius}&850\,000\,000&855\,000\,001&860\,000\,000&870\,000\,000\\
\text{Crossing reported}&\text{Yes}&\text{No}&\text{Yes}&\text{No}
\end{array}
$$

We have no checked walk for either positive. The May code predates the December repairs to concurrent updates of parent pointers and collar marks (§5.2). But suppose the detector was right.

**How could we cross the third annulus if we could not even get to it?**

We let the impala start at any prime in the inner collar of the third annulus. To get to any of them from zero it would first have to cross the second.

\begin{center}
\small
\setlength{\tabcolsep}{4pt}
\renewcommand{\arraystretch}{1.03}
\begin{tabular}{@{}>{\raggedright\arraybackslash}p{.207\linewidth}r>{\raggedright\arraybackslash}p{.55\linewidth}l@{}}
\toprule
\textbf{Calculation} & $K$ & \textbf{Results} & \textbf{Details}\\
\midrule
Original annular bounds & $36$ & $|z|<72\,772\,322$ for $z\in C_{36}(0)$. & §6.1.1\\
& $40$ & $|z|<855\,262\,145-\sqrt{40}$ for $z\in C_{40}(0)$. The December scan took 8.62 hours on an RTX 4090 and its host. & §6.1.3\\
\addlinespace
Inner radius $855\,000\,001$ & $40$ & Last crossing at width $208\,012$. None at $208\,013$. & §6.1.3\\
\addlinespace
\midrule
Tsuchimura’s censuses & $26,32$ & Both farthest primes and both octant counts recovered. At $K=32$ the scan took 9.4 minutes on an RTX 4090 and its host. The endpoint was known. & §6.2.1\\
\addlinespace
Tinsman’s certificates & & All six enclosing curves and $597\,684\,165$ jumps checked at $K=20,26,32,34,36,40$. & §6.2.2\\
\addlinespace
Our own walks & $26,32$ & Walks to both census endpoints. & §6.2.2\\
& $34,36$ & Our own walks and matching CPU upper bounds give both exact endpoints. & §6.2.2\\
\midrule
A disk in two pieces & $34$ & A one-way join finds the farthest prime but misses $667\,933\,670$ of $6\,712\,781\,530\,440$ primes. Two sweeps of about $5\frac14$ hours each. Local join after decompression in 6.47 seconds. & §6.3\\
\addlinespace
Report size & $32$ & $0.704$ bits per distinct prime for a crossing, $4.971$ for a census. & §6.4.1\\
& $40$ & At least $1.0108$ bits per prime. $688.6$ GB of reports. Host memory below $449$ MiB at every sample. & §6.4.1\\
\addlinespace
RTX 4090 and host & $32$ & Median engine time rose $10.3\%$ with the census. & §6.4.2\\
& $36$ & With a walk, a median increase of $27.1\%$ within pairs. & §6.4.2\\
\midrule
Inner radius $80\,000\,000$ & $36$ & Starts and components in one octant at $15\,778$ widths. One new prime joins two components at $6\,163$. & §6.5\\
& & At $15\,637$ we lose 152 starts. Compulsory jumps rise from zero to 792, reaching 811 at the last crossing. & §6.5\\
\addlinespace
An island & $36$ & $215\,967\,229$ primes in the full component, including its reflection. None reachable from zero. & §6.6\\
\bottomrule
\end{tabular}
\end{center}

## 6.1. Hunting for a moat

As the primes thinned out, would long walks become scarce everywhere at about the same radius? Or had we simply come to the first bad stretch for the component of zero? On the other side we might still walk a very long way, provided we could get to the first prime.

And what did we imagine a large component looked like? A tree? A tangle of paths branching off and joining up again? One long snake?

We had some reason to suspect our program. At $K=34$ Tsuchimura had put every prime reachable from zero strictly inside the circle of radius $24\,289\,452$. We took that very circle as our inner boundary. The detector reported a crossing. We doubled the width and got the same answer. We went on doubling, from 512 all the way to $131\,072$. [All nine answers](https://github.com/buildoak/gaussian-moat-cuda/blob/6c174b777d8b642745c9a7737d893031ad2b3f0c/reference/archive/campaign-ledgers/k34-deeper-static-annulus-2026-05-04.md#L29-L46) were positive.

At $K=36$, on the other hand, the answer changed as we moved the outer circle just eight units beyond Tsuchimura’s bound. It took us rather longer to appreciate how little this apparent agreement told us about the component of zero (§6.5.1).

A crossing may turn up in the first few seconds. To exclude one we have to read to the end. The longer a scan has run without finding a crossing, the more tempting it becomes to let it finish.

Finding where to put the circles took many trials. On 7 and 8 May 2026 alone we made 139 complete scans at $K=36$. The program reported a crossing 123 times. We published the results of our [six-unit search](https://github.com/buildoak/gaussian-moat-cuda/blob/6c174b777d8b642745c9a7737d893031ad2b3f0c/reference/archive/campaign-ledgers/k36-lowest-moat-refinement-20260508.md#L67-L95) and the [search at $\sqrt{40}$](https://github.com/buildoak/gaussian-moat-cuda/blob/6c174b777d8b642745c9a7737d893031ad2b3f0c/reference/archive/campaign-ledgers/k40-w524288-fine-and-855000001-audit-20260516.md#L228-L250) on GitHub that month.

### 6.1.1. The search at K = 36

If we start as far out as eighty million, we can hardly improve on Tsuchimura's bound. We therefore fixed the width at $32\,768$ and moved both circles.

We have lost a useful property. With the inner circle fixed we can always shorten a crossing of a wider annulus. We simply stop on first reaching the nearer outer collar. Move both circles and we may lose the very prime at which the walk began. We may cross two annuli and fail to cross one between them (§C.1).

\begin{center}
\small
\setlength{\tabcolsep}{6pt}
\renewcommand{\arraystretch}{1.16}
\begin{tabular}{@{}l r r c r@{}}
\hline
Date & Scan & Inner radius & Crossing reported & Engine seconds\\
\hline
7 May & 47 & $73\,000\,000$ & Yes & $318.858$\\
 & 48 & $72\,875\,000$ & No & $318.559$\\
 & 49 & $72\,625\,000$ & Yes & $317.065$\\
\hline
8 May & 30 & $72\,739\,432$ & Yes & $318.364$\\
 & 31 & $72\,739\,560$ & No & $318.397$\\
 & 32 & $72\,739\,496$ & Yes & $318.455$\\
\hline
\end{tabular}
\end{center}

*Table 6.1. Two sequences of three consecutive scans in the May search, in order of execution. Each used $K=36$, $W=32\,768$ and an RTX 4090. A positive entry here records the detector's answer. The search log supplies no coordinate path for these entries.*

This is the pattern the detector reported in the first three rows of Table 6.1. On 8 May we repeated these tests in reverse order. Approaching from below, we reduced the step from $8\,192$ to $1\,024$, then to $128$ and finally to $64$.

Scan 31 gave the smallest inner radius with a negative in the two logs. Moving back $64$ units in scan 32 gave a positive, leaving 63 integer positions untested (Figure 26).

![Six scans on 8 May 2026 in order of increasing inner radius. Both circles move together, keeping the width at $32\,768$. The first two answers differ. Below, each small tick marks one of the 63 intervening radii we did not test.](../figures/module6-k36-neighborhood.svg){width=100%}

**The upper bound.** In the December repetition of scan 31 on the RTX 4090 we combined all $28\,855\,587$ reports in $201\,008$ columns. No component met both collars. Here $C=6$, $2C<256$ and $32\,768>256\sqrt2+12$. Consider the first time a walk from zero reaches the outer collar. From its last entry into the annulus up to that point we should have a crossing. Subject to the conditions of §5.4, our negative answer rules this out (Theorem 14). For the component of zero we obtain
$$
\boxed{\quad C_{36}(0)\subset
\{z\in\mathbb Z[i]:|z|<72\,772\,322\}.\quad}
$$
The inequality is strict. We subtract six from $72\,772\,328$ because reaching the *beginning* of the outer collar would already contradict the negative. This brings the upper bound $7\,243\,460$ units inside Tsuchimura's.

**The cost of the search.** The 60 scans on 7 May and 79 on 8 May covered 134 distinct annuli. Apart from the first two calibration scans, all used width $32\,768$. We processed $3\,857\,673\,176$ reports in $42\,482.809$ engine seconds. Including the intervals between scans, the searches took 12 hours 51 minutes 8 seconds. The log records scan 31 after 2 hours 51 minutes 7 seconds on the second day. We made 48 more scans that day.

**Between scans 32 and 31.** We can fill the gap without 63 further scans. One walk of $36\,954$ jumps, shortened at either end as required, gives crossings at 48 of the missing positions. Each of the remaining 15 annuli contains the same narrower band. The independent CPU calculation of §D.4 excludes a crossing of that band. Thus, subject to this calculation, the answer changes as the inner radius goes from $72\,739\,544$ to $72\,739\,545$ (§D.4). At the first position we have a walk of $36\,912$ jumps. At the second there is no crossing. Farther out, at $73\,339\,843$, a checked walk of $30\,339$ jumps crosses at the very same width (§C.3).

This settles our first question. We may cross an annulus, fail to cross the next and cross another farther out. No walk from zero can reach that last annulus. We have found a barrier without having to find the first one.

### 6.1.2. The search at K = 40

From six to $\sqrt{40}$ is an increase of rather less than a third of a unit. On 4 May we tried the same width of $32\,768$, this time at an inner radius of **eight hundred million**. The detector reported a crossing in 4.27 seconds. At $860$ million it took 4.42 seconds.

At [a thousand million](https://github.com/buildoak/gaussian-moat-cuda/blob/50792fc3b787fbccdb4620ac77d7bad83f8a3432/reference/k38-k40-campaign-status-2026-05-04.md#L167-L181) we waited. An hour and seventeen minutes later the host had read all $396\,611\,825$ reports. The detector gave a negative.

We had a place to start. At width $32\,768$ the detector still gave a negative at $979\,500\,000$. At width $49\,152$ we got one at $940\,625\,000$. A wider annulus costs more to search. It pays if we can bring the inner circle in by more than the width we add.

On 11 May we tried $262\,144$. At $850$ million the [detector reported a crossing](https://github.com/buildoak/gaussian-moat-cuda/blob/6c174b777d8b642745c9a7737d893031ad2b3f0c/reference/archive/campaign-ledgers/k40-current-gate-campaign-20260509.md#L232-L264). At $860$ million we stopped after 45 minutes without an answer. On the next attempt the detector reported a crossing after seven hours and sixteen minutes, with over $89\%$ of the reports already read. At $870$ million it read the entire grid without reporting one.

At $855\,000\,000$ the [15 May scan](https://github.com/buildoak/gaussian-moat-cuda/blob/6c174b777d8b642745c9a7737d893031ad2b3f0c/reference/archive/campaign-ledgers/k40-wide-probes-20260515.md#L240-L265) timed out after eight hours. A prime in the narrow interval of §5.2 would have disqualified even a completed run. Moving both circles out by one unit left no prime in either boundary interval. On 16 May we [completed the scan](https://github.com/buildoak/gaussian-moat-cuda/blob/55a100be507a7c77b6ee119bfd12404c6d43f31e/reference/k40-w524288-fine-and-855000001-audit-20260516.md#L228-L250) in 9.15 hours. The detector gave a negative. Since the application required square $K$ for its boundary check, we overrode this check and made it separately. In December the application itself checked both intervals by integer arithmetic (§C.4).

We now had the four answers at the beginning of this section. A search by bisection in the *position* of the annulus could have missed the negative at $855\,000\,001$ altogether. On 18 May we were still trying to do better. Even at width $720\,896$ the detector reported a crossing at $840$ million after nearly twenty hours (§D.2).

### 6.1.3. Repeating the scans and checking the bounds

Here are four of the scans we repeated in December after the CUDA repairs. Only the second of the four annuli at the beginning of §6 occurs in Table 6.2.[^results-data]

\begin{center}
\small
\setlength{\tabcolsep}{4pt}
\renewcommand{\arraystretch}{1.2}
\begin{tabular}{@{}r r r r l r r@{}}
\hline
$K$ & $R_{\mathrm{in}}$ & $R_{\mathrm{out}}$ & $W$ & Crossing & Tiles & Seconds\\
\hline
36 & $80\,000\,000$ & $80\,015\,782$ & $15\,782$ & Yes [P] & $15\,444\,897$ & $205.276$\\
36 & $80\,000\,000$ & $80\,015\,790$ & $15\,790$ & No [S] & $15\,452\,696$ & $172.093$\\
36 & $72\,739\,560$ & $72\,772\,328$ & $32\,768$ & No [S] & $28\,855\,587$ & $319.006$\\
40 & $855\,000\,001$ & $855\,262\,145$ & $262\,144$ & No [S] & $2\,689\,814\,835$ & $31\,018.998$\\
\hline
\end{tabular}
\end{center}

*Table 6.2. December scans on an RTX 4090, revision `9380e08b`. Each covered the full octant with early exit disabled. The width is $W=R_{\mathrm{out}}-R_{\mathrm{in}}$. [S] indicates a complete negative with 512 independently checked tile reports. [P] has the same sample audit and a checked path. Engine times include producing the samples and the path where requested. They exclude the search for the radii and the independent checks.*

All four answers agreed with those of May. The host used every scheduled report, no overflow was recorded and the integer boundary check passed without an override.

**The upper bound.** In December the host consumed all $2\,689\,814\,835$ reports in $2\,362\,351$ columns, again without finding a crossing. The width $262\,144$ exceeds the diagonal of a tile by more than two jumps. Any walk from zero reaching the inner edge of the outer collar would supply a crossing. Under the conditions of §5.4, Theorem 14 therefore allows us to subtract one jump length from the outer radius. Thus
$$
\boxed{\quad |z|<855\,262\,145-\sqrt{40}\qquad (z\in C_{40}(0)).\quad}
$$
Tinsman's search from $1+i$ places the farthest reachable prime at approximately $834\,831\,720$ (§2.6).

**The size of the calculation.** The grid had about 93 times as many tiles as in the six-unit bound. Multiplying the area of the annular octant by the estimated density $2/(\pi\log R)$ at the mean radius $R=855\,131\,073$ (§1.4) gives
$$
 \frac{R_{\mathrm{out}}^2-R_{\mathrm{in}}^2}{4\log R}
 \simeq 5.45\times10^{12}
$$
distinct Gaussian primes. The scan in Table 6.2 took **8.62 hours** on one RTX 4090 and its host CPU. Compared with May, the engine time fell by $1\,913$ seconds and the time spent joining reports by $1\,689$ seconds, to the nearest second. Both the program and the host had changed (§D.1). In the comparison on one machine all three $K=36$ scans took longer after the CUDA corrections (§D.3).

Repeating all three $K=36$ scans of Table 6.2 on an A100 gave the same answers as on the RTX 4090. Even the three sample files and the path agreed byte for byte. Both machines, however, used the same algorithm.

For an independent check we gave a CPU program just the two radii and jump limit for each negative in Table 6.2. It joins individual sites across the whole octant. Here **we can let some composites through**. Every crossing on primes would still be a crossing in the larger graph.

On the axis we take ordinary primes congruent to 3 modulo 4. Off the axis we discard even norms and multiples of primes up to $4\,096$. All prime norms here are larger. We keep the survivors $n$ satisfying $2^{n-1}\equiv1\pmod n$. By Fermat's little theorem every prime survives.

The CPU found no crossing in any of the three annuli. At $K=40$ it retained $5\,449\,751\,079\,571$ sites, an upper bound on the number of primes in the annular octant. These independent checks still depend on correct execution.

At $K=40$ the greatest radius reached in this enlarged graph lets us bring the outer circle in from $855\,262\,145$ to $855\,208\,014$ and still exclude a crossing. This sharpens the upper bound to $|z|<855\,208\,014-\sqrt{40}$. Move the outer circle in by one more unit and a walk of $307\,611$ jumps gets across. Appendix D.4 gives the walks, their Lean checks and the deductions from the recorded maxima.

At this inner radius we can therefore cross at width $208\,012$, and cannot at $208\,013$, subject to the computed maximum. Locating this change of answer is a different experiment from timing the scan at width $262\,144$.

## 6.2. Recovering known endpoints and component sizes

Once we have ruled out escape from a disk, a search inside it tells us how far we can get from zero and how many primes we can reach. At $K=26$ and $32$ we can compare both answers with those of [Tsuchimura (§4)](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf#page=10) and [Tinsman (§4)](https://doi.org/10.20944/preprints202612.0779.v1).

### 6.2.1. Counting from zero

Take $K=32$. We used Tsuchimura’s endpoint to choose $2\,823\,061$, the first integer radius more than one jump beyond it. With the inner circle at 101 the complete scan found no crossing. A walk escaping from the disk would have to supply one.

Can we reach every prime we allowed ourselves to start from? In our octant $0\le a\le b$ a direct search from zero reaches all 634 primes strictly inside the inner circle and all 59 in the inner collar (§D.5). For this particular collar we have earned the right to start at any of its primes.

Fold a walk from zero into the octant. If it ends in the annulus its *last* entry lands on one of the 59 primes. Thus we need only count the primes in the annular components meeting the inner collar, add 634 and find the largest norm in these components. Throughout we exclude zero from the count.

**Counting a prime once.** Several tiles may use the same prime to find their connections. Only one may count it. Assign each prime $(a,b)$ to the tile
$$
 \left(\left\lfloor a/256\right\rfloor,\left\lfloor b/256\right\rfloor\right).
$$

Take $P=(256,261)$, of prime norm $133\,657$. It lies on a grid line, five units above $(256,256)$. At $K=32$ the halo margin is five. All four tiles in Figure 63 see $P$. Only tile $(1,1)$ can express its position relative to the lower left corner in two unsigned bytes, as $(0,5)$.

![The four halos containing $P$. The dashed lines mark the margins. Tile $(0,1)$ misses ownership by one unit in the first coordinate. The owner can encode both offsets in the range 0 to 255.](../figures/ownership.svg){width=100%}

Tile $(1,0)$ meets the octant only at the composite corner $(256,256)$ and owns no primes. Yet $P$ lies in its top and left strips. The two ports containing it must bear the same group label.

We record how many primes the tile owns, including those in groups without a label. For each retained group we give the number of these primes in the group and the farthest of them, if any. Joining distinct groups adds the counts and keeps the larger maximum. A second connection changes neither. We keep this information with the frontier, since an unmarked group may become reachable later. A group with an inner mark contributes even if it has no port.

All 59 starting primes belonged to one group after the joins. We counted $103\,711\,267\,960$ primes in it. Adding the 634 gives $103\,711\,268\,594$. At $K=26$ the same argument works with a slightly larger inner circle, 52 starts and 644 primes to add (§D.5).

\begin{center}
\small
\setlength{\tabcolsep}{6pt}
\renewcommand{\arraystretch}{1.16}
\begin{tabular}{@{}rrrrr@{}}
\hline
$K$ & Inner radius & Outer radius & Farthest prime & Reachable primes\\
\hline
$26$ & $102$ & $1\,015\,645$ & $(376\,039,943\,460)$ & $14\,542\,615\,005$\\
$32$ & $101$ & $2\,823\,061$ & $(1\,879\,505,2\,106\,442)$ & $103\,711\,268\,594$\\
\hline
\end{tabular}
\end{center}

*Table 6.3. The two censuses on a Tesla T4. The counts agree with both earlier calculations. To compare the farthest primes, interchange the two coordinates in §2.*

For a separate check we followed the connections from $1+i$ on the CPU in the whole disk, without using the GPU reports. We divided the disk into eight vertical strips at $K=26$ and 64 at $K=32$. Both searches recovered the count and the farthest prime.

**A difference of $76\,390$ primes.** The counts of reachable primes agree exactly. At $K=32$ Tsuchimura reports generating $138\,994\,584\,350$ primes. Counting to the edge of our disk gives $138\,994\,660\,740$. Where did we find the extra ones?

Imagine that we generate the primes in order of increasing distance. At the first prime more than one jump beyond the farthest reachable prime we can stop. Its norm is 24 above the last integer norm within jumping distance. If we include that first prime, we get Tsuchimura’s number exactly. Our grid, on the other hand, runs to an integer radius fixed in advance. The remaining fraction of a unit accounts for all $76\,390$. This reconstructs a possible stopping rule from the counts. We have no record of his last iteration.

**Three calculations of the same count.** Tsuchimura’s parallel calculation at $K=32$ took about 80 hours on 38 Pentium III processors (§2.4). [Tinsman (§4)](https://doi.org/10.20944/preprints202612.0779.v1) reports 22.7 minutes for his sweep of 149 slabs on an RTX 5070 Ti and a Ryzen 7 9800X3D.

We repeated the census of Table 6.3 at $K=32$ on an RTX 4090 and an Intel Core i9-13900KF. Timed from outside the program, the scan took $563.186$ seconds, or 9.4 minutes, the median of three runs after a warm-up. The ratio of Tsuchimura’s elapsed time to ours is **about 500 to one**.

We knew where to stop. The time quoted excludes compilation, the separate search from zero to the inner collar and independent verification. The machines, programs and stopping rules differ. To measure the effect of changing the join alone we would have to keep the rest of the calculation and the hardware fixed.

For comparisons on the same machine we use the engine clock (§6.4.2, Table D.6). Its median was $563.102$ seconds. The GPU worked on $138\,994\,660\,106$ distinct primes in the annulus, excluding the 634 strictly inside radius 101.

<!-- insert D.5 -->

<!-- insert F.3 -->

### 6.2.2. Tinsman’s certificates and our independent searches

**Checking Tinsman’s certificates.** We wrote separate programs to check the walks and the enclosing curves in [Tinsman’s original deposit](https://doi.org/10.5281/zenodo.24600452) at $K=20,26,32,34,36,40$ (§2.6). The walks took us through $597\,684\,165$ jumps. Of all the possible jumps out of his regions, just eight pairs of sites survived our preliminary tests. By factoring the norms of just four sites we could exclude all eight jumps.[^escape] All six walks and all six curves passed.

[^escape]: At $K=26$, in Tinsman’s order of coordinates, try $(968433,270458)$ to $(968430,270461)$. The jump has squared length 18. The landing is prime. The difficulty is with the take-off. Its norm is $1\,011\,010\,005\,253=710\,989\cdot1\,421\,977$. See the independent programs in `verification/compare-paths` and `verification/compare-curves`.

**Our own walks to four endpoints.** We took four published destinations and searched for routes to them on the CPU. We used no part of the published walks. As a check we read the displacements back in order, tested the primes independently and required the walk to finish at the stated point.

\begin{center}
\small
\setlength{\tabcolsep}{9pt}
\renewcommand{\arraystretch}{1.16}
\begin{tabular}{@{}rlr@{}}
\hline
$K$ & Destination & Jumps from $1+i$\\
\hline
$26$ & $(376\,039,943\,460)$ & $667\,792$\\
$32$ & $(1\,879\,505,2\,106\,442)$ & $1\,745\,300$\\
$34$ & $(3\,587\,889,24\,023\,000)$ & $10\,489\,765$\\
$36$ & $(33\,129\,139,58\,086\,090)$ & $29\,341\,098$\\
\hline
\end{tabular}
\end{center}

*Table 6.4. Four walks of ours. The files at $K=26$ and $32$ begin at zero. We have omitted the first jump to $1+i$ in each. None of the lengths is claimed to be minimal.*

**Matching upper bounds without tile reports.** At $K=34$ and $36$ we can prove that the walks go as far as possible by searching just a narrow band near the destination.

Draw an annulus with its outer collar just beyond the proposed destination. The separate CPU calculation of §5.4 gives every site of the enlarged inner collar a free start. If it cannot reach the outer collar, a walk from zero cannot escape from the disk. For any point in the annulus reached from zero, look back to the last entry. We allowed that entry as a start. Consequently the largest norm we find from *any* free start bounds the norm of every point reachable from zero, provided the maximum is at least the squared inner radius.

At $K=34$ we used a width of $262\,144$. The largest norm was $589\,977\,476\,476\,321$. This is the norm of the prime in Table 6.4. We had given ourselves a head start of over 24 million units and got no farther.

At $K=36$ we tried the same width. **We got across.** One might suspect a composite amongst the extra landings. We found a walk of $280\,809$ jumps entirely on primes. It begins near radius $66\,607\,390$. Who said we could reach its first prime from zero?

Keep the outer radius at $66\,869\,534$. Move the inner circle *inwards*, to $66\,269\,534$. Now we have to earn the right to start on the old circle. With this width of $600\,000$ even the enlarged graph gave no crossing. Its largest norm from the inner collar was $4\,471\,533\,702\,369\,421$, exactly that of the last prime in Table 6.4.

At $K=34$ and $36$ our own walks and the CPU bounds agree exactly. Tinsman told us where to look. At $K=34$ the Tile Operator census also recovers the endpoint (§6.3). At $K=40$ we checked both of Tinsman’s certificates. Our own annular search (§6.1) gave a looser upper bound.

<!-- insert D.4 -->

## 6.3. The K = 34 census on two GPUs

Knowing how far we can get tells us surprisingly little about the shape of the component. At $K=34$ we got the farthest prime right before the second machine had told us anything at all. To find the last seven primes in the count we had to follow fourteen edges in the graph formed by joining the two summaries at the cut.

### 6.3.1. Joining the two frontiers

At $K=34$ we have a walk and an upper bound. This time we should like to know how many Gaussian primes we can reach. Put the outer circle at $24\,289\,458$, as in the calculation of the bound. Start at radius 101 as in the second census.

Does the argument for starting there still work? We can still reach all 59 starting primes of the previous calculation. With the slightly longer jump the inner collar contains one more, $(28,103)$. From $(27,100)$ on the old list it takes one jump of squared length $1^2+3^2=10$ to reach it. We can therefore start from all 60.

Cut the grid along the vertical line
$$
a=21\,169\times256=5\,419\,264.
$$
One machine now works from the axis to the cut. A second works from the far end of the grid back to the cut. We give each a GeForce RTX 4090. The jobs on either side can be completed without waiting for a single result from the other.

When the two machines finish we have two frontiers. Each tells us which ports at the cut are already connected on its side, how many primes the group owns, the farthest of those primes, and which collars it meets. We match the $1\,329\,392$ ports by position.

Only one group on the left at the cut has an inner mark. Without even looking at the right side we find that this group already contains $(3\,587\,889,24\,023\,000)$. We have the correct farthest prime.

Take all the groups on the right joined directly to this one group on the left. Add their counts to its own and include the 634 primes strictly inside the inner circle.

$$
\begin{array}{lr}
\text{One passage from left to right} &6\,712\,113\,596\,770\\
\text{All connections at the cut} &6\,712\,781\,530\,440\\
\hline
\text{Primes missed} &667\,933\,670
\end{array}
$$

Of the missing primes $632\,553\,411$ are on the *left*. We have to come back for them.

Make a graph with one vertex for each group at the cut and an edge for each matched port. Measure distance in this graph from the one group with the inner mark. At distance 13 we still have seven primes to account for. We find them all in one group on the left at distance 14. The two machines sent their results once each. All fourteen changes of side took place in the calculation on these two lists.

### 6.3.2. A compulsory detour across the cut

Take one of the last seven, $A=(5\,419\,252,23\,373\,703)$, and a prime $B=(5\,419\,257,23\,373\,682)$ in a group at distance 12. Both are on the left. How far to the right of the cut need we go to get from one to the other?

![A walk at $K=34$. Subtract $(5\,419\,264,23\,373\,690)$ to obtain the coordinates shown. The cut is $x=0$. Only the primes on the walk are plotted. The three rings mark primes which every walk from $A$ to $B$ must visit.](../figures/detour.svg){width=100%}

Figure 78 takes us 13 units beyond the cut, to $G$. Let us try to do without $G$. We can now reach just 57 primes from $A$. The check is small. From each of the 57 try all 108 nonzero displacements of squared length at most 34. Among the $1\,899$ distinct landing sites, $1\,841$ have composite norm. Every site is off the axes. The remaining 58 sites are the 57 we started with and $G$ itself. No boundary was imposed on this search.

Since $B$ is outside this set, even with the entire Gaussian plane at our disposal we have to go at least 13 units to the right of the cut. The same test with $U$ removed confines us to precisely the seven primes we came here to find. With $V$ removed we can reach those seven and $U$. These checks also let us prove that the twelve jumps in Figure 78 are as few as possible (§D.7).

### 6.3.3. Time spent joining the two halves

It took each machine about five hours and fourteen minutes to finish its part of the census. Of this, $3\,666$ and $4\,500$ seconds respectively went on combining counts and connections locally, in part while the GPUs were still at work. The two binary summaries occupied $48.25$ MB between them. With both files decompressed on one machine the **final join took 6.47 seconds**, the median of five trials. It includes reading the two summaries and checking their headers. It excludes transfer and verification.

The two sweeps covered $3\,535\,361\,206$ tiles. The total count, the reachable count, the farthest prime and the absence of a crossing all agree with an earlier census on one GPU. We had to restart the present calculation after an interrupted attempt. The two times quoted above are for the successful sweeps.

<!-- insert D.7 -->

To put the joining time in perspective, in a complete $K=32$ crossing test on a Tesla T4 the host took $205.38$ seconds to combine all $47\,772\,405$ reports. The whole calculation took $3\,148.93$ seconds. Most of the time went into obtaining the reports.

<!-- insert D.1 -->

<!-- insert D.2 -->

## 6.4. Communication, memory and running time

On the largest of three smaller grids we gave two programs the same $107\,490$ reports. One retained every group. The other kept only the frontier. Peak memory fell from 102.24 to 12.14 MiB. The saving came at a price. On one CPU thread the second program took 1.92 times as long (Table D.7).

### 6.4.1. Report size and host memory

In the $K=32$ annulus of Table 6.3 the crossing test and the census found the same primes. How many bits did the GPU send the host in each case?

Count every bit in every ordinary report, including the unused places. For the crossing test we sent
$$
 \frac{47\,772\,405\times256\times8}{138\,994\,660\,106}
 =0.7038967\ldots\quad\text{bits per prime}.
$$
We had room to say which contacts were connected, yet too little room to put a single tick against each prime. For the census we sent $1\,552$ additional bytes per tile, bringing the total to $4.971$ bits per prime. We count the report arrays alone, including marks, status and padding (§D.5 and §F.3). We exclude samples and framing.

The $47\,772\,405$ reports occupy $12.23$ GB in all. Saving every one of them would take that much memory. Reading one batch at a time reduces the memory we need on the host. It does nothing to reduce the $12.23$ GB we send.

The price per tile is fixed. The price per prime goes up as the primes thin out. At $K=40$ the independent calculation of §6.1.3 retained $5\,449\,751\,079\,571$ sites, including possible composites. Even if every one were prime, the ordinary reports would cost **at least $1.0108$ bits per prime** (§D.5).

For a more literal comparison, consider 512 sampled tiles in the six-unit experiment at width $15\,787$. We counted $1\,009\,084$ occurrences of primes in their halos and $918\,480$ primes owned by these tiles. Suppose we send just two one-byte offsets and a two-byte group number for each owned prime. That takes $3\,673\,920$ bytes before any framing. The 512 reports take $131\,072$ bytes, about a twenty-eighth as much. They answer a more limited question. These tiles were selected in part for their positions and their crowding. We cannot apply the factor 28 to the entire annulus.

**Host memory.** At $K=40$ the host consumed
$$
2\,689\,814\,835\times256=688\,592\,597\,760\quad\text{bytes}
$$
of reports. On the RTX 4090 system we passed **688.6 GB** through the calculation while the largest sampled resident set size of the host processes was **448.65 MiB**. The reports arrived in batches. After a column was joined we kept its effect on the frontier and the answer so far (§3.4.2).

\begin{center}
\small
\setlength{\tabcolsep}{10pt}
\renewcommand{\arraystretch}{1.16}
\begin{tabular}{@{}lrrr@{}}
\hline
System & Engine, s & Joining, s & Observed peak, MiB\\
\hline
RTX 4090 & $31\,019.00$ & $4\,608.56$ & $448.65$\\
RTX 5090 & $27\,047.56$ & $6\,251.92$ & $535.35$\\
\hline
\end{tabular}
\end{center}

*Table 6.5. Two complete scans at $K=40$, radii $855\,000\,001$ and $855\,262\,145$. The first memory sample series covers the host process group. The second covers one process and starts after the scan began. Neither includes GPU memory.*

The second machine used $13\,488$ host batches and $161\,849$ device slabs. It completed the scan sooner, although joining the reports took longer. A measured peak can miss a short excursion. Neither observation gives a bound on memory, or a comparison of the two GPUs in isolation.

**How small might we have made a report?** We allowed 192 of the 256 bytes for the four lists of ports, one byte per entry. The first scan in Table 6.5 used just over 68 entries on average. With 96 places, $99\,795$ reports would have been too long. With 112 places **one** would still have been too long. We can identify the prime which took the last place.

![At left, the number of reports exceeding each allowance in the December $K=40$ scan, on a logarithmic vertical scale. At right, the top right corner of the only tile requiring 113 entries. The ringed prime comes last in two lists.](../figures/module6-pressure.svg){width=100%}

The tile in Figure 69 has indices $(1\,688\,645,2\,882\,105)$. Its halo contains $2\,172$ primes in 111 groups, of which 65 meet a side strip. The bottom, top, left and right lists have 26, 29, 32 and 26 entries respectively. Consider the prime
$$
 (432\,293\,374,737\,819\,141).
$$
Relative to the lower left corner it is at $(254,261)$. Its only two prime neighbours within jumping distance lie at $(252,263)$ and $(252,267)$. The halo ends at row 262. The prime is alone in its group.

Yet it belongs to both the top and right strips. Both neighbouring tiles must be able to identify it. Counting from one, we find its label, 64, at positions $26+29=55$ and $55+32+26=113$.

We recovered the same distributions of port counts on both machines. On each, this was the only report requiring 113 port entries. Yet in the much smaller $K=32$ calculation, 466 reports needed more than 112. An allowance chosen by averaging over a few billion successful jobs might still fail on the very next one. Appendix D.3 compares the five histograms and the cost of the CUDA corrections.

Here 113 counts entries in the four lists. In §E.5 we show how 113 *bytes* suffice to encode the crossing information for as many as 192 entries.

<!-- insert D.3 -->

### 6.4.2. The additional cost of a census or a walk

**A count.** At $K=32$ we sent an extra $74.14$ GB to obtain the count and the farthest prime. Every group still on the frontier might yet become reachable.

We processed the same $47\,772\,405$ tiles with and without the census on one RTX 4090 and Intel Core i9-13900KF. We ran the crossing tests first, then the censuses. After one warm-up for each version, the median of three engine times rose from $510.584$ seconds for the crossing test to $563.102$ seconds with the census, an increase of $10.3\%$. Dividing the annular population by these times gives **272.23 and 246.84 million distinct Gaussian primes per second**, respectively. The extra time includes the transfers and a change in the number of tiles per device slab (Table D.6).

On a T4 our first two scans gave an increase of $11.4\%$. They used different builds and could have had different hosts. We therefore repeated the comparison twice on the same machine, turning the extra work on and off.

\begin{center}
\small
\setlength{\tabcolsep}{6pt}
\renewcommand{\arraystretch}{1.16}
\begin{tabular}{@{}lrrr@{}}
\hline
& Crossing test & With census & Increase\\
\hline
Engine, s & $2\,969.13$ & $3\,248.10$ & $278.97$\\
Dispatch, s & $2\,721.78$ & $2\,863.46$ & $141.68$\\
Joining ordinary reports, s & $216.96$ & $219.13$ & $2.17$\\
Joining counts and maxima, s & --- & $134.90$ & $134.90$\\
Peak resident size, MiB & $185.31$ & $263.97$ & $78.66$\\
\hline
\end{tabular}
\end{center}

*Table 6.6. Full scans at $K=32$ on one T4. Means of two runs per mode, in opposite orders, using a single executable. Each pair used the same grid, sampling and batch size. Dispatch includes the extra device pass.*

Counting added **9.40%** on average. Of the extra $278.97$ seconds, $134.90$ went on joining the counts and maxima. The new pass on the device itself took $11.05$ seconds, already included in dispatch. The extra bytes passed through in batches. The average peak increased by less than 79 MiB.

**A walk across the annulus.** The crossing test has quite deliberately forgotten how it got there. Let us now ask the program to remember. We compare two runs of the six-unit scan at width $15\,787$ with the same samples. In one we ask only whether we can cross. In the other we record the joins, recover a chain of tiles and regenerate the primes needed to give a coordinate walk (§B.2.4).

On one RTX 4090 we discarded a warm-up pair and alternated the order over four further pairs. The median engine times without and with tracing were $186.15$ and $236.44$ seconds. The median increase *within a pair* was $50.44$ seconds, or $27.1\%$ by the median of the ratios. In each of the five runs with tracing we recorded $54\,719\,679$ joins. We used 189 of them to pick out the chain. All five walks had the same $10\,332$ jumps. Peak host memory rose from a median $399.94$ MiB to $10\,751.83$ MiB. This is a good reason to hunt for an interesting pair of radii first and ask for the walk afterwards.

**A walk from zero.** If we know the intended destination we have another choice. We can work backwards from it, looking for a chain of overlapping squares leading to zero. We then find the primes that let us follow the chain. We used this separate CPU search at $K=32$. A spacing of 64 between successive grid lines gave the shortest median time to a walk in our comparison, $147.24$ seconds. A spacing of 256 took $250.78$ seconds, used less memory and gave a shorter walk. Counting from zero in both cases, shortening the latter walk gave us $1\,647\,956$ jumps against $1\,745\,301$ for the walk in Table 6.4 with its initial jump restored. Neither walk excludes a shorter one.

<!-- insert D.6 -->

## 6.5. Crossings beyond the reach of zero

Suppose a thousand starting primes will do. Have we a thousand ways across, or a thousand ways of getting to the same path? Is there a single jump we shall all have to make?

At $K=36$ we followed $13\,193\,215$ starting primes as we moved the outer circle out one unit at a time. Each step admits new primes and new jumps. It also moves the beginning of the finishing collar one unit farther away.

### 6.5.1. Crossings near Tsuchimura’s upper bound

Fix $K=36$ and the inner radius at $80\,000\,000$. Through §6.5.5 we work in the closed octant $0\le a\le b$. The two collars include their boundary circles.

Near Tsuchimura’s bound our [April 2026 search](https://github.com/buildoak/gaussian-moat-cuda/blob/ed97165a0f5111574c10521ce6488e6c00ee214f/docs/supportive/2026-04-22-moat-boundary-final-sweep.md#L59-L88) used steps of ten in the outer radius. The detector reported a crossing at $80\,015\,780$ and none at $80\,015\,790$. We also tried the bound itself, $80\,015\,782$ (§2.4). It too gave a positive reading. We repeated the last two tests in December, eight units apart.

We have a walk of $10\,331$ jumps of length at most six. At the end the impala is more than eighty million units from the origin. Before we congratulate it we had better ask where it started.

The first prime on our walk is $(6\,703\,874,79\,718\,621)$, at a distance of $80\,000\,002.880$ from the origin, to three decimal places. We have given the impala a head start of slightly over eighty million units.

The last prime is $(6\,707\,371,79\,734\,156)$, at a distance of $80\,015\,776.312$. In the first row of Table 6.2 the outer collar begins at $80\,015\,782-6=80\,015\,776$. We are just inside it. We checked all $10\,332$ primes and the jumps between them in Lean (§C.3).

In the second row of Table 6.2 we keep every prime of this walk. What we lose, just as in §1.5, is the right to stop at the last one. The outer collar now begins at $80\,015\,784$. The full scan found no route to it from *any* starting prime. The first timing includes recovering the path, so the two rows measure different amounts of work.

Tinsman's farthest prime at $K=36$ lies at radius $66\,869\,527.457$ to three decimals (§2.6). Every first landing from zero belongs to the component of $1+i$ (§4.7). Our walk *begins* more than thirteen million units beyond the farthest prime we can reach from zero. What, then, had come to an end so close to Tsuchimura’s bound?

Look just beyond the end of our walk. From $(6\,707\,371,79\,734\,156)$ jump one unit to the left and five up. The squared length is 26. We arrive at $(6\,707\,370,79\,734\,161)$, at radius $80\,015\,781.210$ to three decimals. We can move the outer circle out by five units to $80\,015\,787$ and still cross. **The sixth unit changes the answer.** At $80\,015\,788$ the collar begins at $80\,015\,782$, beyond the maximum found by the CPU in its wider scan out to $80\,015\,790$. Tsuchimura’s bound is precisely the first integer above that maximum. We do not know where he started his search.

We also ran both adjacent widths on the GPU. At $15\,787$ we recovered a crossing of $10\,332$ jumps. At $15\,788$ we read all $15\,450\,740$ reports without finding one. These checks settle the original eight-unit question.

### 6.5.2. Successful starts and crossing components

At width $15\,790$ the annular octant contains $34\,711\,154\,961$ primes. The $13\,193\,215$ in the inner collar are the same at every width we shall try. Call a start *successful* if it can reach the outer collar within the annulus. Every start in the same connected component then succeeds. Call such a component a *crossing component*.

Suppose we know the largest radius attained by a component in the widest annulus. For a narrower one, ask only whether this radius reaches the beginning of its outer collar. We may have found the maximum by a long detour outside the narrower annulus. Why can we use it?

Because we can stop. Starting from any of the component’s inner primes, walk towards that maximum and stop on first reaching the nearer collar. No jump can overshoot the entire collar. Conversely every crossing of the narrower annulus is available as a path in the wider one. Thus a single complete calculation with maxima lets us count successful starts at **every** smaller width $W>2\sqrt K$.

Can we use the same calculation to count the crossing components? Try width $4\,096$. Group the successful starts according to which of them are connected in the widest annulus. This gives $2\,005$ groups. Make the calculation at $4\,096$ itself and we find $2\,013$. We could shorten a path *to* the outer collar. We cannot shorten the detour that connected two starts and still expect them to be connected.

For the second count we kept the width at which each connection first became possible. We could again do most of the work independently in strips, retaining the first widths at which contacts became connected (§D.8). This gives the two curves of Figure 79.

![Crossings at fixed inner radius $80\,000\,000$. Each step is determined by the integer widths, starting at 13, the first for which the two closed radial intervals are disjoint. The marked widths are $6\,163$ and $12\,288$. Each vertical division is a factor of ten. The last three widths, $15\,788$ to $15\,790$, have zero counts and cannot be plotted on this scale.](../figures/survival.svg){width=100%}

The strip calculation needs only the positive gap between these intervals. For the compositor of §3 with $S=256$ and $K=36$, (4.1) requires a width of at least 375.

At width 13 there are $11\,093\,161$ successful starts in $2\,004\,875$ crossing components. At $8\,192$ there are $15\,180$ in 148. By $12\,288$ we have $1\,198$ in ten. There are $15\,778$ integer widths in the calculation. Let us look closely at two steps.

<!-- insert D.8 -->

### 6.5.3. Merger of two crossing components

At $6\,162$ we have $50\,592$ starts in 520 crossing components. Widen the annulus by one. We still have exactly the same $50\,592$ starts. Yet there are now only 519 crossing components.

Two of them, with 60 and 119 starts, have joined. The extra unit has admitted $2\,196\,585$ new primes. We needed just one of them,
$$
M=(49\,000\,506,63\,245\,051).
$$
It lies only $0.664$ units beyond the old outer circle, to three decimals. Take the two old primes $P=M+(-6,0)$ and $Q=M+(2,-4)$.

![Offsets from $M$. Numbers on the lines are squared distances. A direct jump from $P$ to $Q$ would require $80>36$. The shaded region lies between the two outer circles. Only three primes of a connecting walk are shown.](../figures/merger.svg){width=100%}

The walk that connects the two groups has $7\,023$ jumps. Only $M$ is new. Break it at $M$ and read the second part backwards. We have two walks of $3\,783$ and $3\,238$ jumps from the inner collar, one to $P$ and one to $Q$. Both points are still in the new outer collar.

This proves that $M$ suffices. To show we need it, admit *every other new prime* and try to get round it. Searches in the complete component with $M$ removed reached disjoint sets of $199\,004$ and $322\,564$ primes. Restore it and we have one connected set of $521\,569$. Thus $M$ is indispensable for joining these groups at this width. Neither group needs it to get across.

This was the last merger. The number of components meeting the inner collar, counting even those that cannot cross, fell from $2\,242\,159$ to $2\,242\,158$. It had the same value at $15\,790$. These groups can merge but cannot split as we widen the annulus. Every subsequent fall in the lower curve must therefore have a different explanation.

### 6.5.4. The loss of 152 starts at width 15,637

Throughout widths $14\,209$ to $15\,636$ just two components cross. One has 152 successful starts and the other 51. Take a crossing in each. The two walks have no prime in common.

Call a jump *compulsory* if every crossing **in our octant** uses that pair of primes at least once, in either direction. We allow different starts, different finishes, detours and repeated visits. In the full annulus we could turn any crossing through half a revolution about zero to get another with no jump in common with it.

At width $15\,636$ the 152 starts have only one possible finish,
$$
 z=(45\,917\,485,65\,529\,274),\qquad |z|=80\,015\,630.846\ldots
$$
The outer collar begins at $80\,015\,630$. Widen the annulus by one.

At width $15\,636$, $3.498\%$ of the lattice points in our annular octant were prime. In the single unit just added we count $2\,197\,196$ primes among $62\,844\,107$ lattice points, or $3.496\%$. We have gained $4\,365\,903$ possible jumps and lost none. **How, then, have 792 jumps become compulsory?**

Leave every one of the new primes and jumps in place. Move only the beginning of the finishing collar back by one unit. We can immediately produce two crossings without a single prime in common. We had both of them before widening the annulus.

Now put the threshold back at $80\,015\,631$. Even $z$, the most distant of the $1\,131\,609$ primes in its component, falls short by $0.154$ units. **All 152 starts fail together.**

The other component still gives us 51 starts. Within it the same 792 jumps were compulsory at both widths (§D.9). Until now we could avoid every one of them simply by starting somewhere else.

![Two ways to lose a crossing component. Schematic, with radius increasing to the right. The bands show the old and new finishing collars. On the left both paths still reach the new collar and $M$ joins them. On the right the path to $z$ falls short. The counts cover the whole annular octant.](../figures/two-changes.svg){width=100%}

\begin{center}
\small
\setlength{\tabcolsep}{4pt}
\renewcommand{\arraystretch}{1.16}
\begin{tabular}{@{}rrrrrr@{}}
\hline
Width & Starts & Components & Finishes & Jumps required & Primes required\\
\hline
$14\,209$ & 203 & 2 & 177 & 0 & 0\\
$15\,636$ & 203 & 2 & 27 & 0 & 0\\
$15\,637$ & 51 & 1 & 24 & 792 & $1\,577$\\
$15\,782$ & 51 & 1 & 2 & 810 & $1\,611$\\
$15\,783$ & 51 & 1 & 1 & 811 & $1\,612$\\
$15\,787$ & 51 & 1 & 1 & 811 & $1\,612$\\
$15\,788$ & 0 & 0 & 0 & --- & ---\\
\hline
\end{tabular}
\end{center}

*Table 6.7. Crossings in the closed octant at six units. We count only the starts, components and finishes that occur on a crossing. The last two columns count the distinct undirected jumps and primes common to all crossings, allowing any start and any finish. The dashes mean that no crossing exists.*

At $15\,636$ two disjoint crossings suffice to show that no jump is compulsory. At $15\,637$ we have to exclude the possibility of another crossing anywhere in the octant. We scanned each width separately in 64 strips. Joining the strips gave 203 successful starts in two components at the first width and 51 in one at the second. These scans and the calculation for all widths use the same primality routine (§D.8).

At the earlier width it takes two deleted jumps to stop all crossings. One must break each component. Within one there are 792 choices and within the other 746. This gives $792\times746=590\,832$ pairs. At the next width any one of the same 792 jumps will do. There can still be a great many different walks.

### 6.5.5. The 811 compulsory jumps

The 51 starts survive together for another 151 widths, counting $15\,637$ as the first. At the last successful width, $15\,787$, they have a single finish. We have arrived back at
$$
 F=(6\,707\,370,79\,734\,161).
$$
We shall establish that exactly 811 jumps are compulsory without listing all the walks.

We need the complete count first. We enumerated the component of $F$ independently. It has $1\,035\,893$ primes joined by $2\,162\,103$ undirected edges. It contains 51 possible starts. The count across the *entire annular octant* gives 51 successful starts, so we can now work in this one component. Without the count we might have missed a crossing elsewhere.

**At most 811.** Take two walks from different starts to $F$, one of $9\,353$ jumps and the other of $13\,405$. They have 811 jumps in common. For any other jump we can already exhibit a crossing which avoids it.

**At least 811.** Delete all 811 common jumps from the component. It falls into 812 connected pieces. Follow the first walk, recording just the changes of piece. It visits each piece once in this list. All 51 starts are in the first piece and $F$ is in the last. Each deleted jump joins two consecutive pieces and there is exactly one between each successive pair. We have to use them all.

\Needspace{32\baselineskip}

![Left, the ends of the two walks, in coordinates relative to $(6\,707\,348,79\,734\,117)$. The heavy segments are the last two common jumps. $Y=(6\,707\,371,79\,734\,156)$. Right, each box stands for a connected piece. Broken links between boxes indicate the deleted jumps.](../figures/two-walks.svg){width=100%}

For comparison we tried two other perfectly good crossings with $7\,000$ common jumps. The deletion test failed. A shared jump may simply be one we happened to choose twice.

A similar test gives $1\,612$ compulsory primes, counting the finish. To find *when* a jump becomes compulsory, remove it and measure the greatest radius still attainable from any start. We can use the same stopping argument as in Figure 79. The first finishing collar beyond that radius makes the jump compulsory within the component. We checked all $811+1\,612$ thresholds by individual deletions (§D.9). As long as the other component can cross, it provides a way round them all.

<!-- insert D.9 -->

The very last increase in these counts we can see for ourselves. In Figure 81 we can finish at either $Y$ or $F$ at width $15\,782$. At $15\,783$ only $F$ qualifies. Its only neighbour in the component is $Y$. The extra jump we made in §6.5.1 is now compulsory. It is the 811th.

At $15\,788$ we lose $F$ as well. We still have all $2\,162\,103$ jumps. We have run out of places to finish.

### 6.5.6. Starts that require an inward detour

Put the outer circle back at width $15\,636$. Consider the starting prime
$$
 U=(6\,703\,523,79\,718\,648).
$$
It lies $0.372$ units beyond the inner circle. Of the 112 other lattice points within jumping distance, precisely one is prime. It is on the wrong side of the circle.

Keep the same starting prime and the same finishing collar, but let the impala go inside the inner circle. Its only move takes it five units to the right and three down, to $V$. After another thirteen jumps we are back in the annulus at $T$ (Figure 84). One more takes us to $A$, the very first prime of the shorter walk in §6.5.5. Follow it for $9\,282$ jumps and we are in the outer collar.

![Left, the fifteen jumps from $U$ to $A$, to scale. The small dashed circle has radius six. Of the primes other than $U$, only $V$ lies in that disk. The shaded strip is the inner collar. Right, the two full components, schematically. Solid dots show starts and paths within the band. Open dots show how additional starts, including $U$, can connect by going inside the inner circle. Each line can stand for many jumps.](../figures/inward.svg){width=100%}

How many starts did we lose by insisting that the impala stay in the annulus?

We started a search from each crossing component of our octant. We now followed every possible jump in the plane, ignoring both circles and the sides of the octant. Each search ran out of neighbours to try while still inside its own rectangle. The rectangles were disjoint (§D.9.1). **No walk in the plane joins the two crossings.**

The full component containing $A$ and $F$ has 225 primes in the inner collar. From 51 we could cross within the annulus. In the component of $z$ we found 547, of which 152 would do. Thus of the $225+547=772$ starts in these two components, **569 require an inward detour**. At $U$ the very first jump must take us in. For the others we claim only that we must go in at some point.

Start at any of the 569 and stop on first reaching the outer collar. No jump could have skipped it. Had we never gone inside the inner circle, we should have counted this start among the 203.

Take our walk from $U$. Rub out everything before $T$. We now have a perfectly good crossing. We have also changed the starting prime.

## 6.6. An island of 215,967,229 Gaussian primes

At eighty million we followed two crossings beyond the circles that defined them. Let us try the same experiment much nearer home.

Keep the jump limit at six. Tinsman’s farthest prime lies at radius $66\,869\,527.457$ to three decimals (§6.2.2). We took the next integer, $66\,869\,528$, for the inner radius and tried a width of $65\,536$. Here are the first three primes of the walk our GPU program found.
$$
P=(40\,589,66\,869\,520),\quad (40\,589,66\,869\,526),\quad (40\,590,66\,869\,531).
$$
Six up. Then one to the right and five up. How did the impala get to the first prime?

**We put it there.**

The outer collar of the annulus of width $600\,000$ in §6.2.2 is our inner collar here. We could not reach it from the inside. This time we started in it and made $62\,635$ jumps.

The radius of $P$ is $66\,869\,532.319$ to three decimals. The radii of $P$ and Tinsman’s farthest prime differ by less than five units. The primes themselves are over 34 million units apart. How far *inwards* can we go from $P$? This time we must allow the impala to leave the annulus on either side.

![We plot $a+bi$ with $a$ increasing to the right and $b$ upwards, at the same scale. Zero is far below the picture. The two halves of the island meet at 95 primes on the imaginary axis. The walk starts at the open circle $P$ and takes $62\,635$ jumps. The dashed arc marks the greatest radius attainable from zero. At this scale $P$ appears to lie on it. The shaded enclosure can contain other components.](../figures/island-crossing.svg){width=100%}

We followed the component of $P$ in a separate calculation on the CPU. Our first rectangle was too small. The component reached its right edge. We widened it and this time ran out of neighbours with seven columns to spare. On the left we reached the imaginary axis. Here we knew exactly what lay on the other side (Figure 82).

We counted $107\,983\,662$ primes, of which 95 lay on the axis. The component and its reflection therefore meet. The margins at the three remaining sides all exceed six, so no jump leads out of their union. Counting the common primes just once gives
$$
\boxed{2\times107\,983\,662-95=215\,967\,229\ \text{Gaussian primes}.}
$$

<!-- insert D.10 -->

The farthest prime on this island lies at radius $66\,960\,020.673$. The nearest lies at $66\,845\,912.065$. From $P$ we can come more than $23\,615$ units **inside** the circle through Tinsman’s farthest prime. If we could get to a single prime on this island from zero, we could continue to $P$, beyond the farthest prime reachable from zero.

[^results-data]: The archive in `paper/evidence/tested-source` reconstructs the exact program sources for Table 6.2 and the earlier RTX 4090 measurements in §6.4.2. Under `paper/evidence`, `search-cost` contains the May search records and `release/measurements` these December scans, with executable and file digests. The October selection of 38 legacy profiles is in `runs.csv`. See `reports` for the port counts, `k32-coverage` and `source32` for the census, and `verification/direct-annulus` and `verification/whole32` for the separate CPU calculations.
