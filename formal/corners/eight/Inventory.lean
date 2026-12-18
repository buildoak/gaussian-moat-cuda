import TileOp.Walk

/-!
# Multiplication without enumeration

We count walks by listing each sequence of points exactly once.
We need to know such lists exist. We never ask Lean to print them,
or even to evaluate their lengths.
-/

namespace TileOp.Corridor.Exchange

set_option Elab.async false

def Inventory {α : Type} (P : α → Prop) (n : Nat) : Prop :=
  ∃ xs : List α, xs.Nodup ∧ xs.length = n ∧ ∀ x, x ∈ xs ↔ P x

variable {α β γ : Type} {P : α → Prop} {Q : β → Prop} {R : γ → Prop}
variable {n m : Nat}

theorem Inventory.positive (h : Inventory P n) {x : α} (p : P x) : 0 < n := by
  obtain ⟨_,_,rfl,mem⟩ := h
  exact List.length_pos_of_mem ((mem x).mpr p)

private theorem fits [DecidableEq α] {xs ys : List α}
    (unique : xs.Nodup) (sub : xs ⊆ ys) : xs.length ≤ ys.length := by
  induction xs generalizing ys with
  | nil => simp
  | cons a xs ih =>
    obtain ⟨absent,tail⟩ := List.nodup_cons.mp unique
    have here : a ∈ ys := sub List.mem_cons_self
    have later : xs ⊆ ys.erase a := by
      intro b hb
      have ne : b ≠ a := fun eq => absent (eq ▸ hb)
      exact (List.mem_erase_of_ne ne).mpr (sub (List.mem_cons_of_mem _ hb))
    have len := ih tail later
    rw [List.length_erase_of_mem here] at len
    have := List.length_pos_of_mem here
    rw [List.length_cons]
    omega

theorem Inventory.unique (h : Inventory P n) (k : Inventory P m) : n = m := by
  classical
  obtain ⟨s,us,rfl,ms⟩ := h
  obtain ⟨t,ut,rfl,mt⟩ := k
  exact Nat.le_antisymm (fits us fun {x} hx => (mt x).mpr ((ms x).mp hx))
    (fits ut fun {x} hx => (ms x).mpr ((mt x).mp hx))

theorem Inventory.restrict (h : Inventory P n) {U : α → Prop}
    (sub : ∀ x, U x → P x) : ∃ k, Inventory U k := by
  classical
  obtain ⟨s,us,_,ms⟩ := h
  refine ⟨_,s.filter (fun x => decide (U x)),us.sublist List.filter_sublist,rfl,?_⟩
  intro x
  rw [List.mem_filter,ms,decide_eq_true_eq]
  exact ⟨And.right,fun hx => ⟨sub x hx,hx⟩⟩

/-- Write out a rectangle by rows. We need only that a cell describes
    a unique object, that every object occurs and that its row and
    column can be recovered. -/
theorem Inventory.rectangle (s : Inventory P n) (t : Inventory Q m)
    (draw : α → β → γ)
    (fill : ∀ z, R z ↔ ∃ x y, P x ∧ Q y ∧ draw x y = z)
    (read : ∀ x y u v, P x → Q y → P u → Q v →
      draw x y = draw u v → x = u ∧ y = v) :
    Inventory R (n*m) := by
  obtain ⟨xs,left,rfl,mx⟩ := s
  obtain ⟨ys,right,rfl,my⟩ := t
  refine ⟨xs.flatMap (fun x => ys.map (draw x)),?_,?_,?_⟩
  · refine List.pairwise_flatMap.mpr ⟨?_,?_⟩
    · intro x hx
      apply List.pairwise_map.mpr
      exact List.Pairwise.imp_of_mem (fun {y v} hy hv ne eq =>
        ne (read x y x v ((mx _).mp hx) ((my _).mp hy)
          ((mx _).mp hx) ((my _).mp hv) eq).2) right
    · apply List.Pairwise.imp_of_mem _ left
      intro x u hx hu ne a ha b hb eq
      obtain ⟨y,hy,rfl⟩ := List.mem_map.mp ha
      obtain ⟨v,hv,rfl⟩ := List.mem_map.mp hb
      exact ne (read x y u v ((mx _).mp hx) ((my _).mp hy)
        ((mx _).mp hu) ((my _).mp hv) eq).1
  · simp only [List.length_flatMap,List.length_map,List.map_const',List.sum_replicate_nat]
  · intro z
    rw [List.mem_flatMap,fill]
    constructor
    · rintro ⟨x,hx,hz⟩
      obtain ⟨y,hy,rfl⟩ := List.mem_map.mp hz
      exact ⟨_,_,(mx _).mp hx,(my _).mp hy,rfl⟩
    · rintro ⟨x,y,hx,hy,rfl⟩
      exact ⟨x,(mx _).mpr hx,List.mem_map.mpr ⟨y,(my _).mpr hy,rfl⟩⟩

theorem Inventory.pairs (s : Inventory P n) (t : Inventory Q m) :
    Inventory (fun z : α × β => P z.1 ∧ Q z.2) (n*m) := by
  refine s.rectangle t Prod.mk ?_ ?_
  · rintro ⟨x,y⟩
    exact ⟨fun h => ⟨x,y,h.1,h.2,rfl⟩, by
      rintro ⟨u,v,hu,hv,e⟩
      cases e
      exact ⟨hu,hv⟩⟩
  · exact fun _ _ _ _ _ _ _ _ => Prod.mk.inj

theorem Inventory.words (s : Inventory P n) (k : Nat) :
    Inventory (fun xs : List α => xs.length = k ∧ ∀ x ∈ xs, P x) (n^k) := by
  induction k with
  | zero => refine ⟨[[]],by simp,by simp,by simp⟩
  | succ k ih =>
    rw [Nat.pow_succ']
    refine s.rectangle ih List.cons ?_ ?_
    · intro zs
      constructor
      · rintro ⟨len,all⟩
        cases zs with
        | nil => simp at len
        | cons x xs =>
          exact ⟨x,xs,all _ List.mem_cons_self,⟨Nat.succ.inj len,
            fun _ m => all _ (List.mem_cons_of_mem _ m)⟩,rfl⟩
      · rintro ⟨x,xs,hx,⟨len,all⟩,rfl⟩
        refine ⟨congrArg Nat.succ len,?_⟩
        intro z hz
        rcases List.mem_cons.mp hz with rfl|m
        · exact hx
        · exact all _ m
    · exact fun _ _ _ _ _ _ _ _ => List.cons.inj

end TileOp.Corridor.Exchange
