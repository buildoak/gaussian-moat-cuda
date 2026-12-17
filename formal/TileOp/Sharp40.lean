import TileOp.Sharp

/-!
# Exact crossing radii when the jump length is irrational

At K = 40 the last admissible outer radius from a point of squared norm
m is √m + √40. Rounding either square root early can change the answer.
The graph below uses closed real collars, represented by integer tests
on rational upper bounds. The proofs cover every 0 ≤ K ≤ 40.
-/

namespace TileOp.Overgraph.Radius
open Radial

variable {K H r R W m n a b c : Int} {p q : Point} {S T : Bound}

/-! ## Rational upper bounds for a sum of square roots

To assert √m + √K ≤ a/b, test every lower bound √x/d of that sum.
Checking √x/d ≤ a/b requires just one integer inequality. Conversely,
if u/b and v/b bound the two roots separately, their sum passes every
lower-bound test by `sqrtSumLE_iff_cuts`. This proves exactness at
equality, without a choice of floating point precision.
-/

def sum (m K : Int) : Bound := fun a b =>
  ∀ x d : Int, 0 < d → 0 ≤ x → SqrtSumLE x (d^2*m) (d^2*K) → root x (a*d) b

/-- A direct polynomial check for √m + √K ≤ a/b. The sign tests
    before each squaring are essential. -/
def Fits (m K a b : Int) : Prop :=
  0 ≤ a ∧ b^2*m + b^2*K ≤ a^2 ∧
    4*(b^2*m)*(b^2*K) ≤ (a^2 - b^2*m - b^2*K)^2

instance (m K a b : Int) : Decidable (Fits m K a b) := by
  unfold Fits
  infer_instance

/-- Equivalence with the lower-bound definition of the sum. If the
    final test fails, integer slack gives an explicit separating radical. -/
theorem sum_iff (hm : 0 ≤ m) (hk : 0 ≤ K) (hb : 0 < b) :
    sum m K a b ↔ Fits m K a b := by
  let v := a^2 - b^2*m - b^2*K
  have b2 : 0 < b^2 := by simpa using sq_strict (Int.le_refl 0) hb
  constructor
  · intro h
    have probe (x d : Int) (hx : 0 ≤ x) (hd : 0 < d)
        (test : SqrtSumLE x ((b*d)^2*m) ((b*d)^2*K)) : x ≤ d^2*a^2 := by
      have answer := (h x (b*d) (Int.mul_pos hb hd) hx test).2
      rw [show (a*(b*d))^2 = b^2*(d^2*a^2) by grind] at answer
      exact Int.le_of_mul_le_mul_left answer b2
    have pos : 0 ≤ a := by
      have h0 := (h 0 1 (by decide) (by decide) (.inl (by simp; omega))).1
      omega
    have low : b^2*m + b^2*K ≤ a^2 := by
      have lo := probe (b^2*m+b^2*K) 1
        (Int.add_nonneg (Int.mul_nonneg (sq_nonneg _) hm) (Int.mul_nonneg (sq_nonneg _) hk))
        (by decide) (.inl (by simp))
      simpa using lo
    refine ⟨pos,low,Int.le_of_not_gt ?_⟩
    intro fail
    have gap : v^2+1 ≤ 4*(b^2*m)*(b^2*K) := by unfold v; omega
    let d := 2*v+1
    have hd : 0 < d := by unfold d v; omega
    have extra : (d*v+1)^2 ≤ d^2*(v^2+1) := by
      rw [show (d*v+1)^2 = d^2*(v^2+1)-d+1 by unfold d; grind]
      omega
    have test : SqrtSumLE (d^2*a^2+d) ((b*d)^2*m) ((b*d)^2*K) := by
      right
      calc
        _ = d^2*(d*v+1)^2 := by unfold v; grind
        _ ≤ d^2*(d^2*(v^2+1)) := Int.mul_le_mul_of_nonneg_left extra (sq_nonneg _)
        _ ≤ d^2*(d^2*(4*(b^2*m)*(b^2*K))) := Int.mul_le_mul_of_nonneg_left
          (Int.mul_le_mul_of_nonneg_left gap (sq_nonneg _)) (sq_nonneg _)
        _ = _ := by grind
    have := probe _ d (Int.add_nonneg (Int.mul_nonneg (sq_nonneg _) (sq_nonneg _))
      (Int.le_of_lt hd)) hd test
    omega
  · rintro ⟨ha,low,high⟩ x d hd _ test
    refine ⟨Int.mul_nonneg ha (Int.le_of_lt hd),Int.le_of_not_gt ?_⟩
    intro gt
    have left := Int.mul_nonneg (sq_nonneg d) (show 0 ≤ v by unfold v; omega)
    have strict : d^2*v < b^2*(x - d^2*m - d^2*K) := by
      rw [show b^2*(x - d^2*m - d^2*K) = d^2*v + (b^2*x-(a*d)^2) by unfold v; grind]
      omega
    rcases test with h | h
    · have := Int.mul_le_mul_of_nonneg_left (show x - d^2*m - d^2*K ≤ 0 by omega) (sq_nonneg b)
      omega
    · have le : (b^2*(x - d^2*m - d^2*K))^2 ≤ (d^2*v)^2 := by
        calc
          _ = (b^2)^2*(x - d^2*m - d^2*K)^2 := by grind
          _ ≤ (b^2)^2*(4*(d^2*m)*(d^2*K)) := Int.mul_le_mul_of_nonneg_left h (sq_nonneg _)
          _ = (d^2)^2*(4*(b^2*m)*(b^2*K)) := by grind
          _ ≤ (d^2)^2*v^2 := Int.mul_le_mul_of_nonneg_left high (sq_nonneg _)
          _ = _ := by grind
      exact Int.not_le.mpr (sq_strict left strict) le

