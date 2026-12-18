import Confined
import FortyTwo

/-!
# Eight extra jumps

Take the 8,415-jump walk in two.json. Count the departure as point zero.
At point 2,666 the two routes part company. They meet again at point
2,700 of the old walk, point 2,708 of the new one. There are 5,715 jumps
still to go. Keep those, too.

This proves two upper bounds. No minimality assumption enters either one.
-/

namespace TileOp.Splice
open Radial Walk NearAxis

set_option Elab.async false
set_option maxRecDepth 16384

/-- The point at index i ends the first walk and starts the second.
    Each list records only where we land, so there is no duplicate jump. -/
private theorem cut {K ri ro : Int} {p q z : Point} {n i : Nat} {xs : List Point}
    (h : Checked K ri ro p n xs q) (at_i : (p :: xs)[i]? = some z) :
    Checked K ri ro p i (xs.take i) z ∧ Checked K ri ro z (n - i) (xs.drop i) q := by
  induction i generalizing p n xs with
  | zero =>
    have eq : p = z := Option.some.inj at_i
    subst z
    exact ⟨.stop h.first, h⟩
  | succ i ih =>
    cases h with
    | stop => simp at at_i
    | jump e tail =>
      simp only [List.getElem?_cons_succ] at at_i
      obtain ⟨left, right⟩ := ih tail at_i
      rw [Nat.succ_sub_succ_eq_sub]
      exact ⟨.jump e left, right⟩

noncomputable def approach := PaperRoute.landings.take 2666
noncomputable def direct := (PaperRoute.landings.drop 2666).take 34
noncomputable def finish := (PaperRoute.landings.drop 2666).drop 34

theorem original : (approach ++ direct) ++ finish = PaperRoute.landings := by
  unfold approach direct finish
  rw [List.append_assoc, List.take_append_drop, List.take_append_drop]

theorem pieces :
    Checked 40 60000000 60032768 (269,60000006) 2666 approach (444,60010405) ∧
    Checked 40 60000000 60032768 (444,60010405) 34 direct (442,60010533) ∧
    Checked 40 60000000 60032768 (442,60010533) 5715 finish (175,60032762) := by
  obtain ⟨a, tail⟩ :=
    cut (i := 2666) (z := (444,60010405)) PaperRoute.route (by decide +kernel)
  obtain ⟨b, c⟩ := cut (i := 34) (z := (442,60010533)) tail (by decide +kernel)
  exact ⟨a, b, c⟩

/-- The endpoints here are farther apart than P and Q. The new leg can
    leave the old walk before P and rejoin it after Q. -/
theorem middle :
    Checked 40 60000000 60032768 (444,60010405) 34 direct (442,60010533) ∧
    Checked 40 60000000 60032768 (444,60010405) 42 around (442,60010533) :=
  ⟨pieces.2.1, forty_two⟩

/-- In these two pieces we can read off P, Z, Q and the consecutive pair U, V. -/
theorem windows :
    (((444,60010405) :: direct).drop 14).take 3 =
      [(449,60010446), (450,60010451), (449,60010454)] ∧
    (((444,60010405) :: around).drop 16).take 2 = [(497,60010428), (497,60010432)] :=
  by decide +kernel

theorem widths :
    Within 450 ((444,60010405) :: direct) [(450,60010451)] ∧
    Within 497 ((444,60010405) :: around) [(497,60010428), (497,60010432)] :=
  ⟨⟨by decide +kernel, by decide +kernel⟩, ⟨by decide +kernel, by decide +kernel⟩⟩

theorem totals :
    2666 + 34 + 5715 = 8415 ∧ 2666 + 42 + 5715 = 8423 ∧ 8423 - 8415 = 8 :=
  by decide

noncomputable def rerouted := (approach ++ around) ++ finish

theorem joined :
    Checked 40 60000000 60032768 (269,60000006) 8423 rerouted (175,60032762) :=
  (pieces.1.append forty_two).append pieces.2.2

/-- Check the entire route, including the common ends. -/
theorem clean :
    ∀ p ∈ (269,60000006) :: rerouted, p.1 ≤ 518 ∧ p ≠ (450,60010451) := by
  have test : ((269,60000006) :: rerouted).all
      (fun p => decide (p.1 ≤ 518 ∧ p ≠ (450,60010451))) = true := by decide +kernel
  exact fun p hp => of_decide_eq_true (List.all_eq_true.mp test p hp)

theorem collars :
    SqrtSumLE (normSq (269,60000006)) (60000000 ^ 2) 40 ∧
    SqrtSumLE (60032768 ^ 2) (normSq (175,60032762)) 40 := by decide

theorem ordinary :
    ∃ xs, Checked 40 60000000 60032768 (269,60000006) 8415 xs (175,60032762) ∧
      ∀ p ∈ (269,60000006) :: xs, p.1 ≤ 518 :=
  ⟨PaperRoute.landings, PaperRoute.route,
    fun p hp => Int.le_trans (PaperRoute.stays p hp) (by decide)⟩

theorem without_Z :
    ∃ xs, Checked 40 60000000 60032768 (269,60000006) 8423 xs (175,60032762) ∧
      ∀ p ∈ (269,60000006) :: xs, p.1 ≤ 518 ∧ p ≠ (450,60010451) :=
  ⟨rerouted, joined, clean⟩

end TileOp.Splice
