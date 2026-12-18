import ThinData

/-!
# The space between two lines

Give me a height A for each of 451 columns. Colour everything at or
below that height green. Starting anywhere in green, how high can the
impala get in one jump? We supply a second row of heights B and check
that every possible landing is at or below B.

We are in trouble if a prime can sit in the space above A and up to B.
There is exactly one.
-/

namespace TileOp.Thin
open Radial

set_option Elab.async false
set_option maxRecDepth 4096
set_option maxHeartbeats 2000000

/-- Read six bits for column x. The low six belong to the axis. -/
def level (word x : Nat) := 60010407 + (word >>> (6*x)) % 64

def Under (p : Point) : Prop := p.2 ≤ (level bottom p.1.toNat : Int)
def Within (p : Point) : Prop := p.2 ≤ (level top p.1.toNat : Int)

theorem limits (word x : Nat) :
    60010407 ≤ level word x ∧ level word x ≤ 60010470 := by
  unfold level
  have := Nat.mod_lt (word >>> (6*x)) (show 0 < 64 by decide)
  omega

private def factor (n d : Nat) : Bool :=
  Nat.ble 2 d && Nat.ble (d+1) n && Nat.beq (n%d) 0

private theorem divides {n d : Nat} (h : factor n d = true) : ¬ IsPrime n := by
  simp only [factor,Bool.and_eq_true,Nat.ble_eq,Nat.beq_eq] at h
  intro yes
  exact (yes.2 d (Nat.dvd_of_mod_eq_zero h.2)).elim
    (Nat.ne_of_gt h.1.1) (Nat.ne_of_lt h.1.2)

/-- On the axis we have to test the height, even though its square
    is composite. At x greater than zero we test the norm. -/
private def blank (x y d : Nat) : Bool :=
  Nat.ble 1 y &&
    (if x = 0 then !(Nat.beq (y%4) 3) || factor y d else factor (x*x + y*y) d)

private theorem reject {x y d : Nat} (h : blank x y d = true) :
    ¬ GPrime (x,y) := by
  rw [blank,Bool.and_eq_true,Nat.ble_eq] at h
  obtain ⟨pos,h⟩ := h
  rintro (⟨hx,_,p⟩ | ⟨axis,p,m⟩ | ⟨axis,_⟩)
  · change (x : Int) ≠ 0 at hx
    rw [if_neg (by omega : x ≠ 0)] at h
    have eq : (normSq (x,y)).toNat = x*x + y*y := by
      simp only [normSq, ← Int.natCast_pow, ← Int.natCast_add, Int.toNat_natCast, Nat.pow_two]
    rw [eq] at p
    exact divides h p
  · change (x : Int) = 0 at axis
    change IsPrime y at p
    change y % 4 = 3 at m
    rw [if_pos (by omega : x = 0),m] at h
    exact divides h p
  · change (y : Int) = 0 at axis
    omega

/-- The one exception is named in the test. The proof that it really
    is a Gaussian prime is in ThinData, with the other two primes. -/
private def band (x : Nat) : Nat → Nat → Nat → Bool
  | _, 0, ds => Nat.beq ds 0
  | y, n+1, ds =>
    ((Nat.beq x 450 && Nat.beq y 60010451) || blank x y (ds % 67108864)) &&
    band x (y+1) n (ds >>> 26)

private theorem band_sound {x a n ds : Nat} (h : band x a n ds = true) {y : Int}
    (lo : (a : Int) ≤ y) (hi : y < (a : Int) + n) (prime : GPrime (x,y)) :
    ((x : Int),y) = Z := by
  induction n generalizing a ds with
  | zero => omega
  | succ n ih =>
    rw [band,Bool.and_eq_true] at h
    by_cases at_a : y = (a : Int)
    · subst y
      have thisSite := h.1
      rw [Bool.or_eq_true] at thisSite
      rcases thisSite with found | bad
      · simp only [Bool.and_eq_true,Nat.beq_eq] at found
        rw [found.1,found.2]
        rfl
      · exact False.elim (reject bad prime)
    · exact ih h.2 (by omega) (by omega)

/-- The index runs from six steps to the left through six to the right.
    The allowance is the maximum number of steps up. -/
private def profile : List (Nat × Nat) :=
  [(0,2),(1,3),(2,4),(3,5),(4,6),(5,6),(6,6),(7,6),(8,6),(9,5),(10,4),(11,3),(12,2)]

