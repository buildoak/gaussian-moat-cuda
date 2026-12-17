import TileOp.ExitCheck

/-!
# What the last slice can tell us

Only use vertices of the canonical octant with x ≥ 595312262. This
restriction starts at the inner marks and stays in force at every jump.
A walk through another slice and back in is outside the experiment.

There are two inputs. The positive one is a prime walk that stays in
the slice. The other one bounds the reachable sites in the retained
graph there. The masked experiment skips T, U and V when updating the
maximum and keeps all three as possible landings.
-/

namespace TileOp.Slice63

open Radial LastFour OneJump LastMetre LastThree Overgraph Overgraph.Radius

set_option Elab.async false

abbrev left : Int := 595312262

abbrev Prime (p : Point) := Oct GPrime p ∧ left ≤ p.1
abbrev Retained (p : Point) := Kept inner p ∧ left ≤ p.1

def Stays (xs : List Point) : Prop := ∀ z ∈ xs, left ≤ z.1

abbrev Reached := Arrived Prime 40 inner wide
abbrev Original := Arrived Retained 40 inner wide

def Wide (m : Int) := Upper Retained 40 inner wide m
def Residual (m : Int) := ∀ z, Original z → ¬ Listed z → normSq z ≤ m

def Site (R : Bound) (p : Point) := OneJump.Site R p ∧ left ≤ p.1
def Arrives (R : Bound) (p : Point) :=
  Site R p ∧ ∃ x, Site R x ∧ Start x ∧ Reach (Edge (Site R) 40) x p
def Ends (R : Bound) (p : Point) := Arrives R p ∧ Finish R p

variable {p q : Point} {K r b m : Int} {R : Bound} {i n : Nat} {xs ys : List Point}

/-! ## Restriction and enlargement -/

theorem forget (cross : Crosses Prime K r b) : Crosses GPrime K r b :=
  (gaussian_crosses_iff_octant _ _ _).mpr
    (crossing_mono (fun _ h => ⟨h.1.1,h.2⟩) cross)

theorem forget_end (hit : Ends R p) : OneJump.Ends R p := by
  obtain ⟨⟨last,x,first,start,path⟩,finish⟩ := hit
  exact ⟨⟨last.1,x,first.1,start,path.mono fun _ _ e => ⟨e.1.1,e.2.1.1,e.2.2⟩⟩,finish⟩

private theorem keep (site : Ring Prime inner wide p) : Ring Retained inner wide p :=
  ⟨⟨(coverage (by decide) p (R := wide) ⟨site.1.1,site.2⟩).1,site.1.2⟩,site.2⟩

theorem retained (hit : Reached q) : Original q := by
  obtain ⟨last,x,first,path⟩ := hit
  exact ⟨keep last,x,⟨keep first.1,first.2⟩,
    path.mono fun _ _ e => ⟨keep e.1,keep e.2.1,e.2.2⟩⟩

theorem accumulator (hm : 0 ≤ m) :
    Residual m ↔ ∀ z, Original z → normSq (record z) ≤ m := by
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

theorem unmasked (bound : Residual m) (small : m ≤ normSq T) : Wide (normSq T) := by
  intro z site
  by_cases h : Listed z
  · rcases h with rfl | rfl | rfl <;> decide
  · exact Int.le_trans (bound z site h) small

theorem upper (bound : Wide m) (hit : Reached q) : normSq q ≤ m :=
  bound q (retained hit)

theorem unlisted (bound : Residual m) (hit : Reached q) (other : ¬ Listed q) :
    normSq q ≤ m := bound _ (retained hit) other

theorem stays_append : Stays (xs ++ ys) ↔ Stays xs ∧ Stays ys := by
  simp only [Stays,List.mem_append,or_imp,forall_and]

theorem stays_cons : Stays (p::xs) ↔ left ≤ p.1 ∧ Stays xs := by
  simp [Stays]

