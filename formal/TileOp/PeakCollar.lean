import TileOp.CollarTransfer

/-!
# A contact test at radius 855208014

Put the inner mark at 855000000. From J the outer circle is more than
√47 and less than √48 away. All the jump edges in this annulus stay the
same from K = 40 through 49. What changes at 48 is the outer mark.

To turn this calculation into an exact crossing criterion we need both
a checked walk and an upper bound for the entire old octant. Each
hypothesis appears where it is used.
-/

namespace TileOp.PeakCollar
open Radial Overgraph MovingCollar

set_option Elab.async false

def J : Point := (98423873,849525442)
abbrev base : Int := 855000000
abbrev far : Int := 855208014
def limit (K : Int) : Int := if K ≤ 47 then 855208013 else far

variable {n : Nat} {xs : List Point} {p : Point} {K R : Int}

abbrev Route (p : Point) (n : Nat) (xs : List Point) :=
  Walk.Checked 40 855000001 855208013 p n xs J

theorem location :
    normSq J = 731380735381615493 ∧
    855208007^2 < normSq J ∧ normSq J < 855208008^2 ∧
    SqrtSumLE (normSq (98285235,849332104)) (base^2) 40 := by decide

theorem contact (low : 0 ≤ K) : SqrtSumLE (far^2) (normSq J) K ↔ 48 ≤ K := by
  constructor
  · intro yes
    apply Int.le_of_not_gt
    intro smaller
    exact (by decide : ¬ SqrtSumLE (far^2) (normSq J) 47)
      (yes.mono (normSq_nonneg _) low (Int.le_refl _) (Int.le_refl _) (by omega))
  · intro enough
    exact (by decide : SqrtSumLE (far^2) (normSq J) 48).mono
      (normSq_nonneg _) (by decide) (Int.le_refl _) (Int.le_refl _) enough

private theorem moved_base : Shift base := ⟨by decide,by decide⟩

private theorem room : CollarTransfer.Room (normSq J) := ⟨by decide,by decide⟩

theorem frozen {L : Int} (hk : Range K) (hl : Range L) :
    Edge (Ring GPrime base far) K = Edge (Ring GPrime base far) L :=
  MovingCollar.frozen moved_base hk hl far

theorem same_walk (route : Route p n xs) (hk : Range K) :
    Walk.Checked K base (limit K) p n xs J := by
  apply CollarTransfer.moved route moved_base hk
  unfold limit
  split <;> decide

theorem span (route : Route p n xs) (mark : SqrtSumLE (normSq p) (base^2) 40)
    (hk : Range K) : Crosses GPrime K base (limit K) := by
  apply (same_walk route hk).crossing
  · exact mark.mono (sq_nonneg _) (by decide) (Int.le_refl _) (Int.le_refl _) hk.1
  · unfold limit
    split
    · exact (by decide : SqrtSumLE (855208013^2) (normSq J) 40).mono
        (normSq_nonneg _) (by decide) (Int.le_refl _) (Int.le_refl _) hk.1
    · exact (contact (Int.le_trans (by decide) hk.1)).mpr (by omega)

theorem no_larger (bound : Radius.Forty.Wide (normSq J)) (hk : Range K)
    (cross : Crosses GPrime K base R) : R ≤ limit K := by
  have h := CollarTransfer.global bound room moved_base hk cross
  have low := Int.le_trans (by decide : (0 : Int) ≤ 40) hk.1
  apply Int.le_of_not_gt
  unfold limit
  split
  · intro over
    have sq := sq_mono (by decide : (0 : Int) ≤ far) (show far ≤ R from over)
    have enough := (contact low).mp
      (h.mono (normSq_nonneg _) low sq (Int.le_refl _) (Int.le_refl _))
    omega
  · intro over
    have sq := sq_mono (by decide : (0 : Int) ≤ far+1) (show far+1 ≤ R from over)
    exact (by decide : ¬ SqrtSumLE ((far+1)^2) (normSq J) 49)
      (h.mono (normSq_nonneg _) low sq (Int.le_refl _) hk.2)

theorem maximum (bound : Radius.Forty.Wide (normSq J)) (route : Route p n xs)
    (mark : SqrtSumLE (normSq p) (base^2) 40) (hk : Range K) :
    Crosses GPrime K base (limit K) ∧ ∀ R, Crosses GPrime K base R → R ≤ limit K :=
  ⟨span route mark hk, fun _ => no_larger bound hk⟩

theorem far_iff (bound : Radius.Forty.Wide (normSq J)) (route : Route p n xs)
    (mark : SqrtSumLE (normSq p) (base^2) 40) (hk : Range K) :
    Crosses GPrime K base far ↔ 48 ≤ K := by
  constructor
  · intro cross
    exact (contact (Int.le_trans (by decide) hk.1)).mp
      (CollarTransfer.global bound room moved_base hk cross)
  · intro big
    have h := span route mark hk
    rwa [show limit K = far by unfold limit; split <;> first | rfl | omega] at h

theorem flip (bound : Radius.Forty.Wide (normSq J)) (route : Route p n xs)
    (mark : SqrtSumLE (normSq p) (base^2) 40) :
    Edge (Ring GPrime base far) 47 = Edge (Ring GPrime base far) 48 ∧
      ¬ Crosses GPrime 47 base far ∧ Crosses GPrime 48 base far ∧
      Walk.Checked 48 base far p n xs J :=
  ⟨frozen ⟨by decide,by decide⟩ ⟨by decide,by decide⟩,
    fun h => (by decide : ¬ (48:Int) ≤ 47)
      ((far_iff bound route mark ⟨by decide,by decide⟩).mp h),
    (far_iff bound route mark ⟨by decide,by decide⟩).mpr (by decide),
    same_walk route ⟨by decide,by decide⟩⟩

end TileOp.PeakCollar
