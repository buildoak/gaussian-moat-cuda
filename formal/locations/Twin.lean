import TwinWalk
import TwinRows
import TwinPrimes

/-!
# The same answer in the sieve, a different answer on the ground

The composite at Z' has the same norm as the one in Figure 53.
It passes the same first test. In this drawing we can get from
a single isolated prime to an island of 204 primes if we allow
that one extra landing.

Read `after_first`, `singleton` and `true_component` together. They
describe components, even if we allow the impala to leave the map.
The two theorems at the end give the result for a second test at
the base in slot 70,807.
-/

namespace TileOp.Twin
open Radial
open FalseBridge (First OneRound Both Retained inner outer)

set_option Elab.async false
set_option maxRecDepth 4096
set_option maxHeartbeats 2000000

variable {p q : Point} {f : Nat → Int} {t : CudaMontgomery.Table}

theorem size : sites.length = 6966 := complete.1

theorem same : normSq Z' = normSq FalseBridge.Z ∧
    distSq Z' FalseBridge.Z = 11871517868847698 := by decide

theorem bad : ¬ GPrime Z' := by
  rintro (⟨_,_,hp⟩ | ⟨h,_⟩ | ⟨h,_⟩)
  · exact FalseBridge.composite hp
  · contradiction
  · contradiction

/-- The whole drawing is far from both collars, both sides of the
    octant and the limits on the word arithmetic. -/
theorem limits (m : p ∈ sites) : 1 < p.1 ∧ p.1 < p.2 ∧ Sieve.Fits p ∧
    (inner+7)^2 < normSq p ∧ normSq p < (outer-7)^2 := by
  obtain ⟨z,h,d⟩ := mem_sites.mp m
  have := bounds h
  have near := bounds_of_distSq (C := 6) (by decide) (by decide) d
  have low : 280907407^2 + 807638294^2 ≤ normSq p :=
    Int.add_le_add (sq_mono (by decide) (by omega)) (sq_mono (by decide) (by omega))
  have high : normSq p ≤ 280907516^2 + 807638436^2 :=
    Int.add_le_add (sq_mono (by omega) (by omega)) (sq_mono (by omega) (by omega))
  unfold inner outer Sieve.Fits
  omega

private theorem range (m : p ∈ sites) :
    2 < (normSq p).toNat ∧ (normSq p).toNat < 2^64 ∧
    inner^2 ≤ normSq p ∧ normSq p ≤ outer^2 := by
  have ⟨_,_,_,l,r⟩ := limits m
  unfold inner at l ⊢
  unfold outer at r ⊢
  omega

private theorem aboard (h : p ∈ dots) : p ∈ board := List.mem_cons_of_mem _ h

private theorem good (h : p ∈ dots) : IsPrime (normSq p).toNat := by
  have ⟨x,y,_⟩ := limits (on_map (aboard h))
  rcases real h with ⟨_,_,yes⟩ | ⟨zero,_⟩ | ⟨zero,_⟩
  · exact yes
  · omega
  · omega

private theorem ordinary (h : p ∈ board) : First (normSq p).toNat := by
  rcases List.mem_cons.mp h with rfl | m
  · exact FalseBridge.first_Z
  · exact FalseBridge.prime_first (good m)

/-- We can even use the weaker Fermat test on these 6,966 sites. -/
theorem fermat_iff (m : p ∈ sites) : Overgraph.Fermat (normSq p).toNat ↔ p ∈ board := by
  obtain ⟨lo,hi,_⟩ := range m
  constructor
  · intro yes
    exact complete.2 p m (decide_eq_true ((Overgraph.fermat_test _ hi).mpr yes))
  · intro h
    exact FalseBridge.first_fermat lo (ordinary h)

theorem prime_iff (m : p ∈ sites) : GPrime p ↔ p ∈ dots := by
  refine ⟨fun hp => ?_,real⟩
  have ⟨x,y,_⟩ := limits m
  have pr : IsPrime (normSq p).toNat := by
    rcases hp with ⟨_,_,yes⟩ | ⟨zero,_⟩ | ⟨zero,_⟩
    · exact yes
    · omega
    · omega
  have h := (fermat_iff m).mp
    (FalseBridge.first_fermat (range m).1 (FalseBridge.prime_first pr))
  exact (List.mem_cons.mp h).resolve_left (fun he => bad (he ▸ hp))

