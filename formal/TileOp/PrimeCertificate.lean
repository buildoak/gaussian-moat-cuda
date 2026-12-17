import TileOp.Folding

/-!
# A small checker for Lucas primality certificates

A certificate for n supplies a base and a factorization of n − 1 into already
certified primes. Every test below reduces to arithmetic on natural numbers.
The proof of the criterion is included so the worked examples can be checked
without importing a primality library or a table of witnesses.
-/

namespace TileOp.Lucas
open Radial

/-- A prime together with its proof. Smaller certificates can be reused. -/
structure Prime where
  value : Nat
  certified : IsPrime value

def product : List Prime → Nat
  | [] => 1
  | p :: ps => p.value * product ps

/-- Repeated squaring. `k` bounds the number of bits of the exponent. -/
def residue : Nat → Nat → Nat → Nat → Nat
  | 0, n, _, _ => 1 % n
  | k + 1, n, a, e =>
    if e = 0 then 1 % n
    else residue k n (a * a % n) (e / 2) * (if e % 2 = 0 then 1 else a) % n

theorem residue_eq (k n a e : Nat) (he : e < 2 ^ k) :
    residue k n a e = a ^ e % n := by
  induction k generalizing a e with
  | zero =>
    rw [Nat.pow_zero] at he
    have : e = 0 := by omega
    simp [residue, this]
  | succ k ih =>
    rw [Nat.pow_succ] at he
    rw [residue]
    split
    · subst e
      simp
    · rw [ih _ _ ((Nat.div_lt_iff_lt_mul (by decide : 0 < 2)).mpr he),
          ← Nat.pow_mod, Nat.mod_mul_mod]
      have h : a * a = a ^ 2 := by simp [Nat.pow_succ]
      rw [h, ← Nat.pow_mul]
      split
      · have h0 : 2 * (e / 2) = e := by omega
        rw [h0, Nat.mul_one]
      · have h1 : (2 * (e / 2)).succ = e := by omega
        rw [← Nat.pow_succ, h1]

private theorem occurs {t : Nat} (ht : 1 < t) (ps : List Prime) (hd : t ∣ product ps) :
    ∃ q ∈ ps, q.value ∣ t := by
  induction ps with
  | nil =>
    have : t = 1 := Nat.eq_one_of_dvd_one hd
    omega
  | cons q ps ih =>
    rw [product] at hd
    rcases q.certified.2 _ (Nat.gcd_dvd_right t q.value) with h | h
    · have l := Nat.gcd_mul_right_dvd_mul_gcd t q.value (product ps)
      rw [Nat.gcd_eq_left hd, h, Nat.one_mul] at l
      obtain ⟨p, hp, he⟩ := ih (Nat.dvd_trans l (Nat.gcd_dvd_right _ _))
      exact ⟨p, List.mem_cons_of_mem _ hp, he⟩
    · exact ⟨q, List.mem_cons_self, h ▸ Nat.gcd_dvd_left t q.value⟩

private theorem least_period {n a N : Nat} (hN : 0 < N) (period : a ^ N % n = 1) :
    ∃ k, 0 < k ∧ k ≤ N ∧ a ^ k % n = 1 ∧ ∀ i, 0 < i → a ^ i % n = 1 → k ≤ i := by
  induction N using Nat.strongRecOn with
  | ind N ih =>
    by_cases hs : ∃ i, 0 < i ∧ i < N ∧ a ^ i % n = 1
    · obtain ⟨i, hi, hiN, h⟩ := hs
      obtain ⟨k, hk, hki, hkp, hmin⟩ := ih i hiN hi h
      exact ⟨k, hk, Nat.le_trans hki (Nat.le_of_lt hiN), hkp, hmin⟩
    · exact ⟨N, hN, Nat.le_refl _, period, fun i hi h =>
        Nat.le_of_not_gt fun hiN => hs ⟨i, hi, hiN, h⟩⟩

