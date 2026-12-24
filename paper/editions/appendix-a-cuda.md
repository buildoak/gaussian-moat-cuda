# Appendix A. CUDA implementation of TileOp

## A.1. Dividing prime generation among threads

The sieve produces a list of candidates. The primality test turns that list into a bitmap (§3.2.1). A thread sieving a column can cross out an arithmetic progression of sites once it has found the first. A thread testing one site has little use for its neighbours. We therefore divide the columns among threads in the first kernel and the list of candidates in the second.

The sieve and the primality test use different tables. The host starts with the $1\,229$ ordinary primes through $10\,000$. There is one even prime, handled by a parity mask. Of the remaining primes, $609$ are congruent to $1$ modulo $4$ and split in the Gaussian integers. The other $619$ are congruent to $3$ modulo $4$ and remain prime. For each split prime $p$, the host finds the smaller positive root $r_p$ of $-1$ modulo $p$. Roots, sieving primes and reciprocal constants for fast remainders go to constant memory. The larger table supplies the second base for the primality test.

The sieve stage assigns one GPU block to one tile. Each active thread takes one vertical column, fixing $a$ and scanning its integer positions along $b$. It keeps a private mask with one bit per position. A set bit excludes that position. At $S=256$ with $K=36$ or $40$, a column's 269 positions require nine 32-bit words.

Consider one divisor. Take $p=5$, $r_p=2$, and a column with $a\equiv 1\bmod 5$. The rows excluded by 5 have $b\equiv 2$ or $3\bmod 5$. Subtract the first halo row $b_0$ modulo 5 to get the first two mask indices. From either index, advance by 5 until leaving the mask. No operation in this loop needs to form $a^2+b^2$. Even when the halo extends across an axis, the starting remainder must lie in $[0,p-1]$.

The column $a=0$ needs special care. Every sieving prime divides zero. Applying the rule for $p\equiv3\bmod4$ on this column would cross out $(0,103)$ as a multiple of 103. Yet $(0,103)$ is itself a Gaussian prime. We omit these exclusions on the axis and test $b$ itself. Off the axis we test the norm, which in the admitted annulus exceeds every prime in the sieve.

The $262\,144$ bases for the second round of FJ64\_262k occupy 512 KiB of read-only device storage, 16 bits per entry. A thread testing a survivor needs at most one entry, selected by hashing the integer under test.

**Prime-generation pseudocode.** Assume $R_{\mathrm{in}}\ge100$, representable coordinate and norm arithmetic, and the shared tables described above. The input is a tile corner $(t_a,t_b)$, side $S$, squared jump limit $K$, annular radii and candidate capacity $M$ ($16\,384$ in production). Here $\operatorname{Prime}_{\rm full}$ includes small-factor screening. $\operatorname{Prime}_{\rm screened}$ uses the sieve's screening. Both use the cited FJ64 construction.

\begin{center}
\begin{minipage}{\linewidth}
\small
\renewcommand{\arraystretch}{1.18}
\begin{tabular}{@{}r@{\quad}p{0.91\linewidth}@{}}
1 & $C\gets\lfloor\sqrt K\rfloor$; $h\gets S+2C+1$; $(a_0,b_0)\gets(t_a-C,t_b-C)$.\\
2 & $Q\gets[\,]$ with capacity $M$; $\mathit{overflow}\gets\mathrm{false}$.\\
3 & For each column $x=0,\ldots,h-1$, independently:\\
4 & \quad $a\gets a_0+x$; initialise $E[y]\gets[a\bmod 2=(b_0+y)\bmod 2]$.\\
5 & \quad For each tabulated $p\equiv1\pmod4$:\\
6 & \qquad set $E[y]\gets1$ wherever $b_0+y\equiv\pm r_p\cdot(a\bmod p)\pmod p$.\\
7 & \quad If $a\ne0$, for each tabulated $p\equiv3\pmod4$ dividing $a$:\\
8 & \qquad set $E[y]\gets1$ wherever $p\mid(b_0+y)$.\\
9 & \quad Atomically reserve slots in $Q$ for this column's survivors $(x,y)$ with $E[y]=0$. Write only slots below $M$ and flag any excess.\\
10 & After all columns finish, initialise the $h\times h$ prime bitmap $B\gets0$.\\
11 & For each stored $(x,y)\in Q$, independently:\\
12 & \quad $(a,b)\gets(a_0+x,b_0+y)$; $n\gets a^2+b^2$.\\
13 & \quad Skip unless $0\le a\le b$ and $R_{\mathrm{in}}^2\le n\le R_{\mathrm{out}}^2$.\\
14 & \quad If $a=0$: $q\gets[b\equiv3\pmod4]\land\operatorname{Prime}_{\rm full}(b)$.\\
15 & \quad Otherwise: $q\gets[n\equiv1\pmod4]\land\operatorname{Prime}_{\rm screened}(n)$.\\
16 & \quad If $q$ is true, set bit $B[y,x]$ by atomic OR on its word.\\
17 & If $\mathit{overflow}$ is true, return $\mathrm{INVALID}$; discard the partial result.\\
18 & Otherwise return $(B,\mathrm{VALID})$.\\
\end{tabular}
\end{minipage}
\end{center}

