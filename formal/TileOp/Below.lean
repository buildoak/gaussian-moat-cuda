import TileOp.Curve
import TileOp.RimRadius

/-!
# The first two places to start

Use a different exclusion argument from the sweep in FromRim.
Every walk that makes it to the outer collar stays on the outside of
Tinsman's region. In a tiny part of that outside, set two primes aside
and close all the others under jumps. The closure may extend well
outside that part. It must stay short of the rim. Neither the curve
nor the closure is assumed to be a connected component.

The separation and coverage facts are hypotheses. See the two
calculations in verification/compare-curves. A question about one
prime in the list is settled at the end of this file without them.
-/

namespace TileOp.Below
open Radial Overgraph FromRim FromRim.Wide

set_option Elab.async false

def second : Point := (39436265,53289076)

theorem next :
    distSq start second = 10 ∧ normSq second = 4394944618084001 ∧
    normSq start < 66294378^2 ∧ 66294378^2 < normSq second ∧
    normSq second < 66294379^2 := by decide

variable {I F keep : Point → Prop} {gaps : Curve.Intervals} {d : Int → Int}
  {p q : Point} {t : Int} {js : Nat} {xs : List Point}

abbrev Region (I : Point → Prop) (gaps : Curve.Intervals) (d : Int → Int)
    (keep : Point → Prop) :=
  Curve.Report 36 (normSq FromOne.tip36) I gaps d keep

structure Extra (I F : Point → Prop) : Prop where
  cover : ∀ z, Oct GPrime z → ¬I z → normSq z ≤ 66294379^2 →
    z ≠ start → z ≠ second → F z
  closed : ∀ u v, F u → Edge (Oct GPrime) 36 u v → F v
  short : ∀ z, F z → normSq z < 66869528^2

/-- Every prime that can get out to the rim must be outside
    the line, even if its route leaves the disk. -/
theorem outside (region : Region I gaps d keep) (hit : Reaches 36 66869534 p) :
    ¬I (fold p) := by
  obtain ⟨hp,q,hi,path⟩ := hit
  have route := FromRim.folded path
  have high := (outer36 (by decide)).mp hi
  rw [← normSq_fold q] at high
  intro first
  have trapped : I (fold q) ∧ Oct GPrime (fold q) := by
    generalize fold q = z at route ⊢
    induction route with
    | refl => exact ⟨first,(gprime_fold p).mpr hp,fold_octant p⟩
    | step _ edge ih => exact ⟨Curve.stays region ih.1 edge,edge.2.1⟩
  have short : normSq FromOne.tip36 < (66869534 - (6:Int))^2 := by decide
  exact region.tails (fold q) trapped.1 trapped.2.2.1 trapped.2.2.2
    (Int.lt_of_lt_of_le short high) trapped.2.1

/-- This time start in the little set, possibly very close to its
    edge. The only fact needed about the set is closure under jumps
    and a bound on all its points. -/
theorem away (extra : Extra I F) (hit : Reaches 36 66869534 p) :
    ¬F (fold p) := by
  obtain ⟨_,q,hi,path⟩ := hit
  have route := FromRim.folded path
  intro first
  have trapped : F (fold q) := by
    generalize fold q = z at route ⊢
    induction route with
    | refl => exact first
    | step _ edge ih => exact extra.closed _ _ ih edge
  have high := (outer36 (by decide)).mp hi
  rw [← normSq_fold q] at high
  exact Int.not_le.mpr (extra.short _ trapped) high

theorem two (region : Region I gaps d keep) (extra : Extra I F)
    (hit : Reaches 36 66869534 p) (near : normSq p ≤ 66294379^2) :
    fold p = start ∨ fold p = second := by
  by_cases a : fold p = start
  · exact .inl a
  by_cases b : fold p = second
  · exact .inr b
  have here : Oct GPrime (fold p) := ⟨(gprime_fold p).mpr hit.1,fold_octant _⟩
  exact False.elim (away extra hit (extra.cover (fold p) here (outside region hit)
    (by rwa [normSq_fold]) a b))

