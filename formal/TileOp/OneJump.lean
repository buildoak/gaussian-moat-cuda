import TileOp.LastFour
import TileOp.Sharp40
import TileOp.WalkArithmetic

/-!
# What changes if we remove one jump?

The extra sweep, if supplied, starts from every mark in the inner collar.
It keeps both primes P and A. Only the undirected edge between them is
missing. Its mathematical obligation is `CutUpper m` below.

The four primes A, B, C and T may have additional neighbors in the
larger graph. We use their unique exit only on **genuine prime walks**.
On those walks an excursion through the four must return to P, so we
can remove it. Thus the new upper bound controls even the *original*
walk whenever its endpoint is outside the four.

The literal coordinates apply in the canonical octant. In the full
plane a crossing can be rotated or reflected. We give the conclusion
there in folded coordinates, preserving the order of consecutive sites.
-/

namespace TileOp.OneJump
open Radial Overgraph Overgraph.Radius LastFour

abbrev inner : Int := 855000001
abbrev wide : Int := 855262145

variable {m W : Int} {R : Bound} {p q : Point} {n : Nat} {xs : List Point}

def Removed (x y : Point) : Prop := (x = P ∧ y = A) ∨ (x = A ∧ y = P)

def Remaining (x y : Point) : Prop :=
  Edge (Ring (Kept inner) inner wide) 40 x y ∧ ¬ Removed x y

/-- Numerical input. Every vertex reached from any retained inner mark
    in the wide scan with P—A deleted has squared norm at most m.
    A site attaining the reported maximum may be composite. -/
def CutUpper (m : Int) : Prop :=
  ∀ x y, Inner (Kept inner) 40 inner wide x → Reach Remaining x y → normSq y ≤ m

/-- Genuine octant primes outside the four. -/
def Outside (x : Point) : Prop := Oct GPrime x ∧ ¬ Inside x

def Reached (q : Point) : Prop := Arrived (Oct GPrime) 40 inner wide q

def ReachedOutside (q : Point) : Prop := Arrived Outside 40 inner wide q

/-- An independent positive input for a sharp result after deletion. -/
def Witness (m : Int) : Prop := ∃ q, ReachedOutside q ∧ normSq q = m

private theorem kept (h : Ring Outside inner wide p) : Ring (Kept inner) inner wide p :=
  coverage (by decide) _ ⟨h.1.1, h.2⟩

theorem exterior_upper (bound : CutUpper m) : Upper Outside 40 inner wide m := by
  rintro y ⟨_, x, start, path⟩
  apply bound x y ⟨kept start.1, start.2⟩
  apply path.mono
  intro u v e
  refine ⟨⟨kept e.1, kept e.2.1, e.2.2⟩, ?_⟩
  rintro (⟨_, rfl⟩ | ⟨rfl, _⟩)
  · exact e.2.1.1.2 (by decide)
  · exact e.1.1.2 (by decide)

/-! ## Erasing excursions

Replace each of the four sites by P and leave all other points alone.
Every original edge becomes an allowed edge or collapses to a point.
-/

def project (p : Point) := if Inside p then P else p

private theorem project_step (edge : Edge (Ring (Oct GPrime) inner wide) 40 p q) :
    Reach (Edge (Ring Outside inner wide) 40) (project p) (project q) := by
  have jump : Edge GPrime 40 p q := ⟨edge.1.1.1, edge.2.1.1.1, edge.2.2⟩
  by_cases hp : Inside p <;> by_cases hq : Inside q <;> simp only [project, hp, hq,
    if_true, if_false]
  · exact .refl
  · obtain ⟨_, _, rfl⟩ := (exit_iff (by decide : (40:Int) ≤ 49)).mp ⟨hp,hq,jump⟩
    exact .refl
  · obtain ⟨_, _, rfl⟩ := (exit_iff (by decide : (40:Int) ≤ 49)).mp
      ⟨hq,hp,edge_symm _ _ _ _ jump⟩
    exact .refl
  · exact Reach.single ⟨⟨⟨edge.1.1,hp⟩,edge.1.2⟩,⟨⟨edge.2.1.1,hq⟩,edge.2.1.2⟩,edge.2.2⟩

theorem erase_excursions (hit : Reached q) : ReachedOutside (project q) := by
  obtain ⟨_, x, hx, route⟩ := hit
  have start : Inner Outside 40 inner wide x :=
    ⟨⟨⟨hx.1.1,not_in_inner hx.2⟩,hx.1.2⟩,hx.2⟩
  have path := route.map project fun _ _ e => project_step e
  rw [show project x = x by exact if_neg (not_in_inner hx.2)] at path
  refine ⟨?_,x,start,path⟩
  generalize project q = z at path ⊢
  cases path with
  | refl => exact start.1
  | step _ edge => exact edge.2.1

