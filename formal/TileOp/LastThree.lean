import TileOp.LastMetre

/-!
# Which points can still finish?

Keep every site and every jump. Ignore exactly T, U and V **only when
taking the maximum**. In particular any route through them still counts.
What is the farthest remaining site we can reach?

On the way to V, turn at H and take three jumps instead of one.
The resulting walk forces the residual maximum to be at least N(D).
The converse is a separate input, the bound `Residual (normSq D)`.

The proof counts possible last sites in the canonical octant. It does
not count walks. Many walks can share the same endpoint.
-/

namespace TileOp.LastThree
open Radial Lucas LastFour OneJump LastMetre Overgraph Overgraph.Radius

/-- As before, shifts are relative to T. -/
def D := shift 48 (-50)

private def firstD := shift 46 (-58)
private def secondD := shift 48 (-52)

def viaD := viaH ++ [firstD,secondD,D]

theorem norm_D : normSq D = 731341111580925089 := by decide

theorem below_V : normSq D < normSq V := by decide

theorem four_distinct : [T,U,V,D].Nodup := by decide

theorem bracket_D : Bracket D 855184846918052445851 := by
  unfold Bracket
  rw [sum_iff (normSq_nonneg _) (by decide) (by decide),
    sum_iff (normSq_nonneg _) (by decide) (by decide)]
  decide

theorem last_D : lastWidth (normSq D) = 184845 :=
  last_by_tests (w := 184845) (by decide) (by decide)

/-! ## The three new prime certificates -/

set_option maxRecDepth 4096

private def p2 := certify 2 1 [] rfl
private def p3 := certify 3 2 [p2] rfl
private def p5 := certify 5 2 [p2, p2] rfl
private def p7 := certify 7 3 [p2, p3] rfl
private def p11 := certify 11 2 [p2, p5] rfl
private def p13 := certify 13 2 [p2, p2, p3] rfl
private def p19 := certify 19 2 [p2, p3, p3] rfl
private def p23 := certify 23 5 [p2, p11] rfl
private def p29 := certify 29 2 [p2, p2, p7] rfl
private def p31 := certify 31 3 [p2, p3, p5] rfl
private def p43 := certify 43 3 [p2, p3, p7] rfl
private def p47 := certify 47 5 [p2, p23] rfl
private def p73 := certify 73 5 [p2, p2, p2, p3, p3] rfl
private def p109 := certify 109 6 [p2, p2, p3, p3, p3] rfl
private def p113 := certify 113 3 [p2, p2, p2, p2, p7] rfl
private def p151 := certify 151 6 [p2, p3, p5, p5] rfl
private def p163 := certify 163 2 [p2, p3, p3, p3, p3] rfl
private def p251 := certify 251 6 [p2, p5, p5, p5] rfl
private def p431 := certify 431 7 [p2, p5, p43] rfl
private def p661 := certify 661 2 [p2, p2, p3, p5, p11] rfl
private def p683 := certify 683 5 [p2, p11, p31] rfl
private def p991 := certify 991 6 [p2, p3, p3, p5, p11] rfl
private def p1009 := certify 1009 11 [p2, p2, p2, p2, p3, p3, p7] rfl
private def p1873 := certify 1873 10 [p2, p2, p2, p2, p3, p3, p13] rfl
private def p23549 := certify 23549 2 [p2, p2, p7, p29, p29] rfl
private def p65993 := certify 65993 3 [p2, p2, p2, p73, p113] rfl
private def p162649 := certify 162649 26 [p2, p2, p2, p3, p3, p3, p3, p251] rfl
private def p2684587 := certify 2684587 2 [p2, p3, p19, p23549] rfl
private def p107023043 := certify 107023043 2 [p2, p7, p47, p162649] rfl
private def p318878177 := certify 318878177 3 [p2, p2, p2, p2, p2, p151, p65993] rfl
private def p30169388707 := certify 30169388707 2 [p2, p3, p1873, p2684587] rfl
private def p23061967443899 := certify 23061967443899 2 [p2, p163, p661, p107023043] rfl
private def p731341099426134949 := certify 731341099426134949 6
    [p2, p2, p3, p43, p109, p431, p30169388707] rfl
private def p731341109141823233 := certify 731341109141823233 3
    [p2, p2, p2, p2, p2, p2, p2, p2, p13, p683, p1009, p318878177] rfl
private def p731341111580925089 := certify 731341111580925089 3
    [p2, p2, p2, p2, p2, p991, p23061967443899] rfl

