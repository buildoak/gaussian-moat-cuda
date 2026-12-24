import TileOp.Sieve

/-!
# Sharp integer radius for the mathematical mask of §3.2.1

At r = 100 the equality case is harmless. An inner circle of
radius 99 already loses a Gaussian prime.

This file concerns the site predicate. Separate launch conditions,
packing capacities and source labels are unchanged.
-/

namespace TileOp.Sieve
open Radial

variable {r R : Int} {f : Nat → Int} {test : Nat → Prop}

/-- The split prime 9973 = 57² + 82² is removed by every valid choice
    of roots and survives neither choice of sign. -/
theorem drops_at_99 (hf : ValidRoots f) (hr : 0 ≤ r) (h : r ≤ 99) (ho : 100 ≤ R) :
    Ring (Oct GPrime) r R (57, 82) ∧ ¬ Candidate f (57, 82) := by
  have hp : IsPrime 9973 :=
    Boundary.prime_by_trial (m := 100) (by decide) (by decide) (by decide +kernel)
  have hg : GPrime (57, 82) := .inl ⟨by decide, by decide, hp⟩
  have hn : normSq (57, 82) = 9973 := by decide
  have := sq_mono hr h
  have := sq_mono (by decide) ho
  refine ⟨⟨⟨hg, by decide, by decide⟩, by omega, by omega⟩, ?_⟩
  intro hc
  have hs := (off_axis_iff hf (by decide : ((57, 82) : Point).1 ≠ 0)).mp hc
  exact hs 9973 hp (by decide) (by decide)

/-- For every fixed outer radius at least 100, this lower bound is
    necessary and sufficient for correctness at all representable sites. -/
theorem sharp_inner_radius (hf : ValidRoots f) (ht : CorrectOnDomain test)
    (hr : 0 ≤ r) (ho : 100 ≤ R) :
    (∀ w, Fits w → (Accepted f test r R w ↔ Ring (Oct GPrime) r R w)) ↔ 100 ≤ r := by
  refine ⟨?_, fun h _ fit => accepted_iff hf ht h fit⟩
  intro exactSites
  by_cases h : r ≤ 99
  · obtain ⟨ring, no⟩ := drops_at_99 hf hr h ho
    have fit : Fits (57, 82) := by unfold Fits; decide
    exact False.elim (no ((exactSites _ fit).mpr ring).1)
  · omega

end TileOp.Sieve
