import TileOp.PrimeCertificate

/-!
# Checking a long positive by short pieces

Take a list of points in the octant and one Lucas certificate per point.
The certificate is for the norm off the axis and for the coordinate on it.
We check every visited point, every jump and both collars.
The list of coordinates and the jump count remain in the conclusion.

For a long crossing the last point of each piece is also the first point
of the next. Assembly checks this equality. There is no assumption about
tiles, any detector verdict or a path from zero.
-/

namespace TileOp.Walk
open Radial Lucas

/-- The first point is separate. The list contains the landing point
    of each jump, so n counts jumps and a walk has n + 1 points. -/
inductive Checked (K ri ro : Int) : Point → Nat → List Point → Point → Prop
  | stop {p} : Ring (Oct GPrime) ri ro p → Checked K ri ro p 0 [] p
  | jump {p q r n xs} :
      Edge (Ring (Oct GPrime) ri ro) K p q →
      Checked K ri ro q n xs r → Checked K ri ro p (n + 1) (q :: xs) r

variable {K ri ro : Int} {p q r : Point} {xs ys : List Point} {n m : Nat}

theorem Checked.first (a : Checked K ri ro p n xs q) : Ring (Oct GPrime) ri ro p := by
  cases a with
  | stop h => exact h
  | jump edge _ => exact edge.1

theorem Checked.last (a : Checked K ri ro p n xs q) : Ring (Oct GPrime) ri ro q := by
  induction a with
  | stop h => exact h
  | jump _ _ ih => exact ih

theorem Checked.count (a : Checked K ri ro p n xs q) : xs.length = n := by
  induction a with
  | stop => rfl
  | jump _ _ ih => exact congrArg Nat.succ ih

theorem Checked.append (a : Checked K ri ro p n xs q) (b : Checked K ri ro q m ys r) :
    Checked K ri ro p (n + m) (xs ++ ys) r := by
  induction a with
  | stop =>
    rw [Nat.zero_add]
    exact b
  | jump edge _ ih =>
    rw [Nat.succ_add]
    exact .jump edge (ih b)

theorem Checked.reach (a : Checked K ri ro p n xs q) :
    Reach (Edge (Ring (Oct GPrime) ri ro) K) p q := by
  induction a with
  | stop => exact .refl
  | jump edge _ ih => exact (Reach.single edge).trans ih

theorem Checked.crossing (a : Checked K ri ro p n xs q)
    (hi : SqrtSumLE (normSq p) (ri ^ 2) K)
    (ho : SqrtSumLE (ro ^ 2) (normSq q) K) :
    Crosses GPrime K ri ro :=
  (gaussian_crosses_iff_octant K ri ro).mpr ⟨p, q, ⟨a.first, hi⟩, ⟨a.last, ho⟩, a.reach⟩

def site (ri ro : Int) (p : Point) (c : Prime) : Bool :=
  decide (0 ≤ p.1 ∧ p.1 ≤ p.2 ∧ ri ^ 2 ≤ normSq p ∧ normSq p ≤ ro ^ 2 ∧
    ((p.1 ≠ 0 ∧ p.2 ≠ 0 ∧ c.value = (normSq p).toNat) ∨
     (p.1 = 0 ∧ c.value = p.2.natAbs ∧ p.2.natAbs % 4 = 3)))

theorem site_sound {c : Prime} (ok : site ri ro p c = true) : Ring (Oct GPrime) ri ro p := by
  rcases of_decide_eq_true ok with ⟨a, b, lo, hi, kind⟩
  refine ⟨⟨?_, a, b⟩, lo, hi⟩
  rcases kind with ⟨x, y, e⟩ | ⟨x, e, h⟩
  · exact Or.inl ⟨x, y, e ▸ c.certified⟩
  · exact Or.inr (Or.inl ⟨x, e ▸ c.certified, h⟩)

/-- Reject an empty, truncated or overlong list of prime certificates. -/
def check (K ri ro : Int) (q : Point) : Point → List Point → List Prime → Bool
  | p, [], [c] => site ri ro p c && decide (p = q)
  | p, u :: rest, c :: cs =>
      site ri ro p c && decide (p ≠ u ∧ distSq p u ≤ K) && check K ri ro q u rest cs
  | _, _, _ => false

theorem of_check (K ri ro : Int) (p q : Point) (xs : List Point) (cs : List Prime)
    (ok : check K ri ro q p xs cs = true) :
    Checked K ri ro p xs.length xs q := by
  induction xs generalizing p cs with
  | nil =>
    cases cs with
    | nil => contradiction
    | cons c cs =>
      cases cs with
      | cons => contradiction
      | nil =>
        simp only [check, Bool.and_eq_true, decide_eq_true_eq] at ok
        obtain ⟨h, rfl⟩ := ok
        exact .stop (site_sound h)
  | cons u xs ih =>
    cases cs with
    | nil => contradiction
    | cons c cs =>
      simp only [check, Bool.and_eq_true, decide_eq_true_eq] at ok
      obtain ⟨⟨h, ne, dist⟩, tail⟩ := ok
      have suffix := ih u cs tail
      exact .jump ⟨site_sound h, suffix.first, ne, dist⟩ suffix

end TileOp.Walk
