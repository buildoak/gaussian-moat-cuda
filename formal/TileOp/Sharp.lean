import TileOp.Overgraph

/-!
# Exact extents of crossings

A prime walk from one inner mark gives the lower bound. A complete
upper bound for every inner mark in a possibly larger graph gives the
upper bound. These two inputs may be computed in different rings. If
both refer to the same squared norm M, the last outer radius admitting
a crossing is √M + √K, with equality.

The experiment starts afresh in the inner collar. There is no implicit
connection from the origin to a marked point.
-/

namespace TileOp.Overgraph.Radius
open Radial

variable {K r R W m n a b : Int} {p q : Point} {T : Bound}

/-- A genuine walk in some closed annulus reaches a point of squared
    norm m from an inner mark. Its outer radius need not equal the
    radius of the independent scan. -/
def ToNorm (K r m : Int) : Prop :=
  ∃ W p, Arrived (Oct GPrime) K r W p ∧ normSq p = m

theorem ToNorm.nonneg (route : ToNorm K r m) : 0 ≤ m := by
  obtain ⟨_,p,_,rfl⟩ := route
  exact normSq_nonneg p

theorem arrived_of_walk {s : Nat} {xs : List Point}
    (route : Walk.Checked K r W p s xs q) (inner : SqrtSumLE (normSq p) (r^2) K) :
    Arrived (Oct GPrime) K r W q :=
  ⟨route.last,p,⟨route.first,inner⟩,route.reach⟩

/-! ## Any inner radius, with jumps of length at most six -/

theorem valid36 (large : (r+6)^2 < m) : Valid r (reach m) := by
  refine ⟨reach_up _,?_⟩
  rintro ⟨_,h⟩
  rw [show r+12-6*1 = r+6 by omega,show (1 : Int)^2 = 1 by decide,Int.one_mul] at h
  omega

/-- Equality is a positive, independently of any upper-bound computation. -/
theorem spans36 (hr : 0 < r) (route : ToNorm 36 r m) (valid : Valid r (reach m)) :
    Spans r (reach m) := by
  obtain ⟨_,_,arrived,rfl⟩ := route
  exact from_tip hr valid arrived fun _ _ _ h => h

theorem sharp36 (hr : 0 < r) (gap : r+12 < R) (route : ToNorm 36 r m)
    (bound : Upper (Kept r) 36 r R m) (clear : m < (R-6)^2) (valid : Valid r T) :
    Spans r T ↔ Le T (reach m) := by
  refine ⟨bounded hr gap bound clear,?_⟩
  obtain ⟨_,_,arrived,rfl⟩ := route
  exact from_tip hr valid arrived

theorem attained36 (hr : 0 < r) (gap : r+12 < R) (route : ToNorm 36 r m)
    (bound : Upper (Kept r) 36 r R m) (clear : m < (R-6)^2) (valid : Valid r (reach m)) :
    Spans r (reach m) ∧ ∀ T, Valid r T → Spans r T → Le T (reach m) :=
  ⟨spans36 hr route valid,fun _ h => (sharp36 hr gap route bound clear h).mp⟩

theorem ratio36 (hr : 0 < r) (gap : r+12 < R) (route : ToNorm 36 r m)
    (bound : Upper (Kept r) 36 r R m) (clear : m < (R-6)^2)
    (hb : 0 < b) (width : b*(r+12) < a) :
    Spans r (ratio a b) ↔ (a-6*b)^2 ≤ b^2*m := by
  have lo : 6*b ≤ a := by
    have := Int.mul_le_mul_of_nonneg_left (show 6 ≤ r+12 by omega) (Int.le_of_lt hb)
    rw [Int.mul_comm b 6] at this
    omega
  rw [sharp36 hr gap route bound clear (valid_ratio hb width),ratio_reach route.nonneg hb lo]

theorem integer36 (hr : 0 < r) (gap : r+12 < R) (route : ToNorm 36 r m)
    (bound : Upper (Kept r) 36 r R m) (clear : m < (R-6)^2) (width : r+12 < W) :
    Crosses GPrime 36 r W ↔ (W-6)^2 ≤ m := by
  rw [← integer_iff hr width,ratio36 hr gap route bound clear (by decide) (by omega)]
  simp

/-- Two consecutive integer outer radii locate the cut for every
    admissible integer width, even beyond the upper-bound scan. -/
theorem width36 (hr : 0 < r) (gap : r+12 < R) (route : ToNorm 36 r m)
    (bound : Upper (Kept r) 36 r R m) (clear : m < (R-6)^2) {k w : Nat}
    (low : (r+(k:Int)-6)^2 ≤ m) (high : m < (r+(k:Int)+1-6)^2) (width : 12 < w) :
    Crosses GPrime 36 r (r+(w:Int)) ↔ w ≤ k := by
  rw [integer36 hr gap route bound clear (by omega)]
  constructor
  · intro h
    apply Nat.le_of_not_gt
    intro gt
    have test (u v : Int) (lo : -v ≤ u) (hi : u ≤ v) : u^2 ≤ v^2 := by
      have := Int.mul_nonneg (show 0 ≤ v+u by omega) (show 0 ≤ v-u by omega)
      rw [show (v+u)*(v-u) = v^2-u^2 by grind] at this
      omega
    have := test (r+(k:Int)+1-6) (r+(w:Int)-6) (by omega) (by omega)
    omega
  · intro le
    exact Int.le_trans (sq_mono (by omega) (by omega)) low

