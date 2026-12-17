import TileOp.WalkSeparation
import TileOp.Overgraph

/-!
# The last three jumps

A small part of the walk suffices for two quite different tests.
The middle jump alone crosses an annulus of width 13. The three
jumps together cross one of width 22. For the latter we have moved
both circles. No data file or endpoint bound enters either crossing.
-/

namespace TileOp.Guest

open Radial Walk Lucas

set_option Elab.async false
set_option maxRecDepth 4096

def A : Point := (12460245,65698366)
def B : Point := (12460244,65698371)
def C : Point := (12460249,65698374)
def D : Point := (12460245,65698378)

private theorem p2 : IsPrime 2 := check_sound 2 1 [] rfl
private theorem p3 : IsPrime 3 := check_sound 3 2 [⟨2, p2⟩] rfl
private theorem p5 : IsPrime 5 := check_sound 5 2 [⟨2, p2⟩, ⟨2, p2⟩] rfl
private theorem p7 : IsPrime 7 := check_sound 7 3 [⟨2, p2⟩, ⟨3, p3⟩] rfl
private theorem p11 : IsPrime 11 := check_sound 11 2 [⟨2, p2⟩, ⟨5, p5⟩] rfl
private theorem p19 : IsPrime 19 := check_sound 19 2 [⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩] rfl
private theorem p229 : IsPrime 229 := check_sound 229 6 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨19, p19⟩] rfl
private theorem p2749 : IsPrime 2749 := check_sound 2749 6 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨229, p229⟩] rfl
private theorem p23 : IsPrime 23 := check_sound 23 5 [⟨2, p2⟩, ⟨11, p11⟩] rfl
private theorem p29 : IsPrime 29 := check_sound 29 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨7, p7⟩] rfl
private theorem p31 : IsPrime 31 := check_sound 31 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨5, p5⟩] rfl
private theorem p7193 : IsPrime 7193 := check_sound 7193 3 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨29, p29⟩,
     ⟨31, p31⟩] rfl
private theorem p14387 : IsPrime 14387 := check_sound 14387 2 [⟨2, p2⟩, ⟨7193, p7193⟩] rfl
private theorem p25148477 : IsPrime 25148477 := check_sound 25148477 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨19, p19⟩,
     ⟨23, p23⟩,
     ⟨14387, p14387⟩] rfl
private theorem p138266326547 : IsPrime 138266326547 := check_sound 138266326547 2 [⟨2, p2⟩, ⟨2749, p2749⟩, ⟨25148477, p25148477⟩] rfl
private theorem p4471533000529981 : IsPrime 4471533000529981 := check_sound 4471533000529981 14 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨5, p5⟩,
     ⟨7, p7⟩,
     ⟨7, p7⟩,
     ⟨11, p11⟩,
     ⟨138266326547, p138266326547⟩] rfl
private theorem p59 : IsPrime 59 := check_sound 59 2 [⟨2, p2⟩, ⟨29, p29⟩] rfl
private theorem p1063 : IsPrime 1063 := check_sound 1063 3 [⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨59, p59⟩] rfl
private theorem p4253 : IsPrime 4253 := check_sound 4253 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨1063, p1063⟩] rfl
private theorem p13 : IsPrime 13 := check_sound 13 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨3, p3⟩] rfl
private theorem p131 : IsPrime 131 := check_sound 131 2 [⟨2, p2⟩, ⟨5, p5⟩, ⟨13, p13⟩] rfl
private theorem p61 : IsPrime 61 := check_sound 61 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨5, p5⟩] rfl
private theorem p733 : IsPrime 733 := check_sound 733 6 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨61, p61⟩] rfl
private theorem p16127 : IsPrime 16127 := check_sound 16127 5 [⟨2, p2⟩, ⟨11, p11⟩, ⟨733, p733⟩] rfl
private theorem p38027467 : IsPrime 38027467 := check_sound 38027467 3 [⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨131, p131⟩,
     ⟨16127, p16127⟩] rfl
private theorem p1940769805813 : IsPrime 1940769805813 := check_sound 1940769805813 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨4253, p4253⟩,
     ⟨38027467, p38027467⟩] rfl
private theorem p186313901358049 : IsPrime 186313901358049 := check_sound 186313901358049 17 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨1940769805813, p1940769805813⟩] rfl
private theorem p4471533632593177 : IsPrime 4471533632593177 := check_sound 4471533632593177 7 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨186313901358049, p186313901358049⟩] rfl
private theorem p41 : IsPrime 41 := check_sound 41 6 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨5, p5⟩] rfl
private theorem p1559 : IsPrime 1559 := check_sound 1559 19 [⟨2, p2⟩, ⟨19, p19⟩, ⟨41, p41⟩] rfl
private theorem p67 : IsPrime 67 := check_sound 67 2 [⟨2, p2⟩, ⟨3, p3⟩, ⟨11, p11⟩] rfl
private theorem p127 : IsPrime 127 := check_sound 127 3 [⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨7, p7⟩] rfl
private theorem p85091 : IsPrime 85091 := check_sound 85091 6 [⟨2, p2⟩,
     ⟨5, p5⟩,
     ⟨67, p67⟩,
     ⟨127, p127⟩] rfl
private theorem p51735329 : IsPrime 51735329 := check_sound 51735329 3 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨19, p19⟩,
     ⟨85091, p85091⟩] rfl
private theorem p124209281982941 : IsPrime 124209281982941 := check_sound 124209281982941 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨5, p5⟩,
     ⟨7, p7⟩,
     ⟨11, p11⟩,
     ⟨1559, p1559⟩,
     ⟨51735329, p51735329⟩] rfl
