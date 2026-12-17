import TileOp.CudaMontgomery
import TileOp.PrimeCertificate

/-!
# A jump of squared length 18 through the K = 26 boundary?

The coordinates came from checking the region described by J. Tinsman,
doi:10.5281/zenodo.24600452. We put the smaller coordinate first.
Only membership in the two regions and the number of pairs left
to try require consulting the actual certificate. This file checks
the arithmetic of the two sites. The source of the second base
is checked independently in verify_positivity.py.
-/

namespace TileOp.ApparentExit
open Radial Lucas

set_option maxRecDepth 4096
set_option Elab.async false

def x : Point := (270458,968433)
def y : Point := (270461,968430)
abbrev n : Nat := 1011010005253
abbrev d : Nat := 252752501313

/-- The list records the column immediately left of each vertical side.
    Both sites are strictly inside the norm band. For them we just
    count the sides to the right, with multiplicities. -/
def oddSides (sides : List Int) (a : Int) :=
  (sides.filter (fun v => decide (a ≤ v))).length % 2 = 1

def rowX : List Int := [963309,965812,966492,967685,967825,968430,973402]
def rowY : List Int := [963309,965812,966500,967685,967824,968430,973403]

theorem straddle :
    944901103011 < normSq x ∧ normSq x < 1031528618029 ∧
    944901103011 < normSq y ∧ normSq y < 1031528618029 ∧
    oddSides rowX x.2 ∧ ¬oddSides rowY y.2 ∧ oddSides rowY (y.2+1) := by
  unfold oddSides
  decide +kernel

theorem positions :
    distSq x y = 18 ∧ normSq x = (n : Int) ∧
    normSq y = 1011005817421 ∧ normSq y < normSq x ∧
    n - 1 = d * 2^2 ∧ d % 2 = 1 := by decide

theorem first :
    2^d % n = 836512575355 ∧ 2^(2*d) % n = n-1 ∧
    StrongTest.passes n 2 d 2 := by
  have h : 2^d % n = 836512575355 := by
    rw [← residue_eq 39 n 2 d (by decide)]
    decide +kernel
  refine ⟨h,?_,?_⟩
  · rw [← residue_eq 39 n 2 (2*d) (by decide)]
    decide +kernel
  · simp only [StrongTest.passes, StrongTest.hasMinusOne,h]
    decide

theorem slot : (CudaMontgomery.index (UInt64.ofNat n)).val = 45376 := by
  decide +kernel

theorem second :
    155^d % n = 574619176834 ∧ 155^(2*d) % n = 679216323569 ∧
    ¬ StrongTest.passes n 155 d 2 := by
  have h : 155^d % n = 574619176834 := by
    rw [← residue_eq 39 n 155 d (by decide)]
    decide +kernel
  refine ⟨h,?_,?_⟩
  · rw [← residue_eq 39 n 155 (2*d) (by decide)]
    decide +kernel
  · simp only [StrongTest.passes, StrongTest.hasMinusOne,h]
    decide

theorem rejection (table : CudaMontgomery.Table)
    (cell : table ⟨45376, by decide⟩ = 155) :
    ¬ StrongTest.passes n (CudaMontgomery.selected table n) d 2 := by
  have atSlot : CudaMontgomery.index (UInt64.ofNat n) = ⟨45376, by decide⟩ :=
    Fin.ext slot
  unfold CudaMontgomery.selected
  rw [atSlot,cell]
  exact second.2.2

theorem bad : n = 710989 * 1421977 ∧ ¬ GPrime x := by
  refine ⟨by decide,?_⟩
  rintro (⟨_,_,p⟩ | ⟨e,_⟩ | ⟨e,_⟩)
  · have h : IsPrime n := p
    exact (by decide : ¬ (710989 = 1 ∨ 710989 = n)) (h.2 _ (by decide))
  · exact (by decide : x.1 ≠ 0) e
  · exact (by decide : x.2 ≠ 0) e

theorem not_a_jump : ¬ Edge GPrime 26 x y := fun h => bad.2 h.1

/-! A separate Lucas certificate for the destination. -/

private theorem p2 : IsPrime 2 := check_sound 2 1 [] rfl
private theorem p3 : IsPrime 3 := check_sound 3 2 [⟨2, p2⟩] rfl
private theorem p5 : IsPrime 5 := check_sound 5 2 [⟨2, p2⟩, ⟨2, p2⟩] rfl
private theorem p577 : IsPrime 577 := check_sound 577 5 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩] rfl
private theorem p13 : IsPrime 13 := check_sound 13 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨3, p3⟩] rfl
private theorem p17 : IsPrime 17 := check_sound 17 3 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩] rfl
private theorem p61 : IsPrime 61 := check_sound 61 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨5, p5⟩] rfl
private theorem p367 : IsPrime 367 := check_sound 367 6 [⟨2, p2⟩, ⟨3, p3⟩, ⟨61, p61⟩] rfl
private theorem p6607 : IsPrime 6607 := check_sound 6607 3 [⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨367, p367⟩] rfl
private theorem p29202941 : IsPrime 29202941 := check_sound 29202941 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨5, p5⟩,
     ⟨13, p13⟩,
     ⟨17, p17⟩,
     ⟨6607, p6607⟩] rfl
private theorem p1011005817421 : IsPrime 1011005817421 := check_sound 1011005817421 6 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨5, p5⟩,
     ⟨577, p577⟩,
     ⟨29202941, p29202941⟩] rfl

theorem good : GPrime y :=
  Or.inl ⟨by decide,by decide,p1011005817421⟩