theorem reach_P (hit : Reached T) : ReachedOutside P := by
  have result := erase_excursions hit
  rw [show project T = P by exact if_pos (by decide)] at result
  exact result

/-- The deletion cannot push the true maximum below P if a genuine
    route to T is available. -/
theorem minimum (bound : CutUpper m) (hit : Reached T) : normSq P ≤ m :=
  exterior_upper bound P (reach_P hit)

theorem inside_or_bounded (bound : CutUpper m) (hit : Reached q) :
    Inside q ∨ normSq q ≤ m := by
  by_cases h : Inside q
  · exact .inl h
  have le := exterior_upper bound _ (erase_excursions hit)
  rw [show project q = q by exact if_neg h] at le
  exact .inr le

/-- The route file may certify a narrower annulus. Its entire walk
    remains valid on enlarging only the outer circle. -/
theorem reached_of_walk (route : Walk.Checked 40 inner W p n xs q)
    (start : SqrtSumLE (normSq p) (inner^2) 40) (within : W^2 ≤ wide^2) : Reached q := by
  have grow (z : Point) (h : Ring (Oct GPrime) inner W z) :
      Ring (Oct GPrime) inner wide z := ⟨h.1,h.2.1,Int.le_trans h.2.2 within⟩
  exact ⟨grow q route.last,p,⟨grow p route.first,start⟩,
    route.reach.mono fun u v e => ⟨grow u e.1,grow v e.2.1,e.2.2⟩⟩

/-- Use an independently checked walk to any exterior endpoint. -/
theorem witness_of_walk (route : Walk.Checked 40 inner W p n xs q)
    (start : SqrtSumLE (normSq p) (inner^2) 40) (within : W^2 ≤ wide^2)
    (out : ¬ Inside q) : Witness (normSq q) := by
  have result := erase_excursions (reached_of_walk route start within)
  rw [show project q = q by exact if_neg out] at result
  exact ⟨q,result,rfl⟩

/-- Any walk to T supplies a witness to P before the deleted jump. -/
theorem witness_P (hit : Reached T) : Witness (normSq P) := ⟨P,reach_P hit,rfl⟩

/-- A literal prefix, ending immediately before the first entry.
    The index counts jumps, as in Walk.Checked. -/
theorem first_entry (route : Walk.Checked 40 inner W p n xs q)
    (start : ¬ Inside p) (finish : Inside q) :
    ∃ i ys zs, xs = ys ++ A :: zs ∧ Walk.Checked 40 inner W p i ys P ∧
      ∀ z ∈ p :: ys, ¬ Inside z := by
  induction route with
  | stop => exact False.elim (start finish)
  | @jump u v z _ tail edge _ ih =>
    by_cases hv : Inside v
    · have jump : Edge GPrime 40 u v := ⟨edge.1.1.1,edge.2.1.1.1,edge.2.2⟩
      obtain ⟨_,rfl,rfl⟩ := (exit_iff (by decide : (40:Int) ≤ 49)).mp
        ⟨hv,start,edge_symm _ _ _ _ jump⟩
      exact ⟨0,[],tail,rfl,.stop edge.1,by simpa using start⟩
    · obtain ⟨i,ys,zs,eq,prefixRoute,clear⟩ := ih hv finish
      refine ⟨i+1,v::ys,zs,by rw [eq]; rfl,.jump edge prefixRoute,?_⟩
      intro x hx
      rcases List.mem_cons.mp hx with rfl | h
      · exact start
      · exact clear x h

/-! ## Real radii and arbitrary routes

A radius is represented by its rational upper bounds, as in Sharp40.
Thus Le R (sum m 40) includes equality. Past m R is the strict reverse.
-/

def Past (m : Int) (R : Bound) := ¬ Le R (sum m 40)

def Start (x : Point) := SqrtSumLE (normSq x) (inner^2) 40

def Finish (R : Bound) (y : Point) := Le R (sum (normSq y) 40)

private theorem before (finish : Finish R q) (le : normSq q ≤ m) :
    Le R (sum m 40) := by
  have bound := sum_mono (normSq_nonneg q) (by decide : (0:Int) ≤ 40) le (Int.le_refl 40)
  exact fun a b hb h => finish a b hb (bound a b hb h)

theorem must_end_inside (bound : CutUpper m) (far : Past m R)
    (hit : Reached q) (finish : Finish R q) : Inside q :=
  (inside_or_bounded bound hit).resolve_right (fun le => far (before finish le))

