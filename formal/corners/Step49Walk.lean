import TileOp.Walk

/-!
# Forty-nine jumps round a missing prime

Stand at P. Take Z away. Where can you go in 49 jumps of squared
length at most 40? Here we allow the whole plane, and repeat visits.

On sheet i keep two lists. The long list is a proposed distance
class. A jump from it must land on the same or an adjacent sheet.
The short list is for walks to Q in the allotted time. A walker just
arriving at Q on time has advanced one sheet per jump. Working back
from Q then puts the walker on the short list at every step.

Only those short lists need primality proofs. We prove that we
really can use every entry. Count the continuations from each one
by adding the counts just ahead, starting with a single way to
finish from Q with no jumps left.
-/

namespace TileOp.Step49
open Radial

def P : Point := (449,60010446)
def Q : Point := (449,60010454)
def Z : Point := (450,60010451)
def U : Point := (497,60010428)
def V : Point := (497,60010432)

def Allowed (p : Point) := GPrime p ∧ p ≠ Z

/-- The list contains the landing of every jump, excluding the departure. -/
inductive Goes : Point → List Point → Prop
  | stop : Allowed Q → Goes Q []
  | jump {p q xs} : Edge Allowed 40 p q → Goes q xs → Goes p (q :: xs)

abbrev Small (p : Point) :=
  Ring (Oct GPrime) 60000000 60032768 p ∧ p ≠ Z ∧ p.1 ≤ 497

abbrev Near (p q : Point) := p ≠ q ∧ distSq p q ≤ 40

structure Sheets where
  front : Nat → List Point
  road : Nat → List Point
  ways : Nat → Point → Nat

def Next (L : Sheets) (i : Nat) (p q : Point) : Prop :=
  (q ∈ L.front (i - 1) ∨ q ∈ L.front i ∨ q ∈ L.front (i + 1)) ∧
  (q ∈ L.road (i + 1) → p ∈ L.road i)

instance (L : Sheets) (i : Nat) (p q : Point) : Decidable (Next L i p q) := by
  unfold Next
  infer_instance

def choices (L : Sheets) (i : Nat) (p : Point) :=
  (L.road (i + 1)).filter fun q => decide (Near p q)

structure Sound (L : Sheets) : Prop where
  step : ∀ i, i < 49 → ∀ p ∈ L.front i, ∀ q, Edge Allowed 40 p q → Next L i p q
  early : ∀ i, i < 49 → Q ∉ L.front i
  within : ∀ i, i ≤ 49 → ∀ p ∈ L.road i, p ∈ L.front i
  valid : ∀ i, i ≤ 49 → ∀ p ∈ L.road i, Small p
  distinct : ∀ i, i ≤ 49 → (L.road i).Nodup
  prior : ∀ i, i < 49 → ∀ q ∈ L.road (i + 1), ∃ p ∈ L.road i, Near p q
  positive : ∀ i, i ≤ 49 → ∀ p ∈ L.road i, 0 < L.ways i p
  count : ∀ i, i < 49 → ∀ p ∈ L.road i,
    L.ways i p = ((choices L i p).map (L.ways (i + 1))).sum
  first : L.road 0 = [P]
  last : L.road 49 = [Q]
  unit : L.ways 49 Q = 1

variable {L : Sheets} {p q z : Point} {i n k : Nat} {xs : List Point}

/-- Even allowing arbitrary detours and backtracking. -/
theorem Sound.lower (h : Sound L) (hp : p ∈ L.front i) (path : Goes p xs) :
    49 ≤ i + xs.length := by
  induction path generalizing i with
  | stop =>
    simp only [List.length_nil, Nat.add_zero]
    exact Nat.le_of_not_lt fun lt => h.early _ lt hp
  | jump edge _ ih =>
    rw [List.length_cons]
    by_cases hi : i < 49
    · rcases (h.step _ hi _ hp _ edge).1 with a | a | a <;>
        have := ih a <;> omega
    · omega

theorem Sound.advance (h : Sound L) (hp : p ∈ L.front i)
    (edge : Edge Allowed 40 p q) (path : Goes q xs) (budget : i + (xs.length + 1) ≤ 49) :
    q ∈ L.front (i + 1) := by
  rcases (h.step _ (by omega) _ hp _ edge).1 with a | a | a
  · have := h.lower a path
    omega
  · have := h.lower a path
    omega
  · exact a

