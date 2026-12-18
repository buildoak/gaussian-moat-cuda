import TileOp.Local
import TileOp.Walk

/-!
A route is a list of directed steps. This makes it easy to cut a route
at any jump and turn the second half around. For a fixed start, the
list of landing points determines these steps uniquely (`Walk.unique`).
There are no restrictions on the region or on repeated visits.
-/

namespace TileOp.Bypass
open Radial

def S : Point := (10618164, 18503179)
def X : Point := (10618165, 18503182)
def A : Point := (10618161, 18503186)
def B : Point := (10618162, 18503185)
def M : Point := (10618331, 18503220)
def T : Point := (10618168, 18503175)

def U : Point := (10618072, 18503035)
def V : Point := (10618178, 18503403)
def J : Point := (10618094, 18503271)

/-- The hypothetical graph that accepts exactly one extra point. -/
def WithX (p : Point) := GPrime p ∨ p = X

def vertices : Bool → Point → Prop
  | false => GPrime
  | true => WithX

abbrev Route := List (Point × Point)

inductive Walk (P : Point → Prop) : Point → Point → Route → Prop
  | stop {p} : P p → Walk P p p []
  | jump {p q r xs} : Edge P 36 p q → Walk P q r xs → Walk P p r ((p, q) :: xs)

def turn (xs : Route) : Route := xs.reverse.map Prod.swap

def Fits (P : Point → Prop) (p q : Point) (n : Nat) (xs : Route) := Walk P p q xs ∧ xs.length = n

def Landings (P : Point → Prop) (p q : Point) (xs : List Point) :=
  ∃ steps, Walk P p q steps ∧ steps.map Prod.snd = xs

variable {P : Point → Prop} {p q r : Point} {xs ys : Route} {n m : Nat}

theorem Walk.first (h : Walk P p q xs) : P p := by
  cases h with
  | stop a => exact a
  | jump e _ => exact e.1

theorem Walk.append (a : Walk P p q xs) (b : Walk P q r ys) : Walk P p r (xs ++ ys) := by
  induction a with
  | stop => exact b
  | jump e _ ih => exact .jump e (ih b)

theorem Walk.split (a : Walk P p q xs) (k : Nat) (hk : k ≤ xs.length) :
    ∃ r h t, Walk P p r h ∧ Walk P r q t ∧ xs = h ++ t ∧ h.length = k := by
  induction a generalizing k with
  | stop hp =>
    have : k = 0 := Nat.eq_zero_of_le_zero hk
    exact ⟨_, [], [], .stop hp, .stop hp, rfl, this.symm⟩
  | jump e w ih =>
    cases k with
    | zero => exact ⟨_, [], _, .stop e.1, .jump e w, rfl, rfl⟩
    | succ k =>
      obtain ⟨r, h, t, ha, hb, rfl, eq⟩ := ih k (Nat.le_of_succ_le_succ hk)
      exact ⟨r, _ :: h, t, .jump e ha, hb, rfl, congrArg Nat.succ eq⟩

@[simp] theorem turn_length (xs : Route) : (turn xs).length = xs.length := by
  simp [turn]

@[simp] theorem turn_turn (xs : Route) : turn (turn xs) = xs := by
  simp [turn, ← List.map_reverse, Function.comp_def]

theorem Walk.turn (h : Walk P p q xs) : Walk P q p (Bypass.turn xs) := by
  induction h with
  | stop a => exact .stop a
  | @jump p q r xs e _ ih =>
    have last : Walk P q p [(q, p)] := .jump (edge_symm _ _ _ _ e) (.stop e.1)
    simpa [Bypass.turn] using ih.append last

theorem Walk.unique (a : Walk P p q xs) (b : Walk P p q ys)
    (same : xs.map Prod.snd = ys.map Prod.snd) : xs = ys := by
  induction a generalizing ys with
  | stop =>
    cases b with
    | stop => rfl
    | jump => contradiction
  | jump e _ ih =>
    cases b with
    | stop => contradiction
    | jump _ h =>
      obtain ⟨eq, rest⟩ := List.cons.inj same
      dsimp at eq
      subst_vars
      exact congrArg _ (ih h rest)

/-- An explicit finite enumeration without repetitions.
    Only its existence is required. No list of billions is reduced. -/
def Exactly {α : Type} (n : Nat) (P : α → Prop) :=
  ∃ l : List α, l.Nodup ∧ (∀ x, x ∈ l ↔ P x) ∧ l.length = n

namespace Exactly

variable {α β γ : Type} {P Q : α → Prop}

theorem congr (h : Exactly n P) (iff : ∀ x, P x ↔ Q x) : Exactly n Q := by
  obtain ⟨l, nd, mem, len⟩ := h
  exact ⟨l, nd, fun x => (mem x).trans (iff x), len⟩

