# What if I remove 28 of the 30 primes?

Take the three ports from Figure 17. Put the impala on the first prime of P5 and ask it to get to the only prime of P7. It can jump up to six units. It can leave both tiles.

I am going to play with P6, the port in between. Freeze its original list of thirty primes. Cross out any of them, everywhere. Leave every other Gaussian prime alone.

Keep **A and D**. Cross out the other 28. The impala still has **24** shortest walks.

Put **I** back. Now it has **32**.

Can I ever make **I** indispensable?

## Try it

Open [the offline experiment](index.html) in a browser after downloading the file. Pick any of the 30 primes. You can try every shortest walk, inspect its coordinates or look at the complete set of reachable primes on the finish side when the walk fails.

![A walk across the fence, a blocked crossing and all possible choices in the middle of the walk.](../../../figures/thirty.svg)

Add (20,000,000, 70,206,976) to each pair. The impala starts at (−1, 38) and finishes at (3, 74).

| A | B | C | D | E |
|---|---|---|---|---|
| (−3, 66) | (−4, 63) | (1, 60) | (2, 67) | (3, 66) |

| F | G | H | I |
|---|---|---|---|
| (3, 62) | (4, 63) | (6, 59) | (−5, 70) |

Keep any one of **AD, AE, BCF, BCG, BCH** in full and the impala gets there in 19 jumps. Every successful choice contains at least one of those five sets. Only eight primes decide whether it gets there. A ninth, **I**, can change the number of shortest walks.

With all thirty available, every shortest walk reaches (−13, 62) at jump 9 and (12, 67) at jump 15. There are two ways to get to the first point, fifteen ways between the two and four ways to finish. Mix and match. All 120 combinations work.

How many use AD? **40**. The 24 we started with, eight that also use I and eight that also use B.

## What about a longer detour?

Start at the finish and work backwards. Remove A and B. You'll find 36 primes, including the one you started on. Check **every** possible jump out of those 36. The only exits are A and B.

There are six such traps. The number counts primes on the finish side when exactly the named points are removed.

| Removed | AB | AC | BDE | CDE | AFGH | DEFGH |
|---|---|---|---|---|---|---|
| Primes | 36 | 35 | 34 | 33 | 30 | 28 |

Break all five ways through and you have removed at least one of these six sets. Removing more primes cannot open an exit.

Of the 256 choices for A through H, 131 work. Each of the other 22 primes can independently stay or go. That gives **549,453,824** ways to keep a connection and **524,288,000** ways to break it.

## Where shall we meet?

Go back to the two farmers. Let's meet at the very prime they use to name port 6. Call it R. It is at (1, 54).

Our trip now takes 21 jumps. There are 56 ways to do it in that time. I've written each on a sheet of paper. One landing per line.

**Cancel the appointment.** [Cross out the same two line numbers on every sheet](pencil/index.html) and get me to the finish in 19 jumps. Keep the other landings in order. Try your idea on sheet 1. Then go to sheet 21. The file works offline.

<details>
<summary>What happens to the 56 sheets?</summary>

![The two neighbours of R can jump directly to each other. Two different ways of saving two jumps on the walk.](../../../figures/meeting.svg)

R has just two neighbours in the plane. C and J. They are close enough for a jump from one to the other. As long as you don't make me start or finish at R, you can erase it without losing a single shortest walk between **any** two Gaussian primes.

On forty sheets you can cross out lines 12 and 13. Go from C to R and back and you might as well stay at C. That trick fails on the other sixteen. There isn't a repeated prime anywhere on them.

Cross out **13 and 14**. C can get straight to H. You've saved two jumps on all 56 sheets. Every trip that used J is now identical to one that doubled back. There are 40 different walks in your hands.

</details>

## Check it

From this directory, with Python 3.10 or later, run

```sh
python3 -B check.py
```

[The checker](check.py) rebuilds the strip, compares both [GPU captures](../HARDWARE.md) and tests 8,986 lattice positions using a primality proof or a proper divisor for each norm. It tries every pair of lines on each of the 56 sheets. Add `--json` for all 120 shortest walks, all 56 appointments and every point in the six traps.

Use `python3 -B check.py --check` to compare the results to [the data behind the drawings](dots.json). With Node.js, `node build.mjs --check` compares both standalone pages with a fresh rendering. To regenerate them, use `python3 -B check.py --write` and `node build.mjs`.

For a second way of doing the mathematics, read [the Lean proofs](../../../../formal/farm/). They start with the two full farms. Neither program takes the other's list of walks as input.