theorem within (h : p ∈ board) : p = Z' ∨ GPrime p :=
  (List.mem_cons.mp h).imp_right real

theorem near_true (m : p ∈ sites) (h : GPrime p) : p ∈ board :=
  aboard ((prime_iff m).mp h)

theorem six_neighbours :
    GPrime p ∧ distSq Z' p ≤ 40 ↔ p ∈ six := by
  rw [← near,List.mem_filter,decide_eq_true_eq]
  constructor
  · rintro ⟨hp,e⟩
    have h := mem_sites.mpr ⟨Z',List.mem_cons_self,e⟩
    exact ⟨(prime_iff h).mp hp,e⟩
  · rintro ⟨m,e⟩
    exact ⟨real m,e⟩

theorem clique (x : p ∈ five) (y : q ∈ five) (ne : p ≠ q) : Edge GPrime 40 p q := by
  have h := pairwise _ x _ y
  have all {z : Point} (m : z ∈ five) :=
    real (List.mem_cons_of_mem A (six_points.2.2 m))
  exact ⟨all x,all y,ne,by omega⟩

/-- Here both upper bounds hold in the full plane. -/
theorem singleton : Reach (Edge GPrime 40) A p ↔ p = A :=
  alone fun _ m => prime_iff m

theorem true_component : Reach (Edge GPrime 40) B p ↔ p ∈ crew :=
  apart fun _ m => prime_iff m

private theorem clipped (m : p ∈ dots) : Ring (Oct GPrime) inner outer p := by
  have h := on_map (aboard m)
  have ⟨x,y,_⟩ := limits h
  exact ⟨⟨real m,by omega,by omega⟩,(range h).2.2⟩

private theorem candidate (valid : Sieve.ValidRoots f) (h : p ∈ board) :
    Sieve.Candidate f p := by
  rcases List.mem_cons.mp h with rfl | m
  · exact (Sieve.off_axis_iff valid (by decide)).mpr FalseBridge.screened
  · exact Sieve.prime_survives valid (by decide) (clipped m)

private theorem accepts {test : Nat → Prop} (valid : Sieve.ValidRoots f) (h : p ∈ board)
    (ok : test (normSq p).toNat) : Sieve.Accepted f test inner outer p := by
  have m := on_map h
  have ⟨x,y,fit,_⟩ := limits m
  have ⟨lo,hi⟩ := (range m).2.2
  have mask := candidate valid h
  have one := (Sieve.off_axis_input valid (by decide : 100 ≤ inner) lo fit
      (by omega) mask).2.1
  exact ⟨mask,by omega,by omega,lo,hi,.inr ⟨by omega,.inr ⟨one,ok⟩⟩⟩

private theorem tested {test : Nat → Prop} (m : p ∈ sites)
    (h : Sieve.Accepted f test inner outer p) : test (normSq p).toNat := by
  have x := (limits m).1
  have big := (range m).1
  rcases h.2.2.2.2.2 with ⟨zero,_⟩ | ⟨_,small | ⟨_,ok⟩⟩
  · omega
  · omega
  · exact ok

theorem first_iff (valid : Sieve.ValidRoots f) (m : p ∈ sites) :
    OneRound f p ↔ p ∈ board :=
  ⟨fun h => (fermat_iff m).mp (FalseBridge.first_fermat (range m).1 (tested m h)),
    fun h => accepts valid h (ordinary h)⟩

theorem after_first (valid : Sieve.ValidRoots f) :
    Reach (Edge (OneRound f) 40) Z' p ↔ p ∈ board :=
  combined fun _ m => first_iff valid m