/-- Once the outer radius is strictly beyond √N(C) + √40, only T
    among the four can finish. The equality case is dealt with below. -/
theorem only_T (far : Past (normSq C) R) (hit : Inside q) (finish : Finish R q) : q = T := by
  have h : q = T ∨ normSq q ≤ normSq C := by
    rcases hit with rfl | rfl | rfl | rfl <;> decide
  exact h.resolve_right fun le => far (before finish le)

private theorem in_wide (cap : Le R (ratio wide 1)) (site : Vertex inner R p) :
    Ring GPrime inner wide p := by
  have h : Le (root (normSq p)) (ratio wide 1) :=
    fun a b hb hi => site.2.2 a b hb (cap a b hb hi)
  have le := (inside_ratio (by decide : 0 ≤ wide) (by decide : (0:Int) < 1)).mp h
  exact ⟨site.1,site.2.1,by simpa using le⟩

theorem folded_reached (cap : Le R (ratio wide 1)) (first : Vertex inner R p)
    (start : Start p) (last : Vertex inner R q) (path : Reach (Edge (Vertex inner R) 40) p q) :
    Reached (fold q) := by
  have lift := fun z => (gprime_fold z).mpr
  have ring : Reach (Edge (Ring GPrime inner wide) 40) p q :=
    path.mono fun _ _ e => ⟨in_wide cap e.1,in_wide cap e.2.1,e.2.2⟩
  exact ⟨fold_ring lift (in_wide cap last),fold p,
    ⟨fold_ring lift (in_wide cap first),by rw [normSq_fold]; exact start⟩,
    ring.map fold fun _ _ e => fold_step lift e⟩

/-- E may record exactly the directed jumps of one full-plane walk.
    The entry jump is an actual jump of the walk, in the forward direction.
    Folding cannot have shortened it, since it still has squared length 40. -/
theorem forced_full {E : Point → Point → Prop} (bound : CutUpper m)
    (far : Past m R) (cap : Le R (ratio wide 1))
    (steps : ∀ u v, E u v → Edge (Vertex inner R) 40 u v)
    (first : Vertex inner R p) (start : Start p)
    (last : Vertex inner R q) (finish : Finish R q) (path : Reach E p q) :
    Inside (fold q) ∧ ∃ u v, E u v ∧ fold u = P ∧ fold v = A ∧ distSq u v = 40 := by
  have hit := folded_reached cap first start last (path.mono steps)
  have ends : Finish R (fold q) := by unfold Finish; rw [normSq_fold]; exact finish
  have inside := must_end_inside bound far hit ends
  refine ⟨inside,?_⟩
  clear hit ends finish last
  induction path with
  | refl =>
    exact False.elim (not_in_inner (by rw [normSq_fold]; exact start) inside)
  | @step u v _ e ih =>
    by_cases hu : Inside (fold u)
    · exact ih hu
    have jump := steps u v e
    have ne : fold u ≠ fold v := fun eq => hu (eq.symm ▸ inside)
    have image : Edge GPrime 40 (fold u) (fold v) :=
      ⟨(gprime_fold u).mpr jump.1.1,(gprime_fold v).mpr jump.2.1.1,ne,
       Int.le_trans (fold_nonexpansive _ _) jump.2.2.2⟩
    obtain ⟨_,toA,fromP⟩ := (exit_iff (by decide : (40:Int) ≤ 49)).mp
      ⟨inside,hu,edge_symm _ _ _ _ image⟩
    have lower := fold_nonexpansive u v
    rw [fromP,toA,show distSq P A = 40 by decide] at lower
    exact ⟨u,v,e,fromP,toA,Int.le_antisymm jump.2.2.2 lower⟩

private theorem sequence (last : (p :: xs).getLast? = some q) :
    Reach (fun u v => [u,v] <:+: p :: xs) p q := by
  induction xs generalizing p with
  | nil =>
    rw [List.getLast?_singleton] at last
    obtain rfl := Option.some.inj last
    exact .refl
  | cons x tail ih =>
    rw [List.getLast?_cons_cons] at last
    have step : [p,x] <:+: p :: x :: tail := ⟨[],tail,rfl⟩
    exact (Reach.single (e := fun u v => [u,v] <:+: p :: x :: tail) step).trans
      ((ih last).mono fun _ _ h => List.infix_cons h)

/-- List form in the full plane. The map keeps every position, even if
    two consecutive points elsewhere fold onto the same site. -/
