---
header-includes:
  - '\usepackage{float}'
  - '\floatplacement{figure}{H}'
  - '\usepackage[font=small,labelfont=it,textfont=it]{caption}'
  - '\usepackage{needspace}'
  - '\clubpenalty=10000'
  - '\widowpenalty=10000'
---


# Appendix B. Host composition and complete-run execution

Section 3.4 defines the report graph and live-frontier invariant. This appendix gives the fuller worked report example, column transition, host representation and current CUDA application's complete-run schedule. Section 5 states what checks support the resulting execution evidence.

## B.1. Host composition

### B.1.1. Worked report joins

Figure 17 showed this mechanism with actual primes: one tile connected the first two of three highlighted ports, while its neighbour connected the last two. Figure 34 isolates the report operations in a schematic example used for the verdict and frontier in §3.4. It contains three tiles in one row, with the following nonempty lists:

| Tile | Left-face labels | Right-face labels | Collar marks |
|:---|:---|:---|:---|
| $A$ | $[\,]$ | $[1,2,1,3]$ | Group 1 meets $I$. |
| $B$ | $[2,2,3,1]$ | $[2,3]$ | None. |
| $C$ | $[1,2]$ | $[\,]$ | Group 1 meets $O$. |

All top and bottom lists are empty. These are constructed reports for explaining composition, not reports generated from a Gaussian-prime configuration.

At the $A$–$B$ interface, port 1 joins $(A,1)$ to $(B,2)$ and port 2 joins $(A,2)$ to that same node $(B,2)$. Consequently, groups 1 and 2 of $A$ become connected through $B$, although $A$'s own survey did not connect them. Port 3 joins $(A,1)$ to $(B,3)$, so groups 2 and 3 of $B$ also become connected, this time through $A$. Port 4 joins $(A,3)$ to $(B,1)$ in a separate component. In particular, $(A,1)$ and $(B,1)$ remain separate despite their equal numbers.

![Composing three schematic reports; these are not Gaussian-prime data. Large nodes are tile-local groups, small squares are port-list entries, and dashed links match equal port positions across a shared face. Solid lines associate entries with their local groups; neither kind of line depicts a geometric jump. Green and blue show the original I and O marks. The lower boxes give the two components after all six shared-port matches.](../figures/module34-composition.svg){width=100%}

Applying this construction at every shared face defines the **report graph**: its vertices are the tile-qualified groups $(T,\ell)$, and its edges are the identifications above. Union–find computes its connected components without storing an explicit edge list. It does not rewrite reports or return a larger, composite TileOp. The reports remain local descriptions; the host structure holds the connections learned from combining them.

In Figure 34, $B$ has no collar marks, yet it supplies essential connections. After joining $A$ and $B$, the component containing $(A,1)$ carries the $I$ mark to both $(B,2)$ and $(B,3)$. The next two matches join these groups to $(C,1)$ and $(C,2)$. Since $(C,1)$ carries $O$, the resulting six-node component has both marks. The component containing $(A,3)$ and $(B,1)$ remains unmarked and separate. Neither an unmarked report nor a disconnected group within a useful tile can simply be discarded before composition.

The report graph is undirected. Processing columns from left to right does not require a route to move rightward, radially outward, or through each tile only once. The example already uses both directions: $B$ connects two groups of $A$, and $A$ connects two groups of $B$. Union–find retains these connections regardless of the order in which the matches are processed.

### B.1.2. Column-transition schedule

Use the local-label set $\Lambda_T$, tile-qualified nodes $(T,\ell)$ and frontier $F_i$ defined in §3.4. Reports are valid and retain the common ordered interfaces established in §§3.2–3.3.

The transition has three parts. First, instantiate the current column's port-referenced groups, load their marks, and join top/bottom neighbours within that column. Second, match its left-face lists against the preceding column's right ports, at equal rows and port positions. Third, visit every current right-face entry, replace its node by its final union–find root, and give each distinct represented root one compact node carrying its accumulated bits. Several entries may reference that node. Components without a current right-face entry are no longer needed: no later report can join them. A crossing discovered in such a component survives in the separate $\mathit{span}$ flag.

**Column-transition pseudocode.** The input is the next column index $i$ and its complete, valid report array, supplied in increasing row order. The previous frontier and its compact union–find state are retained from column $i-1$; initially both are empty and $\mathit{span}=\mathrm{false}$. `Join` combines roots and ORs their marks. The pseudocode describes valid-input composition; capacity-failure handling remains as in §3.2.4.

