---
header-includes:
  - '\usepackage{needspace}'
  - '\clubpenalty=10000'
  - '\widowpenalty=10000'
  - '\setlength{\parskip}{2pt plus 1pt}'
---

# 7. Further work

The question I would go back to is what we lose when we throw out the coordinates. We can already answer one question about billions of tiles without keeping them. Can we change the question, or change the scale, and get away with keeping as little?

## 7.1. Larger jump limits

For the full Gaussian-prime graph the next interesting squared jump after 40 is 50 (§4.6). There is an amusing computational consequence. We can carry an origin bound over to nine more jump limits for free. We could waste a great deal of time rediscovering that fact by moving the collars.

How much more work would it take to do the connectivity calculation at 50? At $K=40$ I have 64 entries in the jump table. At 50 I need 80. Or do I?

Colour the lattice like a chessboard. On all the large farms the primes have the same colour (§4.6). How many of the 80 jumps leave us on it? **Forty.** At $K=40$ there are 34. We go up to 74 entries in the original table at 49, acquiring two whole rows and columns in the halo in the process. Yet the short list, in order, is still exactly the one we had at 40.

I would try this first on the tile of Figure 48. At $K=36$ we can cut the 56 entries down to 30. On this tile alone we save $2\,506\times26=65\,156$ attempts, keeping all $4\,850$ edges. We save no successful union. I should like to know what that buys in seconds. Try the same shortcut near zero and you cannot get from $(1,1)$ to $(1,2)$ in any number of jumps (§F.6).

At 50 we must check the storage and arithmetic bounds afresh. The halo now has $271^2$ sites. Adding edges may merge groups. The old capacities for prime records, groups and ports answer three different questions. I would measure all three before choosing between smaller farms and longer reports. Our large scans stop at 40.

## 7.2. Multi-GPU and distributed execution

Suppose I have two GPUs and one copy of the compositor. The first card has finished columns 1 to 99. The other is still working on column zero. How much of this work can I use?

With the present compositor, none of it yet. I need the missing column, the tile identities and the agreed order within each column (§3.5). I would start with a small queue of batches shared between the cards, keeping a limit on how far ahead I let either get. On the September 4090 run it took over 69 seconds just to read and join the reports (Appendix D.1). Buying another card does nothing to this part of the job.

I would time a complete scan on one card and on two, from the same starting point to the last union, including the cost of putting things back in order. For early positives I would also count the reports we produced and never used. Letting the second machine join columns independently would take us back to the original problem. What must it tell the first one about its left edge?

## 7.3. Continuing across bands—and tracking the origin

Say I have run out of money at radius sixty million. Next month I shall be able to afford another million units. Where do I start?

My checkpoint tells me where I stopped and with what inputs. The **handoff** I need in order to continue is the answer to three other questions. Where can I attach another jump? Which of these contacts are connected through the part we have finished? Which marks have their components acquired? I must even keep connections between contacts I have never reached.

For the annulus question the marks refer to the global $\mathrm{geo}_I$ and $\mathrm{geo}_O$. Give a prime its marks when we first admit it. If the first and last bands own their respective collars in full, including any points on a cut, only those bands introduce the marks. A seam by itself earns the impala nothing.

**How thin was the first band?** Take $K=2$ and radii 11 and 19. Stop at radius 12. We have admitted just two primes in the octant, $(0,11)$ and $(4,11)$. Try the eight jumps from each. Neither has a neighbour in the annulus. Can we go home?

$$
(7,10),\ (6,11),\ (7,12),\ (8,13),\ (9,14),\ (10,13),\ (11,14).
$$

These seven primes give a crossing. The first has norm 149. It lies beyond our cut but still within $\sqrt2$ of the inner circle. In fact it is the only other prime in that collar. Had we finished handing out inner marks at 12 we should have missed every crossing.

With individual coordinates a radial guard of width $\lceil\sqrt K\rceil$ suffices. A TileOp port can straddle a cut. We must allow for this overhang, use the same grid and local graphs, agree on who owns the boundary and account for every connection across it. We need to identify the individual port. Neither the name of the tile nor a transient union–find root will do.

**For individual prime contacts we can give the whole rule.** Let $c\ge\sqrt K$ and take a first cut at $r>\sqrt K$. Give the old disk the circle of radius $r$ itself. Keep the primes with $r-c\le |p|\le r$, their partition by connectivity in the disk and the mark of each class. Add the new band $r<|p|\le R$ with every permitted edge having at least one new endpoint. Join the old classes, propagate the marks and keep the result on $R-c\le |p|\le R$.

If $c\ge r$ the guard covers the old disk. In the formal version of the calculation from zero this includes the origin itself. We can omit that one contact after recording the marks on the primes. The origin cannot jump directly into the new band since $r>\sqrt K$.

Why does this suffice? A jump from an old prime $p$ to a new prime $q$ gives $|p|\ge |q|-\sqrt K>r-c$. Every time a walk goes back into the old disk and comes out again, the first and last old vertices are among the ones we kept. Replace this visit by their saved connection. An initial piece from the origin can be replaced by the mark at its last old vertex. Conversely, every saved connection and mark expands to an actual walk in the disk. We obtain precisely the partition and marks we should have found by doing the whole disk again. This works at every subsequent cut, even when the guards overlap. If no contact has the origin mark, a first exit from the disk is impossible.

**Why keep the ones I cannot get to?** Let the impala jump two units. Stop at radius 16. There are four primes in the octant between radii 14 and 16. I can get to $A=(8,13)$. The other three are connected to one another but I cannot get to any of them.

