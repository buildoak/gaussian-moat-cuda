import TileOp.Island

/-!
# Keep both endings

Two of the saved crossings part ways before reaching the outer collar.
One continues outwards. The other contributes thirty more sites to the
same component. A third path reaches the imaginary axis.

The list we count consists of the long walk followed by the new sites
on each branch. Its order is for counting only. We prove connectivity
using the actual junction of each branch, with no jump between tails.
-/

namespace TileOp.Walk
open Radial

variable {p q a b axis : Point} {xs ys zs : List Point} {n m k : Nat}
variable {r R s S t T : Int}

theorem Checked.last_member (route : Checked 36 r R p n xs q) : q ∈ p :: xs := by
  induction route with
  | stop => exact List.mem_cons_self
  | jump _ _ ih => exact List.mem_cons_of_mem _ ih

/-- The sites in this list are connected to the first prime of both crossings. -/
def Rooted (sites : List Point) : Prop :=
  ∀ z ∈ sites, Oct GPrime z ∧ Reach (Edge GPrime 36) Island.seed z

theorem Rooted.attach (sites : Rooted xs) (junction : p ∈ xs)
    (branch : Checked 36 s S p n ys q) : Rooted (xs ++ ys) := by
  intro z hz
  rcases List.mem_append.mp hz with old | new
  · exact sites z old
  · have member := List.mem_cons_of_mem p new
    exact ⟨(branch.member member).1, (sites p junction).2.trans (branch.connected member)⟩

/-- Use each junction once. Reflection fixes the single site on the axis. -/
theorem with_two_branches
    (main : Checked 36 r R Island.seed n xs p)
    (toAxis : Checked 36 s S a m ys axis)
    (other : Checked 36 t T b k zs q)
    (first : a ∈ Island.seed :: xs) (second : b ∈ Island.seed :: xs)
    (fixed : axis.1 = 0) (unique : (((Island.seed :: xs) ++ ys) ++ zs).Nodup)
    (only : ∀ z ∈ ((Island.seed :: xs) ++ ys) ++ zs, z.1 = 0 → z = axis) :
    ∃ sites : List Point, sites.length = 2 * (n + 1 + m + k) - 1 ∧ sites.Nodup ∧
      ∀ z ∈ sites, GPrime z ∧ Reach (Edge GPrime 36) Island.seed z := by
  have root : Rooted (Island.seed :: xs) :=
    fun _ hz => ⟨(main.member hz).1, main.connected hz⟩
  have joined := (root.attach first toAxis).attach (List.mem_append.mpr (.inl second)) other
  have onList : axis ∈ ((Island.seed :: xs) ++ ys) ++ zs := by
    apply List.mem_append.mpr
    left
    apply List.mem_append.mpr
    rcases List.mem_cons.mp toAxis.last_member with rfl | h
    · exact .inl first
    · exact .inr h
  have mirrored := Island.double fixed onList unique only joined
  rw [List.length_append, List.length_append, List.length_cons, main.count, toAxis.count,
    other.count] at mirrored
  exact mirrored

end TileOp.Walk
