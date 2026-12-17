import TileOp.PeakCollar
import TileOp.LastThree

/-!
# Which of the two last sites can finish?

There are three short walks from F. Checking all of them lets us use
any genuine arrival at J. We can retrace the three jumps to F, turn
towards L and H, and prove all three arrivals.

This gives lower bounds only. For the converse, keep every vertex and
edge of the retained octant graph. Omit J and L only from the maximum
of the reached norms. The numerical hypothesis is an upper bound on
that residual maximum over the entire octant.
-/

namespace TileOp.PeakPair
open Radial OneJump Overgraph Overgraph.Radius PeakCollar

set_option Elab.async false
set_option maxRecDepth 4096

def offset (x y : Int) : Point := (J.1+x,J.2+y)
def F := offset 2 (-14)
def L := offset 14 (-2)
def H := offset 20 (-4)

def viaJ := [offset 0 (-10),offset (-3) (-5),J]
def viaL := [offset 7 (-11),offset 11 (-7),L]
def viaH := [offset 7 (-11),offset 11 (-7),offset 17 (-9),H]

theorem norms :
    normSq J = 731380735381615493 ∧ normSq L = 731380734739382369 ∧
    normSq H = 731380732522367293 ∧ normSq H < normSq L ∧ normSq L < normSq J ∧
    [J,L,H].Nodup := by decide

theorem decimals :
    LastThree.StrictBracket H 855208011737488351657 ∧
    LastThree.StrictBracket L 855208013033673057768 ∧
    LastThree.StrictBracket J 855208013409156635343 := by
  refine ⟨?_,?_,?_⟩ <;> unfold LastThree.StrictBracket Past <;>
    rw [sum_iff (normSq_nonneg _) (by decide) (by decide),
      ratio_sum (by decide) (by decide) (normSq_nonneg _) (by decide)] <;> decide

theorem last_J : lastWidth (normSq J) = 208012 :=
  LastMetre.last_by_tests (w := 208012) (by decide) (by decide)

theorem last_L : lastWidth (normSq L) = 208012 :=
  LastMetre.last_by_tests (w := 208012) (by decide) (by decide)

theorem last_H : lastWidth (normSq H) = 208010 :=
  LastMetre.last_by_tests (w := 208010) (by decide) (by decide)

/-! ## Nine prime certificates, shared factors first -/

