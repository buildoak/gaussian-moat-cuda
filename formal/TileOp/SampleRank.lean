import Std

/-!
# Inverting the campaign sampler

This models the word operations of cuda_campaign/sample_rank.h. Holding
the radii, seed and stratum fixed gives a permutation of all packed
coordinate pairs. This says nothing about the distribution of selected
tiles in a particular annulus.
-/

namespace TileOp.SampleRank

abbrev Word := BitVec 64

private def step (k : Nat) (x : Word) : Word := x ^^^ (x >>> k)

/-- Stafford's Mix13 with unsigned wraparound. -/
def mix (x : Word) : Word :=
  let x := step 30 x * 0xbf58476d1ce4e5b9
  let x := step 27 x * 0x94d049bb133111eb
  step 31 x

def salt (inner outer seed stratum : Word) : Word :=
  mix (mix (mix (seed ^^^ stratum) ^^^ inner) ^^^ outer)

/-- Cast each coordinate to unsigned 32 bits before widening. -/
def pack (i j : Int32) : Word :=
  (i.toUInt32.toBitVec.setWidth 64 <<< 32) ||| j.toUInt32.toBitVec.setWidth 64

def rank (i j : Int32) (inner outer seed stratum : Word) : Word :=
  mix (salt inner outer seed stratum ^^^ pack i j)

/-- The middle two terms cancel. Four applications therefore act as
    the identity whenever 4k reaches the word width. -/
private theorem twice (k : Nat) (x : Word) : step k (step k x) = step (k + k) x := by
  have shift : (x >>> k) >>> k = x >>> (k + k) := by
    apply BitVec.eq_of_toNat_eq
    simp only [BitVec.toNat_ushiftRight, Nat.shiftRight_add]
  unfold step
  rw [BitVec.ushiftRight_xor_distrib, shift, BitVec.xor_assoc, ← BitVec.xor_assoc (x >>> k),
      BitVec.xor_self, BitVec.zero_xor]

private def back (k : Nat) (x : Word) : Word := step k (step k (step k x))

private theorem four (k : Nat) (h : 64 ≤ k + k + (k + k)) (x : Word) :
    step k (step k (step k (step k x))) = x := by
  rw [twice, twice k, twice]
  unfold step
  rw [BitVec.ushiftRight_eq_zero h, BitVec.xor_zero]

/-- Reverse the stages and use the two modular inverses modulo 2^64. -/
def unmix (x : Word) : Word :=
  let x := back 31 x * 0x319642b2d24d8ec3
  let x := back 27 x * 0x96de1b173f119089
  back 30 x

private theorem unmix_mix (x : Word) : unmix (mix x) = x := by
  unfold unmix mix back
  dsimp only
  rw [four 31 (by decide), BitVec.mul_assoc,
      show (0x94d049bb133111eb : Word) * 0x319642b2d24d8ec3 = 1#64 by decide, BitVec.mul_one,
      four 27 (by decide), BitVec.mul_assoc,
      show (0xbf58476d1ce4e5b9 : Word) * 0x96de1b173f119089 = 1#64 by decide, BitVec.mul_one,
      four 30 (by decide)]

private theorem mix_unmix (x : Word) : mix (unmix x) = x := by
  unfold unmix mix back
  dsimp only
  rw [four 30 (by decide), BitVec.mul_assoc,
      show (0x96de1b173f119089 : Word) * 0xbf58476d1ce4e5b9 = 1#64 by decide, BitVec.mul_one,
      four 27 (by decide), BitVec.mul_assoc,
      show (0x319642b2d24d8ec3 : Word) * 0x94d049bb133111eb = 1#64 by decide, BitVec.mul_one,
      four 31 (by decide)]

private theorem pack_eq (i j : Int32) : pack i j = i.toBitVec ++ j.toBitVec := by
  rw [BitVec.append_def, BitVec.shiftLeftZeroExtend_eq, BitVec.setWidth'_eq]
  rfl

private def unpack (x : Word) : Int32 × Int32 :=
  (Int32.ofBitVec (x.extractLsb' 32 32), Int32.ofBitVec (x.extractLsb' 0 32))

private theorem unpack_pack (i j : Int32) : unpack (pack i j) = (i, j) := by
  rw [pack_eq]
  unfold unpack
  rw [BitVec.extractLsb'_append_eq_of_le (by decide),
      BitVec.extractLsb'_append_eq_of_add_le (by decide)]
  change (Int32.ofBitVec (i.toBitVec.extractLsb' 0 32),
          Int32.ofBitVec (j.toBitVec.extractLsb' 0 32)) = _
  rw [BitVec.extractLsb'_eq_self, BitVec.extractLsb'_eq_self]
  rfl

private theorem pack_unpack (x : Word) : pack (unpack x).1 (unpack x).2 = x := by
  rw [pack_eq]
  change x.extractLsb' 32 32 ++ x.extractLsb' 0 32 = x
  rw [BitVec.extractLsb'_append_extractLsb'_eq_extractLsb' (by decide)]
  change (x.extractLsb' 0 64).cast (by rfl) = x
  rw [BitVec.cast_eq, BitVec.extractLsb'_eq_self]

/-- Undo Mix13, cancel the salt and split the word in two. -/
def inverse (z inner outer seed stratum : Word) : Int32 × Int32 :=
  unpack (salt inner outer seed stratum ^^^ unmix z)

theorem inverse_rank (i j : Int32) (inner outer seed stratum : Word) :
    inverse (rank i j inner outer seed stratum) inner outer seed stratum = (i, j) := by
  unfold inverse rank
  rw [unmix_mix, ← BitVec.xor_assoc, BitVec.xor_self, BitVec.zero_xor, unpack_pack]

theorem rank_inverse (z inner outer seed stratum : Word) :
    let p := inverse z inner outer seed stratum
    rank p.1 p.2 inner outer seed stratum = z := by
  dsimp only [inverse, rank]
  rw [pack_unpack, ← BitVec.xor_assoc, BitVec.xor_self, BitVec.zero_xor, mix_unmix]

theorem no_collisions {i j i' j' : Int32} {inner outer seed stratum : Word}
    (h : rank i j inner outer seed stratum = rank i' j' inner outer seed stratum) :
    i = i' ∧ j = j' := by
  have p := congrArg (fun z => inverse z inner outer seed stratum) h
  dsimp only at p
  rw [inverse_rank, inverse_rank] at p
  exact Prod.mk.inj p

/-- The four compile-time checks in tests/test_sample_rank.cpp, followed
    by the two orders of the signed 32-bit endpoints. -/
theorem rank_vectors :
    let f := fun i j s => rank i j 80000000 80015782 4932124965346020578 s
    f 0 312499 5 = 16999765866020767691 ∧
    f 1 312499 5 = 4953230044349805493 ∧
    f 0 312499 4 = 9186690124649322740 ∧
    f (-1) (-2) 3 = 3425288357755594425 ∧
    f (-2147483648) 2147483647 5 = 16606529585664073701 ∧
    f 2147483647 (-2147483648) 5 = 17853777038074814211 := by decide

end TileOp.SampleRank
