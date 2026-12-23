import TileOp.TwoContacts

/-!
# Counting the possible messages (§E.5)

There are n named contacts and two terminals. We ask which deterministic
messages suffice to decide whether the terminals are connected after any
undirected continuation. The contacts, their names and n are known to
both parties. They need only the answer to this single question.

Number the classes in order of first appearance. With b different classes
already named, the next name can join one of the b or start a new class.
We first count the resulting partitions without using a graph. Then we use
the tests in Interface.lean to show that the count of messages is sharp.
-/

namespace TileOp.Interface.Messages

/-- Number of ways to place n further names when b distinct classes
    are already represented. These are the b-Bell numbers. -/
def ways : Nat → Nat → Nat
  | 0, _ => 1
  | n+1, b => b * ways n b + ways n (b+1)

def bell (n : Nat) := ways n 0

/-- The extra symbol says the terminals have already been joined. -/
def messages (n : Nat) := ways n 2 + 1

theorem formula (n : Nat) : messages n = bell (n+2) - bell (n+1) + 1 := by
  have one (i : Nat) : bell (i+1) = ways i 1 := by simp [bell, ways]
  unfold messages
  rw [one (n+1), one n, ways, Nat.one_mul, Nat.add_sub_cancel_left]

/-! Finite enumerations, without duplicates. -/

variable {α β : Type} {n m b : Nat}

def Enumerated (P : α → Prop) (k : Nat) : Prop :=
  ∃ f : Fin k → α, (∀ i, P (f i)) ∧
    (∀ i j, f i = f j → i = j) ∧ (∀ x, P x → ∃ i, f i = x)

theorem singleton {P : α → Prop} (a : α) (h : ∀ x, P x ↔ x = a) : Enumerated P 1 :=
  ⟨fun _ => a,fun _ => (h a).mpr rfl,fun x y _ => by omega,
    fun x hx => ⟨0,((h x).mp hx).symm⟩⟩

theorem empty {P : α → Prop} (h : ∀ x, ¬P x) : Enumerated P 0 := by
  refine ⟨Fin.elim0, fun i => i.elim0, fun i => i.elim0, ?_⟩
  exact fun x hx => False.elim (h x hx)

theorem add {P Q R : α → Prop} (l : Enumerated P n) (r : Enumerated Q m)
    (distinct : ∀ x, P x → Q x → False)
    (cover : ∀ x, R x ↔ P x ∨ Q x) : Enumerated R (n+m) := by
  obtain ⟨f,fp,fi,fc⟩ := l
  obtain ⟨g,gp,gi,gc⟩ := r
  let h : Fin (n+m) → α := Fin.addCases (motive := fun _ => α) f g
  have left (i : Fin n) : h (Fin.castAdd m i) = f i := Fin.addCases_left i
  have right (j : Fin m) : h (Fin.natAdd n j) = g j := Fin.addCases_right j
  refine ⟨h,?_,?_,?_⟩
  · intro i
    apply (cover _).mpr
    induction i using Fin.addCases with
    | left i => rw [left]; exact .inl (fp i)
    | right j => rw [right]; exact .inr (gp j)
  · intro i j
    induction i using Fin.addCases <;> induction j using Fin.addCases <;>
      simp only [left,right] <;> intro eq
    · exact congrArg (Fin.castAdd _) (fi _ _ eq)
    · exact False.elim (distinct _ (fp _) (eq.symm ▸ gp _))
    · exact False.elim (distinct _ (eq.symm ▸ fp _) (gp _))
    · exact congrArg (Fin.natAdd _) (gi _ _ eq)
  · intro x hx
    rcases (cover x).mp hx with p | q
    · obtain ⟨i,e⟩ := fc _ p
      exact ⟨Fin.castAdd m i,(left _).trans e⟩
    · obtain ⟨i,e⟩ := gc _ q
      exact ⟨Fin.natAdd n i,(right _).trans e⟩