/-- Check the extra coordinate condition on every landing. -/
theorem checked (walk : Walk.Checked K r b p n xs q) (inSlice : Stays (p::xs)) :
    Ring Prime r b p ∧ Ring Prime r b q ∧ Reach (Edge (Ring Prime r b) K) p q := by
  induction walk with
  | stop site =>
    have atP : Ring Prime r b _ := ⟨⟨site.1,(stays_cons.mp inSlice).1⟩,site.2⟩
    exact ⟨atP,atP,.refl⟩
  | jump e _ ih =>
    obtain ⟨a,tail⟩ := stays_cons.mp inSlice
    obtain ⟨next,last,path⟩ := ih tail
    have first : Ring Prime r b _ := ⟨⟨e.1.1,a⟩,e.1.2⟩
    exact ⟨first,last,(Reach.single ⟨first,next,e.2.2⟩).trans path⟩

theorem reached_of_walk (walk : Walk.Checked 40 inner b p n xs q) (inSlice : Stays (p::xs))
    (start : SqrtSumLE (normSq p) (inner^2) 40) (size : b^2 ≤ wide^2) : Reached q := by
  obtain ⟨a,last,path⟩ := checked walk inSlice
  have grow {z : Point} (h : Ring Prime inner b z) : Ring Prime inner wide z :=
    ⟨h.1,h.2.1,Int.le_trans h.2.2 size⟩
  exact ⟨grow last,p,⟨grow a,start⟩,path.mono fun _ _ e => ⟨grow e.1,grow e.2.1,e.2.2⟩⟩

/-! ## Local points and all four routes -/

theorem local_sites : Stays sites := by
  intro z h
  obtain ⟨u,inside,d⟩ := mem_sites.mp h
  have center : 599595637 ≤ u.1 := by
    rcases inside with rfl | rfl | rfl | rfl <;> decide
  have box := bounds_of_distSq (C := 6) (by decide) (by decide) d
  unfold left
  omega

theorem local_points : Stays [T,U,V,D,P,A,B,C,Q,F,G,H] := by
  unfold Stays
  decide +kernel

theorem back_stays : Stays back := by unfold Stays; decide +kernel
theorem U_stays : Stays viaU := by unfold Stays; decide +kernel
theorem V_stays : Stays viaV := by unfold Stays; decide +kernel
theorem D_stays : Stays viaD := by unfold Stays; decide +kernel

/-- Stop at P just before the first entry into the four. -/
theorem reach_P (hit : Reached T) : Reached P := by
  obtain ⟨_,x,start,path⟩ := hit
  suffices ∀ z, Reach (Edge (Ring Prime inner wide) 40) x z → Inside z → Reached P from
    this T path (by decide)
  intro z route inside
  induction route with
  | refl => exact False.elim (not_in_inner start.2 inside)
  | @step u v prior e ih =>
    by_cases h : Inside u
    · exact ih h
    have jump : Edge GPrime 40 u v := ⟨e.1.1.1.1,e.2.1.1.1.1,e.2.2⟩
    obtain ⟨_,_,rfl⟩ := (exit_iff (by decide : (40:Int) ≤ 49)).mp
      ⟨inside,h,edge_symm _ _ _ _ jump⟩
    exact ⟨e.1,x,start,prior⟩

theorem extend (hit : Reached p) (walk : Walk.Checked 40 inner 855184848 p n xs q)
    (inSlice : Stays xs) : Reached q := by
  obtain ⟨atP,x,first,path⟩ := hit
  obtain ⟨_,last,tail⟩ := checked walk (stays_cons.mpr ⟨atP.1.2,inSlice⟩)
  have grow {z : Point} (h : Ring Prime inner 855184848 z) : Ring Prime inner wide z :=
    ⟨h.1,h.2.1,Int.le_trans h.2.2 (by decide)⟩
  exact ⟨grow last,x,first,path.trans (tail.mono fun _ _ e => ⟨grow e.1,grow e.2.1,e.2.2⟩)⟩

theorem branches (hit : Reached T) : Reached U ∧ Reached V ∧ Reached D := by
  have first := extend (reach_P hit) from_P back_stays
  exact ⟨extend first to_U U_stays,extend first to_V V_stays,extend first to_D D_stays⟩

theorem minimum_D (bound : Residual m) (hit : Reached T) : normSq D ≤ m :=
  unlisted bound (branches hit).2.2 (by decide)
/-! ## What if the proposed circle is outside the scan?

At a reached site the bound leaves more than one jump of room at the
edge of the scan. Conversely, once the proposed circle contains T, it
contains every prefix of a walk from an inner mark.
-/

