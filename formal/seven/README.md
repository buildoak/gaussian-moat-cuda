# Can six changes of side suffice?

[Try a jump](../../paper/evidence/seven/) · [The walk](../../paper/evidence/seven/walk.json) · [Read the theorem](Proof.lean) · [Where the point came from](../../verification/direct-annulus/CUTS.md)

Draw a line between columns 53,927,533 and 53,927,534. Count one whenever a jump crosses this line, in either direction. All the jumps on one side are free.

In the octant $0\le a\le b$, keep the Gaussian primes at radii from 80,000,000 to 80,015,790, endpoints included. Allow jumps of length at most six. Start on **any** of these primes within six units of the inner circle. The destination is

$$Q=(53\,927\,703,59\,097\,070).$$

**Seven changes of side are possible and necessary.** A walk with 2,075 jumps attains the bound. We minimise changes of side. We make no claim about the minimum number of jumps.

This is the example in §D.4.1. Pieces 60 and 61 of a CPU calculation suggested the line and the point. These pieces have no overlap. Here the two endpoints determine whether a jump crosses the cut. In §3.4.1 two tiles can share a prime, so a walk can pass from one halo to the other without a jump.

## Reproduce it

Run any of the following from the repository root with Python 3.10 or later.

~~~sh
python3 -B paper/evidence/seven/check.py
python3 -B formal/seven/replay.py --jobs 3
python3 -B formal/seven/make.py
~~~

1. The [first check](../../paper/evidence/seven/check.py) uses the Python standard library. It checks the walk, the sides and all the exclusions. It sends possible jumps outwards from each starting row.
2. [The proof](replay.py) uses Lean 4.22.0. It makes a fresh build with trust level zero and checks the required inclusions by collecting incoming jumps at each **destination** row. The number of workers is optional. Add `--save` and the name of a new directory for all 204 Lean sources and their checksums. In this edition the SHA-256 of the resulting `SHA256SUMS` is `3fe8cd7ca557374ea6c4d453021471f890db7332c9acc7422de632595f5fbe29`.
3. [The search](make.py) needs a C++17 compiler with an unsigned 128-bit integer type. Starting with the geometry and the point, it reconstructs the two inputs and compares both byte for byte after decompression. Add `--save` and a different new directory to keep them. You can do the first two checks without performing the search.

The statement checked at the end is `TileOp.Seven.seven : Exact`. In [Proof.lean](Proof.lean) read `ToTarget`, `Exact` and `both`. In the saved sources, `Together.lean` applies `both` to the walk and the seven sets. The axiom check allows only `propext`, `Classical.choice` and `Quot.sound`. The statement contains no assumption about the cut files, the search or a primality test.

## Why the upper bound uses a smaller ring

Follow the 2,076 points from $(53\,926\,705,59\,092\,396)$ to $Q$. We change sides at jumps 378, 430, 437, 440, 520, 753 and 1,996. The [walk checker](../paths/) proves primality using 8,231 Lucas certificates, including the smaller primes used in the proofs. We check the jump lengths and that all the points are distinct. The count of changes uses the same list of landings.

The saved walk uses the least integer radius enclosing $Q$, namely 80,004,131. This lets us use the checker for a walk between two collars. The lemma `lift` keeps the same walk when we put the outer circle back at 80,015,790. The destination stays at $Q$. We have neither reached the outer collar of the original annulus nor shown how to reach the start from the origin.

## Why the lower bound can afford composites

Work backwards from $Q$. Draw seven sets $A_0,\ldots,A_6$. Keep the even ones on the right, the odd ones on the left. Put $Q$ in $A_0$. No set may meet the disk of radius 80,000,006.

A jump from $A_j$ to a **prime** on the same side must land in $A_j$. On changing sides, a jump from $A_j$ with $j<6$ must end in $A_{j+1}$ or, for $j>0$, in $A_{j-1}$. A change from $A_6$ already costs the seventh change. It imposes no further condition.

Induction along the reversed walk puts us in some $A_j$ with $j$ at most the cost so far, as long as we have spent at most six. We cannot have reached a legal start. This is the argument in `jump`, `follow`, `beyond` and `lower`. It allows arbitrary detours, repeated points and repeated changes at the very same place.

The sets may contain extra sites. The expense comes when a possible landing is **outside** the allowed sets. All such sites are off both axes. For each such site we exhibit a proper divisor of its Gaussian norm greater than one. [Seven.lean](Seven.lean) proves the bit operations used to gather the possible landings, the geometric bounds, the divisor test and the rule for joining consecutive ranges of rows. Each of 180 checks takes 30 destination rows. Only the six extra rows above and below can contribute to them. A margin of six sites inside the rectangle ensures that no jump escapes these checks.

## Read the certificate

[rows.xz](rows.xz) expands to 5,002 nonempty lines of ASCII. An absent row is zero. The rectangle has 3,000 columns starting at 53,926,200 and 5,400 rows starting at 59,091,900. Each line has five fields.

| Field | Meaning |
|---|---|
| `y` | Actual ordinate |
| `sets` | Hexadecimal. Bit $3000j+i$ marks column $53\,926\,200+i$ in $A_j$. Bit zero is least significant. |
| `low` | Lower bound on the column offset of marked sites in this row. Lean checks this bound and the distance at that offset. |
| `count` | Number of exclusions on this row |
| `entries` | Hexadecimal. Read `count` successive 40-bit entries from the low end. Each contains a 12-bit column offset followed by a 28-bit divisor. |

An invalid divisor contributes no exclusion. For instance, find column offset 1,328 on row 59,093,251. The divisor is five. Changing that divisor alone after reading the file prevents `strip1350` from being proved.

[make.cpp](make.cpp) first explores the component of $Q$ in the enlarged graph of §D.4 with edge costs zero and one. It finds 132,829 sites, including 41 possible starts. We use those costs to suggest the walk and the first seven sets. Filling in some of the gaps between sites makes fewer individual exclusions necessary. The final 426,644 exclusions and all the inclusions are checked afresh. The component size and the number of starts play no part in the theorem.