private theorem p4471534151385877 : IsPrime 4471534151385877 := check_sound 4471534151385877 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨124209281982941, p124209281982941⟩] rfl
private theorem p43 : IsPrime 43 := check_sound 43 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨7, p7⟩] rfl
private theorem p37 : IsPrime 37 := check_sound 37 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩] rfl
private theorem p149 : IsPrime 149 := check_sound 149 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨37, p37⟩] rfl
private theorem p163 : IsPrime 163 := check_sound 163 2 [⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩] rfl
private theorem p1613 : IsPrime 1613 := check_sound 1613 3 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨13, p13⟩,
     ⟨31, p31⟩] rfl
private theorem p9679 : IsPrime 9679 := check_sound 9679 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨1613, p1613⟩] rfl
private theorem p6310709 : IsPrime 6310709 := check_sound 6310709 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨163, p163⟩,
     ⟨9679, p9679⟩] rfl
private theorem p151457017 : IsPrime 151457017 := check_sound 151457017 5 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨6310709, p6310709⟩] rfl
private theorem p31052323453409 : IsPrime 31052323453409 := check_sound 31052323453409 3 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨43, p43⟩,
     ⟨149, p149⟩,
     ⟨151457017, p151457017⟩] rfl
private theorem p372627881440909 : IsPrime 372627881440909 := check_sound 372627881440909 6 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨31052323453409, p31052323453409⟩] rfl
private theorem p4471534577290909 : IsPrime 4471534577290909 := check_sound 4471534577290909 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨372627881440909, p372627881440909⟩] rfl

private theorem primeA : GPrime A :=
  Or.inl ⟨by decide,by decide,p4471533000529981⟩

private theorem primeB : GPrime B :=
  Or.inl ⟨by decide,by decide,p4471533632593177⟩

private theorem primeC : GPrime C :=
  Or.inl ⟨by decide,by decide,p4471534151385877⟩

private theorem primeD : GPrime D :=
  Or.inl ⟨by decide,by decide,p4471534577290909⟩

section

variable {p : Point} {r R : Int}

private theorem here (prime : GPrime p) (order : 0 ≤ p.1 ∧ p.1 ≤ p.2)
    (size : r^2 ≤ normSq p ∧ normSq p ≤ R^2) :
    Ring (Oct GPrime) r R p := ⟨⟨prime,order⟩,size⟩

end

theorem straddle :
    normSq B + 69776244 = normSq (58086090,33129139) ∧
    normSq C = normSq (58086090,33129139) + 449016456 ∧
    distSq B C = 34 ∧
    66869534^2 - normSq D = 86247 := by decide

theorem middle : Checked 36 66869521 66869534 B 1 [C] C := by
  have b := here (r := 66869521) (R := 66869534) primeB (by decide) (by decide)
  have c := here (r := 66869521) (R := 66869534) primeC (by decide) (by decide)
  exact .jump ⟨b,c,by decide,by decide⟩ (.stop c)

theorem thirteen : Crosses GPrime 36 66869521 66869534 :=
  middle.crossing (by decide) (by decide)

/-- The displacement costs 34. The start costs 36. -/
theorem cost {K : Int} (low : 0 ≤ K) :
    (Inner (Oct GPrime) K 66869521 66869534 B ∧
     Edge (Ring (Oct GPrime) 66869521 66869534) K B C ∧
     Outer (Oct GPrime) K 66869521 66869534 C) ↔ 36 ≤ K := by
  constructor
  · intro h
    apply Int.le_of_not_gt
    intro lt
    exact (by decide : ¬ SqrtSumLE (normSq B) (66869521^2) 35)
      (h.1.2.mono (sq_nonneg _) low (Int.le_refl _) (Int.le_refl _) (by omega))
  · intro high
    refine ⟨⟨middle.first,?_⟩,⟨middle.first,middle.last,by decide,?_⟩,
      ⟨middle.last,?_⟩⟩
    · exact (by decide : SqrtSumLE (normSq B) (66869521^2) 36).mono
        (sq_nonneg _) (by decide) (Int.le_refl _) (Int.le_refl _) high
    · exact Int.le_trans (by decide) high
    · exact (by decide : SqrtSumLE (66869534^2) (normSq C) 36).mono
        (normSq_nonneg C) (by decide) (Int.le_refl _) (Int.le_refl _) high

theorem three : Checked 36 66869517 66869539 A 3 [B,C,D] D := by
  have a := here (r := 66869517) (R := 66869539) primeA (by decide) (by decide)
  have b := here (r := 66869517) (R := 66869539) primeB (by decide) (by decide)
  have c := here (r := 66869517) (R := 66869539) primeC (by decide) (by decide)
  have d := here (r := 66869517) (R := 66869539) primeD (by decide) (by decide)
  exact .jump ⟨a,b,by decide,by decide⟩ (.jump ⟨b,c,by decide,by decide⟩
    (.jump ⟨c,d,by decide,by decide⟩ (.stop d)))

theorem twenty_two : Crosses GPrime 36 66869517 66869539 :=
  three.crossing (by decide) (by decide)

/-- Conditional on the endpoint bound, even the first two landings,
    nearer the origin than the reported record, are out of reach. -/
theorem unreachable (upper : Reported36Upper) : Detached 36 A [B,C,D] := by
  apply three.of_one_unreachable (by decide) (z := C) (by simp)
  intro path
  exact (by decide : ¬ normSq C ≤ normSq (58086090,33129139)) (upper _ path)

end TileOp.Guest
