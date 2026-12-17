import TileOp.SliceCollar

/-!
# Walks that come back into the last slice

Where does a walk first return to the right of the cut? A K = 40
jump gains at most six in x. An entry from the left must therefore
land in one of six columns. To control unrestricted walks finishing
on the right we need a second bound, this time on the ends of walks
that touch those columns.

Throughout, coordinates are in the folded octant. Only the arrival
on the right is being classified. No bound here applies to finishes
in the rest of the octant.
-/

namespace TileOp.Slice63.Return
open Radial Overgraph Overgraph.Radius LastFour OneJump LastMetre LastThree MovingCollar

set_option Elab.async false

def Strip (z : Point) := left ≤ z.1 ∧ z.1 < left + 6

abbrev Full := Ring (Kept inner) inner wide
abbrev Step := Edge Full 40

/-- The beginning of the walk may be at any retained inner mark.
    After touching the strip it can go anywhere in the wide octant. -/
def Touch (z : Point) :=
  ∃ u, Strip u ∧ ExitCheck.Original u ∧ Reach Step u z

def StripBound (m : Int) := ∀ z, Touch z → normSq z ≤ m

variable {m : Int} {p q : Point} {R : Radius.Bound} {r K b : Int}

/-- Starting from *all* retained strip sites also suffices. -/
theorem from_strip (h : ∀ u, Strip u → Full u → ∀ z, Reach Step u z → normSq z ≤ m) :
    StripBound m := by
  rintro z ⟨u,inStrip,hit,path⟩
  exact h u inStrip hit.1 z path

theorem entrance (e : Step p q) (below : p.1 < left) (right : left ≤ q.1) : Strip q := by
  have bound := (bounds_of_distSq (C := 6) (by decide) (by decide) e.2.2.2).1
  exact ⟨right,by omega⟩

theorem split (hit : ExitCheck.Original q) (right : left ≤ q.1) :
    Slice63.Original q ∨ Touch q := by
  obtain ⟨_,x,start,path⟩ := hit
  induction path with
  | refl =>
    have site : Ring Retained inner wide x := ⟨⟨start.1.1,right⟩,start.1.2⟩
    exact .inl ⟨site,x,⟨site,start.2⟩,.refl⟩
  | @step u v old e ih =>
    by_cases below : u.1 < left
    · exact .inr ⟨v,entrance e below right,⟨e.2.1,x,start,old.step e⟩,.refl⟩
    rcases ih (Int.le_of_not_gt below) e.1 with ⟨site,y,first,walk⟩ | ⟨z,here,a,walk⟩
    · have next : Ring Retained inner wide v := ⟨⟨e.2.1.1,right⟩,e.2.1.2⟩
      exact .inl ⟨next,y,first,walk.step ⟨site,next,e.2.2⟩⟩
    · exact .inr ⟨z,here,a,walk.step e⟩

theorem upper (bound : Slice63.Residual (normSq D)) (guard : StripBound m)
    (low : m ≤ normSq D) (hit : ExitCheck.Original q)
    (right : left ≤ q.1) (other : ¬ Listed q) : normSq q ≤ normSq D :=
  (split hit right).elim (fun localPath => bound _ localPath other)
    (fun touch => Int.le_trans (guard _ touch) low)

private theorem kept (hit : OneJump.Reached q) : ExitCheck.Original q := by
  obtain ⟨last,x,start,walk⟩ := hit
  have ok := coverage (by decide : 1 ≤ inner) (R := wide)
  exact ⟨ok _ last,x,⟨ok _ start.1,start.2⟩,
    walk.mono fun a b e => ⟨ok a e.1,ok b e.2.1,e.2.2⟩⟩

private theorem classify (bound : Slice63.Residual (normSq D)) (guard : StripBound m)
    (low : m ≤ normSq D) (hit : OneJump.Reached q) (right : left ≤ q.1)
    (high : normSq D < normSq q) : Listed q := by
  apply Classical.byContradiction
  exact fun other => Int.not_le.mpr high (upper bound guard low (kept hit) right other)

/-- The rightmost endpoints above the cutoff of D. Only the endpoint
    needs to be in the slice on the left side of this equivalence. -/
theorem endpoints (bound : Slice63.Residual (normSq D)) (guard : StripBound m)
    (low : m ≤ normSq D) (hit : Slice63.Reached T) (cap : Le R (ratio wide 1))
    (up : Upward R) (past : Past (normSq D) R) :
    (OneJump.Ends R q ∧ left ≤ q.1) ↔ Listed q ∧ Finish R q := by
  constructor
  · rintro ⟨⟨arr,finish⟩,right⟩
    refine ⟨classify bound guard low (reached_of_arrival cap arr) right ?_,finish⟩
    apply Int.lt_of_not_ge
    intro le
    have h := sum_mono (normSq_nonneg q) (by decide : (0:Int) ≤ 40) le (Int.le_refl 40)
    exact past (fun a d hd hi => finish a d hd (h a d hd hi))
  · intro pair
    have site := (Slice63.endpoint_rule bound hit (by decide) up past).mpr pair
    exact ⟨forget_end site,site.1.1.2⟩

