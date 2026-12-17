import TileOp.LastThree

/-!
# The graph stays fixed while the collar moves

Move the inner circle inwards by one or two units. At outer radius
855184849 the squared jump thresholds 40 through 49 give identical
edges. The question of which vertices can finish changes twice.

The inputs play different roles. A checked walk supplies the positive
answers. The old wide scan supplies an upper bound. The finer endpoint
classification uses the residual bound obtained by omitting T, U and V
from the maximum while retaining all three in the graph.
-/

namespace TileOp.MovingCollar

open Radial Overgraph LastFour OneJump LastMetre LastThree

def start : Point := (599521883,609588812)
abbrev far : Int := 855184849
def limit (K : Int) : Int := if K ≤ 41 then 855184848 else far

def Shift (r : Int) : Prop := 854999999 ≤ r ∧ r ≤ 855000000
def Range (K : Int) : Prop := 40 ≤ K ∧ K ≤ 49

/-- This is the type of the original positive certificate. -/
abbrev Route (n : Nat) (xs : List Point) :=
  Walk.Checked 40 855000001 855184848 start n xs T

/-- The unmasked upper bound, restricted to genuine primes. -/
def Bound : Prop := ∀ z, Reached z → normSq z ≤ normSq T

/-- Possible last points, counted in the folded octant. -/
def End (K r R : Int) (z : Point) : Prop :=
  Arrived (Oct GPrime) K r R z ∧ SqrtSumLE (R ^ 2) (normSq z) K

def Phase (K : Int) (z : Point) : Prop := (42 ≤ K ∧ z = T) ∨ (48 ≤ K ∧ z = U)

variable {r R K : Int} {p q : Point} {n : Nat} {xs : List Point}

theorem of_wide (bound : Radius.Forty.Wide (normSq T)) : Bound := by
  rintro z ⟨last, x, beginAt, walk⟩
  have keep := coverage (by decide : 1 ≤ inner) (R := wide)
  exact bound z ⟨keep _ last, x, ⟨keep _ beginAt.1, beginAt.2⟩,
    walk.mono fun u v e => ⟨keep _ e.1, keep _ e.2.1, e.2.2⟩⟩

theorem of_mask (bound : Residual (normSq D)) : Bound :=
  fun _ => upper_T (of_residual bound (by decide))

private theorem radial_limits (hr : Shift r) :
    854999999^2 ≤ r^2 ∧ r^2 ≤ (855000000 : Int)^2 :=
  ⟨sq_mono (by decide) hr.1, sq_mono (Int.le_trans (by decide) hr.1) hr.2⟩

/-- Pointwise edge equality, also before folding. The only Gaussian
    primes that could support odd steps are far below this annulus. -/
theorem same_edges {P : Point → Prop} (prime : ∀ z, P z → GPrime z)
    (hr : Shift r) (hk : Range K) (R : Int) (x y : Point) :
    Edge (Ring P r R) K x y ↔ Edge (Ring P r R) 40 x y := by
  have gap := (Threshold.start49_spec (K := 49) (by decide) (by decide)).2.2.2
  rw [show Threshold.start49 49 = 40 by decide] at gap
  have away := (radial_limits hr).1
  exact Threshold.ring_edge prime (by omega) hk.1 (fun d a b => gap d a (Int.le_trans b hk.2)) x y

/-- The new mark lies at radius at most 855000000 + 7. This is
    strictly within the old outer edge of the inner collar. -/
theorem start_transfer (hr : Shift r) (hk : Range K)
    (a : SqrtSumLE (normSq p) (r^2) K) :
    normSq p ≤ 855000007^2 ∧ SqrtSumLE (normSq p) (inner^2) 40 := by
  have low : 0 ≤ K := Int.le_trans (by decide) hk.1
  have small : normSq p ≤ 855000007^2 := by
    apply Int.le_of_not_gt
    intro gt
    have bad := a.mono (sq_nonneg _) low (show 855000007^2 + 1 ≤ normSq p by omega)
      (radial_limits hr).2 hk.2
    exact (by decide : ¬ SqrtSumLE (855000007^2 + 1) (855000000^2) 49) bad
  have base : SqrtSumLE (855000007^2) (inner^2) 40 := by decide
  exact ⟨small, base.mono (sq_nonneg _) (by decide) small (Int.le_refl _) (Int.le_refl _)⟩

/-- The first point of the recorded walk still qualifies at both
    shifted radii, already at K = 40. -/
