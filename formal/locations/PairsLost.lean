import OneNumber
import Twin

/-!
# I asked you about *one* number

Admit exactly the extra positions of that norm in the octant and
keep all the genuine primes. Allow walks anywhere in the plane.
Which pairs of genuine primes can now reach one another?

We list a pair only once. For the component of three, put P first.
For the component of 206, put the isolated prime A first.
-/

namespace TileOp.Landings
open Radial FalseBridge

def wrong (z : Point) := GPrime z ∨ z = Z ∨ z = Twin.Z'

theorem just_one (p : Point) : wrong p ↔ GPrime p ∨ Site n p := by
  rw [wrong, two_places, or_comm (a := p = Z) (b := p = Twin.Z')]
  rfl

private theorem false_other : ¬ GPrime Twin.Z' :=
  (what_if Sieve.valid_findRoot ((two_places Twin.Z').mpr (.inl rfl))).1

private theorem far : Twin.Z' ∉ sites := by
  intro here
  obtain ⟨p,h,d⟩ := mem_sites.mp here
  rcases h with rfl | rfl | rfl <;> exact absurd d (by decide)

private theorem far_back : Z ∉ Twin.sites := by
  intro here
  obtain ⟨p,h,d⟩ := Twin.mem_sites.mp here
  have b := Twin.bounds h
  have low : 7 ≤ p.1 - Z.1 := by unfold Z; dsimp; omega
  have := sq_mono (by decide) low
  have := sq_nonneg (p.2 - Z.2)
  unfold distSq at d
  omega

private theorem usable {p : Point} (h : Trio p) : wrong p := by
  rcases h with rfl | rfl | rfl
  · exact .inl prime_P
  · exact .inr (.inl rfl)
  · exact .inl prime_Q

/-- In the enlarged graph we are still trapped inside three dots. -/
theorem three {p : Point} : Reach (Edge wrong 40) Z p ↔ Trio p := by
  constructor
  · intro path
    induction path with
    | refl => decide
    | @step x y _ xy ih =>
      have m : y ∈ sites := mem_sites.mpr ⟨x,ih,xy.2.2.2⟩
      rcases xy.2.1 with real | rfl | rfl
      · rcases (prime_iff m).mp real with rfl | rfl <;> decide
      · decide
      · exact False.elim (far m)
  · rintro (rfl | rfl | rfl)
    · exact .single ⟨usable (by decide),usable (by decide),by decide,by decide⟩
    · exact .refl
    · exact .single ⟨usable (by decide),usable (by decide),by decide,by decide⟩

theorem large {p : Point} : Reach (Edge wrong 40) Twin.Z' p ↔ p ∈ Twin.board := by
  apply Twin.combined
  intro z m
  constructor
  · rintro (h | rfl | rfl)
    · exact Twin.near_true m h
    · exact False.elim (far_back m)
    · exact List.mem_cons_self
  · intro b
    rcases Twin.within b with h | h
    · exact .inr (.inr h)
    · exact .inl h

def New (p q : Point) :=
  GPrime p ∧ GPrime q ∧ Reach (Edge wrong 40) p q ∧ ¬ Reach (Edge GPrime 40) p q

/-- A walk that gains something must pass through one of the two new dots. -/
theorem origins {p q : Point} (h : New p q) :
    (Trio p ∧ Trio q) ∨ (p ∈ Twin.board ∧ q ∈ Twin.board) := by
  have path := h.2.2.1
  have never := h.2.2.2
  clear h
  by_cases f : Reach (Edge wrong 40) Z p
  · exact .inl ⟨three.mp f,three.mp (f.trans path)⟩
  by_cases g : Reach (Edge wrong 40) Twin.Z' p
  · exact .inr ⟨large.mp g,large.mp (g.trans path)⟩
  have real (z) (go : Reach (Edge wrong 40) p z) (keep : wrong z) : GPrime z := by
    rcases keep with h | rfl | rfl
    · exact h
    · exact False.elim (f (go.symm (edge_symm _ _)))
    · exact False.elim (g (go.symm (edge_symm _ _)))
  apply False.elim
  apply never
  clear never
  induction path with
  | refl => exact .refl
  | @step u v first e ih =>
    exact ih.step ⟨real u first e.1,real v (first.step e) e.2.1,e.2.2⟩

def list : List (Point × Point) := (P,Q) :: Twin.crew.map (fun z => (Twin.A,z))

private theorem name {p q : Point} :
    (p,q) ∈ list ↔ (p = P ∧ q = Q) ∨ (p = Twin.A ∧ q ∈ Twin.crew) := by
  simp only [list,List.mem_cons,List.mem_map,Prod.mk.injEq]
  exact or_congr Iff.rfl ⟨fun ⟨_,m,e,g⟩ => ⟨e.symm,g ▸ m⟩,
    fun ⟨e,m⟩ => ⟨q,m,e.symm,rfl⟩⟩

private theorem member {p : Point} (hp : p ∈ Twin.board) (real : GPrime p) :
    p = Twin.A ∨ p ∈ Twin.crew :=
  List.mem_cons.mp ((Twin.prime_iff (Twin.on_map hp)).mp real)

private theorem genuine {p : Point} (h : p ∈ Twin.dots) : GPrime p :=
  (Twin.prime_iff (Twin.on_map (List.mem_cons_of_mem _ h))).mpr h

private theorem one_side {p q : Point} (h : (p,q) ∈ list) : New p q := by
  rcases name.mp h with ⟨rfl,rfl⟩ | ⟨rfl,hq⟩
  · have x : Reach (Edge wrong 40) Z P := three.mpr (by decide)
    exact ⟨prime_P,prime_Q,(x.symm (edge_symm _ _)).trans (three.mpr (by decide)),
      fun h => absurd ((true_component (Or.inl rfl)).mp h) (by decide)⟩
  · have e : Twin.A ∈ Twin.dots := List.mem_cons_self
    have d : q ∈ Twin.dots := List.mem_cons_of_mem _ hq
    have x : Reach (Edge wrong 40) Twin.Z' Twin.A := large.mpr (List.mem_cons_of_mem _ e)
    refine ⟨genuine e,genuine d,(x.symm (edge_symm _ _)).trans
      (large.mpr (List.mem_cons_of_mem _ d)), ?_⟩
    intro h
    have := (List.nodup_cons.mp (List.nodup_cons.mp Twin.count.1).2).1
    exact this (Twin.singleton.mp h ▸ hq)

theorem answer {p q : Point} :
    New p q ↔ (p,q) ∈ list ∨ (q,p) ∈ list := by
  constructor
  · intro h
    have hp := h.1
    have hq := h.2.1
    have no := h.2.2.2
    rw [name,name]
    rcases origins h with ⟨u,v⟩ | ⟨u,v⟩
    · rcases u with rfl | rfl | rfl <;> rcases v with rfl | rfl | rfl <;>
        first | exact False.elim (no .refl) | exact False.elim (not_prime_Z hp) |
          exact False.elim (not_prime_Z hq) | exact .inl (.inl ⟨rfl,rfl⟩) |
          exact .inr (.inl ⟨rfl,rfl⟩)
    · rcases member u hp with rfl | x <;> rcases member v hq with rfl | y
      · exact False.elim (no .refl)
      · exact .inl (.inr ⟨rfl,y⟩)
      · exact .inr (.inr ⟨rfl,x⟩)
      · exact False.elim (no (((Twin.true_component.mpr x).symm
          (edge_symm _ _)).trans (Twin.true_component.mpr y)))
  · rintro (h | h)
    · exact one_side h
    · obtain ⟨x,y,e,f⟩ := one_side h
      exact ⟨y,x,e.symm (edge_symm _ _),fun g => f (g.symm (edge_symm _ _))⟩

theorem how_many :
    list.Nodup ∧ list.length = 205 ∧ ∀ a ∈ list, (a.2,a.1) ∉ list := by
  have unique := List.nodup_cons.mp (List.nodup_cons.mp Twin.count.1).2
  refine ⟨?_,by rw [list,List.length_cons,List.length_map,Twin.count.2.2],?_⟩
  · apply List.nodup_cons.mpr
    constructor
    · intro m
      obtain ⟨_,_,e⟩ := List.mem_map.mp m
      exact absurd (congrArg Prod.fst e) (by decide : ¬ Twin.A = P)
    · exact List.Pairwise.map (fun z => (Twin.A,z))
        (fun _ _ diff same => diff (congrArg Prod.snd same)) unique.2
  · rintro ⟨p,q⟩ m rev
    rcases name.mp m with ⟨rfl,rfl⟩ | ⟨rfl,hq⟩ <;>
      rcases name.mp rev with ⟨h,g⟩ | ⟨h,g⟩
    · exact absurd h (by decide)
    · exact absurd h (by decide)
    · exact absurd g (by decide : ¬ Twin.A = Q)
    · exact unique.1 (h ▸ hq)

end TileOp.Landings