private theorem root_upward (n : Int) : Upward (root n) := by
  intro a b c d hb hd upper le
  exact (inside_ratio upper.1 hb).mpr upper.2 c d hd
    (Int.le_trans le (Int.le_of_eq (Int.mul_comm c b)))

theorem sum_upward (m K : Int) : Upward (sum m K) := by
  intro a b c d hb hd upper le x t ht hx bound
  apply root_upward x _ _ _ _ hb hd (upper x t ht hx bound)
  calc
    _ = a*d*t := by grind
    _ ≤ c*b*t := Int.mul_le_mul_of_nonneg_right le (Int.le_of_lt ht)
    _ = _ := by grind

private theorem scale {x : Int} (h : b^2*n ≤ x^2) (d : Int) :
    b^2*(d^2*n) ≤ (x*d)^2 := by
  calc
    _ = d^2*(b^2*n) := by grind
    _ ≤ d^2*x^2 := Int.mul_le_mul_of_nonneg_left h (sq_nonneg d)
    _ = _ := by grind

theorem sum_upper (hm : 0 ≤ m) (hk : 0 ≤ K) (hb : 0 < b)
    (u : root m a b) (v : root K c b) : sum m K (a+c) b := by
  intro x d hd _ test
  have p := Int.mul_nonneg u.1 (Int.le_of_lt hd)
  have q := Int.mul_nonneg v.1 (Int.le_of_lt hd)
  have h := (sqrtSumLE_iff_cuts (Int.mul_nonneg (sq_nonneg d) hm)
      (Int.mul_nonneg (sq_nonneg d) hk)).mp test b (a*d) (c*d) hb p q
      (scale u.2 d) (scale v.2 d)
  rw [← Int.add_mul] at h
  exact ⟨Int.mul_nonneg (Int.add_nonneg u.1 v.1) (Int.le_of_lt hd),h⟩

