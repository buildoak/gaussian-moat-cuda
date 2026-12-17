import TileOp.Sieve

/-!
# Gaussian primes, §1.1

The Gaussian integers are represented by the integer pairs of the lattice.
We start from multiplication and divisibility. Euclidean division gives the
equivalence of prime and irreducible elements. For the axis case we use the
elementary congruence lemmas `Sieve.split_root` and `Sieve.inert_rule`.
-/

namespace TileOp.GaussianInt

open Radial

/-- The product of a + bi and c + di. -/
def mul (x y : Point) : Point :=
  (x.1 * y.1 - x.2 * y.2, x.1 * y.2 + x.2 * y.1)

def add (x y : Point) : Point := (x.1 + y.1, x.2 + y.2)
def sub (x y : Point) : Point := (x.1 - y.1, x.2 - y.2)
def conj (x : Point) : Point := (x.1, -x.2)

local infixl:70 " ⋆ " => mul
local infixl:65 " ⊞ " => add
local infixl:65 " ⊟ " => sub

def Divides (z w : Point) : Prop := ∃ t, w = z ⋆ t

def IsUnit (z : Point) : Prop := Divides z (1, 0)

/-- A prime element divides one of the factors of every product it divides. -/
def Prime (z : Point) : Prop :=
  z ≠ (0, 0) ∧ ¬IsUnit z ∧
    ∀ x y, Divides z (x ⋆ y) → Divides z x ∨ Divides z y

/-- Every factorisation of an irreducible element has a unit factor. -/
def Irreducible (z : Point) : Prop :=
  z ≠ (0, 0) ∧ ¬IsUnit z ∧ ∀ x y, z = x ⋆ y → IsUnit x ∨ IsUnit y

variable {x y z : Point}

theorem normSq_mul (x y : Point) :
    normSq (x ⋆ y) = normSq x * normSq y := by
  unfold mul normSq
  dsimp
  grind

private theorem mul_comm (x y : Point) : x ⋆ y = y ⋆ x := by
  apply Prod.ext <;> dsimp [mul] <;> grind

private theorem mul_assoc (x y z : Point) : x ⋆ y ⋆ z = x ⋆ (y ⋆ z) := by
  apply Prod.ext <;> dsimp [mul] <;> grind

private theorem mul_one (x : Point) : x ⋆ (1, 0) = x := by simp [mul]

theorem mul_conj (x : Point) : x ⋆ conj x = (normSq x, 0) := by
  apply Prod.ext <;> dsimp [mul, conj, normSq] <;> grind

private theorem sq_pos {t : Int} (ht : t ≠ 0) : 0 < t ^ 2 := by
  have hn := Int.mul_ne_zero ht ht
  have hsq : t ^ 2 = t * t := by grind
  have := sq_nonneg t
  omega

private theorem normSq_pos (hx : x ≠ (0, 0)) : 0 < normSq x := by
  have := sq_nonneg x.1
  have := sq_nonneg x.2
  unfold normSq
  by_cases ha : x.1 = 0
  · have := sq_pos (t := x.2) (fun hb => hx (Prod.ext ha hb))
    omega
  · have := sq_pos ha
    omega

theorem isUnit_iff (z : Point) : IsUnit z ↔ normSq z = 1 := by
  constructor
  · rintro ⟨t, ht⟩
    have h := congrArg normSq ht
    rw [normSq_mul, show normSq (1, 0) = 1 by decide] at h
    have := Int.le_of_dvd (show (0 : Int) < 1 by decide)
      (show normSq z ∣ 1 from ⟨_, h⟩)
    have := normSq_nonneg z
    by_cases hz : normSq z = 0
    · simp [hz] at h
    · omega
  · intro h
    exact ⟨conj z, by rw [mul_conj, h]⟩

private theorem normSq_gt_one (hz : z ≠ (0, 0)) (hu : ¬IsUnit z) :
    1 < normSq z := by
  rw [isUnit_iff] at hu
  have := normSq_pos hz
  omega

private theorem unit_of_self_mul (hz : z ≠ (0, 0)) (h : z = z ⋆ x) : IsUnit x := by
  have hn := congrArg normSq h
  rw [normSq_mul] at hn
  rw [isUnit_iff]
  exact Int.eq_of_mul_eq_mul_left (Int.ne_of_gt (normSq_pos hz)) (by rw [Int.mul_one, ← hn])

