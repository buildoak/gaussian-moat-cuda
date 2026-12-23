import TileOp.Interface

/-!
# Two contacts (x and y) and two terminals (0 and 1), §E.5

The proof uses the criterion in Interface.lean. We code a partition by
assigning a label in Fin 4 to each of its four members. Different labellings
can answer all continuations in exactly the same way. There are precisely
eleven distinguishable states for this question.
-/

namespace TileOp.Interface.TwoContacts

abbrev V := Fin 4

def labels (a b c d : V) (z : V) : V :=
  if z = 0 then a else if z = 1 then b else if z = 2 then c else d

/-- 0 is the positive. In cases 1 through 9 the label of each named
    contact is that of a terminal or its own new label. In case 10
    the contacts share a neutral class. -/
def state (n : Fin 11) : V → V :=
  match n.val with
  | 0 => labels 0 0 0 0
  | 1 => labels 0 1 0 0
  | 2 => labels 0 1 0 1
  | 3 => labels 0 1 0 3
  | 4 => labels 0 1 1 0
  | 5 => labels 0 1 1 1
  | 6 => labels 0 1 1 3
  | 7 => labels 0 1 2 0
  | 8 => labels 0 1 2 1
  | 9 => labels 0 1 2 3
  | _ => labels 0 1 2 2

def relation (f : V → V) (x y : V) : Prop := f x = f y

theorem is_partition (f : V → V) : Equivalence (relation f) :=
  ⟨fun _ => rfl, Eq.symm, Eq.trans⟩

/-- Every partition admits such a labelling. Pick the same representative
    whenever the sets of equivalent points are the same. -/
private theorem represents {p : V → V → Prop} (hp : Equivalence p) :
    ∃ f : V → V, p = relation f := by
  classical
  let pick := fun S : V → Prop => if h : ∃ x, S x then Classical.choose h else (0 : V)
  let f := fun z => pick (p z)
  have selected (z : V) : p z (f z) := by
    have h : ∃ x, p z x := ⟨z, hp.refl z⟩
    dsimp only [f,pick]
    rw [dif_pos h]
    exact Classical.choose_spec h
  refine ⟨f, ?_⟩
  funext x y
  apply propext
  constructor
  · intro h
    apply congrArg pick
    funext z
    exact propext ⟨hp.trans (hp.symm h), hp.trans h⟩
  · intro h
    have equal : f x = f y := h
    exact hp.trans ((show p x (f y) from equal ▸ selected x)) (hp.symm (selected y))

theorem four (f : V → V) : labels (f 0) (f 1) (f 2) (f 3) = f := by
  funext z
  have h : z = 0 ∨ z = 1 ∨ z = 2 ∨ z = 3 := by revert z; decide +kernel
  rcases h with rfl|rfl|rfl|rfl <;> rfl

set_option maxRecDepth 8192
set_option maxHeartbeats 4000000

private theorem cover :
    ∀ a b c d : V, ∃ n : Fin 11,
      ((labels a b c d 0 = labels a b c d 1 ∧ state n 0 = state n 1) ∨
       ∀ x y, labels a b c d x = labels a b c d y ↔ state n x = state n y) := by
  decide +kernel

private theorem separate :
    ∀ m n : Fin 11,
      ((state m 0 = state m 1 ∧ state n 0 = state n 1) ∨
       ∀ x y, state m x = state m y ↔ state n x = state n y) → m = n := by
  decide +kernel

def verdict (n : Fin 11) (w : V → V → Prop) : Prop := answer (relation (state n)) w 0 1

/-- Every partition answers all continuations like one of the eleven. -/
theorem enough {p : V → V → Prop} (hp : Equivalence p) :
    ∃ n, ∀ w, BothWays w → (answer p w 0 1 ↔ verdict n w) := by
  obtain ⟨f,rfl⟩ := represents hp
  obtain ⟨n,h⟩ := cover (f 0) (f 1) (f 2) (f 3)
  rw [four] at h
  exact ⟨n,(same_answers hp (is_partition (state n)) 0 1).mpr h⟩

/-- Each pair of different codes can be distinguished by a continuation. -/
theorem necessary (m n : Fin 11)
    (same : ∀ w, BothWays w → (verdict m w ↔ verdict n w)) : m = n :=
  separate m n ((same_answers (is_partition (state m)) (is_partition (state n)) 0 1).mp same)


theorem room {n m : Nat} (f : Fin n → Fin m)
    (inj : ∀ u v, f u = f v → u = v) : n ≤ m := by
  induction n generalizing m with
  | zero => exact Nat.zero_le _
  | succ n ih =>
    cases m with
    | zero => exact Fin.elim0 (f 0)
    | succ m =>
      -- Put aside f(0) and close the gap in the range.
      let z := (f 0).val
      have ne (x : Fin n) : (f x.succ).val ≠ z := by
        intro h
        have h' := inj _ 0 (Fin.val_inj.mp h)
        exact Fin.succ_ne_zero x h'
      let g := fun x : Fin n =>
        (⟨if (f x.succ).val < z then (f x.succ).val else (f x.succ).val - 1,
          by have := ne x; split <;> omega⟩ : Fin m)
      apply Nat.succ_le_succ
      apply ih g
      intro x y h
      have t := congrArg Fin.val h
      dsimp only [g] at t
      have hx := ne x
      have hy := ne y
      have eq : f x.succ = f y.succ := Fin.val_inj.mp (by split at t <;> split at t <;> omega)
      exact Fin.succ_inj.mp (inj _ _ eq)

/-- A fixed-width message for the verdict must separate distinguishable
    states. Four bits suffice, and every smaller width fails. -/
theorem bits (k : Nat) :
    (∃ send : Fin 11 → Fin (2^k), ∀ m n, send m = send n →
       ∀ w, BothWays w → (verdict m w ↔ verdict n w)) ↔ 4 ≤ k := by
  constructor
  · rintro ⟨send,works⟩
    have le := room send (fun m n h => necessary m n (works m n h))
    by_cases ok : 4 ≤ k
    · exact ok
    have small : k = 0 ∨ k = 1 ∨ k = 2 ∨ k = 3 := by omega
    rcases small with rfl|rfl|rfl|rfl <;> contradiction
  · intro ok
    have le : 11 ≤ 2^k := Nat.le_trans (by decide : 11 ≤ 2^4)
      (Nat.pow_le_pow_right (by decide) ok)
    refine ⟨Fin.castLE le, fun m n e _ _ => ?_⟩
    have h : m = n := Fin.val_inj.mp (congrArg (@Fin.val (2^k)) e)
    exact h ▸ Iff.rfl

end TileOp.Interface.TwoContacts
