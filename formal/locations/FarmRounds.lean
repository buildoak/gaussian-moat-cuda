import FarmSieve
import FarmPlan
import Effect

/-!
# Which dots did those two tests actually leave?

On these two small inputs, we need no assumption that the complete
two-round primality test is exact. We have checked every possible
site, including the ones that have nothing to do with either bridge.
-/

namespace TileOp.Landings.Side
open Radial FalseBridge Local Ink

variable {p : Point} {t : field.Tile} {f : Nat → Int} {old added : List Point}

private theorem fits (box : Bitmap.inBox (origin t) 37 p) : Sieve.Fits p := by
  apply Sieve.halo_fits t (C := 6) (by unfold Sieve.Supported; decide)
  simp only [Bitmap.inBox,origin] at box
  change Sieve.SignedBand 24 6 t.col p.1 ∧ Sieve.SignedBand 24 6 t.row p.2
  unfold Sieve.SignedBand
  omega

namespace Inventory

variable (d : Inventory t old added) (roots : Sieve.ValidRoots f)
include d roots

private theorem first_hit (box : Bitmap.inBox (origin t) 37 p) (h : OneRound f p) :
    p ∈ added := by
  have off : p.1 ≠ 0 := by
    have := d.left
    simp only [Bitmap.inBox,origin] at box
    omega
  have scan := d.covered (Bitmap.address (origin t) 37 p)
    (by rw [← List.range_eq_range']; exact List.mem_range.mpr (Bitmap.address_inside box))
  rw [Bitmap.decode_inside box] at scan
  apply scan
  have screen := (Sieve.off_axis_iff roots off).mp h.1
  have domain := (Sieve.off_axis_input roots (by decide : 100 ≤ inner)
    h.2.2.2.1 (fits box) off h.1).1
  have first : First (normSq p).toNat := by
    rcases h.2.2.2.2.2 with ⟨zero,_⟩ | ⟨_,small | ⟨_,yes⟩⟩
    · contradiction
    · omega
    · exact yes
  rw [passes,Bool.and_eq_true,decide_eq_true_eq,fermatTest,decide_eq_true_eq,
    Overgraph.fermat_test _ (by have := Sieve.norm_range (fits box); omega)]
  exact ⟨short_test screen, first_fermat (by omega) first⟩

private theorem both_hit {table : CudaMontgomery.Table} (box : Bitmap.inBox (origin t) 37 p)
    (h : Both f table p) : p ∈ added := by
  obtain ⟨mask,x,y,lo,hi,ok⟩ :=
    (CudaMontgomery.accepted_eq table roots (by decide) (fits box)).mp h
  apply d.first_hit roots box
  refine ⟨mask,x,y,lo,hi,?_⟩
  rcases ok with ⟨zero,_⟩ | ⟨off,small | ⟨one,e,k,splitAt,odd,first,_⟩⟩
  · have := d.left
    simp only [Bitmap.inBox,origin] at box
    omega
  · exact .inr ⟨off,.inl small⟩
  · exact .inr ⟨off,.inr ⟨one,e,k,splitAt,odd,first⟩⟩

private theorem prime_hit (m : p ∈ old) {test : Nat → Prop}
    (pass : ∀ n, Sieve.TestDomain n → IsPrime n → test n) :
    Sieve.Accepted f test inner outer p := by
  have h := d.before.mp m
  have ⟨x,y,lo,hi,_⟩ := (d.positions p (d.keep p m)).1
  have mask := Sieve.prime_survives roots (by decide : 100 ≤ inner)
    (show Ring (Oct GPrime) inner outer p from h.1)
  have ⟨_,one,dom⟩ := Sieve.off_axis_input roots (by decide : 100 ≤ inner)
    lo (fits (in_box h)) (by omega) mask
  refine ⟨mask,by omega,by omega,lo,hi,.inr ⟨by omega,.inr ⟨one,pass _ dom ?_⟩⟩⟩
  rcases d.primes p m with ⟨_,_,hp⟩ | ⟨zero,_⟩ | ⟨zero,_⟩
  · exact hp
  · omega
  · omega

/-- All sites. Run normally, stop after the first round, or put
    2 at position 70,807 and carry out both rounds. -/
theorem classified (box : Bitmap.inBox (origin t) 37 p) :
    (Both f witnesses p ↔ p ∈ old) ∧
    (OneRound f p ↔ p ∈ added) ∧
    (Both f (plus witnesses) p ↔ p ∈ added) := by
  have separate (m : p ∈ added) : p ∈ old ∨ Site n p := by
    rcases (d.positions p m).2 with real | rfl | rfl
    · exact .inl real
    · exact .inr ((two_places _).mpr (.inr rfl))
    · exact .inr ((two_places _).mpr (.inl rfl))
  refine ⟨⟨?_,?_⟩,⟨d.first_hit roots box,?_⟩,⟨d.both_hit roots box,?_⟩⟩
  · intro yes
    exact (separate (d.both_hit roots box yes)).resolve_right
      (fun m => (what_if roots m).2.2.1 yes)
  · exact fun m => d.prime_hit roots m (fun _ => keeps_primes)
  · intro m
    rcases separate m with real | extra
    · exact d.prime_hit roots real (fun _ _ => prime_first)
    · exact (what_if roots extra).2.1
  · intro m
    rcases separate m with real | extra
    · exact d.prime_hit roots real (fun _ => CudaMontgomery.prime_passes _ TileOp.Landings.keep)
    · exact (what_if roots extra).2.2.2

end Inventory

/-- Reuse a checked drawing for a different test when it gives
    exactly that same set of dots in this square. -/
theorem Plan.Checked.replay {G T : Point → Prop} {d : Plan} (h : d.Checked G)
    (agree : ∀ p, Bitmap.inBox (origin d.tile) 37 p → (T p ↔ p ∈ d.points)) :
    letter field T field.innerTest field.outerTest (fun _ => True) d.tile =
    letter field G field.innerTest field.outerTest (fun _ => True) d.tile := by
  have yes : ∀ p, p ∈ d.points ↔ site field T d.tile p := by
    intro p
    constructor
    · intro m
      have a := (h.halo _).mp m
      exact ⟨⟨⟨(agree p (in_box a)).mpr m,a.1.1.2⟩,a.1.2⟩,a.2⟩
    · exact fun a => (agree p (in_box a)).mp a.1.1.1
  have fresh : d.Checked T := {h with halo := yes}
  exact fresh.packet.trans h.packet.symm

end TileOp.Landings.Side
