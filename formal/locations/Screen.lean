import TileOp.FalseBridge

/-!
# Test one number, before asking how many times it occurs

Supply all the prime factors of `n`. They will have to be bigger
than 10,000. The first strong test has to succeed and the second must
fail. We check an extra bit of information. Which of the numbers on
our list asked for witness number 70,807?
-/

namespace TileOp.Landings
open Radial CudaMontgomery

def plus (t : Table) : Table := fun i => if i = 70807 then 2 else t i

structure Tested (t : Table) (n : Nat) : Prop where
  span : 855000001^2 ≤ n ∧ n ≤ 855262145^2
  mod4 : n % 4 = 1
  domain : Sieve.TestDomain n
  screen : Sieve.Screened n
  composite : ¬ IsPrime n
  first : FalseBridge.First n
  second : ¬ pair t n
  again : pair (plus t) n ↔ n = FalseBridge.n

private theorem passesDivisions {n : Nat} (ps : List Lucas.Prime)
    (large : ∀ p ∈ ps, 10000 < p.value) (v : Lucas.product ps = n) :
    Sieve.Screened n := by
  subst n
  intro q hq small
  have := hq.1
  induction ps with
  | nil =>
    intro dvd
    exact absurd (Nat.eq_one_of_dvd_one dvd) (by omega)
  | cons p ps ih =>
    rw [Lucas.product, ← Int.ofNat_dvd, Int.natCast_mul, Sieve.prime_dvd_mul hq,
      Int.ofNat_dvd, Int.ofNat_dvd]
    rintro (d | d)
    · have := large p List.mem_cons_self
      have := p.certified.2 q d
      omega
    · exact ih (fun r hr => large r (List.mem_cons_of_mem p hr)) d

private def search (n x : Nat) : Nat → Bool
  | 0 => false
  | k+1 => x == n-1 || search n (x*x%n) k

private theorem search_spec (n x k : Nat) :
    search n x k = true ↔ StrongTest.hasMinusOne n x k := by
  induction k generalizing x with
  | zero => simp [search, StrongTest.hasMinusOne]
  | succ k ih => simp [search, StrongTest.hasMinusOne, ih]

private def check (n b d s : Nat) : Bool :=
  let x := Lucas.residue 64 n b d
  decide (n ≤ b ∧ b%n = 0) || x == 1 || search n x s

private theorem check_spec {n b d s : Nat} (limit : d < 2^64) :
    check n b d s = true ↔ StrongTest.passes n b d s := by
  simp only [check, Bool.or_eq_true, decide_eq_true_eq, beq_iff_eq, search_spec,
    Lucas.residue_eq 64 n b d limit, StrongTest.passes, or_assoc]

/-- The integer operations in the following test have small operands.
    In particular, only the residue of a large power is computed. -/
def test (t : Table) (n d s a : Nat) : Bool :=
  decide (855000001^2 ≤ n ∧ n ≤ 855262145^2 ∧ n%4 = 1 ∧ d < 2^64 ∧
    n-1 = d * 2^s ∧ d%2 = 1 ∧ selected t n = a ∧
    (index (UInt64.ofNat n) = 70807 ↔ n = FalseBridge.n)) &&
    check n 2 d s && !check n a d s

theorem tested {t : Table} {n d s a : Nat} (ps : List Lucas.Prime)
    (large : ∀ p ∈ ps, 10000 < p.value) (v : Lucas.product ps = n)
    (f : Nat) (bad : 1 < f ∧ f < n ∧ f ∣ n) (h : test t n d s a = true) :
    Tested t n := by
  simp only [test, Bool.and_eq_true, decide_eq_true_eq, Bool.not_eq_true',
    Bool.eq_false_iff] at h
  obtain ⟨⟨⟨lo,hi,odd,lim,eq,m,entry,slot⟩,yes⟩,no⟩ := h
  have clear := passesDivisions ps large v
  have domain : Sieve.TestDomain n := by
    refine ⟨by omega, by omega, by omega, ?_⟩
    intro p hp
    obtain ⟨hp,hl⟩ := Sieve.trial_members p hp
    exact clear p hp (by omega)
  have start := (check_spec lim).mp yes
  have reject : ¬ StrongTest.passes n (selected t n) d s := by
    rw [entry, ← check_spec lim]
    exact no
  refine ⟨⟨lo,hi⟩,odd,domain,clear,?_,⟨d,s,eq,m,start⟩,?_,?_⟩
  · intro hp
    have := hp.2 f bad.2.2
    omega
  · rw [pair_eq _ domain, StrongTest.pair_iff eq m]
    exact fun r => reject r.2
  · rw [pair_eq _ domain, StrongTest.pair_iff eq m]
    by_cases key : index (UInt64.ofNat n) = 70807
    · have e : selected (plus t) n = 2 := by rw [selected,plus,if_pos key]; rfl
      rw [e]
      exact ⟨fun _ => slot.mp key, fun _ => ⟨start,start⟩⟩
    · have e : selected (plus t) n = selected t n := by
        simp [selected, plus, key]
      rw [e]
      exact ⟨fun r => False.elim (reject r.2), fun v => False.elim (key (slot.mpr v))⟩

/-- Exactly which points of a given norm are accepted? The test on
    the axis is different. We will exclude the axis separately. -/
theorem at_site {t : Table} {n : Nat} {z : Point} {f : Nat → Int}
    (h : Tested t n) (valid : Sieve.ValidRoots f)
    (here : normSq z = n) (side : 0 < z.1 ∧ z.1 ≤ z.2) :
    ¬ GPrime z ∧ FalseBridge.OneRound f z ∧ ¬ FalseBridge.Both f t z ∧
    (FalseBridge.Both f (plus t) z ↔ n = FalseBridge.n) := by
  have num : (normSq z).toNat = n := by omega
  have iff (g : Nat → Prop) :
      Sieve.Accepted f g FalseBridge.inner FalseBridge.outer z ↔ g n := by
    have span := h.span
    have mod4 := h.mod4
    have inside : FalseBridge.inner^2 ≤ normSq z ∧ normSq z ≤ FalseBridge.outer^2 := by
      unfold FalseBridge.inner FalseBridge.outer
      omega
    constructor
    · intro ok
      rcases ok.2.2.2.2.2 with ⟨ax,_⟩ | ⟨_,two | ⟨_,yes⟩⟩
      · omega
      · omega
      · exact num ▸ yes
    · intro good
      have keep := (Sieve.off_axis_iff (w := z) valid (by omega)).mpr (num.symm ▸ h.screen)
      exact ⟨keep,by omega,side.2,inside.1,inside.2,.inr ⟨by omega,.inr ⟨by omega,
        by rw [num]; exact good⟩⟩⟩
  refine ⟨?_, (iff _).mpr h.first, fun yes => h.second ((iff _).mp yes),
    (iff _).trans h.again⟩
  rintro (⟨_,_,hp⟩ | ⟨ax,_⟩ | ⟨ax,_⟩)
  · rw [num] at hp
    exact h.composite hp
  · omega
  · omega

end TileOp.Landings
