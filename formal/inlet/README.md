# Just two jumps

Take the first **three** primes on [this walk](../../verification/direct-walk/inlet36.json.gz).

$$
\begin{aligned}
(39\,436\,262,\;53\,289\,077)&\longrightarrow(39\,436\,265,\;53\,289\,076)\\
&\longrightarrow(39\,436\,269,\;53\,289\,080).
\end{aligned}
$$

The squares of the two jumps are 10 and 32. Put the inner circle at
66,294,372 and the outer one at 66,294,390. The last dot has squared
distance $66\,294\,384^2+9\,947\,305$. We got across.

Did you check the three primes?

~~~sh
python3 -B formal/inlet/two.py
~~~

Run this at the repository root with Python 3.10+ and the Lean version in
[lean-toolchain](../lean-toolchain). The Python standard library is enough.
We build the proofs of primality, cut the walk between jumps one and two,
then ask Lean to put the pieces back together, including the common
landing. The command also reads the coordinates back from the Lean source.

## The next 860,101 jumps

Put the outer circle back at 66,869,534. I also want to make the worker's
job a little harder. Move the inner circle out **five units**, to
66,294,377. Now a visit to a prime at radius 66,294,376 is an error, even
halfway through the walk. Why make this change? I should like to keep the
option of starting at the second prime. In §6.19 I am going to move the
inner circle and I want to know which walks are still there when I do.

~~~sh
python3 -B formal/inlet/replay.py --jobs 4
~~~

Allow several gigabytes of disk space and many CPU hours. Reduce `--jobs`
to run fewer Lean processes. For a quick look, run `two.py` first.
Add `--out` and the name of a fresh directory to keep the proofs. With
`--generate --out DIR` you get just the proposed inputs.

The [generator](replay.py) uses the same [Lucas certificates](../paths/)
as the shorter paths. It writes the prime proofs common to several pieces
in batches of at most 6,144 declarations. Each batch may use the preceding
ones. The 3,360 pieces can now be checked in any order. The final
concatenation has to exhibit one walk of 860,103 jumps in precisely the
right order. We read all 860,104 points back before checking it.

For comparison with your run, I have 2,087,606 primality certificates.
Of these, 143,212 occur in the 24 common files. The other certificates
travel with the individual pieces. Here are the SHA-256 digests.

| What to compare | SHA-256 |
|---|---|
| Decompressed walk in the original annulus | `ae869e92906fae94284493528a70e5573f069d7bd8c45dadf1604993e0862321` |
| Coordinates read back from the generated proof | `0a40304ab6e8ca030bd27c69d1cb51bed612de992105e155d0fa2c88ea606ea7` |
| `SHA256SUMS` covering the 24 common modules, 3,360 pieces and `Crossing.lean` | `89b00e2507935331de8ff62fb261830d2db4cf6ed88013ba3f769609358de7a2` |

The last digest identifies the generated sources, without the handwritten
`Inlet.lean`. Getting it right with `--generate` is a check on the inputs.
To check the proofs leave out that option.

## What survives if I take away the search programs?

Read [Inlet.lean](Inlet.lean) from top to bottom.

* `inlet` moves the inner circle back by five. `first_two` lets me start
  at the first or second prime if I put it at 66,294,373. At 66,294,372
  the second prime misses the starting collar.
* `on_the_dot` gives a crossing at the irrational width in §6.19, **including
  equality**. No assumptions about either search enter this result.
* `given_sweep` and `given_line` give the entire interval of widths.
  Both need an exclusion. They use [different calculations](../../verification/direct-annulus/#inwards)
  to supply it. `choices` uses the second calculation to determine
  [the possible starts](../../paper/evidence/bet/). `whole_band` needs
  an exact reach from the origin.
* The kernel checks the named walk. The assertion that its coordinates
  are all distinct is a [separate numerical check](../../verification/direct-walk/inlet.py).
  The complete search reports are hypotheses of the indicated theorems.