theorem start_fits (hr : Shift r) (hk : Range K) :
    SqrtSumLE (normSq start) (r^2) K := by
  have base : SqrtSumLE (normSq start) (854999999^2) 40 := by decide
  exact base.mono (sq_nonneg _) (by decide) (Int.le_refl _) (radial_limits hr).1 hk.1

/-! ## Reusing the old upper bound

At every vertex either the walk is below the old inner circle or
we have a walk to this vertex from an old inner mark. A jump from
below resets that mark. Starting afresh at each entrance handles
arbitrarily many excursions across the old inner circle.
-/

private theorem below_peak (bound : Bound) (h : normSq p < inner^2 ∨ Reached p) :
    normSq p ≤ normSq T :=
  h.elim (fun low => Int.le_trans (Int.le_of_lt low) (by decide)) (bound p)

theorem transfer (bound : Bound) (hr : Shift r) (hk : Range K)
    (arrival : Arrived (Oct GPrime) K r R q) : normSq q < inner^2 ∨ Reached q := by
  obtain ⟨_, x, mark, walk⟩ := arrival
  induction walk with
  | refl =>
    by_cases low : normSq x < inner^2
    · exact .inl low
    obtain ⟨small, transferMark⟩ := start_transfer hr hk mark.2
    have site : Ring (Oct GPrime) inner wide x :=
      ⟨mark.1.1, Int.le_of_not_gt low, Int.le_trans small (by decide)⟩
    exact .inr ⟨site, x, ⟨site, transferMark⟩, .refl⟩
  | @step u v _ e ih =>
    specialize ih e.1
    by_cases low : normSq v < inner^2
    · exact .inl low
    have close := ((same_edges (P := Oct GPrime) (fun _ h => h.1) hr hk R u v).mp e).2.2.2
    have safe : ¬ SqrtSumLE (wide^2) (normSq u) 40 := by
      intro out
      have impossible := out.mono (normSq_nonneg _) (by decide)
        (Int.le_refl _) (below_peak bound ih) (Int.le_refl _)
      exact (by decide : ¬ SqrtSumLE (wide^2) (normSq T) 40) impossible
    have site : Ring (Oct GPrime) inner wide v :=
      ⟨e.2.1.1, Int.le_of_not_gt low, Int.le_of_lt (landing_before_outer safe close)⟩
    right
    rcases ih with below | ⟨atU, z, source, prefixPath⟩
    · rw [distSq_symm] at close
      exact ⟨site, v, inner_of_witness site below close, .refl⟩
    · exact ⟨site, z, source, prefixPath.step ⟨atU, site, e.2.2.1, close⟩⟩

/-- No restriction on the proposed outer radius R. A step from a
    site below the bound cannot leave the old wide scan. -/
theorem upper (bound : Bound) (hr : Shift r) (hk : Range K) :
    Upper (Oct GPrime) K r R (normSq T) :=
  fun _ arrival => below_peak bound (transfer bound hr hk arrival)

private theorem first_finish {k : Int} {z : Point} (low : 0 ≤ K) (pos : 0 ≤ k)
    (miss : ¬ SqrtSumLE (far^2) (normSq z) (k-1))
    (hit : SqrtSumLE (far^2) (normSq z) k) : SqrtSumLE (far^2) (normSq z) K ↔ k ≤ K := by
  constructor
  · intro h
    apply Int.le_of_not_gt
    intro small
    exact miss (h.mono (normSq_nonneg _) low (Int.le_refl _) (Int.le_refl _) (by omega))
  · intro big
    exact hit.mono (normSq_nonneg _) pos (Int.le_refl _) (Int.le_refl _) big

/-- These four thresholds measure contact with the outer collar alone.
    The edge equality above stops at 49, before V or D qualifies. -/
theorem thresholds (low : 0 ≤ K) :
    (SqrtSumLE (far^2) (normSq T) K ↔ 42 ≤ K) ∧
    (SqrtSumLE (far^2) (normSq U) K ↔ 48 ≤ K) ∧
    (SqrtSumLE (far^2) (normSq V) K ↔ 51 ≤ K) ∧
    (SqrtSumLE (far^2) (normSq D) K ↔ 71 ≤ K) := by
  refine ⟨?_,?_,?_,?_⟩ <;> apply first_finish low <;> decide

theorem finish_T (hk : Range K) : SqrtSumLE (far^2) (normSq T) K ↔ 42 ≤ K :=
  (thresholds (Int.le_trans (by decide) hk.1)).1

