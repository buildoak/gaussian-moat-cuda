import TileOp.PeakPair
import TileOp.SliceReturn

/-!
# Joining the 64 scans at K = 40

The scan numbers pieces from 0 to 63. It may retain composites.
Here every vertex, including every possible start, belongs to the
retained graph. The first question about each local component is
whether it touches both six-column strips. If none does, a walk
that uses a cut can go back and forth across it as often as it likes
but can never reach another cut.

The local component data and the bounds reported by the scans remain
explicit hypotheses. The reduction uses no global scan as an input.
-/

namespace TileOp.Cuts40
open Radial Overgraph OneJump PeakCollar PeakPair

set_option Elab.async false

abbrev Site := Ring (Kept inner) inner wide
abbrev Jump := Edge Site 40
abbrev Mark := Inner (Kept inner) 40 inner wide
abbrev Hit := Arrived (Kept inner) 40 inner wide

/-- Exactly the half-open intervals of Case.interval in records.py. -/
def boundary (i : Int) : Int := 604761663*i / 64
def Index (i : Int) := 0 ≤ i ∧ i < 64
def Cut (i : Int) := 0 ≤ i ∧ i < 63
def In (i : Int) (p : Point) := boundary i ≤ p.1 ∧ p.1 < boundary (i+1)
def Left (i : Int) (p : Point) := In i p ∧ p.1 < boundary i + 6
def Right (i : Int) (p : Point) := In i p ∧ boundary (i+1) - 6 ≤ p.1

variable {p q u v : Point} {i j m : Int}

/-! ## Partition arithmetic -/

theorem stops :
    2 * 604761662^2 ≤ wide^2 ∧ wide^2 < 2 * 604761663^2 ∧
    boundary 0 = 0 ∧ boundary 64 = 604761663 ∧
    boundary 10 = 94494009 ∧ boundary 11 = 103943410 ∧ boundary 63 = 595312262 :=
  by decide

theorem widths (i : Int) :
    boundary (i+1) - boundary i = 9449400 ∨ boundary (i+1) - boundary i = 9449401 := by
  unfold boundary
  omega

theorem disjoint (a : Left i p) (b : Right i p) : False := by
  have size := widths i
  have l := a.2
  have r := b.2
  omega

theorem x_range (site : Site p) : 0 ≤ p.1 ∧ p.1 < 604761663 := by
  obtain ⟨pos,le⟩ := site.1.2
  have a := sq_mono pos le
  have b := site.2.2
  unfold normSq at b
  refine ⟨pos,Int.lt_of_not_ge ?_⟩
  intro tooFar
  have big := sq_mono (by decide : (0 : Int) ≤ 604761663) tooFar
  have := stops.2.1
  omega

theorem cover (site : Site p) : ∃ i, Index i ∧ In i p := by
  have h := x_range site
  refine ⟨(64*p.1 + 63)/604761663,?_⟩
  unfold Index In boundary
  omega

theorem unique (a : In i p) (b : In j p) : i = j := by
  unfold In boundary at a b
  omega

theorem winners : In 10 J ∧ In 10 L ∧ In 10 H ∧ In 10 F := by
  unfold In
  decide

theorem adjacent (edge : Jump p q) (a : In i p) (b : In j q) :
    i = j ∨ (i+1 = j ∧ Right i p ∧ Left j q) ∨ (j+1 = i ∧ Left i p ∧ Right j q) := by
  have step := (bounds_of_distSq (C := 6) (by decide) (by decide) edge.2.2.2).1
  unfold Left Right
  unfold In boundary at *
  omega
/-! ## The two strips of a piece -/

abbrev Piece (i : Int) (p : Point) := Kept inner p ∧ In i p
abbrev LocalEdge (i : Int) := Edge (Ring (Piece i) inner wide) 40
abbrev LocalHit (i : Int) := Arrived (Piece i) 40 inner wide

/-- No single local component meets both faces of its piece.
    The walk in this test need not come from an inner mark. -/