open Lucas
private def p2 := certify 2 1 [] rfl
private def p3 := certify 3 2 [p2] rfl
private def p5 := certify 5 2 [p2, p2] rfl
private def p7 := certify 7 3 [p2, p3] rfl
private def p11 := certify 11 2 [p2, p5] rfl
private def p13 := certify 13 2 [p2, p2, p3] rfl
private def p17 := certify 17 3 [p2, p2, p2, p2] rfl
private def p19 := certify 19 2 [p2, p3, p3] rfl
private def p23 := certify 23 5 [p2, p11] rfl
private def p29 := certify 29 2 [p2, p2, p7] rfl
private def p31 := certify 31 3 [p2, p3, p5] rfl
private def p41 := certify 41 6 [p2, p2, p2, p5] rfl
private def p43 := certify 43 3 [p2, p3, p7] rfl
private def p47 := certify 47 5 [p2, p23] rfl
private def p59 := certify 59 2 [p2, p29] rfl
private def p61 := certify 61 2 [p2, p2, p3, p5] rfl
private def p67 := certify 67 2 [p2, p3, p11] rfl
private def p71 := certify 71 7 [p2, p5, p7] rfl
private def p73 := certify 73 5 [p2, p2, p2, p3, p3] rfl
private def p79 := certify 79 3 [p2, p3, p13] rfl
private def p83 := certify 83 2 [p2, p41] rfl
private def p89 := certify 89 3 [p2, p2, p2, p11] rfl
private def p97 := certify 97 5 [p2, p2, p2, p2, p2, p3] rfl
private def p101 := certify 101 2 [p2, p2, p5, p5] rfl
private def p103 := certify 103 5 [p2, p3, p17] rfl
private def p139 := certify 139 2 [p2, p3, p23] rfl
private def p173 := certify 173 2 [p2, p2, p43] rfl
private def p181 := certify 181 2 [p2, p2, p3, p3, p5] rfl
private def p191 := certify 191 19 [p2, p5, p19] rfl
private def p193 := certify 193 5 [p2, p2, p2, p2, p2, p2, p3] rfl
private def p199 := certify 199 3 [p2, p3, p3, p11] rfl
private def p251 := certify 251 6 [p2, p5, p5, p5] rfl
private def p389 := certify 389 2 [p2, p2, p97] rfl
private def p433 := certify 433 5 [p2, p2, p2, p2, p3, p3, p3] rfl
private def p607 := certify 607 3 [p2, p3, p101] rfl
private def p613 := certify 613 2 [p2, p2, p3, p3, p17] rfl
private def p619 := certify 619 2 [p2, p3, p103] rfl
private def p733 := certify 733 6 [p2, p2, p3, p61] rfl
private def p797 := certify 797 2 [p2, p2, p199] rfl
private def p1051 := certify 1051 7 [p2, p3, p5, p5, p7] rfl
private def p1063 := certify 1063 3 [p2, p3, p3, p59] rfl
private def p1279 := certify 1279 3 [p2, p3, p3, p71] rfl
private def p1667 := certify 1667 2 [p2, p7, p7, p17] rfl
private def p1861 := certify 1861 2 [p2, p2, p3, p5, p31] rfl
private def p3329 := certify 3329 3 [p2, p2, p2, p2, p2, p2, p2, p2, p13] rfl
private def p3469 := certify 3469 2 [p2, p2, p3, p17, p17] rfl
private def p4057 := certify 4057 5 [p2, p2, p2, p3, p13, p13] rfl
private def p4253 := certify 4253 2 [p2, p2, p1063] rfl
private def p4801 := certify 4801 7 [p2, p2, p2, p2, p2, p2, p3, p5, p5] rfl
private def p9551 := certify 9551 11 [p2, p5, p5, p191] rfl
private def p12791 := certify 12791 7 [p2, p5, p1279] rfl
private def p13877 := certify 13877 2 [p2, p2, p3469] rfl
private def p16561 := certify 16561 7 [p2, p2, p2, p2, p3, p3, p5, p23] rfl
private def p25583 := certify 25583 5 [p2, p12791] rfl
private def p32941 := certify 32941 2 [p2, p2, p3, p3, p3, p5, p61] rfl
private def p37253 := certify 37253 2 [p2, p2, p67, p139] rfl
private def p39373 := certify 39373 22 [p2, p2, p3, p17, p193] rfl
private def p43201 := certify 43201 23 [p2, p2, p2, p2, p2, p2, p3, p3, p3, p5, p5] rfl
private def p47527 := certify 47527 3 [p2, p3, p89, p89] rfl
private def p63347 := certify 63347 2 [p2, p19, p1667] rfl
private def p81001 := certify 81001 11 [p2, p2, p2, p3, p3, p3, p3, p5, p5, p5] rfl
private def p99367 := certify 99367 3 [p2, p3, p16561] rfl
private def p158633 := certify 158633 3 [p2, p2, p2, p79, p251] rfl
private def p423109 := certify 423109 2 [p2, p2, p3, p3, p7, p23, p73] rfl
private def p4377487 := certify 4377487 3 [p2, p3, p19, p19, p43, p47] rfl
private def p18111581 := certify 18111581 2 [p2, p2, p5, p23, p39373] rfl
private def p20687467 := certify 20687467 2 [p2, p3, p19, p19, p9551] rfl
private def p27930233 := certify 27930233 3 [p2, p2, p2, p11, p433, p733] rfl
private def p36223163 := certify 36223163 2 [p2, p18111581] rfl
private def p36976007 := certify 36976007 5 [p2, p389, p47527] rfl
private def p82416137 := certify 82416137 3 [p2, p2, p2, p11, p17, p89, p619] rfl
private def p82749869 := certify 82749869 2 [p2, p2, p20687467] rfl
private def p287632259 := certify 287632259 2 [p2, p3329, p43201] rfl
private def p333446567 := certify 333446567 5 [p2, p1051, p158633] rfl
private def p286770986291 := certify 286770986291 2 [p2, p5, p181, p4253, p37253] rfl
private def p1647016499287 := certify 1647016499287 3 [p2, p3, p3, p607, p1861, p81001] rfl
private def p6411346254967 := certify 6411346254967 5 [p2, p3, p17, p83, p173, p4377487] rfl
private def p11047379803673 := certify 11047379803673 3 [p2, p2, p2, p4801, p287632259] rfl
private def p229416789032801 := certify 229416789032801 3
    [p2, p2, p2, p2, p2, p5, p5, p286770986291] rfl
