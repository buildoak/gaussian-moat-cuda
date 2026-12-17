import TileOp.Basic

/-!
# A moving frontier (§4.5, Appendix B.1)

A vertex is a tagged port, or a tile-qualified group after contraction.
After consuming n columns, only the right interface of column n − 1 remains.
We model the information at that interface extensionally. Equality of roots
is a relation, mark bits and the latched verdict are propositions. No choice
of union–find representatives is needed.

The transition uses only the retained information and the new column, including
its left matches. The proof compares that transition with keeping the entire
processed graph. Walks may revisit either side of the cut arbitrarily often.
-/

namespace TileOp.Frontier

variable {α : Type} {e : α → α → Prop}

/-- Columns start at zero. An edge leaving an earlier column must use its right
    interface and enter the very next column. A right port can be exposed. -/
structure Schedule (e : α → α → Prop) where
  col : α → Nat
  right : α → Prop
  symm : ∀ x y, e x y → e y x
  adjacent : ∀ x y, e x y → col x < col y → col x + 1 = col y ∧ right x

/-- The partition includes unmarked live vertices. Each class carries two bits. -/
structure State (α : Type) where
  same : α → α → Prop
  inner : α → Prop
  outer : α → Prop
  span : Prop

variable (s : Schedule e)

def live (n : Nat) (x : α) : Prop := s.col x + 1 = n ∧ s.right x

/-- Edges supplied by column n. There is no read of an earlier interior edge. -/
def incoming (n : Nat) (x y : α) : Prop :=
  e x y ∧ s.col x ≤ n ∧ s.col y ≤ n ∧ (s.col x = n ∨ s.col y = n)

/-- A join can use an old class or one of the new matches. -/
def join (n : Nat) (q : State α) (x y : α) : Prop :=
  q.same x y ∨ incoming s n x y

/-- Inherit old bits and load marks of the arriving vertices. -/
def load (n : Nat) (bit mark : α → Prop) (x : α) : Prop :=
  bit x ∨ (s.col x = n ∧ mark x)

/-- OR of all marks in the component of x. -/
def marked (edge : α → α → Prop) (flag : α → Prop) (x : α) : Prop :=
  ∃ y, flag y ∧ Reach edge y x

/-- Latch crossings before retiring components without a right contact. -/
def advance (i o : α → Prop) (n : Nat) (q : State α) : State α :=
  let work := join s n q
  let a := load s n q.inner i
  let b := load s n q.outer o
  let keep := live s (n + 1)
  { same := fun x y => keep x ∧ keep y ∧ Reach work x y
    inner := fun x => keep x ∧ marked work a x
    outer := fun x => keep x ∧ marked work b x
    span := q.span ∨ Crossing work a b }

def empty : State α :=
  ⟨fun _ _ => False, fun _ => False, fun _ => False, False⟩

def run (i o : α → Prop) : Nat → State α
  | 0 => empty
  | n + 1 => advance s i o n (run i o n)

/- Specification using the graph on all vertices seen so far. Both endpoints
   of a crossing must occur in the prefix, even for a zero-length walk. -/
def seen (n : Nat) (m : α → Prop) (x : α) : Prop := s.col x < n ∧ m x

def edges (n : Nat) (x y : α) : Prop :=
  s.col x < n ∧ s.col y < n ∧ e x y

def ExactBit (n : Nat) (bit mark : α → Prop) : Prop :=
  ∀ x, bit x ↔ live s n x ∧ marked (edges s n) (seen s n mark) x

structure Invariant (i o : α → Prop) (n : Nat) (q : State α) : Prop where
  same : ∀ x y, q.same x y ↔ live s n x ∧ live s n y ∧ Reach (edges s n) x y
  inner : ExactBit s n q.inner i
  outer : ExactBit s n q.outer o
  span : q.span ↔ Crossing (edges s n) (seen s n i) (seen s n o)

variable {s} {i o : α → Prop} {n : Nat} {q : State α} {x y : α}

private theorem edges_symm (x y : α) (h : edges s n x y) : edges s n y x :=
  ⟨h.2.1, h.1, s.symm _ _ h.2.2⟩

private theorem grow (p : Reach (edges s n) x y) :
    Reach (edges s (n + 1)) x y :=
  p.mono fun _ _ h => ⟨Nat.lt_succ_of_lt h.1, Nat.lt_succ_of_lt h.2.1, h.2.2⟩

/-- Every edge from the prefix to the entire future crosses the retained
    interface. In particular a gap cannot be bridged by skipping columns. -/
