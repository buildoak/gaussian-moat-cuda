import TileOp.CudaBarrett

/-!
# The words in a K1 sieve row

Each word records exclusions. The first word holds columns 0 through 31,
starting with the low bit. We follow the initialization, the individual
writes, and the final complement and padding mask in kernel_sieve.cu.

The index type is unbounded. All the writes of an actual row are inside
its allocated words. The proof ends at the survivor words, before any
thread counts or scatters them into the bounded candidate list.
-/

namespace TileOp.CudaRow
open CudaBarrett

abbrev Row := Nat → UInt32

def SetAt (r : Row) (j : Nat) : Prop :=
  (r (j/32)).toBitVec.getLsbD (j%32) = true

def write (r : Row) (k : Nat) : Row :=
  fun w => if w = k/32 then r w ||| ((1 : UInt32) <<< UInt32.ofNat (k%32)) else r w

theorem write_iff (r : Row) (k j : Nat) :
    SetAt (write r k) j ↔ SetAt r j ∨ j = k := by
  unfold SetAt write
  split
  · have h : k%32 < UInt32.size := by change _ < 2^32; omega
    rw [UInt32.toBitVec_or, BitVec.getLsbD_or, Bool.or_eq_true]
    apply or_congr Iff.rfl
    rw [BitVec.getLsbD, UInt32.toNat_toBitVec, UInt32.toNat_shiftLeft,
      UInt32.toNat_ofNat_of_lt' h, UInt32.toNat_one, Nat.mod_mod,
      Nat.testBit_mod_two_pow, Nat.one_shiftLeft, Nat.testBit_two_pow]
    simp only [Bool.and_eq_true, decide_eq_true_eq]
    omega
  · have : j ≠ k := by omega
    simp [this]

/-- The release configurations use 267 or 269 positions and nine words. -/
def Pitch (n : Nat) : Prop := n = 267 ∨ n = 269

def lastMask (n : Nat) : UInt32 :=
  ((1 : UInt32) <<< UInt32.ofNat (n%32)) - 1

def trim (n : Nat) (r : Row) : Row :=
  fun w => if w = 8 then r w &&& lastMask n else r w

variable {n j : Nat}

theorem trim_iff (hn : Pitch n) (r : Row) (hj : j < 288) :
    SetAt (trim n r) j ↔ SetAt r j ∧ j < n := by
  have table : ∀ i : Fin 32,
      ((lastMask 267).toBitVec.getLsbD i.val = true ↔ i.val < 11) ∧
      ((lastMask 269).toBitVec.getLsbD i.val = true ↔ i.val < 13) := by decide +kernel
  unfold SetAt trim
  split
  · rw [UInt32.toBitVec_and, BitVec.getLsbD_and, Bool.and_eq_true]
    apply and_congr Iff.rfl
    have t := table ⟨j%32,by omega⟩
    rcases hn with rfl | rfl
    · exact t.1.trans (by dsimp; omega)
    · exact t.2.trans (by dsimp; omega)
  · unfold Pitch at hn
    exact (and_iff_left (by omega)).symm

def pattern (a b : Int32) : UInt32 :=
  if ((a.toUInt32 ^^^ b.toUInt32) &&& 1) ≠ 0 then 0xAAAAAAAA else 0x55555555

def initial (n : Nat) (a b : Int32) : Row := trim n (fun _ => pattern a b)

private theorem mod_two (a : Int32) :
    (a.toUInt32.toNat : Int) % 2 = a.toInt % 2 := by
  rw [← UInt32.toNat_toBitVec, Int32.toBitVec_toUInt32, ← Int32.toInt_toBitVec a,
    BitVec.toInt_eq_toNat_cond]
  split <;> omega