private theorem divides_refl (z : Point) : Divides z z :=
  ⟨(1, 0), (mul_one _).symm⟩

private theorem divides_trans (h : Divides x y) (g : Divides y z) : Divides x z := by
  obtain ⟨a, ha⟩ := h
  obtain ⟨b, hb⟩ := g
  exact ⟨a ⋆ b, by rw [hb, ha, mul_assoc]⟩

private theorem divides_mul (h : Divides z x) (y : Point) : Divides z (x ⋆ y) :=
  divides_trans h ⟨y, rfl⟩

private theorem divides_add (hx : Divides z x) (hy : Divides z y) : Divides z (x ⊞ y) := by
  obtain ⟨a, ha⟩ := hx
  obtain ⟨b, hb⟩ := hy
  refine ⟨a ⊞ b, ?_⟩
  rw [ha, hb]
  apply Prod.ext <;> dsimp [mul, add] <;> grind

/-- In any factorisation of a prime, the prime divides one factor.
    The other factor must then divide a unit. -/
theorem Prime.irreducible (h : Prime z) : Irreducible z := by
  refine ⟨h.1, h.2.1, ?_⟩
  intro x y he
  rcases h.2.2 x y (he ▸ divides_refl z) with ⟨t, ht⟩ | ⟨t, ht⟩
  · have hu := unit_of_self_mul h.1 (x := t ⋆ y) (by rw [← mul_assoc, ← ht, ← he])
    exact .inr (divides_trans (show Divides y (t ⋆ y) from ⟨t, mul_comm _ _⟩) hu)
  · have hu := unit_of_self_mul h.1 (x := t ⋆ x)
      (by rw [← mul_assoc, ← ht, mul_comm, ← he])
    exact .inl (divides_trans (show Divides x (t ⋆ x) from ⟨t, mul_comm _ _⟩) hu)

/-! ## Euclidean division and Bézout's identity -/

/-- Rounding x/n to a nearest integer leaves an error of at most 1/2. -/
private theorem nearest (x n : Int) (h : 0 < n) :
    ∃ q : Int, 4 * (x - n * q) ^ 2 ≤ n ^ 2 := by
  let t := x + n / 2
  let q := t / n
  have eq : t % n + n * q = x + n / 2 := Int.emod_add_ediv t n
  have := Int.emod_nonneg t (Int.ne_of_gt h)
  have := Int.emod_lt_of_pos t h
  have bound : -n ≤ 2 * (x - n * q) ∧ 2 * (x - n * q) ≤ n := by omega
  refine ⟨q, ?_⟩
  rw [show 4 * (x - n * q) ^ 2 = (2 * (x - n * q)) ^ 2 by grind]
  exact sq_le_of_abs_bound bound

/-- Round the two coordinates of x · conj(z) / N(z) separately.
    The squared length of the remainder is at most N(z)/2. -/
theorem division (x z : Point) (hz : z ≠ (0, 0)) :
    ∃ q, 2 * normSq (x ⊟ z ⋆ q) ≤ normSq z := by
  have hpos := normSq_pos hz
  obtain ⟨a, ha⟩ := nearest (x ⋆ conj z).1 (normSq z) hpos
  obtain ⟨b, hb⟩ := nearest (x ⋆ conj z).2 (normSq z) hpos
  let q : Point := (a, b)
  have eq : (x ⊟ z ⋆ q) ⋆ conj z =
      ((x ⋆ conj z).1 - normSq z * a, (x ⋆ conj z).2 - normSq z * b) := by
    apply Prod.ext <;> dsimp [mul, sub, conj, normSq, q] <;> grind
  have hn : normSq (conj z) = normSq z := by
    dsimp [conj, normSq]
    grind
  have h := congrArg normSq eq
  rw [normSq_mul, hn] at h
  have square : normSq z ^ 2 = normSq z * normSq z := by grind
  refine ⟨q, Int.le_of_mul_le_mul_right ?_ hpos⟩
  rw [Int.mul_assoc, h, ← square]
  change 2 * (((x ⋆ conj z).1 - normSq z * a) ^ 2 +
    ((x ⋆ conj z).2 - normSq z * b) ^ 2) ≤ normSq z ^ 2
  omega