All mask indices satisfy $0\le y<h$. In line 4 we compare the low bits of the two coordinates. Each fits in a signed 32-bit integer, but their sum need not. In line 6 we reduce before multiplying. In line 12 we widen both coordinates to 64 bits before squaring. The validity flag refers to this stage alone. In particular, an invalid result must never be used to infer the absence of primes.

**CUDA execution and storage.** The two prime-generation stages use separate kernels, `kernel_sieve` and `kernel_mr`, each assigning one thread block to a tile. CUDA schedules threads in groups of 32, called *warps*.[^cuda-execution] With $S=256$ and $C=6$, the sieve needs 269 column workers. Its default block size, 288, is the smallest multiple of 32 that covers them. That gives nine warps, with 19 threads skipping the column work. With only 256 threads, 13 columns would go unsieved. A compile-time check rejects such a configuration. Each active thread's nine-word mask represents 269 positions in 288 bits, with unused bits excluded from the survivor count. This keeps the repeated sieve updates private to the thread instead of maintaining a shared mask for the whole tile.

After sieving, each active thread counts its survivors and reserves a consecutive range in the tile's candidate buffer using an atomic addition to a per-tile counter in CUDA shared memory. Atomic reservation prevents threads from writing over one another. The thread enumerates its surviving bit positions and stores their two halo-relative coordinates in one 32-bit word per candidate. The buffer holds up to $16\,384$ candidates in 64 KiB. Writes beyond this capacity are suppressed, the retained count is capped, and any excess sets an overflow flag. The testing stage may still process the bounded partial list, but its bitmap is invalid. Overflow leaves the computation incomplete.[^candidate-overflow]

The testing kernel divides the candidate list among 256 threads, or eight warps. Thread $t$ handles candidates $t,t+256,t+512,\ldots$ until it reaches the end of that list. Changing the number of threads and the stride together leaves the same set of candidates to test. Thus 256 is a tunable execution choice, independent of both the candidate count and our choice of $S=256$.

The two kernels are launched in order on the same CUDA stream, so candidate testing starts after sieving has finished. Before testing, the threads collectively clear their tile's bitmap and synchronise within that block. Accepted primes set bits using atomic OR, so simultaneous updates to different bits of the same word are not lost. Each bitmap row occupies nine 32-bit words. All 269 rows require $269\times9\times4=9\,684$ bytes. The candidate buffer and bitmap reside in global device memory and pass results between kernels without a trip through host memory. Separating the kernels permits different block sizes and compiler register limits for the two tasks.

Two threads can reserve space for their candidates in either order. Each accepted prime, however, sets a bit at a position determined entirely by its coordinates. We shall number the primes by reading the *completed bitmap* in row order. The order in which the candidates arrived disappears here.

The private mask is only part of the working storage. A thread needs other variables too, and the compiler decides which values live in registers. The nine words therefore tell us neither the thread's total register count nor whether the compiler keeps every word in registers.

[^candidate-overflow]: The flag travels with the report. The kernels can finish bounded work on the partial list, but the audit rejects the run.