theorem finish_U (hk : Range K) : SqrtSumLE (far^2) (normSq U) K ↔ 48 ≤ K :=
  (thresholds (Int.le_trans (by decide) hk.1)).2.1

theorem phase_upper (bound : Residual (normSq D)) (hr : Shift r) (hk : Range K)
    (last : End K r far q) : Phase K q := by
  have high : normSq V < normSq q := by
    apply Int.lt_of_not_ge
    intro le
    exact (by decide : ¬ SqrtSumLE (far^2) (normSq V) 49)
      (last.2.mono (normSq_nonneg _) (Int.le_trans (by decide) hk.1)
        (Int.le_refl _) le hk.2)
  have old : Reached q := (transfer (of_mask bound) hr hk last.1).resolve_left
    (Int.not_lt.mpr (Int.le_trans (by decide) (Int.le_of_lt high)))
  have listed : Listed q := by
    apply Classical.byContradiction
    intro other
    exact (Int.not_le.mpr high) (Int.le_trans (unlisted bound old other) (Int.le_of_lt below_V))
  rcases listed with rfl | rfl | rfl
  · exact .inl ⟨(finish_T hk).mp last.2, rfl⟩
  · exact .inr ⟨(finish_U hk).mp last.2, rfl⟩
  · exact False.elim (Int.lt_irrefl _ high)

/-! ## The same recorded landings -/

theorem moved (walk : Walk.Checked 40 inner 855184848 p n xs q)
    (hr : Shift r) (hk : Range K) (outer : 855184848 ≤ R) :
    Walk.Checked K r R p n xs q := by
  have grow {x : Point} (h : Ring (Oct GPrime) inner 855184848 x) :
      Ring (Oct GPrime) r R x :=
    ⟨h.1, Int.le_trans (radial_limits hr).2 (Int.le_trans (by decide) h.2.1),
      Int.le_trans h.2.2 (sq_mono (by decide) outer)⟩
  induction walk with
  | stop site => exact .stop (grow site)
  | jump e _ ih =>
    exact .jump ⟨grow e.1, grow e.2.1, e.2.2.1, Int.le_trans e.2.2.2 hk.1⟩ ih

theorem arrived (walk : Walk.Checked 40 inner 855184848 start n xs q)
    (hr : Shift r) (hk : Range K) (outer : 855184848 ≤ R) :
    Arrived (Oct GPrime) K r R q := by
  have path := moved walk hr hk outer
  exact ⟨path.last, start, ⟨path.first, start_fits hr hk⟩, path.reach⟩

/-- Stop just before the original walk first enters through P → A.
    At P turn onto the certified route to F and then continue to U.
    The new walk avoids all four points, including A. -/
theorem turn (route : Route n xs) :
    ∃ i ys, Walk.Checked 40 inner 855184848 start i ys U ∧
      ∀ z ∈ start :: ys, ¬ Inside z := by
  obtain ⟨j, prefixSites, _, _, prefixWalk, clean⟩ :=
    first_entry route (by decide) (by decide)
  refine ⟨_, _, (prefixWalk.append from_P).append to_U, ?_⟩
  intro z h
  rw [← List.cons_append, ← List.cons_append, List.mem_append, List.mem_append] at h
  exact h.elim (fun earlier => earlier.elim (clean z) (back_out z)) (viaU_out z)

/-- For K = 48 and 49 the turn already gives a crossing of the fixed
    annulus. This positive statement does not need an upper bound. -/
theorem bypass (route : Route n xs) (hr : Shift r) (hk : Range K) (big : 48 ≤ K) :
    ∃ i ys, Walk.Checked K r far start i ys U ∧
      Inner (Oct GPrime) K r far start ∧ Outer (Oct GPrime) K r far U ∧
      ∀ z ∈ start :: ys, ¬ Inside z := by
  obtain ⟨i, ys, alt, out⟩ := turn route
  have path := moved alt hr hk (R := far) (by decide)
  exact ⟨i, ys, path, ⟨path.first, start_fits hr hk⟩,
    ⟨path.last, (finish_U hk).mpr big⟩, out⟩

theorem phase_lower (route : Route n xs) (hr : Shift r) (hk : Range K)
    (which : Phase K q) : End K r far q := by
  rcases which with ⟨big, rfl⟩ | ⟨big, rfl⟩
  · exact ⟨arrived route hr hk (by decide), (finish_T hk).mpr big⟩
  · obtain ⟨_, _, path, _⟩ := turn route
    exact ⟨arrived path hr hk (by decide), (finish_U hk).mpr big⟩

