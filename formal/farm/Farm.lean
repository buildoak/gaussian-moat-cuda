import FarmLetter
import EastLetter
import FarmCorner

/-!
# Read Figure 17 and Appendix A.5 with the two actual letters

The indices of the prime records start at zero, as do the byte
offsets. The text numbers ports starting with 1.
-/

namespace TileOp.Farm
open Radial Local.Packet
set_option Elab.async false
set_option maxHeartbeats 800000

/-- The ordered table starts at a prime. -/
theorem first_dot : GPrime (19999757,70206970) := by
  have eq : point 0 = (19999757,70206970) := by decide +kernel
  have ⟨hp,_⟩ := (sites (19999757,70206970)).mpr ⟨0,by decide,eq⟩
  exact hp.1.1

/-- How to check a blank position from the finished table. -/
theorem gap : ¬ GPrime (19999887,70207028) := by
  intro hp
  have h : shell.graph.halo tile (19999887,70207028) := by
    change Grid.Halo 256 shell.C 78124 274246 19999887 70207028
    rw [margin]
    unfold Grid.Halo Grid.WideBand
    decide
  obtain ⟨i,lt,eq⟩ := (halo_primes h).mp hp
  simp only [point,x,y,Prod.mk.injEq] at eq
  have address : pos i = 15751 := by omega
  have pair : pos 512 = 15717 ∧ pos 513 = 15761 := by decide +kernel
  by_cases lo : i < 513
  · by_cases strict : i < 512
    · have := ordered _ _ strict (by decide)
      omega
    · have : i = 512 := by omega
      subst i
      omega
  · by_cases strict : 513 < i
    · have := ordered _ _ strict lt
      omega
    · have : i = 513 := by omega
      subst i
      omega

theorem factor : normSq (19999887,70207028) = 72551933 * 73451141 := by
  decide +kernel

theorem sieve_survivor :
    ∀ d : Nat, 2 ≤ d → d ≤ 10000 → normSq (19999887,70207028) % d ≠ 0 := by
  have test : (List.range 9999).all (fun i =>
      decide (normSq (19999887,70207028) % (i+2 : Nat) ≠ 0)) = true := by
    decide +kernel
  intro d lo hi
  have h := List.all_eq_true.mp test (d-2) (List.mem_range.mpr (by omega))
  simpa only [Nat.sub_add_cancel lo,decide_eq_true_eq] using h

/-- The two bottom representatives tied at abscissa 133 in §A.5.
    Order is broken by depth. 12 and 13 are zero-based slot indices. -/
theorem tie :
    rep .bottom 13 = 28 ∧ rep .bottom 14 = 97 ∧
    key .bottom (point 28) = (133,-4) ∧ key .bottom (point 97) = (133,4) ∧
    wire[16]? = some 11 ∧ wire[17]? = some 15 := by
  decide +kernel

def west (k : Nat) := point (rep .right k)
def east (k : Nat) := East.point (East.rep .left k)

theorem facing : Grid.Opposite tile .right East.tile .left :=
  ⟨rfl,rfl⟩

theorem same_strip : strip .right = East.strip .left := by
  funext p
  apply propext
  apply and_congr_right
  intro _
  change Grid.Strip shell.S shell.C tile.col tile.row .right p.1.toNat p.2.toNat ↔
    Grid.Strip shell.S shell.C East.tile.col East.tile.row .left p.1.toNat p.2.toNat
  rw [Grid.shared_strip facing, Grid.shared_strip (Grid.opposite_symm facing), and_comm]

private theorem representativesEqual :
    (List.range 16).all (fun k => decide (west (k+1) = east (k+1))) = true := by
  decide +kernel

theorem together {k : Nat} (lo : 1 ≤ k) (hi : k ≤ 16) : west k = east k := by
  have eq := List.all_eq_true.mp representativesEqual (k-1) (List.mem_range.mpr (by omega))
  simpa only [Nat.sub_add_cancel lo, decide_eq_true_eq] using eq

