import TileOp.Island

/-!
# An executable check for the island

A drawing is a finite array of columns. A column lists half-open
intervals of ordinates. We allow any drawing. Its construction and
its encoding as a walk on the grid are irrelevant to soundness.

For a single source interval, thirteen differences tell us which
sites might jump outside. Merge overlapping runs before testing any
point. At each survivor, inspect every possible destination outside.
-/

namespace TileOp.IslandCheck

open Radial Island Island.Outline

abbrev Span := Int × Int
abbrev Drawing := Array (List Span)

def columns (g : Drawing) (x : Int) : List Span :=
  if x < 0 then [] else g[x.toNat]?.getD []

def inside (g : Drawing) (p : Point) : Bool :=
  (columns g p.1).any fun i => decide (i.1 ≤ p.2 ∧ p.2 < i.2)

def supported (x : Nat) (i : Span) : Bool :=
  decide (x ≤ 500000 ∧ 66000000 ≤ i.1 ∧ i.1 < i.2 ∧ i.2 ≤ 67500000)

/-- Every odd divisor from 3 through 79 contains a factor on this
    short list. We can reuse the list at every off-axis site. -/
private def factors : List Nat :=
  [3,5,7,11,13,17,19,23,29,31,37,41,43,47,53,59,61,67,71,73,79]

private def trial79 (n : Nat) : Bool :=
  factors.all fun d => decide (¬ d ∣ n)

private theorem trial79_eq (n : Nat) : trial79 n = trial n 79 := by
  have covers : ∀ d : Fin 80, 3 ≤ d.val → d.val % 2 = 1 →
      ∃ f ∈ factors, f ∣ d.val := by decide +kernel
  have short : ∀ f ∈ factors, 3 ≤ f ∧ f ≤ 79 ∧ f % 2 = 1 := by decide +kernel
  rw [Bool.eq_iff_iff, trial_iff]
  simp only [trial79, List.all_eq_true, decide_eq_true_eq]
  constructor
  · intro good d le hi odd div
    obtain ⟨f, mem, fd⟩ := covers ⟨d, by omega⟩ le odd
    exact good f mem (Nat.dvd_trans fd div)
  · intro good f mem
    obtain ⟨le, hi, odd⟩ := short f mem
    exact good f le hi odd

private def test (p : Point) : Bool :=
  if p.1 = 0 then probe p else
    let n := (normSq p).toNat
    decide (n%2 ≠ 0) && trial79 n && decide (Lucas.residue 64 n 2 (n-1) = 1)

private theorem test_eq (p : Point) : test p = probe p := by
  unfold test
  split
  · rfl
  next h =>
    rw [probe, if_neg h]
    simp only [trial79_eq]

/-- If the source survives the probe, every destination in the folded
    octant outside the drawing must fail it. -/
def clear (g : Drawing) (p : Point) : Bool :=
  !test p || offsets.all fun v =>
    let q := Boundary.move p v
    decide (q.1 < 0) || inside g q || !test q

/-- Insert a run into a union of half-open intervals. -/
private def insertRun (i : Span) : List Span → List Span
  | [] => [i]
  | j :: js =>
    if i.2 < j.1 then i :: j :: js
    else if j.2 < i.1 then j :: insertRun i js
    else insertRun (min i.1 j.1, max i.2 j.2) js

private def compact : List Span → List Span
  | [] => []
  | i :: is => if i.1 < i.2 then insertRun i (compact is) else compact is

/-- The full set of runs for one source interval, before coalescing. -/
def candidates (g : Drawing) (x : Int) (i : Span) : List Span :=
  (List.range 13).flatMap fun (t : Nat) =>
    let dx := (t : Int) - 6
    if x + dx < 0 then []
    else runs (Overgraph.vertical 36 dx.natAbs) i.1 i.2 (columns g (x + dx))

def scan (g : Drawing) (x : Int) (i : Span) : Bool :=
  (compact (candidates g x i)).all fun j =>
    (List.range (j.2 - j.1).toNat).all fun k => clear g (x, j.1 + k)

/-- Test the seed and all interval bounds before scanning the boundary. -/
def check (g : Drawing) : Bool :=
  inside g seed &&
  (List.range g.size).all (fun x => (columns g x).all (supported x)) &&
  (List.range g.size).all (fun x => (columns g x).all (scan g x))

variable {g : Drawing} {p : Point} {i : Span} {x y : Int} {xs : List Span}

/-! ## Coalescing never loses a site -/

private def Covers (xs : List Span) (y : Int) : Prop :=
  ∃ j ∈ xs, j.1 ≤ y ∧ y < j.2

private theorem covers_cons :
    Covers (i :: xs) y ↔ (i.1 ≤ y ∧ y < i.2) ∨ Covers xs y := by
  simp [Covers]