theorem least (region : Region I gaps d keep) (extra : Extra I F)
    (z : Point) (hit : Reaches 36 66869534 z) : normSq start ≤ normSq z := by
  have le := Int.le_trans (Int.le_of_lt next.2.2.1) (Int.le_of_lt next.2.2.2.1)
  by_cases near : normSq z ≤ normSq second
  · rw [← normSq_fold z]
    rcases two region extra hit (Int.le_trans near (Int.le_of_lt next.2.2.2.2)) with a | b
    · rw [a]
      exact Int.le_refl _
    · rw [b]
      exact le
  exact Int.le_trans le (by omega)

theorem widths {T : Radius.Bound} (up : Radius.Upward T)
    (region : Region I gaps d keep) (extra : Extra I F) (walk : Route js xs) :
    RingCrossing T 66869534 ↔
      Radius.Le (cutoff 4394944488044573) T ∧ Radius.Le T (Radius.root 4471534577377121) :=
  Wide.interval up (least region extra) walk

/-- Possible first prime of a crossing of the annulus. -/
def Begins (t : Int) (p : Point) :=
  Inner GPrime 36 t 66869534 p ∧
  ∃ q, Outer GPrime 36 t 66869534 q ∧ Reach (Edge (Ring GPrime t 66869534) 36) p q

theorem forced (region : Region I gaps d keep) (extra : Extra I F)
    (walk : Begins 66294372 p) : fold p = start := by
  obtain ⟨a,q,b,path⟩ := walk
  have high := (inner36 (by decide)).mp a.2
  have hit : Reaches 36 66869534 p :=
    ⟨a.1.1,q,b.2,path.mono (fun _ _ e => ⟨e.1.1,e.2.1.1,e.2.2⟩)⟩
  have small := Int.lt_of_le_of_lt high next.2.2.2.1
  exact (two region extra hit
    (Int.le_trans (Int.le_of_lt small) (Int.le_of_lt next.2.2.2.2))).resolve_right (fun eq =>
    Int.ne_of_lt small ((normSq_fold p).symm.trans (congrArg normSq eq)))

/-- Require the stronger pointwise bound checked by inlet.py.
    This allows us to move the inner circle by one unit without
    losing an intermediate landing. -/
private theorem move (lo : 0 ≤ t) (hi : t ≤ 66294377)
    (walk : Walk.Checked 36 66294377 66869534 p js xs finish)
    (first : normSq p ≤ (t+6)^2) : Begins t p := by
  have includeSite : ∀ z, Ring (Oct GPrime) 66294377 66869534 z → Ring GPrime t 66869534 z :=
    fun _ h => ⟨h.1.1,Int.le_trans (sq_mono lo hi) h.2.1,h.2.2⟩
  exact ⟨⟨includeSite _ walk.first,(inner36 lo).mpr first⟩,
    finish,⟨includeSite _ walk.last,(outer36 (by decide)).mpr (by decide)⟩,
    walk.reach.mono (fun _ _ e => ⟨includeSite _ e.1,includeSite _ e.2.1,e.2.2⟩)⟩

theorem one_more (walk : Walk.Checked 36 66294377 66869534
    start (js+1) (second :: xs) finish) :
    Begins 66294372 start ∧ ¬ Begins 66294372 second ∧
    Begins 66294373 start ∧ Begins 66294373 second := by
  refine ⟨move (by decide) (by decide) walk (by decide),
    fun h => Int.not_le.mpr next.2.2.2.1 ((inner36 (by decide)).mp h.1.2),
    move (by decide) (by decide) walk (by decide),?_⟩
  cases walk with
  | jump _ tail => exact move (by decide) (by decide) tail (by decide)

/-- Count a starting prime only once up to signs and exchanging axes. -/
def Choice (t : Int) (z : Point) := ∃ p, Begins t p ∧ fold p = z

private theorem hand (a : Begins t p) : Reaches 36 66869534 p := by
  obtain ⟨first,q,last,path⟩ := a
  exact ⟨first.1.1,q,last.2,path.mono (fun _ _ e => ⟨e.1.1,e.2.1.1,e.2.2⟩)⟩