/-- The same sixteen actual sets of points in the same order. -/
theorem matching (k : Nat) (lo : 1 ≤ k) (hi : k ≤ 16) (p : Point) :
    names .right k p ↔ East.names .left k p := by
  rw [names_iff .right k p lo hi, East.names_iff .left k p lo hi, same_strip]
  rw [show point (rep .right k) = _ from together lo hi]
  rfl

/-- Port 6 is the same contact even though it has different site IDs,
    different group roots and different labels. -/
theorem six :
    rep .right 6 = 542 ∧ East.rep .left 6 = 540 ∧
    west 6 = (20000001,70207030) ∧ east 6 = (20000001,70207030) ∧
    root 542 = 5 ∧ East.root 540 = 174 ∧
    wire[68]? = some 5 ∧ East.wire[49]? = some 19 := by
  decide +kernel

def pair (p : Point) := inside p ∨ East.inside p

private theorem onT : Reach (Edge inside 36) (west 5) (west 6) := by
  apply (from_bytes (f := .right) (g := .right) (k := 4) (l := 5)
    (i := rep .right 5) (j := rep .right 6)
    (by decide +kernel) (by decide +kernel) (by decide +kernel) (by decide +kernel)).mp
  refine ⟨5,⟨3,by decide,rfl,?_⟩,⟨3,by decide,rfl,?_⟩⟩ <;> unfold entry <;> decide +kernel

private theorem onU : Reach (Edge East.inside 36) (east 6) (east 7) := by
  apply (East.from_bytes (f := .left) (g := .left) (k := 5) (l := 6)
    (i := East.rep .left 6) (j := East.rep .left 7)
    (by decide +kernel) (by decide +kernel) (by decide +kernel) (by decide +kernel)).mp
  refine ⟨19,⟨2,by decide,rfl,?_⟩,⟨2,by decide,rfl,?_⟩⟩ <;> unfold entry <;> decide +kernel

/-- Each of the two local paths must leave the common strip. -/
theorem via_six :
    Reach (Edge inside 36) (west 5) (west 6) ∧
    ¬ Reach (Edge (strip .right) 36) (west 5) (west 6) ∧
    Reach (Edge East.inside 36) (east 6) (east 7) ∧
    ¬ Reach (Edge (East.strip .left) 36) (east 6) (east 7) := by
  refine ⟨onT,?_,onU,?_⟩
  · unfold west
    rw [contacts sites .right _ _ (by decide +kernel) (by decide +kernel)
        (by decide +kernel) (by decide +kernel)]
    decide +kernel
  · unfold east
    rw [East.contacts East.sites .left _ _ (by decide +kernel) (by decide +kernel)
        (by decide +kernel) (by decide +kernel)]
    decide +kernel

/-- Neither farmer can do the whole job. Equal labels within each letter
    and equal *positions* between letters give a path in the union. -/
theorem combined :
    ¬ Reach (Edge inside 36) (west 5) (west 7) ∧
    ¬ Reach (Edge East.inside 36) (west 5) (west 7) ∧
    Reach (Edge pair 36) (west 5) (west 7) := by
  refine ⟨?_,?_,?_⟩
  · unfold west
    rw [roots sites ordered _ _ (by decide +kernel) (by decide +kernel)]
    decide +kernel
  · rw [together (k := 5) (by decide) (by decide), together (k := 7) (by decide) (by decide)]
    unfold east
    rw [East.roots East.sites East.ordered _ _ (by decide +kernel) (by decide +kernel)]
    decide +kernel
  · have a : Reach (Edge pair 36) (west 5) (west 6) :=
      onT.mono fun _ _ e => ⟨.inl e.1,.inl e.2.1,e.2.2⟩
    apply a.trans
    rw [together (k := 6) (by decide) (by decide), together (k := 7) (by decide) (by decide)]
    exact onU.mono fun _ _ e => ⟨.inr e.1,.inr e.2.1,e.2.2⟩

end TileOp.Farm