/-- Divide y by x and recurse on the remainder and x. A common divisor
    expressed as a linear combination is a greatest common divisor. -/
theorem bezout (x y : Point) :
    ∃ d u v, Divides d x ∧ Divides d y ∧ d = x ⋆ u ⊞ y ⋆ v := by
  generalize hn : (normSq x).toNat = n
  induction n using Nat.strongRecOn generalizing x y with
  | ind n ih =>
    by_cases hx : x = (0, 0)
    · subst x
      exact ⟨y, (0, 0), (1, 0), ⟨(0, 0), by simp [mul]⟩, divides_refl y, by simp [mul, add]⟩
    obtain ⟨q, hq⟩ := division y x hx
    have small : (normSq (y ⊟ x ⋆ q)).toNat < n := by
      have := normSq_pos hx
      omega
    obtain ⟨d, u, v, hr, hd, he⟩ := ih _ small (y ⊟ x ⋆ q) x rfl
    refine ⟨d, v ⊟ q ⋆ u, u, hd, ?_, ?_⟩
    · have h := divides_add hr (divides_mul hd q)
      rw [show y ⊟ x ⋆ q ⊞ x ⋆ q = y by
        apply Prod.ext <;> dsimp [add, sub] <;> omega] at h
      exact h
    · rw [he]
      apply Prod.ext <;> dsimp [add, sub, mul] <;> grind

/-- If z is irreducible and does not divide x, the common divisor from
    Bézout's identity is a unit. -/
private theorem coprime (hz : Irreducible z) (hx : ¬Divides z x) :
    ∃ u v, (1, 0) = z ⋆ u ⊞ x ⋆ v := by
  obtain ⟨d, u, v, ⟨a, ha⟩, hd, he⟩ := bezout z x
  have hu : IsUnit d := by
    rcases hz.2.2 d a ha with h | ⟨b, hb⟩
    · exact h
    · have h : Divides z d := ⟨b, by rw [ha, mul_assoc, ← hb, mul_one]⟩
      exact False.elim (hx (divides_trans h hd))
  obtain ⟨w, hw⟩ := hu
  refine ⟨u ⋆ w, v ⋆ w, ?_⟩
  rw [hw, he]
  apply Prod.ext <;> dsimp [mul, add] <;> grind

theorem Irreducible.prime (h : Irreducible z) : Prime z := by
  refine ⟨h.1, h.2.1, ?_⟩
  intro x y hxy
  by_cases hx : Divides z x
  · exact .inl hx
  obtain ⟨u, v, he⟩ := coprime h hx
  have hy : y = z ⋆ (u ⋆ y) ⊞ x ⋆ y ⋆ v := by
    calc
      y = y ⋆ (1, 0) := (mul_one _).symm
      _ = y ⋆ (z ⋆ u ⊞ x ⋆ v) := congrArg (mul y) he
      _ = _ := by apply Prod.ext <;> dsimp [mul, add] <;> grind
  exact .inr (hy.symm ▸ divides_add (show Divides z (z ⋆ (u ⋆ y)) from ⟨_, rfl⟩)
    (divides_mul hxy v))

theorem prime_iff_irreducible (z : Point) : Prime z ↔ Irreducible z :=
  ⟨Prime.irreducible, Irreducible.prime⟩

/-! ## Ordinary primes and the norm -/

/-- If z divides a positive scalar, factor that scalar until one of its
    ordinary prime factors is divisible by z. -/