private theorem complete : ∀ i : Fin 13, ∃ e ∈ profile, e.1 = i.val ∧
    (e.2 : Int)^2 ≤ 40 - ((6 : Int) - i.val)^2 ∧
    40 - ((6 : Int) - i.val)^2 < ((e.2 : Int) + 1)^2 := by
  decide +kernel

private def fits (x : Nat) : Bool :=
  profile.all fun e =>
    let next := x + e.1
    Nat.ble next 5 || Nat.ble 457 next ||
      Nat.ble (level bottom x + e.2) (level top (next-6))

private def column (x ds : Nat) : Bool :=
  (Nat.ble (level bottom x) (level top x) && fits x) &&
  band x (level bottom x+1) (level top x - level bottom x) ds

private def allColumns (x : Nat) : List Nat → Bool
  | [] => Nat.beq x 451
  | ds::rest => column x ds && allColumns (x+1) rest

private theorem locate {x i : Nat} {words : List Nat} (h : allColumns x words = true)
    (lo : x ≤ i) (hi : i ≤ 450) : ∃ ds, column i ds = true := by
  induction words generalizing x with
  | nil => rw [allColumns,Nat.beq_eq] at h; omega
  | cons ds rest ih =>
    rw [allColumns,Bool.and_eq_true] at h
    rcases Nat.eq_or_lt_of_le lo with eq|more
    · exact ⟨ds,eq ▸ h.1⟩
    · exact ih h.2 more

private theorem checked : allColumns 0 proofs = true := by decide +kernel

private theorem ready {x : Nat} (hi : x ≤ 450) :
    (level bottom x ≤ level top x ∧ fits x = true) ∧
    ∃ ds, band x (level bottom x+1) (level top x-level bottom x) ds = true := by
  obtain ⟨ds,h⟩ := locate checked (Nat.zero_le x) hi
  simp only [column,Bool.and_eq_true,Nat.ble_eq] at h
  exact ⟨h.1,ds,h.2⟩

/-- A single jump inside the strip, from anywhere at or below A. -/
theorem land {p q : Point} (x0 : 0 ≤ p.1) (x1 : p.1 ≤ 450)
    (u0 : 0 ≤ q.1) (u1 : q.1 ≤ 450) (below : Under p) (near : distSq p q ≤ 40) :
    Within q := by
  have ok := (ready (x:=p.1.toNat) (by omega)).1.2
  simp only [fits,List.all_eq_true,Bool.or_eq_true,Nat.ble_eq] at ok
  have col := (bounds_of_distSq (C := 6) (by decide) (by decide) near).1
  let i : Fin 13 := ⟨(q.1+6-p.1).toNat,by omega⟩
  obtain ⟨e,m,index,_,room⟩ := complete i
  dsimp [i] at index room
  rw [show 6 - ((q.1+6-p.1).toNat : Int) = p.1-q.1 by omega] at room
  have rise : distSq (0,p.2) (0,q.2) ≤ 40 - (p.1-q.1)^2 := by
    simp only [distSq,Int.sub_self] at near ⊢
    omega
  have moved := (bounds_of_distSq (Int.natCast_nonneg e.2) room rise).2
  dsimp at moved
  rcases ok e m with (skip|skip)|valid
  · omega
  · omega
  · rw [show p.1.toNat + e.1 - 6 = q.1.toNat by omega] at valid
    unfold Under at below
    unfold Within
    omega

theorem gap {q : Point} (u0 : 0 ≤ q.1) (u1 : q.1 ≤ 450)
    (prime : GPrime q) (inside : Within q) (out : ¬ Under q) :
    q = Z := by
  obtain ⟨a,ds,h⟩ := ready (x:=q.1.toNat) (by omega)
  unfold Within at inside
  unfold Under at out
  have yes : GPrime ((q.1.toNat : Int),q.2) := by
    rw [Int.toNat_of_nonneg u0]
    exact prime
  have eq := band_sound h (y:=q.2) (by omega) (by omega) yes
  rw [Int.toNat_of_nonneg u0] at eq
  exact eq

