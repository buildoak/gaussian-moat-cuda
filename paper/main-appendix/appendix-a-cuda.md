---
header-includes:
  - '\usepackage{float}'
  - '\floatplacement{figure}{H}'
  - '\usepackage[font=small,labelfont=it,textfont=it]{caption}'
  - '\usepackage{needspace}'
  - '\clubpenalty=10000'
  - '\widowpenalty=10000'
---


# Appendix A. CUDA realization of TileOp

Section 3 gives the local objects and the information each report preserves. This appendix specifies their CUDA realization, bounded working storage and output representation. The schedules describe the stated valid computation; detected capacity failures make its evidence unusable. Appendix B connects tile production to host composition.

## A.1. Prime generation

Section 3.2.1 defines the closed halo, arithmetic sieve, clipping and Gaussian-prime tests. The shared tables and per-column work are realized as follows.

Two prime tables do different jobs. The host starts with the $1\,229$ ordinary primes through $10\,000$. There is one even prime, handled by a parity mask. Of the remaining primes, 609 split and 619 stay prime in the Gaussian integers. For each split prime $p$, the host finds a root $r_p$ of $-1$ modulo $p$. Roots, sieving primes and reciprocal constants for fast remainders go to constant memory. A second, larger table will select witnesses for the survivors.

The sieve stage assigns one GPU block to one tile. Geometrically, imagine the halo's lattice as a sheet of graph paper: each active thread takes one vertical column, fixing $a$ and scanning its integer positions along $b$. The threads work side by side, each recording exclusions in a private bit mask—one bit per position, with a set bit meaning excluded. At $K=36$ and $40$, a column's 269 positions require nine 32-bit words. Each thread therefore handles a narrow slice of the halo rather than storing the whole square.

A useful way to see the reduction in work is to follow one divisor. Take $p=5$, $r_p=2$, and a column with $a\equiv 1\bmod 5$. Its excluded rows have $b\equiv 2$ or $3\bmod 5$. Subtract the first halo row $b_0$ modulo 5 to get the first two mask indices. From either index, advance by 5 until leaving the mask. No operation in this loop needs to form $a^2+b^2$. When a halo sticks out across an axis, the starting remainder must still lie in $[0,p-1]$.

The second table holds the $262\,144$ 16-bit bases for the FJ64\_262k test in §3.2.1, occupying 512 KiB of read-only device storage. The test uses base 2 and, if required, the base selected by hashing the surviving integer.[^fj64]

\needspace{27\baselineskip}

**Prime-generation pseudocode.** Assume $R_{\mathrm{in}}\ge100$, representable coordinate and norm arithmetic, and the shared tables described above. The input is a tile corner $(t_a,t_b)$, side $S$, jump bound $K$, annular radii and candidate capacity $M$ ($16\,384$ in production). Here $\operatorname{Prime}_{\rm full}$ includes small-factor screening; $\operatorname{Prime}_{\rm screened}$ uses the sieve's screening. Both use the cited FJ64 construction.

\begin{center}
\begin{minipage}{\linewidth}
\small
\renewcommand{\arraystretch}{1.18}
\begin{tabular}{@{}r@{\quad}p{0.91\linewidth}@{}}
1 & $C\gets\lfloor\sqrt K\rfloor$; $h\gets S+2C+1$; $(a_0,b_0)\gets(t_a-C,t_b-C)$.\\
2 & $Q\gets[\,]$ with capacity $M$; $\mathit{overflow}\gets\mathrm{false}$.\\
3 & For each column $x=0,\ldots,h-1$, independently:\\
4 & \quad $a\gets a_0+x$; initialise $E[y]\gets[(a+b_0+y)\equiv0\pmod2]$.\\
5 & \quad For each tabulated $p\equiv1\pmod4$:\\
6 & \qquad set $E[y]\gets1$ wherever $b_0+y\equiv\pm r_pa\pmod p$.\\
7 & \quad If $a\ne0$, for each tabulated $p\equiv3\pmod4$ dividing $a$:\\
8 & \qquad set $E[y]\gets1$ wherever $p\mid(b_0+y)$.\\
9 & \quad Append all $(x,y)$ with $E[y]=0$ to $Q$, keeping at most $M$ entries; flag any excess.\\
10 & After all columns finish, initialise the $h\times h$ prime bitmap $B\gets0$.\\
11 & For each stored $(x,y)\in Q$, independently:\\
12 & \quad $(a,b)\gets(a_0+x,b_0+y)$; $n\gets a^2+b^2$.\\
13 & \quad If either $0\le a\le b$ or $R_{\mathrm{in}}^2\le n\le R_{\mathrm{out}}^2$ fails, skip this candidate.\\
14 & \quad If $a=0$: $q\gets[b\equiv3\pmod4]\land\operatorname{Prime}_{\rm full}(b)$.\\
15 & \quad Otherwise: $q\gets\operatorname{Prime}_{\rm screened}(n)$.\\
16 & \quad If $q$ is true, set $B[y,x]\gets1$.\\
17 & If $\mathit{overflow}$ is true, return $\mathrm{INVALID}$; discard the partial result.\\
18 & Otherwise return $(B,\mathrm{VALID})$.\\
\end{tabular}
\end{minipage}
\end{center}

All mask indices satisfy $0\le y<h$. Concurrent appends and bit updates require the atomic operations described below. The validity status concerns prime generation only; it does not certify later connectivity or composition.

