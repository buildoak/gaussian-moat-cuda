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
  - '\setcounter{figure}{27}'
---

# 6. Results and performance

I first give the results as they stood when the October manuscript was assembled. The lower K36 separating shell was observed in complete scans on four GPU configurations. The selected K40 negative required $2\,689\,814\,835$ tiles. The results draw on 38 distinct selected profile records covering 25 exact annular geometries: 33 full scans and five early exits. Two K40 summary-only attempts are reported separately. This is a selection from the campaign. A single geometry appears several times when we have different measurements of it.[^results-data]

**A qualification added in December.** Nineteen profiles give a source revision. All nineteen point to versions containing the [same concurrent accesses](https://github.com/buildoak/gaussian-moat-cuda/blob/59c23d623800f6dba793414a18c32c95b944e7af/tiles-maxxing/cuda-campaign-v2-sqrt-36/src/kernel_uf_v2.cu#L50-L60) in the local union–find. The other nineteen record the revision as unknown. We repaired the kernel (Appendix A.2) and repeated the principal experiments. The distinction matters most for a negative. If the old program gives me a path, I can go through it and check every jump. What do I check when it says it could not find one? Appendices D.3–D.4 give the comparisons at $K=36$. Section 6.6 gives a second way to compute an upper bound.

Table 6.1 gives the principal observations and their costs. All geometries use the full octant, zero offset and $S=256$; $W=R_{\mathrm{outer}}-R_{\mathrm{inner}}$. A positive is the stored `SPANNING` outcome; a negative is `MOAT` after complete ingestion. Evidence grades distinguish checked paths from sampled local reports, as defined in Section 5.

\begin{center}
\small
\setlength{\tabcolsep}{4pt}
\renewcommand{\arraystretch}{1.2}
\begin{tabular}{@{}r r r l r r@{}}
\hline
$K$ & $R_{\mathrm{inner}}$ & $W$ & Observation & Ingested tiles & Time (s)\\
\hline
36 & $80\,000\,000$ & $15\,782$ & Positive [P] & $15\,444\,897$ & $256.438$\\
36 & $80\,000\,000$ & $15\,790$ & Negative [S] & $15\,452\,696$ & $194.408$\\
36 & $72\,739\,560$ & $32\,768$ & Negative [S] & $28\,855\,587$ & $351.761$\\
40 & $855\,000\,001$ & $262\,144$ & Negative [S] & $2\,689\,814\,835$ & $32\,931.843$\\
40 & $840\,000\,000$ & $720\,896$ & Positive [U] & $5\,595\,879\,483$ & $71\,493.7$\\
40 & $840\,000\,000$ & $786\,432$ & Timeout & --- & $7\,200^{*}$\\
\hline
\end{tabular}
\end{center}

*Table 6.1. Selected RTX 4090 observations. The first four rows are complete scans; the fifth stops after a positive prefix. [P]: saved coordinate-path check passed. [S]: full scan with a saved 512-tile sample-audit pass. [U]: no profile or checked path retained. Times are recorded engine totals, except $^{*}$the external timeout limit. The lower K36 row is the source-identified September repetition; the other rows are from May. The K40 negative's runtime BZ override was enabled; its saved pass selects a separate clean external record (§6.3).*

## 6.1. Calibration

At $R_{\mathrm{inner}}=80\,000\,000$, the two calibration widths give opposite answers. The $15\,782$-wide annulus has a saved checked crossing; extending the outer radius by eight units gives a complete negative at width $15\,790$. Both computations processed their entire scheduled grids. The positive run also constructed a coordinate witness, so its larger elapsed time is not a comparison of detector throughput with the negative. Their historical profiles identify the device but leave the build revision unknown.

This pair connects the measurements to the calibration geometry in Appendices C.1–C.3. It does not recompute Tsuchimura's origin component or identify its exact endpoint. The path starts in $\mathrm{geo}_I$. At the time I knew of no way to get there from zero. We can now say considerably more (§6.4). The negative answers the finite collar question; Section 4 explains its consequence under faithful execution. Exact run identities and the underlying records accompany the section's reproducibility notes.[^results-data]

## 6.2. A lower K36 separating shell

The lower-radius search found a complete negative at
$$
K=36,\qquad R_{\mathrm{inner}}=72\,739\,560,\qquad
R_{\mathrm{outer}}=72\,772\,328.
$$
With $W=32\,768$, the grid contains $28\,855\,587$ tiles in $201\,008$ columns. The original May execution produced and ingested all of them, recorded zero device and host overflow counters, and reported a clean BZ check without an override. Its engine total was $318.397$ s. This is the discovery record; its profile's build identity is unknown.

The neighborhood explains what was localized. Figure 25 shows four selected negative positions between two positive observations. The first negative lies 64 radial units after the preceding positive, and the last lies 64 units before the following positive. Moving the annulus changes its inner and outer collars together. It therefore changes the question, even though $K$ and $W$ remain fixed.

![The sampled lower-K36 neighborhood. Horizontal positions are exact inner radii after subtracting the stated offset; the two rows distinguish detector outcomes. All six observations are full scans at $W=32\,768$ in the May refinement campaign, whose profiles have unknown source revision. The isolated points assert no result between samples. Later repetitions of the first negative corroborate that one geometry, without adding radial resolution.](../figures/module6-k36-neighborhood.svg){width=100%}

The four negatives do not establish that every intermediate integer radius gives a negative, nor that the first selected negative is the smallest possible moat radius. In particular, the positive on the far side prevents interpreting this picture as a monotone transition to permanently disconnected annuli. What the search supplies is a specific useful shell and a small set of nearby outcomes.

The selected shell was subsequently reproduced in complete scans on an RTX 4090, RTX 3090, H100 NVL and A100 SXM4. Each later profile identifies its source revision and native target architecture; each records the same geometry, tile count and negative outcome, zero overflow, clean non-overridden BZ evidence, and a saved 512-tile audit pass. These executions strengthen the finding's reproducibility. They use the same deterministic sample selection, however, so they are neither four exhaustive independent verifications nor four new random samples of the annulus. Their individual costs appear in Appendix D.2, Table 6.3.

The mathematical consequence can now be stated precisely. Here $C=\lfloor\sqrt K\rfloor=6$ and $S=256$, so $2C<S$ and
$$
W=32\,768>256\sqrt2+12.
$$
\needspace{10\baselineskip}

The specified full octant and zero-offset grid satisfy the geometric setup of Theorem 4.14. **If the execution faithfully computes the exact halo prime sets, local partitions, radial marks and reports, within their arithmetic and storage domains, and composes the complete correctly ordered grid, its negative gives**
$$
\boxed{\quad C_{36}(0)\subset
\{z\in\mathbb Z[i]:|z|<72\,772\,322\}.\quad}
$$
The number is $R_{\mathrm{outer}}-\sqrt K=72\,772\,328-6$, and the inequality is strict. Full counts, capacity records, build identities and independent local samples are the available evidence for the execution assumptions. They do not amount to an independently exhaustive negative certificate. The result is consequently a conditional upper bound, not a measured extent of the origin component. No route from the origin was constructed by this search.

The bound is $7\,243\,460$ radial units, or about $9.05\%$, inside Tsuchimura's $80\,015\,782$. How long did it take us to get there? There are two very different answers to this question.

If I tell you both radii, a September replay on one RTX 4090 takes $351.761$ seconds of engine time, $351.976$ seconds around the executable. Tsuchimura reports 26 hours on the cluster in §2.3 for his six-unit bound. Dividing those times gives roughly $266$. We have changed the machine, the geometry and the work being timed. Most importantly, I have already told you where to look.

Who reads the $28\,855\,587$ little reports we have ordered? At 256 bytes apiece they add up to $6.88$ GiB. In the same run the CPU spent $69.205$ of the $351.761$ seconds ingesting the columns. I should be careful about predicting what happens if I give one CPU ten times as many GPUs (Appendix D.1).

If I keep the radii to myself, we have to find them again. Just two of the searches, on 7 and 8 May, comprise 139 primary scans. Their two elapsed windows add up to 12 hours 51 minutes 8 seconds. We met the selected shell on scan 31 of the second search, 2 hours 51 minutes 7 seconds into that search, and kept going. The positive on the right of Figure 25 is one reason I am glad we did. These windows include overheads and exclude the break between them. They account for this part of the search only.[^search-time]

## 6.3. Scale and search outcomes at K40

The selected K40 negative at $R_{\mathrm{inner}}=855\,000\,001$ and $W=262\,144$ processed $2\,689\,814\,835$ tiles, about 93.2 times the lower-K36 workload. It produced and ingested every tile in $2\,362\,351$ columns, with early exit disabled and zero recorded device and host overflow. Its RTX 4090 engine total was $32\,931.843$ s, or $9.148$ hours. Appendix C.4's preserved negative example is this exact execution; its 512 manifested TileOps were independently regenerated during the earlier Section 5 verification.

The scale is work processed over time, not work resident at once. At 256 bytes per report, these tiles represent about $688.6$ GB of logical report payload across the scan. This is a derived cumulative volume, excluding coordinates and protocol overhead, not a measured allocation or a claim that the reports were saved to disk. Slab reuse bounds the simultaneous device workspace, while ordered composition retires old connectivity. The completed run demonstrates this distinction at a workload substantially larger than device memory.

Its source is identified as `7ddbc3f25d7f`, but its boundary evidence has the qualification described in Appendix C.4. The original runtime enabled the BZ override for nonsquare K40. The saved postflight pass selects a separate external BZ record that reports clean boundary intervals; selecting that record does not remove the override from the execution. The full counts and sample audit support the detector observation. We have since recomputed both boundary intervals independently using only integers. Each consists of a single number congruent to 3 modulo 4, so neither contains even a lattice norm (Appendix C.4). This resolves the arithmetic question. The original runtime setting remains part of the record.

**I would like to see this one again.** On 17 December I repeated the whole scan with an integer boundary check in the program and no override. Same $2\,362\,351$ columns. Same $2\,689\,814\,835$ tiles. Again a negative, with no reported overflow. It took $31\,018.998$ engine seconds on an RTX 4090. Of the 512 reports I asked the CPU to regenerate, 85 were for tiles it had already been asked to check in May. Appendix C.4 compares the two sets. Even together, they tell us very little about the other $2\,689\,813\,896$ reports.

Width was an important search parameter. The selected full negatives moved from $R_{\mathrm{inner}}=979\,500\,000$ at $W=32\,768$, through $940\,625\,000$ at $W=49\,152$, to the wider $262\,144$ cases at $870\,000\,000$ and $855\,000\,001$. The first two are historical detector records with unknown build revisions. This sequence describes chosen successful tests, not a threshold curve: both the graph and the collars change when the annulus moves. It also does not make the total search cost equal to the cost of the final selected negative.

A later attempt at $R_{\mathrm{inner}}=840\,000\,000$, $W=720\,896$ illustrates the missing cost. It eventually returned `SPANNING` after $71\,493.7$ engine seconds, or about $19.86$ hours. Before stopping it ingested $5\,595\,879\,483$ of $7\,263\,478\,353$ active tiles, approximately $77.0\%$ of the grid. It had already produced another $143\,876$ reports beyond the stopping column. This execution retained no detailed profile and no independently checked coordinate path; it is a recorded positive scout outcome, not a certified witness.

At the same inner radius, the separate $W=786\,432$ attempt reached its external $7\,200$-second limit without a final verdict. Its missing completion counters cannot be treated as a zero-work measurement. Neither attempt superseded the selected $855\,000\,001$ negative with a closer separating shell. Their inclusion matters: a long prefix without a crossing may later become positive, and a timeout establishes neither outcome. Searching is expensive even when the final result table contains only a few successful geometries.

Appendix D preserves the full-scan timing and memory analysis, matched early-exit comparisons, cross-host observations and monetary-cost limitations. These measurements retain their distinct workloads, evidence grades and timing boundaries.

## 6.4. How far could the impala actually get?

There is now a very good use for the path at $80\,000\,000$.

On 8 December 2026 [John Tinsman](https://doi.org/10.20944/preprints202612.0779.v1) posted a preprint reporting the following exact endpoints (v1, Table 3), with a [certificate deposit](https://doi.org/10.5281/zenodo.24600452). His starting prime is $1+i$. For these jump limits adjoining zero gives the same reachable primes. All the primes one jump from zero already belong to the component of $1+i$ (§4 and Appendix F).

\begin{center}
\small
\setlength{\tabcolsep}{6pt}
\begin{tabular}{@{}r r r r@{}}
\hline
$K$ & Reported endpoint up to symmetry & Squared radius & Radius, rounded\\
\hline
$34$ & $24\,023\,000+3\,587\,889i$ & $589\,977\,476\,476\,321$ & $24\,289\,451.959$\\
$36$ & $58\,086\,090+33\,129\,139i$ & $4\,471\,533\,702\,369\,421$ & $66\,869\,527.457$\\
$40$ & $825\,296\,609+125\,815\,370i$ & $696\,944\,000\,155\,135\,781$ & $834\,831\,719.663$\\
\hline
\end{tabular}
\end{center}

Take the middle row. Our path has 10,332 Gaussian primes. They are all distinct, consecutive primes on the path are at most six units apart, and **every one of them is at least eighty million units from the origin**. On Tinsman's result the impala starting at zero cannot get to a single one of them. This is the worked example of §1.5, with rather more primes.

In fact our own lower shell already implies the same disconnection, conditional on the execution in §6.2. Conversely, the existence of the path tells us something unconditional about the general theorem. Whatever common bound $B$ one gives for the sizes of the prime components with six-unit jumps, it has to accommodate all 10,332 of these primes in one component. In fact a second path, at $R_{\mathrm{inner}}=73\,339\,843$, gives $B\ge 30\,340$. Lean checks both walks, including the assertions that no point occurs twice in either list (Appendix F). This is a modest lower bound. Its interest here is how little one needs to trust to obtain it.

**What was checked here?** We recomputed the three norms, proved the primality of the points, checked the rounding and excluded all 174 possible displacements leading strictly farther out in one permitted jump from the three listed points. A walk might still go sideways, turn inwards and emerge farther out somewhere else. We have not independently verified Tinsman's full paths or his global exclusions. We cite the exact endpoints as his results. Our annular tests do not assume them.

Here is how little the last test alone tells us. Set $K=4$. Starting at $(1,1)$ we can follow
$$
(2,1),(3,2),(5,2),(5,4),(6,5),(8,5),(8,7),(10,7),(10,9).
$$
We have got to squared radius 181. Six lattice sites lie within one jump of $(10,9)$ and farther from zero. All six are composite. Go back to $(10,7)$ and turn right instead of going up. We get to $(12,7)$, of squared radius 193. Even knowing how to get to $(10,9)$ and exhausting its outward jumps was insufficient.

**How do the two computations meet?** Tinsman cites the [May ledger](https://github.com/buildoak/gaussian-moat-cuda/blob/1dc2fd5fd0d8296861ebd0d9a2162bff3198b1cc/reference/cuda-band-results-ledger.md) for the two large static annuli (his reference 7). The separate software reference 8 leads to the project page. In §3.2 he credits the [GPU sieve in this project](https://github.com/buildoak/gaussian-moat-cuda/blob/1dc2fd5fd0d8296861ebd0d9a2162bff3198b1cc/tiles-maxxing/cuda-campaign-v2-sqrt-36/src/kernel_sieve.cu#L17-L62), including the split and inert cases, the cutoff at $10\,000$ and the hash and witness table used in the primality test. The underlying test is due to Forišek and Jančina. Our [table header](https://github.com/buildoak/gaussian-moat-cuda/blob/1dc2fd5fd0d8296861ebd0d9a2162bff3198b1cc/tiles-maxxing/cuda-campaign-v2-sqrt-36/include/cuda_campaign/fj64_table.cuh#L1-L4) gives its source. His reported factor of about $3.5$ compares that sieve stage to his own earlier sieve.

His tiles are joined by testing possible jumps at seams. Overlapping radial slabs are matched by prime coordinates. Both ideas occur in our [March draft, §3](https://raw.githubusercontent.com/buildoak/gaussian-moat-cuda/a53ee9f17edcab31fc11314cf2b3bc2756651d42/research/2026-03-23-gpcto-methods.pdf#page=5), the latter as an alternative. The construction developed in the present paper instead identifies ordered components inside the common strip. His adaptive corridors and the work of accounting for every possible escape from a candidate region address a further problem. To give an exact endpoint one needs both a route to that prime and an argument that every route to a more distant prime fails.

## 6.5. One more jump

There were eight units between the two widths in §6.1. We had spent a considerable amount of time looking at what happens a few million units to the left of this annulus. What happened in those eight?

The last prime in the file from May is
$$
P=(6\,707\,371,79\,734\,156),\qquad |P|\simeq80\,015\,776.312
$$
to three decimal places. The outside circle is at $80\,015\,782$. Subtract six. The path has made it, with about a third of a unit to spare.

Leave all 10,332 primes alone. Go one unit to the left and five up.
$$
T=(6\,707\,370,79\,734\,161),\qquad
|T|^2=6\,402\,525\,242\,690\,821.
$$
This integer is prime. The square of the jump length is 26. And
$$
80\,015\,781^2 < |T|^2 < 80\,015\,782^2.
$$
So **this one jump buys us five more integer widths**. We ran all five, from $15\,783$ to $15\,787$. The program returned precisely the same list of 10,333 primes each time.

It is tempting to go up six instead (Figure 26). Indeed, of the 112 possible nonzero displacements from $P$, this is the *only* one which takes us into the outer collar for width $15\,788$. It takes us to
$$
(6\,707\,371,79\,734\,162),\qquad
|P+(0,6)|^2=5\cdot1\,280\,505\,083\,114\,777.
$$
As for $T$, it has exactly one prime neighbour. We have just come from it. The arithmetic, the enumeration of jumps and both walks are checked in Lean. We have exhausted the possibilities for one more jump from $P$. We have said nothing about the impala which turned left ten thousand jumps ago, or started somewhere else.

![One more jump. Offsets are measured from the old endpoint $P$. The two circles have radius six about $P$ and $T$. The enlargement shows the eight lattice sites within six of $P$ that reach the outer collar at width $15\,787$. Only $T$ is prime. At $15\,788$ only $C$ is far enough, and its norm is a multiple of five. Neither statement excludes a different route.](../figures/last-jump.svg){width=100%}

**To rule those out we have to go back to the whole annulus.** The first attempt to do this at $15\,788$ ran out of the memory we had allowed it. In asking for a possible route I had made the program remember exactly the sort of history I had spent the better part of §3 teaching it to forget. Appendix D.4 describes the remedy. The full scan of $15\,450\,740$ tiles then gave a negative. It passed the 512-tile audit.

This time we can say something about *every* integer width, subject to the faithful execution of that negative. For fixed inner radius $80\,000\,000$ and integer $W>12$,
$$
\boxed{\qquad\text{there is a crossing}\quad\Longleftrightarrow\quad W\le 15\,787.\qquad}
$$
To see this, follow any crossing of a wider annulus. Stop the first time the path reaches the last six units of the narrower one. The preceding point was strictly inside the start of that collar. Since a jump gains at most six in radius, the new point cannot have left the narrower annulus. The inner collar has stayed put. This proves the downward implication, even at widths too small for the production grid. Take its contrapositive for the negative. The picture changes completely when we move *both* circles, as we did in Figure 25.

There is a small satisfaction in the arithmetic. The first negative ends at $80\,015\,788$. The radius in the conclusion of Theorem 4.14 is therefore
$$
80\,015\,788-6=80\,015\,782.
$$
This is Tsuchimura's number. If we put the outside circle at his number, the program is quite right to tell us there is a crossing.

## 6.6. Giving the impala more places to land

I still had a question about the negative. Take away the GPU. Take away my square tiles, the ordered ports and the table of primality witnesses. Could we get the same answer?

In §1.5 we let the impala use the composite site $(19,42)$. Suppose I had drawn a few more such dots on the map. If you found a path, I would have to check that you had avoided all my mistakes. If you could find **no** path, I could erase every one of the extra dots and you would still have no path. This is useful enough to make the mistake deliberately.

For off-axis points of odd norm $n$, we strike out multiples of small primes through $4096$. Of the remaining points we keep all those for which
$$
2^{n-1}\equiv 1\pmod n.
$$
Every prime in the annuli considered here survives, by Fermat's little theorem and the lower bound on $n$. Even norms and the axis are handled separately by the criterion of §1.1. The resulting graph really is larger. For example, at $(30\,530\,926,73\,950\,135)$ we keep the point even though
$$
6\,400\,759\,908\,935\,701=56\,571\,901\cdot113\,143\,801.
$$
Both factors are prime. The congruence holds. All three assertions can be checked in Lean.

We now do the calculation directly in columns of lattice points. A CPU worker takes a vertical slab, finds the surviving points and joins all pairs within six. For each component it remembers whether it touches the inner collar and the largest squared radius in it. To join slabs we retain the coordinates and component labels of points in their first and last six columns. We test actual jumps across each seam. There is no need for a common ordering of ports. A component that ceases to touch the moving boundary may still have set a record. We keep the record.

At inner radius $80\,000\,000$ we went out to $80\,015\,790$. There were $992\,212\,885\,574$ lattice sites in this part of the octant. The enlarged graph had $34\,711\,155\,427$ vertices and $68\,941\,296\,821$ edges. We started, in effect, at all $13\,193\,215$ sites in the inner collar. Which site did we get to that was farthest from the origin?

$$
(6\,707\,370,79\,734\,161).
$$

This is $T$. We have already been there, using only primes.

Let $M=6\,402\,525\,242\,690\,821$. Provided the CPU computation gives a valid upper bound $M$ on the squared radius of *all* sites reachable from the inner collar in this enlarged graph, the largest width allowing a crossing on the prime graph, for this fixed inner radius, is
$$
\boxed{\quad W_*=\sqrt M+6-80\,000\,000
       =15\,787.210276395076\ldots\quad}
$$
Here we allow the outer radius to be real. At equality the checked path to $T$ suffices, since the collar includes its boundary. For a larger width up to $15\,790$, any crossing would reach a point with squared radius greater than $M$ in the enlarged graph we just scanned. A still wider crossing could be stopped at the $15\,790$ collar by the argument in §6.5. This proves the claim.

There are two quite different contributions to this last equality. The lower bound has a short file of coordinates and an unconditional proof. The upper bound has a second, complete computational check using a different algorithm. It still requires a correct large execution. The GPU and CPU checks can each stand on their own for the integer cut. Only the second gives the additional fraction of a unit.

## 6.7. Sixteen units

Back to the annulus I was so pleased to find in May. How much of its width did we need?

We gave the CPU exactly the two radii in §6.2. This time it examined $1\,872\,441\,692\,494$ lattice sites and kept $65\,848\,680\,155$ of them. The farthest it could go from any of the $12\,051\,823$ inner marks was
$$
U=(2\,533\,144,72\,728\,205),\qquad
|U|^2=5\,295\,808\,621\,046\,761.
$$

Now I know where to start looking for a path. At $U$.

Test that $U$ is prime. Put it in a queue. Take out the first prime in the queue, try each possible jump and add the new primes we find to the end of the queue. Write down who sent us to each one. Stop when we meet *any* prime in the inner collar. By writing down the names backwards we get a path from the inner collar to $U$. We never have to guess which of the twelve million starting points to try. Of course this could fail. There are composites in the graph which gave us $U$, and some of them could have been quite helpful.

Here it worked. We started the returned path at $(2\,526\,250,72\,695\,681)$. Of the $24\,196$ jumps on the way to $U$, $7\,823$ are **inwards**. You can check all of them without running either search.

By precisely the argument of §6.6, subject to the upper bound in this second CPU calculation,
$$
\begin{aligned}
 W_*&=\sqrt{5\,295\,808\,621\,046\,761}+6-72\,739\,560\\
    &=32\,752.690435208438\ldots\,.
\end{aligned}
$$
Width $32\,752$ allows a crossing. Width $32\,753$ does not. The two circles we chose in May are $32\,768$ units apart. Take away fifteen units and we still have a separating annulus. Take away sixteen and I can give you the path.

The same computation bounds the radius reachable from zero by $|U|=72\,772\,306.690435\ldots$, inclusive. Indeed, on its last entry across the inner circle a walk from zero would have to land on one of the inner marks. It cannot leave the scanned annulus on the far side without first reaching its outer collar. So long as it stays inside, our bound applies. The fact that $U$ itself is a prime reachable from one of these marks tells us nothing about reaching that mark from zero.


## 6.8. Start at the next integer

Tinsman's preprint suggested an experiment I had had no particular reason to do in May. His answer at six units, rounded to three decimal places, is $66\,869\,527.457$. Take the very next integer as the inner radius of an annulus. How much room is there for the impala on the other side?

First I kept the width of our lower annulus. Then I doubled it. Here are the two paths we got back. In both cases the first prime is
$$
A=(40\,589,66\,869\,520).
$$
It looks as though the second coordinate is too small. The inner radius is $66\,869\,528$. But
$$
|A|^2=4\,471\,534\,352\,497\,321,\qquad
|A|=66\,869\,532.3185\ldots\,.
$$
So $A$ is in the first six units of our annulus. Of all the primes on either path it is the closest to the origin. Even this one is more than $4.86$ radial units beyond the endpoint in §6.4. The difference refers to distance from the origin. The two primes themselves are very far apart.

\begin{center}
\small
\renewcommand{\arraystretch}{1.16}
\begin{tabular}{@{}r r r r@{}}
\hline
Width & Last prime & Distinct primes & Inward jumps\\
\hline
$32\,768$ & $(836,66\,902\,291)$ & $42\,908$ & $18\,005$\\
$65\,536$ & $(4\,747,66\,935\,058)$ & $62\,636$ & $23\,578$\\
\hline
\end{tabular}
\end{center}

We even know where the routes part company. After $42\,877$ jumps both impalas are at $(892,66\,902\,183)$. One goes to $(893,66\,902\,188)$ and reaches its collar 29 jumps later. The other turns left to $(888,66\,902\,183)$. The routes never meet again.

Every point is prime, every jump is legal and both routes cross. The calculation on the enlarged graph also found a connection at each width. This time it tells us very little. We need the actual prime paths. In particular the second path puts $62\,636$ distinct primes in one component with six-unit jumps.

But how did we get the impala to the first prime? We know Tinsman's answer. Can we answer this particular question without having to check how far the impala can get from zero?

**Draw a line round the walk.** I found the idea of checking a curve in [§§3.7–3.9 of his preprint](https://doi.org/10.20944/preprints202612.0779.v1) particularly appealing. The following is our own construction and check. We colour a set of lattice sites in the octant. The first prime of the walk is coloured. The origin and all its neighbours are uncoloured. Try every possible jump from a coloured site to an uncoloured one. If no such jump joins two primes, our impala is stuck on an island. The argument works in the whole plane, by folding. A walk from the origin, read backwards, would have to change colour.

![The longer walk, inside the coloured set. The dashed arcs are $65\,536$ units apart. On the right we have moved to a prime $P$ near the edge of the set, away from the walk. A jump of length six can reach 66 uncoloured sites, marked by crosses. None is prime. The prime $Q$ is six units to the right and two above $P$, just out of reach. The coloured set can contain several components.](../figures/island.svg){width=100%}

Take the little piece of boundary in Figure 27. How do we do this for the entire drawing? In each column write down the intervals of coloured sites. For instance, suppose the impala intends to jump four units to the right. It can go at most four up or down. Shorten each coloured interval four columns to the right by four at either end. If our height still belongs to one of these intervals, we cannot jump out that way. Do the same for the other twelve horizontal offsets using $\lfloor\sqrt{36-a^2}\rfloor$ at offset $a$. Ignore destinations outside the folded octant.

This leaves $17\,142\,398$ of the $5\,391\,421\,281$ coloured sites to examine. Reject off-axis norms with a divisor from 2 through 79 or failing the base-two Fermat test of §6.6. All norms here exceed 79. On the axis use the exact rule of §1.1. There remain $689\,311$ possible starting sites and $21\,176\,032$ possible jumps out. **None** of the destinations survives. As in §6.6, it does no harm if a composite survives. It gives the impala an extra chance.

The drawing takes $841\,805$ bytes. Checking it took about seven seconds on one CPU core. The file, a short checker and the details of how we drew it are in `verification/island/`. The checker does not even read the two walks. Membership of their common first prime suffices once we have checked the jumps.

Can a single square in a drawing this large make any difference? Uncolour $66\,899\,419i$. Leave $66\,899\,423i$ coloured. Both are Gaussian primes. We have made a hole which an impala can cross in a jump of four. A second checker, written in Lean, accepts the original drawing and rejects this one (Appendix F). Can our particular impala get to the hole? It cannot. We can list all eleven primes in the component of the hole. This suggests a peculiar way to repair our proof. Erase ten more primes (Figure 43).

**How big is the island?** At the $43\,533$rd prime of the longer walk we are at $(310,66\,903\,267)$. From here we can get to $(0,66\,903\,163)$ in 91 more jumps. We can now turn back and follow the mirror image of the route. And we have forgotten thirty primes. Go back to the fork at $(892,66\,902\,183)$. Keep the other ending as well. These thirty primes and the 91 on the way to the axis are all different and all new. The whole picture and its reflection meet only on the axis, giving us
$$
2(62\,636+91+30)-1=125\,513
$$
distinct primes in one component, just from lists of coordinates.

Counting the whole component takes a separate computation. We swept the rectangle
$$
0\le x\le107\,871,\qquad 66\,845\,884\le y\le66\,960\,022
$$
in columns, keeping counts when joining groups. First we used the enlarged graph of §6.6. Then we required each surviving off-axis norm to pass the strong probable-prime tests to the first twelve prime bases. [Sorenson and Webster, Theorem 1.1](https://arxiv.org/pdf/1509.00864#page=2), give the least composite passing all twelve as $318\,665\,857\,834\,031\,151\,167\,461$. Our norms are smaller than $2^{54}$.

Of $12\,312\,402\,208$ sites, $434\,997\,661$ survived the first test. The second removed five of them. Did any of these five actually matter to our impala?

$$
28\,769^2+66\,947\,160^2
=4\,481\,923\,059\,720\,961
=22\,962\,689\cdot195\,182\,849.
$$

In the enlarged graph we started again at this composite. We reached the very same innermost site $(51\,793,66\,845\,892)$ as we did from the first prime of our walk. We lost exactly one site from this component when we removed the composites. We went from $107\,983\,663$ to $107\,983\,662$.

In both counts the component stays within $x\le107\,864$ and $66\,845\,892\le y\le66\,960\,014$. No six-unit jump can take it out through any of the three exposed sides, or anywhere near the diagonal. In the plane we therefore have only to reflect in the imaginary axis. The two copies are joined and have 95 points in common. The enumeration gives
$$
\boxed{2\cdot107\,983\,662-95=215\,967\,229}
$$
primes in this one component. The count depends on the sweep and the primality criterion. The much smaller separation check needs neither.

This is what we bought the impala when we advanced the inner circle by less than one unit beyond the reported reach. We let it choose a new starting point.


## 6.9. Can we give Tsuchimura his numbers back?

There was one comparison I wanted to make. In §2.3 we left Tsuchimura with 38 processors, a moving band and, at $K=32$, an answer after about 80 hours. What would it cost to get the same answer with TileOps?

We have to decide what to compare. In May we timed six annuli near the reported endpoint. One of them contains $22\,774\,773\,820$ Gaussian primes in our octant. It took $98.266$ seconds to process. We could divide these two numbers and compare the result to the number of primes Tsuchimura processed per second. But he also told us **which** prime he could get to that was farthest from zero, and **how many** primes he could reach. Our ordinary report does not even say how many primes there are in the tile.

So in December we added a counting experiment. There are three small problems to solve.

**Where do we start?** Put the inner circle at 101, one unit above the minimum admitted by the release sieve (§3.2.1). Draw the first collar. Now forget about tiles for a moment and mark *all* the primes through the far side of that collar. In the octant there are 634 strictly inside 101 and 59 in the collar. Start at zero and try every jump in this little disk. We can reach all 693. For once, the head start we keep giving the impala costs us nothing.

There is something worth trying on this little set. Can we reach them all without ever jumping towards zero? At $K=32$ we can. In fact we can do it with $K=26$. At $K=25$ we can still get to $(0,79)$, but every possible last jump to it comes from farther out. These are finite checks on the same set of targets (Appendix F).

And the 59 starting primes? Walk round the collar from $103i$ to $72+73i$, visiting them in order of increasing $a/b$. The 58 jumps all fit. Consequently **there is exactly one starting group**. We already have it in the very first tile. We can check this part of a GPU answer before we have switched the GPU on.

**Who counts a prime on the fence?** For $p=(a,b)$ give the vote to tile
$$
\left(\left\lfloor a/256\right\rfloor,\left\lfloor b/256\right\rfloor\right).
$$
As before, every tile that sees the prime uses it to compute connections. Only its owner counts it. In a separate table alongside each report we record how many primes each retained group owns and the point of largest norm among them, if any. Joining two different groups adds their counts and takes the larger maximum. A second connection between the same two groups changes neither number. We count a group with an inner mark even if it has no port. A group without a mark or a port cannot help. It has no way out and no way to start.

**Where can we stop?** This is a reproduction. We know where to put the outside circle. Take $R=2\,823\,061$, the first integer strictly more than one jump beyond the old endpoint. If the full scan finds no crossing, every walk from zero stays inside the disk. Take its last entry into the shell. We already know we can get to each of the 59 possible starts. Thus the part of the origin component in the shell consists of exactly the groups containing at least one of these starts, after joining the reports. Count each such group just once and add 634.

The calculation used $47\,772\,405$ tiles. It gave one joined group meeting the inner collar, none meeting both. Here are the two answers in the convention $0\le a\le b$:
$$
\begin{aligned}
  \text{Farthest prime}\quad &(1\,879\,505,2\,106\,442),\\
  \text{Reachable primes in the octant}\quad &103\,711\,267\,960+634
      =103\,711\,268\,594.
\end{aligned}
$$
Both agree with [Tsuchimura's report, §4](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf#page=10). The origin itself is not counted.

The two total populations, however, disagree. We processed $76\,390$ more primes, including the small disk. Is this a problem? In Appendix D.5 we account for the difference down to the last prime.

Of the $138\,994\,660\,740$ primes in our disk, the GPU is telling me that $35\,283\,392\,146$ are out of reach. At this point I should very much like to ask somebody who has never heard of my tiles.

We ran a second program on a CPU. It starts at zero, tests divisibility all the way up to the square root where necessary, keeps five columns of primes behind it and joins individual pairs across cuts. It gives the same population, the same reachable count and the same last prime (Appendix D.5).

**Could I have sent one bit per prime?** We now know how many different primes there are in the annulus. We also know how many reports we got back in the experiment where all I asked was whether a crossing existed. Count every bit of every report, including the unused slots.
$$
\frac{47\,772\,405\times256\times8}{138\,994\,660\,106}
=0.7038967\ldots\,.
$$
I have not left myself room to put a tick or a cross next to each prime. I can afford to tell my neighbour which of his contacts I have joined together. For the run that gives us the denominator, of course, we have to include the extra table. That takes us to $4.971$ bits per prime. These are averages for the reports alone (Appendix D.5).

And the time? On a machine with one RTX 4090 and an i9-13900KF the three timed scans with the extra accounting took $563.10$, $563.06$ and $563.29$ seconds. Nine minutes and twenty-three seconds to get both of Tsuchimura's numbers back. The corresponding median asking only the crossing question was $510.58$ seconds.

How much of this is finding the primes? Take the run which took $563.102$ seconds. On the GPU we spent $69.469$ seconds crossing out sites and $151.530$ testing the survivors. Together, $220.999$ seconds, or $39.25\%$ of the elapsed time. Imagine being handed the finished bitmap for each tile in turn. Including our little disk we have $138\,994\,660\,740$ primes in our octant. Which $103\,711\,268\,594$ can we get to? Joining primes on individual tiles took $118.667$ seconds on the same GPU. We still have to make the reports and put the tiles together.[^what-time]

[^what-time]: The intervals are measured by events on the CUDA compute stream. They are for this particular run. A sum of device times divided by the elapsed time on the host does not tell us how much faster a different algorithm would have been. `paper/evidence/source32/timers.py` gives the breakdown for all six timed runs.

It is very tempting to divide 80 hours by 563 seconds. I did. One gets about 510. We have changed the algorithm, the machines, the implementation and the stopping rule. In particular, I got to read his answer before deciding how much of the plane to give my program. What we can measure on the same machine is the price of asking the second question (Appendix D.5).


## 6.10. One way in

We have hardly said anything about the other large annulus since §6.3. Let us go back to $R_{\mathrm{inner}}=855\,000\,001$ and let the impala jump $\sqrt{40}$ units at a time.

Start from $(599\,521\,883,609\,588\,812)$. I can get to
$$
T=(599\,595\,644,609\,775\,515)
$$
in $162\,855$ jumps. Of these, $58\,061$ take us closer to the origin. We visit $162\,856$ different Gaussian primes. The walk fits inside an annulus of width $184\,847$ and crosses it.[^forty-walk]

Could I have got to the same $T$ with jumps of six? Give me the list of primes and I can tell you very quickly that this particular walk will not do. On the seventh jump we move two units to the right and six units up. In all, $38\,672$ jumps have squared length 40.

This still leaves me the option of getting to $T$ by a different route. So let us start at the other end of the list.

![The last four primes we visit are $P,A,B,T$. The fourth prime in the dark group, $C$, does not occur on our walk. Coordinates are relative to $T$. The four disks of radius $\sqrt{40}$ cover 274 lattice sites, counting a site only once. At $K=36$ use the dark edges. At 40 add the two green edges. The dashed edge needs 50.](../figures/last-four.svg){width=100%}

At six units I can get from $T$ to $B$ and $C$, from $B$ to $A$ and between $B$ and $C$. Can I get to a fifth prime? The **entire component** of $T$ has four primes. We are free to go inside the inner circle, outside the outer circle, even to the other seven octants. It will do us no good.

Here is a short proof. Mark every lattice point within $\sqrt{40}$ of at least one of $A,B,C,T$. Of the 274 points, 269 have composite norms. The other five are the four we started with and $P$. All the coordinates are far from the axes. The only jump from $P$ into the four is $(6,2)$ to $A$. We need $K=40$ for that one. At $K=39$ we are still stuck.

So there is one thing I can tell you about *every* walk from the inner collar to this particular last prime. However often it turns round, however early it leaves the path in my file, it must at some point jump from $P$ to $A$.

We can be a little more precise. From $P$ I need at least three jumps to reach $T$. There are exactly two ways to do it in three. The file gives $P,A,B,T$. I could equally well have gone $P,A,C,T$. The point which is missing from the walk is what makes the alternative possible.

The entrance remains unique all the way to $K=49$. Any two Gaussian primes in this neighbourhood have odd norms, so a jump between them has even squared length. None of $42,44,46,48$ is a sum of two squares. At 50, $Q$ can get us in as well. Whether we can get to $Q$ is, of course, another question.

## 6.11. Half a unit

Now, suppose I am a rather nasty person and remove the jump from $P$ to $A$. Both primes stay where they are. You can use either of them in any other jump you like. The annulus still starts at $855\,000\,001$ and is still $184\,847$ units wide.

Can you cross it?

I had a file with $162\,856$ primes in it and an argument that you could never get to the last one. This seemed a good time to look at the other $162\,855$.

Go back twenty jumps from $T$. You are at a prime I shall call $F$. From here I can take you to two other primes,
$$
  U=T+(41,-41),\qquad V=T+(56,-56).
$$
It will take us 35 jumps to get to $U$ and 29 to get to $V$. Neither route visits $P$. Both cross the annulus.[^forty-fork]

![Keep the first $162\,835$ jumps. Here are three ways of finishing. On the left, one dot per prime visited after the fork at $F$, with $F$ itself included. We have drawn only the jumps we take. On the right, the extra width we can allow if we insist on finishing at the indicated prime. The labels are rounded to three decimal places.](../figures/last-metre.svg){width=100%}

Three different primes. All on the same straight line. And for some reason all give me exactly the same answer on the command line.

The command line wants an integer.

Let $T=(a,b)$. If I move $d$ units to the right and $d$ units down, the difference in squared distance from the origin is
$$
  N(T)-N\bigl(T+(d,-d)\bigr)=2d(b-a-d).
$$
Take $d=41$. We have lost $834\,746\,060$. Divide by $|T|+|U|$ to get the difference in *distance*. We have lost a little less than half a unit.

So let us move the outer circle half a unit. The walk to $T$ still crosses. The other two no longer do. And we have a rather good question for a computer. Could we be missing yet another way across?

## 6.12. Forty-one

I would like to try the little example at the end of §4.6 again. We used two circles of radii 19 and 24. Let us give ourselves a little more room.

$$
   855\,000\,000\le |z|\le855\,184\,849 .
$$

Please note the last digit of the first number. I have moved the inner circle *towards* zero by one unit. Put an impala at the first prime in our file. It is $4.62657\ldots$ units beyond the new inner circle. We can still start there.

I shall now give you an impala that can jump $\sqrt{41}$ units. Off we go. Same $162\,855$ jumps. At $T$ we are $6.409060\ldots$ units short of the outer circle. How far can we jump?

$$
   \sqrt{41}=6.403124\ldots
$$

Oh dear. Let us go back to the beginning and try again with $\sqrt{42}$.

Which of the $162\,855$ jumps will we change?

We can leave them all alone. Indeed, *nowhere in this annulus* can we make a jump we could not have made before. Yet we have just crossed it.

Here are the three gaps. For each I have written down the first integer $K$ for which the prime would be in the outer collar.[^forty-move]

\begin{center}
\small
\setlength{\tabcolsep}{10pt}
\begin{tabular}{@{}crr@{}}
\hline
Prime & Gap to the outer circle & First $K$ \\
\hline
$T$ & $6.409060\ldots$ & 42 \\
$U$ & $6.897110\ldots$ & 48 \\
$V$ & $7.075664\ldots$ & 51 \\
\hline
\end{tabular}
\end{center}

At 48 we can do something else. We can cross without having to jump from $P$ to $A$. We can finish at $U$. In going from 40 to 49 we have not acquired a single new edge. At 50 we do. The last line of the table tells us only about $V$.


## 6.13. Both primes are on my farm

Go back to the first row of Tinsman's table in §6.4. Let us borrow his last prime. Exchange the axes to bring it into our octant,
$$
E=(3\,587\,889,\ 24\,023\,000).
$$
I am going to put the impala straight on $E$. For the moment we need not concern ourselves with how it got there.

Give it jumps of length at most $\sqrt{34}$. I would like to get to two primes on the same farm,
$$
P=E+(8,0),\qquad Z=E+(-48,-54).
$$
Which will be easier?

From $P$ I can get to $Q=E+(9,-3)$. From $Q$ I can get to $P$. This concludes the list of places I can get to from $P$. Between them the two disks of radius $\sqrt{34}$ cover 146 lattice sites, and we have a divisor of the norm for each of the 144 other sites. The jumps are reversible. I cannot get to $P$ from $E$.

Draw the two circles with radii 101 and $24\,289\,458$. The second is the first circle of integer radius more than one jump beyond $E$ (Appendix D.6). Now $P$ has an outer mark. $Q$ does not. The two make up one of the groups in our report. It has no port at all. Increase the squared jump length to 39 and we still cannot get out of this pair. At 40 there is just one way out, from $Q$ to $E+(11,-9)$.

Back to 34, and to the other prime. I can get to $Z$ in 43 jumps.

![All the shortest walks from $E$ to $Z$. The dots on the right are the possible landings from jump 34 onwards. The solid line is the left edge of our tile. The dashed line is the edge of the five-unit margin. In the table below the drawing, we have put back all the dead ends.](../figures/turn.svg){width=100%}

It is worth asking the farmer. His square has lower left corner $(3\,587\,840,24\,022\,784)$. In his coordinates $E$ is at $(49,216)$ and $Z$ at $(1,162)$. He has even been allowed five extra units on each side. Clip the resulting square to the annulus from 101 to $24\,289\,458$. Starting at $E$ he can reach 184 primes, including $E$ itself. After 34 jumps there is nowhere new to go. He cannot get to $Z$.

Perhaps we should have given him a larger margin. How large?

**A sharp answer for one pair.** Start again at $E$. This time remove every restriction on where the impala may land, except that the landing must be prime and the jump must fit. Write a zero at $E$, a one at each prime one jump away, a two at each new prime we find from these, and so on. To get as far as 43 we had to ask about $7\,031$ different lattice sites. We wrote numbers on 261 of them.[^detour]

Now take **any** walk from $E$ to $Z$. You may leave the picture altogether. Stop when you first see the number 42. Go back to the last time you saw 34. What can you have seen in between?

The number can go up or down by at most one on a jump. So in between we have at least seven consecutive landings, all numbered 35 to 41. Figure 30 gives the distance to our fence of the nearest prime with each of these numbers. Every one of the primes is to the left of the fence. At 38 the nearest one is **17 units** to the left. You have to go at least that far out, however long a walk you are prepared to make.

Sixteen units of margin will therefore fail. Seventeen will do. There are 120 ways to make the first 34 jumps of a shortest walk, all arriving at $E+(-54,-42)$. From there we have six choices of how to finish. Four fit in the enlarged halo. The other two take us one unit farther out. So with a margin of 17 we get 480 shortest walks. With 18 we get all 720.

**How did we manage with five?** Ask the farmer next door.

Number the 17 ports on the common side starting at one. Our group containing $E$ has just one of them, number 13. The group containing $Z$ has number 11. Our neighbour says that 11 and 13 belong to the same group. This is all we needed from him.

Unless we also wanted to know how many primes there were. He says that his group owns 836 primes and reaches ports 4, 5, 10, 11 and 13. Here is our end of the conversation, using the group numbers of the GPU.

\begin{center}
\small
\setlength{\tabcolsep}{8pt}
\begin{tabular}{@{}lrrrrr@{}}
\hline
Port & 4 & 5 & 10 & 11 & 13 \\
Our group & 17 & 17 & 25 & 29 & 28 \\
Primes we own in it & 249 & 249 & 20 & 23 & 180 \\
\hline
\end{tabular}
\end{center}

Add up the bottom row, add the 836, and we get $1\,557$. This is wrong. We have counted group 17 twice. The two reports together account for
$$
836+249+20+23+180=1\,308
$$
different primes in this group. I can now throw away the reports, take the union of the two halos and count directly from $E$. I get $1\,317$.

Nine of them belong to somebody else. All nine are just over the bottom fence of our neighbour's farm. Tile $(14\,014,93\,838)$ is responsible for them.

Which of the $1\,317$ is farthest from zero? $E$ itself. None of them has an outer mark. This last observation is about two farms. We shall have to ask rather more farmers to establish it for the whole component.

How long did it take the impala to get to $Z$? We cannot tell from these two reports. We had to go back to the primes for that.

[^detour]: See `verification/source32/turn/` for the search, the divisors and the two-tile check. The Lean proofs in Appendix F start from the coordinates. In particular the lower bound of 17 applies even to a walk in the whole plane. The walks attaining it stay inside our annulus.

[^forty-walk]: See `verification/direct-walk/k40.json`. For Figure 28 the file `exit.csv` in the same directory gives a proper divisor for each of the 269 composite norms. The local argument can be checked independently of the long walk.

[^forty-fork]: The file `last-metre.json` records only the new branches, in coordinates relative to $T$. Run `last_metre.py --search` in `verification/direct-walk/` to find both routes from $F$ again and check all three walks. The search box suffices for these two paths. It cannot exclude a fourth one.

[^forty-move]: For $R=855\,184\,849$ the last column is $R^2+N(z)-\lfloor\sqrt{4R^2N(z)}\rfloor$. One can check the three thresholds with `moving_collar.py` in `verification/direct-walk/`. To move the circle and the collar separately, open the experiment in `paper/evidence/finish/`.

[^results-data]: The accompanying `paper/evidence/runs.csv` identifies the October selection. The scripts in the same directory reconstruct the grids and boundary intervals and replay both archived paths and the retained sample sets. The new scans are in `paper/evidence/release/`. See `paper/evidence/source32/` for the extra measurements in §6.9.

[^search-time]: See `paper/evidence/search-cost/` for the campaign windows, the 139 rows and the stopping point used for the partial time. The executable timer excludes compilation and separate postflight checks.
