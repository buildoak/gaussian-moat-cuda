import Census
import TileOp.OctantCount

/-!
# How many squares?

At a fixed first coordinate the squared distance increases upwards.
Trim the top of each interval to any given squared distance, and add
the remaining lengths. This also checks the open upper end at P.
-/
namespace TileOp.Enclosure
open Radial OctantCount

set_option Elab.async false
set_option maxRecDepth 8192

private abbrev Strip := Nat × Nat × Nat

private def cut (limit x a : Nat) : Nat → Nat
  | 0 => 0
  | k+1 => if x^2 + (a+k)^2 ≤ limit then k+1 else cut limit x a k

private theorem cut_spec {limit x a n i : Nat} :
    i < cut limit x a n ↔ i < n ∧ x^2 + (a+i)^2 ≤ limit := by
  induction n with
  | zero => simp [cut]
  | succ k ih =>
    rw [cut]
    split
    · rename_i ok
      have less (lt : i < k+1) : (a+i)^2 ≤ (a+k)^2 :=
        Nat.pow_le_pow_left (by omega) _
      exact ⟨fun lt => ⟨lt,Nat.le_trans (Nat.add_le_add_left (less lt) _) ok⟩, And.left⟩
    · rename_i miss
      rw [ih]
      constructor
      · exact fun h => ⟨by omega,h.2⟩
      · rintro ⟨hi,le⟩
        have ne : i ≠ k := by rintro rfl; exact miss le
        exact ⟨by omega,le⟩

private def width (limit : Nat) (r : Strip) :=
  cut limit r.1 r.2.1 (r.2.2+1-r.2.1)

