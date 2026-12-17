import TileOp.WalkDistinct
import TileOp.Grid

/-!
# One more square (Appendix D.4)

A walk records its first point separately and then one landing per jump.
The two pieces we exchange run between the same X and Y. We check the
unchanged part up to and including X, and the one from Y to the finish.

The companion script in `formal/splice/` supplies the coordinates, primality
certificates and tile list. None of these statements asserts minimality.
-/

namespace TileOp.Walk

open Radial

variable {K r R : Int} {p q x y : Point} {i j k m n : Nat} {xs ys zs ws : List Point}

private theorem Checked.before (a : Checked K r R p n xs q) (tail : List Point) :
    (p :: (xs ++ tail)).take (n + 1) = p :: xs := by
  induction a with
  | stop => rfl
  | @jump p u q n xs edge rest ih =>
    change p :: (u :: (xs ++ tail)).take (n + 1) = p :: u :: xs
    rw [ih]

private theorem Checked.after (a : Checked K r R p n xs q) (tail : List Point) :
    (p :: (xs ++ tail)).drop n = q :: tail := by
  induction a with
  | stop => rfl
  | jump _ _ ih => exact ih

/-- Exchange exactly the stretch from X to Y. Positions count jumps
    from zero. Both junctions are included in the preserved pieces. -/
structure Replacement (K r R : Int) (p x y q : Point)
    (i m n j : Nat) (original changed : List Point) : Prop where
  old : Checked K r R p (i + m + j) original q
  new : Checked K r R p (i + n + j) changed q
  before : (p :: original).take (i + 1) = (p :: changed).take (i + 1)
  after : (p :: original).drop (i + m) = (p :: changed).drop (i + n)
  oldX : ((p :: original).drop i).head? = some x
  newX : ((p :: changed).drop i).head? = some x
  oldY : ((p :: original).drop (i + m)).head? = some y
  newY : ((p :: changed).drop (i + n)).head? = some y
  saved : original.length - changed.length = m - n

theorem Checked.splice (start : Checked K r R p i xs x)
    (old : Checked K r R x m ys y) (new : Checked K r R x n zs y)
    (finish : Checked K r R y j ws q) :
    Replacement K r R p x y q i m n j (xs ++ ys ++ ws) (xs ++ zs ++ ws) := by
  have a := start.append old
  have b := start.append new
  refine ⟨a.append finish, b.append finish, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · rw [List.append_assoc, List.append_assoc, start.before, start.before]
  · rw [a.after, b.after]
  · rw [List.append_assoc, start.after]; rfl
  · rw [List.append_assoc, start.after]; rfl
  · rw [a.after]; rfl
  · rw [b.after]; rfl
  · rw [(a.append finish).count, (b.append finish).count]
    omega

namespace Splice

/-! ## Comparing two long lists

Use a single function of the squared norm on both lists. Its values must
increase along each walk, so neither walk can revisit a point. The last
base-three digit labels a point as left only (0), right only (1), or
shared (2). We check both lists of shared coordinates for exact equality.
The function can be proposed by anyone. The proof does not assume it is
injective, or that the labels are correct.
-/

variable {t : Decoder}

def increasing (t : Decoder) (hi : Nat) : Nat → List Point → Bool
  | lo, [] => decide (lo ≤ hi)
  | lo, p :: ps => decide (lo ≤ t.index p) && increasing t hi (t.index p + 1) ps

def Ranked (t : Decoder) (lo hi : Nat) (ps : List Point) : Prop :=
  increasing t hi lo ps = true

private theorem ranked_cons :
    Ranked t i j (p :: xs) ↔ i ≤ t.index p ∧ Ranked t (t.index p + 1) j xs := by
  simp only [Ranked, increasing, Bool.and_eq_true, decide_eq_true_eq]

theorem Ranked.append (a : Ranked t i j xs) (b : Ranked t j k ys) :
    Ranked t i k (xs ++ ys) := by
  induction xs generalizing i with
  | nil =>
    have le : i ≤ j := of_decide_eq_true a
    cases ys with
    | nil => exact decide_eq_true (Nat.le_trans le (show j ≤ k from of_decide_eq_true b))
    | cons y ys =>
      obtain ⟨first, rest⟩ := ranked_cons.mp b
      exact ranked_cons.mpr ⟨Nat.le_trans le first, rest⟩
  | cons x xs ih =>
    obtain ⟨first, rest⟩ := ranked_cons.mp a
    exact ranked_cons.mpr ⟨first, ih rest⟩

