import TileOp.Barrier
import TileOp.Frontier
import TileOp.Sieve
import TileOp.PrimeCertificate
import TileOp.Walk

/-!
# A one-sided independent check at K = 36 and K = 40

To check a negative it suffices to leave every Gaussian prime in the
graph. A composite that passes the filters can add a route, but cannot
destroy one. Thus a negative survives removal of the extra vertices.
A positive still needs its own primality evidence.

This file proves the implication for a mathematical graph. It neither
assumes that Fermat survivors are prime nor asserts that any particular
execution built or searched the prescribed graph.
-/

namespace TileOp.Overgraph

open Radial

/-! ## Why a Fermat filter never removes a prime

Multiplication by a nonzero residue permutes 1, …, p−1. Multiply all
the entries, then cancel their product modulo p.
-/

variable {p a x y : Nat}

private theorem product_dvd (hp : IsPrime p) : p ∣ x * y ↔ p ∣ x ∨ p ∣ y := by
  rw [← Int.ofNat_dvd, Int.natCast_mul, Sieve.prime_dvd_mul hp,
    Int.ofNat_dvd, Int.ofNat_dvd]

private theorem cancel (hp : IsPrime p) (unit : ¬ p ∣ a)
    (eq : a * x % p = a * y % p) : x % p = y % p := by
  have lift (s t : Nat) : s % p = t % p ↔ (p : Int) ∣ (s : Int) - t := by
    rw [← Int.ofNat_inj, Int.natCast_emod, Int.natCast_emod,
      Int.emod_eq_emod_iff_emod_sub_eq_zero, Int.dvd_iff_emod_eq_zero]
  have h := (lift _ _).mp eq
  rw [Int.natCast_mul, Int.natCast_mul, ← Int.mul_sub, Sieve.prime_dvd_mul hp] at h
  exact (lift _ _).mpr (h.resolve_left fun d => unit (Int.ofNat_dvd.mp d))

private def product : List Nat → Nat
  | [] => 1
  | x :: xs => x * product xs

private theorem perm_product {xs ys : List Nat} (h : xs.Perm ys) :
    product xs = product ys := by
  induction h with
  | nil => rfl
  | cons _ _ ih => rw [product, product, ih]
  | swap a b xs => rw [product, product, product, product, Nat.mul_left_comm]
  | trans _ _ ih₁ ih₂ => exact ih₁.trans ih₂

private theorem permutation {xs ys : List Nat} (unique : xs.Nodup) (sub : xs ⊆ ys)
    (size : xs.length = ys.length) : xs.Perm ys := by
  induction xs generalizing ys with
  | nil =>
    rw [List.length_nil] at size
    exact List.eq_nil_of_length_eq_zero size.symm ▸ List.Perm.nil
  | cons x xs ih =>
    obtain ⟨absent, tail⟩ := List.nodup_cons.mp unique
    have mem : x ∈ ys := sub List.mem_cons_self
    have less : xs ⊆ ys.erase x := by
      intro z hz
      have ne : z ≠ x := fun eq => absent (eq ▸ hz)
      exact (List.mem_erase_of_ne ne).mpr (sub (List.mem_cons_of_mem _ hz))
    have len : xs.length = (ys.erase x).length := by
      rw [List.length_erase_of_mem mem]
      rw [List.length_cons] at size
      omega
    exact (List.Perm.cons x (ih tail less len)).trans (List.perm_cons_erase mem).symm

private theorem product_unit (hp : IsPrime p) {xs : List Nat}
    (units : ∀ z ∈ xs, ¬ p ∣ z) : ¬ p ∣ product xs := by
  induction xs with
  | nil =>
    intro h
    have := Nat.eq_one_of_dvd_one h
    have := hp.1
    omega
  | cons z zs ih =>
    rw [product, product_dvd hp]
    rintro (h | h)
    · exact units z List.mem_cons_self h
    · exact ih (fun u hu => units u (List.mem_cons_of_mem _ hu)) h

private theorem scaled_product (a p : Nat) (xs : List Nat) :
    product (xs.map fun z => a * z % p) % p = product xs * a ^ xs.length % p := by
  induction xs with
  | nil => simp [product]
  | cons z zs ih =>
    rw [List.map_cons, product, Nat.mod_mul_mod, ← Nat.mul_mod_mod, ih,
      Nat.mul_mod_mod, product, List.length_cons, Nat.pow_succ]
    congr 1
    grind

