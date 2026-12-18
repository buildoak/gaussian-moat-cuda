import TileOp.Stopping34

/-!
# What would the count at 34 tell us?

How many of the primes we missed are farther away than the proposed
record? The others would already be missing if we stopped there.

Neither the three ordinary prime counts nor the billions of accurate
reports and their aggregate count are proved here. See the arguments
of `missed`.
-/

namespace TileOp.Disk34

open Radial OctantCount Source34 Source32.Census

private theorem partition (f : Point → Bool) (xs : List Point) :
    (xs.filter f).length + (xs.filter (fun x => !(f x))).length = xs.length := by
  induction xs with
  | nil => rfl
  | cons x xs ih =>
    cases h : f x <;> simp [List.filter, h] <;> omega

private theorem subtract {P Q : Point → Prop} {n m : Nat}
    (all : Counts P n) (part : Counts Q m) (incl : ∀ z, Q z → P z) :
    Counts (fun z => P z ∧ ¬Q z) (n - m) := by
  classical
  obtain ⟨xs,nd,mem,rfl⟩ := all
  let test := fun z => decide (Q z)
  have size : (xs.filter test).length = m := by
    apply part.length (List.filter_sublist.nodup nd)
    intro z
    simp only [List.mem_filter,mem,test,decide_eq_true_eq]
    exact ⟨fun h => h.2,fun h => ⟨incl z h,h⟩⟩
  refine ⟨xs.filter (fun z => !(test z)),List.filter_sublist.nodup nd,?_,?_⟩
  · intro z
    simp [mem,test]
  · have sum := partition test xs
    omega

def Outside (x : Nat) (z : Point) : Prop :=
  Disk x z ∧ ¬OriginReach GPrime 34 z

theorem below {x m : Nat} (h : Result m) (large : normSq tip ≤ x) :
    Counts (Outside x) (G x - (634 + m)) := by
  have inc : ∀ z, Component z → Disk x z :=
    fun z hz => ⟨hz.1,Int.le_trans (h.maximum z hz.2) large⟩
  have eq : Outside x = (fun z => Disk x z ∧ ¬Component z) := by
    funext z
    apply propext
    exact ⟨fun p => ⟨p.1,fun hit => p.2 hit.2⟩,fun p => ⟨p.1,fun hit => p.2 ⟨p.1.1,hit⟩⟩⟩
  rw [eq]
  exact subtract (disk_count x) h.count inc

private theorem no_gain {n : Nat} (absent : n % 4 ≠ 3 ∨ ¬IsPrime n) :
    pi 3 n = pi 3 (n - 1) := by
  cases n with
  | zero => rfl
  | succ k =>
    have exclude : (ordinary (k+1) && decide ((k+1) % 4 = 3)) = false := by
      by_cases r : (k+1) % 4 = 3
      · have composite := absent.resolve_left (fun h => h r)
        cases h : ordinary (k+1)
        · rfl
        · exact (composite ((ordinary_spec _).mp h)).elim
      · simp [r]
    change pi 3 (k+1) = pi 3 k
    unfold pi progression
    rw [List.range_succ, List.filter_append, List.length_append]
    simp [exclude]

theorem populations
    (first : pi 1 589977476476321 = 8944821843851)
    (last : pi 1 589977769933764 = 8944826158404)
    (axes : pi 3 24289451 = 762326) :
    G 589977476476321 = 8944822606178 ∧ G 589977769933764 = 8944826920731 := by
  have lo : Grid.floorRoot 589977476476321 = 24289451 :=
    Annulus.margin_eq (by decide) (by decide)
  have hi : Grid.floorRoot 589977769933764 = 24289458 :=
    Annulus.margin_eq (by decide) (by decide)
  have ax : pi 3 24289458 = 762326 := by
    have same : pi 3 24289458 = pi 3 24289451 := by
      -- The only added integer congruent to three modulo four is composite.
      have a8 : pi 3 24289458 = pi 3 24289457 := no_gain (.inl (by decide))
      have a7 : pi 3 24289457 = pi 3 24289456 := no_gain (.inl (by decide))
      have a6 : pi 3 24289456 = pi 3 24289455 := no_gain (.inl (by decide))
      have a5 : pi 3 24289455 = pi 3 24289454 := no_gain (.inr (by
        intro prime
        have := prime.2 5 (by decide)
        omega))
      have a4 : pi 3 24289454 = pi 3 24289453 := no_gain (.inl (by decide))
      have a3 : pi 3 24289453 = pi 3 24289452 := no_gain (.inl (by decide))
      have a2 : pi 3 24289452 = pi 3 24289451 := no_gain (.inl (by decide))
      rw [a8,a7,a6,a5,a4,a3,a2]
    exact same.trans axes
  rw [G, G, lo, hi, first, last, axes, ax]
  decide

/-- All arithmetic inputs are explicit. The peak alone does not give the count. -/
theorem missed {reports : shell.Reports} {groups : List (List (Item shell))}
    (good : Exact shell reports groups.flatten)
    (peak : (total shell groups).peak = 589977476476321)
    (count : (total shell groups).count = 6712781529806)
    (first : pi 1 589977476476321 = 8944821843851)
    (last : pi 1 589977769933764 = 8944826158404)
    (axes : pi 3 24289451 = 762326) :
    Counts Component 6712781530440 ∧
    Counts (Outside 589977476476321) 2232041075738 ∧
    Counts (Outside 589977769933764) 2232045390291 := by
  have h := weighted_replay good peak
  rw [count] at h
  obtain ⟨lo,hi⟩ := populations first last axes
  have a := below (x := 589977476476321) h (by decide)
  have b := below (x := 589977769933764) h (by decide)
  rw [lo] at a
  rw [hi] at b
  exact ⟨h.count,a,b⟩

end TileOp.Disk34
