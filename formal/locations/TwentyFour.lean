import TileOp.FalseBridge

/-!
# Which size of farm?

Keep the two primes of Figure 53 and the impostor Z where they are.
On the snapped grid can we give the same farmer all three and let him
report P and Q on his strips, while keeping Z off the strips themselves?

We allow every natural side, with no upper bound. We use exactly the
strips from the operator proof. A dot on their edge counts as visible.
-/

namespace TileOp.Landings.Side
open Grid Radial FalseBridge

def OnStrip (s i j : Nat) (p : Point) : Prop :=
  ∃ f, Strip s 6 i j f p.1.toNat p.2.toNat

def Puzzle (s i j : Nat) : Prop :=
  Halo s 6 i j Z.1.toNat Z.2.toNat ∧ ¬ OnStrip s i j Z ∧
  OnStrip s i j P ∧ OnStrip s i j Q

variable {s i j : Nat}

private theorem inside (room : Halo s 6 i j Z.1.toNat Z.2.toNat)
    (hidden : ¬ OnStrip s i j Z) :
    i*s + 7 ≤ 175926686 ∧ 175926686 + 7 ≤ (i+1)*s ∧
    j*s + 7 ≤ 836802521 ∧ 836802521 + 7 ≤ (j+1)*s := by
  have l : ¬ Near 6 (i*s) Z.1.toNat := fun h => hidden ⟨.left,room,h⟩
  have r : ¬ Near 6 ((i+1)*s) Z.1.toNat := fun h => hidden ⟨.right,room,h⟩
  have b : ¬ Near 6 (j*s) Z.2.toNat := fun h => hidden ⟨.bottom,room,h⟩
  have t : ¬ Near 6 ((j+1)*s) Z.2.toNat := fun h => hidden ⟨.top,room,h⟩
  simp [Halo,WideBand,Near,Z] at room l r b t
  omega

/-- P is one to the left and five up. Q is five to the right and one down. -/
private theorem offsets (h : Puzzle s i j) :
    14 ≤ s ∧
    (i*s = 175926679 ∨ (836802528 ≤ (j+1)*s ∧ (j+1)*s ≤ 836802532)) ∧
    (j*s = 836802514 ∨ (175926693 ≤ (i+1)*s ∧ (i+1)*s ≤ 175926697)) := by
  have room := inside h.1 h.2.1
  obtain ⟨f,_,p⟩ := h.2.2.1
  obtain ⟨g,_,q⟩ := h.2.2.2
  have : (i+1)*s = i*s+s := Nat.succ_mul i s
  refine ⟨by omega, ?_, ?_⟩
  · cases f <;> simp [Near,P] at p <;> omega
  · cases g <;> simp [Near,Q] at q <;> omega

/-- If both primes use opposite faces we need a small square. -/
private theorem small (lo : 14 ≤ s) (hi : s ≤ 18) :
    ¬ s ∣ 175926679 ∧ ¬ s ∣ 836802514 := by
  have c : ∀ u : Fin 19, 14 ≤ u.val →
      ¬ u.val ∣ 175926679 ∧ ¬ u.val ∣ 836802514 := by decide +kernel
  exact c ⟨s,by omega⟩ lo

/-- Try the 25 possible placements of the top right corner. Both
    coordinates have to be multiples of the size we choose. -/
private theorem corner {x y : Nat} (lo : 14 ≤ s)
    (hx : 175926693 ≤ x ∧ x ≤ 175926697) (hy : 836802528 ≤ y ∧ y ≤ 836802532)
    (dx : s ∣ x) (dy : s ∣ y) : s = 24 := by
  have cases25 : ∀ a b : Fin 5,
      Nat.gcd (175926693+a.val) (836802528+b.val) < 14 ∨
      Nat.gcd (175926693+a.val) (836802528+b.val) = 24 := by decide +kernel
  have e := cases25 ⟨x-175926693,by omega⟩ ⟨y-836802528,by omega⟩
  dsimp only at e
  rw [Nat.add_sub_of_le hx.1, Nat.add_sub_of_le hy.1] at e
  have d := Nat.dvd_gcd dx dy
  have g := Nat.le_of_dvd (Nat.gcd_pos_of_pos_left _ (by omega)) d
  rw [show x.gcd y = 24 by omega] at d
  exact (Nat.eq_of_dvd_of_lt_two_mul (by decide) d (by omega)).symm

theorem only (h : Puzzle s i j) : s = 24 := by
  obtain ⟨lo, p, q⟩ := offsets h
  have ix := Nat.dvd_mul_left s i
  have jy := Nat.dvd_mul_left s j
  rcases p with l | t <;> rcases q with b | r
  · rw [l] at ix
    rw [b] at jy
    have d : s ∣ 1 := Nat.dvd_gcd ix jy
    have := Nat.le_of_dvd (by decide) d
    omega
  · rw [l] at ix
    rw [Nat.succ_mul,l] at r
    exact False.elim ((small lo (by omega)).1 ix)
  · rw [b] at jy
    rw [Nat.succ_mul,b] at t
    exact False.elim ((small lo (by omega)).2 jy)
  · exact corner lo r t (Nat.dvd_mul_left s _) (Nat.dvd_mul_left s _)

/-- Measure from the lower left corner of the farm, ignoring its halo. -/
def localPoint (p : Point) : Point :=
  (p.1 - 24*7330278, p.2 - 24*34866771)

theorem coordinates :
    localPoint P = (13,22) ∧ localPoint Z = (14,17) ∧ localPoint Q = (19,16) := by
  decide

theorem which_strips (f : Face) :
    (Strip 24 6 7330278 34866771 f P.1.toNat P.2.toNat ↔ f = .top) ∧
    (Strip 24 6 7330278 34866771 f Q.1.toNat Q.2.toNat ↔ f = .right) ∧
    ¬ Strip 24 6 7330278 34866771 f Z.1.toNat Z.2.toNat := by
  cases f <;> simp [Strip,Halo,WideBand,Near,P,Q,Z]

theorem works : Puzzle 24 7330278 34866771 := by
  refine ⟨?_, ?_, ⟨.top,(which_strips .top).1.mpr rfl⟩,
    ⟨.right,(which_strips .right).2.1.mpr rfl⟩⟩
  · unfold Halo WideBand
    decide
  · rintro ⟨f,u⟩
    exact (which_strips f).2.2 u

theorem active : Active 855000001 855262145 24 7330278 34866771 :=
  ⟨175926686,836802521,by unfold InOctant; decide,
    by unfold Band; decide,by unfold Band; decide⟩

theorem answer (s i j : Nat) :
    Puzzle s i j ↔ s = 24 ∧ i = 7330278 ∧ j = 34866771 := by
  constructor
  · intro h
    have exact_side := only h
    have room := inside h.1 h.2.1
    subst s
    omega
  · rintro ⟨rfl,rfl,rfl⟩
    exact works

end TileOp.Landings.Side
