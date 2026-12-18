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

**A suggestion for the reader.** If you have come here from the two farmers, try the first two jumps *between groups* in Appendix D.4. They take you out of a tile and straight back into it. If you have come here from Tsuchimura, try §6.9. We shall try to get his numbers back, run over by $76\,390$ primes and have to account for all of them. For the difference between getting across and getting there, start in §6.4. It takes us almost to the end of this section to get to the first prime in the table there. And if you are wondering what we lost when we threw the primes away, try §7.5.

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

The neighborhood explains what was localized. Figure 26 shows four selected negative positions between two positive observations. The first negative lies 64 radial units after the preceding positive, and the last lies 64 units before the following positive. Moving the annulus changes its inner and outer collars together. It therefore changes the question, even though $K$ and $W$ remain fixed.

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

If I keep the radii to myself, we have to find them again. Just two of the searches, on 7 and 8 May, comprise 139 primary scans. Their two elapsed windows add up to 12 hours 51 minutes 8 seconds. We met the selected shell on scan 31 of the second search, 2 hours 51 minutes 7 seconds into that search, and kept going. The positive on the right of Figure 26 is one reason I am glad we did. These windows include overheads and exclude the break between them. They account for this part of the search only.[^search-time]

## 6.3. Scale and search outcomes at K40

The selected K40 negative at $R_{\mathrm{inner}}=855\,000\,001$ and $W=262\,144$ processed $2\,689\,814\,835$ tiles, about 93.2 times the lower-K36 workload. It produced and ingested every tile in $2\,362\,351$ columns, with early exit disabled and zero recorded device and host overflow. Its RTX 4090 engine total was $32\,931.843$ s, or $9.148$ hours. This is the run of 16 May. In October we independently regenerated the 512 sampled TileOps (Appendix C.4).

At 256 bytes apiece the reports alone would fill $688.6$ GB. Where did we put them? We used the same space on the device for one slab after another. And on the host, once we had joined a column to its neighbour, we could throw the old reports away.

Its source is identified as `7ddbc3f25d7f`, but its boundary evidence has the qualification described in Appendix C.4. The original runtime enabled the BZ override for nonsquare K40. The saved postflight pass selects a separate external BZ record that reports clean boundary intervals; selecting that record does not remove the override from the execution. The full counts and sample audit support the detector observation. We have since recomputed both boundary intervals independently using only integers. Each consists of a single number congruent to 3 modulo 4, so neither contains even a lattice norm (Appendix C.4). This resolves the arithmetic question. The original runtime setting remains part of the record.

**I would like to see this one again.** On 17 December I repeated the whole scan with an integer boundary check in the program and no override. Same $2\,362\,351$ columns. Same $2\,689\,814\,835$ tiles. Again a negative, with no reported overflow. It took $31\,018.998$ engine seconds on an RTX 4090. Of the 512 reports I asked the CPU to regenerate, 85 were already in the May sample. Appendix C.4 compares the two sets. Even together, they tell us very little about the other $2\,689\,813\,896$ reports.

Width was an important search parameter. The selected full negatives moved from $R_{\mathrm{inner}}=979\,500\,000$ at $W=32\,768$, through $940\,625\,000$ at $W=49\,152$, to the wider $262\,144$ cases at $870\,000\,000$ and $855\,000\,001$. The first two are historical detector records with unknown build revisions. This sequence describes chosen successful tests, not a threshold curve: both the graph and the collars change when the annulus moves. It also does not make the total search cost equal to the cost of the final selected negative.

Back in May we also tried $R_{\mathrm{inner}}=840\,000\,000$ and $W=720\,896$. The program eventually returned `SPANNING` after $71\,493.7$ engine seconds, or about $19.86$ hours. Before stopping it ingested $5\,595\,879\,483$ of $7\,263\,478\,353$ active tiles, approximately $77.0\%$ of the grid. It had already produced another $143\,876$ reports beyond the stopping column. We kept neither a detailed profile nor a path we could check independently.

At the same inner radius, the separate $W=786\,432$ attempt reached its external $7\,200$-second limit without a final verdict. Its missing completion counters cannot be treated as a zero-work measurement. Neither attempt superseded the selected $855\,000\,001$ negative with a closer separating shell. Their inclusion matters: a long prefix without a crossing may later become positive, and a timeout establishes neither outcome. Searching is expensive even when the final result table contains only a few successful geometries.

Appendix D preserves the full-scan timing and memory analysis, matched early-exit comparisons, cross-host observations and monetary-cost limitations. These measurements retain their distinct workloads, evidence grades and timing boundaries.

## 6.4. How far could the impala actually get?

There is now a very good use for the path at $80\,000\,000$.

