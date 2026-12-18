import InkSite

/-!
# How can the root move without changing its number?

One more dot can move many compact indices, even indices of roots
we keep. Compare their positions in the *original square* first.
Then use the fact that the labels actually sent start at one and
have no gaps.
-/

namespace TileOp.Ink
open Radial Local

noncomputable def root (a : Annulus) (P : Point → Prop) (t : a.Tile) :=
  rootAt (graph a P) a.K a.C (layout a P).bits t

noncomputable def label (a : Annulus) (P I O : Point → Prop) (t : a.Tile) (z : Point) :=
  (layout a P).dense I O t (root a P t z)

noncomputable def number (a : Annulus) (P I O : Point → Prop) (t : a.Tile) :=
  ((layout a P).rootMask I O t).count true

variable {a : Annulus} {P Q I O : Point → Prop} {t : a.Tile} {x y : Point}

/-- Rank on occupied positions preserves and reflects order. -/
private theorem address_order (hx : site a P t x) (hy : site a P t y) :
    ((layout a P).bits t).index x < ((layout a P).bits t).index y ↔
    Bitmap.address (a.base t) a.pitch x < Bitmap.address (a.base t) a.pitch y := by
  let b := (layout a P).bits t
  have sx := (b.occupied x).mpr hx
  have sy := (b.occupied y).mpr hy
  change rank b.bits (b.site x) < rank b.bits (b.site y) ↔ b.site x < b.site y
  constructor
  · intro lt
    rcases Nat.lt_trichotomy (b.site x) (b.site y) with less | eq | more
    · exact less
    · rw [eq] at lt
      exact False.elim (Nat.lt_irrefl _ lt)
    · exact False.elim (Nat.lt_asymm lt (rank_strict sy sx more))
  · exact rank_strict sx sy

private theorem first_site (h : site a P t x) :
    ∃ z, site a P t z ∧ Reach (Edge (site a P t) a.K) x z ∧
      root a P t x = ((layout a P).bits t).index z ∧
      ∀ y, site a P t y → Reach (Edge (site a P t) a.K) x y →
        ((layout a P).bits t).index z ≤ ((layout a P).bits t).index y :=
  least_root (((layout a P).bits t).scan_pass a.bound)
    ((layout a P).bits t).index_inj h

private theorem retained (h : seen a P I O t x) :
    (layout a P).retained I O t (root a P t x) :=
  ⟨x, (((layout a P).bits t).sites_mem x).mpr h.1,rfl,h.2⟩

private theorem label_order (hx : seen a P I O t x) (hy : seen a P I O t y) :
    label a P I O t x < label a P I O t y ↔ root a P t x < root a P t y := by
  constructor
  · intro lt
    rcases Nat.lt_trichotomy (root a P t x) (root a P t y) with l | e | g
    · exact l
    · unfold label at lt
      rw [e] at lt
      exact False.elim (Nat.lt_irrefl _ lt)
    · exact False.elim (Nat.lt_asymm lt
        ((layout a P).dense_order I O (retained hy) (retained hx) g))
  · exact (layout a P).dense_order I O (retained hx) (retained hy)

/-- Every retained group contains a visible member, whether or not
    the root itself is visible. -/
theorem range (k : Nat) :
    (∃ z, seen a P I O t z ∧ label a P I O t z = k) ↔
      1 ≤ k ∧ k ≤ number a P I O t := by
  rw [number, ← (layout a P).dense_range I O t k]
  constructor
  · rintro ⟨z,h,hk⟩
    exact ⟨_,retained h,hk⟩
  · rintro ⟨_,⟨z,hz,rfl,s⟩,hk⟩
    exact ⟨z,⟨(((layout a P).bits t).sites_mem _).mp hz,s⟩,hk⟩

/-- If strict order is preserved, the k-th number cannot move down.
    This argument does not need different dots to have different labels. -/