def NoThrough :=
  ∀ i, Index i → ∀ p q, Left i p → Right i q → ¬ Reach (LocalEdge i) p q

/-- The contact packets retain the same representative of a component
    on either face. Constancy on local edges and disjoint representatives
    on the two faces suffice. -/
theorem of_representatives {α : Type} (label : Int → Point → α)
    (constant : ∀ i, Index i → ∀ x y, LocalEdge i x y → label i x = label i y)
    (distinct : ∀ i, Index i → ∀ x y, Site x → Site y → Left i x → Right i y →
      label i x ≠ label i y) : NoThrough := by
  intro k hk x y left right path
  have eq : label k x = label k y := by
    clear right
    induction path with
    | refl => rfl
    | step _ e ih => exact ih.trans (constant k hk _ _ e)
  have sites : x = y ∨ Site x ∧ Site y := by
    clear right eq
    induction path with
    | refl => exact .inl rfl
    | step _ e ih =>
      refine .inr ⟨?_,⟨e.2.1.1.1,e.2.1.2⟩⟩
      rcases ih with rfl | old
      · exact ⟨e.1.1.1,e.1.2⟩
      · exact old.1
  rcases sites with rfl | h
  · exact disjoint left right
  · exact distinct k hk x y h.1 h.2 left right eq

private theorem local_step (edge : Jump p q) (hp : In i p) (hq : In i q) :
    LocalEdge i p q :=
  ⟨⟨⟨edge.1.1,hp⟩,edge.1.2⟩,⟨⟨edge.2.1.1,hq⟩,edge.2.1.2⟩,edge.2.2⟩

/-- For the cut numbered i, take all the local components touching
    the right of piece i or the left of piece i+1. Include their
    interiors, which may be far from the actual cut. -/
def Group (i : Int) (p : Point) :=
  (In i p ∧ ∃ u, Right i u ∧ Reach (LocalEdge i) u p) ∨
  (In (i+1) p ∧ ∃ u, Left (i+1) u ∧ Reach (LocalEdge (i+1)) u p)

theorem right_group (h : Right i p) : Group i p := .inl ⟨h.1,p,h,.refl⟩
theorem left_group (h : Left (i+1) p) : Group i p := .inr ⟨h.1,p,h,.refl⟩

theorem pair (h : Group i p) : In i p ∨ In (i+1) p :=
  h.imp And.left And.left

def Separate (i : Int) :=
  ∀ j, j = i ∨ j = i+1 → ∀ p q, Left j p → Right j q → ¬ Reach (LocalEdge j) p q

/-- A step out of a contact component either stays in it or crosses
    to another component attached to the same cut. For this we only
    need the strips of the two pieces touching that cut. -/
theorem closed_pair (sep : Separate i) (h : Group i p) (edge : Jump p q) :
    Group i q := by
  obtain ⟨j,_,toQ⟩ := cover edge.2.1
  rcases h with ⟨here,x,side,path⟩ | ⟨here,x,side,path⟩
  · rcases adjacent edge here toQ with rfl | ⟨rfl,_,near⟩ | ⟨_,near,_⟩
    · exact .inl ⟨toQ,x,side,path.step (local_step edge here toQ)⟩
    · exact left_group near
    · exact False.elim (sep i (.inl rfl) _ _ near side
        (path.symm (edge_symm _ _)))
  · rcases adjacent edge here toQ with eq | ⟨_,near,_⟩ | ⟨eq,_,near⟩
    · subst j
      exact .inr ⟨toQ,x,side,path.step (local_step edge here toQ)⟩
    · exact False.elim (sep (i+1) (.inr rfl) _ _ side near path)
    · obtain rfl : j = i := by omega
      exact right_group near

theorem closed (sep : NoThrough) (cut : Cut i) (h : Group i p) (edge : Jump p q) :
    Group i q := by
  apply closed_pair _ h edge
  intro j adj
  exact sep j (by unfold Index; unfold Cut at cut; omega)