theorem root_sum (hn : 0 ≤ n) (hm : 0 ≤ m) (hk : 0 ≤ K) :
    Le (root n) (sum m K) ↔ SqrtSumLE n m K := by
  constructor
  · intro le
    apply (sqrtSumLE_iff_cuts hm hk).mpr
    intro d a c hd ha hc u v
    exact (le _ _ hd (sum_upper hm hk hd ⟨ha,u⟩ ⟨hc,v⟩)).2
  · intro h a b _ upper
    simpa using upper n 1 (by decide) hn (by simpa using h)

theorem ratio_sum (ha : 0 ≤ a) (hb : 0 < b) (hm : 0 ≤ m) (hk : 0 ≤ K) :
    Le (ratio a b) (sum m K) ↔ SqrtSumLE (a^2) (b^2*m) (b^2*K) := by
  constructor
  · intro le
    apply (sqrtSumLE_iff_cuts (Int.mul_nonneg (sq_nonneg b) hm)
      (Int.mul_nonneg (sq_nonneg b) hk)).mpr
    intro d u v hd hu hv p q
    have high : sum m K (u+v) (b*d) := by
      apply sum_upper hm hk (Int.mul_pos hb hd)
      · exact ⟨hu,by rw [show (b*d)^2*m = d^2*(b^2*m) by grind]; exact p⟩
      · exact ⟨hv,by rw [show (b*d)^2*K = d^2*(b^2*K) by grind]; exact q⟩
    have h := le _ _ (Int.mul_pos hb hd) high
    change a*(b*d) ≤ b*(u+v) at h
    have bound : a*d ≤ u+v := by
      apply Int.le_of_mul_le_mul_left _ hb
      rwa [show b*(a*d) = a*(b*d) by grind]
    rw [show d^2*a^2 = (a*d)^2 by grind]
    exact sq_mono (Int.mul_nonneg ha (Int.le_of_lt hd)) bound
  · intro h c d hd upper
    obtain ⟨pos,above⟩ := upper (a^2) b hb (sq_nonneg _) h
    rw [show d^2*a^2 = (a*d)^2 by grind] at above
    change a*d ≤ b*c
    rw [Int.mul_comm b c]
    exact (abs_bound_of_sq_le pos above).2

theorem sum_mono (hm : 0 ≤ m) (hk : 0 ≤ K) (mn : m ≤ n) (kh : K ≤ H) :
    Le (sum m K) (sum n H) := by
  intro _ _ _ upper x d hd hx test
  exact upper x d hd hx (test.mono (Int.mul_nonneg (sq_nonneg d) hm)
    (Int.mul_nonneg (sq_nonneg d) hk) (Int.le_refl _)
    (Int.mul_le_mul_of_nonneg_left mn (sq_nonneg d))
    (Int.mul_le_mul_of_nonneg_left kh (sq_nonneg d)))

private theorem reverse (s : Upward S) (t : Upward T) (before : ¬ Le S T) : Le T S := by
  intro a b hb upper
  apply Classical.byContradiction
  intro missed
  apply before
  intro c d hd high
  apply s a b c d hb hd upper
  apply Int.le_of_not_gt
  intro gt
  exact missed (t c d a b hd hb high (Int.le_of_lt gt))

/-! ## Closed collars for any supported K -/

/-- Real disjointness means T > r + 2√K. In particular an integer
    width of at least thirteen suffices at K = 40. -/
def Gap (K r : Int) (T : Bound) : Prop :=
  Upward T ∧ ¬ Le T (sum (r^2) (4*K))

def Across (K r : Int) (T : Bound) : Prop :=
  Crossing (Edge (Vertex r T) K)
    (fun p => Vertex r T p ∧ SqrtSumLE (normSq p) (r^2) K)
    (fun p => Vertex r T p ∧ Le T (sum (normSq p) K))

