import TileOp.Walk
import TileOp.Theorem

/-!
# Where did this crossing start?

The route proofs establish crossings without assumptions about a run.
Showing that the impala cannot reach *any* of the listed sites from zero
is another question. Here are two ways to do it, each with a visible
premise about the smaller radii.
-/

namespace TileOp.Walk
open Radial

variable {K ri ro : Int} {p q z : Point} {n : Nat} {xs : List Point}

theorem Checked.member (route : Checked K ri ro p n xs q) (atSite : z ∈ p :: xs) :
    Ring (Oct GPrime) ri ro z := by
  induction route with
  | stop h =>
    obtain rfl := List.mem_singleton.mp atSite
    exact h
  | jump edge _ ih =>
    rcases List.mem_cons.mp atSite with rfl | tail
    · exact edge.1
    · exact ih tail

def Detached (K : Int) (p : Point) (xs : List Point) : Prop :=
  ∀ z ∈ p :: xs, ¬ OriginReach GPrime K z ∧ ¬ SeedReach GPrime K z

private theorem suffix (route : Checked K ri ro p n xs q) (atSite : z ∈ p :: xs) :
    Reach (Edge (Ring (Oct GPrime) ri ro) K) z q := by
  induction route with
  | stop =>
    obtain rfl := List.mem_singleton.mp atSite
    exact .refl
  | jump edge tail ih =>
    rcases List.mem_cons.mp atSite with rfl | rest
    · exact (Reach.single edge).trans tail.reach
    · exact ih rest

/-- Arriving at any point on this walk gives access to its end, and conversely.
    The joining walk from the seed need not stay inside the annulus. -/
theorem Checked.seed_iff_end (route : Checked K ri ro p n xs q) (atSite : z ∈ p :: xs) :
    SeedReach GPrime K z ↔ SeedReach GPrime K q := by
  have path : Reach (Edge GPrime K) z q :=
    (suffix route atSite).mono fun _ _ h => ⟨h.1.1.1, h.2.1.1.1, h.2.2⟩
  have back := path.symm fun a b h =>
    ⟨h.2.1, h.1, Ne.symm h.2.2.1, (distSq_symm a b) ▸ h.2.2.2⟩
  exact ⟨fun h => Reach.trans h path, fun h => Reach.trans h back⟩

/-- A single site known to be unreachable is enough. -/
theorem Checked.of_one_unreachable (route : Checked K ri ro p n xs q) (hk : 2 ≤ K)
    (atSite : z ∈ p :: xs) (no : ¬ SeedReach GPrime K z) : Detached K p xs := by
  intro w hw
  have outside : ¬ SeedReach GPrime K w :=
    fun h => no ((route.seed_iff_end atSite).mpr ((route.seed_iff_end hw).mp h))
  have nonzero := prime_nonzero (route.member hw).1.1
  exact ⟨fun h => outside ((origin_iff_seed hk nonzero).mp h), outside⟩

theorem Checked.detached (route : Checked K ri ro p n xs q) (hk : 2 ≤ K)
    (bound : ∀ w, SeedReach GPrime K w → normSq w < ri ^ 2) :
    Detached K p xs :=
  route.of_one_unreachable hk List.mem_cons_self fun h =>
    Int.not_lt.mpr route.first.2.1 (bound p h)

/-- The archived detector's negative answer must be faithful to its mathematical
    contract. No amount of checking the positive path supplies this premise. -/
theorem Checked.of_lower36 (route : Checked 36 ri ro p n xs q)
    (far : 72772322 ≤ ri) (negative : Annulus.Lower36Negative) :
    Detached 36 p xs :=
  route.detached (by decide) fun _ h =>
    Int.lt_of_lt_of_le (Annulus.lower36_seed negative h) (sq_mono (by decide) far)

/-- Both of the paper's historical witnesses start farther out. -/
theorem historical_radii :
    73339843 - (72772322 : Int) = 567521 ∧
    80000000 - (72772322 : Int) = 7227678 := by decide

/-- Compare the point reported in Table 3 of Tinsman v1 with the first
    integer radius above it. Only this arithmetic is unconditional. -/
theorem reported36_gap :
    66869527 ^ 2 < normSq (58086090,33129139) ∧
    66869528 ^ 2 - normSq (58086090,33129139) = 72573363 := by decide

/-- This is the upper-bound part of the external claim. Neither the point's
    primality nor a check of its immediate neighbours proves this statement. -/
def Reported36Upper : Prop :=
  ∀ w, SeedReach GPrime 36 w → normSq w ≤ normSq (58086090,33129139)

theorem Checked.of_reported36 (route : Checked 36 ri ro p n xs q)
    (far : 66869528 ≤ ri) (upper : Reported36Upper) :
    Detached 36 p xs := by
  apply route.detached (by decide)
  intro w hw
  have next : normSq (58086090,33129139) < 66869528 ^ 2 := by decide
  exact Int.lt_of_le_of_lt (upper w hw)
    (Int.lt_of_lt_of_le next (sq_mono (by decide) far))

end TileOp.Walk