theorem reached_of_site (bound : Wide (normSq T)) (hit : Arrives R q) : Reached q := by
  obtain ⟨_,x,first,start,path⟩ := hit
  induction path with
  | refl =>
    have small : normSq x ≤ wide^2 := by
      apply Int.le_of_not_gt
      intro high
      exact (by decide : ¬ SqrtSumLE (wide^2) (inner^2) 40)
        (SqrtSumLE.mono start (sq_nonneg _) (by decide) (Int.le_of_lt high)
          (Int.le_refl _) (Int.le_refl _))
    have site : Ring Prime inner wide x :=
      ⟨⟨⟨first.1.1.1,first.1.2⟩,first.2⟩,first.1.1.2.1,small⟩
    exact ⟨site,x,⟨site,start⟩,.refl⟩
  | @step u v _ e ih =>
    have old := ih e.1
    have safe : ¬ SqrtSumLE (wide^2) (normSq u) 40 := by
      intro h
      exact (by decide : ¬ SqrtSumLE (wide^2) (normSq T) 40)
        (h.mono (normSq_nonneg _) (by decide) (Int.le_refl _) (upper bound old) (Int.le_refl _))
    have next := e.2.1
    have ok : Ring Prime inner wide v :=
      ⟨⟨⟨next.1.1.1,next.1.2⟩,next.2⟩,next.1.1.2.1,Int.le_of_lt (landing_before_outer safe e.2.2.2)⟩
    obtain ⟨prior,y,mark,walk⟩ := old
    exact ⟨ok,y,mark,walk.step ⟨prior,ok,e.2.2⟩⟩

theorem arrives (bound : Wide (normSq T)) (fits : Le (root (normSq T)) R)
    (hit : Reached q) : Arrives R q := by
  obtain ⟨_,x,hx,path⟩ := hit
  have site {z : Point} (h : Ring Prime inner wide z)
      (walk : Reach (Edge (Ring Prime inner wide) 40) x z) : Site R z := by
    have le := upper (q := z) bound ⟨h,x,hx,walk⟩
    have small := (root_iff (normSq_nonneg T)).mpr le
    exact ⟨⟨⟨h.1.1.1,h.2.1,fun a b hb hi => small a b hb (fits a b hb hi)⟩,h.1.1.2⟩,h.1.2⟩
  induction path with
  | refl => exact ⟨site hx.1 .refl,x,site hx.1 .refl,hx.2,.refl⟩
  | step route e ih =>
    have b := site e.2.1 (route.step e)
    obtain ⟨a,p,first,start,walk⟩ := ih e.1
    exact ⟨b,p,first,start,walk.step ⟨a,b,e.2.2⟩⟩

private theorem listed_reached (hit : Reached T) (h : Listed q) : Reached q := by
  rcases h with rfl | rfl | rfl
  · exact hit
  · exact (branches hit).1
  · exact (branches hit).2.1

private theorem later {b : Int} (finish : Finish R q) (le : normSq q ≤ b) :
    Le R (sum b 40) := by
  have h := sum_mono (normSq_nonneg q) (by decide : (0:Int) ≤ 40) le (Int.le_refl 40)
  exact fun a d hd hi => finish a d hd (h a d hd hi)

private theorem earlier (far : Past (normSq q) R) (le : normSq p ≤ normSq q) :
    Past (normSq p) R := fun h => far (later (q := p) h le)

/-- This form allows any reported residual bound no greater than N(U).
    A genuine route to D forces that bound to be at least N(D). -/
theorem endpoint_rule (bound : Residual m) (hit : Reached T) (small : m ≤ normSq U)
    (up : Upward R) (far : Past m R) :
    Ends R q ↔ Listed q ∧ Finish R q := by
  have cap := unmasked bound (Int.le_trans small (by decide))
  constructor
  · rintro ⟨walk,finish⟩
    have reached := reached_of_site cap walk
    exact ⟨Classical.byContradiction fun other =>
      far (later finish (unlisted bound reached other)),finish⟩
  · rintro ⟨listed,finish⟩
    have lo := minimum_D bound hit
    have step : SqrtSumLE (normSq T) (normSq D) 40 := by decide
    have fit := contains_T up far (Int.le_trans (normSq_nonneg D) lo)
      (step.mono (normSq_nonneg D) (by decide) (Int.le_refl _) lo (Int.le_refl _))
    exact ⟨arrives cap fit (listed_reached hit listed),finish⟩

