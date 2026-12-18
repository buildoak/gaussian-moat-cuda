import ThirtyCuts

/-!
# Start at the finish

A closed set containing the goal was enough to rule out detours. Do we
really get to colour every prime in that set? For each experiment with
exactly the named dots removed, the answer is yes. Read each row of the
table from left to right. An entry after the first needs only one earlier
neighbour.
-/

namespace TileOp.Thirty
open Radial
set_option Elab.async false
set_option maxHeartbeats 2500000
set_option maxRecDepth 8192

def unmarked (shut : List Point) (p : Point) := p ∉ shut

def coloured (shut : List Point) (p : Point) :=
  Reach (Edge (Land (unmarked shut)) 36) goal p

private def joinable : List Point → List Point → Bool
  | _, [] => true
  | seen, p::ps =>
    (decide (p = goal) || seen.any fun q => decide (q ≠ p ∧ distSq q p ≤ 36)) &&
      joinable (p::seen) ps

private def paint (xs shut : List Point) : Bool :=
  (xs.all fun p => decide (p ∉ shut)) && joinable [] xs

variable {xs shut seen : List Point} {n : Nat} {p : Point}

private theorem joined (test : joinable seen xs = true)
    (prior : ∀ q ∈ seen, Land (unmarked shut) q ∧ coloured shut q)
    (okay : ∀ q ∈ xs, Land (unmarked shut) q) : ∀ q ∈ xs, coloured shut q := by
  induction xs generalizing seen with
  | nil => simp
  | cons a rest ih =>
    rw [joinable,Bool.and_eq_true,Bool.or_eq_true,decide_eq_true_eq,List.any_eq_true] at test
    have ha := okay a List.mem_cons_self
    have colouredA : coloured shut a := by
      rcases test.1 with h|⟨q,hq,edge⟩
      · rw [h]
        exact .refl
      · obtain ⟨there,way⟩ := prior q hq
        exact .step way ⟨there,ha,of_decide_eq_true edge⟩
    intro q hq
    rcases List.mem_cons.mp hq with rfl|later
    · exact colouredA
    · refine ih test.2 ?_ (fun v hv => okay v (List.mem_cons_of_mem _ hv)) _ later
      intro v hv
      rcases List.mem_cons.mp hv with rfl|old
      · exact ⟨ha,colouredA⟩
      · exact prior _ old

def ExactRoom (xs shut : List Point) (n : Nat) :=
  xs.Nodup ∧ xs.length = n ∧ ∀ p, p ∈ xs ↔ coloured shut p

private theorem fill (closed : sealed xs shut n = true) (can : paint xs shut = true) :
    ExactRoom xs shut n := by
  rw [sealed,Bool.and_eq_true,decide_eq_true_eq,List.all_eq_true] at closed
  rw [paint,Bool.and_eq_true,List.all_eq_true] at can
  refine ⟨closed.1.2.2.1,closed.1.2.2.2,?_⟩
  intro q
  constructor
  · refine joined can.2 (by simp) ?_ q
    intro p hp
    have h := closed.2 p hp
    rw [Bool.and_eq_true,Bool.and_eq_true] at h
    exact ⟨prime h.1.1,show p ∉ shut from of_decide_eq_true (can.1 p hp)⟩
  · intro route
    induction route with
    | refl => exact closed.1.2.1
    | @step p q _ e ih =>
      have t := closed.2 p ih
      rw [Bool.and_eq_true,Bool.and_eq_true,decide_eq_true_eq,List.all_eq_true] at t
      have ge : Edge GPrime 36 p q := ⟨e.1.1,e.2.1.1,e.2.2⟩
      exact (of_decide_eq_true (t.2 q (captured t.1.2 ge))).resolve_right e.2.1.2

theorem finish_side :
    ExactRoom (room ++ upper ++ bottom ++ [C]) [A,B] 36 ∧
    ExactRoom (room ++ upper ++ bottom) [A,C] 35 ∧
    ExactRoom (room ++ bottom ++ [C]) [B,D,E] 34 ∧
    ExactRoom (room ++ bottom) [C,D,E] 33 ∧
    ExactRoom (room ++ upper) [A,F,G,H] 30 ∧
    ExactRoom room [D,E,F,G,H] 28 := by
  obtain ⟨ab,ac,bde,cde,afgh,defgh⟩ := six_checks
  exact ⟨fill ab (by decide +kernel),fill ac (by decide +kernel),
    fill bde (by decide +kernel),fill cde (by decide +kernel),
    fill afgh (by decide +kernel),fill defgh (by decide +kernel)⟩

def firstRoom := room ++ upper ++ bottom ++ [C]

/-- Put back A and B. The only outward jumps from the 36 coloured primes
    are D to A, E to A and C to B. -/
theorem three_exits (p q : Point) :
    (p ∈ firstRoom ∧ q ∉ firstRoom ∧ Edge GPrime 36 p q) ↔
      (p = D ∧ q = A) ∨ (p = E ∧ q = A) ∨ (p = C ∧ q = B) := by
  have h : sealed firstRoom [A,B] 36 = true := six_checks.1
  rw [sealed,Bool.and_eq_true,decide_eq_true_eq,List.all_eq_true] at h
  constructor
  · rintro ⟨hp,off,e⟩
    have t := h.2 p hp
    rw [Bool.and_eq_true,Bool.and_eq_true,decide_eq_true_eq,List.all_eq_true] at t
    have named := (of_decide_eq_true (t.2 q (captured t.1.2 e))).resolve_left off
    have exits : ∀ a ∈ firstRoom, ∀ b ∈ [A,B], distSq a b ≤ 36 →
        (a = D ∧ b = A) ∨ (a = E ∧ b = A) ∨ (a = C ∧ b = B) := by
      decide +kernel
    exact exits p hp q named e.2.2.2
  · rintro (⟨rfl,rfl⟩|⟨rfl,rfl⟩|⟨rfl,rfl⟩) <;>
      exact ⟨by decide +kernel,by decide +kernel,
        prime (by decide +kernel),prime (by decide +kernel),by decide +kernel,by decide +kernel⟩

end TileOp.Thirty
