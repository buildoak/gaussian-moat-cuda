import TileOp.Walk
import TileOp.Theorem
import TileOp.Boundary

/-!
# The K36 calibration at fixed inner radius 80,000,000

A checked crossing supplies one side of the bracket without a campaign
hypothesis. A complete, faithful negative one unit farther out supplies
the other side conditionally. All widths in this file are integers.
-/

namespace TileOp.Walk
open Radial

/-- Move just the outer circle. Only widths above 12 have disjoint collars. -/
def Calibration (w : Nat) : Prop :=
  Crosses GPrime 36 80000000 (80000000 + (w : Int))

/-- For this implication only the wider crossing is needed. -/
theorem narrower {w W : Nat} (wide : Calibration W) (gap : 12 < w) (le : w ≤ W) :
    Calibration w := by
  unfold Calibration at *
  refine crossing_narrow (by decide) (by decide) (by omega) ?_ (by omega) wide
  exact Int.lt_of_lt_of_le (by decide : (36 : Int) < 13 ^ 2)
    (sq_mono (by decide) (by omega))

/-- The 256-by-256 deployment imposes a much stronger lower bound on width
    than the graph itself does. Every calibration width passes it. -/
def shell (w : Nat) (lo : 15782 ≤ w) : Annulus where
  K := 36
  r := 80000000
  R := 80000000 + w
  S := 256
  jump := by decide
  inner_pos := by decide
  radii := by omega
  spacing := by
    change 2 * Grid.floorRoot 36 < 256
    rw [Annulus.margin_eq (n := 36) (c := 6) (by decide) (by decide)]
    decide
  width := by
    intro short
    have impossible : ¬ SqrtSumLE (15782 ^ 2) (2 * 256 ^ 2) (4 * 36) := by decide
    exact impossible (short.mono (by decide) (by decide)
      (sq_mono (by decide) (by omega)) (by decide) (by decide))

variable {w W : Nat}

theorem shell_arithmetic (lo : 15782 ≤ w) (hi : w ≤ 15790) :
    (shell w lo).ArithmeticDomain := by
  refine ⟨(by decide : 100 ≤ (80000000 : Nat)), ?_, (by decide : (36 : Int) ≤ 80000000 ^ 2)⟩
  change Sieve.Supported (80000000 + w) 256 (Grid.floorRoot 36)
  rw [Annulus.margin_eq (n := 36) (c := 6) (by decide) (by decide), Sieve.radius_limit]
  omega

/-- All nine grids have the same number of columns. Their row counts differ. -/
theorem shell_columns (lo : 15782 ≤ w) (hi : w ≤ 15790) :
    (shell w lo).columns = 221015 := by
  apply Annulus.columns_eq (m := 221014)
  · change (221014 * 256) * (221014 * 256) ≤ (80000000 + w) * (80000000 + w) / 2
    have := Nat.mul_self_le_mul_self (show 80015782 ≤ 80000000 + w by omega)
    omega
  · change (80000000 + w) * (80000000 + w) / 2 < (221015 * 256) * (221015 * 256)
    have := Nat.mul_self_le_mul_self (show 80000000 + w ≤ 80015790 by omega)
    omega

/-- This hypothesis concerns the complete mathematical scan. Merely reading
    the text MOAT from an implementation cannot discharge it. -/
def CompleteNegative (w : Nat) (lo : 15782 ≤ w) : Prop :=
  (shell w lo).Reported 221015 false

theorem no_crossing (lo : 15782 ≤ w) (hi : w ≤ 15790)
    (negative : CompleteNegative w lo) : ¬ Calibration w := by
  have complete : (shell w lo).Reported (shell w lo).columns false := by
    rw [shell_columns lo hi]
    exact negative
  intro yes
  apply Bool.false_ne_true
  apply (((shell w lo).reported_complete false).mp complete).mpr
  change Crosses GPrime 36 80000000 ((80000000 + w : Nat) : Int)
  rw [Int.natCast_add]
  exact yes

/-- Exact integer-width cut, conditional only on the negative once the
    crossing at W has been proved. Applies also to widths outside the probe. -/
theorem integer_cut (lo : 15782 ≤ W) (hi : W ≤ 15789) (yes : Calibration W)
    (negative : CompleteNegative (W + 1) (by omega)) {v : Nat} (gap : 12 < v) :
    Calibration v ↔ v ≤ W := by
  constructor
  · intro positive
    apply Nat.le_of_not_gt
    intro lt
    exact no_crossing (w := W + 1) (by omega) (by omega) negative
      (narrower positive (by omega) lt)
  · exact narrower yes gap

/-- If the detector answer is not assumed, the arithmetic still shows why
    keeping the *same end point* of the old route is insufficient at 15,783.
    Another route, or an extension, would have to be checked separately. -/
theorem calibration_last :
    normSq (6707371,79734156) - 80015776 ^ 2 = 49881801 ∧
    80015777 ^ 2 - normSq (6707371,79734156) = 110149752 ∧
    ¬ SqrtSumLE (80015783 ^ 2) (normSq (6707371,79734156)) 36 := by decide

end TileOp.Walk

/-!
## Boundary interval audits

These are additional exact arithmetic checks. They are separate from the
crossing and threshold theorems. A square norm cannot come from an off-axis
prime. It could come from an axis prime, so we check that case explicitly.
-/

namespace TileOp.Walk
open Radial Boundary

private theorem axis_root {u : Int} {s : Nat} (e : u ^ 2 = (s : Int) ^ 2) :
    u.natAbs = s := by
  have same : (u.natAbs : Int) ^ 2 = (s : Int) ^ 2 := by
    rcases Int.natAbs_eq u with h | h <;> grind
  rcases Nat.lt_trichotomy u.natAbs s with lt | eq | gt
  · have := sq_strict (x := (u.natAbs : Int)) (y := s) (by omega) (by omega)
    omega
  · exact eq
  · have := sq_strict (x := (s : Int)) (y := u.natAbs) (by omega) (by omega)
    omega