theorem stays (sep : NoThrough) (cut : Cut i) (h : Group i p) (path : Reach Jump p q) :
    Group i q := by
  induction path with
  | refl => exact h
  | step _ e ih => exact closed sep cut ih e

/-- A path may cross one cut many times, but two consecutive pieces
    are the most it can visit. -/
theorem unique_cut (sep : NoThrough) (a : Cut i) (b : Cut j)
    (x : Group i p) (y : Group j p) : i = j := by
  unfold Cut at a b
  rcases x with ⟨xp,u,xu,first⟩ | ⟨xp,u,xu,first⟩ <;>
    rcases y with ⟨yp,v,yv,second⟩ | ⟨yp,v,yv,second⟩
  · exact unique xp yp
  · obtain rfl := unique yp xp
    exact False.elim (sep _ (by unfold Index; omega) _ _ yv xu
      (second.trans (first.symm (edge_symm _ _))))
  · obtain rfl := unique xp yp
    exact False.elim (sep _ (by unfold Index; omega) _ _ xu yv
      (first.trans (second.symm (edge_symm _ _))))
  · have := unique xp yp
    omega
/-- Even touching strips at two different cuts would be enough to
    contradict the independence test. This includes a path that
    crosses both cuts in either direction. -/
theorem only_one_cut (sep : NoThrough) (a : Cut i) (b : Cut j)
    (first : Right i p ∨ Left (i+1) p) (path : Reach Jump p q)
    (last : Right j q ∨ Left (j+1) q) : i = j :=
  unique_cut sep a b (stays sep a (first.elim right_group left_group) path)
    (last.elim right_group left_group)

/-! ## The entire walk fits in one local search or one join -/

abbrev Contact (i : Int) (p : Point) := Kept inner p ∧ Group i p
abbrev PairHit (i : Int) := Arrived (Contact i) 40 inner wide

theorem on_cut (edge : Jump p q) (a : Index i) (b : Index j)
    (hp : In i p) (hq : In j q) (ne : i ≠ j) :
    ∃ c, Cut c ∧ Group c p ∧ Group c q := by
  unfold Index at a b
  rcases adjacent edge hp hq with eq | ⟨rfl,h,k⟩ | ⟨rfl,h,k⟩
  · exact False.elim (ne eq)
  · exact ⟨i,by unfold Cut; omega,right_group h,left_group k⟩
  · exact ⟨j,by unfold Cut; omega,left_group h,right_group k⟩

/-- If the last point is in one of the contact groups, read the walk
    backwards. Every earlier point is in a group at the same cut. -/
theorem in_pair (sep : NoThrough) (cut : Cut i) (hit : Hit q) (atEnd : Group i q) :
    PairHit i q := by
  obtain ⟨site,x,mark,path⟩ := hit
  induction path with
  | refl =>
    have first : Ring (Contact i) inner wide x := ⟨⟨site.1,atEnd⟩,site.2⟩
    exact ⟨first,x,⟨first,mark.2⟩,.refl⟩
  | step _ e ih =>
    have prev := closed sep cut atEnd (edge_symm _ _ _ _ e)
    obtain ⟨a,y,start,walk⟩ := ih prev e.1
    have last : Ring (Contact i) inner wide _ := ⟨⟨site.1,atEnd⟩,site.2⟩
    exact ⟨last,y,start,walk.step ⟨a,last,e.2.2⟩⟩

private theorem in_piece (sep : NoThrough) (hit : Hit q)
    (free : ∀ c, Cut c → ¬ Group c q) (idx : Index i) (here : In i q) : LocalHit i q := by
  obtain ⟨site,x,mark,path⟩ := hit
  induction path with
  | refl =>
    have first : Ring (Piece i) inner wide x := ⟨⟨site.1,here⟩,site.2⟩
    exact ⟨first,x,⟨first,mark.2⟩,.refl⟩
  | @step u v _ e ih =>
    obtain ⟨j,hj,prev⟩ := cover e.1
    have same : j = i := by
      apply Classical.byContradiction
      intro eq
      obtain ⟨c,valid,_,inside⟩ := on_cut e hj idx prev here eq
      exact False.elim (free c valid inside)
    subst j
    obtain ⟨a,y,start,walk⟩ := ih (fun c hc h => free c hc (closed sep hc h e)) prev e.1
    have last : Ring (Piece i) inner wide v := ⟨⟨site.1,here⟩,site.2⟩
    exact ⟨last,y,start,walk.step ⟨a,last,e.2.2⟩⟩

