import FarmLetter
import EastLetter

/-!
# Can we still get from port 5 to port 7?

All coordinates in the drawing are relative to (20 000 000, 70 206 976).
The two censuses supply exact neighbourhoods. They place no restriction
on where a walk may go. The nearby search has to prove, *before* each
lookup, that a possible landing lies in at least one of the two halos.
-/

namespace TileOp.Thirty
open Radial
set_option Elab.async false
set_option maxHeartbeats 1800000
set_option maxRecDepth 8192

def origin : Point := (20000000,70206976)
def atWall (x y : Int) : Point := (origin.1 + x, origin.2 + y)
def start := atWall (-1) 38
def goal := atWall 3 74
def A := atWall (-3) 66
def B := atWall (-4) 63
def C := atWall 1 60
def D := atWall 2 67
def E := atWall 3 66
def F := atWall 3 62
def G := atWall 4 63
def H := atWall 6 59
def I := atWall (-5) 70

/-- Original members of port 6, before anyone erases a dot. -/
def six : List Point :=
  [A, B, C, D, E, F,
     G, H, I, atWall (-6) 59, atWall (-5) 76, atWall (-5) 78,
     atWall (-5) 82, atWall (-4) 103, atWall (-3) 84, atWall (-2) 91, atWall (-2) 99, atWall 0 85,
     atWall 0 93, atWall 1 54, atWall 1 88, atWall 1 94, atWall 1 100, atWall 2 81,
     atWall 2 87, atWall 3 102, atWall 4 55, atWall 5 68, atWall 5 90, atWall 5 102]

theorem question :
    start = Farm.point (Farm.rep .right 5) ∧
    goal = Farm.point (Farm.rep .right 7) ∧
    start ∉ six ∧ goal ∉ six ∧ six.Nodup ∧ six.length = 30 := by
  decide +kernel

private def contact :=
  ((List.range 2506).filter fun i => Farm.port .right i == 6).map Farm.point

private theorem both : (∀ p ∈ contact, p ∈ six) ∧ (∀ p ∈ six, p ∈ contact) := by
  decide +kernel

theorem port (p : Point) : p ∈ six ↔ Farm.names .right 6 p := by
  have eq : p ∈ six ↔ p ∈ contact := ⟨both.2 p,both.1 p⟩
  rw [eq]
  simp only [contact,List.mem_map,List.mem_filter,List.mem_range,beq_iff_eq,Farm.names]
  constructor
  · rintro ⟨i,⟨hi,atSix⟩,e⟩
    exact ⟨i,hi,e,atSix⟩
  · rintro ⟨i,hi,e,atSix⟩
    exact ⟨i,⟨hi,atSix⟩,e⟩

def live (p : Point) :=
  (Farm.around p).any (fun i => decide (i < 2506 ∧ Farm.point i = p)) ||
  (East.around p).any (fun i => decide (i < 2540 ∧ East.point i = p))

theorem prime {p : Point} (h : live p = true) : GPrime p := by
  simp only [live,Bool.or_eq_true,List.any_eq_true,decide_eq_true_eq] at h
  rcases h with ⟨i,_,hi,e⟩|⟨i,_,hi,e⟩
  · exact ((Farm.sites _).mpr ⟨i,hi,e⟩).1.1.1
  · exact ((East.sites _).mpr ⟨i,hi,e⟩).1.1.1

/-- A generous rectangle of *departure* points, strictly inside the
    union of the two halos. -/
def safe (p : Point) : Prop :=
  19999950 ≤ p.1 ∧ p.1 ≤ 20000050 ∧ 70207006 ≤ p.2 ∧ p.2 ≤ 70207096

instance (p : Point) : Decidable (safe p) := by
  unfold safe
  infer_instance

def nearby (p : Point) :=
  ((Farm.around p).map Farm.point ++ (East.around p).map East.point).filter
    fun q => decide (p ≠ q ∧ distSq p q ≤ 36)

theorem captured {p q : Point} (hp : safe p) (e : Edge GPrime 36 p q) : q ∈ nearby p := by
  have bd := bounds_of_distSq (C := 6) (by decide) (by decide) e.2.2.2
  unfold safe at hp
  rw [nearby,List.mem_filter,List.mem_append,decide_eq_true_eq]
  refine ⟨?_,e.2.2⟩
  by_cases left : q.1 ≤ 20000000
  · have h : Farm.shell.graph.halo Farm.tile q := by
      change Grid.Halo 256 Farm.shell.C 78124 274246 q.1.toNat q.2.toNat
      rw [Farm.margin]
      unfold Grid.Halo Grid.WideBand
      omega
    obtain ⟨j,hj,rfl⟩ := (Farm.halo_primes h).mp e.2.1
    exact .inl (List.mem_map.mpr ⟨j,Farm.in_range hj e.2.2.2,rfl⟩)
  · have h : East.shell.graph.halo East.tile q := by
      change Grid.Halo 256 East.shell.C 78125 274246 q.1.toNat q.2.toNat
      rw [East.margin]
      unfold Grid.Halo Grid.WideBand
      omega
    obtain ⟨j,hj,rfl⟩ := (East.halo_primes h).mp e.2.1
    exact .inr (List.mem_map.mpr ⟨j,East.in_range hj e.2.2.2,rfl⟩)

theorem reverse {P : Point → Prop} {p q : Point} (e : Edge P 36 p q) :
    Edge P 36 q p :=
  ⟨e.2.1,e.1,Ne.symm e.2.2.1,by rw [distSq_symm]; exact e.2.2.2⟩

end TileOp.Thirty
