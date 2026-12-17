import TileOp.MovingCollar

/-!
# Moving an inner mark without changing the set of vertices we allow

Fix any predicate P on Gaussian primes. P can select the entire
octant or the part of it examined in one slice. The bound used below
must hold for that same P. The proof uses only the position of the
old peak relative to the two old circles.
-/

namespace TileOp.CollarTransfer
open Radial Overgraph OneJump MovingCollar

set_option Elab.async false

variable {P : Point → Prop} {K r R M : Int} {p q : Point}

def Room (M : Int) := inner^2 ≤ M ∧ ¬ SqrtSumLE (wide^2) M 40

private theorem below (bound : Upper P 40 inner wide M) (space : Room M)
    (h : normSq p < inner^2 ∨ Arrived P 40 inner wide p) : normSq p ≤ M :=
  h.elim (fun low => Int.le_trans (Int.le_of_lt low) space.1) (bound p)

/-- On each new entrance through the old inner circle, begin a fresh
    walk at the first landing on or beyond it. -/
theorem transfer (prime : ∀ z, P z → GPrime z) (bound : Upper P 40 inner wide M)
    (space : Room M) (hr : Shift r) (hk : Range K) (arrival : Arrived P K r R q) :
    normSq q < inner^2 ∨ Arrived P 40 inner wide q := by
  obtain ⟨_,x,mark,walk⟩ := arrival
  induction walk with
  | refl =>
    by_cases low : normSq x < inner^2
    · exact .inl low
    obtain ⟨small,transferMark⟩ := start_transfer hr hk mark.2
    have site : Ring P inner wide x :=
      ⟨mark.1.1,Int.le_of_not_gt low,Int.le_trans small (by decide)⟩
    exact .inr ⟨site,x,⟨site,transferMark⟩,.refl⟩
  | @step u v _ e ih =>
    specialize ih e.1
    by_cases low : normSq v < inner^2
    · exact .inl low
    have close := ((same_edges prime hr hk R u v).mp e).2.2.2
    have safe : ¬ SqrtSumLE (wide^2) (normSq u) 40 := by
      intro out
      exact space.2 (out.mono (normSq_nonneg _) (by decide)
        (Int.le_refl _) (below bound space ih) (Int.le_refl _))
    have site : Ring P inner wide v :=
      ⟨e.2.1.1,Int.le_of_not_gt low,Int.le_of_lt (landing_before_outer safe close)⟩
    right
    rcases ih with wasBelow | ⟨atU,z,source,prefixPath⟩
    · rw [distSq_symm] at close
      exact ⟨site,v,inner_of_witness site wasBelow close,.refl⟩
    · exact ⟨site,z,source,prefixPath.step ⟨atU,site,e.2.2.1,close⟩⟩

theorem upper (prime : ∀ z, P z → GPrime z) (bound : Upper P 40 inner wide M)
    (space : Room M) (hr : Shift r) (hk : Range K) : Upper P K r R M :=
  fun _ arrival => below bound space (transfer prime bound space hr hk arrival)

/-- A necessary condition for reaching the new outer circle. -/
theorem necessary (prime : ∀ z, P z → GPrime z) (bound : Upper P 40 inner wide M)
    (space : Room M) (hr : Shift r) (hk : Range K)
    (cross : Crosses P K r R) : SqrtSumLE (R^2) M K := by
  obtain ⟨x,y,a,b,path⟩ := cross
  have cap := upper (R := R) prime bound space hr hk y ⟨b.1,x,a,path⟩
  exact b.2.mono (normSq_nonneg _) (Int.le_trans (by decide) hk.1)
    (Int.le_refl _) cap (Int.le_refl _)

/-- The wide *octant* estimate is sufficient for the full plane.
    An estimate for just one slice cannot be used in this step. -/
theorem global (bound : Radius.Forty.Wide M) (space : Room M) (hr : Shift r) (hk : Range K)
    (cross : Crosses GPrime K r R) : SqrtSumLE (R^2) M K := by
  have real : Upper (Oct GPrime) 40 inner wide M := by
    rintro z ⟨last,x,beginAt,walk⟩
    have keep := coverage (by decide : 1 ≤ inner) (R := wide)
    exact bound z ⟨keep _ last,x,⟨keep _ beginAt.1,beginAt.2⟩,
      walk.mono fun _ _ e => ⟨keep _ e.1,keep _ e.2.1,e.2.2⟩⟩
  exact necessary (fun _ h => h.1) real space hr hk ((gaussian_crosses_iff_octant _ _ _).mp cross)

/-- Use exactly the old landings. A previously checked walk needs only
    a new inner mark and enough space in the enlarged annulus. -/
theorem moved {b : Int} {n : Nat} {xs : List Point}
    (walk : Walk.Checked 40 inner b p n xs q)
    (hr : Shift r) (hk : Range K) (outer : b^2 ≤ R^2) :
    Walk.Checked K r R p n xs q := by
  have grow {x : Point} (h : Ring (Oct GPrime) inner b x) :
      Ring (Oct GPrime) r R x :=
    ⟨h.1,Int.le_trans (sq_mono (Int.le_trans (by decide) hr.1)
      (Int.le_trans hr.2 (by decide))) h.2.1,Int.le_trans h.2.2 outer⟩
  induction walk with
  | stop site => exact .stop (grow site)
  | jump e _ ih => exact .jump ⟨grow e.1,grow e.2.1,e.2.2.1,Int.le_trans e.2.2.2 hk.1⟩ ih

end TileOp.CollarTransfer