private theorem prime_factor (hz : Prime z) (n : Nat) (hn : 2 ≤ n)
    (hd : Divides z (n, 0)) : ∃ p : Nat, IsPrime p ∧ Divides z (p, 0) := by
  induction n using Nat.strongRecOn with
  | ind n ih =>
    by_cases hp : IsPrime n
    · exact ⟨n, hp, hd⟩
    have factor : ∃ d, d ∣ n ∧ d ≠ 1 ∧ d ≠ n := by
      apply Classical.byContradiction
      intro hf
      apply hp
      refine ⟨hn, fun d h => ?_⟩
      by_cases hd : d = 1
      · exact .inl hd
      exact .inr (Classical.byContradiction (fun hdn => hf ⟨d, h, hd, hdn⟩))
    obtain ⟨d, ⟨q, he⟩, hd1, hdn⟩ := factor
    have dlt := Nat.le_of_dvd (show 0 < n by omega) (show d ∣ n from ⟨q, he⟩)
    have h2 : 2 ≤ d := by
      by_cases d0 : d = 0
      · simp [d0] at he
        omega
      · omega
    have q2 : 2 ≤ q := by
      by_cases q0 : q = 0
      · simp [q0] at he
        omega
      by_cases q1 : q = 1
      · simp [q1] at he
        omega
      omega
    have := Nat.mul_le_mul_right q h2
    have eq : ((n : Int), (0 : Int)) = (d, 0) ⋆ (q, 0) := by simp [mul, he]
    rw [eq] at hd
    rcases hz.2.2 _ _ hd with h | h
    · exact ih d (by omega) h2 h
    · exact ih q (by omega) q2 h

/-- Apply the preceding descent to the particular multiple z · conj(z). -/
theorem Prime.divides_scalar (hz : Prime z) :
    ∃ p : Nat, IsPrime p ∧ Divides z (p, 0) := by
  have := normSq_gt_one hz.1 hz.2.1
  refine prime_factor hz (normSq z).toNat (by omega) ⟨conj z, ?_⟩
  rw [mul_conj, Int.toNat_of_nonneg (normSq_nonneg z)]

/-- If the norm is prime, multiplicativity forces one factor to have norm 1. -/
theorem prime_of_prime_norm (h : IsPrime (normSq z).toNat) : Prime z := by
  apply Irreducible.prime
  have h2 := h.1
  refine ⟨?_, ?_, ?_⟩
  · rintro rfl
    exact absurd h2 (by decide)
  · rw [isUnit_iff]
    omega
  · intro x y he
    have eq : (normSq z).toNat = (normSq x).toNat * (normSq y).toNat := by
      rw [he, normSq_mul, Int.toNat_mul (normSq_nonneg x) (normSq_nonneg y)]
    rw [isUnit_iff, isUnit_iff]
    rcases h.2 (normSq x).toNat ⟨_, eq⟩ with hx | hx
    · exact .inl (by omega)
    · have hy : (normSq y).toNat = 1 :=
        Nat.eq_of_mul_eq_mul_left (show 0 < (normSq x).toNat by omega)
          (by rw [← eq, Nat.mul_one, hx])
      exact .inr (by omega)

/-- Every non-unit factor of p² with non-unit cofactor is p. -/
theorem prime_square_factor {a b p : Nat} (hp : IsPrime p)
    (ha : 1 < a) (hb : 1 < b) (he : a * b = p * p) : a = p := by
  have pos := hp.1
  have part {m n : Nat} (hn : 1 < n) (e : m * n = p * p) (h : p ∣ m) : n = p := by
    obtain ⟨k, hk⟩ := h
    rw [hk, Nat.mul_assoc] at e
    have hh := Nat.eq_of_mul_eq_mul_left (show 0 < p by omega) e
    have := hp.2 n ⟨k, by rw [Nat.mul_comm, hh]⟩
    omega
  have h : (p : Int) ∣ (a : Int) * b := by
    rw [← Int.natCast_mul, he, Int.natCast_mul]
    exact Int.dvd_mul_right _ _
  rw [Sieve.prime_dvd_mul hp, Int.ofNat_dvd, Int.ofNat_dvd] at h
  rcases h with h | h
  · rw [part hb he h] at he
    exact Nat.eq_of_mul_eq_mul_right (by omega) he
  · exact part ha (by rw [Nat.mul_comm, he]) h

private theorem unit_on_axis (hx : IsUnit x) : x.1 = 0 ∨ x.2 = 0 := by
  rw [isUnit_iff] at hx
  unfold normSq at hx
  by_cases ha : x.1 = 0
  · exact .inl ha
  by_cases hb : x.2 = 0
  · exact .inr hb
  have := sq_pos ha
  have := sq_pos hb
  omega

/-- An off-axis prime z divides an ordinary prime p. Neither factor in
    p = z · w can be a unit, so N(z) and N(w) must each equal p. -/
