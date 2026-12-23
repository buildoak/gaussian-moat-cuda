import TileOp.Latch
import TileOp.Height

/-!
# What if the columns arrive out of order? (§7.2)

One arrival is a fixed, complete column, identified by its index. The
host processes consecutive columns starting with the first unread one.
One late arrival may release several columns that were waiting for it.

We prove that any permutation of the columns gives exactly the same
frontier. Separately we bound the number of buffered reports under
a window rule. The order of arrival affects that number.

Only the unread columns need to be stored. The lists of earlier indices
in the proofs below are for accounting.
-/

namespace TileOp.Delivery

structure Desk where
  first : Nat
  waiting : List Nat

def start : Desk := ⟨0, []⟩

def Desk.arrive (s : Desk) (i : Nat) : Desk := ⟨s.first, i :: s.waiting⟩

def Desk.read (s : Desk) : Desk := ⟨s.first+1, s.waiting.erase s.first⟩

/-- One successful read removes one buffered column. -/
def drain : Nat → Desk → Desk
  | 0, s => s
  | fuel + 1, s => if s.first ∈ s.waiting then drain fuel s.read else s

def deliver (s : Desk) (i : Nat) : Desk :=
  drain (s.waiting.length+1) (s.arrive i)

def desk (xs : List Nat) : Desk := xs.foldl deliver start

/-- Only indices. The actual reports for a column are fixed before delivery. -/
def batches (s : Desk) : List Nat → List (List Nat)
  | [] => []
  | i :: xs =>
    let t := deliver s i
    List.range' s.first (t.first-s.first) :: batches t xs

def ledger (s : Desk) := List.range s.first ++ s.waiting

private theorem consume (n : Nat) (s : Desk) (fuel : s.waiting.length ≤ n) :
    let t := drain n s
    s.first ≤ t.first ∧ t.first ∉ t.waiting ∧ (ledger t).Perm (ledger s) := by
  induction n generalizing s with
  | zero =>
    have h := List.eq_nil_of_length_eq_zero (Nat.eq_zero_of_le_zero fuel)
    exact ⟨Nat.le_refl _,by simp [drain,h],List.Perm.refl _⟩
  | succ n ih =>
    simp only [drain]
    split
    next h =>
      have enough : s.read.waiting.length ≤ n := by
        simp only [Desk.read,List.length_erase_of_mem h]
        omega
      have step : (ledger s).Perm (ledger s.read) := by
        unfold ledger
        simp only [Desk.read,List.range_succ,List.append_assoc,List.singleton_append]
        exact (List.perm_cons_erase h).append_left _
      obtain ⟨le,stop,all⟩ := ih s.read enough
      exact ⟨Nat.le_trans (Nat.le_succ _) le,stop,all.trans step.symm⟩
    next h => exact ⟨Nat.le_refl _,h,List.Perm.refl _⟩

theorem delivery (s : Desk) (i : Nat) :
    let t := deliver s i
    s.first ≤ t.first ∧ t.first ∉ t.waiting ∧ (ledger t).Perm (i :: ledger s) := by
  obtain ⟨le,stop,perm⟩ := consume (s.waiting.length+1) (s.arrive i) (Nat.le_refl _)
  exact ⟨le, stop, perm.trans List.perm_middle⟩

private theorem received (s : Desk) (xs : List Nat) (gap : s.first ∉ s.waiting) :
    let t := xs.foldl deliver s
    t.first ∉ t.waiting ∧ (ledger t).Perm (xs ++ ledger s) := by
  induction xs generalizing s with
  | nil => exact ⟨gap,List.Perm.refl _⟩
  | cons i xs ih =>
    obtain ⟨_,missing,perm⟩ := delivery s i
    obtain ⟨stop,all⟩ := ih (deliver s i) missing
    exact ⟨stop,all.trans ((perm.append_left xs).trans List.perm_middle)⟩

/-- The least absent column is exactly where the host stops. -/
theorem gap (xs : List Nat) :
    (∀ j, j < (desk xs).first → j ∈ xs) ∧ (desk xs).first ∉ xs := by
  obtain ⟨stop,h⟩ := received start xs (by simp [start])
  change (desk xs).first ∉ (desk xs).waiting at stop
  change (ledger (desk xs)).Perm (xs ++ []) at h
  rw [List.append_nil] at h
  constructor
  · intro j hj
    exact h.mem_iff.mp (List.mem_append_left _ (List.mem_range.mpr hj))
  · intro bad
    have v := h.mem_iff.mpr bad
    simp only [ledger,List.mem_append,List.mem_range] at v
    exact v.elim (Nat.lt_irrefl _) stop