private theorem Ranked.lower (a : Ranked t i j xs) (mem : p ∈ xs) : i ≤ t.index p := by
  induction xs generalizing i with
  | nil => contradiction
  | cons x xs ih =>
    obtain ⟨first, rest⟩ := ranked_cons.mp a
    rcases List.mem_cons.mp mem with rfl | later
    · exact first
    · have := ih rest later
      omega

theorem Ranked.nodup (a : Ranked t i j xs) : xs.Nodup := by
  induction xs generalizing i with
  | nil => exact List.nodup_nil
  | cons x xs ih =>
    obtain ⟨_, rest⟩ := ranked_cons.mp a
    exact List.nodup_cons.mpr ⟨fun h => Nat.not_succ_le_self _ (rest.lower h), ih rest⟩

def both (t : Decoder) (p : Point) : Bool := decide (t.index p % 3 = 2)

structure Aligned (t : Decoder) (xs ys : List Point) (n : Nat) : Prop where
  left : xs.all (fun p => decide (t.index p % 3 ≠ 1)) = true
  right : ys.all (fun p => decide (t.index p % 3 ≠ 0)) = true
  same : xs.filter (both t) = ys.filter (both t)
  count : (xs.filter (both t)).length = n

theorem Aligned.append (a : Aligned t xs ys n) (b : Aligned t zs ws m) :
    Aligned t (xs ++ zs) (ys ++ ws) (n + m) := by
  constructor
  · rw [List.all_append, a.left, b.left]; rfl
  · rw [List.all_append, a.right, b.right]; rfl
  · rw [List.filter_append, List.filter_append, a.same, b.same]
  · rw [List.filter_append, List.length_append, a.count, b.count]

/-- In each walk keep only the points which also occur on the other.
    This statement refers to the lists themselves, without a decoder. -/
def SameOrder (xs ys : List Point) (n : Nat) : Prop :=
  let shared := xs.filter fun p => decide (p ∈ ys)
  shared = ys.filter (fun p => decide (p ∈ xs)) ∧ shared.length = n ∧ shared.Nodup

theorem Aligned.order (a : Aligned t xs ys n) (unique : xs.Nodup) :
    SameOrder xs ys n := by
  have shared (p : Point) (l : p ∈ xs) (r : p ∈ ys) : both t p = true := by
    have := of_decide_eq_true (List.all_eq_true.mp a.left p l)
    have := of_decide_eq_true (List.all_eq_true.mp a.right p r)
    exact decide_eq_true (by omega)
  have left : xs.filter (fun p => decide (p ∈ ys)) = xs.filter (both t) := by
    apply List.filter_congr
    intro p hp
    apply Bool.eq_iff_iff.mpr
    rw [decide_eq_true_eq]
    refine ⟨shared p hp, fun h => ?_⟩
    have mem := List.mem_filter.mpr ⟨hp, h⟩
    rw [a.same] at mem
    exact (List.mem_filter.mp mem).1
  have right : ys.filter (fun p => decide (p ∈ xs)) = ys.filter (both t) := by
    apply List.filter_congr
    intro p hp
    apply Bool.eq_iff_iff.mpr
    rw [decide_eq_true_eq]
    refine ⟨fun h => shared p h hp, fun h => ?_⟩
    have mem := List.mem_filter.mpr ⟨hp, h⟩
    rw [← a.same] at mem
    exact (List.mem_filter.mp mem).1
  unfold SameOrder
  rw [left, right]
  exact ⟨a.same, a.count, List.Pairwise.filter _ unique⟩

/-! ## Which points needed the extra square?

For this calculation the side is 256 and the margin is 6. Use the same
closed halo as the survey. A point farther than six from every side
cannot occur in the halo of a different square.
-/

abbrev Tile := Nat × Nat

def contains (a : Tile) (p : Point) : Bool :=
  decide ((a.1 * 256 ≤ p.1.toNat + 6 ∧ p.1.toNat ≤ (a.1 + 1) * 256 + 6) ∧
          (a.2 * 256 ≤ p.2.toNat + 6 ∧ p.2.toNat ≤ (a.2 + 1) * 256 + 6))

theorem contains_iff {a : Tile} :
    contains a p = true ↔ Grid.Halo 256 6 a.1 a.2 p.1.toNat p.2.toNat :=
  by unfold contains Grid.Halo Grid.WideBand; rw [decide_eq_true_eq]

def Covered (tiles : List Tile) (ps : List Point) : Prop :=
  ∀ p ∈ ps, ∃ a ∈ tiles, Grid.Halo 256 6 a.1 a.2 p.1.toNat p.2.toNat