[^cuda-execution]: NVIDIA, [*CUDA C++ Programming Guide*, version 12.4.1, sections 4.1–4.2](https://docs.nvidia.com/cuda/archive/12.4.1/cuda-c-programming-guide/index.html#simt-architecture). A block's warps need not execute simultaneously. Resident blocks are limited by hardware resources, including registers and shared memory. We give the default launch sizes.

## A.2. Concurrent unions in the halo

For each set bit in the prime bitmap we need the index of the prime and the root of its group (§3.2.2). The compaction kernel numbers the primes in row order. The connectivity kernel uses this same numbering to find the two records at the ends of each permitted jump. During compaction we count the primes on each row once. During connectivity we may consult the same word of the bitmap many times.

Each kernel assigns one cooperating thread block to each tile. In the first kernel, one active thread handles each bitmap row. In the second, the default block of 128 threads divides the prime list, with thread $t$ processing indices $t,t+128,t+256,\ldots$. These threads inspect different primes concurrently and update the same union–find parent array for the tile. Atomic updates protect concurrent merges, and block barriers separate phases that must finish before the next begins. Different tiles exchange no connectivity state.

To look up a neighbour at column $x$ and row $y$, a thread first tests the bit $B[y,x]$. If it is set, the prime's index $\operatorname{index}(y,x)$ is the number of earlier set bits. The prefix $P_y$ counts all the set bits in earlier rows. To this we add the population counts of the preceding words on row $y$ and the number of set bits preceding $x$ in its own word. The current 269-column layout needs at most nine word counts. All tiles share the same jump-offset table in GPU constant memory.

**Two jumps and a race.** Consider three entries from a single halo, with $S=256$, $K=36$ and lower-left tile corner $(19\,999\,744,70\,206\,976)$. Start with one group per prime and consider just the two edges in the table.

$$
\begin{array}{c|r r|c}
i&a&b&\text{edge considered here}\\ \hline
10&19\,999\,901&70\,206\,970&\varnothing\\
11&19\,999\,907&70\,206\,970&10\\
38&19\,999\,912&70\,206\,973&11
\end{array}
$$

The squared lengths of the two jumps are 36 and 34. Thread 11 wants to link 11 to 10. Thread 38 wants to know where 11 leads. In a block of 128 threads, these two belong to different groups of 32, or warps. Either thread can reach slot 11 first.

If thread 38 reads the parent of 11 before the link, it sees 11. If it reads it afterwards, it sees 10. In either order we need the three records to end up together. It is tempting to make only the write atomic and let 38 read normally. An earlier version of the kernel did just that. An ordinary read can conflict with a concurrent atomic write to the same slot. Under the CUDA C++ memory model this is a data race.[^cuda-races]

The corrected kernel supplied with this paper uses a 16-bit atomic compare-and-swap (CAS) for every concurrent parent access. To read slot $i$, compare its content with $i$ and propose $i$ in its place. Whether the comparison succeeds or fails, this returns the observed value and leaves it unchanged. To link two unequal observed roots, replace the larger by the smaller only if the larger is still a root. Otherwise repeat the search.

Every nontrivial link descends in index. The smaller observed root can have acquired its own parent in the meantime. This is harmless because following a link never leaves the component, and merging never separates any pair. On a successful link the endpoints are together. When all edges have been processed, the minimum index represents the whole component.

Even the final pass needs care. All threads wait for the unions to finish. A single thread now owns the write to each slot, but other threads can still read it on the way to a root. That owner uses an atomic comparison with its observed parent to install the shortcut, if needed. A second barrier completes compression before ordinary reads resume.

[^cuda-races]: See NVIDIA's [CUDA C++ memory model](https://docs.nvidia.com/cuda/archive/13.5.0/cuda-programming-guide/05-appendices/cuda-cpp-memory-model.html#data-races) and [atomic operations in CUDA 12.4.1](https://docs.nvidia.com/cuda/archive/12.4.1/cuda-c-programming-guide/index.html#atomic-functions).

**Local-connectivity pseudocode.** Put $h=S+2C+1$. Give the two kernels the $h\times h$ bitmap $B$, the jump-offset table $\mathcal J_K$ and space for $M_p$ prime records ($8\,192$ in this build). We write $\operatorname{ReadCAS}$ for the atomic read above, $\operatorname{FindRootCAS}$ for following links with these reads and $\operatorname{Union}_{\rm CAS}$ for the retrying union. This is a test of validity. A previous overflow invalidates the result even if the device has continued with a truncated input. The following steps apply to an intact bitmap.

\begin{center}
\begin{minipage}{\linewidth}
\small
\renewcommand{\arraystretch}{1.18}
\begin{tabular}{@{}r@{\quad}p{0.91\linewidth}@{}}
1 & If the input is invalid, return $\mathrm{INVALID}$. Otherwise count $q_y\gets\operatorname{popcount}(B[y,:])$ for every row in parallel.\\
2 & Form $P_0,\ldots,P_h$ by a synchronised exclusive scan; set $n\gets P_h$.\\
3 & For each occupied site $(x,y)$, in parallel:\\
4 & \quad $i\gets\operatorname{index}(y,x)$; if $i<M_p$, store $L[i]\gets hy+x$.\\
5 & Complete compaction before starting connectivity.\\
6 & If $n>M_p$, return $\mathrm{INVALID}$.\\
7 & Set $\mathrm{parent}[i]\gets i$ for $0\le i<n$, in parallel.\\
8 & Synchronise the block.\\
9 & For each prime index $i$, in parallel:\\
10 & \quad $(y,x)\gets(\lfloor L[i]/h\rfloor,L[i]\bmod h)$.\\
11 & \quad For each $(\delta_x,\delta_y)\in\mathcal J_K$:\\
12 & \qquad $(y',x')\gets(y+\delta_y,x+\delta_x)$.\\
13 & \qquad If $(y',x')$ is in the halo and $B[y',x']=1$,\\
14 & \qquad\quad apply $\operatorname{Union}_{\rm CAS}(i,\operatorname{index}(y',x'))$.\\
15 & Synchronise after all unions finish.\\
16 & For each $i$ in parallel, set $p\gets\operatorname{ReadCAS}(i)$. If $p\ne i$, set $r\gets\operatorname{FindRootCAS}(p)$ and, if $r\ne p$, apply $\operatorname{CAS}(\mathrm{parent}[i],p,r)$.\\
17 & Synchronise after compression.\\
18 & Return $(L,\mathrm{parent},\mathrm{VALID})$ for local connectivity.\\
\end{tabular}
\end{minipage}
\end{center}

An empty bitmap produces an empty partition. Compaction bounds its writes. If $n>M_p$, the connectivity kernel detects the excess before reading an incomplete list. Line 1 states the rule for accepting input. On the device, compaction can still process a partial bitmap after candidate overflow. The connectivity kernel checks that flag before attempting any union.

**CUDA execution and working memory.** The compaction kernel's prefix scan uses shared memory and block barriers. The completed prefixes and packed prime positions are written to global device memory. The connectivity kernel follows on the same stream, so it starts only after compaction completes. The bitmap, row prefixes, prime positions and parent array have backing storage in global device memory and persist between kernels. The current connectivity kernel does not copy these arrays into CUDA shared memory.

Storage location and access cost are different questions. Hardware caches can serve repeated reads from global-memory arrays. CUDA shared memory is instead an explicitly managed scratchpad for a block.[^connectivity-memory] Here the prefix scan uses that scratchpad, while all tiles reuse the jump-offset table in constant memory. Bit packing and narrow indices reduce the working data, but do not guarantee that every access hits a cache. Separate compilation also allows different register budgets. The current build caps compaction at 32 registers per thread and connectivity at 40. The compiler determines actual register use.

At $S=256$ and $C=6$, the row-prefix array has 270 entries of 16 bits, requiring 540 bytes. Compaction also uses a shared-memory array of that size for its scan. The prime-position array reserves $8\,192\times4$ bytes (32 KiB) and the parent array $8\,192\times2$ bytes (16 KiB), in addition to the $9\,684$-byte bitmap. These are allocation sizes for just these arrays.

**Can the last row prefix overflow before we check it?** The halo has $72\,361$ sites. A 16-bit unsigned integer can hold only $65\,535$. But every bit set in the bitmap came from the candidate list. Even when this list overflows, the testing kernel reads at most $16\,384$ entries. No row prefix, including the total $P_h$, can be larger. A truncated list still makes the answer invalid.

We have used each edge as we found it. What remains is a compact list of primes and one root for every prime. The connectivity kernel also prepares per-prime collar information and the retained-group mapping discussed in §3.2.4. Those operations are fused with connectivity in the implementation, although we explain their reporting role separately. To decide which primes connect *within a face strip* we must now restrict the permitted jumps to that strip.

[^connectivity-memory]: NVIDIA, [*CUDA Programming Guide*, sections 2.3.3.1–2.3.3.6](https://docs.nvidia.com/cuda/archive/13.5.0/cuda-programming-guide/02-basics/writing-cuda-kernels.html#gpu-device-memory-spaces). Global storage, hardware caches, block-local shared memory and thread-private registers are distinct. Actual cache behaviour requires profiling.

## A.3. Constructing and ordering the ports

The two jobs in Figure 16 find the same twelve primes in their common strip. Grouping them by their halo roots would give two entries on the bottom face of $T$ and three on the top face of $U$. The difference comes from a path in $T$ which leaves the strip and returns to it (§3.2.3). A fresh union–find on the strip primes gives the same three ports in both jobs. The halo roots then tell us which of these ports each tile connects.

**Shared-port pseudocode.** In addition to the tile geometry and $K$, the inputs are a valid compact prime list $L$ and its completed halo roots $g_T$. Here $\operatorname{Point}(L[i])$ recovers a prime's coordinates. We measure $h_f$ along the face from its left or lower end. The signed displacement $d_f$ from the face line increases upwards across a horizontal face and to the right across a vertical one. Thus both neighbours use the same pair $(h_f,d_f)$ for a shared prime.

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

**CUDA execution and working memory.** The first of the two face-construction kernels selects the strip primes and finds the ports. This face-encoding kernel assigns one block to each tile, with one group of 32 threads (a warp) per face. This gives 128 threads in the default build. Each warp scans the compact prime list in batches of 32 and selects the indices satisfying its strip predicate. A warp vote collects the successful tests into a bit mask. Population counts give each selected index its position in the strip list.

After all four lists are complete, the block synchronises. Lane zero of each face warp then runs that strip's pairwise union–find and selects its representatives. The four faces use separate parent arrays, so these unions need no atomic updates. The lists, strip parents and representatives have backing storage in global device memory. These are working data. Only the ordered labels and counts are needed from the strips for the report.

The face-sorting-and-packing kernel gives each face one warp and shared-memory scratch space. It pads each representative list to a power of two and applies a bitonic sorting network. Successive compare-and-swap steps order the coordinate pairs, with a warp synchronisation between steps. The comparator also checks halo labels when both coordinates tie. Distinct ports cannot tie, since equal $(h_f,d_f)$ identifies the same prime. Halo labels therefore do not determine port order.

In this description the list carries each port's halo root. The CUDA kernels already have a short label for each root they need to report. Using the label in place of the root leaves the port order unchanged.

## A.4. Collar tests and report representation

The ordered lists tell us which ports the tile connects. We also need to know which groups reach $I$ or $O$, the primes of the annulus within $\sqrt K$ of the inner or outer circle, respectively. A prime well away from every port can supply the only collar mark in its group. We must therefore test the primes of the whole clipped halo.

**Testing a prime.** We can decide collar membership without taking a square root, even for a prime close to the boundary. Put $n=a^2+b^2$ and take either radius $R$. In the supported domain $R\ge\sqrt K$. The inequalities $R-\sqrt K\le\sqrt n\le R+\sqrt K$ are equivalent to $|n-R^2-K|\le2R\sqrt K$. Clipping to the annulus has already taken care of one side of the interval in each case. Squaring gives the integer tests of §3.2.4.

Before squaring, a preliminary test rejects $|n-R^2-K|>2R\lceil\sqrt K\rceil+1$. Rounding **up** here prevents false rejection for nonsquare $K$. The tile margin still uses $\lfloor\sqrt K\rfloor$. The surviving squared comparison uses two 64-bit limbs for the 128-bit product. The signed differences and norm calculations remain subject to the arithmetic domain in §3.2.1.

**Packing both outputs into one record.** Figure 47 shows the fixed 256-byte output. Connectivity occupies four count bytes and one 192-byte array shared by the ordered bottom, top, left and right lists. Each port uses one byte for its report label, so the array holds at most 192 ports *in total*. The code calls the bottom and top faces `I` and `O`. Their names refer only to the orientation of a tile.

Collar membership occupies two separate 16-byte masks, one for $I$ and one for $O$, supporting up to 128 groups. Label $\ell$ uses bit $(\ell-1)\bmod8$ in byte $\lfloor(\ell-1)/8\rfloor$, counting bits from the least significant end. The lists refer to groups by label. The masks use those same labels to locate their marks. A status byte and 27 reserved zero bytes complete the record.

$$4+192+16+16+1+27=256\text{ bytes}.$$

The array's 192 bytes are allocated to every tile. In Figure 47, the four counts are $3,1,2,2$. Eight label entries are used and the remaining 184 are zero. Unused mark bits are zero too. The report remains 256 bytes regardless of occupancy. Its 27 reserved bytes stay zero and provide no overflow storage.

Read byte 228 before interpreting the lists, numbering from zero. The mask `0x01` denotes overflow. The mask `0x02` denotes an empty prime set. All four lists may be empty even when neither bit is set. The halo may contain primes, all too far from its faces to occur in a port.

The separate limit of 128 applies to retained halo groups, including marked groups without ports. Repeating a label uses another port entry without adding a group. Figure 47's eight entries refer to just two groups. Two earlier limits apply to the whole halo. We allow $16\,384$ candidates before clipping to the annular octant and $8\,192$ primes after clipping and testing. An overflow at one stage can leave the later counts unknown.

On overflow the GPU clears the payload and sets the `OVERFLOW` bit. There is no automatic retry. If the host compositor reads this report, it sets its internal `SPANNING` flag to prevent a false negative. There is no crossing witness in this report. We reject either verdict on a nonzero overflow counter or an emitted overflow flag (§B.2.3).

To find a face list, add the counts of the preceding faces and skip that many labels. This presupposes a well-formed record. A reader of untrusted bytes must first check that the four counts sum to at most 192, then that every occupied entry lies in $1,\ldots,128$. The record contains no coordinate, prime count, root array or separate group-count field. Which tile produced it is a separate question (§B.1.2).

![Reading the report for the same 50-prime tile. A port's position identifies a shared contact. Its stored value names a local group. The arrows follow two entries to their groups and collar bits. Seven entries refer to group 1, whose marks are stored only once. Labels 1 and 2 set inner-mask bits 0 and 1, giving hexadecimal 03. The outer mask is zero. The lower strip locates these fields in the 256-byte record. Widths are schematic.](../figures/module324-packing.svg){width=100%}

**Which kernel does what?** We compute the collar marks in the connectivity kernel. For each set of tiles in device memory, the following three kernels run in order on one stream.

| Kernel | Work relevant to the report |
|:---------------------------|:----------------------------------------------------|
| `kernel_uf_v2` | After completing halo connectivity, tests each prime for $I/O$ membership, selects and numbers retained groups, then accumulates their collar marks. |
| `kernel_face_encode_v2` | Writes the group marks into the two report masks. Constructs strip ports and attaches the prepared report label to each representative. |
| `kernel_face_sort_pack` | Checks port capacities, sorts the representatives and writes the four counts and ordered label lists. On success, preserves the masks and status already written. |

We can number groups before constructing ports. A prime is visible as soon as it satisfies any strip predicate or carries a collar bit. The connectivity kernel computes the bits, waits for the block and lets thread 0 number the retained groups in compact-prime order. Another barrier makes this numbering available to all threads.

Earlier code combined marks in packed bytes, updating the enclosing word by compare-and-swap after an ordinary read. Even two *different* labels could then race if they shared a word. The corrected kernel gives each of the 128 possible groups a separate 32-bit word in shared memory. The block initialises this array, threads accumulate the bits by atomic OR, and a barrier precedes the final transfer. One thread per group copies its marks to a byte in the intermediate array `d_group_flags`. In the next kernel thread zero alone packs these bytes into the two masks in the report. The extra $128\times4$ bytes are temporary. The report still occupies 256 bytes.

The following pseudocode expresses the two procedures in the explanatory order of §3.2.4. For the $n$ compact prime records, $r_i$ is prime $p_i$'s compressed halo root. Here $F_f$ is a working copy of the ordered root list $R_{T,f}$ from §3.2.3 and $\lambda$ maps roots to report labels. An implementation must synchronise parallel phases before using their results. `INVALID` means the tile supplied no usable evidence.

\begin{center}
\begin{minipage}{\linewidth}
\small
\begin{tabular}{@{}r@{\quad}l@{}}
1 & If an earlier stage is invalid, return $\mathrm{INVALID}$.\\
2 & For each prime $p_i$, compute $b_i=(\mathbf1\{p_i\in I\},\mathbf1\{p_i\in O\})$.\\
3 & $V\gets\{r_i:p_i\text{ lies in a face strip or }b_i\ne(0,0)\}$.\\
4 & Initialise root map $\lambda\gets0$ and retained-group count $g\gets0$.\\
5 & For $i=0,\ldots,n-1$, in increasing prime-record order:\\
6 & \quad If $r_i\in V$ and $\lambda[r_i]=0$:\\
7 & \qquad If $g=128$, return $\mathrm{INVALID}$; otherwise $g\gets g+1$.\\
8 & \qquad $\lambda[r_i]\gets g$.\\
9 & Initialise both group-mark arrays to zero.\\
10 & For every prime with $\lambda[r_i]\ne0$, OR $b_i$ into its group's marks.\\
11 & For each face $f$, replace every root in $F_f$ by its label under $\lambda$.\\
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

An empty-prime tile carries the empty status bit. A nonempty tile whose groups are all omitted can have an all-zero report without being tagged empty. Both can be read safely. The overflow bit distinguishes an unusable report from either of these two cases.

## A.5. From a full-size tile to its report

Let us follow a single tile from its $2\,506$ halo primes to the 256 bytes returned by the GPU. The primes fall into 120 groups. The report names 53 of those groups in 75 places.

Every group reaching a face strip or a collar needs a label. Every port needs an entry in one of the four lists. A single group may therefore account for several entries, even in the same list. We can check both counts from the coordinates.

Take the left tile $T$ of the pair in Figure 17 (§3.2.3). Its lower-left corner is $(19\,999\,744,70\,206\,976)$. Put $S=256$, $K=36$, $C=6$ and take the two circles of radii $73\,000\,000$ and $73\,008\,192$. The nearest and farthest corners of the halo have radii strictly between $73\,000\,006$ and $73\,008\,186$. Every one of the $269^2=72\,361$ positions is in the annular octant and both collar masks must be zero.

**A prime and a composite.** Start six units below and six to the left of the corner of $T$. Count positions from zero, running along the bottom row first. The first set bit in this row is at position 19. It represents the prime $(19\,999\,757,70\,206\,970)$, of norm $5\,329\,008\,916\,639\,949$. Its index is zero.

Now move to position $15\,751=58\cdot269+149$, at offset $(143,52)$ from the corner of the tile. Its norm factors as
$$
  19\,999\,887^2+70\,207\,028^2
  = 72\,551\,933\cdot73\,451\,141.
$$

Both prime factors exceed the sieve limit. The site survives the sieve but fails the primality test. The gap is visible in the compact list. Records 512 and 513 give positions $15\,717$ and $15\,761$. Here is the rest of the calculation.

\begin{center}
\begin{tabular}{@{}lrl@{}}
\hline
In $T$ & Count & What we counted\\
\hline
After the sieve & $5\,563$ & Candidates\\
After primality testing & $2\,506$ & Set bits in the bitmap\\
After $4\,850$ undirected edges & $120$ & Groups in the halo\\
On the four strips & $118/128/126/112$ & Primes, in report order\\
Within those strips & $22/21/16/16$ & Ports, in the same order\\
In the report & $75/53$ & Entries and distinct labels\\
\hline
\end{tabular}
\end{center}

The four strips contain 484 occurrences of just 461 distinct primes. The difference comes from the corners. Take record 34. Its prime lies two units to the left of the tile proper and three units below it. On the left face it represents the first port. On the bottom face it is in the first port too, but prime 58 represents that port. We can get from 34 to 58 in one jump, $(-3,3)$. We can make that jump on *either* strip. Each of the 23 corner primes gets counted twice.

![A complete production-size TileOp near radius 73 million. All 2,506 halo primes and 4,850 permitted edges are plotted. The four groups labelled 5, 23, 25 and 38 are picked out on the plot and in the lists. The 75 port entries refer to 53 retained groups. The other 67 groups have neither ports nor collar primes and are omitted from the report. A repeated label connects distinct ports through the halo. Both radial mark masks are zero. The square and halo use equal axis scales. The figure generator reconstructs all coordinates, edges, ports and report bytes.](../figures/module32-real-tile.svg){width=100%}

Read the right-face list in Figure 48. Positions 5 and 6 both contain label 5. Position 7 contains label 23. Thus this tile connects the first pair of contacts but not the third. These are the same contacts used in Figure 17, where the neighbouring tile supplies the missing connection. Within the 256-byte record, 75 of the 192 port slots are used and the remaining 117 are zero. The 53 group labels fit within the 128-group capacity.

Both collar masks are zero. This does not prevent $T$ from joining routes between neighbouring tiles. Conversely, a port can lead to a collar even if none of its own primes belongs to it. We saw such a port on the top face of the 50-prime tile in Figure 18.

**Comparing the report with the GPU output.** We regenerated Figure 48 independently on the CPU. To compare connectivity it suffices to check which positions share a group and which marks belong to it. To compare bytes we must also assign the same labels. The C++ sieve normally enumerates primes in order of increasing $a$, then $b$. We supplied its encoder with the same primes in bitmap order, increasing $b$, then $a$.

In December 2026 we sent $T$, its four neighbours and two tiles clipped at the axis and diagonal through the CUDA code on an RTX 4090 and an A100. We saved the production bytes. In a separate pass we also saved the intermediate data.[^gpu-tile-release] For all seven inputs the CPU reconstruction, the diagnostic pass and the production output agreed on all 256 bytes, including the 27 reserved bytes omitted from the campaign samples.

**Ordering the representatives.** The diagnostic file lists representatives in the order in which the strip calculation found them. To recover the bytes of the report we still have to sort that list.

Go $133$ units along the bottom face of $T$. There is a representative four units below the face and another four above it. The two keys are $(133,-4)$ and $(133,4)$. They belong to different ports. The one below goes first. Thus ports 13 and 14 are represented by primes 28 and 97 in that order. The labels are 11 and 15. Look at offsets 16 and 17 in the report, counting the first byte as zero.

**One prime with two indices.** The neighbouring tile $U$ has $2\,540$ primes, $4\,987$ edges and 87 groups. Its left strip has exactly the 112 primes on the right strip of $T$. Now take the representative of the sixth port, $(20\,000\,001,70\,207\,030)$.

\begin{center}
\begin{tabular}{@{}lrrrrr@{}}
\hline
Tile & Prime index & Root & Label & Port & Byte offset\\
\hline
$T$ & 542 & 5 & 5 & 6 & 68\\
$U$ & 540 & 174 & 19 & 6 & 49\\
\hline
\end{tabular}
\end{center}

Read the offsets directly from the counts. In $T$, skip four count bytes, then $22+21+16$ labels on the other three faces and five earlier entries on the right. We have reached byte $4+59+5=68$. In $U$, there are 40 entries on the bottom and top together. The sixth entry on the left is at $4+40+5=49$.

In $T$ the preceding entry is also 5. In $U$ the following entry is also 19. Thus $T$ connects $P_5$ to $P_6$ and $U$ connects $P_6$ to $P_7$. Any two primes of $P_6$ are connected within the shared strip. We can join the two paths there without sending a single coordinate.

For these two reports we can check in Lean every prime, every omission, the components of the two halos and of all eight strips, the order of the representatives and all 512 bytes. The theorem `combined` in `formal/farm/Farm.lean` connects the representatives of $P_5$ and $P_7$ through the representative of $P_6$ in the union of the two halos. It also proves that neither halo alone connects them.

[^gpu-tile-release]: The paired captures used CUDA 12.4 and compilation targets `sm_89` for the GeForce RTX 4090 and `sm_80` for the A100. The saved observations include `T` and `right`, the adjacent pair in Figure 17. Lean checks the supplied bytes. Their correspondence to the hardware output rests on the captures.
