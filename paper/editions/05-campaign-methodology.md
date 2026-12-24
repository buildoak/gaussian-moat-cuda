# 5. From the proof to a checked computation

In §3 we described the algorithm. In §4 we proved it correct. To claim an upper bound from a particular run of the program we must now show that the run satisfied the hypotheses of the proof.

Take just one of these requirements. Each report must reach the host at the address of the tile that produced it. How much can go wrong if we get two addresses mixed up?

At $K=4$, $S=5$ and radii 55 and 70 there is a crossing. Interchange the reports of tiles $(5,10)$ and $(5,11)$. **Every report is genuine. Every face count agrees. The program now tells us that no crossing exists.** Section B.1.2 gives the calculation and a second pair of tiles for which the mistake creates a crossing.

We shall examine what a run must establish and how much of it we can check independently. One walk can settle a positive answer. A negative answer has to account for every possible start and every route from it.

## 5.1. The choice of annulus

Hold the inner circle fixed and suppose the width $W$ exceeds $2\sqrt K$. A crossing of a wider annulus starts below $R_{\mathrm{out}}-\sqrt K$, where $R_{\mathrm{out}}$ is the old outer radius. Stop at the first landing at or beyond this threshold. The jump began below it, so it ends inside the old circle. Thus once a width fails, all greater widths fail too. Move both circles and a crossing may reappear. We may now start at any prime in the new inner collar, even one we cannot reach from zero.

<!-- insert C.1 -->

## 5.2. Conditions for a valid scan

In the large GPU scans we use squares of side $S=256$ and zero grid offset. To separate opposite face strips and to allow us to omit groups without ports we require, respectively,
$$
2\lfloor\sqrt K\rfloor<S,\qquad
W=R_{\mathrm{out}}-R_{\mathrm{in}}>S\sqrt2+2\sqrt K.
$$
We check arithmetic ranges and reject a run if any tile exceeds its allowance for candidates, primes, groups or ports. An overflow can set the program's crossing bit even in the absence of a crossing.

In December we corrected two concurrent operations in the CUDA code. One thread could read an entry in the union–find array while another was changing it. The same conflict could occur when updating the marks of two different groups stored in one word. We now use atomic operations for the concurrent parent accesses and for combining the marks (§§A.2 and A.4). We repeated the comparison on the same machine with the same sample selection (§D.3).

Our standard runs check for starts and finishes which fail a simple test on the lattice (§E.2). For instance a jump from strictly inside a circle of integer radius $r$ can land no farther out than $\sqrt{r^2-1}+\sqrt K$. If we find an inner-collar prime beyond this distance we reject the choice of radii. This precaution in choosing the annulus is separate from the proof, which allows every prime in the collars (§4.7).

<!-- insert C.2 -->

## 5.3. Checking a walk or a count

To verify a reported crossing (`SPANNING`) we ask for a path. From a record of the joins we can identify the tiles concerned and regenerate their primes on the CPU (§B.2.4). An independent checker verifies that every point is a Gaussian prime in the annular octant, that the path starts in $I_R$ and ends in $O_R$, and that every jump has squared length in $(0,K]$. The first prime need not be reachable from zero. For some early searches we have only the detector's report.

<!-- insert C.3 -->

**Checking a count.** A walk to the farthest prime leaves open how many others we can reach. Each prime must be counted by exactly one tile. We account also for groups retired from the frontier and check the final count and maximum against a separate search (§6.2).

## 5.4. Evidence for a negative answer

One lost connection could change the answer (§1.5). Suppose the geometry and capacity checks pass, each active tile's report is valid and in its proper place, and the host correctly combines all the columns in order. If this scan finds no crossing (`MOAT`), Theorem 14 puts every point reachable from zero strictly inside the circle of radius $R_{\mathrm{out}}-\sqrt K$.

For each run in Table 6.2 we independently reconstructed 512 selected reports on the CPU. For each report we compared the four face counts, which ordered ports share a group, the corresponding collar marks and the status. For the upper bound at $K=40$ the complete scan used $2\,689\,814\,835$ reports. Agreement on 512 tiles leaves open the possibility of a missing jump on the next one.

For the two principal upper bounds and the wider calibration band we made a second calculation over the *whole annular octant* on the CPU. This time we even let the walker land on some composites. We kept every prime, every permitted jump and every start in the inner collar. In the enlarged graph we may have created a crossing. We cannot have destroyed one.

Section D.4 compares the greatest squared radius reached in each enlarged graph with the threshold for the outer collar. Each calculation, correctly executed, suffices for the bound.

<!-- insert C.4 -->

## 5.5. Measuring the work

We could start the clock when we chose the first pair of circles or when we chose the last. The difference can be several days of unsuccessful attempts. We time the scan at the stated radii.

**Engine time** includes prime generation, computation and transfer of the reports, the host joins and any requested samples and paths. It excludes compilation and independent checks.

**Stopping at a crossing.** If the host stops at the second column of a batch, the GPU may already have computed the entire batch. The numbers of jobs scheduled, executed and used can all differ. We quote rates for complete scans, with early exit disabled.

**Counting primes.** Generating the same prime twice costs us time. It still counts once in the annular octant, both for primes per second and for bits per prime.

<!-- insert C.5 -->
