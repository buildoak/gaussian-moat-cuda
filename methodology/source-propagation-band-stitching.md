# Source-Origin Propagation Band Stitching

This note defines the source/origin overlay for lower-bound work. It does not
define the whole LB campaign.

The default prolonged LB campaign should stay lighter than this overlay:

```text
CUDA band evidence
-> checkpoint/restart
-> band-to-band continuation
-> harvest/replay ledger
-> targeted refinement near the interesting transition
```

That base mode uses the existing TileOp/CUDA band machinery and current
static-annulus verdicts. It does not need source bits, terminal inventories, or
source-death certificates unless the declared task is `source-origin` or a
claim-grade `proof-refinement`.

This source/origin overlay uses the same TileOp and band machinery as the local
connectivity engine, then adds an explicit handoff object for certified
source/origin reachability across bands. The sidecar does not change the
existing TileOp layout, CUDA kernels, current campaign CLIs, current
compositors, or current static-annulus verdicts.

## Mental Model

Think in three layers:

```text
Layer 0: static-annulus CUDA detector
  local TileOp/CUDA evidence for ANY-SPAN or ANY-SHELL-MOAT

Layer 1: resumable band workbench
  checkpoint, restart, harvest, replay, and stitch detector bands with low
  overhead

Layer 2: source/origin overlay
  carry certified source reachability through exact frontier handoff only when
  the task asks for source survival, death, refinement, or certificates
```

Layer 0 and Layer 1 are valid LB campaign work without source propagation. They
must be reported as detector or workbench evidence, not source/origin evidence.

For Layer 1, "continuation" is not a claim that a process can restart at the
next radius. A restart ledger is only operational state. The mathematical
continuation object is a compact detector handoff across the shared seam:

```text
D_i = seam/carry ports + component_partition + reach_flags_per_component
```

The invariant is:

```text
geo_O(band N-1) == geo_I(band N)
```

under the same grid, TileOp oracle, port identity scheme, support envelope,
schedule digest, and boundary ownership rules. That equality means the outgoing
cut of the previous band and incoming cut of the next band name the same
geometric seam. The handoff then carries only the equivalence relation over the
ports/atoms that can still affect future connectivity, plus per-component
detector flags such as `INNER_REACHED` and `OUTER_REACHED`.

The handoff must not be a full tile inventory. A tile is too coarse: one tile
can contain several disconnected local components. The minimal exact primitive
is a boundary/carry port atom, or equivalently a stable `(tile_id, local_port_id)`
record. A memory-efficient production layout may store:

```text
TileRecord(tile_id, first_port_record, port_count)
PortRecord(local_port_id, component_id)
ComponentRecord(reach_flags)
```

This is the simple Layer 1 shape: compact seam state compounded into the next
band's DSU, not a heavyweight campaign database.

Layer 2 begins only when a certified source enters the run. From that point on,
the only live mathematical state after a cut is:

```text
H_i = carry_atoms + component_partition + source_bit_per_component
```

The intuition is simple:

- carry every frontier atom that can still affect future connectivity;
- preserve how those frontier atoms are already connected through the processed
  prefix;
- mark which frontier components are certified-source connected;
- discard historical inventory from the hot path;
- collect proof-tier inventory or path evidence only around the last-live /
  first-dead region or when a certificate requires it.

Two mistakes break the model:

- treating geometric `geo_I` contact as source reachability after the first
  band;
- dropping neutral carry because it is not source-marked yet.

Neutral carry is load-bearing because it can weld into the source component in
a later band. Source bits are load-bearing because treating all carry as source
invents reachability. The partition is load-bearing because future bands need
the exact prefix connectivity, not just a boolean verdict.

## Problem

The current production campaign answers a static-annulus question:

```text
Does any component connect geo_I to geo_O inside this annulus?
```

That is `ANY-SPAN` or `ANY-SHELL-MOAT` evidence. It is not source/origin
evidence, because a component can touch the geometric inner boundary without
being connected to the origin through all previously processed bands.

The source-propagation sidecar answers a different, optional question:

```text
Does the certified source component survive from the processed prefix into the
next band, and if it dies, what source-connected inventory died with it?
```

