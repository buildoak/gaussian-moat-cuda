import TileOp.Radial

/-!
# The canonical octant

Lemma 4.12 folds the whole plane by absolute values and a two-coordinate sort.
We use the classification in §1.1 as the vertex predicate. The argument works
for any test for ordinary primes, and requires no lower bound on the radius.
-/

namespace TileOp.Radial

def IsPrime (n : Nat) : Prop := 2 ≤ n ∧ ∀ d : Nat, d ∣ n → d = 1 ∨ d = n

/-- The classification in §1.1, including axis primes. -/
def Gaussian (prime : Nat → Prop) (p : Point) : Prop :=
  (p.1 ≠ 0 ∧ p.2 ≠ 0 ∧ prime (normSq p).toNat) ∨
  (p.1 = 0 ∧ prime p.2.natAbs ∧ p.2.natAbs % 4 = 3) ∨
  (p.2 = 0 ∧ prime p.1.natAbs ∧ p.1.natAbs % 4 = 3)

def GPrime : Point → Prop := Gaussian IsPrime

private def absPair (p : Point) : Point := (p.1.natAbs, p.2.natAbs)

private def sortPair (p : Point) : Point := (min p.1 p.2, max p.1 p.2)

def fold (p : Point) : Point := sortPair (absPair p)

theorem fold_formula (p : Point) :
    fold p = (min (p.1.natAbs : Int) (p.2.natAbs : Int),
      max (p.1.natAbs : Int) (p.2.natAbs : Int)) := rfl

theorem fold_octant (p : Point) : 0 ≤ (fold p).1 ∧ (fold p).1 ≤ (fold p).2 := by
  rw [fold_formula]
  dsimp
  omega

private theorem sq_natAbs (x : Int) : (x.natAbs : Int) ^ 2 = x ^ 2 := by
  rcases Int.natAbs_eq x with h | h <;> grind

private theorem normSq_absPair (p : Point) : normSq (absPair p) = normSq p := by
  unfold normSq absPair
  dsimp
  rw [sq_natAbs, sq_natAbs]

private theorem normSq_sortPair (p : Point) : normSq (sortPair p) = normSq p := by
  unfold sortPair normSq
  dsimp
  rw [Int.min_def, Int.max_def]
  split <;> grind

theorem normSq_fold (p : Point) : normSq (fold p) = normSq p := by
  unfold fold
  rw [normSq_sortPair, normSq_absPair]

private theorem gaussian_absPair (prime : Nat → Prop) (p : Point) :
    Gaussian prime (absPair p) ↔ Gaussian prime p := by
  unfold Gaussian
  rw [normSq_absPair]
  simp [absPair, Int.natAbs_eq_zero]

private theorem gaussian_sortPair (prime : Nat → Prop) (p : Point) :
    Gaussian prime (sortPair p) ↔ Gaussian prime p := by
  unfold Gaussian
  rw [normSq_sortPair]
  unfold sortPair
  dsimp
  rw [Int.min_def, Int.max_def]
  split <;> grind

theorem gaussian_fold (prime : Nat → Prop) (p : Point) :
    Gaussian prime (fold p) ↔ Gaussian prime p := by
  unfold fold
  rw [gaussian_sortPair, gaussian_absPair]

theorem gprime_fold (p : Point) : GPrime (fold p) ↔ GPrime p :=
  gaussian_fold IsPrime p

private theorem abs_contraction (x y : Int) :
    ((x.natAbs : Int) - (y.natAbs : Int)) ^ 2 ≤ (x - y) ^ 2 := by
  rw [← sq_natAbs (x - y)]
  exact sq_le_of_abs_bound (by omega)

private theorem absPair_contraction (p q : Point) :
    distSq (absPair p) (absPair q) ≤ distSq p q :=
  Int.add_le_add (abs_contraction _ _) (abs_contraction _ _)

/-- Sorting the coordinates in the same order minimizes the pairing cost.
    The difference between the two squared distances factors. -/
private theorem pairing (a b c d : Int) (hab : a ≤ b) (hcd : c ≤ d) :
    (a - c) ^ 2 + (b - d) ^ 2 ≤ (a - d) ^ 2 + (b - c) ^ 2 := by
  have nn := Int.mul_nonneg (Int.sub_nonneg.mpr hab) (Int.sub_nonneg.mpr hcd)
  have id : (a - d) ^ 2 + (b - c) ^ 2 - ((a - c) ^ 2 + (b - d) ^ 2) =
      2 * ((b - a) * (d - c)) := by grind
  omega

private theorem sortPair_contraction (p q : Point) :
    distSq (sortPair p) (sortPair q) ≤ distSq p q := by
  unfold distSq sortPair
  dsimp
  rw [Int.min_def, Int.min_def, Int.max_def, Int.max_def]
  by_cases hp : p.1 ≤ p.2 <;> by_cases hq : q.1 ≤ q.2
  · simp [hp, hq]
  · simp only [hp, hq, if_true, if_false]
    exact pairing _ _ _ _ hp (by omega)
  · simp only [hp, hq, if_true, if_false]
    have h := pairing p.2 p.1 q.1 q.2 (by omega) hq
    omega
  · simp [hp, hq, Int.add_comm]

