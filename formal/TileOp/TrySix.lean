import TileOp.CudaMontgomery
import TileOp.PrimeCertificate

/-!
# Which end of the jump was wrong?

At K = 40 six pairs survive both cheap tests in the independent
check of J. Tinsman's boundary (doi:10.5281/zenodo.24600452).
All six takeoffs are prime. Four flights would land at A and two at B.
These checks need only the coordinates and the indicated table entries.
No claim about completeness of the six is made by this file.
-/

namespace TileOp.TrySix
open Radial Lucas

set_option Elab.async false
set_option maxRecDepth 4096

def A : Point := (131917880,823965983)
def groupA : List Point := [(131917880,823965977), (131917877,823965980), (131917876,823965981), (131917885,823965982)]
def B : Point := (136656170,822837949)
def groupB : List Point := [(136656166,822837945), (136656171,822837946)]

private theorem p2 : IsPrime 2 := check_sound 2 1 [] rfl
private theorem p17 : IsPrime 17 := check_sound 17 3 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩] rfl
private theorem p3 : IsPrime 3 := check_sound 3 2 [⟨2, p2⟩] rfl
private theorem p13 : IsPrime 13 := check_sound 13 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨3, p3⟩] rfl
private theorem p79 : IsPrime 79 := check_sound 79 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨13, p13⟩] rfl
private theorem p2687 : IsPrime 2687 := check_sound 2687 5 [⟨2, p2⟩, ⟨17, p17⟩, ⟨79, p79⟩] rfl
private theorem p7 : IsPrime 7 := check_sound 7 3 [⟨2, p2⟩, ⟨3, p3⟩] rfl
private theorem p5 : IsPrime 5 := check_sound 5 2 [⟨2, p2⟩, ⟨2, p2⟩] rfl
private theorem p11 : IsPrime 11 := check_sound 11 2 [⟨2, p2⟩, ⟨5, p5⟩] rfl
private theorem p23 : IsPrime 23 := check_sound 23 5 [⟨2, p2⟩, ⟨11, p11⟩] rfl
private theorem p139 : IsPrime 139 := check_sound 139 2 [⟨2, p2⟩, ⟨3, p3⟩, ⟨23, p23⟩] rfl
private theorem p41 : IsPrime 41 := check_sound 41 6 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨5, p5⟩] rfl
private theorem p103 : IsPrime 103 := check_sound 103 5 [⟨2, p2⟩, ⟨3, p3⟩, ⟨17, p17⟩] rfl
private theorem p8447 : IsPrime 8447 := check_sound 8447 5 [⟨2, p2⟩, ⟨41, p41⟩, ⟨103, p103⟩] rfl
private theorem p918172007 : IsPrime 918172007 := check_sound 918172007 5 [⟨2, p2⟩,
     ⟨17, p17⟩,
     ⟨23, p23⟩,
     ⟨139, p139⟩,
     ⟨8447, p8447⟩] rfl
private theorem p578448364411 : IsPrime 578448364411 := check_sound 578448364411 2 [⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨5, p5⟩,
     ⟨7, p7⟩,
     ⟨918172007, p918172007⟩] rfl
private theorem p16196554203509 : IsPrime 16196554203509 := check_sound 16196554203509 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨7, p7⟩,
     ⟨578448364411, p578448364411⟩] rfl
private theorem p696322258317258929 : IsPrime 696322258317258929 := check_sound 696322258317258929 3 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2687, p2687⟩,
     ⟨16196554203509, p16196554203509⟩] rfl
private theorem p43 : IsPrime 43 := check_sound 43 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨7, p7⟩] rfl
private theorem p31 : IsPrime 31 := check_sound 31 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨5, p5⟩] rfl
private theorem p2791 : IsPrime 2791 := check_sound 2791 6 [⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨5, p5⟩,
     ⟨31, p31⟩] rfl
private theorem p798227 : IsPrime 798227 := check_sound 798227 2 [⟨2, p2⟩,
     ⟨11, p11⟩,
     ⟨13, p13⟩,
     ⟨2791, p2791⟩] rfl
private theorem p83 : IsPrime 83 := check_sound 83 2 [⟨2, p2⟩, ⟨41, p41⟩] rfl
private theorem p433 : IsPrime 433 := check_sound 433 5 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩] rfl
private theorem p503147 : IsPrime 503147 := check_sound 503147 6 [⟨2, p2⟩,
     ⟨7, p7⟩,
     ⟨83, p83⟩,
     ⟨433, p433⟩] rfl
