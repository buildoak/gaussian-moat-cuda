import TileOp.Basic

/-!
# Exact radial geometry

Sections 4.4 and 4.6 use Euclidean length. All the squared lengths in the
problem are integers. We compare square roots by exact integer inequalities,
including at equality and for nonsquare K. The weighted characterization
below lets us compose several such bounds without rounding any root.
-/

namespace TileOp.Radial

abbrev Point := Int × Int

def normSq (p : Point) : Int := p.1 ^ 2 + p.2 ^ 2

def distSq (p q : Point) : Int := (p.1 - q.1) ^ 2 + (p.2 - q.2) ^ 2

/-- For nonnegative x, y, z, read this as √x ≤ √y + √z.
    Squaring once gives x − y − z ≤ 2√(yz). A nonpositive left hand side
    always works. Only a positive left hand side needs a second squaring. -/
def SqrtSumLE (x y z : Int) : Prop :=
  x ≤ y + z ∨ (x - y - z) ^ 2 ≤ 4 * y * z

instance (x y z : Int) : Decidable (SqrtSumLE x y z) := by
  unfold SqrtSumLE
  infer_instance

/-- A jump in the induced graph. Both endpoints must be present. -/
def Edge (P : Point → Prop) (K : Int) (p q : Point) : Prop :=
  P p ∧ P q ∧ p ≠ q ∧ distSq p q ≤ K

def Ring (P : Point → Prop) (ri ro : Int) (p : Point) : Prop :=
  P p ∧ ri ^ 2 ≤ normSq p ∧ normSq p ≤ ro ^ 2

def Oct (P : Point → Prop) (p : Point) : Prop :=
  P p ∧ 0 ≤ p.1 ∧ p.1 ≤ p.2

def Inner (P : Point → Prop) (K ri ro : Int) (p : Point) : Prop :=
  Ring P ri ro p ∧ SqrtSumLE (normSq p) (ri ^ 2) K

def Outer (P : Point → Prop) (K ri ro : Int) (p : Point) : Prop :=
  Ring P ri ro p ∧ SqrtSumLE (ro ^ 2) (normSq p) K

def Crosses (P : Point → Prop) (K ri ro : Int) : Prop :=
  Crossing (Edge (Ring P ri ro) K) (Inner P K ri ro) (Outer P K ri ro)

variable {x y z K ri ro : Int} {P : Point → Prop} {p q : Point}

theorem sq_nonneg (a : Int) : 0 ≤ a ^ 2 := by
  have h := Int.natAbs_mul_self (a := a)
  have eq : a ^ 2 = a * a := by grind
  omega

theorem sq_mono (hx : 0 ≤ x) (hxy : x ≤ y) : x ^ 2 ≤ y ^ 2 := by
  have h := Int.mul_self_le_mul_self hx hxy
  grind

theorem sq_strict (hx : 0 ≤ x) (hxy : x < y) : x ^ 2 < y ^ 2 := by
  have h := Int.mul_self_lt_mul_self hx hxy
  grind

theorem normSq_nonneg (p : Point) : 0 ≤ normSq p :=
  Int.add_nonneg (sq_nonneg _) (sq_nonneg _)

theorem distSq_nonneg (p q : Point) : 0 ≤ distSq p q :=
  Int.add_nonneg (sq_nonneg _) (sq_nonneg _)

theorem distSq_symm (p q : Point) : distSq p q = distSq q p := by
  unfold distSq
  grind

theorem edge_symm (P : Point → Prop) (K : Int) (p q : Point) (h : Edge P K p q) :
    Edge P K q p :=
  ⟨h.2.1, h.1, Ne.symm h.2.2.1, (distSq_symm p q) ▸ h.2.2.2⟩

/-- The squared triangle inequality. The slack in the twice-squared
    comparison is four times a squared determinant. -/
theorem triangle (p q : Point) : SqrtSumLE (normSq q) (normSq p) (distSq p q) := by
  right
  have id : 4 * normSq p * distSq p q - (normSq q - normSq p - distSq p q) ^ 2 =
      4 * (p.1 * q.2 - p.2 * q.1) ^ 2 := by
    unfold normSq distSq
    grind
  have h := sq_nonneg (p.1 * q.2 - p.2 * q.1)
  omega

