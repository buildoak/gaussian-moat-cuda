# You can have every byte

At jump limit $\sqrt{40}$ I have taken the ring from 855,000,001 to 855,262,145 and computed every report. I offer you the entire collection. Now tell me whether you can get from $P$ to $Q$ in Figure 53.

![Two isolated primes and the place where one can make a mistake.](../../paper/figures/false-bridge.svg)

Of course you can tell me. You can go and check the coordinates of the primes yourself. Will you let me be a bit more specific about the rules?

You have to answer for the graph **I used**. I may have let the impala land on points of norm 731188657998898037 as well as on the primes. I am quite happy to give you all the letters the second time too.

[Try it.](../../paper/evidence/witness-table/letters/)

## One number

From the repository root with Lean 4.22.0 and Python 3.10 or later, try one of these. The first is included in each of the next two. The last runs all the checks.

~~~sh
python3 -B formal/locations/run.py --one
python3 -B formal/locations/run.py --letters
python3 -B formal/locations/run.py --numbers
python3 -B formal/locations/run.py
~~~

For just the witness table, use `--table`. To keep the generated Lean sources and compiled modules, give `--out` a new directory outside the repository. Add `--sources` to write just the sources. That option stops before running Lean. We use [the same checks](../enclosure/replay.py) on named theorems and their axioms as in Appendix F.9. The [small numerical experiments](../../paper/evidence/witness-table/) need no Lean installation.

In [OneNumber](OneNumber.lean) look at `two_places`. Write down

$$
a=2258+1987i,\qquad b=247500+139883i.
$$

Multiply them. Then do it again with $\bar b$. Interchange the coordinates of the second answer. We get $Z'$ and $Z$ respectively. These are the only two possible locations in our octant.

Why can't you bring me a third pair? Take any answer $w$. The Gaussian prime $a$ divides $w\bar w$ so it divides either $w$ or $\bar w$. Start with that one and divide by $a$. Repeat with $b$. All we have left is a unit. In [Places](Places.lean), `peel` does one division and `enumerate` does the rest. It works for longer lists as well. Completeness leaves open the possibility of duplicates. Before counting, we check for them.

## What did the same mistake do at the other dot?

At $Z$ a wrong answer gives the impala a way of getting from one isolated prime to another. Now move to $Z'=(280\,907\,479,807\,638\,314)$, keeping the norm exactly the same. What would you expect to happen here?

At $Z'$ I have six perfectly good places to land. Five of them can get to one another in a single jump. The sixth is the prime two to the left and four down. Call it A. From A, with the right answer in the sieve, I cannot go anywhere. From any one of the five I can get to **204 primes**, counting the one I started on. How do I know I have them all?

Take the 205 primes and the mistake. Draw a disk of radius $\sqrt{40}$ around each. Put a bit wherever the paper is covered by at least one disk. We have set 6,966 bits. Now, for every bit we set, try the rather generous test $2^{n-1}\equiv1\bmod n$. We have just the original 206 points left. For all the genuine primes the program has to supply Lucas certificates as well.

For the other direction let the program choose the order in which to draw the 204 disks. After the first one I insist that, before drawing any disk, it show me the dot at its centre is already on a set bit. Why does this work?

Read [the answer](Twin.lean) in `singleton` and `true_component`. The two results hold in the whole plane. Read `after_first` to see what happens if we stop after the first strong test. Finally, look at `wrong_word`. Put 2 in slot 70,807. You may put **any** positive words in the other 262,143 places. You still get a component of 206 points. Put 491 back and read `after_second_left` and `after_second_right`.

[The drawing](TwinGrid.lean) and [the walk](TwinWalk.lean) use the same bits. [The generator](twin.py) supplies a list of points, the picture to check, the certificates and a count for each row. Its search starts at $Z'$ and needs no list of pseudoprimes.

![The six neighbours of the other point with the same norm and the group of 204.](../../paper/figures/twin.svg)

## How many answers have I changed?

For the comparison keep every true prime and add **just those two points**. In [PairsLost](PairsLost.lean), `answer` gives the extra pairs in either order and `how_many` counts each pair once. We get one pair at the first dot and 204 at the other. The component arguments work even if we are allowed to go anywhere in the plane. The two extra dots are still just those two dots.

In [Ring](Ring.lean) we cut the drawing back to the octant annulus. We get the same 205 pairs. Furthermore I can take any walk starting in the inner collar and make it on either drawing. I have no need to assume the answer to the large search. The assertion that a crossing exists has the same truth value on both drawings.

Now read `invisible` in [Effect](Effect.lean). The statement that the letters are the same is an equality of functions. You can choose your own tile and the number of the byte you wish to inspect. I don't know either of them when I give you the proof. How can I do this?

## Surely I have renumbered everything?

Yes. Which numbers?

Suppose the first dots of the three groups I want to report have
indices 5, 13 and 20 in my list of occupied sites. I squeeze an extra
dot in just before 13. The three indices are now 5, 14 and 21.
What numbers did I give these groups the first time? 1, 2, 3.
And the second time? 1, 2, 3. So if a face used to say 3, 1, 3
it still says 3, 1, 3.

There is a little bit of work hidden in “the three groups”.

Start an impala at a dot with a mark, or at a dot in a strip. Let
it use the enlarged drawing. If it ever gets to an extra dot, turn
the impala round. We have just found a way from an extra dot to a
mark or a strip. This is precisely what we ruled out. So I can trace
the whole walk on the old drawing. Even the very first dot of the
group, which might be well inside the tile, is still the same dot.

