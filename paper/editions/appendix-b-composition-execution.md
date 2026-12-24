# Appendix B. Host composition and execution

## B.1. Updating the frontier on the host

Let us join the two reports we have just read (§A.5). For ports 5, 6 and 7 the entries are $[5,5,23]$ on the right of $T$ and $[22,19,19]$ on the left of $U$ (Figure 17). By the time we read $U$, positions 5 and 6 already lead to the same component on the frontier. At position 6 we join that component to group 19 of $U$. Position 7 leads to this very group. All three ports now connect.

### B.1.1. Processing one column

The number 19 has meaning only within the report of $U$. In general we give each group used at a port a node $(T,\ell)$, where $T$ is the tile and $\ell$ its label. Write $\Lambda_T$ for the set of labels used at ports on $T$. We may omit a marked group without ports in the crossing test (§3.2.4). If it has an inner mark, we shall need it when we count the primes reachable from the inner collar (§D.5).

We enter column $i$ with the right-face ports of the preceding column, their partition into connected classes and the two marks of each class. We also know whether any component has already joined the collars. We shall update this information as we pass from frontier $F_{i-1}$ to $F_i$ (§3.4.2).

The transition has three parts. First, create nodes for the groups used at ports in the new column, copy their marks and join vertical neighbours. Second, match the left-face lists against the preceding column's right ports, at equal rows and port positions. Third, visit every current right-face entry and find its final union–find root. Give each distinct root found in this way one compact node carrying its accumulated marks. Several entries may refer to that node. No later report can join a component without a current right-face entry. A crossing found in such a component survives in the separate $\mathit{span}$ flag.

**Column-transition pseudocode.** The input is the next column index $i$ and its complete, valid report array, supplied in increasing row order. The previous frontier and its compact union–find state are retained from column $i-1$. Initially both are empty and $\mathit{span}=\mathrm{false}$. `Join` combines roots and ORs their marks. The pseudocode describes valid-input composition. Capacity-failure handling remains as in §3.2.4.

\begin{center}
\begin{minipage}{\linewidth}
\small
\renewcommand{\arraystretch}{1.16}
\begin{tabular}{@{}r@{\quad}p{0.91\linewidth}@{}}
1 & Require the next scheduled index $i$ and the grid's exact report count for $i$.\\
2 & Initialise a fresh map from current tile/label pairs to host nodes.\\
3 & For each tile $T=T_{i,j}$, in increasing $j$:\\
4 & \quad For each distinct $\ell\in\Lambda_T$, create node $(T,\ell)$ with its report marks.\\
5 & \quad If $T_{i,j-1}$ exists, then require equal top/bottom port counts.\\
6 & \qquad For each shared position $k$, \texttt{Join} the groups named by those entries.\\
7 & For each row $j$ present in both columns $i-1$ and $i$:\\
8 & \quad Require equal preceding-right and current-left port counts.\\
9 & \quad For each shared position $k$:\\
10 & \qquad \texttt{Join} the old frontier node at $(j,k)$ with $(T_{i,j},L_{T_{i,j},\mathrm{left}}[k])$.\\
11 & $\mathit{span}\gets\mathit{span}\lor[\text{some current root has marks }(1,1)]$.\\
12 & Initialise empty next-frontier list $F'$, compact-node map $Q$ and mark array $M'$.\\
13 & For each current right-face entry, in increasing $(j,k)$:\\
14 & \quad $r\gets\operatorname{Find}(T_{i,j},L_{T_{i,j},\mathrm{right}}[k])$.\\
15 & \quad If $r$ is absent from $Q$, then assign it a fresh compact node $q$.\\
16 & \qquad Set $Q[r]\gets q$ and $M'[q]\gets$ the two marks at $r$.\\
17 & \quad Append $((j,k),Q[r])$ to $F'$.\\
18 & Replace the old union–find by one root per compact node, with marks $M'$.\\
19 & Replace the frontier by $F'$; discard all other connectivity nodes.\\
20 & Retain this column's reports and grid coordinates for the next face matches.\\
21 & Advance the expected column index; return $\mathit{span}$.\\
\end{tabular}
\end{minipage}
\end{center}