/-- Young's inequality for arbitrary positive integer weights. The converse
    is exact. A failed square-root comparison gives explicit integer weights
    that violate the weighted bound. -/
theorem sqrtSumLE_iff_weighted (hy : 0 ≤ y) (hz : 0 ≤ z) :
    SqrtSumLE x y z ↔
      ∀ a b : Int, 0 < a → 0 < b → a * b * x ≤ (a + b) * (a * y + b * z) := by
  constructor
  · intro h a b ha hb
    have hab := Int.mul_pos ha hb
    have rhs : 0 ≤ a ^ 2 * y + b ^ 2 * z :=
      Int.add_nonneg (Int.mul_nonneg (sq_nonneg _) hy)
        (Int.mul_nonneg (sq_nonneg _) hz)
    have eq : a * b * x - (a + b) * (a * y + b * z) =
        a * b * (x - y - z) - (a ^ 2 * y + b ^ 2 * z) := by grind
    rcases h with h | h
    · have hneg := Int.mul_le_mul_of_nonneg_left (show x - y - z ≤ 0 by omega)
        (Int.le_of_lt hab)
      omega
    · apply Int.le_of_not_gt
      intro hf
      have hlt := sq_strict rhs (show a ^ 2 * y + b ^ 2 * z < a * b * (x - y - z)
        by omega)
      have hle := Int.mul_le_mul_of_nonneg_left h (sq_nonneg (a * b))
      have lhs : (a * b * (x - y - z)) ^ 2 = (a * b) ^ 2 * (x - y - z) ^ 2 := by
        grind
      have slack : (a ^ 2 * y + b ^ 2 * z) ^ 2 - (a * b) ^ 2 * (4 * y * z) =
          (a ^ 2 * y - b ^ 2 * z) ^ 2 := by grind
      have hn := sq_nonneg (a ^ 2 * y - b ^ 2 * z)
      omega
  · intro h
    by_cases hle : x ≤ y + z
    · exact .inl hle
    have he : 0 < x - y - z := by omega
    by_cases h0 : y = 0
    · subst y
      have bounds := h (z + 1) 1 (by omega) (by decide)
      have gap := Int.mul_le_mul_of_nonneg_left (show z + 1 ≤ x by omega)
        (show 0 ≤ z + 1 by omega)
      have eq₁ : (z + 1) * 1 * x = (z + 1) * x := by grind
      have eq₂ : (z + 1) * (z + 1) = (z + 1 + 1) * ((z + 1) * 0 + 1 * z) + 1 := by
        grind
      omega
    · have bounds := h (x - y - z) (2 * y) he (by omega)
      have eq :
          (x - y - z) * (2 * y) * x -
            (x - y - z + 2 * y) * ((x - y - z) * y + 2 * y * z) =
          y * (x - y - z) ^ 2 - y * (4 * y * z) := by grind
      exact .inr (Int.le_of_mul_le_mul_left (by omega) (show 0 < y by omega))