theorem full_walk (bound : CutUpper m) (far : Past m R) (cap : Le R (ratio wide 1))
    (steps : ∀ u v, [u,v] <:+: p :: xs → Edge (Vertex inner R) 40 u v)
    (first : Vertex inner R p) (start : Start p)
    (last : Vertex inner R q) (finish : Finish R q)
    (ends : (p :: xs).getLast? = some q) :
    Inside (fold q) ∧ [P,A] <:+: (p :: xs).map fold := by
  obtain ⟨hit,u,v,jump,x,y,_⟩ :=
    forced_full bound far cap steps first start last finish (sequence ends)
  exact ⟨hit,by simpa [x,y] using jump.map fold⟩

private theorem fixed (h : 0 ≤ p.1 ∧ p.1 ≤ p.2) : fold p = p := by
  rw [fold_formula]
  apply Prod.ext <;> dsimp <;> omega

/-- The same statement in the canonical octant gives the literal ordered
    pair P, A in consecutive positions, even for walks with repetitions. -/
theorem octant_walk (bound : CutUpper m) (far : Past m R) (cap : Le R (ratio wide 1))
    (steps : ∀ u v, [u,v] <:+: p :: xs → Edge (Vertex inner R) 40 u v)
    (first : Vertex inner R p) (start : Start p)
    (last : Oct (Vertex inner R) q) (finish : Finish R q)
    (ends : (p :: xs).getLast? = some q)
    (octant : ∀ z ∈ p :: xs, 0 ≤ z.1 ∧ z.1 ≤ z.2) :
    Inside q ∧ [P,A] <:+: p :: xs := by
  have h := full_walk bound far cap steps first start last.1 finish ends
  have eq : (p :: xs).map fold = (p :: xs).map id :=
    List.map_congr_left fun z hz => fixed (octant z hz)
  rw [fixed last.2,eq,List.map_id] at h
  exact h

/-! ## How far can we get after deleting the edge?

This part distinguishes a bound from an attained bound. The former
suffices to force the jump. To locate the last crossing without it we
also need a genuine walk to the claimed squared norm.
-/

def Site (R : Bound) := Oct (Vertex inner R)

def Arrives (R : Bound) (y : Point) : Prop :=
  Site R y ∧ ∃ x, Site R x ∧ Start x ∧ Reach (Edge (Site R) 40) x y

def Ends (R : Bound) (y : Point) : Prop := Arrives R y ∧ Finish R y

/-- This predicate deletes the edge in the genuine graph at the chosen
    radius. The numerical hypothesis CutUpper uses the larger graph. -/
def Without (R : Bound) : Prop :=
  Crossing (fun x y => Edge (Site R) 40 x y ∧ ¬ Removed x y)
    (fun x => Site R x ∧ Start x) (fun y => Site R y ∧ Finish R y)

theorem reached_of_arrival (cap : Le R (ratio wide 1)) (hit : Arrives R q) : Reached q := by
  obtain ⟨last,x,first,start,path⟩ := hit
  have real := folded_reached cap first.1 start last.1
    (path.mono fun _ _ e => ⟨e.1.1,e.2.1.1,e.2.2⟩)
  rw [fixed last.2] at real
  exact real

theorem without_upper (bound : CutUpper m) (cap : Le R (ratio wide 1))
    (hit : Without R) : Le R (sum m 40) := by
  obtain ⟨x,y,⟨first,start⟩,⟨last,finish⟩,route⟩ := hit
  have arrived : Arrives R y := ⟨last,x,first,start,route.mono fun _ _ e => e.1⟩
  apply before finish
  apply (inside_or_bounded bound (reached_of_arrival cap arrived)).resolve_left
  intro inside
  have input := forced_entry (by decide : (40:Int) ≤ 49)
    (fun _ _ e => ⟨e.1.1.1.1,e.1.2.1.1.1,e.1.2.2⟩) (not_in_inner start) route inside
  exact input.2 (.inl ⟨rfl,rfl⟩)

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

/-- A wide witness need not lie wholly in a narrower annulus. Stop at
    the first contact with its outer collar. The next jump from a point
    strictly before that collar cannot overshoot the circle. -/
