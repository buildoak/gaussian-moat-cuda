import TileOp.Sieve

/-!
# The last active tile

The vertical axis reaches the outer radius. Even if this happens to be
a grid line, the tile that starts there is active. Its entire closed halo
matters for the signed coordinate invariant, before radial clipping.

Sharpness here concerns fitting every coordinate of every halo. No
assertion is made that a program must materialize all those coordinates.
-/

namespace TileOp.Sieve
open Radial

variable {ri ro S C : Nat}

/-- The radius check is both sufficient and necessary for the full
    signed halo invariant. The witness for necessity lies on the axis. -/
theorem all_halos_fit_iff (hr : ri ≤ ro) (hs : 0 < S) :
    (∀ (t : Grid.Job ri ro S) (w : Point), SignedHalo t C w → Fits w) ↔
      Supported ro S C := by
  refine ⟨?_, fun h t _ hw => halo_fits t h hw⟩
  intro fits
  have p : Grid.InOctant ri ro 0 ro := by
    simpa [Grid.InOctant] using Nat.mul_self_le_mul_self hr
  let t : Grid.Job ri ro S := ⟨0, ro / S, 0, ro, p,
    by simp [Grid.Band], Grid.band_of_div hs ro⟩
  let top := (ro / S + 1) * S + C
  have halo : SignedHalo t C (0, top) := by
    simp only [SignedHalo, SignedBand, t, top, Nat.zero_mul, Nat.succ_mul]
    omega
  have bound : (top : Int) ≤ 2147483647 := (fits t _ halo).2.2
  unfold top at bound
  have next : ro / S + 1 ≤ (2147483647 - C) / S :=
    (Nat.le_div_iff_mul_le hs).mpr (by omega)
  exact (Nat.div_lt_iff_lt_mul hs).mp next

/-- All campaign collars through six grid steps have the same limit. -/
theorem campaign_radius_iff (hr : ri ≤ ro) (hc : C ≤ 6) :
    (∀ (t : Grid.Job ri ro 256) (w : Point), SignedHalo t C w → Fits w) ↔
      ro ≤ 2147483391 := by
  rw [all_halos_fit_iff hr (by decide)]
  unfold Supported
  omega

/-- After the radial check, the norm has a further bit of headroom. -/
theorem clipped_norm_bound {w : Point} (hs : Supported ro 256 C) (hc : C ≤ 6)
    (hi : normSq w ≤ (ro : Int) ^ 2) : normSq w < 2 ^ 62 := by
  unfold Supported at hs
  have top : (ro : Int) ≤ 2147483391 := by omega
  have := sq_mono (by omega) top
  omega

end TileOp.Sieve
