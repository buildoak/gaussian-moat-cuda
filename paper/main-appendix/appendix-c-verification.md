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

# Appendix C. Campaign protocols and verification

Theorem 4.14 connects a finite annular computation to a bound on the origin component. Applying it to a numerical experiment requires evidence that the execution computed the specified graph and completed the required work. We describe how experiments are specified, how their outputs are checked, and which records support reproduction of their findings and computational costs.

The mathematical construction, its implementation and a particular execution have different checks. Section 4 proves the construction under explicit assumptions. Source inspection and regression tests examine whether the implementation realizes its operations. Saved run records and independent computations provide evidence about an execution. Section 5 summarizes their evidential scope. This appendix preserves the complete protocols and examples; Section 6 reports the selected observations and measurements.

## C.1. Specifying the experiments

A jump limit does not specify a computation. The radii determine which prime graph is examined, and the stopping rule determines how much of it is processed. We specify each run by exact integer values of $K$, $R_{\mathrm{inner}}$, $R_{\mathrm{outer}}$ and $S$, together with the region, grid offset and collar convention. As in §4, $A$ is the lattice annulus and $R$ its canonical octant. The question is whether $\mathrm{geo}_I$ connects to $\mathrm{geo}_O$ in $G_{\mathrm{full}}|_R$. Both collars are radial sets of width $\sqrt K$; neither requires an outside lattice witness.

The production configurations discussed here use the full octant $0\le a\le b$, $S=256$ and zero grid offset. Thus every selected annulus defines one finite list of tiles, independently of whether a crossing will be found. A path across the original collars found in a narrow sector answers the full question in the affirmative. A failure to cross there leaves open every detour outside the sector. Even a checked crossing starts at a prime that may be unreachable from the origin.

We distinguish three purposes for running the same engine. **Search runs** locate promising radii or widths and can stop after a valid positive. **Confirmation runs** revisit a selected observation with the evidence required in Appendix C.4. **Complete scans for measurement** process the entire scheduled workload, even when a positive has already appeared. A run may serve the last two purposes together, but its role must be recorded before its timing is interpreted.

An adaptive search chooses the next radius or width using earlier outcomes. We retain that rule, the actual sequence of tested parameters, and any stopping limit. A timeout leaves an unfinished test. Two nearby opposite outcomes delimit an observed transition along that sequence; they do not establish a globally smallest radius. Why not use binary search on the inner radius?

**Move both circles.** In §1.5 keep the jump at two and the width at twelve. Move the inner circle from 35 to 46, one unit at a time. Both end cases give crossings. We would have missed seven moats if we had stopped there.

$$
\begin{array}{c|ccc}
r&35&36,37,\ldots,42&43,44,45,46\\
\hline
\text{Crosses from }r\text{ to }r+12&\text{yes}&\text{no}&\text{yes}
\end{array}
$$

At $r=36$ we still have nine possible starts. Only four are old friends. Of the 34 primes we could get to at 35, five have disappeared inside the new inner circle. One new start, $(23,30)$, is the only one we could not already get to. It brings along $(23,32)$ and nobody else. So we reach $34-5+2=31$ of the 66 primes and stop again at $(17,42)$.

For all seven negatives together it suffices to check two smaller rings. For $36\le r\le38$ any crossing would have to get through $[38,48]$. For $39\le r\le42$ it would have to get through $[42,51]$. Neither is possible. For the last four positives take a single walk,
$$
(23,38),(23,40),(23,42),(22,43),(21,44),(21,46),(20,47),(20,49),(20,51),(20,53).
$$
It crosses from 43 to 58. Take just the part needed for each of the four rings. The very argument that lets us use binary search when we keep one circle still has just shown us how it can fail when we move both.

Increasing only $R_{\mathrm{outer}}$ at fixed $K$ and $R_{\mathrm{inner}}$ gives a useful consistency check. A crossing to a farther outer collar would contain a crossing to the nearer one, by the first-arrival argument of §4.6. Consequently, a valid complete negative at a narrower width followed by a positive at a wider width requires investigation. This check applies with the same collar convention and valid geometric conditions; it does not turn a moving-annulus search into an origin-component search.

\needspace{20\baselineskip}

The experiment families have complementary roles:

| Family | Role in the methodology |
|:------------------|:----------------------------------------------------|
| Bounded annuli and boundary fixtures | Compare complete prime graphs with tiled answers; isolate clipping, interfaces and column transitions. |
| K26, K32 and K34 | Selected checks across jump limits and operating scales, each with its own build and annular question. |
| K36 | Main calibration family at $R_{\mathrm{inner}}=80\,000\,000$, with widths $17\,000$, $18\,000$, $19\,000$ and $20\,000$; $32\,768$ supplies a wider case. Lower-radius searches are a separate family. |
| K40 | Larger-width computations and the nonsquare-$K$ boundary-check path. |
| K37–K39 | Boundary-check stress cases. In the large-radius domain they add no prime-graph edges beyond K36, although the radial collars change.[^intermediate-k] |