Line 11 tests for a crossing before any component retires. The implementation obtains the same result by testing the bits after each mark update and union. With no current right ports, lines 12–19 produce an empty connectivity state. An empty scheduled column is processed the same way. It clears the frontier and becomes the preceding column. The algorithm never skips a gap to connect nonadjacent columns. A later column can still contain a crossing.

### B.1.2. Host implementation and storage

**Which tile sent this report?** After `init(grid)`, `StreamingCompositor` takes one column at a time through `ingest_column(i, column_tileops)`. It checks the column index and length against the grid, assigns successive reports to successive rows and checks the labels it uses against the range $1,\ldots,128$. It rejects unequal counts at a shared face. It relies on the caller to supply well-formed reports in the right places.

How much damage could we do by exchanging just two reports in a column? Take $K=4$, $S=5$ and the two annuli below in our octant. We can afford to test every candidate by trial division and every pair of primes for a jump. The radii are too small for the production sieve (§B.2.1). We formed the whole graph and, separately, joined the strip reports by position. The two answers agreed. Then we interchanged the indicated reports and repeated the joins. Every shared face still had matching counts.

\begin{center}
\small
\begin{tabular}{@{}lrrlccc@{}}
\hline
Radii & Primes & Tiles & Pair & Ports & Correct & Swapped\\
\hline
$55$–$70$ & 112 & 46 & $(5,10),(5,11)$ & $2,2,1,2$ & Crossing & None\\
$40$–$52$ & 75 & 31 & $(1,8),(1,9)$ & $2,2,2,2$ & None & Crossing\\
\hline
\end{tabular}
\end{center}

The four counts apply to either tile, in bottom, top, left, right order. In the second pair even the partition of the eight port positions is identical. Both bottom ports of $(1,8)$ lead to the inner collar. Both top ports of $(1,9)$ lead to the outer collar. Exchange the reports and these are precisely the faces we join. Either match now gives a spurious crossing.

Reversing the order in which we visited the reports while keeping their tile indices fixed left both graph answers intact. The streaming algorithm has the additional requirement that we present complete columns in order. The examples show why we need the assignment hypothesis even with perfect local calculations. They give no evidence of a misplaced report in a campaign.

**Storing a column.** For the current column, `current_group_nodes` reserves 128 lookup slots per tile. `node_for_group` fills a slot on first use and reuses it thereafter. Actual union–find nodes are created only for referenced groups. `mark_tile_ports` visits all four face lists. `match_io` performs vertical top/bottom matches, and `match_lr` joins to the old frontier using row and one-based port position. The names `I/O` in the former method denote bottom/top faces. The radial marks are held separately. Host parent and reach arrays hold the composed partition. Root merges use OR for the two bits and update `spanning_detected` when both are present.

`build_current_frontier` collects **all** current right ports, including exposed ones with no neighbour to come. `compact_to_frontier` assigns a new node to each represented root and copies its marks. These compact node numbers are temporary. The implementation also retains the preceding column's TileOps and coordinates for the next count checks and row matches. The call to `ingest_column` updates the state. We read the flag of line 21 separately with `has_spanning()`. `finalize()` permits a negative result only after the final scheduled column.

During a transition we need the preceding frontier, the new column's groups, the reports and coordinates of adjacent columns, and temporary arrays for compaction. At fixed report capacities the largest columns held simultaneously determine the storage required for these objects. Clearing a vector can retain its allocated capacity. Thus a smaller frontier need not reduce the memory in use. The grid, report batches, device workspace and any additional records kept to reconstruct a path have their own costs.

### B.1.3. When is a single change of tile sufficient?

In §3.4.1 we went from $u=(8599,8656)$ to $w=(8608,8667)$ through the two halos with 23 primes between them. Ten primes lie in both. At $K=10$ we can get from $u$ to port 1 on the left, go from port 1 to port 2 on the right, reach port 3 on the left and finish on the right. The sets of ports accessible from $u$ on the left and from $w$ on the right are disjoint.