theorem integer (bound : Slice63.Residual (normSq D)) (guard : StripBound m)
    (low : m ≤ normSq D) (hit : Slice63.Reached T) {w : Nat}
    (high : 184845 < w) (within : w ≤ 262144) :
    (OneJump.Ends (ratio (inner+(w:Int)) 1) q ∧ left ≤ q.1) ↔ Listed q ∧ w ≤ 184847 := by
  have up := (integer_gap (K := 40) (r := inner) (W := inner+(w:Int))
    (by decide) (by decide) (by omega)).1
  have cap : Le (ratio (inner+(w:Int)) 1) (ratio wide 1) := by
    intro a b hb h
    unfold ratio at *
    have le : inner+(w:Int) ≤ wide := by unfold inner wide; omega
    exact Int.le_trans (Int.mul_le_mul_of_nonneg_right le (Int.le_of_lt hb)) h
  have past : Past (normSq D) (ratio (inner+(w:Int)) 1) := by
    unfold Past
    rw [integer_finish (normSq_nonneg D),last_D]
    omega
  rw [endpoints bound guard low hit cap up past,
    ← Slice63.endpoint_rule bound hit (by decide) up past]
  exact Slice63.integer bound hit high
/-! ## The same question after shifting the inner radius -/

/-- Here the new outer radius is inside the old scan. We therefore
    need no bound on paths finishing in any other slice. -/
private theorem to_old (hr : Shift r) (hk : Range K) (cap : b^2 ≤ wide^2)
    (arrival : Arrived (Oct GPrime) K r b q) :
    normSq q < inner^2 ∨ OneJump.Reached q := by
  obtain ⟨_,x,mark,walk⟩ := arrival
  induction walk with
  | refl =>
    by_cases low : normSq x < inner^2
    · exact .inl low
    have site : Ring (Oct GPrime) inner wide x :=
      ⟨mark.1.1,Int.le_of_not_gt low,Int.le_trans mark.1.2.2 cap⟩
    exact .inr ⟨site,x,⟨site,(start_transfer hr hk mark.2).2⟩,.refl⟩
  | @step u v _ e ih =>
    by_cases low : normSq v < inner^2
    · exact .inl low
    have close := ((same_edges (P := Oct GPrime) (fun _ h => h.1) hr hk b u v).mp e).2.2.2
    have site : Ring (Oct GPrime) inner wide v :=
      ⟨e.2.1.1,Int.le_of_not_gt low,Int.le_trans e.2.1.2.2 cap⟩
    right
    rcases ih e.1 with below | ⟨atU,z,source,prefixPath⟩
    · rw [distSq_symm] at close
      exact ⟨site,v,inner_of_witness site below close,.refl⟩
    · exact ⟨site,z,source,prefixPath.step ⟨atU,site,e.2.2.1,close⟩⟩

theorem shifted_upper (bound : Slice63.Residual (normSq D)) (guard : StripBound m)
    (low : m ≤ normSq D) (hr : Shift r) (hk : Range K)
    (hit : MovingCollar.End K r far q) (right : left ≤ q.1) : Phase K q := by
  have high : normSq V < normSq q := by
    apply Int.lt_of_not_ge
    intro le
    exact (by decide : ¬ SqrtSumLE (far^2) (normSq V) 49)
      (hit.2.mono (normSq_nonneg _) (Int.le_trans (by decide) hk.1)
        (Int.le_refl _) le hk.2)
  have old := (to_old hr hk (by decide) hit.1).resolve_left
    (Int.not_lt.mpr (Int.le_trans (by decide) (Int.le_of_lt high)))
  rcases classify bound guard low old right (Int.lt_trans below_V high) with rfl | rfl | rfl
  · exact .inl ⟨(finish_T hk).mp hit.2,rfl⟩
  · exact .inr ⟨(finish_U hk).mp hit.2,rfl⟩
  · exact False.elim (Int.lt_irrefl _ high)

theorem shifted (bound : Slice63.Residual (normSq D)) (guard : StripBound m)
    (low : m ≤ normSq D) {n : Nat} {xs : List Point} (route : Moving.Route n xs)
    (hr : Shift r) (hk : Range K) :
    (MovingCollar.End K r far q ∧ left ≤ q.1) ↔ Phase K q := by
  constructor
  · exact fun h => shifted_upper bound guard low hr hk h.1 h.2
  · intro phase
    have last := Moving.phase_lower route hr hk phase
    exact ⟨MovingCollar.phase_lower route.1 hr hk phase,last.1.1.1.2⟩

end TileOp.Slice63.Return
