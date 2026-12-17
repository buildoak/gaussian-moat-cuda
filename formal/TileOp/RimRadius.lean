import TileOp.FromRim
import TileOp.Radii

/-!
# Moving just the inner circle, by as little as we like

T a b means that a/b is an upper bound on the inner radius, for b > 0.
Thus Le T (root n) means that a site of squared norm n lies on
or outside this circle. Le (cutoff n) T means that the same site
is no more than six units farther out. Both tests include equality.

As in Overgraph.Radius, we prove the statement for every upward
closed set of rational upper bounds. A real radius gives such a set.
-/

namespace TileOp.FromRim
open Radial Overgraph
open Overgraph.Radius

set_option Elab.async false

variable {T : Bound} {p q x y : Point} {n m r R t : Int}
variable {js : Nat} {xs : List Point}

def cutoff (n : Int) : Bound := fun a b => root n (a + 6*b) b

def Site (T : Bound) (R : Int) (z : Point) :=
  GPrime z ∧ Le T (root (normSq z)) ∧ normSq z ≤ R^2

def RingCrossing (T : Bound) (R : Int) :=
  Crossing (Edge (Site T R) 36)
    (fun z => Site T R z ∧ Le (cutoff (normSq z)) T)
    (fun z => Site T R z ∧ (R-6)^2 ≤ normSq z)

private theorem below (up : Upward T) (low : ¬ Le T (root n)) :
    Le (root n) T := by
  intro a b hb here
  apply Classical.byContradiction
  intro missing
  apply low
  rintro c d hd ⟨hc,big⟩
  by_cases order : a*d ≤ c*b
  · exact up a b c d hb hd here order
  · exfalso
    apply missing
    have lo := Int.mul_nonneg hc (Int.le_of_lt hb)
    have ha := Int.le_of_mul_le_mul_right (show 0*d ≤ a*d by rw [Int.zero_mul]; omega) hd
    refine ⟨ha,?_⟩
    apply Int.le_of_mul_le_mul_left _ (Int.mul_pos hd hd)
    calc
      _ = b^2 * (d^2*n) := by grind
      _ ≤ b^2 * c^2 := Int.mul_le_mul_of_nonneg_left big (sq_nonneg _)
      _ = (c*b)^2 := by grind
      _ ≤ (a*d)^2 := sq_mono lo (by omega)
      _ = _ := by grind

/-- On returning from below T the next landing belongs to the new
    inner collar if it is at or above T. -/
private theorem comeback (up : Upward T) (low : ¬ Le T (root (normSq p)))
    (jump : distSq p q ≤ 36) : Le (cutoff (normSq q)) T := by
  intro a b hb h
  obtain ⟨ha,high⟩ := below up low a b hb h
  have bound : b^2 * distSq p q ≤ (6*b)^2 := by
    rw [show (6*b)^2 = b^2 * 36 by grind]
    exact Int.mul_le_mul_of_nonneg_left jump (sq_nonneg _)
  exact ⟨by omega, (sqrtSumLE_iff_cuts (normSq_nonneg p) (distSq_nonneg p q)).mp
    (triangle p q) b a (6*b) hb ha (by omega) high bound⟩

/-- Retain the suffix following the last visit below the inner radius.
    The walk may dip below it any number of times. -/
private theorem suffix (up : Upward T)
    (start : Le (cutoff (normSq p)) T)
    (route : Reach (Edge (Ring (Oct GPrime) t R) 36) p q)
    (finish : Site T R q) :
    ∃ z, (Site T R z ∧ Le (cutoff (normSq z)) T) ∧ Reach (Edge (Site T R) 36) z q := by
  induction route with
  | refl => exact ⟨_,⟨finish,start⟩,.refl⟩
  | @step u v _ edge ih =>
    by_cases inRing : Le T (root (normSq u))
    · have site : Site T R u := ⟨edge.1.1.1,inRing,edge.1.2.2⟩
      obtain ⟨z,began,path⟩ := ih site
      exact ⟨z,began,path.step ⟨site,finish,edge.2.2⟩⟩
    · exact ⟨_,⟨finish,comeback up inRing edge.2.2.2⟩,.refl⟩

