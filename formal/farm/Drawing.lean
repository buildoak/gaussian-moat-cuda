import Eraser
import Pencil

/-!
# Twenty, nineteen, twenty-one

Read the coloured jumps of Figure 17 only once, even though both farms
see them. The dark walks touch port 6 at different dots. Requiring
the impala to visit the representative is a third experiment.
-/

namespace TileOp.Thirty
open Radial
set_option Elab.async false
set_option maxHeartbeats 1800000
set_option maxRecDepth 4096

def blue := atWall (-5) 40
def leftEnd := atWall (-6) 59
def firstTen := [blue, atWall (-11) 40, atWall (-15) 42, atWall (-19) 44,
  atWall (-19) 48, atWall (-23) 52, atWall (-22) 57, atWall (-18) 59,
  atWall (-13) 62, atWall (-8) 61]
def green := [B,C,H]
def rightSix := [atWall 7 64, atWall 12 67, atWall 12 71,
  atWall 10 73, atWall 7 76, goal]
def drawing := firstTen ++ [leftEnd] ++ green ++ rightSix

private def follow : Point → List Point → Bool
  | p, [] => decide (p = goal)
  | p, q::xs => live p && live q && decide (p ≠ q ∧ distSq p q ≤ 36) && follow q xs

private theorem legal {p : Point} {xs : List Point} (h : follow p xs = true) : Goes p xs := by
  induction xs generalizing p with
  | nil =>
    change p = goal
    exact of_decide_eq_true h
  | cons q xs ih =>
    simp only [follow,Bool.and_eq_true,decide_eq_true_eq] at h
    rw [Goes]
    exact ⟨⟨prime h.1.1.1,prime h.1.1.2,h.1.2⟩,ih h.2⟩

private def hereT (p : Point) :=
  (Farm.around p).any fun i => decide (i < 2506 ∧ Farm.point i = p)
private def hereU (p : Point) :=
  (East.around p).any fun i => decide (i < 2540 ∧ East.point i = p)

private theorem localT {xs : List Point} (h : xs.all hereT = true) :
    ∀ p ∈ xs, Farm.inside p := by
  intro p hp
  have t := List.all_eq_true.mp h p hp
  rw [hereT,List.any_eq_true] at t
  obtain ⟨i,_,k⟩ := t
  exact (Farm.sites p).mpr ⟨i,of_decide_eq_true k⟩

private theorem localU {xs : List Point} (h : xs.all hereU = true) :
    ∀ p ∈ xs, East.inside p := by
  intro p hp
  have t := List.all_eq_true.mp h p hp
  rw [hereU,List.any_eq_true] at t
  obtain ⟨i,_,k⟩ := t
  exact (East.sites p).mpr ⟨i,of_decide_eq_true k⟩

/-- The dark walks in the two farms are joined inside the sixth
    port. The blue jump is inside port 5. -/
theorem coloured_pieces :
    (∀ p ∈ start :: (firstTen ++ [leftEnd]), Farm.inside p) ∧
    (∀ p ∈ H :: rightSix, East.inside p) ∧
    Farm.names .right 5 start ∧ Farm.names .right 5 blue ∧
    (∀ p ∈ leftEnd :: green, Farm.names .right 6 p ∧ East.names .left 6 p) ∧
    East.names .left 7 goal := by
  refine ⟨localT (by decide +kernel),localU (by decide +kernel),?_,?_,?_,?_⟩
  · exact ⟨Farm.rep .right 5,by decide +kernel,by decide +kernel,by decide +kernel⟩
  · have e : ∃ i ∈ Farm.around blue,
        i < 2506 ∧ Farm.point i = blue ∧ Farm.port .right i = 5 := by decide +kernel
    obtain ⟨i,_,hi,eq,num⟩ := e
    exact ⟨i,hi,eq,num⟩
  · intro p hp
    have mem : ∀ q ∈ leftEnd :: green, q ∈ six := by decide +kernel
    have onSix := (port p).mp (mem p hp)
    exact ⟨onSix,(Farm.matching 6 (by decide) (by decide) p).mp onSix⟩
  · exact ⟨East.rep .left 7,by decide +kernel,by decide +kernel,by decide +kernel⟩

theorem twenty :
    Goes start drawing ∧ drawing.length = 20 ∧ R ∉ drawing ∧
    drawing[10]? = some leftEnd ∧ distSq (atWall (-8) 61) B = 20 ∧
    drawing.eraseIdx 10 ∈ shortest :=
  ⟨legal (by decide +kernel),by decide,by decide,by decide,by decide,by decide +kernel⟩

/-- All the optimal appointments admit the advertised handover. -/
theorem handover {w : List Point} (h : w ∈ meetings) :
    w[12]? = some R ∧ (∀ p ∈ start :: w.take 13, Farm.inside p) ∧
      (∀ p ∈ w.drop 12, East.inside p) := by
  have all : ∀ u ∈ meetings, (start :: u.take 13).all hereT = true ∧
      (u.drop 12).all hereU = true := by decide +kernel
  exact ⟨(visits.2.2.2.2.2.2.1 _ h).2.1,localT (all _ h).1,localU (all _ h).2⟩

end TileOp.Thirty
