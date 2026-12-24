import TileOp.Source32

/-!
# When does a count leave the frontier?

Use an extra mark on just one input row. Where is that mark after a
column? It can be visible on several right ports, but all of them
belong to the same class. Once none survive, the mark can never
return. We keep its weight exactly when that class has met a source.

This extra mark is for the proof. The update in `pass` uses a single
count and maximum per old class, the new rows and the ordinary joins.
We prove the update for any choice of one representative per class.
-/

namespace TileOp.Retirement

open Frontier

variable {α : Type} {e : α → α → Prop} (s : Schedule e) (seed : α → Prop)

/-! ## One column -/

def front (n : Nat) := run s seed (fun _ => False) n

def work (n : Nat) := join s n (front s seed n)

def starts (n : Nat) := load s n (front s seed n).inner seed

def closes (n : Nat) (x : α) : Prop :=
  marked (work s seed n) (starts s seed n) x ∧
    ¬ ∃ y, live s (n + 1) y ∧ Reach (work s seed n) x y

/-- Old vertices are interchangeable precisely within a retained class. -/
structure Roots (n : Nat) (xs : List α) : Prop where
  active : ∀ x ∈ xs, live s n x
  distinct : xs.Pairwise (fun x y => ¬ (front s seed n).same x y)
  cover : ∀ x, live s n x → ∃ y ∈ xs, (front s seed n).same x y

/-- Mark the single row k. Its presence says nothing about whether
    this row has positive weight. -/
def tag (n : Nat) (k : α) := run s seed (fun y => y = k) n

def input (n : Nat) (k : α) := load s n (tag s seed n k).outer (fun y => y = k)

def via (n : Nat) (v : α → Prop) (k : α) : Prop := ∃ x, input s seed n k x ∧ v x

/-- The contribution has met a source and no live copy remains. -/
def paid (n : Nat) (k : α) : Prop :=
  (tag s seed n k).span ∧ ¬ ∃ x, (tag s seed n k).outer x

variable {s seed} {n : Nat} {k x y z : α}

private theorem symm (x y : α) (h : edges s n x y) : edges s n y x :=
  ⟨h.2.1,h.1,s.symm _ _ h.2.2⟩

private theorem same (x y : α) :
    (front s seed n).same x y ↔ live s n x ∧ live s n y ∧ Reach (edges s n) x y :=
  (invariant s seed (fun _ => False) n).same x y

private theorem tracked :
    (tag s seed n k).outer x ↔ live s n x ∧ s.col k < n ∧ Reach (edges s n) k x := by
  rw [tag,(invariant s seed (fun y => y = k) n).outer]
  constructor
  · rintro ⟨hx,_,⟨old,rfl⟩,path⟩
    exact ⟨hx,old,path⟩
  · rintro ⟨hx,old,path⟩
    exact ⟨hx,k,⟨old,rfl⟩,path⟩

private theorem old (p : (tag s seed n k).outer x) (q : (tag s seed n k).outer y) :
    (front s seed n).same x y := by
  obtain ⟨u,_,hx⟩ := tracked.mp p
  obtain ⟨v,_,hy⟩ := tracked.mp q
  exact (same _ _).mpr ⟨u,v,(hx.symm symm).trans hy⟩

private theorem copy (p : (tag s seed n k).outer x) (q : (front s seed n).same x y) :
    (tag s seed n k).outer y := by
  obtain ⟨_,hx,path⟩ := tracked.mp p
  obtain ⟨_,hy,extra⟩ := (same _ _).mp q
  exact tracked.mpr ⟨hy,hx,path.trans extra⟩

/-- Even before the new joins, all references to a given row agree. -/
theorem one_class (p : input s seed n k x) (q : input s seed n k y) :
    Reach (work s seed n) x y := by
  rcases p with a | ⟨fresh,rfl⟩ <;> rcases q with b | ⟨new,rfl⟩
  · exact Reach.single (.inl (old a b))
  · exact False.elim (Nat.ne_of_lt (tracked.mp a).2.1 new)
  · exact False.elim (Nat.ne_of_lt (tracked.mp b).2.1 fresh)
  · exact .refl