/-- Every crossing must start on a prime which can reach the rim.
    Conversely one path from such a nearest prime suffices. -/
theorem sharp (up : Upward T) (big : 6 ≤ R) (room : T (R-6) 1)
    (bound : ∀ z, Reaches 36 R z → normSq p ≤ normSq z)
    (walk : Walk.Checked 36 t R p js xs q) (finish : (R-6)^2 ≤ normSq q) :
    RingCrossing T R ↔ Le (cutoff (normSq p)) T := by
  constructor
  · rintro ⟨u,v,⟨here,first⟩,⟨_,high⟩,path⟩
    have reaches : Reaches 36 R u :=
      ⟨here.1,v,(outer36 big).mpr high,path.mono (fun _ _ e => ⟨e.1.1,e.2.1.1,e.2.2⟩)⟩
    intro a b hb h
    exact (root_iff (normSq_nonneg u)).mpr (bound _ reaches) _ _ hb (first a b hb h)
  · intro start
    have last : Le T (root (normSq q)) := by
      rintro a b hb ⟨ha,above⟩
      apply up (R-6) 1 a b (by decide) hb room
      apply Int.le_of_not_gt
      intro gt
      have fail := sq_strict ha (show a < (R-6)*b by omega)
      rw [show ((R-6)*b)^2 = b^2*(R-6)^2 by grind] at fail
      exact Int.not_le.mpr fail <| Int.le_trans
        (Int.mul_le_mul_of_nonneg_left finish (sq_nonneg b)) above
    have site : Site T R q := ⟨walk.last.1.1,last,walk.last.2.2⟩
    obtain ⟨z,began,path⟩ := suffix up start walk.reach site
    exact ⟨z,q,began,⟨site,finish⟩,path⟩

theorem ratio_test {a b : Int} (ha : 0 ≤ a) (hb : 0 < b) :
    Le (cutoff n) (ratio a b) ↔ b^2*n ≤ (a+6*b)^2 := by
  constructor
  · intro hit
    exact (hit a b hb (by unfold ratio; grind)).2
  · intro bound c d hd cmp
    apply (inside_ratio (n:=n) (by omega : 0 ≤ a+6*b) hb).mpr bound _ _ hd
    change (a+6*b)*d ≤ b*(c+6*d)
    change a*d ≤ b*c at cmp
    grind

theorem cutoff_up (n : Int) : Upward (cutoff n) := by
  intro a b c d hb hd h order
  change root n (a+6*b) b at h
  apply (inside_ratio (n:=n) h.1 hb).mpr h.2 _ _ hd
  change (a+6*b)*d ≤ b*(c+6*d)
  grind

/-! ## One crossing to a fixed outer circle -/

namespace Wide
open Lucas

set_option maxRecDepth 4096

def start : Point := (39436262,53289077)
def finish : Point := (40043789,53553980)
def edgePrime : Point := (45349664,49142065)
def Result := Lower (Kept 66269534) 36 66269534 66869534 4394944488044573
def Route (js : Nat) (xs : List Point) :=
  Walk.Checked 36 66294372 66869534 start js xs finish

private theorem p2 : IsPrime 2 := check_sound 2 1 [] rfl
private theorem p3 : IsPrime 3 := check_sound 3 2 [⟨2, p2⟩] rfl
private theorem p7 : IsPrime 7 := check_sound 7 3 [⟨2, p2⟩, ⟨3, p3⟩] rfl
private theorem p5 : IsPrime 5 := check_sound 5 2 [⟨2, p2⟩, ⟨2, p2⟩] rfl
private theorem p11 : IsPrime 11 := check_sound 11 2 [⟨2, p2⟩, ⟨5, p5⟩] rfl
private theorem p23 : IsPrime 23 := check_sound 23 5 [⟨2, p2⟩, ⟨11, p11⟩] rfl
private theorem p47 : IsPrime 47 := check_sound 47 5 [⟨2, p2⟩, ⟨23, p23⟩] rfl
private theorem p941 : IsPrime 941 := check_sound 941 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨5, p5⟩,
     ⟨47, p47⟩] rfl
