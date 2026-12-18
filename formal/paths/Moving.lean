import InSlice
import TileOp.SliceReturn

/-!
# Move the two circles in slice 063

The same two lists of landings work at both new inner radii. A crossing
inside the slice gives a crossing of the entire shell. First keep every
landing in the slice. With a bound on the six columns next to the
cut, we can allow the walk to leave the slice and come back.
-/

namespace TileOp.PaperRoute
open Radial LastFour LastMetre LastThree MovingCollar

variable {K r : Int} {q : Point}

theorem shifted (hr : Shift r) (hk : Range K) :
    Crosses Slice63.Prime K r (limit K) :=
  Slice63.Moving.span ⟨route, stays⟩ hr hk

theorem shifted_T (hr : Shift r) (hk : Range K) (enough : 42 ≤ K) :
    Walk.Checked K r far start 162855 landings T ∧
    Crosses Slice63.Prime K r far ∧ Crosses GPrime K r far := by
  have walk := moved (p := start) (q := T) route hr hk (R := far) (by decide)
  obtain ⟨a, b, path⟩ := Slice63.checked walk (Slice63.stays_cons.mpr ⟨by decide, stays⟩)
  have cross : Crosses Slice63.Prime K r far :=
    ⟨start, T, ⟨a, start_fits hr hk⟩, ⟨b, (finish_T hk).mpr enough⟩, path⟩
  exact ⟨walk, cross, Slice63.forget cross⟩

theorem shifted_U (hr : Shift r) (hk : Range K) (enough : 48 ≤ K) :
    Walk.Checked K r far start 162870 (throughF ++ viaU) U ∧
    Crosses Slice63.Prime K r far ∧ Crosses GPrime K r far ∧
    (start :: (throughF ++ viaU)).Nodup ∧
    ∀ z ∈ start :: (throughF ++ viaU), z ∉ [P,A,B,C,T] := by
  have walk := moved (p := start) (q := U) path_U hr hk (R := far) (by decide)
  obtain ⟨a, b, path⟩ := Slice63.checked walk (Slice63.stays_cons.mpr ⟨by decide, stays_U⟩)
  have cross : Crosses Slice63.Prime K r far :=
    ⟨start, U, ⟨a, start_fits hr hk⟩, ⟨b, (finish_U hk).mpr enough⟩, path⟩
  exact ⟨walk, cross, Slice63.forget cross, simple_U, avoids_U⟩

theorem shifted_maximum (bound : Slice63.Wide (normSq T))
    (hr : Shift r) (hk : Range K) :
    Crosses Slice63.Prime K r (limit K) ∧
    ∀ R, Crosses Slice63.Prime K r R → R ≤ limit K :=
  Slice63.Moving.maximum (Slice63.Moving.of_wide bound) ⟨route, stays⟩ hr hk

theorem shifted_far (bound : Slice63.Wide (normSq T))
    (hr : Shift r) (hk : Range K) :
    Crosses Slice63.Prime K r far ↔ 42 ≤ K :=
  Slice63.Moving.far_iff (Slice63.Moving.of_wide bound) ⟨route, stays⟩ hr hk

theorem shifted_finishes (bound : Slice63.Residual (normSq D))
    (hr : Shift r) (hk : Range K) :
    Slice63.Moving.End K r far q ↔ (42 ≤ K ∧ q = T) ∨ (48 ≤ K ∧ q = U) :=
  Slice63.Moving.endpoints bound ⟨route, stays⟩ hr hk

theorem shifted_bypass (bound : Slice63.Residual (normSq D))
    (hr : Shift r) (hk : Range K) :
    (∃ p z n xs, Walk.Checked K r far p n xs z ∧ Slice63.Stays xs ∧
      Inner Slice63.Prime K r far p ∧ Outer Slice63.Prime K r far z ∧
      ¬ ([P,A] <:+: p :: xs)) ↔ 48 ≤ K := by
  constructor
  · rintro ⟨p, z, n, xs, walk, right, a, b, avoids⟩
    exact Int.le_of_not_gt fun lt =>
      avoids (Slice63.Moving.checked_forced bound hr hk lt a b walk right)
  · intro enough
    have walk := moved (p := start) (q := U) path_U hr hk (R := far) (by decide)
    obtain ⟨a, b, _⟩ := Slice63.checked walk (Slice63.stays_cons.mpr ⟨by decide, stays_U⟩)
    refine ⟨start, U, 162870, throughF ++ viaU, walk, stays_U, ⟨a, start_fits hr hk⟩,
      ⟨b, (finish_U hk).mpr enough⟩, ?_⟩
    intro hit
    exact avoids_U P (hit.subset (by simp : P ∈ [P,A])) (by simp)