private def p731380711988598809 := certify 731380711988598809 3
    [p2, p2, p2, p32941, p99367, p27930233] rfl
private def p731380718069990161 := certify 731380718069990161 14
    [p2, p2, p2, p2, p3, p5, p36976007, p82416137] rfl
private def p731380718391106753 := certify 731380718391106753 10
    [p2, p2, p2, p2, p2, p2, p3, p3, p3, p3, p423109, p333446567] rfl
private def p731380723436569589 := certify 731380723436569589 2
    [p2, p2, p797, p229416789032801] rfl
private def p731380725653584681 := certify 731380725653584681 7
    [p2, p2, p2, p3, p3, p3, p5, p103, p4057, p25583, p63347] rfl
private def p731380726295817869 := certify 731380726295817869 2
    [p2, p2, p61, p36223163, p82749869] rfl
private def p731380732522367293 := certify 731380732522367293 5
    [p2, p2, p3, p3, p3, p613, p11047379803673] rfl
private def p731380734739382369 := certify 731380734739382369 3
    [p2, p2, p2, p2, p2, p13877, p1647016499287] rfl
private def p731380735381615493 := certify 731380735381615493 2
    [p2, p2, p19, p19, p79, p6411346254967] rfl

private def proofH : List Lucas.Prime :=
  [p731380711988598809,
   p731380718069990161,
   p731380725653584681,
   p731380723436569589,
   p731380732522367293]

private def proofL : List Lucas.Prime :=
  [p731380711988598809,
   p731380718069990161,
   p731380725653584681,
   p731380734739382369]

private def proofJ : List Lucas.Prime :=
  [p731380711988598809,
   p731380718391106753,
   p731380726295817869,
   p731380735381615493]
theorem to_J : Walk.Checked 40 855000001 855208013 F 3 viaJ J :=
  Walk.of_check 40 855000001 855208013 F J viaJ proofJ rfl

theorem to_L : Walk.Checked 40 855000001 855208013 F 3 viaL L :=
  Walk.of_check 40 855000001 855208013 F L viaL proofL rfl

theorem to_H : Walk.Checked 40 855000001 855208013 F 4 viaH H :=
  Walk.of_check 40 855000001 855208013 F H viaH proofH rfl

theorem to_J_small : Walk.Checked 40 855000001 855208011 F 3 viaJ J :=
  LastThree.narrow to_J (by decide +kernel)

theorem to_L_small : Walk.Checked 40 855000001 855208011 F 3 viaL L :=
  LastThree.narrow to_L (by decide +kernel)

theorem to_H_small : Walk.Checked 40 855000001 855208011 F 4 viaH H :=
  LastThree.narrow to_H (by decide +kernel)

variable {p q : Point} {i n : Nat} {xs ys : List Point} {R : Bound} {m K : Int}

