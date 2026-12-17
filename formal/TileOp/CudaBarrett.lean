import TileOp.Sieve

/-!
# The 32-bit row sieve

This refines the integer arithmetic of the prime residue progressions.
The high half of a product of 32-bit words is given by division by 2^32.
The signed negation and the subtraction used for the first offset stay
within range. The model assumes the indicated data were uploaded correctly.
-/

namespace TileOp.CudaBarrett

abbrev B : Nat := 2 ^ 32

def high (x y : UInt32) : UInt32 := UInt32.ofNat (x.toNat * y.toNat / B)

def reciprocal (p : UInt32) : UInt32 := UInt32.ofNat (B / p.toNat)

def reduce (x p mu : UInt32) : UInt32 :=
  let r := x - high x mu * p
  if p ≤ r then r - p else r

variable {p x y : UInt32} {a : Int32}

theorem high_eq (x y : UInt32) : (high x y).toNat = x.toNat * y.toNat / B := by
  apply UInt32.toNat_ofNat_of_lt'
  apply (Nat.div_lt_iff_lt_mul (by decide : 0 < B)).mpr
  exact Nat.mul_lt_mul_of_lt_of_lt x.toNat_lt y.toNat_lt

private theorem sub_eq (h : y.toNat ≤ x.toNat) : (x-y).toNat = x.toNat - y.toNat := by
  have := x.toNat_lt
  have := y.toNat_lt
  rw [UInt32.toNat_sub]
  omega

/-- In particular the product removed from x fits in one word. -/
theorem product_bound (x : UInt32) (hp : 1 < p.toNat) :
    (high x (reciprocal p)).toNat * p.toNat ≤ x.toNat := by
  have mu : (reciprocal p).toNat = B / p.toNat :=
    UInt32.toNat_ofNat_of_lt' (Nat.div_lt_self (by decide : 0 < B) hp)
  rw [high_eq,mu]
  apply Nat.le_of_mul_le_mul_right _ (by decide : 0 < B)
  rw [Nat.mul_right_comm]
  have h := Nat.mul_le_mul_right p.toNat (Nat.div_mul_le_self (x.toNat * (B / p.toNat)) B)
  rw [Nat.mul_assoc x.toNat] at h
  exact Nat.le_trans h (Nat.mul_le_mul_left _ (Nat.div_mul_le_self B p.toNat))