theorem ratio_gap (ha : 0 ≤ a) (hb : 0 < b) (hk : 0 ≤ K) :
    Gap K r (ratio a b) ↔ ¬ SqrtSumLE (a^2) (b^2*r^2) (b^2*(4*K)) := by
  have up : Upward (ratio a b) := by
    intro c d u v hd hv first next
    change a*d ≤ b*c at first
    change a*v ≤ b*u
    apply Int.le_of_mul_le_mul_right _ hd
    calc
      _ = a*d*v := by grind
      _ ≤ b*c*v := Int.mul_le_mul_of_nonneg_right first (Int.le_of_lt hv)
      _ = b*(c*v) := by grind
      _ ≤ b*(u*d) := Int.mul_le_mul_of_nonneg_left next (Int.le_of_lt hb)
      _ = _ := by grind
  rw [Gap,and_iff_right up,ratio_sum ha hb (sq_nonneg r) (by omega)]

theorem integer_gap (hk : 0 ≤ K ∧ K ≤ 40) (hr : 0 < r) (width : r+12 < W) :
    Gap K r (ratio W 1) := by
  rw [ratio_gap (by omega) (by decide) hk.1,show (1 : Int)^2 = 1 by decide,
    Int.one_mul,Int.one_mul,sqrtSumLE_radii (by omega) hr (by omega)]
  have := sq_mono (by decide : (0 : Int) ≤ 13) (show 13 ≤ W-r by omega)
  omega

theorem integer_across (hk : 0 ≤ K) (hW : 0 ≤ W) :
    Across K r (ratio W 1) ↔ Crosses GPrime K r W := by
  have vertices : Vertex r (ratio W 1) = Ring GPrime r W := by
    funext z
    unfold Vertex Ring
    rw [inside_ratio hW (by decide),show (1 : Int)^2 = 1 by decide,Int.one_mul]
  have outer (z : Point) :
      Le (ratio W 1) (sum (normSq z) K) ↔ SqrtSumLE (W^2) (normSq z) K := by
    rw [ratio_sum hW (by decide) (normSq_nonneg z) hk,
      show (1 : Int)^2 = 1 by decide,Int.one_mul,Int.one_mul]
  unfold Across Crosses Inner Outer
  rw [vertices]
  simp only [outer]

/-- A step taken strictly before the outer collar cannot land beyond T. -/
theorem land (hk : 0 ≤ K) (up : Upward T)
    (before : ¬ Le T (sum (normSq p) K)) (jump : distSq p q ≤ K) :
    Le (root (normSq q)) T := by
  have h := (triangle p q).mono (normSq_nonneg p) (distSq_nonneg _ _)
    (Int.le_refl _) (Int.le_refl _) jump
  have step := (root_sum (normSq_nonneg q) (normSq_nonneg p) hk).mpr h
  exact fun a b hb upper => step a b hb (reverse up (sum_upward _ _) before a b hb upper)

/-- A prime witness gives all crossings up to its endpoint. It may
    be truncated at its first visit to a smaller outer collar. -/
theorem from_norm (hk : 0 ≤ K) (valid : Gap K r T) (route : ToNorm K r m)
    (outer : Le T (sum m K)) : Across K r T := by
  obtain ⟨_,q,⟨last,p,hp,path⟩,rfl⟩ := route
  have begin := (root_sum (normSq_nonneg p) (sq_nonneg r) hk).mpr hp.2
  have grow := sum_mono (sq_nonneg r) hk (Int.le_refl _) (show K ≤ 4*K by omega)
  have limit := reverse valid.1 (sum_upward _ _) valid.2
  have start : Vertex r T p :=
    ⟨hp.1.1.1,hp.1.2.1,fun a b hb h => begin a b hb (grow a b hb (limit a b hb h))⟩
  by_cases done : Across K r T
  · exact done
  have keep : Vertex r T q ∧ Reach (Edge (Vertex r T) K) p q := by
    clear outer last
    induction path with
    | refl => exact ⟨start,.refl⟩
    | @step u v _ e ih =>
      have before : ¬ Le T (sum (normSq u) K) :=
        fun le => done ⟨p,u,⟨start,hp.2⟩,⟨ih.1,le⟩,ih.2⟩
      have site : Vertex r T v :=
        ⟨e.2.1.1.1,e.2.1.2.1,land hk valid.1 before e.2.2.2⟩
      exact ⟨site,ih.2.step ⟨ih.1,site,e.2.2⟩⟩
  exact ⟨p,q,⟨start,hp.2⟩,⟨keep.1,outer⟩,keep.2⟩

