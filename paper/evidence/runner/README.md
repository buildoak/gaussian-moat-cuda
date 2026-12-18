# One jump too many

In [the previous exercise](../bet/) I offered to put you on any prime in the first six units of a ring. Some of you went to considerable trouble to find a good one. I have a whole list of bad ones.

Here are the first two, starting at the one nearest to zero.

![There is no first jump from the red dot. From the green one there is a road all the way to H.](../../figures/runner.svg)

If you ask me to put you on the first one I can come and pick you up in a week. I know exactly where to find you. From the second one there are 86,868 other primes you can visit. A little harder to find you. Unless you tell me you have gone as far as possible.

Open [index.html](index.html) on your computer. You can play offline. You have a jump of six. I have a [road of 1,426 jumps](../../../formal/enclosure/road.csv) from the second prime to H.

**Erase a dot.** Start at the square and try getting to the coloured dot without going by way of the hollow one. I claim there is exactly one place on my road where this is possible. Try a few jumps either side of where I joined two pieces of the road. The numbers always refer to the original road. Number zero is the prime I put you on.

**Race me.** Let's put a circle at 66,297,536 instead of the 66,869,534 we had in the previous exercise. I'll be quite happy if you get to within six of it on the inside. There are three possible finishes. Which one do you want? Look at the last jump. Then try moving the inner circle out by one unit.

**Keep X?** Look for W on the left of the map. I have a little piece of land six units to the left of W that I can prove you will never land on. I can even tell you the divisor. Do I want to keep that square?

**Cheat.** This time it's your turn to make me an offer. You'll be paid in advance for taking me to H. Can you persuade me to pay you 1,426? Try changing the first number. Then change them all.

## Where do I get the answers?

In [Appendix F.9](../../main-appendix/paper.pdf) I have given you the whole plane. The [drawing](../../../formal/enclosure/) proves you cannot do better than H starting from any of 1,028 primes. The map above shows its western part. For [the list of starts](../../../verification/compare-curves/#outside) we used John Tinsman's line, extending the list to radius 66,294,379 and taking out the two primes that actually worked.

[Appendix F.10 and the calculation](../../../formal/enclosure/price/) give the least number of jumps. The experiment with the prices checks every jump on the shorter road. To charge you for taking **any** road I have to check 213,418 pairs. You can try both ways of cheating [in Lean](../../../formal/enclosure/price/Trap.lean).

From the repository root, with Node.js 20 or later, run

~~~sh
node paper/evidence/runner/build.mjs --check
~~~

This rebuilds the page in memory and compares it with the one you have. It tests every single deletion, all twelve races with every winning start, the 113 possible landings about W including W itself, and both attempts to change the bill. Omit `--check` to write the page. The shortest times in the race come from the proof. The program constructs walks of those lengths and checks their coordinates.
