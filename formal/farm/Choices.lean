import Thirty

/-!
# All 2³⁰ choices in the port experiment
One bit per original member, with 1 for a site left in place. We can
reuse the bit packing lemma for the two collar masks in a TileOp report.
-/

namespace TileOp.Thirty
open Radial Local.Packet
set_option Elab.async false
set_option maxHeartbeats 500000
set_option maxRecDepth 4096

def available (m : Nat) (p : Point) := p ∉ six ∨ m.testBit (six.idxOf p) = true

theorem rules (m : Nat) : Rules (available m) := fun _ h => .inl h

def dot (k : Nat) := (six[k]?).getD start

private theorem back : ∀ k : Fin 30, dot k.val ∈ six ∧ six.idxOf (dot k.val) = k.val := by
  decide +kernel

private theorem forth : ∀ p ∈ six, six.idxOf p < 30 ∧ dot (six.idxOf p) = p := by
  decide +kernel

/-- Every permitted choice is described by a 30-bit number. -/
theorem encode_choice {ok : Point → Prop} (h : Rules ok) :
    ∃ m, m < 2^30 ∧ available m = ok := by
  classical
  let bits := fun i => decide (ok (dot i))
  refine ⟨packBits bits 0 30,pack_lt _ _ _,?_⟩
  funext p
  apply propext
  by_cases hp : p ∈ six
  · obtain ⟨lt,eq⟩ := forth p hp
    simp only [available,hp,not_true_eq_false,false_or,unpack_bit bits 0 30 _ lt,
      Nat.zero_add,bits,eq,decide_eq_true_eq]
  · exact iff_of_true (.inl hp) (h p hp)

/-- None of those numbers describes the same choice twice. -/
theorem unique_choice {m n : Nat} (hm : m < 2^30) (hn : n < 2^30)
    (same : available m = available n) : m = n := by
  apply Nat.eq_of_testBit_eq
  intro i
  by_cases small : i < 30
  · have eq := congrFun same (dot i)
    obtain ⟨mem,whereIs⟩ := back ⟨i,small⟩
    simp only [available,mem,not_true_eq_false,false_or,whereIs] at eq
    exact Bool.eq_iff_iff.mpr (Iff.of_eq eq)
  · have le := Nat.pow_le_pow_right (by decide : 2 > 0) (show 30 ≤ i by omega)
    rw [Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hm le),
        Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hn le)]

def testEight (m : Nat) : Bool :=
  (m.testBit 0 && (m.testBit 3 || m.testBit 4)) ||
  (m.testBit 1 && (m.testBit 2 && (m.testBit 5 || (m.testBit 6 || m.testBit 7))))

private theorem firstEight :
    A ∈ six ∧ B ∈ six ∧ C ∈ six ∧ D ∈ six ∧ E ∈ six ∧ F ∈ six ∧ G ∈ six ∧ H ∈ six := by
  decide +kernel

theorem bits_iff (m : Nat) : Via (available m) ↔ testEight (m % 2^8) = true := by
  obtain ⟨a,b,c,d,e,f,g,h⟩ := firstEight
  rw [answer (rules m)]
  simp only [Works,available,a,b,c,d,e,f,g,h,not_true_eq_false,false_or,testEight,
    Nat.testBit_mod_two_pow,Bool.or_eq_true,Bool.and_eq_true]
  simp only [show (decide (0 < 8)) = true by decide, show (decide (1 < 8)) = true by decide,
    show (decide (2 < 8)) = true by decide, show (decide (3 < 8)) = true by decide,
    show (decide (4 < 8)) = true by decide, show (decide (5 < 8)) = true by decide,
    show (decide (6 < 8)) = true by decide, show (decide (7 < 8)) = true by decide,true_and]
  rfl

/-- Each pattern for the eight relevant primes has exactly 2²² extensions.
    In a fixed row, u is the low eight bits and v is the rest. -/
theorem extensions (u v : Nat) (lo : u < 2^8) :
    ((2^8 * v + u < 2^30) ↔ v < 2^22) ∧
    (2^8 * v + u) / 2^8 = v ∧ (2^8 * v + u) % 2^8 = u ∧
    (Via (available (2^8 * v + u)) ↔ testEight u = true) := by
  have rem : (2^8 * v + u) % 2^8 = u := by omega
  rw [bits_iff,rem]
  exact ⟨by omega,by omega,rfl,Iff.rfl⟩

theorem totals :
    ((List.range 256).filter testEight).length = 131 ∧
    ((List.range 256).filter (!testEight ·)).length = 125 ∧
    131 * 2^22 = 549453824 ∧ 125 * 2^22 = 524288000 := by
  decide +kernel

/-! ## The drawing between jumps 9 and 15 -/

private def landings (i : Nat) := (shortest[i]?).getD []

def beginnings := (List.range 2).map fun i => (landings (60*i)).take 9
def middles := (List.range 15).map fun i => ((landings (4*i)).drop 9).take 6
def endings := (List.range 4).map fun i => (landings i).drop 15

/-- Pick the three pieces independently. The list obtained by concatenating
    them in this order is exactly the complete list, without repeats. -/
theorem split_at_the_fence :
    beginnings.length = 2 ∧ middles.length = 15 ∧ endings.length = 4 ∧
    beginnings.Nodup ∧ middles.Nodup ∧ endings.Nodup ∧
    (∀ x ∈ beginnings, x.length = 9 ∧ x.getLast? = some (atWall (-13) 62)) ∧
    (∀ y ∈ middles, y.length = 6 ∧ y.getLast? = some (atWall 12 67)) ∧
    (∀ z ∈ endings, z.length = 4 ∧ z.getLast? = some goal) ∧
    shortest = beginnings.flatMap (fun x =>
      middles.flatMap fun y => endings.map fun z => x ++ y ++ z) := by
  decide +kernel

end TileOp.Thirty