/-- b disjoint copies of a list of size n. -/
theorem copies (P : Fin b → α → Prop)
    (each : ∀ i, Enumerated (P i) n)
    (disjoint : ∀ i j x, P i x → P j x → i = j) :
    Enumerated (fun x => ∃ i, P i x) (b*n) := by
  induction b with
  | zero =>
    rw [Nat.zero_mul]
    apply empty
    rintro _ ⟨i,_⟩
    exact i.elim0
  | succ b ih =>
    rw [Nat.succ_mul]
    have old := ih (fun j => P j.succ) (fun j => each j.succ)
      (fun i j x a c => Fin.succ_inj.mp (disjoint _ _ x a c))
    refine add old (each 0) ?_ ?_
    · rintro x ⟨i,a⟩ d
      exact Fin.succ_ne_zero i (disjoint _ _ x a d)
    · intro x
      constructor
      · rintro ⟨i,t⟩
        induction i using Fin.cases with
        | zero => exact .inr t
        | succ i => exact .inl ⟨i,t⟩
      · rintro (⟨i,t⟩|t)
        · exact ⟨i.succ,t⟩
        · exact ⟨0,t⟩

theorem image {P : α → Prop} (l : Enumerated P n) (f : α → β)
    (inj : ∀ x y, f x = f y → x = y) :
    Enumerated (fun y => ∃ x, P x ∧ f x = y) n := by
  obtain ⟨g,p,i,c⟩ := l
  refine ⟨fun k => f (g k), fun k => ⟨g k,p k,rfl⟩,
    fun x y h => i x y (inj _ _ h), ?_⟩
  rintro _ ⟨x,h,rfl⟩
  obtain ⟨j,rfl⟩ := c _ h
  exact ⟨j,rfl⟩

/-! Delete name b, or retain it as the first member of a new class. -/

abbrev Rel (m : Nat) := Fin m → Fin m → Prop

/-- Names 0 to b-1 are in different classes. -/
def Apart (b : Nat) (p : Rel m) : Prop :=
  Equivalence p ∧ ∀ i j, i.val < b → j.val < b → p i j → i = j

private def keep (b : Nat) (i : Fin m) : Fin (m+1) :=
  ⟨if i.val < b then i.val else i.val+1, by split <;> omega⟩

private def drop (h : b ≤ m) (a : Fin b) (i : Fin (m+1)) : Fin m :=
  ⟨if i.val = b then a.val else if i.val < b then i.val else i.val-1, by
    split <;> first | omega | (split <;> omega)⟩

private theorem undo (h : b ≤ m) (a : Fin b) (i : Fin m) :
    drop h a (keep b i) = i := by
  apply Fin.ext
  simp only [keep,drop]
  split <;> split <;> first | omega | (split <;> omega)

private def put (h : b ≤ m) (a : Fin b) (p : Rel m) : Rel (m+1) :=
  fun i j => p (drop h a i) (drop h a j)

private theorem put_inj (h : b ≤ m) (a : Fin b) (p q : Rel m)
    (eq : put h a p = put h a q) : p = q := by
  funext i j
  have w := congrFun (congrFun eq (keep b i)) (keep b j)
  simpa only [put,undo] using w

private def next (h : b ≤ m) : Fin (m+1) := ⟨b,by omega⟩

private def anchor (h : b ≤ m) (a : Fin b) : Fin (m+1) := ⟨a.val, by omega⟩

private def Old (h : b ≤ m) (a : Fin b) (q : Rel (m+1)) : Prop :=
  ∃ p : Rel m, Apart b p ∧ put h a p = q