theorem without_of_witness (proof : Witness m) (up : Upward R)
    (large : Le (sum (inner^2) 40) R) (outer : Le R (sum m 40)) : Without R := by
  obtain ⟨z,⟨wideSite,x,hx,path⟩,rfl⟩ := proof
  have small := (root_sum (normSq_nonneg x) (sq_nonneg inner) (by decide : (0:Int) ≤ 40)).mpr hx.2
  have first : Site R x :=
    ⟨⟨hx.1.1.1.1,hx.1.2.1,fun a b hb h => small a b hb (large a b hb h)⟩,hx.1.1.1.2⟩
  by_cases done : Without R
  · exact done
  have keep : Site R z ∧ Reach (fun u v => Edge (Site R) 40 u v ∧ ¬ Removed u v) x z := by
    clear outer wideSite
    induction path with
    | refl => exact ⟨first,.refl⟩
    | @step u v _ e ih =>
      have ahead : Past (normSq u) R :=
        fun finish => done ⟨x,u,⟨first,hx.2⟩,⟨ih.1,finish⟩,ih.2⟩
      have site : Site R v :=
        ⟨⟨e.2.1.1.1.1,e.2.1.2.1,land (by decide) up ahead e.2.2.2⟩,e.2.1.1.1.2⟩
      refine ⟨site,ih.2.step ⟨⟨ih.1,site,e.2.2⟩,?_⟩⟩
      rintro (⟨_,rfl⟩ | ⟨rfl,_⟩)
      · exact e.2.1.1.2 (by decide)
      · exact e.1.1.2 (by decide)
  exact ⟨x,z,⟨first,hx.2⟩,⟨keep.1,outer⟩,keep.2⟩

/-- Exact real cutoff for crossing without P—A, throughout the scan. -/
theorem sharp_without (bound : CutUpper m) (proof : Witness m)
    (valid : Gap 40 inner R) (cap : Le R (ratio wide 1)) :
    Without R ↔ Le R (sum m 40) :=
  ⟨without_upper bound cap,without_of_witness proof valid.1 (starts_below valid)⟩

/-- The equality case is a crossing, independent of the numerical upper bound. -/
theorem at_equality (proof : Witness m) : Without (sum m 40) := by
  have low : inner^2 ≤ m := by
    obtain ⟨_,hit,rfl⟩ := proof
    exact hit.1.2.1
  exact without_of_witness proof (sum_upward _ _)
    (sum_mono (sq_nonneg inner) (by decide) low (Int.le_refl _)) fun _ _ _ h => h

/-! ## Which of the four can be the last point?

Beyond the new cutoff every possible endpoint is in the four. Conversely,
a witness to T gives a walk to P avoiding the four. Every point of that
walk has norm at most m. Hence it fits inside any circle past the cutoff,
and the short outward routes from P give every eligible endpoint.
-/

private theorem smaller {a b : Int} (hb : 0 ≤ b) (le : a ≤ b) (fits : Le (root b) R) :
    Le (root a) R :=
  fun s t ht h => (root_iff hb).mpr le s t ht (fits s t ht h)

private theorem prefix_to_P (bound : CutUpper m) (hit : Reached T)
    (fits : Le (root m) R) : Arrives R P := by
  obtain ⟨_,x,first,path⟩ := reach_P hit
  have keep (z : Point) (site : Ring Outside inner wide z)
      (route : Reach (Edge (Ring Outside inner wide) 40) x z) : Site R z := by
    have le := exterior_upper bound z ⟨site,x,first,route⟩
    exact ⟨⟨site.1.1.1,site.2.1,smaller (Int.le_trans (normSq_nonneg _) le) le fits⟩,site.1.1.2⟩
  refine ⟨keep P (reach_P hit).1 path,x,keep x first.1 .refl,first.2,?_⟩
  generalize P = z at path ⊢
  induction path with
  | refl => exact .refl
  | @step u v route e ih =>
    exact ih.step ⟨keep u e.1 route,keep v e.2.1 (route.step e),e.2.2⟩

private theorem extend (hit : Arrives R p) (inside : Inside q) (fits : Le (root (normSq q)) R)
    (ne : p ≠ q) (step : distSq p q ≤ 40) : Arrives R q := by
  obtain ⟨u,x,first,start,route⟩ := hit
  have side : inner^2 ≤ normSq q ∧ 0 ≤ q.1 ∧ q.1 ≤ q.2 := by
    rcases inside with rfl | rfl | rfl | rfl <;> decide
  have v : Site R q := ⟨⟨prime_inside inside,side.1,fits⟩,side.2⟩
  exact ⟨v,x,first,start,route.step ⟨u,v,ne,step⟩⟩

theorem inside_reachable (bound : CutUpper m) (hit : Reached T)
    (prefixFits : Le (root m) R) (inside : Inside q) (fits : Le (root (normSq q)) R) :
    Arrives R q := by
  have first := prefix_to_P bound hit prefixFits
  have le : normSq A ≤ normSq q := by
    rcases inside with rfl | rfl | rfl | rfl <;> decide
  have a : Arrives R A := extend first (by decide) (smaller (normSq_nonneg _) le fits)
    (by decide) (by decide)
  rcases inside with rfl | rfl | rfl | rfl
  · exact a
  · exact extend a (by decide) fits (by decide) (by decide)
  · exact extend a (by decide) fits (by decide) (by decide)
  · have b : Arrives R B := extend a (by decide)
      (smaller (normSq_nonneg T) (by decide) fits) (by decide) (by decide)
    exact extend b (by decide) fits (by decide) (by decide)