theorem separator (h : e x y) (old : s.col x < n) (future : n ≤ s.col y) :
    live s n x ∧ s.col y = n := by
  obtain ⟨next, right⟩ := s.adjacent x y h (Nat.lt_of_lt_of_le old future)
  have now : s.col y = n :=
    Nat.le_antisymm (next ▸ (show s.col x + 1 ≤ n from old)) future
  exact ⟨⟨next.trans now, right⟩, now⟩

/-- No retired vertex can be the endpoint of a new edge. -/
theorem attachment (h : incoming s n x y) (old : s.col x < n) : live s n x := by
  have hy : s.col y = n := h.2.2.2.resolve_left (Nat.ne_of_lt old)
  exact (separator h.1 old (Nat.le_of_eq hy.symm)).1

/-- Expand each use of a retained class to a path in the processed graph. -/
private theorem expand (inv : Invariant s i o n q) (p : Reach (join s n q) x y) :
    Reach (edges s (n + 1)) x y := by
  induction p with
  | refl => exact .refl
  | step _ h ih =>
    rcases h with old | fresh
    · exact ih.trans (grow ((inv.same _ _).mp old).2.2)
    · exact ih.step ⟨Nat.lt_succ_of_le fresh.2.1, Nat.lt_succ_of_le fresh.2.2.1, fresh.1⟩

/- For the converse, keep the endpoints of a walk in the old graph until it
   uses the new column. Each end then has a tail, possibly of length zero,
   linking it to the visible part of the walk. -/
private def Tail (s : Schedule e) (n : Nat) (x a : α) : Prop :=
  (s.col x < n ∧ live s n a ∧ Reach (edges s n) x a) ∨ (s.col x = n ∧ x = a)

private theorem Tail.fresh (h : Tail s n x y) (hx : s.col x = n) : x = y := by
  rcases h with old | new
  · exact False.elim (Nat.ne_of_lt old.1 hx)
  · exact new.2

private theorem Tail.extend {a : α} (h : Tail s n x a) (edge : edges s n x y) :
    Tail s n y a := by
  rcases h with ⟨_, liveA, p⟩ | ⟨hx, _⟩
  · exact .inl ⟨edge.2.1, liveA, (Reach.single (edges_symm _ _ edge)).trans p⟩
  · exact False.elim (Nat.ne_of_lt edge.1 hx)

private theorem incoming_tail (h : incoming s n x y) : Tail s n x x := by
  rcases Nat.lt_or_eq_of_le h.2.1 with old | new
  · exact .inl ⟨old, attachment h old, .refl⟩
  · exact .inr ⟨new, rfl⟩

private theorem Tail.exit {a : α} (t : Tail s n x a) (inv : Invariant s i o n q)
    (h : incoming s n x y) : Reach (join s n q) a y := by
  rcases t with ⟨old, liveA, p⟩ | ⟨_, rfl⟩
  · have back := (inv.same a x).mpr ⟨liveA, attachment h old, p.symm edges_symm⟩
    have ret : Reach (join s n q) a x := Reach.single (.inl back)
    exact ret.step (.inr h)
  · exact Reach.single (.inr h)

/-- Either the walk stays in the old graph, or every old excursion between
    visits to the new column can be replaced by a step within one class. -/
private theorem compress (inv : Invariant s i o n q) (hx : s.col x ≤ n)
    (p : Reach (edges s (n + 1)) x y) :
    (s.col x < n ∧ s.col y < n ∧ Reach (edges s n) x y) ∨
    ∃ a b, Tail s n x a ∧ Reach (join s n q) a b ∧ Tail s n y b := by
  induction p with
  | refl =>
    rcases Nat.lt_or_eq_of_le hx with old | new
    · exact .inl ⟨old, old, .refl⟩
    · have t : Tail s n x x := .inr ⟨new, rfl⟩
      exact .inr ⟨x, x, t, .refl, t⟩
  | @step y z _ h ih =>
    obtain ⟨hy, hz, adj⟩ := h
    by_cases touches : s.col y = n ∨ s.col z = n
    · have inc : incoming s n y z :=
        ⟨adj, Nat.le_of_lt_succ hy, Nat.le_of_lt_succ hz, touches⟩
      have last := incoming_tail (x := z) (y := y) (s := s) (n := n)
        ⟨s.symm _ _ adj, inc.2.2.1, inc.2.1, touches.symm⟩
      right
      rcases ih with ⟨ox, oy, old⟩ | ⟨a, b, ta, walk, tb⟩
      · exact ⟨y, z, .inl ⟨ox, attachment inc oy, old⟩, Reach.single (.inr inc), last⟩
      · exact ⟨a, z, ta, walk.trans (tb.exit inv inc), last⟩
    · have old : edges s n y z :=
        ⟨Nat.lt_of_le_of_ne (Nat.le_of_lt_succ hy) (fun h => touches (.inl h)),
         Nat.lt_of_le_of_ne (Nat.le_of_lt_succ hz) (fun h => touches (.inr h)), adj⟩
      rcases ih with ⟨ox, _, walk⟩ | ⟨a, b, ta, walk, tb⟩
      · exact .inl ⟨ox, old.2.1, walk.step old⟩
      · exact .inr ⟨a, b, ta, walk, tb.extend old⟩

