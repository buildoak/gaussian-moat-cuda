import TileOp.Source34

/-!
# Which prime would a norm-ordered search generate last at K = 34?

The largest reached norm N, the inclusive cut L one jump farther out
and the first prime after L are three different stopping places. The
local arithmetic here is independent of both the scan and the large
prime counts.
-/

namespace TileOp.Stopping34

open Radial OctantCount Source34

set_option maxRecDepth 4096

/-! ## A new starting mark one integer before the new jumps -/

theorem same_edges (P : Point → Prop) : Edge P 33 = Edge P 32 := by
  funext x y
  apply propext
  constructor
  · rintro ⟨p,q,ne,near⟩
    refine ⟨p,q,ne,?_⟩
    obtain ⟨hx, hy⟩ := bounds_of_distSq (C := 5) (by decide) (by decide) near
    have gaps : ∀ i j : Fin 11, (i.val - (5 : Int)) ^ 2 + (j.val - (5 : Int)) ^ 2 ≠ 33 :=
      by decide +kernel
    let i : Fin 11 := ⟨(x.1 - y.1 + 5).toNat, by omega⟩
    let j : Fin 11 := ⟨(x.2 - y.2 + 5).toNat, by omega⟩
    have no := gaps i j
    rw [show i.val - (5 : Int) = x.1 - y.1 by dsimp [i]; omega,
        show j.val - (5 : Int) = x.2 - y.2 by dsimp [j]; omega] at no
    change distSq x y ≠ 33 at no
    omega
  · exact fun e => ⟨e.1,e.2.1,e.2.2.1,Int.le_trans e.2.2.2 (by decide)⟩

theorem origin_unchanged (z : Point) : OriginReach GPrime 33 z ↔ OriginReach GPrime 32 z := by
  rw [OriginReach, OriginReach, same_edges]

/-- The outer circle can be anywhere. If it includes the new mark,
    it includes the old one we use for the jump to it. -/
theorem reached_unchanged (R : Int) (z : Point) :
    Overgraph.Arrived (Oct GPrime) 33 101 R z ↔ Overgraph.Arrived (Oct GPrime) 32 101 R z := by
  unfold Overgraph.Arrived
  rw [same_edges]
  constructor
  · rintro ⟨last,x,⟨site,mark⟩,walk⟩
    have cut := Source34.collar_iff.mp (mark.mono (sq_nonneg _) (by decide)
      (Int.le_refl _) (Int.le_refl _) (by decide))
    rcases (extended (p := x)).mp ⟨site.1,cut⟩ with rfl | old
    · have prev : Collar32.Strip (27,100) := Collar32.mem_path.mp (by decide)
      have inside : Ring (Oct GPrime) 101 R (27,100) :=
        ⟨prev.1,by decide,Int.le_trans (by decide : normSq (27,100) ≤ normSq extra) site.2.2⟩
      refine ⟨last,_,⟨inside,by decide⟩,Reach.trans ?_ walk⟩
      exact Reach.single ⟨inside,site,by decide,by decide⟩
    · exact ⟨last,x,⟨site,Source32.collar_iff.mpr old.2⟩,walk⟩
  · rintro ⟨last,x,⟨site,mark⟩,walk⟩
    exact ⟨last,x,⟨site,mark.mono (sq_nonneg _) (by decide)
      (Int.le_refl _) (Int.le_refl _) (by decide)⟩,walk⟩

/-! ## The end of the list -/

def nextPoint : Point := (7207575, 23195444)

private def p2 := Lucas.certify 2 1 [] rfl
private def p3 := Lucas.certify 3 2 [p2] rfl
private def p5 := Lucas.certify 5 2 [p2, p2] rfl
private def p11 := Lucas.certify 11 2 [p2, p5] rfl
private def p23 := Lucas.certify 23 5 [p2, p11] rfl
private def p401 := Lucas.certify 401 3 [p2, p2, p2, p2, p5, p5] rfl
private def p7 := Lucas.certify 7 3 [p2, p3] rfl
private def p17 := Lucas.certify 17 3 [p2, p2, p2, p2] rfl
private def p101 := Lucas.certify 101 2 [p2, p2, p5, p5] rfl
private def p679933 := Lucas.certify 679933 5 [p2, p2, p3, p3, p11, p17, p101] rfl
private def p133266869 := Lucas.certify 133266869 2 [p2, p2, p7, p7, p679933] rfl
private def p589977759737761 := Lucas.certify 589977759737761 11 [p2, p2, p2, p2, p2, p3, p5, p23, p401, p133266869] rfl

theorem next_norm : normSq nextPoint = 589977759737761 := by decide

theorem next_prime : Oct GPrime nextPoint :=
  ⟨.inl ⟨by decide, by decide, p589977759737761.certified⟩, by decide⟩

theorem cutoff_term : Boundary.q 34 (normSq tip) = 283261251 :=
  Boundary.q_eq_of_squares (by decide) (by decide) (by decide)

