# Gaussian Moat Solver -- Public Inventory

This file is the public-facing map of the repository.

It is intentionally blunt: this repo is an active research artifact, not a polished product and not a finished `sqrt(36)` reproduction. The point is to keep the working line, the failed branches, and the archaeology visible without leaking private workflow details.

## What This Repo Is

- A Rust-first attempt to reproduce Tsuchimura's `sqrt(36)` Gaussian moat result.
- A compact active solver in `src/`.
- A deliberately preserved `_archive/` of earlier Rust, Python, and TUI-integrated attempts.
- A research log in code form, with some rough edges left visible on purpose.

## Current Status

- `sqrt(20)` is validated against known results.
- `sqrt(26)` was reproduced on earlier implementations and informs the active design.
- The active solver is aimed at the `sqrt(36)` upper-bound path, but a full successful `sqrt(36)` run is not yet claimed here.
- The archive contains both successful optimizations and dead ends. It is part of the value of the repo.

## Active Code

### Root

| File | Purpose |
|---|---|
| `Cargo.toml` | crate metadata and dependency set |
| `SPEC.md` | live research spec for the active Rust solver |
| `README.md` | public framing and usage notes |
| `LICENSE` | repository licensing surface |

### `src/`

| File | What It Does |
|---|---|
| `main.rs` | CLI entry point |
| `lib.rs` | module exports |
| `sieve.rs` | segmented prime stream and sieve logic |
| `band.rs` | band-region processor, spatial index, Bloom, eviction |
| `union_find.rs` | disjoint-set structure |
| `offsets.rs` | neighbor offset generation |
| `runner.rs` | lower-bound and upper-bound probe orchestration |
| `strip_runner.rs` | strip-based execution path |

## Archive Map

### `_archive/gaussian-moat-python/`

Python prototype used to surface bottlenecks quickly and compare implementation shapes.

### `_archive/gaussian-moat-solver/`

Intermediate Rust solver with the richest set of algorithm experiments and variant runners.

### `_archive/tui-gaussian-moat/`

Original TUI-integrated solver line, including `optimized/` and `optimized-v2/` branches.

## What Is Intentionally Left Messy

- abandoned or superseded implementations
- benchmark tables tied to one machine
- design notes that show mid-thought correction
- multiple competing approaches preserved side by side

This repo should feel like honest research, not like a product site.

## Third-Party Material

The archive includes vendored upstream reference code under:

- `_archive/tui-gaussian-moat/vendor/gaussian-integer-sieve/`

That material retains its upstream license and attribution. See the vendored `LICENSE.md` and `README.md` in that directory.

## Main Open Risks

- `sqrt(36)` is still the live frontier here, not a finished claim.
- Upper-bound logic exists, but scale validation remains incomplete.
- Performance and memory behavior at larger radii still need careful benchmarking.
- The archive is large and intentionally uneven.

## Practical Reading Order

1. `README.md`
2. `SPEC.md`
3. `src/`
4. `_archive/` if you want the archaeology