On 8 December 2026 [John Tinsman](https://doi.org/10.20944/preprints202612.0779.v1) posted a preprint reporting the following exact endpoints (v1, Table 3), for which he had [deposited certificates](https://doi.org/10.5281/zenodo.24600452) on 27 November. His starting prime is $1+i$. For these jump limits adjoining zero gives the same reachable primes. All the primes one jump from zero already belong to the component of $1+i$ (§4 and Appendix F).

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

**What was checked here?** We recomputed the three norms, proved the primality of the points, checked the rounding and excluded all 174 possible displacements leading strictly farther out in one permitted jump from the three listed points. A walk might still go sideways, turn inwards and emerge farther out somewhere else. Starting with just the coordinates, we looked for our own ways of getting there at $K=34$ and $36$ (§6.15). We also used the coordinates to choose where to look for upper bounds (§6.16). The earlier annulus searches used neither piece of information. In a separate experiment we read Tinsman's actual certificates (§6.17).

How little does the check of the immediate neighbours tell us? Set $K=4$. Starting at $(1,1)$ we can follow
$$
(2,1),(3,2),(5,2),(5,4),(6,5),(8,5),(8,7),(10,7),(10,9).
$$
We have got to squared radius 181. Six lattice sites lie within one jump of $(10,9)$ and farther from zero. All six are composite. Go back to $(10,7)$ and turn right instead of going up. We get to $(12,7)$, of squared radius 193. Even knowing how to get to $(10,9)$ and exhausting its outward jumps was insufficient.

**How do the two computations meet?** Tinsman cites the [May ledger](https://github.com/buildoak/gaussian-moat-cuda/blob/1dc2fd5fd0d8296861ebd0d9a2162bff3198b1cc/reference/cuda-band-results-ledger.md) for the two large static annuli (his reference 7). The separate software reference 8 leads to the project page. In §3.2 he credits the [GPU sieve in this project](https://github.com/buildoak/gaussian-moat-cuda/blob/1dc2fd5fd0d8296861ebd0d9a2162bff3198b1cc/tiles-maxxing/cuda-campaign-v2-sqrt-36/src/kernel_sieve.cu#L17-L62), including the split and inert cases, the cutoff at $10\,000$ and the hash and witness table used in the primality test. The underlying test is due to Forišek and Jančina. Our [table header](https://github.com/buildoak/gaussian-moat-cuda/blob/1dc2fd5fd0d8296861ebd0d9a2162bff3198b1cc/tiles-maxxing/cuda-campaign-v2-sqrt-36/include/cuda_campaign/fj64_table.cuh#L1-L4) gives its source. His reported factor of about $3.5$ compares that sieve stage to his own earlier sieve.

His tiles are joined by testing possible jumps at seams. Overlapping radial slabs are matched by prime coordinates. Both ideas occur in our [March draft, §3](https://raw.githubusercontent.com/buildoak/gaussian-moat-cuda/a53ee9f17edcab31fc11314cf2b3bc2756651d42/research/2026-03-23-gpcto-methods.pdf#page=5), the latter as an alternative. By [2 May](https://github.com/buildoak/gaussian-moat-cuda/blob/8c91a869d228c85ed684cfcba0076cf1627aff17/tiles-maxxing/cpp-campaign-v2/src/compositor.cpp#L196-L204) my two neighbours were already matching ports by their position in a list. Each had made the list for himself, in the very same strip (§3.2.3). His adaptive corridors and the work of accounting for every possible escape from a candidate region address a further problem. To give an exact endpoint one needs both a route to that prime and an argument that every route to a more distant prime fails.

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

It is tempting to go up six instead (Figure 27). Indeed, of the 112 possible nonzero displacements from $P$, this is the *only* one which takes us into the outer collar for width $15\,788$. It takes us to
$$
(6\,707\,371,79\,734\,162),\qquad
|P+(0,6)|^2=5\cdot1\,280\,505\,083\,114\,777.
$$
As for $T$, it has exactly one prime neighbour. We have just come from it. The arithmetic, the enumeration of jumps and both walks are checked in Lean. We have exhausted the possibilities for one more jump from $P$. We have said nothing about the impala which turned left ten thousand jumps ago, or started somewhere else.

![One more jump. Offsets are measured from the old endpoint $P$. The two circles have radius six about $P$ and $T$. The enlargement shows the eight lattice sites within six of $P$ that reach the outer collar at width $15\,787$. Only $T$ is prime. At $15\,788$ only $C$ is far enough, and its norm is a multiple of five. Neither statement excludes a different route.](../figures/last-jump.svg){width=100%}

**To rule those out we have to go back to the whole annulus.** By the way, where did I get the coordinates of these $10\,332$ jumps? I have taken some pains to leave them out of the 256 bytes.

At $15\,787$ we kept $54\,719\,679$ joins between groups. Following 189 of them took us to 157 farms. We went back to those farmers, generated their primes again and looked for a walk on that little piece of land. We shall have occasion to go back to it once more.

At $15\,788$ we ran out of the 40 GiB I had allowed the program. In asking for a possible route I had made it remember exactly the sort of history I had spent the better part of §3 teaching it to forget. There was a rather obvious question to ask first. Was there a walk to print?

So we did the ordinary scan, keeping the joins on a second pass only in the event of a positive (Appendix D.4). At $15\,788$ the full scan of $15\,450\,740$ tiles gave a negative. It passed the 512-tile audit.

This time we can say something about *every* integer width, subject to the faithful execution of that negative. For fixed inner radius $80\,000\,000$ and integer $W>12$,
$$
\boxed{\qquad\text{there is a crossing}\quad\Longleftrightarrow\quad W\le 15\,787.\qquad}
$$
To see this, follow any crossing of a wider annulus. Stop the first time the path reaches the last six units of the narrower one. The preceding point was strictly inside the start of that collar. Since a jump gains at most six in radius, the new point cannot have left the narrower annulus. The inner collar has stayed put. This proves the downward implication, even at widths too small for the production grid. Take its contrapositive for the negative. The picture changes completely when we move *both* circles, as we did in Figure 26.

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

**Where do I put the line?** The first rectangle we tried ended at $x=98\,303$. So did the part of the component we had found. We made the rectangle wider. This time the component stopped at $107\,864$ and we had seven columns to spare.

On squared paper paint the sites left by the test of §6.6. Paint every little square touched by a jump between them. Put a pencil on the outside edge of this patch of paint and follow it all the way round. It took $223\,151\,856$ strokes.

Suppose I leave a patch of blank paper and come back to it a million strokes later. Can I rub out the million strokes and join the two ends through the patch? There is one thing I had better be careful about. I may have just gone round $A$. Draw a ray from $A$ to the right. Keep the number of times we cross the ray the same modulo two. Looking for connected patches of blank paper in squares of side 128 left us with $3\,367\,064$ strokes.

Each stroke is one unit up, down, left or right. Four strokes to a byte. Add a 39-byte header and we can send you the line. How much do you need to believe about the way we found it?

![The longer walk, inside the coloured set. The dashed arcs are $65\,536$ units apart. On the right we have moved to a prime $P$ near the edge of the set, away from the walk. A jump of length six can reach 66 uncoloured sites, marked by crosses. None is prime. The prime $Q$ is six units to the right and two above $P$, just out of reach. The coloured set can contain several components.](../figures/island.svg){width=100%}

Start again with just the line. In each column colour the sites inside it, recording them as intervals. Figure 28 shows a little piece of the boundary. For instance, suppose the impala intends to jump four units to the right. It can go at most four up or down. Shorten each coloured interval four columns to the right by four at either end. If our height still belongs to one of these intervals, we cannot jump out that way. Do the same for the other twelve horizontal offsets using $\lfloor\sqrt{36-a^2}\rfloor$ at offset $a$. Ignore destinations outside the folded octant.

This leaves $17\,142\,398$ of the $5\,391\,421\,281$ coloured sites to examine. Reject off-axis norms with a divisor from 2 through 79 or failing the base-two Fermat test of §6.6. All norms here exceed 79. On the axis use the exact rule of §1.1. There remain $689\,311$ possible starting sites and $21\,176\,032$ possible jumps out. **None** of the destinations survives. As in §6.6, it does no harm if a composite survives. It gives the impala an extra chance.

The drawing takes $841\,805$ bytes. Checking it took about seven seconds on one CPU core. The file, a short checker and the details of how we drew it are in `verification/island/`. The checker does not even read the two walks. Membership of their common first prime suffices once we have checked the jumps. In Appendix F.4 we change the drawing a little and check the separation itself in the Lean kernel.

Can a single square in a drawing this large make any difference? Uncolour $66\,899\,419i$. Leave $66\,899\,423i$ coloured. Both are Gaussian primes. We have made a hole which an impala can cross in a jump of four. A second checker, written in Lean, accepts the original drawing and rejects this one (Appendix F). Can our particular impala get to the hole? It cannot. We can list all eleven primes in the component of the hole. This suggests a peculiar way to repair our proof. Erase ten more primes (Figure 65).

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

What if I give it one jump of $\sqrt{40}$? We got it off the island and landed on one which at six had just four primes (Figure 66). And what about $P$ in Figure 28? Can we actually get there to make the jump to $Q$? See Figure 67.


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

We ran a second program on a CPU. It follows the component of $1+i$, checks that it contains all six possible first landings in the octant, tests divisibility all the way up to the square root where necessary, keeps five columns of primes behind it and joins individual pairs across cuts. It gives the same population, the same reachable count and the same last prime (Appendix D.5).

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


What would the next line of the table cost? I tried it at $K=34$. It took a little over nine hours. The two answers, and the reason I have rather more confidence in one than in the other, are in Appendix D.6.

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

Yes.

I should have asked where you would like to finish.

**Near $T$.** Put the octant on 64 machines, if you have them. Cut it by the first coordinate, number the pieces from 0 to 63 and give each machine one piece. Our walk lives entirely in the last one. First let us ask for an answer in that piece. You can start anywhere on the inner collar, go in and out of the piece as often as you like, and you must have $x\ge595\,312\,262$ at the end, after folding.

There is a fourth road from $F$. It takes 31 jumps to
$$
 D=T+(48,-50).
$$
It misses the finish. To see by how much, write down the width at which a prime $X$ would just make it into the outer collar,
$$
 w_X=\sqrt{N(X)}+\sqrt{40}-855\,000\,001.
$$
I have kept twelve places to show just how little room we have. All comparisons were made with integers.
$$
\begin{array}{c@{\qquad}r}
T&184\,847.915494814941\ldots\\
U&184\,847.427444735786\ldots\\
V&184\,847.248890810952\ldots\\
D&184\,845.918052445851\ldots
\end{array}
$$

How do I know when to stop making this list? I asked for the farthest point I could get to if I were allowed to **visit** $T,U,V$ but had to **finish** somewhere else in the last piece. The answer was $D$. Then I asked for the farthest one I could get to if I were allowed to finish anywhere in that piece, but could never make the jump between $P$ and $A$. The answer was $U$.[^sixty-four]

So at widths $184\,846$ and $184\,847$ we have just three choices in the last piece, up to symmetry. At $184\,848$ we have none. For $w_U<w\le w_T$ we have to get to $T$. And now we have to make that particular jump into $A$, or one of its reflections. At $w_U$ we can already do without it.

The jump is indispensable for a whole interval of widths. There isn't a single integer in the interval.

**Anywhere.** Now let me give you the answers from the other 63 machines.

![At left, the width $w_X$ for the best point reported separately by each of the 64 pieces, before joining. Piece 63 contains $T$. Piece 10 contains $J$. At right, coordinates near $J$ at equal scale in both directions. The green band starts one jump inside the outer circle at width $208\,012$. The three widths at the bottom are rounded.](../figures/ends.svg){width=100%}

I could move the circle *another twenty-three thousand units* and still get across.

Start at $(98\,285\,235,849\,332\,104)$. In $184\,312$ jumps, of which $67\,136$ take us inwards, we can reach
$$
 J=(98\,423\,873,849\,525\,442).
$$

How much of this walk should we throw away if we want another finish? Try **three jumps**. Write the next few coordinates relative to $J$. We have got to $(2,-14)$. From here go to
$$
\begin{array}{llll}
(0,-10),&(-3,-5),&(0,0)=J,\\
(7,-11),&(11,-7),&(14,-2)=L,\\
(7,-11),&(11,-7),&(17,-9),&(20,-4)=H.
\end{array}
$$
The first two give exactly the same number of jumps. For the third we pay one extra. Here are the widths.
$$
\begin{array}{c@{\qquad}r}
J&208\,012.409156635343\ldots\\
L&208\,012.033673057768\ldots\\
H&208\,010.737488351657\ldots
\end{array}
$$

Leave $J,L$ on the graph, skip them when taking the maximum and join all the pieces again. This time the answer is $H$. Thus for integer widths $208\,011$ and $208\,012$ there are **exactly two** possible last primes in the octant. For $w_L<w\le w_J$ there is just $J$. Above $w_J$ we cannot cross at all. The first integer width we cannot cross is $208\,013$. Here, as in the last piece, the upper bounds depend on the calculations in Appendix D.7. For the other direction we have the walks.

We have been rather fortunate. In Figure 31 one bar suffices to give the right answer. No matter how we put the machines to work, I would strongly advise against a program which took their best answer and went home. It is precisely the trip from one piece to the next and back again which took us so long to learn to remember.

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

For finishes in the last piece this table tells the whole story from 40 to 49. At 40 and 41 there is no such finish. From 42 to 47 it has to be $T$. At 48 and 49 it can be $T$ or $U$. Even with a jump of seven, $D$ is short of the new outer collar.

**Did we really have to say “in the last piece”?** For that outer circle we did. The impala in piece 10 would have crossed already. So leave the inner circle at $855\,000\,000$ and move the other one to
$$
855\,208\,014.
$$
Our walk to $J$ starts $6.025773\ldots$ units beyond the inner circle. It still fits. This time you may finish anywhere. For $40\le K\le47$ we cannot cross. At 48 and 49 we can, and we have to finish at $J$ up to symmetry.

There is no need to repeat the search ten times. If we start on or beyond the old inner circle, we start at most six units past it, even at 49. If we ever go inside, take the first landing after the last such visit. Whatever the allowance, the longest actual jump is still $\sqrt{40}$. So we can apply the old bound to the rest of the walk. All we need to do again is the arithmetic at the two ends.

**What about this prime?** Go back to the original inner circle and take width $208\,011$. There is a perfectly good Gaussian prime eight units to the left of $J$,
$$
 W=J+(-8,0),\qquad w_W=208\,011.488455535843\ldots .
$$
It is farther out than $H$. It is in the finishing collar. How did we manage to overlook it?

![In blue, one of the four shortest walks from $C$ to $W$. Here $C$ denotes the prime $J+(-34,-26)$. All 49 edges of this component are drawn. The three endings from Figure 31 are included for scale. At right, the distance from the inner circle to $C$ compared with the width of the starting collar.](../figures/neighbour.svg){width=100%}

Try every jump from $W$ and keep going. There are only 24 primes in the whole component. Their neighbourhoods cover 981 lattice points. We can check all of them without knowing anything about the search of the large annulus. The prime nearest the origin among the 24 is $C$ in Figure 32.

Keep the outer circle at $855\,208\,012$. Move the inner one all the way out to $855\,207\,971$. We are still short of $C$, by less than two hundredths of a unit. One more unit and I can start at $C$ and get to $W$ in eight jumps. There are exactly four ways to do it in eight.

Look at the second to last jump of the blue walk. From $(-19,-1)$ to $(-14,-2)$ we have lost $714\,812\,316$ in squared distance from the origin. We have had to go inwards. I can offer you as many extra jumps as you like. You will still have to make this one. Try getting into the three primes $(-14,-2),(-10,-4),W$ any other way. The same check gives all the integer inner radii at which we can finish at $W$ with the outer circle fixed as above, from $855\,207\,972$ through $855\,208\,006$ inclusive. Here we are testing the two distance inequalities directly, even when the collars overlap. At $855\,208\,000$ we may already start and finish at $W$ without making a jump. At $855\,208\,007$ we have left $W$ behind.

At $K=47$ the whole road to $J$ was already there. At 48 the finishing collar reached it. When we moved the inner circle from $855\,207\,971$ to $855\,207\,972$ all 24 primes stayed put. This time it was the starting collar that reached $C$.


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

The number can go up or down by at most one on a jump. So in between we have at least seven consecutive landings, all numbered 35 to 41. Figure 33 gives the distance to our fence of the nearest prime with each of these numbers. Every one of the primes is to the left of the fence. At 38 the nearest one is **17 units** to the left. You have to go at least that far out, however long a walk you are prepared to make.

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

## 6.14. Eleven jumps in the wrong direction

Here is another question I cannot answer from a TileOp.

Start at $Z$ and walk back to $E$. Each time you jump *towards the origin*, pay me a dollar. The distance that matters is the distance from zero, wherever you happen to be on the farm. $E$ is more than 60 units farther out than $Z$.

How little can you pay me?

I can offer you a walk for eleven dollars. And, having looked at all 720 shortest walks, I can tell you exactly how much I would collect on each of them.

\begin{center}
\begin{tabular}{@{}lrrrr@{}}
\hline
Jumps towards zero & 11 & 12 & 13 & 14 \\
Walks of length 43 & 135 & 315 & 225 & 45 \\
\hline
\end{tabular}
\end{center}

That is a fairly unsatisfactory answer to the question I asked you. I never told you to hurry.

**What if we go the long way round?** Reverse the walk again. From $E$ pay a dollar for every step *away* from zero. It is the same bill, read backwards. Now give each prime two numbers. The first number is the one we used earlier, the fewest jumps from $E$. Call the primes numbered $j$ layer $j$.

For the second number imagine stopping everyone on their first arrival at layer 43. Write on each prime the least price for reaching it under this rule. We have only 261 numbers to write down. And there is a nice way of checking them. Start at zero dollars on $E$. For every possible jump $p\to q$ out of layers 0 to 42, check
$$
c(q)\le c(p)+{\bf 1}_{N(q)>N(p)}.
$$
Thus nobody can get to a prime for less than the number written on it. To see that somebody can, follow the saved predecessors back to $E$ along equalities.

There are 18 primes in layer 43. Six cost ten dollars. All the others cost at least eleven. What is so special about the six? **Every one is nearer to zero than $Z$.** Even the largest of their norms is $523\,512\,876$ short of $N(Z)$.

Take any walk from $E$ to $Z$. It must visit layer 43. Stop at its first such visit. Either I have my eleven dollars already, or you still have to move outwards at least once. You may now leave the picture altogether. It will do you no good.

![At left, the four ways of entering one particular prime and the next four jumps on any simple path to $E$ from $Z$ or $1+i$. Coordinates are offsets from $E$. At right, the radius along one 43-jump path from $Z$ to $E$, less the radius of $Z$. Each red bar costs one dollar.](../figures/retreat.svg){width=100%}

**Can I at least have a break?** What bothered me about the walk in the picture was having to make five of the eleven payments one after another.

Take out $G=E+(-34,-38)$. I can get to just 164 primes from $E$, including $E$ itself. We know the complete list of neighbours of each. The only way out had been through $G$. Neither $Z$ nor $1+i$ is on the list.

Now put $G$ back. On any path from either starting point to $E$ which never visits a prime twice, I have to enter $G$ from one of the four black dots in the picture. There is just one jump from $G$ into the 164. The next three primes each have exactly two neighbours. I have just come from one of them. So I have to take the other.

All five jumps, counting the one into $G$, take me nearer to zero. I lose more than $11.23$ units of radius in the process. The walk in the picture never makes six such jumps in succession. Five is therefore best possible for a simple path from $Z$ to $E$.

Can I have everything at once? Forty-three jumps, seventeen units of my neighbour's farm, eleven dollars and never more than five payments in succession?

Yes. In **90** different ways. Every one of the 135 cheapest shortest walks has longest run five. Of these, 45 need the eighteenth unit of land.

What if I allow the impala to visit a prime more than once? Replace each of its eleven inward jumps $p\to q$ by $p\to q\to p\to q$. Now it makes 65 jumps, pays 22 dollars and never pays more than twice in succession. Two cannot be improved. After the **last** visit to $G$ the first two jumps are still compulsory.[^inward]

## 6.15. I said I would put the impala there

I have so far been delivering the impala to $E$ myself. This is convenient if you want to ask a question about the next 43 jumps. There remains the small matter of getting it there from $1+i$.

For this purpose I need very little of Tinsman's paper. I need two integers from his table. They tell me where to start.

**Why start at the far end?** Suppose we try it the other way round. I have the whole plane to choose from. I would like to get to one particular prime some 24 million units away. How do I know which way to turn? Start at $E$ and give me any route back. The moment I get within one jump of $1+i$ I can stop. There is another advantage. All the difficult choices near $E$ come at the beginning of the search, when I am still quite happy to throw the whole thing away.

I am going to insist on staying in the octant and no farther from zero than $E$. If we get stuck I shall learn nothing. If we get through we shall have the walk.

Put $E$ on a list. Take the prime on the list nearest to zero, remove it and try all its jumps. For each new prime we find, remember where we came from and put it on the list. A very good way of wasting memory at this point is to keep a pointer to the father of every prime we have ever met.

Which of these fathers do we still need? The ancestors of the primes left on our list. If the last child of a prime disappears and we have finished with the prime itself, we can give its place back. Occasionally the grandfather can then go as well. Keep the bit which says that we have already tried a site. One bit per possible landing suffices for this purpose. We allocate the bits a square at a time as the impala comes to them.

There is a second way of throwing things away. Stop when we come within a jump of the circle of radius $23\,500\,000$. Write out the walk. Start a new search from the prime we have got to. Put the next circle half a million units farther in. We have forgotten all the other primes. We may even have to visit some of them again or go back out past one of our circles. At the last circle we insist on getting to $1+i$ itself.

Read the pieces in reverse order. After $14\,624\,066$ jumps, starting at $1+i$, we get to $E$. There are $14\,618\,871$ distinct primes in this walk. On $5\,196$ occasions the impala lands on a prime it has already visited.[^origin-trip]

**Can we do it without the repetitions?** Of course. The second time I come to the same prime I can rub out everything I did since the first visit. What I should quite like to rub out are some of the detours on which I never came to the same prime twice.

The long walk has at least told us where to look. Draw squares of side 128 over the whole walk. For each square visited keep the square and its eight neighbours. That gives us $1\,061\,872$ squares. In this rather thin piece of the plane, take the primes off the list in order of the number of jumps from $E$.

There is a little detail I have left out of both searches. I have been rather generous with the word *prime* while constructing a walk. For a large off-axis norm, trial division by a short list followed by a strong test to base two was enough to get us on the list. I was going to check every landing on the proposed walk anyway. If any failed, I would repeat that search with the full test.

How soon does this matter? We got into trouble on the 250th jump.

On a first proposal for the part nearest zero, the impala jumped from $(42,1\,115)$ to $(45,1\,118)$. The squared jump length is 18. Put
$$
n=45^2+1\,118^2=1\,251\,949,\qquad n-1=4\cdot312\,987.
$$
Trial division stopped at 313. The two residues in the strong test were
$$
2^{312\,987}\equiv755\,566,\qquad 755\,566^2\equiv-1\pmod n.
$$
Quite satisfactory. Except that $n=409\cdot3\,061$. There was a second bad landing in the same piece. We threw away $145\,675$ jumps. The replacement had $145\,677$. In the search through the squares we threw away $10\,489\,764$ jumps on account of one bad landing. The replacement was one jump longer.

Would the sieve of §3.2.1 have missed this one? Turn to the entry for 409. We have $143^2+1=50\cdot409$ and $45\cdot143=1\,118+13\cdot409$. It would have crossed this very point out.

After repeating the search through the squares, I can get there in $10\,489\,765$ jumps, without visiting a prime twice. We have shortened the walk by $4\,134\,301$ jumps. [Tinsman's certificate](https://doi.org/10.5281/zenodo.24600452) contains $14\,286\,845$ entries. Here we have $10\,489\,766$ primes. His question was how far one can get. We have the considerable advantage of being told in advance exactly where to go.

![At left, the distance from zero after each million jumps on this particular walk. At right, the longest wait for a new record. The horizontal coordinate in both drawings counts jumps. The dotted line at right is the previous record.](../figures/journey.svg){width=100%}

For the first million jumps we get out to a distance of $3\,656\,700$. For the million between nine and ten million we gain $1\,061\,377$.

How long can we go without setting a new record? On jump number $9\,874\,725$ we set one. We then get as much as $18\,717$ units **closer** to zero. The next record is on jump number $9\,921\,785$. We have spent $47\,060$ jumps beating the old mark by $4.298\ldots$ units.

This is a statement about one list of primes. There is no reason to suppose that an impala coming here by another road has to do anything of the sort. Can we make it do something of the sort? That was the point of reversing the question in §6.14.

**How few jumps could one possibly make?** Each step can take us up by at most five. So to get from height 1 to height $24\,023\,000$ takes at least $4\,804\,600$ jumps. We can do slightly better for very little work. Read the walk backwards until we get to layer 43 of §6.14. We have made at least 43 jumps. The lowest of the 18 primes in this layer has height $24\,022\,932$. To get back down to height 1 takes at least another $4\,804\,587$ jumps. Thus the shortest walk, even if allowed the whole plane, has length at least $4\,804\,630$. There is a considerable gap.

What about six-unit jumps? Six straight up uses the whole jump. Give up one unit of height and I can go three to the right as well. How much credit shall we give the impala for moving to the right? Let $(0,6)$ and $(3,5)$ earn the same amount. This makes one unit up worth three units to the right. Our new height is $x+3y$.

Can any jump earn more? A jump $(u,v)$ changes our new height by at most 18. Indeed
$$
(u+3v)^2\le10(u^2+v^2)\le360<19^2.
$$
The second line of the table in §6.4, with the coordinates in our order, requires a gain of $207\,387\,405$. We shall need at least $11\,521\,523$ jumps.

**What is the prime five worth?** We have just made no use whatever of the fact that we are jumping on primes.

Draw all the lines $x+3y=h$. I shall cross out every fifth line. If $5$ divides $h$, it also divides
$$
x^2+y^2=(x+3y)(x-3y)+10y^2.
$$
On the axes this would require the prime coordinate, in absolute value, to be five, which does not give a Gaussian prime. Off the axes the norm would have to be five itself. The greatest height we can have in this case is seven. Above seven we can cross out the even lines as well. The only primes with even norm have norm two.

Can I gain eighteen four times in succession? Look at the five heights, including the one I started at. I have just visited every residue modulo five.

Stay above seven. Three gains of eighteen and one of at most sixteen give at most seventy in four jumps. How do we keep accounts at $17\tfrac12$ a jump if you stop in the middle of the four?

Look at the last digit of the height. I can tell you how many eighteens you have left before I can be quite sure of stopping you.
$$
3 \ \longrightarrow\ 1 \ \longrightarrow\ 9 \ \longrightarrow\ 7 \ \longrightarrow\ \underbrace{5}_{\text{out}}.
$$
Give yourself three, two, one or zero extra points respectively. Keep score by doubling the height and adding the extra points. A gain of eighteen costs you one point. Any smaller gain is at most sixteen and you can collect at most three points. Either way your score goes up by at most 35.

Take the last jump from height seven or below. You cannot land higher than 25. Cross out 25 and 24. Thus on this jump your score is at most $2\cdot23+3=49$. After $n$ jumps altogether it is at most $49+35(n-1)$. At our destination it is $2\cdot207\,387\,409+1$. Consequently
$$
n\ge11\,850\,709.
$$
We have bought $329\,186$ jumps for five.

Can we gain 70 in four, then? Start at $(1,4)$ and try to get to $(5,26)$ in four jumps. In how many ways can you do it? Try to find two before looking at the picture.

![Three ways to gain seventy in four jumps. The numbers at the top follow any one of the three walks. The two attempts to get to height 85 both fail.](../figures/five.svg){width=100%}

There are three ways, in fact. All three go through $(4,21)$, and you can never tell from the score which of the three you took.

**How many did we actually make?** I tried the same two searches for the prime in the second line of the table. The first gave a walk in $41\,162\,092$ jumps, with $30\,814$ repeated visits. Keep the $3\,146\,325$ squares of side 128 as before. The second search suggested $29\,341\,097$ jumps.

Something rather nice happened in checking these walks. In the first search I had to throw out a jump from $(410,813)$. In the second I had to throw out a jump from $(409,814)$. They were jumps number 185 and 178 respectively, counting from $1+i$. Where was I going?

To $(410,819)$. Both times.

Do you notice anything about 410 and 819? Twice the first is one more than the second. Try multiplying by $1-2i$.
$$
(410+819i)(1-2i)=2^{11}-i.
$$
Taking norms,
$$
410^2+819^2=\frac{4^{11}+1}{5}.
$$
How unlucky was I to have a composite pass the test to base two twice? That is a rather silly question. It is the same number. But even if I replace eleven by **any prime greater than five**, I get a composite which passes this test. We had managed to jump on Theorem 3.5.10 of [Crandall and Pomerance](https://doi.org/10.1007/0-387-28979-8).

Here is the calculation for eleven. Add and subtract 64.
$$
5(410^2+819^2)=(2049-64)(2049+64)=5\cdot397\cdot2113.
$$
Our norm $n$ is $838\,861$. Now $(n-1)/4=11\cdot19\,065$. So $2^{(n-1)/2}$ is an odd power of $4^{11}$ and has remainder $n-1$. Appendix F gives the general calculation.

**Do we really have to make 29 million jumps to see this?** Try taking the impala to $(434,855)$. The first search suggests 195 jumps and the second 188. We have exactly the same difficulty on jumps 185 and 178. Even the next prime is the same.

I should like to mend both walks. You may change only the one landing. You may use the entire plane. Is there a prime which will do for both?

![In the short exercise, get from either of the two lower primes to the upper one in two jumps. Both searches first try the red cross. The five grey dots and the green one are the only other sites within six of all three primes.](../figures/twice.svg){width=100%}

Three to the right and one down. On repeating the searches with the full tests, both make this correction. We have 195 and 188 jumps again. I would have had some difficulty detecting the error from a table giving just the number of jumps.

Back to our proposal with $29\,341\,097$ jumps. What else was wrong with it? Jump number $6\,147\,977$. I got a little farther this time.
$$
10\,618\,165^2+18\,503\,182^2=8\,709\,317\cdot52\,255\,897.
$$
The second test in §3.2.1 would have caught it with base 75. For this search we simply went back and insisted on the full primality test throughout.

How many jumps, then?

$29\,341\,098$.

One more. The walk is shorter than the first one by $11\,820\,994$ jumps and visits no prime twice. We come closer to zero on $6\,200\,722$ occasions. On one stretch of the walk we do so 125 times in succession. The last time we do it we have only five jumps left.

**Can we change just this landing also?** On the left of Figure 38, the impala is at $S$. It would like to go to $A$. Or to $B$, if this is any help. The red cross is our second composite. I have marked **all** the primes within six of it. Here are the coordinates, in case you would like to try.
$$
\begin{array}{c|rr}
S&10\,618\,164&18\,503\,179\\
A&10\,618\,161&18\,503\,186\\
B&10\,618\,162&18\,503\,185
\end{array}
$$

We have a slight difficulty leaving $S$. There is just one jump, four to the right and four down. That is where we have come from.

Well, let us go back there. How many jumps do you need to get from $S$ to $A$ now?

![All the shortest routes. The little rectangle on the right contains the five primes on the left. In green, every way of doing the first 56 jumps. In blue, every way of doing the remaining 67 to either destination.](../figures/bypass.svg){width=100%}

I get 123.

There is quite an inexpensive way of checking this. Put a pencil at $S$. Mark all the primes we can get to in at most 56 jumps. I have $1\,587$ marks. Now put a second pencil at $A$ and another at $B$. Give those two 67 jumps each. Together they mark $1\,524$ primes. We do this in the whole plane.

There is **one** prime of both colours,
$$
M=(10\,618\,331,18\,503\,220).
$$
I have to use all 56 jumps to get to it, and all 67 to get back to either of the other two. Any walk of at most 123 jumps would have supplied us with a prime of both colours. Stop after jump 56, or at the end if it comes sooner.

How many ways are there of doing it in 123? When you first mark a prime put a number alongside it. Add up the numbers at its neighbours in the preceding row of the search. Start with one. Do the two blue searches separately this time.

At $M$ I have $109\,200$ in green and $38\,880$ in **each** of the two blues. You can now specify one of the $4\,245\,696\,000$ shortest walks to $A$ by giving me four bytes. If you would like to see yours, open `paper/evidence/bypass/index.html`.

This leaves a small matter of arithmetic. I told you we had to pay **one** extra jump. We have just paid 121.

**Which two primes should we keep?** Take the file containing the corrected walk. Start at $1+i$ and read off the primes after $6\,147\,924$ and $6\,148\,038$ jumps.
$$
\begin{aligned}
U&=(10\,618\,072,18\,503\,035),\\
V&=(10\,618\,178,18\,503\,403).
\end{aligned}
$$

![Keep $U$ and $V$ instead. The larger coordinate runs to the right. Above, all the shortest routes when I allow the impala to use the composite $X$. Below, all the shortest routes on primes. The dark green one is the one in the file.](../figures/change.svg){width=100%}

Put the composite $X$ back. From $U$ we can get to $S$ in 52 jumps. Two more get us to $A$ or $B$. From either of them, 59 more to $V$. We arrive at $X$ on jump number $6\,147\,977$.

Now take $X$ away. What have we lost?

We have lost all $136\,249\,344$ ways of doing this in 113 jumps. There are $3\,234\,816\,000$ ways of doing it in 114. Our search chose one of them which has **no intermediate prime in common with any of the shorter walks**.

Which one had we thrown away? It went by $S,X,A$. Put its 113 jumps back between $U$ and $V$. Change the two jumps at $(413,818)$ back also. Copy the other $29\,340\,982$ jumps. We recover the original proposal, byte for byte.

You can check the two numbers as before. With $X$ admitted give the two pencils 53 and 60 jumps. They meet only at $X$. On primes alone give them 72 and 42. They meet only at $(10\,618\,094,18\,503\,271)$. At the latter point you should have $22\,464\,000$ written in one colour and 144 in the other.[^two-pencils]

[^two-pencils]: Run `bypass.py` and `change.py` in `verification/origin-walk/`. The latter program gives the 115 bytes to put back and checks the digest of the result against that of the rejected proposal. In both exercises we also count the walks by a single search from the start. The minima apply to these particular pairs in the whole plane. I have no such result for the walk of 29 million jumps.

To give you the walk I need one byte per jump. At $K=34$ divide the byte by eleven and subtract five from both quotient and remainder. At 36 use thirteen and six. These are the changes in the two coordinates. You can now throw away the search program.

## 6.16. I have given it a lift again

In §6.9 we spent nine minutes on the problem of reproducing two of Tsuchimura's numbers. Let us be a little less ambitious. I want just **one** of Tinsman's numbers. I would also like to avoid most of the disk.

Start with $E$, the first of the three primes in §6.4. It is $24\,289\,451.959\ldots$ units away. We have just got to it. Can we get to anything farther out?

Let us try to find a separating annulus. Where would you put the outer circle?

I cannot put it at $24\,289\,457$. Even the last prime I know how to get to is in the outer collar. Try **one unit farther**. Now to get an outer mark I need a norm of at least
$$
589\,977\,486\,672\,476=N(E)+10\,196\,155.
$$
As for the inner radius, I have a perfectly good candidate, 101. I should like to save some time. Let me subtract $262\,144$ from the *outer* radius and start there.

This is quite a liberty to take. We put an impala on **every** prime in the inner collar. How do I know we can get to these primes? I have no idea. As in §6.6 I am even going to allow some composites, both at the start and along the way.

At this point I do need to change the question I put to the program. If nobody gets across, please tell me how far the most successful of these impalas has got.

Out of $4\,973\,907\,893\,750$ lattice sites we kept $186\,262\,667\,535$. Nobody got across. The greatest squared distance attained from the inner collar was
$$
589\,977\,476\,476\,321.
$$

Have a look at the first row of the table in §6.4.

We gave the impala too many starts. We gave it too many places to land. **We got exactly the right answer.**

Here is why the two numbers being equal settles the question, subject to the computation. A walk from zero could not have left our disk. To do so it would first have had to cross the annulus. Suppose you give me a walk from zero to a prime farther out than $E$. Go back along the walk to the last visit strictly inside the inner circle. The very next prime is one of my starts. Every subsequent landing is in my annulus. Fold the walk into the octant. I have allowed every single one of these jumps and still got only as far as $E$. The walk in §6.15 supplies the other inequality.

**Very nice. What about six?** The same recipe gives an outer radius of $66\,869\,534$. The outer collar starts at norm
$$
4\,471\,533\,774\,942\,784=N(33\,129\,139,58\,086\,090)+72\,573\,363.
$$
Subtract $262\,144$ again. Start at $66\,607\,390$.

Somebody got across.

The reader who remembers §6.6 will, I hope, be a little suspicious of my primes at this point. Quite so. A positive answer on this graph could be due to a single bad landing. So I asked for the walk.

![One impala, with a lift to the first prime. At left we plot every 64th position and the end of the walk, with the second coordinate increasing to the right and the first upwards. At right we return to the usual axes. The red circle has the radius of Tinsman's last prime. The green band is the outer collar. At this scale the last prime of our walk appears to be on the outer circle.](../figures/guest.svg){width=100%}

The first dot is $(12\,421\,548,65\,438\,905)$. There are $280\,810$ dots, all distinct, all prime. For the first $280\,807$ jumps we stay closer to zero than the six-unit record. If you were only watching the distance from zero, you could have missed the fact that I gave the impala a lift. Right up to the **penultimate jump**.

\begin{center}
\small
\setlength{\tabcolsep}{7pt}
\begin{tabular}{@{}rrr@{}}
\hline
After jump & Prime & Distance still to go to the circle\\
\hline
$280\,806$ & $(12\,460\,245,65\,698\,366)$ & $11.79048$\\
$280\,807$ & $(12\,460\,244,65\,698\,371)$ & $7.06438$\\
$280\,808$ & $(12\,460\,249,65\,698\,374)$ & $3.18524$\\
$280\,809$ & $(12\,460\,245,65\,698\,378)$ & $0.00064$\\
\hline
\end{tabular}
\end{center}

I rather like the last number. Subtract the norm of the last prime from the square of the radius. The difference is $86\,247$. Divide this by the *sum* of the two distances and we have missed the circle by less than a thousandth of a unit. I can move the circle another five units out and use the very same walk. At six I miss the collar by exactly the same amount by which I have just missed the circle.

**Can I give you the whole example in one jump?** Keep the last picture and forget everything before $B$. Leave the outer circle where it was and put the inner one at $66\,869\,521$. I want you to jump from $B$ to $C$. How big an impala do I need?

Five across and three up. $25+9=34$. The answer is 36.

We have to get to the start of the jump. $B$ is $5.9356\ldots$ units from the inner circle. Even $\sqrt{35}$ will not do. At six we can start at $B$, jump to $C$ and collect an outer mark. We have crossed an annulus of width 13 in one jump. If you prefer to use all four primes, put the circles at $66\,869\,517$ and $66\,869\,539$. We have just crossed an annulus of width 22. The four primes and both crossings are checked in Lean.

The extra start was the problem. If I could get to **any** of the dots in the picture from zero, I could get to the last one. Its norm exceeds the reported maximum by $874\,921\,488$. To accept the argument at this point you have to accept the maximum. I still owe you my check of it.[^two-starts]

**Could I tell by watching the distance from zero?** Here is a test. Draw a circle of any integer radius between $66\,607\,393$ and $66\,869\,530$, both included. I can find you two primes, each within **three** units of this circle. I can get to one of them from $1+i$. I cannot get to the other, provided the upper bound is correct.

Draw a band of width six with your circle down the middle. We have two walks, one from $1+i$ to Tinsman's last prime and the other in Figure 40. Both start at or below the outer edge of the band and end at or above the inner edge. If the first prime is already in the band, keep it. Otherwise keep the first prime at or above the inner edge. We cannot have jumped over the band. It is rather nice to be able to answer this question about $262\,138$ different circles without looking at the intermediate positions on either of the two walks.

How far back would I have to move the inner circle to get rid of the extra starts? We shall come back to this question in §6.19.

[^two-starts]: The short searches are in `verification/direct-annulus/tips.py`. Their only inputs from the endpoint table are the coordinates. At $K=34$ a jump changes either coordinate by at most five. Keeping a sixth column at a cut adds no edge. For the walk see `verification/direct-walk/guest.py`. Its search starts from a prime seen during the run. The completed sweep over $13\,740\,609\,721\,452$ sites in fact got a little farther, to $(21\,066\,855,63\,464\,338)$. The extra $78\,360$ in norm is in the enlarged graph. The walk in the figure is quite sufficient to account for a positive. The distances in the last column are rounded to five places.

## 6.17. How far have I got?

Suppose I keep track of my impala by asking it every half a million jumps how far it is from zero. There is a rather substantial journey I am going to miss.

Let us now have [Tinsman's files](https://doi.org/10.5281/zenodo.24600452). Look at piece 047 of his walk for $K=40$. For this section I shall put the larger coordinate first, as in the files. Start at
$$
A=(700\,855\,621,350\,441\,436).
$$
Make $215\,355\,729$ jumps. You are now at
$$
B=(776\,936\,222,102\,255\,735).
$$
How far have you got?

![Two drawings of the same walk. I have taken both ends of each piece and a position every half million jumps within it. The straight segments between samples are for the eye. At this scale we can barely see the gain in radius between A and B. Distances are rounded to the nearest unit.](../figures/detour.svg){width=100%}

$49\,978$ units farther from zero, to the nearest unit. Just under half the jumps on the red part of the walk, $107\,522\,033$ of them, take us *towards* zero. The whole of the red part fits between two circles less than $100\,000$ units apart. It takes us through nineteen degrees. I know of no reason why a different impala should have to go this way.

**What would you like me to check?** In the deposit there is a file telling me where to put my foot next and another telling me where I cannot put it. I found it very useful to have a go at checking both of them. I wrote two readers. Neither runs the program which produced the files.[^tins-replay]

For the first, start at $1+i$. Look up the next jump in a little table, check its length and test the new prime. At every join the two pieces must agree on where we are. Counting each of the $61$ joins once gives $550\,562\,823$ positions in $62$ pieces. How many *different* primes? I get $550\,363\,361$. Try the first jump in piece 006. It undoes the last jump in piece 005.

**What can I do with a line?** The second set of instructions is for a pencil. Put it at a corner of a lattice square just below the horizontal axis. Move it one unit at a time until you get to the diagonal. For the last example there are $12\,522\,627\,569$ instructions.

Take a lattice point, look to the right and count how often you see the pencil line. If you see it an odd number of times you are inside. Two strokes on the same edge count twice. We only use this rule in a prescribed band of norms. Everything below the band is inside and everything from the upper limit on is outside. This is Tinsman's prescription. Now forget the pencil.

I have a set of squares. The square at $(1,1)$ is in the set. What was it that I needed in §6.8? I need to know that **no jump on primes can change the colour**. If that is all I check, I may still have a large number of unreachable primes *inside*. Is any of them farther from zero than the last prime of the walk?

The two counts after $K$ in the table come from the walk. The fourth column counts maximal intervals of inside squares, row by row, **in the band**. The last counts all inside squares whose centres are farther out than the proposed last prime.

\begin{center}
\small
\setlength{\tabcolsep}{6pt}
\begin{tabular}{@{}rrrrr@{}}
\hline
$K$ & Positions on walk & Inward jumps & Intervals & Farther squares\\
\hline
20 & $61\,694$ & $9\,598$ & $109\,504$ & $0$\\
26 & $432\,432$ & $68\,462$ & $1\,210\,875$ & $4$\\
32 & $1\,146\,744$ & $182\,595$ & $3\,389\,579$ & $123$\\
34 & $14\,286\,845$ & $3\,927\,233$ & $35\,033\,650$ & $26$\\
36 & $31\,193\,633$ & $7\,163\,055$ & $118\,534\,739$ & $1$\\
40 & $550\,562\,823$ & $176\,222\,858$ & $3\,213\,473\,772$ & $3$\\
\hline
\end{tabular}
\end{center}

To get the last column, go to the right end of an inside interval and walk to the left until the norm is small enough or the interval runs out. This part of the work is rather pleasant. In the last example there are three points to check.

**One jump would spoil it.** Fix two rows, $t$ units apart, with $t^2\le K$. In the second row take an interval of outside squares. Lengthen it at each end by
$$
d=\left\lfloor\sqrt{K-t^2}\right\rfloor.
$$
On the first row a point can jump into that interval precisely when its column lies in the lengthened interval. Do this for every outside interval within reach. Where can we save labour? Throw away the entire part of the first row which cannot jump out. On what remains, try the cheap tests for the *starting* prime first.

Take the second line of the table. I still had $19\,600\,351$ pairs to look at. Now do the cheap tests on the *landing* sites as well. I have one pair left.

![Eleven rows of Tinsman's region at K equal to 26. A and B are local names for the two sites here. The arrow points from an inside square to an outside one. All the dots are primes.](../figures/escape.svg){width=100%}

Three to the left, three up. We can afford a squared length of 26. This costs us 18. We have jumped **out** and got **closer** to the origin. The norm has gone down by $4\,187\,832$.

The landing site has prime norm $1\,011\,005\,817\,421$. I am afraid I have made exactly the same mistake as on the 250th jump in §6.15, with a small variation. This time the impala was standing on the composite.
$$
968\,433^2+270\,458^2=710\,989\cdot1\,421\,977.
$$
Would the sieve on the GPU have caught this one? Both factors are larger than $10\,000$. The strong test to base two lets the norm through. There is an entry in a table which we have been carrying about with us since §3.2.1. Entry number $45\,376$, counting from zero, says to try 155. This does catch it.

For six-unit jumps there is again one pair left. Stay in row $11\,909\,900$. Jump from column $65\,694\,813$ to column $65\,694\,819$. Once again you can land. Try dividing the norm at takeoff by $16\,691\,417$. And what of the square *inside* the line which got farther than Tinsman did? Start where he stopped. Go one to the right and one down.
$$
58\,086\,091^2+33\,129\,138^2=4\,471\,533\,752\,283\,325.
$$
I do not think we shall need a primality test. Appendix F gives the calculations.

**And at $\sqrt{40}$?** This time it took me rather longer. I put the pencil down and found $60\,697\,346\,484$ squares on the inside from which I could jump out. After the first tests I was left with $1\,889\,739\,176$. From these I could make
$$
69\,645\,160\,115
$$
different jumps to the outside. After applying the same tests to the landing sites I had six jumps left.

I went back and checked the six takeoffs. All six were prime.

Where do we land? Four of the jumps take me to the *same square*. The other two also take me to the same square. Here are the two squares.
\begin{align*}
823\,965\,983^2+131\,917\,880^2&=646\,369\,369\cdot1\,077\,282\,281,\\
822\,837\,949^2+136\,656\,170^2&=681\,046\,841\cdot1\,021\,570\,261.
\end{align*}
I shall need two more entries from our table, 207 and 77. They work.

I have forgotten three more points. The ones in the last column of the table. Where should we look for them on a line twelve and a half billion units long?

Put your pencil on Tinsman's last prime, $(825\,296\,609,125\,815\,370)$. Go straight up one, two and three squares. The norms end in 2, 5 and 0.

So I get the same answer as Tinsman for all six jump lengths. Between them the walks have $597\,684\,171$ positions. The eight jumps at which I had to look at both ends again would fit on the back of an envelope. This last number depends on how I chose to check his answer.

One of the things I like about these files is that Tinsman could have told me next to nothing about how he searched for the walk, or how he knew where to put the pencil down. I could still check his answer. It is precisely the part of a calculation one is entitled to leave out in a certificate that I wanted to put into this paper.

[^tins-replay]: The walks and regions are from J. Tinsman, *Gaussian Prime Moat Certificates, K20–K40*, [Zenodo](https://doi.org/10.5281/zenodo.24600452), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). I sampled one walk for Figure 41 and redrew parts of two regions in Figure 42 and Figure 45. See `verification/compare-paths/` and `verification/compare-curves/` for the two readers. For the walks we use the first twelve prime bases, as in §6.8. For a possible exit, small divisors and the strong test to base two can eliminate sites. Trial division settles the remaining pairs and the last column. For all six values of $K$ use the two compact path archives, the two curve archives and the deposit's `CONTENTS_SHA256.txt`. To put the counts in the table together from the two sets of output files, run `python3 paper/evidence/endpoints.py`.

## 6.18. How far apart can two consecutive primes be?

Let us do something Tsuchimura did. Write down the primes in order of increasing distance from zero. Keep just one octant as usual. Put a tick next to every prime we can reach from $1+i$ with jumps of six.

If I give you two *consecutive* primes in this list, how much can change between them?

\begin{center}
\small
\setlength{\tabcolsep}{7pt}
\begin{tabular}{@{}crrrc@{}}
\hline
& $x$ & $y$ & $x^2+y^2$ & From $1+i$\\
\hline
$A$ & $33\,128\,478$ & $58\,085\,963$ & $4\,471\,475\,152\,233\,853$ & Yes\\
$B$ & $34\,036$ & $66\,869\,081$ & $4\,471\,475\,152\,233\,857$ & No\\
\hline
$C$ & $25\,266$ & $66\,869\,101$ & $4\,471\,477\,306\,918\,957$ & No\\
$D$ & $33\,128\,500$ & $58\,085\,969$ & $4\,471\,477\,306\,918\,961$ & Yes\\
\hline
\end{tabular}
\end{center}

I have left out the part of the list between $B$ and $C$. I have left out **nothing** between $A$ and $B$, or between $C$ and $D$. Except at $1+i$ the norms are all $1\bmod 4$. Each of the two differences is four. A norm determines at most one prime in our octant (Appendix F).

The first two primes are more than 34 million units apart. How far apart are they in Tsuchimura's order? If we measure the difference in radius we get
$$
 |B|-|A|=\frac{4}{|B|+|A|}<\frac{3}{100\,000\,000}.
$$
The same estimates hold for the other pair.

**How did I find them?** I knew two places where I could answer the question in the last column. I could get to Tinsman's last prime. I could not get to any prime in the drawing of §6.8. It was a matter of persuading the two places to come a little closer together.

Start at the last prime and try the jumps in breadth-first order. On arriving at a prime of norm $n$, try $n-4$ and $n+4$. If either is an ordinary prime, write it as the sum of two squares and look up the corresponding point in the drawing. On the $14\,716$th prime tried I got the first pair. Another 230 primes and I got the other one, with the tick on the other side.

**How little of this calculation do you need?** From the end of our walk of §6.15 make 415 jumps to $(33\,128\,481,58\,085\,960)$. Three to the left and three up will take you to $A$. Come back. Five jumps take you to $D$. For the other two, give me the very same drawing as before and change the point at which you ask me to start. We need neither the maximum of §6.16 nor the pencil line of §6.17.[^opposite]

**Can $B$ get to $C$?** I had not checked this when I made the table. They are both inside our drawing. There could be any number of different islands inside it.

It takes us $6\,751$ jumps on the road I found. From $B$ we also got to the first prime of §6.8 in $3\,423$. The two walks even have the first 194 jumps in common. Now look at $A$ and $D$. We have just gone from one to the other in six jumps. For this little result about *two* components you may throw away the road from $1+i$ altogether. You can check directly that $A$ is outside the drawing.

![The four primes plotted on one scale at the upper left. We cannot separate $A$ from $D$ or $B$ from $C$ at this scale. At right we see just the last three digits of the norms. Below, the two roads drawn to quite different scales. The grey branch takes us to the prime at which we started in §6.8.](../figures/adjacent.svg){width=100%}

I should add that none of this causes Tsuchimura's program the slightest difficulty. It knows the coordinates. Increasing distance from zero is a perfectly good order in which to give the primes to a computer. It makes rather poor instructions for an impala.

[^opposite]: The file `verification/island/from-tip.txt` gives the common part and both endings. The two sentences “I can get there” use the long walk from $1+i$. The two opposite answers use the separation check, including the membership of the two squares. The simple search in `adjacent.py` uses Cornacchia's algorithm for the sum of two squares. No property of this search is needed to check the table.

## 6.19. Suppose we send the impala in the other direction

All this time I have been asking how far out one can get. Leave the outer circle where we put it in §6.16, at $66\,869\,534$. Start the impala anywhere in the outer collar. How far **in** can it get?

**What would you have to change in the program?** There is quite a pleasant answer. Nothing about the jumps. Nothing about the way we put two pieces together. We have even found all the connected components we need. Unfortunately we have thrown most of them away.

Go back to the calculation in §6.6. When two groups coalesce, we keep the farther of their two farthest points. Please keep the nearer of their two nearest points as well. When a group disappears for good we can look at the two points. If the nearer one is in the inner collar, the farther one is a candidate for our usual record. If the farther one is in the outer collar, the nearer one is a candidate for the new record. If the group can still meet a neighbour, pass both points on. You need to know how far in it went while you were still under the impression that it was going nowhere.

How much of the plane should I give this program? I cheated. I had just read Tinsman's file. The innermost corner of the line in §6.17 is at $66\,294\,120.65\ldots$. A width of $600\,000$ would take me comfortably past it. I used 24 pieces and started looking for a path as soon as I had a promising pair of coordinates.[^inwards]

Here are the first two primes of the path I should like you to look at. Remember to put the smaller coordinate first again.
$$
\begin{aligned}
P&=(39\,436\,262,53\,289\,077),\\
Q&=(39\,436\,265,53\,289\,076).
\end{aligned}
$$
Three to the right and one down. Continue for another $860\,102$ jumps and we get to
$$
(40\,043\,789,53\,553\,980).
$$
We are in the outer collar, by $0.271978\ldots$ of a unit. We have used $100\,444$ jumps of length exactly six. On $356\,343$ jumps we came closer to zero. On none of them did we get closer than $P$.

What is so special about $P$? I claim that **no prime closer to zero can get to the outer collar**. It will make no difference if I give the impala the entire plane. For the moment take this on trust.

Put $M=N(P)=4\,394\,944\,488\,044\,573$. Leave the outer circle fixed at $R=66\,869\,534$. I want to put $P$ just inside the inner collar. The far edge of this collar is six units from the inner circle. So I can move the circle all the way in to $\sqrt M-6$. The width I get is
$$
\boxed{\quad R+6-\sqrt M=575\,162.5005123605\ldots\quad}
$$
At equality the entire walk fits. A little farther in and you would have to start on a prime closer than $P$. We have our answer to §6.16. For an integer width $575\,162$ you can still get across. For $575\,163$ you cannot.

**Suppose I move the inner circle out past $P$?** I may have cut off a substantial part of the walk. Find the last prime on it which I have cut off. The next prime is in my new inner collar and I can use the rest of the walk. This works at least until I get to the beginning of the outer collar. In particular it works for all the widths in §1.4 which are smaller than the answer in the box.

**Will a sufficiently thin annulus always work?** We have to change the rules of §1.4 a little even to ask the question. Allow the two collars to overlap. A prime in both will do. The impala may stay there.

Try a width of a quarter of a millionth.

There is no prime in the annulus. Try a third of a millionth. Now there is. In our octant it is
$$
(45\,349\,664,49\,142\,065).
$$
Its squared distance from zero is $R^2-35$. We cannot improve on the 35. The only smaller differences to consider are
$$
\begin{array}{c|rrrrrrrr}
\text{difference} &3&7&11&15&19&23&27&31\\
\text{divisor} &11&3&5&179&3&7&2\,291\,353&3 .
\end{array}
$$
All Gaussian prime norms above two are one modulo four. In the second row I give a proper divisor of the proposed norm. There is no square in this range apart from $R^2$ itself. This takes care of the axes.

So we have an answer even with the change of rules. For a positive width at most $R$ the complete interval admitting a crossing is
$$
\left[\,\frac{35}{R+\sqrt{R^2-35}},\quad R+6-\sqrt M\,\right].
$$
For widths up to six, take the prime we have just found, provided it fits. For larger widths go back to the walk. One end of this interval takes considerably more work to check than the other.

![Three linear scales. In the enlargement on the left we count millionths. On the right we have subtracted $575\,162$. At each green dot the crossing is still possible.](../figures/rim.svg){width=100%}

**I still owe you the claim about $P$.** I should like to check it in two different ways. One of them gives a little more.

Let me borrow the pencil again. Put the green band of §6.16 on Tinsman's drawing. There isn't a single prime on the **inside** of his line as far out as the beginning of the band. We checked precisely this in §6.17. We also checked that there is no jump from the inside to the outside. Turn the jump round. A walk from the band stays on the outside.

How much of the outside is there closer to zero than $P$?

$31\,667$ lattice points.

This took me a little by surprise. We were talking about trillions of sites a few pages ago. We can ask for a few more. Go as far as $Q$, including $Q$ itself. This gives $31\,977$ squares. Go on to the next integer radius, $66\,294\,379$. Now we have 386 short intervals of the rows of Tinsman's drawing. Putting the smaller coordinate first again turns these rows into columns. Of the $32\,144$ squares in these intervals, $1\,030$ contain primes.

![Two windows on the outside of Tinsman's line. The centres of the shaded squares have norm at most $66\,294\,379^2$. At right we have cropped the picture but kept all eight primes. Five blue dots and the two hollow ones form a whole component. The hollow ones are past the cutoff. Neither red prime has a neighbour.](../figures/below.svg){width=100%}

Start with the prime in the lower left corner of the picture, $(39\,409\,447,53\,308\,602)$. It is the nearest to zero of all $1\,030$. Try the 112 possible jumps. You cannot make a single one of them.

Try the **next** prime on our list in order of increasing norm. From there I can get to another $86\,868$ primes.

Here is the entire check. Put $P$ and $Q$ to one side. Start at any of the other $1\,028$ primes. Find all its neighbours and all their neighbours, continuing until there are no more. Keep going even when you leave the blue squares. Cross off any primes on our list which you visit. Repeat. There are 55 components with altogether $87\,058$ primes. The largest norm is
$$
4\,395\,362\,597\,806\,417 < (R-6)^2.
$$
None of them gets to the band.[^list]

Let us try this on the impala. I will tell it how far it may jump and give it the two circles. I will let it choose **any starting prime it likes**. It has to get across. I will write down the starting prime in advance.

For width $575\,162$ we have $r=66\,294\,372$. Look at the two primes again.
$$
N(P)<(r+6)^2<N(Q)<(r+7)^2.
$$
The prime has to be $P$, up to signs and the exchange of coordinates. Take one unit off the width and I cannot do this any more. You may cross by making all $860\,103$ jumps. Or you may leave out the first one.

In fact these are the only two choices of starting prime, up to symmetry. This is why I asked for seven more primes after we had already got to $Q$.

\begin{center}
\small
\setlength{\tabcolsep}{9pt}
\begin{tabular}{@{}rrrc@{}}
\hline
Width & Inner radius & Starts outside the line & Can get across\\
\hline
$575\,163$ & $66\,294\,371$ & 54 & None\\
$575\,162$ & $66\,294\,372$ & 53 & $P$\\
$575\,161$ & $66\,294\,373$ & 62 & $P$, $Q$\\
\hline
\end{tabular}
\end{center}

There are just 81 different primes in the third column, counting each one once in our octant. The fourth column gives all possible starts even if we allow the impala to leave the octant on its way across.

**What became of the second prime?** You may have wondered why I picked it, of all the $1\,028$ I could have tried. The nearest prime to zero cannot move. The next nearest can go as far as any of them.

In Appendix F.9 I give you the road. If you have followed me this far you can save yourself a little work. Somewhere on this road I have made two jumps where one would have done. Where?

**What about the two points we asked the computer to keep?** Put the pencil away. For the rest of this section you can put Tinsman's files away as well.

We tried $31\,370\,154\,358\,687$ lattice sites and kept $1\,108\,645\,094\,150$ of them, allowing composites as in §6.6. There were $2\,909\,834$ jumps across the 23 cuts between the pieces. On putting the pieces together, $712\,710$ of these jumps joined groups which were still separate. Here are the two answers, with the smaller coordinate first.
$$
\begin{array}{lrr}
 &\text{Prime}&\text{Squared distance}\\
\text{How far out?}& (33\,129\,139,58\,086\,090)&4\,471\,533\,702\,369\,421\\
\text{How far in?}& (39\,436\,262,53\,289\,077)&4\,394\,944\,488\,044\,573
\end{array}
$$

The first point is Tinsman's last prime. The second is $P$.

I should like to use the second line even if you are allowed to leave my annulus. Can you get inside the inner circle? To do so you would first have to get within six units of it. The circle is at $66\,269\,534$ and you are still more than $24\,843$ units away. And if you go out past the outer circle and come back somewhere else? I gave you the prime where you came back as a possible start.

Read this argument the other way round for the first line. We have stopped just short of the outer collar. A walk from zero cannot leave the disk. Take its last entry into our annulus on the way to any proposed improvement on the first line. We gave it that start too.

So, subject to the complete sweep, we know how far we can go in either direction. What a curious pair of opposite inequalities to have checked by the very same calculation. For one we have a walk in $29\,341\,098$ jumps. For the other, $860\,103$ will do.[^both-directions]

Let us finish the exercise with the circles in §6.16. I can now start at $66\,294\,375$ and go all the way up to $66\,869\,530$. For **each** of these $575\,156$ circles I can give you two primes within three units of the circle. I can get to one from zero. I cannot get to the other. Use the two walks we have just looked at. The second ends beyond the reach of the first. If I could get to any prime on it, I could get to the end.

[^both-directions]: See `verification/direct-annulus/`. The two programs which put the 24 pieces together use the same saved reports. One joins pairs, the other draws the graph of groups at the cuts and follows its edges. You can check the joins, including the two extreme points, without repeating the work inside the pieces. A mistake inside a piece can survive both checks. The calculation with the pencil gave us a separate check on the inward bound. The forward walk from $1+i$ and the walk from $P$ are checked on primes throughout.

[^inwards]: The radius used to choose the width comes from the least value of four times the squared distance at a corner of the line, $17\,579\,641\,734\,098\,170$. I used half the square root. Only the size of the region to search depends on this choice. See `verification/direct-annulus/wide36.py` and, for the path on primes, `verification/direct-walk/inlet.py`.

[^list]: In `verification/compare-curves/`, `below.cpp` intersects the outside intervals of the rows with the disk of radius $66\,294\,379$. The result is `below.txt`, in the coordinate order of this section. The other calculation, `below.py`, checks the primes and exhausts the 55 components. It uses the same twelve bases as the walk checker. We can also check the count in the intervals, the upper bound and a walk attaining it in Lean (Appendix F.9). To pass from these intervals to the entire annulus requires the check of Tinsman's region. It does not require his walk.

[^origin-trip]: See `verification/origin-walk/`. The jump from zero to $1+i$ is understood throughout this section. We check the landing coordinates and squared jump lengths directly. For the off-axis norms the two checkers use different sets of bases. On the axis they check the coordinate and its residue modulo four. Appendix F separates what was proved about these files from what was computed.

[^inward]: See `verification/source32/turn/retreat.py`. All possible jumps from layers 0 through 42 are covered by the same $7\,031$ lattice sites as in §6.13. In particular the lower bounds allow detours anywhere in the plane. The reference to $1+i$ concerns any path from that prime, without supposing that $E$ is the farthest one.

[^detour]: See `verification/source32/turn/` for the search, the divisors and the two-tile check. The Lean proofs in Appendix F start from the coordinates. In particular the lower bound of 17 applies even to a walk in the whole plane. The walks attaining it stay inside our annulus.

[^sixty-four]: See Appendix D.7 for the hypotheses on these exclusions and `verification/direct-walk/` for the positive checks. The file `far40.json` gives the walk to $J$. Run `three_jumps.py` to recover the other two endings and `moving_collar.py` to check the shifted radii of §6.12.

[^forty-walk]: See `verification/direct-walk/k40.json`. For Figure 29 the file `exit.csv` in the same directory gives a proper divisor for each of the 269 composite norms. The local argument can be checked independently of the long walk.

[^forty-fork]: The file `last-metre.json` lists the two branches as offsets from $T$. To find both of them and the route to $D$ below, go to `verification/direct-walk/` and run `last_metre.py --search`. It checks all four walks. Searching this little box cannot exclude other finishes.

[^forty-move]: For $R=855\,184\,849$ the last column is $R^2+N(z)-\lfloor\sqrt{4R^2N(z)}\rfloor$. One can check the three thresholds with `moving_collar.py` in `verification/direct-walk/`. To move the circle and the collar separately, open the experiment in `paper/evidence/finish/`.

[^results-data]: The accompanying `paper/evidence/runs.csv` identifies the October selection. The scripts in the same directory reconstruct the grids and boundary intervals and replay both archived paths and the retained sample sets. The new scans are in `paper/evidence/release/`. See `paper/evidence/source32/` for the extra measurements in §6.9.

[^search-time]: See `paper/evidence/search-cost/` for the campaign windows, the 139 rows and the stopping point used for the partial time. The executable timer excludes compilation and separate postflight checks.