private theorem old_iff (h : b ≤ m) (a : Fin b) (q : Rel (m+1)) :
    Old h a q ↔ Apart b q ∧ q (next h) (anchor h a) := by
  constructor
  · rintro ⟨p,⟨e,d⟩,rfl⟩
    refine ⟨⟨⟨fun _ => e.refl _,fun t => e.symm t,fun t u => e.trans t u⟩,?_⟩,?_⟩
    · intro i j x y link
      have low (v : Fin (m+1)) (lt : v.val < b) : (drop h a v).val = v.val := by
        simp only [drop,if_neg (Nat.ne_of_lt lt),if_pos lt]
      have dw := d (drop h a i) (drop h a j) (by rw [low i x]; exact x)
        (by rw [low j y]; exact y) link
      apply Fin.ext
      rw [← low i x, ← low j y, dw]
    · have same : drop h a (next h) = drop h a (anchor h a) := by
        apply Fin.ext
        simp only [drop,next,anchor,if_true,if_neg (Nat.ne_of_lt a.isLt),if_pos a.isLt]
      unfold put
      rw [same]
      exact e.refl _
  · rintro ⟨⟨e,d⟩,joined⟩
    let p : Rel m := fun i j => q (keep b i) (keep b j)
    refine ⟨p,⟨⟨fun _ => e.refl _,fun t => e.symm t,fun t u => e.trans t u⟩,?_⟩,?_⟩
    · intro i j x y link
      have small (v : Fin m) (lt : v.val < b) : (keep b v).val = v.val := by
        simp only [keep,if_pos lt]
      have eq := d (keep b i) (keep b j) (by rw [small i x];exact x)
        (by rw [small j y];exact y) link
      apply Fin.ext
      rw [← small i x,← small j y,eq]
    · have same (i : Fin (m+1)) : q i (keep b (drop h a i)) := by
        by_cases x : i.val = b
        · have ie : i = next h := Fin.ext x
          have other : keep b (drop h a i) = anchor h a := by
            apply Fin.ext
            simp only [anchor,keep,drop,if_pos x,if_pos a.isLt]
          rw [other,ie]
          exact joined
        · have ie : keep b (drop h a i) = i := by
            apply Fin.ext
            simp only [keep,drop,if_neg x]
            split <;> first | omega | (split <;> omega)
          rw [ie]
          exact e.refl i
      funext i j
      apply propext
      exact ⟨fun t => e.trans (same i) (e.trans t (e.symm (same j))),
        fun t => e.trans (e.symm (same i)) (e.trans t (same j))⟩

private theorem unique (h : b ≤ m) (a c : Fin b) (q : Rel (m+1))
    (x : Old h a q) (y : Old h c q) : a = c := by
  obtain ⟨⟨e,d⟩,left⟩ := (old_iff h a q).mp x
  have right := ((old_iff h c q).mp y).2
  have eq := d (anchor h a) (anchor h c) a.isLt c.isLt (e.trans (e.symm left) right)
  exact Fin.ext (congrArg (@Fin.val (m+1)) eq)

private theorem different (h : b ≤ m) (q : Rel (m+1))
    (join : ∃ a, Old h a q) (fresh : Apart (b+1) q) : False := by
  obtain ⟨a,t⟩ := join
  have eq := fresh.2 (next h) (anchor h a) (Nat.lt_succ_self _)
    (Nat.lt_succ_of_lt a.isLt) ((old_iff h a q).mp t).2
  have bad : b = a.val := congrArg Fin.val eq
  omega

private theorem cases_for_name (h : b ≤ m) (q : Rel (m+1)) :
    Apart b q ↔ (∃ a, Old h a q) ∨ Apart (b+1) q := by
  constructor
  · intro t
    by_cases joined : ∃ a, q (next h) (anchor h a)
    · obtain ⟨a,l⟩ := joined
      exact .inl ⟨a,(old_iff h a q).mpr ⟨t,l⟩⟩
    right
    refine ⟨t.1,?_⟩
    intro i j hi hj link
    by_cases ib : i.val = b
    · by_cases jb : j.val = b
      · exact Fin.ext (ib.trans jb.symm)
      · have e : i = next h := Fin.ext ib
        exact False.elim (joined ⟨⟨j.val,by omega⟩,e ▸ link⟩)
    · by_cases jb : j.val = b
      · have e : j = next h := Fin.ext jb
        have l := t.1.symm link
        exact False.elim (joined ⟨⟨i.val,by omega⟩,e ▸ l⟩)
      · exact t.2 i j (by omega) (by omega) link
  · rintro (⟨a,w⟩|w)
    · exact ((old_iff h a q).mp w).1
    · exact ⟨w.1, fun i j x y => w.2 i j (Nat.lt_succ_of_lt x) (Nat.lt_succ_of_lt y)⟩