private theorem grow (h : Ring (Oct GPrime) inner 855208013 p) :
    Ring (Oct GPrime) inner wide p :=
  ⟨h.1,h.2.1,Int.le_trans h.2.2 (by decide)⟩

private theorem extend (hit : Reached p) (walk : Walk.Checked 40 inner 855208013 p n xs q) :
    Reached q := by
  obtain ⟨_,x,first,path⟩ := hit
  exact ⟨grow walk.last,x,first,
    path.trans (walk.reach.mono fun _ _ e => ⟨grow e.1,grow e.2.1,e.2.2⟩)⟩

theorem back (hit : Reached J) : Reached F := by
  obtain ⟨_,x,first,path⟩ := hit
  have tail := to_J.reach.symm (edge_symm _ _)
  exact ⟨grow to_J.first,x,first,
    path.trans (tail.mono fun _ _ e => ⟨grow e.1,grow e.2.1,e.2.2⟩)⟩

theorem branches (fork : Reached F) : Reached J ∧ Reached L ∧ Reached H :=
  ⟨extend fork to_J,extend fork to_L,extend fork to_H⟩
/-! ## Three explicit finishes before dropping H -/

private theorem later {b : Int} (finish : Finish R q) (le : normSq q ≤ b) :
    Le R (sum b 40) := by
  have h := sum_mono (normSq_nonneg q) (by decide : (0:Int) ≤ 40) le (Int.le_refl 40)
  exact fun a d hd hi => finish a d hd (h a d hd hi)

private theorem earlier (far : Past (normSq q) R) (le : normSq p ≤ normSq q) :
    Past (normSq p) R := fun h => far (later (q := p) h le)

private theorem arrival_of_small (walk : Walk.Checked 40 inner 855208011 p n xs q)
    (start : Start p) (fits : Le (ratio 855208011 1) R) : Arrives R q := by
  have site {z : Point} (h : Ring (Oct GPrime) inner 855208011 z) : Site R z := by
    have ok : Le (root (normSq z)) (ratio 855208011 1) :=
      (inside_ratio (by decide) (by decide)).mpr (by simpa using h.2.2)
    exact ⟨⟨h.1.1,h.2.1,fun a b hb hi => ok a b hb (fits a b hb hi)⟩,h.1.2⟩
  exact ⟨site walk.last,p,site walk.first,start,
    walk.reach.mono fun _ _ e => ⟨site e.1,site e.2.1,e.2.2⟩⟩

theorem three_walks (toF : Walk.Checked 40 855000001 855208011 p i xs F)
    (toJ : Walk.Checked 40 855000001 855208011 p n ys J) (start : Start p)
    (fits : Le (ratio 855208011 1) R) (throughH : Finish R H) :
    Ends R J ∧ Ends R L ∧ Ends R H :=
  ⟨⟨arrival_of_small toJ start fits,later throughH (by decide)⟩,
    ⟨arrival_of_small (toF.append to_L_small) start fits,later throughH (by decide)⟩,
    ⟨arrival_of_small (toF.append to_H_small) start fits,throughH⟩⟩

private theorem integer_H : Finish (ratio 855208011 1) H :=
  (ratio_sum (by decide) (by decide) (by decide) (by decide)).mpr (by decide)

theorem three_at_integer (toF : Walk.Checked 40 855000001 855208011 p i xs F)
    (toJ : Walk.Checked 40 855000001 855208011 p n ys J) (start : Start p) :
    Ends (ratio 855208011 1) J ∧ Ends (ratio 855208011 1) L ∧ Ends (ratio 855208011 1) H :=
  three_walks toF toJ start (fun _ _ _ h => h) integer_H

theorem three_at_H_walks (toF : Walk.Checked 40 855000001 855208011 p i xs F)
    (toJ : Walk.Checked 40 855000001 855208011 p n ys J) (start : Start p) :
    Ends (sum (normSq H) 40) J ∧ Ends (sum (normSq H) 40) L ∧ Ends (sum (normSq H) 40) H :=
  three_walks toF toJ start integer_H (fun _ _ _ h => h)

