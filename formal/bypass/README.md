# What did one composite buy us?

Two jumps appeared to take us from S to either A or B. Both walks used X.
Its norm is 455,113,172,092,349, which is 8,709,317 × 52,255,897.
How much did this one mistake cost us?

It depends on how much of the walk we insist on keeping.

**Keep S and either exit.** Now we need 123 jumps. There
are 4,245,696,000 shortest walks to that particular exit. Every one
lands at M on jump 56. Keeping both ends of this little stretch
costs us 121 extra jumps.

**Keep two points farther apart, U and V.** If we allow X as the
one exception, we can get from U to V in 113 jumps. Every shortest
walk uses X. Take it away and the answer is 114. We pay one extra
jump because we can change the route much earlier.

| Fixed ends | Allowed sites | Minimum jumps | Shortest walks | Forced landing |
| --- | --- | ---: | ---: | --- |
| S to A | Gaussian primes | 123 | 4,245,696,000 | M after 56 |
| S to B | Gaussian primes | 123 | 4,245,696,000 | M after 56 |
| U to V | Gaussian primes | 114 | 3,234,816,000 | J after 72 |
| U to V | Gaussian primes and X | 113 | 136,249,344 | X after 53 |

| Point | Real part | Imaginary part | Role |
| --- | ---: | ---: | --- |
| S | 10618164 | 18503179 | Start |
| X | 10618165 | 18503182 | Composite |
| A | 10618161 | 18503186 | First possible exit |
| B | 10618162 | 18503185 | Second possible exit |
| T | 10618168 | 18503175 | Only available first landing from S |
| M | 10618331 | 18503220 | Meeting point on the longer detour |
| U | 10618072 | 18503035 | Earlier start |
| V | 10618178 | 18503403 | Later finish |
| J | 10618094 | 18503271 | Meeting point from U to V without X |

A jump has positive squared length at most 36. S, A and B are the
only Gaussian primes one jump from X. A and B are one jump apart.
We work in the whole plane and allow revisits. We distinguish walks
by their lists of landings.

## How to count four billion walks

Start a search at S. Stop after 56 jumps. Run a second search from
A and B together for 67 jumps. The two lists of sites have a single
point in common. On both sides M first appears in the very last layer.

Now take any walk to either exit with at most 123 jumps. Cut it after
56 jumps, or at its end if shorter. Read the second piece backwards.
The cut belongs to both searches. It has to be M. Each half needs
its entire budget. This rules out every shorter walk.

To count the walks, write 1 at M. Work back one layer at a time.
At each prime add the numbers at all its neighbours in the next layer.
Different next jumps give different lists of landings. At S we get
109,200. At A and B we get 38,880 each. Any first piece fits any
reversed second piece, so we multiply.

The same argument works for U and V. In the prime graph, the count
is 22,464,000 × 144 across the cut at J. With X added, the count is
2,816 × 48,384 across the cut at X.

## Replay

With the repository's Lean 4.22 toolchain and Python 3.9 or later,
run from the repository root.

```sh
cd formal
lake build TileOp.Local TileOp.Walk
lake env python3 bypass/prove.py
```

The full replay took about an hour of CPU time on one core in the
release check. It needs no GPU and reads no saved walks.

Add `--emit /tmp/bypass-sources` to keep the generated Lean files.
Choose a fresh directory. Adding `--generate-only` skips verification.

## What the proof checks

[Conclusion.lean](Conclusion.lean) states the results.
[Routes.lean](Routes.lean) defines a walk and the meaning of an exact
count. [Layers.lean](Layers.lean) proves the cut argument, the addition
rule and the product rule. [Check.lean](Check.lean) connects the small
checks on each layer to those proofs.

[Python](prove.py) proposes layers from both ends and reuses the
[Lucas certificate generator](../paths/verify.py). Neither the search
nor the Python primality test is assumed correct. Lean checks all
112 possible jumps from every site before the last layer of each
search. For each destination it checks a divisor of the norm or
requires a valid entry in the layers. Extra sites would be harmless
for the lower bound. All sites used to count walks need actual
primality proofs, with the explicit exception of X in the last graph.
There the checker also forbids ruling out X with a divisor. A
two-colouring checks that the two searches share only their proposed
meeting point.

The six final theorems have no search hypotheses. The replay checks
Lean's axiom report for each one. Only `propext`, `Classical.choice` and
`Quot.sound` are allowed. These are statements about fixed endpoints.
The proof makes no assertion about reachability from the origin or
about the farthest reachable prime.
