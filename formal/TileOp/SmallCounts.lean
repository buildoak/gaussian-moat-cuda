import TileOp.OctantCount
import TileOp.Theorem

/-!
# Small counts by sieving in the kernel

An integer holds one bit per possible norm. The pattern for d marks
0, d, 2d, … . For each d up to the trial bound we start the repetitions
at 2d. Thus d itself survives unless some smaller divisor removed it.
No list of primes and no evaluation by compiled code is needed.
-/

namespace TileOp.SmallCounts

open Radial OctantCount

/-- Place two copies end to end, until the next copy starts beyond x. -/
def marks (x d : Nat) : Nat → Nat
  | 0 => 1
  | k + 1 =>
    let w := marks x d k
    if x < d * 2^k then w else w ||| (w <<< (d * 2^k))

def every (x d : Nat) := marks x d 18

def multiples (x : Nat) : Nat → Nat
  | 0 => 3
  | 1 => 3
  | d + 2 =>
    let a := d + 2
    multiples x (d+1) ||| (every x a <<< (a+a))

def pattern (x b j : Nat) :=
  let choose := (every x 4 <<< j) % (1 <<< (x + 1))
  choose ^^^ (choose &&& multiples x b)

/-- Count the lowest 2^k bits. The halves are disjoint. -/
def ones : Nat → Nat → Nat
  | 0, x => x % 2
  | k + 1, x =>
    if x = 0 then 0
    else ones k (x % (1 <<< (2^k))) + ones k (x >>> (2^k))

/-- 18 levels suffice for the largest interval below 262144. -/
def count (x b j : Nat) := ones 18 (pattern x b j)

variable {d x i j b : Nat}

private theorem shifted (hd : 0 < d) (hi : i ≤ x) (k : Nat) :
    (marks x d k).testBit i = true ↔ d ∣ i ∧ i < d * 2^k := by
  induction k generalizing i with
  | zero =>
    rw [marks, Nat.pow_zero, Nat.mul_one, show 1 = (2:Nat)^0 by decide,
      Nat.testBit_two_pow, decide_eq_true_eq]
    constructor
    · rintro rfl
      exact ⟨Nat.dvd_zero _,hd⟩
    · rintro ⟨dvd,lt⟩
      by_cases pos : 0 < i
      · exact False.elim (Nat.not_le_of_gt lt (Nat.le_of_dvd pos dvd))
      · omega
  | succ k ih =>
    rw [marks, Nat.pow_succ, ← Nat.mul_assoc]
    split
    · rw [ih hi]
      omega
    · have period := Nat.dvd_mul_right d (2^k)
      rw [Nat.testBit_or, Nat.testBit_shiftLeft, Bool.or_eq_true, Bool.and_eq_true,
        decide_eq_true_eq, ih hi, ih (Nat.le_trans (Nat.sub_le _ _) hi)]
      constructor
      · rintro (h | ⟨ge,div,_⟩)
        · exact ⟨h.1,by omega⟩
        · exact ⟨(Nat.sub_add_cancel ge) ▸ (Nat.dvd_add div period),by omega⟩
      · rintro ⟨div,high⟩
        by_cases lt : i < d * 2 ^ k
        · exact .inl ⟨div,lt⟩
        exact .inr ⟨by omega,Nat.dvd_sub div period,by omega⟩

private theorem periodic (small : x < 2^18) (hi : i ≤ x) (hd : 0 < d) :
    (every x d).testBit i = true ↔ d ∣ i := by
  have := Nat.mul_le_mul_right (2^18) (show 1 ≤ d from hd)
  rw [every, shifted hd hi, and_iff_left (by omega)]

private theorem base : (3:Nat).testBit i = false ↔ 2 ≤ i := by
  rw [show (3:Nat) = 2^0 ||| 2^1 by decide, Bool.eq_false_iff, ne_eq, Nat.testBit_or,
    Bool.or_eq_true, Nat.testBit_two_pow, Nat.testBit_two_pow,
    decide_eq_true_eq, decide_eq_true_eq]
  omega

private theorem removed (small : x < 2^18) (hi : i ≤ x) (pos : 0 < i) (hd : 2 ≤ d) :
    (every x d <<< (d+d)).testBit i = false ↔ (d ∣ i → i = d) := by
  rw [Bool.eq_false_iff, ne_eq, Nat.testBit_shiftLeft, Bool.and_eq_true, decide_eq_true_eq,
    periodic small (Nat.le_trans (Nat.sub_le _ _) hi) (by omega)]
  have dd := Nat.dvd_add (Nat.dvd_refl d) (Nat.dvd_refl d)
  constructor
  · intro h div
    have small' : i < d+d :=
      Nat.lt_of_not_ge fun ge => h ⟨ge,Nat.dvd_sub div dd⟩
    have le := Nat.le_of_dvd pos div
    by_cases eq : i = d
    · exact eq
    have := Nat.le_of_dvd (by omega : 0 < i - d) (Nat.dvd_sub div (Nat.dvd_refl d))
    omega
  · rintro h ⟨ge,div⟩
    have eq := h ((Nat.sub_add_cancel ge) ▸ (Nat.dvd_add div dd))
    omega

