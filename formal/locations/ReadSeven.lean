import FarmFirst
import FarmSecond
import FarmRounds

/-!
# Read bytes 7 and 14

For the first farm, have a look at the third port at the top and the
third on the right. Read the names of the two groups behind them. Now
allow the extra landing and read the same two bytes again.

We start counting at zero. All the bytes after the last occupied
slot are zero here, including both masks and the status byte.
-/

namespace TileOp.Landings.Side
open Radial Local Ink FalseBridge

set_option Elab.async false
set_option maxRecDepth 8192

noncomputable def record (G : Point → Prop) (t : field.Tile) :=
  letter field G field.innerTest field.outerTest (fun _ => True) t

def bytes (w : Packet.Wire) := (List.range 256).map (Packet.read w)

def pad (used : List Nat) := used ++ List.replicate (256 - used.length) 0

theorem first_before :
    bytes (record GPrime farm) = pad [1,4,3,3, 1, 6,2,5,3, 1,2,6, 1,3,4] := by
  exact (congrArg bytes firstPrime_checked.packet).trans (by decide +kernel)

theorem first_after :
    bytes (record wrong farm) = pad [1,4,3,3, 1, 5,2,4,3, 1,2,5, 1,3,4] := by
  exact (congrArg bytes firstAdded_checked.packet).trans (by decide +kernel)

theorem second_before :
    bytes (record GPrime secondFarm) = pad [3,1,3,2, 1,3,2, 2, 1,3,2, 2,2] := by
  exact (congrArg bytes secondPrime_checked.packet).trans (by decide +kernel)

theorem second_after :
    bytes (record wrong secondFarm) = pad [3,1,3,2, 1,2,2, 2, 1,2,2, 2,2] := by
  exact (congrArg bytes secondAdded_checked.packet).trans (by decide +kernel)

/-- All differences in the order they occur. The entries are offset,
    first letter, second letter. -/
def diff (w z : Packet.Wire) : List (Nat × Nat × Nat) :=
  ((bytes w).zip (bytes z)).zipIdx.filterMap fun ((x,y),i) =>
    if x == y then Option.none else some (i,x,y)

theorem changes :
    diff (record GPrime farm) (record wrong farm) = [(5,6,5),(7,5,4),(11,6,5)] ∧
    diff (record GPrime secondFarm) (record wrong secondFarm) = [(5,3,2),(9,3,2)] := by
  unfold diff
  rw [first_before,first_after,second_before,second_after]
  decide +kernel

/-- Faces, ordinals and bytes are zero-based. Use exactly the same
    count prefix as the decoder. -/
def At (t : field.Tile) (f k i : Nat) (m : Point → Prop) : Prop :=
  let lists := (layout field GPrime).entries t
  4 + Packet.start (fun j => (lists (Annulus.face j)).length) f + k = i ∧
  (lists (Annulus.face f))[k]? = some m

theorem seven_and_fourteen :
    At farm 1 2 7 (· ∈ [P]) ∧ At farm 3 2 14 (· ∈ [Q]) := by
  have lists : (layout field GPrime).entries farm = firstPrimePlan.entries :=
    funext firstPrime_checked.entries
  unfold At
  rw [lists]
  exact ⟨⟨rfl,rfl⟩,⟨rfl,rfl⟩⟩

def threeAtCorner : List Point :=
  [(175926667,836802530),(175926673,836802532),(175926668,836802533)]

/-- Bytes 5 and 11 refer to the very same three points. Their
    number changes. The points in the group stay the same. -/
theorem renumbered :
    At farm 1 0 5 (· ∈ threeAtCorner) ∧ At farm 2 2 11 (· ∈ threeAtCorner) ∧
    threeAtCorner ∈ firstPrimePlan.groups ∧ threeAtCorner ∈ firstAddedPlan.groups := by
  have lists : (layout field GPrime).entries farm = firstPrimePlan.entries :=
    funext firstPrime_checked.entries
  unfold At
  rw [lists]
  refine ⟨⟨rfl,?_⟩,⟨rfl,rfl⟩,by decide +kernel,by decide +kernel⟩
  let top : List Point := [(175926667,836802530),(175926668,836802533),(175926673,836802532)]
  change some (· ∈ top) = some (· ∈ threeAtCorner)
  apply congrArg Option.some
  funext p
  simp [top,threeAtCorner,or_comm]

theorem same_singleton :
    At secondFarm 0 1 5 (· ∈ [Twin.A]) ∧ At secondFarm 2 1 9 (· ∈ [Twin.A]) := by
  have lists : (layout field GPrime).entries secondFarm = secondPrimePlan.entries :=
    funext secondPrime_checked.entries
  unfold At
  rw [lists]
  exact ⟨⟨rfl,rfl⟩,⟨rfl,rfl⟩⟩

/-! ## Counting each jump once -/

def rises (p q : Point) : Prop := p.2 < q.2 ∨ (p.2 = q.2 ∧ p.1 < q.1)

instance (p q : Point) : Decidable (rises p q) := by unfold rises; infer_instance

def jumps (ps : List Point) : List (Point × Point) :=
  ps.flatMap fun p =>
    (ps.filter fun q => decide (rises p q ∧ distSq p q ≤ 40)).map fun q => (p,q)

variable {G : Point → Prop} {d : Plan} {p q : Point}