/-! The sole remaining pair at K = 36 has its two cells in the
    same row. We cross in the direction of increasing norm. -/

namespace Six

def a : Point := (11909900,65694813)
def b : Point := (11909900,65694819)
abbrev m : Nat := 4457654173114969
abbrev e : Nat := 557206771639371

theorem sides :
    4394910168348063 < normSq a ∧ normSq a < normSq b ∧
    normSq b < 4471534110976674 ∧
    oddSides [65694814] a.2 ∧ ¬oddSides [65694814] b.2 ∧
    distSq a b = 36 ∧ normSq a = (m : Int) ∧ normSq b = 4457654961452761 ∧
    m - 1 = e * 2^3 ∧ e % 2 = 1 := by
  unfold oddSides
  decide +kernel

theorem passes : StrongTest.passes m 2 e 3 := by
  have h : 2^e % m = 1677483246075780 := by
    rw [← residue_eq 50 m 2 e (by decide)]
    decide +kernel
  simp only [StrongTest.passes, StrongTest.hasMinusOne, h]
  decide

theorem slot : (CudaMontgomery.index (UInt64.ofNat m)).val = 210529 := by
  decide +kernel

theorem rejection (table : CudaMontgomery.Table)
    (cell : table ⟨210529, by decide⟩ = 197) :
    ¬ StrongTest.passes m (CudaMontgomery.selected table m) e 3 := by
  have atSlot : CudaMontgomery.index (UInt64.ofNat m) = ⟨210529, by decide⟩ :=
    Fin.ext slot
  have h : 197^e % m = 3672539457560626 := by
    rw [← residue_eq 50 m 197 e (by decide)]
    decide +kernel
  unfold CudaMontgomery.selected
  rw [atSlot,cell]
  change ¬ StrongTest.passes m 197 e 3
  simp only [StrongTest.passes, StrongTest.hasMinusOne, h]
  decide

theorem bad : m = 16691417 * 267062657 ∧ ¬ GPrime a := by
  refine ⟨by decide,?_⟩
  rintro (⟨_,_,p⟩ | ⟨u,_⟩ | ⟨u,_⟩)
  · have h : IsPrime m := p
    exact (by decide : ¬ (16691417 = 1 ∨ 16691417 = m)) (h.2 _ (by decide))
  · exact (by decide : a.1 ≠ 0) u
  · exact (by decide : a.2 ≠ 0) u

theorem not_a_jump : ¬ Edge GPrime 36 a b := fun h => bad.2 h.1

private theorem p2 : IsPrime 2 := check_sound 2 1 [] rfl
private theorem p3 : IsPrime 3 := check_sound 3 2 [⟨2, p2⟩] rfl
private theorem p5 : IsPrime 5 := check_sound 5 2 [⟨2, p2⟩, ⟨2, p2⟩] rfl
private theorem p11 : IsPrime 11 := check_sound 11 2 [⟨2, p2⟩, ⟨5, p5⟩] rfl
private theorem p89 : IsPrime 89 := check_sound 89 3 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨11, p11⟩] rfl
private theorem p7 : IsPrime 7 := check_sound 7 3 [⟨2, p2⟩, ⟨3, p3⟩] rfl
private theorem p33601 : IsPrime 33601 := check_sound 33601 29 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨5, p5⟩,
     ⟨5, p5⟩,
     ⟨7, p7⟩] rfl
private theorem p61 : IsPrime 61 := check_sound 61 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨5, p5⟩] rfl
private theorem p101 : IsPrime 101 := check_sound 101 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨5, p5⟩,
     ⟨5, p5⟩] rfl
private theorem p12323 : IsPrime 12323 := check_sound 12323 2 [⟨2, p2⟩, ⟨61, p61⟩, ⟨101, p101⟩] rfl
private theorem p73939 : IsPrime 73939 := check_sound 73939 2 [⟨2, p2⟩, ⟨3, p3⟩, ⟨12323, p12323⟩] rfl
private theorem p3105439 : IsPrime 3105439 := check_sound 3105439 3 [⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨7, p7⟩,
     ⟨73939, p73939⟩] rfl
private theorem p417383423357 : IsPrime 417383423357 := check_sound 417383423357 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨33601, p33601⟩,
     ⟨3105439, p3105439⟩] rfl
private theorem p4457654961452761 : IsPrime 4457654961452761 := check_sound 4457654961452761 7 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨5, p5⟩,
     ⟨89, p89⟩,
     ⟨417383423357, p417383423357⟩] rfl

theorem good : GPrime b :=
  Or.inl ⟨by decide,by decide,p4457654961452761⟩

/-- The extra lattice cell seen in the last row check beyond the
    proposed bound. Its last digit gives the obstruction. -/
def last : Point := (33129138,58086091)

theorem beyond :
    distSq (33129139,58086090) last = 2 ∧
    normSq last = normSq (33129139,58086090) + 49913904 ∧
    normSq last = 5 * 894306750456665 ∧ ¬ GPrime last := by
  refine ⟨by decide,by decide,by decide,?_⟩
  rintro (⟨_,_,p⟩ | ⟨u,_⟩ | ⟨u,_⟩)
  · have h : IsPrime 4471533752283325 := p
    exact (by decide : ¬ (5 = 1 ∨ 5 = (4471533752283325 : Nat))) (h.2 _ (by decide))
  · exact (by decide : last.1 ≠ 0) u
  · exact (by decide : last.2 ≠ 0) u

end Six

end TileOp.ApparentExit
