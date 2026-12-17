import TileOp.WalkDistinct

/-!
# Changing the ending of a checked walk

How do I make sure a new ending does not visit some dot far back
in the file? Reuse the old lookup table. Suppose it gave the right
position on all the earlier points. If it gives a position past the
end of that list on a new point, then the new point must be different
from every one of them.

The lookup table may never have seen the new point. Its answer there
need not be a correct position. We only use the inequality.
-/

namespace TileOp.PaperRoute
open Radial Walk

variable {t : Decoder} {i j : Nat} {p : Point} {xs ys zs : List Point}

private theorem ordered (old : Indexed t i j xs) : i ≤ j := by
  induction xs generalizing i with
  | nil => exact Nat.le_of_eq (of_decide_eq_true old)
  | cons z rest ih => exact Nat.le_of_succ_le (ih (indexed_cons.mp old).2)

theorem past_end (old : Indexed t i j xs) (atSite : p ∈ xs) : t.index p < j := by
  induction xs generalizing i with
  | nil => contradiction
  | cons z rest ih =>
    obtain ⟨now, later⟩ := indexed_cons.mp old
    rcases List.mem_cons.mp atSite with rfl | inside
    · have := ordered later
      omega
    · exact ih later inside

theorem fresh_end (old : Indexed t i j xs)
    (fresh : ys.all (fun q => decide (j ≤ t.index q)) = true)
    (different : ys.Nodup) : (xs ++ ys).Nodup := by
  refine List.nodup_append.mpr ⟨old.nodup, different, ?_⟩
  intro q hq z hz eq
  subst z
  have bounds : j ≤ t.index q := of_decide_eq_true (List.all_eq_true.mp fresh q hz)
  exact Nat.not_le_of_gt (past_end old hq) bounds

theorem skip_end (old : Indexed t i j xs)
    (high : zs.all (fun q => decide (j ≤ t.index q)) = true)
    (clear : ∀ z ∈ ys, z ∉ zs) :
    ∀ z ∈ xs ++ ys, z ∉ zs := by
  intro z mem
  rcases List.mem_append.mp mem with earlier | later
  · intro hit
    have bound : j ≤ t.index z := of_decide_eq_true (List.all_eq_true.mp high z hit)
    exact Nat.not_le_of_gt (past_end old earlier) bound
  · exact clear z later

/-- For every possible answer at or above norm n, require a position
    at least j. A split at c ≤ n can only send us to the right. -/
def late (n j : Nat) : Decoder → Bool
  | .leaf k => decide (j ≤ k)
  | .fork c left right =>
    (decide (c ≤ n) || late n j left) && late n j right

theorem late_sound {n m : Nat} (check : late n j t = true) (high : n ≤ m) :
    j ≤ Decoder.apply m t := by
  induction t with
  | leaf k => exact of_decide_eq_true check
  | fork c left right l r =>
    simp only [late, Bool.and_eq_true, Bool.or_eq_true, decide_eq_true_eq] at check
    rw [Decoder.apply]
    split
    · exact l (check.1.resolve_left (by omega))
    · exact r check.2

theorem before_limit {b : Int} (old : Indexed t i j xs)
    (check : late b.toNat j t = true) (atSite : p ∈ xs) : normSq p < b := by
  apply Int.lt_of_not_ge
  intro high
  have lower : j ≤ t.index p := late_sound check (Int.toNat_le_toNat high)
  exact Nat.not_le_of_gt (past_end old atSite) lower

theorem pull_end (left : List Point) (h : xs = ys ++ zs) :
    left ++ xs = (left ++ ys) ++ zs := by rw [h, List.append_assoc]

/-- Stop at a selected landing in a checked piece. -/
theorem stop_at {K r R : Int} {n : Nat} {q : Point} (path : Checked K r R p n xs q)
    (before : List Point) (z : Point) (after : List Point)
    (split : xs = before ++ z :: after) :
    Checked K r R p (before.length + 1) (before ++ [z]) z := by
  subst xs
  induction before generalizing p n with
  | nil =>
    cases path with
    | jump edge more => exact .jump edge (.stop more.first)
  | cons u rest ih =>
    cases path with
    | jump edge more => exact .jump edge (ih more)

/-- Use only the final piece to identify the stop point and count
    how many jumps to remove. -/
theorem stop_in_tail {K r R : Int} {n k : Nat} {q : Point}
    (path : Checked K r R p n xs q) (pieces : xs = ys ++ zs)
    (before : List Point) (z : Point) (after : List Point)
    (split : zs = before ++ z :: after) (count : n = k + after.length) :
    Checked K r R p k (ys ++ (before ++ [z])) z := by
  have full : xs = (ys ++ before) ++ z :: after := by
    rw [pieces, split, List.append_assoc]
  have steps := path.count
  rw [full, List.length_append, List.length_cons] at steps
  rw [← List.append_assoc, show k = (ys ++ before).length + 1 by omega]
  exact stop_at path _ z after full

end TileOp.PaperRoute