private theorem past_fits (bound : CutUpper m) (hit : Reached T) (up : Upward R)
    (far : Past m R) : Le (root m) R := by
  have hm := Int.le_trans (normSq_nonneg P) (minimum bound hit)
  intro a b hb h
  apply Classical.byContradiction
  intro no
  apply far
  intro c d hd top
  apply up a b c d hb hd h
  apply Int.le_of_not_gt
  intro gt
  have before := sum_upward _ _ c d a b hd hb top (Int.le_of_lt gt)
  exact no ((root_sum hm hm (by decide : (0:Int) ≤ 40)).mpr
    (.inl (by omega)) a b hb before)

/-- Both inequalities matter. A putative endpoint may still be beyond
    the current circle, or may already be too far inside it. -/
theorem ends_iff (bound : CutUpper m) (hit : Reached T)
    (up : Upward R) (far : Past m R) (cap : Le R (ratio wide 1)) :
    Ends R q ↔ Inside q ∧ Le (root (normSq q)) R ∧ Finish R q := by
  constructor
  · rintro ⟨arr,finish⟩
    exact ⟨must_end_inside bound far (reached_of_arrival cap arr) finish,
      arr.1.1.2.2,finish⟩
  · rintro ⟨inside,fits,finish⟩
    exact ⟨inside_reachable bound hit (past_fits bound hit up far) inside fits,finish⟩

/-- At the exact real cutoff of C, a walk can still end at C whenever
    the exterior bound is at most its norm. -/
theorem at_C (bound : CutUpper m) (hit : Reached T) (le : m ≤ normSq C) :
    Ends (sum (normSq C) 40) C := by
  have fits : Le (root (normSq C)) (sum (normSq C) 40) :=
    (root_sum (normSq_nonneg _) (normSq_nonneg _) (by decide)).mpr (by decide)
  exact ⟨inside_reachable bound hit (smaller (normSq_nonneg _) le fits)
    (by decide) fits,fun _ _ _ h => h⟩

/-- Above both cutoffs, T is the only possible endpoint until the
    last crossing, which includes equality at √N(T) + √40. -/
theorem top_interval (bound : CutUpper m) (hit : Reached T)
    (up : Upward R) (far : Past m R) (beyond : Past (normSq C) R)
    (cap : Le R (ratio wide 1)) :
    Ends R q ↔ q = T ∧ Le R (sum (normSq T) 40) := by
  rw [ends_iff bound hit up far cap]
  constructor
  · rintro ⟨inside,_,finish⟩
    obtain rfl := only_T beyond inside finish
    exact ⟨rfl,finish⟩
  · rintro ⟨rfl,finish⟩
    exact ⟨by decide,land (by decide) up beyond (by decide : distSq C T ≤ 40),finish⟩

/-- The deleted-edge bound, if no larger than the norm of T, also
    suffices for the original crossing question throughout the scan. -/
theorem sharp_original (bound : CutUpper m) (small : m ≤ normSq T)
    (hit : Reached T) (valid : Gap 40 inner R) (cap : Le R (ratio wide 1)) :
    Across 40 inner R ↔ Le R (sum (normSq T) 40) := by
  constructor
  · rintro ⟨x,y,⟨first,start⟩,⟨last,finish⟩,path⟩
    have arrived := folded_reached cap first start last path
    apply before (q := y) finish
    rw [← normSq_fold y]
    rcases inside_or_bounded bound arrived with inside | le
    · generalize fold y = z at inside ⊢
      rcases inside with rfl | rfl | rfl | rfl <;> decide
    · exact Int.le_trans le small
  · exact from_norm (by decide) valid ⟨wide,T,hit,rfl⟩

/-! ## Integer widths

Given m, take the integer square root and add six. A single test
decides whether one more unit fits. Subtract the inner radius only
after this test. The result counts units beyond that circle.
-/

def lastWidth (m : Int) : Int :=
  WalkArithmetic.cutoff m (Grid.floorRoot m.toNat) 40 - inner

theorem lastWidth_exact {w : Int} (hm : 0 ≤ m) (hw : 0 ≤ inner + w) :
    SqrtSumLE ((inner + w)^2) m 40 ↔ w ≤ lastWidth m := by
  obtain ⟨lo,hi⟩ := Grid.margin_spec hm
  rw [WalkArithmetic.cutoff_exact (Int.natCast_nonneg _) lo hi (by decide) (by decide) hw]
  unfold lastWidth
  omega