/-- Right at D's cutoff at least four distinct points can finish.
    The strict lower endpoint in the next statement is necessary. -/
theorem four_at_D (cap : Wide (normSq T)) (hit : Reached T) :
    (∀ z, Listed z → Ends (sum (normSq D) 40) z) ∧
    ¬ Listed D ∧ Ends (sum (normSq D) 40) D := by
  have fit : Le (root (normSq T)) (sum (normSq D) 40) :=
    (root_sum (by decide) (by decide) (by decide)).mpr (by decide)
  refine ⟨fun z hz => ⟨arrives cap fit (listed_reached hit hz),?_⟩,by decide,
    arrives cap fit (branches hit).2.2,fun _ _ _ h => h⟩
  have le : normSq D ≤ normSq z := by rcases hz with rfl | rfl | rfl <;> decide
  exact sum_mono (normSq_nonneg D) (by decide) le (Int.le_refl 40)

theorem three (bound : Residual (normSq D)) (hit : Reached T)
    (up : Upward R) (afterD : Past (normSq D) R) (throughV : Finish R V) :
    Ends R q ↔ Listed q := by
  rw [endpoint_rule bound hit (by decide) up afterD]
  refine ⟨And.left,fun h => ⟨h,later throughV ?_⟩⟩
  rcases h with rfl | rfl | rfl <;> decide

theorem two (bound : Residual (normSq D)) (hit : Reached T)
    (up : Upward R) (afterV : Past (normSq V) R) (throughU : Finish R U) :
    Ends R q ↔ q = T ∨ q = U := by
  rw [endpoint_rule bound hit (by decide) up (earlier afterV (by decide))]
  constructor
  · rintro ⟨rfl | rfl | rfl,h⟩
    · exact .inl rfl
    · exact .inr rfl
    · exact False.elim (afterV h)
  · rintro (rfl | rfl)
    · exact ⟨by decide,later throughU (by decide)⟩
    · exact ⟨by decide,throughU⟩

theorem one (bound : Residual (normSq D)) (hit : Reached T)
    (up : Upward R) (afterU : Past (normSq U) R) (throughT : Finish R T) :
    Ends R q ↔ q = T :=
  by
    rw [endpoint_rule bound hit (by decide) up (earlier afterU (by decide))]
    constructor
    · rintro ⟨h,last⟩
      rcases h with rfl | rfl | rfl
      · rfl
      · exact False.elim (afterU last)
      · exact False.elim (afterU (later last (by decide)))
    · rintro rfl
      exact ⟨by decide,throughT⟩

theorem no_finish (bound : Residual (normSq D)) (afterT : Past (normSq T) R) :
    ¬ Ends R q := by
  intro h
  have cap := unmasked bound (by decide)
  exact afterT (later h.2 (upper cap (reached_of_site cap h.1)))

/-- To classify integer widths above 184845 it suffices for the residual
    bound to miss the next outer collar. There is no need to assume a
    particular maximizing point. -/
theorem integer_of_bound (bound : Residual m) (hit : Reached T)
    (miss : ¬ SqrtSumLE (855184847^2) m 40) {w : Nat} (high : 184845 < w) :
    Ends (ratio (inner+(w:Int)) 1) q ↔ Listed q ∧ w ≤ 184847 := by
  have small : m ≤ normSq U := by
    apply Int.le_of_not_gt
    intro gt
    have yes : SqrtSumLE (855184847^2) (normSq U) 40 := by decide
    exact miss (yes.mono (normSq_nonneg _) (by decide)
      (Int.le_refl _) (Int.le_of_lt gt) (Int.le_refl _))
  have hm := Int.le_trans (normSq_nonneg D) (minimum_D bound hit)
  have up := (integer_gap (K := 40) (r := inner) (W := inner+(w:Int))
    (by decide) (by decide) (by omega)).1
  have far : Past m (ratio (inner+(w:Int)) 1) := by
    intro h
    have lo : 855184847 ≤ inner+(w:Int) := by unfold inner; omega
    rw [ratio_sum (by omega) (by decide) hm (by decide),show (1:Int)^2 = 1 by decide,
      Int.one_mul,Int.one_mul] at h
    exact miss (h.mono hm (by decide) (sq_mono (by decide) lo) (Int.le_refl _) (Int.le_refl _))
  rw [endpoint_rule bound hit small up far,Finish,integer_finish (normSq_nonneg q)]
  have last (listed : Listed q) : lastWidth (normSq q) = 184847 := by
    rcases listed with rfl | rfl | rfl
    · exact last_T
    · exact last_U
    · exact last_V
  constructor <;> rintro ⟨h,le⟩ <;> exact ⟨h,by have := last h; omega⟩

