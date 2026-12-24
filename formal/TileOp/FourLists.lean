import TileOp.Messages

/-!
# Four ordered lists, with at most 192 entries in all (§E.5)

Both parties know the order of the faces. The reader must be able to
recover each of the four lengths. It must also recognise a failure.
At a fixed layout, one valid message represents one of the distinguishable
answers to every possible continuation, as in Messages.lean.

The count allows all abstract partitions. A particular halo may realise
far fewer of them. The messages do not have to reproduce the GPU's choice
of labels, unreferenced marks, route information or an empty-site flag.
-/

namespace TileOp.Interface.Messages.FourLists

/-- A false bit stands for a port, a true bit for a separator. -/
def Shape (d n : Nat) (xs : List Bool) : Prop :=
  xs.count true = d ∧ xs.count false = n

/-- Pascal's recurrence. The arguments count separators and ports. -/
def layouts : Nat → Nat → Nat
  | 0 => fun _ => 1
  | d+1 => fun n => Nat.rec 1 (fun i old => old + layouts d (i+1)) n

theorem step (d n : Nat) :
    layouts (d+1) (n+1) = layouts (d+1) n + layouts d (n+1) := rfl

private theorem no_bars (n : Nat) (xs : List Bool) :
    Shape 0 n xs ↔ xs = List.replicate n false := by
  induction xs generalizing n with
  | nil => cases n <;> simp [Shape]
  | cons a xs ih =>
    cases a with
    | true => cases n <;> simp [Shape, List.replicate_succ]
    | false =>
      cases n with
      | zero => simp [Shape]
      | succ n =>
        simpa [Shape,List.replicate_succ,List.count_cons] using ih n

private theorem no_ports (d : Nat) (xs : List Bool) :
    Shape d 0 xs ↔ xs = List.replicate d true := by
  induction xs generalizing d with
  | nil => cases d <;> simp [Shape]
  | cons a xs ih =>
    cases a with
    | false => cases d <;> simp [Shape,List.replicate_succ]
    | true =>
      cases d with
      | zero => simp [Shape]
      | succ d =>
        simpa [Shape,List.replicate_succ,List.count_cons] using ih d

theorem shapes (d n : Nat) : Enumerated (Shape d n) (layouts d n) := by
  induction d generalizing n with
  | zero => exact singleton _ (no_bars n)
  | succ d left =>
    induction n with
    | zero => exact singleton _ (no_ports (d+1))
    | succ n right =>
      rw [step]
      have f := image right (List.cons false) (fun _ _ e => (List.cons.inj e).2)
      have t := image (left (n+1)) (List.cons true) (fun _ _ e => (List.cons.inj e).2)
      refine add f t ?_ ?_
      · rintro _ ⟨_,_,rfl⟩ ⟨_,_,h⟩
        cases h
      · intro xs
        cases xs with
        | nil => simp [Shape]
        | cons a xs => cases a <;> simp [Shape]

/-- The joint partition uses all four lists. Positions in two
    different lists may belong to the same class. -/
inductive Item where
  | failed
  | data (n : Nat) (shape : List Bool) (p : Graph n)

def WithShape (n : Nat) (P : Graph n → Prop) (v : Item) : Prop :=
  ∃ s, Shape 3 n s ∧ ∃ p, P p ∧ Item.data n s p = v

def AtSize (n : Nat) (v : Item) : Prop := WithShape n Canonical v

/-- Use an exclusive upper bound. Failure occupies one code. -/
def Allowed (limit : Nat) (v : Item) : Prop :=
  v = Item.failed ∨ ∃ n, n < limit ∧ AtSize n v

def total : Nat → Nat
  | 0 => 1
  | n+1 => total n + layouts 3 n * messages n

theorem with_shape {n k : Nat} (P : Graph n → Prop) (cnt : Enumerated P k) :
    Enumerated (WithShape n P) (layouts 3 n * k) := by
  obtain ⟨f,good,inj,covers⟩ := shapes 3 n
  let F := fun (i : Fin (layouts 3 n)) (v : Item) =>
    ∃ p, P p ∧ Item.data n (f i) p = v
  have every (i) : Enumerated (F i) k := by
    apply image cnt (Item.data n (f i))
    intro p q eq
    cases eq
    rfl
  have distinct (i j v) (a : F i v) (b : F j v) : i = j := by
    obtain ⟨p,_,rfl⟩ := a
    obtain ⟨q,_,h⟩ := b
    have diff : f j = f i := by injection h
    exact inj i j diff.symm
  have eq : WithShape n P = fun v => ∃ i, F i v := by
    funext v
    apply propext
    constructor
    · rintro ⟨s,ok,p,a,h⟩
      obtain ⟨i,rfl⟩ := covers _ ok
      exact ⟨i,p,a,h⟩
    · rintro ⟨i,p,a,h⟩
      exact ⟨f i,good i,p,a,h⟩
  rw [eq]
  exact copies F every distinct

theorem at_size (n : Nat) : Enumerated (AtSize n) (layouts 3 n * messages n) :=
  with_shape Canonical (representatives n)