[InkSite](InkSite.lean) does the walk backwards.
[InkRoots](InkRoots.lean) does the renumbering.
[Ink](Ink.lean) follows the numbers all the way into the 256 bytes.
Both drawings use the same result for the earlier storage checks.
The proof uses the mathematical encoder of Appendix A.4.

## What can one lonely dot do?

Try this with a smaller jump. Take $K=2$, radii 317 and 327, and
squares of side 5. Open the letter from column 26, row 59.
There is a 2 at offset 228. The halo is empty.

Give the impala an extra place to stand at $(132,297)$.
Its squared distance from the origin is $105633=3\cdot35211$.
It has nobody to jump to. No strip sees it. Neither circle sees it.

Open the letter again. At offset 228 there is a 0.

[InkEmpty](InkEmpty.lean) checks all 64 positions in that halo.
It proves that this one bit is the entire difference across all
the letters. This is why, in the large example, I bothered to
find an old neighbour for each new dot.

## May I change the size of the farm?

Put $P$ and $Q$ on the strips of the same tile, with $Z$ in its halo but on none of its strips. Keep a margin of six and the grid anchored at zero. Don't try all the side lengths. Try all the possible positions of the **top right corner**. If $P$ is at the top and $Q$ on the right you have only 25 corners to think about. Both coordinates must be multiples of the side. [TwentyFour](TwentyFour.lean) rules out all the other arrangements.

At side 24 the impala can join two different ports without our having moved a single port. At $Z'$ the two primes to look for are on the **same** strip, ten units apart. In [ChangedPorts](ChangedPorts.lean), read `all_ports` and `other_ports`. The extra landing is off that strip. Can you see why I need to look at a second partition?

[SmallFarm](SmallFarm.lean) checks the space in the letter for every possible arrangement of dots in this smaller halo. [TwoLetters](TwoLetters.lean) proves that exactly two letters in the entire grid have changed if the earlier storage checks pass. The theorem `which` even lets you choose where the earlier checks fail.

## Whose number was 6?

Read the first letter at side 24 again.

![In the smaller farm two strips carry the new connection. Two other entries in the letter change as well.](../../paper/evidence/witness-table/letters/letter.svg)

The third ports at the top and right are the ones we meant to join. We can already see it in the numbers at addresses 7 and 14. What happened at addresses 5 and 11?

Look at the little triangle at the top left. You meet it on both strips. We used to call this group 6. It still has three primes and three jumps. We now call it 5. There isn't a sixth name left in the letter.

In [ReadSeven](ReadSeven.lean), `seven_and_fourteen`, `renumbered` and `same_singleton` locate the ports in question. We check all four letters, including the padding. For the two small farms we can go back to the beginning. [FarmSieve](FarmSieve.lean) gives the counts of 104 and 106 candidates. `replay` and `change_word` connect both rounds of the test on these farms to the supplied table and to the alternative with the one word changed.

## Will 206 do?

Take the Gaussian prime $(0,103)$. On the imaginary axis we test
the number 103 itself. It sends us to word 233,033 of the table,
counting from zero. It says 111. We keep the prime.

May I replace 111 with 206? Certainly. The device sees a number
at least as large as 103, divides by 103, gets remainder zero
and accepts it immediately. So let me put zero there instead.

Goodbye prime.

Zero is **less** than 103. We skip that piece of code. We raise zero
to an odd positive power. How many times would you like me to square
it before we get a minus one?

[Table.lean](Table.lean) gives both hypothetical edits in `one_word`.
The headers themselves stay as they were. In [WordZero.lean](WordZero.lean)
the proof of `keep_iff` gives the exact condition on a tested prime.
Look at just the word it selects. It has to be positive.

What about all 262,144 words? [The generator](words.py) checks the two
headers and their digest. It writes out pages of 1,024 words, reads them
back in the order of the lookup tree and compares every word. For the
proof in Lean take a page and OR it with a copy shifted right one bit.
Repeat with the result at distances 2, 4 and 8. Read the low bit of
each word. How far away could it have come from?
[WordBits.lean](WordBits.lean) gives the answer. Fifteen places at most.

This gives us `positive` and `keeps_primes` in [Table.lean](Table.lean).
In `at_Z` try the norm in Figure 53. Out comes 491. The proof checks
the table we wrote down. We still have to get those bytes onto the GPU.

## What did the list buy me?

Nothing so far. For the rest of Appendix C.2 take [these 1,595 rows](../../paper/evidence/witness-table/k40-factors.txt). For each row [the generator](make.py) proposes a factorisation with prime certificates. [Screen](Screen.lean) and [Rows](Rows.lean) check the numbers, the interval and the two strong tests. The headers are read by ordinary code. The generated Lean terms contain the actual words. The theorems about the sieve use correct roots, for which `referenceInput` gives one choice.

In [Count](Count.lean), `counted` gives us 282 integers with no representation, 1,304 with two each and nine with four each. All 2,644 sites get through the first round. None passes the second. Under the edit in `one_edit`, exactly two get through. Recognise them?

The proofs do not say the short list contains all the relevant composites. The [long enumeration](../../paper/evidence/witness-table/#where-did-the-1595-come-from) and its completeness are separate matters. The proof of equal letters needed neither list. Neither proof is a check of code generation or of memory on a particular device.
