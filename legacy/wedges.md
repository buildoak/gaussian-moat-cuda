# Where do we restart the walk?

[History](README.md) · March 2026

Draw a circle through the farthest prime we have visited. Are all the other primes inside it reachable too?

A tempting shortcut was to say yes at every restart. A prime inside the circle may be in a completely different component.

## One stream, several wedges

`e82b311` added streaming to `solver/src/gprf_reader.rs`. The sieve could write a batch while Rust read a previous one. In `00d2be3` the sieve output was sorted before streaming. To forget an old prime safely we must know that every future neighbour is out of range. An out-of-order prime could arrive after we threw away its only connection.

A small but important change came before splitting the search. The neighbour list in `solver/src/band.rs` once had room for 72 entries. A small vector can grow beyond its inline capacity, so multiplying nine cells by eight inline slots did not establish a maximum. `c3b56b5` replaced the fixed array with a list that could grow too.

`6f69966` split long runs into chunks. At `b073588`, `solver/src/prime_router.rs` routes primes into overlapping angular wedges, `angular.rs` feeds the processors and `band.rs` handles the moving frontier. A component in another wedge can become important much later, when we finally join it to our own. Follow `d956873` into `solver/src/stitcher.rs` for the correction to the contributions of those wedges.

## Look for two different starts

```sh
rev=$(python3 legacy/resolve.py b073588) &&
git show "$rev:solver/src/band.rs" | grep 'pub fn set_resume_farthest_norm'
rev=$(python3 legacy/resolve.py d6bbdd1) &&
git show "$rev:solver/src/band.rs" | grep -E 'prime.norm <= self.boundary_norm|fn test_ub_(seed|sweep)'
```

The first line should ask for `norm`, `a` and `b`. The second lookup should find a closed inequality and two tests, `test_ub_seed_phase_connects_band` and `test_ub_sweep_phase_organic_only`.

**To extend a walk**, the repair at `b073588` seeds an actual farthest point. New connections have to pass the distance test. That lets us exhibit a continuation from a known point. If the continuation fails, another branch of the old walk could still go farther.

**To put a ceiling on a walk**, we can deliberately help the impala. The old upper-bound code joined points even beyond the chosen boundary. `634c0f1` removed that shortcut. `d6bbdd1` joined the supplied seed points up to the boundary and required ordinary jumps beyond it. If even the enlarged starting set cannot get out, neither can a subset. A success in this easier problem leaves the actual starting point to be justified.

The two tests show the intended split. Neither proves the wedge implementation preserved every possible route. [Later band experiments](continuation.md) would carry the connections among many surviving contacts.

[Next · Give one rectangle to each worker](rectangles.md)