theorem decompose (sep : NoThrough) (hit : Hit q) :
    (∃ i, Index i ∧ LocalHit i q) ∨ (∃ i, Cut i ∧ PairHit i q) := by
  by_cases along : ∃ i, Cut i ∧ Group i q
  · obtain ⟨i,cut,h⟩ := along
    exact .inr ⟨i,cut,in_pair sep cut hit h⟩
  · obtain ⟨i,idx,here⟩ := cover hit.1
    exact .inl ⟨i,idx,in_piece sep hit (fun c hc h => along ⟨c,hc,h⟩) idx here⟩

/-! ## The contact graph replayed at one cut

A label belongs to one local component. Equal labels suffice along
a local edge, while a jump across the cut must have both orientations
in the graph of labels. The code combines the inner mark and the
maximum over each connected set of labels.
-/

def PairBound (i m : Int) := ∀ z, PairHit i z → normSq z ≤ m

theorem from_join {α : Type} (label : Point → α) (link : α → α → Prop)
    (marked : α → Prop) (top : α → Int)
    (same : ∀ k, k = i ∨ k = i+1 → ∀ p q, LocalEdge k p q →
      Group i p → Group i q → label p = label q)
    (across : ∀ p q, Right i p → Left (i+1) q → Jump p q →
      link (label p) (label q) ∧ link (label q) (label p))
    (marks : ∀ p, Mark p → Group i p → marked (label p))
    (covers : ∀ q, Site q → Group i q → normSq q ≤ top (label q))
    (result : ∀ a b, marked a → Reach link a b → top b ≤ m) : PairBound i m := by
  rintro z ⟨last,x,first,path⟩
  have start : Mark x := ⟨⟨first.1.1.1,first.1.2⟩,first.2⟩
  refine Int.le_trans (covers z ⟨last.1.1,last.2⟩ last.1.2)
    (result _ _ (marks x start first.1.1.2) (path.map label ?_))
  intro p q e
  have edge : Jump p q := ⟨⟨e.1.1.1,e.1.2⟩,⟨e.2.1.1.1,e.2.1.2⟩,e.2.2⟩
  have hp := e.1.1.2
  have hq := e.2.1.1.2
  rcases pair hp with a | a <;> rcases pair hq with b | b
  · rw [same i (.inl rfl) p q (local_step edge a b) hp hq]
    exact .refl
  · rcases adjacent edge a b with h | ⟨_,r,l⟩ | ⟨h,_⟩
    · omega
    · exact Reach.single (across p q r l edge).1
    · omega
  · have back := edge_symm _ _ _ _ edge
    rcases adjacent back b a with h | ⟨_,r,l⟩ | ⟨h,_⟩
    · omega
    · exact Reach.single (across q p r l back).2
    · omega
  · rw [same (i+1) (.inr rfl) p q (local_step edge a b) hp hq]
    exact .refl
/-! ## The two maxima

Keep the original unmasked contact packets for all 63 joins. Only
piece 010 needs a second local computation when J and L are omitted
from the maximum. They both belong to that piece.
-/

def LocalBound (i m : Int) := ∀ z, LocalHit i z → normSq z ≤ m
def Masked10 (m : Int) := ∀ z, LocalHit 10 z → ¬ Listed z → normSq z ≤ m

theorem mask_iff (hm : 0 ≤ m) :
    Masked10 m ↔ ∀ z, LocalHit 10 z → normSq (record z) ≤ m := by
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