/-- At the last two integer widths exactly T, U and V can finish.
    No larger integer width admits a finish. -/
theorem integer (bound : Residual (normSq D)) (hit : Reached T) {w : Nat} (high : 184845 < w) :
    Ends (ratio (inner+(w:Int)) 1) q ↔ Listed q ∧ w ≤ 184847 :=
  integer_of_bound bound hit (by decide) high


theorem closed_endpoints (bound : Residual (normSq D)) (hit : Reached T) (z : Point) :
    (Ends (sum (normSq V) 40) z ↔ Listed z) ∧
    (Ends (sum (normSq U) 40) z ↔ z = T ∨ z = U) ∧
    (Ends (sum (normSq T) 40) z ↔ z = T) :=
  ⟨three bound hit (sum_upward _ _) ordered.1 (fun _ _ _ h => h),
    two bound hit (sum_upward _ _) ordered.2.1 (fun _ _ _ h => h),
    one bound hit (sum_upward _ _) ordered.2.2 (fun _ _ _ h => h)⟩

/-! ## Deleting P—A and masking T, U, V

The retained graph may contain composites. The local test in ExitCheck
nevertheless forces every entry into the four to use P → A. Replacing
each excursion by P keeps every vertex in the slice.
-/

def Outside (p : Point) := Prime p ∧ ¬ Inside p
def Remaining (p q : Point) := Edge (Ring Retained inner wide) 40 p q ∧ ¬ Removed p q

def AfterCut (z : Point) := ∃ x, Inner Retained 40 inner wide x ∧ Reach Remaining x z
def CutUpper (m : Int) := ∀ z, AfterCut z → normSq z ≤ m

private theorem all_kept (e : Edge (Ring Retained inner wide) 40 p q) :
    Edge ExitCheck.WideSite 40 p q :=
  ⟨⟨e.1.1.1,e.1.2⟩,⟨e.2.1.1.1,e.2.1.2⟩,e.2.2⟩

private theorem collapse (e : Edge (Ring Retained inner wide) 40 p q) :
    Reach Remaining (project p) (project q) := by
  by_cases hp : Inside p <;> by_cases hq : Inside q <;>
    simp only [project,hp,hq,if_true,if_false]
  · exact .refl
  · obtain ⟨rfl,_⟩ := ExitCheck.entry_iff.mp ⟨hq,hp,edge_symm _ _ _ _ (all_kept e)⟩
    exact .refl
  · obtain ⟨rfl,_⟩ := ExitCheck.entry_iff.mp ⟨hp,hq,all_kept e⟩
    exact .refl
  · refine Reach.single ⟨e,?_⟩
    rintro (⟨_,rfl⟩ | ⟨rfl,_⟩)
    · exact hq (by decide)
    · exact hp (by decide)

theorem cut_iff : AfterCut q ↔ Original q ∧ ¬ Inside q := by
  constructor
  · rintro ⟨x,start,path⟩
    have last : Ring Retained inner wide q := by
      cases path with
      | refl => exact start.1
      | step _ e => exact e.1.2.1
    have outside := ExitCheck.separated (p := x) (q := q) ⟨⟨start.1.1.1,start.1.2⟩,start.2⟩
      (path.mono fun _ _ e => ⟨all_kept e.1,e.2⟩)
    exact ⟨⟨last,x,start,path.mono fun _ _ h => h.1⟩,outside⟩
  · rintro ⟨⟨_,x,start,path⟩,out⟩
    have kept := path.map project fun _ _ e => collapse e
    rw [show project x = x by exact if_neg (not_in_inner start.2),
      show project q = q by exact if_neg out] at kept
    exact ⟨x,start,kept⟩

