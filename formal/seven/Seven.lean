import TileOp.Walk

/-!
# How many times must we change sides?

The vertical cut between pieces 60 and 61 of the upper K36 test.
We number the sides from the target backwards. A jump which stays on
one side costs zero. A jump across the line costs one, in either direction.

The lower bound is a certificate of exclusion. A sheet contains seven
sets of possible positions. Set i is on the right for even i and on the
left for odd i. The sets need not be disjoint and may include composites.
No set may meet the starting disk. From set i, every legal jump must land
in the same set, or on the opposite side in a neighbouring set. Leaving
set 6 by a change of side requires no check. We have already spent seven.

For each row we check these conditions using bit sets. The certificate may
explain a hole by giving a proper divisor of the squared norm. No assumption
about the construction, factor search, tile reports or cut records is used.
-/

namespace TileOp.Seven
open Radial
set_option exponentiation.threshold 4096

def target : Point := (53927703,59097070)
def right (p : Point) : Bool := decide (53927534 ≤ p.1)
def cost (p q : Point) : Nat := if right p = right q then 0 else 1

def changes (p : Point) : List Point → Nat
  | [] => 0
  | q :: xs => cost p q + changes q xs

/-- Only these 3,000 columns require explicit labels. -/
def point (x y : Nat) : Point := (↑(53926200 + x : Nat), ↑y)

def inside (a b : Nat) : Bool := decide (a &&& b = a)
def lane (r d : Nat) : Nat := (r >>> (3000 * d)) &&& (2^3000 - 1)

theorem carry {a b i : Nat} (sub : inside a b = true)
    (hit : a.testBit i = true) : b.testBit i = true := by
  have h := congrArg (fun n => n.testBit i) (of_decide_eq_true sub)
  simpa [Nat.testBit_and, hit] using h

theorem in_lane {r d i : Nat} (hi : i < 3000) :
    (lane r d).testBit i = r.testBit (3000*d+i) := by
  unfold lane
  rw [Nat.testBit_and, Nat.testBit_shiftRight, Nat.testBit_two_pow_sub_one]
  simp [hi]

/-- A packed list of (column, divisor) pairs. The 12 low bits give the
    column. An invalid entry cannot remove a single candidate. -/
def holes (y : Nat) : Nat → Nat → Nat
  | 0, _ => 0
  | k+1, a =>
    let x := a % 4096
    let d := (a >>> 12) % 268435456
    let z := (53926200 + x)*(53926200 + x) + y*y
    let bit := if 1 < d ∧ d < z ∧ z % d = 0 then 1 <<< x else 0
    bit ||| holes y k (a >>> 40)

theorem hole {y k a i : Nat} (hy : 0 < y) (hit : (holes y k a).testBit i = true) :
    ¬ GPrime (point i y) := by
  induction k generalizing a with
  | zero => simp [holes] at hit
  | succ k ih =>
    rw [holes] at hit
    simp only [Nat.testBit_or, Bool.or_eq_true] at hit
    rcases hit with h | h
    · split at h
      next ok =>
        rw [Nat.shiftLeft_eq, Nat.one_mul, Nat.testBit_two_pow] at h
        have val : a % 4096 = i := of_decide_eq_true h
        subst i
        intro hp
        rcases hp with ⟨_,_,prime⟩ | ⟨z,_⟩ | ⟨z,p,_⟩
        · have eq : (normSq (point (a % 4096) y)).toNat =
              (53926200+a%4096)*(53926200+a%4096)+y*y := by
            simp only [point, normSq, ← Int.natCast_pow, ← Int.natCast_add, Int.toNat_natCast,
              Nat.pow_two]
          rw [eq] at prime
          have hdiv := prime.2 _ (Nat.dvd_of_mod_eq_zero ok.2.2)
          omega
        · unfold point at z
          dsimp at z
          omega
        · simp only [point] at z
          omega
      next => simp at h
    · exact ih h

/-- The horizontal reach of a jump at vertical distance 0 through 6. -/
def reach (j : Nat) : Nat :=
  if j = 0 then 6 else if j ≤ 3 then 5 else
  if j = 4 then 4 else if j = 5 then 3 else 0

def widen (m : Nat) : Nat → Nat
  | 0 => m
  | k+1 => widen m k ||| (m <<< (k+1)) ||| (m >>> (k+1))

theorem wider {m i j k : Nat} (h : m.testBit i = true)
    (le : i ≤ j + k) (ge : j ≤ i + k) : (widen m k).testBit j = true := by
  induction k with
  | zero =>
    have eq : i = j := by omega
    simpa [widen, eq] using h
  | succ k ih =>
    rw [widen, Nat.testBit_or, Nat.testBit_or, Nat.testBit_shiftLeft, Nat.testBit_shiftRight]
    by_cases a : i = k + 1 + j
    · rw [← a, h]
      simp
    by_cases b : j = i + (k + 1)
    · have t : j - (k + 1) = i := by omega
      simp [t, h, show j ≥ k+1 by omega]
    simp [ih (by omega) (by omega)]