private theorem same_next (inv : Invariant s i o n q)
    (hx : live s (n + 1) x) (hy : live s (n + 1) y) :
    Reach (join s n q) x y ↔ Reach (edges s (n + 1)) x y := by
  have fx := Nat.succ.inj hx.1
  have fy := Nat.succ.inj hy.1
  refine ⟨expand inv, fun p => ?_⟩
  rcases compress inv (Nat.le_of_eq fx) p with old | ⟨a, b, ta, walk, tb⟩
  · exact False.elim (Nat.ne_of_lt old.1 fx)
  · rwa [ta.fresh fx, tb.fresh fy]

variable {bit m : α → Prop}

private theorem Tail.loadAt (t : Tail s n x y) (ok : ExactBit s n bit m)
    (mx : m x) : load s n bit m y := by
  rcases t with ⟨ox, ly, walk⟩ | ⟨fx, rfl⟩
  · exact .inl ((ok _).mpr ⟨ly, x, ⟨ox, mx⟩, walk⟩)
  · exact .inr ⟨fx, mx⟩

private theorem expand_load (ok : ExactBit s n bit m) (h : load s n bit m x) :
    marked (edges s (n + 1)) (seen s (n + 1) m) x := by
  rcases h with old | ⟨fresh, mx⟩
  · obtain ⟨_, y, ⟨oy, my⟩, p⟩ := (ok _).mp old
    exact ⟨y, ⟨Nat.lt_succ_of_lt oy, my⟩, grow p⟩
  · exact ⟨x, ⟨Nat.lt_succ_of_le (Nat.le_of_eq fresh), mx⟩, .refl⟩

private theorem bit_next (inv : Invariant s i o n q) (ok : ExactBit s n bit m)
    (ly : live s (n + 1) y) :
    marked (join s n q) (load s n bit m) y ↔
    marked (edges s (n + 1)) (seen s (n + 1) m) y := by
  constructor
  · rintro ⟨a, flag, walk⟩
    obtain ⟨x, mx, p⟩ := expand_load ok flag
    exact ⟨x, mx, p.trans (expand inv walk)⟩
  · rintro ⟨x, ⟨hx, mx⟩, p⟩
    have fy := Nat.succ.inj ly.1
    rcases compress inv (Nat.le_of_lt_succ hx) p with old | ⟨a, b, ta, walk, tb⟩
    · exact False.elim (Nat.ne_of_lt old.2.1 fy)
    · exact ⟨a, ta.loadAt ok mx, (tb.fresh fy).symm ▸ walk⟩