/-- The complete answer at three consecutive integer widths. -/
theorem three (region : Region I gaps d keep) (extra : Extra I F)
    (walk : Walk.Checked 36 66294377 66869534 start (js+1) (second :: xs) finish) :
    (∀ z, ¬ Choice 66294371 z) ∧
    (∀ z, Choice 66294372 z ↔ z = start) ∧
    (∀ z, Choice 66294373 z ↔ z = start ∨ z = second) ∧ start ≠ second := by
  obtain ⟨one,_,a,b⟩ := one_more walk
  refine ⟨?_,?_,?_,by decide⟩
  · rintro _ ⟨z,h,_⟩
    have le := Int.le_trans (least region extra _ (hand h)) ((inner36 (by decide)).mp h.1.2)
    exact (by decide : ¬ normSq start ≤ (66294371 + (6:Int))^2) le
  · intro z
    constructor
    · rintro ⟨p,hit,rfl⟩
      exact forced region extra hit
    · rintro rfl
      exact ⟨_,one,by decide⟩
  · intro z
    constructor
    · rintro ⟨p,hit,rfl⟩
      exact two region extra (hand hit) ((inner36 (by decide)).mp hit.1.2)
    · rintro (rfl | rfl)
      · exact ⟨_,a,by decide⟩
      · exact ⟨_,b,by decide⟩

/-! ## The first prime we meet on the outside

All the arithmetic below, including the obstruction to jumping
anywhere from this point in the plane, is independent of the curve.
Its location relative to the curve comes from the computations.
-/

open Lucas

set_option maxRecDepth 4096

def lone : Point := (39409447,53308602)

private theorem p2 : IsPrime 2 := check_sound 2 1 [] rfl
private theorem p3 : IsPrime 3 := check_sound 3 2 [⟨2, p2⟩] rfl
private theorem p5 : IsPrime 5 := check_sound 5 2 [⟨2, p2⟩, ⟨2, p2⟩] rfl
private theorem p11 : IsPrime 11 := check_sound 11 2 [⟨2, p2⟩, ⟨5, p5⟩] rfl
private theorem p23 : IsPrime 23 := check_sound 23 5 [⟨2, p2⟩, ⟨11, p11⟩] rfl
private theorem p6211 : IsPrime 6211 := check_sound 6211 2 [⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨5, p5⟩,
     ⟨23, p23⟩] rfl
private theorem p285707 : IsPrime 285707 := check_sound 285707 2 [⟨2, p2⟩, ⟨23, p23⟩, ⟨6211, p6211⟩] rfl
private theorem p19 : IsPrime 19 := check_sound 19 2 [⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩] rfl
private theorem p41 : IsPrime 41 := check_sound 41 6 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨5, p5⟩] rfl
private theorem p241 : IsPrime 241 := check_sound 241 7 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨5, p5⟩] rfl
private theorem p7 : IsPrime 7 := check_sound 7 3 [⟨2, p2⟩, ⟨3, p3⟩] rfl
private theorem p71 : IsPrime 71 := check_sound 71 7 [⟨2, p2⟩, ⟨5, p5⟩, ⟨7, p7⟩] rfl
private theorem p569 : IsPrime 569 := check_sound 569 3 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨71, p71⟩] rfl
private theorem p1281881893 : IsPrime 1281881893 := check_sound 1281881893 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨19, p19⟩,
     ⟨41, p41⟩,
     ⟨241, p241⟩,
     ⟨569, p569⟩] rfl
private theorem p4394911560040213 : IsPrime 4394911560040213 := check_sound 4394911560040213 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨285707, p285707⟩,
     ⟨1281881893, p1281881893⟩] rfl
private theorem p83 : IsPrime 83 := check_sound 83 2 [⟨2, p2⟩, ⟨41, p41⟩] rfl
private theorem p101 : IsPrime 101 := check_sound 101 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨5, p5⟩,
     ⟨5, p5⟩] rfl