private theorem forget {P : Point → Prop}
    (hit : Arrived (fun z => Kept inner z ∧ P z) 40 inner wide q) : Hit q := by
  obtain ⟨last,x,mark,path⟩ := hit
  exact ⟨⟨last.1.1,last.2⟩,x,⟨⟨mark.1.1.1,mark.1.2⟩,mark.2⟩,
    path.mono fun _ _ e => ⟨⟨e.1.1.1,e.1.2⟩,⟨e.2.1.1.1,e.2.1.2⟩,e.2.2⟩⟩

theorem wide_iff (sep : NoThrough) :
    Radius.Forty.Wide m ↔
      (∀ i, Index i → LocalBound i m) ∧ (∀ i, Cut i → PairBound i m) := by
  constructor
  · exact fun bound => ⟨fun _ _ z h => bound z (forget h),fun _ _ z h => bound z (forget h)⟩
  · rintro ⟨pieces,joins⟩ z hit
    rcases decompose sep hit with ⟨i,idx,h⟩ | ⟨i,cut,h⟩
    · exact pieces i idx z h
    · exact joins i cut z h

theorem global_upper (sep : NoThrough) (pieces : ∀ i, Index i → LocalBound i m)
    (joins : ∀ i, Cut i → PairBound i m) : Radius.Forty.Wide m :=
  (wide_iff sep).mpr ⟨pieces,joins⟩

theorem residual (sep : NoThrough) (others : ∀ i, Index i → i ≠ 10 → LocalBound i m)
    (ten : Masked10 m) (joins : ∀ i, Cut i → PairBound i m) : PeakPair.Residual m := by
  intro z hit unlisted
  rcases decompose sep hit with ⟨i,idx,h⟩ | ⟨i,cut,h⟩
  · by_cases eq : i = 10
    · subst i
      exact ten z h unlisted
    · exact others i idx eq z h
  · exact joins i cut z h

/-- For the endpoint calculation it suffices for the other pieces,
    the masked run and the joins to be bounded by N(H). -/
theorem peaks (sep : NoThrough)
    (others : ∀ i, Index i → i ≠ 10 → LocalBound i (normSq H))
    (ten : Masked10 (normSq H)) (joins : ∀ i, Cut i → PairBound i (normSq H)) :
    Radius.Forty.Wide (normSq J) ∧ PeakPair.Residual (normSq H) :=
  let mask := residual sep others ten joins
  ⟨unmasked mask,mask⟩

/-- Once a genuine walk to J is supplied, the two upper bounds are attained. -/
theorem exact_peaks (sep : NoThrough)
    (others : ∀ i, Index i → i ≠ 10 → LocalBound i (normSq H))
    (ten : Masked10 (normSq H)) (joins : ∀ i, Cut i → PairBound i (normSq H))
    (arrival : Reached J) :
    ((Hit H ∧ ¬ Listed H) ∧ PeakPair.Residual (normSq H)) ∧
      Maximum (Kept inner) 40 inner wide (normSq J) := by
  have mask := residual sep others ten joins
  have both := maxima mask arrival
  exact ⟨⟨both.1,mask⟩,both.2⟩

/-! ## What does the last join buy separately?

For an arrival anywhere in the wide octant, the first six columns of
piece 063 are the right-hand contacts of cut 062/063. Its bound
therefore supplies the extra hypothesis of Slice63.Return.
-/

theorem last_strip (p : Point) :
    Slice63.Return.Strip p ↔ Left (62+1) p := by
  unfold Slice63.Return.Strip Slice63.left Left In
  rw [show (62 : Int)+1 = 63 by decide,stops.2.2.2.2.2.2,show (63 : Int)+1 = 64 by decide,
    stops.2.2.2.1]
  omega

theorem strip_bound (sep : NoThrough) (join : PairBound 62 m) :
    Slice63.Return.StripBound m := by
  rintro z ⟨u,strip,hit,path⟩
  have valid : Cut 62 := by unfold Cut; decide
  have group := stays sep valid (left_group ((last_strip u).mp strip)) path
  obtain ⟨site,x,start,prior⟩ := hit
  have last : Site z := by
    cases path with
    | refl => exact site
    | step _ e => exact e.2.1
  exact join z (in_pair sep valid ⟨last,x,start,prior.trans path⟩ group)