private theorem insert_covers (h : Covers (i :: xs) y) : Covers (insertRun i xs) y := by
  induction xs generalizing i with
  | nil => exact h
  | cons j js ih =>
    rw [insertRun]
    split
    · exact h
    rw [covers_cons, covers_cons] at h
    split
    · rw [covers_cons]
      rcases h with a | b | rest
      · exact .inr (ih (covers_cons.mpr (.inl a)))
      · exact .inl b
      · exact .inr (ih (covers_cons.mpr (.inr rest)))
    · apply ih
      rw [covers_cons]
      rcases h with a | b | rest
      · exact .inl ⟨Int.le_trans (Int.min_le_left _ _) a.1,
          Int.lt_of_lt_of_le a.2 (Int.le_max_left _ _)⟩
      · exact .inl ⟨Int.le_trans (Int.min_le_right _ _) b.1,
          Int.lt_of_lt_of_le b.2 (Int.le_max_right _ _)⟩
      · exact .inr rest

private theorem compact_covers (h : Covers xs y) : Covers (compact xs) y := by
  induction xs with
  | nil => exact h
  | cons i is ih =>
    rw [compact]
    rw [covers_cons] at h
    split
    · exact insert_covers (covers_cons.mpr (h.imp_right ih))
    · exact ih (h.resolve_left (by omega))

/-! ## Connecting the executable test to the outline argument -/

theorem inside_iff : inside g p = true ↔ Inside (columns g) p := by
  simp only [inside, List.any_eq_true, decide_eq_true_eq, Inside]

private theorem index (h : i ∈ columns g x) :
    ∃ k ∈ List.range g.size, x = (k : Int) := by
  unfold columns at h
  split at h
  · contradiction
  by_cases e : x.toNat < g.size
  · exact ⟨x.toNat, List.mem_range.mpr e, by omega⟩
  · rw [Array.getElem?_eq_none (by omega)] at h
    contradiction

private theorem support
    (ok : (List.range g.size).all (fun k => (columns g k).all (supported k)) = true)
    (h : Inside (columns g) p) : Supported p := by
  obtain ⟨i, mem, lo, hi⟩ := h
  obtain ⟨k, found, eq⟩ := index mem
  rw [eq] at mem
  have b := List.all_eq_true.mp (List.all_eq_true.mp ok k found) i mem
  rw [supported, decide_eq_true_eq] at b
  unfold Supported
  omega

private theorem covered {dx : Int} (lo : -6 ≤ dx) (hi : dx ≤ 6) (valid : 0 ≤ x + dx)
    (h : Covers (runs (Overgraph.vertical 36 dx.natAbs) i.1 i.2 (columns g (x + dx))) y) :
    Covers (compact (candidates g x i)) y := by
  obtain ⟨j, mem, a, b⟩ := h
  apply compact_covers
  refine ⟨j, List.mem_flatMap.mpr ⟨(dx + 6).toNat, List.mem_range.mpr (by omega), ?_⟩, a, b⟩
  have e : ((dx + 6).toNat : Int) - 6 = dx := by omega
  dsimp only
  rw [e, if_neg (Int.not_lt.mpr valid)]
  exact mem

private theorem visits
    (ok : (List.range g.size).all (fun k => (columns g k).all (scan g k)) = true) :
    Visits (columns g) (fun p => clear g p = true) := by
  intro x dx _ lo hi valid i mem j run y a b
  obtain ⟨k, found, rfl⟩ := index mem
  have tested := List.all_eq_true.mp (List.all_eq_true.mp ok k found) i mem
  have cover := covered (g := g) (i := i) (y := y) lo hi valid ⟨j, run, a, b⟩
  obtain ⟨s, listed, low, high⟩ := cover
  have full := List.all_eq_true.mp tested s listed
  have step := List.all_eq_true.mp full (y - s.1).toNat (List.mem_range.mpr (by omega))
  rw [show s.1 + ((y - s.1).toNat : Int) = y by omega] at step
  exact step

/-- This implication applies to the output of any decoder. The Boolean
    premise for a particular file is a separate computation. -/
theorem sound (ok : check g = true) : Checked (columns g) := by
  simp only [check, Bool.and_eq_true] at ok
  obtain ⟨⟨start, box⟩, pass⟩ := ok
  apply checked_of_visits (inside_iff.mp start) (fun _ => support box) (visits pass)
  intro z good keep v mem
  simp only [clear, test_eq, keep, Bool.not_true, Bool.false_or] at good
  have step := List.all_eq_true.mp good v mem
  simp only [Bool.or_eq_true, decide_eq_true_eq, inside_iff, Bool.not_eq_true'] at step
  dsimp only
  intro nonneg outside
  exact step.resolve_left (fun h => h.elim (Int.not_lt.mpr nonneg) outside)

theorem separation (ok : check g = true) :
    ¬ OriginReach GPrime 36 seed := (Outline.cut (sound ok)).no_origin

theorem finite (ok : check g = true) :
    ∃ pts : List Point, ∀ p, p ∈ pts ↔ Reach (Edge GPrime 36) seed p :=
  Outline.finite_component (sound ok)

/-- Every point on a checked walk starting at the seed shares its
    exclusion from the origin component. -/
theorem detached {r R : Int} {n : Nat} {xs : List Point}
    (ok : check g = true) (route : Walk.Checked 36 r R seed n xs p) :
    Walk.Detached 36 seed xs :=
  (Outline.cut (sound ok)).walk route

end TileOp.IslandCheck
