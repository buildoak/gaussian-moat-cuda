import TileOp.WalkDistinct
import TileOp.WalkThreshold

/-!
# Five more units with one jump

The archived path at width 15,782 ends in the outer collar.
Keep every coordinate. Add (-1, 5) to the last one. That reaches the
outer collar at 15,787, and the new point has exactly one neighbour.
This settles how far this particular extension goes. A different route
could still do better.
-/

namespace TileOp.Walk
open Radial

variable {p q t : Point} {K ri ro R : Int} {n : Nat} {xs : List Point}

/-- Raising only the outer bound preserves the entire list. -/
theorem Checked.widen (route : Checked K ri ro p n xs q)
    (le : ro ^ 2 ≤ R ^ 2) : Checked K ri R p n xs q := by
  have lift : ∀ z, Ring (Oct GPrime) ri ro z → Ring (Oct GPrime) ri R z :=
    fun _ h => ⟨h.1, h.2.1, Int.le_trans h.2.2 le⟩
  induction route with
  | stop h => exact .stop (lift _ h)
  | jump edge _ ih => exact .jump ⟨lift _ edge.1, ih.first, edge.2.2⟩ ih

private theorem end_mem (route : Checked K ri ro p n xs q) : q ∈ p :: xs := by
  induction route with
  | stop => exact List.mem_cons_self
  | jump e _ ih => exact List.mem_cons_of_mem _ ih

/-- A simple walk ending at q cannot already have landed on a leaf
    whose only neighbour is q. That would require visiting q earlier. -/
theorem Checked.fresh_leaf (route : Checked K ri ro p n xs q) (simple : (p :: xs).Nodup)
    (leaf : ∀ z, Edge GPrime K z t → z = q) : t ∉ xs := by
  induction route with
  | stop => exact List.not_mem_nil
  | @jump a b _ _ _ edge tail ih =>
    obtain ⟨absent, rest⟩ := List.nodup_cons.mp simple
    intro mem
    rcases List.mem_cons.mp mem with eq | later
    · subst b
      have first := leaf a ⟨edge.1.1.1, edge.2.1.1.1, edge.2.2⟩
      exact absent (first.symm ▸ end_mem tail)
    · exact ih rest leaf later

namespace Extension

open Lucas Boundary
set_option maxRecDepth 4096

def previous : Point := (6707371,79734156)
def tip : Point := (6707370,79734161)

-- Lucas certificates for the two ends of the added edge.
private theorem p2 : IsPrime 2 := check_sound 2 1 [] rfl
private theorem p3 : IsPrime 3 := check_sound 3 2 [⟨2, p2⟩] rfl
private theorem p5 : IsPrime 5 := check_sound 5 2 [⟨2, p2⟩, ⟨2, p2⟩] rfl
private theorem p7 : IsPrime 7 := check_sound 7 3 [⟨2, p2⟩, ⟨3, p3⟩] rfl
private theorem p11 : IsPrime 11 := check_sound 11 2 [⟨2, p2⟩, ⟨5, p5⟩] rfl
private theorem p13 : IsPrime 13 := check_sound 13 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨3, p3⟩] rfl
private theorem p17 : IsPrime 17 :=
  check_sound 17 3 [⟨2, p2⟩, ⟨2, p2⟩, ⟨2, p2⟩, ⟨2, p2⟩] rfl
private theorem p23 : IsPrime 23 := check_sound 23 5 [⟨2, p2⟩, ⟨11, p11⟩] rfl
private theorem p29 : IsPrime 29 := check_sound 29 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨7, p7⟩] rfl
private theorem p31 : IsPrime 31 := check_sound 31 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨5, p5⟩] rfl
private theorem p37 : IsPrime 37 :=
  check_sound 37 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩] rfl
private theorem p59 : IsPrime 59 := check_sound 59 2 [⟨2, p2⟩, ⟨29, p29⟩] rfl
private theorem p73 : IsPrime 73 :=
  check_sound 73 5 [⟨2, p2⟩, ⟨2, p2⟩, ⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩] rfl
private theorem p79 : IsPrime 79 := check_sound 79 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨13, p13⟩] rfl
private theorem p137 : IsPrime 137 :=
  check_sound 137 3 [⟨2, p2⟩, ⟨2, p2⟩, ⟨2, p2⟩, ⟨17, p17⟩] rfl
private theorem p149 : IsPrime 149 := check_sound 149 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨37, p37⟩] rfl
private theorem p859 : IsPrime 859 :=
  check_sound 859 2 [⟨2, p2⟩, ⟨3, p3⟩, ⟨11, p11⟩, ⟨13, p13⟩] rfl
