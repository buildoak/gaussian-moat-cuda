import Thresholds
import TileOp.Walk

/-! In §D.4 the checked list supplies the endpoint. The scan supplies only an upper bound. -/

namespace TileOp.Endpoints
open Radial Walk Overgraph Thresholds

/-- T is the crossed radius and R the wider radius used by the scan. -/
def Reached (K r T R M : Int) (y : Point) : Prop :=
  Arrived (Oct GPrime) K r R y ∧ normSq y = M ∧ Crosses GPrime K r T

def Conclusions (K r T R M : Int) : Prop :=
  Maximum GPrime K r R M ∧ Maximum (Kept r) K r R M ∧
  (∀ t, r + 12 < t → (Crosses GPrime K r t ↔ t ≤ T)) ∧
  ∀ z, OriginReach GPrime K z → normSq z ≤ M

variable {K r S T R M : Int} {x y : Point} {n : Nat} {xs : List Point}

private theorem carry {P Q : Point → Prop} (keep : ∀ z, Ring P r S z → Ring Q r R z)
    (h : Arrived P K r S y) : Arrived Q K r R y := by
  obtain ⟨last, p, first, path⟩ := h
  exact ⟨keep _ last, p, ⟨keep _ first.1, first.2⟩,
    path.mono fun _ _ e => ⟨keep _ e.1, keep _ e.2.1, e.2.2⟩⟩

private theorem link (walk : Checked K r S x n xs y)
    (start : SqrtSumLE (normSq x) (r ^ 2) K) (finish : SqrtSumLE (T ^ 2) (normSq y) K)
    (atT : S ^ 2 ≤ T ^ 2) (atR : S ^ 2 ≤ R ^ 2) (norm : normSq y = M) (hr : 1 ≤ r)
    (cutoff : Upper (Kept r) K r R M → Crosses GPrime K r T →
      ∀ t, r + 12 < t → (Crosses GPrime K r t ↔ t ≤ T))
    (origin : Upper (Kept r) K r R M → ∀ z, OriginReach GPrime K z → normSq z ≤ M) :
    Reached K r T R M y ∧ (Upper (Kept r) K r R M → Conclusions K r T R M) := by
  have widen {L : Int} (le : S ^ 2 ≤ L ^ 2) : Arrived (Oct GPrime) K r L y :=
    carry (S := S) (P := Oct GPrime) (fun _ h => ⟨h.1, h.2.1, Int.le_trans h.2.2 le⟩)
      ⟨walk.last, x, ⟨walk.first, start⟩, walk.reach⟩
  have arrival := widen atR
  have yes : Crosses GPrime K r T := by
    obtain ⟨site, p, first, path⟩ := widen atT
    exact (gaussian_crosses_iff_octant _ _ _).mpr ⟨p, y, first, ⟨site, finish⟩, path⟩
  refine ⟨⟨arrival, norm, yes⟩, fun bound =>
    ⟨⟨?_, .inr ⟨y, carry (fun _ h => ring_of_octant h) arrival, norm⟩⟩,
      ⟨bound, .inr ⟨y, carry (coverage hr) arrival, norm⟩⟩, cutoff bound yes, origin bound⟩⟩
  -- Fold an arbitrary prime walk before applying the octant bound.
  rintro z ⟨last, p, first, path⟩
  have keep : ∀ q, GPrime q → GPrime (fold q) := fun q => (gprime_fold q).mpr
  rw [← normSq_fold]
  exact bound _ (carry (coverage hr)
    ⟨fold_ring keep last, fold p, ⟨fold_ring keep first.1, by rw [normSq_fold]; exact first.2⟩,
      path.map fold fun _ _ => fold_step keep⟩)

theorem high (walk : Checked 36 80000000 80015782 (6703874, 79718621) 10332
    (xs ++ [(6707370, 79734161)]) (6707370, 79734161)) :
    Reached 36 80000000 80015787 80015790 6402525242690821 (6707370, 79734161) ∧
    (Wide 6402525242690821 → Conclusions 36 80000000 80015787 80015790 6402525242690821) :=
  link walk (by decide) (by decide) (by decide) (by decide) (by decide) (by decide)
    cutoffHigh originHigh

theorem lower (walk : Checked 36 72739560 72772312 (2526250, 72695681) 36305 xs (2533144, 72728205)) :
    Reached 36 72739560 72772312 72772328 5295808621046761 (2533144, 72728205) ∧
    (Upper (Kept 72739560) 36 72739560 72772328 5295808621046761 →
      Conclusions 36 72739560 72772312 72772328 5295808621046761) :=
  link walk (by decide) (by decide) (by decide) (by decide) (by decide) (by decide)
    cutoff36 origin36

theorem forty (walk : Checked 40 855000001 855208013 (98285235, 849332104) 307611 xs (98423873, 849525442)) :
    Reached 40 855000001 855208013 855262145 731380735381615493 (98423873, 849525442) ∧
    (Upper (Kept 855000001) 40 855000001 855262145 731380735381615493 →
      Conclusions 40 855000001 855208013 855262145 731380735381615493) :=
  link walk (by decide) (by decide) (by decide) (by decide) (by decide) (by decide)
    cutoff40 origin40

end TileOp.Endpoints