theorem jumps_iff (h : d.Checked G) :
    (p,q) ∈ jumps d.points ↔ Edge (site field G d.tile) 40 p q ∧ rises p q := by
  simp only [jumps,List.mem_flatMap,List.mem_map,List.mem_filter,decide_eq_true_eq,Prod.mk.injEq]
  constructor
  · rintro ⟨u,hp,v,⟨hq,up,near⟩,rfl,rfl⟩
    have diff : u ≠ v := by intro eq; subst v; unfold rises at up; omega
    exact ⟨⟨(h.halo _).mp hp,(h.halo _).mp hq,diff,near⟩,up⟩
  · rintro ⟨⟨hp,hq,_,near⟩,up⟩
    exact ⟨p,(h.halo _).mpr hp,q,⟨(h.halo _).mpr hq,up,near⟩,rfl,rfl⟩

theorem one_way (h : d.Checked G) (e : Edge (site field G d.tile) 40 p q) :
    ((p,q) ∈ jumps d.points ↔ (q,p) ∉ jumps d.points) := by
  change _ ↔ ¬ (q,p) ∈ jumps d.points
  rw [jumps_iff h,jumps_iff h,and_iff_right e,
    and_iff_right (edge_symm _ _ _ _ e)]
  have diff : ¬ (p.1 = q.1 ∧ p.2 = q.2) :=
    fun both => e.2.2.1 (Prod.ext both.1 both.2)
  unfold rises
  constructor <;> omega

theorem jumps_nodup (h : d.Checked G) : (jumps d.points).Nodup := by
  have unique : d.points.Pairwise (· ≠ ·) := h.components.nodup
  rw [List.nodup_iff_pairwise_ne,jumps,List.pairwise_flatMap]
  constructor
  · intro x _
    apply List.pairwise_map.mpr
    exact (unique.filter _).imp (fun ne eq => ne (congrArg Prod.snd eq))
  · apply unique.imp
    intro x y ne a ha b hb eq
    obtain ⟨u,_,rfl⟩ := List.mem_map.mp ha
    obtain ⟨v,_,rfl⟩ := List.mem_map.mp hb
    exact ne (congrArg Prod.fst eq)

/-- Dots, distinct jumps, sizes of all components in root order,
    retained labels and the four port counts. -/
noncomputable def totals {D : Plan} {H : Point → Prop} (_h : D.Checked H) :=
  let A := layout field H
  let ps := (A.bits D.tile).sites
  (ps.length, (jumps ps).length, D.groups.map List.length,
   Ink.number field H field.innerTest field.outerTest D.tile,
   (List.range 4).map fun j => (A.entries D.tile (Annulus.face j)).length)

private theorem drawn (h : d.Checked G) :
    totals h = (d.points.length,(jumps d.points).length,d.groups.map List.length,
      d.mask.count true,(List.range 4).map fun j => (d.ports (Annulus.face j)).length) := by
  simp only [totals,h.sites,h.retained,h.entries,Plan.entries,List.length_map]

theorem first_count_before :
    totals firstPrime_checked = (35,48,[15,4,1,10,1,1,3],6,[1,4,3,3]) := by
  rw [drawn]
  decide +kernel

theorem first_count_after :
    totals firstAdded_checked = (36,50,[15,4,1,10,3,3],5,[1,4,3,3]) := by
  rw [drawn]
  decide +kernel

theorem second_count_before :
    totals secondPrime_checked = (49,109,[6,42,1],3,[3,1,3,2]) := by
  rw [drawn]
  decide +kernel

theorem second_count_after :
    totals secondAdded_checked = (50,115,[6,44],2,[3,1,3,2]) := by
  rw [drawn]
  decide +kernel

/-- A statement about the actual word tests on both complete halos.
    With the table from the headers we recover the prime letters.
    Reading 2 at index 70,807 gives exactly the base-two letters. -/
theorem replay {f : Nat → Int} (roots : Sieve.ValidRoots f) {t : field.Tile}
    (whichFarm : t = farm ∨ t = secondFarm) :
    record (Both f witnesses) t = record GPrime t ∧
    record (OneRound f) t = record wrong t ∧
    record (Both f (plus witnesses)) t = record wrong t := by
  rcases whichFarm with rfl | rfl
  · exact ⟨firstPrime_checked.replay (fun _ h => (first_inventory.classified roots h).1),
      firstAdded_checked.replay (fun _ h => (first_inventory.classified roots h).2.1),
      firstAdded_checked.replay (fun _ h => (first_inventory.classified roots h).2.2)⟩
  · exact ⟨secondPrime_checked.replay (fun _ h => (second_inventory.classified roots h).1),
      secondAdded_checked.replay (fun _ h => (second_inventory.classified roots h).2.1),
      secondAdded_checked.replay (fun _ h => (second_inventory.classified roots h).2.2)⟩

/-- The effect of changing that one word in the two drawings. -/
theorem change_word :
    let a := Both Sieve.findRoot witnesses
    let b := Both Sieve.findRoot (plus witnesses)
    diff (record a farm) (record b farm) = [(5,6,5),(7,5,4),(11,6,5)] ∧
    diff (record a secondFarm) (record b secondFarm) = [(5,3,2),(9,3,2)] := by
  have x := replay Sieve.valid_findRoot (t := farm) (.inl rfl)
  have y := replay Sieve.valid_findRoot (t := secondFarm) (.inr rfl)
  dsimp only
  rw [x.1,x.2.2,y.1,y.2.2]
  exact changes

end TileOp.Landings.Side
