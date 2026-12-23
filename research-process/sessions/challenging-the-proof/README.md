# Four primes the collector never sees

This came up in an editorial review. By then we had a proof and a draft. What we lacked was a good reason for a reader to care about one of the hypotheses.

**Author · 2026-12-22 · excerpt**

> "What exactly survives a tile calculation?" - elaborate more here? what is proposed fix? why appendix?

**Assistant · 2026-12-22 · excerpt**

> ### A much better teaching example
>
> I've just found and independently verified this little configuration.
>
> Take \(K=4\), tile side 16, inner radius 131 and outer radius 140.
>
> There are 129 Gaussian primes in our octant, forming 46 connected components. Exactly one component crosses the annulus.
>
> Here is the entire component.
>
> ```text
>              (5,138) ●   Outer collar
>                      │
>              (5,136) ●
>                      │
>              (5,134) ●
>                      │
>              (5,132) ●   Inner collar
> ```
>
> All four primes lie comfortably inside the same tile, whose lower-left corner is \((0,128)\).
>
> **None of them has a port.**
>
> The ordinary compositor would miss the only crossing in the entire annulus if we simply removed our width requirement.
>
> Now move the outer circle to 160.
>
> The same four primes still constitute an isolated component. They still meet the inner collar. They still have no ports. They no longer cross.
>
> We may safely ignore them when looking for crossings. But if we want to count the primes reachable from the inner collar, we owe the reader four primes.
>
> I checked both annuli by direct enumeration using two different connectivity calculations.

## Try both widths

From the repository root run

```sh
python3 -B paper/diagrams/portless.py
```

At outer radius 140 the example violates the width condition. That makes the four primes a counterexample to dropping the condition. At 160 the same component no longer reaches the outer collar. A crossing test may forget it. A census that forgets it returns 45 instead of 49.

See [Lemma 8 and its example](../../../paper/editions/04-correctness.md). The script can check this example by direct search. The proof tells us what happens in every permitted geometry.

[Verbatim text in JSON](dialogue.json) · [Editorial notes](notes.md) · [More episodes](../../README.md)
