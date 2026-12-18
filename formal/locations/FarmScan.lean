import TwoLetters
import TileOp.Worked

/-!
# All the sites of a small farm

Every prime dot in the list has a Lucas certificate. To check what
might be missing, first try a handful of small divisors and then
the ordinary base-two Fermat test. Across all 1,369 sites in either
square, the only additional survivor is the known composite.
-/

namespace TileOp.Landings.Side
open Radial Local Ink FalseBridge

def origin (t : field.Tile) : Point :=
  ((t.col * 24 : Nat) - (6 : Int), (t.row * 24 : Nat) - (6 : Int))

def Located (t : field.Tile) (p : Point) : Prop :=
  0 < p.1 ∧ p.1 < p.2 ∧ inner^2 ≤ normSq p ∧ normSq p ≤ outer^2 ∧
  Grid.Halo 24 6 t.col t.row p.1.toNat p.2.toNat

instance (t : field.Tile) (p : Point) : Decidable (Located t p) := by
  unfold Located Grid.Halo Grid.WideBand
  infer_instance

/-- A common factor gives a quick rejection. The product is smaller
    than even the smallest norm in the ring. -/
def product : Nat := 2 * 3 * 5 * 13 * 17 * 29 * 37 * 41 * 53 * 61 * 73 * 89 * 97

def passes (p : Point) :=
  decide (Nat.gcd (normSq p).toNat product = 1) && fermatTest p

def Covered (t : field.Tile) (ps : List Point) (lo n : Nat) : Prop :=
  ∀ i ∈ List.range' lo n, passes (Bitmap.coordinate (origin t) 37 i) = true →
    Bitmap.coordinate (origin t) 37 i ∈ ps

variable {t : field.Tile} {old added : List Point} {p : Point}

theorem Covered.join {lo a b : Nat}
    (h : Covered t added lo a) (k : Covered t added (lo+a) b) :
    Covered t added lo (a+b) := by
  intro i mem
  rw [← List.range'_append_1,List.mem_append] at mem
  exact mem.elim (h i) (k i)

structure Inventory (t : field.Tile) (old added : List Point) : Prop where
  left : 6 < t.col * 24
  primes : ∀ p ∈ old, GPrime p
  keep : ∀ p ∈ old, p ∈ added
  positions : ∀ p ∈ added, Located t p ∧ (p ∈ old ∨ p = Z ∨ p = Twin.Z')
  covered : Covered t added 0 (37 * 37)

theorem in_box {G : Point → Prop} (h : site field G t p) :
    Bitmap.inBox (origin t) 37 p := by
  have hx : 0 ≤ p.1 := h.1.1.2.1
  have hy : p.1 ≤ p.2 := h.1.1.2.2
  have halo : Grid.Halo 24 field.C t.col t.row p.1.toNat p.2.toNat := h.2
  rw [six] at halo
  unfold Grid.Halo Grid.WideBand at halo
  simp only [Bitmap.inBox,origin]
  omega

namespace Inventory
variable (d : Inventory t old added)
include d

private theorem pass (h : site field wrong t p) : passes p = true := by
  have hx : 0 < p.1 := by
    have left := d.left
    have box := (in_box h).1
    simp only [origin] at box
    omega
  have hy : p.1 ≤ p.2 := h.1.1.2.2
  have lo : inner^2 ≤ normSq p := h.1.2.1
  have hi : normSq p ≤ outer^2 := h.1.2.2
  unfold inner at lo
  unfold outer at hi
  rw [passes,Bool.and_eq_true,decide_eq_true_eq,fermatTest,decide_eq_true_eq,
    Overgraph.fermat_test _ (by omega)]
  rcases h.1.1.1 with hp | rfl | rfl
  · rcases hp with ⟨_,_,prime⟩ | ⟨zero,_⟩ | ⟨zero,_⟩
    · have common : Nat.gcd (normSq p).toNat product = 1 := by
        rcases prime.2 _ (Nat.gcd_dvd_left _ product) with one | eq
        · exact one
        have small := Nat.le_of_dvd (by decide : 0 < product)
          (Nat.gcd_dvd_right (normSq p).toNat product)
        unfold product at small eq
        omega
      exact ⟨common,Overgraph.fermat prime (fun h => by have := Nat.le_of_dvd (by decide) h; omega)⟩
    · omega
    · omega
  · exact ⟨by decide,first_fermat (by decide) first_Z⟩
  · exact ⟨by decide,first_fermat (by decide) first_Z⟩

theorem after : p ∈ added ↔ site field wrong t p := by
  constructor
  · intro m
    obtain ⟨⟨x,y,lo,hi,h⟩,choice⟩ := d.positions p m
    have correct : wrong p := choice.imp_left (d.primes p)
    refine ⟨⟨⟨correct,by omega,by omega⟩,lo,hi⟩,?_⟩
    change Grid.Halo 24 field.C t.col t.row p.1.toNat p.2.toNat
    rw [six]
    exact h
  · intro h
    have box := in_box h
    have index := Bitmap.address_inside box
    have check := d.covered (Bitmap.address (origin t) 37 p) (by rw [← List.range_eq_range']; exact List.mem_range.mpr index)
    rw [Bitmap.decode_inside box] at check
    exact check (d.pass h)

theorem before : p ∈ old ↔ site field GPrime t p := by
  constructor
  · intro m
    have h := d.after.mp (d.keep p m)
    exact ⟨⟨⟨d.primes p m,h.1.1.2⟩,h.1.2⟩,h.2⟩
  · intro h
    have prime : GPrime p := h.1.1.1
    have yes : site field wrong t p := ⟨⟨⟨.inl prime,h.1.1.2⟩,h.1.2⟩,h.2⟩
    rcases (d.positions p (d.after.mpr yes)).2 with m | rfl | rfl
    · exact m
    · exact False.elim (not_prime_Z prime)
    · exact False.elim (Twin.bad prime)

end Inventory
end TileOp.Landings.Side
