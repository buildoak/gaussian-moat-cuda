# Four primes the collector never sees

This came up in an editorial review. By then we had a proof and a draft. What we lacked was a good reason for a reader to care about one of the hypotheses.

<!-- quote -->

<!-- quote -->

## Try both widths

From the repository root run

```sh
python3 -B paper/diagrams/portless.py
```

At outer radius 140 the example violates the width condition. That makes the four primes a counterexample to dropping the condition. At 160 the same component no longer reaches the outer collar. A crossing test may forget it. A census that forgets it returns 45 instead of 49.

See [Lemma 8 and its example](../../../paper/editions/04-correctness.md). The script can check this example by direct search. The proof tells us what happens in every permitted geometry.