/-! ## The masked scan -/

def Listed (z : Point) := z = J ∨ z = L

instance (z : Point) : Decidable (Listed z) := by
  unfold Listed
  infer_instance

def record (z : Point) := if Listed z then (0,0) else z

def Residual (m : Int) : Prop :=
  ∀ z, Arrived (Kept inner) 40 inner wide z → ¬ Listed z → normSq z ≤ m

theorem accumulator (hm : 0 ≤ m) :
    Residual m ↔ ∀ z, Arrived (Kept inner) 40 inner wide z → normSq (record z) ≤ m := by
  constructor
  · intro h z hz
    by_cases yes : Listed z
    · rw [record,if_pos yes,show normSq (0,0) = 0 by decide]
      exact hm
    · rw [record,if_neg yes]
      exact h z hz yes
  · intro h z hz no
    have le := h z hz
    rwa [record,if_neg no] at le

theorem retained (hit : Reached q) : Arrived (Kept inner) 40 inner wide q := by
  obtain ⟨last,x,start,walk⟩ := hit
  have keep := coverage (by decide : 1 ≤ inner) (R := wide)
  exact ⟨keep _ last,x,⟨keep _ start.1,start.2⟩,
    walk.mono fun a b e => ⟨keep a e.1,keep b e.2.1,e.2.2⟩⟩

theorem ordinary (bound : Residual m) (small : m ≤ normSq J) : Forty.Wide (normSq J) := by
  intro z hit
  by_cases listed : Listed z
  · rcases listed with rfl | rfl <;> decide
  · exact Int.le_trans (bound z hit listed) small

theorem unmasked (bound : Residual (normSq H)) : Forty.Wide (normSq J) :=
  ordinary bound (by decide)

theorem minimum_H (bound : Residual m) (fork : Reached F) : normSq H ≤ m :=
  bound H (retained (branches fork).2.2) (by decide)

theorem maxima (bound : Residual (normSq H)) (hit : Reached J) :
    (Arrived (Kept inner) 40 inner wide H ∧ ¬ Listed H) ∧
    Maximum (Kept inner) 40 inner wide (normSq J) :=
  ⟨⟨retained (branches (back hit)).2.2,by decide⟩,unmasked bound,.inr ⟨J,retained hit,rfl⟩⟩
/-! ## Real circles

The old outer boundary is more than one jump beyond J. With the
ordinary bound in hand we can follow a walk even when its proposed
outer radius exceeds the radius of the scan. In the other direction
all prefixes of a reached walk end no farther than J.
-/

theorem reached_of_site (bound : Forty.Wide (normSq J)) (hit : Arrives R q) : Reached q := by
  obtain ⟨_,x,first,start,path⟩ := hit
  induction path with
  | refl =>
    have small : normSq x ≤ wide^2 := by
      apply Int.le_of_not_gt
      intro high
      exact (by decide : ¬ SqrtSumLE (wide^2) (inner^2) 40)
        (SqrtSumLE.mono start (sq_nonneg _) (by decide) (Int.le_of_lt high)
          (Int.le_refl _) (Int.le_refl _))
    have site : Ring (Oct GPrime) inner wide x :=
      ⟨⟨first.1.1,first.2⟩,first.1.2.1,small⟩
    exact ⟨site,x,⟨site,start⟩,.refl⟩
  | @step u v _ e ih =>
    have old := ih e.1
    have safe : ¬ SqrtSumLE (wide^2) (normSq u) 40 := by
      intro h
      exact (by decide : ¬ SqrtSumLE (wide^2) (normSq J) 40)
        (h.mono (normSq_nonneg _) (by decide) (Int.le_refl _)
          (bound _ (retained old)) (Int.le_refl _))
    have next := e.2.1
    have ok : Ring (Oct GPrime) inner wide v :=
      ⟨⟨next.1.1,next.2⟩,next.1.2.1,Int.le_of_lt (landing_before_outer safe e.2.2.2)⟩
    obtain ⟨prior,y,mark,walk⟩ := old
    exact ⟨ok,y,mark,walk.step ⟨prior,ok,e.2.2⟩⟩