theorem from_mask (bound : Residual m) : CutUpper (max m (normSq U)) := by
  intro y path
  obtain ⟨hit,out⟩ := cut_iff.mp path
  by_cases listed : Listed y
  · have le : normSq y ≤ normSq U := by
      rcases listed with rfl | rfl | rfl
      · exact False.elim (out (by decide))
      · exact Int.le_refl _
      · decide
    omega
  · have le := bound y hit listed
    omega

theorem bounds_iff (u : Original U) : CutUpper m ↔ Residual m ∧ normSq U ≤ m := by
  constructor
  · intro cut
    have large := cut U (cut_iff.mpr ⟨u,by decide⟩)
    refine ⟨?_,large⟩
    intro z hit other
    by_cases inside : Inside z
    · apply Int.le_trans _ large
      rcases inside with rfl | rfl | rfl | rfl
      · decide
      · decide
      · decide
      · exact False.elim (other (by decide))
    exact cut z (cut_iff.mpr ⟨hit,inside⟩)
  · rintro ⟨mask,le⟩
    simpa only [show max m (normSq U) = m by omega] using from_mask mask

theorem maxima (bound : Residual (normSq D)) (hit : Reached T) :
    (Original D ∧ ¬ Listed D) ∧ (CutUpper (normSq U) ∧ AfterCut U) ∧
      Maximum Retained 40 inner wide (normSq T) := by
  obtain ⟨u,_,d⟩ := branches hit
  have cut : CutUpper (normSq U) := by
    rw [← show max (normSq D) (normSq U) = normSq U by decide]
    exact from_mask bound
  exact ⟨⟨retained d,by decide⟩,⟨cut,cut_iff.mpr ⟨retained u,by decide⟩⟩,
    unmasked bound (by decide),.inr ⟨T,retained hit,rfl⟩⟩

/-- The same projection in the genuine graph, keeping the whole
    resulting walk out of A, B, C and T. -/
theorem avoid (hit : Reached q) (out : ¬ Inside q) :
    Arrived Outside 40 inner wide q := by
  obtain ⟨site,x,mark,path⟩ := hit
  have reduce {u v : Point} (e : Edge (Ring Prime inner wide) 40 u v) :
      Reach (Edge (Ring Outside inner wide) 40) (project u) (project v) := by
    have original : Edge ExitCheck.WideSite 40 u v := all_kept ⟨keep e.1,keep e.2.1,e.2.2⟩
    by_cases hu : Inside u <;> by_cases hv : Inside v <;>
      simp only [project,hu,hv,if_true,if_false]
    · exact .refl
    · obtain ⟨rfl,_⟩ := ExitCheck.entry_iff.mp ⟨hv,hu,edge_symm _ _ _ _ original⟩
      exact .refl
    · obtain ⟨rfl,_⟩ := ExitCheck.entry_iff.mp ⟨hu,hv,original⟩
      exact .refl
    · exact Reach.single ⟨⟨⟨e.1.1,hu⟩,e.1.2⟩,⟨⟨e.2.1.1,hv⟩,e.2.1.2⟩,e.2.2⟩
  have moved := path.map project fun _ _ e => reduce e
  have free := not_in_inner mark.2
  rw [show project x = x by exact if_neg free,show project q = q by exact if_neg out] at moved
  exact ⟨⟨⟨site.1,out⟩,site.2⟩,x,⟨⟨⟨mark.1.1,free⟩,mark.1.2⟩,mark.2⟩,moved⟩
/-! ## Integer widths

The ordinary bound at T already suffices. The route to U gives a
crossing of the same integer width even after removing all four primes.
-/

theorem of_integer {w : Nat} (cross : Crosses Prime 40 inner (inner+(w:Int))) :
    ∃ z, Ends (ratio (inner+(w:Int)) 1) z := by
  obtain ⟨x,y,a,b,path⟩ := cross
  have lo : 0 ≤ inner + (w:Int) := by unfold inner; omega
  have site {z : Point} (h : Ring Prime inner (inner+(w:Int)) z) :
      Site (ratio (inner+(w:Int)) 1) z := by
    have ok := (inside_ratio (n := normSq z) lo (by decide : (0:Int) < 1)).mpr
      (by simpa using h.2.2)
    exact ⟨⟨⟨h.1.1.1,h.2.1,ok⟩,h.1.1.2⟩,h.1.2⟩
  refine ⟨y,⟨site b.1,x,site a.1,a.2,
    path.mono fun _ _ e => ⟨site e.1,site e.2.1,e.2.2⟩⟩,?_⟩
  exact (ratio_sum lo (by decide) (normSq_nonneg y) (by decide)).mpr (by simpa using b.2)

