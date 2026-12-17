import TileOp.NoMiss

/-!
# Modular arithmetic of the two GPU strong probable-prime rounds

This is a word model of the arithmetic in gpu_math.cuh. The two arithmetic
checks of a candidate use an odd modulus 1 < m < 2^63. Within that domain
the modular multiplication, the inverse iteration, the initialization,
the binary exponentiation and the squaring loop compute the tests in
StrongTest. The proof uses no table of pseudoprimes.

The high half of an unsigned product is specified by division by 2^64.
Ordinary products, additions and subtractions below use Lean's UInt64,
including wraparound. Exponent loop control uses mathematical quotient
and remainder by two. This is not a verification of compiled instructions.
-/

namespace TileOp.CudaMontgomery
open Radial

abbrev B : Int := 2 ^ 64

def val (x : UInt64) : Int := x.toNat

variable {m x y : UInt64}

/-- This upper bound allows the sum before the last subtraction to fit
    in one unsigned word. -/
structure Domain (m : UInt64) : Prop where
  lower : 1 < val m
  upper : 2 * val m < B
  odd : val m % 2 = 1

theorem word_range (x : UInt64) : 0 ≤ val x ∧ val x < B := by
  have := x.toNat_lt
  unfold val B
  omega

theorem val_lt : val x < val y ↔ x < y := by
  exact Int.ofNat_lt.trans UInt64.lt_iff_toNat_lt.symm

theorem val_eq : val x = val y ↔ x = y := by
  exact Int.ofNat_inj.trans UInt64.toNat_inj

theorem mul (x y : UInt64) : val (x * y) = val x * val y % B := by
  unfold val B
  rw [UInt64.toNat_mul, Int.natCast_emod, Int.natCast_mul]
  rfl

theorem add (x y : UInt64) : val (x + y) = (val x + val y) % B := by
  unfold val B
  rw [UInt64.toNat_add]
  omega

theorem sub (x y : UInt64) : val (x - y) = (val x - val y) % B := by
  have := y.toNat_lt
  unfold val B
  rw [UInt64.toNat_sub]
  omega

def high (x y : UInt64) : UInt64 := UInt64.ofNat (x.toNat * y.toNat / 2 ^ 64)

