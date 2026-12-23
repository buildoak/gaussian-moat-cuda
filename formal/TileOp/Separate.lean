import TileOp.Basic

/-!
# Checking the cuts separately (§D.4)

Keep all edges inside a piece. Give each remaining edge the name of its
cut. A walk may cross a cut repeatedly. Can it use two different cuts?

The saved groups give a sufficient test. All points joined within a piece
have the same representative. If no representative occurs at two different
cuts, we can check the cuts independently. Applying this argument to a run
requires accurate groups and complete lists of the edges at each cut.
-/

namespace TileOp.Separate

variable {V C L : Type} {inside : V → V → Prop} {bridge : C → V → V → Prop}
  {x y : V}

def Whole (inside : V → V → Prop) (bridge : C → V → V → Prop) (x y : V) : Prop :=
  inside x y ∨ ∃ c, bridge c x y

def One (inside : V → V → Prop) (bridge : C → V → V → Prop) (c : C) (x y : V) : Prop :=
  inside x y ∨ bridge c x y

def Touch (bridge : C → V → V → Prop) (c : C) (x : V) : Prop :=
  ∃ y, bridge c x y ∨ bridge c y x

def Apart (inside : V → V → Prop) (bridge : C → V → V → Prop) : Prop :=
  ∀ ⦃c d x y⦄, Touch bridge c x → Touch bridge d y → Reach inside x y → c = d

/-- A label may be the point of greatest norm in the group, with ties
    broken consistently. The lists may include additional groups. -/
theorem of_labels (label : V → L) (listed : C → L → Prop)
    (constant : ∀ a b, inside a b → label a = label b)
    (covered : ∀ c a, Touch bridge c a → listed c (label a))
    (unique : ∀ c d z, listed c z → listed d z → c = d) :
    Apart inside bridge := by
  intro c d a b ha hb p
  have e : label a = label b := by
    clear hb
    induction p with
    | refl => rfl
    | step _ h ih => exact ih.trans (constant _ _ h)
  exact unique c d (label b) (e ▸ covered c a ha) (covered d b hb)

/-- Remember the landing after the last crossing. The suffix from that
    landing to the current vertex has used only edges inside a piece. -/
theorem last (sep : Apart inside bridge) (p : Reach (Whole inside bridge) x y) :
    Reach inside x y ∨
      ∃ c z, Touch bridge c z ∧ Reach inside z y ∧ Reach (One inside bridge c) x y := by
  induction p with
  | refl => exact .inl .refl
  | @step u v _ edge ih =>
    rcases edge with h | ⟨d,h⟩
    · rcases ih with q | ⟨c,z,hz,q,r⟩
      · exact .inl (q.step h)
      · exact .inr ⟨c,z,hz,q.step h,r.step (.inl h)⟩
    · refine .inr ⟨d,v,⟨u,.inr h⟩,.refl,Reach.step ?_ (.inr h)⟩
      rcases ih with q | ⟨c,z,hz,q,r⟩
      · exact q.mono (fun _ _ hh => .inl hh)
      · have eq : c = d := sep hz ⟨v,.inl h⟩ q
        exact eq ▸ r

def Below (e : V → V → Prop) (start : V → Prop) (weight : V → Nat) (limit : Nat) : Prop :=
  ∀ x y, start x → Reach e x y → weight y < limit

/-- Test every original maximum, including those in groups away from
    all cuts. Then consider each cut with just its own bridges enabled.
    It suffices there to test groups incident to that cut. -/
theorem below_iff (sep : Apart inside bridge)
    (start : V → Prop) (weight : V → Nat) (limit : Nat) :
    Below (Whole inside bridge) start weight limit ↔
      Below inside start weight limit ∧
      ∀ c x y z, start x → Reach (One inside bridge c) x y →
        Touch bridge c z → Reach inside z y → weight y < limit := by
  constructor
  · intro h
    constructor
    · exact fun a b ha p => h a b ha (p.mono (fun _ _ e => .inl e))
    · intro c a b z ha p _ _
      exact h a b ha (p.mono fun _ _ e => e.imp_right fun he => ⟨c,he⟩)
  · rintro ⟨prior,joins⟩ a b ha p
    rcases last sep p with q | ⟨c,z,hz,q,r⟩
    · exact prior a b ha q
    · exact joins c a b z ha r hz q

/- Three consecutive vertices, with the two edges assigned to different
   cuts. The middle vertex touches both. Checking each cut in isolation
   misses the walk from 0 to 2. -/
private def chain (c : Bool) (a b : Nat) : Prop :=
  if c then (a = 1 ∧ b = 2 ∨ a = 2 ∧ b = 1)
  else (a = 0 ∧ b = 1 ∨ a = 1 ∧ b = 0)

theorem two_cuts :
    (∀ c, ¬ Reach (One (fun _ _ => False) chain c) 0 2) ∧
    Reach (Whole (fun _ _ => False) chain) 0 2 ∧
    ¬ Apart (fun _ _ => False) chain := by
  have ab : chain false 0 1 := Or.inl ⟨rfl,rfl⟩
  have bc : chain true 1 2 := Or.inl ⟨rfl,rfl⟩
  have first : Whole (fun _ _ => False) chain 0 1 := .inr ⟨false,ab⟩
  refine ⟨?_,(Reach.single first).step (.inr ⟨true,bc⟩),?_⟩
  · intro c h
    have bound : ∀ y, Reach (One (fun _ _ => False) chain c) 0 y →
        y ≤ 1 ∧ (c = true → y = 0) := by
      intro y walk
      induction walk with
      | refl => exact ⟨by decide,fun _ => rfl⟩
      | step _ edge ih =>
        cases c <;> simp [One,chain] at edge ih ⊢ <;> omega
    exact (by decide : ¬ 2 ≤ 1) (bound 2 h).1
  · intro sep
    have eq : false = true := sep ⟨0,.inr ab⟩ ⟨2,.inl bc⟩ (Reach.refl (a := 1))
    cases eq

end TileOp.Separate