**CUDA execution and storage.** The two prime-generation stages use separate kernels, `kernel_sieve` and `kernel_mr`, each assigning one thread block to a tile. CUDA schedules threads in groups of 32, called *warps*.[^cuda-execution] With $S=256$ and $C=6$, the sieve needs 269 column workers. Its default block size, 288, is the smallest multiple of 32 that covers them: nine warps, with 19 threads skipping the column work. A 256-thread launch would miss 13 columns in this implementation. Each active thread's nine-word mask represents 269 positions in 288 bits, with unused bits excluded from the survivor count. This keeps the repeated sieve updates private to the thread instead of maintaining a shared mask for the whole tile.

After sieving, each active thread counts its survivors and reserves a consecutive range in the tile's candidate buffer using an atomic addition to a per-tile counter in CUDA shared memory. Atomic reservation prevents threads from writing over one another. The thread enumerates its surviving bit positions and stores their two halo-relative coordinates in one 32-bit word per candidate. The buffer holds up to $16\,384$ candidates in 64 KiB. Writes beyond this capacity are suppressed, the retained count is capped, and any excess sets an overflow flag. The testing stage may still process the bounded partial list, but its bitmap is invalid: overflow means an incomplete computation, not evidence for either crossing or non-crossing.[^candidate-overflow] The second kernel uses 256 threads, or eight warps. Unlike the sieve, it divides a list rather than columns: thread $t$ handles candidate indices $t,t+256,t+512,\ldots$. Thus 256 is a tunable execution choice, not a limit on candidate count or a consequence of choosing $S=256$.

The two kernels are launched in order on the same CUDA stream, so candidate testing starts after sieving has finished. Before testing, the threads collectively clear their tile's bitmap and synchronise within that block. Accepted primes set bits using atomic OR, so simultaneous updates to different bits of the same word are not lost. Each bitmap row occupies nine 32-bit words; all 269 rows require $269\times9\times4=9\,684$ bytes. The candidate buffer and bitmap reside in global device memory and pass results between kernels without a trip through host memory. Separating the kernels permits different block sizes and compiler register limits for the two tasks. The private mask is only part of the working storage: its nine words are not the thread's total register count, nor a guarantee that the compiler keeps every word in registers. See Appendix C.5 for what we know about the compiled kernels and Appendix D for the timings.

[^candidate-overflow]: The flag is propagated into the TileOp. The current compositor responds conservatively with an internal `SPANNING` status to prevent a false moat verdict; this is not a witnessed crossing. The independent acceptance check rejects a run with nonzero overflow counters or emitted overflow flags (Section 5). No automatic retry or immediate cancellation of every downstream kernel is implied.

