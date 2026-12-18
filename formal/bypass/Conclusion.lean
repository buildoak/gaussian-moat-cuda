import Observed
import ShortcutLeftDone
import ShortcutRightDone
import ActualLeftDone
import ActualRightDone
import AddedLeftDone
import AddedRightDone

/-!
There are two different questions here. Preserve the two neighbours of
the bad step, or preserve only U and V farther along the walk?

With fixed neighbours, two jumps become 123. Allow the route to change
between U and V and the minimum goes from 113 to 114. In both cases
we count walks by their sequences of landing points.
-/

namespace TileOp.Bypass
open Radial

theorem local_scene :
    normSq X = 455113172092349 ∧ normSq X = 8709317 * 52255897 ∧ ¬ GPrime X ∧
    GPrime S ∧ (∀ p, Neighbour X p ↔ p = S ∨ p = A ∨ p = B) ∧
    (∀ p, Neighbour S p ↔ p = T) ∧ Edge GPrime 36 A B := by
  have s := ((aroundX S).mpr (by simp)).1
  have a := ((aroundX A).mpr (by simp)).1
  have b := ((aroundX B).mpr (by simp)).1
  refine ⟨by decide +kernel, by decide +kernel, reject (d := 8709317) (by decide +kernel),
    s, ?_, ?_, a, b, by decide +kernel⟩
  · intro p
    rw [aroundX]
    simp [or_left_comm, or_comm]
  · intro p
    rw [aroundS, List.mem_singleton]

private theorem start : S ∈ shortcutLeft.road 0 := by decide +kernel
private theorem exitA : A ∈ shortcutRight.road 0 := by decide +kernel
private theorem exitB : B ∈ shortcutRight.road 0 := by decide +kernel

theorem halves :
    Exactly 109200 (Fits GPrime S M 56) ∧ Exactly 38880 (Fits GPrime A M 67) ∧
    Exactly 38880 (Fits GPrime B M 67) :=
  ⟨shortcutLeftComplete.sound.exact start (Nat.zero_add 56),
   shortcutRightComplete.sound.exact exitA (Nat.zero_add 67),
   shortcutRightComplete.sound.exact exitB (Nat.zero_add 67)⟩

private theorem shortcutMeet : MeetOnly shortcutLeft 56 shortcutRight 67 :=
  separated shortcutLeftComplete shortcutRightComplete

theorem junction : Forced GPrime S A M 56 67 ∧ Forced GPrime S B M 56 67 :=
  ⟨forced shortcutLeftComplete.sound shortcutRightComplete.sound shortcutMeet start exitA,
   forced shortcutLeftComplete.sound shortcutRightComplete.sound shortcutMeet start exitB⟩

theorem bypass : Answer GPrime S A 123 4245696000 ∧ Answer GPrime S B 123 4245696000 :=
  ⟨answer shortcutLeftComplete.sound shortcutRightComplete.sound shortcutMeet
    start exitA (by decide +kernel),
   answer shortcutLeftComplete.sound shortcutRightComplete.sound shortcutMeet
    start exitB (by decide +kernel)⟩

theorem actual :
    Answer GPrime U V 114 3234816000 ∧ Forced GPrime U V J 72 42 ∧
    Exactly 22464000 (Fits GPrime U J 72) ∧ Exactly 144 (Fits GPrime V J 42) := by
  have a : U ∈ actualLeft.road 0 := by decide +kernel
  have b : V ∈ actualRight.road 0 := by decide +kernel
  have meet := separated actualLeftComplete actualRightComplete
  exact ⟨answer actualLeftComplete.sound actualRightComplete.sound meet a b (by decide +kernel),
    forced actualLeftComplete.sound actualRightComplete.sound meet a b,
    actualLeftComplete.sound.exact a (Nat.zero_add 72),
    actualRightComplete.sound.exact b (Nat.zero_add 42)⟩

theorem added :
    Answer WithX U V 113 136249344 ∧ Forced WithX U V X 53 60 ∧
    Exactly 2816 (Fits WithX U X 53) ∧ Exactly 48384 (Fits WithX V X 60) := by
  have a : U ∈ addedLeft.road 0 := by decide +kernel
  have b : V ∈ addedRight.road 0 := by decide +kernel
  have meet := separated addedLeftComplete addedRightComplete
  exact ⟨answer addedLeftComplete.sound addedRightComplete.sound meet a b (by decide +kernel),
    forced addedLeftComplete.sound addedRightComplete.sound meet a b,
    addedLeftComplete.sound.exact a (Nat.zero_add 53),
    addedRightComplete.sound.exact b (Nat.zero_add 60)⟩

#print axioms local_scene
#print axioms halves
#print axioms junction
#print axioms bypass
#print axioms actual
#print axioms added

end TileOp.Bypass