theorem Sound.on_road (h : Sound L) (hp : p ∈ L.front i)
    (path : Goes p xs) (budget : i + xs.length ≤ 49) : p ∈ L.road i := by
  induction path generalizing i with
  | stop a =>
    have := h.lower hp (.stop a)
    simp only [List.length_nil, Nat.add_zero] at this budget
    rw [show i = 49 by omega, h.last]
    simp
  | jump edge tail ih =>
    rw [List.length_cons] at budget
    exact (h.step _ (by omega) _ hp _ edge).2 (ih (h.advance hp edge tail budget) (by omega))

theorem Sound.position (h : Sound L) (hp : p ∈ L.front i)
    (path : Goes p xs) (budget : i + xs.length ≤ 49) (atNth : (p::xs)[n]? = some z) :
    z ∈ L.road (i + n) := by
  induction n generalizing i p xs with
  | zero =>
    simp only [List.getElem?_cons_zero, Option.some.injEq] at atNth
    exact atNth ▸ h.on_road hp path budget
  | succ n ih =>
    cases path with
    | stop => simp at atNth
    | jump edge tail =>
      rw [List.length_cons] at budget
      rw [show i + (n+1) = i+1+n by omega]
      exact ih (h.advance hp edge tail budget) tail (by omega) atNth

theorem Sound.bounded (h : Sound L) (hp : p ∈ L.front i)
    (path : Goes p xs) (budget : i + xs.length ≤ 49) :
    Walk.Checked 40 60000000 60032768 p xs.length xs Q ∧
    ∀ z ∈ p::xs, z ≠ Z ∧ z.1 ≤ 497 := by
  induction path generalizing i with
  | stop a =>
    have v := h.valid _ (by omega) _ (h.on_road hp (.stop a) budget)
    exact ⟨.stop v.1, fun _ hz => (List.mem_singleton.mp hz).symm ▸ v.2⟩
  | jump edge tail ih =>
    have v := h.valid _ (by omega) _ (h.on_road hp (.jump edge tail) budget)
    rw [List.length_cons] at budget
    obtain ⟨road, inStrip⟩ := ih (h.advance hp edge tail budget) (by omega)
    refine ⟨.jump ⟨v.1, road.first, edge.2.2⟩ road, ?_⟩
    intro z hz
    rcases List.mem_cons.mp hz with rfl | later
    · exact v.2
    · exact inStrip _ later

/-! ## Count by landing lists -/

/-- A mathematical enumeration. The kernel need only check its recurrence. -/
def routes (L : Sheets) : Nat → Nat → Point → List (List Point)
  | 0, _, _ => [[]]
  | k+1, i, p =>
    (choices L i p).flatMap fun q => (routes L k (i+1) q).map fun ys => q::ys

theorem Sound.edge (h : Sound L) (hp : p ∈ L.road i) (hi : i < 49)
    (hq : q ∈ L.road (i+1)) (near : Near p q) : Edge Allowed 40 p q := by
  have a := h.valid i (by omega) _ hp
  have b := h.valid (i+1) (by omega) _ hq
  exact ⟨⟨a.1.1.1, a.2.1⟩, ⟨b.1.1.1, b.2.1⟩, near⟩

theorem Sound.listed (h : Sound L) (hp : p ∈ L.road i) (eq : i+k = 49) :
    xs ∈ routes L k i p ↔ Goes p xs ∧ xs.length = k := by
  induction k generalizing p i xs with
  | zero =>
    have v := h.valid i (by omega) p hp
    rw [show i = 49 by omega, h.last, List.mem_singleton] at hp
    subst p
    rw [routes, List.mem_singleton, List.length_eq_zero_iff]
    exact ⟨fun hx => ⟨hx.symm ▸ Goes.stop ⟨v.1.1.1,v.2.1⟩, hx⟩, And.right⟩
  | succ k ih =>
    rw [routes, List.mem_flatMap]
    constructor
    · rintro ⟨q, hq, mem⟩
      obtain ⟨ys, sub, rfl⟩ := List.mem_map.mp mem
      rw [choices, List.mem_filter, decide_eq_true_eq] at hq
      obtain ⟨tail, len⟩ := (ih hq.1 (by omega)).mp sub
      exact ⟨.jump (h.edge hp (by omega) hq.1 hq.2) tail, congrArg Nat.succ len⟩
    · rintro ⟨path, len⟩
      cases path with
      | stop => contradiction
      | @jump _ q ys edge tail =>
        rw [List.length_cons, Nat.succ.injEq] at len
        have next := h.advance (h.within _ (by omega) _ hp) edge tail (by omega)
        have hq := h.on_road next tail (by omega)
        exact ⟨q, List.mem_filter.mpr ⟨hq, decide_eq_true edge.2.2⟩,
          List.mem_map.mpr ⟨ys, (ih hq (by omega)).mpr ⟨tail,len⟩, rfl⟩⟩

