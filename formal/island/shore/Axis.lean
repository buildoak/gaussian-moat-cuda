import Enclosure

/-!
# The landing column on the imaginary axis

At (0,y), y² has a proper divisor even when y is a prime congruent
to three modulo four. Supply a divisor of y itself, or write zero
to ask for the remainder check. We only need these tests for the
few ordinates in the landing envelope outside the takeoff intervals.
-/

namespace TileOp.Enclosure
open Radial

/-- Skip the takeoff intervals. The cursor starts at a, stops before b,
    and emits only the ordinates between intervals. -/
private def omitted (a b : Nat) : Spans → List Nat
  | [] => List.range' a (b-a)
  | i::s => List.range' a (min b i.1 - a) ++ omitted (max a (i.2+1)) b s

private theorem omitted_cover {s : Spans} {a b : Nat} {y : Int}
    (lo : (a : Int) ≤ y) (hi : y < (b : Int)) :
    Mem s y ∨ y.toNat ∈ omitted a b s := by
  induction s generalizing a with
  | nil =>
      rw [omitted,List.mem_range'_1]
      exact .inr (by constructor <;> omega)
  | cons i s ih =>
      rw [omitted,List.mem_append,List.mem_range'_1]
      by_cases before : y < (i.1 : Int)
      · exact .inr (.inl (by constructor <;> omega))
      by_cases here : y ≤ (i.2 : Int)
      · exact .inl ⟨i,by simp,by omega,here⟩
      rcases ih (a:=max a (i.2+1)) (by omega) with ⟨k,m,hk⟩|after
      · exact .inl ⟨k,List.mem_cons_of_mem i m,hk⟩
      · exact .inr (.inr after)

private def reject (y d : Nat) : Bool :=
  decide (0 < y ∧ ((d = 0 ∧ y % 4 ≠ 3) ∨ (1 < d ∧ d < y ∧ y % d = 0)))

private theorem reject_sound {y d : Nat} (ok : reject y d = true) :
    ¬ GPrime (0,y) := by
  obtain ⟨hy,w⟩ := of_decide_eq_true ok
  rintro (⟨bad,_,_⟩ | ⟨_,p,mod⟩ | ⟨bad,_⟩)
  · exact bad rfl
  · simp only [Int.natAbs_natCast] at p mod
    rcases w with ⟨_,wrong⟩|⟨lo,hi,dvd⟩
    · exact wrong mod
    · exact (p.2 d (Nat.dvd_of_mod_eq_zero dvd)).elim (Nat.ne_of_gt lo) (Nat.ne_of_lt hi)
  · change (y : Int) = 0 at bad
    omega

private def holes (r : Column) : List Nat :=
  r.outside.flatMap fun i => omitted i.1 (i.2+1) r.inside

/-- Exactly one witness for each omitted ordinate, in increasing order
    for sorted disjoint input intervals. Both endpoints are included. -/
def axis (r : Column) (ds : List Nat) : Bool :=
  let ys := holes r
  (ys.length == ds.length) && (ys.zip ds).all fun p => reject p.1 p.2

theorem axis_sound {r : Column} {ds : List Nat} (h : axis r ds = true) :
    Defended 0 r := by
  simp only [axis,Bool.and_eq_true,beq_iff_eq,List.all_eq_true] at h
  rintro y ⟨i,m,lo,hi⟩ prime
  rcases omitted_cover (a:=i.1) (b:=i.2+1) (s:=r.inside) lo (by omega) with saved|hole
  · exact saved
  have mem : y.toNat ∈ holes r := List.mem_flatMap.mpr ⟨i,m,hole⟩
  obtain ⟨j,hj,eq⟩ := List.mem_iff_getElem.mp mem
  have bound : j < ((holes r).zip ds).length := by
    rw [List.length_zip,← h.1,Nat.min_self]
    exact hj
  have bad := h.2 _ (List.getElem_mem bound)
  rw [List.getElem_zip] at bad
  simp only [eq] at bad
  have impossible := reject_sound bad
  rw [Int.toNat_of_nonneg (by omega)] at impossible
  exact False.elim (impossible prime)

end TileOp.Enclosure