private theorem add_period {n a k : Nat} (hn : 1 < n) (hk : a ^ k % n = 1) (m i : Nat) :
    a ^ (k * m + i) % n = a ^ i % n := by
  rw [Nat.pow_add, Nat.pow_mul, Nat.mul_mod, Nat.pow_mod (a ^ k), hk,
      Nat.one_pow, Nat.mod_eq_of_lt hn, Nat.one_mul, Nat.mod_mod]

/-- A smaller period would divide n − 1 and survive at least one of the
    tests with exponent (n − 1)/q. -/
private theorem order {n a N : Nat} (hn : 1 < n) (hN : 0 < N)
    (period : a ^ N % n = 1) (ps : List Prime) (prod : product ps = N)
    (tests : ∀ q ∈ ps, a ^ (N / q.value) % n ≠ 1) :
    ∀ i, 0 < i → a ^ i % n = 1 → N ≤ i := by
  obtain ⟨k, hk, hle, hkp, hmin⟩ := least_period hN period
  have hd : k ∣ N := by
    have hrem := add_period hn hkp (N / k) (N % k)
    rw [Nat.div_add_mod, period] at hrem
    apply Nat.dvd_of_mod_eq_zero
    by_cases h : N % k = 0
    · exact h
    · have := hmin _ (Nat.pos_of_ne_zero h) hrem.symm
      have := Nat.mod_lt N hk
      omega
  by_cases h : k = N
  · exact h ▸ hmin
  have ht : 1 < N / k := by
    have hpos := Nat.div_pos hle hk
    have hone : N / k ≠ 1 := fun he => h (Nat.eq_of_dvd_of_div_eq_one hd he)
    omega
  have htd : N / k ∣ N := Nat.div_dvd_of_dvd hd
  obtain ⟨q, hq, hqt⟩ := occurs ht ps (by rw [prod]; exact htd)
  have hqN := Nat.dvd_trans hqt htd
  have hkq : k ∣ N / q.value := by
    rw [Nat.dvd_div_iff_mul_dvd hqN, Nat.mul_comm]
    exact (Nat.dvd_div_iff_mul_dvd hd).mp hqt
  obtain ⟨m, hm⟩ := hkq
  have htest := add_period hn hkp m 0
  rw [Nat.add_zero, ← hm, Nat.pow_zero, Nat.mod_eq_of_lt hn] at htest
  exact False.elim (tests q hq htest)

private theorem pigeonhole {xs ys : List Nat} (hnd : xs.Nodup) (sub : xs ⊆ ys) :
    xs.length ≤ ys.length := by
  induction xs generalizing ys with
  | nil => simp
  | cons x xs ih =>
    obtain ⟨hnot, htail⟩ := List.nodup_cons.mp hnd
    have hx : x ∈ ys := sub List.mem_cons_self
    have ht : xs ⊆ ys.erase x := by
      intro y hy
      have hne : y ≠ x := fun he => hnot (he ▸ hy)
      exact (List.mem_erase_of_ne hne).mpr (sub (List.mem_cons_of_mem _ hy))
    have le := ih htail ht
    rw [List.length_erase_of_mem hx] at le
    have hy : ys.length ≠ 0 := by
      intro he
      have := List.eq_nil_of_length_eq_zero he
      simp [this] at hx
    rw [List.length_cons]
    omega

/-- Lucas criterion with complete factorization. The first n − 1 powers
    are distinct residues. A nontrivial proper divisor d would exclude
    both 0 and d from those residues, leaving only n − 2 places. -/