/-- No endpoint at 40 or 41, just T from 42 to 47, and exactly T
    and U at 48 and 49. The endpoint convention is the folded octant. -/
theorem endpoints (bound : Residual (normSq D)) (route : Route n xs)
    (hr : Shift r) (hk : Range K) : End K r far q ↔ Phase K q :=
  ⟨phase_upper bound hr hk, phase_lower route hr hk⟩

private theorem crosses_iff : Crosses GPrime K r R ↔ ∃ z, End K r R z := by
  rw [gaussian_crosses_iff_octant]
  constructor
  · rintro ⟨x, y, a, b, path⟩
    exact ⟨y, ⟨b.1, x, a, path⟩, b.2⟩
  · rintro ⟨y, ⟨site, x, a, path⟩, b⟩
    exact ⟨x, y, a, ⟨site, b⟩, path⟩

theorem span (route : Route n xs) (hr : Shift r) (hk : Range K) :
    Crosses GPrime K r (limit K) := by
  have h : 855184848 ≤ limit K := by unfold limit; split <;> decide
  refine crosses_iff.mpr ⟨T, arrived route hr hk h, ?_⟩
  unfold limit
  split
  · exact (by decide : SqrtSumLE (855184848^2) (normSq T) 40).mono
      (normSq_nonneg _) (by decide) (Int.le_refl _) (Int.le_refl _) hk.1
  · exact (finish_T hk).mpr (by omega)

theorem no_larger (bound : Bound) (hr : Shift r) (hk : Range K)
    (cross : Crosses GPrime K r R) : R ≤ limit K := by
  obtain ⟨z, reached, finish⟩ := crosses_iff.mp cross
  have small := upper bound hr hk z reached
  have low : 0 ≤ K := Int.le_trans (by decide) hk.1
  unfold limit
  split
  next l =>
    apply Int.le_of_not_gt
    intro over
    have high := sq_mono (by decide : 0 ≤ far) (show far ≤ R from over)
    exact (by decide : ¬ SqrtSumLE (far^2) (normSq T) 41)
      (finish.mono (normSq_nonneg _) low high small l)
  next =>
    apply Int.le_of_not_gt
    intro over
    have high := sq_mono (by decide : 0 ≤ far + 1) (show far + 1 ≤ R from over)
    exact (by decide : ¬ SqrtSumLE ((far + 1)^2) (normSq T) 49)
      (finish.mono (normSq_nonneg _) low high small hk.2)

/-- The ordinary, unmasked bound suffices for the maximum radius. -/
theorem maximum (bound : Bound) (route : Route n xs) (hr : Shift r) (hk : Range K) :
    Crosses GPrime K r (limit K) ∧ ∀ R, Crosses GPrime K r R → R ≤ limit K :=
  ⟨span route hr hk, fun _ => no_larger bound hr hk⟩

theorem far_iff (bound : Bound) (route : Route n xs) (hr : Shift r) (hk : Range K) :
    Crosses GPrime K r far ↔ 42 ≤ K := by
  constructor
  · intro cross
    have le := no_larger bound hr hk cross
    unfold limit far at le
    split at le <;> omega
  · intro big
    exact crosses_iff.mpr ⟨T, phase_lower route hr hk (.inl ⟨big, rfl⟩)⟩

/-- The largest attainable integer width at the chosen inner radius. -/
theorem maximal_width (bound : Bound) (route : Route n xs) (hr : Shift r) (hk : Range K) :
    let w := (limit K - r).toNat
    Crosses GPrime K r (r + w) ∧ ∀ u : Nat, Crosses GPrime K r (r + u) → u ≤ w := by
  obtain ⟨attained, largest⟩ := maximum bound route hr hk
  have high := hr.2
  have l : r ≤ limit K := by unfold limit far; split <;> omega
  dsimp only
  constructor
  · rw [show r + ((limit K - r).toNat : Int) = limit K by omega]
    exact attained
  · intro u h
    have := largest _ h
    omega

theorem widths (K : Int) :
    (limit K - 855000000).toNat = (if K ≤ 41 then 184848 else 184849) ∧
    (limit K - 854999999).toNat = (if K ≤ 41 then 184849 else 184850) := by
  unfold limit
  split <;> decide