With only one change we should have to increase the jump limit. We can say by how much. Keep the two sets of primes fixed, $V_T$ on the left and $V_U$ on the right. Write $\beta_T(p,q)$ for the least jump length bound that connects $p$ and $q$ within $V_T$, and similarly for $U$.

For a change at $v$ we must allow the larger of the two bounds. The best we can do with a single change is

$$
\min_{v\in V_T\cap V_U}\max\{\beta_T(u,v),\ \beta_U(v,w)\}.
$$

Three of the ten choices require a jump of length $4$, the other seven $\sqrt{26}$. We can check these numbers by trying the squared distances between the primes plotted in §3.4.1 in increasing order until both parts of the walk are possible. With three changes the longest jump need only be $\sqrt{10}$.

For two neighbouring halos the reports alone tell us whether one change suffices for **every** connected pair of groups on opposite sides. Give each left group a row and each right group a column. Mark a cell if the groups share a port. The condition is that any three marked corners of a rectangle imply the fourth.

Indeed, three corners give a walk with three changes. A single change between the same end groups would require the fourth corner. Conversely, take a shortest sequence of changes between two connected groups on opposite sides. Its length is odd. If there are three or more changes, the rule lets us replace the first three by one, contradicting minimality.

Return to the full-size tile $T$ and its **right** neighbour in Figure 17. They fail this test. At positions 12, 6 and 5 on the shared face we find $(25,19)$, $(5,19)$ and $(5,22)$. We have three corners. The left list contains 25 only at positions 10 and 12. Opposite these entries the right list has 25 and 19. There is no $(25,22)$.

## B.2. Scheduling the GPU and the host

Nothing in a tile calculation requires the preceding column to have finished. The host, however, needs a complete column before it can update the frontier. We can therefore divide the GPU work to fit the available device memory, provided we restore the order of the reports before composition (§3.5). Figure 52 shows the default schedule, in which the host finishes reading one batch before dispatching the next.

### B.2.1. Preparing a finite run

A group without ports cannot leave its tile. To rule out a crossing within such a group, we required the gap between the two radial collars to exceed the diagonal of a tile. We must check this inequality before starting a run. Both radii are integers, but the diagonal and the jump length need not be.

The inputs are integer radii $R_{\mathrm{in}},R_{\mathrm{out}}$ and the squared jump limit $K$. The executable must be built for that $K$. The grid has $S=256$ and zero offset. We require

$$
2\lfloor\sqrt K\rfloor<S,
\qquad R_{\mathrm{out}}-R_{\mathrm{in}}>S\sqrt2+2\sqrt K.
$$

Write $W=R_{\mathrm{out}}-R_{\mathrm{in}}$. Squaring the second lower bound and rounding the remaining square root upwards gives the sufficient test

$$
W^2>2S^2+4S\lceil\sqrt{2K}\rceil+4K.
$$

At $S=256$ the smallest integer width passing this test is 374 for $K=32$ and 375 for both $K=36$ and $40$. At all three jump limits the exact and rounded conditions admit the same integer widths. Rounding can matter. At $K=34$ the exact inequality allows width 374 and the program requires 375. In general rounding increases the squared threshold by less than $4S$. Whenever $W$ passes the exact test, $(W+2)^2-W^2=4W+4>4S$, so adding two integer units always suffices. This comparison is proved in `Thickness.lean` as `two_more`.

There is a second, optional test in the C++ library. It rounds $\sqrt2$ up *before* multiplying by $S$. This would require $W>524$ at $K=36$ and $W>526$ at $K=40$. The CUDA application does its own check and leaves this option off.

For comparison, at $K=36$ the two closed radial intervals are disjoint exactly when $W>12$. With $S=256$, the port-based composition uses $W>256\sqrt2+12\approx374.04$. The choice of $K$ must also give a supported CUDA layout. In particular the number of rows, the number of words per row and the sizes of the thread blocks must agree with the indexing code.