theorem fold_nonexpansive (p q : Point) : distSq (fold p) (fold q) ≤ distSq p q :=
  Int.le_trans (sortPair_contraction _ _) (absPair_contraction _ _)

variable {P : Point → Prop} {K ri ro : Int} {p q : Point}

theorem fold_ring (h : ∀ p, P p → P (fold p)) (hp : Ring P ri ro p) :
    Ring (Oct P) ri ro (fold p) := by
  refine ⟨⟨h p hp.1, fold_octant p⟩, ?_⟩
  rw [normSq_fold]
  exact hp.2

/-- A folded edge may collapse. In that case it contributes a walk of
    length zero, so no fictitious self-loop has to be put in the graph. -/
theorem fold_step (h : ∀ p, P p → P (fold p)) (he : Edge (Ring P ri ro) K p q) :
    Reach (Edge (Ring (Oct P) ri ro) K) (fold p) (fold q) := by
  by_cases eq : fold p = fold q
  · rw [eq]
    exact .refl
  · exact Reach.single ⟨fold_ring h he.1, fold_ring h he.2.1, eq,
      Int.le_trans (fold_nonexpansive _ _) he.2.2.2⟩

theorem ring_of_octant (hp : Ring (Oct P) ri ro p) : Ring P ri ro p :=
  ⟨hp.1.1, hp.2⟩

/-- Equation (4.9). A folded full-annulus walk supplies one direction.
    The reverse uses only the inclusion of the octant in the full annulus. -/
theorem crosses_iff_octant (h : ∀ p, P p → P (fold p)) :
    Crosses P K ri ro ↔ Crosses (Oct P) K ri ro := by
  constructor
  · rintro ⟨x, y, hx, hy, hw⟩
    refine ⟨fold x, fold y, ⟨fold_ring h hx.1, ?_⟩, ⟨fold_ring h hy.1, ?_⟩,
      hw.map fold (fun _ _ => fold_step h)⟩
    · rw [normSq_fold]
      exact hx.2
    · rw [normSq_fold]
      exact hy.2
  · rintro ⟨x, y, hx, hy, hw⟩
    refine ⟨x, y, ⟨ring_of_octant hx.1, hx.2⟩, ⟨ring_of_octant hy.1, hy.2⟩, ?_⟩
    exact hw.mono fun _ _ he =>
      ⟨ring_of_octant he.1, ring_of_octant he.2.1, he.2.2⟩

theorem gaussian_crosses_iff_octant (K ri ro : Int) :
    Crosses GPrime K ri ro ↔ Crosses (Oct GPrime) K ri ro :=
  crosses_iff_octant fun p => (gprime_fold p).mpr

theorem prime_by_divisors {n : Nat} (hn : 2 ≤ n)
    (check : ∀ d : Fin n, d.val ∣ n → d.val = 1) : IsPrime n := by
  refine ⟨hn, ?_⟩
  intro d hd
  by_cases h : d = n
  · exact Or.inr h
  · exact Or.inl (check ⟨d, Nat.lt_of_le_of_ne (Nat.le_of_dvd (by omega) hd) h⟩ hd)

theorem prime_one_add_i : GPrime (1, 1) :=
  Or.inl ⟨by decide, by decide, prime_by_divisors (n := 2) (by decide) (by decide)⟩

theorem prime_one_add_two_i : GPrime (1, 2) :=
  Or.inl ⟨by decide, by decide, prime_by_divisors (n := 5) (by decide) (by decide)⟩

theorem prime_three_i : GPrime (0, 3) :=
  Or.inr (Or.inl ⟨rfl, prime_by_divisors (n := 3) (by decide) (by decide), by decide⟩)

private theorem axis_norm {x : Int} (h : IsPrime x.natAbs) : 2 ≤ x ^ 2 := by
  have hmin : 2 ≤ x.natAbs := h.1
  have hsq := sq_mono (x := 2) (y := (x.natAbs : Int)) (by decide) (by omega)
  rw [sq_natAbs] at hsq
  omega

theorem prime_norm_lower (hp : GPrime p) : 2 ≤ normSq p := by
  rcases hp with h | h | h
  · have hmin : 2 ≤ (normSq p).toNat := h.2.2.1
    omega
  · have hmin := axis_norm h.2.1
    have h₁ := sq_nonneg p.1
    unfold normSq
    omega
  · have hmin := axis_norm h.2.1
    have h₂ := sq_nonneg p.2
    unfold normSq
    omega

theorem prime_nonzero (hp : GPrime p) : p ≠ (0, 0) := by
  intro he
  rw [he] at hp
  exact (by decide : ¬ 2 ≤ normSq (0, 0)) (prime_norm_lower hp)

/-- Appendix E.1. The small-radius exception occurs on an actual axis
    prime, even with disjoint collars of thickness six. -/
theorem small_radius_prime :
    Inner (Oct GPrime) 36 1 16 (0, 3) ∧
    ¬ (normSq (0, 3) - 1 ^ 2 - 36) ^ 2 ≤ 4 * 1 ^ 2 * 36 := by
  have hoct : Oct GPrime (0, 3) := ⟨prime_three_i, by decide, by decide⟩
  exact ⟨⟨⟨hoct, by decide, by decide⟩, small_radius.1⟩, small_radius.2⟩

end TileOp.Radial