/-- An upper bound strictly below the scanned outer collar traps
    every such walk. This works even when T is beyond the scan. -/
theorem bounded_sum (hk : 0 ≤ K ∧ K ≤ 40) (hr : 0 < r) (width : r+12 < R)
    (bound : Upper (Kept r) K r R m) (clear : m < outerLimit K R)
    (span : Across K r T) : Le T (sum m K) := by
  have no := exclude hk hr width (Int.le_refl R) (coverage hr) bound clear
  obtain ⟨x,y,⟨start,near⟩,⟨last,outer⟩,path⟩ := span
  have inside : normSq x ≤ R^2 := by
    apply Int.le_of_not_gt
    intro out
    have hit := near.mono (sq_nonneg _) hk.1 (Int.le_of_lt out)
      (Int.le_refl _) (Int.le_refl _)
    have := (sqrtSumLE_radii hk.1 hr (show r < R by omega)).mp hit
    have := sq_mono (by decide : (0:Int) ≤ 13) (show 13 ≤ R-r by omega)
    omega
  have first : Inner GPrime K r R x := ⟨⟨start.1,start.2.1,inside⟩,near⟩
  have stays : Ring GPrime r R y ∧ Reach (Edge (Ring GPrime r R) K) x y := by
    clear outer last
    induction path with
    | refl => exact ⟨first.1,.refl⟩
    | @step u v _ e ih =>
      have before : ¬ SqrtSumLE (R^2) (normSq u) K :=
        fun h => no ⟨x,u,first,⟨ih.1,h⟩,ih.2⟩
      have site : Ring GPrime r R v :=
        ⟨e.2.1.1,e.2.1.2.1,Int.le_of_lt (landing_before_outer before e.2.2.2)⟩
      exact ⟨site,ih.2.step ⟨ih.1,site,e.2.2⟩⟩
  have folds : ∀ z, GPrime z → GPrime (fold z) := fun z => (gprime_fold z).mpr
  have walk := stays.2.map fold fun _ _ e => fold_step folds e
  have inner : Inner (Kept r) K r R (fold x) :=
    ⟨coverage hr _ (fold_ring folds first.1),by rw [normSq_fold]; exact first.2⟩
  have far := bound (fold y) ⟨coverage hr _ (fold_ring folds stays.1),fold x,inner,
    walk.mono fun a b e => ⟨coverage hr a e.1,coverage hr b e.2.1,e.2.2⟩⟩
  rw [normSq_fold] at far
  have le := sum_mono (normSq_nonneg _) hk.1 far (Int.le_refl _)
  exact fun a b hb h => outer a b hb (le a b hb h)

theorem sharp_sum (hk : 0 ≤ K ∧ K ≤ 40) (hr : 0 < r) (width : r+12 < R)
    (route : ToNorm K r m) (bound : Upper (Kept r) K r R m) (clear : m < outerLimit K R)
    (valid : Gap K r T) : Across K r T ↔ Le T (sum m K) :=
  ⟨bounded_sum hk hr width bound clear,from_norm hk.1 valid route⟩

theorem attained_sum (hk : 0 ≤ K ∧ K ≤ 40) (hr : 0 < r) (width : r+12 < R)
    (route : ToNorm K r m) (bound : Upper (Kept r) K r R m) (clear : m < outerLimit K R)
    (valid : Gap K r (sum m K)) :
    Across K r (sum m K) ∧ ∀ S, Gap K r S → Across K r S → Le S (sum m K) :=
  ⟨from_norm hk.1 valid route fun _ _ _ h => h,
    fun _ _ => bounded_sum hk hr width bound clear⟩