theorem last_piece (site : Site p) : In 63 p ↔ Slice63.left ≤ p.1 := by
  have h := (x_range site).2
  unfold In Slice63.left
  rw [stops.2.2.2.2.2.2,show (63 : Int)+1 = 64 by decide,stops.2.2.2.1]
  exact and_iff_left h

theorem last_arrival : LocalHit 63 q ↔ Slice63.Original q := by
  have same (z : Point) : Ring (Piece 63) inner wide z ↔ Ring Slice63.Retained inner wide z := by
    constructor
    · rintro ⟨⟨kept,part⟩,bounds⟩
      exact ⟨⟨kept,(last_piece ⟨kept,bounds⟩).mp part⟩,bounds⟩
    · rintro ⟨⟨kept,onRight⟩,bounds⟩
      exact ⟨⟨kept,(last_piece ⟨kept,bounds⟩).mpr onRight⟩,bounds⟩
  unfold LocalHit Slice63.Original Arrived Inner
  rw [funext fun z => propext (same z)]

theorem last_bound : LocalBound 63 m ↔ Slice63.Wide m :=
  ⟨fun h z hit => h z (last_arrival.mpr hit),fun h z hit => h z (last_arrival.mp hit)⟩

/-! ## Reading two finite tables

The first table has all 64 ordinary maxima. The second has the maxima
of the reached contact groups at the 63 cuts. The inequalities on the
tables are finite arithmetic. The correctness of each local maximum
and each contact maximum is a separate hypothesis.
-/

def LocalTable (a : Fin 64 → Int) := ∀ i : Fin 64, LocalBound i.val (a i)
def JoinTable (b : Fin 63 → Int) := ∀ i : Fin 63, PairBound i.val (b i)

private theorem pieces {a : Fin 64 → Int} (input : LocalTable a)
    (h : ∀ i : Fin 64, i.val ≠ 10 → a i ≤ m) :
    ∀ i, Index i → i ≠ 10 → LocalBound i m := by
  intro i idx other z hit
  unfold Index at idx
  let k : Fin 64 := ⟨i.toNat,by omega⟩
  have eq : (k.val : Int) = i := by dsimp [k]; omega
  have le := input k
  rw [eq] at le
  exact Int.le_trans (le z hit) (h k (by omega))

private theorem joins {b : Fin 63 → Int} (input : JoinTable b)
    (h : ∀ i : Fin 63, b i ≤ m) : ∀ i, Cut i → PairBound i m := by
  intro i cut z hit
  unfold Cut at cut
  let k : Fin 63 := ⟨i.toNat,by omega⟩
  have eq : (k.val : Int) = i := by dsimp [k]; omega
  have le := input k
  rw [eq] at le
  exact Int.le_trans (le z hit) (h k)

theorem from_tables {a : Fin 64 → Int} {b : Fin 63 → Int}
    (sep : NoThrough) (localData : LocalTable a) (cutData : JoinTable b)
    (small : ∀ i : Fin 64, a i ≤ m) (cuts : ∀ i : Fin 63, b i ≤ m) :
    Radius.Forty.Wide m := by
  refine global_upper sep ?_ (joins cutData cuts)
  intro i idx
  by_cases eq : i = 10
  · subst i
    exact fun z hit => Int.le_trans (localData ⟨10,by decide⟩ z hit) (small _)
  · exact pieces localData (fun i _ => small i) _ idx eq

theorem masked_tables {a : Fin 64 → Int} {b : Fin 63 → Int}
    (sep : NoThrough) (localData : LocalTable a) (cutData : JoinTable b)
    (small : ∀ i : Fin 64, i.val ≠ 10 → a i ≤ m) (cuts : ∀ i : Fin 63, b i ≤ m)
    (ten : Masked10 m) : PeakPair.Residual m :=
  residual sep (pieces localData small) ten (joins cutData cuts)

end TileOp.Cuts40