private theorem common :
    join s n (tag s seed n k) = work s seed n ∧
    load s n (tag s seed n k).inner seed = starts s seed n := by
  have a := invariant s seed (fun y => y = k) n
  have b := invariant s seed (fun _ => False) n
  have eq : (tag s seed n k).same = (front s seed n).same :=
    funext fun u => funext fun v => propext ((a.same u v).trans (b.same u v).symm)
  have marks : (tag s seed n k).inner = (front s seed n).inner :=
    funext fun u => propext ((a.inner u).trans (b.inner u).symm)
  constructor
  · unfold work join
    rw [eq]
  · unfold starts
    rw [marks]

theorem carried :
    (tag s seed (n+1) k).outer y ↔
      live s (n+1) y ∧ via s seed n (fun x => Reach (work s seed n) x y) k := by
  change live s (n+1) y ∧ marked (join s n (tag s seed n k)) (input s seed n k) y ↔ _
  rw [common.1]
  rfl

private theorem hit :
    (tag s seed (n+1) k).span ↔ (tag s seed n k).span ∨
      via s seed n (marked (work s seed n) (starts s seed n)) k := by
  change ((tag s seed n k).span ∨ Crossing (join s n (tag s seed n k))
    (load s n (tag s seed n k).inner seed) (input s seed n k)) ↔ _
  rw [common.1,common.2]
  apply or_congr Iff.rfl
  constructor
  · rintro ⟨u,v,src,row,path⟩
    exact ⟨v,row,u,src,path⟩
  · rintro ⟨v,row,u,src,path⟩
    exact ⟨u,v,src,row,path⟩

private theorem old_hit (h : (tag s seed n k).span) :
    s.col k < n ∧ ∀ x, (tag s seed n k).outer x → (front s seed n).inner x := by
  obtain ⟨u,_,src,⟨earlier,rfl⟩,path⟩ := (invariant s seed _ n).span.mp h
  refine ⟨earlier,fun x hx => ?_⟩
  obtain ⟨lx,_,next⟩ := tracked.mp hx
  exact ((invariant s seed (fun _ => False) n).inner x).mpr ⟨lx,u,src,path.trans next⟩

/-- A paid row cannot enter a later join. -/
theorem disjoint (p : paid s seed n k) (q : input s seed n k x) : False := by
  rcases q with old | ⟨now,rfl⟩
  · exact p.2 ⟨x,old⟩
  · exact Nat.ne_of_lt (old_hit p.1).1 now

/-- This is a disjoint union. The second term tests only this column's
    work graph, including previous classes with no new attachments. -/
theorem retire :
    paid s seed (n+1) k ↔ paid s seed n k ∨ via s seed n (closes s seed n) k := by
  constructor
  · rintro ⟨yes,absent⟩
    have no (x : α) (h : input s seed n k x) :
        ¬ ∃ y, live s (n+1) y ∧ Reach (work s seed n) x y := by
      rintro ⟨y,alive,path⟩
      exact absent ⟨y,carried.mpr ⟨alive,x,h,path⟩⟩
    rcases hit.mp yes with before | ⟨x,h,met⟩
    · by_cases remain : ∃ x, (tag s seed n k).outer x
      · obtain ⟨x,h⟩ := remain
        exact .inr ⟨x,.inl h,⟨x,.inl ((old_hit before).2 x h),.refl⟩,no x (.inl h)⟩
      · exact .inl ⟨before,remain⟩
    · exact .inr ⟨x,h,met,no x h⟩
  · rintro (p | ⟨x,h,met,no⟩)
    · refine ⟨hit.mpr (.inl p.1),?_⟩
      rintro ⟨y,hy⟩
      obtain ⟨_,_,input',_⟩ := carried.mp hy
      exact disjoint p input'
    · refine ⟨hit.mpr (.inr ⟨x,h,met⟩),?_⟩
      rintro ⟨y,hy⟩
      obtain ⟨alive,z,hz,path⟩ := carried.mp hy
      exact no ⟨y,alive,(one_class h hz).trans path⟩