/-- In one fixed graph the answer changes from no to yes.
    The original list of landings still works at K = 42. -/
theorem flip (bound : Bound) (route : Route n xs) (hr : Shift r) :
    ¬ Crosses GPrime 41 r far ∧ Crosses GPrime 42 r far ∧
      Walk.Checked 42 r far start n xs T ∧
      Inner (Oct GPrime) 42 r far start ∧ Outer (Oct GPrime) 42 r far T := by
  have k : Range 42 := ⟨by decide, by decide⟩
  have path := moved route hr k (R := far) (by decide)
  exact ⟨fun h => (by decide : ¬ (42 : Int) ≤ 41)
      ((far_iff bound route hr ⟨by decide, by decide⟩).mp h),
    (far_iff bound route hr k).mpr (by decide), path,
    ⟨path.first, start_fits hr k⟩, ⟨path.last, (finish_T k).mpr (by decide)⟩⟩

/-! ## The compulsory jump and its full-plane interpretation -/

theorem frozen {L : Int} (hr : Shift r) (hk : Range K) (hl : Range L) (R : Int) :
    Edge (Ring GPrime r R) K = Edge (Ring GPrime r R) L := by
  funext x y
  apply propext
  have h (z : Point) : GPrime z → GPrime z := id
  exact (same_edges h hr hk R x y).trans (same_edges h hr hl R x y).symm

/-- Two actual pairs of primes in the annulus witness both ends
    of the interval, even without the long route or an upper bound. -/
theorem edge_tests (hr : Shift r) (K : Int) :
    (Edge (Ring GPrime r far) K P A ↔ 40 ≤ K) ∧
    (Edge (Ring GPrime r far) K Q C ↔ 50 ≤ K) := by
  have keep {z : Point} (prime : GPrime z) (lo : 855000000^2 ≤ normSq z)
      (hi : normSq z ≤ far^2) : Ring GPrime r far z :=
    ⟨prime, Int.le_trans (radial_limits hr).2 lo, hi⟩
  rw [show (40 : Int) = distSq P A by decide, show (50 : Int) = distSq Q C by decide]
  exact ⟨⟨fun e => e.2.2.2, fun h => ⟨keep prime_P (by decide) (by decide),
    keep (prime_inside (by decide)) (by decide) (by decide), by decide, h⟩⟩,
    ⟨fun e => e.2.2.2, fun h => ⟨keep prime_Q (by decide) (by decide),
    keep (prime_inside (by decide)) (by decide) (by decide), by decide, h⟩⟩⟩

theorem plateau (hr : Shift r) :
    Edge (Ring GPrime r far) K = Edge (Ring GPrime r far) 40 ↔ Range K := by
  constructor
  · intro eq
    have bounds := edge_tests hr K
    rw [eq, (edge_tests hr 40).1, (edge_tests hr 40).2] at bounds
    unfold Range
    omega
  · intro hk
    exact frozen hr hk ⟨by decide, by decide⟩ far

private theorem single_finish (bound : Residual (normSq D)) (hr : Shift r) (hk : Range K)
    (lt : K < 48) (a : Inner (Oct GPrime) K r far p) (b : Outer (Oct GPrime) K r far q)
    (path : Reach (Edge (Ring (Oct GPrime) r far) K) p q) : q = T := by
  rcases phase_upper bound hr hk (q := q) ⟨⟨b.1, p, a, path⟩, b.2⟩ with h | h
  · exact h.2
  · exact False.elim (Int.not_le.mpr lt h.1)

/-- Choose E to consist of the directed edges used on a particular
    octant walk. The upper bound alone forces the entry P → A. -/
theorem forced {E : Point → Point → Prop} (bound : Residual (normSq D))
    (hr : Shift r) (hk : Range K) (lt : K < 48)
    (steps : ∀ u v, E u v → Edge (Ring (Oct GPrime) r far) K u v)
    (a : Inner (Oct GPrime) K r far p) (b : Outer (Oct GPrime) K r far q)
    (path : Reach E p q) : E P A := by
  have finish := single_finish bound hr hk lt a b (path.mono steps)
  apply LastFour.forced_entry hk.2 _ (not_in_inner (start_transfer hr hk a.2).2) path
  · rw [finish]
    decide
  · intro u v edge
    have h := steps u v edge
    exact ⟨h.1.1.1, h.2.1.1.1, h.2.2⟩

