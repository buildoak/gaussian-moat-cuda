import TileOp.Walk

/-!
# One row of the corridor

Read across the strip instead of up it. To test possible jumps from
row t to each of the next six rows we move an interval along the
second row. Once a dot has fallen off the left it cannot reappear.

The same sweep as in Appendix F.10 works at squared limit 40 with
a different table of widths. We check the order once on each row.
-/

namespace TileOp.Corridor
open Radial

set_option Elab.async false

abbrev Rates := Nat → List (Nat × Nat)

private abbrev Entry := Nat × Nat

/-- Demand strictly increasing positions, starting at a lower bound. -/
def rising : Nat → List Entry → Bool
  | _, [] => true
  | n, p::s => Nat.ble n p.1 && rising (p.1+1) s

private theorem from_left {s : List Entry} {p : Entry} {n : Nat}
    (ok : rising n s = true) (m : p ∈ s) : n ≤ p.1 := by
  induction s generalizing n with
  | nil => cases m
  | cons q s ih =>
    rw [rising, Bool.and_eq_true, Nat.ble_eq] at ok
    rcases List.mem_cons.mp m with rfl | later
    · exact ok.1
    · have h := ih ok.2 later
      omega

private theorem suffix {s : List Entry} {n : Nat} (ok : rising n s = true)
    (test : Entry → Bool) : ∃ k, rising k (s.dropWhile test) = true := by
  induction s generalizing n with
  | nil => exact ⟨n,ok⟩
  | cons p s ih =>
    by_cases h : test p = true
    · rw [rising, Bool.and_eq_true] at ok
      simpa [h] using ih ok.2
    · exact ⟨n,by simpa [h] using ok⟩

/-- Stop as soon as the next point is to the right of the window. -/
private def window (d : Nat) (p : Entry) : List Entry → Bool
  | [] => true
  | q::s => Nat.blt (p.1+d) q.1 ||
      (Nat.ble p.2 (q.2+2) && Nat.ble q.2 (p.2+2) && window d p s)

private theorem window_sound {p q : Entry} {s : List Entry} {d n : Nat}
    (ok : window d p s = true) (order : rising n s = true)
    (m : q ∈ s) (hi : q.1 ≤ p.1+d) :
    p.2 ≤ q.2+2 ∧ q.2 ≤ p.2+2 := by
  induction s generalizing n with
  | nil => cases m
  | cons r s ih =>
    rw [rising, Bool.and_eq_true] at order
    simp only [window, Bool.or_eq_true, Bool.and_eq_true, Nat.blt_eq, Nat.ble_eq] at ok
    rcases List.mem_cons.mp m with rfl | later
    · omega
    · have h := from_left order.2 later
      exact ih (ok.resolve_left (by omega)).2 order.2 later

/-- Discard points to the left of the window. They will never be needed again. -/
private def sweep (d : Nat) : List Entry → List Entry → Bool
  | [], _ => true
  | p::s, t =>
    let rest := t.dropWhile fun q => Nat.blt (q.1+d) p.1
    window d p rest && sweep d s rest

private theorem sweep_sound {p q : Entry} {s t : List Entry} {d i j : Nat}
    (ok : sweep d s t = true) (left : rising i s = true) (right : rising j t = true)
    (a : p ∈ s) (b : q ∈ t) (lo : p.1 ≤ q.1+d) (hi : q.1 ≤ p.1+d) :
    p.2 ≤ q.2+2 ∧ q.2 ≤ p.2+2 := by
  induction s generalizing i j t with
  | nil => cases a
  | cons r s ih =>
    rw [rising, Bool.and_eq_true] at left
    rw [sweep, Bool.and_eq_true] at ok
    let old := fun z : Entry => Nat.blt (z.1+d) r.1
    obtain ⟨k,order⟩ := suffix right old
    have rp : r.1 ≤ p.1 := by
      rcases List.mem_cons.mp a with rfl | h
      · exact Nat.le_refl _
      · have h' := from_left left.2 h
        omega
    rw [← List.takeWhile_append_dropWhile (p := old) (l := t)] at b
    rcases List.mem_append.mp b with discarded | kept
    · have h := List.all_eq_true.mp List.all_takeWhile q discarded
      simp only [old, Nat.blt_eq] at h
      omega
    · rcases List.mem_cons.mp a with rfl | later
      · exact window_sound ok.1 order kept hi
      · exact ih ok.2 left.2 order later kept

/-- (distance between rows, horizontal reach). The zero handles
    the entire row itself. -/
private def offsets : List (Nat × Nat) := [(0,6),(1,6),(2,6),(3,5),(4,4),(5,3),(6,2)]

private theorem widths : ∀ k : Fin 7, ∃ e ∈ offsets, e.1 = k.val ∧
    40 - ((0 : Int) - k.val)^2 < ((e.2 : Int)+1)^2 := by decide +kernel

def agrees (f : Rates) (t : Nat) : Bool :=
  let s := f t
  rising 0 s && offsets.all fun e => sweep e.2 s (f (t+e.1))

/-- t is the number of rows above the bottom of the strip. -/
def dot (x t : Nat) : Point := (x, (60000000 : Int) + t)

private theorem upward {f : Rates} {x u t v a b : Nat}
    (ok : agrees f t = true) (next : agrees f v = true) (le : t ≤ v)
    (p : (x,a) ∈ f t) (q : (u,b) ∈ f v)
    (d : distSq (dot x t) (dot u v) ≤ 40) :
    a ≤ b+2 ∧ b ≤ a+2 := by
  simp only [agrees, Bool.and_eq_true, List.all_eq_true] at ok next
  have rows := (bounds_of_distSq (C := 6) (by decide) (by decide) d).2
  simp only [dot] at rows
  obtain ⟨e,m,index,width⟩ := widths ⟨v-t,by omega⟩
  change e.1 = v-t at index
  have diff : (60000000 : Int) + t - (60000000 + v) = 0 - ((v-t : Nat) : Int) := by omega
  rw [← diff] at width
  have dx : distSq (x,0) (u,0) ≤ 40 - ((60000000 : Int) + t - (60000000 + v))^2 := by
    simp only [distSq, dot, Int.sub_self] at d ⊢
    omega
  have bound := (bounds_of_distSq (Int.natCast_nonneg e.2) width dx).1
  dsimp at bound
  have h := ok.2 e m
  rw [show t+e.1 = v by omega] at h
  exact sweep_sound h ok.1 next.1 p q (by dsimp; omega) (by dsimp; omega)

theorem adjacent {f : Rates} {x u t v a b : Nat}
    (ok : agrees f t = true) (next : agrees f v = true)
    (p : (x,a) ∈ f t) (q : (u,b) ∈ f v)
    (d : distSq (dot x t) (dot u v) ≤ 40) : b ≤ a+2 := by
  rcases Nat.le_total t v with h|h
  · exact (upward ok next h p q d).2
  · rw [distSq_symm] at d
    exact (upward next ok h q p d).1

end TileOp.Corridor