private theorem p2535860881 : IsPrime 2535860881 := check_sound 2535860881 39 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨5, p5⟩,
     ⟨7, p7⟩,
     ⟨503147, p503147⟩] rfl
private theorem p696322262469547529 : IsPrime 696322262469547529 := check_sound 696322262469547529 3 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨43, p43⟩,
     ⟨798227, p798227⟩,
     ⟨2535860881, p2535860881⟩] rfl
private theorem p199 : IsPrime 199 := check_sound 199 3 [⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨11, p11⟩] rfl
private theorem p797 : IsPrime 797 := check_sound 797 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨199, p199⟩] rfl
private theorem p4783 : IsPrime 4783 := check_sound 4783 6 [⟨2, p2⟩, ⟨3, p3⟩, ⟨797, p797⟩] rfl
private theorem p37 : IsPrime 37 := check_sound 37 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩] rfl
private theorem p593 : IsPrime 593 := check_sound 593 3 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨37, p37⟩] rfl
private theorem p39139 : IsPrime 39139 := check_sound 39139 7 [⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨11, p11⟩,
     ⟨593, p593⟩] rfl
private theorem p2161 : IsPrime 2161 := check_sound 2161 23 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨5, p5⟩] rfl
private theorem p12967 : IsPrime 12967 := check_sound 12967 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨2161, p2161⟩] rfl
private theorem p51869 : IsPrime 51869 := check_sound 51869 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨12967, p12967⟩] rfl
private theorem p933643 : IsPrime 933643 := check_sound 933643 2 [⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨51869, p51869⟩] rfl
private theorem p6065947660583 : IsPrime 6065947660583 := check_sound 6065947660583 5 [⟨2, p2⟩,
     ⟨83, p83⟩,
     ⟨39139, p39139⟩,
     ⟨933643, p933643⟩] rfl
private theorem p696322263853643737 : IsPrime 696322263853643737 := check_sound 696322263853643737 5 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨4783, p4783⟩,
     ⟨6065947660583, p6065947660583⟩] rfl
private theorem p29 : IsPrime 29 := check_sound 29 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨7, p7⟩] rfl
private theorem p349 : IsPrime 349 := check_sound 349 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨29, p29⟩] rfl
private theorem p739 : IsPrime 739 := check_sound 739 3 [⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨41, p41⟩] rfl
private theorem p61 : IsPrime 61 := check_sound 61 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨5, p5⟩] rfl
private theorem p263521 : IsPrime 263521 := check_sound 263521 7 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨5, p5⟩,
     ⟨61, p61⟩] rfl
private theorem p4284324419 : IsPrime 4284324419 := check_sound 4284324419 2 [⟨2, p2⟩,
     ⟨11, p11⟩,
     ⟨739, p739⟩,
     ⟨263521, p263521⟩] rfl
private theorem p71256883736809 : IsPrime 71256883736809 := check_sound 71256883736809 37 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨7, p7⟩,
     ⟨11, p11⟩,
     ⟨4284324419, p4284324419⟩] rfl
private theorem p696322267876097549 : IsPrime 696322267876097549 := check_sound 696322267876097549 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨7, p7⟩,
     ⟨349, p349⟩,
     ⟨71256883736809, p71256883736809⟩] rfl
private theorem p47 : IsPrime 47 := check_sound 47 5 [⟨2, p2⟩, ⟨23, p23⟩] rfl
private theorem p2633 : IsPrime 2633 := check_sound 2633 3 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨7, p7⟩,
     ⟨47, p47⟩] rfl
private theorem p19 : IsPrime 19 := check_sound 19 2 [⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩] rfl
private theorem p137 : IsPrime 137 := check_sound 137 3 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨17, p17⟩] rfl
private theorem p4111 : IsPrime 4111 := check_sound 4111 12 [⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨5, p5⟩,
     ⟨137, p137⟩] rfl
private theorem p29640311 : IsPrime 29640311 := check_sound 29640311 7 [⟨2, p2⟩,
     ⟨5, p5⟩,
     ⟨7, p7⟩,
     ⟨103, p103⟩,
     ⟨4111, p4111⟩] rfl
private theorem p11263318181 : IsPrime 11263318181 := check_sound 11263318181 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨5, p5⟩,
     ⟨19, p19⟩,
     ⟨29640311, p29640311⟩] rfl