theorem all_sizes (limit : Nat) : Enumerated (Allowed limit) (total limit) := by
  induction limit with
  | zero => exact singleton Item.failed (by simp [Allowed])
  | succ n ih =>
    refine add ih (at_size n) ?_ ?_
    · rintro v a ⟨s,_,p,_,rfl⟩
      rcases a with e | ⟨m,lt,t,_,q,_,h⟩
      · contradiction
      · have u : m = n := by injection h
        omega
    · intro v
      constructor
      · rintro (e|⟨m,lt,a⟩)
        · exact .inl (.inl e)
        · by_cases eq : m = n
          · exact .inr (eq ▸ a)
          · exact .inl (.inr ⟨m,by omega,a⟩)
      · rintro ((e|⟨m,l,t⟩)|a)
        · exact .inl e
        · exact .inr ⟨m,by omega,t⟩
        · exact .inr ⟨n,by omega,a⟩

/-- Encoding the distinguishable states. Any two different valid
    states disagree either on the lengths or on some continuation. -/
def FitsFor (P : Item → Prop) (k : Nat) : Prop :=
  ∃ write : {v // P v} → Fin k, ∃ read : Fin k → Item,
    ∀ v, read (write v) = v.val

def Fits (limit k : Nat) : Prop := FitsFor (Allowed limit) k

theorem exact_size (limit k : Nat) : Fits limit k ↔ total limit ≤ k := by
  obtain ⟨f,valid,inj,cover⟩ := all_sizes limit
  constructor
  · rintro ⟨write,read,ok⟩
    apply TwoContacts.room (fun i => write ⟨f i,valid i⟩)
    intro i j eq
    apply inj
    exact (ok ⟨f i,valid i⟩).symm.trans ((congrArg read eq).trans (ok ⟨f j,valid j⟩))
  · intro fit
    let tag := fun v : {v // Allowed limit v} => Classical.choose (cover v.val v.property)
    let write := fun v => Fin.castLE fit (tag v)
    let read := fun i : Fin k => if h : i.val < total limit then f ⟨i.val,h⟩ else Item.failed
    refine ⟨write,read,?_⟩
    intro v
    unfold read write
    rw [dif_pos (show (Fin.castLE fit (tag v)).val < total limit from (tag v).isLt)]
    exact Classical.choose_spec (cover v.val v.property)

set_option exponentiation.threshold 1024
set_option maxRecDepth 24000
set_option maxHeartbeats 6000000

theorem printed : layouts 3 192 = 1216865 ∧
    2^882 < messages 192 ∧ messages 192 < 2^883 ∧
    2^902 < total 193 ∧ total 193 < 2^903 := by decide +kernel

theorem capacity : Fits 193 (2^903) ∧ ¬Fits 193 (2^902) := by
  rw [exact_size,exact_size]
  exact ⟨Nat.le_of_lt printed.2.2.2.2,Nat.not_le.mpr printed.2.2.2.1⟩

theorem bytes : Fits 193 (256^113) ∧ ¬Fits 193 (256^112) := by
  rw [exact_size,exact_size]
  exact ⟨Nat.le_trans (Nat.le_of_lt printed.2.2.2.2) (by decide),
    Nat.not_le.mpr (Nat.lt_trans (by decide : 256^112 < 2^902) printed.2.2.2.1)⟩

/-- Only full reports with the terminals still separate. We count the
    terminal classes against the budget even when they contain no ports. -/
def Full (v : Item) : Prop := WithShape 192 (fun p => Apart 2 p ∧ Labelled 128 p) v

theorem full_count : Enumerated Full (layouts 3 192 * bounded 128 192 2) := by
  apply with_shape (fun p => Apart 2 p ∧ Labelled 128 p)
  exact bounded_partitions 128 2 192

theorem enough_full : 2^902 < layouts 3 192 * bounded 128 192 2 := by
  decide +kernel

/-- The lower bound survives the limit of 128 labels. No assertion
    that a given geometric family can generate these partitions. -/
theorem limit_128 {P : Item → Prop} (lo : ∀ v, Full v → P v)
    (hi : ∀ v, P v → Allowed 193 v) :
    FitsFor P (2^903) ∧ ¬FitsFor P (2^902) := by
  constructor
  · obtain ⟨write,read,ok⟩ := capacity.1
    exact ⟨fun v => write ⟨v.val,hi _ v.property⟩,read,fun v => ok ⟨v.val,hi _ v.property⟩⟩
  · rintro ⟨write,read,ok⟩
    obtain ⟨f,p,inj,_⟩ := full_count
    apply Nat.not_le.mpr enough_full
    apply TwoContacts.room (fun i => write ⟨f i,lo _ (p i)⟩)
    intro i j eq
    apply inj
    exact (ok ⟨f i,lo _ (p i)⟩).symm.trans ((congrArg read eq).trans (ok ⟨f j,lo _ (p j)⟩))

end TileOp.Interface.Messages.FourLists