private theorem p1567 : IsPrime 1567 := check_sound 1567 3
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨29, p29⟩] rfl
private theorem p2087 : IsPrime 2087 :=
  check_sound 2087 5 [⟨2, p2⟩, ⟨7, p7⟩, ⟨149, p149⟩] rfl
private theorem p6029 : IsPrime 6029 :=
  check_sound 6029 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨11, p11⟩, ⟨137, p137⟩] rfl
private theorem p37447 : IsPrime 37447 :=
  check_sound 37447 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨79, p79⟩, ⟨79, p79⟩] rfl
private theorem p2242789 : IsPrime 2242789 := check_sound 2242789 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨31, p31⟩,
     ⟨6029, p6029⟩] rfl
private theorem p196589427007 : IsPrime 196589427007 := check_sound 196589427007 3
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨7, p7⟩, ⟨2087, p2087⟩,
     ⟨2242789, p2242789⟩] rfl
private theorem p6402524458763977 : IsPrime 6402524458763977 :=
  check_sound 6402524458763977 5
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩,
     ⟨23, p23⟩, ⟨59, p59⟩,
     ⟨196589427007, p196589427007⟩] rfl
private theorem p6402525242690821 : IsPrime 6402525242690821 :=
  check_sound 6402525242690821 6
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨5, p5⟩,
     ⟨29, p29⟩, ⟨73, p73⟩,
     ⟨859, p859⟩, ⟨1567, p1567⟩,
     ⟨37447, p37447⟩] rfl

theorem arithmetic :
    distSq previous tip = 26 ∧
    normSq tip = 6402525242690821 ∧
    normSq tip - 80015781 ^ 2 = 33650860 ∧
    80015782 ^ 2 - normSq tip = 126380703 ∧
    SqrtSumLE (80015787 ^ 2) (normSq tip) 36 ∧
    ¬ SqrtSumLE (80015788 ^ 2) (normSq tip) 36 := by decide

theorem extra : Checked 36 80000000 80015782 previous 1 [tip] tip :=
  of_check _ _ _ _ _ [tip]
    [⟨6402524458763977, p6402524458763977⟩, ⟨6402525242690821, p6402525242690821⟩] rfl

private def divisors : List Nat :=
  [2, 3, 5, 7, 11, 13, 17, 29, 37, 41, 53, 97, 101, 257, 457, 1033,
   1613, 2677, 3889, 5021, 6277, 10853, 159769, 793301, 30425069]

private def accounted (z : Point) : Bool :=
  let n := (normSq z).toNat
  decide (z = tip ∨ z = previous) ||
    (decide (z.1 ≠ 0 ∧ z.2 ≠ 0) && divisors.any fun d => decide (1 < d ∧ d < n ∧ n % d = 0))

private theorem all_moves : (moves 6 36).all (fun v => accounted (move tip v)) = true := by
  decide +kernel

/-- Check the full disk of radius six. Besides the centre and the point
    we came from, each lattice site has a proper divisor of its norm. -/
theorem leaf (z : Point) : Edge GPrime 36 z tip ↔ z = previous := by
  constructor
  · rintro ⟨prime, _, ne, near⟩
    let v : Point := (z.1 - tip.1, z.2 - tip.2)
    have mem : v ∈ moves 6 36 := (mem_moves_iff (by decide) _).mpr near
    have eq : move tip v = z := by apply Prod.ext <;> dsimp [move, v] <;> omega
    have h := List.all_eq_true.mp all_moves v mem
    rw [eq] at h
    simp only [accounted, Bool.or_eq_true, Bool.and_eq_true, decide_eq_true_eq,
      List.any_eq_true] at h
    rcases h with (same | prev) | ⟨⟨x, y⟩, d, _, lo, hi, hd⟩
    · contradiction
    · exact prev
    · rcases prime with p | p | p
      · have := p.2.2.2 d (Nat.dvd_of_mod_eq_zero hd)
        omega
      · exact (x p.1).elim
      · exact (y p.1).elim
  · rintro rfl
    exact ⟨extra.first.1.1, extra.last.1.1, by decide, by decide⟩

variable {w : Nat}

/-- Exact upper limit for this particular last point. -/
theorem outer_test :
    SqrtSumLE ((80000000 + (w : Int)) ^ 2) (normSq tip) 36 ↔ w ≤ 15787 := by
  obtain ⟨yes, no⟩ := arithmetic.2.2.2.2
  constructor
  · intro h
    apply Nat.le_of_not_gt
    intro lt
    exact no (h.mono (normSq_nonneg _) (by decide)
      (sq_mono (by decide) (by omega)) (by decide) (by decide))
  · intro le
    exact yes.mono (normSq_nonneg _) (by decide)
      (sq_mono (by omega) (by omega)) (by decide) (by decide)

/-- Among the 112 nonzero lattice displacements, only (0, 6) could take
    the old endpoint to the next collar. Even allowing zero changes nothing. -/
