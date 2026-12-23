import Crossing

/-!
# Where to start the walk in §6.2

The first point of the walk precedes the list of landings. After 42
jumps we are at landing 42, the 43rd prime. We inherit all primality
and jump proofs from the original walk. Only the lower radius changes.
-/

namespace TileOp.PaperRoute
open Radial Walk
set_option maxRecDepth 4096

variable {K a b r : Int} {x y z : Point} {xs ys : List Point} {n : Nat}

/-- Delete i initial jumps. The equation identifies the new first point
    and ensures that at least one point remains. -/
private theorem suffix (walk : Checked K a b x n xs z) (i : Nat)
    (cut : (x :: xs).drop i = y :: ys) : Checked K a b y (n - i) ys z := by
  induction walk generalizing i with
  | stop h =>
    cases i <;> simp at cut
    obtain ⟨rfl, rfl⟩ := cut
    exact .stop h
  | jump e tail ih =>
    cases i with
    | zero =>
      simp at cut
      obtain ⟨rfl, rfl⟩ := cut
      exact .jump e tail
    | succ i =>
      rw [Nat.succ_sub_succ_eq_sub]
      exact ih i cut

private def high (r : Int) (p : Point) : Bool := decide (r ^ 2 ≤ normSq p)

private theorem tighten (walk : Checked K a b x n xs z)
    (ok : (x :: xs).all (high r) = true) : Checked K r b x n xs z := by
  induction walk with
  | stop h =>
    rw [List.all_cons, Bool.and_eq_true] at ok
    exact .stop ⟨h.1, of_decide_eq_true ok.1, h.2.2⟩
  | jump e _ ih =>
    rw [List.all_cons, Bool.and_eq_true] at ok
    have tail := ih ok.2
    exact .jump ⟨⟨e.1.1, of_decide_eq_true ok.1, e.1.2.2⟩, tail.first, e.2.2⟩ tail

private theorem both (left : xs.all (high r) = true) (right : ys.all (high r) = true) :
    (xs ++ ys).all (high r) = true := by
  rw [List.all_append, left, right]
  rfl

/-- Descend the left branch without computing the lengths of large lists. -/
private theorem cutLeft {i : Nat} (left : (xs.drop i).all (high r) = true)
    (right : ys.all (high r) = true) : ((xs ++ ys).drop i).all (high r) = true := by
  rw [List.drop_append]
  exact both left (List.all_eq_true.mpr fun p hp =>
    List.all_eq_true.mp right p (List.mem_of_mem_drop hp))

set_option maxHeartbeats 2000000 in
/-- Check each block of at most 256 landings separately. Landing 42
    is the first point retained, so we skip only 41 landings here. -/
private theorem kept : (landings.drop 41).all (high 72739544) = true := by
  unfold landings
  -- Match the append tree before unfolding any of the coordinate lists.
  repeat' first
    | with_reducible apply cutLeft
    | with_reducible apply both
    | decide +kernel

theorem mayEntry :
    ((2525305, 72695588) :: landings).drop 41 =
      (2525264, 72695695) :: (2525264, 72695699) :: landings.drop 42 ∧
    normSq (2525264, 72695695) < 72739544 ^ 2 :=
  ⟨rfl, by decide⟩

theorem mayTrim :
    ((2525305, 72695588) :: landings).drop 42 = (2525264, 72695699) :: landings.drop 42 ∧
    Checked 36 72739544 72772312 (2525264, 72695699) 36912 (landings.drop 42)
      (2533144, 72728205) := by
  have cut : ((2525305, 72695588) :: landings).drop 42 =
      (2525264, 72695699) :: landings.drop 42 := rfl
  exact ⟨cut, tighten (suffix route 42 cut) kept⟩

theorem mayTrimCrossing : Crosses GPrime 36 72739544 72772312 :=
  mayTrim.2.crossing (by decide) (by decide)

/-- An open interval of half a thousandth on each side, in squared
    units of one ten-thousandth. Neither endpoint can be a tie. -/
def roundsTo (p : Point) (milli : Int) : Prop :=
  (10 * milli - 5) ^ 2 < 10 ^ 8 * normSq p ∧ 10 ^ 8 * normSq p < (10 * milli + 5) ^ 2

theorem mayDistances :
    roundsTo (2525264, 72695695) 72739542409 ∧
    roundsTo (2525264, 72695699) 72739546406 ∧
    normSq (2533144, 72728205) = 5295808621046761 ∧
    roundsTo (2533144, 72728205) 72772306690 := by
  unfold roundsTo
  decide

#check mayEntry
#check mayTrim
#check mayTrimCrossing
#check mayDistances
#print axioms mayEntry
#print axioms mayTrim
#print axioms mayTrimCrossing
#print axioms mayDistances
end TileOp.PaperRoute
