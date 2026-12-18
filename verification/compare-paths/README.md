# Walking John Tinsman’s paths

I wanted to see how much of this I could check with the search code
completely out of the picture. Give me a starting point, a little table
of jumps and the indices into it. I can walk the whole thing, test every
prime and tell you where I end up.

These are **John Tinsman’s paths**. I wrote a separate reader and checker for
the compact form of his [Gaussian Prime Moat Certificates, K20–K40](https://doi.org/10.5281/zenodo.24600452)
(27 November 2026, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)).
The counts and hashes in the code identify his files. The [receipts](receipts.json)
record the results of this replay.

A walk gives a **lower bound**. There is a route from `1+i` to the endpoint
at that jump limit. To call it the farthest endpoint we also need an upper
bound. A TileOp shell test starts with a different set of points. This check
uses neither its output nor its assumptions.

## Run it

Use Python 3.10 or later and a C++17 compiler with 128-bit integer arithmetic
(GCC or Clang on a 64-bit Unix system). No Python packages are needed.

Download `CONTENTS_SHA256.txt`, `path_compact_r20-r36.zip` and
`path_compact_r40.zip` from the [Zenodo record](https://zenodo.org/records/24600452).
Keep the ZIPs intact. The small ZIP and the index suffice through `K=36`.
Set `DATA` to their directory and run these commands from here.

```sh
work=$(mktemp -d)
c++ -std=c++17 -O3 path.cpp -o "$work/path"
python3 -B test_compare.py "$work/path"
python3 -B compare.py "$DATA" "$work/path" --k 20 --match
python3 -B control20.py "$DATA"
python3 -B compare.py "$DATA" "$work/path" --match > "$work/replay.json"
```

The last command checks all six walks, reports progress on standard error and
compares the regenerated counts and digests to `receipts.json`. Omit `--match`
to verify directly against the deposit. Pass `--k 34 36` to check just those
two paths. Allow about 400 MB of scratch space for the largest piece. The
canonical decimal text goes through a pipe.

## What gets checked

* `compare.py` verifies the SHA-256 and size of the requested files, then the
  digests of the embedded certificates. It checks the exact NPY headers used
  in this record and reads the signed offsets, unsigned indices and metadata.
  The rounded radius is for display.
* `path.cpp` decodes the jumps, checks the first octant and computes every
  squared length in integers. Zero and values above `K` fail. It also checks
  that no point on this particular walk goes farther than its final endpoint.
  A piece endpoint can be nearer than an earlier point.
* For `a + bi` off the axes we test `a² + b²` for primality. On the positive
  real axis we test `a` for primality and require `a ≡ 3 (mod 4)`. All primality
  inputs are strictly below `2^60`. For odd numbers above 37 we use strong
  Miller–Rabin tests to the first twelve primes through 37. The least composite
  passing all twelve is 318,665,857,834,031,151,167,461
  ([Sorenson & Webster, Theorem 1.1](https://arxiv.org/pdf/1509.00864#page=2)).
  This computational check relies on that published bound.
* For each piece we rebuild the ASCII list (`a,b` and a line feed per point)
  and check its SHA-256 against the published value. At `K=40` we check all
  62 pieces against the pinned `pieces.json` manifest, including every link.
  The files list 550,562,884 positions. Keep each of the 61 shared ends once
  and you have 550,562,823 positions and 550,562,822 jumps. The joined digest
  is an extra result of this replay. How many **different** primes did we
  visit? [550,363,361. And there is a little trap in crossing out the
  repetitions.](VISITS.md)
* `control20.py` independently decodes the complete `K=20` walk and checks
  primality by a second method. Every composite up to the endpoint norm has
  a prime factor at most 133,679. Sieve to that number, multiply the 12,471
  primes together and use GCD above the sieve range.
* `test_compare.py` exercises malformed arrays, bad steps, composites, link
  and digest errors. The native self-test also compares against trial division
  on all integers below 100,000 and rejects a succession of strong pseudoprimes.

## A detour on the way to 834 million

Look at piece 047 in Tinsman’s manifest. Start at
`(700855621,350441436)`. Take 215,355,729 jumps.
You are now at `(776936222,102255735)`.

That is about 259,585,054 units away from where you started.
How much farther are you from the origin? About 49,978 units.

I counted 107,522,033 jumps inward and 107,833,696 outward on that
piece. It accounts for over 39% of the jumps in the whole walk. If you
want to draw it, the first point is at about 26.566° and the last at
7.498°. The radius stays between 783,586,490 and 783,685,512.
A plot of radius against time hides almost the entire journey.

Those are observations about one deposited route. Another walk could
take a different turn.

![The red part turns through nineteen degrees, barely changing its distance from zero.](../../paper/figures/detour.svg)

[Figure 41](../../paper/figures/build-detour.mjs) uses
[two views](views.csv) of that one trip. I took the ends of every
piece and one position every half million jumps within each piece.
The straight line between two samples can be hundreds of thousands
of units long. For the actual jumps we need the original data.

To regenerate the samples use the same data directory and a Python
environment with NumPy 1.23 or later.

~~~sh
python3 -B draw40.py "$DATA" | cmp - views.csv
~~~

Data by John Tinsman, [Gaussian Prime Moat Certificates, K20–K40](https://doi.org/10.5281/zenodo.24600452),
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
The sample, measurements and drawing are derived here.