theorem arrives (bound : Forty.Wide (normSq J)) (fits : Le (root (normSq J)) R)
    (hit : Reached q) : Arrives R q := by
  obtain ⟨_,x,hx,path⟩ := hit
  have site {z : Point} (h : Ring (Oct GPrime) inner wide z)
      (walk : Reach (Edge (Ring (Oct GPrime) inner wide) 40) x z) : Site R z := by
    have le := bound z (retained ⟨h,x,hx,walk⟩)
    have small := (root_iff (normSq_nonneg J)).mpr le
    exact ⟨⟨h.1.1,h.2.1,fun a b hb hi => small a b hb (fits a b hb hi)⟩,h.1.2⟩
  induction path with
  | refl => exact ⟨site hx.1 .refl,x,site hx.1 .refl,hx.2,.refl⟩
  | step route e ih =>
    have b := site e.2.1 (route.step e)
    obtain ⟨a,p,first,start,walk⟩ := ih e.1
    exact ⟨b,p,first,start,walk.step ⟨a,b,e.2.2⟩⟩

private theorem contains_J (up : Upward R) (past : Past m R) (high : normSq H ≤ m) :
    Le (root (normSq J)) R := by
  have close : SqrtSumLE (normSq J) (normSq H) 40 := by decide
  have fit := (root_sum (normSq_nonneg J) (Int.le_trans (normSq_nonneg H) high)
    (by decide : (0:Int) ≤ 40)).mpr
    (close.mono (normSq_nonneg H) (by decide) (Int.le_refl _) high (Int.le_refl _))
  intro a b hb hi
  apply fit a b hb
  apply Classical.byContradiction
  intro bad
  apply past
  intro c d hd large
  exact up a b c d hb hd hi (Int.le_of_not_gt fun gt =>
    bad (sum_upward _ _ c d a b hd hb large (Int.le_of_lt gt)))

theorem three_at_H (bound : Forty.Wide (normSq J)) (hit : Reached J) (fork : Reached F) :
    Ends (sum (normSq H) 40) J ∧ Ends (sum (normSq H) 40) L ∧ Ends (sum (normSq H) 40) H := by
  have fits : Le (root (normSq J)) (sum (normSq H) 40) :=
    (root_sum (by decide) (by decide) (by decide)).mpr (by decide)
  have yes : Finish (sum (normSq H) 40) H := fun _ _ _ h => h
  exact ⟨⟨arrives bound fits hit,later yes (by decide)⟩,
    ⟨arrives bound fits (branches fork).2.1,later yes (by decide)⟩,
    ⟨arrives bound fits (branches fork).2.2,yes⟩⟩

/-- Once an unlisted site cannot make the last jump, the two possible
    finishes are governed just by their distances to the circle. -/
theorem endpoint_rule (bound : Residual m) (hit : Reached J) (fork : Reached F)
    (small : m ≤ normSq J) (up : Upward R) (past : Past m R) :
    Ends R q ↔ (q = J ∨ q = L) ∧ Finish R q := by
  have cap := ordinary bound small
  constructor
  · rintro ⟨arrive,finish⟩
    have old := retained (reached_of_site cap arrive)
    refine ⟨?_,finish⟩
    apply Classical.byContradiction
    intro other
    exact past (later finish (bound q old other))
  · rintro ⟨listed,finish⟩
    have fits := contains_J up past (minimum_H bound fork)
    refine ⟨arrives cap fits ?_,finish⟩
    rcases listed with rfl | rfl
    · exact hit
    · exact (branches fork).2.1

