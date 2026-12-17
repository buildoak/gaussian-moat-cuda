import TileOp.Walk
import TileOp.Background

/-!
# Turning a walk into a count of distinct vertices

A long walk might move in circles. Here the extra certificate is just a
function on squared norms. Applied to the listed sites, in order, it has
to give 0, 1, 2, … . Since a repeated point always has the same image,
that suffices to rule out all repeats. The generating code uses a balanced
decision tree for speed. The proof requires no invariant of the tree.
-/

namespace TileOp.Walk
open Radial

/-- A total function on squared norms. It need only return the correct
    indices at sites of the walk. -/
inductive Decoder where
  | leaf : Nat → Decoder
  | fork : Nat → Decoder → Decoder → Decoder

def Decoder.apply (n : Nat) : Decoder → Nat
  | .leaf k => k
  | .fork c left right => if n < c then apply n left else apply n right

def Decoder.index (t : Decoder) (p : Point) : Nat :=
  Decoder.apply (normSq p).toNat t

/-- Assign the consecutive indices i, …, j − 1 in the stated order. -/
def indices (t : Decoder) (j : Nat) : Nat → List Point → Bool
  | i, [] => decide (i = j)
  | i, p :: xs => decide (t.index p = i) && indices t j (i + 1) xs

def Indexed (t : Decoder) (i j : Nat) (xs : List Point) : Prop :=
  indices t j i xs = true

variable {t : Decoder} {i j k n : Nat} {p q z : Point} {xs ys : List Point}

theorem indexed_cons : Indexed t i j (p :: xs) ↔ t.index p = i ∧ Indexed t (i + 1) j xs := by
  simp only [Indexed, indices, Bool.and_eq_true, decide_eq_true_eq]

theorem Indexed.append (a : Indexed t i j xs) (b : Indexed t j k ys) :
    Indexed t i k (xs ++ ys) := by
  induction xs generalizing i with
  | nil =>
    have eq : i = j := of_decide_eq_true a
    exact eq.symm ▸ b
  | cons x rest ih =>
    obtain ⟨first, tail⟩ := indexed_cons.mp a
    exact indexed_cons.mpr ⟨first, ih tail⟩

theorem Indexed.le (a : Indexed t i j xs) (mem : z ∈ xs) : i ≤ t.index z := by
  induction xs generalizing i with
  | nil => contradiction
  | cons x rest ih =>
    obtain ⟨first, tail⟩ := indexed_cons.mp a
    rcases List.mem_cons.mp mem with rfl | later
    · exact Nat.le_of_eq first.symm
    · exact Nat.le_trans (Nat.le_succ i) (ih tail later)

theorem Indexed.nodup (a : Indexed t i j xs) : xs.Nodup := by
  induction xs generalizing i with
  | nil => exact List.nodup_nil
  | cons x rest ih =>
    obtain ⟨first, tail⟩ := indexed_cons.mp a
    apply List.nodup_cons.mpr
    refine ⟨fun mem => ?_, ih tail⟩
    have := tail.le mem
    omega

/-- A list covering distinct sites has room for at least that many entries. -/
theorem size_le_of_cover (unique : xs.Nodup) (sub : xs ⊆ ys) : xs.length ≤ ys.length := by
  induction xs generalizing ys with
  | nil => simp
  | cons x rest ih =>
    obtain ⟨absent, tail⟩ := List.nodup_cons.mp unique
    have here : x ∈ ys := sub List.mem_cons_self
    have later : rest ⊆ ys.erase x := by
      intro y hy
      have ne : y ≠ x := fun eq => absent (eq ▸ hy)
      exact (List.mem_erase_of_ne ne).mpr (sub (List.mem_cons_of_mem _ hy))
    have len := ih tail later
    rw [List.length_erase_of_mem here] at len
    have pos := List.length_pos_of_mem here
    rw [List.length_cons]
    omega

variable {K ri ro : Int}

theorem Checked.connected (route : Checked K ri ro p n xs q) (atSite : z ∈ p :: xs) :
    Reach (Edge GPrime K) p z := by
  induction route with
  | stop =>
    obtain rfl := List.mem_singleton.mp atSite
    exact .refl
  | jump edge _ ih =>
    rcases List.mem_cons.mp atSite with rfl | later
    · exact .refl
    · apply Reach.trans _ (ih later)
      exact Reach.single ⟨edge.1.1.1, edge.2.1.1.1, edge.2.2⟩

/-- Any list covering the entire prime component of p must have at least
    as many entries as this walk has distinct sites. -/
theorem Checked.lower (route : Checked K ri ro p n xs q) (unique : (p :: xs).Nodup)
    (cover : ∀ w, Reach (Edge GPrime K) p w → w ∈ ys) : n + 1 ≤ ys.length := by
  have h := size_le_of_cover (ys := ys) unique fun w mem => cover w (route.connected mem)
  rwa [List.length_cons, route.count] at h

/-- This proves a lower bound on any uniform cap. No existence theorem
    for such a cap is imported or assumed here. -/
theorem Checked.uniform {B : Nat} (route : Checked K ri ro p n xs q)
    (unique : (p :: xs).Nodup) (bound : Background.ComponentBound GPrime K B) :
    n + 1 ≤ B := by
  obtain ⟨_, small, covers⟩ := bound p route.first.1.1
  exact Nat.le_trans (route.lower unique covers) small

end TileOp.Walk