theorem off_axis (ha : z.1 ≠ 0) (hb : z.2 ≠ 0) :
    Prime z ↔ IsPrime (normSq z).toNat := by
  refine ⟨?_, prime_of_prime_norm⟩
  intro hz
  obtain ⟨p, hp, w, he⟩ := hz.divides_scalar
  have pos := hp.1
  have wn : w ≠ (0, 0) := by
    rintro rfl
    simp [mul] at he
    omega
  have wu : ¬IsUnit w := by
    intro hw
    have h : 0 = z.1 * w.2 + z.2 * w.1 := congrArg Prod.snd he
    rcases unit_on_axis hw with h1 | h2
    · have h2 : w.2 ≠ 0 := fun h2 => wn (Prod.ext h1 h2)
      simp [h1] at h
      exact Int.mul_ne_zero ha h2 h.symm
    · have h1 : w.1 ≠ 0 := fun h1 => wn (Prod.ext h1 h2)
      simp [h2] at h
      exact Int.mul_ne_zero hb h1 h.symm
  have eq : (normSq z).toNat * (normSq w).toNat = p * p := by
    rw [← Int.toNat_mul (normSq_nonneg z) (normSq_nonneg w), ← normSq_mul, ← he]
    have id : normSq (p, 0) = ((p * p : Nat) : Int) := by
      rw [Int.natCast_mul]
      dsimp [normSq]
      grind
    rw [id, Int.toNat_natCast]
  have := normSq_gt_one hz.1 hz.2.1
  have := normSq_gt_one wn wu
  rwa [prime_square_factor hp (by omega) (by omega) eq]

/-! ## Points on an axis -/

/-- This covers p, −p, ip and −ip without assuming p prime. -/
def Axis (z : Point) (p : Nat) : Prop :=
  (z.2 = 0 ∧ z.1.natAbs = p) ∨ (z.1 = 0 ∧ z.2.natAbs = p)

variable {p : Nat}

theorem Axis.divides_iff (hz : Axis z p) (w : Point) :
    Divides z w ↔ (p : Int) ∣ w.1 ∧ (p : Int) ∣ w.2 := by
  rcases hz with ⟨h, rfl⟩ | ⟨h, rfl⟩
  · rw [Int.natAbs_dvd, Int.natAbs_dvd]
    constructor
    · rintro ⟨t, rfl⟩
      exact ⟨⟨t.1, by simp [mul, h]⟩, ⟨t.2, by simp [mul, h]⟩⟩
    · rintro ⟨⟨a, ha⟩, ⟨b, hb⟩⟩
      exact ⟨(a, b), Prod.ext (by simpa [mul, h] using ha) (by simpa [mul, h] using hb)⟩
  · rw [Int.natAbs_dvd, Int.natAbs_dvd]
    constructor
    · rintro ⟨t, rfl⟩
      exact ⟨⟨-t.2, by simp [mul, h, Int.mul_neg]⟩, ⟨t.1, by simp [mul, h]⟩⟩
    · rintro ⟨⟨a, ha⟩, ⟨b, hb⟩⟩
      exact ⟨(b, -a), Prod.ext (by simpa [mul, h, Int.mul_neg] using ha)
        (by simpa [mul, h] using hb)⟩

private theorem axis_norm (hz : Axis z p) : normSq z = (p : Int) ^ 2 := by
  rcases hz with ⟨h, rfl⟩ | ⟨h, rfl⟩ <;> rw [Int.natAbs_pow_two] <;> simp [normSq, h]

/-- If p divides r² + 1, the two factors r+i and r−i rule out the
    prime property for any associate of p. This includes p = 2. -/
private theorem no_root (ha : Axis z p) (hz : Prime z) (r : Int) :
    ¬ (p : Int) ∣ r ^ 2 + 1 := by
  intro hd
  have nu : ¬ (p : Int) ∣ 1 := fun h =>
    hz.2.1 ((ha.divides_iff (1, 0)).mpr ⟨h, Int.dvd_zero _⟩)
  have equation : (r, 1) ⋆ (r, -1) = (r ^ 2 + 1, 0) := by
    apply Prod.ext <;> dsimp [mul] <;> grind
  have hm : Divides z ((r, 1) ⋆ (r, -1)) := by
    rw [equation, ha.divides_iff]
    exact ⟨hd, Int.dvd_zero _⟩
  rcases hz.2.2 _ _ hm with h | h
  · exact nu ((ha.divides_iff _).mp h).2
  · exact nu (Int.dvd_neg.mp ((ha.divides_iff _).mp h).2)

