import Enclosure

/-!
# How much can a jump change the price?

Each column lists heights and their labels, in increasing order of
height. For each of the seven horizontal displacements to the right,
including zero, slide a window up the neighbouring column. Check each
pair in the window in both directions. Every jump occurs in at least
one of these comparisons, even a jump straight up or down.
-/

namespace TileOp.Enclosure.Price
open Radial

set_option Elab.async false

abbrev Rates := Nat → List (Nat × Nat)

private abbrev Entry := Nat × Nat

/-- Demand strictly increasing heights, starting at a lower bound. -/
private def rising : Nat → List Entry → Bool
  | _, [] => true
  | n, p::s => Nat.ble n p.1 && rising (p.1+1) s

private theorem lower {s : List Entry} {p : Entry} {n : Nat}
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

/-- Stop as soon as the next point is above the window. -/
private def window (d : Nat) (p : Entry) : List Entry → Bool
  | [] => true
  | q::s => Nat.blt (p.1+d) q.1 ||
      (Nat.ble p.2 (q.2+1) && Nat.ble q.2 (p.2+1) && window d p s)

private theorem window_sound {p q : Entry} {s : List Entry} {d n : Nat}
    (ok : window d p s = true) (order : rising n s = true)
    (m : q ∈ s) (hi : q.1 ≤ p.1+d) :
    p.2 ≤ q.2+1 ∧ q.2 ≤ p.2+1 := by
  induction s generalizing n with
  | nil => cases m
  | cons r s ih =>
    rw [rising, Bool.and_eq_true] at order
    simp only [window, Bool.or_eq_true, Bool.and_eq_true, Nat.blt_eq, Nat.ble_eq] at ok
    rcases List.mem_cons.mp m with rfl | later
    · omega
    · have h := lower order.2 later
      exact ih (ok.resolve_left (by omega)).2 order.2 later

/-- Discard points below the window. They will never be needed again. -/
private def sweep (d : Nat) : List Entry → List Entry → Bool
  | [], _ => true
  | p::s, t =>
    let rest := t.dropWhile fun q => Nat.blt (q.1+d) p.1
    window d p rest && sweep d s rest

private theorem sweep_sound {p q : Entry} {s t : List Entry} {d i j : Nat}
    (ok : sweep d s t = true) (left : rising i s = true) (right : rising j t = true)
    (a : p ∈ s) (b : q ∈ t) (lo : p.1 ≤ q.1+d) (hi : q.1 ≤ p.1+d) :
    p.2 ≤ q.2+1 ∧ q.2 ≤ p.2+1 := by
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
      · have h' := lower left.2 h
        omega
    rw [← List.takeWhile_append_dropWhile (p := old) (l := t)] at b
    rcases List.mem_append.mp b with discarded | kept
    · have h := List.all_eq_true.mp List.all_takeWhile q discarded
      simp only [old, Nat.blt_eq] at h
      omega
    · rcases List.mem_cons.mp a with rfl | later
      · exact window_sound ok.1 order kept hi
      · exact ih ok.2 left.2 order later kept

private def offsets : List (Nat × Nat) := [(0,6),(1,5),(2,5),(3,5),(4,4),(5,3),(6,0)]

private theorem widths : ∀ k : Fin 7, ∃ e ∈ offsets, e.1 = k.val ∧
    36 - ((0 : Int) - k.val)^2 < ((e.2 : Int)+1)^2 := by decide +kernel

def agrees (f : Rates) (x : Nat) : Bool :=
  let s := f x
  s.isEmpty || (rising 0 s && offsets.all fun e =>
    let t := f (x+e.1)
    rising 0 t && sweep e.2 s t)

private theorem forward {f : Rates} {x u y v a b : Nat}
    (ok : agrees f x = true) (le : x ≤ u) (p : (y,a) ∈ f x) (q : (v,b) ∈ f u)
    (d : distSq ((x : Int),y) ((u : Int),v) ≤ 36) :
    a ≤ b+1 ∧ b ≤ a+1 := by
  simp only [agrees, Bool.or_eq_true, List.isEmpty_iff, Bool.and_eq_true,
    List.all_eq_true] at ok
  rcases ok with empty | ⟨order,done⟩
  · simp [empty] at p
  have col := (bounds_of_distSq (C := 6) (by decide) (by decide) d).1
  dsimp at col
  obtain ⟨e,m,index,width⟩ := widths ⟨u-x,by omega⟩
  change e.1 = u-x at index
  have diff : (x : Int) - u = 0 - ((u-x : Nat) : Int) := by omega
  rw [← diff] at width
  have vertical : distSq (0,y) (0,v) ≤ 36 - ((x : Int) - u)^2 := by
    simp only [distSq, Int.sub_self] at d ⊢
    omega
  have bound := (bounds_of_distSq (Int.natCast_nonneg e.2) width vertical).2
  dsimp at bound
  have h := done e m
  rw [show x+e.1 = u by omega] at h
  exact sweep_sound h.2 order h.1 p q (by dsimp; omega) (by dsimp; omega)

theorem adjacent {f : Rates} {x u y v a b : Nat}
    (ok : agrees f (min x u) = true) (p : (y,a) ∈ f x) (q : (v,b) ∈ f u)
    (d : distSq ((x : Int),y) ((u : Int),v) ≤ 36) : a ≤ b+1 := by
  rcases Nat.le_total x u with h | h
  · rw [Nat.min_eq_left h] at ok
    exact (forward ok h p q d).1
  · rw [Nat.min_eq_right h] at ok
    rw [distSq_symm] at d
    exact (forward ok h q p d).2

end TileOp.Enclosure.Price