private theorem remaining (small : x < 2^18) (hi : i ≤ x) (b : Nat) :
    (multiples x b).testBit i = false ↔ 2 ≤ i ∧ ∀ d, 2 ≤ d → d ≤ b → d ∣ i → i = d := by
  induction b with
  | zero =>
    rw [multiples, base]
    exact ⟨fun h => ⟨h,fun d _ _ _ => by omega⟩, And.left⟩
  | succ b ih =>
    cases b with
    | zero =>
      rw [multiples, base]
      exact ⟨fun h => ⟨h,fun d _ _ _ => by omega⟩, And.left⟩
    | succ b =>
      rw [multiples]
      rw [Nat.testBit_or, Bool.or_eq_false_iff, ih]
      constructor
      · rintro ⟨⟨le,old⟩,here⟩
        refine ⟨le,?_⟩
        intro d hd bound div
        by_cases prev : d ≤ b+1
        · exact old d hd prev div
        have eq : d = b+2 := by omega
        subst d
        exact (removed small hi (by omega) (by omega)).mp here div
      · rintro ⟨le,test⟩
        exact ⟨⟨le,fun d hd prev => test d hd (by omega)⟩,
          (removed small hi (by omega) (by omega)).mpr (test _ (by omega) (by omega))⟩

private theorem prime (small : x < 2^18) (hi : i ≤ x) (bound : x < (b+1)*(b+1)) :
    (multiples x b).testBit i = false ↔ IsPrime i := by
  rw [remaining small hi]
  constructor
  · rintro ⟨lo,test⟩
    apply Boundary.prime_by_trial (m := min i (b+1)) lo
    · rw [Nat.min_def]
      split
      · simpa using Nat.mul_lt_mul_of_pos_right (show 1 < i by omega) (show 0 < i by omega)
      · exact Nat.lt_of_le_of_lt hi bound
    · intro d hd div
      have ⟨_,top⟩ := Nat.lt_min.mp d.isLt
      have := test d hd (by omega) div
      omega
  · intro hp
    exact ⟨hp.1, fun d hd _ div => ((hp.2 _ div).resolve_left (by omega)).symm⟩

private theorem keep (u v : Bool) : (u ^^ (u && v)) = true ↔ u = true ∧ v = false := by
  cases u <;> cases v <;> decide

theorem pattern_spec (small : x < 2^18) (bound : x < (b+1)*(b+1)) (res : j < 4) :
    (pattern x b j).testBit i = true ↔ i ≤ x ∧ IsPrime i ∧ i % 4 = j := by
  rw [pattern, Nat.testBit_xor, Nat.testBit_and, keep,
    Nat.one_shiftLeft, Nat.testBit_mod_two_pow, Bool.and_eq_true, decide_eq_true_eq,
    Nat.testBit_shiftLeft, Bool.and_eq_true, decide_eq_true_eq]
  by_cases hi : i ≤ x
  · rw [periodic small (Nat.le_trans (Nat.sub_le _ _) hi) (by decide),
      Nat.dvd_iff_mod_eq_zero, prime small hi bound, and_iff_right hi,
      and_iff_right (show i < x+1 by omega), and_comm]
    exact and_congr_right fun _ => by omega
  · have h : ¬ i < x + 1 := by omega
    simp [hi,h]

theorem ones_spec (k n : Nat) :
    ones k n = ((List.range (2^k)).filter n.testBit).length := by
  induction k generalizing n with
  | zero =>
    by_cases h : n % 2 = 1
    · simp [ones, Nat.testBit_zero, h]
    · have h0 : n % 2 = 0 := by omega
      simp [ones, Nat.testBit_zero, h0]
  | succ k ih =>
    rw [ones]
    split
    · subst n
      have none : (List.range (2 ^ (k+1))).filter (0:Nat).testBit = [] := by
        rw [List.filter_eq_nil_iff]
        exact fun v _ => by rw [Nat.zero_testBit]; decide
      rw [none]
      rfl
    · have first :
          (List.range (2^k)).filter (n % (1 <<< (2^k))).testBit =
          (List.range (2^k)).filter n.testBit := by
        apply List.filter_congr
        intro a ha
        rw [Nat.one_shiftLeft, Nat.testBit_mod_two_pow]
        simp [List.mem_range.mp ha]
      have second : (n >>> (2^k)).testBit = n.testBit ∘ (fun a => 2^k + a) := by
        funext a
        exact Nat.testBit_shiftRight _
      rw [ih, ih, first, second, Nat.pow_succ, Nat.mul_two, List.range_add, List.filter_append,
        List.length_append, List.filter_map, List.length_map]