This table explains workload selection, not completion of every possible experiment. A historical origin-component endpoint cannot be assigned as the truth label of an annulus around it. Calibration outcomes and the exact runs retained for the results tables belong in Section 6. The next requirement is to establish that each selected executable and execution realize the specified finite question.

[^intermediate-k]: Away from the exceptional prime $1+i$, every prime in the canonical octant has coordinates of opposite parity. A displacement between two such primes has even squared length. The only new sum of two integer squares between 36 and 39 is 37, so these values add no edges. Collar membership still depends on $\sqrt K$.

## C.2. Establishing a valid execution

A complete schedule is useful only if its reports describe the intended tile graphs. The geometric requirements are those of §4.1: exact selection of active closed squares, the full octant, zero offset, and
$$
C=\lfloor\sqrt K\rfloor,\qquad
2C<S,\qquad
W=R_{\mathrm{outer}}-R_{\mathrm{inner}}>S\sqrt2+2\sqrt K.
$$
The last inequality justifies omitting components without ports; it is stronger than merely separating the collars. We record these inputs and the grid identity, then check the implementation's enumeration against the specified geometry. The proofs in §4 establish why this grid works; they do not certify the coordinates delivered in a particular run.

**Could the lost prime in §3.2.1 matter?** Take $K=36$, $R_{\mathrm{inner}}=48$ and $R_{\mathrm{outer}}=450$. The annulus is thick enough. Both BZ intervals are clean. The entire grid consists of four tiles. From $(10,53)$ I can get to $(218,387)$ in 75 jumps, starting and finishing in the required collars. There are $8\,948$ primes and 40 possible starts. What happens to the first prime of my path? We cross it out as a multiple of $2\,909$.

In fact **we cross out every start**. The off-axis norms lie between $48^2$ and $54^2$. On the axis there is no prime congruent to 3 modulo 4 from 48 to 54. The earlier driver accepted the input. The erroneous mask cannot give a crossing. This example concerns a call outside the documented sieve domain. The release driver and the upload of device constants now both refuse an inner radius below 100. None of the large annular experiments depends on the change.

I went back one commit before this change and tried it on the GPU. `MOAT`. The independent program rejected the report from tile $(0,0)$. I then moved the circles to 99 and 478. We lose $(57,82)$, whose norm is $9\,973$. This time the GPU said `SPANNING`. **All four reports agreed with the independent program.** A TileOp can be quite correct about the connections it was asked to report while being built on the wrong set of primes. That is why I want the check on the input as well. At 100 and 478 both builds gave a crossing and all four reports agreed again. Appendix F describes a separate proof of the 75 jumps and the disappearance of the forty starts.

**The other end of the range.** The implementation also retains $R_{\mathrm{inner}}>\sqrt{2K}$. Halo coordinates must fit the signed 32-bit sieve arithmetic, excluding its signed minimum. Norms, squared radius bounds, signed differences and collar-test products must fit their respective 64- or 128-bit representations. Allowing $R_{\mathrm{outer}}$ to fit is not sufficient. A closed square may begin on the outer circle. Its halo ends a whole tile side and a collar farther out. In the zero-offset grid the exact condition for every halo coordinate to fit is
$$
 \left\lfloor R_{\mathrm{outer}}/S\right\rfloor S + S + C \le 2^{31}-1 .
$$
The lower end is at least $-C$. Necessity follows from the tile beginning at ordinate $\lfloor R_{\mathrm{outer}}/S\rfloor S$ on the axis. It contains $(0,R_{\mathrm{outer}})$, whether or not this point is a prime. At $S=256$, $C=6$, this limits the release executable to an outer radius of $2\,147\,483\,391$. Both squared coordinates then fit together in a signed 64-bit integer. In particular the program rejects a radius of $2^{32}$ before forming its square. The examples here stay below $10^9$.

The two Gaussian-prime cases require separate checks: on the axis the primality argument is the coordinate magnitude, whereas off the axis it is the squared radius. Tests must exercise both branches, the sieve's small-prime exclusions, and exact radial marking. A successful command-line parse is not evidence that all these arithmetic obligations hold.

The CUDA primality routine uses a fixed table of second witnesses (§3.2.1). Before upload we check its SHA-256 digest. Profiles identify the table, the annulus constants and the grid. We retain the source revision, any uncommitted patch, compiler flags, compiled value of $K$ and target architecture where available. A historical profile belongs to its historical build. Operating successfully at radii of a few million gives us some experience of the occupancy of the reports. It supplies no bound at larger radii.

