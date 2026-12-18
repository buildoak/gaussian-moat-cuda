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

# 5. Campaign methodology and computational verification

Suppose you have just received a file from me saying `SPANNING`. What would you like me to send you next?

**The path.** Give the checker $K$, the two radii and a list of integer pairs. It checks every landing for primality and membership of the annulus, every jump for length and the two endpoints for membership of the appropriate collars. This is enough to establish a crossing. You need neither my GPU nor the slightest confidence in my implementation of TileOp. The list need not tell you how to get to the first prime from the origin.

Now suppose the file says `MOAT`. I cannot give you a list of all the ways I failed to get through.

**What did we actually run?** Fix the geometry, the executable and its settings. We use the full octant $0\le a\le b$, aligned squares of side $S=256$ and offset zero. Theorem 4.14 requires $2\lfloor\sqrt K\rfloor<S$ and $R_{\mathrm{outer}}-R_{\mathrm{inner}}>S\sqrt2+2\sqrt K$. The release CUDA code also requires $R_{\mathrm{inner}}\ge100$ and $R_{\mathrm{inner}}>\sqrt{2K}$. Check the arithmetic ranges, the two boundary bands and all four capacity limits (§C.2). For a negative the host must receive every scheduled report and consume complete columns in grid order. An overflow or an unfinished scan disqualifies a negative.

**How do we check the reports?** For small tests we independently construct the entire graph. On a large run we select 512 tiles, record which ones and regenerate them on the CPU. We compare the ordered contacts, their partition and the marks. We can give the same component different names. There is no statistical error estimate for this sample. It leaves the other tiles and the composition unchecked. In §6.6 we start again with a separate program which uses no tiles at all.

**How good a primality test do we need?** Suppose the second base in §3.2.1 fails to catch a composite. We have given the impala an extra place to land. If it still cannot cross, I can erase that dot afterwards. Can the test do the opposite and erase a prime? That is the March mistake of §1.5.

For an odd prime $p$ write $p-1=2^s d$ with $d$ odd. Take a base $a$ coprime to $p$. Start with $a^d$ and square $s$ times, all modulo $p$. By Fermat's little theorem we end at 1. Either we started at 1, or the first 1 was preceded by a square root of 1 different from 1. Modulo a prime this can only be $-1$. These are exactly the two ways to pass the strong test. What if our table supplies a multiple of the prime? The code accepts the round in that case, provided the base is positive. We checked all $262\,144$ entries. The smallest is 3.

This gives us a second way to apply the negative argument. Keep the same enlarged vertex set on every tile, including every copy of a shared strip. Compute all its edges and marks and finish the entire calculation without losing information or exceeding capacity. A prime crossing would also cross in this graph and set the bit. For this implication we need no theorem saying that the table catches every composite. We still need the sieve to preserve the primes, the arithmetic to implement the test correctly and the machine to execute the calculation we have described (Appendix F.1).

A positive is quite different. For a reported walk I want to check the primality of *every* landing. And for a census of primes, a single extra dot could change the answer. In Appendix C.2 I give you every byte of every report and you still cannot tell me whether I put in two extra dots.

The October records and the new experiments are listed separately. Where an old build identity or a file is missing we say so. Appendix C describes the checks, their exceptions and the timing convention. Appendix D gives the detailed measurements.