private theorem p13 : IsPrime 13 := check_sound 13 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨3, p3⟩] rfl
private theorem p53 : IsPrime 53 := check_sound 53 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨13, p13⟩] rfl
private theorem p1697 : IsPrime 1697 := check_sound 1697 3 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨53, p53⟩] rfl
private theorem p13577 : IsPrime 13577 := check_sound 13577 3 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨1697, p1697⟩] rfl
private theorem p17 : IsPrime 17 := check_sound 17 3 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩] rfl
private theorem p613 : IsPrime 613 := check_sound 613 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨17, p17⟩] rfl
private theorem p911 : IsPrime 911 := check_sound 911 17 [⟨2, p2⟩,
     ⟨5, p5⟩,
     ⟨7, p7⟩,
     ⟨13, p13⟩] rfl
private theorem p1116887 : IsPrime 1116887 := check_sound 1116887 5 [⟨2, p2⟩, ⟨613, p613⟩, ⟨911, p911⟩] rfl
private theorem p4394944488044573 : IsPrime 4394944488044573 := check_sound 4394944488044573 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨7, p7⟩,
     ⟨11, p11⟩,
     ⟨941, p941⟩,
     ⟨13577, p13577⟩,
     ⟨1116887, p1116887⟩] rfl
private theorem p241 : IsPrime 241 := check_sound 241 7 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨5, p5⟩] rfl
private theorem p5303 : IsPrime 5303 := check_sound 5303 5 [⟨2, p2⟩, ⟨11, p11⟩, ⟨241, p241⟩] rfl
private theorem p10607 : IsPrime 10607 := check_sound 10607 5 [⟨2, p2⟩, ⟨5303, p5303⟩] rfl
private theorem p212141 : IsPrime 212141 := check_sound 212141 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨5, p5⟩,
     ⟨10607, p10607⟩] rfl
private theorem p29 : IsPrime 29 := check_sound 29 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨7, p7⟩] rfl
private theorem p59 : IsPrime 59 := check_sound 59 2 [⟨2, p2⟩, ⟨29, p29⟩] rfl
private theorem p89 : IsPrime 89 := check_sound 89 3 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨11, p11⟩] rfl
private theorem p179 : IsPrime 179 := check_sound 179 2 [⟨2, p2⟩, ⟨89, p89⟩] rfl
private theorem p380197 : IsPrime 380197 := check_sound 380197 2 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨59, p59⟩,
     ⟨179, p179⟩] rfl
private theorem p111788345282923 : IsPrime 111788345282923 := check_sound 111788345282923 2 [⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨3, p3⟩,
     ⟨7, p7⟩,
     ⟨11, p11⟩,
     ⟨212141, p212141⟩,
     ⟨380197, p380197⟩] rfl
private theorem p4471533811316921 : IsPrime 4471533811316921 := check_sound 4471533811316921 3 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨5, p5⟩,
     ⟨111788345282923, p111788345282923⟩] rfl
private theorem p19 : IsPrime 19 := check_sound 19 2 [⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩] rfl
private theorem p1787 : IsPrime 1787 := check_sound 1787 2 [⟨2, p2⟩, ⟨19, p19⟩, ⟨47, p47⟩] rfl
private theorem p1871 : IsPrime 1871 := check_sound 1871 14 [⟨2, p2⟩,
     ⟨5, p5⟩,
     ⟨11, p11⟩,
     ⟨17, p17⟩] rfl
private theorem p157 : IsPrime 157 := check_sound 157 5 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨3, p3⟩,
     ⟨13, p13⟩] rfl
private theorem p759881 : IsPrime 759881 := check_sound 759881 6 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨5, p5⟩,
     ⟨11, p11⟩,
     ⟨11, p11⟩,
     ⟨157, p157⟩] rfl
private theorem p4471534577377121 : IsPrime 4471534577377121 := check_sound 4471534577377121 13 [⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨2, p2⟩,
     ⟨5, p5⟩,
     ⟨11, p11⟩,
     ⟨1787, p1787⟩,
     ⟨1871, p1871⟩,
     ⟨759881, p759881⟩] rfl

