import Enclosure

/-!
# Divisors in a landing column

A whole interval of possible takeoffs may be hundreds of units long.
Skip it in one operation. Only the gaps between these intervals, within
the landing envelope, need witnesses. The input lists are normally
disjoint and increasing. The implication we prove needs no sorting
hypothesis on the input.
-/

namespace TileOp.Enclosure
open Radial

/-- Remove the takeoff intervals from one closed landing interval. -/
private def gaps (a b : Nat) : Spans → Spans
  | [] => if a ≤ b then [(a,b)] else []
  | i::s =>
      if b < i.1 then (if a ≤ b then [(a,b)] else []) else
      let tail := gaps (max a (i.2+1)) b s
      if a < i.1 then (a,i.1-1)::tail else tail

private theorem gaps_cover {s : Spans} {a b : Nat} {y : Int}
    (lo : (a : Int) ≤ y) (hi : y ≤ (b : Int)) :
    Mem s y ∨ Mem (gaps a b s) y := by
  have ab : a ≤ b := by omega
  induction s generalizing a with
  | nil =>
      rw [gaps,if_pos ab]
      exact .inr ⟨(a,b),by simp,lo,hi⟩
  | cons i s ih =>
      rw [gaps]
      by_cases endBefore : b < i.1
      · rw [if_pos endBefore,if_pos ab]
        exact .inr ⟨(a,b),by simp,lo,hi⟩
      rw [if_neg endBefore]
      by_cases left : y < (i.1 : Int)
      · rw [if_pos (by omega : a < i.1)]
        exact .inr ⟨(a,i.1-1),by simp,lo,by dsimp; omega⟩
      by_cases here : y ≤ (i.2 : Int)
      · exact .inl ⟨i,by simp,by omega,here⟩
      rcases ih (a:=max a (i.2+1)) (by omega) (by omega) with prev|tail
      · obtain ⟨k,m,yk⟩ := prev
        exact .inl ⟨k,List.mem_cons_of_mem i m,yk⟩
      right
      dsimp only
      split
      · obtain ⟨k,m,yk⟩ := tail
        exact ⟨k,List.mem_cons_of_mem _ m,yk⟩
      · exact tail

private def proper (x y d : Nat) : Bool :=
  let n := x*x + y*y
  Nat.ble 1 x && Nat.ble 1 y && Nat.ble 2 d && Nat.ble (d+1) n && Nat.beq (n%d) 0

private theorem proper_sound {x y d : Nat} (h : proper x y d = true) :
    ¬ GPrime (x,y) := by
  simp only [proper, Bool.and_eq_true, Nat.ble_eq, Nat.beq_eq] at h
  obtain ⟨⟨⟨⟨hx,hy⟩,lo⟩,hi⟩,dvd⟩ := h
  rintro (⟨_,_,p⟩ | ⟨axis,_⟩ | ⟨axis,_⟩)
  · have eq : (normSq (x,y)).toNat = x*x + y*y := by
      simp only [normSq, ← Int.natCast_pow, ← Int.natCast_add, Int.toNat_natCast,
        Nat.pow_two]
    rw [eq] at p
    exact (p.2 d (Nat.dvd_of_mod_eq_zero dvd)).elim (Nat.ne_of_gt lo) (Nat.ne_of_lt hi)
  · change (x : Int) = 0 at axis
    omega
  · change (y : Int) = 0 at axis
    omega

/-- Consume one divisor for each remaining lattice site. -/
private def scan (x : Nat) : List Nat → Spans → Bool
  | [], [] => true
  | d::ds, (a,b)::s =>
      proper x a d && scan x ds (if a < b then (a+1,b)::s else s)
  | _, _ => false

private theorem scan_sound {x : Nat} {ds : List Nat} {s : Spans}
    (ok : scan x ds s = true) {y : Int} (mem : Mem s y) : ¬ GPrime (x,y) := by
  induction ds generalizing s with
  | nil =>
      cases s with
      | nil => simp [Mem] at mem
      | cons => simp [scan] at ok
  | cons d ds ih =>
      cases s with
      | nil => simp [Mem] at mem
      | cons i s =>
          obtain ⟨a,b⟩ := i
          rw [scan,Bool.and_eq_true] at ok
          obtain ⟨j,m,lo,hi⟩ := mem
          rcases List.mem_cons.mp m with rfl|m
          · dsimp at lo hi
            by_cases eq : y = (a : Int)
            · rw [eq]
              exact proper_sound ok.1
            · apply ih ok.2
              rw [if_pos (by omega : a < b)]
              exact ⟨(a+1,b),by simp,by dsimp; omega,hi⟩
          · apply ih ok.2
            refine ⟨j,?_,lo,hi⟩
            split
            · exact List.mem_cons_of_mem _ m
            · exact m

/-- One proper divisor per site in the envelope outside the takeoff
    intervals. Include 2 for even norms. -/
def defend (x : Nat) (r : Column) (ds : List Nat) : Bool :=
  scan x ds (r.outside.flatMap fun i => gaps i.1 i.2 r.inside)

theorem defend_sound {x : Nat} {r : Column} {ds : List Nat}
    (h : defend x r ds = true) : Defended x r := by
  rintro y ⟨i,mem,lo,hi⟩ prime
  rcases gaps_cover (s:=r.inside) lo hi with saved|⟨k,m,a,b⟩
  · exact saved
  · exact False.elim (scan_sound h (y:=y)
      ⟨k,List.mem_flatMap.mpr ⟨i,mem,m⟩,a,b⟩ prime)

end TileOp.Enclosure