theorem two (bound : Residual (normSq H)) (hit : Reached J)
    (up : Upward R) (afterH : Past (normSq H) R) (throughL : Finish R L) :
    Ends R q ↔ q = J ∨ q = L := by
  rw [endpoint_rule bound hit (back hit) (by decide) up afterH]
  refine ⟨And.left,fun h => ⟨h,later throughL ?_⟩⟩
  rcases h with rfl | rfl <;> decide

theorem one (bound : Residual (normSq H)) (hit : Reached J)
    (up : Upward R) (afterL : Past (normSq L) R) (throughJ : Finish R J) :
    Ends R q ↔ q = J := by
  rw [endpoint_rule bound hit (back hit) (by decide) up (earlier afterL (by decide))]
  constructor
  · rintro ⟨h,finish⟩
    exact h.resolve_right (by rintro rfl; exact afterL finish)
  · rintro rfl
    exact ⟨.inl rfl,throughJ⟩

theorem no_finish (bound : Forty.Wide (normSq J)) (afterJ : Past (normSq J) R) :
    ¬ Ends R q := by
  intro h
  exact afterJ (later h.2 (bound q (retained (reached_of_site bound h.1))))

private theorem separate {a : Int} (lo : Fits (normSq p) 40 a 10)
    (hi : ¬ Fits (normSq q) 40 a 10) : Past (normSq p) (sum (normSq q) 40) := by
  intro opposite
  have yes := (sum_iff (normSq_nonneg p) (by decide) (by decide)).mpr lo
  exact hi ((sum_iff (normSq_nonneg q) (by decide) (by decide)).mp
    (opposite _ _ (by decide) yes))

theorem ordered : Past (normSq H) (sum (normSq L) 40) ∧ Past (normSq L) (sum (normSq J) 40) :=
  ⟨separate (a := 8552080120) (by decide) (by decide),
    separate (a := 8552080132) (by decide) (by decide)⟩

theorem closed_endpoints (bound : Residual (normSq H)) (hit : Reached J) (z : Point) :
    (Ends (sum (normSq L) 40) z ↔ z = J ∨ z = L) ∧ (Ends (sum (normSq J) 40) z ↔ z = J) :=
  ⟨two bound hit (sum_upward _ _) ordered.1 (fun _ _ _ h => h),
    one bound hit (sum_upward _ _) ordered.2 (fun _ _ _ h => h)⟩
/-! ## Integer widths -/

/-- It suffices that the measured residual bound misses the outer
    collar for the first of the two widths. -/
theorem integer_of_bound (bound : Residual m) (hit : Reached J) (fork : Reached F)
    (miss : ¬ SqrtSumLE (855208012^2) m 40) {w : Nat} (high : 208010 < w) :
    Ends (ratio (inner+(w:Int)) 1) q ↔ (q = J ∨ q = L) ∧ w ≤ 208012 := by
  have small : m ≤ normSq J := by
    apply Int.le_of_not_gt
    intro gt
    have yes : SqrtSumLE (855208012^2) (normSq J) 40 := by decide
    exact miss (yes.mono (normSq_nonneg _) (by decide)
      (Int.le_refl _) (Int.le_of_lt gt) (Int.le_refl _))
  have hm := Int.le_trans (normSq_nonneg H) (minimum_H bound fork)
  have up := (integer_gap (K := 40) (r := inner) (W := inner+(w:Int))
    (by decide) (by decide) (by omega)).1
  have past : Past m (ratio (inner+(w:Int)) 1) := by
    intro h
    have lo : 855208012 ≤ inner+(w:Int) := by unfold inner; omega
    rw [ratio_sum (by omega) (by decide) hm (by decide),show (1:Int)^2 = 1 by decide,
      Int.one_mul,Int.one_mul] at h
    exact miss (h.mono hm (by decide) (sq_mono (by decide) lo) (Int.le_refl _) (Int.le_refl _))
  rw [endpoint_rule bound hit fork small up past,Finish,integer_finish (normSq_nonneg q)]
  have last (listed : q = J ∨ q = L) : lastWidth (normSq q) = 208012 := by
    rcases listed with rfl | rfl
    · exact last_J
    · exact last_L
  constructor <;> rintro ⟨h,le⟩ <;> exact ⟨h,by have := last h; omega⟩

