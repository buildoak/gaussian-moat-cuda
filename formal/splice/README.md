# What if I insist on the same two endpoints?

In [Appendix D.4](../../paper/main-appendix/appendix-d-additional-results.md#d4-why-a-negative-used-more-memory-than-a-positive),
I let the second impala start at a different
prime. It saves 1,240 jumps. How much of this saving can we keep if it
has to start at exactly the same prime as the first one?

Here are two places where the impalas meet. Count jumps from zero.

| Prime | First walk | Second walk | After the exchange |
| --- | ---: | ---: | ---: |
| X = (6,707,576, 79,730,841) | 8,154 | 7,490 | 8,154 |
| Y = (6,707,227, 79,731,368) | 8,907 | 7,667 | 8,331 |

Walk with the first impala to X. Follow the second impala to Y. From Y,
follow the first one again, all the way to (6,707,370, 79,734,161).
Every coordinate up to X and every coordinate from Y onwards stays
exactly as it was.

$$
10{,}332 - (8{,}907-8{,}154) + (7{,}667-7{,}490) = 9{,}756.
$$

So we can keep at least 576 of the 1,240. Have we visited any prime twice?
Do all these jumps really work? Where exactly did we leave the 157 halos?

![Two walks to the same prime. Between X and Y, 177 jumps replace 753. The 43 new sites outside the original halos fit in one square.](../../paper/figures/two-routes.svg)

## Replay the proof

From `formal/` with the pinned Lean toolchain and Python 3.10 or later, run

```sh
python3 -B splice/verify_splice.py --save /tmp/impala-splice
```

Use a new directory outside the checkout. Omit `--save` for a temporary
directory. The two walks together visit 11,788 distinct primes. Including
the smaller primes needed to establish those, Lean checks 40,101 Lucas
certificates. A complete run from scratch took 63 minutes on an Apple
M4 Pro with one low-priority thread. No GPU or external Python packages
are needed.

With `--save`, open `SpliceResult.lean` for the assembled proof or
`splice.csv` for the 9,757 coordinates in order, one pair per line,
starting with (6,703,874, 79,718,621). The first point of each Lean
walk is recorded separately. The rest of the list has one landing per jump.

The SHA-256 of `splice.csv` is
`fe7f4204d64e7e134d611715dd109c9d52321cbcde47e8e3a08e8216a1499184`.

## What Lean checks

* `exchange` applies the general
  [splice theorem](../TileOp/WalkSplice.lean) to the four pieces. It
  proves that the old and new lists agree through X and again from Y
  onwards. `route` checks the new 9,756 jumps and all the sites, including
  primality, inside the annulus with radii 80,000,000 and 80,015,787.
  The squared jump limit is 36. `span` checks the two collars.
* `simple_old`, `simple_direct` and `simple` rule out repeated points in all three
  walks. `comparison` says that retaining only the points each archived walk
  shares with the other gives the **same ordered list** of 7,638 primes.
  Between X and Y, the only shared landing is Y itself.
* `tile_count`, `tile_nodup` and `active` check the list of 157 distinct
  active squares and the activity of the extra square. `old_covered`
  checks that the first walk stays in the union of the 157 halos.
  `direct_outside` counts 618 points of the second walk outside the union.
  `direct_gap` puts its first point 101 units to the left of a nearest halo.
* `shortcut_extra`, `extra` and `extra_distinct` count exactly **43 distinct
  points** of the new walk outside the union, all between X and Y.
  Every one lies inside square (26,201, 311,449).
  Each one is more than six lattice units from every side. Even if I were
  allowed to choose any square in this grid, no other halo would cover
  even one of those 43 points. Adding this one covers the entire walk.

How does one check distinctness without comparing every point with every
other point? Write a number on each prime, using a function of its squared
norm. Read the numbers along the walk. If they increase strictly, the
same prime cannot have occurred twice. Here the same numbering works for
all three walks. The last digit in base three carries one more piece of
information. Zero means first walk only, one means second walk only, two
means both. Lean checks the allowed digits on each walk and compares the
actual lists of coordinates marked two.

## Where the data enter

Python reads the [archived chain](../../paper/evidence/release/measurements/records.json),
the [first walk](../../paper/evidence/release/measurements/7eb6325923b75da11f741035675e2e62e7665e014e03aba7bd8ef1465bc16389.path.gz) at width 15,787 and the
[second walk](../../verification/direct-walk/calibration.json).
The [earlier calibration](../paths/) at width 15,782 ends one jump sooner.
It checks both coordinate files against pinned SHA-256 digests, follows
the chain and converts its job numbers to tile coordinates. It also reads
the generated Lean literals and concatenations back and checks them
against both input lists. These file and index conversions are outside
Lean. The proof starts with the resulting coordinates and square indices.
The script constructs [Lucas certificates](../TileOp/PrimeCertificate.lean)
and the kernel checks them. It audits the axioms of the final statements.

The resulting walk proves an **upper bound**. The separate breadth-first
search in the enlarged union in Appendix D.4 gives the same number of jumps.
It can choose different coordinates. This proof says nothing about a
minimum across the whole annulus.

For the [matching lower bounds in each union](../distance/), and the
two minima between X and Y, use `formal/distance/verify.py --with-splice`
from the repository root with Python 3.10 or newer.

For [the kernel proof of all four minima](../distance/pages/),
run `python3 -B formal/distance/pages/run.py`. It uses the two walks
above and checks the price of every jump. Add `--five` to try the
first jump from Y in isolation.
