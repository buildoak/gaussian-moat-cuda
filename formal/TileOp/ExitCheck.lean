import TileOp.LastThree

/-!
# Do the four have another entrance in the larger graph?

In general a composite can pass the base-two Fermat test. Here we can
afford to check every possible neighbor. Even before the small-divisor
sieve, just five points out of the 274 pass. The prime certificates
in LastFour show why all five must be kept.

This local calculation checks how the two reported maxima must agree.
The numerical upper bounds still have to come from the scans.
-/

namespace TileOp.ExitCheck
open Radial LastFour OneJump LastMetre LastThree Overgraph

variable {p q : Point} {m : Int}

set_option maxRecDepth 4096

/-- Use the same base and exponent as the retained-site predicate.
    All norms here fit in 64 bits. -/
def pass (z : Point) : Bool :=
  let n := (normSq z).toNat
  decide (Lucas.residue 64 n 2 (n-1) = 1)

/- Split the calculation so the kernel only has to reduce 69 powers
   at a time. The partition is by index in the same list of sites. -/
private theorem first : ((sites.take 137).take 69).filter pass = [P] := by decide +kernel
private theorem second : ((sites.take 137).drop 69).filter pass = [A,C] := by decide +kernel
private theorem third : ((sites.drop 137).take 69).filter pass = [B] := by decide +kernel
private theorem fourth : ((sites.drop 137).drop 69).filter pass = [T] := by decide +kernel

theorem local_test : sites.length = 274 ∧ sites.filter pass = [P,A,C,B,T] := by
  have split (n : Nat) (s : List Point) :
      s.filter pass = (s.take n).filter pass ++ (s.drop n).filter pass := by
    rw [← List.filter_append,List.take_append_drop]
  refine ⟨LastFour.count.1,?_⟩
  rw [split 137 sites,split 69 (sites.take 137),split 69 (sites.drop 137),
    first,second,third,fourth]
  rfl

private theorem geometry (mem : p ∈ sites) :
    1 < p.1 ∧ p.1 < p.2 ∧ inner^2 ≤ normSq p ∧ normSq p ≤ wide^2 ∧ (normSq p).toNat < 2^64 := by
  obtain ⟨z,inside,d⟩ := mem_sites.mp mem
  have center : 599595637 ≤ z.1 ∧ z.1 ≤ 599595644 ∧ 609775508 ≤ z.2 ∧ z.2 ≤ 609775515 := by
    rcases inside with rfl | rfl | rfl | rfl <;> decide
  have box := bounds_of_distSq (C := 6) (by decide) (by decide) d
  have low : 599595631^2 + 609775502^2 ≤ normSq p :=
    Int.add_le_add (sq_mono (by decide) (by omega)) (sq_mono (by decide) (by omega))
  have high : normSq p ≤ 599595650^2 + 609775521^2 :=
    Int.add_le_add (sq_mono (by omega) (by omega)) (sq_mono (by omega) (by omega))
  exact ⟨by omega,by omega,Int.le_trans (by decide) low,Int.le_trans high (by decide),by omega⟩

/-- In these four disks the Fermat test by itself is exact. -/
theorem fermat_iff (mem : p ∈ sites) : Fermat (normSq p).toNat ↔ Inside p ∨ p = P := by
  have fit := (geometry mem).2.2.2.2
  have h : p ∈ sites.filter pass ↔ Inside p ∨ p = P := by
    rw [local_test.2,← LastFour.five,List.mem_filter,decide_eq_true_eq,and_iff_right mem]
  rw [List.mem_filter,and_iff_right mem,pass,decide_eq_true_eq,fermat_test _ fit] at h
  exact h

theorem retained_iff (mem : p ∈ sites) :
    Ring (Kept inner) inner wide p ↔ Inside p ∨ p = P := by
  obtain ⟨x,y,lo,hi,_⟩ := geometry mem
  constructor
  · intro kept
    apply (fermat_iff mem).mp
    rcases kept.1.1 with ⟨zero,_⟩ | rfl | ⟨_,_,_,_,fermat⟩
    · omega
    · contradiction
    · exact fermat
  · intro h
    have genuine : GPrime p := by
      rcases h with inside | rfl
      · exact prime_inside inside
      · exact prime_P
    exact coverage (by decide) p ⟨⟨genuine,by omega,Int.le_of_lt y⟩,lo,hi⟩