private theorem no_gap {X : Type} {v : X → Prop} {d e : X → Nat} {n : Nat}
    (full : ∀ k, (∃ x, v x ∧ d x = k) ↔ 1 ≤ k ∧ k ≤ n)
    (pos : ∀ x, v x → 1 ≤ e x)
    (order : ∀ x y, v x → v y → d x < d y → e x < e y)
    {x : X} (h : v x) : d x ≤ e x := by
  have cover : ∀ k y, v y → d y = k → k ≤ e y := by
    intro k
    induction k with
    | zero => exact fun _ _ _ => Nat.zero_le _
    | succ k ih =>
      intro y hy eq
      have high := ((full _).mp ⟨y,hy,eq⟩).2
      by_cases hk : k = 0
      · rw [hk]
        exact pos y hy
      obtain ⟨z,hz,ez⟩ := (full k).mpr ⟨by omega, by omega⟩
      exact Nat.lt_of_le_of_lt (ih z hz ez) (order z y hz hy (by omega))
  exact cover _ x h rfl

namespace Change

variable (c : Change a P Q I O)
include c

private theorem compact (hx : site a P t x) (hy : site a P t y) :
    ((layout a P).bits t).index x < ((layout a P).bits t).index y ↔
      ((layout a Q).bits t).index x < ((layout a Q).bits t).index y :=
  (address_order hx hy).trans (address_order (c.keep hx) (c.keep hy)).symm

/-- A visible dot gets the same root *as a point* in both drawings. -/
theorem same_first (h : seen a P I O t x) :
    ∃ z, site a P t z ∧ root a P t x = ((layout a P).bits t).index z ∧
      root a Q t x = ((layout a Q).bits t).index z := by
  obtain ⟨p,hp,xp,ep,firstP⟩ := first_site h.1
  obtain ⟨q,hq,xq,eq,firstQ⟩ := first_site (c.keep h.1)
  have hq' := c.old (c.appears h) hq xq
  have left := firstP q hq' (c.retrace (c.appears h) xq)
  have right := firstQ p (c.keep hp) (c.walk xp)
  refine ⟨p,hp,ep,eq.trans (Nat.le_antisymm right ?_)⟩
  exact Nat.le_of_not_lt fun lt => Nat.not_lt.mpr left ((c.compact hq' hp).mpr lt)

theorem order (hx : seen a P I O t x) (hy : seen a P I O t y) :
    label a P I O t x < label a P I O t y ↔
    label a Q I O t x < label a Q I O t y := by
  obtain ⟨p,hp,ep,ep'⟩ := c.same_first hx
  obtain ⟨q,hq,eq,eq'⟩ := c.same_first hy
  rw [label_order hx hy, label_order (c.appears hx) (c.appears hy), ep, ep', eq, eq']
  exact c.compact hp hq

/-- Apply the no-gap argument in both directions. -/
theorem same_label (h : seen a P I O t x) :
    label a P I O t x = label a Q I O t x :=
  Nat.le_antisymm
    (no_gap range (fun z hz => ((range _).mp ⟨z,c.appears hz,rfl⟩).1)
      (fun _ _ hx hy => (c.order hx hy).mp) h)
    (no_gap range (fun z hz => ((range _).mp ⟨z,c.already hz,rfl⟩).1)
      (fun _ _ hx hy => (c.order (c.already hx) (c.already hy)).mpr) (c.appears h))

theorem same_number (t : a.Tile) : number a P I O t = number a Q I O t := by
  apply Nat.le_antisymm
  · by_cases zero : number a P I O t = 0
    · rw [zero]; exact Nat.zero_le _
    obtain ⟨z,hz,eq⟩ := (range (a := a) (P := P) (I := I) (O := O) (t := t)
      (number a P I O t)).mpr ⟨by omega,Nat.le_refl _⟩
    exact ((range _).mp ⟨z,c.appears hz,(c.same_label hz).symm.trans eq⟩).2
  · by_cases zero : number a Q I O t = 0
    · rw [zero]; exact Nat.zero_le _
    obtain ⟨z,hz,eq⟩ := (range (a := a) (P := Q) (I := I) (O := O) (t := t)
      (number a Q I O t)).mpr ⟨by omega,Nat.le_refl _⟩
    exact ((range _).mp ⟨z,c.already hz,(c.same_label (c.already hz)).trans eq⟩).2

end Change
end TileOp.Ink
