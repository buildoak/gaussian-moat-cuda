# Where did you spend your ticket?

Look at P in Figure 28. We want to go six units to the right and
two up. Give me as many jumps of length six as I like, and one
ticket. For the ticket I can make a single jump of length up to
$\sqrt{40}$.

![Three ways into the pair of primes and a walk from P which uses two tickets.](../../../paper/figures/tickets.svg)

At six, Q has precisely one neighbour, Q′. Q′ has precisely one
neighbour, Q. Where could I arrive from if I had a ticket?

| From | To | Displacement |
| --- | --- | --- |
| P (78,919, 66,888,840) | Q (78,925, 66,888,842) | (6, 2) |
| R (78,934, 66,888,835) | Q′ (78,928, 66,888,837) | (−6, 2) |
| S (78,934, 66,888,839) | Q′ (78,928, 66,888,837) | (−6, −2) |

Three ways in. If you let me start **at P**, I can only use one.
To prove it we shall end up using the five billion squares of §F.4.

## Two tickets

Try the easier question first. With two tickets I can use all three
entrances. Look on the right. My first jump from P is six to the
**left**. After thirteen ordinary jumps I can spend the first ticket
to go from (78,930, 66,888,871) to (78,932, 66,888,877). There are
fifteen more ordinary jumps to S. I am just in time to spend my
second ticket. If I would rather jump from R I need only go four
units down. The [two lists of landings](near.csv) even let me get
to R without the extra jump.

With Python 3.10 or later and Lean 4.22.0 on the path, from the
repository root, use a new directory outside the repository.

```sh
python3 -B formal/island/tickets/run.py --out /tmp/tickets
```

Add `--sources` to stop before Lean runs. Use the full command for
the one-ticket proof below.

[Pair.lean](Pair.lean) accounts for the 200 sites in the two
disks. Take the table in rows of 16 starting at (78,919, 66,888,831)
and read upwards. Cross out the zeros outside the disks. That
leaves five ones for primes and 195 divisors. Theorem `incoming`
gives the three arrows in the table above.

In [Short.lean](Short.lean), `three` gives the result for two
tickets and `unique` tells us what we still have to prove for
one. The [drawing program](../../../paper/figures/build-tickets.mjs)
also reads both the table and the two walks.

## One ticket

Now start on the first prime of the 62,636-prime crossing.
We have to show two things.

1. We can get to P without spending a ticket.
2. We cannot get to R without spending a ticket.

Why did I leave out S? The jump between S and R costs only 16.

For the first part [work backwards](find.cpp) from P. Keep a queue
of primes. Always take out the one nearest the start of the crossing.
We get a walk of 51,696 jumps. I wanted a way of getting there.
I have no reason to think this is the shortest.

For the second part we can reuse the [proof about the big
drawing](../shore/). We need just one column. Check the two heights
66,888,835 and 66,888,839 in column 78,934. Both lie in a gap between
two of the green strips. We can never leave the green with a jump
of six. That rules out the other two entrances even if we leave
the annulus or the octant.

For these calculations you also need a C++17 compiler with 128-bit
integers. Both commands take hours. Use new output directories.
Skip the second command if you already have the boundary from §F.4.

```sh
python3 -B formal/island/tickets/approach.py --out /tmp/to-p
python3 -B formal/island/shore/run.py --boundary --out /tmp/boundary
```

Add `--sources` to the first command if you just want to see the
whole walk in `to-p.csv` and the statements of the theorems. For
the proof itself both runs must have finished with Lean. From the
root of the repository use the three directories from the checks.

```sh
cd formal
LEAN_PATH=/tmp/boundary:/tmp/to-p:/tmp/tickets lean --trust=0 -j1 -s131072 island/tickets/Answer.lean
```

Read `ticket`, `extra` and `from_P` in [Answer.lean](Answer.lean).
We can spend a ticket anywhere along the walk. With just one,
we have to spend it on P to Q. With two we can even make the
31-jump detour in Figure 67. The two blue stretches, the two
paid jumps and the ordinary jump from Q′ to Q give $13+1+15+1+1$.