\begin{center}
\begin{minipage}{\linewidth}
\small
\renewcommand{\arraystretch}{1.16}
\begin{tabular}{@{}r@{\quad}p{0.91\linewidth}@{}}
1 & Require the next scheduled index $i$ and the grid's exact report count for $i$.\\
2 & Initialise a fresh map from current tile/label pairs to host nodes.\\
3 & For each tile $T=T_{i,j}$, in increasing $j$:\\
4 & \quad For each distinct $\ell\in\Lambda_T$, create node $(T,\ell)$ with its report marks.\\
5 & \quad If $T_{i,j-1}$ exists, require equal top/bottom port counts.\\
6 & \qquad For each shared position $k$, \texttt{Join} the groups named by those entries.\\
7 & For each row $j$ present in both columns $i-1$ and $i$:\\
8 & \quad Require equal preceding-right and current-left port counts.\\
9 & \quad For each shared position $k$:\\
10 & \qquad \texttt{Join} the old frontier node at $(j,k)$ with $(T_{i,j},L_{T_{i,j},\mathrm{left}}[k])$.\\
11 & $\mathit{span}\gets\mathit{span}\lor[\text{some current root has marks }(1,1)]$.\\
12 & Initialise empty next-frontier list $F'$, compact-node map $Q$ and mark array $M'$.\\
13 & For each current right-face entry, in increasing $(j,k)$:\\
14 & \quad $r\gets\operatorname{Find}(T_{i,j},L_{T_{i,j},\mathrm{right}}[k])$.\\
15 & \quad If $r$ is absent from $Q$, assign it a fresh compact node $q$.\\
16 & \qquad Set $Q[r]\gets q$ and $M'[q]\gets$ the two marks at $r$.\\
17 & \quad Append $((j,k),Q[r])$ to $F'$.\\
18 & Replace the old union–find by one root per compact node, with marks $M'$.\\
19 & Replace the frontier by $F'$; discard all other connectivity nodes.\\
20 & Retain this column's reports and grid coordinates for the next face matches.\\
21 & Advance the expected column index; return $\mathit{span}$.\\
\end{tabular}
\end{minipage}
\end{center}

Line 11 scans before retirement; the implementation obtains the same result by testing the bits after each mark update and union. With no current right ports, lines 12–19 produce an empty connectivity state. An empty scheduled column is processed the same way: it clears the frontier and becomes the preceding column. The algorithm never skips a gap to connect nonadjacent columns. Empty frontier state still does not license a negative answer before the scheduled grid is complete.

### B.1.3. Host implementation and storage

`StreamingCompositor` implements this transition through `ingest_column(i, column_tileops)`, after `init(grid)`. It checks the column index and report count against the grid. Because the report array has no tile-coordinate fields, its increasing-row order is a caller obligation; those checks do not detect every permutation. Shared-face count disagreements fail, and active group references must lie in $1,\ldots,128$. The compositor assumes the packed-record contract rather than acting as a complete validator of arbitrary bytes.

For the current column, `current_group_nodes` reserves 128 lookup slots per tile. `node_for_group` fills a slot on first use and reuses it thereafter; actual union–find nodes are created only for referenced groups. `mark_tile_ports` visits all four face lists. `match_io` performs vertical top/bottom matches, and `match_lr` joins to the old frontier using row and one-based port position. The names `I/O` in the former method denote bottom/top faces, not radial collar bits. Host parent and reach arrays hold the composed partition; root merges use OR for the two bits and update `spanning_detected` when both are present.

`build_current_frontier` collects **all** current right ports, including exposed ones with no neighbour to come. `compact_to_frontier` assigns a new node to each represented root and copies its marks; these compact node numbers are temporary identifiers, not report labels. The implementation also retains the preceding column's TileOps and coordinates for the next count checks and row matches. Thus the frontier is sufficient, without claiming to be the smallest possible retained interface. `has_spanning()` reads the persistent positive flag; `finalize()` permits a negative result only after the final scheduled column.

The saving concerns accumulated connectivity history. During a transition, live storage consists of the preceding frontier, current-column group work, and the reports and coordinates of adjacent columns, with temporary arrays for compaction. With fixed report capacities this grows with the largest simultaneously held columns, rather than the total number of completed tiles. Clearing a vector can retain its allocated capacity, so resident buffers may reflect an earlier, larger frontier even after the logical state shrinks. Theorem 4.15 bounds the column height independently of radius at fixed tile side and annulus width. The bound concerns these columns alone. The grid table, host report batches, device workspace and optional historical path tracing are additional costs. The frontier preserves connectivity and marks; retaining the routes that justify a particular positive answer requires separate witness machinery.

