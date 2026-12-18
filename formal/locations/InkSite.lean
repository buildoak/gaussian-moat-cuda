import TileOp.Theorem

/-!
# What could I change without changing the letter?

We use the same halo bitmap, ordered ports, dense group labels and emitter
as the operator theorem. Replace the primality predicate by an arbitrary
vertex test. The grid, two marks and status of the earlier stages stay fixed.
-/

namespace TileOp.Ink
open Radial Local

abbrev graph (a : Annulus) (P : Point → Prop) :=
  Grid.octantSurvey P a.K a.r a.R a.S a.C

theorem valid (a : Annulus) (P : Point → Prop) : (graph a P).Valid :=
  Grid.octant_valid P a.radii a.spacing (Grid.margin_spec a.jump).2

private theorem fits (a : Annulus) (P : Point → Prop)
    (t : a.Tile) (p : Point) (point : (graph a P).point p)
    (halo : (graph a P).halo t p) : Bitmap.inBox (a.base t) a.pitch p := by
  have hx : 0 ≤ p.1 := point.1.2.1
  have hy : p.1 ≤ p.2 := point.1.2.2
  change Grid.Halo a.S a.C t.col t.row p.1.toNat p.2.toNat at halo
  unfold Grid.Halo Grid.WideBand at halo
  rw [Nat.succ_mul, Nat.succ_mul] at halo
  simp only [Bitmap.inBox, Annulus.base, Annulus.pitch]
  omega

noncomputable def layout (a : Annulus) (P : Point → Prop) :
    Encoding (graph a P) a.K a.C := by
  classical
  refine canonicalEncoding (graph a P) (valid a P) rfl a.C
    (fun t => Bitmap.ofSquare _ (a.base t) a.pitch (Nat.zero_lt_succ _)
      (fun p h => fits a P t p h.1 h.2))
    (fun t f => Bitmap.ofSquare _ (a.base t) a.pitch (Nat.zero_lt_succ _)
      (fun p h => fits a P t p h.1 ((valid a P).strip_inside t f p h.2)))
    (fun _ f => Annulus.axes f) a.reference ?_ (fun t f u g h => (a.aligned t f u g h).1)
  intro _ f p q eq
  cases f <;> simp [Annulus.axes, Prod.swap_inj] at eq <;> exact eq

noncomputable def letter (a : Annulus) (P I O : Point → Prop) (prior : a.Tile → Prop) :
    a.Tile → Packet.Wire :=
  (layout a P).emit I O (valid a P) Annulus.face prior

/-- In particular these are precisely the ideal packets of the paper. -/
theorem original (a : Annulus) (prior : a.Tile → Prop) :
    letter a GPrime a.innerTest a.outerTest prior = a.packets a.ideal prior := rfl

/-- Every new site, even after the additions, lies in a component
    without a marked site and without any site in a face strip. -/
structure Change (a : Annulus) (P Q I O : Point → Prop) : Prop where
  le : ∀ z, P z → Q z
  hidden : ∀ z, (graph a Q).point z → ¬ P z → ∀ u, Reach (Edge Q a.K) z u →
    ¬ I u ∧ ¬ O u ∧ ∀ t f, ¬ (graph a Q).strip t f u

def site (a : Annulus) (P : Point → Prop) (t : a.Tile) (z : Point) : Prop :=
  (graph a P).point z ∧ (graph a P).halo t z

def seen (a : Annulus) (P I O : Point → Prop) (t : a.Tile) (z : Point) : Prop :=
  site a P t z ∧ (I z ∨ O z ∨ ∃ f, (graph a P).strip t f z)

namespace Change

variable {a : Annulus} {P Q I O : Point → Prop} (c : Change a P Q I O)
  {t : a.Tile} {x y : Point}

include c

theorem larger (h : (graph a P).point x) : (graph a Q).point x :=
  ⟨⟨c.le x h.1.1,h.1.2⟩,h.2⟩

theorem keep (h : site a P t x) : site a Q t x := ⟨c.larger h.1,h.2⟩

theorem appears (h : seen a P I O t x) : seen a Q I O t x := ⟨c.keep h.1,h.2⟩

/-- Start at a visible dot of the larger drawing. Even if we allow
    arbitrary detours within the halo, we can never visit a new dot. -/
theorem old (h : seen a Q I O t x) (k : site a Q t y)
    (path : Reach (Edge (site a Q t) a.K) x y) : site a P t y := by
  have walk : Reach (Edge Q a.K) y x :=
    (path.mono (d := Edge Q a.K) fun _ _ e =>
      ⟨e.1.1.1.1, e.2.1.1.1.1, e.2.2⟩).symm (edge_symm Q a.K)
  refine ⟨⟨⟨?_,k.1.1.2⟩,k.1.2⟩,k.2⟩
  apply Classical.byContradiction
  intro extra
  obtain ⟨left,right,no⟩ := c.hidden y k.1 extra x walk
  rcases h.2 with i | o | ⟨f,mark⟩
  · exact left i
  · exact right o
  · exact no t f mark

theorem already (h : seen a Q I O t x) : seen a P I O t x :=
  ⟨c.old h h.1 .refl,h.2⟩

theorem walk (path : Reach (Edge (site a P t) a.K) x y) :
    Reach (Edge (site a Q t) a.K) x y :=
  path.mono fun _ _ e => ⟨c.keep e.1, c.keep e.2.1, e.2.2⟩

theorem retrace (h : seen a Q I O t x) (path : Reach (Edge (site a Q t) a.K) x y) :
    Reach (Edge (site a P t) a.K) x y := by
  induction path with
  | refl => exact .refl
  | step prev e ih =>
    exact ih.step ⟨c.old h e.1 prev,c.old h e.2.1 (prev.step e),e.2.2⟩

/-- No bit of a strip bitmap changes. The fresh pass over that
    bitmap therefore gives precisely the same ordered list. -/
theorem entries (t : a.Tile) (f : Grid.Face) :
    (layout a P).entries t f = (layout a Q).entries t f := by
  classical
  have same : (fun z => (graph a P).point z ∧ (graph a P).strip t f z) =
      (fun z => (graph a Q).point z ∧ (graph a Q).strip t f z) := by
    funext z
    apply propext
    constructor
    · exact fun h => ⟨c.larger h.1,h.2⟩
    · intro h
      have s : seen a Q I O t z :=
        ⟨⟨h.1,(valid a Q).strip_inside t f z h.2⟩,.inr (.inr ⟨f,h.2⟩)⟩
      exact ⟨(c.already s).1.1,h.2⟩
  let key := Survey.relative (Annulus.axes f) (a.reference t f)
  have compare (U V : Point → Prop) [u₁ : DecidablePred U] [v₁ : DecidablePred V] (eq : U = V)
      (u : ∀ p, U p → Bitmap.inBox (a.base t) a.pitch p)
      (v : ∀ p, V p → Bitmap.inBox (a.base t) a.pitch p) :
      (Bitmap.ofSquare U (a.base t) a.pitch (Nat.zero_lt_succ _) u).canonical a.K key =
      (Bitmap.ofSquare V (a.base t) a.pitch (Nat.zero_lt_succ _) v).canonical a.K key := by
    subst V
    rw [Subsingleton.elim v₁ u₁]
  exact compare _ _ same
    (fun p h => fits a P t p h.1 ((valid a P).strip_inside t f p h.2))
    (fun p h => fits a Q t p h.1 ((valid a Q).strip_inside t f p h.2))

end Change
end TileOp.Ink