private theorem branch : Walk.Checked 40 855000001 855184848 H 3 [firstD,secondD,D] D := by
  have j : Ring (Oct GPrime) 855000001 855184848 firstD :=
    Walk.site_sound (c := p731341099426134949) rfl
  have k : Ring (Oct GPrime) 855000001 855184848 secondD :=
    Walk.site_sound (c := p731341109141823233) rfl
  have d : Ring (Oct GPrime) 855000001 855184848 D :=
    Walk.site_sound (c := p731341111580925089) rfl
  exact .jump ⟨to_H.last,j,by decide,by decide⟩
    (.jump ⟨j,k,by decide,by decide⟩ (.jump ⟨k,d,by decide,by decide⟩ (.stop d)))

theorem to_D : Walk.Checked 40 855000001 855184848 F 31 viaD D :=
  to_H.append branch

theorem viaD_unique : viaD.Nodup := by decide +kernel

theorem viaD_out : ∀ z ∈ viaD, ¬ Inside z := by decide +kernel

theorem reach_D_from_F (start : ReachedOutside F) : ReachedOutside D :=
  LastMetre.extend start to_D viaD_out

theorem reach_D (start : ReachedOutside P) : ReachedOutside D :=
  reach_D_from_F (reach_F start)

theorem witness_D (start : ReachedOutside P) : Witness (normSq D) := ⟨D,reach_D start,rfl⟩

/-- At D's cutoff a crossing avoiding P—A still exists. -/
theorem at_D (hit : Reached T) : Without (sum (normSq D) 40) :=
  at_equality (witness_D (reach_P hit))

variable {p q : Point} {R : Bound} {m : Int}

/-- Keep the same coordinates and jump count when all sites already
    fit inside the smaller circle. -/
theorem narrow {k r w b : Int} {n : Nat} {xs : List Point}
    (route : Walk.Checked k r w p n xs q) (fits : ∀ z ∈ p :: xs, normSq z ≤ b^2) :
    Walk.Checked k r b p n xs q := by
  induction route with
  | stop site =>
    exact .stop ⟨site.1,site.2.1,fits _ List.mem_cons_self⟩
  | jump e _ ih =>
    have next := ih (fun z hz => fits _ (List.mem_cons_of_mem _ hz))
    exact .jump ⟨⟨e.1.1,e.1.2.1,fits _ List.mem_cons_self⟩,next.first,e.2.2⟩ next

theorem to_D_small : Walk.Checked 40 855000001 855184846 F 31 viaD D :=
  narrow to_D (by decide +kernel)

/-! ## The numerical input

At a site q, record q unless it belongs to the list of three. For a
listed site record the origin, whose squared norm is zero. All steps
and collar tests still use q. The two equivalent forms below distinguish
this operation from deleting a site or an edge.
-/

def Listed (z : Point) := z = T ∨ z = U ∨ z = V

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

theorem unlisted (bound : Residual m) (hit : Reached q) (other : ¬ Listed q) :
    normSq q ≤ m := by
  obtain ⟨last,x,start,walk⟩ := hit
  have keep := coverage (by decide : 1 ≤ inner) (R := wide)
  exact bound q ⟨keep _ last,x,⟨keep _ start.1,start.2⟩,
    walk.mono fun a b e => ⟨keep a e.1,keep b e.2.1,e.2.2⟩⟩ other

theorem original (hit : ReachedOutside q) : Reached q := by
  obtain ⟨last,x,start,walk⟩ := hit
  have keep (z : Point) (h : Ring Outside inner wide z) :
      Ring (Oct GPrime) inner wide z := ⟨h.1.1,h.2⟩
  exact ⟨keep _ last,x,⟨keep _ start.1,start.2⟩,
    walk.mono fun a b e => ⟨keep a e.1,keep b e.2.1,e.2.2⟩⟩

theorem minimum_D (bound : Residual m) (hit : Reached T) : normSq D ≤ m :=
  unlisted bound (original (reach_D (reach_P hit))) (by decide)

/-- The masked maximum can also settle the question about deleting P—A.
    This proof uses no numerical input from an edge-deleted graph. -/
theorem of_residual (bound : Residual m) (small : m ≤ normSq U) : UpperU := by
  intro z hit
  by_cases h : Listed z
  · rcases h with rfl | rfl | rfl
    · exact .inl rfl
    · exact .inr (Int.le_refl _)
    · exact .inr (by decide)
  · exact .inr (Int.le_trans (unlisted bound hit h) small)

/-! ## Finishers above the residual cutoff

Beyond that cutoff the last point has to be on the list. Conversely
all three routes fit inside the circle. A listed point can finish
exactly while its outer collar still reaches the circle.
-/