/-- A proof of the recurrence by enumerating each partition exactly once. -/
theorem partitions (b n : Nat) :
    Enumerated (Apart (m := b+n) b) (ways n b) := by
  induction n generalizing b with
  | zero =>
    apply singleton Eq
    intro p
    constructor
    · intro h
      funext i j
      exact propext ⟨h.2 i j i.isLt j.isLt,fun e => e ▸ h.1.refl i⟩
    · rintro rfl
      exact ⟨⟨fun _ => rfl,Eq.symm,Eq.trans⟩,fun _ _ _ _ e => e⟩
  | succ n ih =>
    have h : b ≤ b+n := by omega
    have fresh : Enumerated (Apart (m := b+n+1) (b+1)) (ways n (b+1)) := by
      rw [show b+n+1 = b+1+n by omega]
      exact ih (b+1)
    exact add (copies (Old h) (fun a => image (ih b) (put h a) (put_inj h a))
      (unique h)) fresh (different h) (cases_for_name h)

/-! Return to the crossing question. The two terminals come first. -/

abbrev Names (n : Nat) := Fin (n+2)
abbrev Graph (n : Nat) := Rel (n+2)
def source (n : Nat) : Names n := ⟨0,by omega⟩
def sink (n : Nat) : Names n := ⟨1,by omega⟩
def yes (n : Nat) : Graph n := fun _ _ => True

def Canonical (p : Graph n) : Prop := Apart 2 p ∨ p = yes n

private theorem negative (p : Graph n) : Apart 2 p ↔
    Equivalence p ∧ ¬p (source n) (sink n) := by
  constructor
  · intro h
    refine ⟨h.1,fun l => ?_⟩
    have bad := congrArg Fin.val (h.2 (source n) (sink n) (Nat.zero_lt_succ _)
      (Nat.lt_succ_self _) l)
    exact Nat.zero_ne_one bad
  · rintro ⟨e,no⟩
    refine ⟨e,?_⟩
    intro i j hi hj link
    have cases (x : Names n) (k : x.val < 2) : x = source n ∨ x = sink n := by
      have alt : x.val = 0 ∨ x.val = 1 := by omega
      exact alt.imp Fin.ext Fin.ext
    rcases cases i hi with rfl|rfl <;> rcases cases j hj with rfl|rfl
    · rfl
    · exact False.elim (no link)
    · exact False.elim (no (e.symm link))
    · rfl

theorem representatives (n : Nat) : Enumerated (Canonical (n := n)) (messages n) := by
  have neg : Enumerated (Apart (m := n+2) 2) (ways n 2) := by
    rw [Nat.add_comm n 2]
    exact partitions 2 n
  have pos : Enumerated (fun p => p = yes n) 1 := singleton (yes n) (fun _ => Iff.rfl)
  refine add neg pos ?_ (fun _ => Iff.rfl)
  rintro _ l rfl
  exact ((negative _).mp l).2 trivial

private theorem valid {p : Graph n} (h : Canonical p) : Equivalence p := by
  rcases h with t|rfl
  · exact t.1
  · exact ⟨fun _ => trivial,fun _ => trivial,fun _ _ => trivial⟩

private theorem separate {p q : Graph n} (hp : Canonical p) (hq : Canonical q)
    (agree : ∀ w, BothWays w →
      (answer p w (source n) (sink n) ↔ answer q w (source n) (sink n))) :
    p = q := by
  rcases (same_answers (valid hp) (valid hq) _ _).mp agree with both|same
  · have already (r : Graph n) (u : Canonical r) (v : r (source n) (sink n)) :
        r = yes n := u.resolve_left (fun x => ((negative _).mp x).2 v)
    exact (already p hp both.1).trans (already q hq both.2).symm
  · funext x y
    exact propext (same x y)