private theorem square_axis {p : Point} {s : Nat} (hp : GPrime p) (large : 1 < s)
    (sq : normSq p = (s : Int) ^ 2) : s % 4 = 3 ∧ IsPrime s := by
  rcases hp with ⟨_, _, prime⟩ | ⟨zero, prime, three⟩ | ⟨zero, prime, three⟩
  · have eq : (s : Int) ^ 2 = ((s * s : Nat) : Int) := by
      rw [Int.natCast_mul]
      grind
    have h : IsPrime (s * s) := by simpa [sq, eq] using prime
    have := h.2 s (Nat.dvd_mul_right s s)
    have := Nat.mul_lt_mul_of_pos_left large (by omega : 0 < s)
    omega
  · have eq := axis_root (s := s) (u := p.2) (by simpa [normSq, zero] using sq)
    exact eq ▸ (show p.2.natAbs % 4 = 3 ∧ IsPrime p.2.natAbs from ⟨three, prime⟩)
  · have eq := axis_root (s := s) (u := p.1) (by simpa [normSq, zero] using sq)
    exact eq ▸ (show p.1.natAbs % 4 = 3 ∧ IsPrime p.1.natAbs from ⟨three, prime⟩)

private theorem square_clean {r R : Nat} (lo : 6 < r) (hi : 7 < R)
    (inside : ¬ ((r + 6) % 4 = 3 ∧ IsPrime (r + 6)))
    (outside : ¬ ((R - 6) % 4 = 3 ∧ IsPrime (R - 6))) :
    Clean 36 r R := by
  intro p hp bad
  obtain ⟨i, o⟩ := square_bands (t := 6) (r := r) (R := R)
    (by decide) (by omega) (by omega) (normSq p)
  rcases bad with h | h
  · rcases i.mp h with below | sq
    · have := square_mod_four ((r : Int) + 6)
      have := gprime_norm hp
      omega
    · apply inside
      apply square_axis hp (by omega)
      rwa [show ((r + 6 : Nat) : Int) = (r : Int) + 6 by omega]
  · apply outside
    apply square_axis hp (by omega)
    rw [show ((R - 6 : Nat) : Int) = (R : Int) - 6 by omega]
    exact o.mp h

/-- Of the nine possible outer square roots, two are 3 modulo 4.
    Their small divisors 4,673 and 19 rule them out as axis primes. -/
theorem shell_clean {w : Nat} (lo : 15782 ≤ w) (hi : w ≤ 15790) :
    Clean 36 80000000 (80000000 + (w : Int)) := by
  rw [show 80000000 + (w : Int) = ((80000000 + w : Nat) : Int) by omega]
  apply square_clean (r := 80000000) (R := 80000000 + w)
    (by decide) (by omega) (by intro h; omega)
  rintro ⟨three, prime⟩
  have cases : 80000000 + w - 6 = 80015779 ∨ 80000000 + w - 6 = 80015783 := by omega
  rcases cases with eq | eq
  · rw [eq] at prime
    have := prime.2 4673 (by decide)
    omega
  · rw [eq] at prime
    have := prime.2 19 (by decide)
    omega

theorem appendix_clean : Clean 36 73339843 73372611 :=
  square_clean (r := 73339843) (R := 73372611)
    (by decide) (by decide) (by intro h; omega) (by intro h; omega)

theorem edge_clean :
    Clean 36 66869528 66902296 ∧ Clean 36 66869528 66935064 :=
  ⟨square_clean (r := 66869528) (R := 66902296)
    (by decide) (by decide) (by intro h; omega) (by intro h; omega),
   square_clean (r := 66869528) (R := 66935064)
    (by decide) (by decide) (by intro h; omega) (by intro h; omega)⟩

/-!
## The adjacent widths in December

The negative run reports 221,015 columns and 15,450,740 active jobs.
Its 512 checked tiles are a sample. The optional proof in paths/ counts
all the jobs geometrically. Neither a matching count nor a passing sample
establishes what every job returned, so the negative remains a hypothesis.
-/

/-- The arithmetic guards and boundary exclusions for the wider shell
    do not depend on the outcome of either scan. -/
theorem adjacent_geometry :
    (shell 15788 (by decide)).ArithmeticDomain ∧
    (shell 15788 (by decide)).columns = 221015 ∧
    Clean 36 80000000 80015788 :=
  ⟨shell_arithmetic (w := 15788) (by decide) (by decide),
    shell_columns (w := 15788) (by decide) (by decide),
    shell_clean (w := 15788) (by decide) (by decide)⟩

/-- Once the path to width 15,787 is in hand, the missing mathematical
    fact is exactly a faithful complete negative one unit farther out. -/
theorem last_width_iff (positive : Calibration 15787) :
    (∀ v : Nat, 12 < v → (Calibration v ↔ v ≤ 15787)) ↔
      CompleteNegative 15788 (by decide) := by
  constructor
  · intro last
    have no : ¬ Calibration 15788 :=
      fun h => (by decide : ¬ 15788 ≤ 15787) ((last 15788 (by decide)).mp h)
    let a := shell 15788 (by decide)
    have missing : ¬ a.crossing := no
    have report : a.Reported a.columns false := (a.reported_complete false).mpr
      ⟨fun f => (Bool.false_ne_true f).elim, fun yes => (missing yes).elim⟩
    have cols : a.columns = 221015 := adjacent_geometry.2.1
    rw [cols] at report
    exact report
  · intro negative v gap
    exact integer_cut (W := 15787) (by decide) (by decide) positive negative gap

end TileOp.Walk