private theorem span_next (inv : Invariant s i o n q) :
    (advance s i o n q).span ↔
    Crossing (edges s (n + 1)) (seen s (n + 1) i) (seen s (n + 1) o) := by
  constructor
  · rintro (latched | ⟨a, b, ma, mb, walk⟩)
    · obtain ⟨x, y, ⟨ox, ix⟩, ⟨oy, oy'⟩, p⟩ := inv.span.mp latched
      exact ⟨x, y, ⟨Nat.lt_succ_of_lt ox, ix⟩, ⟨Nat.lt_succ_of_lt oy, oy'⟩, grow p⟩
    · obtain ⟨x, ix, tx⟩ := expand_load inv.inner ma
      obtain ⟨y, oy, ty⟩ := expand_load inv.outer mb
      exact ⟨x, y, ix, oy, (tx.trans (expand inv walk)).trans (ty.symm edges_symm)⟩
  · rintro ⟨x, y, ⟨hx, ix⟩, ⟨_, oy⟩, p⟩
    rcases compress inv (Nat.le_of_lt_succ hx) p with
      ⟨ox, oy', old⟩ | ⟨a, b, ta, walk, tb⟩
    · exact .inl (inv.span.mpr ⟨x, y, ⟨ox, ix⟩, ⟨oy', oy⟩, old⟩)
    · exact .inr ⟨a, b, ta.loadAt inv.inner ix, tb.loadAt inv.outer oy, walk⟩

/-- One full column preserves the partition, both class marks and the latch. -/
theorem advance_correct (inv : Invariant s i o n q) :
    Invariant s i o (n + 1) (advance s i o n q) where
  same x y := by
    refine ⟨fun ⟨hx, hy, p⟩ => ⟨hx, hy, (same_next inv hx hy).mp p⟩, ?_⟩
    exact fun ⟨hx, hy, p⟩ => ⟨hx, hy, (same_next inv hx hy).mpr p⟩
  inner x := by
    refine ⟨fun ⟨hx, m⟩ => ⟨hx, (bit_next inv inv.inner hx).mp m⟩, ?_⟩
    exact fun ⟨hx, m⟩ => ⟨hx, (bit_next inv inv.inner hx).mpr m⟩
  outer x := by
    refine ⟨fun ⟨hx, m⟩ => ⟨hx, (bit_next inv inv.outer hx).mp m⟩, ?_⟩
    exact fun ⟨hx, m⟩ => ⟨hx, (bit_next inv inv.outer hx).mpr m⟩
  span := span_next inv

variable (s) (i o : α → Prop)

/-- Lemma 4.10. Applies to every prefix, even if the last column was empty. -/
theorem invariant (n : Nat) : Invariant s i o n (run s i o n) := by
  induction n with
  | zero =>
    have noneLive (x : α) (h : live s 0 x) : False :=
      Nat.not_lt_zero (s.col x) (h.1 ▸ Nat.lt_succ_self (s.col x))
    constructor
    · exact fun x _ => ⟨False.elim, fun h => noneLive x h.1⟩
    · exact fun x => ⟨False.elim, fun h => noneLive x h.1⟩
    · exact fun x => ⟨False.elim, fun h => noneLive x h.1⟩
    · refine ⟨False.elim, ?_⟩
      rintro ⟨x, _, ix, _, _⟩
      exact Nat.not_lt_zero (s.col x) ix.1
  | succ n ih => exact advance_correct ih

/-- Once set, the latch survives any number of later retirements. -/
theorem persistent (n k : Nat) (h : (run s i o n).span) : (run s i o (n + k)).span := by
  induction k with
  | zero => exact h
  | succ _ ih => exact .inl ih

/-- Corollary 4.11, early stopping. No coverage hypothesis is needed here. -/
theorem positive (n : Nat) : (run s i o n).span → Crossing e i o := by
  intro latched
  obtain ⟨x, y, ix, oy, p⟩ := (invariant s i o n).span.mp latched
  exact ⟨x, y, ix.2, oy.2, p.mono fun _ _ h => h.2.2⟩

/-- Corollary 4.11, complete schedule. The converse uses coverage. -/
theorem complete (n : Nat) (cover : ∀ x, s.col x < n) :
    (run s i o n).span ↔ Crossing e i o := by
  refine ⟨positive s i o n, ?_⟩
  rintro ⟨x, y, ix, oy, p⟩
  exact (invariant s i o n).span.mpr
    ⟨x, y, ⟨cover x, ix⟩, ⟨cover y, oy⟩, p.mono fun a b h => ⟨cover a, cover b, h⟩⟩

/-- Regrouping valid columns leaves every field unchanged, provided the host
    restores the schedule. Each index identifies a fixed, complete column. -/
theorem batching (n : Nat) (batches : List (List Nat))
    (order : batches.flatten = List.range n) :
    batches.foldl (fun q batch => batch.foldl (fun r k => advance s i o k r) q) empty =
      run s i o n := by
  -- Prove regrouping by induction on reports, batches and the schedule.
  let step := fun (q : State α) k => advance s i o k q
  have split (a b : List Nat) (q : State α) :
      (a ++ b).foldl step q = b.foldl step (a.foldl step q) := by
    induction a generalizing q with
    | nil => rfl
    | cons k _ ih => exact ih (step q k)
  have fuse (bs : List (List Nat)) (q : State α) :
      bs.foldl (fun r batch => batch.foldl step r) q = bs.flatten.foldl step q := by
    induction bs generalizing q with
    | nil => rfl
    | cons b bs ih => exact (ih (b.foldl step q)).trans (split b bs.flatten q).symm
  -- range.loop k tail prepends 0, …, k−1 to tail.
  have schedule (k : Nat) (tail : List Nat) :
      (List.range.loop k tail).foldl step empty = tail.foldl step (run s i o k) := by
    induction k generalizing tail with
    | zero => rfl
    | succ k ih => exact ih (k :: tail)
  exact (fuse batches empty).trans ((congrArg (fun l => List.foldl step empty l) order).trans
    (schedule n []))

/-! ## Why a neutral class must survive

    Each column has two vertices, upper and lower. Column 0 has an unmarked
    vertical edge. Column 1 has no vertical edge. Each horizontal match joins
    a vertex to the corresponding vertex in the other column.

        A ─── I
        │
        B ─── O

    The walk I → A → B → O first moves left. The rightmost frontier is empty,
    so the crossing must be latched before the component is retired.
-/
namespace Neutral

abbrev Vertex := Bool × Bool   -- (lower row?, column 1?)

def edge (a b : Vertex) : Prop :=
  a ≠ b ∧ (a.1 = b.1 ∨ (a.2 = false ∧ b.2 = false))

def schedule : Schedule edge where
  col a := a.2.toNat
  right a := a.2 = false
  symm _ _ h := ⟨Ne.symm h.1, h.2.imp Eq.symm And.symm⟩
  adjacent := by
    rintro ⟨_, u⟩ ⟨_, v⟩ _ h
    cases u <;> cases v
    · exact False.elim (Nat.lt_irrefl 0 h)
    · exact ⟨rfl, rfl⟩
    · exact False.elim (Nat.not_lt_zero 1 h)
    · exact False.elim (Nat.lt_irrefl 1 h)

def I (a : Vertex) : Prop := a = (false, true)
def O (a : Vertex) : Prop := a = (true, true)

theorem first :
    let q := run schedule I O 1
    q.same (false, false) (true, false) ∧
    (∀ a, ¬ q.inner a ∧ ¬ q.outer a) ∧ ¬ q.span := by
  have inv := invariant schedule I O 1
  have late (row : Bool) (v : Vertex)
      (h : seen schedule 1 (fun a => a = (row, true)) v) : False := by
    obtain ⟨before, rfl⟩ := h
    exact Nat.lt_irrefl 1 before
  refine ⟨(inv.same _ _).mpr ?_, fun a => ⟨?_, ?_⟩, ?_⟩
  · exact ⟨⟨rfl, rfl⟩, ⟨rfl, rfl⟩, Reach.single
      ⟨Nat.zero_lt_succ 0, Nat.zero_lt_succ 0, by decide, .inr ⟨rfl, rfl⟩⟩⟩
  · intro h
    obtain ⟨_, v, hv, _⟩ := (inv.inner _).mp h
    exact late false v hv
  · intro h
    obtain ⟨_, v, hv, _⟩ := (inv.outer _).mp h
    exact late true v hv
  · intro h
    obtain ⟨v, _, hv, _, _⟩ := inv.span.mp h
    exact late false v hv

/-- The true answer survives retirement. Using an empty state after column 0
    instead of its unmarked class would miss the crossing. -/
theorem needed :
    (run schedule I O 2).span ∧ (∀ a, ¬ live schedule 2 a) ∧
    ¬ (advance schedule I O 1 empty).span := by
  have cover : ∀ a, schedule.col a < 2 := by
    rintro ⟨_, u⟩
    change u.toNat < 2
    cases u <;> decide
  refine ⟨(complete schedule I O 2 cover).mpr ?_, ?_, ?_⟩
  · have a : Reach edge (false, true) (false, false) := Reach.single ⟨by decide, .inl rfl⟩
    have b : Reach edge (false, true) (true, false) := a.step ⟨by decide, .inr ⟨rfl, rfl⟩⟩
    exact ⟨_, _, rfl, rfl, b.step ⟨by decide, .inl rfl⟩⟩
  · rintro ⟨_, u⟩ ⟨h, hu⟩
    change u = false at hu
    cases hu
    exact Nat.ne_of_lt (Nat.lt_succ_self 1) h
  · have horizontal {a b : Vertex} (p : Reach (join schedule 1 empty) a b) :
        a.1 = b.1 := by
      induction p with
      | refl => rfl
      | @step x y _ j ih =>
        rcases j with impossible | ⟨⟨_, h⟩, _, _, touches⟩
        · exact False.elim impossible
        rcases h with same | ⟨x0, y0⟩
        · exact ih.trans same
        have zero (v : Vertex) (hv : v.2 = false) : schedule.col v ≠ 1 := by
          change v.2.toNat ≠ 1
          rw [hv]
          decide
        exact False.elim (touches.elim (zero x x0) (zero y y0))
    rintro (old | ⟨a, b, ma, mb, p⟩)
    · exact False.elim old
    have ha : a = (false, true) := (ma.resolve_left id).2
    have hb : b = (true, true) := (mb.resolve_left id).2
    cases ha
    cases hb
    exact Bool.false_ne_true (horizontal p)

end Neutral
end TileOp.Frontier