theorem integer (bound : Residual (normSq H)) (hit : Reached J) (fork : Reached F)
    {w : Nat} (high : 208010 < w) :
    Ends (ratio (inner+(w:Int)) 1) q ↔ (q = J ∨ q = L) ∧ w ≤ 208012 :=
  integer_of_bound bound hit fork (by decide) high

/-- Count endpoints in the full plane up to signs and order of coordinates. -/
theorem classes (bound : Residual (normSq H)) (hit : Reached J)
    {w : Nat} (high : 208010 < w) :
    (∃ z, LastThree.FullEnd (ratio (inner+(w:Int)) 1) z ∧ fold z = q) ↔
      (q = J ∨ q = L) ∧ w ≤ 208012 :=
  LastThree.orbit.symm.trans (integer bound hit (back hit) high)

/-! ## After moving the inner circle to 855000000

At the new outer radius, L is beyond the reach of the collar even
for K = 49. J alone can finish, starting at K = 48.
-/

theorem shifted_upper (bound : Residual (normSq H)) (hk : MovingCollar.Range K)
    (last : MovingCollar.End K base far q) : q = J ∧ 48 ≤ K := by
  have high : normSq L < normSq q := by
    apply Int.lt_of_not_ge
    intro le
    exact (by decide : ¬ SqrtSumLE (far^2) (normSq L) 49)
      (last.2.mono (normSq_nonneg _) (Int.le_trans (by decide) hk.1)
        (Int.le_refl _) le hk.2)
  have cap : Upper (Oct GPrime) 40 inner wide (normSq J) :=
    fun z h => unmasked bound z (retained h)
  have room : CollarTransfer.Room (normSq J) := ⟨by decide,by decide⟩
  have old := (CollarTransfer.transfer (fun _ h => h.1) cap room
    ⟨by decide,by decide⟩ hk last.1).resolve_left
      (Int.not_lt.mpr (Int.le_trans (by decide) (Int.le_of_lt high)))
  have listed : Listed q := by
    apply Classical.byContradiction
    intro other
    exact Int.not_le.mpr high (Int.le_trans (bound _ (retained old) other) (by decide))
  rcases listed with rfl | rfl
  · exact ⟨rfl,(contact (Int.le_trans (by decide) hk.1)).mp last.2⟩
  · exact False.elim (Int.lt_irrefl _ high)

theorem shifted (bound : Residual (normSq H)) (route : Route p n xs)
    (mark : SqrtSumLE (normSq p) (base^2) 40) (hk : MovingCollar.Range K) :
    MovingCollar.End K base far q ↔ q = J ∧ 48 ≤ K := by
  constructor
  · exact shifted_upper bound hk
  · rintro ⟨rfl,yes⟩
    have path := CollarTransfer.moved route (r := base) (R := far)
      ⟨by decide,by decide⟩ hk (by decide)
    have start := mark.mono (sq_nonneg _) (by decide) (Int.le_refl _) (Int.le_refl _) hk.1
    exact ⟨⟨path.last,p,⟨path.first,start⟩,path.reach⟩,
      (contact (Int.le_trans (by decide) hk.1)).mpr yes⟩

theorem shifted_classes (bound : Residual (normSq H)) (route : Route p n xs)
    (mark : SqrtSumLE (normSq p) (base^2) 40) (hk : MovingCollar.Range K) :
    (∃ z, Arrived GPrime K base far z ∧ SqrtSumLE (far^2) (normSq z) K ∧ fold z = q) ↔
      q = J ∧ 48 ≤ K :=
  MovingCollar.orbit.symm.trans (shifted bound route mark hk)

end TileOp.PeakPair