/-- Realise a partition as a graph on the names alone. -/
private theorem realise {p : Graph n} (h : Equivalence p) :
    partition p id = p := by
  funext x y
  apply propext
  refine ⟨?_,Reach.single⟩
  change Reach p x y → p x y
  intro path
  induction path with
  | refl => exact h.refl _
  | step _ l ih => exact h.trans ih l

/-- A single message from a processed graph of arbitrary size.
    The reader knows n, the shared names and the future graph. -/
def Protocol (n k : Nat) : Prop :=
  ∃ send : ∀ (β : Type), (Names n → β) → (e : β → β → Prop) → BothWays e → Fin k,
  ∃ read : Fin k → Graph n → Prop,
    ∀ (β : Type) (f : Names n → β) (e : β → β → Prop) (s : BothWays e)
      (w : Graph n), BothWays w →
      (read (send β f e s) w ↔ answer e (attach f w) (f (source n)) (f (sink n)))

/-- The exact minimum alphabet for an arbitrary number of contacts. -/
theorem sharp (n k : Nat) : Protocol n k ↔ messages n ≤ k := by
  obtain ⟨table,good,inj,all⟩ := representatives n
  constructor
  · rintro ⟨send,read,ok⟩
    have both (i) : BothWays (table i) := fun _ _ h => (valid (good i)).symm h
    let tag := fun i => send (Names n) id (table i) (both i)
    have see (i) (w) (bw : BothWays w) : read (tag i) w ↔
        answer (table i) w (source n) (sink n) := by
      have a := ok (Names n) id (table i) (both i) w bw
      rw [project,realise (valid (good i))] at a
      exact a
    apply TwoContacts.room tag
    intro i j same
    apply inj
    apply separate (good i) (good j)
    intro w bw
    rw [← see i _ bw,← see j _ bw,same]
  · intro fits
    have tags (p : Graph n) (e : Equivalence p) :
        ∃ i, ∀ w, BothWays w →
          (answer (table i) w (source n) (sink n) ↔ answer p w (source n) (sink n)) := by
      by_cases a : p (source n) (sink n)
      · obtain ⟨i,t⟩ := all (yes n) (.inr rfl)
        refine ⟨i, (same_answers (valid (good i)) e _ _).mpr (.inl ⟨?_,a⟩)⟩
        rw [t]
        exact trivial
      · obtain ⟨i,t⟩ := all p (.inl ((negative p).mpr ⟨e,a⟩))
        exact ⟨i,fun _ _ => by rw [t]⟩
    let send := fun (β : Type) (f : Names n → β) (e : β → β → Prop) (s : BothWays e) =>
      Fin.castLE fits (Classical.choose (tags _ (equivalence e f s)))
    let read := fun (i : Fin k) (w : Graph n) =>
      if h : i.val < messages n then answer (table ⟨i.val,h⟩) w (source n) (sink n) else False
    refine ⟨send,read,?_⟩
    intro β f e s w bw
    rw [project]
    unfold read send
    rw [dif_pos (show (Fin.castLE fits (Classical.choose (tags _ (equivalence e f s)))).val
      < messages n from (Classical.choose (tags _ (equivalence e f s))).isLt)]
    exact Classical.choose_spec (tags _ (equivalence e f s)) w bw

theorem fixed_width (n bits : Nat) :
    Protocol n (2^bits) ↔ bell (n+2) - bell (n+1) + 1 ≤ 2^bits := by
  rw [sharp,formula]

theorem two : messages 2 = 11 := by decide +kernel

theorem sixteen : messages 16 = 599211936356 := by decide +kernel