## B.2. Executing the complete computation

We now put these parts into one run. The CPU first constructs the grid and prepares the shared arithmetic tables. The GPU then produces TileOps for those jobs, and the CPU composes the returned reports. The two sides have different ordering requirements: a tile needs no neighbour's result, whereas frontier composition must consume complete columns in grid order. Batching connects these two forms of work without changing the graph being tested.

We describe the current full-octant CUDA application, using its default schedule without CPU/compositor overlap. Optional overlap changes when work is performed, as discussed below; it does not change the interfaces or the column order. Figure 35 shows the data that moves between CPU and GPU and the distinct units used to schedule it.

A detector output and an accepted mathematical result are different things. A positive result requires valid connectivity data; a negative additionally requires complete coverage. Detected overflow invalidates the evidence, even when the implementation conservatively reports `SPANNING`. Section 5 specifies the checks required to accept a run.

### B.2.1. Preparing a finite run

The inputs are integer radii $R_{\mathrm{in}},R_{\mathrm{out}}$ and the fixed squared jump limit $K$. The executable must be built for that $K$; the production grid has $S=256$ and zero offset. The geometric conditions already introduced are

$$
2\lfloor\sqrt K\rfloor<S,
\qquad R_{\mathrm{out}}-R_{\mathrm{in}}>S\sqrt2+2\sqrt K.
$$

The executable retains the restriction $R_{\mathrm{in}}>\sqrt{2K}$, although the direct folding argument in Section 4 does not require it. The large experiments take $R_{\mathrm{in}}>100$ as in §3.2.1. The release CUDA code permits equality and now rejects smaller radii (Appendix C.2). Coordinates, norms and collar-test intermediates must fit their stated arithmetic domains. These are conditions of the computation being described, not a claim that passing the command-line checks establishes every one of them. In particular, fixed candidate, prime, group and port capacities remain runtime obligations for each tile. How does the program check the width? Square the right-hand side of (4.1) and round up the one square root that remains. The CUDA application tests
$$
W^2>2S^2+4S\lceil\sqrt{2K}\rceil+4K.
$$
At $S=256$ the smallest integer width passing this test is 374 for $K=32$ and 375 for both $K=36$ and $40$. At all three jump limits this agrees with (4.1). Rounding can matter. At $K=34$ the exact inequality allows width 374 and the program requires 375. The extra cost in width is at most two integer units (§F.1).

There is a second, optional test in the C++ library. It rounds $\sqrt2$ up *before* multiplying by $S$. This would require $W>524$ at $K=36$ and $W>526$ at $K=40$. Both applications do their own check first and leave this option off.

The width condition is stronger than merely separating the two collars in §3.1. For $K=36$, separate collars require a width greater than $12$; with $S=256$, the present port-based composition requires a width greater than $256\sqrt2+12\approx374.04$. Likewise, a fixed-$K$ mathematical problem does not by itself specify a supported CUDA build: its halo dimensions must fit the implementation's launch and indexing layouts. The $S=256$, $K=36$ and $K=40$ configurations described above have a $269\times269$ halo; other configurations require their own checks.

Grid construction determines every required column, its row interval and the total number $N$ of tile jobs (§3.3). The host checks the implemented grid invariants before starting production. It does not generate the whole annulus's primes or allocate their graph. Instead, it expands the grid intervals into tile-coordinate lists as batches are needed, preserving increasing column and then row order.

The dispatcher is initialized once for the run. Initialization uploads the annulus constants, sieve tables and jump-offset table to device constant memory, and the fixed FJ64 witness table to a separate device allocation. Every tile uses these common read-only inputs. Each tile's input identifies its position and grid indices; the host retains the correspondence with its job number and eventual report. Reports therefore need no coordinate field.

Before grid construction and GPU work, the application also checks narrow intervals of squared distances near the collar thresholds for Gaussian-prime norms. This is the BZ check. Passing it does not establish that every collar prime can jump to an integer point beyond the corresponding boundary. Our barrier argument instead uses radial collars as conservative sets containing every possible crossing endpoint. The application rejects an unclean or unsupported BZ case unless a diagnostic override is explicitly enabled. Appendix C.2 defines the check, and Section 5 states the separate acceptance requirements; the override cannot supply accepted campaign evidence.

For a release run the option `--exact-integer-bz` evaluates both intervals using integer arithmetic. It cannot be combined with the diagnostic override. The May and September records describe the program as it ran at the time.

### B.2.2. Producing reports with bounded device storage

