# How much of my old walk can I keep?

I give you a fastest crossing. You have all the coordinates. Now I
rub out one prime, $Z=(450,60\,010\,451)$. You can still cross.
But I would like you to put the impala back on my road as soon
as you possibly can, and use **every one of my remaining jumps**.

You have to give me a fastest crossing of the new drawing too.
Otherwise you could waste a great deal of time getting back early.

[Try walk 401, then 385](../../../paper/evidence/columns/reunion/).
You can choose any of the 77,568 ways of making the old middle.

![All the quickest roads between A and B. D is the first place we can possibly meet.](../../../paper/figures/reunion.svg)

The drawing uses Gaussian primes at radii from 60,000,000 to
60,032,768, with $0\le x\le y$ and $x\le518$. The jump limit is
$\sqrt{40}$. Start within one jump of the inner circle. Finish
within one jump of the outer one. I count the starting point as
point zero.

Here is why I get to ask the question of **any** fastest crossing.
All of them visit $A=(444,60\,010\,405)$ and $B=(442,60\,010\,533)$.

| Drawing | To A | A to B | From B | Total jumps |
| --- | ---: | ---: | ---: | ---: |
| With Z | 2,666 | 34 | 5,715 | 8,415 |
| Without Z | 2,666 | 42 | 5,715 | 8,423 |

Keep the approach to A. Try putting any of the 3,200 new middles in
place of any of the 77,568 old ones. Keep the ending from B. This
always works. One detail bothers me. How do I know the beginning
or the end of my old walk did not use Z too?

If a 34-jump middle missed Z, I could fit it between the two ends
of a new walk and save eight jumps. So every old middle uses Z.
A shortest walk cannot visit Z twice. I could cut out the loop.

Cutting at those two fixed jumps also tells me exactly which
three pieces I used. Every pair of ends gives the same two counts.
We can divide the counts of *whole crossings*, even allowing the impalas
to start and finish at different primes, and get

$$
\frac{\#\text{old}}{\#\text{new}} =
\frac{77\,568}{3\,200} = \frac{606}{25}.
$$

## Can we get back before B?

Can you keep another jump at the start? I had to go from A to
$(438,60\,010\,405)$. You have to go to $(443,60\,010\,408)$.
So we part company right there.

Look at my landing $j$ jumps after A. To keep the rest of my walk
you have to reach that same prime $j+8$ jumps after A. We have
already accounted for every jump left to make. Check my landings
in order. Tell me which jump is your first chance to get back and I
can even tell you which prime you are standing on.

| My jump from A | Your jump from A | Where we meet | Old middles | Out of 101 |
| ---: | ---: | --- | ---: | ---: |
| 22 | 30 | $(455,60\,010\,478)$ | 768 | 1 |
| 23 | 31 | $(452,60\,010\,483)$ | 3,072 | 4 |
| 33 | 41 | $(444,60\,010\,529)$ | 36,864 | 48 |
| 34 | 42 | $(442,60\,010\,533)$ | 36,864 | 48 |

The first row consists exactly of walks through $D=(455,60\,010\,478)$.
Every fastest walk on the new drawing visits D. Only one in 101 on
the old one did. Each old walk counts once, however many ways you
can repair it. Changing the departure cannot improve your answer.

## Why did I write down half a jump?

You can get to either of two neighbours of A in exactly 2,667 jumps.
Which one will let you finish in time? Look at the two prices on each
of them, with $60\,010\,000$ subtracted from the heights.

| One jump after A | With Z | Without Z |
|---|---:|---:|
| $(438,405)$ | 2,667 | 2,666.5 |
| $(443,408)$ | 2,666.5 | 2,667 |

Start at zero. On the way to the finish the price can increase by at
most one per jump. To pay 8,415 in 8,415 jumps I have to land on
a 2,667 at jump 2,667. In the second drawing I have to pay 8,423
in 8,423 jumps. Same rule, different answer.

[Half.lean](Half.lean) explains how to get these numbers. Use
ordinary distances from the starting collar. Take all the ways of
walking backwards from an earliest finish, losing one unit each time.
Subtract half a jump where you didn't go. Clip to the interval from
zero to the winning price. If the price could rise by one and a half,
you missed a jump on the way back. Read `rise`, `on_road` and `table`.

We don't have to prove that a particular search program did all this.
We give Lean the prices, doubled so they're integers. On 32,769 rows
[the checker](Book40.lean) looks at the starts, the finishes, the
changes of price and the places where a prime might be missing.
For 518 units we need 519 possible first coordinates. On the last
row we need just one. The same work on the blanks covers the
third drawing, in which we stop at 450. There we need 8,426 jumps.

## Follow the proof

Run `python3 -B formal/corners/eight/complete.py` from the repository
root with Python 3.10 or later, Lean 4.22.0 and a C++17 compiler
supporting 128-bit integers. This checks all three lengths, including
the narrower drawing. Allow several hours for the price tables.
Use `--jobs 2` for two independent batches of rows. To see the
proposed numbers without waiting for the proof, try
`python3 -B formal/corners/eight/run.py --numbers`.

* [Three.lean](Three.lean) puts the three actual walks and the
  three lower bounds side by side. The walks happen to start and
  finish at the same primes. We let you choose yours.

* [`Crossing`](Product.lean#L30) specifies the drawing, departure
  and finish. [`exact_lengths`](Eight.lean#L68) proves the two
  minima. [`forced`](Lower40.lean#L309) puts every fastest walk
  through A and B. [`parting`](Eight.lean#L88) checks the first
  jump after A. [Fork.lean](Fork.lean) explains how both choices
  are equally quick until you ask to go any further.
* [`Inventory`](Inventory.lean#L15) means a complete list without
  duplicates. [`all34` and `all42`](../Counter.lean#L161) count
  the middles. [`same_ends`](Eight.lean#L31) lets us keep the
  outside pieces. [`counts`](Eight.lean#L44) cancels their common
  factor without evaluating it.
* [`Rejoin`](Reunion.lean#L201) asks for identical tails, including
  the place of reunion. [`first_chance`](Eight.lean#L94) proves
  we can also keep the approach to A. [`places`](Eight.lean#L101)
  and [`at_D`](Eight.lean#L106) identify the primes. [`by_middle`](Eight.lean#L116)
  gives the four counts. [`reunions`](Eight.lean#L109) gives their
  proportions over whole crossings.

How does Lean check the last table? [`follows`](Reunion.lean#L143)
checks that from every matching point we can keep every subsequent
old jump. Now count backwards on the [73 old points](../Counter.lean#L109)
between A and B, including A and B. If we can rejoin here, count
every continuation here. Otherwise add the counts at all possible
next landings. [`addition` and `tally`](Reunion.lean#L86) check
these sums and prove that they count each old walk once.

## Three ways to check less

From the repository root, try one of these.

~~~sh
python3 -B paper/evidence/columns/reunion.py
python3 -B formal/corners/counter.py
python3 -B formal/corners/eight/run.py --jobs 2
~~~

The first counts just the middle pieces with Python. The second checks
those lengths and counts in Lean, including the possibility of leaving
the ring. The last checks all three sets of prices and the compulsory
visits, leaving out the walks. Add `--trial` to the last command if you
would like to propose the divisors by trial division instead of sieving.

The [independent count](../../../paper/evidence/columns/fastest.cpp)
prints the 802 and 800 digits for the entire crossing. The Lean result
about the ratio needs neither of those numbers as an input.
