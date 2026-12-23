import TileOp.Four

/-!
# Why the four faces share one numbering (§E.5)

At jump length two, take the octant annulus from 45 to 57. If a group
has a port on two different faces, what if only its marks and all the
relations *within* each face survive? Every walk witnessing a crossing
would have to live on a single pair of facing lists, since it cannot
change faces inside a tile. Even if we allow all jumps in two consecutive
rows of halos, such a walk is impossible. Yet three surveys suffice.
-/

namespace TileOp.ThreeRows
open Radial

set_option maxRecDepth 8192
set_option maxHeartbeats 4000000

def sites : List Point :=
  [(0,47),(1,54),(1,56),(2,45),(2,47),(3,52),(4,49),(4,51),(4,55),(5,46),
   (5,52),(6,49),(6,55),(7,50),(7,52),(8,45),(8,47),(8,55),(9,56),(10,47),
   (10,53),(11,46),(11,50),(11,54),(12,53),(12,55),(13,48),(14,45),(14,51),
   (14,55),(15,44),(15,46),(16,45),(16,49),(16,51),(17,42),(17,48),(17,50),
   (19,44),(19,46),(19,50),(20,41),(20,47),(20,49),(20,51),(20,53),(21,44),
   (21,46),(22,43),(22,47),(23,40),(23,42),(23,48),(25,38),(25,42),(25,46),
   (26,41),(27,50),(28,37),(28,43),(29,36),(29,40),(29,44),(29,46),(30,37),
   (30,43),(30,47),(31,44),(32,33),(32,37),(32,45),(33,40),(34,35),(34,39),
   (34,41),(34,45),(35,36),(37,40),(39,40)]

abbrev site := Ring (Oct GPrime) 45 57
abbrev inn := Inner (Oct GPrime) 4 45 57
abbrev out := Outer (Oct GPrime) 4 45 57

private theorem complete :
    ∀ x y : Fin 58, x.val ≤ y.val → 45^2 ≤ x.val^2 + y.val^2 →
      x.val^2 + y.val^2 ≤ 57^2 → GPrime (x.val,y.val) → ((x.val,y.val) : Point) ∈ sites := by
  decide +kernel

theorem sites_iff (p : Point) : p ∈ sites ↔ site p := by
  constructor
  · have checked : ∀ q ∈ sites, site q := by
      unfold site Ring Oct
      decide +kernel
    exact checked p
  · rintro ⟨⟨prime,xlo,xy⟩,lo,hi⟩
    have x := abs_bound_of_sq_le (v := 57) (u := p.1) (by decide)
      (by unfold normSq at hi; have := sq_nonneg p.2; omega)
    have y := abs_bound_of_sq_le (v := 57) (u := p.2) (by decide)
      (by unfold normSq at hi; have := sq_nonneg p.1; omega)
    have q : ((p.1.toNat,p.2.toNat) : Point) = p :=
      Prod.ext (by simp; omega) (by simp; omega)
    have eq : normSq p = ((p.1.toNat^2 + p.2.toNat^2 : Nat) : Int) := by
      conv => lhs; rw [← q]
      simp [normSq]
    have all := complete ⟨p.1.toNat,by omega⟩ ⟨p.2.toNat,by omega⟩
      (by simp; omega) (by simp; omega) (by simp; omega)
    simp only [q] at all
    exact all prime

/-- Separate all the groups which reach the inner circle into the
    group of the displayed path (class 1) and the others (class 0).
    It is all right to give unrelated groups the same colour. -/
def colour (p : Point) : Nat :=
  if p ∈ [(0,47),(2,47),(2,45),(5,46),(8,45),(8,47),(10,47),(11,46),(14,45),
           (15,44),(15,46),(16,45),(17,42),(20,41),(25,38),(28,37),(29,36),
           (30,37),(32,37),(32,33)] then 0
  else if p ∈ [(14,51),(16,51),(16,49),(17,50),(17,48),(19,50),(20,49),(20,51),
                (20,47),(20,53),(19,46),(21,46),(22,47),(19,44),(21,44),(23,48),
                (22,43),(23,42),(23,40),(25,42),(26,41)] then 1
  else 2

theorem fixed {p q : Point} (w : Reach (Edge site 4) p q) : colour p = colour q := by
  have same : ∀ a ∈ sites, ∀ b ∈ sites, distSq a b ≤ 4 → colour a = colour b := by
    decide +kernel
  induction w with
  | refl => rfl
  | step _ e ih => exact ih.trans (same _ ((sites_iff _).mpr e.1) _
      ((sites_iff _).mpr e.2.1) e.2.2.2)

