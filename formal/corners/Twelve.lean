import Corners

/-!
# Ten squares on a ring of width one

Take radii 11 and 12 and a grid of side 2. The top square in the first
column gets in by one corner. So does a square below the diagonal.
In column 1 there is an active square with no corners in the ring.
-/

namespace TileOp.Grid.Corners.Twelve

theorem disks :
    inside 11 2 = 30 ∧ outside 12 2 = 36 ∧ disk 36 = 20 ∧ disk 30 = 17 ∧
    floorRoot 30 + 1 = 6 ∧ last 36 - last 30 = 1 := by
  have check (n y : Nat) (lo : y*y ≤ n) (hi : n < (y+1)*(y+1)) :
      floorRoot n = y := by
    have := le_floorRoot.mpr lo
    have := le_floorRoot (a := y+1) (n := n)
    omega
  have x : last 36 = 4 := check _ 4 (by decide) (by decide)
  have y : last 30 = 3 := check _ 3 (by decide) (by decide)
  unfold disk
  rw [x,y]
  simp only [partialSum, tall, Nat.reduceMul, Nat.reduceSub]
  rw [check 36 6 (by decide) (by decide), check 35 5 (by decide) (by decide),
    check 32 5 (by decide) (by decide), check 27 5 (by decide) (by decide),
    check 20 4 (by decide) (by decide), check 30 5 (by decide) (by decide),
    check 29 5 (by decide) (by decide), check 26 5 (by decide) (by decide),
    check 21 4 (by decide) (by decide)]
  decide

theorem ten : jobCount 11 12 2 = 10 := by
  obtain ⟨a,b,c,d,e,f⟩ := disks
  have h := count (r := 11) (R := 12) (S := 2) (by decide) (by decide) (by decide)
  rw [a,b] at h
  omega

def Here (i j a b : Nat) :=
  InOctant 11 12 a b ∧ Band 2 i a ∧ Band 2 j b

theorem corners :
    2^2 + 10^2 = 104 ∧ 4^2 + 10^2 = 116 ∧ 2^2 + 12^2 = 148 ∧ 4^2 + 12^2 = 160 :=
  by decide

/-- Only the middle row is in the ring. Both corner rows miss it. -/
theorem middle (a b : Nat) :
    Here 1 5 a b ↔ 2 ≤ a ∧ a ≤ 4 ∧ b = 11 := by
  constructor
  · rintro ⟨h,ax,_⟩
    have small := Nat.mul_self_le_mul_self ax.1
    have big := Nat.mul_self_le_mul_self ax.2
    have hits := h.2
    have lo : 10 < b := by
      apply Nat.lt_of_not_ge
      intro low
      have := Nat.mul_self_le_mul_self low
      omega
    have hi : b < 12 := by
      apply Nat.lt_of_not_ge
      intro high
      have := Nat.mul_self_le_mul_self high
      omega
    exact ⟨ax.1,ax.2,by omega⟩
  · rintro ⟨lo,hi,rfl⟩
    have := Nat.mul_self_le_mul_self hi
    exact ⟨⟨by omega, by omega, by omega⟩,⟨lo,hi⟩,by unfold Band; decide⟩

theorem diagonal (a b : Nat) : Here 4 3 a b ↔ a = 8 ∧ b = 8 := by
  constructor
  · rintro ⟨h,ax,ay⟩
    have lo : 8 ≤ a := ax.1
    have hi : b ≤ 8 := ay.2
    have := h.1
    omega
  · rintro ⟨rfl,rfl⟩
    unfold Here InOctant Band
    decide

theorem axis (a b : Nat) : Here 0 6 a b ↔ a = 0 ∧ b = 12 := by
  constructor
  · rintro ⟨h,_,ay⟩
    have lo : 12 ≤ b := ay.1
    have hi := h.bound
    have eq : b = 12 := by omega
    rw [eq] at h
    have := h.2.2
    have := le_of_square_le (a := a) (b := 0) (by omega)
    omega
  · rintro ⟨rfl,rfl⟩
    unfold Here InOctant Band
    decide

theorem three :
    Active 11 12 2 1 5 ∧ Active 11 12 2 4 3 ∧ Active 11 12 2 0 6 :=
  ⟨⟨3,11,(middle 3 11).mpr (by decide)⟩,
    ⟨8,8,(diagonal 8 8).mpr ⟨rfl,rfl⟩⟩,
    ⟨0,12,(axis 0 12).mpr ⟨rfl,rfl⟩⟩⟩

end TileOp.Grid.Corners.Twelve