**A question about the second witness.** A digest tells us which table we have. What would happen if we simply finished the primality test after base two?

Take the $K=40$ annulus in §6.3 starting at $855\,000\,001$. Look at
$$
\begin{aligned}
Z&=(175\,926\,686,836\,802\,521),\\
P&=Z+(-1,5),\qquad Q=Z+(5,-1).
\end{aligned}
$$
Both $P$ and $Q$ are Gaussian primes. They are too far apart for a single jump. But we can get from one to the other in two jumps, each of squared length 26, if we let the impala land on $Z$.

![All 256 sites within one jump of at least one of $P,Z,Q$. The two solid circles have centres $P,Q$. The dashed circle has centre $Z$. Only the three labelled sites pass the base-two Fermat test. The two dashed jumps would join the two green primes.](../figures/false-bridge.svg){width=100%}

Write $n=|Z|^2$. It gives $2^{(n-1)/2}\equiv-1\pmod n$, a pass even on the strong test. But
$$
n=731\,188\,657\,998\,898\,037
 =9\,046\,733\cdot80\,823\,503\,689.
$$
Both factors are primes larger than $10\,000$. The hash sends us to entry $70\,807$, numbering from zero. It contains 491. Base 491 rejects $n$. With $Z$ gone, neither prime has a neighbour anywhere in the plane. How many places to land would we have invented by giving the wrong answer about this **one integer**?

Let $a=2\,258+1\,987i$ and $b=247\,500+139\,883i$. Square and add the coordinates in each case. We get the two prime factors of $n$. Multiply $a$ by $\bar b$ and interchange the coordinates. There is $Z$. Now forget to conjugate $b$.
$$
 Z'=ab=(280\,907\,479,807\,638\,314).
$$
We have moved more than $108\,956\,495$ units without changing our distance from zero. These are the only two places in the octant with norm $n$.

At $Z'$ I can make six jumps. Five take me to primes which can already reach one another in a single jump. The sixth takes me to $A=Z'+(-2,-4)$. From $A$, if I take away $Z'$, I cannot go anywhere. From any one of the five I can get to 204 primes, including the one I started on.

How do we know we have them all? Put a disk of radius $\sqrt{40}$ about each of the 205 primes and one more about $Z'$. The disks cover $6\,966$ lattice points. Only the centres pass even the base-two Fermat test. For the 204 we also give the order in which to draw the disks, each new centre on paper we have already covered.

