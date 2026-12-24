import TileOp.Four

/-!
# The two certificates of §2.6

For the walk, check only the dots on the left and consecutive pairs.
On the right, fold all twelve possible landings from each of the 92
primes. A bit at each lattice site counts coincident crosses only once.
-/

namespace TileOp.Annulus.Four.Certificates

open Radial

def walk : List Point :=
  [(1,1), (1,2), (1,4), (1,6), (2,7), (3,8), (3,10), (4,11), (6,11),
   (7,12), (8,13), (9,14), (9,16), (10,17), (10,19), (11,20), (13,20),
   (13,22), (12,23), (12,25), (11,26), (10,27), (10,29), (11,30), (13,30),
   (13,32), (15,32), (15,34), (16,35), (18,35), (18,37), (17,38), (17,40), (17,42)]

private instance (p : Point) : Decidable (Oct GPrime p) := by
  letI := trialPrime
  unfold Oct GPrime Gaussian
  infer_instance

/-- The lower bound needs no information about the other 58 primes. -/
theorem left_panel :
    walk.head? = some (1,1) ∧ walk.getLast? = some (17,42) ∧
    walk.length = 34 ∧ walk.Nodup ∧ (walk.zip walk.tail).length = 33 ∧
    ∀ e ∈ walk.zip walk.tail, Edge (Oct GPrime) 4 e.1 e.2 := by
  unfold Edge
  decide +kernel

def moves : List Point :=
  let half := Local.stencil 4 2
  half ++ half.map fun d => (-d.1, -d.2)

theorem twelve : moves.length = 12 ∧ moves.Nodup := by decide +kernel

private theorem allowed (p z : Point) :
    Local.offset p z ∈ moves ↔ p ≠ z ∧ distSq p z ≤ 4 := by
  rw [← Local.offset_norm, ← Local.stencil_iff (C := 2) (by decide)]
  simp only [moves, List.mem_append, List.mem_map]
  refine or_congr Iff.rfl ⟨?_, fun h => ⟨_, h, ?_⟩⟩
  · rintro ⟨d, hd, eq⟩
    have same : Local.offset z p = d := by
      simp only [Prod.mk.injEq, Local.offset] at eq
      apply Prod.ext <;> simp only [Local.offset] <;> omega
    exact same.symm ▸ hd
  · apply Prod.ext <;> simp only [Local.offset] <;> omega

private def landings := sites.flatMap fun p => moves.map fun d => fold (Local.move p d)

/- The drawing covers lattice coordinates 0 through 29 and 0 through 45.
   Check the address of every dot and every attempted landing before counting. -/
private def index (p : Point) := p.1.toNat + 30 * p.2.toNat
private def cell (i : Nat) : Point := (i % 30, i / 30)
private theorem index_cell (i : Nat) : index (cell i) = i := by
  simp [cell, index]
  omega

private def fits (p : Point) := index p < 1380 ∧ cell (index p) = p

set_option maxRecDepth 4096 in
private theorem frame : (∀ p ∈ sites, fits p) ∧ (∀ p ∈ landings, fits p) := by
  unfold fits
  decide +kernel

private def mask : List Point → Nat
  | [] => 0
  | p :: xs => 2 ^ index p ||| mask xs

private theorem bit {xs : List Point} (ok : ∀ p ∈ xs, fits p) (i : Nat) :
    (mask xs).testBit i = true ↔ cell i ∈ xs := by
  induction xs with
  | nil => simp [mask]
  | cons p xs ih =>
    have hi : index p = i ↔ cell i = p :=
      ⟨fun h => h ▸ (ok p List.mem_cons_self).2, fun h => h ▸ index_cell i⟩
    simp only [mask, Nat.testBit_or, Bool.or_eq_true, Nat.testBit_two_pow,
      decide_eq_true_eq, hi, ih (fun x h => ok x (List.mem_cons_of_mem _ h)), List.mem_cons]

def crosses : List Point :=
  ((List.range 1380).filter fun i =>
    (mask landings).testBit i && !(mask sites).testBit i).map cell

/-- The crosses include every possible jump off the list, even a jump
    whose landing needs a reflection or coordinate swap. -/
theorem crosses_iff (q : Point) :
    q ∈ crosses ↔ q ∉ sites ∧
      ∃ p ∈ sites, ∃ z, p ≠ z ∧ distSq p z ≤ 4 ∧ fold z = q := by
  have spec : q ∈ crosses ↔ q ∉ sites ∧ q ∈ landings := by
    simp only [crosses, List.mem_map, List.mem_filter, List.mem_range, Bool.and_eq_true,
      Bool.not_eq_true', ← Bool.not_eq_true, bit frame.1, bit frame.2]
    constructor
    · rintro ⟨i, ⟨_, hit, out⟩, rfl⟩
      exact ⟨out, hit⟩
    · rintro ⟨out, hit⟩
      obtain ⟨lo, eq⟩ := frame.2 _ hit
      exact ⟨index q, ⟨lo, eq.symm ▸ hit, eq.symm ▸ out⟩, eq⟩
  rw [spec]
  refine and_congr Iff.rfl ?_
  simp only [landings, List.mem_flatMap, List.mem_map]
  constructor
  · rintro ⟨p, hp, d, hd, rfl⟩
    obtain ⟨ne, le⟩ := (allowed p (Local.move p d)).mp (by rwa [Local.offset_move])
    exact ⟨p, hp, _, ne, le, rfl⟩
  · rintro ⟨p, hp, z, ne, le, rfl⟩
    exact ⟨p, hp, _, (allowed p z).mpr ⟨ne, le⟩, by rw [Local.move_offset]⟩

private theorem dot (p : Point) (hp : p ∈ sites) : Oct GPrime p ∧ normSq p ≤ 2053 := by
  have path := (octant_iff p).mpr hp
  refine ⟨?_, upper (origin_of_seed (by decide) (seed_of_octant path))⟩
  cases path with
  | refl => exact ⟨prime_one_add_i, by decide, by decide⟩
  | step _ e => exact e.2.1

private theorem no_prime (q : Point) (hq : q ∈ crosses) : ¬ GPrime q := by
  obtain ⟨out, p, hp, z, ne, le, rfl⟩ := (crosses_iff q).mp hq
  intro prime
  have path := seed_of_octant ((octant_iff p).mpr hp)
  exact out ((octant_iff _).mp (seed_fold
    (path.step ⟨(dot p hp).1.1, (gprime_fold z).mp prime, ne, le⟩)))

set_option maxRecDepth 4096 in
theorem right_panel :
    sites.length = 92 ∧ sites.Nodup ∧ (1,1) ∈ sites ∧
    (17,42) ∈ sites ∧ normSq (17,42) = 2053 ∧
    (∀ p ∈ sites, Oct GPrime p ∧ normSq p ≤ 2053) ∧
    crosses.length = 363 ∧ crosses.Nodup ∧ ∀ q ∈ crosses, ¬ GPrime q := by
  refine ⟨size.1, size.2, by decide +kernel, ?_, endpoint.2, dot,
    by decide +kernel, ?_, no_prime⟩
  · exact ((origin_iff _).mp endpoint.1).resolve_left (by decide)
  · apply List.pairwise_map.mpr
    apply List.Pairwise.imp _ (List.nodup_range.filter _)
    intro i j ne eq
    exact ne (by simpa only [index_cell] using congrArg index eq)

end TileOp.Annulus.Four.Certificates