abbrev WideSite := Ring (Kept inner) inner wide

/-- All retained edges entering the four, including the orientation. -/
theorem entry_iff :
    ¬ Inside p ∧ Inside q ∧ Edge WideSite 40 p q ↔ p = P ∧ q = A := by
  constructor
  · rintro ⟨out,inside,e⟩
    have back := edge_symm _ _ _ _ e
    have mem := mem_sites.mpr ⟨q,inside,back.2.2.2⟩
    obtain rfl := ((retained_iff mem).mp e.1).resolve_left out
    have only : distSq P q ≤ 40 → q = A := by
      rcases inside with rfl | rfl | rfl | rfl <;> decide
    exact ⟨rfl,only e.2.2.2⟩
  · rintro ⟨rfl,rfl⟩
    have near (z : Point) (d : distSq A z ≤ 40) : z ∈ sites :=
      mem_sites.mpr ⟨A,by decide,d⟩
    exact ⟨by decide,by decide,(retained_iff (near P (by decide))).mpr (by decide),
      (retained_iff (near A (by decide))).mpr (by decide),by decide,by decide⟩

/-- E may consist of just the directed steps of one retained walk. -/
theorem forced {E : Point → Point → Prop}
    (steps : ∀ u v, E u v → Edge WideSite 40 u v)
    (out : ¬ Inside p) (path : Reach E p q) (inside : Inside q) : E P A := by
  induction path with
  | refl => exact False.elim (out inside)
  | @step u v _ e ih =>
    by_cases h : Inside u
    · exact ih h
    obtain ⟨rfl,rfl⟩ := entry_iff.mp ⟨h,inside,steps u v e⟩
    exact e

theorem separated (start : Inner (Kept inner) 40 inner wide p)
    (path : Reach Remaining p q) : ¬ Inside q := by
  intro inside
  have e := forced (fun _ _ h => h.1) (not_in_inner start.2) path inside
  exact e.2 (.inl ⟨rfl,rfl⟩)

/-! ## What does deleting P—A remove?

Every excursion into the four has to come back through P. Replace
the entire excursion by P, even for a walk containing composites.
This removes exactly the four sites from the original reachable set
whenever they were reachable.
-/

abbrev Original := Arrived (Kept inner) 40 inner wide

def AfterCut (z : Point) : Prop :=
  ∃ x, Inner (Kept inner) 40 inner wide x ∧ Reach Remaining x z

private theorem collapse (e : Edge WideSite 40 p q) : Reach Remaining (project p) (project q) := by
  by_cases hp : Inside p <;> by_cases hq : Inside q <;>
    simp only [project,hp,hq,if_true,if_false]
  · exact .refl
  · obtain ⟨rfl,_⟩ := entry_iff.mp ⟨hq,hp,edge_symm _ _ _ _ e⟩
    exact .refl
  · obtain ⟨rfl,_⟩ := entry_iff.mp ⟨hp,hq,e⟩
    exact .refl
  · refine Reach.single ⟨e,?_⟩
    rintro (⟨_,rfl⟩ | ⟨rfl,_⟩)
    · exact hq (by decide)
    · exact hp (by decide)

theorem cut_iff : AfterCut q ↔ Original q ∧ ¬ Inside q := by
  constructor
  · rintro ⟨x,start,path⟩
    have last : WideSite q := by
      cases path with
      | refl => exact start.1
      | step _ e => exact e.1.2.1
    exact ⟨⟨last,x,start,path.mono fun _ _ h => h.1⟩,separated start path⟩
  · rintro ⟨⟨_,x,start,path⟩,out⟩
    have kept := path.map project fun _ _ e => collapse e
    rw [show project x = x by exact if_neg (not_in_inner start.2),
      show project q = q by exact if_neg out] at kept
    exact ⟨x,start,kept⟩

/-! ## Comparing the recorded maxima

The mask skips T, U and V. Deleting P—A instead excludes A, B, C
and T from the reachable set. Only U and V can raise the maximum
in this direction, and U is the farther of the two.
-/