/-- At the first empty frontier after all columns have been read,
    the only selection criterion left is reachability. -/
theorem terminal (cover : ∀ x, s.col x < n) (done : ∀ x, ¬ live s n x) :
    paid s seed n k ↔ marked e seed k := by
  have finish := complete s seed (fun y => y = k) n cover
  constructor
  · intro h
    obtain ⟨u,_,src,rfl,path⟩ := finish.mp h.1
    exact ⟨u,src,path⟩
  · rintro ⟨u,src,path⟩
    refine ⟨finish.mpr ⟨u,k,src,rfl,path⟩,?_⟩
    rintro ⟨x,h⟩
    exact done x (tracked.mp h).1

private theorem remains {m : Nat} (h : paid s seed m k) (le : m ≤ n) : paid s seed n k := by
  induction le with
  | refl => exact h
  | step _ ih => exact retire.mpr (.inl ih)

/-- Even if a row is visible at several ports, no later column can
    contribute it again. -/
theorem once {m : Nat} (u : via s seed m (closes s seed m) k)
    (v : via s seed n (closes s seed n) k) : m = n := by
  have le {i j : Nat} (p : via s seed i (closes s seed i) k)
      (q : via s seed j (closes s seed j) k) : j ≤ i := by
    apply Nat.le_of_not_gt
    intro lt
    obtain ⟨_,h,_⟩ := q
    exact disjoint (remains (retire.mpr (.inr p)) lt) h
  exact Nat.le_antisymm (le v u) (le u v)

/-- The balance after n columns records exactly those keys for which
    a class closed with a source in one of the first n columns. -/
theorem paid_iff :
    paid s seed n k ↔ ∃ i, i < n ∧ via s seed i (closes s seed i) k := by
  induction n with
  | zero => exact ⟨fun h => False.elim h.1, by simp⟩
  | succ n ih =>
    rw [retire,ih]
    constructor
    · rintro (⟨i,lt,p⟩ | p)
      · exact ⟨i,Nat.lt_succ_of_lt lt,p⟩
      · exact ⟨n,Nat.lt_succ_self n,p⟩
    · rintro ⟨i,lt,p⟩
      rcases Nat.lt_or_eq_of_le (Nat.le_of_lt_succ lt) with lt | rfl
      · exact .inl ⟨i,lt,p⟩
      · exact .inr p

/-- A source without any contacts contributes in its own column. -/
theorem isolated (src : seed k) (no : ∀ y, ¬ e k y) (closed : ¬ s.right k) :
    via s seed (s.col k) (closes s seed (s.col k)) k := by
  refine ⟨k,.inr ⟨rfl,rfl⟩,⟨k,.inr ⟨rfl,src⟩,.refl⟩,?_⟩
  have only (y : α) (p : Reach (work s seed (s.col k)) k y) : y = k := by
    induction p with
    | refl => rfl
    | step _ edge ih =>
      rw [ih] at edge
      rcases edge with eq | arrival
      · exact False.elim (Nat.succ_ne_self _ ((same _ _).mp eq).1.1)
      · exact False.elim (no _ arrival.1)
  rintro ⟨y,live',path⟩
  rw [only y path] at live'
  exact closed live'.2

private theorem back (h : (front s seed n).same x y) : (front s seed n).same y x := by
  obtain ⟨lx,ly,p⟩ := (same _ _).mp h
  exact (same _ _).mpr ⟨ly,lx,p.symm symm⟩

/-- A finite list containing all right vertices suffices. Walk down
    the list, taking a vertex only if it represents a new class. -/
