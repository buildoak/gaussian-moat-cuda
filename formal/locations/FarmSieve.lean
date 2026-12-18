import FarmScan

/-!
# How many sites survive the sieve?

Here we can afford one gcd with 10,000! at each of the 1,369 sites.
Form the factorial in blocks of 100. Keep the check independent of
the code which generates roots of −1 for the sieve.
-/

namespace TileOp.Landings.Side
open Radial Local

set_option Elab.async false
set_option maxRecDepth 8192

private def block : Nat → Nat → Nat
  | 0, _ => 1
  | n+1, x => block n x * (x+n+1)

private def hundreds : Nat → Nat
  | 0 => 1
  | n+1 => hundreds n * block 100 (100*n)

private theorem divides_block {x d n : Nat} (lo : x < d) (hi : d ≤ x+n) :
    d ∣ block n x := by
  induction n with
  | zero => omega
  | succ n ih =>
    rw [block]
    by_cases last : d = x+n+1
    · rw [last]
      exact Nat.dvd_mul_left _ _
    exact Nat.dvd_trans (ih (by omega)) (Nat.dvd_mul_right _ _)

private theorem divides {n d : Nat} (lo : 0 < d) (hi : d ≤ 100*n) :
    d ∣ hundreds n := by
  induction n with
  | zero => omega
  | succ n ih =>
    rw [hundreds]
    by_cases next : 100*n < d
    · exact Nat.dvd_trans (divides_block next (show d ≤ 100*n+100 by omega))
        (Nat.dvd_mul_left _ _)
    exact Nat.dvd_trans (ih (by omega)) (Nat.dvd_mul_right _ _)

private theorem factor {m : Nat} (lo : 2 ≤ m) : ∃ d, IsPrime d ∧ d ∣ m := by
  induction m using Nat.strongRecOn with
  | ind m ih =>
    apply Classical.byContradiction
    intro miss
    refine miss ⟨m,prime_by_divisors lo ?_,Nat.dvd_refl _⟩
    intro d div
    have := Nat.pos_of_dvd_of_pos div (by omega)
    by_cases one : d.val = 1
    · exact one
    obtain ⟨p,prime,dv⟩ := ih d.val d.isLt (by omega)
    exact False.elim (miss ⟨p,prime,Nat.dvd_trans dv div⟩)

private theorem below {p n : Nat} (hp : IsPrime p) (hd : p ∣ hundreds n) : p ≤ 100*n := by
  have bound {m x : Nat} (h : p ∣ block m x) : p ≤ x+m := by
    induction m with
    | zero =>
      have := Nat.eq_one_of_dvd_one h
      have := hp.1
      omega
    | succ m ih =>
      rw [block,← Int.ofNat_dvd,Int.natCast_mul,Sieve.prime_dvd_mul hp,
        Int.ofNat_dvd,Int.ofNat_dvd] at h
      rcases h with first | last
      · have := ih first
        omega
      exact Nat.le_of_dvd (by omega) last
  induction n with
  | zero =>
    have := Nat.eq_one_of_dvd_one hd
    have := hp.1
    omega
  | succ n ih =>
    rw [hundreds,← Int.ofNat_dvd,Int.natCast_mul,Sieve.prime_dvd_mul hp,
      Int.ofNat_dvd,Int.ofNat_dvd] at hd
    rcases hd with first | last
    · have := ih first
      omega
    have := bound last
    omega

private theorem criterion (n : Nat) : Nat.gcd n (hundreds 100) = 1 ↔ Sieve.Screened n := by
  constructor
  · intro eq p hp small dvd
    have divisor := Nat.dvd_gcd dvd (divides (n := 100) (by have := hp.1; omega) small)
    rw [eq] at divisor
    have := Nat.eq_one_of_dvd_one divisor
    have := hp.1
    omega
  · intro screen
    have lo : 0 < n := Nat.pos_of_ne_zero fun e =>
      screen 2 (prime_by_divisors (by decide) (by decide)) (by decide) (e ▸ Nat.dvd_zero 2)
    have := Nat.gcd_pos_of_pos_left (hundreds 100) lo
    apply Classical.byContradiction
    intro other
    obtain ⟨p,prime,div⟩ := factor (m := Nat.gcd n (hundreds 100)) (by omega)
    exact screen p prime (below prime (Nat.dvd_trans div (Nat.gcd_dvd_right _ _)))
      (Nat.dvd_trans div (Nat.gcd_dvd_left _ _))

/-- Every survivor also gets past the shorter test in FarmScan. -/
theorem short_test {n : Nat} (kept : Sieve.Screened n) : Nat.gcd n product = 1 := by
  have first : product ∣ block 100 0 := by decide +kernel
  have inside (k : Nat) : product ∣ hundreds (k+1) := by
    induction k with
    | zero => simpa [hundreds] using first
    | succ k ih =>
      rw [hundreds]
      exact Nat.dvd_trans ih (Nat.dvd_mul_right _ _)
  have h := Nat.dvd_gcd (Nat.gcd_dvd_left n product)
    (Nat.dvd_trans (Nat.gcd_dvd_right n product) (inside 99))
  rw [(criterion n).mpr kept] at h
  exact Nat.eq_one_of_dvd_one h

def square (t : field.Tile) :=
  (List.range (37*37)).map (Bitmap.coordinate (origin t) 37)

def candidates (t : field.Tile) :=
  (square t).filter fun p => Nat.gcd (normSq p).toNat (hundreds 100) == 1

variable {t : field.Tile} {p : Point}

theorem in_square : p ∈ square t ↔ Bitmap.inBox (origin t) 37 p := by
  rw [square,List.mem_map]
  constructor
  · rintro ⟨i,hi,rfl⟩
    have := List.mem_range.mp hi
    simp only [Bitmap.inBox,Bitmap.coordinate]
    omega
  · intro box
    exact ⟨_,List.mem_range.mpr (Bitmap.address_inside box),Bitmap.decode_inside box⟩

theorem candidate_iff {f : Nat → Int} (hf : Sieve.ValidRoots f) (left : 6 < t.col * 24) :
    p ∈ candidates t ↔ Bitmap.inBox (origin t) 37 p ∧ Sieve.Candidate f p := by
  rw [candidates,List.mem_filter,in_square,beq_iff_eq,criterion]
  apply and_congr_right
  intro box
  have := box.1
  simp only [origin] at this
  exact (Sieve.off_axis_iff hf (by omega)).symm

theorem no_repeat (t : field.Tile) : (candidates t).Nodup := by
  unfold candidates square List.Nodup
  apply List.Pairwise.filter
  apply List.pairwise_map.mpr
  apply List.pairwise_lt_range.imp_of_mem
  intro i j hi hj lt eq
  have same := congrArg (Bitmap.address (origin t) 37) eq
  rw [Bitmap.encode_inside _ (by decide) (List.mem_range.mp hi),
    Bitmap.encode_inside _ (by decide) (List.mem_range.mp hj)] at same
  exact Nat.ne_of_lt lt same

theorem candidates_first : (candidates farm).length = 104 := by decide +kernel
theorem candidates_second : (candidates secondFarm).length = 106 := by decide +kernel

end TileOp.Landings.Side