private theorem listed_reached (hit : Reached T) (h : Listed q) : Reached q := by
  rcases h with rfl | rfl | rfl
  · exact hit
  · exact original (reach_U (reach_P hit))
  · exact original (reach_V (reach_P hit))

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
  have upper := of_residual bound small
  constructor
  · rintro ⟨walk,finish⟩
    have reached := reached_of_site upper walk
    exact ⟨Classical.byContradiction fun other =>
      far (later finish (unlisted bound reached other)),finish⟩
  · rintro ⟨listed,finish⟩
    have lo := minimum_D bound hit
    have step : SqrtSumLE (normSq T) (normSq D) 40 := by decide
    have fit := contains_T up far (Int.le_trans (normSq_nonneg D) lo)
      (step.mono (normSq_nonneg D) (by decide) (Int.le_refl _) lo (Int.le_refl _))
    exact ⟨arrives upper fit (listed_reached hit listed),finish⟩

/-- Right at D's cutoff at least four distinct points can finish.
    The strict lower endpoint in the next statement is necessary. -/
theorem four_at_D (upper : UpperU) (hit : Reached T) :
    (∀ z, Listed z → Ends (sum (normSq D) 40) z) ∧
    ¬ Listed D ∧ Ends (sum (normSq D) 40) D := by
  have fit : Le (root (normSq T)) (sum (normSq D) 40) :=
    (root_sum (by decide) (by decide) (by decide)).mpr (by decide)
  refine ⟨fun z hz => ⟨arrives upper fit (listed_reached hit hz),?_⟩,by decide,
    arrives upper fit (original (reach_D (reach_P hit))),fun _ _ _ h => h⟩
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
  (last_interval (of_residual bound (by decide)) hit up afterU).trans (and_iff_left throughT)

theorem no_finish (bound : Residual (normSq D)) (afterT : Past (normSq T) R) :
    ¬ Ends R q := by
  intro h
  have upper := of_residual bound (by decide)
  exact afterT (later h.2 (upper_T upper (reached_of_site upper h.1)))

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

/-! ## Four explicit finishes without an upper bound

A prefix to F and a walk to T suffice. Both are checked here against
the narrower integer circle. All four walks then also fit at the
slightly larger radius √N(D) + √40.
-/

theorem to_U_small : Walk.Checked 40 855000001 855184846 F 35 viaU U :=
  narrow to_U (by decide +kernel)

theorem to_V_small : Walk.Checked 40 855000001 855184846 F 29 viaV V :=
  narrow to_V (by decide +kernel)

variable {i n : Nat} {xs ys : List Point}

private theorem arrival_of_small (walk : Walk.Checked 40 inner 855184846 p n xs q)
    (start : Start p) (fits : Le (ratio 855184846 1) R) : Arrives R q := by
  have site {z : Point} (h : Ring (Oct GPrime) inner 855184846 z) : Site R z := by
    have ok : Le (root (normSq z)) (ratio 855184846 1) :=
      (inside_ratio (by decide) (by decide)).mpr (by simpa using h.2.2)
    exact ⟨⟨h.1.1,h.2.1,fun a b hb hi => ok a b hb (fits a b hb hi)⟩,h.1.2⟩
  exact ⟨site walk.last,p,site walk.first,start,
    walk.reach.mono fun _ _ e => ⟨site e.1,site e.2.1,e.2.2⟩⟩

theorem four_walks (toF : Walk.Checked 40 855000001 855184846 p i xs F)
    (toT : Walk.Checked 40 855000001 855184846 p n ys T) (start : Start p)
    (fits : Le (ratio 855184846 1) R) (throughD : Finish R D) :
    Ends R T ∧ Ends R U ∧ Ends R V ∧ Ends R D := by
  have finish {z : Point} (le : normSq D ≤ normSq z) : Finish R z :=
    later throughD le
  exact ⟨⟨arrival_of_small toT start fits,finish (by decide)⟩,
    ⟨arrival_of_small (toF.append to_U_small) start fits,finish (by decide)⟩,
    ⟨arrival_of_small (toF.append to_V_small) start fits,finish (by decide)⟩,
    ⟨arrival_of_small (toF.append to_D_small) start fits,throughD⟩⟩

private theorem integer_D : Finish (ratio 855184846 1) D :=
  (ratio_sum (by decide) (by decide) (by decide) (by decide)).mpr (by decide)

theorem four_at_integer (toF : Walk.Checked 40 855000001 855184846 p i xs F)
    (toT : Walk.Checked 40 855000001 855184846 p n ys T) (start : Start p) :
    Ends (ratio 855184846 1) T ∧ Ends (ratio 855184846 1) U ∧
    Ends (ratio 855184846 1) V ∧ Ends (ratio 855184846 1) D :=
  four_walks toF toT start (fun _ _ _ h => h) integer_D