theorem checked_forced (bound : Residual (normSq D))
    (hr : Shift r) (hk : Range K) (lt : K < 48)
    (a : Inner (Oct GPrime) K r far p) (b : Outer (Oct GPrime) K r far q)
    (path : Walk.Checked K r far p n xs q) : [P,A] <:+: p :: xs := by
  have finish := single_finish bound hr hk lt a b path.reach
  exact checked_entry hk.2 path (not_in_inner (start_transfer hr hk a.2).2)
    (by rw [finish]; decide)

/-- A walk in the full annulus must take the same jump up to
    signs and coordinate order. A folded step can also collapse. -/
theorem plane_forced {E : Point → Point → Prop} (bound : Residual (normSq D))
    (hr : Shift r) (hk : Range K) (lt : K < 48)
    (steps : ∀ u v, E u v → Edge (Ring GPrime r far) K u v)
    (a : Inner GPrime K r far p) (b : Outer GPrime K r far q) (path : Reach E p q) :
    ∃ x y, E x y ∧ fold x = P ∧ fold y = A := by
  let reduced (u v : Point) := Edge (Ring (Oct GPrime) r far) K u v ∧
    ∃ x y, E x y ∧ fold x = u ∧ fold y = v
  have lifts := fun z => (gprime_fold z).mpr
  have walk : Reach reduced (fold p) (fold q) := by
    apply path.map
    intro x y e
    by_cases eq : fold x = fold y
    · rw [eq]
      exact .refl
    have h := steps x y e
    exact Reach.single ⟨⟨fold_ring lifts h.1, fold_ring lifts h.2.1, eq,
      Int.le_trans (fold_nonexpansive x y) h.2.2.2⟩, x, y, e, rfl, rfl⟩
  have first : Inner (Oct GPrime) K r far (fold p) :=
    ⟨fold_ring lifts a.1, by rw [normSq_fold]; exact a.2⟩
  have last : Outer (Oct GPrime) K r far (fold q) :=
    ⟨fold_ring lifts b.1, by rw [normSq_fold]; exact b.2⟩
  exact (forced bound hr hk lt (fun _ _ h => h.1) first last walk).2

/-- The endpoint set records exactly the classes in the full plane,
    where sign changes and coordinate swaps represent the same class. -/
theorem orbit : End K r R q ↔ ∃ z, Arrived GPrime K r R z ∧
    SqrtSumLE (R^2) (normSq z) K ∧ fold z = q := by
  constructor
  · rintro ⟨⟨site,x,a,path⟩,last⟩
    refine ⟨q,⟨ring_of_octant site,x,⟨ring_of_octant a.1,a.2⟩,
      path.mono fun _ _ e => ⟨ring_of_octant e.1,ring_of_octant e.2.1,e.2.2⟩⟩,last,?_⟩
    have h := site.1.2
    rw [fold_formula]
    apply Prod.ext <;> dsimp <;> omega
  · rintro ⟨z,⟨site,x,a,path⟩,last,rfl⟩
    have lifts := fun z => (gprime_fold z).mpr
    exact ⟨⟨fold_ring lifts site,fold x,⟨fold_ring lifts a.1,by rw [normSq_fold]; exact a.2⟩,
      path.map fold (fun _ _ e => fold_step lifts e)⟩,by rw [normSq_fold]; exact last⟩

/-- Strict lower and upper bounds a trillionth apart on √N(z) + √K. -/
def Bracket (z : Point) (K a : Int) : Prop :=
  ¬ Radius.sum (normSq z) K a (10^12) ∧
  ¬ Radius.Le (Radius.ratio (a + 1) (10^12)) (Radius.sum (normSq z) K)

/-- The first line bounds the radius of the start itself. In the
    next line the K = 41 cutoff misses by just over 0.005936267962. -/
theorem decimals :
    Bracket start 0 855000004626571351809 ∧
    Bracket T 41 855184848994063732037 ∧ Bracket T 42 855184849071680193012 ∧
    Bracket U 47 855184848958544015850 ∧ Bracket U 48 855184849031092645725 ∧
    Bracket V 49 855184848924335490615 := by
  refine ⟨?_,?_,?_,?_,?_,?_⟩ <;> unfold Bracket <;>
    rw [Radius.sum_iff (normSq_nonneg _) (by decide) (by decide),
      Radius.ratio_sum (by decide) (by decide) (normSq_nonneg _) (by decide)] <;> decide

end TileOp.MovingCollar