/-! ## The two K36 endpoints

The same direct-walk interface applies to both. For the 80-million
ring the endpoint is also reached by extending the archived path by
one jump, as in the original `Radius.reached_of_walk` formulation.
-/

namespace High

abbrev tip := Radius.tip
abbrev tipNorm := Radius.tipNorm
abbrev endpoint := Radius.endpoint
def Reached := Arrived (Oct GPrime) 36 80000000 80015787 tip
def Wide := Overgraph.Wide tipNorm

theorem reached_of_walk {n : Nat} {xs : List Point}
    (route : Walk.Checked 36 80000000 80015787 p n xs tip)
    (inner : SqrtSumLE (normSq p) (80000000^2) 36) : Reached :=
  arrived_of_walk route inner

theorem to_norm (route : Reached) : ToNorm 36 80000000 tipNorm :=
  ⟨80015787,tip,route,by decide⟩

theorem radius_valid : Valid 80000000 endpoint := Radius.radius_valid

theorem spans (route : Reached) : Spans 80000000 endpoint :=
  spans36 (by decide) (to_norm route) radius_valid

theorem sharp (route : Reached) (bound : Wide) (valid : Valid 80000000 T) :
    Spans 80000000 T ↔ Le T endpoint :=
  sharp36 (by decide) (by decide) (to_norm route) bound (by decide) valid

theorem attained (route : Reached) (bound : Wide) :
    Spans 80000000 endpoint ∧
    ∀ S, Valid 80000000 S → Spans 80000000 S → Le S endpoint :=
  attained36 (by decide) (by decide) (to_norm route) bound (by decide) radius_valid

theorem sharp_ratio (route : Reached) (bound : Wide)
    (hb : 0 < b) (gap : b*(80000000+12) < a) :
    Spans 80000000 (ratio a b) ↔ (a-6*b)^2 ≤ b^2*tipNorm :=
  ratio36 (by decide) (by decide) (to_norm route) bound (by decide) hb gap

theorem sharp_integer (route : Reached) (bound : Wide) {w : Nat} (gap : 12 < w) :
    Crosses GPrime 36 80000000 (80000000 + (w:Int)) ↔ w ≤ 15787 :=
  width36 (by decide) (by decide) (to_norm route) bound
    (by decide) (by decide) (by decide) gap

theorem decimal :
    let b : Int := 10^12
    let a : Int := 80015787210276395076
    (a-6*b)^2 < b^2*tipNorm ∧ b^2*tipNorm < (a+1-6*b)^2 := Radius.decimal

theorem origin (bound : Wide) {z : Point} (path : OriginReach GPrime 36 z) :
    normSq z ≤ tipNorm :=
  origin36 (by decide) (by decide) bound (by decide) (by decide) path

end High

namespace Lower

def tip : Point := (2533144,72728205)
def tipNorm : Int := 5295808621046761
def endpoint := reach tipNorm
def Reached := Arrived (Oct GPrime) 36 72739560 72772312 tip
def Wide := Upper (Kept 72739560) 36 72739560 72772328 tipNorm

theorem reached_of_walk {n : Nat} {xs : List Point}
    (route : Walk.Checked 36 72739560 72772312 p n xs tip)
    (inner : SqrtSumLE (normSq p) (72739560^2) 36) : Reached :=
  arrived_of_walk route inner

theorem to_norm (route : Reached) : ToNorm 36 72739560 tipNorm :=
  ⟨72772312,tip,route,by decide⟩

theorem radius_valid : Valid 72739560 endpoint := valid36 (by decide)

theorem spans (route : Reached) : Spans 72739560 endpoint :=
  spans36 (by decide) (to_norm route) radius_valid

theorem sharp (route : Reached) (bound : Wide) (valid : Valid 72739560 T) :
    Spans 72739560 T ↔ Le T endpoint :=
  sharp36 (by decide) (by decide) (to_norm route) bound (by decide) valid

theorem attained (route : Reached) (bound : Wide) :
    Spans 72739560 endpoint ∧
    ∀ S, Valid 72739560 S → Spans 72739560 S → Le S endpoint :=
  attained36 (by decide) (by decide) (to_norm route) bound (by decide) radius_valid

theorem sharp_ratio (route : Reached) (bound : Wide)
    (hb : 0 < b) (gap : b*(72739560+12) < a) :
    Spans 72739560 (ratio a b) ↔ (a-6*b)^2 ≤ b^2*tipNorm :=
  ratio36 (by decide) (by decide) (to_norm route) bound (by decide) hb gap

theorem sharp_integer (route : Reached) (bound : Wide) {w : Nat} (gap : 12 < w) :
    Crosses GPrime 36 72739560 (72739560 + (w:Int)) ↔ w ≤ 32752 :=
  width36 (by decide) (by decide) (to_norm route) bound
    (by decide) (by decide) (by decide) gap

theorem decimal :
    let b : Int := 10^12
    let a : Int := 72772312690435208438
    (a-6*b)^2 < b^2*tipNorm ∧ b^2*tipNorm < (a+1-6*b)^2 := by decide

theorem origin (bound : Wide) {z : Point} (path : OriginReach GPrime 36 z) :
    normSq z ≤ tipNorm :=
  origin36 (by decide) (by decide) bound (by decide) (by decide) path

end Lower
end TileOp.Overgraph.Radius