![On the left we keep just the disk about $Z'$. On the right we follow every possible jump from the five blue primes. Each of the 440 solid edges counts once, in either direction. The six dashed jumps require the extra landing.](../figures/twin.svg){width=100%}

**May I see the two reports?** Start with the true primes in the octant annulus and add just $Z,Z'$. We have changed the answer to “Can I get from this prime to that one?” for exactly $1+204=205$ unordered pairs of genuine primes. We have changed neither the existence of a crossing nor a single byte of the two reports.

It is worth asking why. Neither new component gets to a strip or a collar. Even if I start at the very first prime of a group I do report, there is no way I can get to either extra dot. So the first prime of each reported group is the same as before. Its number in the list of primes may change. Its number in the list of **reported groups** cannot. And neither tile was empty to begin with.

This argument works for the entire collection of $2\,689\,814\,835$ mathematical reports, keeping the earlier storage checks fixed. We also calculated the two reports both ways with the C++ encoder. Both tiles fit. All 512 bytes agree.

**Can we make the letter give us away?** Go back to Figure 53. Keep the grid anchored at zero and the margin at six. Find an integer tile side for which $P$ and $Q$ are on strips of the same tile and $Z$ is in the tile but on no strip. There is just one answer.

Take $S=24$. In coordinates relative to the lower left corner we have $P=(13,22)$, $Z=(14,17)$ and $Q=(19,16)$. None of the eleven ports moves. Read bytes 7 and 14, counting from zero. With the primes alone we read 5 and 4. With the extra dot we read 4 and 4. There is our road.

At $Z'$ try the two primes on the vertical line two units to its left. Start at $A$ and go ten up. On the way, two to the right and four up, we have put the impala a place to stand. It spends 20 on the first jump and 40 on the second. Both primes are on the left strip. Again, the extra landing is on no strip at all.

These are the only two letters which change on the new grid. The ordered ports on **every** strip are exactly where they were. See `paper/evidence/witness-table/` for the letters and Appendix F.2 for the proof.

[Tinsman (§3.2)](https://www.preprints.org/manuscript/202612.0779) describes checking the table against the Feitsma–Galway enumeration. We repeated this check. Of the $31\,894\,014$ composites on the [base-two strong pseudoprime list](https://miller-rabin.appspot.com/), all passed base two and all failed on the selected second base using direct double-width arithmetic. For the $23\,355\,139$ below $2^{63}$ we also ran the device formulas as host code. We rely on the published enumeration for completeness.

How many such sites were there in our example annulus? The list contains $2\,050$ numbers between the squared radii, of which $1\,595$ are $1\bmod4$ and survive division through $10\,000$. Of these, 282 are not sums of two squares, $1\,304$ occur twice in the octant, and nine occur four times. This gives the $2\,644$ sites of §3.2.1. Try changing just the word 491 at index $70\,807$ to 2, repeating the first test. Of these $2\,644$ sites exactly $Z,Z'$ get through. This is a deliberate experiment. The new table would fail the digest check before upload. On the axis we test the coordinate itself. Base two agreed with an ordinary sieve on all $65\,536$ coordinates congruent to $3\bmod4$ in this interval. The one-sided argument for excluding a crossing in §5 does not require a perfect test for composites.

**Bounded storage.** The current CUDA configuration allocates up to $16\,384$ sieve candidates, $8\,192$ prime records, 128 retained groups and 192 ports per tile. These count different objects. Candidates are collected before geometric clipping; the last two limits constrain the exported record. A tile that fits one allocation can exceed another. The 27 reserved report bytes provide no additional port capacity, and exceeding a limit does not trigger an automatic enlarged retry.

Detected excess makes the evidence invalid. As explained in §3.2.4, the implementation may perform bounded partial work and conservatively latch an internal positive status after receiving an overflow report. That status prevents a false negative; it is not a path. Acceptance therefore examines both the device's capacity counters and the host's emitted overflow bits and requires them to be zero. Clean counters address detected capacity failures, not every possible implementation defect.

**Ordering and boundaries.** Reports must retain their tile identities through production and transfer. The caller supplies complete columns in increasing column order and reports in increasing row order. Counts and column guards check parts of this contract, but cannot independently detect every permutation or corrupted report. Small complete comparisons and independently reconstructed samples supply complementary checks (Appendix C.3).

The BZ check examines the two narrow intervals of squared radii defined in Appendix E.2 for Gaussian-prime norms. The historical application implemented an integer check for square $K$. The new executable can also handle nonsquare $K$ by the integer comparisons of Appendix E.2. A separate CPU program evaluates the endpoints independently. This remains an operational requirement, while §4.6 supplies the mathematical justification for radial collars. The application and postflight checker may use different records, so both must be preserved; the K40 example in Appendix C.4 shows why.

## C.3. Calibration and independent checks

Agreement is informative when the checker reconstructs the relevant object independently. Its meaning also depends on coverage: checking every step of one path is sufficient for a positive answer, whereas checking a sample of tiles is insufficient for a complete negative answer. We use several checks because they examine different possible failures.

**Complete bounded comparisons.** For a sufficiently small annulus within its checked numerical domain, an independent program enumerates all Gaussian primes, finds every permitted neighbour and forms the complete component partition. The resulting collar-crossing answer can be compared with tiled computation without using TileOp compression or the streaming frontier as the reference calculation. The bounded solver, `exact_global_uf`, provides this reference.

The useful cases include primes on the axis, diagonal clipping, lattice points exactly on tile or radial boundaries, shared strips, and changes between columns. Comparisons with the optimized path stay within its domain restrictions, including the sieve restriction $R_{\mathrm{inner}}\ge100$. Here is what happened when I tried checking the checker itself.

Take $K=1$ and radii 1 and 3. In the octant we have $(1,1),(1,2),(0,3)$. The first two are a unit apart. One is in the inner collar and the other in the outer collar. The reference program said `MOAT`. I had remembered the exceptional norm 2 in the function which took a number as input and forgotten it in the one which took a point.

The separate boundary check also gave the wrong answer. The inner interval in Appendix E.2 contains $2,3,4$. The old program started looking eight places below the upper endpoint, using an unsigned integer. It examined no numbers at all. The two errors agreed on the disappearance of $1+i$. The new versions give a crossing and a failed boundary check, as they should. No large annulus includes this prime.

The CPU checker now uses the same one-sided comparison for both collars. Given $0\le l\le h$, first ask if $h-l\le K$. If so, $\sqrt h\le\sqrt l+\sqrt K$. Otherwise compare $(h-l-K)^2$ with $4lK$, using unsigned 128-bit arithmetic. This also works close to zero and avoids a signed overflow for very distant points. In one test with outer radius four billion the old checker accepted a path ending at $(2,103)$ in an unoptimised build. An optimised build rejected it. `OracleRange.lean` proves the comparisons and the required word bounds. The regression tests include 117 small graphs and 306 pairs of boundary intervals.[^oracle]

Historical cases add scale and context but require matching mathematical questions. The K36 matrix in Appendix C.1 exercises complete annular scans at a fixed inner radius. The nearby outer radii $80\,015\,782$ and $80\,015\,790$ are an additional boundary-adjacent calibration pair in the implementation's test history. Expectations for such cases guide regression testing; a published upper bound on the origin component is not, by itself, an independent answer to a newly chosen radial-collar problem. Nor does calibration of one build verify every later execution.

**Independent production samples.** Regenerating a small collection of production TileOps checks the local computation at the actual campaign scale. The standard audit budget is 512 distinct tiles. Selection is deterministic and stratified across inner-collar, outer-collar, axis, diagonal, high-pressure and deterministic-random classes. The pressure class uses report occupancy to target large interfaces, with detected overflow given high priority. A fixed seed and selection rule make the selection reproducible; they do not make it a random experiment with a specified confidence level.

The manifest identifies the annulus and records the target, emitted count, class quotas, class counts and declared population exhaustion. A tile is emitted only once even when eligible for several classes. The tile-sample checker verifies agreement on run parameters, grid coordinates, active-tile membership, duplicate exclusion and sample counts. A class quota may be missed only if that class is declared exhausted; a total shortfall requires declared exhaustion of the deterministic-random population. The bundle checker further requires all requested classes to be declared exhausted before waiving its 512-sample minimum. These checks validate the submitted records and count declarations, but do not independently enumerate the campaign's sampling populations or recompute every class assignment.

**An error in choosing what to look at.** We originally ranked tiles using a deterministic mix of their two grid indices. I had checked how many tiles there were in each class. I had not asked how many columns those tiles came from. In May, for $K=36$ at width $15\,782$, the general class had 149 distinct tiles in just seven columns. I repeated the experiment in December with a different seed. Of the $221\,015$ columns the 149 tiles now occupied **five**. At $K=40$ the corresponding historical sample occupied 16 columns out of $2\,362\,351$.

The release packs the two 32-bit grid coordinates into one 64-bit word and uses a seeded permutation of this word (`tile-rank-v2`). We kept the December seed and the quotas fixed for this change. The same 149 places now went to 149 different columns. The other 363 places had their own purposes. For example, all the axis tiles ought to come from one column. A more dispersed sample still gives no probability of having detected an error.

Here is a second way of getting the sample wrong. At $K=34$ and radii 101 and $11\,319$ there are 45 tiles on the axis. I asked for 85. The sampler gave me 43.

Before asking for the axis, I had asked for tiles near the two circles. One tile on the axis was already in each of those lists. I had in fact got all 45. The error was in my check on the sampler. To make a list of 512 different tiles, count each tile once. To check whether you have exhausted a class, count every member of it on the finished list, however it got there.

For each sampled tile, the checker enumerates the halo's Gaussian primes afresh. It recomputes both the whole-halo components and the separate face-strip components, orders the ports, and derives the collar marks. It then compares the four face counts, the connectivity relation among ordered entries, the marks associated with each group, and the status. The local labels may differ: CUDA and CPU can enumerate primes in different orders. Equality therefore means the same labelled-partition semantics after a consistent renaming, not indiscriminate equality of every byte.

This comparison can expose a missing prime, an incorrect local union, a wrong shared interface or a misplaced collar mark in a sampled job. It does not recompute the unsampled jobs or establish that their complete composition was correct. Increasing the sample count examines more jobs, but does not turn the audit into a certificate of absence. We report the actual count and selection rule, without attaching a statistical error probability.

**Which prime is number 1?** A separate diagnostic compared the CPU and GPU parent arrays after local union–find. On the first tile at $80\,000\,000$, element 1 in one array was 0. In the other it was 1. Counting from zero, these were the two lists.

\begin{center}
\small
\begin{tabular}{@{}r l l@{}}
\hline
Index & CPU sieve & GPU bitmap\\
\hline
0 & $(4,80\,000\,001)$ & $(19,80\,000\,000)$\\
1 & $(5,80\,000\,004)$ & $(59,80\,000\,000)$\\
\hline
\end{tabular}
\end{center}

The first pair is one jump apart. The second belongs to different components of the clipped halo. We checked for detours. The CPU had listed primes a column at a time, the GPU a row at a time. Both were right. Comparing the answers to two *different* questions had taken remarkably little code.

The diagnostic now puts the primes in the same order, checks the coordinates at every index, and only then compares parents. It builds a second report from the CPU primes. We also repaired a debug download. It had been reading whole arrays of which only a prefix had been written. For the seven worked tiles Compute Sanitizer's initialization check went from 8,055 errors to zero. The number can be reconstructed from the lengths of the unwritten tails. On tile $T$ alone we had $8192-2506=5686$ unused positions and as many unused parents, each four and two bytes respectively. In 32-byte sectors these account for 711 and 356 errors. Appendix A.2 describes a separate issue in the production code. The two diagnostic repairs here affect how we inspect an execution.[^hardware-check]

[^hardware-check]: See `paper/evidence/release/HARDWARE.md` for the before-and-after tests, the error count and the separate evenly spaced selection of 512 tiles on each of two annuli. These diagnostics use the campaign CPU library. They are additional to the independent checks of the manifested production samples.

**Complete positive witnesses.** A positive answer has a directly checkable object: a coordinate sequence $p_0,\ldots,p_m$ with all points prime and in $R$, consecutive distances at most $\sqrt K$, $p_0\in\mathrm{geo}_I$ and $p_m\in\mathrm{geo}_O$. The path checker examines every coordinate and every step, with the axis and off-axis primality rules treated separately. The checker insists that successive points are different. Delete any consecutive repetitions first. Successful checking establishes the entire annular crossing even though most TileOps have not been inspected. It still establishes no connection from the origin to $p_0$.

The saved K36 certificate at radii $73\,339\,843$ and $73\,372\,611$ illustrates this distinction. Its 30,340 coordinates run from $(38\,515\,728,62\,412\,115)$ to $(38\,544\,823,62\,432\,650)$. A fresh local build of the independent checker accepted the complete sequence. The accompanying older profile records early exit and lacks the later build/hash metadata. The crossing is checkable from its coordinates; assigning it to a fully documented historical performance result requires additional provenance.[^positive-example]

\needspace{14\baselineskip}

The coverage of these checks can be summarized without treating them as interchangeable:

| Check | Object reconstructed and coverage | Dependence that remains |
|:------------------|:-----------------------------------|:----------------------------|
| Bounded comparison | Complete prime graph and crossing answer for the small specified annulus. | Other sizes, builds and device executions. |
| Production sample | Complete local report semantics for each manifested tile. | Unsampled reports and complete host composition. |
| Positive path | Every prime, step and endpoint of the supplied crossing. | Run association; no origin reachability. |
| Enlarged graph (§6.6) | Complete sweep of candidate sites, with a second connectivity algorithm. | Correct execution of the sweep and the recorded maximum. |
| Profile and artifacts | Parameter, completion, validity and identity consistency. | Truth of recorded execution facts and implementation behavior. |

**What independence means here.** The sample and path checkers use `independent_moat.hpp`. A build check rejects direct includes of campaign or CUDA campaign headers in the verification sources it scans. These two checkers use direct 128-bit modular multiplication and seven fixed Miller–Rabin bases. CUDA uses Montgomery arithmetic with base 2 and a table-selected FJ64 witness. The additional computations of §§6.6–6.9 have their own arithmetic and evidence. Local sample reconstruction uses direct prime enumeration and all-pairs distance checks rather than the CUDA sieve, bitmap lookup and concurrent unions. These differences reduce shared implementation dependencies.

Several verification tools nevertheless share the same arithmetic header, and all implement the same Gaussian-prime and radial definitions. Compiler and hardware diversity must also be documented when claimed. Independence therefore refers to the implementations and objects actually compared; placing tools in separate directories would not establish it.

A negative has no analogous single path to inspect. The production evidence combines complete detector coverage, implementation checks and independently regenerated samples. This supports a reproducible computational observation, while leaving unsampled local operations and their complete composition dependent on the implementation. The 512-tile check cannot certify a complete negative. For the separate calculations on enlarged graphs we supply a way of repeating the whole search (§6.6).

[^positive-example]: The 5 May 2026 file `k36_lower_span.cert.json` is reproduced as `k36-r73339843-w32768.json` under `paper/evidence/witnesses/`. Compare the digest in `summaries/k36-path.json` and run `replay.py` in `paper/evidence/`. Checking its coordinates requires no knowledge of the missing GPU build.

## C.4. Accepting and preserving a result

The detector verdict names the answer computed; the evidence record states what supports that answer. A valid early positive and a complete negative have different completion requirements. For a negative, every scheduled column must be consumed and
$$
N_{\mathrm{ingested}}=N_{\mathrm{produced}}=N,
$$
with valid reports in their correct positions. Accepted evidence requires clean profile, BZ and overflow records and manifested independent samples. An accepted positive additionally carries a coordinate certificate supplying the crossing witness. An interruption before either sufficient outcome leaves incomplete work; a failed validity check makes the affected evidence unusable for the requested claim.

Mathematical permission to stop is separate from the available audit route. The application requires complete coverage for its audit/full sample output. It processes these batches serially, with the one exception for the $K=34$ census in Appendix B.2.3. Thus a positive search can stop early, while its confirmation scan may continue through all tiles to collect the required evidence. Optional overlap in other modes can also launch work later discarded after a positive; the current produced-tile counter does not include all such discarded speculative work.

\needspace{16\baselineskip}

| Postflight status | Meaning |
|:-------------------------------|:------------------------------------------|
| `REJECT` | A required contract, artifact or verification check failed. |
| `RUN_CONTRACT_PASS` | Recorded run evidence is coherent; no sample audit or path proof was accepted. |
| `TILE_SAMPLE_AUDIT_PASS` | Run checks and independent reconstruction of the manifested sample passed. |
| `SPAN_PROOF_PASS` | A positive coordinate certificate passed, together with the applicable bundle checks. |
| `CLAIM_PROOF_MISSING` | The row requested a claim proof not supplied by its otherwise valid evidence. |

`MOAT_PROOF_PASS` is reserved for a future independent negative certificate; the current checker cannot produce it. These are evidence classes, not successive mandatory experiments. Read a status with the requested row class, warnings and underlying artifacts. In particular, reproducing a sample audit requires regenerating its tiles, not merely accepting the bundle's saved pass declaration.

**A preserved negative audit.** The K40 run at $R_{\mathrm{inner}}=855\,000\,001$, $R_{\mathrm{outer}}=855\,262\,145$ and $W=262\,144$ recorded $2\,689\,814\,835$ active, produced and ingested tiles, disabled early exit and zero device and host overflow counters. Its profile identifies an RTX 4090 and source revision `7ddbc3f25d7f`. Rechecking the preserved files locally reproduced the saved sample-audit pass, regenerated all 512 manifested TileOps, and matched the recorded artifact hashes.[^negative-example]

Its boundary evidence illustrates why a pass label alone is insufficient. The original command enabled the runtime BZ override because the embedded check does not handle nonsquare K40. Postflight instead selects a separate BZ log, which reports one integer candidate in each interval and no Gaussian-prime norms using 50-decimal-digit arithmetic. The checker requires its selected record to be checked, clean and marked as not overridden. The external record's synthesized `override_used=false` satisfies that field check; it does not erase the original runtime override.

**Independent check of the K40 arithmetic.** On recomputing the two intervals with exact integers, the inner interval contains only $731\,025\,012\,524\,989\,651$ and the outer only $731\,473\,325\,851\,695\,567$. Both are $3\bmod 4$. A square is 0 or 1 modulo 4. Neither candidate is a sum of two squares. The Lean proof `Boundary.k40_no_norm` checks the intervals and this exclusion independently.

**Repeating the run.** Source `9380e08b4d70` checks exactly those two integers in the application. The December run has no override. All active tiles were produced and consumed, with no early exit. Both the sample comparison and the separate address checks passed. The postflight record still warns that the distributions of candidate and prime counts are unavailable from the reports. Three separate GPU comparisons on 512 evenly spaced addresses checked local parents, geometry flags and complete reports against the campaign's CPU routines.

Which reports did we choose for independent reconstruction? Compare the 87 general selections in the May sample with the 87 in December. The former came from 16 columns between indices $131\,023$ and $131\,054$. The latter came from 87 columns between $24\,001$ and $2\,361\,258$. Here both seed and rule changed. The fixed-seed comparison is in Appendix C.3.

There were 67 high-pressure tiles in common, nine from the axis and nine from the diagonal. At all 85 common addresses the two executions gave identical reported data. The two files therefore let us recompute 939 distinct TileOps. See `paper/evidence/release/overlap.py` for a comparison by address and Appendix D.2 for the clocks.

A prime in this shell belongs to the outer collar exactly when $n\ge731\,473\,325\,851\,695\,567$. Thus, subject to the complete-execution assumptions of Theorem 4.14, the negative implies
$$
  n < 731\,473\,325\,851\,695\,567
  \qquad\text{for every origin-reachable prime.}
$$
The boundary calculation takes very little work. Establishing that the program really processed all the necessary connections is the expensive part.

Keep three things together. The **specification** gives the question, purpose, geometry, build, device, command, schedule and stopping rule. The **execution record** gives counts, completed columns, capacity evidence, raw profile and output, BZ source, sample manifest and records, and any positive path. The **verification record** identifies the checker source and build, coverage, commands, results and warnings. Link them by path, size, schema version and hash.

The orchestrator hashes the files. The compact checker checks the form of the saved hashes. On replay we have to check the files themselves. In `paper/evidence/` we give the retained paths, samples, selected fields and original hashes where available. We have omitted most raw logs. A hash cannot recover a missing field. See §6 for the gaps. The strict upper bound from Theorem 4.14 still requires the execution assumptions. A sample pass by itself cannot give it.

**How did we know how many letters to expect?** I would rather check the number $2\,689\,814\,835$ without asking the program which sent me the letters.

Draw just the corners of the squares. Let $U$ count the corners in the closed octant on or inside the outer circle, $V$ those strictly inside the inner circle. Which tiles have we counted if we take $U-V$?

For the first count use each corner as the **lower left** of a tile. For the second use it as the **upper right**. This works for every tile $(i,j)$ with $i\le j$. If the bottom left is too far out, we lose the tile. If the top right is too far in, we lose it too. Otherwise start at the bottom left and go up to the top and then right, one unit at a time. We stay in the octant. We cannot step right over a closed annulus of positive integer width.

I have made two mistakes. A corner on the vertical axis can never be an upper right corner. Put back all $3\,339\,844$ of these in $V$, counting the origin. And we can have $j=i-1$. The tile has just one point in the octant, its top left corner on the diagonal. Put in the 724 such corners in the annulus. We get
$$
 N=4\,383\,073\,341\,249-4\,380\,386\,866\,982
       +3\,339\,844+724=2\,689\,814\,835 .
$$

![Radii 11 and 12, side two. We get $20-17+6+1=10$ squares. Each orange square owes its existence to one point. The blue square has three points in the ring. All four of its corners miss.](../figures/ten.svg){width=100%}

For 35 to 47 with side five I get $43-24+7+2=28$ letters. We open just two in Appendix F.2. The counts are in `formal/corners/`.

[^negative-example]: Historical run `w262144_855000001_audit`, 16 May 2026. The October recheck at `d4fdf95aaa8c` verified the profile, manifest, sample, BZ log and stdout hashes and reran the sample and postflight checkers. The exact nonsquare boundary calculation and the fresh CUDA work belong to the December revision.

\clearpage

## C.5. Reproduction and measurement

To check a saved path I can use a laptop. To reproduce the observation I can write a different program that answers the same mathematical question. To reproduce the timing I would very much like the original machine back.

**What did we count?** How would you like to go through nearly eight million tiles a second? Take the last line of Table 6.2. We have a grid of $23\,802\,929$ tiles. My program gives me an answer in $2.992411759$ seconds. I make that
$$
   \frac{23\,802\,929}{2.992411759}\simeq 7\,954\,430 \qquad\text{tiles per second.}
$$
Can I have the reports?

We made $199\,958$ of them. I make that about $66\,822$ a second. How many of them would you have liked to see?

Just the first 259.

Where on earth did 259 come from? With $S=256$ the width of this ring is exactly 128 tile sides. In the first two columns every lattice point of the ring has height between $60\,000\,000$ and $60\,032\,768$. Both heights are grid lines. Take all 128 rows between them and, since our squares are closed, one more on each side. That makes 130. In the second column we lose the top row. Can you see why? The one point which gave us that row was on the axis. So $130+129=259$.

And $199\,958$? We put as many **whole columns** as we can in a batch of $200\,000$. We fit $1\,550$. One more would bring us to $200\,087$. I had asked the program to stop at the first positive. It read two columns and threw $199\,699$ letters straight into the wastepaper basket.

The other experiment took $324.186$ seconds to do all the work. Use that clock for the full grid. For an early exit give the time to the answer and both fractions of the grid, produced and ingested.

Neither timing supplied a path. I went back to see what one could actually prove with the first 259 letters. It turns out that we can name three consecutive primes on every crossing if we give the impala just enough room. See Appendix F.3.

To time a code change keep the hardware and workload fixed. To compare machines keep the implementations comparable and record the builds. Changing $K$, radius or width can change the number of groups, the number of ports and the work of joining them even if the number of tiles stays put.

**Which clock?** The current engine starts its timer at entry to `main` and stops after writing requested samples and certificates, before serialising the profile. External process time also includes startup, profile writing and shutdown. Compilation and independent checks are separate.

`cuda_k1_k5` uses a host clock around dispatcher calls, including allocation, transfers and synchronisation. We time the individual stages with device events. The host measures composition and snapshots separately. Some of these intervals overlap. Adding the times counts that overlap twice. For historical runs we use the timer definitions of the recorded versions.

For performance tests use an otherwise idle GPU. Record the device, host, compiler, driver, CUDA version, chunk and slab sizes, and instrumentation. For new short comparisons use a warm-up and at least three timed runs. Give the individual times. A long run done once has no observed run-to-run variance.

**Memory and cost.** Count entries to measure the live frontier. Count allocated slots to measure reserved storage. To find out how much of the process was resident, ask the operating system. These can give quite different pictures of the same run. On the device `phase1_peak_bytes` and `phase2_peak_bytes` estimate allocations. The compiler register limit tells us how many registers we allowed. Read the build report to find how many the kernel uses. We leave missing counters blank. To put a price on the computation we need the rate and the time actually billed, including any charge for provisioning or idle time.

[^oracle]: See `verification/test_annulus_numbers.py` and `verification/test_tile_numbers.py`. The tests also check the rejection of fractional coordinates, oversized radii and out-of-range fields in sampled reports. The device implementation has its own domain checks (Appendix C.2).