/-- For an inert prime, divisibility by the axis point is equivalent to
    divisibility of the norm by the ordinary prime. -/
theorem Axis.inert (ha : Axis z p) (hp : IsPrime p) (h3 : p % 4 = 3) (w : Point) :
    Divides z w ↔ (p : Int) ∣ normSq w := by
  rw [ha.divides_iff, normSq, Sieve.inert_rule hp h3]

/-- An axis point is prime precisely when its distance to zero is an
    ordinary prime congruent to 3 modulo 4. -/
theorem on_axis (ha : Axis z p) : Prime z ↔ IsPrime p ∧ p % 4 = 3 := by
  constructor
  · intro hz
    obtain ⟨q, hq, hd⟩ := hz.divides_scalar
    have d : p ∣ q := Int.ofNat_dvd.mp ((ha.divides_iff _).mp hd).1
    have hp : IsPrime p := by
      rcases hq.2 p d with rfl | rfl
      · exact False.elim (hz.2.1 ((ha.divides_iff _).mpr (by simp)))
      · exact hq
    refine ⟨hp, ?_⟩
    by_cases he : p % 2 = 0
    · have := hp.2 2 (Nat.dvd_of_mod_eq_zero he)
      have h2 : p = 2 := by omega
      exact False.elim (no_root ha hz 1 (by rw [h2]; decide))
    by_cases h1 : p % 4 = 1
    · obtain ⟨r, _, _, hr⟩ := Sieve.split_root hp h1
      exact False.elim (no_root ha hz r hr)
    omega
  · rintro ⟨hp, h3⟩
    have h2 := hp.1
    have hsq := sq_strict (x := 1) (y := (p : Int)) (by decide) (by omega)
    rw [← axis_norm ha] at hsq
    refine ⟨?_, ?_, ?_⟩
    · rintro rfl
      exact absurd hsq (by decide)
    · rw [isUnit_iff]
      omega
    · intro x y
      rw [ha.inert hp h3, ha.inert hp h3, ha.inert hp h3, normSq_mul,
        Sieve.prime_dvd_mul hp]
      exact id

/-- The exact predicate used in the graph agrees everywhere with Gaussian
    primality defined by divisibility. -/
theorem gprime_iff_prime (z : Point) : GPrime z ↔ Prime z := by
  unfold GPrime Gaussian
  by_cases h1 : z.1 = 0
  · rw [on_axis (show Axis z z.2.natAbs from .inr ⟨h1, rfl⟩)]
    simp [h1, IsPrime]
  by_cases h2 : z.2 = 0
  · rw [on_axis (show Axis z z.1.natAbs from .inl ⟨h2, rfl⟩)]
    simp [h1, h2]
  rw [off_axis h1 h2]
  simp [h1, h2]

theorem gprime_iff_irreducible (z : Point) : GPrime z ↔ Irreducible z :=
  (gprime_iff_prime z).trans (prime_iff_irreducible z)

/-- Rewrite the vertex predicate in an arbitrary graph or shell theorem. -/
theorem gprime_eq_prime : GPrime = Prime :=
  funext fun z => propext (gprime_iff_prime z)

/-- The sieve theorem with the prime-element definition of the vertices.
    Its input and ordinary-primality hypotheses are unchanged. -/
theorem sieve_tile {ri ro S C : Nat} {w : Point} {f : Nat → Int} {test : Nat → Prop}
    (t : Grid.Job ri ro S) (hs : Sieve.Supported ro S C)
    (hr : 100 ≤ ri) (hf : Sieve.ValidRoots f) (ht : Sieve.CorrectOnDomain test) :
    Sieve.SignedHalo t C w ∧ Sieve.Accepted f test ri ro w ↔
      Grid.Halo S C t.col t.row w.1.toNat w.2.toNat ∧ Ring (Oct Prime) ri ro w := by
  rw [← gprime_eq_prime]
  exact Sieve.tile_iff t hs hr hf ht

end TileOp.GaussianInt