theorem from_mask (bound : Residual m) : CutUpper (max m (normSq U)) := by
  intro x y start path
  obtain ⟨hit,out⟩ := cut_iff.mp (show AfterCut y from ⟨x,start,path⟩)
  by_cases listed : Listed y
  · have le : normSq y ≤ normSq U := by
      rcases listed with rfl | rfl | rfl
      · exact False.elim (out (by decide))
      · exact Int.le_refl _
      · decide
    omega
  · have le := bound y hit listed
    omega

/-- The upper bound at D suffices even without a walk to D. -/
theorem cut_upper (bound : Residual (normSq D)) : CutUpper (normSq U) := by
  have eq : max (normSq D) (normSq U) = normSq U := by decide
  rw [← eq]
  exact from_mask bound

private theorem below_U (inside : Inside q) (other : ¬ Listed q) : normSq q ≤ normSq U := by
  rcases inside with rfl | rfl | rfl | rfl
  · decide
  · decide
  · decide
  · exact False.elim (other (by decide))

/-- Given that U is reachable, a number bounds the maximum after
    deletion exactly when it bounds both the masked maximum and N(U). -/
theorem bounds_iff (u : Original U) :
    CutUpper m ↔ Residual m ∧ normSq U ≤ m := by
  constructor
  · intro cut
    obtain ⟨x,start,walk⟩ := (cut_iff (q := U)).mpr ⟨u,by decide⟩
    have large := cut x U start walk
    refine ⟨?_,large⟩
    intro z hit other
    by_cases inside : Inside z
    · exact Int.le_trans (below_U inside other) large
    obtain ⟨y,first,path⟩ := (cut_iff (q := z)).mpr ⟨hit,inside⟩
    exact cut y z first path
  · rintro ⟨mask,le⟩
    simpa only [show max m (normSq U) = m by omega] using from_mask mask

/-- If the masked maximum is m and U is reached, the maximum after
    deletion is exactly max(m, N(U)). -/
theorem cut_max (u : Original U) (bound : Residual m)
    (attained : ∃ z, Original z ∧ ¬ Listed z ∧ normSq z = m) :
    CutUpper (max m (normSq U)) ∧ ∃ z, AfterCut z ∧ normSq z = max m (normSq U) := by
  refine ⟨from_mask bound,?_⟩
  by_cases h : m ≤ normSq U
  · exact ⟨U,cut_iff.mpr ⟨u,by decide⟩,by omega⟩
  obtain ⟨z,hit,other,rfl⟩ := attained
  refine ⟨z,cut_iff.mpr ⟨hit,?_⟩,by omega⟩
  exact fun inside => h (below_U inside other)

private theorem keep (hit : Reached q) : Original q := by
  obtain ⟨last,x,start,walk⟩ := hit
  have ok := coverage (by decide : 1 ≤ inner) (R := wide)
  exact ⟨ok _ last,x,⟨ok _ start.1,start.2⟩,
    walk.mono fun a b e => ⟨ok a e.1,ok b e.2.1,e.2.2⟩⟩

theorem unmasked_upper (bound : Residual m) (le : m ≤ normSq T) :
    Upper (Kept inner) 40 inner wide (normSq T) := by
  intro z site
  by_cases h : Listed z
  · rcases h with rfl | rfl | rfl <;> decide
  · exact Int.le_trans (bound z site h) le

/-- A route to T supplies all three witnesses. Only the masked upper
    bound remains as a numerical hypothesis. -/
theorem maxima (bound : Residual (normSq D)) (hit : Reached T) :
    (Original D ∧ ¬ Listed D) ∧ (CutUpper (normSq U) ∧ AfterCut U) ∧
      Maximum (Kept inner) 40 inner wide (normSq T) := by
  have d := keep (original (reach_D (reach_P hit)))
  have u := keep (original (reach_U (reach_P hit)))
  exact ⟨⟨d,by decide⟩,⟨cut_upper bound,cut_iff.mpr ⟨u,by decide⟩⟩,
    unmasked_upper bound (by decide),.inr ⟨T,keep hit,rfl⟩⟩

end TileOp.ExitCheck