/-- Fermat's little theorem, in the form needed for the screening test. -/
theorem fermat (hp : IsPrime p) (unit : ¬ p ∣ a) : a ^ (p - 1) % p = 1 := by
  let xs := List.range' 1 (p - 1)
  let f := fun z => a * z % p
  have hp' := hp.1
  have mem (z : Nat) : z ∈ xs ↔ 0 < z ∧ z < p := by
    simp only [xs, List.mem_range', Nat.one_mul]
    constructor
    · rintro ⟨i,hi,rfl⟩
      omega
    · intro h
      exact ⟨z - 1, by omega, by omega⟩
  have units (z : Nat) (hz : z ∈ xs) : ¬ p ∣ z := by
    have ⟨pos, lt⟩ := (mem z).mp hz
    exact fun d => Nat.not_le.mpr lt (Nat.le_of_dvd pos d)
  have sub : xs.map f ⊆ xs := by
    intro z hz
    obtain ⟨u,hu,rfl⟩ := List.mem_map.mp hz
    apply (mem _).mpr
    refine ⟨Nat.pos_of_ne_zero ?_, Nat.mod_lt _ (by omega)⟩
    intro he
    exact units u hu (((product_dvd hp).mp (Nat.dvd_of_mod_eq_zero he)).resolve_left unit)
  have unique : (xs.map f).Nodup := by
    apply List.pairwise_map.mpr
    apply List.Pairwise.imp_of_mem _ (show xs.Nodup from List.nodup_range' 1)
    intro u v hu hv ne eq
    have same := cancel hp unit eq
    rw [Nat.mod_eq_of_lt ((mem u).mp hu).2, Nat.mod_eq_of_lt ((mem v).mp hv).2] at same
    exact ne same
  have perm := permutation unique sub (List.length_map ..)
  have eq : product xs * a ^ (p - 1) % p = product xs * 1 % p := by
    have len : xs.length = p - 1 := List.length_range'
    rw [← len, ← scaled_product, perm_product perm, Nat.mul_one]
  simpa only [Nat.mod_eq_of_lt (show 1 < p by omega)] using
    cancel hp (product_unit hp units) eq

/-- Repeated squaring with an explicit bound on the exponent. -/
theorem fermat_residue {k : Nat} (hp : IsPrime p) (unit : ¬ p ∣ a)
    (fits : p - 1 < 2 ^ k) : Lucas.residue k p a (p - 1) = 1 := by
  rw [Lucas.residue_eq _ _ _ _ fits, fermat hp unit]

/-! ## The set of retained lattice sites -/

variable {r R T K M : Int} {limit : Nat} {u v : Point}

/-- Exact trial division through the square root, for the axis only. -/
def Trial (n : Nat) : Prop :=
  2 ≤ n ∧ ∀ d : Fin (Grid.floorRoot n + 1), 2 ≤ d.val → ¬ d.val ∣ n

theorem trial_iff (n : Nat) : Trial n ↔ IsPrime n := by
  obtain ⟨low, high⟩ := Grid.floorRoot_spec n
  constructor
  · exact fun h => Boundary.prime_by_trial h.1 high h.2
  · refine fun prime => ⟨prime.1, ?_⟩
    intro d hd divides
    have le : d.val ≤ Grid.floorRoot n := by omega
    have := Nat.mul_le_mul le le
    have := Nat.mul_le_mul_left d.val hd
    have := prime.2 _ divides
    omega

/-- The additional ceiling r²−1 makes the sieve safe even if the requested
    cutoff exceeds the smallest possible prime norm. -/
def Divisor (r : Int) (limit d : Nat) : Prop :=
  IsPrime d ∧ d % 2 = 1 ∧ d ≤ min limit ((r ^ 2).toNat - 1)

def Screened (r : Int) (limit : Nat) (z : Point) : Prop :=
  ∀ d, Divisor r limit d → ¬ d ∣ (normSq z).toNat

/-- These are equivalent ways of finding the excluded residue classes.
    Split primes give two lines. An inert prime has to divide both coordinates. -/
def Masks (root : Nat → Int) (r : Int) (limit : Nat) (z : Point) : Prop :=
  (∀ d, Divisor r limit d → d % 4 = 1 →
    ¬ (z.2 % d = (root d * z.1) % d ∨ z.2 % d = (-(root d * z.1)) % d)) ∧
  (∀ d, Divisor r limit d → d % 4 = 3 →
    ¬ ((d : Int) ∣ z.1 ∧ (d : Int) ∣ z.2))

theorem masks_iff {root : Nat → Int}
    (valid : ∀ d, Divisor r limit d → d % 4 = 1 → (d : Int) ∣ root d ^ 2 + 1) :
    Masks root r limit u ↔ Screened r limit u := by
  have norm (d : Nat) : d ∣ (normSq u).toNat ↔ (d : Int) ∣ u.1 ^ 2 + u.2 ^ 2 := by
    rw [← Int.ofNat_dvd, Int.toNat_of_nonneg (normSq_nonneg u)]
    rfl
  constructor
  · rintro ⟨split, inert⟩ d hd divides
    rcases (show d % 4 = 1 ∨ d % 4 = 3 by have := hd.2.1; omega) with one | three
    · exact split d hd one ((Sieve.split_rule hd.1 (valid d hd one) _ _).mp ((norm _).mp divides))
    · exact inert d hd three ((Sieve.inert_rule hd.1 three _ _).mp ((norm _).mp divides))
  · intro screen
    constructor
    · intro d hd one hit
      exact screen d hd ((norm _).mpr ((Sieve.split_rule hd.1 (valid d hd one) _ _).mpr hit))
    · intro d hd three hit
      exact screen d hd ((norm _).mpr ((Sieve.inert_rule hd.1 three _ _).mpr hit))

theorem exact_masks : Masks Sieve.findRoot r limit u ↔ Screened r limit u :=
  masks_iff fun _ hd one => (Sieve.findRoot_spec hd.1 one).2.2

def Fermat (n : Nat) : Prop := 2 ^ (n - 1) % n = 1

theorem fermat_test (n : Nat) (fits : n < 2 ^ 64) :
    Lucas.residue 64 n 2 (n - 1) = 1 ↔ Fermat n := by
  rw [Lucas.residue_eq _ _ _ _ (by omega)]
  rfl

/-! ## Integer Montgomery powering -/

namespace Montgomery

/-!
Use a radix B and an odd modulus m. The low word of t is t % B and
the high word is t / B. The carried value z lies in [0,2m) and represents
x when z ≡ Bx (mod m). The reduction lemma works at any positive radix
with an inverse of m. The batch check below takes B = 2^64.
-/

variable {m B a d c t z x : Int}

private theorem wrap (n b : Int) : b ∣ n % b - n :=
  Int.dvd_iff_emod_eq_zero.mpr
    (Int.emod_eq_emod_iff_emod_sub_eq_zero.mp (Int.emod_emod n b))

private theorem scale {u v : Int} (h : u ∣ v) (w : Int) : u ∣ v * w :=
  Int.dvd_trans h (Int.dvd_mul_right _ _)

def next (B m a : Int) := (a * (2 - a*m)) % B

/-- Newton's update squares the error before reduction to one word. -/
theorem improve (h : d ∣ m*a-1) (step : c ∣ d*d) (fit : c ∣ B) :
    c ∣ m * next B m a - 1 := by
  let v := a * (2 - a*m)
  have eq : m * next B m a - 1 = (v % B - v)*m - (m*a-1)*(m*a-1) := by
    unfold next v
    grind
  rw [eq]
  exact Int.dvd_sub (scale (Int.dvd_trans fit (wrap v B)) m)
    (Int.dvd_trans step (Int.mul_dvd_mul h h))

def radix : Int := 2 ^ 64

def approx (m : Int) : Nat → Int
  | 0 => m
  | k+1 => next radix m (approx m k)

theorem inverse (odd : m % 2 = 1) : radix ∣ m * approx m 5 - 1 := by
  have h0 : (2 : Int)^3 ∣ m * approx m 0 - 1 := by
    obtain ⟨k,eq | eq⟩ : ∃ k : Int, m = 4*k + 1 ∨ m = 4*k - 1 :=
      ⟨(m+1)/4, by omega⟩
    · rw [approx,eq]
      exact ⟨2*k*k+k,by grind⟩
    · rw [approx,eq]
      exact ⟨2*k*k-k,by grind⟩
  have h1 : (2 : Int)^6 ∣ m * approx m 1 - 1 := improve h0 (by decide) (by decide)
  have h2 : (2 : Int)^12 ∣ m * approx m 2 - 1 := improve h1 (by decide) (by decide)
  have h3 : (2 : Int)^24 ∣ m * approx m 3 - 1 := improve h2 (by decide) (by decide)
  have h4 : (2 : Int)^48 ∣ m * approx m 4 - 1 := improve h3 (by decide) (by decide)
  exact improve h4 (by decide) (Int.dvd_refl _)

def correction (B a t : Int) := ((t % B) * a) % B

def reduce (B m a t : Int) := m + t / B - correction B a t * m / B

/-- The two low words agree, so subtracting the high words performs
    an exact division. The extra m keeps the subtraction nonnegative. -/
theorem reduction (modulus : 0 < m) (base : 0 < B) (inv : B ∣ m*a-1)
    (low : 0 ≤ t) (high : t < m*B) :
    0 ≤ reduce B m a t ∧ reduce B m a t < 2*m ∧ m ∣ reduce B m a t * B - t := by
  let q := correction B a t
  have q0 : 0 ≤ q := Int.emod_nonneg _ (by omega)
  have qB : q < B := Int.emod_lt_of_pos _ base
  have high' : q*m < m*B := by
    rw [Int.mul_comm m]
    exact Int.mul_lt_mul_of_pos_right qB modulus
  have := Int.ediv_lt_of_lt_mul base high
  have := Int.ediv_lt_of_lt_mul base high'
  have := Int.ediv_nonneg low (Int.le_of_lt base)
  have := Int.ediv_nonneg (Int.mul_nonneg q0 (Int.le_of_lt modulus)) (Int.le_of_lt base)
  change 0 ≤ m+t/B-q*m/B ∧ m+t/B-q*m/B < 2*m ∧ _
  refine ⟨by omega,by omega,?_⟩
  have d : B ∣ q - t*a := by
    rw [show q - t*a = (q - t%B*a) + (t%B-t)*a by grind]
    exact Int.dvd_add (wrap _ _) (scale (wrap t B) a)
  have same : q*m % B = t % B := by
    rw [Int.emod_eq_emod_iff_emod_sub_eq_zero,← Int.dvd_iff_emod_eq_zero,
      show q*m - t = (q-t*a)*m + (m*a-1)*t by grind]
    exact Int.dvd_add (scale d _) (scale inv _)
  have eq : B*(t/B) - B*(q*m/B) = t - q*m := by
    have := Int.ediv_add_emod t B
    have := Int.ediv_add_emod (q*m) B
    omega
  refine ⟨B-q,?_⟩
  change (m+t/B-q*m/B)*B - t = m*(B-q)
  grind

/-- Invertibility of m modulo B also allows cancellation of B modulo m. -/
private theorem cancel_radix (inv : B ∣ m*a-1) (h : m ∣ x*B) : m ∣ x := by
  obtain ⟨k,hk⟩ := inv
  have eq : x = m*(a*x) - x*B*k := by
    rw [show x*B*k = x*(B*k) by grind,← hk]
    grind
  exact eq ▸ (show m ∣ m*(a*x)-x*B*k from
    Int.dvd_sub (Int.dvd_mul_right _ _) (scale h k))

def Holds (B m x z : Int) : Prop := 0 ≤ z ∧ z < 2*m ∧ m ∣ z - x*B

def one (B m : Int) := (B-m) % m

def factor (bit : Bool) : Int := if bit then 2 else 1

def step (B m a z : Int) (bit : Bool) := reduce B m a (z * (z * factor bit))

/-- Squaring and optionally doubling consumes one exponent bit.
    The shifted word fits in one word and the product in two. -/
theorem bit_step (modulus : 0 < m) (room : 8*m < B) (inv : B ∣ m*a-1)
    (before : Holds B m x z) (bit : Bool) :
    z * factor bit < B ∧ z * (z * factor bit) < B*B ∧
    Holds B m (x*x*factor bit) (step B m a z bit) := by
  obtain ⟨low,high,repr⟩ := before
  have h : 1 ≤ factor bit ∧ factor bit ≤ 2 := by cases bit <;> decide
  have shift := Int.mul_le_mul_of_nonneg_left h.2 low
  have positive := Int.mul_nonneg low (show 0 ≤ factor bit by omega)
  let t := z * (z * factor bit)
  have lower : 0 ≤ t := Int.mul_nonneg low positive
  have bound : t < m*B := by
    have lead := Int.mul_le_mul_of_nonneg_left shift low
    have strict := Int.mul_self_lt_mul_self low high
    have fit := Int.mul_lt_mul_of_pos_left room modulus
    have eq : (2*m)*(2*m)*2 = m*(8*m) := by grind
    have eq' : z*(z*2) = z*z*2 := by grind
    unfold t
    omega
  obtain ⟨h₀,h₁,d⟩ := reduction modulus (by omega) inv lower bound
  refine ⟨by omega, Int.lt_trans bound (Int.mul_lt_mul_of_pos_right (by omega) (by omega)),
    h₀,h₁,cancel_radix inv ?_⟩
  have eq : (step B m a z bit - x*x*factor bit*B)*B =
      reduce B m a t * B - t + (z-x*B)*((z+x*B)*factor bit) := by
    unfold step t
    grind
  rw [eq]
  exact Int.dvd_add d (scale repr _)

def Accepts (B m z : Int) := z = one B m ∨ z = one B m + m

theorem accepts_iff (modulus : 1 < m) (inv : B ∣ m*a-1) (state : Holds B m x z) :
    Accepts B m z ↔ x % m = 1 := by
  obtain ⟨low,high,repr⟩ := state
  have eq : Accepts B m z ↔ z % m = B % m := by
    unfold Accepts one
    rw [Int.sub_emod_right]
    constructor
    · rintro (rfl | rfl)
      · rw [Int.emod_emod]
      · rw [Int.add_emod_right, Int.emod_emod]
    · intro e
      by_cases small : z < m
      · exact .inl ((Int.emod_eq_of_lt low small).symm.trans e)
      · have same : z-m = B%m := by
          rw [← Int.emod_eq_of_lt (show 0 ≤ z-m by omega) (by omega : z-m < m),
            Int.sub_emod_right,e]
        exact .inr (by omega)
  have last : x % m = 1 ↔ m ∣ x-1 := by
    rw [Int.dvd_iff_emod_eq_zero,← Int.emod_eq_emod_iff_emod_sub_eq_zero,
      Int.emod_eq_of_lt (by decide) modulus]
  rw [eq, Int.emod_eq_emod_iff_emod_sub_eq_zero, ← Int.dvd_iff_emod_eq_zero, last]
  constructor
  · intro h
    apply cancel_radix inv
    rw [show (x-1)*B = (z-B)-(z-x*B) by grind]
    exact Int.dvd_sub h repr
  · intro h
    rw [show z-B = (z-x*B)+(x-1)*B by grind]
    exact Int.dvd_add repr (scale h B)

/-- Most significant bit first, with leading zeroes shared across lanes. -/
def lane (B m a : Int) (e k : Nat) : Int :=
  ((List.range k).reverse.map e.testBit).foldl (step B m a) (one B m)

theorem lane_correct (modulus : 0 < m) (room : 8*m < B) (inv : B ∣ m*a-1)
    {e k : Nat} (fits : e < 2 ^ k) :
    Holds B m ((2 ^ e : Nat) : Int) (lane B m a e k) := by
  induction k generalizing e with
  | zero =>
    have zero : e = 0 := by omega
    rw [zero]
    change Holds B m 1 (one B m)
    rw [one,Int.sub_emod_right]
    have := Int.emod_lt_of_pos B modulus
    exact ⟨Int.emod_nonneg _ (by omega),by omega,by rw [Int.one_mul]; exact wrap B m⟩
  | succ k ih =>
    have update : lane B m a e (k+1) =
        step B m a (lane B m a (e/2) k) (e.testBit 0) := by
      simp only [lane,List.range_succ_eq_map,List.reverse_cons,← List.map_reverse,
        List.map_append,List.map_map,Function.comp_def,Nat.testBit_succ,
        List.foldl_append,List.map_cons,List.map_nil,List.foldl_cons,List.foldl_nil]
    rw [Nat.pow_succ] at fits
    have prev := ih ((Nat.div_lt_iff_lt_mul (by decide : 0 < 2)).mpr fits)
    have eq : ((2 ^ e : Nat) : Int) =
        ((2 ^ (e/2) : Nat) : Int) * ((2 ^ (e/2) : Nat) : Int) * factor (e.testBit 0) := by
      have bits : 2 ^ e = 2 ^ (e/2) * 2 ^ (e/2) * 2 ^ (e%2) := by
        rw [← Nat.pow_add,← Nat.pow_add,show e/2 + e/2 + e%2 = e by omega]
      rw [bits,Int.natCast_mul,Int.natCast_mul,Nat.testBit_zero,factor]
      by_cases even : e%2 = 0
      · simp [even]
      · simp [show e%2 = 1 by omega]
    rw [update,eq]
    exact (bit_step modulus room inv prev _).2.2

/-- Wrapping the product and subtraction before the final multiply gives
    the same inverse update. All three are single-word operations. -/
theorem wrapped_next (B m a : Int) :
    a * ((2 - (a*m)%B)%B) % B = next B m a := by
  unfold next
  have same : (2 - (a*m)%B)%B = (2-a*m)%B := by
    rw [Int.sub_emod,Int.emod_emod,← Int.sub_emod]
  rw [same,Int.mul_emod,Int.emod_emod,← Int.mul_emod]

def mask : List Nat → Nat
  | [] => 0
  | n :: ns => (n-1) ||| mask ns

private theorem covers {n : Nat} {ns : List Nat} (mem : n ∈ ns) : n-1 ≤ mask ns := by
  apply Nat.le_of_testBit
  intro i set
  induction ns with
  | nil => contradiction
  | cons x xs ih =>
    rw [mask,Nat.testBit_or]
    rcases List.mem_cons.mp mem with rfl | tail
    · simp [set]
    · simp [ih tail]

def Domain (n : Nat) : Prop := 3 ≤ n ∧ n < 2 ^ 60 ∧ n % 2 = 1

/-- The off-axis norm lies in a single lane's domain at every supported radius. -/
theorem norm_domain {u : Radial.Point} {R : Int} (x0 : 0 < u.1) (xy : u.1 < u.2)
    (diff : u.1 % 2 ≠ u.2 % 2) (high : Radial.normSq u ≤ R^2)
    (lo : 0 ≤ R) (hi : R ≤ 1000000000) : Domain (Radial.normSq u).toNat := by
  have odd : ¬ (2 : Int) ∣ u.1 ^ 2 + u.2 ^ 2 := fun h => diff ((Sieve.parity_rule _ _).mp h)
  rw [Int.dvd_iff_emod_eq_zero] at odd
  have := Radial.sq_mono (by decide : (0 : Int) ≤ 1) x0
  have := Radial.sq_mono (by decide : (0 : Int) ≤ 2) (show 2 ≤ u.2 by omega)
  have := Radial.sq_mono lo hi
  unfold Domain Radial.normSq at *
  omega

/-- A batch uses the largest required bit position for every exponent.
    Leading zeroes do not affect the result. This covers partial batches
    and a single lane as well. -/
theorem batch {n : Nat} {ns : List Nat} (valid : ∀ p ∈ ns, Domain p) (mem : n ∈ ns) :
    let k := (mask ns).log2 + 1
    0 < mask ns ∧ k ≤ 60 ∧
      (Accepts radix n (lane radix n (approx n 5) (n-1) k) ↔ Fermat n) := by
  obtain ⟨low,high,odd⟩ := valid _ mem
  have le := covers mem
  have size : ∀ xs, (∀ p ∈ xs, Domain p) → mask xs < 2^60 := by
    intro xs
    induction xs with
    | nil => exact fun _ => by decide
    | cons b bs ih =>
      intro h
      have := (h b List.mem_cons_self).2.1
      exact Nat.or_lt_two_pow (by omega) (ih fun p hp => h p (List.mem_cons_of_mem _ hp))
  have inv := inverse (m := n) (by omega)
  have fits := Nat.lt_of_le_of_lt le Nat.lt_log2_self
  have state := lane_correct (by omega : 0 < (n : Int)) (by unfold radix; omega) inv fits
  refine ⟨by omega,(Nat.log2_lt (by omega)).mpr (size ns valid),?_⟩
  rw [accepts_iff (by omega) inv state,← Int.natCast_emod]
  exact Int.ofNat_inj

end Montgomery

/-- The only dependence on the radii is through the lower sieve cutoff.
    The same predicate can be used at every outer radius. -/
def Candidate (r : Int) (limit : Nat) (z : Point) : Prop :=
  (z.1 = 0 ∧ 0 < z.2 ∧ z.2.toNat % 4 = 3 ∧ Trial z.2.toNat) ∨
  z = (1,1) ∨
  (0 < z.1 ∧ z.1 < z.2 ∧ z.1 % 2 ≠ z.2 % 2 ∧
    Screened r limit z ∧ Fermat (normSq z).toNat)

/-- A prime of norm at least r² survives every filter. The axis uses the
    coordinate itself, since the norm there is a square. -/
theorem survives (hr : 1 ≤ r) (h : Ring (Oct GPrime) r R u) : Candidate r limit u := by
  obtain ⟨⟨prime, x0, xy⟩, lo, _⟩ := h
  have positive : 0 < r ^ 2 := by
    have := sq_mono (by decide : (0 : Int) ≤ 1) hr
    omega
  rcases prime with ⟨off, _, pn⟩ | ⟨axis, prime, three⟩ | ⟨zero, _, three⟩
  · by_cases large : 2 < (normSq u).toNat
    case neg =>
      have high : u.2 ≤ 1 := by
        apply Int.le_of_not_gt
        intro gt
        have := sq_mono (by decide : (0 : Int) ≤ 2) (show 2 ≤ u.2 by omega)
        have := sq_nonneg u.1
        unfold normSq at large
        omega
      exact .inr (.inl (Prod.ext (by dsimp; omega) (by dsimp; omega)))
    have two : ¬ 2 ∣ (normSq u).toNat := fun d => by have := pn.2 2 d; omega
    have diff : u.1 % 2 ≠ u.2 % 2 := by
      intro same
      apply two
      rw [← Int.ofNat_dvd, Int.toNat_of_nonneg (normSq_nonneg u)]
      exact (Sieve.parity_rule _ _).mpr same
    have strict : u.1 < u.2 := by omega
    have unit : ¬ (normSq u).toNat ∣ 2 :=
      fun h => Nat.not_le.mpr large (Nat.le_of_dvd (by decide) h)
    refine .inr (.inr ⟨by omega, strict, diff, ?_, fermat pn unit⟩)
    rintro d ⟨hp, _, bound⟩ divides
    have := hp.1
    have := pn.2 d divides
    omega
  · have y : u.2.toNat = u.2.natAbs := by omega
    have := prime.1
    exact .inl ⟨axis, by omega, y.symm ▸ three, (trial_iff _).mpr (y.symm ▸ prime)⟩
  · omega

/-- On the off-axis parity list the root masks and the batch test
    compute exactly the remaining two conditions of the site predicate. -/
theorem lane_iff {root : Nat → Int} {ns : List Nat}
    (roots : ∀ d, Divisor r limit d → d % 4 = 1 → (d : Int) ∣ root d ^ 2 + 1)
    (valid : ∀ n ∈ ns, Montgomery.Domain n) (member : (normSq u).toNat ∈ ns)
    (x0 : 0 < u.1) (xy : u.1 < u.2) (odd : u.1 % 2 ≠ u.2 % 2) :
    let n := (normSq u).toNat
    let bits := (Montgomery.mask ns).log2 + 1
    Candidate r limit u ↔ Masks root r limit u ∧
      Montgomery.Accepts Montgomery.radix n (Montgomery.lane Montgomery.radix n
        (Montgomery.approx n 5) (n-1) bits) := by
  have neq : u ≠ (1,1) := by rintro rfl; simp at xy
  dsimp only
  rw [masks_iff roots,(Montgomery.batch valid member).2.2]
  simp [Candidate,show u.1 ≠ 0 by omega,neq,x0,xy,odd]

/-- Closed clipping in the canonical octant. -/
def Sites (r R : Int) (limit : Nat) : Point → Prop :=
  Ring (Oct (Candidate r limit)) r R

theorem retained (hr : 1 ≤ r) (h : Ring (Oct GPrime) r R u) : Sites r R limit u :=
  ⟨⟨survives hr h, h.1.2⟩, h.2⟩

/-! ## The integer column loops -/

private theorem factor {n : Nat} (h : 2 ≤ n) : ∃ p, IsPrime p ∧ p ∣ n := by
  induction n using Nat.strongRecOn with
  | ind n ih =>
    by_cases prime : IsPrime n
    · exact ⟨n,prime,Nat.dvd_refl n⟩
    have bad : ∃ d, d ∣ n ∧ d ≠ 1 ∧ d ≠ n := by
      apply Classical.byContradiction
      intro none
      apply prime
      refine ⟨h,?_⟩
      intro d hd
      by_cases one : d = 1
      · exact .inl one
      exact .inr (Classical.byContradiction fun ne => none ⟨d,hd,one,ne⟩)
    obtain ⟨d,divides,one,neq⟩ := bad
    have lt := Nat.le_of_dvd (by omega) divides
    have pos := Nat.pos_of_dvd_of_pos divides (by omega)
    obtain ⟨p,hp,pd⟩ := ih d (by omega) (by omega)
    exact ⟨p,hp,Nat.dvd_trans pd divides⟩

/-- A prime list through the square root suffices for the axis. -/
theorem trial_primes (n : Nat) :
    Trial n ↔ 2 ≤ n ∧ ∀ p, IsPrime p → p * p ≤ n → ¬ p ∣ n := by
  constructor
  · rintro ⟨h,clear⟩
    refine ⟨h,fun p hp le => clear ⟨p,?_⟩ hp.1⟩
    exact Nat.lt_succ_of_le (Grid.le_floorRoot.mpr le)
  · rintro ⟨h,clear⟩
    refine ⟨h,?_⟩
    intro d hd dvd
    obtain ⟨p,hp,pd⟩ := factor hd
    have le := Nat.le_of_dvd (by omega) pd
    exact clear p hp (Grid.le_floorRoot.mp (by omega)) (Nat.dvd_trans pd dvd)

/-- The last x-column is included. In it, as in every other column, the
    lower endpoint is rounded up and the upper endpoint is rounded down. -/
theorem column_iff (r R limit x y : Nat) :
    Sites r R limit (x,y) ↔
      x < Grid.floorRoot (R*R/2) + 1 ∧ Grid.lower r x ≤ y ∧ y ≤ Grid.upper R x ∧
      Candidate r limit (x,y) := by
  have xy : Sites r R limit (x,y) ↔
      Candidate r limit (x,y) ∧ Grid.InOctant r R x y := by
    unfold Sites Ring Oct Grid.InOctant normSq
    simp only [Int.natCast_nonneg, true_and, Int.ofNat_le, ← Int.natCast_pow,
      ← Int.natCast_add, Nat.pow_succ, Nat.pow_zero, Nat.one_mul, and_assoc]
  rw [xy,Nat.lt_succ_iff,Grid.le_floorRoot]
  constructor
  · rintro ⟨keep,h⟩
    have := h.diagonal
    obtain ⟨_,lo,hi⟩ := Grid.section_bounds.mp h
    exact ⟨by omega,lo,hi,keep⟩
  · rintro ⟨le,lo,hi,keep⟩
    exact ⟨keep,Grid.section_bounds.mpr ⟨by omega,lo,hi⟩⟩

def firstOdd (lo x : Nat) := if lo % 2 = x % 2 then lo + 1 else lo

theorem odd_iff (lo hi x y : Nat) :
    lo ≤ y ∧ y ≤ hi ∧ y % 2 ≠ x % 2 ↔
    firstOdd lo x ≤ hi ∧ ∃ i, i < (hi - firstOdd lo x) / 2 + 1 ∧
      y = firstOdd lo x + 2*i := by
  unfold firstOdd
  split <;> constructor
  all_goals first
    | rintro ⟨_,i,_,_⟩; omega
    | intro h; exact ⟨by omega, (y-lo)/2, by omega, by omega⟩

/-- Move from the first integer in a residue class to the first offset
    with the correct parity. Divide that offset by two to index the row. -/
def firstStrike (d start target : Nat) : Nat :=
  let s := start % d
  let t := (if s ≤ target then target else target + d) - s
  (if t % 2 = 1 then t + d else t) / 2

theorem first_strike {d start target : Nat} (odd : d % 2 = 1) (small : target < d) :
    firstStrike d start target < d ∧
      (start + 2 * firstStrike d start target) % d = target := by
  rw [← Nat.mod_add_mod start]
  have hs := Nat.mod_lt start (show 0 < d by omega)
  have easy (a : Nat) (h : a = target ∨ a = target + d ∨ a = target + d + d) :
      a % d = target := by
    rcases h with rfl | rfl | rfl <;> simp [Nat.mod_eq_of_lt small]
  unfold firstStrike
  dsimp only
  split <;> split <;> exact ⟨by omega,easy _ (by omega)⟩

/-- Each strike erases precisely the desired positions in the stride-two list. -/
theorem strike_iff {d start target : Nat} (prime : IsPrime d) (odd : d % 2 = 1)
    (small : target < d) (i : Nat) :
    (start + 2 * i) % d = target ↔ ∃ k, i = firstStrike d start target + d*k := by
  obtain ⟨lt,eq⟩ := first_strike (start := start) odd small
  constructor
  · intro hit
    have unit : ¬ d ∣ 2 := by
      intro h
      have := Nat.le_of_dvd (by decide) h
      have := prime.1
      omega
    have add (s a b : Nat) (h : (s+a) % d = (s+b) % d) : a % d = b % d := by
      rw [← Int.ofNat_inj,Int.natCast_emod,Int.natCast_emod,Int.natCast_add,Int.natCast_add,
        Int.emod_eq_emod_iff_emod_sub_eq_zero] at h
      rw [← Int.ofNat_inj,Int.natCast_emod,Int.natCast_emod,
        Int.emod_eq_emod_iff_emod_sub_eq_zero]
      rwa [show (s : Int) + a - (s + (b : Int)) = (a : Int) - b by omega] at h
    have found := cancel prime unit (add _ _ _ (hit.trans eq.symm))
    rw [Nat.mod_eq_of_lt lt] at found
    exact ⟨i / d, by rw [← found]; exact (Nat.mod_add_div _ _).symm⟩
  · rintro ⟨k,rfl⟩
    rw [Nat.mul_add,← Nat.add_assoc,show 2 * (d * k) = d * (2 * k) by grind]
    simpa only [Nat.add_mul_mod_self_left] using eq

def vertical (k dx : Nat) : Nat :=
  (if k = 36 then [6,5,5,5,4,3,0] else [6,6,6,5,4,3,2])[dx]?.getD 0

/-- Exact vertical extent at each horizontal offset, including zero. -/
theorem jump_iff {k : Nat} (supported : k = 36 ∨ k = 40) (u v : Point) :
    let dx := (u.1 - v.1).natAbs
    distSq u v ≤ k ↔ dx ≤ 6 ∧ (u.2 - v.2).natAbs ≤ vertical k dx := by
  have table : ∀ i : Fin 7, let x := i.val
      x*x + vertical k x * vertical k x ≤ k ∧
      k < x*x + (vertical k x + 1) * (vertical k x + 1) := by
    rcases supported with rfl | rfl <;> decide +kernel
  let x := (u.1 - v.1).natAbs
  let y := (u.2 - v.2).natAbs
  have eq : distSq u v = ((x*x+y*y : Nat) : Int) := by
    unfold distSq x y
    rw [Int.natCast_add,Int.natAbs_mul_self,Int.natAbs_mul_self]
    grind
  change distSq u v ≤ k ↔ x ≤ 6 ∧ y ≤ vertical k x
  rw [eq,Int.ofNat_le]
  constructor
  · intro h
    have bound : x ≤ 6 := by
      apply Nat.le_of_not_gt
      intro lt
      have h7 : 7 ≤ x := lt
      have := Nat.mul_le_mul h7 h7
      omega
    refine ⟨bound, Nat.le_of_not_gt ?_⟩
    intro lt
    have le : vertical k x + 1 ≤ y := lt
    have := Nat.mul_le_mul le le
    have upper : k < x*x + (vertical k x + 1) * (vertical k x + 1) := (table ⟨x,by omega⟩).2
    omega
  · rintro ⟨bound,h⟩
    have lower : x*x + vertical k x * vertical k x ≤ k := (table ⟨x,by omega⟩).1
    have := Nat.mul_le_mul h h
    omega

/-! ## The extra vertices are real

In each of the three large rings one can exhibit a composite norm that
survives even a very long trial list. Its two factors are certified by
Lucas' criterion, and a separate computation checks the base-2 residue.
-/

private def small (n : Nat) (h : 2 ≤ n := by decide)
    (no : ∀ d : Fin n, d.val ∣ n → d.val = 1 := by decide +kernel) : Lucas.Prime :=
  ⟨n, prime_by_divisors h no⟩

private def factors80 : List Lucas.Prime :=
  [small 2, small 2, small 3, small 5, small 5, small 7, small 11, small 31, small 79]

private def factors72 : List Lucas.Prime :=
  [small 2, small 2, small 2, small 2, small 3, small 3,
   small 3, small 3, small 29, small 37, small 37]

private theorem extra {b : Nat} (ha : IsPrime a) (hb : IsPrime b)
    (ha' : limit < a) (hb' : a < b) (n : (normSq u).toNat = a * b)
    (off : 0 < u.1 ∧ u.1 < u.2 ∧ u.1 % 2 ≠ u.2 % 2)
    (ring : r ^ 2 ≤ normSq u ∧ normSq u ≤ R ^ 2)
    (passes : Fermat (a * b)) : Sites r R limit u ∧ ¬ GPrime u := by
  obtain ⟨x0,xy,diff⟩ := off
  have screen : Screened r limit u := by
    rintro d ⟨prime, _, le⟩ hit
    rw [n, product_dvd prime] at hit
    have := prime.1
    rcases hit with h | h
    · have := ha.2 d h
      omega
    · have := hb.2 d h
      omega
  have keep : Candidate r limit u :=
    .inr (.inr ⟨x0,xy,diff,screen,n.symm ▸ passes⟩)
  refine ⟨⟨⟨keep,by omega,by omega⟩,ring⟩, ?_⟩
  rintro (⟨_,_,prime⟩ | ⟨axis,_,_⟩ | ⟨axis,_,_⟩)
  · rw [n] at prime
    have := prime.2 a (Nat.dvd_mul_right a b)
    have := ha.1
    have := Nat.mul_le_mul_left a hb.1
    omega
  · omega
  · omega

theorem extra80 (cut : limit < 56571901) (outer : 80015782 ≤ R) :
    normSq (30530926,73950135) = 6400759908935701 ∧
    6400759908935701 = (56571901 : Nat) * 113143801 ∧
    Sites 80000000 R limit (30530926,73950135) ∧ ¬ GPrime (30530926,73950135) := by
  have a : IsPrime 56571901 := Lucas.check_sound _ 2 factors80 (by decide +kernel)
  have b : IsPrime 113143801 := Lucas.check_sound _ 29 (small 2 :: factors80) (by decide +kernel)
  refine ⟨by decide, by decide, extra a b cut (by decide) (by decide) (by decide)
    ⟨by decide, Int.le_trans (by decide) (sq_mono (by decide) outer)⟩ ?_⟩
  exact (fermat_test _ (by decide)).mp (by decide +kernel)

theorem extra72 (cut : limit < 51452497) :
    normSq (43833511,58080480) = 5294718843617521 ∧
    5294718843617521 = (51452497 : Nat) * 102904993 ∧
    Sites 72739560 72772328 limit (43833511,58080480) ∧ ¬ GPrime (43833511,58080480) := by
  have a : IsPrime 51452497 := Lucas.check_sound _ 5 factors72 (by decide +kernel)
  have b : IsPrime 102904993 := Lucas.check_sound _ 5 (small 2 :: factors72) (by decide +kernel)
  refine ⟨by decide, by decide, extra a b cut (by decide) (by decide) (by decide) (by decide) ?_⟩
  exact (fermat_test _ (by decide)).mp (by decide +kernel)

private def factors40 : List Lucas.Prime :=
  [small 2, small 2, small 2, small 2, small 2, small 2, small 2,
   small 3, small 7, small 17, small 101, small 131]

theorem extra40 (cut : limit < 604603777) :
    normSq (282191705,807130284) = 731091453720727681 ∧
    731091453720727681 = (604603777 : Nat) * 1209207553 ∧
    Sites 855000001 855262145 limit (282191705,807130284) ∧
    ¬ GPrime (282191705,807130284) := by
  have a : IsPrime 604603777 := Lucas.check_sound _ 5 factors40 (by decide +kernel)
  have b : IsPrime 1209207553 := Lucas.check_sound _ 15 (small 2 :: factors40) (by decide +kernel)
  refine ⟨by decide, by decide, extra a b cut (by decide) (by decide) (by decide) (by decide) ?_⟩
  exact (fermat_test _ (by decide)).mp (by decide +kernel)

/-! ## The one-sided graph argument -/

variable {P Q : Point → Prop}

/-- The two collars are monotone in the set of retained sites, as is every
    edge. No comparison of vertices outside the closed annulus is needed. -/
theorem crossing_mono (keep : ∀ z, Ring P r R z → Ring Q r R z)
    (path : Crosses P K r R) : Crosses Q K r R := by
  obtain ⟨x,y,hx,hy,walk⟩ := path
  exact ⟨x,y,⟨keep x hx.1,hx.2⟩,⟨keep y hy.1,hy.2⟩,
    walk.mono fun a b e => ⟨keep a e.1, keep b e.2.1, e.2.2⟩⟩

/-- The overgraph may live entirely in the canonical octant. -/
theorem negative (keep : ∀ z, Ring (Oct GPrime) r R z → Ring P r R z)
    (no : ¬ Crosses P K r R) : ¬ Crosses GPrime K r R :=
  fun h => no (crossing_mono keep ((gaussian_crosses_iff_octant K r R).mp h))

/-- One bit per site suffices to verify a cut by local tests. -/
structure Cut (P : Point → Prop) (K r R : Int) (colour : Point → Bool) : Prop where
  inner : ∀ z, Inner P K r R z → colour z = true
  outer : ∀ z, Outer P K r R z → colour z = false
  same : ∀ a b, Edge (Ring P r R) K a b → colour a = colour b

theorem Cut.negative {colour : Point → Bool} (cut : Cut P K r R colour) :
    ¬ Crosses P K r R := by
  rintro ⟨x,y,hx,hy,path⟩
  have eq : colour x = colour y := by
    clear hy
    induction path with
    | refl => rfl
    | step _ edge ih => exact ih.trans (cut.same _ _ edge)
  exact Bool.false_ne_true ((cut.outer _ hy).symm.trans (eq.symm.trans (cut.inner _ hx)))

theorem cut_iff : (∃ colour, Cut P K r R colour) ↔ ¬ Crosses P K r R := by
  constructor
  · rintro ⟨_,cut⟩
    exact cut.negative
  · intro no
    classical
    let live := fun z => ∃ x, Inner P K r R x ∧ Reach (Edge (Ring P r R) K) x z
    refine ⟨fun z => decide (live z), ?_, ?_, ?_⟩
    · exact fun x hx => decide_eq_true ⟨x,hx,.refl⟩
    · intro y hy
      apply decide_eq_false
      rintro ⟨x,hx,path⟩
      exact no ⟨x,y,hx,hy,path⟩
    · intro a b e
      have same : live a ↔ live b := by
        constructor
        · rintro ⟨x,hx,path⟩
          exact ⟨x,hx,path.step e⟩
        · rintro ⟨x,hx,path⟩
          exact ⟨x,hx,path.step (edge_symm _ _ _ _ e)⟩
      simp only [same]

/-! ## Integer collar thresholds

The limits are floor((r + √K)²) and ceil((R − √K)²). The same closed
tests work for K = 36 and K = 40. The square-root argument can exceed
64 bits, even when the resulting thresholds fit in one word.
-/

def term (K r : Int) := Boundary.q K (r^2)
def innerLimit (K r : Int) := r^2 + K + term K r
def outerLimit (K R : Int) := R^2 + K - term K R

private theorem le_term (hk : 0 ≤ K) (r d : Int) :
    d ≤ term K r ↔ d ≤ 0 ∨ d^2 ≤ 4*K*r^2 := by
  have lo : 0 ≤ term K r := Int.natCast_nonneg _
  obtain ⟨a,b⟩ := Grid.margin_spec
    (Int.mul_nonneg (show 0 ≤ 4*K by omega) (sq_nonneg r))
  change term K r ^ 2 ≤ _ at a
  change _ < (term K r + 1)^2 at b
  constructor
  · intro h
    by_cases positive : 0 < d
    · exact .inr (Int.le_trans (sq_mono (by omega) h) a)
    · exact .inl (by omega)
  · rintro (h | h)
    · omega
    · apply Int.le_of_not_gt
      intro lt
      have := sq_mono (show 0 ≤ term K r + 1 by omega) (show term K r + 1 ≤ d by omega)
      omega

theorem inner_limit {n : Int} (hk : 0 ≤ K) :
    SqrtSumLE n (r^2) K ↔ n ≤ innerLimit K r := by
  have cut := le_term hk r (n - r^2 - K)
  have eq : 4*r^2*K = 4*K*r^2 := by grind
  unfold SqrtSumLE innerLimit
  omega

theorem outer_limit {n : Int} (hk : 0 ≤ K) (outside : K ≤ R^2) :
    SqrtSumLE (R^2) n K ↔ outerLimit K R ≤ n := by
  have cut := le_term hk R (R^2 + K - n)
  have eq : (R^2 - n - K)^2 - 4*n*K = (R^2 + K - n)^2 - 4*K*R^2 := by grind
  have lower : 2*K ≤ term K R := by
    apply (le_term hk _ _).mpr
    right
    rw [show (2*K)^2 = 4*K*K by grind]
    exact Int.mul_le_mul_of_nonneg_left outside (by omega)
  unfold SqrtSumLE outerLimit
  omega

/-- The expression under the square root, and even the initial upper
    search endpoint squared, fit in the wider intermediate. -/
theorem term_range (hk : 0 ≤ K ∧ K ≤ 40) (lo : 0 ≤ r) (hi : r ≤ 1000000000) :
    term K r < 14*r+1 ∧ 4*K*r^2 < (14*r+1)^2 ∧ (14*r+1)^2 < 2^128 ∧
    innerLimit K r < 2^64 := by
  have top := sq_mono lo hi
  have bound := Int.mul_le_mul_of_nonneg_right (show 4*K ≤ 160 by omega) (sq_nonneg r)
  have := sq_nonneg r
  have eq : (14*r+1)^2 = 196*r^2 + 28*r + 1 := by grind
  have test := le_term hk.1 r (14*r+1)
  unfold innerLimit
  omega

theorem term36 (hr : 0 ≤ r) : term 36 r = 12*r := by
  apply Boundary.q_eq_of_squares
  · omega
  · exact Int.le_of_eq (by grind)
  · have : (12*r+1)^2 = 4*36*r^2 + 24*r+1 := by grind
    omega

theorem inner36 {n : Int} (hr : 0 ≤ r) :
    SqrtSumLE n (r ^ 2) 36 ↔ n ≤ (r + 6) ^ 2 := by
  rw [inner_limit (by decide),innerLimit,term36 hr,show (r+6)^2 = r^2 + 36 + 12*r by grind]

theorem outerLimit36 (hr : 0 ≤ R) : outerLimit 36 R = (R-6)^2 := by
  rw [outerLimit,term36 hr]
  grind

theorem outer36 {n : Int} (hR : 6 ≤ R) :
    SqrtSumLE (R ^ 2) n 36 ↔ (R - 6) ^ 2 ≤ n := by
  rw [outer_limit (K := 36) (by decide) (sq_mono (by decide) hR),outerLimit36 (by omega)]

private theorem past (hk : 0 ≤ K ∧ K ≤ 40) (t : 13 ≤ T) : K < T^2 :=
  Int.lt_of_lt_of_le (show K < 13^2 by omega) (sq_mono (by decide) t)

private theorem outer_positive (hk : 0 ≤ K ∧ K ≤ 40) (t : 13 ≤ T) :
    0 < outerLimit K T := by
  have h := past hk t
  apply Int.lt_of_not_ge
  intro le
  have := sq_strict (by decide : (0 : Int) ≤ 0) (show 0 < T^2 - K by omega)
  rcases (outer_limit hk.1 (Int.le_of_lt h)).mpr le with a | a <;> simp at a <;> omega

/-- Moving the outer circle outwards never lowers the required norm.
    The first outer radius with a clear collar can be found by binary search. -/
theorem outer_monotone (hk : 0 ≤ K ∧ K ≤ 40) (t : 13 ≤ T) (le : T ≤ R) :
    outerLimit K T ≤ outerLimit K R := by
  apply (outer_limit hk.1 (Int.le_of_lt (past hk t))).mp
  have big : 13 ≤ R := by omega
  have hit := (outer_limit hk.1 (Int.le_of_lt (past hk big))).mpr
    (Int.le_refl (outerLimit K R))
  exact hit.mono (Int.le_of_lt (outer_positive hk big)) hk.1
    (sq_mono (by omega) le) (Int.le_refl _) (Int.le_refl _)

/-! ## One wide pass, many possible outer radii

Keep one vertex predicate P and start from every site in the inner
collar. A route in the wide shell might leave a smaller shell and then
return. Stop on the first visit to the smaller outer collar.
-/

def Arrived (P : Point → Prop) (K r R : Int) (z : Point) : Prop :=
  Ring P r R z ∧ ∃ x, Inner P K r R x ∧ Reach (Edge (Ring P r R) K) x z

def Upper (P : Point → Prop) (K r R M : Int) : Prop :=
  ∀ z, Arrived P K r R z → normSq z ≤ M

/-- With no inner sites the maximum is recorded as zero. -/
def Maximum (P : Point → Prop) (K r R M : Int) : Prop :=
  Upper P K r R M ∧ (M = 0 ∨ ∃ z, Arrived P K r R z ∧ normSq z = M)

theorem nested (hk : 0 ≤ K ∧ K ≤ 40) (hr : 0 < r) (gap : r + 12 < T) (le : T ≤ R) :
    Crosses P K r T ↔ ∃ z, Arrived P K r R z ∧ outerLimit K T ≤ normSq z := by
  have lower := Int.le_of_lt (past hk (show 13 ≤ T by omega))
  constructor
  · rintro ⟨x,y,hx,hy,path⟩
    have widen (z : Point) (h : Ring P r T z) : Ring P r R z :=
      ⟨h.1,h.2.1,Int.le_trans h.2.2 (sq_mono (by omega) le)⟩
    exact ⟨y,⟨widen y hy.1,x,⟨widen x hx.1,hx.2⟩,path.mono fun a b e =>
      ⟨widen a e.1, widen b e.2.1, e.2.2⟩⟩,(outer_limit hk.1 lower).mp hy.2⟩
  · rintro ⟨z,⟨wide,x,hx,path⟩,high⟩
    by_cases hit : Crosses P K r T
    · exact hit
    have start : Inner P K r T x := by
      refine ⟨⟨hx.1.1,hx.1.2.1,?_⟩,hx.2⟩
      apply Int.le_of_not_gt
      intro outside
      have tooFar := (sqrtSumLE_radii hk.1 hr (show r < T by omega)).mp
        (hx.2.mono (sq_nonneg r) hk.1 (Int.le_of_lt outside) (Int.le_refl _) (Int.le_refl _))
      exact Int.not_le.mpr (past hk (show 13 ≤ T-r by omega)) tooFar
    have guarded : Ring P r T z ∧ Reach (Edge (Ring P r T) K) x z := by
      clear high wide
      induction path with
      | refl => exact ⟨start.1,.refl⟩
      | @step a b _ edge ih =>
        have before : ¬ SqrtSumLE (T ^ 2) (normSq a) K :=
          fun h => hit ⟨x,a,start,⟨ih.1,h⟩,ih.2⟩
        have land : Ring P r T b :=
          ⟨edge.2.1.1,edge.2.1.2.1,Int.le_of_lt (landing_before_outer before edge.2.2.2)⟩
        exact ⟨land,ih.2.step ⟨ih.1,land,edge.2.2⟩⟩
    exact ⟨x,z,start,⟨guarded.1,(outer_limit hk.1 lower).mpr high⟩,guarded.2⟩

theorem by_maximum (hk : 0 ≤ K ∧ K ≤ 40) (hr : 0 < r)
    (gap : r + 12 < T) (le : T ≤ R) (maximum : Maximum P K r R M) :
    Crosses P K r T ↔ outerLimit K T ≤ M := by
  rw [nested hk hr gap le]
  constructor
  · rintro ⟨z,h,large⟩
    exact Int.le_trans large (maximum.1 z h)
  · intro high
    rcases maximum.2 with zero | ⟨z,h,eq⟩
    · have := outer_positive hk (show 13 ≤ T by omega)
      omega
    · exact ⟨z,h,eq.symm ▸ high⟩

theorem maximum_iff (hr : 0 < r) (gap : r + 12 < T) (le : T ≤ R)
    (maximum : Maximum P 36 r R M) : Crosses P 36 r T ↔ (T - 6) ^ 2 ≤ M := by
  rw [by_maximum (by decide) hr gap le maximum,outerLimit36 (by omega)]

/-- Only an upper bound on reachable norms in the wide overgraph is
    needed to rule out a crossing of the actual, possibly narrower graph.
    A separate run at radius T is unnecessary. -/
theorem exclude (hk : 0 ≤ K ∧ K ≤ 40) (hr : 0 < r) (gap : r + 12 < T) (le : T ≤ R)
    (keep : ∀ z, Ring (Oct GPrime) r R z → Ring P r R z)
    (bound : Upper P K r R M) (small : M < outerLimit K T) : ¬ Crosses GPrime K r T := by
  apply negative (P := P)
  · intro z hz
    have wide := keep z ⟨hz.1,hz.2.1,Int.le_trans hz.2.2 (sq_mono (by omega) le)⟩
    exact ⟨wide.1,hz.2⟩
  · intro path
    obtain ⟨z,h,high⟩ := (nested hk hr gap le).mp path
    exact Int.not_le.mpr small (Int.le_trans high (bound z h))

/-- The first admissible integer outer radius whose collar lies beyond
    the largest squared norm M. It need not lie inside the scan. -/
def firstClear (r M : Nat) := max (r + 13) (Grid.floorRoot M + 7)

theorem first_clear_iff {P : Point → Prop} {r R T M : Nat} (hr : 0 < r)
    (gap : r + 12 < T) (le : T ≤ R) (maximum : Maximum P 36 r R M) :
    ¬ Crosses P 36 r T ↔ firstClear r M ≤ T := by
  have square : ((T : Int) - 6) ^ 2 = (((T - 6) * (T - 6) : Nat) : Int) := by
    rw [Int.natCast_mul, show ((T-6 : Nat) : Int) = T - 6 by omega]
    grind
  rw [maximum_iff (by omega) (by omega) (by omega) maximum,square,Int.ofNat_le,
    ← Grid.le_floorRoot]
  unfold firstClear
  omega

/-! ## Disjoint vertical slabs

A slab owns the integer columns in [start i, start (i+1)). Components
are computed separately inside each slab. Only six columns on each side
can participate in a jump to another slab. All components contribute to
the maximum, including a sealed component that touches no such columns.
-/

/-- The breaks need not be equally spaced. Only the slabs containing
    sites matter. The final slab may absorb a short remainder. -/
structure Slabs (V : Point → Prop) (K : Int) where
  cap : K ≤ 40
  start : Nat → Int
  index : Point → Nat
  width : ∀ i, start i + 6 ≤ start (i+1)
  contains : ∀ z, V z → start (index z) ≤ z.1 ∧ z.1 < start (index z + 1)

namespace Slabs

variable {V : Point → Prop} (s : Slabs V K)

private theorem ordered {i j : Nat} (le : i ≤ j) : s.start i ≤ s.start j := by
  induction le with
  | refl => exact Int.le_refl _
  | @step n _ ih =>
    change s.start i ≤ s.start (n + 1)
    have := s.width n
    omega

def Within (a b : Point) : Prop := Edge V K a b ∧ s.index a = s.index b

/-- A direct cross-slab jump from one retained site to another. -/
def Right (a b : Point) : Prop :=
  Edge V K a b ∧ s.index b = s.index a + 1 ∧
  s.start (s.index a + 1) - 6 ≤ a.1 ∧ b.1 < s.start (s.index b) + 6

theorem adjacent (edge : Edge V K u v) (lt : s.index u < s.index v) : s.Right u v := by
  obtain ⟨_,hu⟩ := s.contains u edge.1
  obtain ⟨hv,_⟩ := s.contains v edge.2.1
  have le : K < (6+1)^2 := by have := s.cap; omega
  have jump := (bounds_of_distSq (C := 6) (by decide) le edge.2.2.2).1
  have next : s.index v = s.index u + 1 := by
    by_cases h : s.index u + 2 ≤ s.index v
    · have := s.ordered h
      have step : s.start (s.index u + 1) + 6 ≤ s.start (s.index u + 2) :=
        s.width (s.index u + 1)
      omega
    · omega
  rw [next] at hv
  exact ⟨edge,next,by omega,by rw [next]; omega⟩

theorem edge_cases (e : Edge V K u v) :
    s.Within u v ∨ s.Right u v ∨ s.Right v u := by
  rcases Nat.lt_trichotomy (s.index u) (s.index v) with h | h | h
  · exact .inr (.inl (s.adjacent e h))
  · exact .inl ⟨e,h⟩
  · exact .inr (.inr (s.adjacent (edge_symm _ _ _ _ e) h))

variable {α : Type} {key : Point → α}

/-- Labels carry the slab identity. For a negative answer the forward
    implication alone suffices, even if unrelated sites share a label. -/
def Merges (key : Point → α) : Prop :=
  ∀ a b, s.Within a b → key a = key b

def Exact (key : Point → α) : Prop :=
  ∀ a b, V a → V b → (Reach s.Within a b ↔ key a = key b)

theorem merges (h : s.Exact key) : s.Merges key :=
  fun a b e => (h a b e.1.1 e.1.2.1).mp (Reach.single e)

/-- All joins are between actual pairs of boundary sites. -/
def Join (key : Point → α) (j k : α) : Prop :=
  ∃ a b, key a = j ∧ key b = k ∧ (s.Right a b ∨ s.Right b a)

theorem project (h : s.Merges key) (path : Reach (Edge V K) u v) :
    Reach (s.Join key) (key u) (key v) := by
  apply path.map
  intro a b e
  rcases s.edge_cases e with localEdge | crossing
  · rw [h _ _ localEdge]
    exact .refl
  · exact Reach.single ⟨a,b,rfl,rfl,crossing⟩

private theorem joined {j k : α} (e : s.Join key j k) :
    ∃ a b, key a = j ∧ key b = k ∧ Edge V K a b := by
  obtain ⟨a,b,ha,hb,ab | ba⟩ := e
  · exact ⟨a,b,ha,hb,ab.1⟩
  · exact ⟨a,b,ha,hb,edge_symm _ _ _ _ ba.1⟩

/-- With exact local components a walk of labels lifts to an actual walk. -/
theorem lift (h : s.Exact key) (hu : V u) (hv : V v)
    (path : Reach (s.Join key) (key u) (key v)) : Reach (Edge V K) u v := by
  have localPath {a b : Point} (ha : V a) (hb : V b) (eq : key a = key b) :
      Reach (Edge V K) a b :=
    ((h a b ha hb).mpr eq).mono fun _ _ e => e.1
  generalize eq : key v = k at path
  induction path generalizing v with
  | refl => exact localPath hu hv eq.symm
  | step _ edge ih =>
    obtain ⟨a,b,ha,hb,e⟩ := s.joined edge
    exact ((ih e.1 ha).step e).trans (localPath e.2.1 hv (hb.trans eq.symm))

/-- Each local component records the largest squared norm it contains. -/
def Tops (V : Point → Prop) (key : Point → α) (top : α → Int) : Prop :=
  ∀ z, V z → normSq z ≤ top (key z) ∧
    ∃ a, V a ∧ key a = key z ∧ normSq a = top (key z)

variable (grid : Slabs (Ring P r R) K) {top : α → Int}

/-- A component with an inner mark is active by a walk of length zero.
    It needs no boundary site and no connection to the origin. -/
def Active (key : Point → α) (k : α) : Prop :=
  ∃ z, Inner P K r R z ∧ Reach (grid.Join key) (key z) k

theorem seeded (key : Point → α) (start : Inner P K r R u) : grid.Active key (key u) :=
  ⟨u,start,.refl⟩

theorem active_iff (h : grid.Exact key) (hu : Ring P r R u) :
    grid.Active key (key u) ↔ Arrived P K r R u := by
  constructor
  · rintro ⟨x,hx,path⟩
    exact ⟨hu,x,hx,grid.lift h hx.1 hu path⟩
  · rintro ⟨_,x,hx,path⟩
    exact ⟨x,hx,grid.project (grid.merges h) path⟩

/-- Even overestimated component maxima and extra local merges suffice
    to prove an upper bound. -/
theorem upper (h : grid.Merges key)
    (large : ∀ z, Ring P r R z → normSq z ≤ top (key z))
    (bound : ∀ k, grid.Active key k → top k ≤ M) : Upper P K r R M := by
  rintro z ⟨hz,x,hx,path⟩
  exact Int.le_trans (large z hz) (bound _ ⟨x,hx,grid.project h path⟩)

/-- Exact local components and local maxima give the same global maximum
    as an uncompressed search. This includes the case of no starts. -/
theorem maximum (h : grid.Exact key) (tops : Tops (Ring P r R) key top) :
    Maximum P K r R M ↔ (∀ k, grid.Active key k → top k ≤ M) ∧
      (M = 0 ∨ ∃ k, grid.Active key k ∧ top k = M) := by
  have witness {k : α} (active : grid.Active key k) :
      ∃ z, Arrived P K r R z ∧ normSq z = top k := by
    have member : ∃ a, Ring P r R a ∧ key a = k := by
      obtain ⟨x,hx,path⟩ := active
      cases path with
      | refl => exact ⟨x,hx.1,rfl⟩
      | step _ e =>
        obtain ⟨_,b,_,hb,edge⟩ := grid.joined e
        exact ⟨b,edge.2.1,hb⟩
    obtain ⟨a,ha,rfl⟩ := member
    obtain ⟨z,hz,eq,high⟩ := (tops _ ha).2
    exact ⟨z,(grid.active_iff h hz).mp (eq.symm ▸ active),high⟩
  constructor
  · rintro ⟨bound,reached⟩
    have le (k) (active : grid.Active key k) : top k ≤ M := by
      obtain ⟨a,ha,eq⟩ := witness active
      exact eq ▸ bound _ ha
    refine ⟨le,?_⟩
    rcases reached with zero | ⟨a,ha,eq⟩
    · exact .inl zero
    · have active := (grid.active_iff h ha.1).mpr ha
      have := (tops _ ha.1).1
      have := le _ active
      exact .inr ⟨_,active,by omega⟩
  · rintro ⟨bound,reached⟩
    refine ⟨grid.upper (grid.merges h) (fun _ hz => (tops _ hz).1) bound, ?_⟩
    rcases reached with zero | ⟨k,active,eq⟩
    · exact .inl zero
    · obtain ⟨a,ha,e⟩ := witness active
      exact .inr ⟨a,ha,e.trans eq⟩

/-- The six rightmost columns determine which slab labels stay live.
    A label includes the slab that produced it. -/
def schedule (col : α → Nat) (tag : ∀ z, Ring P r R z → col (key z) = grid.index z) :
    Frontier.Schedule (grid.Join key) where
  col := col
  right k := ∃ z, Ring P r R z ∧ key z = k ∧ grid.start (grid.index z + 1) - 6 ≤ z.1
  symm := by
    rintro i j ⟨a,b,ha,hb,step⟩
    exact ⟨b,a,hb,ha,step.symm⟩
  adjacent := by
    rintro i j ⟨a,b,rfl,rfl,ab | ba⟩ earlier
    · refine ⟨?_, a, ab.1.1, rfl, ab.2.2.1⟩
      rw [tag a ab.1.1,tag b ab.1.2.1,ab.2.1]
    · rw [tag a ba.1.2.1,tag b ba.1.1,ba.2.1] at earlier
      omega

def marked (key : Point → α) (k : α) : Prop :=
  ∃ z, Inner P K r R z ∧ key z = k

/-- Testing whether a component's maximum exceeds M is an OR of its
    sites' tests. Consequently the two-mark frontier theorem applies to
    every M, including when a component retires before the last slab. -/
theorem frontier_iff (col : α → Nat) (tag : ∀ z, Ring P r R z → col (key z) = grid.index z)
    (n : Nat) (cover : ∀ k, col k < n) :
    (Frontier.run (grid.schedule col tag) (marked (P := P) (K := K) (r := r) (R := R) key)
      (fun k => M < top k) n).span ↔ ∃ k, grid.Active key k ∧ M < top k := by
  rw [Frontier.complete _ _ _ _ cover]
  constructor
  · rintro ⟨a,b,⟨z,hz,rfl⟩,high,path⟩
    exact ⟨b,⟨z,hz,path⟩,high⟩
  · rintro ⟨b,⟨z,hz,path⟩,high⟩
    exact ⟨key z,b,⟨z,hz,rfl⟩,high,path⟩

theorem frontier_bound (h : grid.Merges key)
    (large : ∀ z, Ring P r R z → normSq z ≤ top (key z))
    (col : α → Nat) (tag : ∀ z, Ring P r R z → col (key z) = grid.index z)
    (n : Nat) (cover : ∀ k, col k < n)
    (clear : ¬ (Frontier.run (grid.schedule col tag)
      (marked (P := P) (K := K) (r := r) (R := R) key) (fun k => M < top k) n).span) :
    Upper P K r R M := by
  apply grid.upper h large
  intro k active
  exact Int.le_of_not_gt fun high =>
    clear ((grid.frontier_iff col tag n cover).mpr ⟨k,active,high⟩)

end Slabs

/-! ## The K36 checks

Use the trial cutoff 4,096. Each numerical conclusion explicitly takes
the result needed from a complete overgraph search. These statements are
independent of the TileOp detector verdict.
-/

def Kept (r : Int) := Oct (Candidate r 4096)

theorem coverage (hr : 1 ≤ r) (z : Point) :
    Ring (Oct GPrime) r R z → Ring (Kept r) r R z := retained hr

theorem no_crossing (hr : 1 ≤ r) (none : ¬ Crosses (Kept r) K r R) :
    ¬ Crosses GPrime K r R :=
  negative (coverage hr) none

/-- A known positive crossing is a useful control for the overgraph. -/
theorem control (h : Crosses GPrime 36 80000000 80015782) :
    Crosses (Kept 80000000) 36 80000000 80015782 :=
  crossing_mono (coverage (by decide)) ((gaussian_crosses_iff_octant _ _ _).mp h)

private theorem consequence (hr : 1 ≤ r) (gap : r + 12 < T) (le : T ≤ R)
    (bound : Upper (Kept r) 36 r R M) (small : M < (T - 6) ^ 2) :
    ¬ Crosses GPrime 36 r T ∧ ∀ z, OriginReach GPrime 36 z → normSq z < (T - 6) ^ 2 := by
  have test : M < outerLimit 36 T := by rw [outerLimit36 (by omega)]; exact small
  have no := exclude (by decide) (by omega) gap le (coverage hr) bound test
  refine ⟨no,fun z h => ?_⟩
  have width : 4 * (36 : Int) < (T - r) ^ 2 :=
    Int.lt_of_lt_of_le (by decide : 4 * (36 : Int) < 13 ^ 2)
      (sq_mono (by decide) (by omega))
  exact below_square (ro := T) (j := 6)
    (strict_barrier (by decide) (by omega) (by omega) width no h)

theorem lower36 (bound : Upper (Kept 72739560) 36 72739560 72772328 M)
    (small : M < 72772322 ^ 2) :
    ¬ Crosses GPrime 36 72739560 72772328 ∧
    ∀ z, OriginReach GPrime 36 z → normSq z < 72772322 ^ 2 :=
  consequence (T := 72772328) (by decide) (by decide) (by decide) bound small

/-- The same wide pass supplies both tests below. -/
def Wide (M : Int) := Upper (Kept 80000000) 36 80000000 80015790 M

theorem wide36 (bound : Wide M) (small : M < 80015784 ^ 2) :
    ¬ Crosses GPrime 36 80000000 80015790 ∧
    ∀ z, OriginReach GPrime 36 z → normSq z < 80015784 ^ 2 :=
  consequence (r := 80000000) (R := 80015790) (T := 80015790)
    (by decide) (by decide) (by decide) bound small

theorem nested36 (bound : Wide M) (small : M < 80015782 ^ 2) :
    ¬ Crosses GPrime 36 80000000 80015788 ∧
    ∀ z, OriginReach GPrime 36 z → normSq z < 80015782 ^ 2 :=
  consequence (r := 80000000) (R := 80015790) (T := 80015788)
    (by decide) (by decide) (by decide) bound small

private theorem narrower (hr : 0 < r) (gap : r + 12 < T) (le : T ≤ R)
    (cross : Crosses GPrime 36 r R) : Crosses GPrime 36 r T := by
  obtain ⟨x,y,hx,hy,walk⟩ := cross
  have far := (outer36 (by omega)).mp hy.2
  apply (nested (by decide) hr gap le).mpr
  rw [outerLimit36 (by omega)]
  exact ⟨y,⟨hy.1,x,hx,walk⟩,Int.le_trans (sq_mono (by omega) (by omega)) far⟩

/-- The positive input must concern genuine primes. The overgraph need
    only supply the negative side. This determines every integer width
    above 12 at this inner radius, including widths beyond the scan. -/
theorem sharp_cut (yes : Crosses GPrime 36 80000000 80015787)
    (bound : Wide M) (small : M < 80015782 ^ 2) {w : Nat} (gap : 12 < w) :
    Crosses GPrime 36 80000000 (80000000 + (w : Int)) ↔ w ≤ 15787 := by
  constructor
  · intro hit
    apply Nat.le_of_not_gt
    intro larger
    exact (nested36 bound small).1 (narrower (by decide) (by decide) (by omega) hit)
  · intro le
    exact narrower (by decide) (by omega) (by omega) yes

/-! ## K40, including the nonsquare boundary arithmetic -/

theorem limits40 :
    innerLimit 40 855000001 = 731025012524989651 ∧
    outerLimit 40 855262145 = 731473325851695567 := by
  have i : term 40 855000001 = 10814989610 :=
    Boundary.q_eq_of_squares (by decide) (by decide) (by decide)
  have o : term 40 855262145 = 10818305498 :=
    Boundary.q_eq_of_squares (by decide) (by decide) (by decide)
  rw [innerLimit,outerLimit,i,o]
  decide

theorem selected40 (bound : Upper (Kept 855000001) 40 855000001 855262145 M)
    (small : M < 731473325851695567) :
    ¬ Crosses GPrime 40 855000001 855262145 ∧
    ∀ z, OriginReach GPrime 40 z → normSq z < 731473325851695567 := by
  have test : M < outerLimit 40 855262145 := by rw [limits40.2]; exact small
  have no := exclude (by decide) (by decide) (by decide) (by decide)
    (coverage (by decide)) bound test
  exact ⟨no,fun _ h => k40_bound
    (fun yes => no ((gaussian_crosses_iff_octant _ _ _).mpr yes)) h⟩

/-! ## A sharper upper bound for the origin component

Starting at every inner site gives more possible walks than starting at
the origin. A complete upper bound for this larger set also bounds the
origin component, without any rounding to an integer collar. The converse
is missing on purpose. An inner mark does not certify a path from zero.
-/

/-- At every step of a folded origin walk, the current site is either
    below the scan or connected in it to an inner mark. A return below
    the scan simply restarts the argument at the next entry. -/
theorem origin_bound (hk : 2 ≤ K ∧ K ≤ 40) (hr : 2 ≤ r) (gap : r+12 < R)
    (keep : ∀ z, Ring (Oct GPrime) r R z → Ring P r R z)
    (bound : Upper P K r R M) (small : M < outerLimit K R)
    {z : Point} (path : OriginReach GPrime K z) :
    normSq z < r^2 ∨ normSq z ≤ M := by
  have high : 2 < r^2 :=
    Int.lt_of_lt_of_le (by decide : (2 : Int) < 2^2) (sq_mono (by decide) hr)
  by_cases zero : z = (0,0)
  · rw [zero,show normSq (0,0) = 0 by decide]
    omega
  have folded := (origin_iff_octant_seed hk.1 zero).mp path
  have k0 : 0 ≤ K := by omega
  have radius : K ≤ R^2 := by
    have := sq_mono (by decide : (0 : Int) ≤ 13) (show 13 ≤ R by omega)
    omega
  have step : K < (R-r)^2 := by
    have := sq_mono (by decide : (0 : Int) ≤ 13) (show 13 ≤ R-r by omega)
    omega
  have below : r^2 < outerLimit K R := by
    apply Int.lt_of_not_ge
    intro le
    exact Int.not_le.mpr step ((sqrtSumLE_radii k0 (by omega : 0 < r) (by omega)).mp
      ((outer_limit k0 radius).mpr le))
  have visit {u : Point} (walk : SeedReach (Oct GPrime) K u) :
      normSq u < r^2 ∨ Arrived P K r R u := by
    induction walk with
    | refl => exact .inl high
    | @step p q _ e ih =>
      by_cases low : normSq q < r^2
      · exact .inl low
      have before : ¬ SqrtSumLE (R^2) (normSq p) K := by
        intro h
        have far := (outer_limit k0 radius).mp h
        exact ih.elim (fun h => by omega) (fun h => by have := bound p h; omega)
      have here : Ring P r R q :=
        keep _ ⟨e.2.1,by omega,Int.le_of_lt (landing_before_outer before e.2.2.2)⟩
      right
      refine ⟨here,?_⟩
      rcases ih with low | ⟨was,x,inner,route⟩
      · exact ⟨q,inner_of_witness here low (by rw [distSq_symm]; exact e.2.2.2),.refl⟩
      · exact ⟨x,inner,route.step ⟨was,here,e.2.2⟩⟩
  rw [← normSq_fold z]
  exact (visit folded).imp_right (bound _)

/-- If the asserted upper bound reaches the inner radius, it bounds
    every origin-reachable site, including those below the scan. -/
theorem origin_upper (hk : 2 ≤ K ∧ K ≤ 40) (hr : 2 ≤ r) (gap : r+12 < R)
    (bound : Upper (Kept r) K r R M) (lo : r^2 ≤ M) (hi : M < outerLimit K R)
    {z : Point} (path : OriginReach GPrime K z) : normSq z ≤ M :=
  (origin_bound hk hr gap (coverage (by omega)) bound hi path).elim
    (fun h => Int.le_trans (Int.le_of_lt h) lo) id

theorem origin36 (hr : 2 ≤ r) (gap : r+12 < R)
    (bound : Upper (Kept r) 36 r R M) (lo : r^2 ≤ M) (hi : M < (R-6)^2)
    {z : Point} (path : OriginReach GPrime 36 z) : normSq z ≤ M :=
  origin_upper (by decide) hr gap bound lo (by rw [outerLimit36 (by omega)]; exact hi) path

theorem origin40 (bound : Upper (Kept 855000001) 40 855000001 855262145 M)
    (lo : 855000001^2 ≤ M) (hi : M < 731473325851695567)
    {z : Point} (path : OriginReach GPrime 40 z) : normSq z ≤ M :=
  origin_upper (by decide) (by decide) (by decide) bound lo
    (by rw [limits40.2]; exact hi) path

/-- Applicable to either width 32,768 or width 65,536. A wider scan
    also covers every narrower outer circle T in the indicated range. -/
theorem edge36 {T : Int} (bound : Upper (Kept 66869528) 36 66869528 R M)
    (gap : 66869540 < T) (le : T ≤ R) (small : M < (T-6)^2) :
    ¬ Crosses GPrime 36 66869528 T ∧
    ∀ z, OriginReach GPrime 36 z → normSq z < 66869528^2 ∨ normSq z ≤ M := by
  have low : M < outerLimit 36 T := by rw [outerLimit36 (by omega)]; exact small
  have high := Int.lt_of_lt_of_le low (outer_monotone (by decide) (by omega) le)
  exact ⟨exclude (by decide) (by decide) gap le (coverage (by decide)) bound low,
    fun _ => origin_bound (by decide) (by decide) (by omega) (coverage (by decide)) bound high⟩

/-! ## The outer circle may have a noninteger radius

Represent T by its rational upper bounds. The statement T a b means
T ≤ a/b for b > 0. Every real radius gives an upward-closed predicate.
Only upward closure is needed below. This lets the very same graph proof
include the endpoint √M + 6 even when it is irrational.

The outer circle and both collars are closed. All paths here use genuine
Gaussian primes in the full plane.
-/

namespace Radius

abbrev Bound := Int → Int → Prop

def Upward (T : Bound) : Prop :=
  ∀ a b c d : Int, 0 < b → 0 < d → T a b → a*d ≤ c*b → T c d

/-- The smaller radius has more rational upper bounds. -/
def Le (S T : Bound) : Prop := ∀ a b : Int, 0 < b → T a b → S a b

def root (n : Int) : Bound := fun a b => 0 ≤ a ∧ b^2*n ≤ a^2

def reach (n : Int) : Bound := fun a b => root n (a - 6*b) b

def Valid (r : Int) (T : Bound) := Upward T ∧ ¬ T (r+12) 1

def Vertex (r : Int) (T : Bound) (p : Point) :=
  GPrime p ∧ r^2 ≤ normSq p ∧ Le (root (normSq p)) T

def Spans (r : Int) (T : Bound) :=
  Crossing (Edge (Vertex r T) 36)
    (fun p => Vertex r T p ∧ normSq p ≤ (r+6)^2)
    (fun p => Vertex r T p ∧ Le T (reach (normSq p)))

variable {r R m n : Int} {T : Bound} {p q : Point}

/-- The comparison of squared norms is exactly the comparison of the
    two radii, even when neither square root is rational. -/
theorem root_iff (hm : 0 ≤ m) : Le (root n) (root m) ↔ n ≤ m := by
  constructor
  · intro le
    have test : SqrtSumLE n m 0 := by
      apply (sqrtSumLE_iff_cuts hm (Int.le_refl 0)).mpr
      intro b a c hb ha hc above _
      have h := (le a b hb ⟨ha,above⟩).2
      exact Int.le_trans h (sq_mono ha (by omega))
    rcases test with h | h
    · omega
    · apply Int.le_of_not_gt
      intro gt
      have := sq_strict (by decide : (0 : Int) ≤ 0) (show 0 < n - m - 0 by omega)
      rw [Int.mul_zero] at h
      omega
  · rintro le a b _ ⟨ha,large⟩
    exact ⟨ha,Int.le_trans (Int.mul_le_mul_of_nonneg_left le (sq_nonneg _)) large⟩

/-- The resulting origin radius is at most √M. This upper bound alone
    makes no assertion that an origin walk attains √M. -/
theorem origin_radius {K r R M : Int} (hk : 2 ≤ K ∧ K ≤ 40)
    (hr : 2 ≤ r) (gap : r+12 < R)
    (bound : Upper (Kept r) K r R M) (lo : r^2 ≤ M) (hi : M < outerLimit K R)
    {z : Point} (path : OriginReach GPrime K z) :
    Le (root (normSq z)) (root M) :=
  (root_iff (Int.le_trans (sq_nonneg _) lo)).mpr (origin_upper hk hr gap bound lo hi path)

private theorem root_up (n : Int) : Upward (root n) := by
  rintro a b c d hb hd ⟨ha,h⟩ order
  have lo := Int.mul_nonneg ha (Int.le_of_lt hd)
  refine ⟨Int.le_of_mul_le_mul_right (show 0*b ≤ c*b by rw [Int.zero_mul]; omega) hb,?_⟩
  apply Int.le_of_mul_le_mul_left _ (Int.mul_pos hb hb)
  calc
    _ = d^2 * (b^2*n) := by grind
    _ ≤ d^2 * a^2 := Int.mul_le_mul_of_nonneg_left h (sq_nonneg d)
    _ = (a*d)^2 := by grind
    _ ≤ (c*b)^2 := sq_mono lo order
    _ = _ := by grind

theorem reach_up (n : Int) : Upward (reach n) := by
  intro a b c d hb hd h order
  apply root_up n _ _ _ _ hb hd h
  rw [show (a-6*b)*d = a*d - 6*(b*d) by grind,show (c-6*d)*b = c*b - 6*(b*d) by grind]
  omega

private theorem start_inside (hr : 0 < r) (valid : Valid r T) (small : n ≤ (r+6)^2) :
    Le (root n) T := by
  intro a b hb upper
  have far : (r+12)*b < a := by
    apply Int.lt_of_not_ge
    intro le
    exact valid.2 (valid.1 a b (r+12) 1 hb (by decide) upper (by omega))
  have le : (r+6)*b ≤ a := by rw [show (r+6)*b = (r+12)*b - 6*b by grind]; omega
  have low := Int.mul_nonneg (show 0 ≤ r+6 by omega) (Int.le_of_lt hb)
  refine ⟨by omega,Int.le_trans (Int.mul_le_mul_of_nonneg_left small (sq_nonneg b)) ?_⟩
  rw [show b^2 * (r+6)^2 = ((r+6)*b)^2 by grind]
  exact sq_mono low le

/-- From strictly below the outer collar, a jump cannot skip the collar.
    Apply the squared triangle inequality at a common denominator. -/
theorem landing (up : Upward T) (before : ¬ Le T (reach (normSq p)))
    (jump : distSq p q ≤ 36) : Le (root (normSq q)) T := by
  intro c d hd upper
  apply Classical.byContradiction
  intro missed
  apply before
  rintro a b hb ⟨ha,high⟩
  have bound : b^2 * distSq p q ≤ (6*b)^2 := by
    rw [show (6*b)^2 = b^2 * 36 by grind]
    exact Int.mul_le_mul_of_nonneg_left jump (sq_nonneg _)
  have arrival := (sqrtSumLE_iff_cuts (normSq_nonneg p) (distSq_nonneg p q)).mp
    (triangle p q) b (a-6*b) (6*b) hb ha (by omega) high bound
  rw [show a-6*b+6*b = a by omega] at arrival
  apply up c d a b hd hb upper
  apply Int.le_of_not_gt
  intro gt
  exact missed (root_up _ a b c d hb hd ⟨by omega,arrival⟩ (Int.le_of_lt gt))

/-- Stop a genuine wide walk at its first visit to the target collar. -/
theorem from_tip (hr : 0 < r) (valid : Valid r T) (arrived : Arrived (Oct GPrime) 36 r R q)
    (outer : Le T (reach (normSq q))) : Spans r T := by
  obtain ⟨wide,p,hp,path⟩ := arrived
  have small := (inner36 (Int.le_of_lt hr)).mp hp.2
  have start : Vertex r T p := ⟨hp.1.1.1,hp.1.2.1,start_inside hr valid small⟩
  by_cases done : Spans r T
  · exact done
  have keep : Vertex r T q ∧ Reach (Edge (Vertex r T) 36) p q := by
    clear wide outer
    induction path with
    | refl => exact ⟨start,.refl⟩
    | @step u v _ e ih =>
      have before : ¬ Le T (reach (normSq u)) :=
        fun le => done ⟨p,u,⟨start,small⟩,⟨ih.1,le⟩,ih.2⟩
      have land : Vertex r T v :=
        ⟨e.2.1.1.1,e.2.1.2.1,landing valid.1 before e.2.2.2⟩
      exact ⟨land,ih.2.step ⟨ih.1,land,e.2.2⟩⟩
  exact ⟨p,q,⟨start,small⟩,⟨keep.1,outer⟩,keep.2⟩

/-- Even if T is far beyond the scanned annulus, a path cannot leave
    that annulus through the far side before visiting its outer collar.
    The folded path in the scan therefore controls its last norm. -/
theorem bounded (hr : 1 ≤ r) (gap : r+12 < R)
    (bound : Upper (Kept r) 36 r R m) (small : m < (R-6)^2)
    (span : Spans r T) : Le T (reach m) := by
  have test : m < outerLimit 36 R := by rw [outerLimit36 (by omega)]; exact small
  have no := exclude (by decide) hr gap (Int.le_refl R) (coverage hr) bound test
  obtain ⟨x,y,⟨start,near⟩,⟨last,outer⟩,path⟩ := span
  have first : Inner GPrime 36 r R x :=
    ⟨⟨start.1,start.2.1,Int.le_trans near (sq_mono (by omega) (by omega))⟩,
      (inner36 (by omega)).mpr near⟩
  have stays : Ring GPrime r R y ∧ Reach (Edge (Ring GPrime r R) 36) x y := by
    clear outer last
    induction path with
    | refl => exact ⟨first.1,.refl⟩
    | @step u v _ e ih =>
      have before : ¬ SqrtSumLE (R^2) (normSq u) 36 :=
        fun h => no ⟨x,u,first,⟨ih.1,h⟩,ih.2⟩
      have land : Ring GPrime r R v :=
        ⟨e.2.1.1,e.2.1.2.1,Int.le_of_lt (landing_before_outer before e.2.2.2)⟩
      exact ⟨land,ih.2.step ⟨ih.1,land,e.2.2⟩⟩
  have folds : ∀ z, GPrime z → GPrime (fold z) := fun z => (gprime_fold z).mpr
  have walk := stays.2.map fold fun _ _ e => fold_step folds e
  have inner : Inner (Kept r) 36 r R (fold x) :=
    ⟨coverage hr _ (fold_ring folds first.1),by rw [normSq_fold]; exact first.2⟩
  have far := bound (fold y) ⟨coverage hr _ (fold_ring folds stays.1),fold x,inner,
    walk.mono fun a b e => ⟨coverage hr a e.1,coverage hr b e.2.1,e.2.2⟩⟩
  rw [normSq_fold] at far
  rintro a b hb ⟨ha,high⟩
  exact outer a b hb ⟨ha,Int.le_trans (Int.mul_le_mul_of_nonneg_left far (sq_nonneg _)) high⟩

/-! ### Rational radii and the link to the integer graph -/

def ratio (a b : Int) : Bound := fun c d => a*d ≤ b*c

variable {a b : Int}

theorem valid_ratio (hb : 0 < b) (gap : b*(r+12) < a) : Valid r (ratio a b) := by
  refine ⟨?_,by unfold ratio; omega⟩
  intro c d x y hd hy high order
  change a*d ≤ b*c at high
  change a*y ≤ b*x
  apply Int.le_of_mul_le_mul_right _ hd
  calc
    _ = a*d*y := by grind
    _ ≤ b*c*y := Int.mul_le_mul_of_nonneg_right high (Int.le_of_lt hy)
    _ = b*(c*y) := by grind
    _ ≤ b*(x*d) := Int.mul_le_mul_of_nonneg_left order (Int.le_of_lt hb)
    _ = _ := by grind

theorem inside_ratio (ha : 0 ≤ a) (hb : 0 < b) :
    Le (root n) (ratio a b) ↔ b^2*n ≤ a^2 := by
  constructor
  · intro le
    exact (le a b hb (by unfold ratio; grind)).2
  · intro h c d hd order
    apply root_up n a b c d hb hd ⟨ha,h⟩
    exact Int.le_trans order (Int.le_of_eq (Int.mul_comm _ _))

/-- To test a/b ≤ √m + 6, multiply by b, subtract 6b and square.
    The forward implication uses the rational characterization of a
    square-root comparison. Thus it includes irrational square roots. -/
theorem ratio_reach (hm : 0 ≤ m) (hb : 0 < b) (ha : 6*b ≤ a) :
    Le (ratio a b) (reach m) ↔ (a - 6*b)^2 ≤ b^2*m := by
  constructor
  · intro le
    apply (root_iff (Int.mul_nonneg (sq_nonneg b) hm)).mp
    rintro u d hd ⟨hu,high⟩
    have upper : reach m (u+6*(b*d)) (b*d) := by
      unfold reach root
      rw [show u + 6*(b*d) - 6*(b*d) = u by omega,
        show (b*d)^2*m = d^2*(b^2*m) by grind]
      exact ⟨hu,high⟩
    have h := le _ _ (Int.mul_pos hb hd) upper
    change a*(b*d) ≤ b*(u+6*(b*d)) at h
    have w : d*(a-6*b) ≤ u := by
      apply Int.le_of_mul_le_mul_left _ hb
      rw [show b*(d*(a-6*b)) = a*(b*d) - 6*b*(b*d) by grind]
      rw [show b*(u+6*(b*d)) = b*u + 6*b*(b*d) by grind] at h
      omega
    refine ⟨hu,?_⟩
    rw [show d^2*(a-6*b)^2 = (d*(a-6*b))^2 by grind]
    have lo := Int.mul_nonneg (Int.le_of_lt hd) (show 0 ≤ a-6*b by omega)
    exact sq_mono lo w
  · rintro h c d hd ⟨pos,above⟩
    have compare : (d*(a-6*b))^2 ≤ (b*(c-6*d))^2 := by
      calc
        _ = d^2*(a-6*b)^2 := by grind
        _ ≤ d^2*(b^2*m) := Int.mul_le_mul_of_nonneg_left h (sq_nonneg d)
        _ = b^2*(d^2*m) := by grind
        _ ≤ b^2*(c-6*d)^2 := Int.mul_le_mul_of_nonneg_left above (sq_nonneg b)
        _ = _ := by grind
    have less := (abs_bound_of_sq_le (Int.mul_nonneg (Int.le_of_lt hb) pos) compare).2
    rw [show d*(a-6*b) = a*d - 6*(b*d) by grind,
      show b*(c-6*d) = b*c - 6*(b*d) by grind] at less
    change a*d ≤ b*c
    omega

theorem integer_iff (hr : 0 < r) (gap : r+12 < R) :
    Spans r (ratio R 1) ↔ Crosses GPrime 36 r R := by
  have vertices : Vertex r (ratio R 1) = Ring GPrime r R := by
    funext z
    unfold Vertex Ring
    rw [inside_ratio (by omega) (by decide),show (1 : Int)^2 = 1 by decide,Int.one_mul]
  have inner (z : Point) : normSq z ≤ (r+6)^2 ↔ SqrtSumLE (normSq z) (r^2) 36 :=
    (inner36 (by omega)).symm
  have outer (z : Point) :
      Le (ratio R 1) (reach (normSq z)) ↔ SqrtSumLE (R^2) (normSq z) 36 := by
    rw [ratio_reach (normSq_nonneg z) (by decide) (by omega),outer36 (by omega)]
    simp
  unfold Spans Crosses Inner Outer
  rw [vertices]
  simp only [inner,outer]

/-! ### The endpoint of the extended calibration walk -/

def tip : Point := (6707370,79734161)
def tipNorm : Int := 6402525242690821
def endpoint : Bound := reach tipNorm

def Reached := Arrived (Oct GPrime) 36 80000000 80015782 tip

theorem reached_of_walk {n : Nat} {xs : List Point}
    (route : Walk.Checked 36 80000000 80015782 p n xs tip)
    (inner : SqrtSumLE (normSq p) (80000000^2) 36) : Reached :=
  ⟨route.last,p,⟨route.first,inner⟩,route.reach⟩

theorem radius_valid : Valid 80000000 endpoint :=
  ⟨reach_up _,fun h => (by decide : ¬ (1:Int)^2*tipNorm ≤ (80000000+12-6*1)^2) h.2⟩

/-- Sharp cut at √6,402,525,242,690,821 + 6, for every real outer radius
    represented by its rational upper bounds. The lower side comes from
    the prime path. The upper side requires a complete overgraph bound. -/
theorem sharp (route : Reached) (bound : Wide tipNorm) (valid : Valid 80000000 T) :
    Spans 80000000 T ↔ Le T endpoint := by
  constructor
  · exact bounded (by decide) (by decide) bound (by decide)
  · intro outer
    apply from_tip (by decide) valid route
    rw [show normSq tip = tipNorm by decide]
    exact outer

theorem attained (route : Reached) (bound : Wide tipNorm) :
    Spans 80000000 endpoint ∧
    ∀ S, Valid 80000000 S → Spans 80000000 S → Le S endpoint :=
  ⟨(sharp route bound radius_valid).mpr (fun _ _ _ h => h),
   fun _ valid => (sharp route bound valid).mp⟩

theorem sharp_ratio (route : Reached) (bound : Wide tipNorm)
    (hb : 0 < b) (gap : b*(80000000+12) < a) :
    Spans 80000000 (ratio a b) ↔ (a-6*b)^2 ≤ b^2*tipNorm := by
  rw [sharp route bound (valid_ratio hb gap),endpoint,ratio_reach (by decide) hb (by omega)]

/-- Strict brackets for the outer radius, with twelve digits after the
    decimal point. Subtract 80,000,000 for the width. -/
theorem decimal :
    let b : Int := 10^12
    let a : Int := 80015787210276395076
    (a-6*b)^2 < b^2*tipNorm ∧ b^2*tipNorm < (a+1-6*b)^2 := by decide

/-- Integer widths use precisely the same two inputs as the real cut. -/
theorem sharp_integer (route : Reached) (bound : Wide tipNorm) {w : Nat} (gap : 12 < w) :
    Crosses GPrime 36 80000000 (80000000 + (w : Int)) ↔ w ≤ 15787 := by
  have yes : Crosses GPrime 36 80000000 80015787 := by
    apply (integer_iff (by decide) (by decide)).mp
    apply from_tip (by decide) (valid_ratio (by decide) (by decide)) route
    exact (ratio_reach (by decide) (by decide) (by decide)).mpr (by decide)
  exact sharp_cut yes bound (by decide) gap

end Radius
end TileOp.Overgraph