theorem only_candidate (near : distSq previous q ≤ 36)
    (far : SqrtSumLE (80015788 ^ 2) (normSq q) 36) : q = (6707371,79734162) := by
  have scan : (moves 6 36).all (fun v => decide
      (SqrtSumLE (80015788 ^ 2) (normSq (move previous v)) 36 → v = (0,6))) = true := by
    decide +kernel
  let v : Point := (q.1 - previous.1, q.2 - previous.2)
  have mem : v ∈ moves 6 36 :=
    (mem_moves_iff (by decide) _).mpr (show distSq q previous ≤ 36 by rwa [distSq_symm])
  have eq : move previous v = q := by apply Prod.ext <;> dsimp [move, v] <;> omega
  have he := of_decide_eq_true (List.all_eq_true.mp scan v mem) (eq.symm ▸ far)
  rw [← eq, he]
  rfl

theorem candidate_composite :
    distSq previous (6707371,79734162) = 36 ∧
    SqrtSumLE (80015788 ^ 2) (normSq (6707371,79734162)) 36 ∧
    normSq (6707371,79734162) = 5 * 1280505083114777 ∧
    ¬ GPrime (6707371,79734162) := by
  refine ⟨by decide, by decide, by decide, ?_⟩
  rintro (gp | gp | gp)
  · have prime : IsPrime 6402525415573885 := gp.2.2
    have := prime.2 5 (by decide)
    omega
  · exact (by decide : (6707371 : Int) ≠ 0) gp.1
  · exact (by decide : (79734162 : Int) ≠ 0) gp.1

/-- An exact, unconditional limit for *one more jump from this point*.
    It places no upper bound on other paths through the annulus. -/
theorem one_jump (lo : 15782 ≤ w) :
    (∃ z, Edge GPrime 36 previous z ∧
      Outer (Oct GPrime) 36 80000000 (80000000 + (w : Int)) z) ↔ w ≤ 15787 := by
  constructor
  · rintro ⟨z, edge, _, outer⟩
    apply Nat.le_of_not_gt
    intro lt
    have far : SqrtSumLE (80015788 ^ 2) (normSq z) 36 :=
      outer.mono (normSq_nonneg _) (by decide)
        (sq_mono (by decide) (by omega)) (Int.le_refl _) (by decide)
    have eq := only_candidate edge.2.2.2 far
    exact candidate_composite.2.2.2 (eq ▸ edge.2.1)
  · intro hi
    have inside := extra.widen (R := 80000000 + (w : Int)) (sq_mono (by decide) (by omega))
    exact ⟨tip, (leaf _).mpr rfl, inside.last, outer_test.mpr hi⟩

variable (old : Checked 36 80000000 80015782 p n xs previous)
include old

/-- The new tip was already inside the old shell. The same extended
    list stays inside every wider shell. -/
theorem same_list (lo : 15782 ≤ w) :
    Checked 36 80000000 (80000000 + (w : Int)) p (n + 1) (xs ++ [tip]) tip :=
  (old.append extra).widen (sq_mono (by decide) (by omega))

theorem positive (inner : SqrtSumLE (normSq p) (80000000 ^ 2) 36)
    (lo : 15782 ≤ w) (hi : w ≤ 15787) : Calibration w :=
  (same_list old lo).crossing inner (outer_test.mpr hi)

theorem simple (unique : (p :: xs).Nodup) (first : p ≠ tip) :
    (p :: (xs ++ [tip])).Nodup := by
  change ((p :: xs) ++ [tip]).Nodup
  refine List.nodup_append.mpr ⟨unique, by simp, ?_⟩
  intro a ha b hb eq
  obtain rfl := List.mem_singleton.mp hb
  subst a
  exact (List.mem_cons.mp ha).elim (Ne.symm first)
    (old.fresh_leaf unique fun z h => (leaf z).mp h)

/-- No simple continuation from the added tip can take even one step.
    The only possible destination occurred at the end of the old walk. -/
theorem no_continuation {m : Nat} {ys : List Point}
    (more : Checked 36 ri ro tip m ys q) (unique : ((p :: xs) ++ (tip :: ys)).Nodup) :
    ys = [] := by
  cases more with
  | stop => rfl
  | @jump _ b _ _ _ edge _ =>
    have prev := (leaf b).mp ⟨edge.2.1.1.1, edge.1.1.1, Ne.symm edge.2.2.1,
      (distSq_symm _ _) ▸ edge.2.2.2⟩
    have disjoint := (List.nodup_append.mp unique).2.2
    exact (disjoint previous (end_mem old) b
      (List.mem_cons_of_mem _ List.mem_cons_self) prev.symm).elim

end Extension
end TileOp.Walk