Just outside the cut is $Q=(1,16)$. It has norm 257. How far out do I have to let the impala go in order to get to it?

![A walk from the one marked contact $A$ to $Q$. The four circles show the old contacts. The route comes back through $(4,15)$ and $(2,15)$, which were already connected at the cut. The red point is $(7,18)$. The small open dots are primes outside the calculation.](../figures/seam.svg){width=100%}

To see why we need the red point or one still farther away, start with eight primes in the octant.
$$
(2,13),\ (1,14),\ (2,15),\ (4,15),\ Q,\ (2,17),\ (5,16),\ (5,18).
$$
Try the twelve possible jumps from each. The only ways out of the list are from $(5,18)$ to $(7,18)$ and $(6,19)$. Their norms are 373 and 397. Reversing the jumps gives the same restriction on entering. The route in the picture works at 373. By folding, going outside the octant cannot improve on this answer.

If we give the impala all four contacts for free, we get to $Q$ from $(1,14)$ the moment $Q$ appears. If we throw out the three unmarked contacts, we never get there. Even keeping them and adding just the new edges, having forgotten their old connections, fails. To get out of the little set $Q,(2,17),(1,14),(2,15)$ we need an edge with **both** ends in the old disk. We have to let the impala go out to $\sqrt{373}$ to get to $\sqrt{257}$.[^seam]

In §6.9 we could count all the way to the end after seeding one annulus. To continue from the origin, start with an exact computation near zero. Pass on the origin mark through the saved connections and actual jumps. Starting afresh on every prime in each new inner collar would give us back the annulus question.

When the last origin mark disappears, how far did we get? A port tells me too little. I would save the last live handoff and replay the final band with the extra records of §6.9, keeping the maximum even for components about to disappear. Proving that no connection survives still requires a complete calculation across the cut. And a radial cut can grow with the circumference. Contrast the vertical cut in §4.7.

We tried a small experiment on 9 June. Take a band beginning at $60\,000\,000$ with $K=36$. Compute it in one go with width $8\,192$. Now cut it in half, stop after $4\,096$ units, and pass what survived the cut to the second calculation. Both gave a crossing. What interested me more was that the two final handoffs had the same canonical digest. A single yes or no could have concealed a lost connection.

On 12 June we ran an origin continuation at $K=26$. By the end of chunk 45, at radius $385\,024$, the source was still alive. The time projection was $38\,101$ seconds against a budget of $14\,000$. The run was stopped for that reason.[^continuation] In particular we had observed the death of neither the source nor our need for a faster program.

Tinsman's construction (§6) takes another route. Its adaptive corridors seek paths from a specified source, and its exclusion test addresses the missing upper bound. For the walks of §6.15 we were told where to start looking. For the searches of §6.16 we were told where to stop. A good test of a continuation program would be to give it neither piece of information. How soon would it know it had finished?

## 7.4. Other finite-range connectivity problems

Give me a very large black and white photograph. Pick two black pixels. Can I walk from one to the other on black pixels, moving one square up, down, left or right?

Most of the machinery is ready. Replace the prime generator by a reader of the photograph. Take $K=1$, or $K=2$ if you allow me to take diagonals. The two pixels get the two marks. I am already in trouble with §3.2.4. Both pixels could belong to one little patch of black in the middle of a farm, with no connection to any of its fences. The farmer must be allowed to tell me that we are through.

I would check how many ports an alternating pattern of black and white can demand, and time the whole calculation against a streaming union–find on the same image. I would include reading the photograph.

## 7.5. One more square

Let me finish with a question to one of the farmers.

Take the walk at eighty million and give it the extra jump to $T$ in §6.5. I now have $10\,333$ primes and $10\,332$ jumps. I can tell you which primes it visits, in order. I can prove that every one of them is prime. I can even tell you that in the piece of land I gave the impala there was no shorter crossing.

I give it one more square and its margin. In Figure 58 take just the 177 jumps from $X$ to $Y$. Keep the old walk before $X$ and after $Y$. Same start, same finish. It saves 576 jumps.

What on earth did the farmer in charge of that square put in his report?

Exactly what all the others did. He told us which of his ports were connected and which collars their groups reached. There is nowhere on the form to put 576. To discover the saving we had to go back and look at the primes (Appendix D.4).

From $Y$ we make exactly the same last $1\,425$ jumps. Pick any one of the $1\,426$ primes on this stretch, including $Y$ itself. You have your pick of the 103 primes in our piece of the inner collar. Stay on the land I have given you. Choosing the best start, how few jumps will get you there? Whatever the answer was before I gave you the extra square, subtract 576. For every single one of these primes.

How many of the 157 reports do we have to change?

None.

I find this quite a satisfactory way of describing what we have built. We can give out all the squares on Monday morning. Nobody has to wait for the impala to arrive. By the time we ask whether it can get across, everybody may have forgotten every prime on their land. And we can still give the right answer.

One does have to be a little careful what one asks.

[^continuation]: See `paper/evidence/continuation/` in the accompanying repository for six diagnostic records, including the matched handoff and the reason for stopping. Neither exercise proves the general continuation procedure.

[^seam]: Try `paper/evidence/seam/`. In `Bands.lean`, `continuation` proves the statement for a succession of cuts with individual coordinate contacts. `BandExample.lean` proves the threshold in the whole plane and the three different failures at this cut. The port handoff used in the June experiment has further obligations.