theorem sharp_rational (hk : 0 ≤ K ∧ K ≤ 40) (hr : 0 < r) (width : r+12 < R)
    (route : ToNorm K r m) (bound : Upper (Kept r) K r R m) (clear : m < outerLimit K R)
    (ha : 0 ≤ a) (hb : 0 < b) (gap : ¬ SqrtSumLE (a^2) (b^2*r^2) (b^2*(4*K))) :
    Across K r (ratio a b) ↔ SqrtSumLE (a^2) (b^2*m) (b^2*K) := by
  rw [sharp_sum hk hr width route bound clear ((ratio_gap ha hb hk.1).mpr gap),
    ratio_sum ha hb route.nonneg hk.1]

theorem sharp_integral (hk : 0 ≤ K ∧ K ≤ 40) (hr : 0 < r) (width : r+12 < R)
    (route : ToNorm K r m) (bound : Upper (Kept r) K r R m) (clear : m < outerLimit K R)
    (gap : r+12 < W) : Crosses GPrime K r W ↔ outerLimit K W ≤ m := by
  have outside : K ≤ W^2 := by
    have := sq_mono (by decide : (0:Int) ≤ 13) (show 13 ≤ W by omega)
    omega
  rw [← integer_across hk.1 (by omega),
    sharp_sum hk hr width route bound clear (integer_gap hk hr gap),
    ratio_sum (by omega) (by decide) route.nonneg hk.1,
    show (1:Int)^2 = 1 by decide,Int.one_mul,Int.one_mul,outer_limit hk.1 outside]

theorem sharp_width (hk : 0 ≤ K ∧ K ≤ 40) (hr : 0 < r) (width : r+12 < R)
    (route : ToNorm K r m) (bound : Upper (Kept r) K r R m) (clear : m < outerLimit K R)
    {k w : Nat} (large : 12 < k)
    (low : outerLimit K (r+(k:Int)) ≤ m) (high : m < outerLimit K (r+(k:Int)+1))
    (gap : 12 < w) : Crosses GPrime K r (r+(w:Int)) ↔ w ≤ k := by
  rw [sharp_integral hk hr width route bound clear (by omega)]
  constructor
  · intro h
    apply Nat.le_of_not_gt
    intro gt
    have := outer_monotone hk (by omega : 13 ≤ r+(k:Int)+1)
      (show r+(k:Int)+1 ≤ r+(w:Int) by omega)
    omega
  · intro le
    exact Int.le_trans (outer_monotone hk (by omega) (by omega)) low

/-- If an endpoint reaches the first allowed integer outer circle, the
    real collars at that endpoint are certainly disjoint. -/
theorem gap_sum (hk : 0 ≤ K ∧ K ≤ 40) (hr : 0 < r) (hm : 0 ≤ m)
    (large : outerLimit K (r+13) ≤ m) : Gap K r (sum m K) := by
  have enough := integer_gap hk hr (show r+12 < r+13 by omega)
  have outside : K ≤ (r+13)^2 := by
    have := sq_mono (by decide : (0:Int) ≤ 13) (show 13 ≤ r+13 by omega)
    omega
  have le : Le (ratio (r+13) 1) (sum m K) := by
    rw [ratio_sum (by omega) (by decide) hm hk.1,show (1:Int)^2 = 1 by decide,
      Int.one_mul,Int.one_mul,outer_limit hk.1 outside]
    exact large
  exact ⟨sum_upward _ _,fun h => enough.2 fun a b hb u => le a b hb (h a b hb u)⟩

/-! ## Agreement with the original K36 statement -/

/-- Rational upper bounds for √m + 6 have exactly the earlier form
    0 ≤ a−6b and b²m ≤ (a−6b)². -/
