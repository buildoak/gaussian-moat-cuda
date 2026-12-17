# How far outside the farm do I have to go?

Take two primes on the same farm and ask its owner how to get from one to the other. He tells you it can't be done. Ask the farmer next door and you get 720 ways of doing it in 43 jumps.

Open [the experiment](index.html) locally. You can move the limit of the first farmer's search one unit at a time. **From E** shows the whole trip. **Last nine jumps** shows where the impala goes next door. Start with a margin of five. Then try sixteen.

![All shortest walks from E to Z, the last nine jumps and the nearest prime to the fence at seven different distances](../../figures/turn.svg)

The switches change how much of the neighbour's land the farmer gets to inspect. The jump limit always stays at $\sqrt{34}$. Every dot and line on the interactive route belongs to at least one shortest walk in the unrestricted graph. An open circle means the prefixes of these walks cannot get there within the chosen margin. The question about **all** walks takes another argument.

Write the distance from $E$, in jumps, on every prime. On a single jump the number may change by at most one. Since $Z$ has number 43, we have to visit a prime numbered 38. Even the nearest one is 17 units to the left of the fence. This includes all the primes numbered 38 that could never occur on a shortest walk to $Z$.

The actual program works with five units. It asks each farmer to find connections inside the part of the plane he can see. Their two reports together give the answer. See [the arithmetic, including the nine primes counted by neither farmer](../../../verification/source32/turn/).

## A dollar for each jump towards zero

Open the last question. Walk back from Z to E. Now forget the fence and watch the distance from zero. Can we pay just eleven dollars and get away with seventeen units of the neighbour's farm?

Try walks 3 and 562. Switch on the repetitions. The red marks show the jumps that cost us a dollar. [Why more time won't save us any money](../../../verification/source32/turn/#a-dollar-a-jump) is a separate argument about walks of any length.

## Where the dots came from

I borrowed the starting point from [John Tinsman's Table 3](https://doi.org/10.20944/preprints202612.0779.v1). For this question I can put the impala there myself. Nothing in this example needs a path from zero to $E$.

[The data reader](../../figures/turn.mjs) checks the divisors and recomputes all the search levels, keeping every shortest route. The [Python check](../../../verification/source32/turn/replay.py) also verifies primality. [Lean](../../../formal/TileOp/Detour.lean) proves the margin threshold and path counts directly from the coordinates.

From this directory with Node.js, without extra packages, run

~~~sh
node build.mjs --check
~~~

This compares all 720 walks at each of 19 margin settings and checks the bytes of the page. Run `node build.mjs` to regenerate it.