theorem none (no : ∀ x, ¬ P x) : Exactly 0 P :=
  ⟨[], List.nodup_nil, by simp [no], rfl⟩

theorem one (a : α) (iff : ∀ x, x = a ↔ P x) : Exactly 1 P :=
  ⟨[a], by simp, fun x => List.mem_singleton.trans (iff x), rfl⟩

theorem exists_of_pos (h : Exactly n P) (pos : 0 < n) : ∃ x, P x := by
  obtain ⟨l, _, mem, rfl⟩ := h
  obtain ⟨x, hx⟩ := List.length_pos_iff_exists_mem.mp pos
  exact ⟨x, (mem x).mp hx⟩

theorem add (a : Exactly n P) (b : Exactly m Q) (dis : ∀ x, P x → ¬ Q x) :
    Exactly (n + m) (fun x => P x ∨ Q x) := by
  obtain ⟨l, dl, ml, rfl⟩ := a
  obtain ⟨r, dr, mr, rfl⟩ := b
  refine ⟨l ++ r, List.nodup_append.mpr ⟨dl, dr, ?_⟩, ?_, List.length_append⟩
  · rintro x hx _ hy rfl
    exact dis x ((ml x).mp hx) ((mr x).mp hy)
  · simp only [List.mem_append, ml, mr, implies_true]

theorem image (a : Exactly n P) (f : α → β)
    (inj : ∀ x y, P x → P y → f x = f y → x = y) :
    Exactly n (fun y => ∃ x, P x ∧ f x = y) := by
  obtain ⟨l, nd, mem, rfl⟩ := a
  refine ⟨l.map f, List.pairwise_map.mpr (nd.imp_of_mem ?_), ?_, List.length_map f⟩
  · exact fun {x y} hx hy ne eq => ne (inj x y ((mem x).mp hx) ((mem y).mp hy) eq)
  · simp only [List.mem_map, mem, implies_true]

private theorem product_length (l : List α) (r : List β) (f : α → β → γ) :
    (l.flatMap fun x => r.map (f x)).length = l.length * r.length := by
  induction l with
  | nil => simp
  | cons x xs ih => simp [ih, Nat.succ_mul, Nat.add_comm]

theorem product {R : β → Prop} (a : Exactly n P) (b : Exactly m R) (f : α → β → γ)
    (inj : ∀ x y u v, P x → P u → R y → R v → f x y = f u v → x = u ∧ y = v) :
    Exactly (n * m) (fun z => ∃ x y, P x ∧ R y ∧ f x y = z) := by
  obtain ⟨l, dl, ml, rfl⟩ := a
  obtain ⟨r, dr, mr, rfl⟩ := b
  refine ⟨l.flatMap fun x => r.map (f x), List.pairwise_flatMap.mpr ⟨?_, ?_⟩,
    ?_, product_length l r f⟩
  · intro x hx
    apply List.pairwise_map.mpr
    apply dr.imp_of_mem
    intro y v hy hv ne eq
    exact ne (inj x y x v ((ml _).mp hx) ((ml _).mp hx)
      ((mr _).mp hy) ((mr _).mp hv) eq).2
  · apply dl.imp_of_mem
    intro x u hx hu ne s hs t ht eq
    obtain ⟨y, hy, rfl⟩ := List.mem_map.mp hs
    obtain ⟨v, hv, rfl⟩ := List.mem_map.mp ht
    exact ne (inj x y u v ((ml _).mp hx) ((ml _).mp hu)
      ((mr _).mp hy) ((mr _).mp hv) eq).1
  · intro z
    simp only [List.mem_flatMap, List.mem_map, ml, mr]
    constructor
    · rintro ⟨x, hx, y, hy, eq⟩
      exact ⟨x, y, hx, hy, eq⟩
    · rintro ⟨x, y, hx, hy, eq⟩
      exact ⟨x, hx, y, hy, eq⟩

end Exactly

theorem count_landings (h : Exactly m (Fits P p q n)) :
    Exactly m (fun xs => Landings P p q xs ∧ xs.length = n) := by
  apply (h.image (List.map Prod.snd) (fun _ _ a b => a.1.unique b.1)).congr
  intro x
  constructor
  · rintro ⟨w, ⟨hw, len⟩, rfl⟩
    exact ⟨⟨w, hw, rfl⟩, (List.length_map _).trans len⟩
  · rintro ⟨⟨w, hw, rfl⟩, len⟩
    exact ⟨w, ⟨hw, (List.length_map _).symm.trans len⟩, rfl⟩

end TileOp.Bypass