Use this question only when the campaign mode requires source/origin semantics.
For static-annulus rows, high-K scout rows, and ordinary resumable CUDA band
runs, the absence of source propagation is not a gap in the hot path.

## Terms

`RESUMABLE_BAND_CHECKPOINT` is operational state for restarting or replaying a
plain CUDA band campaign. It binds geometry, build/oracle identity, command,
profile/sample/cert artifacts, and harvest status. It is not a source handoff
and does not carry `source_bit_per_component`.

`DETECTOR_BAND_HANDOFF` is the Layer 1 mathematical continuation state for a
plain static-annulus detector campaign. It binds the shared seam
`geo_O(N-1) == geo_I(N)`, the TileOp/grid/oracle/support identities, and the
compact carry-port component partition. Its per-component flags record detector
reachability, not source reachability:

```text
D_i = (carry_ports, component_partition, reach_flags_per_component)
```

For a static annulus, the minimal flags are `INNER_REACHED` and
`OUTER_REACHED`. If any component has both, the stitched campaign has observed
an `ANY-SPAN`. If the final band completes without such a component, the row is
static-annulus `ANY-SHELL-MOAT` evidence subject to the ordinary campaign gates.
These flags refer to the global annulus. The detector convention below requires
the first and last bands to contain their entire respective global collars,
including any endpoints assigned by the seam ownership rule. With this
schedule only the first band may create
`INNER_REACHED` from the global `geo_I`, and only the final band may create
`OUTER_REACHED` from the global `geo_O`. Interior band cuts are seam geometry,
not detector reach events. Incoming reach in an interior band comes from
`D_{i-1}` only.

`RESUMABLE_BAND_CHECKPOINT` may reference a `DETECTOR_BAND_HANDOFF` by path and
hash, but it must not pretend to be the handoff. Restarting the process without
the handoff resumes only operations, not mathematics.

For production execution the detector handoff is a deterministic binary
`DETECTOR_BAND_HANDOFF_V1` blob, not a text dump or host-layout struct. The
checkpoint references the blob path, SHA-256, schema, and byte count. On
resume, the checkpoint is the authority: the runner loads exactly the referenced
blob and rejects if it is missing, stale, malformed, wrong-context, or hash
mismatched. It must not scan for the newest handoff or continue from schedule
position alone.

The default hot path keeps at most one durable live detector handoff per run.
Older handoffs are debug/proof-tier history only when explicitly requested.
Temporary files and stale blobs are cleanup state, not mathematical state, and
cleanup must never delete the blob referenced by the current checkpoint.

`CERTIFIED_SEED` is an atom that may be marked source-connected before a band is
processed. A seed is valid only when a prior proof, origin-prefix witness, or
explicit test fixture establishes its connection to the source. Geometric
membership in `geo_I` is not a certified seed by itself.

`SOURCE_CARRY` is the separator state emitted after processing a band:

```text
H_i = (carry_atoms, component_partition, source_bit_per_component)
```

`carry_atoms` are the atoms in the final radial guard window of width
`ceil(sqrt(K))`. `component_partition` records which carry atoms are already
connected through the processed prefix. `source_bit_per_component` marks which
carry components are connected to the certified source.

`component_inventory` is not part of `H_i`. It is optional terminal/proof-tier
payload used to report or certify retired source components after non-carry
atoms are compacted away.

`SOURCE_TERMINAL` is the diagnostic state reached when a processed band had a
source-connected component but no source-connected carry component remains at
the outer guard. The terminal event is separate from terminal proof payload. A
runner may report the event with compact summaries, but a certificate-grade
terminal inventory must cover the complete retired source-connected coordinate
component, not merely the final carry atoms.

`SOURCE_DEAD_CERT` is a claim-grade certificate. It requires a positive
coordinate Gaussian-prime source path to the claimed endpoint, a negative final
guard proving no legal continuation survives, bound BZ/schedule evidence,
artifact hashes, and a verifier-accepted terminal inventory summary. For very
large components, the inventory may be accepted through a claim-grade digest
accumulator instead of a literal JSON listing, but the accumulator must
explicitly identify itself as claim-grade evidence. A `SOURCE_TERMINAL`
diagnostic is necessary evidence for such a certificate but is not sufficient
by itself.

