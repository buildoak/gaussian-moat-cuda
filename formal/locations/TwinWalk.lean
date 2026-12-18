import TwinGrid

/-!
# Joining the 204 dots

Arrange the list so that every new dot is covered by some disk
already on the drawing. This time we need only one bit of the
picture at each step. We read it before adding the new disk.
-/

namespace TileOp.Twin
open Radial

set_option Elab.async false
set_option maxRecDepth 4096
set_option maxHeartbeats 2000000

variable {p q : Point} {G : Point → Prop}

def address (p : Point) :=
  (p.1 - 280907407).toNat + 128 * (p.2 - 807638294).toNat

theorem read (h : p ∈ board) : site (address p) = p := by
  have := bounds h
  apply Prod.ext <;> dsimp [site,address] <;> omega

private def adds (image : Nat) : List Point → Bool
  | [] => true
  | z :: zs => image.testBit (address z) && adds ((mark offsets <<< shift z) ||| image) zs

private theorem joins {seen todo : List Point} (ok : adds (paint seen) todo = true)
    (yes : ∀ z ∈ crew, G z)
    (prev : ∀ z ∈ seen, z ∈ crew ∧ Reach (Edge G 40) B z)
    (sub : ∀ z ∈ todo, z ∈ crew) : ∀ z ∈ todo, Reach (Edge G 40) B z := by
  induction todo generalizing seen with
  | nil => simp
  | cons z zs ih =>
    rw [adds,Bool.and_eq_true,painted] at ok
    obtain ⟨⟨u,h,j,m,e⟩,tail⟩ := ok
    obtain ⟨mem,path⟩ := prev u h
    have here := sub z List.mem_cons_self
    have on {v : Point} (hv : v ∈ crew) : v ∈ board :=
      List.mem_cons_of_mem _ (List.mem_cons_of_mem _ hv)
    have close := (from_slot (on mem) m).2
    rw [← e,read (on here)] at close
    have next : Reach (Edge G 40) B z := by
      by_cases same : u = z
      · exact same ▸ path
      · exact path.step ⟨yes u mem,yes z here,same,close⟩
    have more : ∀ v ∈ z :: seen, v ∈ crew ∧ Reach (Edge G 40) B v := by
      intro v hv
      rcases List.mem_cons.mp hv with rfl | later
      · exact ⟨here,next⟩
      · exact prev _ later
    intro v hv
    rcases List.mem_cons.mp hv with rfl | later
    · exact next
    · exact ih (seen := z :: seen) tail more (fun _ r => sub _ (List.mem_cons_of_mem _ r)) _ later

theorem connected (yes : ∀ z ∈ crew, G z) (h : p ∈ crew) : Reach (Edge G 40) B p := by
  have root : ∀ z ∈ [B], z ∈ crew ∧ Reach (Edge G 40) B z := by
    intro z hz
    obtain rfl := List.mem_singleton.mp hz
    exact ⟨List.mem_cons_self,.refl⟩
  have check : adds (paint [B]) branch = true := by decide +kernel
  rcases List.mem_cons.mp h with rfl | more
  · exact .refl
  · exact joins check yes root (fun _ m => List.mem_cons_of_mem _ m) _ more

/-! ## The six neighbours -/

def five : List Point :=
  [B,(280907477,807638320),(280907478,807638317),(280907480,807638317),(280907481,807638320)]

def six : List Point := A :: five

theorem six_points : six.length = 6 ∧ six.Nodup ∧ five ⊆ crew := by
  refine ⟨by decide,by decide,?_⟩
  have h : ∀ z ∈ five, z ∈ crew := by decide +kernel
  exact fun _ m => h _ m

theorem pairwise : ∀ x ∈ five, ∀ y ∈ five, distSq x y ≤ 20 := by decide +kernel

theorem near : dots.filter (fun p => decide (distSq Z' p ≤ 40)) = six :=
  by decide +kernel

theorem separate (h : p ∈ crew) : 40 < distSq A p := by
  have check : ∀ z ∈ crew, 40 < distSq A z := by decide +kernel
  exact check p h

theorem isolated (keep : ∀ z ∈ sites, G z ↔ z ∈ dots) : ¬ Edge G 40 A p := by
  intro e
  have mem := mem_sites.mpr ⟨A,List.mem_cons_of_mem _ List.mem_cons_self,e.2.2.2⟩
  have m := (keep p mem).mp e.2.1
  rcases List.mem_cons.mp m with rfl | other
  · exact e.2.2.1 rfl
  · exact (Int.not_lt.mpr e.2.2.2) (separate other)

theorem alone (keep : ∀ z ∈ sites, G z ↔ z ∈ dots) :
    Reach (Edge G 40) A p ↔ p = A := by
  constructor
  · intro path
    induction path with
    | refl => rfl
    | step _ e ih =>
      rw [ih] at e
      exact False.elim (isolated keep e)
  · rintro rfl
    exact .refl

theorem on_map (h : p ∈ board) : p ∈ sites := mem_sites.mpr ⟨p,h,by simp [distSq]⟩

theorem apart (keep : ∀ z ∈ sites, G z ↔ z ∈ dots) :
    Reach (Edge G 40) B p ↔ p ∈ crew := by
  constructor
  · intro path
    induction path with
    | refl => exact List.mem_cons_self
    | @step u v _ e ih =>
      have mem := mem_sites.mpr ⟨u,List.mem_cons_of_mem _ (List.mem_cons_of_mem _ ih),e.2.2.2⟩
      rcases List.mem_cons.mp ((keep v mem).mp e.2.1) with rfl | other
      · exact False.elim (isolated keep (edge_symm _ _ _ _ e))
      · exact other
  · exact connected fun z m =>
      (keep z (on_map (List.mem_cons_of_mem _ (List.mem_cons_of_mem _ m)))).mpr
        (List.mem_cons_of_mem _ m)

theorem combined (keep : ∀ z ∈ sites, G z ↔ z ∈ board) :
    Reach (Edge G 40) Z' p ↔ p ∈ board := by
  have yes {z : Point} (h : z ∈ board) : G z := (keep z (on_map h)).mpr h
  constructor
  · intro path
    induction path with
    | refl => exact List.mem_cons_self
    | @step u v _ e ih =>
      exact (keep v (mem_sites.mpr ⟨u,ih,e.2.2.2⟩)).mp e.2.1
  · intro h
    rcases List.mem_cons.mp h with rfl | m
    · exact .refl
    rcases List.mem_cons.mp m with rfl | other
    · exact Reach.single ⟨yes List.mem_cons_self,yes (List.mem_cons_of_mem _ List.mem_cons_self),
        by decide,by decide⟩
    have all (z : Point) (hz : z ∈ crew) := yes (List.mem_cons_of_mem _ (List.mem_cons_of_mem _ hz))
    have start : Edge G 40 Z' B := ⟨yes List.mem_cons_self,all B List.mem_cons_self,
      by decide,by decide⟩
    exact (Reach.single start).trans (connected all other)

end TileOp.Twin