/-! Only the *last* point has to be in slice 063 now. A walk can
    arrive from a different slice. The price is a second hypothesis
    on components touching the first six columns. -/

theorem returned_real (bound : Slice63.Residual (normSq D))
    {m : Int} (guard : Slice63.Return.StripBound m) (low : m ≤ normSq D)
    {R : Overgraph.Radius.Bound}
    (cap : Overgraph.Radius.Le R (Overgraph.Radius.ratio 855262145 1))
    (up : Overgraph.Radius.Upward R) (past : OneJump.Past (normSq D) R) :
    (OneJump.Ends R q ∧ Slice63.left ≤ q.1) ↔ Listed q ∧ OneJump.Finish R q :=
  Slice63.Return.endpoints bound guard low slice_T cap up past

theorem returned_integer (bound : Slice63.Residual (normSq D))
    {m : Int} (guard : Slice63.Return.StripBound m) (low : m ≤ normSq D)
    {w : Nat} (high : 184845 < w) (within : w ≤ 262144) :
    (OneJump.Ends (Overgraph.Radius.ratio (855000001+(w:Int)) 1) q ∧ Slice63.left ≤ q.1) ↔
      Listed q ∧ w ≤ 184847 :=
  Slice63.Return.integer bound guard low slice_T high within

theorem returned_shifted (bound : Slice63.Residual (normSq D))
    {m : Int} (guard : Slice63.Return.StripBound m) (low : m ≤ normSq D)
    (hr : Shift r) (hk : Range K) :
    (MovingCollar.End K r far q ∧ Slice63.left ≤ q.1) ↔
      (42 ≤ K ∧ q = T) ∨ (48 ≤ K ∧ q = U) :=
  Slice63.Return.shifted bound guard low ⟨route, stays⟩ hr hk

theorem returned_bypass (bound : Slice63.Residual (normSq D))
    {m : Int} (guard : Slice63.Return.StripBound m) (low : m ≤ normSq D)
    (hr : Shift r) (hk : Range K) :
    (∃ p z n xs, Walk.Checked K r far p n xs z ∧ Slice63.left ≤ z.1 ∧
      Inner (Oct GPrime) K r far p ∧ Outer (Oct GPrime) K r far z ∧
      ¬ ([P,A] <:+: p :: xs)) ↔ 48 ≤ K := by
  constructor
  · rintro ⟨p,z,n,xs,walk,right,a,b,avoids⟩
    apply Int.le_of_not_gt
    intro lt
    have phase := Slice63.Return.shifted_upper bound guard low hr hk (q := z)
      ⟨⟨b.1,p,a,walk.reach⟩,b.2⟩ right
    rcases phase with ⟨_,eq⟩ | ⟨large,_⟩
    · exact avoids (LastFour.checked_entry hk.2 walk (not_in_inner (start_transfer hr hk a.2).2)
        (by rw [eq]; decide))
    · exact Int.not_le.mpr lt large
  · intro enough
    have walk := moved (p := start) (q := U) path_U hr hk (R := far) (by decide)
    refine ⟨start,U,162870,throughF ++ viaU,walk,by decide,⟨walk.first,start_fits hr hk⟩,
      ⟨walk.last,(finish_U hk).mpr enough⟩,?_⟩
    intro hit
    exact avoids_U P (hit.subset (by simp : P ∈ [P,A])) (by simp)

#check shifted
#print axioms shifted
#check shifted_T
#print axioms shifted_T
#check shifted_U
#print axioms shifted_U
#check shifted_maximum
#print axioms shifted_maximum
#check shifted_far
#print axioms shifted_far
#check shifted_finishes
#print axioms shifted_finishes
#check shifted_bypass
#print axioms shifted_bypass
#check returned_real
#print axioms returned_real
#check returned_integer
#print axioms returned_integer
#check returned_shifted
#print axioms returned_shifted
#check returned_bypass
#print axioms returned_bypass
end TileOp.PaperRoute