theorem lucas {n a : Nat} (hn : 1 < n) (ps : List Prime)
    (prod : product ps = n - 1) (period : a ^ (n - 1) % n = 1)
    (tests : ∀ q ∈ ps, a ^ ((n - 1) / q.value) % n ≠ 1) : IsPrime n := by
  have minimal := order hn (by omega : 0 < n - 1) period ps prod tests
  let powers := (List.range (n - 1)).map fun i => a ^ i % n
  have distinct : powers.Nodup := by
    apply List.pairwise_map.mpr
    apply List.Pairwise.imp_of_mem _ List.pairwise_lt_range
    intro i j hi hj hij he
    rw [List.mem_range] at hi hj
    have h : a ^ (j - i) % n = 1 := by
      calc
        _ = a ^ ((n - 1) * 1 + (j - i)) % n := (add_period hn period _ _).symm
        _ = a ^ ((n - 1 - i) + j) % n := by congr 2; omega
        _ = a ^ ((n - 1 - i) + i) % n := by
          rw [Nat.pow_add, Nat.mul_mod, ← he, ← Nat.mul_mod, ← Nat.pow_add]
        _ = 1 := by rw [Nat.sub_add_cancel (by omega), period]
    have := minimal _ (by omega) h
    omega
  refine ⟨hn, ?_⟩
  intro d hd
  by_cases hone : d = 1
  · exact Or.inl hone
  have hdle := Nat.le_of_dvd (by omega) hd
  by_cases heq : d = n
  · exact Or.inr heq
  have hdpos : d ≠ 0 := by
    intro h
    subst d
    simp at hd
    omega
  have units : ∀ x ∈ powers, ¬ d ∣ x := by
    intro x hx hdx
    obtain ⟨i, hi, rfl⟩ := List.mem_map.mp hx
    rw [List.mem_range] at hi
    have hi' := (Nat.dvd_mod_iff hd).mp hdx
    have hpow : d ∣ a ^ (n - 1) := by
      have h : n - 1 = i + (n - 1 - i) := by omega
      rw [h, Nat.pow_add]
      exact Nat.dvd_trans hi' (Nat.dvd_mul_right _ _)
    have hunit := (Nat.dvd_mod_iff hd).mpr hpow
    rw [period] at hunit
    exact hone (Nat.eq_one_of_dvd_one hunit)
  have tooMany : (0 :: d :: powers).Nodup := by
    rw [List.nodup_cons, List.nodup_cons, List.mem_cons]
    exact ⟨fun h => h.elim (Ne.symm hdpos) (fun hz => units 0 hz (Nat.dvd_zero d)),
           fun h => units d h (Nat.dvd_refl d), distinct⟩
  have sub : 0 :: d :: powers ⊆ List.range n := by
    intro i hi
    rw [List.mem_range]
    rcases List.mem_cons.mp hi with rfl | h
    · omega
    rcases List.mem_cons.mp h with rfl | h
    · omega
    obtain ⟨j, _, rfl⟩ := List.mem_map.mp h
    exact Nat.mod_lt _ (by omega)
  have hlen := pigeonhole tooMany sub
  simp [powers] at hlen
  omega

/-- All examples have exponents below 2^64. The bound is checked. -/
def check (n a : Nat) (ps : List Prime) : Bool :=
  decide (1 < n) && decide (n - 1 < 2 ^ 64) && decide (product ps = n - 1) &&
  decide (residue 64 n a (n - 1) = 1) &&
  ps.all fun q => decide (residue 64 n a ((n - 1) / q.value) ≠ 1)

theorem check_sound (n a : Nat) (ps : List Prime) (ok : check n a ps = true) : IsPrime n := by
  simp only [check, Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true] at ok
  obtain ⟨⟨⟨⟨hn, hb⟩, hprod⟩, hpow⟩, hs⟩ := ok
  rw [residue_eq _ _ _ _ hb] at hpow
  apply lucas hn ps hprod hpow
  intro q hq
  have hb' := Nat.lt_of_le_of_lt (Nat.div_le_self (n - 1) q.value) hb
  rw [← residue_eq _ _ _ _ hb']
  exact hs q hq

def certify (n a : Nat) (ps : List Prime) (ok : check n a ps = true) : Prime :=
  ⟨n, check_sound n a ps ok⟩

end TileOp.Lucas