theorem high_eq (x y : UInt64) : val (high x y) = val x * val y / B := by
  have h : x.toNat * y.toNat / 2 ^ 64 < UInt64.size := by
    apply (Nat.div_lt_iff_lt_mul (by decide : 0 < 2 ^ 64)).mpr
    exact Nat.mul_lt_mul_of_lt_of_lt x.toNat_lt y.toNat_lt
  unfold high val B
  rw [UInt64.toNat_ofNat_of_lt' h, Int.natCast_ediv, Int.natCast_mul]
  rfl

private theorem exact_sub (h : val y ≤ val x) : val (x - y) = val x - val y := by
  have := word_range x
  have := word_range y
  rw [sub, Int.emod_eq_of_lt (by omega) (by omega)]

private theorem exact_add (h : val x + val y < B) : val (x + y) = val x + val y := by
  have := word_range x
  have := word_range y
  rw [add, Int.emod_eq_of_lt (by omega) h]

private theorem wrap (x m : Int) : m ∣ x % m - x :=
  Int.dvd_iff_emod_eq_zero.mpr
    (Int.emod_eq_emod_iff_emod_sub_eq_zero.mp (Int.emod_emod x m))

private theorem scale {a b : Int} (h : a ∣ b) (k : Int) : a ∣ b * k :=
  Int.dvd_trans h (Int.dvd_mul_right _ _)

/-! ## The inverse and the two halves of a product -/

def approx (m : UInt64) : Nat → UInt64
  | 0 => 1
  | i + 1 =>
    let u := approx m i
    u * (2 - m * u)

def negInv (m : UInt64) : UInt64 := 0 - approx m 6

theorem approx_step (m : UInt64) (i : Nat) :
    val (approx m (i + 1)) = Overgraph.Montgomery.next B (val m) (val (approx m i)) := by
  simp only [approx, mul, sub, show val 2 = 2 by decide]
  rw [Int.mul_comm (val m), Overgraph.Montgomery.wrapped_next]

theorem inverse (h : Domain m) : B ∣ val m * val (approx m 6) - 1 := by
  have h0 : (2 : Int) ∣ val m * val (approx m 0) - 1 := by
    rw [show val (approx m 0) = 1 by rfl, Int.mul_one, Int.dvd_iff_emod_eq_zero]
    have := h.odd
    omega
  have step {i : Nat} {d c : Int} (prev : d ∣ val m * val (approx m i) - 1)
      (sq : c ∣ d * d) (fits : c ∣ B) : c ∣ val m * val (approx m (i + 1)) - 1 := by
    rw [approx_step]
    exact Overgraph.Montgomery.improve prev sq fits
  have h1 : (2 : Int)^2 ∣ val m * val (approx m 1) - 1 := step h0 (by decide) (by decide)
  have h2 : (2 : Int)^4 ∣ val m * val (approx m 2) - 1 := step h1 (by decide) (by decide)
  have h3 : (2 : Int)^8 ∣ val m * val (approx m 3) - 1 := step h2 (by decide) (by decide)
  have h4 : (2 : Int)^16 ∣ val m * val (approx m 4) - 1 := step h3 (by decide) (by decide)
  have h5 : (2 : Int)^32 ∣ val m * val (approx m 5) - 1 := step h4 (by decide) (by decide)
  exact step h5 (by decide) (Int.dvd_refl _)

private theorem cancel (h : Domain m) {z : Int} (d : val m ∣ z * B) : val m ∣ z := by
  obtain ⟨k,hk⟩ := inverse h
  have eq : z = val m * (val (approx m 6) * z) - z * B * k := by
    rw [show z * B * k = z * (B * k) by grind,← hk]
    grind
  exact eq ▸ (show val m ∣ val m * (val (approx m 6) * z) - z * B * k from
    Int.dvd_sub (Int.dvd_mul_right _ _) (scale d k))

def correction (m x y : UInt64) : UInt64 := x * y * negInv m

/-- The current implementation adds a multiple of m. Its two low words
    sum to either zero or one full radix, before unsigned wraparound. -/
theorem low_zero (h : Domain m) (x y : UInt64) :
    B ∣ val x * val y + val (correction m x y) * val m := by
  let t := val x * val y
  let a := val (approx m 6)
  let q := val (correction m x y)
  have eq : q = (t * (-a)) % B := by
    unfold q correction negInv
    rw [mul,mul,sub,show val 0 = 0 by decide,Int.zero_sub,← Int.mul_emod]
  have div : B ∣ q - t * (-a) := by
    rw [eq]
    exact wrap _ _
  change B ∣ t + q * val m
  have inv : B ∣ val m * a - 1 := inverse h
  rw [show t + q * val m = (q - t * (-a)) * val m - (val m * a - 1) * t by grind]
  exact Int.dvd_sub (scale div _) (scale inv _)

/-- A low-word addition overflows exactly when its wrapped value is less
    than the first summand. -/
def carry (x y : UInt64) : UInt64 := if x + y < x then 1 else 0

theorem carry_bounds (x y : UInt64) : 0 ≤ val (carry x y) ∧ val (carry x y) ≤ 1 := by
  unfold carry
  split <;> decide

theorem carry_eq (x y : UInt64) :
    (val x + val y) = B * val (carry x y) + val (x+y) := by
  have := word_range x
  have := word_range y
  unfold carry
  simp only [← val_lt, add]
  split <;> simp only [show val 1 = 1 by decide, show val 0 = 0 by decide] <;>
    unfold B at * <;> omega

def unreduced (m x y : UInt64) : UInt64 :=
  let q := correction m x y
  high x y + high q m + carry (x*y) (q*m)

def product (m x y : UInt64) : UInt64 :=
  let z := unreduced m x y
  if m ≤ z then z-m else z

theorem unreduced_spec (h : Domain m) (hx : val x < val m) (hy : val y < val m) :
    val (unreduced m x y) < 2 * val m ∧
    val (unreduced m x y) * B =
      val x * val y + val (correction m x y) * val m := by
  let q := correction m x y
  have pos := h.lower
  have lim := h.upper
  have x0 := word_range x
  have y0 := word_range y
  have q0 := word_range q
  have t : val x * val y < val m * B := by
    have le := Int.mul_le_mul_of_nonneg_right (Int.le_of_lt hx) y0.1
    exact Int.lt_of_le_of_lt le (Int.mul_lt_mul_of_pos_left (show val y < B from Int.lt_trans hy (word_range m).2) (by omega))
  have u : val q * val m < val m * B := by
    rw [Int.mul_comm (val m)]
    exact Int.mul_lt_mul_of_pos_right q0.2 (by omega)
  have tx : val (high x y) < val m := by
    rw [high_eq]
    exact Int.ediv_lt_of_lt_mul (by decide) t
  have tq : val (high q m) < val m := by
    rw [high_eq]
    exact Int.ediv_lt_of_lt_mul (by decide) u
  have carry_limit := carry_bounds (x*y) (q*m)
  have addition : val (high x y + high q m) = val (high x y) + val (high q m) :=
    exact_add (by omega)
  have sum : val (unreduced m x y) = val (high x y) + val (high q m) +
      val (carry (x*y) (q*m)) := by
    change val (high x y + high q m + carry (x*y) (q*m)) = _
    rw [exact_add (by omega),addition]
  refine ⟨by omega, ?_⟩
  have lo : val (x*y + q*m) = 0 := by
    rw [add, mul, mul, ← Int.add_emod]
    exact Int.dvd_iff_emod_eq_zero.mp (low_zero h x y)
  have carry_ok := carry_eq (x*y) (q*m)
  rw [lo,mul,mul] at carry_ok
  rw [sum, high_eq, high_eq, Int.mul_comm _ B]
  change B * _ = val x * val y + val q * val m
  have ht := Int.ediv_add_emod (val x * val y) B
  have hu := Int.ediv_add_emod (val q * val m) B
  unfold B at *
  omega

/-- One conditional subtraction is sufficient. The product is the unique
    representative in [0,m) of x·y divided by the radix modulo m. -/
theorem product_spec (h : Domain m) (hx : val x < val m) (hy : val y < val m) :
    val (product m x y) < val m ∧
    val m ∣ val (product m x y) * B - val x * val y := by
  obtain ⟨bound,eq⟩ := unreduced_spec h hx hy
  have exactDiv : val m ∣ val (unreduced m x y) * B - val x * val y := by
    rw [eq, show val x * val y + val (correction m x y) * val m - val x * val y = val (correction m x y) * val m by omega]
    exact Int.dvd_mul_left _ _
  unfold product
  dsimp
  split
  · rename_i le
    have le' : val m ≤ val (unreduced m x y) := by
      rw [UInt64.le_iff_toNat_le] at le
      exact Int.ofNat_le.mpr le
    rw [exact_sub le']
    refine ⟨by omega,?_⟩
    rw [show (val (unreduced m x y) - val m) * B - val x*val y =
        val (unreduced m x y) * B - val x*val y - val m * B by grind]
    exact Int.dvd_sub exactDiv (Int.dvd_mul_right _ _)
  · rename_i lt
    refine ⟨?_,exactDiv⟩
    rw [UInt64.le_iff_toNat_le] at lt
    exact val_lt.mpr (UInt64.lt_iff_toNat_lt.mpr (by omega))

/-! ## Entering Montgomery form -/

def twice (m x : UInt64) : UInt64 :=
  if m - x ≤ x then x - (m-x) else x+x

theorem twice_eq (h : Domain m) (hx : val x < val m) :
    val (twice m x) = (val x + val x) % val m := by
  have lim := h.upper
  have low := (word_range x).1
  have gap := exact_sub (Int.le_of_lt hx)
  unfold twice
  split
  · rename_i big
    have le := Int.ofNat_le.mpr (UInt64.le_iff_toNat_le.mp big)
    change val (m-x) ≤ val x at le
    have eq : (val x + val x - val m) % val m = (val x + val x) % val m := by
      rw [Int.sub_emod, Int.emod_self, Int.sub_zero, Int.emod_emod]
    rw [exact_sub le, gap, ← eq, Int.emod_eq_of_lt (by omega) (by omega)]
    omega
  · rename_i small
    rw [UInt64.le_iff_toNat_le] at small
    have le : ¬ val (m-x) ≤ val x := fun he => small (Int.ofNat_le.mp he)
    rw [exact_add (by omega),Int.emod_eq_of_lt (by omega) (by omega)]

def doubles (m : UInt64) : Nat → UInt64
  | 0 => 1
  | i + 1 => twice m (doubles m i)

theorem doubles_eq (h : Domain m) (i : Nat) :
    val (doubles m i) = (2 : Int)^i % val m := by
  have := h.lower
  induction i with
  | zero =>
    rw [doubles,Int.pow_zero,Int.emod_eq_of_lt (by decide) h.lower]
    rfl
  | succ j ih =>
    have lt : val (doubles m j) < val m := by
      rw [ih]
      exact Int.emod_lt_of_pos _ (by omega)
    rw [doubles,twice_eq h lt,ih,← Int.add_emod,Int.pow_succ, show (2 : Int)^j * 2 = 2^j + 2^j by omega]

def r2 (m : UInt64) : UInt64 := doubles m 128

theorem r2_eq (h : Domain m) : val (r2 m) = B * B % val m := by
  unfold r2
  rw [doubles_eq h]
  rfl

/-- x is the canonical word for the residue of n, scaled by the radix. -/
def Rep (m x : UInt64) (n : Nat) : Prop :=
  val x < val m ∧ val m ∣ val x - (n:Int) * B

variable {n k : Nat}

private theorem product_identity (z a b v w r : Int) :
    (z-a*b*r)*r = z*r-v*w + (v-a*r)*w + (w-b*r)*(a*r) := by grind

theorem multiply (h : Domain m) (hx : Rep m x n) (hy : Rep m y k) :
    Rep m (product m x y) (n*k) := by
  obtain ⟨small,cong⟩ := product_spec h hx.1 hy.1
  refine ⟨small,cancel h ?_⟩
  rw [Int.natCast_mul, product_identity _ _ _ (val x) (val y)]
  exact Int.dvd_add (Int.dvd_add cong (scale hx.2 _)) (scale hy.2 _)

theorem encode_small (h : Domain m) (hx : val x < val m) :
    Rep m (product m x (r2 m)) x.toNat := by
  have lim : val (r2 m) < val m := by
    rw [r2_eq h]
    exact Int.emod_lt_of_pos _ (by have := h.lower; omega)
  obtain ⟨small,cong⟩ := product_spec h hx lim
  refine ⟨small,cancel h ?_⟩
  have eq : val m ∣ val (r2 m) - B * B := by
    rw [r2_eq h]
    exact wrap _ _
  change val m ∣ (val (product m x (r2 m)) - val x * B) * B
  rw [show (val (product m x (r2 m)) - val x * B) * B =
    val (product m x (r2 m)) * B - val x * val (r2 m) +
    (val (r2 m) - B * B) * val x by grind]
  exact Int.dvd_add cong (scale eq _)

theorem normalize (h : Rep m x n) : Rep m x (n % m.toNat) := by
  refine ⟨h.1,?_⟩
  rw [Int.natCast_emod]
  change val m ∣ val x - ((n:Int) % val m) * B
  rw [show val x - ((n:Int) % val m) * B =
    (val x - (n:Int) * B) - ((n:Int) % val m - n) * B by grind]
  exact Int.dvd_sub h.2 (scale (wrap _ _) _)

/-- Equality of two Montgomery words for the same modulus is equality
    of their natural residues. -/
theorem rep_eq (h : Domain m) (hx : Rep m x n) (hy : Rep m y k)
    (hn : n < m.toNat) (hk : k < m.toNat) : x = y ↔ n = k := by
  constructor
  · intro eq
    have diff : val m ∣ ((n:Int) - k) * B := by
      rw [show ((n:Int) - k) * B = (val y - (k:Int) * B) - (val x - (n:Int) * B) by
        rw [eq]; grind]
      exact Int.dvd_sub hy.2 hx.2
    have rem := Int.emod_eq_emod_iff_emod_sub_eq_zero.mpr
      (Int.dvd_iff_emod_eq_zero.mp (cancel h diff))
    unfold val at rem
    rw [Int.emod_eq_of_lt (by omega) (Int.ofNat_lt.mpr hn),
      Int.emod_eq_of_lt (by omega) (Int.ofNat_lt.mpr hk)] at rem
    omega
  · rintro rfl
    have diff : val m ∣ val x - val y := by
      rw [show val x - val y = (val x - (n:Int) * B) - (val y - (n:Int) * B) by omega]
      exact Int.dvd_sub hx.2 hy.2
    have rem := Int.emod_eq_emod_iff_emod_sub_eq_zero.mpr (Int.dvd_iff_emod_eq_zero.mp diff)
    rw [Int.emod_eq_of_lt (word_range x).1 hx.1,Int.emod_eq_of_lt (word_range y).1 hy.1] at rem
    exact val_eq.mp rem

def one (m : UInt64) : UInt64 := product m 1 (r2 m)
def minusOne (m : UInt64) : UInt64 := product m (m-1) (r2 m)
def encode (m x : UInt64) : UInt64 := product m (x%m) (r2 m)

theorem one_rep (h : Domain m) : Rep m (one m) 1 :=
  encode_small (x := 1) h h.lower

theorem minus_rep (h : Domain m) : Rep m (minusOne m) (m.toNat - 1) := by
  have small := h.lower
  have eq : val (m-1) = val m - 1 := exact_sub (x := m) (y := 1) (Int.le_of_lt h.lower)
  have rep := encode_small (x := m-1) h (by omega)
  rw [show (m-1).toNat = m.toNat-1 by unfold val at *; omega] at rep
  exact rep

theorem encode_rep (h : Domain m) (x : UInt64) : Rep m (encode m x) (x.toNat % m.toNat) := by
  have lo := h.lower
  have small : val (x%m) < val m := by
    unfold val at *
    rw [UInt64.toNat_mod]
    exact Int.ofNat_lt.mpr (Nat.mod_lt _ (by omega))
  rw [← UInt64.toNat_mod]
  exact encode_small h small

/-! ## Binary powers and successive squarings -/

/-- The exponent is consumed low bit first. As in the device loop, the
    final base is not squared when the remaining exponent is zero. -/
def loop (m base acc : UInt64) (e : Nat) : UInt64 :=
  if e = 0 then acc else
    let acc' := if e % 2 = 1 then product m acc base else acc
    if e / 2 = 0 then acc' else loop m (product m base base) acc' (e / 2)
termination_by e

theorem loop_rep (h : Domain m) (hx : Rep m x n) (hy : Rep m y k) (e : Nat) :
    Rep m (loop m x y e) (k * n ^ e) := by
  induction e using Nat.strongRecOn generalizing x y n k with
  | ind e ih =>
    by_cases zero : e = 0
    · subst e
      rw [loop, if_pos rfl, Nat.pow_zero,Nat.mul_one]
      exact hy
    let z := if e % 2 = 1 then product m y x else y
    have hz : Rep m z (k * n ^ (e % 2)) := by
      by_cases low : e % 2 = 1
      · simp only [z,if_pos low,low,Nat.pow_one]
        exact multiply h hy hx
      · simp only [z,if_neg low,show e % 2 = 0 by omega,Nat.pow_zero,Nat.mul_one]
        exact hy
    have update : loop m x y e = loop m (product m x x) z (e/2) := by
      rw [loop,if_neg zero]
      change (if e / 2 = 0 then z else loop m (product m x x) z (e/2)) = _
      split
      · rename_i done
        rw [done,loop,if_pos rfl]
      · rfl
    have eq : k * n ^ (e % 2) * (n*n) ^ (e/2) = k * n ^ e := by
      rw [Nat.mul_assoc,← Nat.pow_two,← Nat.pow_mul,← Nat.pow_add,Nat.mod_add_div]
    rw [update,← eq]
    exact ih (e/2) (by omega) (multiply h hx hx) hz

def power (m b : UInt64) (d : Nat) : UInt64 := loop m (encode m b) (one m) d

theorem power_rep (h : Domain m) (b : UInt64) (d : Nat) :
    Rep m (power m b d) ((b.toNat % m.toNat) ^ d % m.toNat) := by
  have hpow := loop_rep h (encode_rep h b) (one_rep h) d
  rw [Nat.one_mul] at hpow
  exact normalize hpow

def search (m x : UInt64) : Nat → Prop
  | 0 => False
  | i+1 => x = minusOne m ∨ search m (product m x x) i

theorem search_eq (h : Domain m) (hx : Rep m x n) (hn : n < m.toNat) (s : Nat) :
    search m x s ↔ StrongTest.hasMinusOne m.toNat n s := by
  have lo : 1 < m.toNat := Int.ofNat_lt.mp h.lower
  induction s generalizing x n with
  | zero => exact Iff.rfl
  | succ s ih =>
    rw [search,StrongTest.hasMinusOne,rep_eq h hx (minus_rep h) hn (by omega)]
    exact or_congr Iff.rfl (ih (normalize (multiply h hx hx)) (Nat.mod_lt _ (by omega)))

def round (m b : UInt64) (d s : Nat) : Prop :=
  if m ≤ b ∧ b%m = 0 then True else
    let x := power m b d
    x = one m ∨ x = minusOne m ∨ search m (product m x x) (s-1)

/-- This includes the immediate return on a multiple of the modulus. -/
theorem round_eq (h : Domain m) (b : UInt64) (d s : Nat) :
    round m b d s ↔ StrongTest.round m.toNat b.toNat d s := by
  have lo : 1 < m.toNat := Int.ofNat_lt.mp h.lower
  have same : b%m = 0 ↔ b.toNat % m.toNat = 0 := by
    rw [← UInt64.toNat_inj,UInt64.toNat_mod]
    exact Iff.rfl
  have hx := power_rep h b d
  have hn : (b.toNat % m.toNat)^d % m.toNat < m.toNat := Nat.mod_lt _ (by omega)
  have hi := rep_eq h hx (one_rep h) hn lo
  have neg := rep_eq h hx (minus_rep h) hn (by omega)
  have later := search_eq h (normalize (multiply h hx hx))
    (Nat.mod_lt _ (by omega)) (s-1)
  simp only [round,StrongTest.round,UInt64.le_iff_toNat_le,same,hi,neg,later]

/-! ## The two actual bases and the split of the exponent -/

/-- Each multiply in this short hash wraps in one unsigned word. -/
def hash (m : UInt64) : UInt64 :=
  let u := ((m >>> 32) ^^^ m) * 0x45d9f3b3335b369
  let v := ((u >>> 32) ^^^ u) * 0x3335b36945d9f3b
  (v >>> 32) ^^^ v

def index (m : UInt64) : Fin 262144 :=
  ⟨(hash m &&& 0x3ffff).toNat, by
    rw [UInt64.toNat_and]
    exact Nat.lt_of_le_of_lt Nat.and_le_right (by decide)⟩

abbrev Table := Fin 262144 → UInt16

def selected (t : Table) (n : Nat) : Nat :=
  (t (index (UInt64.ofNat n))).toNat

/-- Count trailing zeroes of a positive integer. This is the mathematical
    operation performed by the first-set-bit instruction minus one. -/
def trailing (n : Nat) : Nat :=
  if n = 0 ∨ n % 2 = 1 then 0 else trailing (n/2) + 1
termination_by n

theorem trailing_eq {d s : Nat} (odd : d % 2 = 1) :
    trailing (d * 2 ^ s) = s := by
  have positive : 0 < d := by omega
  induction s with
  | zero =>
    rw [Nat.pow_zero,Nat.mul_one,trailing,if_pos (.inr odd)]
  | succ s ih =>
    have pos : 0 < d * 2 ^ s := Nat.mul_pos positive (Nat.pow_pos (by decide))
    rw [Nat.pow_succ,← Nat.mul_assoc,trailing,if_neg (by omega),
        Nat.mul_div_cancel _ (by decide),ih]

def count (m : UInt64) : Nat := trailing (m-1).toNat
def exponent (m : UInt64) : Nat := ((m-1) >>> UInt64.ofNat (count m)).toNat

theorem device_domain (dom : Sieve.TestDomain n) :
    (UInt64.ofNat n).toNat = n ∧ Domain (UInt64.ofNat n) := by
  have lo := dom.1
  have hi := dom.2.1
  have odd := dom.2.2.1
  have eq := UInt64.toNat_ofNat_of_lt' (show n < UInt64.size by
    change n < 2^64
    omega)
  refine ⟨eq,?_⟩
  constructor <;> simp only [val,B,eq] <;> omega

theorem split_eq (dom : Sieve.TestDomain n) {d s : Nat}
    (split : n - 1 = d * 2 ^ s) (odd : d % 2 = 1) :
    s < 63 ∧ count (UInt64.ofNat n) = s ∧ exponent (UInt64.ofNat n) = d := by
  have lo := dom.1
  have hi := dom.2.1
  have norm := (device_domain dom).1
  have lim : s < 63 := by
    have size := Nat.mul_le_mul_right (2^s) (show 1 ≤ d by omega)
    rw [Nat.one_mul] at size
    by_cases ge : 63 ≤ s
    · have := Nat.pow_le_pow_right (by decide : 0 < 2) ge
      omega
    · omega
  have e : (UInt64.ofNat n - 1).toNat = n-1 := by
    rw [UInt64.toNat_sub, UInt64.toNat_one, norm]
    omega
  have ct : count (UInt64.ofNat n) = s := by
    rw [count,e,split,trailing_eq odd]
  refine ⟨lim,ct,?_⟩
  have fit : s < UInt64.size := by change s < 2 ^ 64; omega
  rw [exponent,ct,UInt64.toNat_shiftRight,e,UInt64.toNat_ofNat_of_lt' fit,
    Nat.mod_eq_of_lt (show s < 64 by omega)]
  exact (StrongTest.split_shape dom split odd).2

def pair (t : Table) (n : Nat) : Prop :=
  let m := UInt64.ofNat n
  let d := exponent m
  let s := count m
  round m 2 d s ∧ round m (t (index m)).toUInt64 d s

/-- Even when the input is composite or a table entry is zero, the word
    operations compute the mathematical two-round predicate. -/
theorem pair_eq (t : Table) (dom : Sieve.TestDomain n) :
    pair t n ↔ StrongTest.pair (selected t) n := by
  obtain ⟨d,s,e,odd⟩ := StrongTest.parts (n := n-1) (by have := dom.1; omega)
  obtain ⟨norm,valid⟩ := device_domain dom
  obtain ⟨_,ct,exp⟩ := split_eq dom e odd
  rw [StrongTest.pair_rounds dom e odd]
  simp only [pair,ct,exp,round_eq valid,norm,UInt16.toNat_toUInt64]
  exact Iff.rfl

end TileOp.CudaMontgomery

namespace TileOp.CudaMontgomery
open Radial

variable {roots : Nat → Int} {n : Nat}

/-- The one-sided implication for an actual two-round test. The hypotheses
    on the table concern positivity alone. -/
theorem prime_passes (t : Table) (positive : ∀ i, 0 < (t i).toNat)
    (dom : Sieve.TestDomain n) (hp : IsPrime n) : pair t n :=
  (pair_eq t dom).mpr (StrongTest.keep_prime (fun _ => positive _) hp)

theorem accepted_eq (t : Table) (hf : Sieve.ValidRoots roots) {r R : Int}
    (hr : 100 ≤ r) {z : Point} (fit : Sieve.Fits z) :
    Sieve.Accepted roots (pair t) r R z ↔
    Sieve.Accepted roots (StrongTest.pair (selected t)) r R z := by
  unfold Sieve.Accepted
  refine and_congr_right fun mask => and_congr_right fun x =>
    and_congr_right fun xy => and_congr_right fun low => and_congr_right fun _ => ?_
  apply or_congr
  · refine and_congr_right fun axis => and_congr_right fun three => and_congr_right fun clear => ?_
    have eq : z = (0,z.2) := Prod.ext axis rfl
    have lower := Sieve.axis_large (b := z.2) hr (eq ▸ low) (by omega) three
    have upper := fit.2.2
    exact pair_eq t ⟨by omega,by omega,clear⟩
  · refine and_congr_right fun off => or_congr Iff.rfl (and_congr_right fun _ => ?_)
    exact pair_eq t (Sieve.off_axis_input hf hr low fit off mask).2.2

/-- The two data tables used for one run. Only the root congruences and
    nonzero witness words are relevant for a negative. -/
structure Input where
  roots : Nat → Int
  table : Table
  validRoots : Sieve.ValidRoots roots
  positive : ∀ i, 0 < (table i).toNat

namespace Input

variable (u : Input) (a : Annulus)

def screen : StrongTest.Screen :=
  ⟨u.roots, selected u.table, u.validRoots, fun _ => u.positive _⟩

/-- The signed halo is the same before clipping. On this halo, the
    concrete word arithmetic and the mathematical test agree. -/
theorem screened_eq (domain : a.ArithmeticDomain) (t : a.Tile) :
    a.screened u.roots (pair u.table) t =
      a.screened u.screen.roots (StrongTest.pair u.screen.choose) t := by
  funext p
  apply propext
  exact and_congr_right fun halo =>
    accepted_eq u.table u.validRoots (by have := domain.radius; omega)
      (Sieve.halo_fits t domain.fits halo)

/-- The actual round arithmetic supplies all the bits used by the
    unbounded mathematical encoding of the enlarged graph. -/
theorem masks (domain : a.ArithmeticDomain) (t : a.Tile) :
    a.mask t (a.screened u.roots (pair u.table) t) = ((u.screen.encoding a).bits t).bits ∧
    ∀ f, a.mask t (fun p => a.screened u.roots (pair u.table) t p ∧
      (u.screen.graph a).strip t f p) = ((u.screen.encoding a).strips t f).bits := by
  rw [u.screened_eq a domain t]
  exact u.screen.masks a t

noncomputable def packets (prior : a.Tile → Prop) : a.Tile → Local.Packet.Wire :=
  u.screen.packets a (u.screen.encoding a) prior

/-- Complete valid packets are still a hypothesis. There is no further
    premise about primality, pseudoprimes or modular exponentiation. -/
theorem barrier (prior : a.Tile → Prop) (w : a.Tile → Local.Packet.Wire)
    (domain : a.ArithmeticDomain) (hk : a.K ≤ 40)
    (copy : ∀ t, w t = u.packets a prior t)
    (ok : ∀ t, Local.Packet.accepted (w t))
    (no : ¬ (a.decoded w a.columns).span)
    {p : Point} (h : OriginReach GPrime a.K p) :
    ¬ SqrtSumLE ((a.R : Int) ^ 2) (normSq p) a.K :=
  u.screen.barrier a (u.screen.encoding a) prior w domain hk copy ok no h

end Input
end TileOp.CudaMontgomery