theorem sites : GPrime start ∧ GPrime finish ∧ GPrime edgePrime :=
  ⟨Or.inl ⟨by decide,by decide,p4394944488044573⟩,
    Or.inl ⟨by decide,by decide,p4471533811316921⟩,
    Or.inl ⟨by decide,by decide,p4471534577377121⟩⟩

theorem margins :
    normSq start = 4394944488044573 ∧ normSq finish = 4471533811316921 ∧
    normSq start - 66294377^2 = 66226444 ∧ 66294378^2 - normSq start = 66362311 ∧
    normSq finish - 66869528^2 = 36374137 ∧
    66869534 - (66294372:Int) = 575162 := by decide

theorem limit (record : Result) (z : Point) (reached : Reaches 36 66869534 z) :
    normSq start ≤ normSq z :=
  global (a:=66269534) (by decide) (by decide) (by decide)
    (by rw [Tips.outer36]; decide) (by rw [Tips.settings.2.2.2.2.2]; decide)
    record reached

theorem real_radius (record : Result) (walk : Route js xs) (up : Upward T) (room : T 66869528 1) :
    RingCrossing T 66869534 ↔ Le (cutoff 4394944488044573) T :=
  sharp up (by decide) room (limit record) walk (by decide)

/-- Even the first possible circle works. No downward rounding. -/
theorem closed (walk : Route js xs) : RingCrossing (cutoff 4394944488044573) 66869534 := by
  have up := cutoff_up 4394944488044573
  have dest : Site (cutoff 4394944488044573) 66869534 finish := by
    refine ⟨sites.2.1,?_,by decide⟩
    rintro a b hb ⟨ha,h⟩
    exact ⟨by omega,Int.le_trans
      (Int.mul_le_mul_of_nonneg_left (by decide : (4394944488044573:Int) ≤ normSq finish)
        (sq_nonneg b)) (Int.le_trans h (sq_mono ha (by omega)))⟩
  have self : Le (cutoff (normSq start)) (cutoff 4394944488044573) := fun _ _ _ h => h
  obtain ⟨z,began,path⟩ := suffix up self (Walk.Checked.reach walk) dest
  exact ⟨z,finish,began,⟨dest,by decide⟩,path⟩

theorem half :
    Le (cutoff 4394944488044573) (ratio 132588743 2) ∧
    ¬ Le (cutoff 4394944488044573) (ratio 66294371499 1000) := by
  rw [ratio_test (by decide) (by decide),ratio_test (by decide) (by decide)]
  decide

theorem nearest (record : Result) (walk : Route js xs) :
    Reaches 36 66869534 start ∧ ∀ z, Reaches 36 66869534 z →
      4394944488044573 ≤ normSq z ∧ (normSq z = 4394944488044573 → fold z = start) :=
  attaining (limit record) walk ((outer36 (by decide)).mpr (by decide))

/-- If the collars may overlap and zero jumps are allowed, a prime
    in the last unit suffices for every remaining integer radius. -/
theorem narrow (lo : 66869528 ≤ r) (hi : r < 66869534) :
    Crosses GPrime 36 r 66869534 := by
  have site : Ring GPrime r 66869534 edgePrime :=
    ⟨sites.2.2,Int.le_trans (sq_mono (by omega) (by omega : r ≤ 66869533))
        (by decide),by decide⟩
  exact ⟨edgePrime,edgePrime,⟨site,(inner36 (by omega)).mpr
    (Int.le_trans site.2.2 (sq_mono (by decide) (by omega)))⟩,
    ⟨site,(outer36 (by decide)).mpr (by decide)⟩,.refl⟩

