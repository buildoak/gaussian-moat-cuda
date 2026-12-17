import TileOp.Cuts40

/-!
# The road through the neighbour's farm

How many times must we cross from one piece to the other? Keep the
distance in the graph of contact groups, with all the inner marks
as sources. Every step on a real prime walk costs at least the
increase in this distance. The last two sections use the recorded
bounds for zero and one crossing and a separate two-crossing walk.

Coordinates are folded throughout. The cut is just before column
453571247. Its number in Cuts40 is the number of the piece on its left.
-/

namespace TileOp.Farms

open Radial Overgraph OneJump Cuts40

set_option Elab.async false

abbrev cut : Int := 47
abbrev fence : Int := boundary (cut+1)
def before : Point := (453583638,724835065)
def once : Point := (453555833,724903880)
def finish : Point := (453587839,724926140)

theorem side :
    fence = 453571247 ∧ In 48 before ∧ In 47 once ∧ In 48 finish ∧
    finish.1 - fence = 16592 ∧
    normSq before < normSq once ∧ normSq once < normSq finish := by
  unfold In
  decide

def Last (p : Point) (w : Int) : Prop :=
  SqrtSumLE ((inner+w)^2) (normSq p) 40 ∧
  ¬ SqrtSumLE ((inner+w+1)^2) (normSq p) 40

theorem widths :
    Last before 57891 ∧ Last once 101478 ∧ Last finish 137325 ∧
    (137325-57891 : Int) = 79434 := by
  unfold Last
  decide

/-- The fee for one jump depends solely on whether it changes side. -/
def fee (p q : Point) : Nat :=
  if (p.1 < fence) ↔ (q.1 < fence) then 0 else 1

theorem two_jumps :
    fee (453571249,724797114) (453571243,724797112) = 1 ∧
    distSq (453571249,724797114) (453571243,724797112) = 40 ∧
    fee (453571244,724883391) (453571249,724883390) = 1 ∧
    distSq (453571244,724883391) (453571249,724883390) = 26 := by decide

/-- Count crossings of this fence. No restriction on the piece in
    which we start, on the path length, or on revisiting a vertex. -/
inductive Cost (P : Point → Prop) : Nat → Point → Prop
  | start {p} : Inner P 40 inner wide p → Cost P 0 p
  | step {p q n} : Cost P n p → Edge (Ring P inner wide) 40 p q →
      Cost P (n + fee p q) q

variable {p q : Point} {n : Nat} {level : Point → Nat}

theorem keep (w : Cost (Oct GPrime) n p) : Cost (Kept inner) n p := by
  induction w with
  | start h => exact .start ⟨coverage (by decide) _ h.1,h.2⟩
  | step _ jump ih =>
    exact .step ih ⟨coverage (by decide) _ jump.1,
      coverage (by decide) _ jump.2.1,jump.2.2⟩

/-- Give every point in a local component the level of its group.
    Levels may be truncated at 2. The triangle inequalities are only
    needed on jumps that stay in or connect the groups in this join. -/
structure Levels (level : Point → Nat) : Prop where
  source : ∀ p, Group cut p → Mark p → level p = 0
  increase : ∀ p q, Group cut p → Group cut q → Jump p q →
    level q ≤ level p + fee p q

theorem lower (sep : Separate cut) (labels : Levels level)
    (w : Cost (Kept inner) n p) (last : Group cut p) : level p ≤ n := by
  induction w with
  | start h => exact Nat.le_of_eq (labels.source _ last h)
  | @step a b j _ edge ih =>
    have prev := closed_pair sep last (edge_symm _ _ _ _ edge)
    exact Nat.le_trans (labels.increase a b prev last edge)
      (Nat.add_le_add_right (ih prev) _)

/-- These are facts taken from the joined contact lists.
    Bounds on group maxima refer to the *whole* local component. -/
structure Reports (level : Point → Nat) : Prop extends Levels level where
  separate : Separate cut
  target : Group cut finish
  zero : ∀ p, Group cut p → Site p → level p = 0 → normSq p ≤ normSq before
  one : ∀ p, Group cut p → Site p → level p ≤ 1 → normSq p ≤ normSq once

theorem landing {P : Point → Prop} (w : Cost P n p) : Ring P inner wide p := by
  cases w with
  | start h => exact h.1
  | step _ jump => exact jump.2.1

theorem no_change (data : Reports level) (hit : Group cut p)
    (walk : Cost (Oct GPrime) 0 p) : normSq p ≤ normSq before := by
  have w := keep walk
  have bound := lower data.separate data.toLevels w hit
  exact data.zero p hit (landing w) (by omega)

/-- Even if a walk begins on the left, a single change will not do. -/
theorem at_least_two (data : Reports level)
    (walk : Cost (Oct GPrime) n finish) : 2 ≤ n := by
  have w := keep walk
  have bound := lower data.separate data.toLevels w data.target
  have strict : normSq once < normSq finish := by decide
  apply Nat.le_of_not_gt
  intro small
  exact Int.not_le.mpr strict (data.one finish data.target (landing w) (by omega))

theorem minimum (data : Reports level) (walk : Cost (Oct GPrime) 2 finish) :
    Cost (Oct GPrime) 2 finish ∧
    ∀ m, Cost (Oct GPrime) m finish → 2 ≤ m :=
  ⟨walk,fun _ => at_least_two data⟩

end TileOp.Farms