private def squares (limit : Nat) (r : Strip) : List Point :=
  (List.range' r.2.1 (width limit r)).map fun (y : Nat) => ((r.1 : Int), (y : Int))

private theorem square_iff (m : Nat) (r : Strip) (p : Point) :
    p ∈ squares m r ↔ (p.1 = (r.1 : Int) ∧ (r.2.1 : Int) ≤ p.2 ∧ p.2 ≤ (r.2.2 : Int)) ∧
      normSq p ≤ (m : Int) := by
  rcases r with ⟨x,a,b⟩
  simp only [squares,List.mem_map,List.mem_range',width,cut_spec,Nat.one_mul]
  constructor
  · rintro ⟨z,⟨i,⟨hi,le⟩,rfl⟩,rfl⟩
    refine ⟨⟨rfl,?_,?_⟩,?_⟩
    · simp; omega
    · simp only
      omega
    · simp only [normSq,← Int.natCast_pow,← Int.natCast_add]
      exact Int.ofNat_le.mpr le
  · rintro ⟨⟨hx,lo,hi⟩,le⟩
    let i := p.2.toNat - a
    have hy : (↑(a+i) : Int) = p.2 := by unfold i; omega
    refine ⟨a+i,⟨i,⟨by unfold i; omega,?_⟩,rfl⟩,Prod.ext hx.symm hy⟩
    simp only [normSq,hx,← hy,← Int.natCast_pow,← Int.natCast_add] at le
    exact Int.ofNat_le.mp le

private def ordered : Nat → List Strip → Bool
  | _,[] => true
  | i,r::rs => decide (i < r.1) && ordered r.1 rs

private theorem unique_squares (m : Nat) {i : Nat} {rs : List Strip} (h : ordered i rs = true) :
    (∀ p ∈ rs.flatMap (squares m), (i : Int) < p.1) ∧ (rs.flatMap (squares m)).Nodup := by
  induction rs generalizing i with
  | nil => simp
  | cons r rs ih =>
    rw [ordered,Bool.and_eq_true,decide_eq_true_eq] at h
    obtain ⟨more,distinct⟩ := ih h.2
    rw [List.flatMap_cons]
    refine ⟨?_,List.nodup_append.mpr ⟨?_,distinct,?_⟩⟩
    · intro p hp
      rcases List.mem_append.mp hp with start|tail
      · have same := ((square_iff m r p).mp start).1.1
        omega
      · have later := more p tail
        omega
    · apply List.pairwise_map.mpr
      refine (List.nodup_range' 1).imp ?_
      intro a b ne eq
      exact ne (Int.ofNat_inj.mp (congrArg Prod.snd eq))
    · intro p hp q hq eq
      have same := ((square_iff m r p).mp hp).1.1
      have later := more q hq
      subst q
      omega

private def total (limit : Nat) : Nat := (windows.map (width limit)).sum

private theorem number {m n : Nat} (size : total m = n) :
    Counts (fun p => Here p ∧ normSq p ≤ (m : Int)) n := by
  refine ⟨windows.flatMap (squares m), (unique_squares m (i:=0) (by decide +kernel)).2,?_,?_⟩
  · intro p
    rw [List.mem_flatMap]
    constructor
    · rintro ⟨r,mem,h⟩
      obtain ⟨atRow,ok⟩ := (square_iff m r p).mp h
      exact ⟨⟨r,mem,atRow⟩,ok⟩
    · rintro ⟨⟨r,mem,atRow⟩,ok⟩
      exact ⟨r,mem,(square_iff m r p).mpr ⟨atRow,ok⟩⟩
  · simp only [List.length_flatMap,squares,List.length_map,List.length_range']
    exact size

theorem lattice_counts :
    Counts (fun p => Here p ∧ normSq p < normSq FromRim.Wide.start) 31667 ∧
    Counts (fun p => Here p ∧ normSq p ≤ 66294378^2) 31825 ∧
    Counts (fun p => Here p ∧ normSq p ≤ normSq Below.second) 31977 ∧
    Counts (fun p => Here p ∧ normSq p ≤ 66294379^2) 32144 := by
  have first : ∀ n : Int, n < normSq FromRim.Wide.start ↔ n ≤ (4394944488044572 : Nat) := by
    rw [show normSq FromRim.Wide.start = 4394944488044573 by decide]
    intro n
    omega
  simp only [first]
  exact ⟨number (by decide +kernel),
    number (m:=66294378^2) (by decide +kernel),
    number (m:=4394944618084001) (by decide +kernel),
    number (m:=66294379^2) (by decide +kernel)⟩

/-- A sublist of the verified census also gives a count without
    duplicates. No assumptions about reach enter any of the counts. -/
private theorem counted (q : Point → Bool) {n : Nat} (size : (candidates.filter q).length = n) :
    Counts (fun p => Here p ∧ GPrime p ∧ q p = true) n := by
  refine ⟨_, List.Pairwise.filter _ candidate_count.1,?_,size⟩
  intro p
  simp only [List.mem_filter,candidate_iff,and_assoc]

theorem prime_counts :
    Counts (fun p => Here p ∧ GPrime p ∧ normSq p < normSq FromRim.Wide.start) 1006 ∧
    Counts (fun p => Here p ∧ GPrime p ∧ normSq p ≤ 66294378^2) 1013 ∧
    Counts (fun p => Here p ∧ GPrime p ∧ normSq p ≤ normSq Below.second) 1023 ∧
    Counts (fun p => Here p ∧ GPrime p ∧ normSq p ≤ 66294379^2) 1030 := by
  simpa only [decide_eq_true_eq] using
    And.intro (counted _ through.1) (And.intro (counted _ through.2.1)
      (And.intro (counted _ through.2.2.1) (counted _ through.2.2.2)))

def Collar (r : Int) (p : Point) := r^2 ≤ normSq p ∧ normSq p ≤ (r+6)^2

theorem collar_counts :
    Counts (fun p => Here p ∧ GPrime p ∧ Collar 66294371 p) 54 ∧
    Counts (fun p => Here p ∧ GPrime p ∧ Collar 66294372 p) 53 ∧
    Counts (fun p => Here p ∧ GPrime p ∧ Collar 66294373 p) 62 ∧
    Counts (fun p => Here p ∧ GPrime p ∧
      (Collar 66294371 p ∨ Collar 66294372 p ∨ Collar 66294373 p)) 81 := by
  simpa only [Collar,inAny,inBand,Bool.or_eq_true,decide_eq_true_eq,or_assoc] using
    And.intro (counted _ collars.1) (And.intro (counted _ collars.2.1)
      (And.intro (counted _ collars.2.2.1) (counted _ collars.2.2.2)))

end TileOp.Enclosure
