# Did we just invent a road?

Take two Gaussian primes

$$
P=(175926685,836802526),\qquad Q=(175926691,836802520).
$$

Give the impala $\sqrt{40}$ for a jump. Can we get from one to the other? [Open the experiment](index.html) locally. Ask it to use just base 2. Then try 4, 8 and 16. Ask it to use the table.

![Two isolated primes would be joined by two short jumps if we kept Z.](../../figures/false-bridge.svg)

Here is what I find slightly disconcerting. We can have the right GPU answer about this ring, and two programs agreeing with one another about this pair of primes, and still have got **both primes' components** wrong. Neither prime has a neighbour in the entire plane.

Put $Z=(175926686,836802521)$. Then

$$
n=|Z|^2=731188657998898037=9046733\cdot80823503689.
$$

Both factors are prime and the smaller one is well above 10,000. The little sieve lets $Z$ through. Write $n-1=4d$. We have $2^{2d}\equiv -1\bmod n$, so even a strong probable-prime test with base 2 lets it through. The hash of $n$ gives 70,807. The number at this index, counting from zero, is 491. At this base we get the two remainders

$$
491^d\bmod n = 99513505495078874,\qquad
491^{2d}\bmod n = 116491595214908711.
$$

Neither passes. Cross out $Z$. Goodbye road.

[The Lean proof](../../../formal/TileOp/FalseBridge.lean) checks the prime certificates, the factors, the geometry and the modular arithmetic. It checks all 256 sites in the union of the three jump disks. After just the first test the component consists of exactly these three points. None touches a collar. For the second test the proof takes the value at slot 70,807 as input. You can read that value from the actual table below.

## Try the small check

From this directory, with Python 3.10 or newer and no third-party libraries, run

```sh
python3 -B replay.py
```

This compares the three tables in this checkout, repeats the example, checks all the factors in [the short list](k40-factors.txt) by trial division, and finds every occurrence of these norms in the octant. The strong tests for $P$ and $Q$ here use the [twelve-base bound](https://arxiv.org/pdf/1509.00864#page=2). The Lean proof uses Lucas certificates instead.

I got the factors by running `sympy.factorint` (1.14.0) on the surviving norms and writing one sorted row of prime factors per norm. Every factor in a row occurs just once. If a prime congruent to 3 modulo 4 divided a sum of two squares it would divide both coordinates and its square would divide the norm. This rules out every row containing such a prime. For a product of $k$ distinct primes congruent to 1 modulo 4, choose one of two conjugate factors above each prime in the Gaussian integers. The choices give different points up to units by unique factorization. Simultaneous conjugation pairs them up. The odd square-free product is neither a square nor twice a square. So exactly $2^{k-1}$ points remain in the octant. The script constructs the points, checks their norms and compares their number with that count.

| In the closed shell with radii 855,000,001 and 855,262,145 | Norms | Sites in one octant |
|---|---:|---:|
| At least one inert factor | 282 | 0 |
| Two split factors | 1,304 | 2,608 |
| Three split factors | 9 | 36 |
| Total | 1,595 | 2,644 |

Those 2,644 are distinct off-axis lattice positions. The same site can be processed in several overlapping tiles. The count says nothing about how many new connections would affect a crossing. On the axis we test the coordinate itself. I could afford to check all 65,536 coordinates congruent to 3 modulo 4 in this interval with an ordinary sieve. Base 2 alone agrees with the sieve on every one.

## Where did the 1,595 come from?

[John Tinsman, §3.2](https://www.preprints.org/manuscript/202612.0779), describes checking the second witnesses against the Feitsma–Galway enumeration. I repeated the check. Start at [the original tables](https://www.cecm.sfu.ca/Pseudoprimes/). We used the file filtered down to base-two **strong** pseudoprimes, listed under [links on the Miller–Rabin records page](https://miller-rabin.appspot.com/). Download [`2-SPRP-2-to-64.zip`](https://drive.google.com/file/d/0B5LrzXUFBfhKNDlkNDExYWUtNjYyMC00ZDJmLWE5YTQtYmI1ZGI2NDgxOTgz/view?usp=sharing) and leave it compressed. Allow 204 MB for the archive. The checker streams the text without installing it.

The test is due to [Forišek and Jančina, §3](https://ceur-ws.org/Vol-1326/020-Forisek.pdf). For the table comparison we used the [source committed in May 2019](https://github.com/Eppie/euler/blob/d45112ecb86e4cca7946d3062c4d30a129947168/bench/FJ64_262K.cc). Downloading this file is optional. We compare the integers without running any of the downloaded code.

```sh
curl -fL https://raw.githubusercontent.com/Eppie/euler/d45112ecb86e4cca7946d3062c4d30a129947168/bench/FJ64_262K.cc -o FJ64_262K.cc
python3 -B replay.py --zip 2-SPRP-2-to-64.zip --epstein FJ64_262K.cc
```

The second command needs a C++20 compiler with unsigned 128-bit integers. Set `CXX` to select it. No CUDA toolkit is required. [The checker](check.cpp) uses two different ways of multiplying modulo $n$.

* For every entry below $2^{64}$ it uses the full 128-bit product and ordinary division. It requires a pass at base 2 and a rejection at the base selected by the hash. It checks that all **31,894,014** entries have this property. Every one of the 262,144 slots is used, between 73 and 172 times.
* For the **23,355,139** entries below $2^{63}$ it also compiles the [actual device functions](../../../tiles-maxxing/cuda-campaign-v2-sqrt-36/include/cuda_campaign/gpu_math.cuh) on the CPU, replacing the CUDA intrinsics for the high half of a product and the lowest set bit. It checks the two rounds separately as well as the combined decision. [Why stop at this smaller bound?](../../../formal/TileOp/OutsideDomain.lean)

Of 2,050 listed integers between the squared radii, 1,611 are congruent to 1 modulo 4. Of those, 1,595 have no divisor from 2 through 10,000. The script compares these **in order**, including their hashes and selected witnesses, with the products from the short list. The other lines in [the output](expected.txt) give the same preliminary counts for five more intervals of radii. They are counts of integers before checking whether they occur as norms.

The checks agreed with Apple Clang 17 and GCC 15. We take completeness of the published list as an external input. Replaying a device formula on a CPU leaves the GPU compiler, memory transfers and execution to be checked separately.

## Which bytes?

| File or representation | SHA-256 |
|---|---|
| ZIP | `a8db0d43c9b04cb1f9d19fc9a87da779c420a6d88f6c2c7b87cde377a7e1f7fe` |
| Original text with CRLF line endings | `3bf87f9a7fb5f64d0635534bdaee2b1e494f76d85596dcca678dc13e91cd6302` |
| 2019 source | `bed45835a46a5b7e404150d3e7168b5f683fe2e51b7d8f01fc75d0945b5e8ed5` |
| 262,144 little-endian unsigned 16-bit entries | `92b8b0ea7ae8703a3fae4f7a1581dd0d04e041bde4eb1d23621a8f39846e909c` |