theorem width_upper (bound : Wide (normSq T)) {w : Nat}
    (cross : Crosses Prime 40 inner (inner+(w:Int))) : w ≤ 184847 := by
  obtain ⟨z,arrive,finish⟩ := of_integer cross
  have le := later finish (upper bound (reached_of_site bound arrive))
  rw [integer_finish (normSq_nonneg T),last_T] at le
  omega

theorem width_lower (hit : Reached T) {w : Nat} (gap : 12 < w) (fits : w ≤ 184847) :
    Crosses Outside 40 inner (inner+(w:Int)) := by
  have enough : 7 ≤ inner + (w:Int) := by unfold inner; omega
  have sq : 40 ≤ (inner+(w:Int))^2 :=
    Int.le_trans (by decide : (40:Int) ≤ 7^2) (sq_mono (by decide) enough)
  refine (nested (R := wide) (by decide) (by decide) (by omega)
    (by unfold inner wide; omega)).mpr ⟨U,avoid (branches hit).1 (by decide),?_⟩
  apply (outer_limit (by decide) sq).mp
  rw [lastWidth_exact (normSq_nonneg U) (by omega),last_U]
  omega

def Without (b : Int) : Prop :=
  Crossing (fun x y => Edge (Ring Prime inner b) 40 x y ∧ ¬ Removed x y)
    (Inner Prime 40 inner b) (Outer Prime 40 inner b)

theorem remove (cross : Crosses Outside 40 inner b) : Without b := by
  obtain ⟨x,y,a,c,path⟩ := cross
  have plain {z : Point} (h : Ring Outside inner b z) : Ring Prime inner b z := ⟨h.1.1,h.2⟩
  refine ⟨x,y,⟨plain a.1,a.2⟩,⟨plain c.1,c.2⟩,path.mono ?_⟩
  intro u v e
  refine ⟨⟨plain e.1,plain e.2.1,e.2.2⟩,?_⟩
  rintro (⟨_,rfl⟩ | ⟨rfl,_⟩)
  · exact e.2.1.1.2 (by decide)
  · exact e.1.1.2 (by decide)

theorem restore (cross : Without b) : Crosses Prime 40 inner b := by
  obtain ⟨x,y,a,c,path⟩ := cross
  exact ⟨x,y,a,c,path.mono fun _ _ h => h.1⟩

theorem widths (bound : Wide (normSq T)) (hit : Reached T) {w : Nat} (gap : 12 < w) :
    (Crosses Prime 40 inner (inner+(w:Int)) ↔ w ≤ 184847) ∧
    (Without (inner+(w:Int)) ↔ w ≤ 184847) ∧
    (Crosses Outside 40 inner (inner+(w:Int)) ↔ w ≤ 184847) :=
  ⟨⟨width_upper bound,fun h => restore (remove (width_lower hit gap h))⟩,
    ⟨fun h => width_upper bound (restore h),fun h => remove (width_lower hit gap h)⟩,
    ⟨fun h => width_upper bound (restore (remove h)),width_lower hit gap⟩⟩

/-! ## Closed real cutoffs -/

private theorem starts_below (valid : Gap 40 inner R) : Le (sum (inner^2) 40) R := by
  intro a b hb upper
  apply Classical.byContradiction
  intro fail
  apply valid.2
  intro c d hd large
  have h := sum_mono (sq_nonneg inner) (by decide : (0:Int) ≤ 40)
    (Int.le_refl _) (by decide : (40:Int) ≤ 4*40) c d hd large
  exact valid.1 a b c d hb hd upper (Int.le_of_not_gt fun gt =>
    fail (sum_upward _ _ c d a b hd hb h (Int.le_of_lt gt)))

/-- Stop at the first contact with the outer collar. The extra
    edge test L can, for instance, forbid P—A. -/
