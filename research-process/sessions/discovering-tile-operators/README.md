# What if we compare the groups themselves?

A detector returns one bit. Two programs that both say *yes* might still disagree about which primes can reach one another. In April we were trying to decide what our proof ought to say. UF below means union–find, the data structure we used to keep track of groups.

**Author · 2026-04-14 · full message**

> SO my reading would be; (1) we have UF over all of the SELECTED lattice points; (2) we have tile operator; (3) applying tile operator over the graph has to yield same result for the UF verdict applied to the ports on the outer / inner edges of the graph;;;;  in the same collar logic we have in main campaign

An exchange about the single crossing verdict intervenes here.

**Author · 2026-04-14 · full message**

> I would not though focus on spanning / moat ONLY - I would rather maybe proove that UF over tiles is identical to UF over raw objects group wise - can we prove it?

**Assistant · 2026-04-14 · excerpt**

> Yes. It's provable and it's the right theorem — stronger, cleaner, and the spanning verdict falls out as a corollary.
>
> **Theorem:** For any two selected points p, q in S: p and q are in the same component under the tiled pipeline iff they are in the same component under direct UF.

## Try the stronger question

Take four points in a square, two of them at the boundary and connected. Join the two interior points to one another, with no other edges between the four points. Now erase the interior edge. The same two points are still connected at the boundary. Did the whole partition survive?

There is a distinction hidden in the word *pipeline*. During the local calculation we can ask which group contains each point. Once we have sent the crossing report, a group without a port can disappear completely. The report can preserve exactly what we need for the crossing while losing the answer to a question about two interior points. The April answer above was a proposed theorem. It needs a specification of the objects retained and what counts as a shared connection.

Read [§4](../../../paper/editions/04-correctness.md) for the hypotheses and the actual result. Then try [four primes with no port](../challenging-the-proof/).

[Verbatim text in JSON](dialogue.json) · [Editorial notes](notes.md) · [More episodes](../../README.md)