[^cuda-execution]: NVIDIA, [*CUDA C++ Programming Guide*, version 12.5.1, §§4.1–4.2](https://docs.nvidia.com/cuda/archive/12.5.1/cuda-c-programming-guide/index.html#simt-architecture). A block's warps need not execute simultaneously; resident blocks are limited by hardware resources, including registers and shared memory. The launch sizes above are the current implementation defaults, not hardware-independent optima.

[^fj64]: Michal Forišek and Jakub Jančina, [*Fast Primality Testing for Integers That Fit into a Machine Word*](https://ceur-ws.org/Vol-1326/020-Forisek.pdf), 2015, §§2.2–3.

## A.2. Local connectivity

Section 3.2.2 defines compact indices, the jump-offset table and the resulting halo partition. The implementation separates compaction from concurrent union–find.

The first kernel compacts occupied sites in row order. The second finds the connected components. These two uses of the bitmap have quite different access patterns. Compaction visits each row once to count its primes. During connectivity, a single heavily visited word can answer many neighbourhood queries.

Each kernel assigns one cooperating thread block to each tile. In the first kernel, one active thread handles each bitmap row; in the second, the default block of 128 threads divides the prime list, with thread $t$ processing indices $t,t+128,t+256,\ldots$. These threads inspect different primes concurrently but update the same tile-local union–find parent array. Atomic updates protect concurrent merges, and block barriers separate phases that must finish before the next begins; different tiles exchange no connectivity state.

The count needed at a neighbour is its rank in the bitmap. A thread checks the bit, then adds the row prefix to the number of earlier one-bits on that row. There are at most nine 32-bit words to count, including a masked last word. All tiles share the same jump-offset table in GPU constant memory.

**Two jumps and a race.** Consider three actual entries of the compact array in Figure 48. We give their absolute coordinates so the example can be checked independently.

$$
\begin{array}{c|r r|c}
i&a&b&\text{edge considered here}\\ \hline
10&19\,999\,901&70\,206\,970&\text{---}\\
11&19\,999\,907&70\,206\,970&10\\
38&19\,999\,912&70\,206\,973&11
\end{array}
$$

The squared lengths of the last two jumps are 36 and 34. Thread 11 wants to link 11 to 10. Thread 38 wants to know where 11 leads. In a 128-thread block these threads belong to different warps. Which one goes first?

If 38 finds 11 before the link, it can attach to 11. If it arrives later, it can attach directly to 10 or to a still smaller representative. In either order, the three records must end up together. It is tempting to make only the write atomic and let 38 read normally. The earlier kernel did just that. An ordinary read can conflict with a concurrent atomic write to the same slot. CUDA C++ then gives no such guarantee.[^cuda-races]

The release kernel uses a 16-bit atomic compare-and-swap for every concurrent parent access. To read slot $i$, compare its content with $i$ and propose $i$ in its place. Whether the comparison succeeds or fails, this returns the observed value and leaves it unchanged. To link two unequal observed roots, replace the larger by the smaller only if the larger is still a root. Otherwise repeat the search.

Every nontrivial link descends in index. The smaller observed root can have acquired its own parent in the meantime. This is harmless because following a link never leaves the component, and merging never separates any pair. On a successful link the endpoints are together. When all edges have been processed, the minimum index represents the whole component.

Even the final pass needs care. All threads wait for the unions to finish. A single thread now owns the write to each slot, but other threads can still read it on the way to a root. That owner uses an atomic comparison with its observed parent to install the shortcut, if needed. A second barrier completes compression before ordinary reads resume. The pseudocode abbreviates these operations in lines 14 and 16.

[^cuda-races]: See NVIDIA's [CUDA C++ memory model](https://docs.nvidia.com/cuda/cuda-programming-guide/05-appendices/cuda-cpp-memory-model.html#data-races) and [atomic operations in CUDA 12.4.1](https://docs.nvidia.com/cuda/archive/12.4.1/cuda-c-programming-guide/index.html#atomic-functions). The [source change](https://github.com/buildoak/gaussian-moat-cuda/commit/3d9342a1d1ff0d8d64934b081045c02e56fe2e1d) also removes an ineffective path-splitting attempt. After reading a strict descent from $i$, that code tried to shorten the link only if the parent had returned to $i$. In a decreasing forest this cannot happen.

\needspace{27\baselineskip}

**Local-connectivity pseudocode.** The input is the completed bitmap $B$, its validity flag, the jump-offset table $\mathcal J_K$ defined in §3.2.2, and prime-record capacity $M_p$ ($8192$ in the current CUDA build). This schedule abstracts the compaction and connectivity kernels; each parallel phase completes at the indicated barrier. $\operatorname{Union}_{\rm CAS}$ is the retrying smaller-root union described above.

\begin{center}
\begin{minipage}{\linewidth}
\small
\renewcommand{\arraystretch}{1.18}
\begin{tabular}{@{}r@{\quad}p{0.91\linewidth}@{}}
1 & Count $q_y\gets\operatorname{popcount}(B[y,:])$ for every row, in parallel.\\
2 & Form $P_0,\ldots,P_h$ by a synchronised exclusive scan; set $n\gets P_h$.\\
3 & For each occupied site $(x,y)$, in parallel:\\
4 & \quad $i\gets\operatorname{index}(y,x)$; if $i<M_p$, store $L[i]\gets hy+x$.\\
5 & Complete compaction before starting connectivity.\\
6 & If the input is invalid or $n>M_p$, return $\mathrm{INVALID}$.\\
7 & Set $\mathrm{parent}[i]\gets i$ for $0\le i<n$, in parallel.\\
8 & Synchronise the block.\\
9 & For each prime index $i$, in parallel:\\
10 & \quad $(y,x)\gets(\lfloor L[i]/h\rfloor,L[i]\bmod h)$.\\
11 & \quad For each $(\delta_x,\delta_y)\in\mathcal J_K$:\\
12 & \qquad $(y',x')\gets(y+\delta_y,x+\delta_x)$.\\
13 & \qquad If $(y',x')$ is in the halo and $B[y',x']=1$,\\
14 & \qquad\quad apply $\operatorname{Union}_{\rm CAS}(i,\operatorname{index}(y',x'))$.\\
15 & Synchronise after all unions finish.\\
16 & Set $\mathrm{parent}[i]\gets\operatorname{FindRoot}(i)$ for every $i$, in parallel.\\
17 & Synchronise after compression.\\
18 & Return $(L,\mathrm{parent},\mathrm{VALID})$ for local connectivity.\\
\end{tabular}
\end{minipage}
\end{center}

An empty bitmap produces an empty partition. An over-capacity list does not produce a usable truncated partition: compaction bounds its writes, and connectivity detects the excess before reading the incomplete list. Prior candidate overflow also prevents the connectivity pass. This validity check concerns the prime records; the capacities for candidates, retained report groups and ports are separate checks. A later failure still invalidates the TileOp. Passing these checks does not extend the supported arithmetic domain of §3.2.1 or certify the complete annular computation.

**CUDA execution and working memory.** The compaction kernel's prefix scan uses shared memory and block barriers; the completed prefixes and packed prime positions are written to global device memory. The connectivity kernel follows on the same stream, so it starts only after compaction completes. The bitmap, row prefixes, prime positions and parent array have backing storage in global device memory and persist between kernels. The connectivity kernel keeps them there. A separate 512-byte shared array serves the subsequent mark reduction (§A.4).

Storage location and access cost are different questions. Hardware caches can serve repeated reads from global-memory arrays; CUDA shared memory is instead an explicitly managed scratchpad for a block.[^connectivity-memory] Here the prefix scan uses that scratchpad, while all tiles reuse the jump-offset table in constant memory. Bit packing and narrow indices reduce the working data, but do not guarantee that every access hits a cache. Separate compilation also allows different register budgets: the current build caps compaction at 32 registers per thread and connectivity at 40. These are compiler limits, not measured register counts or evidence that all private variables remain in registers.

At $S=256$ and $C=6$, the row-prefix array has 270 entries of 16 bits, requiring 540 bytes; compaction also uses a shared-memory array of that size for its scan. The prime-position array reserves $8192\times4=32$ KiB, and the parent array reserves $8192\times2=16$ KiB, in addition to the 9684-byte bitmap. These are allocated capacities, not measured peaks or the entire TileOp workspace. The connectivity kernel also prepares per-prime collar information and the retained-group mapping discussed in §3.2.4. Those operations are fused with connectivity in the implementation, although we explain their reporting role separately.

Small loop variables and current indices are private to each thread; the full graph and parent array are not held in registers. The saving comes from bounded geometry, bit-level occupancy, compact prime records and consuming edges as they are found. Register use and contention depend on the compiled kernel and workload. Appendix D gives timings and memory measurements. The result needed here is the local component partition, ready for independent strip-port construction and group marking. Section 4 supplies its role in the correctness argument for the complete algorithm.

[^connectivity-memory]: NVIDIA, [*CUDA Programming Guide*, §§2.3.3.1–2.3.3.6](https://docs.nvidia.com/cuda/cuda-programming-guide/02-basics/writing-cuda-kernels.html#gpu-device-memory-spaces). Global storage, hardware caches, block-local shared memory and thread-private registers are distinct; actual cache behaviour requires profiling.

## A.3. Shared ports

The implementation uses two **face-construction kernels**: face encoding, followed by face sorting and packing. Section 3.2.3 gives the four mathematical steps; their schedule and realization follow here.

\needspace{24\baselineskip}

**Shared-port pseudocode.** In addition to the tile geometry and $K$, the inputs are a valid compact prime list $L$ and its completed halo roots $g_T$. The following is a sequential mathematical equivalent of strip selection, strip union–find, representative selection and ordering; it does not prescribe the CUDA thread schedule. $\operatorname{Point}(L[i])$ recovers a prime's coordinates. Section 3.2.4 defines conversion of roots to stored labels; exact capacity checks and packing follow in Appendix A.4.

\begin{center}
\begin{minipage}{\linewidth}
\small
\renewcommand{\arraystretch}{1.18}
\begin{tabular}{@{}r@{\quad}p{0.91\linewidth}@{}}
1 & For each face $f$ in (bottom, top, left, right):\\
2 & \hspace*{1em}$J\gets[i:|d_f(\operatorname{Point}(L[i]))|\le C]$, in increasing $i$.\\
3 & \hspace*{1em}$m\gets|J|$; initialise a fresh union–find $D$ on $0,\ldots,m-1$.\\
4 & \hspace*{1em}For $j=0,\ldots,m-1$:\\
5 & \hspace*{2em}For $k=j+1,\ldots,m-1$:\\
6 & \hspace*{3em}$p\gets\operatorname{Point}(L[J[j]])$; $q\gets\operatorname{Point}(L[J[k]])$.\\
7 & \hspace*{3em}If $|p-q|^2\le K$, apply $D.\operatorname{Union}(j,k)$.\\
8 & \hspace*{1em}Replace each $D$ parent by its final root.\\
9 & \hspace*{1em}Initialise an empty representative map $M$.\\
10 & \hspace*{1em}For $j=0,\ldots,m-1$:\\
11 & \hspace*{2em}$r\gets D.\operatorname{Find}(j)$; $p\gets\operatorname{Point}(L[J[j]])$.\\
12 & \hspace*{2em}If $M[r]$ is absent, or $p$ has a smaller pair $(h_f,d_f)$,\\
13 & \hspace*{3em}set $M[r]\gets(p,g_T(p))$.\\
14 & \hspace*{1em}Sort the entries of $M$ by their representative pairs $(h_f,d_f)$.\\
15 & \hspace*{1em}Set $N_f\gets|M|$.\\
16 & \hspace*{1em}Set $R_{T,f}\gets$ the ordered halo roots carried by those entries.\\
17 & Return the four lists $(R_{T,f})_f$ and their lengths $(N_f)_f$.\\
\end{tabular}
\end{minipage}
\end{center}

**CUDA execution and working memory.** The face-encoding kernel assigns one block to each tile, with one 32-thread warp per face: 128 threads in the default build. Each warp scans the compact prime list in batches of 32 and selects the indices satisfying its strip predicate. A warp vote collects the successful tests into a bit mask; population counts give each selected index its position in the strip list.

After all four lists are complete, the block synchronises. Lane zero of each face warp then runs that strip's pairwise union–find and selects its representatives. The four faces use separate parent arrays, so these unions need no atomic updates. The lists, strip parents and representatives have backing storage in global device memory; they are working data, not the compact report.

The face-sorting-and-packing kernel gives each face one warp and shared-memory scratch space. It pads each representative list to a power of two and applies a bitonic sorting network: successive compare-and-swap steps order the coordinate pairs, with a warp synchronisation between steps. The comparator also checks halo labels when both coordinates tie, but distinct ports cannot tie: equal $(h_f,d_f)$ identifies the same prime. Halo labels therefore do not determine port order.

The actual face kernels already use the compact group labels prepared by the halo kernel, and sorting is fused with writing them into the report. Section 3.2.4 explains that renumbering and the collar marks; Appendix A.4 gives the final capacity checks. These kernels run in sequence for each batch, but different tile jobs exchange no connectivity state.

## A.4. Collar tests and report representation

Section 3.2.4 defines component-wide marks and retained-group labels. The exact radial tests, fixed report layout and shared kernel responsibilities implement that contract.

The membership tests use exact integer arithmetic. For a retained prime with squared radius $n=a^2+b^2$, the current implementation evaluates

$$
\begin{aligned}
p\in I&\iff (n-R_{\mathrm{in}}^2-K)^2\le4R_{\mathrm{in}}^2K,\\
p\in O&\iff (n-R_{\mathrm{out}}^2-K)^2\le4R_{\mathrm{out}}^2K.
\end{aligned}
$$

These are the radial tests of §3.1 without computing square roots per prime, in the supported domain where $R_{\mathrm{in}}\ge\sqrt K$ and $p\in A$. Before squaring, a cheap conservative test rejects $|n-R^2-K|>2R\lceil\sqrt K\rceil+1$ for the relevant radius $R$. Rounding **up** here prevents false rejection when $K$ is not a square; the tile margin still uses $\lfloor\sqrt K\rfloor$. The surviving squared comparison uses two 64-bit limbs for the 128-bit product, rather than floating-point distances. The signed differences and norm calculations remain subject to §3.2.1's arithmetic domain.

**Packing both outputs into one record.** Figure 47 shows the fixed 256-byte output. Connectivity occupies four count bytes and one 192-byte array shared by the ordered bottom, top, left and right lists. Each port uses one byte to store its report label, so the array holds at most 192 ports *in total*, not 192 per face. The implementation names the bottom and top faces `I` and `O`; these face identifiers must not be confused with radial collar membership.

\needspace{9\baselineskip}

Collar membership occupies two separate 16-byte masks, one for $I$ and one for $O$, supporting up to 128 groups. Label $\ell$ uses bit $(\ell-1)\bmod8$ in byte $\lfloor(\ell-1)/8\rfloor$, counting bits from the least significant end. The lists refer to groups by label; the masks use those same labels to locate their marks. A status byte and 27 reserved zero bytes complete the record:

$$4+192+16+16+1+27=256\text{ bytes}.$$

The array's 192 bytes are allocated capacity, not the number of ports a tile must produce. In Figure 47, the four counts are $3,1,2,2$: eight label entries are used and the remaining 184 are zero. Unused mark bits are zero too. The report remains 256 bytes regardless of occupancy; its 27 reserved bytes stay zero and provide no overflow storage.

The 128-group limit is separate: it counts retained halo groups, including marked groups without ports. Repeating a label uses another port entry without adding a group; Figure 47's eight entries refer to just two groups. These are checked implementation capacities, not universal bounds on the number of ports or groups a tile can contain. The candidate and prime buffers used earlier have their own capacity checks.

Exceeding a checked capacity invalidates the tile's report. The packing path clears its payload and sets the `OVERFLOW` status bit; it neither extends the record nor retries automatically. Some earlier kernels may still have performed bounded partial work. To prevent the missing connectivity from yielding a false moat, the host compositor latches an internal `SPANNING` status on receiving an overflow report. **This status is not evidence of a crossing.** Independent acceptance checks reject the run unless all overflow counters and emitted overflow flags are zero (Section 5). This is how detected capacity failures poison the result rather than silently truncating a valid report.

For a valid report, the host knows the tile's grid position and reads each face using its count and the counts of preceding faces. No coordinate, prime count, root array or separate group-count field is stored. Equal labels within this record encode connectivity; neighbouring records still match by port position, not by equal label values.

![Reading the report for the same 50-prime tile. A port's position identifies a shared contact; its stored value names a local group. The arrows follow two entries to their groups and collar bits. Seven entries refer to group 1, whose marks are stored only once. Labels 1 and 2 set inner-mask bits 0 and 1, giving hexadecimal 03; the outer mask is zero. The lower strip locates these fields in the 256-byte record; widths are schematic, not proportional to byte counts.](../figures/module324-packing.svg){width=100%}

\needspace{20\baselineskip}

**Which kernel does what?** The implementation shares work across the existing connectivity and face kernels; there is no separate collar-marking kernel. For each batch, the following kernels execute in order on one stream:

| Kernel | Work relevant to the report |
|:---|:---|
| `kernel_uf_v2` | After completing halo connectivity, tests each prime for $I/O$ membership, selects and numbers retained groups, then accumulates their collar marks. |
| `kernel_face_encode_v2` | Writes the group marks into the two report masks. Constructs strip ports and attaches the prepared report label to each representative. |
| `kernel_face_sort_pack` | Checks port capacities, sorts the representatives and writes the four counts and ordered label lists. On success, preserves the masks and status already written. |

This ordering saves a pass over the strips. A prime is visible as soon as it satisfies any strip predicate or carries a collar bit. The connectivity kernel computes the bits, waits for the block and lets thread 0 number the retained groups in compact-prime order. Another barrier makes this numbering available to all threads.

Earlier code combined marks in packed bytes, updating the enclosing word by compare-and-swap after an ordinary read. Even two *different* labels could then race if they shared a word. The release version gives each of the 128 possible groups a separate 32-bit word in shared memory. The block initialises this array, threads accumulate the bits by atomic OR, and a barrier precedes the final transfer. Exactly one thread writes each output byte. The extra $128\times4$ bytes are temporary. The report still occupies 256 bytes.

\needspace{28\baselineskip}

The following pseudocode combines the two procedures into one report contract, in explanatory order rather than kernel-launch order. $r_i$ is prime $p_i$'s compressed halo root; $F_f$ is a working copy of the ordered root list $R_{T,f}$ from §3.2.3, with length $N_f$. A barrier is needed between parallel phases in an implementation. `INVALID` describes unusable evidence, not a mathematical crossing verdict.

\begin{center}
\begin{minipage}{\linewidth}
\small
\begin{tabular}{@{}r@{\quad}l@{}}
1 & If an earlier stage is invalid, return $\mathrm{INVALID}$.\\
2 & For each prime $p_i$, compute $b_i=(\mathbf1\{p_i\in I\},\mathbf1\{p_i\in O\})$.\\
3 & $V\gets\{r_i:p_i\text{ lies in a face strip or }b_i\ne(0,0)\}$.\\
4 & Initialise root map $L\gets0$ and retained-group count $g\gets0$.\\
5 & For $i=0,\ldots,n-1$, in increasing prime-record order:\\
6 & \quad If $r_i\in V$ and $L[r_i]=0$:\\
7 & \qquad If $g=128$, return $\mathrm{INVALID}$; otherwise $g\gets g+1$.\\
8 & \qquad $L[r_i]\gets g$.\\
9 & Initialise both group-mark arrays to zero.\\
10 & For every prime with $L[r_i]\ne0$, OR $b_i$ into its group's marks.\\
11 & For each face $f$, replace every root in $F_f$ by its label under $L$.\\
12 & If $\sum_f|F_f|>192$, return $\mathrm{INVALID}$.\\
13 & Initialise a 256-byte output record to zero.\\
14 & Store the four counts $|F_f|$ in bottom, top, left, right order.\\
15 & Concatenate the four label lists into the report's label array.\\
16 & For $\ell=1,\ldots,g$, put its two marks into bit $\ell-1$ of the masks.\\
17 & If $n=0$, set the empty status bit.\\
18 & Return the record.\\
\end{tabular}
\end{minipage}
\end{center}

An empty-prime tile carries the empty status bit. A nonempty tile whose groups are all omitted can have an all-zero report without being tagged empty. Neither case is an overflow: the status distinguishes an unusable report from one that validly contributes no ports. A valid report preserves the connections among ports and their group marks. Whether the complete collection proves the annular answer is the separate composition and verification question.

## A.5. From a full-size tile to its report

I wanted to put a whole farm in the paper. What do we have to do to check the drawing? And once we have checked it, can we put the drawing away and work out what the farmer next door will learn from the letter?

Take $T$ in Figure 17. Its lower left corner is $(19\,999\,744,70\,206\,976)$. Put $S=256$, $K=36$, $C=6$ and take the two circles of radii $73\,000\,000$ and $73\,008\,192$. Even the two extreme corners of the halo have radii strictly between $73\,000\,006$ and $73\,008\,186$. This saves us some work. Every one of the $269^2=72\,361$ positions is in the annular octant and neither mask can have a single bit set.

**A dot and a blank.** Start six units below and six to the left of the corner of $T$. Count positions from zero, running along the bottom row first. The first dot is at position 19. It is the prime $(19\,999\,757,70\,206\,970)$, of norm $5\,329\,008\,916\,639\,949$. We give it index 0.

Move to position $15\,751=58\cdot269+149$. Here is a calculation which explains a little white space in Figure 48.
$$
  19\,999\,887^2+70\,207\,028^2
  = 72\,551\,933\cdot73\,451\,141.
$$
Neither factor was in our sieve. This site survived it. If the rest of the program works, the list of primes should go straight past it. In fact entries 512 and 513 are at positions $15\,717$ and $15\,761$.

\begin{center}
\begin{tabular}{@{}lrl@{}}
\hline
In $T$ & Count & What we counted\\
\hline
After the sieve & $5\,563$ & Possible landings\\
After primality testing & $2\,506$ & Dots in the bitmap\\
After $4\,850$ undirected edges & $120$ & Groups in the halo\\
On the four strips & $118/128/126/112$ & Primes, in report order\\
Within those strips & $22/21/16/16$ & Ports, in the same order\\
In the letter & $75/53$ & Entries and distinct labels\\
\hline
\end{tabular}
\end{center}

If you add the four prime counts you get 484. There are 461 primes on the strips. Where are the other 23? Take number 34. It is two units to the left of the farm and three units below it. On the left face it represents the first port. On the bottom face it is in the first port too, but number 58 represents that port. You can get from 34 to 58 in one jump, $(-3,3)$. You can make that jump on *either* strip. Each of the 23 corner primes gets counted twice.

![A complete production-size TileOp near radius 73 million. All 2,506 halo primes and 4,850 permitted edges are plotted. Four groups are coloured and the others are grey. The 75 port entries refer to 53 retained groups. The other 67 groups have neither ports nor collar primes and are omitted from the report. A repeated label connects distinct ports through the halo. Both radial mark masks are zero. The square and halo use equal axis scales. The figure generator reconstructs all coordinates, edges, ports and report bytes.](../figures/module32-real-tile.svg){width=100%}

**Come to think of it, did the GPU send this letter?** The first version of Figure 48 had been reconstructed on the CPU. I was writing a paper about a GPU implementation and did not have the 256 bytes from the GPU for the one farm I was showing in full.

In December we sent $T$, its four neighbours and two tiles clipped at the axis and diagonal through the CUDA code on an RTX 4090 and an A100. We saved the production bytes. In a separate pass we also saved the intermediate data.[^gpu-tile-release] For all seven inputs the CPU reconstruction, the diagnostic pass and the production output agreed on all 256 bytes, including the 27 reserved bytes omitted from the campaign samples.

**In which order?** In reconstructing the letter for the formal proof we made a mistake. We took the representatives in the order in which they appear in the diagnostic file. It is a perfectly good list of representatives. It is also the list *before* the sort.

Go $133$ units along the bottom fence of $T$. You have a representative four units below you and another four above. The two keys are $(133,-4)$ and $(133,4)$. They belong to different ports. The one below goes first. Thus ports 13 and 14 are represented by primes 28 and 97 in that order. The labels are 11 and 15. Look at offsets 16 and 17 in the letter, counting the first byte as zero.

**One dot with two addresses.** The neighbouring farm $U$ has $2\,540$ primes, $4\,987$ edges and 87 groups. Its left strip has exactly the 112 primes on the right strip of $T$. Now take the representative of the sixth port, $(20\,000\,001,70\,207\,030)$.

\begin{center}
\begin{tabular}{@{}lrrrrr@{}}
\hline
Farm & Site index & Root & Label & Port & Byte offset\\
\hline
$T$ & 542 & 5 & 5 & 6 & 68\\
$U$ & 540 & 174 & 19 & 6 & 49\\
\hline
\end{tabular}
\end{center}

The 5 in the first letter also occurs one place earlier. The 19 in the second occurs one place later. That is the entire argument for getting from $P_5$ to $P_7$. For the proof we can agree to meet at the circled representative. The walk in Figure 17 takes a different route. Neither farmer has to send the coordinates.

For these two letters we can check every prime, every omission, the components of the two halos and of all eight strips, the order of the representatives and all 512 bytes in Lean. Read `combined` in `formal/farm/Farm.lean`. Neither farmer can take the impala all the way. The proof uses the two equalities of bytes to put the walks together. We still depend on the capture to tell us what the two machines sent.

[^gpu-tile-release]: The matched December captures used revision `9380e08`, CUDA 12.4 and targets `sm_89` and `sm_80`, respectively. The earlier 4090 capture at `3d9342a` gives the same seven reports. The companion material includes the capture, the comparison program and the SHA-256 digest of each report. In the capture, `T` and `right` are the adjacent pair used in the detour of Figure 17, with `T` shown in full in Figure 48.

## A.6. Thirty dots on a fence

I have a perfectly good letter from each farmer. Now I go out with an eraser.

Leave the impala at the first prime of $P_5$. It wants to reach the only prime of $P_7$. Of the thirty primes of $P_6$ I shall let you keep any two. Can it get there? This time I shall even let it use the whole plane.

Let us agree on the rules. Use the original list of thirty. An erased prime is unavailable everywhere. All other Gaussian primes remain where they were. The jump limit is six. And we shall keep the two ends of the walk fixed throughout.

Subtract $(20\,000\,000,70\,206\,976)$ from all the coordinates. The impala starts at $(-1,38)$ and has to get to $(3,74)$. Here are nine of the thirty primes.

\begin{center}
\begin{tabular}{@{}lrrrrrrrrr@{}}
\hline
 & $A$ & $B$ & $C$ & $D$ & $E$ & $F$ & $G$ & $H$ & $I$\\
\hline
$x$ & $-3$ & $-4$ & $1$ & $2$ & $3$ & $3$ & $4$ & $6$ & $-5$\\
$y$ & $66$ & $63$ & $60$ & $67$ & $66$ & $62$ & $63$ & $59$ & $70$\\
\hline
\end{tabular}
\end{center}

**Keep $A$ and $D$.** That will do. In fact the impala has 24 shortest walks to choose from. Give it back $I$ and it has 32. Now take $A$ and $B$ away but give it *everything else*. It cannot get there at all.

There are $2^{30}$ possible experiments here. We can do the lot with one drawing and six small checks. Let a letter stand for the statement that the corresponding prime is still there. I claim that there is a walk if and only if
$$
 \bigl(A\land(D\lor E)\bigr)
 \quad\lor\quad
 \bigl(B\land C\land(F\lor G\lor H)\bigr).
$$
Whenever there is a walk, a shortest one takes exactly nineteen jumps.

**Where did the nineteen come from?** Start at the finish. Put it alone on list zero. At each step take all the neighbours of the primes on the last list and remove every prime we have already seen. Here are the lengths of lists zero through eighteen, in order.
$$
 1,\ 1,\ 3,\ 6,\ 3,\ 6,\ 13,\ 3,\ 4,\ 5,\ 5,\ 4,\ 8,\ 10,\ 11,\ 14,\ 8,\ 14,\ 15 .
$$
Our starting prime has yet to appear. In one jump from it we can get to $(-5,40)$ on list eighteen. With eighteen jumps left, we have to go down one list at every jump. Follow all the choices which do this.

![Two views to scale above, with the shared strip shaded. At left the grey edges and the green walk together give all shortest walks. At right we have removed $A$ and $B$. All possible jumps out of the set of 36 primes would have to land on one of the two crosses. Below, the part of the first drawing from $X$ to $Y$ with one column per jump. The vertical positions in this last drawing are chosen for legibility. Each line is a possible jump on a shortest walk.](../figures/thirty.svg){width=100%}

Can you do it on Figure 17? From $(-8,61)$ the dark path goes to $(-6,59)$, then the first green jump takes us to $(-4,63)$. Go straight there. The squared distance is $4^2+2^2=20$. We have saved the one jump we needed.

Everybody is at $X=(-13,62)$ after jump nine and at $Y=(12,67)$ after jump fifteen. There are two beginnings, fifteen ways through the middle of the drawing and four endings. We can put them together any way we like. This gives $2\cdot15\cdot4=120$ shortest walks before we start erasing primes.

The bottom of Figure 49 is enough to do the counting. Read from left to right. There are three ways of getting to $A$ through the unlettered dot just before it, one through $B$ and one through $I$. From $A$ we can go to $D$ or $E$. To get to $C$ we have to come through $B$. From $C$ there is one way to $Y$ through $F$, two through $G$ and two through $H$.

Now use $a,b,\ldots,i$ for the numbers 0 or 1 according as the prime has been erased or kept. There remain
$$
 8\bigl[a(d+e)(3+b+i)+bc(f+2g+2h)\bigr]
$$
walks of length nineteen. Look at the $i$. With all the other primes in place it buys the impala sixteen walks. Under what circumstances could it buy the impala its *only* way through?

**What about the long way round?** So far we have proved the assertion about existence in just one direction. If the expression is positive, choose a walk. If it is zero we have lost all *shortest* walks. Perhaps twenty jumps will do. Or twenty million.

To stop all the walks in the drawing we have to remove $A$ or both $D,E$. Independently we must remove $B$, remove $C$, or remove all three of $F,G,H$. This gives the six columns below. A string means that we remove every prime named in it.

\begin{center}
\begin{tabular}{@{}lrrrrrr@{}}
\hline
Removed & $AB$ & $AC$ & $BDE$ & $CDE$ & $AFGH$ & $DEFGH$\\
Primes on the finish side & 36 & 35 & 34 & 33 & 30 & 28\\
\hline
\end{tabular}
\end{center}

Try the first column. Starting at $(3,74)$, colour everything you can reach. At 36 primes you run out of work. Put the two primes back for a moment and count the jumps out of the coloured set. There are three. From $D$ and $E$ we can jump to $A$, and from $C$ we can jump to $B$. Those are all the exits.

The other five checks are smaller. In each case the coloured set misses $(-1,38)$ and the only jumps out land on the erased primes. You can check all six without going outside $-5\le x\le31$, $48\le y\le88$ for a *possible landing*. All the coloured primes have $1\le x\le25$ and $54\le y\le82$. This is why we can give the impala the rest of the plane. Further erasures can only make the job harder. This proves the converse.

So $I$ can never be indispensable. Eight of the thirty primes decide existence. How many choices fail? In the first branch we can remove $A$ and do what we please with $D,E$ (four ways), or keep $A$ and remove both (one way). In the second, if either of $B,C$ is missing, we have three choices for the pair and eight for $F,G,H$. If both are present we must remove $F,G,H$. So $5\cdot25=125$ of the $2^8$ choices fail. The other 22 primes are free. In all, $131\cdot2^{22}=549\,453\,824$ choices work.

\needspace{30\baselineskip}

**Where did we meet?** One last question. Turn back to the little table at the end of Appendix A.5. Which of the letters $A$ through $I$ did we use to put the walks together?

None of them. We used the representative $R=(1,54)$. In fact no shortest walk between *any* two other Gaussian primes can ever visit $R$. It has just two neighbours in the whole plane, $C$ and $J=(4,55)$. The squared distance between them is $3^2+5^2=34$. You can go straight from one to the other. And if you came in from $C$ and went back to $C$, you might as well have stayed there. The same argument works after any other erasures.

Now put all thirty primes back and insist on meeting at $R$. How much does it cost? From $R$ we need eight jumps to finish. To arrive at $R$ we must come from $C$ or $J$. Both are on list seven. Getting to either in fewer than twelve jumps would give a walk of fewer than nineteen to the finish. We can get to $C$ in twelve. Thus the price of the appointment is two jumps, $13+8-19$.

There are two ways of getting to $R$ in thirteen jumps. Indeed we would have to arrive at $C$ or $J$ on jump twelve of a shortest walk in Figure 49. Only $C$ occurs there. From $R$, go back to $C$ and we have five ways to $Y$. Go to $J$ and we must continue to $H$, from which there are two. In both cases we have the usual four endings. In all there are $2(5+2)4=56$ shortest walks subject to the appointment.

Write out all 56 walks, one per sheet of paper, numbering the landings from 1. Can you cross out the *same two line numbers* on every sheet and get a shortest walk without the appointment?

![The cost of meeting at the representative of port 6. At left, every lattice position within one jump of $R$, excluding $R$ itself. Of these only $C$ and $J$ are primes. The other drawings show the two kinds of detour through $R$ in red. The green arrow saves two jumps even though the impala has visited no prime twice.](../figures/meeting.svg){width=100%}

Cross out lines 13 and 14. On forty sheets this removes a trip from $C$ to $R$ and back. On the other sixteen it replaces $C,R,J,H$ by $C,H$. Check the squared length, $5^2+1^2=26$. On each of those sixteen sheets you had no choice. Neither $R$ nor $J$ appears on *any* of the 120 walks in Figure 49.

Try `paper/evidence/release/thirty/`. There is a drawing you can erase and a short program which does the searches independently of the reports. In `formal/farm/` the proof uses the very same two censuses that checked the letters. The extra question required us to look inside a port again. You will look in vain for the sixteen walks through $I$ in a 256-byte letter.