private theorem parity (a b : Int32) :
    ((a.toUInt32 ^^^ b.toUInt32) &&& 1) ≠ 0 ↔ a.toInt % 2 ≠ b.toInt % 2 := by
  have h : ∀ w : UInt32, (w &&& 1) ≠ 0 ↔ w.toNat.testBit 0 = true := by
    intro w
    rw [ne_eq, ← UInt32.toNat_inj, UInt32.toNat_and, UInt32.toNat_one,
      Nat.and_one_is_mod, UInt32.toNat_zero, Nat.testBit_zero, decide_eq_true_eq]
    omega
  rw [h, UInt32.toNat_xor, Nat.testBit_xor, Nat.testBit_zero,Nat.testBit_zero,
    ← mod_two a, ← mod_two b]
  by_cases ha : a.toUInt32.toNat % 2 = 1 <;>
    by_cases hb : b.toUInt32.toNat % 2 = 1 <;> simp [ha,hb] <;> omega

theorem initial_iff (hn : Pitch n) (a b : Int32) (hj : j < n) :
    SetAt (initial n a b) j ↔ a.toInt % 2 = (b.toInt + j) % 2 := by
  have table : ∀ i : Fin 32,
      ((0xAAAAAAAA : UInt32).toBitVec.getLsbD i.val = true ↔ i.val % 2 = 1) ∧
      ((0x55555555 : UInt32).toBitVec.getLsbD i.val = true ↔ i.val % 2 = 0) := by decide +kernel
  have t := table ⟨j%32, by omega⟩
  unfold initial
  rw [trim_iff hn _ (by unfold Pitch at hn;omega), and_iff_left hj]
  unfold SetAt pattern
  simp only [parity]
  split
  · exact t.1.trans (by dsimp; omega)
  · exact t.2.trans (by dsimp; omega)

/-! ## One residue class -/

/-- At most n iterations are needed on a row of length n. -/
def paint (r : Row) (start p n : Nat) : Nat → Row
  | 0 => r
  | k+1 => if start < n then paint (write r start) (start+p) p n k else r

theorem paint_iff (r : Row) (start p k : Nat) (hp : 0 < p) (hj : j < n)
    (hk : n ≤ start+k) :
    SetAt (paint r start p n k) j ↔ SetAt r j ∨ ∃ m, j = start + p*m := by
  induction k generalizing r start with
  | zero =>
    rw [paint]
    have none : ¬∃ m, j = start+p*m := by rintro ⟨m,h⟩; omega
    exact (or_iff_left none).symm
  | succ k ih =>
    rw [paint]
    split
    · rw [ih _ _ (by omega),write_iff]
      constructor
      · rintro ((h | h) | ⟨m,h⟩)
        · exact .inl h
        · exact .inr ⟨0,by simp [h]⟩
        · exact .inr ⟨m+1,by rw [Nat.mul_succ]; omega⟩
      · rintro (h | ⟨m,h⟩)
        · exact .inl (.inl h)
        · cases m with
          | zero => exact .inl (.inr (by simpa using h))
          | succ m => exact .inr ⟨m,by rw [Nat.mul_succ] at h; omega⟩
    · have none : ¬∃ m, j = start+p*m := by rintro ⟨m,h⟩; omega
      exact (or_iff_left none).symm

theorem paint_outside (r : Row) (start p k : Nat) (hj : n ≤ j) :
    SetAt (paint r start p n k) j ↔ SetAt r j := by
  induction k generalizing r start with
  | zero => rfl
  | succ k ih =>
    rw [paint]
    split
    · rw [ih,write_iff,or_iff_left (by omega)]
    · rfl

/-- Array addressing for each legal write, including the high bit. -/
theorem address (hn : Pitch n) (hj : j < n) :
    j / 32 < 9 ∧ j % 32 < 32 := by
  unfold Pitch at hn
  omega

def line (n : Nat) (b : Int32) (r : Row) (p t : UInt32) : Row :=
  paint r (first b p t).toInt.toNat p.toNat n n

variable {a b : Int32} {p t : UInt32}