The application requires $R_{\mathrm{in}}>\sqrt{2K}$, a restriction independent of the folding argument for the octant. To avoid crossing out prime norms as multiples of themselves, the release application also enforces the sieve bound $R_{\mathrm{in}}\ge100$ (§3.2.1).

At the other end we need room for the last halo. Even if a circle passes through a grid line, the closed square beginning on that line can be active. The largest coordinate in a halo is bounded by $S\lfloor R_{\mathrm{out}}/S\rfloor+S+C$. To keep this within a signed 32-bit coordinate the application requires
$$
R_{\mathrm{out}}\le S\left\lfloor\frac{2^{31}-1-C}{S}\right\rfloor-1.
$$
The lowest coordinate is at least $-C$. At $S=256$, $C=6$, the upper limit on $R_{\mathrm{out}}$ is $2\,147\,483\,391$. The norms fit in signed 64-bit arithmetic, and §A.4 gives the wider collar comparison. Each tile must still pass the separate capacity checks.

A lattice point strictly inside the inner circle has squared radius at most $R_{\mathrm{in}}^2-1$. Even before we test for primality, this single unit can rule out a proposed jump into the inner collar. There is a corresponding restriction outside the outer circle.

Before grid construction and GPU work, the application also checks narrow intervals of squared distances near the collar thresholds for Gaussian-prime norms. This is the *bad zone* (BZ) check. Passing it does not establish that every collar prime can jump to an integer point beyond the corresponding boundary. The upper bound uses only the inclusion of every possible crossing endpoint in its radial collar (§4.7).

The application rejects an unclean or unsupported BZ case unless a diagnostic override is explicitly enabled. The default test requires square $K$. The option `--exact-integer-bz` also handles nonsquare $K$ by integer comparisons and cannot be combined with the override. If a run uses the override, we need a separate boundary record to assess it (§C.4).

Grid construction determines every required column, its row interval and the total number $N$ of tile jobs (§3.3). The host checks the shape of the towers, the shifts of their endpoints and the neighbours at diagonal contacts. It expands the row intervals into lists of tile coordinates only as batches are needed, preserving increasing column and then row order.

We initialise the dispatcher once per run. It uploads the annulus constants, sieve tables and jump-offset table to device constant memory, and the fixed FJ64 base table to a separate device allocation. Every tile uses these common read-only inputs. The host sends the position and grid indices of each tile to the GPU. It has to recover the identity of the returning report from its position in the batch.

### B.2.2. Producing reports with bounded device storage

At $K=40$ and radii $855\,000\,001$ and $855\,262\,145$ the grid has $2\,689\,814\,835$ tiles. At 256 bytes apiece, the reports alone would take over 640 GiB if we kept them all at once. Use 64 bits for cumulative tile counts, offsets into the full list of jobs and byte totals. The GPU can reuse a set of working arrays once it has finished computing the corresponding reports. The host needs to keep each report until it has made the last face match that uses it. These two storage requirements lead to different ways of dividing the same list of jobs.

![Execution ownership and scheduling, shown schematically. The upper panel separates host scheduling, device working arrays and host composition. The lower panel partitions the same 19 jobs at four levels. With target 8, the ten-tile column forms an oversized host batch. Its chunks and slabs split the column, but composition receives all ten reports together. Shared tables and status transfers are part of the run.](../figures/module35-execution.svg){width=100%}

The application forms a **host batch** from consecutive whole columns, aiming for a configured tile-count target $H_b$. The default is $200\,000$. It closes a nonempty batch before adding a column that would exceed the target. A single taller column is kept intact, so a host batch can exceed $H_b$. An empty scheduled column is handled explicitly between batches and requires no GPU job.

Inside each dispatch, the same ordered coordinate list is divided into **chunks** of at most $H_b$ tiles, then into **device slabs** small enough for the allocated workspace. A chunk or slab may end halfway through a column. These divisions control storage and transfer. The dispatcher writes each returned slab into its original positions in the host result array. When the dispatch finishes, those positions again form complete columns.