theorem Sound.nodup (h : Sound L) (eq : i+k = 49) (p : Point) :
    (routes L k i p).Nodup := by
  induction k generalizing p i with
  | zero => rw [routes]; decide
  | succ k ih =>
    rw [routes]
    apply List.pairwise_flatMap.mpr
    refine ⟨?_,?_⟩
    · intro q _
      apply List.pairwise_map.mpr
      exact (ih (i := i+1) (by omega) q).imp (fun ne e => ne (List.cons.inj e).2)
    · have nd : (choices L i p).Nodup :=
        List.Pairwise.filter _ (h.distinct (i+1) (by omega))
      apply nd.imp
      intro a b ne x hx y hy e
      obtain ⟨u,_,rfl⟩ := List.mem_map.mp hx
      obtain ⟨v,_,rfl⟩ := List.mem_map.mp hy
      exact ne (List.cons.inj e).1

theorem Sound.counts (h : Sound L) (hp : p ∈ L.road i) (eq : i+k = 49) :
    (routes L k i p).length = L.ways i p := by
  induction k generalizing p i with
  | zero =>
    rw [show i = 49 by omega, h.last, List.mem_singleton] at hp
    rw [show i = 49 by omega, hp, h.unit]
    rfl
  | succ k ih =>
    rw [routes, h.count i (by omega) _ hp, List.length_flatMap]
    apply congrArg List.sum
    apply List.map_congr_left
    intro q hq
    rw [choices, List.mem_filter] at hq
    rw [List.length_map]
    exact ih hq.1 (by omega)

theorem Sound.source (h : Sound L) : P ∈ L.road 0 := by
  rw [h.first]; simp

/-! ## Does each of the named primes really lie on a shortest walk? -/

private theorem prepend (h : Sound L) (hp : p ∈ L.road i) (path : Goes p xs)
    (eq : i + xs.length = 49) (keep : z ∈ p :: xs) :
    ∃ ys, Goes P ys ∧ ys.length = 49 ∧ z ∈ P :: ys := by
  induction i generalizing p xs with
  | zero =>
    rw [h.first, List.mem_singleton] at hp
    subst p
    exact ⟨_, path, by omega, keep⟩
  | succ i ih =>
    obtain ⟨q, hq, near⟩ := h.prior _ (by omega) _ hp
    exact ih hq (.jump (h.edge hq (by omega) hp near) path)
      (by rw [List.length_cons]; omega) (List.mem_cons_of_mem _ keep)

def stops (L : Sheets) := (List.range 50).flatMap L.road

theorem Sound.used (h : Sound L) (z : Point) :
    z ∈ stops L ↔ ∃ xs, Goes P xs ∧ xs.length = 49 ∧ z ∈ P :: xs := by
  constructor
  · intro hz
    obtain ⟨i, hi, here⟩ := List.mem_flatMap.mp hz
    rw [List.mem_range] at hi
    have eq : i + (49 - i) = 49 := by omega
    have positive := h.positive _ (by omega) _ here
    rw [← h.counts here eq] at positive
    obtain ⟨xs, mem⟩ := List.length_pos_iff_exists_mem.mp positive
    obtain ⟨path, len⟩ := (h.listed here eq).mp mem
    exact prepend h here path (by omega) List.mem_cons_self
  · rintro ⟨xs, path, len, hz⟩
    obtain ⟨n, atNth⟩ := List.mem_iff_getElem?.mp hz
    have le := (List.getElem?_eq_some_iff.mp atNth).choose
    rw [List.length_cons, len] at le
    exact List.mem_flatMap.mpr ⟨0+n, List.mem_range.mpr (by omega),
      h.position (h.within 0 (by decide) _ h.source) path (by omega) atNth⟩

end TileOp.Step49