theorem five_bytes : Protocol 16 (2^40) ∧ ¬Protocol 16 (2^39) := by
  rw [sharp,sharp,sixteen]
  decide


/-! Does the lower bound depend on using more than the available labels?
    Count partitions with at most c classes, including the two terminals.
    A contact-free terminal is counted as well. -/

def Labelled (c : Nat) (p : Rel m) : Prop :=
  ∃ g : Fin m → Fin c, ∀ i j, p i j ↔ g i = g j

def bounded (c : Nat) : Nat → Nat → Nat
  | 0, b => if b ≤ c then 1 else 0
  | n+1, b => b * bounded c n b + bounded c n (b+1)

private theorem unchanged {c : Nat} (h : b ≤ m) (a : Fin b) (p : Rel m) :
    Labelled c (put h a p) ↔ Labelled c p := by
  constructor
  · rintro ⟨g,hg⟩
    refine ⟨fun i => g (keep b i),fun i j => ?_⟩
    simpa only [put,undo] using hg (keep b i) (keep b j)
  · rintro ⟨g,hg⟩
    exact ⟨fun i => g (drop h a i),fun i j => hg _ _⟩

theorem bounded_partitions (c b n : Nat) :
    Enumerated (fun p : Rel (b+n) => Apart b p ∧ Labelled c p) (bounded c n b) := by
  induction n generalizing b with
  | zero =>
    rw [bounded]
    split
    next h =>
      apply singleton Eq
      intro p
      constructor
      · intro t
        funext i j
        exact propext ⟨t.1.2 i j i.isLt j.isLt,fun e => e ▸ t.1.1.refl i⟩
      · rintro rfl
        refine ⟨⟨⟨fun _ => rfl,Eq.symm,Eq.trans⟩,fun _ _ _ _ e => e⟩,
          Fin.castLE h, fun i j => ⟨fun e => e ▸ rfl, ?_⟩⟩
        intro e
        exact Fin.ext (congrArg (@Fin.val c) e)
    next h =>
      apply empty
      rintro p ⟨t,g,e⟩
      apply h
      exact TwoContacts.room g (fun i j w => t.2 i j i.isLt j.isLt ((e i j).mpr w))
  | succ n ih =>
    have h : b ≤ b+n := by omega
    have fresh : Enumerated (fun p : Rel (b+n+1) => Apart (b+1) p ∧ Labelled c p)
        (bounded c n (b+1)) := by
      rw [show b+n+1 = b+1+n by omega]
      exact ih (b+1)
    let P := fun (a : Fin b) (q : Rel (b+n+1)) => Old h a q ∧ Labelled c q
    have each (a : Fin b) : Enumerated (P a) (bounded c n b) := by
      have same : P a = (fun q => ∃ p : Rel (b+n), (Apart b p ∧ Labelled c p) ∧
          put h a p = q) := by
        funext q
        apply propext
        constructor
        · rintro ⟨⟨p,ap,rfl⟩,t⟩
          exact ⟨p,⟨ap,(unchanged h a p).mp t⟩,rfl⟩
        · rintro ⟨p,⟨ap,t⟩,rfl⟩
          exact ⟨⟨p,ap,rfl⟩,(unchanged h a p).mpr t⟩
      rw [same]
      exact image (ih b) (put h a) (put_inj h a)
    have old := copies P each (fun a d q t u => unique h a d q t.1 u.1)
    rw [bounded]
    refine add old fresh ?_ ?_
    · rintro q ⟨a,t⟩ u
      exact different h q ⟨a,t.1⟩ u.1
    · intro q
      rw [cases_for_name h]
      constructor
      · rintro ⟨(⟨a,t⟩|t),u⟩
        · exact .inl ⟨a,t,u⟩
        · exact .inr ⟨t,u⟩
      · rintro (⟨a,t,u⟩|⟨t,u⟩)
        · exact ⟨.inl ⟨a,t⟩,u⟩
        · exact ⟨.inr t,u⟩

end TileOp.Interface.Messages