In Figure 52 the ten tiles of column 1 exceed the host target of eight. The dispatcher takes eight tiles and then two. With room for three tiles at a time, the first chunk needs three slabs of sizes 3, 3 and 2. The second chunk needs one slab of size 2. The compositor receives all ten reports together.

**The six kernels.** For each slab the dispatcher copies its coordinates to the GPU, waits for that transfer, and launches six kernels in order on one compute stream. Each main kernel assigns one cooperating thread block to each tile in the slab. Block sizes differ as described in §§A.1–A.3.

| Kernel | Data produced for the following stages |
|:---------------------------|:----------------------------------------------------|
| `kernel_sieve` | Bounded candidate lists and candidate-overflow status. |
| `kernel_mr` | Clipped, primality-tested halo bitmaps. |
| `kernel_compact` | Row prefixes, compact prime positions and counts. |
| `kernel_uf_v2` | Halo connectivity, retained-group labels and collar marks. |
| `kernel_face_encode_v2` | Strip-port representatives with group labels and report masks. |
| `kernel_face_sort_pack` | Ordered face lists in the completed 256-byte reports. |

The order matters *within* each tile. Ports require the prime list and halo labels, and packing requires the port representatives. Between tiles there is no such dependency. A later kernel can read working arrays left in device memory by the preceding kernel, without returning them to the CPU. The logical stages explained separately in §3.2 are fused where the table indicates. Collar marking does not introduce another launch. The code's historical K1–K5 stage names thus cover six main kernel launches. A separate overflow-summary kernel collects status counters when that reporting path is enabled.

Adding up the primes found in overlapping halos would count some primes more than once. In the census runs we assigned each prime to just one tile by including the lower and left edges of its square and excluding the upper and right edges. An additional kernel reads the halo labels just after local union–find, before face encoding, and records counts and maxima for the assigned primes (§D.5). See §D.7 for the two parts of the disk at $K=34$.

**Workspace and report lifetimes.** Each dispatch allocates one workspace and reuses it slab by slab. The space required per tile includes candidates, bitmaps, prime records, parent arrays and temporary data for all four faces. The dispatcher uses these sizes, the configured memory budget and the amount of free device memory to determine how many tiles fit. The device scheduler determines how many blocks can run at once.

Before overwriting the workspace for another slab, the dispatcher waits for its preceding computation to finish. Completed reports reside in separate output buffers. By default, three slots are reused cyclically, each with its own device output array and pinned host transfer buffers. For a slab of $m$ tiles starting at offset $u$ in the batch, the dispatcher uploads coordinates $u,\ldots,u+m-1$ and saves $(u,m)$ with the slot. Before reusing it, the dispatcher waits for the download and copies its $m$ reports into the host array starting at $u$. The working arrays can thus be reused while an earlier slot's reports are still being returned.

One dispatch test compares the bytes at each of five positions under two schedules. It asks for all five tiles together in one slot, then for chunks of three and two, one tile per slab, alternating two slots (`test_dispatch_multi_slab_no_stats.cpp`). This exercises slot reuse. To check placement independently of the host's offset we could have each job identify its run and tile when producing the report and check that identity on receipt. Attaching the expected index at the destination would accept both exchanges of §B.1.2.

Three CUDA streams handle coordinate upload, computation and report download. Events enforce upload-before-compute and compute-before-download. Slot completion protects reuse. This permits some transfer work to overlap computation when hardware and scheduling allow it. Only one stream runs the kernels. Before returning, the dispatcher drains pending transfers and synchronises its streams. The application then has every report in that host batch, together with overflow accounting. Ordinary composition receives compact reports. The prime lists and parent arrays remain on the device unless requested for diagnostics.

Shared tables, output slots, pinned transfer buffers, the host batch and grid table add storage to the tile workspace. CPU composition retains the frontier state of §3.4.2. The workspace and transfer slots are released after each dispatch. The shared tables persist across dispatches.

### B.2.3. Ordered consumption and stopping

