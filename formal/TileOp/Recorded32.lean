import TileOp.Streaming

/-!
# Counting the reports at K = 32

Column i begins at tile row i − 1, except that the first begins at 0.
The lower left corner of the top tile must be inside the outer circle.
Test the previous top row and then its predecessor. Each proposed row
must pass both inequalities, so no bound on a change of height is needed.
-/

namespace TileOp.ReportCount
open Grid

private def sq (i : Nat) := (i * 256) * (i * 256)

private def correct (i j : Nat) := 0 < j ∧ i ≤ j ∧
    sq i + sq j ≤ 2823061 * 2823061 ∧ 2823061 * 2823061 < sq i + sq (j+1)

private instance (i j : Nat) : Decidable (correct i j) := by
  unfold correct
  infer_instance

private theorem height_eq {i j : Nat} (h : correct i j) :
    height 101 2823061 256 i = j + 1 - (i - 1) := by
  obtain ⟨pos, diag, inside, beyond⟩ := h
  unfold sq at inside beyond
  have floor (x : Nat) (hx : 0 < x) : 101 * 101 ≤ x * 256 * (x * 256) :=
    Nat.mul_self_le_mul_self (by omega)
  have low : Active 101 2823061 256 i (i - 1) := by
    cases i with
    | zero => exact ⟨101,101,by unfold InOctant; decide, by unfold Band; decide,
        by unfold Band; decide⟩
    | succ k =>
      have near := Nat.mul_self_le_mul_self (Nat.mul_le_mul_right 256 diag)
      exact ⟨(k+1)*256, (k+1)*256, ⟨Nat.le_refl _, by have := floor (k+1) (by omega); omega,
        by omega⟩, Band.start _ _, Band.stop _ _⟩
  have high : Active 101 2823061 256 i j :=
    ⟨i*256, j*256, ⟨Nat.mul_le_mul_right _ diag, by have := floor j pos; omega, inside⟩,
      Band.start _ _, Band.start _ _⟩
  have bounds {k : Nat} (hit : Active 101 2823061 256 i k) :
      i - 1 ≤ k ∧ k ≤ j := by
    obtain ⟨x,y,⟨xy,_,upper⟩,⟨x0,_⟩,⟨y0,y1⟩⟩ := hit
    refine ⟨by omega, Nat.le_of_not_gt fun jt => ?_⟩
    exact Nat.not_le.mpr beyond (Nat.le_trans (Nat.add_le_add
      (Nat.mul_self_le_mul_self x0)
      (Nat.mul_self_le_mul_self (Nat.le_trans (Nat.mul_le_mul_right 256 jt) y0))) upper)
  have slice (k : Nat) := active_slice (i := i) (j := k)
    (by decide : 101 < 2823061) (by decide : 0 < 256)
  rw [slice] at low high
  have bottom := bounds ((slice (rowStart 101 2823061 256 i)).mpr ⟨by omega,by omega⟩)
  have top := bounds ((slice (rowStart 101 2823061 256 i + height 101 2823061 256 i - 1)).mpr
    ⟨by omega, by omega⟩)
  omega

private def check : Nat → Nat → Nat → Nat → Bool
  | 0, _, _, total => decide (total = 47772405)
  | n+1, i, prev, total =>
    let j := if sq i + sq prev ≤ 2823061 * 2823061 then prev else prev - 1
    decide (correct i j) && check n (i+1) j (total + (j+1-(i-1)))

private theorem count {n i prev : Nat}
    (ok : check n i prev (firstId 101 2823061 256 i) = true) :
    firstId 101 2823061 256 (i+n) = 47772405 := by
  induction n generalizing i prev with
  | zero => simpa [check] using ok
  | succ n ih =>
    rw [check, Bool.and_eq_true, decide_eq_true_eq] at ok
    rw [show i + n.succ = (i+1) + n by omega]
    apply ih (prev := if sq i + sq prev ≤ 2823061 * 2823061 then prev else prev - 1)
    rw [firstId, height_eq ok.1]
    exact ok.2

set_option maxRecDepth 65536 in
private theorem total : firstId 101 2823061 256 7798 = 47772405 :=
  count (n := 7798) (i := 0) (prev := 11027) (by decide +kernel)

/-- Count the tiles in the closed octant, including tiles that touch
    only at a corner on the diagonal. -/
theorem jobs : jobCount 101 2823061 256 = 47772405 := by
  unfold jobCount
  rw [show columnCount 2823061 256 = 7798 from Replay32.columns]
  exact total

open Radial OctantCount

/-- Report arrays only. The two ordinary-prime counts give the denominator.
    The last two divisions truncate bits per prime after seven decimal places. -/
theorem traffic (top : pi 1 7969673409721 = 138994558173)
    (axis : pi 3 2823061 = 102566) :
    let tiles := jobCount 101 2823061 256
    let sites := 138994660106
    let ordinary := tiles * 256
    let weighted := tiles * (256 + 128 * (4 + 8) + 4 * 4)
    Counts (Ring (Oct GPrime) 101 2823061) sites ∧
    ordinary = 12229735680 ∧ weighted = 86372508240 ∧
    ordinary * 8 * 10^7 / sites = 7038967 ∧
    weighted * 8 * 10^7 / sites = 49712705 := by
  rw [jobs]
  exact ⟨Replay32.replay_count top axis, by decide⟩

end TileOp.ReportCount

namespace TileOp.Streaming
open Radial Local Source32.Census OctantCount

/-- Apply the reduction to the two measured numbers and put the endpoint
    in the paper's octant. Correct local reports, counts, maxima and choice
    of representatives remain hypotheses, as do both measured numbers. -/
theorem recorded32 {w : Replay32.shell.Tile → Packet.Wire} {A : Replay32.shell.Reports}
    {rows : List (Item Replay32.shell)} {reps : Nat → List (Key Replay32.shell)}
    (ok : ReportsOK Replay32.shell w A) (table : Table Replay32.shell A rows)
    (roots : Valid (a := Replay32.shell) w reps)
    (counted : (result Replay32.shell w reps rows).count = 103711267960)
    (peak : (result Replay32.shell w reps rows).peak = 7969636944389) :
    Replay32.Negative ∧ Counts Source32.Component 103711268594 ∧
    Source32.Component (1879505,2106442) ∧
    (∀ q, OriginReach GPrime 32 q → normSq q ≤ 7969636944389) ∧
    ∀ q, Source32.Component q → normSq q = 7969636944389 → q = (1879505,2106442) := by
  obtain ⟨negative, size, reach, bound⟩ := replay32 ok table roots peak
  rw [counted] at size
  have prime : Oct GPrime (1879505,2106442) := by
    rw [← K32.endpoint_fold]
    exact ⟨(gprime_fold _).mpr K32.endpoint_prime, fold_octant _⟩
  refine ⟨negative, size, ⟨prime, origin_swap reach⟩, ?_, ?_⟩
  · intro q h
    simpa only [K32.endpoint_norm] using bound q h
  · exact fun _ h eq => norm_unique h.1 prime (eq.trans (by decide))

end TileOp.Streaming
