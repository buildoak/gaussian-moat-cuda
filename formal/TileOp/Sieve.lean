import TileOp.Boundary

/-!
# The arithmetic sieve in §3.2.1 and Appendix E.1

The vertex convention is §1.1's classification, `Radial.GPrime`. We derive
the residue rules from ordinary primality, including the existence of a
square root of −1 in the split case. Coordinates can be negative before
clipping. The axis needs its own rule even at large inner radii.
-/

namespace TileOp.Sieve

open Radial

variable {p : Nat} {a b x y z : Int}

/-! ## Arithmetic modulo an ordinary prime -/

private theorem bezout (m n : Nat) :
    ∃ u v : Int, (m.gcd n : Int) = u * m + v * n := by
  induction m using Nat.strongRecOn generalizing n with
  | ind m ih =>
    by_cases hm : m = 0
    · exact ⟨0, 1, by simp [hm]⟩
    obtain ⟨u, v, huv⟩ := ih (n % m) (Nat.mod_lt _ (by omega)) m
    refine ⟨v - u * (n / m : Nat), u, ?_⟩
    rw [Nat.gcd_rec, huv]
    have rem := congrArg (fun t : Nat => (t : Int)) (Nat.mod_add_div n m)
    simp only [Int.natCast_add, Int.natCast_mul] at rem
    grind

/-- A nonzero residue has an inverse. -/
theorem inverse (hp : IsPrime p) (hx : ¬ (p : Int) ∣ x) :
    ∃ u : Int, (p : Int) ∣ x * u - 1 := by
  have hg : p.gcd x.natAbs = 1 := by
    rcases hp.2 _ (Nat.gcd_dvd_left p x.natAbs) with h | h
    · exact h
    · have d := Nat.gcd_dvd_right p x.natAbs
      rw [h] at d
      exact False.elim (hx (Int.dvd_natAbs.mp (Int.ofNat_dvd.mpr d)))
  obtain ⟨u, v, h⟩ := bezout p x.natAbs
  rw [hg, Int.natCast_one] at h
  rcases Int.natAbs_eq x with hx' | hx'
  · exact ⟨v, -u, by grind⟩
  · exact ⟨-v, -u, by grind⟩

private theorem times {m u : Int} (h : m ∣ u) (v : Int) : m ∣ u * v :=
  Int.dvd_trans h (Int.dvd_mul_right _ _)

theorem prime_dvd_mul (hp : IsPrime p) :
    (p : Int) ∣ x * y ↔ (p : Int) ∣ x ∨ (p : Int) ∣ y := by
  constructor
  · intro h
    by_cases hx : (p : Int) ∣ x
    · exact .inl hx
    obtain ⟨u, hu⟩ := inverse hp hx
    have eq : x * y * u - (x * u - 1) * y = y := by grind
    exact .inr (eq ▸ Int.dvd_sub (times h u) (times hu y))
  · rintro (hx | hy)
    · exact times hx y
    · rw [Int.mul_comm]
      exact times hy x

private theorem difference (hp : IsPrime p) :
    (p : Int) ∣ x ^ 2 - y ^ 2 ↔ (p : Int) ∣ x - y ∨ (p : Int) ∣ x + y := by
  rw [show x ^ 2 - y ^ 2 = (x - y) * (x + y) by grind, prime_dvd_mul hp]

private theorem prime_dvd_square (hp : IsPrime p) :
    (p : Int) ∣ x ^ 2 ↔ (p : Int) ∣ x := by
  rw [show x ^ 2 = x * x by grind, prime_dvd_mul hp, or_self]

private theorem vanish {t : Int} (h : (p : Int) ∣ t)
    (lb : -(p : Int) < t) (ub : t < p) : t = 0 :=
  Int.eq_zero_of_dvd_of_natAbs_lt_natAbs h (by omega)

/-! ## Pairing nonzero residues up to sign

Choose the representative x with 0 < 2x < p. On a finite set of odd
size, a symmetric relation giving every member exactly one partner has
a fixed point. We use this fact twice, with two different relations.
-/