In Figure 52 the last batch contains two reports for column 2 and four for column 3. Suppose the host first finds a crossing on completing column 2. With early stopping enabled it need never pass column 3 to the compositor. The GPU has produced all 19 reports. The compositor has used 15.

After a batch returns, the application passes its reports to `ingest_column`, one complete column at a time, in increasing column and row order. The compositor updates the frontier and remembers any crossing (§3.4.2). When early stopping is enabled, the application tests this flag after each complete column.

For this schedule, distinguish the number $N_{\mathrm{produced}}$ of returned tile reports from the number $N_{\mathrm{ingested}}$ actually supplied to composition.

$$
N_{\mathrm{ingested}}\le N_{\mathrm{produced}}\le N.
$$

A valid positive may stop with strict inequalities. Additional reports cannot undo the connection. Our run protocol requires every scheduled column for a negative, including empty ones, and $N_{\mathrm{ingested}}=N$. Tile count alone is insufficient. Correct identities, ordering and valid contents matter too. A valid empty report still counts as one completed tile job.

An overflow sets a flag in the report. On reading such a report the compositor sets `SPANNING` to prevent a false negative. The program counts overflows throughout the returned batch, including reports beyond an early stopping column. The subsequent audit rejects the run even if the program has signalled a crossing.

The optional `--overlap-compositor` mode launches the next host batch while the CPU ingests the preceding one. If we stop early while the next batch is running, the host waits for it to finish and discards its result. Such discarded speculative work is not accumulated into the current produced-tile statistics, so those counters are not an exhaustive GPU-work measure in this mode. The scans in Table 6.2 and the $K=32$ census used serial ingestion with early exit disabled. Snapshots also require complete serial ingestion. The $K=34$ census permits sampling with the overlap option. We used it for both sweeps in §D.7, again with early exit disabled.

**Complete-run pseudocode.** Given the host target $H_b$, `Columns` returns batches of whole columns, giving each empty column a batch of its own. Put $E$ for early stopping and $D$ for the slab capacity chosen at each dispatch. `ComposeColumn` joins the new reports to the frontier, carries the resulting connections and marks to the right face and preserves the crossing flag (§B.1.1). We omit transfer overlap. We use `INVALID` for a computation that fails the checks required for acceptance.

\begin{center}
\begin{minipage}{\linewidth}
\small
\renewcommand{\arraystretch}{1.16}
\begin{tabular}{@{}r@{\quad}p{0.91\linewidth}@{}}
1 & Require the supported configuration and the complete full-octant region.\\
2 & Construct and check grid $\mathcal T$; set $N\gets|\mathcal T|$.\\
3 & Prepare and upload shared arithmetic tables and annulus constants.\\
4 & Initialise the empty compositor, $\mathit{span}\gets\mathrm{false}$ and $n\gets0$.\\
5 & For each whole-column batch $Q$ from $\operatorname{Columns}(\mathcal T,H_b)$:\\
6 & \quad Allocate host report array $R$ in the tile order of $Q$.\\
7 & \quad For each consecutive chunk of at most $H_b$ tiles in $Q$:\\
8 & \qquad For each consecutive slab $U$ of at most $D$ tiles in that chunk:\\
9 & \qquad\quad Make workspace and an output slot available; upload $U$'s coordinates.\\
10 & \qquad\quad After upload, sieve each halo into its candidate list.\\
11 & \qquad\quad Clip and test candidates; form the prime bitmaps.\\
12 & \qquad\quad Compact the bitmaps into indexed prime records.\\
13 & \qquad\quad Compute halo groups, retained labels and collar marks.\\
14 & \qquad\quad Construct strip ports and write the report masks.\\
15 & \qquad\quad Sort ports and pack the reports, preserving failure status.\\
16 & \qquad\quad Transfer reports into their indexed positions in $R$; collect status.\\
17 & \quad Wait for all reports and status for $Q$ to be returned.\\
18 & \quad On detected overflow or execution failure in $Q$, reject the run as $\mathrm{INVALID}$.\\
19 & \quad For each complete column $i$ of $Q$, in increasing order:\\
20 & \qquad $\mathit{span}\gets\operatorname{ComposeColumn}(i,R_i)$.\\
21 & \qquad If the column contract fails, return $\mathrm{INVALID}$.\\
22 & \qquad $n\gets n+|R_i|$.\\
23 & \qquad If $E$ and $\mathit{span}$, return $\mathrm{SPANNING}$.\\
24 & Verify that every scheduled column was ingested and $n=N$.\\
25 & Return $\mathrm{SPANNING}$ if $\mathit{span}$, otherwise $\mathrm{MOAT}$.\\
\end{tabular}
\end{minipage}
\end{center}