theorem sum36 (hm : 0 ≤ m) (hb : 0 < b) : sum m 36 a b ↔ reach m a b := by
  constructor
  · intro h
    obtain ⟨pos,low,high⟩ := (sum_iff hm (by decide) hb).mp h
    have nonneg := Int.mul_nonneg (sq_nonneg b) hm
    have six : (6*b)^2 ≤ a^2 := by rw [show (6*b)^2 = b^2*36 by grind]; omega
    have le := (abs_bound_of_sq_le pos six).2
    have bigger := sq_strict pos (show a < a+6*b by omega)
    have sign : 0 < (a+6*b)^2 - b^2*m := by
      have := sq_nonneg b
      omega
    refine ⟨by omega,Int.le_of_sub_nonneg ?_⟩
    apply Int.le_of_mul_le_mul_right _ sign
    rw [Int.zero_mul,show ((a-6*b)^2-b^2*m)*((a+6*b)^2-b^2*m) =
        (a^2-b^2*m-b^2*36)^2 - 4*(b^2*m)*(b^2*36) by grind]
    omega
  · rintro ⟨ha,h⟩
    have add : sum m 36 ((a-6*b)+6*b) b :=
      sum_upper hm (by decide) hb ⟨ha,h⟩ ⟨by omega,Int.le_of_eq (by grind)⟩
    simpa using add

theorem le_sum36 (hm : 0 ≤ m) : Le T (sum m 36) ↔ Le T (reach m) :=
  ⟨fun h a b hb x => h a b hb ((sum36 hm hb).mpr x),
   fun h a b hb x => h a b hb ((sum36 hm hb).mp x)⟩

theorem across36 (hr : 0 < r) : Across 36 r T ↔ Spans r T := by
  have inside (p : Point) : SqrtSumLE (normSq p) (r^2) 36 ↔ normSq p ≤ (r+6)^2 :=
    inner36 (by omega)
  have outside (p : Point) :
      Le T (sum (normSq p) 36) ↔ Le T (reach (normSq p)) :=
    le_sum36 (normSq_nonneg p)
  unfold Across Spans
  simp only [inside,outside]

theorem gap36 (hr : 0 < r) : Gap 36 r T ↔ Valid r T := by
  have upper : sum (r^2) (4*36) (r+12) 1 :=
    sum_upper (sq_nonneg r) (by decide) (by decide)
      ⟨by omega,by simp⟩ ⟨by decide,by decide⟩
  have back : Le (ratio (r+12) 1) (sum (r^2) (4*36)) := by
    rw [ratio_sum (by omega) (by decide) (sq_nonneg _) (by decide),
      show (1:Int)^2 = 1 by decide,Int.one_mul,Int.one_mul,
      sqrtSumLE_radii (by decide) hr (by omega)]
    rw [show r+12-r = 12 by omega]
    decide
  refine ⟨fun h => ⟨h.1,?_⟩, fun h => ⟨h.1,fun low => h.2 (low _ _ (by decide) upper)⟩⟩
  intro fails
  apply h.2
  intro a b hb high
  apply h.1 _ _ _ _ (by decide) hb fails
  have := back a b hb high
  change (r+12)*b ≤ 1*a at this
  omega

/-! ## The K40 check

The upper bound M is an input. If its value is supported by a genuine
prime walk, the two inequalities agree and determine the exact endpoint.
The negative direction needs no such walk.
-/

namespace Forty

def Wide (m : Int) := Upper (Kept 855000001) 40 855000001 855262145 m

def Reached (m : Int) := ToNorm 40 855000001 m

def endpoint (m : Int) := sum m 40

theorem reached_of_walk {s : Nat} {xs : List Point}
    (route : Walk.Checked 40 855000001 W p s xs q)
    (inner : SqrtSumLE (normSq p) (855000001^2) 40) : Reached (normSq q) :=
  ⟨W,q,arrived_of_walk route inner,rfl⟩

/-- The first integer width with disjoint collars is thirteen. -/
theorem first_threshold : outerLimit 40 855000014 = 731025013125010462 := by
  have term40 : term 40 855000014 = 10814989774 :=
    Boundary.q_eq_of_squares (by decide) (by decide) (by decide)
  rw [outerLimit,term40]
  decide

theorem radius_valid (large : 731025013125010462 ≤ m) :
    Gap 40 855000001 (endpoint m) :=
  gap_sum (by decide) (by decide) (by omega) (by change outerLimit 40 855000014 ≤ m; rw [first_threshold]; exact large)

