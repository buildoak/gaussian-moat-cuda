import Twin

/-!
# Giving both dots the same wrong answer

Leave the second round in place. Put 2 into slot 70,807 in a table
of positive words. At Z and Z' that buys us a repetition of the
first test. What about *all* the nearby points? They may look up
quite different entries. On these two drawings we have the full
answer independently of those other entries.
-/

namespace TileOp.FalseBridge
open Radial

variable {p q : Point} {f : Nat → Int} {t : CudaMontgomery.Table}

theorem within (h : Trio p) : p = Z ∨ GPrime p := by
  rcases h with rfl | rfl | rfl
  · exact .inr prime_P
  · exact .inl rfl
  · exact .inr prime_Q

theorem near_true (m : p ∈ sites) (h : GPrime p) : Trio p := by
  rcases (prime_iff m).mp h with rfl | rfl <;> decide

private theorem here (h : Trio p) : p ∈ sites :=
  mem_sites.mpr ⟨p,h,by simp [distSq]⟩

/-- For a survivor of two tests its first test must have succeeded.
    All the coordinates here lie in the word domain. -/
private theorem first_of_both (valid : Sieve.ValidRoots f) (m : p ∈ sites)
    (h : Both f t p) : OneRound f p := by
  obtain ⟨z,u,distance⟩ := mem_sites.mp m
  have ⟨x,y,_,_,_,_⟩ := geometry u
  have hxy : z.1 ≤ 175926691 ∧ z.2 ≤ 836802526 ∧ 175926685 ≤ z.1 := by
    rcases u with rfl | rfl | rfl <;> decide
  have := bounds_of_distSq (C := 6) (by decide) (by decide) distance
  have fit : Sieve.Fits p := by unfold Sieve.Fits; omega
  obtain ⟨mask,left,right,lo,hi,rest⟩ :=
    (CudaMontgomery.accepted_eq t valid (by decide) fit).mp h
  refine ⟨mask,left,right,lo,hi,?_⟩
  rcases rest with ⟨zero,_⟩ | ⟨away,small | ⟨one,e,k,splitAt,odd,first,_⟩⟩
  · omega
  · exact .inr ⟨away,.inl small⟩
  · exact .inr ⟨away,.inr ⟨one,e,k,splitAt,odd,first⟩⟩

private theorem pass_again (slot : t 70807 = 2) :
    CudaMontgomery.pair t n := by
  have read : CudaMontgomery.selected t n = 2 := by
    rw [CudaMontgomery.selected,hash.2,slot]
    rfl
  rw [CudaMontgomery.pair_eq _ domain,StrongTest.pair_iff split.1 split.2,read]
  exact ⟨passes_two,passes_two⟩

theorem doubled (valid : Sieve.ValidRoots f) (slot : t 70807 = 2)
    (positive : ∀ i, 0 < (t i).toNat) (m : p ∈ sites) :
    Both f t p ↔ Trio p := by
  refine ⟨fun h => (first_iff valid m).mp (first_of_both valid m h),fun h => ?_⟩
  obtain ⟨x,y,lo,hi,one,fit⟩ := geometry h
  have mask := ((first_iff valid m).mpr h).1
  have dom := (Sieve.off_axis_input valid (by decide : 100 ≤ inner) lo fit
    (by omega) mask).2.2
  refine ⟨mask,by omega,by omega,lo,hi,.inr ⟨by omega,.inr ⟨one,?_⟩⟩⟩
  rcases within h with rfl | hp
  · exact pass_again slot
  · apply CudaMontgomery.prime_passes t positive dom
    rcases hp with ⟨_,_,pr⟩ | ⟨zero,_⟩ | ⟨zero,_⟩
    · exact pr
    · omega
    · omega

theorem wrong_word (valid : Sieve.ValidRoots f) (slot : t 70807 = 2)
    (positive : ∀ i, 0 < (t i).toNat) : Bridge (Both f t) := by
  have yes {z : Point} (h : Trio z) := (doubled valid slot positive (here h)).mpr h
  have a : Edge (Both f t) 40 P Z := ⟨yes (by decide),yes (by decide),by decide,by decide⟩
  have b : Edge (Both f t) 40 Z Q := ⟨yes (by decide),yes (by decide),by decide,by decide⟩
  refine ⟨a,b,fun e => (by decide : ¬ distSq P Q ≤ 40) e.2.2.2,?_⟩
  intro z
  constructor
  · intro path
    induction path with
    | refl => decide
    | @step u v _ e ih =>
      exact (doubled valid slot positive (mem_sites.mpr ⟨u,ih,e.2.2.2⟩)).mp e.2.1
  · rintro (rfl | rfl | rfl)
    · exact .refl
    · exact Reach.single a
    · exact (Reach.single a).step b

/-- The two distinct components have three and 206 vertices respectively.
    Both are obtained using one and the same modified table. -/
theorem both_drawings (valid : Sieve.ValidRoots f) (slot : t 70807 = 2)
    (positive : ∀ i, 0 < (t i).toNat) :
    Bridge (Both f t) ∧ (∀ z, Reach (Edge (Both f t) 40) Twin.Z' z ↔ z ∈ Twin.board) ∧
    Twin.board.Nodup ∧ Twin.board.length = 206 ∧
    ¬ Reach (Edge (Both f t) 40) P Twin.Z' := by
  have first := wrong_word valid slot positive
  exact ⟨first,fun _ => Twin.wrong_word valid slot positive,Twin.count.1,Twin.count.2.1,
    fun h => (by decide : ¬ Trio Twin.Z') ((first.2.2.2 _).mp h)⟩

/-- There are three isolated primes. The remaining 204 primes
    are already connected and form an entire fourth component. -/
theorem actual :
    (∀ z, Reach (Edge GPrime 40) P z ↔ z = P) ∧
    (∀ z, Reach (Edge GPrime 40) Q z ↔ z = Q) ∧
    (∀ z, Reach (Edge GPrime 40) Twin.A z ↔ z = Twin.A) ∧
    (∀ z, Reach (Edge GPrime 40) Twin.B z ↔ z ∈ Twin.crew) ∧
    Twin.crew.length = 204 :=
  ⟨fun _ => true_component (.inl rfl),fun _ => true_component (.inr rfl),
    fun _ => Twin.singleton,fun _ => Twin.true_component,Twin.count.2.2⟩

end TileOp.FalseBridge