theorem all_read {xs : List Nat} {n : Nat} (order : xs.Perm (List.range n)) :
    (desk xs).first = n ∧ (desk xs).waiting = [] := by
  obtain ⟨missing,h⟩ := received start xs (by simp [start])
  change (ledger (desk xs)).Perm (xs ++ []) at h
  rw [List.append_nil] at h
  have sz := (h.trans order).length_eq
  simp only [ledger,List.length_append,List.length_range] at sz
  have le : n ≤ (desk xs).first := by
    apply Nat.le_of_not_lt
    intro lt
    exact (gap xs).2 (order.mem_iff.mpr (List.mem_range.mpr lt))
  exact ⟨by omega,List.eq_nil_of_length_eq_zero (by omega)⟩

private theorem splice {a b : Nat} (le : a ≤ b) :
    List.range a ++ List.range' a (b-a) = List.range b := by
  have h := List.range'_append_1 (s:=0) (m:=a) (n:=b-a)
  simpa only [List.range_eq_range',Nat.zero_add,Nat.add_sub_of_le le] using h

theorem history (s : Desk) (xs : List Nat) :
    List.range s.first ++ (batches s xs).flatten =
      List.range (xs.foldl deliver s).first := by
  induction xs generalizing s with
  | nil => simp [batches]
  | cons i xs ih =>
    simp only [batches,List.flatten_cons,List.foldl_cons]
    rw [← List.append_assoc,splice (delivery s i).1]
    exact ih (deliver s i)

theorem restored (xs : List Nat) :
    (batches start xs).flatten = List.range (desk xs).first :=
  history start xs

/-- All fields of the frontier agree, even while a delivery is overdue. -/
theorem state {α : Type} {e : α → α → Prop} (s : Frontier.Schedule e)
    (i o : α → Prop) (xs : List Nat) :
    (batches start xs).foldl
        (fun q batch => batch.foldl (fun r k => Frontier.advance s i o k r) q)
        Frontier.empty =
      Frontier.run s i o (desk xs).first :=
  Frontier.batching _ _ _ _ _ (restored xs)

/-- Complete delivery in *any* order gives the full-precision answer.
    The two integer comparisons need the same radius guard as in §4.5. -/
theorem crossing (a : Annulus) (A : a.Reports) (hr : a.K ≤ (a.r : Int) ^ 2)
    (xs : List Nat) (order : xs.Perm (List.range a.columns)) :
    (a.consume A a.innerTest a.outerTest (batches start xs)).span ↔ a.crossing := by
  rw [a.optimized A hr (restored xs),(all_read order).1,a.exact_verdict]

def openPackets (a : Annulus) (w : a.Tile → Local.Packet.Wire) (xs : List Nat) :
    Frontier.State (a.Entry w) :=
  (batches start xs).foldl (fun q batch => batch.foldl (fun r k =>
    Frontier.advance (a.byteSchedule w)
      (fun x => Local.Packet.bit (w x.tile) 196 (x.label - 1) = true)
      (fun x => Local.Packet.bit (w x.tile) 212 (x.label - 1) = true) k r) q)
    Frontier.empty

theorem decoded (a : Annulus) (w : a.Tile → Local.Packet.Wire) (xs : List Nat) :
    openPackets a w xs = a.decoded w (desk xs).first :=
  state _ _ _ _

/-- Each address must carry the expected bytes. Reordering cannot repair
    a damaged packet, a failed job or a missing column. -/
theorem packets (a : Annulus) (A : a.Reports) (w : a.Tile → Local.Packet.Wire)
    (prior : a.Tile → Prop) (hr : a.K ≤ (a.r : Int) ^ 2)
    (copy : ∀ t, w t = a.packets A prior t)
    (ok : ∀ t, Local.Packet.accepted (w t))
    (xs : List Nat) (order : xs.Perm (List.range a.columns)) :
    (openPackets a w xs).span ↔ a.crossing := by
  rw [decoded,(all_read order).1,
    a.decoded_prefix A w prior hr (fun t _ => copy t) (fun t _ => ok t),a.exact_verdict]

/-! ## How much space does the buffer need? -/

def Window (q : Nat) (s : Desk) : Prop :=
  s.waiting.Nodup ∧ ∀ i ∈ s.waiting, s.first ≤ i ∧ i < s.first+q

def Allowed (q : Nat) (s : Desk) (i : Nat) : Prop :=
  i ∉ s.waiting ∧ s.first ≤ i ∧ i < s.first+q

def Within (q : Nat) : Desk → List Nat → Prop
  | _, [] => True
  | s, i :: xs => Allowed q s i ∧ Within q (deliver s i) xs

def letters (height : Nat → Nat) (xs : List Nat) := (xs.map height).sum

/-- Count the newly arrived column *before* processing any waiting columns. -/
def peak (height : Nat → Nat) : Desk → List Nat → Nat
  | _, [] => 0
  | s, i :: xs =>
    max (letters height (i :: s.waiting)) (peak height (deliver s i) xs)

variable {q : Nat} {s : Desk}

theorem admitted (win : Window q s) {i : Nat} (ok : Allowed q s i) :
    Window q (s.arrive i) := by
  refine ⟨List.nodup_cons.mpr ⟨ok.1,win.1⟩,?_⟩
  intro k hk
  rcases List.mem_cons.mp hk with eq | old
  · subst k
    exact ok.2
  · exact win.2 k old

theorem shift (win : Window q s) (n : Nat) : Window q (drain n s) := by
  induction n generalizing s with
  | zero => exact win
  | succ n ih =>
    simp only [drain]
    split
    · apply ih
      refine ⟨win.1.erase _,?_⟩
      intro j hj
      change j ∈ s.waiting.erase s.first at hj
      have diff : j ≠ s.first := fun eq => win.1.not_mem_erase (eq ▸ hj)
      obtain ⟨lo,hi⟩ := win.2 _ (List.erase_subset hj)
      change s.first+1 ≤ j ∧ j < s.first+1+q
      omega
    · exact win

private theorem distinct {xs ys : List Nat} (unique : xs.Nodup) (sub : xs ⊆ ys) :
    xs.length ≤ ys.length := by
  induction xs generalizing ys with
  | nil => exact Nat.zero_le _
  | cons i xs ih =>
    obtain ⟨miss,nd⟩ := List.nodup_cons.mp unique
    have here : i ∈ ys := sub List.mem_cons_self
    have rest : xs ⊆ ys.erase i := by
      intro j hj
      have ne : j ≠ i := fun eq => miss (eq ▸ hj)
      exact (List.mem_erase_of_ne ne).mpr (sub (List.mem_cons_of_mem _ hj))
    have le := ih nd rest
    have size := (List.perm_cons_erase here).length_eq
    simp only [List.length_cons] at size ⊢
    omega

theorem room (win : Window q s) : s.waiting.length ≤ q := by
  have sub : s.waiting ⊆ List.range' s.first q := by
    intro i hi
    obtain ⟨lo,up⟩ := win.2 _ hi
    exact List.mem_range'.mpr ⟨i-s.first,by omega,by omega⟩
  simpa only [List.length_range'] using distinct win.1 sub

private theorem weight {h : Nat → Nat} {b : Nat} (cap : ∀ i, h i ≤ b) (xs : List Nat) :
    letters h xs ≤ xs.length * b := by
  induction xs with
  | nil => simp [letters]
  | cons k ks ih =>
    have step := cap k
    rw [show letters h (k :: ks) = h k + letters h ks by simp [letters],
      List.length_cons,Nat.succ_mul]
    omega

/-- q consecutive columns, up to b reports per column. No assumption on
    their relative finishing times or on the number of deliveries. -/
theorem capacity {h : Nat → Nat} {b : Nat} (cap : ∀ i, h i ≤ b)
    (xs : List Nat) (policy : Within q start xs) : peak h start xs ≤ q * b := by
  suffices ∀ t, Window q t → Within q t xs → peak h t xs ≤ q * b from
    this start (by simp [Window,start]) policy
  clear policy
  induction xs with
  | nil => exact fun _ _ _ => Nat.zero_le _
  | cons i xs ih =>
    intro t win ok
    obtain ⟨fresh,rest⟩ := ok
    have step := admitted win fresh
    have small := Nat.mul_le_mul_right b (room step)
    exact Nat.max_le.mpr ⟨Nat.le_trans (weight cap _) small,ih _ (shift step _) rest⟩

/-- Use the height bound of Theorem 15 at any radius. -/
theorem grid (a : Annulus) (xs : List Nat) (policy : Within q start xs) :
    peak (Grid.height a.r a.R a.S) start xs ≤ q * Grid.heightCap (a.R-a.r) a.S :=
  capacity (fun _ => Grid.height_le a.radii a.side) xs policy

/-- The sharper height bound in §4.8 gives a concrete budget for four
    columns on the large K = 40 grid. Count only the reports themselves. -/
theorem four_columns (xs : List Nat) (policy : Within 4 start xs) :
    let a := Annulus.selected40
    256 * peak (Grid.height a.r a.R a.S) start xs ≤ 1484800 :=
  Nat.mul_le_mul_left 256 (capacity Grid.selected40_peak.1 xs policy)

/-! ## Seven columns and a buffer for sixteen reports -/

open Annulus.FourCut

/-- The column heights come from the grid. Columns outside this example
    are assigned zero reports. -/
def size (R i : Nat) :=
  if i < 7 then (interval R i).2 + 1 - (interval R i).1 else 0

theorem sizes (R i : Nat) (radius : R ∈ [47,48]) (valid : i < 7) :
    size R i = Grid.height 35 R 5 i := by
  rw [size,if_pos valid,pile R i radius valid]

def forward := [0,1,2,3,4,5,6]
def pairs := [1,0,3,2,5,4,6]
def backward := [6,5,4,3,2,1,0]

set_option maxRecDepth 4096 in
theorem piles :
    forward.map (size 47) = [4,4,4,4,5,4,3] ∧
    forward.map (size 48) = [4,4,4,5,5,5,3] ∧
    [forward,pairs,backward].map (peak (size 47) start) = [5,9,28] ∧
    [forward,pairs,backward].map (peak (size 48) start) = [5,10,30] := by
  decide +kernel

/-- The same columns can arrive in any order. When do we
    actually know that there is a crossing? -/
theorem answer (xs : List Nat) :
    (openPackets narrow (wire narrow) xs).span ↔ 4 ≤ (desk xs).first := by
  rw [decoded,Latch.fourth]

theorem delayed :
    ¬ (openPackets narrow (wire narrow) [1,0,3]).span ∧
    (openPackets narrow (wire narrow) [1,0,3,2]).span := by
  rw [answer,answer]
  decide +kernel

private theorem plus (h : Nat → Nat) (a b : List Nat) :
    letters h (a ++ b) = letters h a + letters h b := by
  induction a with
  | nil => simp [letters]
  | cons x xs ih =>
    simp only [letters,List.cons_append,List.map_cons,List.sum_cons] at *
    omega

private theorem before_last (h : Nat → Nat) (s : Desk) (xs : List Nat) (i : Nat) :
    letters h (i :: (xs.foldl deliver s).waiting) ≤ peak h s (xs ++ [i]) := by
  induction xs generalizing s with
  | nil => exact Nat.le_max_left _ _
  | cons x xs ih =>
    exact Nat.le_trans (ih (deliver s x)) (Nat.le_max_right _ _)

/-- If the host must wait until the last delivery, the buffer holds
    columns 3 to 6 when that delivery arrives. -/
theorem sixteen (xs : List Nat) (i : Nat) (order : (xs ++ [i]).Perm (List.range 7))
    (late : ¬ (openPackets narrow (wire narrow) xs).span) :
    16 ≤ peak (size 47) start (xs ++ [i]) := by
  obtain ⟨_,perm⟩ := received start xs (by simp [start])
  change (ledger (desk xs)).Perm (xs ++ []) at perm
  rw [List.append_nil] at perm
  have all : (List.range (desk xs).first ++ i :: (desk xs).waiting).Perm (List.range 7) :=
    List.perm_middle.trans ((perm.cons i).trans
      ((List.perm_append_singleton i xs).symm.trans order))
  have sum : letters (size 47) (List.range (desk xs).first ++ i :: (desk xs).waiting) =
      letters (size 47) (List.range 7) := (all.map _).sum_nat
  rw [plus,show letters (size 47) (List.range 7) = 28 by decide +kernel] at sum
  have small : letters (size 47) (List.range (desk xs).first) ≤ 12 := by
    rw [answer] at late
    have cases : (desk xs).first ∈ [0,1,2,3] := by simp; omega
    exact (show ∀ k ∈ [0,1,2,3], letters (size 47) (List.range k) ≤ 12 by
      decide +kernel) _ cases
  exact Nat.le_trans (show 16 ≤ letters (size 47) (i :: (desk xs).waiting) by omega)
    (before_last _ start xs i)

/-- Hold column 3 back. The lower bound is attained. -/
theorem tight :
    let xs := [0,1,2,4,5,6]
    (xs ++ [3]).Perm (List.range 7) ∧
    ¬ (openPackets narrow (wire narrow) xs).span ∧
    (openPackets narrow (wire narrow) (xs ++ [3])).span ∧
    peak (size 47) start (xs ++ [3]) = 16 := by
  simp only [answer]
  decide +kernel

end TileOp.Delivery