The complete job list can be much larger than GPU memory. We therefore limit how many tiles have working arrays allocated at once. This storage limit concerns candidates, bitmaps, prime records, parent arrays and face scratch, not merely the 256-byte outputs. The number of available jobs may be large even when only a fraction of their thread blocks can reside on the GPU simultaneously.

![Execution ownership and scheduling, schematic rather than measured GPU activity. The upper panel separates host scheduling, device working arrays and host composition. The lower panel partitions the same 19 jobs at four levels. With target 8, the ten-tile column forms an oversized host batch; its chunks and slabs split the column, but composition receives all ten reports together. Shared tables and status transfers are part of the run; no timing or simultaneous-residency claim is represented.](../figures/module35-execution.svg){width=100%}

The application forms a **host batch** from consecutive whole columns, aiming for a configured tile-count target $H$; the default is $200\,000$. It closes a nonempty batch before adding a column that would exceed the target. A single taller column is kept intact, so a host batch can exceed $H$. An empty scheduled column is handled explicitly between batches and requires no GPU job.

Inside each dispatch, the same ordered coordinate list is divided into **chunks** of at most $H$ tiles, then into **device slabs** small enough for the allocated workspace. A chunk or slab may end halfway through a column. These are storage and transfer boundaries; they are not composition boundaries. The dispatcher writes each returned slab into its original positions in the host result array. When the dispatch finishes, those positions again form complete columns. Figure 35 uses a ten-tile column to show why a column can be larger than both the chunk and slab limits without being ingested in pieces.

**The actual kernel order.** In the ordinary detector, for each slab, the dispatcher copies its coordinates to the GPU, waits for that transfer, and launches the following six kernels in order on one compute stream. Each main kernel assigns one cooperating thread block to each tile in the slab; block sizes differ as described in Appendix A.

| Kernel | Data produced for the following stages |
|:---|:---|
| `kernel_sieve` | Bounded candidate lists and candidate-overflow status. |
| `kernel_mr` | Clipped, primality-tested halo bitmaps. |
| `kernel_compact` | Row prefixes, compact prime positions and counts. |
| `kernel_uf_v2` | Halo connectivity, retained-group labels and collar marks. |
| `kernel_face_encode_v2` | Strip-port representatives with group labels; report masks. |
| `kernel_face_sort_pack` | Ordered face lists in the completed 256-byte reports. |

The order matters *within* each tile: ports require the prime list and halo labels, and packing requires the port representatives. Between tiles there is no such dependency. A later kernel can read working arrays left in device memory by the preceding kernel, without returning them to the CPU. The logical stages explained separately in §3.2 are fused where the table indicates; collar marking does not introduce another launch. The code's historical K1–K5 stage names thus cover six main kernel launches. A separate overflow-summary kernel collects status counters when that reporting path is enabled. In the counting experiments of Appendix D.5 and D.6 there is one extra kernel. It reads the halo labels just after local union–find, before face encoding, and writes the counts and maxima for the half-open squares.

**Workspace and report lifetimes.** Each dispatch allocates one workspace for a bounded number of tiles and reuses it slab by slab. Its capacity is selected from the configured memory budget and available-device-memory information, using the actual buffer layout. Allocating this many tile slots does not mean that all their blocks execute at once. The device scheduler determines residency from the kernels' resource requirements.

Before overwriting the workspace for another slab, the dispatcher waits for its preceding computation to finish. Completed reports reside in separate output buffers: by default, three slots are reused cyclically, each with its own device output array and pinned host transfer buffers. A slot cannot be overwritten until its preceding report transfer has completed and those reports have been copied to their positions in the host batch. The working arrays can therefore be reused while an earlier slot's reports are still being returned.

Three CUDA streams handle coordinate upload, computation and report download. Events enforce upload-before-compute and compute-before-download; slot completion protects reuse. This permits some transfer work to overlap computation when hardware and scheduling allow it. It is not three concurrent compute streams, and no particular overlap or speedup is assumed here. Before returning, the dispatcher drains pending transfers and synchronizes its streams. The application then has every report in that host batch, together with overflow accounting. Ordinary composition receives compact reports, not tile prime lists or parent arrays; optional diagnostic exports are separate.

Bounded tile workspace therefore gives a bounded *device production unit*, not constant total memory. Shared tables, output slots, pinned transfer buffers, the host batch and grid table add storage; CPU composition additionally retains the frontier state of §3.4.2. The workspace and transfer slots above are allocated for a dispatch and released afterward, while the shared tables persist across dispatches. Appendix D reports the combined cost rather than inferring it from the report size.