theorem integers (record : Result) (walk : Route js xs) (lo : 0 ≤ r) (hi : r < 66869534) :
    Crosses GPrime 36 r 66869534 ↔ 66294372 ≤ r := by
  constructor
  · rintro ⟨u,v,a,b,path⟩
    have reached : Reaches 36 66869534 u := ⟨a.1.1,v,b.2,
      path.mono (fun _ _ e => ⟨e.1.1,e.2.1.1,e.2.2⟩)⟩
    have h := Int.le_trans (limit record _ reached) ((inner36 lo).mp a.2)
    apply Classical.byContradiction
    intro too
    have := Int.le_trans h (sq_mono (by omega) (by omega : r+6 ≤ 66294377))
    exact (by decide : ¬ normSq start ≤ 66294377^2) this
  · intro h
    by_cases last : 66869528 ≤ r
    · exact narrow last hi
    · have hit := Walk.Checked.crossing walk ((inner36 (by decide)).mpr (by decide))
        ((outer36 (by decide)).mpr (by decide))
      exact crossing_subannulus (by decide) (by decide) h (by omega) hi
        (Int.lt_of_lt_of_le (by decide : (36:Int) < 7^2) (sq_mono (by decide) (by omega)))
        (Int.le_refl _) hit

theorem bands (exactTip : Tips.Exact 36 FromOne.tip36) (walk : Route js xs) :
    66869527 - 66294372 + (1:Int) = 575156 ∧
    ∀ t : Int, 66294372 ≤ t → t ≤ 66869527 → Radii.Both t :=
  ⟨by decide,fun _ lo hi => Radii.interval exactTip.from_seed exactTip.toCeiling walk
    (by decide) (by decide) (by decide) lo hi⟩

/-! ## How narrow is too narrow? -/

open OctantCount

/-- Work downwards from R². The possible differences are 3, 7, …, 31. -/
private def divisor (i : Nat) :=
  ([11,3,5,179,3,7,2291353,3] : List Nat)[i]?.getD 0

private theorem composite {n : Nat} (h : n % 4 = 1)
    (lo : 4471534577377121 < n) (hi : n ≤ 4471534577377156) : ¬ IsPrime n := by
  have factors : ∀ i : Fin 8, 1 < divisor i.val ∧
      divisor i.val < 4471534577377153 - 4 * i.val ∧
      divisor i.val ∣ 4471534577377153 - 4 * i.val := by decide +kernel
  let i : Fin 8 := ⟨(4471534577377153 - n) / 4, by omega⟩
  have eq : 4471534577377153 - 4 * i.val = n := by dsimp [i]; omega
  have f := factors i
  rw [eq] at f
  intro prime
  have := prime.2 _ f.2.2
  omega

theorem thirty_five : 66869534^2 - normSq edgePrime = 35 ∧
    ∀ z, GPrime z → normSq z ≤ 66869534^2 → normSq z ≤ normSq edgePrime := by
  refine ⟨by decide,?_⟩
  intro z hz top
  have h : Oct GPrime (fold z) := ⟨(gprime_fold z).mpr hz,fold_octant z⟩
  rw [← normSq_fold z] at top ⊢
  have lo : normSq edgePrime = 4471534577377121 := by decide
  have hi : (66869534:Int)^2 = 4471534577377156 := by decide
  apply Int.le_of_not_gt
  intro higher
  have possible := Boundary.gprime_norm h.1
  generalize fold z = y at *
  rcases axis_or_prime_norm h with ⟨p, _, _, rfl⟩ | hp
  · rw [axis_sq] at top higher possible
    have left : 66869533 * 66869533 < (4471534577377121:Nat) := by decide
    have right : 4471534577377156 < (66869535:Nat) * 66869535 := by decide
    have := Nat.mul_self_lt_mul_self_iff.mp (Nat.lt_trans left (by omega : _ < p * p))
    have := Nat.mul_self_lt_mul_self_iff.mp (Nat.lt_of_le_of_lt (by omega : p * p ≤ _) right)
    have val : p = 66869534 := by omega
    subst p
    exact (by decide : ¬ (normSq ((0, (66869534:Nat)) : Point) = 2 ∨
      normSq ((0, (66869534:Nat)) : Point) % 4 = 1)) (by rw [axis_sq]; exact possible)
  · exact composite (by omega) (by omega) (by omega) hp

theorem room_needed (hit : RingCrossing T 66869534) :
    Le T (root 4471534577377121) := by
  obtain ⟨u,_,⟨a,_⟩,_,_⟩ := hit
  intro x y hy roof
  exact a.2.1 x y hy ((root_iff (normSq_nonneg edgePrime)).mpr
    (thirty_five.2 u a.1 a.2.2) _ _ hy roof)