private theorem p607 : IsPrime 607 := check_sound 607 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨101, p101⟩] rfl
private theorem p61 : IsPrime 61 := check_sound 61 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨5, p5⟩] rfl
private theorem p27329 : IsPrime 27329 := check_sound 27329 3 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨7, p7⟩,
     ⟨61, p61⟩] rfl
private theorem p57828218659 : IsPrime 57828218659 := check_sound 57828218659 2 [⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨7, p7⟩,
     ⟨83, p83⟩,
     ⟨607, p607⟩,
     ⟨27329, p27329⟩] rfl
private theorem p4394944618084001 : IsPrime 4394944618084001 := check_sound 4394944618084001 3 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨5, p5⟩,
     ⟨5, p5⟩,
     ⟨5, p5⟩,
     ⟨19, p19⟩,
     ⟨57828218659, p57828218659⟩] rfl

theorem primes : GPrime lone ∧ GPrime second :=
  ⟨.inl ⟨by decide,by decide,p4394911560040213⟩,
   .inl ⟨by decide,by decide,p4394944618084001⟩⟩

theorem order :
    normSq lone = 4394911560040213 ∧
    normSq lone < normSq start ∧
    66294129^2 < normSq lone ∧ normSq lone < 66294130^2 := by decide

private def step (i j : Fin 13) : Point :=
  (lone.1 + i.val - 6,lone.2 + j.val - 6)

/-- Zero outside the disk and at its centre. -/
private def divisor (i j : Fin 13) : Nat :=
  ([
    0,0,0,0,0,0,5,0,0,0,0,0,0,
    0,0,0,5,2,5,2,29,2,41,0,0,0,
    0,0,17,2,449,2,3,2,5,2,5,0,0,
    0,5,2,13,2,269,2,5,2,467081,2,5,0,
    0,2,203249,2,5,2,3565841,2,13,2,541,2,0,
    0,5,2,3,2,157,2,5,2,3,2,5,0,
    5,2,7,2,113,2,0,2,5,2,5,2,881,
    0,569,2,5,2,5,2,719713,2,17,2,673,0,
    0,2,5,2,397,2,3,2,53,2,29,2,0,
    0,29221,2,193,2,29,2,13,2,5,2,6053,0,
    0,0,5,2,17,2,5,2,13,2,41,0,0,
    0,0,0,3,2,5,2,37,2,3,0,0,0,
    0,0,0,0,0,0,36804661,0,0,0,0,0,0
  ] : List Nat)[13*i.val + j.val]?.getD 0

set_option maxHeartbeats 2400000 in
theorem isolated (jump : Edge GPrime 36 lone q) : False := by
  have table : ∀ i j : Fin 13, step i j ≠ lone → distSq lone (step i j) ≤ 36 →
        1 < divisor i j ∧ divisor i j < (normSq (step i j)).toNat ∧
        divisor i j ∣ (normSq (step i j)).toNat := by decide +kernel
  obtain ⟨_,h,ne,d⟩ := jump
  obtain ⟨x,y⟩ := bounds_of_distSq (C:=6) (by decide) (by decide) d
  let i : Fin 13 := ⟨(q.1-lone.1+6).toNat,by omega⟩
  let j : Fin 13 := ⟨(q.2-lone.2+6).toNat,by omega⟩
  have eq : step i j = q := by apply Prod.ext <;> dsimp [step,i,j] <;> omega
  specialize table i j
  rw [eq] at table
  obtain ⟨a,b,c⟩ := table (Ne.symm ne) d
  have large : 10 < lone.1 ∧ 10 < lone.2 := by decide
  rcases h with ⟨_,_,prime⟩ | ⟨axis,_⟩ | ⟨axis,_⟩
  · have := prime.2 _ c
    omega
  · omega
  · omega

theorem still (path : Reach (Edge GPrime 36) lone p) : p = lone := by
  induction path with
  | refl => rfl
  | step _ edge ih =>
    rw [ih] at edge
    exact False.elim (isolated edge)

theorem nowhere : ¬ Reaches 36 66869534 lone := by
  rintro ⟨_,p,high,path⟩
  rw [still path] at high
  exact (by decide : ¬ SqrtSumLE (66869534^2) (normSq lone) 36) high

end TileOp.Below