def outside (tiles : List Tile) (ps : List Point) : List Point :=
  ps.filter fun p => !(tiles.any fun a => contains a p)

def interior (a : Tile) (p : Point) : Bool :=
  decide (a.1 * 256 + 6 < p.1.toNat ∧ p.1.toNat + 6 < (a.1 + 1) * 256 ∧
          a.2 * 256 + 6 < p.2.toNat ∧ p.2.toNat + 6 < (a.2 + 1) * 256)

variable {tiles : List Tile} {a : Tile}

theorem Covered.append (left : Covered tiles xs) (right : Covered tiles ys) :
    Covered tiles (xs ++ ys) := by
  intro p hp
  exact (List.mem_append.mp hp).elim (left p) (right p)

/-- Checking a short sublist of relevant tiles per block suffices. -/
theorem covered_of_check (hints : List Tile)
    (sub : hints.all (fun a => decide (a ∈ tiles)) = true)
    (ok : xs.all (fun p => hints.any fun a => contains a p) = true) :
    Covered tiles xs := by
  intro p hp
  obtain ⟨b, hb, hit⟩ := List.any_eq_true.mp (List.all_eq_true.mp ok p hp)
  exact ⟨b, of_decide_eq_true (List.all_eq_true.mp sub b hb), contains_iff.mp hit⟩

private theorem alone (core : interior a p = true) :
    Grid.Proper 256 a.1 a.2 p.1.toNat p.2.toNat ∧
    ∀ b : Tile, Grid.Halo 256 6 b.1 b.2 p.1.toNat p.2.toNat → b = a := by
  unfold interior at core
  have := of_decide_eq_true core
  constructor
  · unfold Grid.Proper Grid.Band
    omega
  · intro b h
    unfold Grid.Halo Grid.WideBand at h
    exact Prod.ext (by omega) (by omega)

private theorem mem_outside :
    p ∈ outside tiles xs ↔ p ∈ xs ∧
      ¬ ∃ b ∈ tiles, Grid.Halo 256 6 b.1 b.2 p.1.toNat p.2.toNat := by
  simp only [outside, List.mem_filter, Bool.not_eq_true', ← Bool.not_eq_true,
    List.any_eq_true, contains_iff]

private theorem Covered.none_outside (h : Covered tiles xs) : outside tiles xs = [] := by
  apply List.eq_nil_iff_forall_not_mem.mpr
  intro p mem
  obtain ⟨hp, miss⟩ := mem_outside.mp mem
  exact miss (h p hp)

/-! For the second walk, almost every point in each short stretch lies
inside the original union. Where it leaves the union, it is cheap to put
all the exceptions in a rectangle and check it against every tile once. -/

structure Box where
  left : Nat
  right : Nat
  bottom : Nat
  top : Nat

def Box.inside (b : Box) (p : Point) : Bool :=
  decide (b.left ≤ p.1.toNat ∧ p.1.toNat ≤ b.right ∧
    b.bottom ≤ p.2.toNat ∧ p.2.toNat ≤ b.top)

def Box.clear (b : Box) (a : Tile) : Bool :=
  decide (b.right + 6 < a.1 * 256 ∨ (a.1 + 1) * 256 + 6 < b.left ∨
    b.top + 6 < a.2 * 256 ∨ (a.2 + 1) * 256 + 6 < b.bottom)

theorem Box.disjoint {b : Box} {x y : Nat} (h : b.clear a = true)
    (halo : Grid.Halo 256 6 a.1 a.2 x y) :
    ¬(b.left ≤ x ∧ x ≤ b.right ∧ b.bottom ≤ y ∧ y ≤ b.top) := by
  unfold Box.clear at h
  have := of_decide_eq_true h
  unfold Grid.Halo Grid.WideBand at halo
  omega

def OutsideCount (tiles : List Tile) (xs : List Point) (n : Nat) : Prop :=
  (outside tiles xs).length = n

theorem Covered.zero (h : Covered tiles xs) : OutsideCount tiles xs 0 := by
  unfold OutsideCount
  rw [h.none_outside]; rfl

theorem OutsideCount.append (u : OutsideCount tiles xs m) (v : OutsideCount tiles ys n) :
    OutsideCount tiles (xs ++ ys) (m + n) := by
  unfold OutsideCount outside at *
  rw [List.filter_append, List.length_append, u, v]