private theorem p695737191437642581 : IsPrime 695737191437642581 := check_sound 695737191437642581 13 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨5, p5⟩,
     ⟨17, p17⟩,
     ⟨23, p23⟩,
     ⟨2633, p2633⟩,
     ⟨11263318181, p11263318181⟩] rfl
private theorem p71 : IsPrime 71 := check_sound 71 7 [⟨2, p2⟩, ⟨5, p5⟩, ⟨7, p7⟩] rfl
private theorem p569 : IsPrime 569 := check_sound 569 3 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨71, p71⟩] rfl
private theorem p6829 : IsPrime 6829 := check_sound 6829 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨569, p569⟩] rfl
private theorem p173 : IsPrime 173 := check_sound 173 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨43, p43⟩] rfl
private theorem p166081 : IsPrime 166081 := check_sound 166081 19 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨5, p5⟩,
     ⟨173, p173⟩] rfl
private theorem p197 : IsPrime 197 := check_sound 197 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨7, p7⟩,
     ⟨7, p7⟩] rfl
private theorem p337 : IsPrime 337 := check_sound 337 10 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨7, p7⟩] rfl
private theorem p7302791 : IsPrime 7302791 := check_sound 7302791 13 [⟨2, p2⟩,
     ⟨5, p5⟩,
     ⟨11, p11⟩,
     ⟨197, p197⟩,
     ⟨337, p337⟩] rfl
private theorem p695737194449880157 : IsPrime 695737194449880157 := check_sound 695737194449880157 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨7, p7⟩,
     ⟨6829, p6829⟩,
     ⟨166081, p166081⟩,
     ⟨7302791, p7302791⟩] rfl

theorem landingA :
    normSq A = 646369369 * 1077282281 ∧ ¬ GPrime A := by
  refine ⟨by decide,?_⟩
  rintro (⟨_,_,p⟩ | ⟨u,_⟩ | ⟨u,_⟩)
  · have h : IsPrime 696322268204850689 := p
    exact (by decide : ¬ (646369369 = 1 ∨ 646369369 = (696322268204850689 : Nat))) (h.2 _ (by decide))
  · exact (by decide : A.1 ≠ 0) u
  · exact (by decide : A.2 ≠ 0) u

theorem testsA (table : CudaMontgomery.Table)
    (cell : table ⟨101784, by decide⟩ = 207) :
    696322268204850689 - 1 = (1360004430087599 : Nat)*2^9 ∧ 1360004430087599 % 2 = (1:Nat) ∧
    StrongTest.passes 696322268204850689 2 1360004430087599 9 ∧
    ¬ StrongTest.passes 696322268204850689 (CudaMontgomery.selected table 696322268204850689) 1360004430087599 9 := by
  have atSlot : CudaMontgomery.index (UInt64.ofNat 696322268204850689) = ⟨101784, by decide⟩ :=
    Fin.ext (by decide +kernel)
  have h : 2^1360004430087599 % 696322268204850689 = (60480803821142271:Nat) := by
    rw [← residue_eq 61 696322268204850689 2 1360004430087599 (by decide)]
    decide +kernel
  have k : 207^1360004430087599 % 696322268204850689 = (553668350018408131:Nat) := by
    rw [← residue_eq 61 696322268204850689 207 1360004430087599 (by decide)]
    decide +kernel
  unfold CudaMontgomery.selected
  rw [atSlot,cell]
  refine ⟨by decide,by decide,?_,?_⟩
  · simp only [StrongTest.passes, StrongTest.hasMinusOne, h]
    decide
  · change ¬ StrongTest.passes 696322268204850689 207 1360004430087599 9
    simp only [StrongTest.passes, StrongTest.hasMinusOne, k]
    decide

theorem takeoffA {p : Point} (hp : p ∈ groupA) :
    GPrime p ∧ 0 < distSq p A ∧ distSq p A ≤ 40 ∧ ¬ Edge GPrime 40 p A := by
  simp only [groupA, List.mem_cons, List.not_mem_nil, or_false] at hp
  rcases hp with rfl | rfl | rfl | rfl
  · exact ⟨Or.inl ⟨by decide,by decide,p696322258317258929⟩,by decide,by decide,
      fun h => landingA.2 h.2.1⟩
  · exact ⟨Or.inl ⟨by decide,by decide,p696322262469547529⟩,by decide,by decide,
      fun h => landingA.2 h.2.1⟩
  · exact ⟨Or.inl ⟨by decide,by decide,p696322263853643737⟩,by decide,by decide,
      fun h => landingA.2 h.2.1⟩
  · exact ⟨Or.inl ⟨by decide,by decide,p696322267876097549⟩,by decide,by decide,
      fun h => landingA.2 h.2.1⟩

