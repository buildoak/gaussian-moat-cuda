import TileOp.Theorem
import TileOp.HeightSharp
import TileOp.LivePorts

/-!
# Read §4 with Lean

From formal/, run

    lake build TileOp.Theorem TileOp.HeightSharp TileOp.LivePorts
    lake env lean Read.lean

Try this in an editor too. Each #check prints the statement in the library
we just built. The two short proofs at the end are exercises in using it.
-/

open TileOp

-- Which mathematical question did we ask? Inspect the five hypotheses
-- on K, r, R and S first. Then look at the answer in the full plane.
#print TileOp.Annulus
#print Annulus.crossing
#check Annulus.exact_verdict
#print axioms Annulus.exact_verdict

-- 4.1. Which points can talk to one another on the strip alone?
-- Where can they get to when I give them the rest of the farm as well?
#check Local.Bitmap.scan_pass
#check Local.Bitmap.strip_pass
#check Local.strip_label
#check Local.halo_label
#check Survey.face_lists_eq
#check Survey.ordinal_bridge_iff

-- 4.2–4.5. Is every row, diagonal neighbour and jump accounted for?
#check Grid.section_iff
#check Grid.active_interval
#check Grid.exact_enumeration
#check Grid.corner_transfer
#check Grid.tile_coverage
#check Grid.edge_coverage
#check Grid.halo_overlap

-- 4.6–4.9. Read the implication from left to right, then backwards.
-- Which way do we need if a search reports no crossing?
#check Survey.port_prime_iff
#check Radial.inner_iff_test
#check Radial.outer_iff_test
#check Survey.exit_port
#check Survey.portless_component
#check Survey.portless_no_crossing
#check Annulus.host_iff

-- 4.10–4.11. The invariant has to hold before the last column too.
#check Frontier.invariant
#check Frontier.batching
#check Annulus.positive

-- 4.12–4.14. Why is one octant enough? Where does the strict bound enter?
#check Radial.fold_nonexpansive
#check Radial.gaussian_crosses_iff_octant
#check Radial.strict_barrier
#check Annulus.barrier
#check Annulus.finite
#print axioms Annulus.barrier

-- 4.15 and §4.7. Are we counting jobs, classes or ports?
#check Grid.height_le
#check Grid.height_sharp
#check Annulus.scan_live_bound
#check Annulus.rightEntries_spaced_scaled

-- The application has given us a bit. Which obligations remain?
#print Annulus.Reported
#check Annulus.reported_of_packets
#check Annulus.reported_positive
#check Annulus.reported_complete
#check Annulus.word_complete
#print axioms Annulus.reported_of_packets

-- Exercise 1. Does the bit at the start tell me how this will end?
-- No. There is a seven-prime walk even though the initial bit is clear.
#check Annulus.tiny_path
example : Annulus.tiny.Reported 0 false ∧ Annulus.tiny.crossing := by
  constructor
  · apply (Annulus.tiny.reported_iff Annulus.tiny.ideal 0 false).mpr
    exact ⟨fun h => False.elim (Bool.false_ne_true h), fun h => False.elim h⟩
  · exact Annulus.tiny.positive Annulus.tiny.ideal (Annulus.tiny_span Annulus.tiny.ideal)

-- Exercise 2. I have all the columns, and I have a negative. Prove
-- confinement of every point p reachable from the origin. Replace
-- a.columns in the first hypothesis by a free n and try again.
open TileOp.Radial in
example (a : Annulus) (no : a.Reported a.columns false) (p : Point)
    (reached : OriginReach GPrime a.K p) :
    ¬ SqrtSumLE ((a.R : Int) ^ 2) (normSq p) a.K := by
  apply a.barrier a.ideal _ reached
  intro bit
  exact Bool.false_ne_true (((a.reported_iff a.ideal a.columns false).mp no).mpr bit)