theorem line_iff (hb : Safe b) (r : Row) (hp : 1 < p.toNat) (lim : p.toNat ≤ 10000)
    (ht : t.toNat < p.toNat) (hj : j < n) :
    SetAt (line n b r p t) j ↔ SetAt r j ∨ Marked b p t j := by
  have nonneg : 0 ≤ (first b p t).toInt := by
    rw [first_eq hb hp lim ht,Sieve.firstOffset_spec ⟨by omega,by omega⟩]
    exact Int.emod_nonneg _ (by omega)
  unfold line Marked
  rw [paint_iff _ _ _ _ (by omega) hj (by omega)]
  refine or_congr Iff.rfl (exists_congr fun k => ?_)
  rw [← Int.ofNat_inj, Int.natCast_add, Int.toNat_of_nonneg nonneg, Int.natCast_mul]

/-! ## Split and inert entries -/

def twoLines (n : Nat) (a b : Int32) (r : Row) (p : UInt32) (root : UInt16) : Row :=
  let t := split a p root
  let u := opposite p t
  let s := line n b r p t
  if u ≠ t then line n b s p u else s

theorem twoLines_iff (ha : Safe a) (hb : Safe b) (r : Row)
    (hp : Radial.IsPrime p.toNat) (lim : p.toNat ≤ 10000) {root : UInt16}
    (hr : Sieve.Root p.toNat root.toNat) (hj : j < n) :
    SetAt (twoLines n a b r p root) j ↔
      SetAt r j ∨ (p.toNat : Int) ∣ a.toInt^2 + (b.toInt+j)^2 := by
  have h := hp.1
  have lt : 1 < p.toNat := by omega
  have raw : (split a p root).toNat < p.toNat := by
    unfold split
    dsimp only
    rw [reduce_eq _ lt]
    exact Nat.mod_lt _ (by omega)
  have neg : (opposite p (split a p root)).toNat < p.toNat := by
    unfold opposite
    split
    · rw [UInt32.toNat_zero]; omega
    · rename_i nz
      have hf : (split a p root).toNat ≠ 0 :=
        fun e => nz (UInt32.toNat_inj.mp (e.trans UInt32.toNat_zero.symm))
      rw [UInt32.toNat_sub]
      have := p.toNat_lt
      omega
  rw [split_positions ha hb hp lim hr j]
  unfold twoLines
  dsimp only
  split
  · rw [line_iff hb _ lt lim neg hj, line_iff hb _ lt lim raw hj,or_assoc]
  · rename_i e
    rw [line_iff hb _ lt lim raw hj,Classical.byContradiction e,or_self]

def inert (n : Nat) (a b : Int32) (r : Row) (p : UInt32) : Row :=
  if residue a p = 0 then line n b r p 0 else r

theorem inert_iff (ha : Safe a) (hb : Safe b) (r : Row) (hp : Radial.IsPrime p.toNat)
    (lim : p.toNat ≤ 10000) (h3 : p.toNat % 4 = 3) (hj : j < n) :
    SetAt (inert n a b r p) j ↔ SetAt r j ∨ (p.toNat : Int) ∣ a.toInt^2 + (b.toInt+j)^2 := by
  have := hp.1
  rw [inert_positions ha hb hp lim h3 j]
  unfold inert
  split
  · rename_i eq
    rw [line_iff hb _ (by omega) lim (by rw [UInt32.toNat_zero];omega) hj,
      and_iff_right eq]
  · rename_i ne
    simp [ne]

/-! ## The complete row -/

/-- The order of either list is immaterial. Each prime must be present
    and the root stored for it must satisfy the checked congruence. -/
structure Tables where
  roots : Nat → Int
  valid : Sieve.ValidRoots roots
  splitPrimes : List Nat
  inertPrimes : List Nat
  splits : ∀ q, q ∈ splitPrimes ↔ Radial.IsPrime q ∧ q ≤ 10000 ∧ q % 4 = 1
  inerts : ∀ q, q ∈ inertPrimes ↔ Radial.IsPrime q ∧ q ≤ 10000 ∧ q % 4 = 3

def splitStep (u : Tables) (n : Nat) (a b : Int32) (r : Row) (q : Nat) : Row :=
  twoLines n a b r (UInt32.ofNat q) (UInt16.ofNat (u.roots q).toNat)

def inertStep (n : Nat) (a b : Int32) (r : Row) (q : Nat) : Row :=
  inert n a b r (UInt32.ofNat q)