theorem roots_exist (s : Schedule e) (seed : α → Prop) (n : Nat) (xs : List α)
    (cover : ∀ x, live s n x → x ∈ xs) : ∃ ys, Roots s seed n ys := by
  have aux (zs : List α) : ∃ ys : List α,
      (∀ y ∈ ys, live s n y) ∧ ys.Pairwise (fun x y => ¬ (front s seed n).same x y) ∧
      ∀ x ∈ zs, live s n x → ∃ y ∈ ys, (front s seed n).same x y := by
    induction zs with
    | nil => exact ⟨[],by simp⟩
    | cons z zs ih =>
      obtain ⟨ys,active,unique,done⟩ := ih
      by_cases keep : live s n z ∧ ¬ ∃ y ∈ ys, (front s seed n).same z y
      · refine ⟨z::ys,?_,List.pairwise_cons.mpr ⟨?_,unique⟩,?_⟩
        · intro y hy
          rcases List.mem_cons.mp hy with rfl | h
          · exact keep.1
          · exact active y h
        · exact fun y h same' => keep.2 ⟨y,h,same'⟩
        · intro x hx lx
          rcases List.mem_cons.mp hx with rfl | h
          · exact ⟨_,List.mem_cons_self,(same _ _).mpr ⟨lx,lx,.refl⟩⟩
          · obtain ⟨y,hy,p⟩ := done x h lx
            exact ⟨y,List.mem_cons_of_mem _ hy,p⟩
      · refine ⟨ys,active,unique,?_⟩
        intro x hx lx
        rcases List.mem_cons.mp hx with rfl | h
        · exact Classical.byContradiction fun bad => keep ⟨lx,bad⟩
        · exact done x h lx
  obtain ⟨ys,active,unique,done⟩ := aux xs
  exact ⟨ys,active,unique,fun x h => done x (cover x h) h⟩

/-! ## Counts and maxima

From this point a row is one tile and one local name. Only the two
numbers in a `Totals` are kept for a class. The function `held` gives
the same numbers at all its live positions.
-/

open Source32 Source32.Census

structure Balance (a : Annulus) where
  held : Key a → Totals
  settled : Totals

variable {a : Annulus} {d : Key a → Key a → Prop}

noncomputable def amount (rows : List (Item a)) (p : Key a → Prop) : Totals := by
  classical
  exact sum a (rows.filter fun r => decide (p r.key))

/-- Fold over one representative per old class. -/
noncomputable def earlier (b : Balance a) (test : Key a → Prop) :
    List (Key a) → Totals
  | [] => Census.empty
  | x :: xs => by
    classical
    exact if test x then merge (b.held x) (earlier b test xs) else earlier b test xs

noncomputable def collect (b : Balance a) (xs : List (Key a)) (fresh : List (Item a))
    (test : Key a → Prop) : Totals :=
  merge (earlier b test xs) (amount fresh test)

/-- Every test is constant on a joined class. The two uses of `collect`
    keep its weight on the new frontier or settle it if it has closed
    with a source. Otherwise the class has no further effect. -/
noncomputable def pass (s : Schedule d) (seed : Key a → Prop) (n : Nat)
    (q : State (Key a)) (b : Balance a) (xs : List (Key a))
    (fresh : List (Item a)) : Balance a := by
  classical
  let joined := join s n q
  let markedHere := marked joined (load s n q.inner seed)
  let right := live s (n+1)
  let pay := fun x => markedHere x ∧ ¬ ∃ y, right y ∧ Reach joined x y
  exact ⟨fun y => if right y then collect b xs fresh (fun x => Reach joined x y)
                 else Census.empty,
    merge b.settled (collect b xs fresh pay)⟩

/-- Each step consumes one batch. Only its column and the previous
    frontier enter that step, including the choice of representatives. -/
noncomputable def scan (s : Schedule d) (seed : Key a → Prop)
    (reps : Nat → List (Key a)) (batch : Nat → List (Item a)) :
    Nat → State (Key a) × Balance a
  | 0 => ⟨Frontier.empty,fun _ => Census.empty,Census.empty⟩
  | n + 1 =>
    let (q,b) := scan s seed reps batch n
    ⟨advance s seed (fun _ => False) n q, pass s seed n q b (reps n) (batch n)⟩

/-- Specification only. Use a separate copy of the frontier proof
    for each possible row. -/
noncomputable def reference (s : Schedule d) (seed : Key a → Prop)
    (rows : List (Item a)) (n : Nat) : Balance a :=
  ⟨fun x => amount rows fun k => (tag s seed n k).outer x, amount rows (paid s seed n)⟩