/-- The short end of the interval needs no search. -/
theorem thin (up : Upward T) (narrow : ¬ T 66869528 1) :
    RingCrossing T 66869534 ↔ Le T (root 4471534577377121) := by
  refine ⟨room_needed,?_⟩
  intro room
  have site : Site T 66869534 edgePrime := ⟨sites.2.2,room,by decide⟩
  refine ⟨edgePrime,edgePrime,⟨site,?_⟩,⟨site,by decide⟩,.refl⟩
  intro a b hb above
  have order : 66869528*b ≤ a := by
    apply Int.le_of_not_gt
    intro below
    exact narrow (up a b 66869528 1 hb (by decide) above (by omega))
  apply (ratio_test (n:=normSq edgePrime) (by decide : 0 ≤ (66869528:Int))
    (by decide : 0 < (1:Int))).mpr (by decide) a b hb
  unfold ratio
  omega

/-- The complete interval of widths, allowing the two marks to coincide. -/
theorem interval (up : Upward T)
    (least : ∀ z, Reaches 36 66869534 z → normSq start ≤ normSq z)
    (walk : Route js xs) :
    RingCrossing T 66869534 ↔
      Le (cutoff 4394944488044573) T ∧ Le T (root 4471534577377121) := by
  constructor
  · intro hit
    refine ⟨?_,room_needed hit⟩
    obtain ⟨u,v,⟨a,first⟩,⟨_,high⟩,path⟩ := hit
    have seen : Reaches 36 66869534 u := ⟨a.1,v,(outer36 (by decide)).mpr high,
      path.mono (fun _ _ e => ⟨e.1.1,e.2.1.1,e.2.2⟩)⟩
    intro c d hd h
    exact (root_iff (normSq_nonneg u)).mpr (least _ seen) _ _ hd (first c d hd h)
  · rintro ⟨lo,hi⟩
    by_cases full : T 66869528 1
    · exact (sharp up (by decide) full least walk (by decide)).mpr lo
    · exact (thin up full).mpr hi

theorem both_ends (up : Upward T) (record : Result) (walk : Route js xs) :
    RingCrossing T 66869534 ↔
      Le (cutoff 4394944488044573) T ∧ Le T (root 4471534577377121) :=
  interval up (limit record) walk

private theorem ratio_root {a b : Int} (ha : 0 ≤ a) (hb : 0 < b) (hn : 0 ≤ n) :
    Le (ratio a b) (root n) ↔ a^2 ≤ b^2*n := by
  have eq : Le (ratio a b) (root n) ↔ Le (ratio (a+6*b) b) (reach n) := by
    constructor
    · intro h c d hd high
      have w := h (c-6*d) d hd high
      unfold ratio at w ⊢
      grind
    · intro h c d hd high
      have h' : reach n (c+6*d) d := by
        unfold reach
        rwa [show c+6*d-6*d = c by omega]
      have w := h (c+6*d) d hd h'
      unfold ratio at w ⊢
      grind
  rw [eq,ratio_reach hn hb (by omega),show a+6*b-6*b=a by omega]

/-- Remove 1/d from the radius, with d a positive integer. -/
private def back (d : Int) := ratio (66869534*d-1) d

private theorem compare_back {d : Int} (hd : 1 ≤ d) :
    RingCrossing (back d) 66869534 ↔ (66869534*d-1)^2 ≤ d^2*4471534577377121 := by
  have up : Upward (back d) := (valid_ratio (r:=0) (a:=66869534*d-1) (b:=d)
    (by omega) (by omega)).1
  unfold back at *
  rw [thin up (by unfold ratio; omega),ratio_root (by omega) (by omega) (by decide)]

theorem millionth :
    ¬ RingCrossing (ratio (66869534*4000000-1) 4000000) 66869534 ∧
    RingCrossing (ratio (66869534*3000000-1) 3000000) 66869534 :=
  ⟨fun hit => (by decide : ¬ (66869534 * (4000000:Int)-1)^2 ≤
       4000000^2*4471534577377121) ((compare_back (d:=4000000) (by decide)).mp hit),
    (compare_back (d:=3000000) (by decide)).mpr (by decide)⟩

end Wide

end TileOp.FromRim