theorem spans (route : Reached m) (large : 731025013125010462 ≤ m) :
    Across 40 855000001 (endpoint m) :=
  from_norm (by decide) (radius_valid large) route fun _ _ _ h => h

private theorem cleared (clear : m < 731473325851695567) :
    m < outerLimit 40 855262145 := by rw [limits40.2]; exact clear

theorem upper (bound : Wide m) (clear : m < 731473325851695567)
    (h : Across 40 855000001 T) : Le T (endpoint m) :=
  bounded_sum (by decide) (by decide) (by decide) bound (cleared clear) h

theorem origin (bound : Wide m) (low : 855000001^2 ≤ m) (clear : m < 731473325851695567)
    {z : Point} (path : OriginReach GPrime 40 z) : normSq z ≤ m :=
  origin40 bound low clear path

theorem sharp (route : Reached m) (bound : Wide m) (clear : m < 731473325851695567)
    (valid : Gap 40 855000001 T) : Across 40 855000001 T ↔ Le T (endpoint m) :=
  sharp_sum (by decide) (by decide) (by decide) route bound (cleared clear) valid

theorem attained (route : Reached m) (bound : Wide m) (clear : m < 731473325851695567)
    (large : 731025013125010462 ≤ m) :
    Across 40 855000001 (endpoint m) ∧
    ∀ S, Gap 40 855000001 S → Across 40 855000001 S → Le S (endpoint m) :=
  attained_sum (by decide) (by decide) (by decide) route bound (cleared clear)
    (radius_valid large)

theorem sharp_ratio (route : Reached m) (bound : Wide m) (clear : m < 731473325851695567)
    (ha : 0 ≤ a) (hb : 0 < b)
    (gap : ¬ SqrtSumLE (a^2) (b^2*855000001^2) (b^2*(4*40))) :
    Across 40 855000001 (ratio a b) ↔ SqrtSumLE (a^2) (b^2*m) (b^2*40) :=
  sharp_rational (by decide) (by decide) (by decide) route bound (cleared clear) ha hb gap

theorem sharp_integer (route : Reached m) (bound : Wide m)
    (clear : m < 731473325851695567) {w : Nat} (gap : 12 < w) :
    Crosses GPrime 40 855000001 (855000001+(w:Int)) ↔
      SqrtSumLE ((855000001+(w:Int))^2) m 40 := by
  have big : 40 ≤ (855000001+(w:Int))^2 := by
    have := sq_mono (by decide : (0:Int) ≤ 7) (show 7 ≤ 855000001+(w:Int) by omega)
    omega
  rw [sharp_integral (by decide) (by decide) (by decide) route bound (cleared clear)
    (by omega),outer_limit (by decide) big]

/-- Two signed integer tests at adjacent outer radii suffice to turn a
    measured M and its independent walk into a largest integer width k. -/
theorem sharp_width (route : Reached m) (bound : Wide m)
    (clear : m < 731473325851695567) {k w : Nat} (large : 12 < k)
    (low : SqrtSumLE ((855000001+(k:Int))^2) m 40)
    (high : ¬ SqrtSumLE ((855000001+(k:Int)+1)^2) m 40)
    (gap : 12 < w) :
    Crosses GPrime 40 855000001 (855000001+(w:Int)) ↔ w ≤ k := by
  have big {x : Int} (hx : 7 ≤ x) : 40 ≤ x^2 :=
    Int.le_trans (by decide : (40:Int) ≤ 7^2) (sq_mono (by decide) hx)
  apply Radius.sharp_width (by decide) (by decide) (by decide) route bound
    (cleared clear) large _ _ gap
  · exact (outer_limit (by decide) (big (by omega))).mp low
  · exact Int.lt_of_not_ge fun h => high ((outer_limit (by decide) (big (by omega))).mpr h)

end Forty
end TileOp.Overgraph.Radius