theorem cutoff_sum : normSq tip + 34 + Boundary.q 34 (normSq tip) = 589977759737606 := by
  rw [cutoff_term, tip_data.2]
  decide

theorem cutoff_iff (n : Int) :
    SqrtSumLE n (normSq tip) 34 ↔ n ≤ 589977759737606 := by
  have low : SqrtSumLE 589977759737606 (normSq tip) 34 := by decide
  have high : ¬ SqrtSumLE 589977759737607 (normSq tip) 34 := by decide
  constructor
  · intro h
    exact Int.le_of_not_gt (fun lt => high (h.mono (normSq_nonneg _) (by decide)
      (by omega) (Int.le_refl _) (Int.le_refl _)))
  · exact fun h => low.mono (normSq_nonneg _) (by decide) h (Int.le_refl _) (Int.le_refl _)

/-- A proper divisor for each candidate 1 modulo 4, in increasing order. -/
private def divisor (i : Nat) : Nat :=
  ([
    79, 3, 373, 17, 3, 461, 403901, 3, 11, 5,
    3, 7, 569, 3, 5, 31, 3, 47, 7, 3,
    17, 293, 3, 127, 5, 3, 19, 13, 3, 5,
    11, 3, 7, 421, 3, 37, 601, 3] : List Nat)[i]?.getD 0

private theorem no_prime {n : Nat} (h : n % 4 = 1)
    (lo : 589977759737606 < n) (hi : n < 589977759737761) : ¬ IsPrime n := by
  have factors : ∀ i : Fin 38, 1 < divisor i.val ∧
      divisor i.val < 589977759737609 + 4 * i.val ∧
      divisor i.val ∣ 589977759737609 + 4 * i.val := by decide +kernel
  let i : Fin 38 := ⟨(n - 589977759737609) / 4, by omega⟩
  have eq : 589977759737609 + 4 * i.val = n := by dsimp [i]; omega
  have f := factors i
  rw [eq] at f
  intro prime
  have := prime.2 _ f.2.2
  omega

private theorem no_square {p : Nat}
    (lo : 589977759737606 < p * p) (hi : p * p < 589977759737761) : False := by
  have left : 24289457 * 24289457 < 589977759737606 := by decide
  have right : 589977759737761 < 24289458 * 24289458 := by decide
  have := Nat.mul_self_lt_mul_self_iff.mp (Nat.lt_trans left lo)
  have := Nat.mul_self_lt_mul_self_iff.mp (Nat.lt_trans hi right)
  omega

theorem first_after {z : Point} (hz : Oct GPrime z)
    (h : ¬SqrtSumLE (normSq z) (normSq tip) 34) : normSq nextPoint ≤ normSq z := by
  rw [cutoff_iff] at h
  rw [next_norm]
  apply Int.le_of_not_gt
  intro hi
  have possible := Boundary.gprime_norm hz.1
  rcases axis_or_prime_norm hz with ⟨p, _, _, rfl⟩ | hp
  · rw [axis_sq] at hi h
    exact no_square (p := p) (by omega) (by omega)
  · exact no_prime (by omega) (by omega) (by omega) hp

theorem next_iff (z : Point) :
    (Oct GPrime z ∧ 589977759737607 ≤ normSq z ∧ normSq z ≤ 589977759737761) ↔
      z = nextPoint := by
  constructor
  · rintro ⟨hz, lo, hi⟩
    have h := first_after hz (by rw [cutoff_iff]; omega)
    exact norm_unique hz next_prime (by rw [next_norm] at h ⊢; omega)
  · rintro rfl
    exact ⟨next_prime, by decide, by decide⟩

theorem increment : G 589977759737761 = G 589977759737606 + 1 := by
  have h := interval_count 589977759737607 589977759737761 (by decide)
  have e := h.length (ws := [nextPoint]) (by simp)
    (by intro z; rw [List.mem_singleton]; exact (next_iff z).symm)
  have step (m n : Nat) (he : [nextPoint].length = m - n) : m = n + 1 := by
    simp only [List.length_singleton] at he
    omega
  rw [show 589977759737607 - (1 : Nat) = 589977759737606 by decide] at e
  exact step _ _ e

/-- Only the two progression counts at the cut are imported. -/
theorem position (one : pi 1 589977759737606 = 8944826008143)
    (axis : pi 3 24289457 = 762326) :
    Counts (Disk 589977759737606) 8944826770470 ∧
    Counts (Disk 589977759737761) 8944826770471 := by
  have root : Grid.floorRoot 589977759737606 = 24289457 :=
    Annulus.margin_eq (by decide) (by decide)
  have cut : G 589977759737606 = 8944826770470 := by
    rw [G, root, one, axis]
    decide
  have last : G 589977759737761 = 8944826770471 := by rw [increment, cut]
  exact ⟨cut ▸ disk_count _, last ▸ disk_count _⟩

end TileOp.Stopping34