theorem count_eq (small : x < 2^18) (bound : x < (b+1)*(b+1)) (res : j < 4) :
    count x b j = pi j x := by
  rw [count, ones_spec, pi, progression]
  let f : Nat → Bool := (pattern x b j).testBit
  have extra :
      ((List.range (2^18-(x+1))).map fun v => x+1+v).filter f = [] := by
    rw [List.filter_eq_nil_iff]
    intro v hv
    obtain ⟨a,_,rfl⟩ := List.mem_map.mp hv
    intro yes
    have := ((pattern_spec small bound res).mp yes).1
    omega
  have split : List.range (2^18) =
      List.range (x+1) ++ ((List.range (2^18-(x+1))).map fun v => x+1+v) := by
    rw [← List.range_add, Nat.add_sub_of_le small]
  rw [split, List.filter_append, extra, List.append_nil]
  apply congrArg List.length
  apply List.filter_congr
  intro v hv
  rw [Bool.eq_iff_iff, pattern_spec small bound res, Bool.and_eq_true,
    ordinary_spec, decide_eq_true_eq, and_iff_right (Nat.le_of_lt_succ (List.mem_range.mp hv))]

/-! ## Two small inventories in Appendices A and C -/

set_option maxRecDepth 8192
set_option maxHeartbeats 3000000

/-- The four residue classes in order. The sole even prime is 2. -/
theorem table :
    pi 0 10000 = 0 ∧ pi 1 10000 = 609 ∧ pi 2 10000 = 1 ∧ pi 3 10000 = 619 := by
  have v (j : Nat) (res : j < 4) := count_eq (x := 10000) (b := 100) (by decide) (by decide) res
  rw [← v 0 (by decide), ← v 1 (by decide), ← v 2 (by decide), ← v 3 (by decide)]
  decide +kernel

private theorem partition (xs : List Nat) :
    (xs.filter ordinary).length =
      (xs.filter fun n => ordinary n && decide (n % 4 = 0)).length +
      (xs.filter fun n => ordinary n && decide (n % 4 = 1)).length +
      (xs.filter fun n => ordinary n && decide (n % 4 = 2)).length +
      (xs.filter fun n => ordinary n && decide (n % 4 = 3)).length := by
  induction xs with
  | nil => rfl
  | cons n xs ih =>
    have rem : n % 4 = 0 ∨ n % 4 = 1 ∨ n % 4 = 2 ∨ n % 4 = 3 := by omega
    cases eq : ordinary n <;> rcases rem with h|h|h|h <;>
      simp [eq,h] <;> omega

theorem table_size : ((List.range 10001).filter ordinary).length = 1229 := by
  have split (n : Nat) :
      ((List.range (n+1)).filter ordinary).length = pi 0 n + pi 1 n + pi 2 n + pi 3 n :=
    partition _
  have t := split 10000
  rw [table.1, table.2.1, table.2.2.1, table.2.2.2] at t
  exact t

theorem to_450 :
    pi 1 202500 = 9079 ∧ pi 3 450 = 44 ∧ pi 1 2303 = 167 ∧ pi 3 47 = 8 := by
  rw [← count_eq (b := 450) (by decide) (by decide) (by decide),
      ← count_eq (b := 21) (by decide) (by decide) (by decide),
      ← count_eq (b := 48) (by decide) (by decide) (by decide),
      ← count_eq (b := 6) (by decide) (by decide) (by decide)]
  decide +kernel

/-- All the primes in the test where the sieve used to erase the starts. -/
theorem lost_count : Counts (Ring (Oct GPrime) 48 450) 8948 := by
  have outer : G 202500 = 9124 := by
    have root : Grid.floorRoot 202500 = 450 := Annulus.margin_eq (by decide) (by decide)
    rw [G,root,to_450.1,to_450.2.1]
    decide
  have inner : G 2303 = 176 := by
    have root : Grid.floorRoot 2303 = 47 := Annulus.margin_eq (by decide) (by decide)
    rw [G,root,to_450.2.2.1,to_450.2.2.2]
    decide
  have h := annulus_count 48 450 (by decide)
  rw [show (450:Nat)^2 = 202500 by decide,show (48:Nat)^2 - 1 = 2303 by decide,
    outer,inner] at h
  exact h
end TileOp.SmallCounts
