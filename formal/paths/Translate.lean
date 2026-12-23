import Thresholds
import TileOp.FixedWidth
import TileOp.Walk

/-!
# The gap in the May search (§6.2)

For a fixed width W, compare [r, r + W] with two *other* annuli.
A walk across [a, T] works inside it, after trimming both ends.
A barrier in [b, T + 1] rules out any crossing that would have to pass
through it. For a ≤ r ≤ b every integer r + W satisfies one of these
two tests. We never compare two translates by inclusion.
-/

namespace TileOp.Translate
open Radial Overgraph

variable {P : Point → Prop} {K a b T W r : Int}

/-- Keep the walk from its last entry at r to its first visit to the
    outer collar at r + W. The retained annulus must exceed one jump. -/
theorem inside (hk : 0 ≤ K) (ha : 0 < a) (hw : 0 < W) (width : K < W ^ 2)
    (wide : Crosses P K a T) (lo : a ≤ r) (hi : r + W ≤ T) :
    Crosses P K r (r + W) :=
  crossing_subannulus hk (by omega) lo (by omega) (by omega)
    (by rw [show r + W - r = W by omega]; exact width) hi wide

/-- Here the annulus that must exceed one jump is the barrier itself. -/
theorem outside (hk : 0 ≤ K) (hr : 0 < r) (gap : b < T) (width : K < (T - b) ^ 2)
    (barrier : ¬ Crosses P K b T) (lo : r ≤ b) (hi : T ≤ r + W) :
    ¬ Crosses P K r (r + W) :=
  fun hit => barrier (crossing_subannulus hk (by omega) lo (by omega) gap width hi hit)

/-- The two tests meet because the outer radii T and T + 1 are consecutive.
    The conclusion is local to the interval from a to b. -/
theorem cutoff (hk : 0 ≤ K) (ha : 0 < a) (hw : 0 < W) (width : K < W ^ 2)
    (gap : b < T + 1) (barrierWidth : K < (T + 1 - b) ^ 2)
    (wide : Crosses P K a T) (barrier : ¬ Crosses P K b (T + 1)) :
    ∀ r, a ≤ r → r ≤ b → (Crosses P K r (r + W) ↔ r ≤ T - W) := by
  intro r lo hi
  constructor
  · intro hit
    exact Int.le_of_not_gt fun gt =>
      outside hk (by omega) gap barrierWidth barrier hi (by omega) hit
  · exact fun le => inside hk ha hw width wide lo (by omega)

/-- One walk proves all 113 positive answers, independently of the CPU bound. -/
theorem positive (wide : Crosses GPrime 36 72739432 72772312) :
    ∀ r, 72739432 ≤ r → r ≤ 72739544 → Crosses GPrime 36 r (r + 32768) :=
  fun _ lo hi => inside (by decide) (by decide) (by decide) (by decide) wide lo (by omega)

/-- The same scan bound as in §D.4 suffices for all 16 exclusions.
    Each annulus contains [72739560, 72772313], of width 32753. -/
theorem negative (bound : Upper (Kept 72739560) 36 72739560 72772328 5295808621046761) :
    ∀ r, 72739545 ≤ r → r ≤ 72739560 → ¬ Crosses GPrime 36 r (r + 32768) :=
  fun _ lo hi => outside (by decide) (by omega) (by decide) (by decide)
    (Thresholds.exclude36 bound).1 hi (by omega)

theorem classification (wide : Crosses GPrime 36 72739432 72772312)
    (bound : Upper (Kept 72739560) 36 72739560 72772328 5295808621046761) :
    ∀ r, 72739432 ≤ r → r ≤ 72739560 →
      (Crosses GPrime 36 r (r + 32768) ↔ r ≤ 72739544) :=
  cutoff (W := 32768) (by decide) (by decide) (by decide) (by decide)
    (by decide) (by decide) wide (Thresholds.exclude36 bound).1

/-- The appendix supplies a crossing farther out at the same width.
    The change of answer above therefore need not persist. -/
theorem three36 (wide : Crosses GPrime 36 72739432 72772312)
    (bound : Upper (Kept 72739560) 36 72739560 72772328 5295808621046761)
    (later : Crosses GPrime 36 73339843 73372611) :
    Crosses GPrime 36 72739496 72772264 ∧ ¬ Crosses GPrime 36 72739560 72772328 ∧
    Crosses GPrime 36 73339843 73372611 :=
  ⟨positive wide 72739496 (by decide) (by decide),
    negative bound 72739560 (by decide) (by decide), later⟩

/-- Even without a scan premise, K = 4 and W = 12 refute both directions
    of a general monotonicity claim for translation. -/
theorem neither_direction :
    ¬ (∀ r s : Int, 0 < r → r ≤ s → Crosses GPrime 4 r (r + 12) → Crosses GPrime 4 s (s + 12)) ∧
    ¬ (∀ r s : Int, 0 < r → r ≤ s → Crosses GPrime 4 s (s + 12) → Crosses GPrime 4 r (r + 12)) := by
  obtain ⟨first, gap, last⟩ := Annulus.FixedWidth.three_shells
  exact ⟨fun h => gap (h 35 36 (by decide) (by decide) first),
    fun h => gap (h 36 46 (by decide) (by decide) last)⟩

end TileOp.Translate