theorem reduce_eq (x : UInt32) (hp : 1 < p.toNat) :
    (reduce x p (reciprocal p)).toNat = x.toNat % p.toNat := by
  have le := product_bound x hp
  have exactMul : (high x (reciprocal p) * p).toNat =
      (high x (reciprocal p)).toNat * p.toNat := by
    rw [UInt32.toNat_mul, Nat.mod_eq_of_lt (Nat.lt_of_le_of_lt le x.toNat_lt)]
  have le' : (high x (reciprocal p) * p).toNat ≤ x.toNat := exactMul ▸ le
  have mu : (reciprocal p).toNat = B / p.toNat :=
    UInt32.toNat_ofNat_of_lt' (Nat.div_lt_self (by decide : 0 < B) hp)
  rw [← Sieve.barrett_spec (by omega : 0 < p.toNat) x.toNat_lt]
  unfold reduce Sieve.barrett
  dsimp only
  simp only [UInt32.le_iff_toNat_le, sub_eq le', exactMul, high_eq, mu, B]
  split
  · rw [sub_eq (by rw [sub_eq le',exactMul,high_eq,mu]; assumption),
      sub_eq le', exactMul, high_eq, mu]
  · rw [sub_eq le',exactMul,high_eq,mu]

def magnitude (a : Int32) : UInt32 :=
  UInt32.ofNat (if 0 ≤ a then a else -a).toInt.toNat

def residue (a : Int32) (p : UInt32) : Int32 :=
  let r := reduce (magnitude a) p (reciprocal p)
  let u := if a < 0 ∧ r ≠ 0 then p-r else r
  Int32.ofInt u.toNat

def Safe (a : Int32) : Prop := -2147483647 ≤ a.toInt ∧ a.toInt ≤ 2147483647

theorem magnitude_eq (ha : Safe a) : (magnitude a).toNat = a.toInt.natAbs := by
  unfold Safe at ha
  have e : (-a).toInt = -a.toInt := by
    rw [Int32.toInt_neg, Int.bmod_eq_of_le (by omega) (by omega)]
  unfold magnitude
  simp only [Int32.le_iff_toInt_le, Int32.toInt_zero]
  split
  · rw [UInt32.toNat_ofNat_of_lt' (by change _ < 2 ^ 32; omega)]
    omega
  · rw [e,UInt32.toNat_ofNat_of_lt' (by change _ < 2 ^ 32; omega)]
    omega

theorem residue_eq (ha : Safe a) (hp : 1 < p.toNat) (lim : p.toNat ≤ 10000) :
    (residue a p).toInt = a.toInt % p.toNat := by
  have h := magnitude_eq ha
  have hr := reduce_eq (magnitude a) hp
  have bound := Nat.mod_lt (magnitude a).toNat (by omega : 0 < p.toNat)
  rw [h] at hr bound
  have ha' : a.toInt.natAbs < 2 ^ 32 := by have := (magnitude a).toNat_lt; omega
  rw [← Sieve.signed_remainder_spec (by omega : 0 < p.toNat) ha']
  unfold residue Sieve.signedRemainder
  rw [Sieve.barrett_spec (by omega) ha']
  dsimp only
  simp only [Int32.lt_iff_toInt_lt, Int32.toInt_zero, ne_eq, ← UInt32.toNat_inj, UInt32.toNat_zero]
  have u : (reduce (magnitude a) p (reciprocal p)).toNat ≤ p.toNat := by omega
  have sub := sub_eq u
  have cast : ((p - reduce (magnitude a) p (reciprocal p)).toNat : Int) =
      (p.toNat : Int) - (a.toInt.natAbs % p.toNat : Nat) := by
    rw [sub, Int.ofNat_sub u, hr]
  split
  · rw [cast,Int32.toInt_ofInt_of_le (by omega) (by omega)]
    split <;> omega
  · rw [hr,Int32.toInt_ofInt_of_le (by omega) (by omega)]
    split <;> omega

/-- A split entry stores a 16-bit root. The multiplication follows
    the conversion of a nonnegative residue back to an unsigned word. -/
def split (a : Int32) (p : UInt32) (root : UInt16) : UInt32 :=
  let u := UInt32.ofNat (residue a p).toInt.toNat
  reduce (u * root.toUInt32) p (reciprocal p)

theorem split_eq (ha : Safe a) (hp : 1 < p.toNat) (lim : p.toNat ≤ 10000)
    {r : UInt16} (root : Sieve.Root p.toNat r.toNat) :
    ((split a p r).toNat : Int) = Sieve.splitResidue p.toNat r.toNat a.toInt := by
  have lo := Int.emod_nonneg a.toInt (show (p.toNat : Int) ≠ 0 by omega)
  have hi := Int.emod_lt_of_pos a.toInt (show 0 < (p.toNat : Int) by omega)
  have fit : a.toInt.natAbs < 2 ^ 32 := by unfold Safe at ha; omega
  have hu : ((a.toInt % p.toNat).toNat) < UInt32.size := by
    change _ < 2^32
    omega
  have prod := (Sieve.split_residue_spec root lim fit).1
  rw [Sieve.signed_remainder_spec (by omega) fit, Int.toNat_natCast] at prod
  unfold split Sieve.splitResidue
  dsimp only
  rw [reduce_eq _ hp, UInt32.toNat_mul, UInt16.toNat_toUInt32, residue_eq ha hp lim,
    UInt32.toNat_ofNat_of_lt' hu, Nat.mod_eq_of_lt prod, Sieve.signed_remainder_spec (by omega) fit,
    Int.toNat_natCast, Sieve.barrett_spec (by omega) prod]

def opposite (p u : UInt32) : UInt32 := if u = 0 then 0 else p-u

theorem opposite_eq (hu : x.toNat < p.toNat) :
    ((opposite p x).toNat : Int) = Sieve.oppositeResidue p.toNat x.toNat := by
  unfold opposite Sieve.oppositeResidue
  by_cases h : x = 0
  · simp [h]
  · have hn : (x.toNat : Int) ≠ 0 := by
      have : x.toNat ≠ 0 := fun e => h (UInt32.toNat_inj.mp (e.trans UInt32.toNat_zero.symm))
      omega
    rw [if_neg h, if_neg hn, sub_eq (by omega), Int.ofNat_sub (by omega)]

/-- The offset subtraction and correction are in signed 32-bit
    arithmetic. The start b can be negative. -/
def first (b : Int32) (p t : UInt32) : Int32 :=
  let d := Int32.ofInt t.toNat - residue b p
  if 0 ≤ d then d else d + Int32.ofInt p.toNat

theorem first_eq (ha : Safe a) (hp : 1 < p.toNat) (lim : p.toNat ≤ 10000)
    (ht : x.toNat < p.toNat) :
    (first a p x).toInt = Sieve.firstOffset p.toNat a.toInt x.toNat := by
  have lo := Int.emod_nonneg a.toInt (show (p.toNat : Int) ≠ 0 by omega)
  have hi := Int.emod_lt_of_pos a.toInt (show 0 < (p.toNat : Int) by omega)
  have h : (Int32.ofInt x.toNat - residue a p).toInt =
      (x.toNat : Int) - a.toInt % p.toNat := by
    rw [Int32.toInt_sub, Int32.toInt_ofInt_of_le (by omega) (by omega),
      residue_eq ha hp lim, Int.bmod_eq_of_le (by omega) (by omega)]
  unfold first Sieve.firstOffset
  simp only [Int32.le_iff_toInt_le, Int32.toInt_zero, h]
  split
  · rw [h, if_neg (by omega)]
  · rw [Int32.toInt_add, h, Int32.toInt_ofInt_of_le (by omega) (by omega),
      Int.bmod_eq_of_le (by omega) (by omega), if_pos (by omega)]

def Marked (b : Int32) (p t : UInt32) (j : Nat) : Prop :=
  ∃ k : Nat, (j : Int) = (first b p t).toInt + p.toNat * (k : Int)

private theorem marked_eq (ha : Safe a) (hp : 1 < p.toNat) (lim : p.toNat ≤ 10000)
    (ht : x.toNat < p.toNat) (j : Nat) :
    Marked a p x j ↔ Sieve.Marked p.toNat a.toInt x.toNat j := by
  unfold Marked Sieve.Marked
  rw [first_eq ha hp lim ht]

variable {b : Int32}

/-- The two word-computed starting positions mark precisely the offsets
    with norms divisible by the stored split prime. -/
theorem split_positions (ha : Safe a) (hb : Safe b) (hp : Radial.IsPrime p.toNat)
    (lim : p.toNat ≤ 10000) {r : UInt16} (hr : Sieve.Root p.toNat r.toNat) (j : Nat) :
    (p.toNat : Int) ∣ a.toInt ^ 2 + (b.toInt + j) ^ 2 ↔
      Marked b p (split a p r) j ∨ Marked b p (opposite p (split a p r)) j := by
  have fit : a.toInt.natAbs < 2 ^ 32 := by unfold Safe at ha; omega
  have h := hp.1
  have lt : 1 < p.toNat := by omega
  have raw : (split a p r).toNat < p.toNat := by
    unfold split
    dsimp only
    rw [reduce_eq _ lt]
    exact Nat.mod_lt _ (by omega)
  have neg : (opposite p (split a p r)).toNat < p.toNat := by
    unfold opposite
    split
    · rw [UInt32.toNat_zero]; omega
    · rename_i nz
      have hf : (split a p r).toNat ≠ 0 :=
        fun e => nz (UInt32.toNat_inj.mp (e.trans UInt32.toNat_zero.symm))
      rw [sub_eq (by omega)]
      omega
  rw [marked_eq hb lt lim raw, marked_eq hb lt lim neg, opposite_eq raw,
    split_eq ha lt lim hr]
  exact Sieve.split_positions hp hr lim fit _ _

theorem inert_positions (ha : Safe a) (hb : Safe b) (hp : Radial.IsPrime p.toNat)
    (lim : p.toNat ≤ 10000) (h3 : p.toNat % 4 = 3) (j : Nat) :
    (p.toNat : Int) ∣ a.toInt ^ 2 + (b.toInt + j) ^ 2 ↔
      residue a p = 0 ∧ Marked b p 0 j := by
  have fit : a.toInt.natAbs < 2 ^ 32 := by unfold Safe at ha; omega
  have h := hp.1
  have lt : 1 < p.toNat := by omega
  rw [marked_eq hb lt lim (by rw [UInt32.toNat_zero]; omega), UInt32.toNat_zero,
    Int.natCast_zero, ← Int32.toInt_inj, residue_eq ha lt lim, Int32.toInt_zero,
    Sieve.inert_positions hp h3 fit, Sieve.signed_remainder_spec (by omega) fit]

/-- Sieve entries are indexed here by the mathematical prime. We assume
    the exact split and inert lists. This statement concerns arithmetic
    progression membership, independent of bitmap packing. -/
def Candidate (f : Nat → Int) (a b : Int32) (j : Nat) : Prop :=
  a.toInt % 2 ≠ (b.toInt + j) % 2 ∧
  (∀ q, Radial.IsPrime q → q ≤ 10000 → q % 4 = 1 →
    let u := UInt32.ofNat q
    let t := split a u (UInt16.ofNat (f q).toNat)
    ¬ (Marked b u t j ∨ Marked b u (opposite u t) j)) ∧
  (a.toInt ≠ 0 → ∀ q, Radial.IsPrime q → q ≤ 10000 → q % 4 = 3 →
    ¬ (residue a (UInt32.ofNat q) = 0 ∧ Marked b (UInt32.ofNat q) 0 j))

theorem candidate_iff {f : Nat → Int} (hf : Sieve.ValidRoots f)
    (ha : Safe a) (hb : Safe b) (j : Nat) :
    Candidate f a b j ↔ Sieve.Candidate f (a.toInt,b.toInt+j) := by
  unfold Candidate Sieve.Candidate
  refine and_congr Iff.rfl (and_congr ?_ ?_)
  · refine forall_congr' fun q => forall_congr' fun hp => forall_congr' fun lim =>
      forall_congr' fun h1 => not_congr ?_
    have root := hf q hp lim h1
    have hq : (UInt32.ofNat q).toNat = q :=
      UInt32.toNat_ofNat_of_lt' (by change _ < 2 ^ 32; omega)
    have hr : ((UInt16.ofNat (f q).toNat).toNat : Int) = f q := by
      obtain ⟨l,u,_⟩ := root
      rw [UInt16.toNat_ofNat_of_lt' (by change _ < 2 ^ 16; omega)]
      omega
    have splitWord := split_positions (p := UInt32.ofNat q) (r := UInt16.ofNat (f q).toNat)
      ha hb (hq.symm ▸ hp) (hq.symm ▸ lim) (by rw [hq,hr]; exact root) j
    rw [hq] at splitWord
    exact splitWord.symm.trans (Sieve.split_rule hp root.2.2 _ _)
  · refine forall_congr' fun _ => forall_congr' fun q => forall_congr' fun hp =>
      forall_congr' fun lim => forall_congr' fun h3 => not_congr ?_
    have hq : (UInt32.ofNat q).toNat = q :=
      UInt32.toNat_ofNat_of_lt' (by change _ < 2 ^ 32; omega)
    have inertWord := inert_positions (p := UInt32.ofNat q)
      ha hb (hq.symm ▸ hp) (hq.symm ▸ lim) (by rw [hq]; exact h3) j
    rw [hq] at inertWord
    exact inertWord.symm.trans (Sieve.inert_rule hp h3 _ _)

theorem of_coordinate {v : Int} (lo : -2147483647 ≤ v) (hi : v ≤ 2147483647) :
    (Int32.ofInt v).toInt = v ∧ Safe (Int32.ofInt v) := by
  unfold Safe
  rw [Int32.toInt_ofInt_of_le (by omega) (by omega)]
  exact ⟨rfl,lo,hi⟩

/-- Row a, start b and column j. The signed bounds on the row and start
    follow from Sieve.halo_fits on an active tile. -/
theorem row {f : Nat → Int} (hf : Sieve.ValidRoots f) {x y : Int}
    (h : Sieve.Fits (x,y)) (j : Nat) :
    Candidate f (Int32.ofInt x) (Int32.ofInt y) j ↔ Sieve.Candidate f (x,y+j) := by
  obtain ⟨xEq,ax⟩ := of_coordinate h.1.1 h.1.2
  obtain ⟨yEq,by'⟩ := of_coordinate h.2.1 h.2.2
  simpa only [xEq,yEq] using candidate_iff hf ax by' j

/-- The final loop increment after marking the last column also fits. -/
theorem increment (j p : Nat) (hj : j < 269) (hp : p ≤ 10000) :
    (Int32.ofInt j + Int32.ofInt p).toInt = (j : Int) + p := by
  rw [Int32.toInt_add, Int32.toInt_ofInt_of_le (by omega) (by omega),
    Int32.toInt_ofInt_of_le (by omega) (by omega), Int.bmod_eq_of_le (by omega) (by omega)]

/-- The signed origins and all row additions from an active job are
    representable. Positions count from the lower corner of the halo. -/
theorem tile_row {ri ro S C : Nat} {f : Nat → Int} (hf : Sieve.ValidRoots f)
    (t : Grid.Job ri ro S) (hs : Sieve.Supported ro S C)
    (side : S + 2*C < 269) (i j : Nat) (hi : i ≤ S + 2*C) :
    let x : Int := (t.col*S : Nat) - (C : Int)
    let y : Int := (t.row*S : Nat) - (C : Int)
    (Int32.ofInt x + Int32.ofInt i).toInt = x+i ∧
      (Candidate f (Int32.ofInt x + Int32.ofInt i) (Int32.ofInt y) j ↔
        Sieve.Candidate f (x+i,y+j)) := by
  intro x y
  have halo (n : Nat) (hn : n ≤ S + 2*C) :
      Sieve.SignedHalo t C (x+n,y) := by
    unfold Sieve.SignedHalo Sieve.SignedBand
    simp only [x,y,Nat.succ_mul]
    omega
  have start := Sieve.halo_fits t hs (halo 0 (by omega))
  have line := Sieve.halo_fits t hs (halo i hi)
  simp only [Sieve.Fits,Int.natCast_zero,Int.add_zero] at start line
  obtain ⟨ex,_⟩ := of_coordinate start.1.1 start.1.2
  obtain ⟨ey,sy⟩ := of_coordinate start.2.1 start.2.2
  have add : (Int32.ofInt x + Int32.ofInt i).toInt = x+i := by
    rw [Int32.toInt_add,ex,Int32.toInt_ofInt_of_le (by omega) (by omega),
      Int.bmod_eq_of_le (by omega) (by omega)]
  have safe : Safe (Int32.ofInt x + Int32.ofInt i) := by
    unfold Safe
    rw [add]
    exact line.1
  refine ⟨add,?_⟩
  rw [candidate_iff hf safe sy,add,ey]

end TileOp.CudaBarrett