theorem SqrtSumLE.mono {x' y' z' : Int} (h : SqrtSumLE x y z)
    (hy : 0 ≤ y) (hz : 0 ≤ z) (hx' : x' ≤ x) (hy' : y ≤ y') (hz' : z ≤ z') :
    SqrtSumLE x' y' z' := by
  apply (sqrtSumLE_iff_weighted (Int.le_trans hy hy') (Int.le_trans hz hz')).mpr
  intro a b ha hb
  have left := Int.mul_le_mul_of_nonneg_left hx' (Int.le_of_lt (Int.mul_pos ha hb))
  have mid := (sqrtSumLE_iff_weighted hy hz).mp h a b ha hb
  have right := Int.mul_le_mul_of_nonneg_left
    (Int.add_le_add (Int.mul_le_mul_of_nonneg_left hy' (Int.le_of_lt ha))
      (Int.mul_le_mul_of_nonneg_left hz' (Int.le_of_lt hb))) (show 0 ≤ a + b by omega)
  exact Int.le_trans left (Int.le_trans mid right)

/-- If x ≥ y ≥ z, the second squaring is sound even when x − y − z is negative. -/
theorem sqrtSumLE_iff_squared (hz : 0 ≤ z) (hzy : z ≤ y) (hyx : y ≤ x) :
    SqrtSumLE x y z ↔ (x - y - z) ^ 2 ≤ 4 * y * z := by
  refine ⟨fun h => ?_, Or.inr⟩
  rcases h with h | h
  · have hsq := sq_mono (show 0 ≤ y + z - x by omega) (show y + z - x ≤ z by omega)
    have hmul := Int.mul_le_mul_of_nonneg_right (show z ≤ 4 * y by omega) hz
    have eq : (x - y - z) ^ 2 = (y + z - x) ^ 2 := by grind
    have sq : z ^ 2 = z * z := by grind
    omega
  · exact h

/-- Lemma 4.7, inner collar. This works equally in the octant and the full ring. -/
theorem inner_iff_test (hp : Ring P ri ro p) (hk : 0 ≤ K) (hr : K ≤ ri ^ 2) :
    Inner P K ri ro p ↔ (normSq p - ri ^ 2 - K) ^ 2 ≤ 4 * ri ^ 2 * K := by
  unfold Inner
  rw [sqrtSumLE_iff_squared hk hr hp.2.1]
  exact and_iff_right hp

/-- Lemma 4.7, outer collar. The change of sign in the implemented test
    follows by moving the radical from the point norm to the circle radius. -/
theorem outer_iff_test (hp : Ring P ri ro p) (hk : 0 ≤ K) (hr : K ≤ ri ^ 2) :
    Outer P K ri ro p ↔ (ro ^ 2 - normSq p + K) ^ 2 ≤ 4 * ro ^ 2 * K := by
  unfold Outer
  rw [sqrtSumLE_iff_squared hk (Int.le_trans hr hp.2.1) hp.2.2, and_iff_right hp]
  have id : (ro ^ 2 - normSq p - K) ^ 2 - 4 * normSq p * K =
      (ro ^ 2 - normSq p + K) ^ 2 - 4 * ro ^ 2 * K := by grind
  omega

theorem abs_bound_of_sq_le {u v : Int} (hv : 0 ≤ v) (hle : u ^ 2 ≤ v ^ 2) :
    -v ≤ u ∧ u ≤ v := by
  constructor
  · apply Int.le_of_not_gt
    intro hu
    have hlt := sq_strict hv (show v < -u by omega)
    have eq : (-u) ^ 2 = u ^ 2 := by grind
    omega
  · apply Int.le_of_not_gt
    intro hu
    have hlt := sq_strict hv hu
    omega

/-- Appendix E.1. Any integer upper estimate c for √K gives the conservative
    prefilter. The argument applies to either sign of the signed difference. -/
theorem prefilter {r c d : Int} (hr : 0 ≤ r) (hc : 0 ≤ c) (hk : K ≤ c ^ 2)
    (h : d ^ 2 ≤ 4 * r ^ 2 * K) :
    -(2 * r * c + 1) ≤ d ∧ d ≤ 2 * r * c + 1 := by
  have hn := sq_nonneg r
  have upper := Int.mul_le_mul_of_nonneg_left hk (show 0 ≤ 4 * r ^ 2 by omega)
  have eq : 4 * r ^ 2 * c ^ 2 = (2 * r * c) ^ 2 := by grind
  have bound := abs_bound_of_sq_le
    (Int.mul_nonneg (show 0 ≤ 2 * r by omega) hc) (show d ^ 2 ≤ (2 * r * c) ^ 2 by omega)
  omega

/-- Appendix E.1's small-radius counterexample to unconditional squaring. -/
theorem small_radius :
    SqrtSumLE (normSq (0, 3)) (1 ^ 2) 36 ∧
    ¬ (normSq (0, 3) - 1 ^ 2 - 36) ^ 2 ≤ 4 * 1 ^ 2 * 36 := by
  unfold SqrtSumLE
  decide

/-- Equation (4.10), inner side. The witness is an arbitrary lattice point. -/
theorem inner_of_witness (hp : Ring P ri ro p) (hw : normSq q < ri ^ 2)
    (hj : distSq p q ≤ K) : Inner P K ri ro p := by
  rw [distSq_symm] at hj
  exact ⟨hp, (triangle q p).mono (normSq_nonneg _) (distSq_nonneg _ _)
    (Int.le_refl _) (Int.le_of_lt hw) hj⟩

/-- Equation (4.10), outer side. Neither inclusion needs a BZ hypothesis. -/
theorem outer_of_witness (hp : Ring P ri ro p) (hw : ro ^ 2 < normSq q)
    (hj : distSq p q ≤ K) : Outer P K ri ro p :=
  ⟨hp, (triangle p q).mono (normSq_nonneg _) (distSq_nonneg _ _)
    (Int.le_of_lt hw) (Int.le_refl _) hj⟩

/-- Combine two weighted upper bounds with a common denominator L.
    This keeps all coefficients integral when several triangle inequalities
    are applied in succession. -/
private theorem combine {a b L Y Z : Int} (h : SqrtSumLE x y z)
    (hy : 0 ≤ y) (hz : 0 ≤ z) (ha : 0 < a) (hb : 0 < b) (hL : 0 ≤ L)
    (hY : L * y ≤ a * Y) (hZ : L * z ≤ b * Z) :
    L * x ≤ (a + b) * (Y + Z) := by
  have h1 := Int.mul_le_mul_of_nonneg_left
    ((sqrtSumLE_iff_weighted hy hz).mp h b a hb ha) hL
  have h2 := Int.mul_le_mul_of_nonneg_left
    (Int.add_le_add (Int.mul_le_mul_of_nonneg_left hY (Int.le_of_lt hb))
      (Int.mul_le_mul_of_nonneg_left hZ (Int.le_of_lt ha)))
    (show 0 ≤ b + a by omega)
  apply Int.le_of_mul_le_mul_left _ (Int.mul_pos ha hb)
  calc
    _ = L * (b * a * x) := by grind
    _ ≤ L * ((b + a) * (b * y + a * z)) := h1
    _ = (b + a) * (b * (L * y) + a * (L * z)) := by grind
    _ ≤ (b + a) * (b * (a * Y) + a * (b * Z)) := h2
    _ = a * b * ((a + b) * (Y + Z)) := by grind

/-- Equation (4.7) without real arithmetic.
    Given a point on each collar, W ≤ √(distance²) + 2√K. To prove the
    weighted form for every a,b, distribute the total weight
    2(a+b)ro among ri, √K, distance and √K in that order. -/
theorem collar_gap (hk : 0 ≤ K) (hi : 0 < ri) (hio : ri < ro)
    (hp : Inner P K ri ro p) (hq : Outer P K ri ro q) :
    SqrtSumLE ((ro - ri) ^ 2) (distSq p q) (4 * K) := by
  apply (sqrtSumLE_iff_weighted (distSq_nonneg _ _) (by omega)).mpr
  intro a b ha hb
  let w := ro - ri
  let t := a + b
  let L := 2 * t * a * b * w
  have hw : 0 < w := by unfold w; omega
  have ht : 0 < t := by unfold t; omega
  have ht2 : 0 < 2 * t := by omega
  have hL : 0 ≤ L := Int.le_of_lt <|
    Int.mul_pos (Int.mul_pos (Int.mul_pos ht2 ha) hb) hw
  have hri := Int.mul_pos ht2 hi
  have hK := Int.mul_pos ha hw
  have hd := Int.mul_pos (show 0 < 2 * b by omega) hw
  have first : L * ri ^ 2 ≤ (2 * t * ri) * (a * b * w * ri) := by
    apply Int.le_of_eq
    unfold L
    grind
  have jump : L * K ≤ (a * w) * (2 * t * b * K) := by
    apply Int.le_of_eq
    unfold L
    grind
  have middle : L * distSq p q ≤ (2 * b * w) * (t * a * distSq p q) := by
    apply Int.le_of_eq
    unfold L
    grind
  have h1 := combine hp.2 (sq_nonneg _) hk hri hK hL first jump
  have h2 := combine (triangle p q) (normSq_nonneg _) (distSq_nonneg _ _)
    (show 0 < 2 * t * ri + a * w by omega) hd hL h1 middle
  have h3 := combine hq.2 (normSq_nonneg _) hk
    (show 0 < 2 * t * ri + a * w + 2 * b * w by omega) hK hL h2 jump
  have ht' : 2 * t * ri + a * w + 2 * b * w + a * w = 2 * t * ro := by
    unfold w t
    grind
  rw [ht'] at h3
  apply Int.le_of_mul_le_mul_left _ (Int.mul_pos ht2 (show 0 < ro by omega))
  have diff : 2 * t * ro * (a * b * (ro - ri) ^ 2) -
      2 * t * ro * ((a + b) * (a * distSq p q + b * (4 * K))) =
      L * ro ^ 2 - 2 * t * ro *
        (a * b * w * ri + 2 * t * b * K + t * a * distSq p q + 2 * t * b * K) := by
    unfold L w t
    grind
  omega

/-- Under (4.1) a proper square cannot contain points of both collars.
    The condition is exact for nonsquare jumps. -/
theorem collar_separation {S : Int} (hk : 0 ≤ K) (hi : 0 < ri) (hio : ri < ro)
    (hw : ¬ SqrtSumLE ((ro - ri) ^ 2) (2 * S ^ 2) (4 * K))
    (hp : Inner P K ri ro p) (hq : Outer P K ri ro q) :
    2 * S ^ 2 < distSq p q := by
  apply Int.lt_of_not_ge
  intro hle
  exact hw ((collar_gap hk hi hio hp hq).mono (distSq_nonneg _ _)
    (by omega) (Int.le_refl _) hle (Int.le_refl _))

theorem sq_le_of_abs_bound {u v : Int} (h : -v ≤ u ∧ u ≤ v) : u ^ 2 ≤ v ^ 2 := by
  by_cases hu : 0 ≤ u
  · exact sq_mono hu h.2
  · have hn := sq_mono (show 0 ≤ -u by omega) (show -u ≤ v by omega)
    have eq : (-u) ^ 2 = u ^ 2 := by grind
    omega

/-- A closed square of side S has squared diameter 2S². -/
theorem distSq_of_box {S : Int} (hx : -S ≤ p.1 - q.1 ∧ p.1 - q.1 ≤ S)
    (hy : -S ≤ p.2 - q.2 ∧ p.2 - q.2 ≤ S) : distSq p q ≤ 2 * S ^ 2 := by
  have h₁ := sq_le_of_abs_bound hx
  have h₂ := sq_le_of_abs_bound hy
  unfold distSq
  omega

private theorem abs_bound_of_lt_sq {u v : Int} (hv : 0 ≤ v) (h : u ^ 2 < (v + 1) ^ 2) :
    -v ≤ u ∧ u ≤ v := by
  have hb := abs_bound_of_sq_le (show 0 ≤ v + 1 by omega) (Int.le_of_lt h)
  have hp : u ≠ v + 1 := by intro eq; rw [eq] at h; omega
  have hn : u ≠ -(v + 1) := by
    intro eq
    have same : u ^ 2 = (v + 1) ^ 2 := by rw [eq]; grind
    omega
  omega

/-- Lemma 4.5's coordinate bound, using the upper defining inequality
    for C = floor √K. -/
theorem bounds_of_distSq {C : Int} (hc : 0 ≤ C) (hk : K < (C + 1) ^ 2)
    (hd : distSq p q ≤ K) :
    (-C ≤ p.1 - q.1 ∧ p.1 - q.1 ≤ C) ∧ (-C ≤ p.2 - q.2 ∧ p.2 - q.2 ≤ C) := by
  have hx := sq_nonneg (p.1 - q.1)
  have hy := sq_nonneg (p.2 - q.2)
  unfold distSq at hd
  exact ⟨abs_bound_of_lt_sq hc (by omega), abs_bound_of_lt_sq hc (by omega)⟩

/-! ## Interpreting the square-root comparison

A rational number a/n, with n positive, bounds √y from above exactly when
0 ≤ a and n²y ≤ a². The next lemmas characterize the comparison using
these bounds alone. They also justify the interpretation for nonsquare K.
-/

/-- An integer part of the square root exists for each natural number.
    Existence by induction suffices. We do not compute large roots this way. -/
private theorem floor_root (N : Nat) :
    ∃ u : Int, 0 ≤ u ∧ u ^ 2 ≤ (N : Int) ∧ (N : Int) < (u + 1) ^ 2 := by
  induction N with
  | zero => exact ⟨0, by decide, by decide, by decide⟩
  | succ n ih =>
    obtain ⟨u, hu, hlow, hhigh⟩ := ih
    by_cases h : (n.succ : Int) < (u + 1) ^ 2
    · exact ⟨u, hu, by omega, h⟩
    · have strict := sq_strict (show 0 ≤ u + 1 by omega)
        (show u + 1 < u + 1 + 1 by omega)
      exact ⟨u + 1, by omega, by omega, by omega⟩

/-- Round √y upwards on a grid of mesh 1/n. The error in the squared
    numerator is bounded by a term linear in n. -/
private theorem upper_root {n : Int} (hy : 0 ≤ y) (hn : 0 < n) :
    ∃ u : Int, 0 ≤ u ∧ n ^ 2 * y ≤ u ^ 2 ∧
      u ^ 2 ≤ n ^ 2 * y + n * (2 * y + 3) := by
  obtain ⟨f, hf, hlow, hhigh⟩ := floor_root (n ^ 2 * y).toNat
  rw [Int.toNat_of_nonneg (Int.mul_nonneg (sq_nonneg _) hy)] at hlow hhigh
  have hy' : y ≤ (y + 1) ^ 2 := by
    have hy2 := sq_nonneg y
    have id : (y + 1) ^ 2 = y ^ 2 + 2 * y + 1 := by grind
    omega
  have hf' : f ≤ n * (y + 1) := by
    have hle := Int.mul_le_mul_of_nonneg_left hy' (sq_nonneg n)
    rw [show n ^ 2 * (y + 1) ^ 2 = (n * (y + 1)) ^ 2 by grind] at hle
    exact (abs_bound_of_sq_le (Int.mul_nonneg (Int.le_of_lt hn) (by omega))
      (Int.le_trans hlow hle)).2
  have id : (f + 1) ^ 2 = f ^ 2 + 2 * f + 1 := by grind
  have mul : n * (2 * y + 3) = 2 * (n * (y + 1)) + n := by grind
  exact ⟨f + 1, by omega, Int.le_of_lt hhigh, by omega⟩

private theorem upper_sum {u v n : Int} (hy : 0 ≤ y) (hz : 0 ≤ z)
    (h : SqrtSumLE x y z) (hu : 0 ≤ u) (hv : 0 ≤ v)
    (huy : n ^ 2 * y ≤ u ^ 2) (hvz : n ^ 2 * z ≤ v ^ 2) :
    n ^ 2 * x ≤ (u + v) ^ 2 := by
  have ns := sq_nonneg n
  have scaled : SqrtSumLE (n ^ 2 * x) (n ^ 2 * y) (n ^ 2 * z) := by
    rcases h with h | h
    · left
      rw [← Int.mul_add]
      exact Int.mul_le_mul_of_nonneg_left h ns
    · right
      have hle := Int.mul_le_mul_of_nonneg_left h (sq_nonneg (n ^ 2))
      calc
        _ = (n ^ 2) ^ 2 * (x - y - z) ^ 2 := by grind
        _ ≤ (n ^ 2) ^ 2 * (4 * y * z) := hle
        _ = _ := by grind
  have ub := scaled.mono (Int.mul_nonneg ns hy) (Int.mul_nonneg ns hz)
    (Int.le_refl _) huy hvz
  have huv : 0 ≤ 2 * u * v := Int.mul_nonneg (by omega) hv
  have id : (u + v) ^ 2 = u ^ 2 + v ^ 2 + 2 * u * v := by grind
  rcases ub with h | h
  · omega
  · rw [show 4 * u ^ 2 * v ^ 2 = (2 * u * v) ^ 2 by grind] at h
    have hle := (abs_bound_of_sq_le huv h).2
    omega

/-- The signed-square predicate holds exactly if every pair of rational
    upper bounds u/n and v/n for √y and √z has sum at least √x.
    A common denominator covers every pair of rational bounds. -/
theorem sqrtSumLE_iff_cuts (hy : 0 ≤ y) (hz : 0 ≤ z) :
    SqrtSumLE x y z ↔
      ∀ n u v : Int, 0 < n → 0 ≤ u → 0 ≤ v →
        n ^ 2 * y ≤ u ^ 2 → n ^ 2 * z ≤ v ^ 2 → n ^ 2 * x ≤ (u + v) ^ 2 := by
  constructor
  · exact fun h _ _ _ _ hu hv => upper_sum hy hz h hu hv
  · intro h
    apply (sqrtSumLE_iff_weighted hy hz).mpr
    intro a b ha hb
    -- A failed weighted comparison has an integral gap of at least one.
    -- Pick a denominator large enough that rounding cannot hide that gap.
    let err := (a + b) * (a * (2 * y + 3) + b * (2 * z + 3))
    let n := err + 1
    have herr : 0 ≤ err := Int.mul_nonneg (by omega)
      (Int.add_nonneg (Int.mul_nonneg (Int.le_of_lt ha) (by omega))
        (Int.mul_nonneg (Int.le_of_lt hb) (by omega)))
    have hn : 0 < n := by unfold n; omega
    obtain ⟨u, hu, hyl, hyu⟩ := upper_root hy hn
    obtain ⟨v, hv, hzl, hzu⟩ := upper_root hz hn
    have h₁ := Int.mul_le_mul_of_nonneg_left (h n u v hn hu hv hyl hzl)
      (Int.le_of_lt (Int.mul_pos ha hb))
    have h₂ : a * b * (u + v) ^ 2 ≤ (a + b) * (a * u ^ 2 + b * v ^ 2) := by
      have sq := sq_nonneg (a * u - b * v)
      have id : (a + b) * (a * u ^ 2 + b * v ^ 2) - a * b * (u + v) ^ 2 =
          (a * u - b * v) ^ 2 := by grind
      omega
    have h₃ := Int.mul_le_mul_of_nonneg_left
      (Int.add_le_add (Int.mul_le_mul_of_nonneg_left hyu (Int.le_of_lt ha))
        (Int.mul_le_mul_of_nonneg_left hzu (Int.le_of_lt hb))) (show 0 ≤ a + b by omega)
    have approx : n * (n * (a * b * x)) ≤
        n * (n * ((a + b) * (a * y + b * z)) + err) := by
      calc
        _ = a * b * (n ^ 2 * x) := by grind
        _ ≤ a * b * (u + v) ^ 2 := h₁
        _ ≤ (a + b) * (a * u ^ 2 + b * v ^ 2) := h₂
        _ ≤ (a + b) * (a * (n ^ 2 * y + n * (2 * y + 3)) +
            b * (n ^ 2 * z + n * (2 * z + 3))) := h₃
        _ = _ := by unfold err; grind
    have hcancel := Int.le_of_mul_le_mul_left approx hn
    apply Int.le_of_not_gt
    intro hbad
    have gap := Int.mul_le_mul_of_nonneg_left
      (show (a + b) * (a * y + b * z) + 1 ≤ a * b * x by omega) (Int.le_of_lt hn)
    rw [Int.mul_add, Int.mul_one] at gap
    have ng : n = err + 1 := rfl
    omega

end TileOp.Radial