/-- All possible destinations in row y, in the lanes of their sources.
    The six neighbouring rows in each direction constitute the overlap. -/
def arrival (sheet : Nat → Nat) (y : Nat) : Nat → Nat
  | 0 => widen (sheet y) 6
  | n+1 => arrival sheet y n ||| widen (sheet (y+(n+1)) ||| sheet (y-(n+1))) (reach (n+1))

theorem arrivals {sheet : Nat → Nat} {t y n i : Nat}
    (bound : (t-y : Nat) + (y-t) ≤ n)
    (h : (widen (sheet t) (reach ((t-y)+(y-t)))).testBit i = true) :
    (arrival sheet y n).testBit i = true := by
  induction n with
  | zero =>
    have e : t = y := by omega
    subst t
    simpa [arrival, reach] using h
  | succ n ih =>
    rw [arrival, Nat.testBit_or, Bool.or_eq_true]
    by_cases small : (t-y : Nat) + (y-t) ≤ n
    · exact Or.inl (ih small)
    right
    have e : (t-y : Nat) + (y-t) = n+1 := by omega
    rw [e] at h
    have lift : ∀ v r w : Nat, inside v w = true → (widen v r).testBit i = true →
        (widen w r).testBit i = true := by
      intro v r w sub a
      induction r with
      | zero => exact carry sub a
      | succ r ih =>
        simp only [widen, Nat.testBit_or, Bool.or_eq_true, Nat.testBit_shiftLeft,
          Nat.testBit_shiftRight, Bool.and_eq_true] at a ⊢
        rcases a with (left | ⟨ge,b⟩) | b
        · exact Or.inl (Or.inl (ih left))
        · exact Or.inl (Or.inr ⟨ge, carry sub b⟩)
        · exact Or.inr (carry sub b)
    refine lift _ _ _ ?_ h
    unfold inside
    apply decide_eq_true
    have r : t = y+(n+1) ∨ t = y-(n+1) := by omega
    apply Nat.eq_of_testBit_eq
    intro j
    rw [Nat.testBit_and, Nat.testBit_or]
    rcases r with r | r <;> rw [r] <;> cases (sheet (y+(n+1))).testBit j <;>
      cases (sheet (y-(n+1))).testBit j <;> rfl

/-- The set numbers alternate. Each row has a suggested lower bound on x
    keeping all these sets beyond the inner collar. -/
def east (d : Nat) : Bool := decide (d % 2 = 0)
def lo (l d : Nat) : Nat := max l (if east d then 1334 else 6)
def hi (d : Nat) : Nat := if east d then 2994 else 1334

def valid (y l r d : Nat) : Bool :=
  let m := lane r d
  decide (m = 0) || (decide (59091906 ≤ y ∧ y < 59097294) &&
    decide (80000006^2 < (53926200+l)^2 + y^2) &&
    (decide (m &&& (2^(lo l d)-1) = 0) && inside m (2^(hi d)-1)))

def available (b r d : Nat) : Nat :=
  b ||| lane r d ||| lane r (d-1) |||
    (if d = 6 then 2^1334-1 else lane r (d+1))

def test (sheet : Nat → Nat) (y l count data : Nat) : Bool :=
  let r := sheet y
  let a := arrival sheet y 6
  let b := holes y count data
  (List.range 7).all fun d =>
    valid y l r d && inside (lane a d) (available b r d)

def Good (sheet : Nat → Nat) (y : Nat) : Prop :=
  ∃ l count data, test sheet y l count data = true

def Zone (sheet : Nat → Nat) (a n : Nat) : Prop :=
  ∀ y, a ≤ y → y < a+n → Good sheet y

structure Row where
  low : Nat
  count : Nat
  data : Nat

def block (sheet : Nat → Nat) (y : Nat) : List Row → Bool
  | [] => true
  | r :: tail => test sheet y r.low r.count r.data && block sheet (y+1) tail

theorem by_rows {sheet : Nat → Nat} (y : Nat) (xs : List Row) (h : block sheet y xs = true) :
    Zone sheet y xs.length := by
  induction xs generalizing y with
  | nil =>
    intro z a b
    simp at b
    omega
  | cons r xs ih =>
    rw [block, Bool.and_eq_true] at h
    intro z a b
    rw [List.length_cons] at b
    by_cases eq : z = y
    · subst z
      exact ⟨r.low,r.count,r.data,h.1⟩
    · exact ih (y+1) h.2 z (by omega) (by omega)

theorem append {sheet : Nat → Nat} {a n m : Nat}
    (s : Zone sheet a n) (t : Zone sheet (a+n) m) : Zone sheet a (n+m) := by
  intro y low high
  by_cases h : y < a+n
  · exact s y low h
  · exact t y (by omega) (by omega)

end TileOp.Seven