theorem landingB :
    normSq B = 681046841 * 1021570261 ∧ ¬ GPrime B := by
  refine ⟨by decide,?_⟩
  rintro (⟨_,_,p⟩ | ⟨u,_⟩ | ⟨u,_⟩)
  · have h : IsPrime 695737199113595501 := p
    exact (by decide : ¬ (681046841 = 1 ∨ 681046841 = (695737199113595501 : Nat))) (h.2 _ (by decide))
  · exact (by decide : B.1 ≠ 0) u
  · exact (by decide : B.2 ≠ 0) u

theorem testsB (table : CudaMontgomery.Table)
    (cell : table ⟨110066, by decide⟩ = 77) :
    695737199113595501 - 1 = (173934299778398875 : Nat)*2^2 ∧ 173934299778398875 % 2 = (1:Nat) ∧
    StrongTest.passes 695737199113595501 2 173934299778398875 2 ∧
    ¬ StrongTest.passes 695737199113595501 (CudaMontgomery.selected table 695737199113595501) 173934299778398875 2 := by
  have atSlot : CudaMontgomery.index (UInt64.ofNat 695737199113595501) = ⟨110066, by decide⟩ :=
    Fin.ext (by decide +kernel)
  have h : 2^173934299778398875 % 695737199113595501 = (267138396894133976:Nat) := by
    rw [← residue_eq 61 695737199113595501 2 173934299778398875 (by decide)]
    decide +kernel
  have k : 77^173934299778398875 % 695737199113595501 = (695737195027314456:Nat) := by
    rw [← residue_eq 61 695737199113595501 77 173934299778398875 (by decide)]
    decide +kernel
  unfold CudaMontgomery.selected
  rw [atSlot,cell]
  refine ⟨by decide,by decide,?_,?_⟩
  · simp only [StrongTest.passes, StrongTest.hasMinusOne, h]
    decide
  · change ¬ StrongTest.passes 695737199113595501 77 173934299778398875 2
    simp only [StrongTest.passes, StrongTest.hasMinusOne, k]
    decide

theorem takeoffB {p : Point} (hp : p ∈ groupB) :
    GPrime p ∧ 0 < distSq p B ∧ distSq p B ≤ 40 ∧ ¬ Edge GPrime 40 p B := by
  simp only [groupB, List.mem_cons, List.not_mem_nil, or_false] at hp
  rcases hp with rfl | rfl
  · exact ⟨Or.inl ⟨by decide,by decide,p695737191437642581⟩,by decide,by decide,
      fun h => landingB.2 h.2.1⟩
  · exact ⟨Or.inl ⟨by decide,by decide,p695737194449880157⟩,by decide,by decide,
      fun h => landingB.2 h.2.1⟩

/-- The three cells still inside past the proposed maximum are
    immediately above it in the ordering of the data file.
    A column in that file is the second coordinate here. -/
def top : Point := (125815370,825296609)

theorem last_three (i : Int) (pos : 0 < i) (le : i ≤ 3) :
    let q := (top.1 + i,top.2)
    normSq top < normSq q ∧ distSq top q ≤ 9 ∧
    (normSq q % 10 = 2 ∨ normSq q % 10 = 5 ∨ normSq q % 10 = 0) ∧ ¬ GPrime q := by
  have bad (q : Point) (d : Nat) (x : q.1 ≠ 0) (y : q.2 ≠ 0)
      (f : d ∣ (normSq q).toNat) (size : 1 < d ∧ d < (normSq q).toNat) :
      ¬ GPrime q := by
    rintro (⟨_,_,p⟩ | ⟨u,_⟩ | ⟨u,_⟩)
    · have := p.2 d f
      omega
    · exact x u
    · exact y u
  have ii : i = 1 ∨ i = 2 ∨ i = 3 := by omega
  rcases ii with rfl | rfl | rfl
  · exact ⟨by decide, by decide, by decide, bad _ 2 (by decide) (by decide) (by decide) (by decide)⟩
  · exact ⟨by decide, by decide, by decide, bad _ 5 (by decide) (by decide) (by decide) (by decide)⟩
  · exact ⟨by decide, by decide, by decide, bad _ 2 (by decide) (by decide) (by decide) (by decide)⟩

end TileOp.TrySix
