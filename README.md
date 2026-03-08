# gaussian-moat-solver-final

Experimental Rust code for the Gaussian moat problem.

This repository is not a polished theorem-proving package and not a finished `sqrt(36)` victory lap. It is the active working line plus the research archaeology that led to it: the current solver in `src/`, earlier Rust and Python attempts in `_archive/`, and a live spec that still shows its thinking.

## What It Is Trying To Do

The immediate target is to reproduce the known `sqrt(36)` Gaussian moat result associated with Tsuchimura's 2004/2005 computation, then push beyond it if the implementation and compute budget justify that.

## What Is Actually Validated Here

- known small checkpoints
- `sqrt(20)` on the active line
- earlier `sqrt(26)` reproductions that informed the current architecture

What is **not** claimed here:

- a completed `sqrt(36)` reproduction on the active line
- a clean public library API
- a polished historical narrative

## Repository Shape

- `src/` - active Rust solver
- `SPEC.md` - live design / execution spec
- `INVENTORY.md` - public inventory of the repo
- `_archive/` - earlier branches, experiments, prototypes, and references

## Third-Party Material

The archive contains vendored upstream reference code in `_archive/tui-gaussian-moat/vendor/gaussian-integer-sieve/`. That code is not original to this repository and keeps its upstream license and attribution.

## License

This repository is currently released under the terms in `LICENSE`.

