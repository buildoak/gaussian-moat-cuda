# Four primes and two components

[Adjacent.lean](../TileOp/Adjacent.lean) checks the four primes A, B, C,
D in increasing order of norm. In each pair A, B and C, D the norm
increases by four. No Gaussian prime in the plane has a norm strictly
between the two. Their radii differ by less than $3/10^8$, though the
points themselves are over 34 million units apart.

**There is a six-jump walk from A to D.** The theorem `six`
checks that walk without any file. It makes no claim of minimality.

## Check the other walks

From the repository root with Lean 4.22.0 and Python 3.9 or later, run

```sh
cd formal
lake build TileOp.Adjacent
python3 -B adjacent/verify.py
python3 -B adjacent/verify_island.py
```

The two scripts are independent. Each uses the [path generator](../paths/verify.py)
to propose Lucas certificates. Lean checks primality, coordinates and jumps
with `--trust=0` and audits the axiom dependencies of the final theorems.
In one run on a busy Apple silicon machine the two checks took 2 and
41 minutes respectively.

### From the tip to A and D

[verify.py](verify.py) reads A, B, C, D in order from
[neighbours.txt](../../verification/island/neighbours.txt). The first
416 lines of [from-tip.txt](../../verification/island/from-tip.txt)
give a walk of 415 jumps from the tip to $(33128481,58085960)$.
Line 417 gives A. Lines 418 to 422 continue from line 416 to D.

The theorems `toA` and `toD` check the 416 and 420 jumps respectively.
The theorem `access` needs a walk from $1+i$ to the tip. Independently,
`Adjacent.excluded` rules out B and C given `Island.Cut U` and membership
of B and C in $U$. The theorem `opposite` combines those inputs.
Add `--save /tmp/AdjacentWalks.lean` to keep the checked source in a new file.

### From B to C and the island seed

[verify_island.py](verify_island.py) checks the 6,751 jumps
[from B to C](../../verification/island/to-c.txt) and the 3,423 jumps
[from B to the seed](../../verification/island/to-seed.txt). Both walks
start with the same 194 jumps. The theorem `onIsland` puts B and C in
the component of the seed, without assuming anything about the cut.

Given `Island.Cut U`, the walk from the seed puts B and C inside $U$
and `barred` rules out reaching either one from $1+i$. Given also that
A lies outside $U$, `different` proves `Adjacent.TwoComponents`. There
is no walk from either A or D to either B or C, even if we allow the entire
plane. This conclusion uses no walk from $1+i$ and no bound on how far
one can walk. See [the separate check of the cut](../../verification/island/).

Add `--save /tmp/IslandWalks` to keep the generated Lean sources and
`.olean` files in a new directory. Start with `IslandWalks.lean`.

### Both checks together

To run both checks and combine the theorems, replace the two Python
commands above with

```sh
python3 -B adjacent/verify_island.py --with-tip
```

[The combined proof](Together.lean) needs just `Island.Cut U` and a walk
from $1+i$ to the tip. The walks from the island seed supply membership
of B and C. The walk from $1+i$ to A shows that A is outside $U$.
The [kernel check of the boundary](../island/shore/) supplies a
particular cut, both noes and a proof that A lies outside. See
[Joined.lean](../island/shore/Joined.lean) for the two components
without any walk from $1+i$.

The theorem `together` gives the two components and answers the four
reachability questions in order. The answers are yes, no, no, yes.
