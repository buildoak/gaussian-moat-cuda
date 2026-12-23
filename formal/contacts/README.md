# Take away the lattice

Which part of the argument depended on the vertices being Gaussian primes?

Take an undirected graph. Colour some vertices red and some blue. We want to know whether we can walk from a red vertex to a blue one. Give a piece of the graph to each job. Every vertex and every edge must occur in at least one piece. An edge in a piece must be a genuine edge with both ends in that piece.

## What does each job have to report?

Call a vertex a *contact* if it occurs in two or more pieces. Give it the same name everywhere. Inside a piece find the connected components.

* For a component with contacts, list its contacts and say which colours it meets.
* A component without contacts can be discarded as soon as we have checked whether it contains both colours. If it does, report success.

Why do we need the last sentence? Put just two vertices, one red and one blue, in a job of their own. Insert the edge between them. Every list of contacts is still empty. The answer has changed.

In [Contacts.lean](Contacts.lean), `Cover.correct` proves that these reports suffice. Follow an actual path. Each time we change pieces we do so at a contact. In the reverse direction, a reported connection between contacts gives us a path in its piece. The two marks supply the ends of the walk. The theorem `one_piece` checks the two-vertex example. No geometry or bound on the number of pieces is used.

This is the special case of [Lemma 17 in §4.10](../../paper/editions/04-correctness.md) where each shared vertex is a port on its own and has the same name everywhere. The paper also proves the case where only neighbouring jobs agree on their interfaces and each port can contain many vertices.

## What if the edges conduct electricity?

Give the terminals voltages one and zero. In a finite linear network with positive conductances and no internal sources, can we tell from the same reports whether the effective conductance is positive?

[Network.lean](Network.lean) takes a solution of Kirchhoff’s equations as input. Write the conductances as $w/C$ and the voltages as $u/D$, with positive common denominators. This deals exactly with finite rational data. `Solution.law` tests conservation against every integer function vanishing on the terminals. The current is represented by its numerator and the positive denominator $CD$.

The product of current and voltage difference equals the sum of the powers dissipated on the edges. On a path from voltage one to voltage zero at least one of the drops is nonzero. Without such a path the set reachable from the first terminal has no edge to its complement. Summing the conservation equations on that side gives zero net current.

The proof assumes a solution. It also shows that two solutions at the given scales yield the same terminal current, even when an isolated component has undetermined potential.

[Boundary.lean](Boundary.lean) joins the two arguments. Theorem `sign_from_contacts` reads the sign from the reports. Theorems `same_edges` and `larger_current` show what happens when we double all the conductances. The graph and the terminal sets stay the same. If there is a connection the current is strictly larger. No algorithm receiving only these reports can recover its magnitude.

## Check the contact argument and §7.6

With Lean 4.22.0 and Python 3.10 or later, run the following from the repository root.

```sh
python3 -B formal/contacts/replay.py --verbose
```

This rebuilds [the graph definitions](../TileOp/Basic.lean) and the three files above in a fresh directory and checks the axioms of every declaration. It does not load the prime calculations. The application is a finite network statement. A continuum model, its discretisation and the cost of evaluating a boundary response require separate arguments.