Even an empty column needs lines 19–22. Line 16 assumes that each report came from the job assigned to its position. The checks in line 21 cannot establish this. Lines 18 and 24 state acceptance conditions. The program counts overflows on the whole returned batch before reading its columns. The audit checks the counts afterwards. For a negative it also checks that the scheduled, produced and ingested tile counts agree. An interruption before a verdict leaves the answer open.

### B.2.4. Recovering a walk

In a valid computation the crossing flag tells us that a path exists. If we have kept only this flag and the final frontier, we may already have discarded every group that supplied the crossing. The option `--trace-spanning-path` tells the host to record the joins as it reads the reports. Requesting a coordinate certificate enables this recording automatically.

**Find the tiles.** Until the first crossing the host records the joins that merge components, identifying each group by tile and label. It also remembers where the two collar marks came from. Suppose the first connection between the collars occurs on joining two groups. Set this last join aside. Through the earlier recorded joins the host looks for a path from the inner source to one end of the join, and a path from the outer source to the other end, trying the two orientations. Putting the join back gives a walk in the report graph.

**Find the primes.** Take the distinct tiles on this walk. On the CPU regenerate the primes in their clipped halos, retaining each coordinate once. Start a breadth-first search at all their inner-collar primes. For each new prime record the preceding prime. From an outer-collar prime reached at minimum depth follow the predecessors back to a starting prime. Reverse this list to obtain the certificate.

**Reconstructing a path from two reports.** Let us do this by hand on a grid too small for the CUDA program. Take the annulus with radii 35 and 47, $K=4$ and tile side five. Tile $A$ at grid position $(3,7)$ lies immediately above tile $B$ at $(3,6)$. The bottom list of $A$ and the top list of $B$ both read $[2,1]$. Matching the first entries joins group 2 in $B$, which has the inner mark, to group 2 in $A$, which has the outer mark.

Recomputing the two clipped halos gives 17 primes in $A$ and 10 in $B$. Eight occur twice, leaving 19 distinct primes. Two have the inner mark, $(15,32)$ and $(20,31)$. Put a zero against each. Put a one against their unnumbered neighbours and continue. The first outer mark we come to has a seven against it. Reading backwards gives
$$
\begin{aligned}
 (17,42)&\leftarrow(17,40)\leftarrow(17,38)\leftarrow(18,37)\\
        &\leftarrow(18,35)\leftarrow(16,35)\leftarrow(15,34)\leftarrow(15,32).
\end{aligned}
$$
Where does the path pass from $B$ to $A$? We can make the change at $(15,34)$ or at $(18,37)$. All three intervening jumps lie in the common strip. We have recovered a shortest walk in the union of the two clipped halos without having to specify where to change tiles. Figure 62 shows the first choice.

A union–find pointer may join distant members of a group. Even a perfectly accurate list of the shared ports leaves open *which* prime in each port to visit. The recorded joins tell us where to search. Within the indicated halos we can take any permitted jump, including one that shortens the original walk. A shorter crossing could still exist elsewhere in the annulus.

This optional search keeps all distinct primes of the selected halos in host memory. In the present implementation their number must fit in a C++ `int`. The recorded joins are also essential. If the first crossing is detected without a corresponding join in the trace, this procedure can fail to produce a certificate. Once we have the coordinates, however, we can check the walk without the trace or the reports (§5.3).