def column (s : Schedule d) (rows : List (Item a)) (n : Nat) :=
  rows.filter fun row => decide (s.col row.key = n)

private theorem exchange (x y z : Totals) :
    merge x (merge y z) = merge y (merge x z) := by
  have comm (u v : Totals) : merge u v = merge v u := by
    simp [merge,Nat.add_comm,Nat.max_comm]
  rw [← merge_assoc,comm x y,merge_assoc]

private theorem equal (rows : List (Item a)) {p q : Key a → Prop}
    (agree : ∀ x, p x ↔ q x) : amount rows p = amount rows q :=
  congrArg (amount rows) (funext fun x => propext (agree x))

private theorem none (rows : List (Item a)) {p : Key a → Prop}
    (absent : ∀ x, ¬ p x) : amount rows p = Census.empty := by
  classical
  unfold amount
  have empty : rows.filter (fun r => decide (p r.key)) = [] :=
    List.filter_eq_nil_iff.mpr (by simp [absent])
  rw [empty]
  rfl

private theorem split (rows : List (Item a)) {p q : Key a → Prop}
    (apart : ∀ k, p k → q k → False) :
    amount rows (fun k => p k ∨ q k) = merge (amount rows p) (amount rows q) := by
  classical
  have step (r : Item a) (rs : List (Item a)) (m : Key a → Prop) :
      amount (r::rs) m = if m r.key then merge r.value (amount rs m) else amount rs m := by
    unfold amount
    by_cases h : m r.key
    · simp [h,sum]
    · simp [h]
  induction rows with
  | nil => rfl
  | cons r rows ih =>
    rw [step,step,step]
    by_cases h : p r.key
    · have no : ¬ q r.key := apart _ h
      simp [h,no,ih,merge_assoc]
    · by_cases g : q r.key
      · simp only [h,g,or_true,if_true,if_false,ih]
        exact exchange _ _ _
      · simp [h,g,ih]

variable {s : Schedule d} {seed : Key a → Prop} {xs : List (Key a)}

/-- A single representative suffices even for a class touching many
    right ports. Pairwise distinction prevents double counting. -/
private theorem old_sum (rows : List (Item a)) (test : Key a → Prop)
    (unique : xs.Pairwise (fun x y => ¬ (front s seed n).same x y)) :
    earlier (reference s seed rows n) test xs =
      amount rows (fun k => ∃ x ∈ xs, (tag s seed n k).outer x ∧ test x) := by
  classical
  induction xs with
  | nil =>
    rw [earlier]
    exact (none rows (by simp)).symm
  | cons x xs ih =>
    obtain ⟨head,tail⟩ := List.pairwise_cons.mp unique
    rw [earlier,ih tail]
    split
    next hx =>
      change merge (amount rows (fun k => (tag s seed n k).outer x)) _ = _
      rw [← split rows]
      · apply equal
        intro k
        simp [hx]
      · rintro k a' ⟨y,mem,b',_⟩
        exact head y mem (old a' b')
    next hx =>
      apply equal
      intro k
      simp [hx]

private theorem incoming_sum (rows : List (Item a)) (test : Key a → Prop) :
    amount (column s rows n) test =
      amount rows (fun k => s.col k = n ∧ test k) := by
  classical
  unfold amount column
  rw [List.filter_filter]
  congr 1
  apply List.filter_congr
  intro r _
  simp [Bool.and_comm]

/-- The test may depend on the entire new component. Its truth
    must not distinguish two references to one old root. -/