theorem retained_iff (m : p ∈ sites) : Retained p ↔ p ∈ board := by
  constructor
  · intro h
    have x := (limits m).1
    apply (fermat_iff m).mp
    rcases h.1.1 with ⟨zero,_⟩ | rfl | ⟨_,_,_,_,test⟩
    · omega
    · exact False.elim (Int.lt_irrefl _ x)
    · exact test
  · intro h
    rcases List.mem_cons.mp h with rfl | d
    · refine ⟨⟨.inr (.inr ⟨by decide,by decide,by decide,?_,(fermat_iff m).mpr
          List.mem_cons_self⟩),by decide,by decide⟩,by decide,by decide⟩
      intro a ha
      have := ha.2.2
      exact FalseBridge.screened a ha.1 (by omega)
    · exact Overgraph.coverage (by decide) _ (clipped d)

theorem retained : Reach (Edge Retained 40) Z' p ↔ p ∈ board :=
  combined fun _ m => retained_iff m

theorem reject (slot : t 70807 = 491) : ¬ Both f t Z' :=
  fun h => FalseBridge.rejected slot (tested (on_map List.mem_cons_self) h)

theorem table_iff (valid : Sieve.ValidRoots f)
    (positive : ∀ i, 0 < (t i).toNat) (m : p ∈ sites) :
    Both f t p ↔ p ∈ dots ∨ (p = Z' ∧ CudaMontgomery.pair t FalseBridge.n) := by
  have ⟨x,_,fit,_⟩ := limits m
  constructor
  · intro h
    have pair := (CudaMontgomery.accepted_eq t valid (by decide) fit).mp h
    obtain ⟨e,k,eq,odd,one,_⟩ := tested m pair
    have ok : First (normSq p).toNat := ⟨e,k,eq,odd,one⟩
    have either := (fermat_iff m).mp (FalseBridge.first_fermat (range m).1 ok)
    rcases List.mem_cons.mp either with rfl | hit
    · exact .inr ⟨rfl,tested m h⟩
    · exact .inl hit
  · rintro (h | ⟨rfl,yes⟩)
    · have dom := (Sieve.off_axis_input valid (by decide : 100 ≤ inner)
        (range m).2.2.1 fit (by omega) (candidate valid (aboard h))).2.2
      exact accepts valid (aboard h) (CudaMontgomery.prime_passes t positive dom (good h))
    · exact accepts valid List.mem_cons_self yes

/-- Use 2 twice for this particular hash. Every other slot may
    contain any positive word. -/
theorem doubled (valid : Sieve.ValidRoots f) (slot : t 70807 = 2)
    (positive : ∀ i, 0 < (t i).toNat) (m : p ∈ sites) :
    Both f t p ↔ p ∈ board := by
  have yes : CudaMontgomery.pair t FalseBridge.n := by
    have selected : CudaMontgomery.selected t FalseBridge.n = 2 := by
      rw [CudaMontgomery.selected,FalseBridge.hash.2,slot]
      rfl
    rw [CudaMontgomery.pair_eq _ FalseBridge.domain,
      StrongTest.pair_iff FalseBridge.split.1 FalseBridge.split.2,selected]
    exact ⟨FalseBridge.passes_two,FalseBridge.passes_two⟩
  rw [table_iff valid positive m,and_iff_left yes,or_comm,board,List.mem_cons]

theorem wrong_word (valid : Sieve.ValidRoots f) (slot : t 70807 = 2)
    (positive : ∀ i, 0 < (t i).toNat) :
    Reach (Edge (Both f t) 40) Z' p ↔ p ∈ board :=
  combined fun _ m => doubled valid slot positive m

theorem both_iff (valid : Sieve.ValidRoots f) (slot : t 70807 = 491)
    (positive : ∀ i, 0 < (t i).toNat) (m : p ∈ sites) :
    Both f t p ↔ p ∈ dots := by
  simp only [table_iff valid positive m,FalseBridge.rejected slot,and_false,or_false]

theorem after_second_left (valid : Sieve.ValidRoots f) (slot : t 70807 = 491)
    (positive : ∀ i, 0 < (t i).toNat) :
    Reach (Edge (Both f t) 40) A p ↔ p = A :=
  alone fun _ m => both_iff valid slot positive m

theorem after_second_right (valid : Sieve.ValidRoots f) (slot : t 70807 = 491)
    (positive : ∀ i, 0 < (t i).toNat) :
    Reach (Edge (Both f t) 40) B p ↔ p ∈ crew :=
  apart fun _ m => both_iff valid slot positive m

end TileOp.Twin