## Lemma 1: Local TileOp Equivalence

Within one radial band, the sidecar treats the existing TileOp machinery as the
local connectivity oracle. For a fixed `K`, radius interval, grid, and TileOp
configuration, the local graph atoms and edges are a CPU-side representation of
the same local connectivity relation used by the campaign machinery.

The sidecar may add source labels and separator bookkeeping around that graph,
but it must not reinterpret static-annulus verdicts as source claims. Local
TileOp equivalence is a local graph equivalence only.

Conversely, ordinary static-annulus or resumable-band campaigns do not inherit
the source overlay merely because they use the same TileOp oracle. They remain
plain detector campaigns unless their declared mode imports a certified source
and emits source handoffs.

## Lemma 2: Separator-State Sufficiency

For future bands, the processed prefix can affect connectivity only through
atoms within distance `sqrt(K)` of the next band. Therefore a carry window of
width `ceil(sqrt(K))` is sufficient: any future edge from an already processed
atom to an unprocessed atom must touch a carry atom.

The handoff must contain all carry atoms, not only source carry atoms. It must
also contain the partition of carry atoms and one source bit per partition
component:

```text
H_i = carry_atoms + component_partition + source_bit_per_component
```

Carrying only source atoms can lose later merges through non-source carry.
Carrying all carry atoms as source can invent reachability. Carrying the full
partition plus source bits preserves exactly what the prefix proved.

Diagnostic or certificate implementations may also carry `component_inventory`
outside the live handoff so terminal death can report the retired source
component after non-carry atoms have been compacted.

For coordinate atoms the carry predicate is the literal final guard
`[R - ceil(sqrt(K)), R]`. TileOp port atoms are abstract tile-support atoms,
not point primes. Their stable identity is the TileOp `(tile, face, ordinal)`.
Their carry predicate must be a bounded support predicate, not an unbounded
norm exception:

```text
port_support(tile, face, ordinal) intersects the next-band overlap window
and is within the accepted TileOp schedule/support envelope.
```

The support envelope must be bound by `K`, the tile grid, the cut radius, the
band schedule, and the exact TileOp oracle identity. Within that envelope, a
port support may overshoot the current band's `R` when the same tile/port is
needed to overlap the next independently tiled band. This preserves stable port
identity across independently built bands without weakening coordinate-source
terminal death.

For the Layer 1 detector handoff, replace `source_bit_per_component` with
detector reach flags. The sufficiency argument is the same: the prefix can
influence the suffix only through the carry ports/atoms at the cut, and only the
partition plus accumulated flags must survive compaction.

## Lemma 3: No-Rewire

When the next band is processed, the incoming separator components may be wired
only according to `component_partition`. The next band may connect to those
carry atoms through real local edges, but it may not reassign source status from
geometric boundary flags or transient component IDs.

This prevents two false moves:

- false weld: merging components merely because they touch the same geometric
  side of a band;
- false source: treating every inner-boundary atom as source-connected after
  the first band.

Source reachability is data carried by `source_bit_per_component`, not a
property inferred from `geo_I` in later bands.

## Lemma 4: Composed-Band Equivalence

If every band emits an exact separator state and the next band imports it
without rewiring, then processing a sequence of stitched bands produces the same
separator state as processing the same atoms and edges as one big band, provided
the stitched run and the one-big-band comparison use:

- the same stable atom universe;
- the same accepted local edge universe;
- the same cut ownership for atoms on shared boundaries;
- complete bridge coverage for cross-cut edges;
- identical oracle, BZ/schedule, overflow, and TileOp support-envelope
  identities;
- deterministic canonicalization of carry atoms, partitions, and source bits.

The acceptance comparison is separator equality:

```text
canonical(carry_atoms, component_partition, source_bit_per_component)
```

It is not enough to compare only final `SPANNING`, `MOAT`, or "has source"
booleans. The fixtures must compare the carry partition and source bits, because
those are the state that future bands consume. Tests may compare terminal
inventory payloads as extra proof-tier evidence, but inventory equality is not
part of live handoff equality.

For Layer 1 detector stitching, the same equivalence gate compares:

```text
canonical(carry_ports, component_partition, reach_flags_per_component)
```

The restart test is not "checkpoint bytes match." The restart test is:

```text
stitched/resumed detector handoff and verdict
==
uninterrupted detector handoff and verdict
```

under the same band schedule and oracle identities.

Equivalence fixtures must also control boundary seeding. A one-band comparison
sees the global inner and outer boundaries at once. The detector schedule
above seeds global inner only in the first band and global outer only in the
last band. An interior cut never confers a global flag by itself. Otherwise
a component spanning one interior sub-annulus can be mistaken for a global
`ANY-SPAN`.

For arbitrary cuts in the mathematical coordinate model, assign each prime
its global collar marks when it first enters the calculation. For example,
at $K=2$ the annulus from radius 11 to 19 admits a crossing beginning at
$(7,10)$. Its radius is greater than 12. Cutting at 12 and admitting only
first-band starts misses every crossing (paper §7.3). Such a cut is outside
the detector schedule above. This rule for geometric marks never reseeds
the origin flag.

## Lemma 5: Terminal Guard And Death Logic

After a band ending at radius `R`, a source component is dead only when no
source-connected component intersects the final carry window
`[R - ceil(sqrt(K)), R]`. If there is no such source carry component, no future
prime outside radius `R` can be adjacent to the retired source component,
because every allowed edge has length at most `sqrt(K)`.

For TileOp-port continuation, "intersects the final carry window" is evaluated
through the abstract support rule above: a source-connected TileOp port with
stable tile support beyond `R` is still live evidence for the next band, not
proof of terminal death. Treating such an overhanging port as dead would create
a false terminal certificate at a band boundary.

For a coordinate-prefix to TileOp-port continuation, every legal next-band
Gaussian-prime candidate for every source-relevant coordinate carry atom must
be classified. An unbridged coordinate carry atom needs one more distinction:

- if there is no legal next-band Gaussian-prime candidate within distance
  `sqrt(K)`, the atom has no continuation into that band;
- if a legal next-band candidate exists and its local component has no encoded
  TileOp face ports, the candidate is a dead-end attachment inside the next
  band; it cannot carry source reachability farther, but claim-grade inventory
  must still account for it;
- if a legal next-band candidate exists and the bridge failure is not such a
  dead-end component, the continuation is unsafe for a source-death claim.

Thus a claim-grade continuation cannot require "all coordinate carry atoms must
bridge." That is too strong. It must require that every source-relevant carry
atom either bridges into the next local graph, is proven to have no legal
next-band candidate, or is proven to have only dead-end candidates. "Source
relevant" must be evaluated after closure under the first-band local edges and
incoming partition, or conservatively checked for all incoming coordinate carry
atoms, because neutral carry can weld to source inside the band. Any unbridged
source-relevant atom with an unsafe candidate is a stop condition for
`SOURCE_DEAD_CERT`.

The TileOp-port diagnostic runner reports this distinction explicitly:

```text
source_bridged_coordinate_carry_atoms
source_unbridged_without_next_band_candidates
source_unbridged_with_next_band_candidates
source_unbridged_dead_end_candidate_atoms
source_unbridged_unsafe_candidate_atoms
source_bridge_rejected_candidate_atoms
```

For a source-death certificate,
`source_unbridged_unsafe_candidate_atoms` must be zero after this closure-aware
classification. Non-source unbridged carry atoms still matter for composed-band
equivalence; they can be ignored for source death only after they are proven not
to become source-relevant in the local closure being certified.

## Lemma 6: Last-Band Transfer Sufficiency

For diagnostic lower-bound refinement, a dead progress row is not sufficient,
but all earlier band artifacts are not mathematically necessary. Let `H_L` be
the exact live separator at the inner cut of the first dead band, including all
source and neutral carry atoms, the full carry partition, and source bits. Let
`T_D` be a source-free transfer summary for the dead band `[R_L, R_D]`.

This lemma applies only to source-survival, source-death, or certificate
refinement modes. It is not the ordinary restart contract for plain
static-annulus band campaigns.

`T_D` must bind:

```text
K, R_L, R_D, carry width, schedule/oracle identity, overflow status,
inner boundary atoms or ports, outer continuation atoms or ports,
the local boundary partition induced by accepted local edges and bridges,
and per boundary-reachable local component coordinate max summaries.
```

Then `H_L + T_D` is enough to identify which boundary-reachable local
components in the dead band are source-connected and to locate the furthest
coordinate Gaussian-prime candidate inside those components. The algorithm is:

1. Union the partition blocks from `H_L`.
2. Union the local boundary partition blocks from `T_D`.
3. Mark a root as source iff it contains an incoming source-bit component from
   `H_L`.
4. Death is confirmed iff no source root touches an outer continuation atom or
   valid TileOp port overhang.
5. The diagnostic furthest candidate is the maximum coordinate atom summary
   among source roots, including dead-end interior attachments reachable from
   those roots.

The incoming source is not inferred from `geo_I`. The `geo_I` and `geo_O`
surfaces in `T_D` bind the local annulus and guard predicates only. TileOp port
support may keep continuation alive, but a port support norm is not a coordinate
furthest atom.

The following weakenings are invalid:

- storing only source-marked ports or source-marked carry;
- dropping neutral carry classes, because they may weld to source inside the
  dead band;
- treating all carry as source;
- using a dead progress row without `H_L` or an equivalent boundary transfer;
- using port atoms as coordinate endpoint evidence without coordinate-path
  expansion.

## Lemma 7: First-Plus-Rolling-Last Source Campaign State

For source-survival execution, the only mathematical source-continuation state
after a cut is the exact live separator for that cut. Therefore a source-origin
W-scale campaign does not need to retain all prior band artifacts in the hot
path.

The minimal campaign state is:

```text
first_source_artifact
current_live_handoff
previous_live_handoff
active_last_band_transfer_summary
terminal_summary_if_dead
```

`first_source_artifact` certifies the seed/source identity and global geometry.
`current_live_handoff` continues the next band. `previous_live_handoff` is kept
only while processing the active band, so that if the active band kills the
source, `previous_live_handoff + active_last_band_transfer_summary` forms the
local diagnostic refinement artifact.

Sparse checkpoints and older band summaries are operational restart evidence,
not mathematical continuation state. Claim-grade certificates may still require
targeted replay, coordinate path expansion, or an independent accumulator for
terminal coordinate inventory; those artifacts belong to the proof tier, not to
the hot continuation state.

For non-source resumable CUDA band campaigns, this lemma should be read only as
an analogy: keep the restart state compact and replayable, and do not carry
proof-tier payload through the hot path. The exact `H_i` separator is required
only after a certified source is in scope.

## Hot-Path Constraints

- The carry width is `ceil(sqrt(K))`; for `K = 32`, this is `6`.
- Carry width is the mathematical locality bound, not the production band-width
  target. Real CUDA/TileOp band campaigns should use a policy-scale band width
  such as `4096+` unless a test or diagnostic explicitly opts into toy widths.
- Source reachability and geometric boundary flags remain separate.
- Source-origin continuation state is `H_i`, not historical inventory.
- Plain detector continuation state is `D_i`, not a checkpoint ledger and not a
  full tile inventory.
- Plain resumable CUDA band checkpoints, K>40 scouts, and prolonged
  static-annulus harvest ledgers are valid LB campaign artifacts without this
  source overlay, as long as they are reported with detector semantics only.

## Proof-Tier Constraints

- Source/origin proof rows reject overflow.
- Terminal inventory must preserve retired source coordinate components before
  compaction when a source-death certificate is claimed.
- Summary-only terminal inventory accumulators are non-claim evidence. A
  claim-grade accumulator must use an explicit claim-grade mode and claim-grade
  acceptance flag before it can substitute for a literal inventory listing. It
  must also attest that the terminal inventory stream was observed completely,
  emitted in canonical order, duplicate-free, finalized for the retired source
  component, and overflow-checked.
- Certificates must bind seed mode, geometry, commit, build, BZ/schedule
  evidence, artifact hashes, endpoint path, and terminal inventory.
- Static-annulus `ANY-SPAN` and `ANY-SHELL-MOAT` rows remain diagnostics for
  this protocol unless a separate source/origin certificate accepts them.
