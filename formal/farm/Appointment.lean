import Shortcut
import Distances

/-!
# Meet me at the representative

How much do we pay for insisting on visiting R? A walk can revisit a
prime, but cannot make a jump of length zero. Count the walks and then
ask how many of them do not revisit any prime.
-/

namespace TileOp.Thirty
open Radial
set_option Elab.async false
set_option maxHeartbeats 3200000
set_option maxRecDepth 8192

private def past (z : Point) :=
  [z, atWall 7 64, atWall 12 67, atWall 12 71, atWall 10 73,
    atWall 7 76, goal]

private def two (x : Point) :=
  [atWall (-5) 40, x, atWall (-15) 42, atWall (-19) 44, atWall (-19) 48,
    atWall (-23) 52, atWall (-22) 57, atWall (-18) 59, atWall (-13) 62,
    atWall (-8) 61, B, C]

def beginningsR := [two (atWall (-11) 40),two (atWall (-10) 43)]
def endingsR := routes 8 R
def meetings := beginningsR.flatMap fun u => endingsR.map fun v => u ++ R::v

private def leads : Point → List Point → Point → Bool
  | p, [], q => decide (p = q)
  | p, x::xs, q => live p && live x && decide (p ≠ x ∧ distSq p x ≤ 36) && leads x xs q

variable {p : Point} {xs us vs : List Point}

private theorem onward {q : Point} (h : leads p us q = true) (g : Goes q vs) :
    Goes p (us ++ vs) := by
  induction us generalizing p with
  | nil =>
    have : p = q := of_decide_eq_true h
    rw [this]
    exact g
  | cons x tail ih =>
    simp only [leads,Bool.and_eq_true,decide_eq_true_eq] at h
    rw [List.cons_append,Goes]
    exact ⟨⟨prime h.1.1.1,prime h.1.1.2,h.1.2⟩,ih h.2⟩

private theorem away : Goes C (past F) ∧ Goes J (past H) := by
  have c : leads C (past F) goal = true := by decide +kernel
  have j : leads J (past H) goal = true := by decide +kernel
  exact ⟨onward c (show Goes goal [] from rfl),onward j (show Goes goal [] from rfl)⟩

/-- Stop before the visit to R. Replace the rest of the trip by a
    seven-jump walk to the goal from the last point before R. -/
private theorem replacement (g : Goes p (us ++ R::vs)) :
    Goes R vs ∧ (Goes p (us ++ past F) ∨ Goes p (us ++ past H)) := by
  induction us generalizing p with
  | nil =>
    change Edge GPrime 36 p R ∧ Goes R vs at g
    refine ⟨g.2,?_⟩
    rcases (neighbours p).mp (reverse g.1) with rfl|rfl
    · exact .inl away.1
    · exact .inr away.2
  | cons a rest ih =>
    rw [List.cons_append,Goes] at g
    obtain ⟨way,u⟩ := ih g.2
    rw [List.cons_append,List.cons_append,Goes,Goes]
    exact ⟨way,u.imp (fun v => ⟨g.1,v⟩) (fun v => ⟨g.1,v⟩)⟩

private theorem first_leg {z : Point} (g : Goes start (us ++ past z)) :
    12 ≤ us.length := by
  have h := lower g
  rw [List.length_append,show (past z).length = 7 from rfl] at h
  omega

private theorem second_leg (g : Goes R vs) : 8 ≤ vs.length :=
  first_time (by decide : 8 ≤ 18) (by decide +kernel : R ∈ layer 8) g

theorem at_least_21 (g : Goes start xs) (visit : R ∈ xs) : 21 ≤ xs.length := by
  obtain ⟨u,v,rfl⟩ := List.mem_iff_append.mp visit
  obtain ⟨rest,part⟩ := replacement g
  have := second_leg rest
  have := part.elim first_leg first_leg
  rw [List.length_append,List.length_cons]
  omega

private theorem returning : vs ∈ endingsR ↔ Goes R vs ∧ vs.length = 8 := by
  have base : Late R 8 := by
    intro i h
    exact (by decide +kernel : ∀ j : Fin 8, R ∉ layer j.val) ⟨i,h⟩
  exact listed base (by decide) (prime (by decide +kernel))

private theorem prefixes : ∀ u ∈ shortest,
    u.drop 12 = past F ∨ u.drop 12 = past H → u.take 12 ∈ beginningsR := by
  decide +kernel

private theorem approach {z : Point} (h : z = F ∨ z = H)
    (g : Goes start (us ++ past z)) (len : us.length = 12) : us ∈ beginningsR := by
  have entry := complete.mpr ⟨g,by rw [List.length_append,len]; rfl⟩
  have matchEnd : (us ++ past z).drop 12 = past F ∨ (us ++ past z).drop 12 = past H := by
    rw [List.drop_left' len]
    exact h.imp (congrArg past) (congrArg past)
  have t := prefixes _ entry matchEnd
  rwa [List.take_left' len] at t

theorem meet_iff : xs ∈ meetings ↔ Goes start xs ∧ R ∈ xs ∧ xs.length = 21 := by
  rw [meetings,List.mem_flatMap]
  constructor
  · rintro ⟨u,h,mem⟩
    obtain ⟨v,hv,rfl⟩ := List.mem_map.mp mem
    obtain ⟨g,n⟩ := returning.mp hv
    have ok : ∀ a ∈ beginningsR, a.length = 12 ∧ leads start (a ++ [R]) R = true := by
      decide +kernel
    obtain ⟨le,t⟩ := ok _ h
    have whole := onward t g
    rw [List.append_assoc] at whole
    exact ⟨whole,List.mem_append_right _ List.mem_cons_self,
      by rw [List.length_append,List.length_cons,le,n]⟩
  · rintro ⟨g,visit,len⟩
    obtain ⟨u,v,rfl⟩ := List.mem_iff_append.mp visit
    obtain ⟨rest,part⟩ := replacement g
    have := second_leg rest
    have first := part.elim first_leg first_leg
    rw [List.length_append,List.length_cons] at len
    have le : u.length = 12 := by omega
    refine ⟨u,?_,List.mem_map.mpr ⟨v,returning.mpr ⟨rest,by omega⟩,rfl⟩⟩
    exact part.elim (fun w => approach (.inl rfl) w le)
      (fun w => approach (.inr rfl) w le)

theorem visits :
    beginningsR.length = 2 ∧ endingsR.length = 28 ∧
    meetings.Nodup ∧ meetings.length = 56 ∧
    (meetings.filter (fun w => decide ((start::w).Nodup))).length = 16 ∧
    (meetings.filter (fun w => w[13]? == some C)).length = 40 ∧
    (∀ w ∈ meetings, w[11]? = some C ∧ w[12]? = some R ∧
      ((w[13]? = some C ∧ ¬ (start::w).Nodup) ∨
       (w[13]? = some J ∧ w[14]? = some H ∧ (start::w).Nodup))) ∧
    distSq C H = 26 := by
  decide +kernel

/-- Do the same thing to every one of the 56 lists. Remove landings
    13 and 14. This gives all 40 shortest walks via C. The 16 via H
    each turn up twice, once from each kind of detour. -/
def shorten (w : List Point) := w.take 12 ++ w.drop 14

def viaC := shortest.filter (fun w => decide (C ∈ w))

theorem saving :
    viaC.length = 40 ∧ (viaC.filter (fun w => decide (H ∈ w))).length = 16 ∧
    (∀ w ∈ meetings, shorten w ∈ viaC) ∧
    (∀ w ∈ viaC, (meetings.map shorten).count w = if H ∈ w then 2 else 1) := by
  decide +kernel

end TileOp.Thirty