private theorem by_neighbors {k : Int} (hm : 0 ≤ m) (hk : 0 ≤ inner + k)
    (lo : SqrtSumLE ((inner + k)^2) m 40)
    (hi : ¬ SqrtSumLE ((inner + k + 1)^2) m 40) : lastWidth m = k := by
  have a := (lastWidth_exact hm hk).mp lo
  rw [Int.add_assoc] at hi
  have b : ¬ k + 1 ≤ lastWidth m :=
    fun h => hi ((lastWidth_exact hm (by omega : 0 ≤ inner + (k+1))).mpr h)
  omega

theorem last_P : lastWidth (normSq P) = 184832 :=
  by_neighbors (by decide) (by decide) (by decide) (by decide)

theorem last_A : lastWidth (normSq A) = 184838 :=
  by_neighbors (by decide) (by decide) (by decide) (by decide)

theorem last_B : lastWidth (normSq B) = 184842 :=
  by_neighbors (by decide) (by decide) (by decide) (by decide)

theorem last_C : lastWidth (normSq C) = 184843 :=
  by_neighbors (by decide) (by decide) (by decide) (by decide)

theorem last_T : lastWidth (normSq T) = 184847 :=
  by_neighbors (by decide) (by decide) (by decide) (by decide)

variable {w : Nat}

private theorem in_scan (cap : w ≤ 262144) : Le (ratio (inner+(w:Int)) 1) (ratio wide 1) := by
  intro a b hb h
  unfold ratio at *
  have le : inner+(w:Int) ≤ wide := by unfold inner wide; omega
  exact Int.le_trans (Int.mul_le_mul_of_nonneg_right le (Int.le_of_lt hb)) h

theorem integer_finish (hm : 0 ≤ m) (w : Nat) :
    Le (ratio (inner+(w:Int)) 1) (sum m 40) ↔ (w:Int) ≤ lastWidth m := by
  have lo : 0 ≤ inner+(w:Int) := by unfold inner; omega
  rw [ratio_sum lo (by decide) hm (by decide),show (1:Int)^2 = 1 by decide,
    Int.one_mul,Int.one_mul,lastWidth_exact hm lo]

theorem integer_without (bound : CutUpper m) (proof : Witness m)
    (gap : 12 < w) (cap : w ≤ 262144) :
    Without (ratio (inner+(w:Int)) 1) ↔ (w:Int) ≤ lastWidth m := by
  have hm : 0 ≤ m := by
    obtain ⟨z,_,rfl⟩ := proof
    exact normSq_nonneg z
  exact (sharp_without bound proof (integer_gap (by decide) (by decide) (by omega))
    (in_scan cap)).trans (integer_finish hm w)

/-- A checkable path at an integer width strictly above the exterior
    cutoff must use P → A in that order and must finish in the four.
    Beyond the cutoff of C its last point is forced as well. -/
theorem checked_crossing (bound : CutUpper m) (hm : 0 ≤ m)
    (cap : w ≤ 262144) (far : lastWidth m < (w:Int))
    (route : Walk.Checked 40 inner (inner+(w:Int)) p n xs q)
    (start : Start p) (finish : SqrtSumLE ((inner+(w:Int))^2) (normSq q) 40) :
    [P,A] <:+: p :: xs ∧ Inside q ∧ (184843 < w → q = T) := by
  have lo : 0 ≤ inner+(w:Int) := by unfold inner; omega
  have le : inner+(w:Int) ≤ wide := by unfold inner wide; omega
  have arrived := reached_of_walk route start (sq_mono lo le)
  have outer : Finish (ratio (inner+(w:Int)) 1) q :=
    (integer_finish (normSq_nonneg q) w).mpr ((lastWidth_exact (normSq_nonneg q) lo).mp finish)
  have beyond : Past m (ratio (inner+(w:Int)) 1) :=
    fun h => Int.not_le.mpr far ((integer_finish hm w).mp h)
  have inside := must_end_inside bound beyond arrived outer
  refine ⟨checked_entry (by decide) route (not_in_inner start) inside,inside,?_⟩
  intro high
  apply only_T _ inside outer
  intro h
  have := (integer_finish (normSq_nonneg C) w).mp h
  rw [last_C] at this
  omega

/-! ## The possible endpoints as the width increases

This is conditional on the width being past the exterior cutoff.
The geometry of the four alone does not determine that cutoff.
-/