theorem four_at_D_walks (toF : Walk.Checked 40 855000001 855184846 p i xs F)
    (toT : Walk.Checked 40 855000001 855184846 p n ys T) (start : Start p) :
    Ends (sum (normSq D) 40) T ∧ Ends (sum (normSq D) 40) U ∧
    Ends (sum (normSq D) 40) V ∧ Ends (sum (normSq D) 40) D :=
  four_walks toF toT start integer_D (fun _ _ _ h => h)

/-! ## The endpoints themselves

A rational between each pair of cutoffs separates the two square
roots exactly. Thus none of the intervals in the table is empty.
-/

private theorem separate {a : Int} (lo : Fits (normSq p) 40 a 10)
    (hi : ¬ Fits (normSq q) 40 a 10) : Past (normSq p) (sum (normSq q) 40) := by
  intro opposite
  have yes := (sum_iff (normSq_nonneg p) (by decide) (by decide)).mpr lo
  exact hi ((sum_iff (normSq_nonneg q) (by decide) (by decide)).mp
    (opposite _ _ (by decide) yes))

theorem ordered :
    Past (normSq D) (sum (normSq V) 40) ∧
    Past (normSq V) (sum (normSq U) 40) ∧
    Past (normSq U) (sum (normSq T) 40) :=
  ⟨separate (a := 8551848470) (by decide) (by decide),
    separate (a := 8551848483) (by decide) (by decide),
    separate (a := 8551848485) (by decide) (by decide)⟩

theorem closed_endpoints (bound : Residual (normSq D)) (hit : Reached T) (z : Point) :
    (Ends (sum (normSq V) 40) z ↔ Listed z) ∧
    (Ends (sum (normSq U) 40) z ↔ z = T ∨ z = U) ∧
    (Ends (sum (normSq T) 40) z ↔ z = T) :=
  ⟨three bound hit (sum_upward _ _) ordered.1 (fun _ _ _ h => h),
    two bound hit (sum_upward _ _) ordered.2.1 (fun _ _ _ h => h),
    one bound hit (sum_upward _ _) ordered.2.2 (fun _ _ _ h => h)⟩

/-- In units of a trillionth, a is strictly below the cutoff radius
    and a+1 is strictly above it. Subtract 855000001·10¹² for widths. -/
def StrictBracket (z : Point) (a : Int) : Prop :=
  ¬ sum (normSq z) 40 a (10^12) ∧ Past (normSq z) (ratio (a+1) (10^12))

theorem decimals :
    StrictBracket D 855184846918052445851 ∧ StrictBracket V 855184848248890810952 ∧
    StrictBracket U 855184848427444735786 ∧ StrictBracket T 855184848915494814941 := by
  refine ⟨?_,?_,?_,?_⟩ <;> unfold StrictBracket Past <;>
    rw [sum_iff (normSq_nonneg _) (by decide) (by decide),
      ratio_sum (by decide) (by decide) (normSq_nonneg _) (by decide)] <;> decide

/-! ## Counting up to symmetry

Every possible last point in the plane folds to one in the octant.
Conversely the octant walk itself is a full-plane walk. Thus the
counts above are counts of endpoint classes under signs and swaps.
-/

def FullEnd (R : Bound) (z : Point) : Prop :=
  Vertex inner R z ∧ Finish R z ∧
    ∃ x, Vertex inner R x ∧ Start x ∧ Reach (Edge (Vertex inner R) 40) x z

theorem orbit : Ends R q ↔ ∃ z, FullEnd R z ∧ fold z = q := by
  constructor
  · rintro ⟨⟨last,x,first,start,path⟩,finish⟩
    refine ⟨q,⟨last.1,finish,x,first.1,start,
      path.mono fun _ _ e => ⟨e.1.1,e.2.1.1,e.2.2⟩⟩,?_⟩
    have h := last.2
    rw [fold_formula]
    apply Prod.ext <;> dsimp <;> omega
  · rintro ⟨z,⟨last,finish,x,first,start,path⟩,rfl⟩
    have site {u : Point} (h : Vertex inner R u) : Site R (fold u) := by
      refine ⟨⟨(gprime_fold _).mpr h.1,?_⟩,fold_octant u⟩
      rw [normSq_fold]
      exact h.2
    refine ⟨⟨site last,fold x,site first,?_,path.map fold ?_⟩,?_⟩
    · unfold Start
      rw [normSq_fold]
      exact start
    · intro u v e
      by_cases eq : fold u = fold v
      · rw [eq]
        exact .refl
      exact Reach.single ⟨site e.1,site e.2.1,eq,
        Int.le_trans (fold_nonexpansive u v) e.2.2.2⟩
    · unfold Finish
      rw [normSq_fold]
      exact finish

end TileOp.LastThree