theorem endpoints {p q : Point} (a : inn p) (b : out q) (w : Reach (Edge site 4) p q) :
    p = (23,40) ∧ q = (20,53) := by
  have first : ∀ x ∈ sites, SqrtSumLE (normSq x) (45^2) 4 →
      colour x = 0 ∨ (colour x = 1 ∧ x = (23,40)) := by decide +kernel
  have last : ∀ x ∈ sites, SqrtSumLE (57^2) (normSq x) 4 →
      colour x = 2 ∨ (colour x = 1 ∧ x = (20,53)) := by decide +kernel
  have eq := fixed w
  rcases first p ((sites_iff p).mpr a.1) a.2 with u|⟨u,x⟩ <;>
    rcases last q ((sites_iff q).mpr b.1) b.2 with v|⟨v,y⟩
  all_goals first | exact ⟨x,y⟩ | omega

/-- All pairs of horizontal neighbours are also covered by these windows. -/
def window (j : Nat) (p : Point) : Prop :=
  (5 : Int) * j - 2 ≤ p.2 ∧ p.2 ≤ (5 : Int) * j + 12

theorem no_pair (j : Nat) {p q : Point} (a : inn p) (b : out q)
    (u : window j p) (v : window j q) (w : Reach (Edge site 4) p q) : False := by
  obtain ⟨rfl,rfl⟩ := endpoints a b w
  simp only [window] at u v
  omega

/-- Relax the rule by allowing every genuine excursion in the octant
    within a fixed pair, including all possible handovers on that face.
    Only the endpoints need to stay in the two-row window. -/
def episode (u v : Nat × Point) : Prop :=
  u.1 = v.1 ∧ Reach (Edge site 4) u.2 v.2

theorem split_fails : ¬Crossing episode (fun u => inn u.2 ∧ window u.1 u.2)
    (fun v => out v.2 ∧ window v.1 v.2) := by
  rintro ⟨u,v,⟨a,x⟩,⟨b,y⟩,path⟩
  have inv : episode u v := by
    clear b y
    induction path with
    | refl => exact ⟨rfl,.refl⟩
    | step _ e ih => exact ⟨ih.1.trans e.1,ih.2.trans e.2⟩
  rw [← inv.1] at y
  exact no_pair u.1 a b x y inv.2

def halo (j : Nat) (p : Point) :=
  site p ∧ 18 ≤ p.1 ∧ p.1 ≤ 27 ∧ (5 : Int)*j-2 ≤ p.2 ∧ p.2 ≤ (5 : Int)*j+7

/-- Row 8 can carry an inner mark to the first common strip. Row 10
    can carry an outer mark to the second. Row 9 supplies one jump. -/
theorem three :
    inn (23,40) ∧ out (20,53) ∧
    Reach (Edge (halo 8) 4) (23,40) (20,47) ∧
    Edge (halo 9) 4 (20,47) (20,49) ∧
    Reach (Edge (halo 10) 4) (20,49) (20,53) := by
  refine ⟨?_,?_,?_,?_,?_⟩
  · unfold inn Inner Ring Oct; decide +kernel
  · unfold out Outer Ring Oct; decide +kernel
  · refine Reach.step (b := (21,46)) (Reach.step (b := (21,44))
      (Reach.step (b := (22,43)) (Reach.step (b := (23,42))
        (Reach.single ?_) ?_) ?_) ?_) ?_
    all_goals unfold Edge halo site Ring Oct; decide +kernel
  · unfold Edge halo site Ring Oct; decide +kernel
  · refine Reach.step (b := (20,51)) (Reach.single ?_) ?_
    all_goals unfold Edge halo site Ring Oct; decide +kernel

/-- The middle group gives neither mark. Its only rival for an outer
    mark is a site with no neighbours in this halo. -/
theorem neutral {p : Point} (path : Reach (Edge (halo 9) 4) (20,47) p) :
    ¬inn p ∧ ¬out p := by
  have inv : halo 9 p ∧ p ≠ (27,50) := by
    have isolated : ∀ x ∈ sites, distSq x (27,50) ≤ 4 → x ≠ (27,50) →
        18 ≤ x.1 → x.1 ≤ 27 → 43 ≤ x.2 → x.2 ≤ 52 → False := by decide +kernel
    induction path with
    | refl =>
      unfold halo site Ring Oct
      decide +kernel
    | @step x y _ edge _ =>
      refine ⟨edge.2.1,?_⟩
      intro eq
      subst y
      obtain ⟨q,a,b,c,d⟩ := edge.1
      exact isolated x ((sites_iff x).mpr q) edge.2.2.2 edge.2.2.1 a b c d
  have miss : ∀ x ∈ sites, 18 ≤ x.1 → x.1 ≤ 27 → 43 ≤ x.2 → x.2 ≤ 52 →
      x ≠ (27,50) → ¬SqrtSumLE (normSq x) (45^2) 4 ∧ ¬SqrtSumLE (57^2) (normSq x) 4 := by
    decide +kernel
  obtain ⟨⟨q,a,b,c,d⟩,ne⟩ := inv
  have u := miss p ((sites_iff p).mpr q) a b c d ne
  exact ⟨fun i => u.1 i.2,fun o => u.2 o.2⟩

end TileOp.ThreeRows