### B.2.3. Ordered consumption and stopping

After a batch returns, the application passes its reports to `ingest_column`, one complete column at a time, in increasing column and row order. The compositor updates the retained frontier and positive flag as in §3.4.2. The application checks that flag after each completed column. Even without optional overlap, the GPU may already have produced later columns in the same batch when this check finds a crossing.

For this schedule, distinguish the number $N_{\mathrm{produced}}$ of returned tile reports from the number $N_{\mathrm{ingested}}$ actually supplied to composition:

$$
N_{\mathrm{ingested}}\le N_{\mathrm{produced}}\le N.
$$

A valid positive may stop with strict inequalities: additional reports cannot undo the connection. A negative requires every scheduled column, including empty ones, and $N_{\mathrm{ingested}}=N$. Tile count alone is insufficient; correct identities, ordering and valid contents matter too. A valid empty report still counts as one completed tile job.

An internal positive status is not always a crossing. The actual executable does not immediately abort after every overflow. As described in Appendix A.4, it can carry bounded partial work forward, emit an overflow report and conservatively latch `SPANNING` when that report is ingested. That latch prevents a false moat but supplies no crossing witness. Overflow anywhere in a returned batch is counted, including reports beyond an early stopping column. Independent acceptance rejects the run; a printed verdict alone is insufficient.

The optional `--overlap-compositor` mode launches the next host batch while the CPU ingests the preceding one. If ingestion finds a positive, already launched work is awaited and its result discarded rather than cancelled. Such discarded speculative work is not accumulated into the current produced-tile statistics, so those counters are not an exhaustive GPU-work measure in this mode. The original audit runs, the new ordinary scans and the $K=32$ census all use serial ingestion with early exit disabled. Snapshots also require complete serial ingestion.

There is one exception to serial audit sampling. In the December counting program at $K=34$, we can start work on the next batch while the CPU processes the previous one. The program requires the full octant, inner radius 101, $478\le R\le24\,289\,458$, the exact integer boundary test, a profile, a target of 512 audit samples, no snapshot and no early exit. It must still ingest every report once in the prescribed order. Both the ordinary and the weighted calculation see the same reports. The weights travel with the corresponding batch.

**Complete-run pseudocode.** The inputs are the configuration above, host target $H$ and an early-stop option $E$; $D$ is the slab capacity selected for each dispatch. `Columns` partitions the schedule into whole-column batches as described above, treating an empty column as a batch with no tiles. `ComposeColumn` is the transition in Appendix B.1.2, including its persistent positive flag. This is a sequential description of the valid computation: it suppresses transfer overlap and interprets detected failures as `INVALID`, rather than reproducing the implementation's conservative overflow latch.

\begin{center}
\begin{minipage}{\linewidth}
\small
\renewcommand{\arraystretch}{1.16}
\begin{tabular}{@{}r@{\quad}p{0.91\linewidth}@{}}
1 & Require the supported configuration and the complete full-octant region.\\
2 & Construct and check grid $\mathcal T$; set $N\gets|\mathcal T|$.\\
3 & Prepare and upload shared arithmetic tables and annulus constants.\\
4 & Initialise the empty compositor, $\mathit{span}\gets\mathrm{false}$ and $n\gets0$.\\
5 & For each whole-column batch $Q$ from $\operatorname{Columns}(\mathcal T,H)$:\\
6 & \quad Allocate host report array $R$ in the tile order of $Q$.\\
7 & \quad For each consecutive chunk of at most $H$ tiles in $Q$:\\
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
18 & \quad If a detected capacity or execution failure invalidates $Q$, return $\mathrm{INVALID}$.\\
19 & \quad For each complete column $i$ of $Q$, in increasing order:\\
20 & \qquad $\mathit{span}\gets\operatorname{ComposeColumn}(i,R_i)$.\\
21 & \qquad If the column contract fails, return $\mathrm{INVALID}$.\\
22 & \qquad $n\gets n+|R_i|$.\\
23 & \qquad If $E$ and $\mathit{span}$, return $\mathrm{SPANNING}$.\\
24 & Require every scheduled column ingested and $n=N$.\\
25 & Return $\mathrm{SPANNING}$ if $\mathit{span}$, otherwise $\mathrm{MOAT}$.\\
\end{tabular}
\end{minipage}
\end{center}

Lines 10–15 act independently on each tile, in kernel order. For an empty column we still do lines 19–22. An interruption before a conclusive return leaves the computation incomplete. An overflow invalidates the affected result. Neither establishes a moat. Section 5 explains what we check after a successful return.