private theorem stop_at_collar {L : Point → Point → Prop}
    (gap : Gap 40 inner R) (start : Inner Prime 40 inner wide p)
    (path : Reach (fun x y => Edge (Ring Prime inner wide) 40 x y ∧ L x y) p q)
    (through : Finish R q) :
    Crossing (fun x y => Edge (Site R) 40 x y ∧ L x y)
      (fun z => Site R z ∧ Start z) (fun z => Site R z ∧ Finish R z) := by
  have mark := (root_sum (normSq_nonneg p) (sq_nonneg inner) (by decide : (0:Int) ≤ 40)).mpr start.2
  have first : Site R p :=
    ⟨⟨⟨start.1.1.1.1,start.1.2.1,fun a b hb h => mark a b hb (starts_below gap a b hb h)⟩,
      start.1.1.1.2⟩,start.1.1.2⟩
  apply Classical.byContradiction
  intro no
  have stay : Site R q ∧ Reach (fun x y => Edge (Site R) 40 x y ∧ L x y) p q := by
    clear through
    induction path with
    | refl => exact ⟨first,.refl⟩
    | @step u v _ e ih =>
      have past : Past (normSq u) R :=
        fun finish => no ⟨p,u,⟨first,start.2⟩,⟨ih.1,finish⟩,ih.2⟩
      have h := e.1.2.1
      have site : Site R v :=
        ⟨⟨⟨h.1.1.1,h.2.1,land (by decide) gap.1 past e.1.2.2.2⟩,h.1.1.2⟩,h.1.2⟩
      exact ⟨site,ih.2.step ⟨⟨ih.1,site,e.1.2.2⟩,e.2⟩⟩
  exact no ⟨p,q,⟨first,start.2⟩,⟨stay.1,through⟩,stay.2⟩

theorem sharp (bound : Wide (normSq T)) (hit : Reached T) (gap : Gap 40 inner R) :
    (∃ z, Ends R z) ↔ Le R (sum (normSq T) 40) := by
  constructor
  · rintro ⟨_,arrival,finish⟩
    exact later finish (upper bound (reached_of_site bound arrival))
  · intro last
    obtain ⟨_,p,a,path⟩ := hit
    obtain ⟨x,y,first,finish,walk⟩ := stop_at_collar (L := fun _ _ => True) gap a
      (q := T) (path.mono fun _ _ e => ⟨e,trivial⟩) last
    exact ⟨y,⟨finish.1,x,first.1,first.2,walk.mono fun _ _ e => e.1⟩,finish.2⟩

def Bypass (R : Bound) :=
  Crossing (fun x y => Edge (Site R) 40 x y ∧ ¬ Removed x y)
    (fun z => Site R z ∧ Start z) (fun z => Site R z ∧ Finish R z)

theorem sharp_bypass (bound : Residual (normSq D)) (hit : Reached T) (gap : Gap 40 inner R) :
    Bypass R ↔ Le R (sum (normSq U) 40) := by
  constructor
  · rintro ⟨x,y,first,last,path⟩
    have arr : Arrives R y := ⟨last.1,x,first.1,first.2,path.mono fun _ _ e => e.1⟩
    have reaches := reached_of_site (unmasked bound (by decide)) arr
    apply later last.2
    apply (maxima bound hit).2.1.1 y
    refine cut_iff.mpr ⟨retained reaches,?_⟩
    intro inc
    have step := LastFour.forced_entry (by decide : (40:Int) ≤ 49)
      (fun _ _ e => ⟨e.1.1.1.1.1,e.1.2.1.1.1.1,e.1.2.2⟩) (not_in_inner first.2) path inc
    exact step.2 (.inl ⟨rfl,rfl⟩)
  · intro last
    obtain ⟨_,x,first,path⟩ := avoid (branches hit).1 (by decide)
    have plain {z : Point} (h : Ring Outside inner wide z) : Ring Prime inner wide z :=
      ⟨h.1.1,h.2⟩
    refine stop_at_collar (p := x) (q := U) gap ⟨plain first.1,first.2⟩
      (path.mono ?_) last
    intro u v e
    refine ⟨⟨plain e.1,plain e.2.1,e.2.2⟩,?_⟩
    rintro (⟨_,rfl⟩ | ⟨rfl,_⟩)
    · exact e.2.1.1.2 (by decide)
    · exact e.1.1.2 (by decide)

end TileOp.Slice63