theorem only {q : Point} (u0 : 0 ≤ q.1) (u1 : q.1 ≤ 450) :
    GPrime q ∧ Within q ∧ ¬ Under q ↔ q = Z := by
  constructor
  · exact fun h => gap u0 u1 h.1 h.2.1 h.2.2
  · rintro rfl
    exact ⟨primeZ,by unfold Within; decide +kernel,by unfold Under; decide +kernel⟩

/-! ## What can we see from Z?

Only the half of the jump disk at or to the left of Z matters.
In the 7 by 13 rectangle around it every site in the disk other
than P, Z, Q has a proper divisor in the little table.
-/

private theorem neighbourhood : ∀ i : Fin 7, ∀ j : Fin 13,
    let x := 444+i.val
    let y := 60010445+j.val
    let p : Point := (x,y)
    p = P ∨ p = Q ∨ p = Z ∨ 40 < distSq Z p ∨
      blank x y ((patch >>> (26*(13*i.val+j.val))) % 67108864) = true := by
  decide +kernel

theorem two {p : Point} (x : p.1 ≤ 450) : Edge GPrime 40 Z p ↔ p = P ∨ p = Q := by
  constructor
  · rintro ⟨_,prime,ne,near⟩
    have bounds := bounds_of_distSq (C := 6) (by decide) (by decide) near
    simp only [Z] at bounds
    let i : Fin 7 := ⟨(p.1-444).toNat,by omega⟩
    let j : Fin 13 := ⟨(p.2-60010445).toNat,by omega⟩
    have result := neighbourhood i j
    have eq : (((444+i.val : Nat) : Int), ((60010445+j.val : Nat) : Int)) = p := by
      apply Prod.ext <;> dsimp [i,j] <;> omega
    dsimp only at result
    rw [eq] at result
    rcases result with left|right|same|far|bad
    · exact .inl left
    · exact .inr right
    · exact False.elim (ne same.symm)
    · omega
    · exact False.elim (reject bad (eq.symm ▸ prime))
  · rintro (rfl|rfl)
    · exact ⟨primeZ,primeP,by decide,by decide⟩
    · exact ⟨primeZ,primeQ,by decide,by decide⟩

/-! ## Give me back my two jumps

Keep P and Q fixed. Where could I land in between them, even if I
borrow the land to the right of column 450?
-/

def lens : List Point :=
  ((List.range 13).flatMap fun i : Nat => (List.range 5).map fun j : Nat =>
    ((443 + (i : Int)), (60010448 + (j : Int)))).filter fun p =>
      decide (distSq P p ≤ 40 ∧ distSq Q p ≤ 40)

theorem size :
    lens.Nodup ∧ lens.length = 33 ∧ (lens.filter (fun p => p.1 ≤ 450)).length = 24 := by
  decide +kernel

theorem middle {p : Point} :
    p ∈ lens ↔ distSq P p ≤ 40 ∧ distSq Q p ≤ 40 := by
  unfold lens
  rw [List.mem_filter,decide_eq_true_eq]
  refine ⟨And.right,fun h => ⟨?_,h⟩⟩
  have a := bounds_of_distSq (C:=6) (by decide) (by decide) h.1
  have b := bounds_of_distSq (C:=6) (by decide) (by decide) h.2
  simp only [P,Q] at a b
  refine List.mem_flatMap.mpr ⟨(p.1-443).toNat,List.mem_range.mpr (by omega),?_⟩
  exact List.mem_map.mpr ⟨(p.2-60010448).toNat,List.mem_range.mpr (by omega),
    by apply Prod.ext <;> dsimp <;> omega⟩

private theorem holes : ∀ p ∈ lens, p = Z ∨
    (0 < p.1 ∧ 0 < p.2 ∧ ∃ d ∈ [2,3,5,13,181,701,997,49697,293773],
      blank p.1.toNat p.2.toNat d = true) := by decide +kernel

theorem unique {p : Point} :
    GPrime p ∧ distSq P p ≤ 40 ∧ distSq Q p ≤ 40 ↔ p = Z := by
  constructor
  · rintro ⟨ok,near⟩
    refine (holes p (middle.mpr near)).resolve_right ?_
    rintro ⟨a,b,_,_,bad⟩
    apply reject bad
    rw [Int.toNat_of_nonneg (by omega : 0 ≤ p.1),Int.toNat_of_nonneg (by omega : 0 ≤ p.2)]
    exact ok
  · rintro rfl
    exact ⟨primeZ,by decide,by decide⟩

end TileOp.Thin
