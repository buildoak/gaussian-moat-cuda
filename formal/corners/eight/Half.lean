import ThreeSheets

/-!
# May I use half a jump?

A distance beyond the finish line can be recorded as n+1. Use the
same convention for unreachable points. All prices here are doubled.
-/

namespace TileOp.Corridor.Half

set_option Elab.async false

variable {V : Type} {step : V → V → Prop} {start finish : V → Prop}
  {d : V → Nat} {n j : Nat} {p q : V}

inductive Reach (step : V → V → Prop) (start : V → Prop) : V → Nat → Prop
  | here {p} : start p → Reach step start p 0
  | jump {p q j} : Reach step start p j → step p q → Reach step start q (j+1)

/-- Only distances up to n have to be realised. -/
structure Distance (step : V → V → Prop) (start : V → Prop) (d : V → Nat) (n : Nat) : Prop where
  least : ∀ {p j}, Reach step start p j → d p ≤ j
  reached : ∀ {p}, d p ≤ n → Reach step start p (d p)

/-- Work backwards, taking every available step down by one. -/
inductive Red (step : V → V → Prop) (finish : V → Prop) (d : V → Nat) (n : Nat) : V → Prop
  | endPoint {p} : finish p → d p = n → Red step finish d n p
  | back {p q} : Red step finish d n q → step p q → d q = d p+1 → Red step finish d n p

noncomputable def price (step : V → V → Prop) (finish : V → Prop) (d : V → Nat)
    (n : Nat) (p : V) : Nat := by
  classical
  exact min (2*n) (2*d p - if Red step finish d n p then 0 else 1)

/-- This includes every unreachable point. -/
theorem cap (far : n < d p) : price step finish d n p = 2*n := by
  unfold price
  split <;> omega

/-- A rise of three half units would mean we missed a predecessor. -/
theorem rise (ok : Distance step start d n) (edge : step p q) :
    price step finish d n q ≤ price step finish d n p + 2 := by
  by_cases near : d p ≤ n
  · unfold price
    have h := ok.least ((ok.reached near).jump edge)
    split <;> split <;> try omega
    have : d q ≠ d p+1 := fun up => ‹¬ Red step finish d n p› (.back ‹_› edge up)
    omega
  · rw [cap (Nat.lt_of_not_ge near)]
    exact Nat.le_trans (Nat.min_le_left _ _) (by omega)

theorem depart (ok : Distance step start d n) (s : start p) :
    price step finish d n p = 0 := by
  have h := ok.least (.here s)
  unfold price
  split <;> omega

theorem arrive (ok : Distance step start d n)
    (best : ∀ {x j}, Reach step start x j → finish x → n ≤ j) (f : finish p) :
    price step finish d n p = 2*n := by
  by_cases near : d p ≤ n
  · unfold price
    have h := best (ok.reached near) f
    rw [if_pos (Red.endPoint f (Nat.le_antisymm near h))]
    omega
  · exact cap (Nat.lt_of_not_ge near)

/-- An interior whole price must have been left alone. -/
theorem whole (low : 0 < j) (high : j < n) (eq : price step finish d n p = 2*j) :
    Red step finish d n p ∧ d p = j := by
  unfold price at eq
  split at eq
  · exact ⟨‹_›,by omega⟩
  · omega

/-- A red point comes with a way to finish. -/
private theorem tail (r : Red step finish d n p) :
    d p ≤ n ∧ Reach (flip step) finish p (n - d p) := by
  induction r with
  | endPoint f at_n =>
    rw [at_n, Nat.sub_self]
    exact ⟨Nat.le_refl _, .here f⟩
  | @back p q _ edge up ih =>
    rw [show n - d p = n - d q + 1 by omega]
    exact ⟨by omega, ih.2.jump edge⟩

/-- A point carries the interior price 2j exactly when some
    n-jump crossing visits it on step j. -/
theorem on_road (ok : Distance step start d n)
    (best : ∀ {x i}, Reach step start x i → finish x → n ≤ i) (low : 0 < j) (high : j < n) :
    price step finish d n p = 2*j ↔
      Reach step start p j ∧ Reach (flip step) finish p (n-j) := by
  constructor
  · intro eq
    obtain ⟨red, rfl⟩ := whole low high eq
    exact ⟨ok.reached (Nat.le_of_lt high), (tail red).2⟩
  · rintro ⟨first,last⟩
    have bound : ∀ {q k}, Reach (flip step) finish q k →
        2*n ≤ price step finish d n q + 2*k := by
      intro q k walk
      induction walk with
      | here f =>
        rw [arrive ok best f]
        omega
      | jump _ edge ih =>
        have h := rise (finish:=finish) ok (show step _ _ from edge)
        omega
    have h := bound last
    have u := ok.least first
    have upper : price step finish d n p ≤ 2*j := by
      unfold price
      split <;> omega
    omega

/-- Read both prices at once. The heights in the drawing omit 60,010,000. -/
def pair (x y a b : Nat) : Prop :=
  (x,a) ∈ wide (10000+y) ∧ (x,b) ∈ erased (10000+y)

theorem table :
    pair 444 405 (2*2666) (2*2666) ∧
    pair 438 405 (2*2667) (2*2666 + 1) ∧
    pair 443 408 (2*2666 + 1) (2*2667) ∧
    pair 449 454 (2*2682) (2*2701 + 1) ∧
    pair 497 428 (2*2681 + 1) (2*2682) ∧
    pair 442 533 (2*2700) (2*2708) := by
  unfold pair
  decide +kernel

theorem P_and_D :
    pair 449 446 (2*2680) (2*2679 + 1) ∧
    pair 455 478 (2*2688) (2*2696) := by
  unfold pair
  decide +kernel

end TileOp.Corridor.Half