def exclusions (u : Tables) (n : Nat) (a b : Int32) : Row :=
  let s := u.splitPrimes.foldl (splitStep u n a b) (initial n a b)
  if a = 0 then s else u.inertPrimes.foldl (inertStep n a b) s

private theorem fold_clear (xs : List Nat) (r : Row) (op : Row → Nat → Row)
    (bad : Nat → Prop)
    (h : ∀ q ∈ xs, ∀ s, SetAt (op s q) j ↔ SetAt s j ∨ bad q) :
    (¬ SetAt (xs.foldl op r) j) ↔ (¬ SetAt r j) ∧ ∀ q ∈ xs, ¬ bad q := by
  induction xs generalizing r with
  | nil => simp
  | cons x xs ih =>
    rw [List.foldl_cons, ih _ (fun q hq => h q (by simp [hq])), h x (by simp)]
    simp [not_or, and_assoc]

variable (u : Tables)

private theorem clear_split (ha : Safe a) (hb : Safe b) (r : Row) (hj : j < n) :
    (¬ SetAt (u.splitPrimes.foldl (splitStep u n a b) r) j) ↔
    (¬ SetAt r j) ∧ ∀ q ∈ u.splitPrimes, ¬ (q : Int) ∣ a.toInt^2 + (b.toInt+j)^2 := by
  apply fold_clear
  intro q mem s
  obtain ⟨hq,lim,h1⟩ := (u.splits q).mp mem
  have root := u.valid q hq lim h1
  have eq : (UInt32.ofNat q).toNat = q :=
    UInt32.toNat_ofNat_of_lt' (by change _ < 2 ^ 32; omega)
  have er : ((UInt16.ofNat (u.roots q).toNat).toNat : Int) = u.roots q := by
    obtain ⟨l,v,_⟩ := root
    rw [UInt16.toNat_ofNat_of_lt' (by change _ < 2 ^ 16; omega)]
    omega
  have check := twoLines_iff (p := UInt32.ofNat q) (root := UInt16.ofNat (u.roots q).toNat)
    ha hb s (eq.symm ▸ hq) (eq.symm ▸ lim) (by rw [eq,er];exact root) hj
  rw [eq] at check
  exact check

private theorem clear_inert (ha : Safe a) (hb : Safe b) (r : Row) (hj : j < n) :
    (¬ SetAt (u.inertPrimes.foldl (inertStep n a b) r) j) ↔
    (¬ SetAt r j) ∧ ∀ q ∈ u.inertPrimes, ¬ (q : Int) ∣ a.toInt^2 + (b.toInt+j)^2 := by
  apply fold_clear
  intro q mem s
  obtain ⟨hq,lim,h3⟩ := (u.inerts q).mp mem
  have eq : (UInt32.ofNat q).toNat = q :=
    UInt32.toNat_ofNat_of_lt' (by change _ < 2 ^ 32; omega)
  have check := inert_iff (p := UInt32.ofNat q)
    ha hb s (eq.symm ▸ hq) (eq.symm ▸ lim) (by rw [eq];exact h3) hj
  rw [eq] at check
  exact check

theorem clear_iff (hn : Pitch n) (ha : Safe a) (hb : Safe b) (hj : j < n) :
    (¬ SetAt (exclusions u n a b) j) ↔ Sieve.Candidate u.roots (a.toInt,b.toInt+j) := by
  let s := u.splitPrimes.foldl (splitStep u n a b) (initial n a b)
  have tail : (¬ SetAt (exclusions u n a b) j) ↔
      (¬ SetAt s j) ∧ (a.toInt ≠ 0 → ∀ q ∈ u.inertPrimes,
        ¬ (q : Int) ∣ a.toInt^2 + (b.toInt+j)^2) := by
    unfold exclusions
    dsimp only
    by_cases h : a = 0
    · rw [if_pos h]
      have zero : a.toInt = 0 := by rw [h, Int32.toInt_zero]
      exact (and_iff_left (fun ne => False.elim (ne zero))).symm
    · have ne : a.toInt ≠ 0 := by
        intro e
        exact h (Int32.toInt_inj.mp (e.trans Int32.toInt_zero.symm))
      rw [if_neg h, clear_inert u ha hb _ hj, imp_iff_right ne]
  rw [tail]
  unfold s
  rw [clear_split u ha hb _ hj, initial_iff hn _ _ hj, and_assoc]
  unfold Sieve.Candidate
  refine and_congr Iff.rfl (and_congr ?_ ?_)
  · constructor
    · intro clean q hq lim h1
      exact fun hit => clean q ((u.splits q).mpr ⟨hq,lim,h1⟩)
        ((Sieve.split_rule hq (u.valid q hq lim h1).2.2 _ _).mpr hit)
    · intro clean q mem
      obtain ⟨hq,lim,h1⟩ := (u.splits q).mp mem
      exact fun hit => clean q hq lim h1
        ((Sieve.split_rule hq (u.valid q hq lim h1).2.2 _ _).mp hit)
  · constructor
    · intro clean off q hq lim h3
      exact fun hit => clean off q ((u.inerts q).mpr ⟨hq,lim,h3⟩)
        ((Sieve.inert_rule hq h3 _ _).mpr hit)
    · intro clean off q mem
      obtain ⟨hq,lim,h3⟩ := (u.inerts q).mp mem
      exact fun hit => clean off q hq lim h3 ((Sieve.inert_rule hq h3 _ _).mp hit)

/-- Every consumer complements each word and masks the padded end. -/
def survivors (n : Nat) (a b : Int32) : Row :=
  trim n (fun w => ~~~(exclusions u n a b w))

/-- Every one of the 288 bits is accounted for. A true bit in the output
    is precisely a real column surviving the arithmetic sieve. -/
theorem survivor_iff (hn : Pitch n) (ha : Safe a) (hb : Safe b) (hj : j < 288) :
    SetAt (survivors u n a b) j ↔ j < n ∧ Sieve.Candidate u.roots (a.toInt,b.toInt+j) := by
  unfold survivors
  rw [trim_iff hn _ hj,and_comm]
  refine and_congr_right fun valid => ?_
  rw [← clear_iff u hn ha hb valid]
  unfold SetAt
  rw [UInt32.toBitVec_not, BitVec.getLsbD_not, Bool.and_eq_true,
    decide_eq_true_eq, and_iff_right (by omega), Bool.not_eq_true', Bool.not_eq_true]

/-- A row generated from a job rather than externally provided words.
    No restriction on the signs of the two halo origins is needed. -/
theorem tile_survivor_iff {ri ro S C : Nat} (t : Grid.Job ri ro S)
    (hs : Sieve.Supported ro S C) (hn : Pitch (S+2*C+1))
    (i : Nat) (hi : i ≤ S + 2*C) (hj : j < 288) :
    let x : Int := (t.col*S : Nat) - (C : Int)
    let y : Int := (t.row*S : Nat) - (C : Int)
    SetAt (survivors u (S+2*C+1) (Int32.ofInt x + Int32.ofInt i) (Int32.ofInt y)) j ↔
      j < S+2*C+1 ∧ Sieve.Candidate u.roots (x+i,y+j) := by
  intro x y
  have rowEq : (Int32.ofInt x + Int32.ofInt i).toInt = x+i :=
    (tile_row u.valid t hs (by unfold Pitch at hn;omega) i j hi).1
  have halo : Sieve.SignedHalo t C (x+i,y) := by
    unfold Sieve.SignedHalo Sieve.SignedBand
    simp only [x,y,Nat.succ_mul]
    omega
  have bounds := Sieve.halo_fits t hs halo
  obtain ⟨colEq,hb⟩ := of_coordinate bounds.2.1 bounds.2.2
  have ha : Safe (Int32.ofInt x + Int32.ofInt i) := by
    unfold Safe
    rw [rowEq]
    exact bounds.1
  rw [survivor_iff u hn ha hb hj,rowEq,colEq]

end TileOp.CudaRow