theorem collect_eq (rows : List (Item a)) (roots : Roots s seed n xs)
    (test : Key a → Prop)
    (stable : ∀ x y, (front s seed n).same x y → test x → test y) :
    collect (reference s seed rows n) xs (column s rows n) test =
      amount rows (via s seed n test) := by
  rw [collect,old_sum rows test roots.distinct,incoming_sum,← split rows]
  · apply equal
    intro k
    constructor
    · rintro (⟨x,_,old',t⟩ | ⟨now,t⟩)
      · exact ⟨x,.inl old',t⟩
      · exact ⟨k,.inr ⟨now,rfl⟩,t⟩
    · rintro ⟨x,old' | ⟨now,rfl⟩,t⟩
      · obtain ⟨y,mem,h⟩ := roots.cover x (tracked.mp old').1
        exact .inl ⟨y,mem,copy old' h,stable x y h t⟩
      · exact .inr ⟨now,t⟩
  · rintro k ⟨x,_,h,_⟩ ⟨new,_⟩
    exact Nat.ne_of_lt (tracked.mp h).2.1 new

private theorem close_stable (x y : Key a) (h : (front s seed n).same x y) :
    closes s seed n x → closes s seed n y := by
  rintro ⟨⟨z,src,path⟩,no⟩
  refine ⟨⟨z,src,path.step (.inl h)⟩,?_⟩
  rintro ⟨w,live',out⟩
  exact no ⟨w,live',(Reach.single (.inl h)).trans out⟩

/-- One pass with compressed old totals agrees at every right
    position and on the settled total with carrying all the tags. -/
theorem update (rows : List (Item a)) (roots : Roots s seed n xs) :
    pass s seed n (front s seed n) (reference s seed rows n) xs (column s rows n) =
      reference s seed rows (n+1) := by
  classical
  unfold pass
  dsimp only
  congr 1
  · funext y
    change (if live s (n+1) y then collect _ _ _ _ else _) =
      amount rows (fun k => (tag s seed (n+1) k).outer y)
    split
    next hy =>
      rw [collect_eq rows roots]
      · exact equal _ fun k => by rw [carried,and_iff_right hy,work]
      · exact fun x z h path => (Reach.single (.inl (back h))).trans path
    next hy =>
      exact (none rows (fun k h => hy (carried.mp h).1)).symm
  · change merge (amount rows (paid s seed n))
      (collect (reference s seed rows n) xs (column s rows n) (closes s seed n)) =
        amount rows (paid s seed (n+1))
    rw [collect_eq rows roots _ close_stable,← split rows]
    · exact equal _ fun _ => retire.symm
    · rintro k old' ⟨_,h,_⟩
      exact disjoint old' h

theorem invariant_scan (s : Schedule d) (seed : Key a → Prop)
    (rows : List (Item a)) (reps : Nat → List (Key a)) (ok : ∀ n, Roots s seed n (reps n))
    (n : Nat) :
    scan s seed reps (column s rows) n = (front s seed n,reference s seed rows n) := by
  induction n with
  | zero =>
    have no (x : Key a) :
        amount rows (fun k => (tag s seed 0 k).outer x) = Census.empty :=
      none _ (fun _ => id)
    have nonePaid : amount rows (paid s seed 0) = Census.empty :=
      none _ (fun _ h => h.1)
    simp only [scan,reference,no,nonePaid]
    rfl
  | succ n ih =>
    rw [scan,ih]
    dsimp only
    rw [update rows (ok n)]
    rfl

/-- Reading the weight through different right ports of a live class
    gives the same answer. -/
theorem held_eq (rows : List (Item a)) (reps : Nat → List (Key a))
    (ok : ∀ n, Roots s seed n (reps n)) {x y : Key a}
    (h : (front s seed n).same x y) :
    (scan s seed reps (column s rows) n).2.held x =
      (scan s seed reps (column s rows) n).2.held y := by
  rw [invariant_scan s seed rows reps ok]
  dsimp only [reference]
  apply equal
  intro k
  exact ⟨fun p => copy p h,fun p => copy p (back h)⟩

/-- The total agrees with selecting by global reachability. This
    equality holds for arbitrary weights before any arithmetic or
    primality checks on them. -/
theorem final_sum (s : Schedule d) (seed : Key a → Prop)
    (rows : List (Item a)) (reps : Nat → List (Key a)) (ok : ∀ n, Roots s seed n (reps n))
    (cover : ∀ k, s.col k < n) (done : ∀ x, ¬ live s n x) :
    (scan s seed reps (column s rows) n).2.settled = amount rows (marked d seed) := by
  rw [invariant_scan s seed rows reps ok]
  exact equal _ fun _ => terminal cover done

end TileOp.Retirement
