import TileOp.Distance

/-!
# Two stops on a shortest crossing

Keep the walk up to X and the walk from Y onwards. Any quicker route
from X to Y inside the same halos would improve the whole crossing.
This argument needs only the lower bound on the crossing length.
-/

namespace TileOp.Distance
open Radial Walk Walk.Splice

set_option Elab.async false

/-- Cut just after arrival at x. Keep the actual suffix so we can
    locate the next stop even if the walk visits a point twice. -/
private theorem cut_at {tiles : List Tile} {n i : Nat} {p q x : Point} {xs : List Point}
    (walk : Checked 36 r R p n xs q) (within : Covered tiles (p :: xs))
    (atX : ((p :: xs).drop i).head? = some x) :
    i ≤ n ∧ Between tiles p x i ∧
      ∃ ys, (p :: xs).drop i = x :: ys ∧ Checked 36 r R x (n-i) ys q ∧
        Covered tiles (x :: ys) := by
  induction i generalizing n p xs with
  | zero =>
    have eq : p = x := Option.some.inj atX
    subst x
    refine ⟨Nat.zero_le _, ⟨[], .stop walk.first, ?_⟩, xs, rfl, walk, within⟩
    intro z hz
    obtain rfl := List.mem_singleton.mp hz
    exact within _ List.mem_cons_self
  | succ i ih =>
    cases walk with
    | stop => simp at atX
    | @jump _ u _ n xs edge rest =>
      obtain ⟨le, ⟨ys, left, kept⟩, zs, eq, right, covered⟩ :=
        ih rest (fun z h => within z (List.mem_cons_of_mem _ h)) atX
      rw [Nat.succ_sub_succ_eq_sub]
      refine ⟨Nat.succ_le_succ le, ⟨u :: ys, .jump edge left, ?_⟩, zs, eq, right, covered⟩
      intro z hz
      rcases List.mem_cons.mp hz with rfl | tail
      · exact within _ List.mem_cons_self
      · exact kept z tail

private theorem connect {tiles : List Tile} {a b : Nat} {p q z : Point}
    (first : Between tiles p z a) (last : Between tiles z q b) :
    Between tiles p q (a+b) := by
  obtain ⟨xs, left, before⟩ := first
  obtain ⟨ys, right, after⟩ := last
  have tail : Covered tiles ys := fun y h => after y (List.mem_cons_of_mem _ h)
  exact ⟨xs ++ ys, left.append right, before.append tail⟩

/-- Start anywhere in the inner collar. Stop at z. -/
def Visit (tiles : List Tile) (z : Point) (i : Nat) : Prop :=
  ∃ p, SqrtSumLE (normSq p) (r^2) 36 ∧ Between tiles p z i

def FirstVisit (tiles : List Tile) (z : Point) (i : Nat) : Prop :=
  Visit tiles z i ∧ ∀ j, Visit tiles z j → i ≤ j

/-- Anyone who arrives sooner can borrow the rest of my walk. -/
theorem arrival {tiles : List Tile} {n i : Nat} {p q z : Point} {xs : List Point}
    (best : ∀ m, CrossingIn tiles m → n ≤ m)
    (walk : Checked 36 r R p n xs q) (within : Covered tiles (p :: xs))
    (first : SqrtSumLE (normSq p) (r^2) 36) (last : SqrtSumLE (R^2) (normSq q) 36)
    (atZ : ((p :: xs).drop i).head? = some z) : FirstVisit tiles z i := by
  obtain ⟨fit, before, ys, _, rest, covered⟩ := cut_at walk within atZ
  refine ⟨⟨p, first, before⟩, ?_⟩
  rintro j ⟨u, start, quicker⟩
  have after : Between tiles z q (n-i) := ⟨ys, rest, covered⟩
  obtain ⟨route, checked, all⟩ := connect quicker after
  have := best _ ⟨u, q, route, checked, all, start, last⟩
  omega

/-- Count the common stop itself. -/
theorem tail_from {n : Nat} {p y : Point} {xs : List Point}
    (a : Checked 36 r R p n xs y) (tail : List Point) :
    (p :: (xs ++ tail)).drop n = y :: tail := by
  induction a with
  | stop => rfl
  | jump _ _ ih => exact ih

theorem shortest_part {tiles : List Tile} {n i j : Nat} {p q x y : Point} {xs : List Point}
    (best : ∀ m, CrossingIn tiles m → n ≤ m)
    (walk : Checked 36 r R p n xs q) (within : Covered tiles (p :: xs))
    (first : SqrtSumLE (normSq p) (r^2) 36) (last : SqrtSumLE (R^2) (normSq q) 36)
    (order : i ≤ j) (atX : ((p :: xs).drop i).head? = some x)
    (atY : ((p :: xs).drop j).head? = some y) : Shortest tiles x y (j-i) := by
  obtain ⟨le, before, ys, suffix, rest, covered⟩ := cut_at walk within atX
  have stop : ((x :: ys).drop (j-i)).head? = some y := by
    rw [← suffix, List.drop_drop, Nat.add_sub_of_le order]
    exact atY
  obtain ⟨fit, middle, zs, _, tail, inside⟩ := cut_at rest covered stop
  refine ⟨middle, ?_⟩
  intro k quicker
  have after : Between tiles y q (n-i-(j-i)) := ⟨zs, tail, inside⟩
  obtain ⟨route, checked, all⟩ := connect (connect before quicker) after
  have := best _ ⟨p, q, route, checked, all, first, last⟩
  omega

end TileOp.Distance