private theorem integer_window {a b : Nat}
    (low : (inner + (a:Int) - 1)^2 < normSq p)
    (high : normSq p ≤ (inner + (a:Int))^2) (last : lastWidth (normSq p) = b) (w : Nat) :
    Le (root (normSq p)) (ratio (inner+(w:Int)) 1) ∧
    Finish (ratio (inner+(w:Int)) 1) p ↔ a ≤ w ∧ w ≤ b := by
  have ha : 0 ≤ inner+(a:Int) := by unfold inner; omega
  have hw : 0 ≤ inner+(w:Int) := by unfold inner; omega
  rw [Finish,integer_finish (normSq_nonneg p),last,inside_ratio hw (by decide),
    show (1:Int)^2 = 1 by decide,Int.one_mul]
  constructor
  · rintro ⟨fits,le⟩
    refine ⟨Nat.le_of_not_gt ?_,by omega⟩
    intro lt
    have := sq_mono hw (show inner+(w:Int) ≤ inner+(a:Int)-1 by omega)
    omega
  · rintro ⟨lo,hi⟩
    exact ⟨Int.le_trans high (sq_mono ha (by omega)),by omega⟩

/-- This table applies strictly past the cutoff of the modified graph.
    The lower ends come from being inside the circle. The upper ends
    come from touching its outer collar. -/
theorem integer_endpoints (bound : CutUpper m) (hit : Reached T)
    (gap : 12 < w) (cap : w ≤ 262144) (high : lastWidth m < (w:Int)) :
    Ends (ratio (inner+(w:Int)) 1) q ↔
      (q = A ∧ 184832 ≤ w ∧ w ≤ 184838) ∨ (q = B ∧ 184836 ≤ w ∧ w ≤ 184842) ∨
      (q = C ∧ 184838 ≤ w ∧ w ≤ 184843) ∨ (q = T ∧ 184842 ≤ w ∧ w ≤ 184847) := by
  have hm := Int.le_trans (normSq_nonneg P) (minimum bound hit)
  have far : Past m (ratio (inner+(w:Int)) 1) :=
    fun x => Int.not_le.mpr high ((integer_finish hm w).mp x)
  have valid := integer_gap (K := 40) (r := inner) (W := inner+(w:Int))
    (by decide) (by decide) (by omega)
  rw [ends_iff bound hit valid.1 far (in_scan cap)]
  have a := integer_window (p := A) (a := 184832) (b := 184838) (by decide) (by decide) last_A w
  have b := integer_window (p := B) (a := 184836) (b := 184842) (by decide) (by decide) last_B w
  have c := integer_window (p := C) (a := 184838) (b := 184843) (by decide) (by decide) last_C w
  have t := integer_window (p := T) (a := 184842) (b := 184847) (by decide) (by decide) last_T w
  constructor
  · rintro ⟨rfl | rfl | rfl | rfl,yes⟩
    · exact .inl ⟨rfl,a.mp yes⟩
    · exact .inr (.inl ⟨rfl,b.mp yes⟩)
    · exact .inr (.inr (.inl ⟨rfl,c.mp yes⟩))
    · exact .inr (.inr (.inr ⟨rfl,t.mp yes⟩))
  · rintro (⟨rfl,h⟩ | ⟨rfl,h⟩ | ⟨rfl,h⟩ | ⟨rfl,h⟩)
    · exact ⟨by decide,a.mpr h⟩
    · exact ⟨by decide,b.mpr h⟩
    · exact ⟨by decide,c.mpr h⟩
    · exact ⟨by decide,t.mpr h⟩

/-- Equality at √N(P) + √40 is on the side that needs no P—A. -/
theorem at_P (hit : Reached T) : Without (sum (normSq P) 40) :=
  at_equality (witness_P hit)

/-- Twelve digits after the decimal point, as a strict lower bound
    and a weak upper bound for the real outer radius √N(p) + √40. -/
def Bracket (p : Point) (a : Int) : Prop :=
  ¬ sum (normSq p) 40 a (10^12) ∧ sum (normSq p) 40 (a+1) (10^12)

theorem decimals :
    Bracket P 855184833383504137489 ∧ Bracket A 855184839016350569881 ∧
    Bracket B 855184843258840960620 ∧ Bracket C 855184844649197011946 ∧
    Bracket T 855184848915494814941 := by
  refine ⟨?_,?_,?_,?_,?_⟩ <;>
    unfold Bracket <;>
    rw [sum_iff (normSq_nonneg _) (by decide) (by decide),
      sum_iff (normSq_nonneg _) (by decide) (by decide)] <;> decide

end TileOp.OneJump