private theorem even_if_paired {l : List Int} (rel : Int → Int → Prop)
    (sym : ∀ x y, rel x y → rel y x) (nd : l.Nodup)
    (total : ∀ x, x ∈ l → ∃ y, y ∈ l ∧ rel x y)
    (uniq : ∀ x, x ∈ l → ∀ y, y ∈ l → ∀ z, z ∈ l → rel x y → rel x z → y = z)
    (nf : ∀ x, x ∈ l → ¬ rel x x) : l.length % 2 = 0 := by
  cases l with
  | nil => rfl
  | cons a l =>
    obtain ⟨na, nd⟩ := List.nodup_cons.mp nd
    have ha : a ∈ a :: l := .head _
    obtain ⟨b, hb, ab⟩ := total a ha
    have hb' : b ∈ l := by
      rcases List.mem_cons.mp hb with eq | h
      · subst b
        exact False.elim (nf a ha ab)
      · exact h
    have keep (x : Int) (hx : x ∈ l.erase b) : x ∈ a :: l :=
      .tail _ (List.mem_of_mem_erase hx)
    have pairs (x : Int) (hx : x ∈ l.erase b) : ∃ y, y ∈ l.erase b ∧ rel x y := by
      obtain ⟨y, hy, xy⟩ := total x (keep x hx)
      have ya : y ≠ a := by
        intro eq
        subst y
        have eq := uniq a ha x (keep x hx) b hb (sym _ _ xy) ab
        exact (nd.mem_erase_iff.mp hx).1 eq
      have yb : y ≠ b := by
        intro eq
        subst y
        have eq := uniq b hb x (keep x hx) a ha (sym _ _ xy) (sym _ _ ab)
        exact na (eq ▸ List.mem_of_mem_erase hx)
      exact ⟨y, nd.mem_erase_iff.mpr ⟨yb, (List.mem_cons.mp hy).resolve_left ya⟩, xy⟩
    have ih := even_if_paired rel sym (nd.erase b) pairs
      (fun x hx y hy z hz => uniq x (keep x hx) y (keep y hy) z (keep z hz))
      (fun x hx => nf x (keep x hx))
    rw [List.length_erase_of_mem hb'] at ih
    have := List.length_pos_of_mem hb'
    rw [List.length_cons]
    omega
termination_by l.length
decreasing_by
  subst_vars
  rw [List.length_cons, List.length_erase_of_mem hb']
  omega

private theorem fixed {l : List Int} (rel : Int → Int → Prop)
    (sym : ∀ x y, rel x y → rel y x) (nd : l.Nodup)
    (odd : l.length % 2 = 1)
    (total : ∀ x, x ∈ l → ∃ y, y ∈ l ∧ rel x y)
    (uniq : ∀ x, x ∈ l → ∀ y, y ∈ l → ∀ z, z ∈ l → rel x y → rel x z → y = z) :
    ∃ x, x ∈ l ∧ rel x x := by
  apply Classical.byContradiction
  intro nf
  have := even_if_paired rel sym nd total uniq (fun x hx h => nf ⟨x, hx, h⟩)
  omega

private def reps (p s : Nat) : List Int :=
  (List.range' s (p / 2 + 1 - s)).map Int.ofNat

private theorem reps_nodup (p s : Nat) : (reps p s).Nodup := by
  unfold reps List.Nodup
  rw [List.pairwise_map]
  exact List.Pairwise.imp (fun h eq => h (Int.ofNat_inj.mp eq)) (List.nodup_range' 1)

private theorem mem_reps {s : Nat} (ho : p % 2 = 1) :
    x ∈ reps p s ↔ s ≤ x ∧ 2 * x < p := by
  unfold reps
  simp only [List.mem_map, List.mem_range', Nat.one_mul, Int.ofNat_eq_coe]
  constructor
  · rintro ⟨_, ⟨_, _, _⟩, _⟩
    omega
  · rintro ⟨_, _⟩
    exact ⟨x.toNat, ⟨x.toNat - s, by omega, by omega⟩, by omega⟩

private theorem representative (hp : IsPrime p) (ho : p % 2 = 1) (hx : ¬ (p : Int) ∣ x) :
    ∃ y, y ∈ reps p 1 ∧ (p : Int) ∣ y ^ 2 - x ^ 2 := by
  have pos : 0 < (p : Int) := by have := hp.1; omega
  have h₁ := Int.emod_nonneg x (show (p : Int) ≠ 0 by omega)
  have h₂ := Int.emod_lt_of_pos x pos
  rw [Int.dvd_iff_emod_eq_zero] at hx
  have h : (p : Int) ∣ x - x % p := ⟨x / p, by have := Int.ediv_add_emod x p; omega⟩
  by_cases he : 2 * (x % (p : Int)) < p
  · refine ⟨x % p, (mem_reps ho).mpr (by omega), (difference hp).mpr (.inl ?_)⟩
    rw [show x % (p : Int) - x = -(x - x % p) by omega, Int.dvd_neg]
    exact h
  · refine ⟨(p : Int) - x % p, (mem_reps ho).mpr (by omega), (difference hp).mpr (.inr ?_)⟩
    rw [show (p : Int) - x % p + x = p + (x - x % p) by omega]
    exact Int.dvd_add (Int.dvd_refl _) h

private theorem same_square (hp : IsPrime p)
    (hx : 0 < x ∧ 2 * x < p) (hy : 0 < y ∧ 2 * y < p)
    (h : (p : Int) ∣ x ^ 2 - y ^ 2) : x = y := by
  rcases (difference hp).mp h with d | d
  · have := vanish d (by omega) (by omega)
    omega
  · have := vanish d (by omega) (by omega)
    omega

private theorem nonzero {t : Int} (h : 0 < t ∧ 2 * t < p) : ¬ (p : Int) ∣ t := by
  intro d
  have := vanish d (by omega) (by omega)
  omega

/-- For p ≡ 1 mod 4 the nonzero residues up to sign, with 1 removed,
    have odd cardinality. Pair each with its inverse up to sign. A fixed
    class has x² ≡ ±1, and the +1 possibility was removed. -/
theorem split_root (hp : IsPrime p) (h1 : p % 4 = 1) :
    ∃ r : Int, 0 < r ∧ 2 * r < p ∧ (p : Int) ∣ r ^ 2 + 1 := by
  have h0 := hp.1
  have ho : p % 2 = 1 := by omega
  let rel (x y : Int) := (p : Int) ∣ (x * y) ^ 2 - 1
  have sym (x y : Int) : rel x y → rel y x := by
    unfold rel
    rw [Int.mul_comm]
    exact id
  have total (x : Int) (hx : x ∈ reps p 2) : ∃ y, y ∈ reps p 2 ∧ rel x y := by
    have hx' := (mem_reps ho).mp hx
    have nx : ¬ (p : Int) ∣ x := nonzero (by omega)
    obtain ⟨u, inv⟩ := inverse hp nx
    have nu : ¬ (p : Int) ∣ u := by
      intro hu
      have d := Int.dvd_sub ((prime_dvd_mul (x := x) hp).mpr (Or.inr hu)) inv
      have := vanish d (by omega) (by omega)
      omega
    obtain ⟨y, hy, dy⟩ := representative hp ho nu
    have xy : rel x y := by
      unfold rel
      rw [show (x * y) ^ 2 - 1 =
        (y ^ 2 - u ^ 2) * x ^ 2 + (x * u - 1) * (x * u + 1) by grind]
      exact Int.dvd_add (times dy _) (times inv _)
    have hy' := (mem_reps ho).mp hy
    have y1 : y ≠ 1 := by
      intro eq
      subst y
      have hxx : (p : Int) ∣ x ^ 2 - 1 ^ 2 := by simpa [rel] using xy
      have := same_square hp (by omega) (by omega) hxx
      omega
    exact ⟨y, (mem_reps ho).mpr (by omega), xy⟩
  have uniq (x : Int) (hx : x ∈ reps p 2) (y : Int) (hy : y ∈ reps p 2)
      (z : Int) (hz : z ∈ reps p 2) (xy : rel x y) (xz : rel x z) : y = z := by
    have hx' := (mem_reps ho).mp hx
    have hy' := (mem_reps ho).mp hy
    have hz' := (mem_reps ho).mp hz
    have d : (p : Int) ∣ x ^ 2 * (y ^ 2 - z ^ 2) := by
      rw [show x ^ 2 * (y ^ 2 - z ^ 2) =
        ((x * y) ^ 2 - 1) - ((x * z) ^ 2 - 1) by grind]
      exact Int.dvd_sub xy xz
    rcases (prime_dvd_mul hp).mp d with a | b
    · exact False.elim (nonzero (by omega) ((prime_dvd_square hp).mp a))
    · exact same_square hp (by omega) (by omega) b
  have odd : (reps p 2).length % 2 = 1 := by
    simp only [reps, List.length_map, List.length_range']
    omega
  obtain ⟨x, hx, d⟩ := fixed rel sym (reps_nodup p 2) odd total uniq
  have bounds := (mem_reps ho).mp hx
  have h : (p : Int) ∣ (x ^ 2) ^ 2 - 1 ^ 2 := by
    rw [show x ^ 2 = x * x by grind, show (1 : Int) ^ 2 = 1 by decide]
    exact d
  rcases (difference hp).mp h with a | b
  · have eq : (p : Int) ∣ x ^ 2 - 1 ^ 2 := by simpa using a
    have := same_square hp (by omega) (by omega) eq
    omega
  · exact ⟨x, by omega, by omega, b⟩

/-- For p ≡ 3 mod 4 all nonzero classes up to sign form an odd set.
    A square root of −1 would pair each x with a unique y satisfying
    y² ≡ −x². A fixed point would have 2x² ≡ 0, which is impossible. -/
theorem inert_no_root (hp : IsPrime p) (h3 : p % 4 = 3) (r : Int) :
    ¬ (p : Int) ∣ r ^ 2 + 1 := by
  intro root
  have ho : p % 2 = 1 := by omega
  have nr : ¬ (p : Int) ∣ r := by
    intro hr
    have d := Int.dvd_sub root ((prime_dvd_square hp).mpr hr)
    have := vanish d (by omega) (by omega)
    omega
  let rel (x y : Int) := (p : Int) ∣ x ^ 2 + y ^ 2
  have sym (x y : Int) : rel x y → rel y x := by
    unfold rel
    rw [Int.add_comm]
    exact id
  have total (x : Int) (hx : x ∈ reps p 1) : ∃ y, y ∈ reps p 1 ∧ rel x y := by
    have hx' := (mem_reps ho).mp hx
    have nx : ¬ (p : Int) ∣ x := nonzero (by omega)
    have nonzero_prod : ¬ (p : Int) ∣ x * r :=
      fun d => ((prime_dvd_mul hp).mp d).elim nx nr
    obtain ⟨y, hy, dy⟩ := representative hp ho nonzero_prod
    refine ⟨y, hy, ?_⟩
    unfold rel
    rw [show x ^ 2 + y ^ 2 = (r ^ 2 + 1) * x ^ 2 + (y ^ 2 - (x * r) ^ 2) by grind]
    exact Int.dvd_add (times root _) dy
  have uniq (x : Int) (_ : x ∈ reps p 1) (y : Int) (hy : y ∈ reps p 1)
      (z : Int) (hz : z ∈ reps p 1) (xy : rel x y) (xz : rel x z) : y = z := by
    have hy' := (mem_reps ho).mp hy
    have hz' := (mem_reps ho).mp hz
    apply same_square hp (by omega) (by omega)
    rw [show y ^ 2 - z ^ 2 = (x ^ 2 + y ^ 2) - (x ^ 2 + z ^ 2) by omega]
    exact Int.dvd_sub xy xz
  have odd : (reps p 1).length % 2 = 1 := by
    simp only [reps, List.length_map, List.length_range']
    omega
  obtain ⟨x, hx, d⟩ := fixed rel sym (reps_nodup p 1) odd total uniq
  have bounds := (mem_reps ho).mp hx
  have h : (p : Int) ∣ 2 * x ^ 2 := by rw [Int.two_mul]; exact d
  rcases (prime_dvd_mul hp).mp h with h2 | hsq
  · have := vanish h2 (by omega) (by omega)
    omega
  · exact nonzero (by omega) ((prime_dvd_square hp).mp hsq)

/-! ## The three exclusion masks -/

/-- A split table entry stores the smaller positive root. -/
def Root (p : Nat) (r : Int) : Prop :=
  0 < r ∧ 2 * r < p ∧ (p : Int) ∣ r ^ 2 + 1

/-- An independent finite search on the first half of the residues. -/
def findRoot (p : Nat) : Int :=
  ((reps p 1).find? fun r => decide ((p : Int) ∣ r ^ 2 + 1)).getD 0

theorem findRoot_spec (hp : IsPrime p) (h1 : p % 4 = 1) : Root p (findRoot p) := by
  have ho : p % 2 = 1 := by omega
  unfold findRoot
  cases h : (reps p 1).find? (fun r => decide ((p : Int) ∣ r ^ 2 + 1)) with
  | none =>
    obtain ⟨r, hpos, hlt, hr⟩ := split_root hp h1
    exact False.elim (List.find?_eq_none.mp h r ((mem_reps ho).mpr (by omega))
      (decide_eq_true hr))
  | some r =>
    have := (mem_reps ho).mp (List.mem_of_find?_eq_some h)
    have d := List.find?_some h
    change Root p r
    exact ⟨by omega, by omega, of_decide_eq_true d⟩

theorem root_unique {r s : Int} (hp : IsPrime p) (hr : Root p r) (hs : Root p s) :
    r = s := by
  apply same_square hp ⟨hr.1, hr.2.1⟩ ⟨hs.1, hs.2.1⟩
  rw [show r ^ 2 - s ^ 2 = (r ^ 2 + 1) - (s ^ 2 + 1) by omega]
  exact Int.dvd_sub hr.2.2 hs.2.2

private theorem square_parity (x : Int) : x ^ 2 % 2 = x % 2 := by
  have h : (2 : Int) ∣ x * (x - 1) := by
    by_cases he : (2 : Int) ∣ x
    · exact times he _
    · rw [Int.dvd_iff_emod_eq_zero] at he
      rw [Int.mul_comm]
      exact times (Int.dvd_iff_emod_eq_zero.mpr (by omega)) _
  rw [show x * (x - 1) = x ^ 2 - x by grind, Int.dvd_iff_emod_eq_zero] at h
  exact Int.emod_eq_emod_iff_emod_sub_eq_zero.mpr h

theorem parity_rule (a b : Int) : (2 : Int) ∣ a ^ 2 + b ^ 2 ↔ a % 2 = b % 2 := by
  rw [Int.dvd_iff_emod_eq_zero]
  have := square_parity a
  have := square_parity b
  omega

/-- A single split root gives both progressions. -/
theorem split_rule {r : Int} (hp : IsPrime p) (hr : (p : Int) ∣ r ^ 2 + 1) (a b : Int) :
    (p : Int) ∣ a ^ 2 + b ^ 2 ↔
    b % p = (r * a) % p ∨ b % p = (-(r * a)) % p := by
  have eq : b ^ 2 - (r * a) ^ 2 = a ^ 2 + b ^ 2 - (r ^ 2 + 1) * a ^ 2 := by grind
  have iff : (p : Int) ∣ a ^ 2 + b ^ 2 ↔ (p : Int) ∣ b ^ 2 - (r * a) ^ 2 := by
    rw [eq]
    refine ⟨fun h => Int.dvd_sub h (times hr _), fun h => ?_⟩
    have d := Int.dvd_add h (times hr (a ^ 2))
    have cancel : a ^ 2 + b ^ 2 - (r ^ 2 + 1) * a ^ 2 + (r ^ 2 + 1) * a ^ 2 =
        a ^ 2 + b ^ 2 := by omega
    exact cancel ▸ d
  rw [iff, difference hp, Int.emod_eq_emod_iff_emod_sub_eq_zero,
    Int.emod_eq_emod_iff_emod_sub_eq_zero, Int.sub_neg, Int.dvd_iff_emod_eq_zero,
    Int.dvd_iff_emod_eq_zero]

/-- For an inert prime the two coordinates must both vanish modulo p.
    Otherwise b/a would yield a square root of −1. -/
theorem inert_rule (hp : IsPrime p) (h3 : p % 4 = 3) (a b : Int) :
    (p : Int) ∣ a ^ 2 + b ^ 2 ↔ (p : Int) ∣ a ∧ (p : Int) ∣ b := by
  constructor
  · intro h
    have da : (p : Int) ∣ a := by
      apply Classical.byContradiction
      intro na
      obtain ⟨u, hu⟩ := inverse hp na
      apply inert_no_root hp h3 (b * u)
      rw [show (b * u) ^ 2 + 1 =
        (a ^ 2 + b ^ 2) * u ^ 2 - (a * u - 1) * (a * u + 1) by grind]
      exact Int.dvd_sub (times h _) (times hu _)
    refine ⟨da, (prime_dvd_square hp).mp ?_⟩
    have cancel (u v : Int) : u + v - u = v := by omega
    simpa only [cancel] using Int.dvd_sub h ((prime_dvd_square hp).mpr da)
  · rintro ⟨ha, hb⟩
    exact Int.dvd_add ((prime_dvd_square hp).mpr ha) ((prime_dvd_square hp).mpr hb)

/-! ## From a residue to marked positions

These lemmas concern the integer formulas only. B = 2³² in the sieve.
Dividing a product by B takes its high word.
-/

/-- Reciprocal reduction followed by one conditional subtraction. -/
def barrett (B p n : Nat) : Nat :=
  let q := n * (B / p) / B
  let rem := n - q * p
  if p ≤ rem then rem - p else rem

theorem barrett_spec {B n : Nat} (hp : 0 < p) (hn : n < B) :
    barrett B p n = n % p := by
  have hB : 0 < B := by omega
  let m := B / p
  let q := n * m / B
  have eq : n * B = q * p * B + (n * m % B) * p + n * (B % p) := by
    calc
      _ = n * (B % p + p * m) := by rw [show B % p + p * m = B from Nat.mod_add_div B p]
      _ = (n * m) * p + n * (B % p) := by grind
      _ = (n * m % B + B * q) * p + n * (B % p) := by
        rw [show n * m % B + B * q = n * m from Nat.mod_add_div _ _]
      _ = _ := by grind
  have err₁ := Nat.mul_lt_mul_of_pos_right (Nat.mod_lt (n * m) hB) hp
  have err₂ := Nat.lt_of_le_of_lt (Nat.mul_le_mul_left n (Nat.le_of_lt (Nat.mod_lt B hp)))
    (Nat.mul_lt_mul_of_pos_right hn hp)
  have lo := Nat.le_of_mul_le_mul_right (show q * p * B ≤ n * B by omega) hB
  have hi : n < q * p + 2 * p := by
    apply Nat.lt_of_mul_lt_mul_right (a := B)
    rw [show (q * p + 2 * p) * B = q * p * B + 2 * (B * p) by grind]
    omega
  have rem : n % p = (n - q * p) % p := by
    conv => lhs; rw [show n = n - q * p + q * p by omega]
    rw [Nat.add_mul_mod_self_right]
  change (if p ≤ n - q * p then n - q * p - p else n - q * p) = n % p
  rw [rem]
  split
  · rename_i he
    rw [Nat.mod_eq_sub_mod he, Nat.mod_eq_of_lt (by omega)]
  · rw [Nat.mod_eq_of_lt (by omega)]

def signedRemainder (p : Nat) (x : Int) : Int :=
  let r : Int := barrett (2 ^ 32) p x.natAbs
  if x < 0 ∧ r ≠ 0 then p - r else r

theorem signed_remainder_spec (hp : 0 < p) (hx : x.natAbs < 2 ^ 32) :
    signedRemainder p x = x % p := by
  unfold signedRemainder
  rw [barrett_spec hp hx, Int.natCast_emod]
  dsimp only
  by_cases neg : x < 0
  · have e : x % p = -(x.natAbs : Int) % p := by
      apply congrArg (fun y : Int => y % p)
      omega
    simp only [e, Int.neg_emod, Int.dvd_iff_emod_eq_zero, Int.natAbs_natCast]
    split <;> split <;> omega
  · rw [show (x.natAbs : Int) = x by omega, if_neg (by omega)]

/-- The first nonnegative offset from the signed start b to residue t. -/
def firstOffset (p : Nat) (b t : Int) : Int :=
  let d := t - b % p
  if d < 0 then d + p else d

theorem firstOffset_spec {t : Int} (ht : 0 ≤ t ∧ t < p) (b : Int) :
    firstOffset p b t = (t - b) % p := by
  have hi := Int.emod_lt_of_pos b (show 0 < (p : Int) by omega)
  have lo := Int.emod_nonneg b (show (p : Int) ≠ 0 by omega)
  have shift (u : Int) : (u + p) % p = u % p := by simp
  rw [← Int.sub_emod_emod]
  unfold firstOffset
  dsimp only
  split
  · rw [← shift (t - b % p)]
    exact (Int.emod_eq_of_lt (by omega) (by omega)).symm
  · exact (Int.emod_eq_of_lt (by omega) (by omega)).symm

/-- Stepping by p from the first offset marks exactly the desired sites.
    The start b can be negative and j can be zero. -/
theorem progression_iff {t : Int} (ht : 0 ≤ t ∧ t < p) (b : Int) (j : Nat) :
    (b + j) % p = t ↔ ∃ k : Nat, (j : Int) = firstOffset p b t + p * (k : Int) := by
  have step : (b + j) % p = t ↔ (j : Int) % p = (t - b) % p := by
    calc
      _ ↔ (b + j) % p = t % p := by rw [Int.emod_eq_of_lt ht.1 ht.2]
      _ ↔ _ := by
        rw [Int.emod_eq_emod_iff_emod_sub_eq_zero, Int.emod_eq_emod_iff_emod_sub_eq_zero,
          show b + j - t = (j : Int) - (t - b) by omega]
  rw [step, firstOffset_spec ht]
  constructor
  · intro h
    refine ⟨((j : Int) / p).toNat, ?_⟩
    rw [Int.toNat_of_nonneg (Int.ediv_nonneg (by omega) (by omega))]
    have := Int.ediv_add_emod (j : Int) p
    omega
  · rintro ⟨k, hk⟩
    rw [hk, Int.add_mul_emod_self_left, Int.emod_emod]

/-- First reduce the signed coordinate, then the product with the table root. -/
def splitResidue (p : Nat) (r x : Int) : Int :=
  barrett (2 ^ 32) p ((signedRemainder p x).toNat * r.toNat)

theorem split_residue_spec {r : Int} (hr : Root p r) (hlim : p ≤ 10000)
    (hx : x.natAbs < 2 ^ 32) :
    (signedRemainder p x).toNat * r.toNat < 2 ^ 32 ∧
    splitResidue p r x = (r * x) % p := by
  obtain ⟨lo, hi, _⟩ := hr
  have hp : 0 < p := by omega
  have h₁ := Int.emod_nonneg x (show (p : Int) ≠ 0 by omega)
  have h₂ := Int.emod_lt_of_pos x (show 0 < (p : Int) by omega)
  unfold splitResidue
  rw [signed_remainder_spec hp hx]
  have bound : (x % p).toNat * r.toNat < 2 ^ 32 := by
    have := Nat.mul_le_mul (show (x % p).toNat ≤ 10000 by omega) (show r.toNat ≤ 10000 by omega)
    omega
  refine ⟨bound, ?_⟩
  rw [barrett_spec hp bound, Int.natCast_emod, Int.natCast_mul,
    Int.toNat_of_nonneg h₁, Int.toNat_of_nonneg (Int.le_of_lt lo), Int.mul_comm,
    Int.mul_emod r x, Int.emod_eq_of_lt (Int.le_of_lt lo) (show r < p by omega)]

def oppositeResidue (p : Nat) (u : Int) : Int := if u = 0 then 0 else p - u

theorem opposite_residue_spec (p : Nat) (x : Int) :
    oppositeResidue p (x % p) = (-x) % p := by
  simp [oppositeResidue, Int.neg_emod, Int.dvd_iff_emod_eq_zero]

def Marked (p : Nat) (b t : Int) (j : Nat) : Prop :=
  ∃ k : Nat, (j : Int) = firstOffset p b t + p * (k : Int)

/-- The union of the two progressions has precisely the required offsets.
    Coincident progressions can be marked just once. -/
theorem split_positions {r : Int} (hp : IsPrime p) (hr : Root p r) (hlim : p ≤ 10000)
    (hx : x.natAbs < 2 ^ 32) (b : Int) (j : Nat) :
    (p : Int) ∣ x ^ 2 + (b + j) ^ 2 ↔
      Marked p b (splitResidue p r x) j ∨
      Marked p b (oppositeResidue p (splitResidue p r x)) j := by
  have := hp.1
  have bound (v : Int) : 0 ≤ v % p ∧ v % p < p :=
    ⟨Int.emod_nonneg _ (by omega), Int.emod_lt_of_pos _ (by omega)⟩
  unfold Marked
  rw [(split_residue_spec hr hlim hx).2, opposite_residue_spec, split_rule hp hr.2.2,
    progression_iff (bound _), progression_iff (bound _)]

theorem inert_positions (hp : IsPrime p) (h3 : p % 4 = 3)
    (hx : x.natAbs < 2 ^ 32) (b : Int) (j : Nat) :
    (p : Int) ∣ x ^ 2 + (b + j) ^ 2 ↔
    signedRemainder p x = 0 ∧ Marked p b 0 j := by
  unfold Marked
  rw [inert_rule hp h3, signed_remainder_spec (by omega) hx,
    Int.dvd_iff_emod_eq_zero, Int.dvd_iff_emod_eq_zero,
    progression_iff (show 0 ≤ (0 : Int) ∧ 0 < (p : Int) by omega)]

/-! ## Survivors before clipping -/

def ValidRoots (f : Nat → Int) : Prop :=
  ∀ p, IsPrime p → p ≤ 10000 → p % 4 = 1 → Root p (f p)

theorem valid_findRoot : ValidRoots findRoot :=
  fun _ hp _ h1 => findRoot_spec hp h1

/-- Equal parity is always excluded. The split mask applies even when
    a = 0. Only the inert mask is skipped there. -/
def Candidate (f : Nat → Int) (w : Point) : Prop :=
  w.1 % 2 ≠ w.2 % 2 ∧
  (∀ p, IsPrime p → p ≤ 10000 → p % 4 = 1 →
    ¬ (w.2 % p = (f p * w.1) % p ∨ w.2 % p = (-(f p * w.1)) % p)) ∧
  (w.1 ≠ 0 → ∀ p, IsPrime p → p ≤ 10000 → p % 4 = 3 →
    ¬ ((p : Int) ∣ w.1 ∧ (p : Int) ∣ w.2))

def Screened (n : Nat) : Prop := ∀ p, IsPrime p → p ≤ 10000 → ¬ p ∣ n

variable {f : Nat → Int} {w : Point} {r R : Int}

private theorem two_prime : IsPrime 2 :=
  prime_by_divisors (by decide) (by decide)

private theorem prime_cases (hp : IsPrime p) : p = 2 ∨ p % 4 = 1 ∨ p % 4 = 3 := by
  by_cases he : p % 2 = 0
  · have := hp.2 2 (Nat.dvd_of_mod_eq_zero he)
    omega
  · omega

private theorem dvd_norm_iff (p : Nat) (w : Point) :
    p ∣ (normSq w).toNat ↔ (p : Int) ∣ w.1 ^ 2 + w.2 ^ 2 := by
  rw [← Int.ofNat_dvd, Int.toNat_of_nonneg (normSq_nonneg w)]
  rfl

/-- Off the axis, the entire arithmetic sieve is equivalent to trial
    division of the squared norm by every prime through 10000. -/
theorem off_axis_iff (hf : ValidRoots f) (ha : w.1 ≠ 0) :
    Candidate f w ↔ Screened (normSq w).toNat := by
  constructor
  · rintro ⟨par, split, inert⟩ p hp hlim d
    have h := (dvd_norm_iff p w).mp d
    rcases prime_cases hp with h2 | h1 | h3
    · subst p
      exact par ((parity_rule _ _).mp h)
    · exact split p hp hlim h1 ((split_rule hp (hf p hp hlim h1).2.2 _ _).mp h)
    · exact inert ha p hp hlim h3 ((inert_rule hp h3 _ _).mp h)
  · intro screen
    refine ⟨?_, ?_, ?_⟩
    · intro h
      exact screen 2 two_prime (by decide) ((dvd_norm_iff 2 w).mpr ((parity_rule _ _).mpr h))
    · intro p hp hlim h1 h
      exact screen p hp hlim ((dvd_norm_iff p w).mpr
        ((split_rule hp (hf p hp hlim h1).2.2 _ _).mpr h))
    · intro _ p hp hlim h3 h
      exact screen p hp hlim ((dvd_norm_iff p w).mpr ((inert_rule hp h3 _ _).mpr h))

/-- On the axis both split progressions coincide at zero. -/
theorem axis_iff (f : Nat → Int) (b : Int) :
    Candidate f (0, b) ↔ b % 2 = 1 ∧
    ∀ p, IsPrime p → p ≤ 10000 → p % 4 = 1 → ¬ (p : Int) ∣ b := by
  simp [Candidate, Int.dvd_iff_emod_eq_zero]
  omega

theorem axis_survives (f : Nat → Int) (hb : IsPrime b.natAbs) (h3 : b.natAbs % 4 = 3) :
    Candidate f (0, b) := by
  refine (axis_iff _ _).mpr ⟨by omega, ?_⟩
  intro p hp _ h1 d
  have := hb.2 p (Int.ofNat_dvd.mp (Int.dvd_natAbs.mpr d))
  have := hp.1
  omega

/-- At the cutoff the only possible equality is 10000, which is even. -/
theorem norm_floor (hr : 100 ≤ r) (hw : r ^ 2 ≤ normSq w) : 10000 ≤ normSq w := by
  have := sq_mono (by decide : (0 : Int) ≤ 100) hr
  omega

/-- The axial test only considers coordinates congruent to 3 modulo 4. -/
theorem axis_large (hr : 100 ≤ r) (hw : r ^ 2 ≤ normSq (0, b)) (hb : 0 ≤ b)
    (h3 : b.natAbs % 4 = 3) : 100 < b := by
  have h := norm_floor hr hw
  by_cases hle : b < 100
  · have := sq_strict hb hle
    simp [normSq] at h
    omega
  · omega

theorem prime_survives (hf : ValidRoots f) (hr : 100 ≤ r)
    (hw : Ring (Oct GPrime) r R w) : Candidate f w := by
  obtain ⟨⟨hp, hx, hxy⟩, lo, _⟩ := hw
  rcases hp with ⟨ha, _, pn⟩ | ⟨ha, pb, h3⟩ | ⟨hb, _, h3⟩
  · apply (off_axis_iff hf ha).mpr
    intro p hp hlim d
    have := hp.1
    have ne : (normSq w).toNat ≠ 10000 := by
      intro eq
      rw [eq] at pn
      have := pn.2 2 (by decide)
      omega
    have := pn.2 p d
    have := norm_floor hr lo
    omega
  · rw [show w = (0, w.2) by exact Prod.ext ha rfl]
    exact axis_survives f pb h3
  · omega

/-! ## Candidate range

The closed halo can extend past the axis or the last annular point. Use
the maximum grid origin allowed by an active tile, then include both the
full side and the margin. This bound is needed before geometric clipping.
-/

def Fits (w : Point) : Prop :=
  (-2147483647 ≤ w.1 ∧ w.1 ≤ 2147483647) ∧ (-2147483647 ≤ w.2 ∧ w.2 ≤ 2147483647)

theorem norm_range (h : Fits w) : 0 ≤ normSq w ∧ normSq w < 2 ^ 63 := by
  refine ⟨normSq_nonneg _, ?_⟩
  have hx := sq_le_of_abs_bound (v := 2147483647) h.1
  have hy := sq_le_of_abs_bound (v := 2147483647) h.2
  unfold normSq
  omega

variable {ri ro S C i : Nat}

/-- The strict form of the integer upper bound in constants.cuh avoids
    a truncated subtraction when the proposed side exceeds the domain. -/
def Supported (ro S C : Nat) : Prop := ro < ((2147483647 - C) / S) * S

theorem radius_limit (ro : Nat) : Supported ro 256 6 ↔ ro ≤ 2147483391 := by
  unfold Supported
  omega

def SignedBand (S C i : Nat) (v : Int) : Prop :=
  (i * S : Nat) ≤ v + C ∧ v ≤ ((i + 1) * S + C : Nat)

def SignedHalo (t : Grid.Job ri ro S) (C : Nat) (w : Point) : Prop :=
  SignedBand S C t.col w.1 ∧ SignedBand S C t.row w.2

theorem signed_halo_iff (t : Grid.Job ri ro S) (hx : 0 ≤ w.1) (hy : 0 ≤ w.2) :
    SignedHalo t C w ↔ Grid.Halo S C t.col t.row w.1.toNat w.2.toNat := by
  unfold SignedHalo SignedBand Grid.Halo Grid.WideBand
  omega

private theorem band_range (hs : Supported ro S C) (horigin : i * S ≤ ro)
    (hx : SignedBand S C i x) : -2147483647 ≤ x ∧ x ≤ 2147483647 := by
  have h := Nat.lt_of_mul_lt_mul_right (Nat.lt_of_le_of_lt horigin hs)
  have lim := Nat.div_mul_le_self (2147483647 - C) S
  have top := Nat.mul_le_mul_right S (show i + 1 ≤ (2147483647 - C) / S from h)
  unfold Supported at hs
  unfold SignedBand at hx
  omega

theorem halo_fits (t : Grid.Job ri ro S) (hs : Supported ro S C) (hw : SignedHalo t C w) :
    Fits w := by
  obtain ⟨a, b, ho, ha, hb⟩ := t.active
  have high := ho.bound
  exact ⟨band_range hs (Nat.le_trans ha.1 (Nat.le_trans ho.1 high)) hw.1,
    band_range hs (Nat.le_trans hb.1 high) hw.2⟩

/-! ## The two primality inputs -/

/-- Axis trial divisions in the campaign. Evenness is handled separately. -/
def trialPrimes : List Nat := [3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37, 41]

theorem trial_members (p : Nat) (h : p ∈ trialPrimes) : IsPrime p ∧ p ≤ 41 := by
  have checked : ∀ q ∈ trialPrimes,
      2 ≤ q ∧ q ≤ 41 ∧ ∀ d : Fin q, d.val ∣ q → d.val = 1 := by decide +kernel
  obtain ⟨lo, hi, hp⟩ := checked p h
  exact ⟨prime_by_divisors lo hp, hi⟩

def TrialClear (n : Nat) : Prop :=
  n % 2 = 1 ∧ ∀ p, p ∈ trialPrimes → ¬ p ∣ n

def TestDomain (n : Nat) : Prop := 100 < n ∧ n < 2 ^ 63 ∧ TrialClear n

/-- Off-axis candidates are already screened for the twelve trial primes
    and for evenness. Their squared norm is 1 mod 4. -/
theorem off_axis_input (hf : ValidRoots f) (hr : 100 ≤ r) (hw : r ^ 2 ≤ normSq w)
    (fit : Fits w) (ha : w.1 ≠ 0) (hc : Candidate f w) :
    10000 < (normSq w).toNat ∧ normSq w % 4 = 1 ∧ TestDomain (normSq w).toNat := by
  have screen := (off_axis_iff hf ha).mp hc
  have odd : (normSq w).toNat % 2 = 1 := by
    have no := screen 2 two_prime (by decide)
    have : (normSq w).toNat % 2 ≠ 0 := fun h => no (Nat.dvd_of_mod_eq_zero h)
    omega
  have := norm_floor hr hw
  have := norm_range fit
  have := Boundary.norm_mod_four w
  refine ⟨by omega, by omega, by omega, by omega, odd, ?_⟩
  intro p hm
  obtain ⟨hp, hi⟩ := trial_members p hm
  exact screen p hp (by omega)

/-- An eligible axis coordinate can itself be a sieving prime. It is
    larger than every member of the much shorter trial list. -/
theorem axis_input (hr : 100 ≤ r) (hw : r ^ 2 ≤ normSq (0, b))
    (fit : Fits (0, b)) (hb : 0 ≤ b) (prime : IsPrime b.natAbs) (h3 : b.natAbs % 4 = 3) :
    TestDomain b.natAbs := by
  have := axis_large hr hw hb h3
  have hi : b ≤ 2147483647 := fit.2.2
  refine ⟨by omega, by omega, by omega, ?_⟩
  intro p hm hd
  obtain ⟨hp, high⟩ := trial_members p hm
  have := hp.1
  have := prime.2 p hd
  omega

/-- The separate axis test is essential. A prime coordinate has composite
    squared norm. -/
theorem axis_norm_composite (hp : IsPrime b.natAbs) :
    ¬ IsPrime (normSq (0, b)).toNat := by
  have eq : normSq (0, b) = ((b.natAbs * b.natAbs : Nat) : Int) := by
    rw [Int.natCast_mul]
    unfold normSq
    dsimp
    rcases Int.natAbs_eq b with h | h <;> grind
  rw [eq, Int.toNat_natCast]
  intro h
  have := hp.1
  have := Nat.mul_le_mul_left b.natAbs hp.1
  have := h.2 b.natAbs (Nat.dvd_mul_right _ _)
  omega

/-- The remaining numerical contract. The caller needs a correct ordinary
    primality decision only for inputs in this domain. -/
def CorrectOnDomain (test : Nat → Prop) : Prop :=
  ∀ n, TestDomain n → (test n ↔ IsPrime n)

/-- The mathematical decision for one site. The direct norm-two check in
    the second stage is retained, even though the parity mask prevents
    it from restoring the small exceptional prime. -/
def Accepted (f : Nat → Int) (test : Nat → Prop) (r R : Int) (w : Point) : Prop :=
  Candidate f w ∧ 0 ≤ w.1 ∧ w.1 ≤ w.2 ∧
  r ^ 2 ≤ normSq w ∧ normSq w ≤ R ^ 2 ∧
  ((w.1 = 0 ∧ w.2.natAbs % 4 = 3 ∧ TrialClear w.2.natAbs ∧ test w.2.natAbs) ∨
   (w.1 ≠ 0 ∧ (normSq w = 2 ∨ (normSq w % 4 = 1 ∧ test (normSq w).toNat))))

variable {test : Nat → Prop}

theorem accepted_iff (hf : ValidRoots f) (ht : CorrectOnDomain test)
    (hr : 100 ≤ r) (fit : Fits w) :
    Accepted f test r R w ↔ Ring (Oct GPrime) r R w := by
  constructor
  · rintro ⟨hc, ha, hb, lo, hi, h⟩
    have large := norm_floor hr lo
    refine ⟨⟨?_, ha, hb⟩, lo, hi⟩
    rcases h with ⟨hz, h3, clear, ok⟩ | ⟨hn, h2 | ⟨_, ok⟩⟩
    · have eq : w = (0, w.2) := Prod.ext hz rfl
      have hlo : r ^ 2 ≤ normSq (0, w.2) := eq ▸ lo
      have := axis_large hr hlo (by omega) h3
      have := fit.2.2
      exact .inr (.inl ⟨hz, (ht _ ⟨by omega, by omega, clear⟩).mp ok, h3⟩)
    · omega
    · have input := (off_axis_input hf hr lo fit hn hc).2.2
      exact .inl ⟨hn, by omega, (ht _ input).mp ok⟩
  · intro hw
    have hc := prime_survives hf hr hw
    obtain ⟨⟨hp, ha, hb⟩, lo, hi⟩ := hw
    refine ⟨hc, ha, hb, lo, hi, ?_⟩
    rcases hp with ⟨hn, _, pn⟩ | ⟨hz, pb, h3⟩ | ⟨hz, _, h3⟩
    · obtain ⟨_, h1, input⟩ := off_axis_input hf hr lo fit hn hc
      exact .inr ⟨hn, .inr ⟨h1, (ht _ input).mpr pn⟩⟩
    · have eq : w = (0, w.2) := Prod.ext hz rfl
      have input := axis_input (b := w.2) hr (eq ▸ lo) (eq ▸ fit) (by omega) pb h3
      exact .inl ⟨hz, h3, input.2.2, (ht _ input).mpr pb⟩
    · omega

/-- Exact tile vertices under the remaining primality contract. The first
    stage covers a signed rectangle. The final graph uses clipped points
    and the same natural-coordinate halo as the geometric cover. -/
theorem tile_iff (t : Grid.Job ri ro S) (hs : Supported ro S C)
    (hr : 100 ≤ ri) (hf : ValidRoots f) (ht : CorrectOnDomain test) :
    SignedHalo t C w ∧ Accepted f test ri ro w ↔
    Grid.Halo S C t.col t.row w.1.toNat w.2.toNat ∧ Ring (Oct GPrime) ri ro w := by
  constructor
  · rintro ⟨hw, h⟩
    have ring := (accepted_iff hf ht (by omega) (halo_fits t hs hw)).mp h
    obtain ⟨_, hx, hy⟩ := ring.1
    exact ⟨(signed_halo_iff t hx (by omega)).mp hw, ring⟩
  · rintro ⟨hw, ring⟩
    obtain ⟨_, hx, hy⟩ := ring.1
    have signed := (signed_halo_iff t hx (by omega)).mpr hw
    exact ⟨signed, (accepted_iff hf ht (by omega) (halo_fits t hs signed)).mpr ring⟩

/-- The fully mathematical specialization, using the independently
    proved finite root search and exact ordinary primality. -/
theorem exact_tile (t : Grid.Job ri ro S) (hs : Supported ro S C) (hr : 100 ≤ ri) :
    SignedHalo t C w ∧ Accepted findRoot IsPrime ri ro w ↔
    Grid.Halo S C t.col t.row w.1.toNat w.2.toNat ∧ Ring (Oct GPrime) ri ro w :=
  tile_iff t hs hr valid_findRoot (fun _ _ => Iff.rfl)

/-! ## Small checks on the exceptional cases -/

/-- The sieve deliberately drops norm 2 and a prime norm equal to a
    sieving prime, even though the latter passes the parity mask. -/
theorem small_exceptions :
    (GPrime (1, 1) ∧ ¬ Candidate findRoot (1, 1)) ∧
    (GPrime (1, 2) ∧ ¬ Candidate findRoot (1, 2)) := by
  refine ⟨⟨prime_one_add_i, fun h => h.1 rfl⟩, prime_one_add_two_i, ?_⟩
  intro hc
  have hp : IsPrime 5 := prime_by_divisors (by decide) (by decide)
  exact ((off_axis_iff valid_findRoot (by decide : ((1, 2) : Point).1 ≠ 0)).mp hc)
    5 hp (by decide) (by decide)

/-- The inert exception applies even to the small point 3i. This checks
    the arithmetic mask alone, outside the optimized annulus domain. -/
theorem small_axis : GPrime (0, 3) ∧ Candidate findRoot (0, 3) :=
  ⟨prime_three_i, axis_survives _ (prime_by_divisors (by decide) (by decide)) (by decide)⟩

/-- 103i is on the outer circle. Its coordinate is itself on the inert
    sieve list. Applying that mask to the axis would reject this site. -/
theorem axis_example :
    Accepted findRoot IsPrime 101 103 (0, 103) ∧
    ¬ Screened (normSq (0, 103)).toNat ∧ ¬ IsPrime (normSq (0, 103)).toNat := by
  have hp : IsPrime 103 :=
    Boundary.prime_by_trial (m := 11) (by decide) (by decide) (by decide +kernel)
  have hg : GPrime (0, 103) := .inr (.inl ⟨rfl, hp, by decide⟩)
  refine ⟨?_, fun h => h 103 hp (by decide) (by decide), axis_norm_composite hp⟩
  apply (accepted_iff valid_findRoot (fun _ _ => Iff.rfl) (by decide) (by unfold Fits; decide)).mpr
  exact ⟨⟨hg, by decide, by decide⟩, by decide, by decide⟩

/-- In that same annulus, (10, 101) enters the other test with norm 10301. -/
theorem off_axis_example :
    Accepted findRoot IsPrime 101 103 (10, 101) ∧ Screened 10301 := by
  have hp : IsPrime 10301 :=
    Boundary.prime_by_trial (m := 102) (by decide) (by decide) (by decide +kernel)
  have hg : GPrime (10, 101) := .inl ⟨by decide, by decide, hp⟩
  have hr : Ring (Oct GPrime) 101 103 (10, 101) :=
    ⟨⟨hg, by decide, by decide⟩, by decide, by decide⟩
  have ok := (accepted_iff (w := (10, 101)) (r := 101) (R := 103)
    valid_findRoot (test := IsPrime) (fun _ _ => Iff.rfl) (by decide) (by unfold Fits; decide)).mpr hr
  exact ⟨ok, (off_axis_iff valid_findRoot (w := (10, 101)) (by decide)).mp ok.1⟩

end TileOp.Sieve
