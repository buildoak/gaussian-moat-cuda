## Abstract {-}

Consider a walk on Gaussian primes with jumps of length at most $\sqrt K$. We want to know whether any walk can cross a specified annulus. We give a way to compute the answer in pieces, each of which can be solved before we know how the walk gets to it.

A **tile operator** (TileOp) finds the primes in a square and its margin, computes their local connectivity and reports only the connections between shared contacts and the parts of the annulus they reach. Two neighbours independently construct the same ordered contacts. This allows the implementation to use a 256-byte report without transmitting the prime coordinates. We prove that the reports suffice, including for walks which leave a tile and later return to it. An ordered sweep can forget the interior of the processed region. For annular width $W$ the number of live connectivity classes is $O(1+W/\sqrt K)$ independently of the radius. We also give a sharp bound on the number of tiles in a column.

Two complete scans, at $K=36$ and $40$, required $28\,855\,587$ and $2\,689\,814\,835$ tiles respectively. Both found separating annuli. How much can we narrow them before a crossing appears? We bound the reach from the inner collar by a separate CPU search which deliberately permits some composite sites. We then attain the reported bounds with walks on primes. Conditional on the exhaustive searches, the greatest integer widths admitting crossings at $K=36$ are $32\,752$ at inner radius $72\,739\,560$ and $15\,787$ at $80\,000\,000$. At $K=40$ the corresponding width is $208\,012$ at $855\,000\,001$.

A crossing can exist beyond the reach of the origin. Starting the annulus at the first integer radius beyond the exact endpoint reported by Tinsman for six-unit jumps, we exhibit a crossing through $62\,636$ distinct primes at width $65\,536$. We give an $841\,805$-byte description of a boundary which allows one to check that its starting prime is unreachable from the origin, independently of either large search.

The accompanying Lean development proves the mathematical reduction and checks explicit examples and coordinate paths. A second drawing lets us prove the separation in the last example in the Lean kernel. The negative CUDA scans rely on complete execution with capacity checks and sampled comparisons. We relate the computations to OpenAI's general finiteness theorem and to the exact endpoints subsequently reported by Tinsman.

# Introduction {-}

I wanted to see how far one could get by jumping on primes.

One of the first things I asked for was a program I could play with. A few hours later I had to ask what exactly made a Gaussian prime prime. Fortunately, the answer fits in two lines (§1.1). The program took somewhat longer.

There is a very satisfying solution to a memory problem in Tsuchimura's paper. Imagine that you have already explored a disk with a radius of a million. If the longest jump you allow is six, why would you still need to remember the prime $(0,11)$? You can throw it away. You do, however, have to remember that two primes near the edge of the disk might be connected by a route which went all the way back to radius eleven.

In March I found myself asking a slightly different version of this question. Why wait until we have explored the disk? Could I give you a square somewhere in the middle of it, go away, come back tomorrow, collect a small piece of paper from you and never have to look inside that square again? What exactly would you have to write down?

This paper is my answer.

The first attempt still had the two neighbours exchanging coordinates and looking for possible jumps across the fence. Now I give them a common piece of land. For a moment neither neighbour may leave it. Which primes can reach one another? Both neighbours find the same groups and put them in the same order. Now give each neighbour the use of his own square as well. What happens to group number three? You may find that your third group is connected to your first. Your neighbour may have no such connection. You can both be right. Much of the design is in making this conversation possible.

**A note on dates.** The code came first. “Maybe one single kernel that takes tile and processes it.” I got the number of kernels wrong. On 20 March 2026 I pushed a [note I had written on a plane](https://github.com/buildoak/gaussian-moat-cuda/blob/64efd42a789af4e5eaef36b77dbb9a4c9960ad25/research/2026-03-20-og-ideas.md#L50-L59), the [Rust prototype](https://github.com/buildoak/gaussian-moat-cuda/blob/64efd42a789af4e5eaef36b77dbb9a4c9960ad25/tile-probe/src/tile.rs#L18-L41) and its [composition code](https://github.com/buildoak/gaussian-moat-cuda/blob/64efd42a789af4e5eaef36b77dbb9a4c9960ad25/tile-probe/src/compose.rs#L59-L70). A [working draft](https://raw.githubusercontent.com/buildoak/gaussian-moat-cuda/a53ee9f17edcab31fc11314cf2b3bc2756651d42/research/2026-03-23-gpcto-methods.pdf#page=5) followed on 25 March. I got something rather important wrong on page 5. We shall try it out in §1.5. The aligned grid, ordered contacts and CUDA implementation were [public by 2 May](https://github.com/buildoak/gaussian-moat-cuda/tree/8c91a869d228c85ed684cfcba0076cf1627aff17). The two negative scans at inner radii $72\,739\,560$ and $855\,000\,001$ were [on GitHub in May](https://github.com/buildoak/gaussian-moat-cuda/blob/1dc2fd5fd0d8296861ebd0d9a2162bff3198b1cc/reference/cuda-band-results-ledger.md#L24-L58).

I spent September and the first week of October trying to explain the whole thing. The 7 October version was a private manuscript. While I was writing, OpenAI released a proof of the general theorem. And on 17 December, going back through the results for what I hoped would be the last read, I learnt of John Tinsman's preprint. He had found an answer to a question I had been careful to leave open. How far could one *actually* get?

There is a nice way to read the paper now. Keep his answer in mind when we get to the path at eighty million. Every jump in that path is legal. We can even prove it. The difficulty is getting to the first prime.

If you would like to see how the thing works before reading the proof, I would suggest taking a pencil to §3.2.5. You have two pieces of paper to read. After that try moving one of the squares up by just one unit (§3.3). You will have a rather good idea of what I have to prove in §4.

Sections 1–3 build up the computation from the rules of the walk. Sections 5–7 give the experiments, subsequent results and what I would try next. In the appendices we can follow individual primes through the implementation, see which checks caught real mistakes and find the corresponding proofs in Lean.