theorem count_of_box (b : Box) (hints : List Tile)
    (sub : hints.all (fun a => decide (a ∈ tiles)) = true)
    (miss : tiles.all b.clear = true)
    (ok : xs.all (fun p => b.inside p || hints.any fun a => contains a p) = true)
    (len : (xs.filter b.inside).length = n) : OutsideCount tiles xs n := by
  have eq : outside tiles xs = xs.filter b.inside := by
    apply List.filter_congr
    intro p hp
    apply Bool.eq_iff_iff.mpr
    constructor
    · intro lost
      have absent := (mem_outside.mp (List.mem_filter.mpr ⟨hp, lost⟩)).2
      have choice := List.all_eq_true.mp ok p hp
      rw [Bool.or_eq_true] at choice
      rcases choice with hit | covered
      · exact hit
      obtain ⟨a, ha, hit⟩ := List.any_eq_true.mp covered
      exact False.elim (absent ⟨a, of_decide_eq_true (List.all_eq_true.mp sub a ha),
        contains_iff.mp hit⟩)
    · intro hit
      have lost : p ∈ outside tiles xs := by
        refine mem_outside.mpr ⟨hp, ?_⟩
        rintro ⟨a, ha, halo⟩
        exact Box.disjoint (List.all_eq_true.mp miss a ha) halo (of_decide_eq_true hit)
      exact (List.mem_filter.mp lost).2
  exact (congrArg List.length eq).trans len

structure OneMore (tiles : List Tile) (a : Tile) (xs : List Point) (n : Nat) : Prop where
  extra : a ∉ tiles
  count : (outside tiles xs).length = n
  proper : ∀ p ∈ outside tiles xs, Grid.Proper 256 a.1 a.2 p.1.toNat p.2.toNat
  unique : ∀ p ∈ outside tiles xs, ∀ b : Tile,
    Grid.Halo 256 6 b.1 b.2 p.1.toNat p.2.toNat → b = a
  all : Covered (a :: tiles) xs

/-- Isolate one consecutive run of new sites. The other two pieces were
    already covered. Each new site forces this same extra tile if one
    wants to keep this particular list of coordinates. -/
theorem one_more (extra : a ∉ tiles) (first : Covered tiles xs)
    (last : Covered tiles zs) (core : ys.all (interior a) = true) (len : ys.length = n) :
    OneMore tiles a (xs ++ ys ++ zs) n := by
  have absent (p : Point) (hp : p ∈ ys) :
      ¬ ∃ b ∈ tiles, Grid.Halo 256 6 b.1 b.2 p.1.toNat p.2.toNat := by
    rintro ⟨b, hb, halo⟩
    exact extra ((alone (List.all_eq_true.mp core p hp)).2 b halo ▸ hb)
  have mid : outside tiles ys = ys := by
    apply List.filter_eq_self.mpr
    intro p hp
    exact (List.mem_filter.mp (mem_outside.mpr ⟨hp, absent p hp⟩)).2
  have missing : outside tiles (xs ++ ys ++ zs) = ys := by
    have split (u v : List Point) :
        outside tiles (u ++ v) = outside tiles u ++ outside tiles v := List.filter_append u v
    rw [split, split, first.none_outside, last.none_outside, mid, List.nil_append, List.append_nil]
  have exactTile (p : Point) (hp : p ∈ outside tiles (xs ++ ys ++ zs)) :=
    alone (List.all_eq_true.mp core p (missing ▸ hp))
  refine ⟨extra, (congrArg List.length missing).trans len, fun p hp => (exactTile p hp).1,
    fun p hp => (exactTile p hp).2, ?_⟩
  intro p hp
  by_cases found : ∃ b ∈ tiles, Grid.Halo 256 6 b.1 b.2 p.1.toNat p.2.toNat
  · obtain ⟨b, hb, halo⟩ := found
    exact ⟨b, List.mem_cons_of_mem _ hb, halo⟩
  · exact ⟨a, List.mem_cons_self,
      (exactTile p (mem_outside.mpr ⟨hp, found⟩)).1.inside⟩

theorem one_more_between {u v : List Point}
    (extra : a ∉ tiles) (first : Covered tiles (p :: xs))
    (left : Covered tiles u) (right : Covered tiles v) (last : Covered tiles zs)
    (core : ys.all (interior a) = true) (len : ys.length = n) :
    OneMore tiles a (p :: (xs ++ (u ++ ys ++ v) ++ zs)) n := by
  simpa only [List.append_assoc, List.cons_append] using
    one_more extra (first.append left) (right.append last) core len

end Splice
end TileOp.Walk
