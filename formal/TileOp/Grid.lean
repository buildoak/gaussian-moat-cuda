import TileOp.Basic

/-!
# The integer grid (§§3.3 and 4.3)

All coordinates in the canonical octant are nonnegative. We use natural
numbers and closed intervals throughout. Tile activity depends on a lattice
point, which need not be prime.

The key observation is discrete. On a row or column, take the first lattice
point that reaches the inner circle. If its predecessor was still inside,
the increase in squared distance is small enough to stay within the outer
circle. This proves that projections have no holes, including at the diagonal.
The proof needs only integer radii with r < R.
-/

namespace TileOp.Grid

def InOctant (r R a b : Nat) : Prop :=
  a ≤ b ∧ r * r ≤ a * a + b * b ∧ a * a + b * b ≤ R * R

def Band (S i a : Nat) : Prop := i * S ≤ a ∧ a ≤ (i + 1) * S

def Active (r R S i j : Nat) : Prop :=
  ∃ a b, InOctant r R a b ∧ Band S i a ∧ Band S j b

/-- Distance at most d, avoiding subtraction at zero. -/
def Near (d a b : Nat) : Prop := a ≤ b + d ∧ b ≤ a + d

theorem Near.symm {d a b : Nat} (h : Near d a b) : Near d b a :=
  ⟨h.2, h.1⟩

variable {r R S i j k a b c d m n : Nat}

theorem le_of_square_le (h : a * a ≤ b * b) : a ≤ b := by
  apply Nat.le_of_not_gt
  intro ha
  exact Nat.not_lt.mpr h (Nat.mul_self_lt_mul_self ha)

private theorem square_succ (a : Nat) : (a + 1) * (a + 1) = a * a + 2 * a + 1 := by
  rw [Nat.succ_mul, Nat.mul_succ]
  omega

/-- An integer segment along one coordinate meets the closed annulus if
    its endpoints are on the required sides of the two circles. -/
theorem segment (hr : r < R) (hmn : m ≤ n) (hl : c * c + m * m ≤ R * R)
    (hu : r * r ≤ c * c + n * n) :
    ∃ z, m ≤ z ∧ z ≤ n ∧ r * r ≤ c * c + z * z ∧ c * c + z * z ≤ R * R := by
  induction n with
  | zero =>
    have : m = 0 := Nat.eq_zero_of_le_zero hmn
    subst m
    exact ⟨0, Nat.le_refl _, Nat.le_refl _, hu, hl⟩
  | succ n ih =>
    by_cases hn : m ≤ n
    · by_cases prev : r * r ≤ c * c + n * n
      · obtain ⟨z, zm, zn, inner, outer⟩ := ih hn prev
        exact ⟨z, zm, Nat.le_succ_of_le zn, inner, outer⟩
      · have small : n ≤ r := le_of_square_le (by omega)
        have grow := Nat.mul_self_le_mul_self (show r + 1 ≤ R from hr)
        rw [square_succ] at grow
        refine ⟨n + 1, hmn, Nat.le_refl _, hu, ?_⟩
        rw [square_succ]
        omega
    · have : m = n + 1 := by omega
      subst m
      exact ⟨n + 1, Nat.le_refl _, Nat.le_refl _, hu, hl⟩

theorem InOctant.diagonal (h : InOctant r R a b) : a * a + a * a ≤ R * R :=
  Nat.le_trans (Nat.add_le_add_left (Nat.mul_self_le_mul_self h.1) _) h.2.2

theorem InOctant.bound (h : InOctant r R a b) : b ≤ R :=
  le_of_square_le (Nat.le_trans (Nat.le_add_left _ _) h.2.2)

theorem section_iff (hr : r < R) :
    (∃ b, InOctant r R a b) ↔ a * a + a * a ≤ R * R := by
  constructor
  · rintro ⟨b, h⟩
    exact h.diagonal
  · intro h
    have ha : a ≤ R := le_of_square_le (by omega)
    have h2 := Nat.mul_self_le_mul_self (Nat.le_of_lt hr)
    obtain ⟨b, ab, _, lo, hi⟩ :=
      segment (c := a) hr ha h (by omega)
    exact ⟨b, ab, lo, hi⟩

theorem band_of_div (hS : 0 < S) (a : Nat) : Band S (a / S) a := by
  have h := Nat.lt_mul_div_succ a hS
  rw [Nat.mul_comm] at h
  exact ⟨Nat.div_mul_le_self a S, Nat.le_of_lt h⟩

theorem Band.start (i S : Nat) : Band S i (i * S) := by
  unfold Band
  rw [Nat.succ_mul]
  omega

theorem Band.stop (i S : Nat) : Band S i ((i + 1) * S) := by
  unfold Band
  rw [Nat.succ_mul]
  omega

/-- Active columns in squared coordinates. The right endpoint may consist
    solely of a seam. -/
theorem column_iff (hr : r < R) (hS : 0 < S) :
    (∃ j, Active r R S i j) ↔ i * S * (i * S) + i * S * (i * S) ≤ R * R := by
  constructor
  · rintro ⟨j, a, b, h, ha, _⟩
    have hx := Nat.mul_self_le_mul_self ha.1
    exact Nat.le_trans (Nat.add_le_add hx hx) h.diagonal
  · intro h
    obtain ⟨b, hb⟩ := (section_iff hr).mpr h
    exact ⟨b / S, _, _, hb, Band.start i S, band_of_div hS b⟩

def Projected (r R S i b : Nat) : Prop :=
  ∃ a, InOctant r R a b ∧ Band S i a

/-- At height z, choose a horizontal coordinate between the left edge of
    the tower and the lower witness's coordinate. The upper witness bounds
    the squared distance at the left edge. -/
theorem projection_interval (hr : r < R) {u v z : Nat}
    (low : Projected r R S i u) (high : Projected r R S i v)
    (hu : u ≤ z) (hv : z ≤ v) : Projected r R S i z := by
  obtain ⟨x, ⟨xu, xl, _⟩, ⟨ix, xi⟩⟩ := low
  obtain ⟨y, ⟨_, _, yh⟩, ⟨iy, _⟩⟩ := high
  have lo : z * z + i * S * (i * S) ≤ R * R := by
    have := Nat.mul_self_le_mul_self hv
    have := Nat.mul_self_le_mul_self iy
    omega
  have hi : r * r ≤ z * z + x * x := by
    have := Nat.mul_self_le_mul_self hu
    omega
  obtain ⟨a, ia, ax, az, za⟩ := segment hr ix lo hi
  exact ⟨a, ⟨by omega, by omega, by omega⟩, ia, by omega⟩

/-- Lemma 4.2, contiguity. A closed row band between active bands has an
    actual lattice witness on its lower edge. -/
theorem active_interval (hr : r < R) {l h : Nat}
    (low : Active r R S i l) (high : Active r R S i h)
    (hl : l ≤ j) (hh : j ≤ h) : Active r R S i j := by
  rcases Nat.eq_or_lt_of_le hl with e | strict
  · exact e ▸ low
  obtain ⟨a, b, p, ha, hb⟩ := low
  obtain ⟨a', b', q, ha', hb'⟩ := high
  have lo := Nat.le_trans hb.2 (Nat.mul_le_mul_right S strict)
  have hi := Nat.le_trans (Nat.mul_le_mul_right S hh) hb'.1
  obtain ⟨z, hz, hcol⟩ :=
    projection_interval hr ⟨a, p, ha⟩ ⟨a', q, ha'⟩ lo hi
  exact ⟨z, _, hz, hcol, Band.start j S⟩

/-- Consecutive columns share a complete integer seam. -/
theorem adjacent_row (hr : r < R) (hS : 0 < S) (next : Active r R S (i + 1) j) :
    ∃ k, Active r R S i k ∧ Active r R S (i + 1) k := by
  have h := (column_iff hr hS).mp ⟨j, next⟩
  obtain ⟨b, p⟩ := (section_iff hr).mpr h
  have hb := band_of_div hS b
  exact ⟨b / S, ⟨_, _, p, Band.stop i S, hb⟩, ⟨_, _, p, Band.start (i + 1) S, hb⟩⟩

/-! ## Adjacent towers and corner transfer -/

/-- One index step, in either direction. -/
def Next (a b : Nat) : Prop := a + 1 = b ∨ b + 1 = a

theorem Near.eq_or_next (h : Near 1 a b) : a = b ∨ Next a b := by
  unfold Near at h
  unfold Next
  omega

theorem common_row (hr : r < R) (hS : 0 < S) {i' j' : Nat}
    (p : Active r R S i j) (q : Active r R S i' j') (h : Next i i') :
    ∃ k, Active r R S i k ∧ Active r R S i' k := by
  rcases h with e | e
  · subst i'
    exact adjacent_row hr hS q
  · subst i
    obtain ⟨k, left, right⟩ := adjacent_row hr hS p
    exact ⟨k, right, left⟩

/-- Lemma 4.4. An active intermediary exists in one of the other two
    quadrants, even if the common corner itself is outside the annulus. -/
theorem corner_active (hr : r < R) (hS : 0 < S) {i' j' : Nat}
    (p : Active r R S i j) (q : Active r R S i' j')
    (hc : Next i i') (hw : Next j j') :
    Active r R S i j' ∨ Active r R S i' j := by
  obtain ⟨k, l, u⟩ := common_row hr hS p q hc
  rcases hw with e | e
  · subst j'
    by_cases h : k ≤ j
    · exact .inr (active_interval hr u q h (Nat.le_succ _))
    · exact .inl (active_interval hr p l (Nat.le_succ _) (by omega))
  · subst j
    by_cases h : k ≤ j'
    · exact .inl (active_interval hr l p h (Nat.le_succ _))
    · exact .inr (active_interval hr q u (Nat.le_succ _) (by omega))

/-- Active jobs are indexed by zero-based column and row. -/
structure Job (r R S : Nat) where
  col : Nat
  row : Nat
  active : Active r R S col row

theorem Job.ext {t u : Job r R S} (hc : t.col = u.col) (hw : t.row = u.row) :
    t = u := by
  cases t
  cases u
  simp_all

inductive Face where
  | left | right | bottom | top
  deriving DecidableEq

def Opposite (t : Job r R S) (f : Face) (u : Job r R S) (g : Face) : Prop :=
  match f, g with
  | .left, .right => u.col + 1 = t.col ∧ t.row = u.row
  | .right, .left => t.col + 1 = u.col ∧ t.row = u.row
  | .bottom, .top => u.row + 1 = t.row ∧ t.col = u.col
  | .top, .bottom => t.row + 1 = u.row ∧ t.col = u.col
  | _, _ => False

theorem opposite_symm {t u : Job r R S} {f g : Face} (h : Opposite t f u g) :
    Opposite u g t f := by
  cases f <;> cases g <;> simp_all [Opposite, eq_comm]

theorem opposite_adjacent {t u : Job r R S} {f g : Face}
    (h : Opposite t f u g) (hlt : t.col < u.col) :
    t.col + 1 = u.col ∧ f = Face.right := by
  cases f <;> cases g <;> simp [Opposite] at h ⊢ <;> omega

def Facing (t u : Job r R S) : Prop := ∃ f g, Opposite t f u g

private theorem horizontal {t u : Job r R S} (hx : Next t.col u.col)
    (hy : t.row = u.row) : Facing t u := by
  rcases hx with e | e
  · exact ⟨.right, .left, e, hy⟩
  · exact ⟨.left, .right, e, hy⟩

private theorem vertical {t u : Job r R S} (hx : t.col = u.col)
    (hy : Next t.row u.row) : Facing t u := by
  rcases hy with e | e
  · exact ⟨.top, .bottom, e, hx⟩
  · exact ⟨.bottom, .top, e, hx⟩

/-! ## Halo geometry and shared strips -/

def WideBand (S C i a : Nat) : Prop :=
  i * S ≤ a + C ∧ a ≤ (i + 1) * S + C

def Halo (S C i j a b : Nat) : Prop := WideBand S C i a ∧ WideBand S C j b

def Proper (S i j a b : Nat) : Prop := Band S i a ∧ Band S j b

def Strip (S C i j : Nat) (f : Face) (a b : Nat) : Prop :=
  Halo S C i j a b ∧
  match f with
  | .left => Near C (i * S) a
  | .right => Near C ((i + 1) * S) a
  | .bottom => Near C (j * S) b
  | .top => Near C ((j + 1) * S) b

variable {C : Nat} {t u : Job r R S}

theorem tile_coverage (hS : 0 < S) (p : InOctant r R a b) :
    ∃ t : Job r R S, Proper S t.col t.row a b := by
  have ha := band_of_div hS a
  have hb := band_of_div hS b
  exact ⟨⟨a / S, b / S, a, b, p, ha, hb⟩, ha, hb⟩

theorem Proper.inside (p : Proper S i j a b) : Halo S C i j a b := by
  unfold Proper Band at p
  unfold Halo WideBand
  omega

/-- The integer coordinate jump bound puts both ends into the same halo. -/
theorem edge_coverage {x y : Nat} (p : Proper S i j a b)
    (hx : Near C a x) (hy : Near C b y) : Halo S C i j x y := by
  unfold Proper Band at p
  unfold Near at hx hy
  unfold Halo WideBand
  omega

theorem halo_margin (h : Halo S C i j a b) (p : ¬Proper S i j a b) :
    ∃ f, Strip S C i j f a b := by
  rcases h with ⟨⟨xlo, xhi⟩, ⟨ylo, yhi⟩⟩
  have hh : Halo S C i j a b := ⟨⟨xlo, xhi⟩, ⟨ylo, yhi⟩⟩
  by_cases l : a < i * S
  · exact ⟨.left, hh, xlo, by omega⟩
  by_cases rgt : (i + 1) * S < a
  · exact ⟨.right, hh, by omega, xhi⟩
  by_cases bot : b < j * S
  · exact ⟨.bottom, hh, ylo, by omega⟩
  · refine ⟨.top, hh, ?_, yhi⟩
    unfold Proper Band at p
    omega

private theorem shared_right (hx : WideBand S C i a) :
    Near C ((i + 1) * S) a ↔ WideBand S C (i + 1) a := by
  unfold Near WideBand
  have hi := hx.2
  rw [Nat.succ_mul (i+1)]
  omega

private theorem shared_left (hx : WideBand S C (i + 1) a) :
    Near C ((i + 1) * S) a ↔ WideBand S C i a := by
  unfold Near WideBand
  have lo := hx.1
  rw [Nat.succ_mul] at lo ⊢
  omega

/-- The strip from either side is exactly the intersection of the two
    halos. The transverse interval is the full halo, including corners. -/
theorem shared_strip {f g : Face} (h : Opposite t f u g) :
    Strip S C t.col t.row f a b ↔
      Halo S C t.col t.row a b ∧ Halo S C u.col u.row a b := by
  unfold Strip
  cases f <;> cases g <;> simp only [Opposite] at h <;> try contradiction
  · rw [← h.1, ← h.2]
    exact and_congr_right fun p => ⟨fun q => ⟨(shared_left p.1).mp q, p.2⟩,
      fun q => (shared_left p.1).mpr q.1⟩
  · rw [← h.1, ← h.2]
    exact and_congr_right fun p => ⟨fun q => ⟨(shared_right p.1).mp q, p.2⟩,
      fun q => (shared_right p.1).mpr q.1⟩
  · rw [← h.1, ← h.2]
    exact and_congr_right fun p => ⟨fun q => ⟨p.1, (shared_left p.2).mp q⟩,
      fun q => (shared_left p.2).mpr q.2⟩
  · rw [← h.1, ← h.2]
    exact and_congr_right fun p => ⟨fun q => ⟨p.1, (shared_right p.2).mp q⟩,
      fun q => (shared_right p.2).mpr q.2⟩

private theorem no_skip (h : 2 * C < S)
    (p : WideBand S C i a) (q : WideBand S C j a) : j ≤ i + 1 := by
  apply Nat.le_of_not_gt
  intro far
  have gap := Nat.mul_le_mul_right S (show i + 1 + 1 ≤ j from far)
  rw [Nat.succ_mul (i+1)] at gap
  have hi := p.2
  have lo := q.1
  omega
theorem halo_overlap (h : 2 * C < S)
    (p : Halo S C t.col t.row a b) (q : Halo S C u.col u.row a b) :
    Near 1 t.col u.col ∧ Near 1 t.row u.row :=
  ⟨⟨no_skip h q.1 p.1, no_skip h p.1 q.1⟩, ⟨no_skip h q.2 p.2, no_skip h p.2 q.2⟩⟩

/-- A single intermediary works for every point of the diagonal halo
    intersection. The point witnessing activity can be elsewhere. -/
theorem corner_transfer (hr : r < R) (hS : 0 < S)
    (hc : Next t.col u.col) (hw : Next t.row u.row) :
    ∃ v : Job r R S, Facing t v ∧ Facing v u ∧
      ∀ C a b, Halo S C t.col t.row a b → Halo S C u.col u.row a b →
        Halo S C v.col v.row a b := by
  rcases corner_active hr hS t.active u.active hc hw with left | right
  · exact ⟨⟨t.col, u.row, left⟩, vertical rfl hw, horizontal hc rfl,
      fun _ _ _ p q => ⟨p.1, q.2⟩⟩
  · exact ⟨⟨u.col, t.row, right⟩, horizontal hc rfl, vertical rfl hw,
      fun _ _ _ p q => ⟨q.1, p.2⟩⟩

theorem overlap_walk (hr : r < R) (h : 2 * C < S)
    (p : Halo S C t.col t.row a b) (q : Halo S C u.col u.row a b) :
    t = u ∨ Facing t u ∨
      ∃ v : Job r R S, Facing t v ∧ Facing v u ∧ Halo S C v.col v.row a b := by
  obtain ⟨hc, hw⟩ := halo_overlap (t := t) (u := u) h p q
  rcases hc.eq_or_next with x | x <;> rcases hw.eq_or_next with y | y
  · exact .inl (Job.ext x y)
  · exact .inr (.inl (vertical x y))
  · exact .inr (.inl (horizontal x y))
  · obtain ⟨v, tv, vu, share⟩ := corner_transfer (t := t) (u := u) hr (by omega) x y
    exact .inr (.inr ⟨v, tv, vu, share C a b p q⟩)

/-! ## Exact roots and finite column count -/

/-- Integer square root. Each step removes two binary digits and restores one. -/
def floorRoot (n : Nat) : Nat :=
  if n = 0 then 0 else
    let y := 2 * floorRoot (n / 4)
    if (y + 1) * (y + 1) ≤ n then y + 1 else y
termination_by n
decreasing_by omega

theorem floorRoot_spec (n : Nat) :
    floorRoot n * floorRoot n ≤ n ∧ n < (floorRoot n + 1) * (floorRoot n + 1) := by
  induction n using Nat.strongRecOn with
  | ind n ih =>
    rw [floorRoot]
    split
    · subst n
      decide
    · have h := ih (n / 4) (by omega)
      let v := floorRoot (n / 4)
      change v * v ≤ n / 4 ∧ n / 4 < (v + 1) * (v + 1) at h
      have lower : 2 * v * (2 * v) = 4 * (v * v) := by grind
      have upper : (2 * v + 1 + 1) * (2 * v + 1 + 1) =
          4 * ((v + 1) * (v + 1)) := by grind
      dsimp only
      split
      · rw [upper]
        omega
      · rw [lower]
        omega

/-- The exact coordinate margin, in the integer type used for squared jumps. -/
theorem margin_spec {K : Int} (hk : 0 ≤ K) :
    (floorRoot K.toNat : Int) ^ 2 ≤ K ∧ K < ((floorRoot K.toNat : Int) + 1) ^ 2 := by
  obtain ⟨lo, hi⟩ := floorRoot_spec K.toNat
  have a := Int.ofNat_le.mpr lo
  have b := Int.ofNat_lt.mpr hi
  rw [Int.toNat_of_nonneg hk, Int.natCast_mul] at a
  rw [Int.toNat_of_nonneg hk, Int.natCast_mul, Int.natCast_add, Int.natCast_one] at b
  have sq (t : Int) : t ^ 2 = t * t := by grind
  rw [sq, sq]
  exact ⟨a, b⟩

theorem le_floorRoot : a ≤ floorRoot n ↔ a * a ≤ n := by
  have h := floorRoot_spec n
  constructor
  · intro ha
    exact Nat.le_trans (Nat.mul_self_le_mul_self ha) h.1
  · intro ha
    apply Nat.le_of_not_gt
    intro gt
    have := Nat.mul_self_le_mul_self (show floorRoot n + 1 ≤ a from gt)
    omega

def ceilRoot (n : Nat) : Nat :=
  if n = 0 then 0 else floorRoot (n - 1) + 1

theorem ceilRoot_le : ceilRoot n ≤ a ↔ n ≤ a * a := by
  unfold ceilRoot
  split
  · omega
  · have h := le_floorRoot (n := n - 1) (a := a)
    omega

/-- The diagonal cut X is floor √(R²/2). Division by S includes the
    last column even when its left edge is on that cut. -/
def columnCount (R S : Nat) : Nat := floorRoot (R * R / 2) / S + 1

theorem exact_columns (hr : r < R) (hS : 0 < S) :
    i < columnCount R S ↔ ∃ j, Active r R S i j := by
  rw [column_iff hr hS]
  unfold columnCount
  rw [Nat.lt_succ_iff, Nat.le_div_iff_mul_le hS, le_floorRoot]
  omega

theorem Job.col_lt (hr : r < R) (hS : 0 < S) (t : Job r R S) :
    t.col < columnCount R S :=
  (exact_columns hr hS).mpr ⟨t.row, t.active⟩

/-! ## Height intervals and endpoint shifts

We compare two sections directly. Moving a distance d in the shorter
coordinate can be compensated by moving at most d in the longer one.
No real derivatives or rounding assumptions are needed.
-/

def lower (r a : Nat) : Nat := max a (ceilRoot (r * r - a * a))

def upper (R a : Nat) : Nat := floorRoot (R * R - a * a)

/-- Equation (4.2), with an explicit guard for a column past the circle. -/
theorem section_bounds :
    InOctant r R a b ↔ a * a ≤ R * R ∧ lower r a ≤ b ∧ b ≤ upper R a := by
  unfold InOctant lower upper
  rw [Nat.max_le, ceilRoot_le, le_floorRoot]
  omega

/-- A nonempty closed interval with the given lower and upper endpoints. -/
def Bounds (p : Nat → Prop) (l h : Nat) : Prop := l ≤ h ∧ ∀ t, p t ↔ l ≤ t ∧ t ≤ h

variable {p q : Nat → Prop} {l h l' h' : Nat}

theorem Bounds.low (u : Bounds p l h) : p l := (u.2 l).mpr ⟨Nat.le_refl _, u.1⟩

theorem Bounds.high (u : Bounds p l h) : p h := (u.2 h).mpr ⟨u.1, Nat.le_refl _⟩

theorem Bounds.unique (u : Bounds p l h) (v : Bounds p l' h') : l = l' ∧ h = h' :=
  ⟨Nat.le_antisymm ((u.2 _).mp v.low).1 ((v.2 _).mp u.low).1,
    Nat.le_antisymm ((v.2 _).mp u.high).2 ((u.2 _).mp v.high).2⟩

private theorem least {p : Nat → Prop} (e : ∃ n, p n) :
    ∃ l, p l ∧ ∀ k, p k → l ≤ k := by
  obtain ⟨n, hn⟩ := e
  induction n using Nat.strongRecOn with
  | ind n ih =>
    by_cases prev : ∃ m, m < n ∧ p m
    · obtain ⟨m, hmn, hm⟩ := prev
      exact ih m hmn hm
    · exact ⟨n, hn, fun k hk => Nat.le_of_not_gt (fun lt => prev ⟨k, lt, hk⟩)⟩

theorem projection_bounds (hr : r < R) (job : Active r R S i j) :
    ∃ l h, Bounds (Projected r R S i) l h := by
  obtain ⟨x, y, w, hx, _⟩ := job
  have e : Projected r R S i y := ⟨x, w, hx⟩
  obtain ⟨l, low, below⟩ := least (p := Projected r R S i) ⟨y, e⟩
  obtain ⟨_, ⟨h, high, rfl⟩, above⟩ :=
    least (p := fun z => ∃ t, Projected r R S i t ∧ R - t = z) ⟨_, y, e, rfl⟩
  refine ⟨l, h, below h high, fun t => ⟨fun ht => ⟨below t ht, ?_⟩,
    fun pair => projection_interval hr low high pair.1 pair.2⟩⟩
  have bound (u : Nat) (hu : Projected r R S i u) : u ≤ R := by
    obtain ⟨_, hpt, _⟩ := hu
    exact hpt.bound
  have hh := bound h high
  have ht' := bound t ht
  have := above (R - t) ⟨t, ht, rfl⟩
  omega

private theorem trade (hab : a ≤ b) (hac : a ≤ c + d) :
    a * a + b * b ≤ c * c + (b + d) * (b + d) := by
  by_cases le : a ≤ c
  · exact Nat.add_le_add (Nat.mul_self_le_mul_self le)
      (Nat.mul_self_le_mul_self (Nat.le_add_right b d))
  · have cb : c ≤ b := by omega
    have hsq := Nat.mul_self_le_mul_self hac
    have h₁ := Nat.mul_le_mul_left d cb
    have h₂ := Nat.mul_le_mul_right d cb
    simp only [Nat.add_mul, Nat.mul_add] at hsq ⊢
    omega

/-- Transport a point to a neighbouring section within the same distance
    vertically. The case where the diagonal clips the lower end is included. -/
theorem section_transport (hr : r < R) (w : InOctant r R a b)
    (avail : c * c + c * c ≤ R * R) (step : Near d a c) :
    ∃ z, InOctant r R c z ∧ Near d b z := by
  have lo : c * c + max c (b - d) * max c (b - d) ≤ R * R := by
    by_cases short : b - d ≤ c
    · rw [Nat.max_eq_left short]
      exact avail
    · have long : c ≤ b - d := by omega
      rw [Nat.max_eq_right long]
      have shift := trade long step.2
      rw [Nat.sub_add_cancel (show d ≤ b by omega)] at shift
      exact Nat.le_trans shift w.2.2
  have hi := Nat.le_trans w.2.1 (trade w.1 step.1)
  have order : max c (b - d) ≤ b + d := by
    have := step.2
    have := w.1
    omega
  obtain ⟨z, zl, zh, inn, out⟩ := segment hr order lo hi
  exact ⟨z, ⟨by omega, inn, out⟩, by omega, zh⟩

private theorem Bounds.transport (u : Bounds p l h) (v : Bounds q l' h')
    (move : ∀ x, p x → ∃ y, q y ∧ Near d x y) : l' ≤ l + d ∧ h ≤ h' + d := by
  obtain ⟨x, hx, stepX⟩ := move l u.low
  obtain ⟨y, hy, stepY⟩ := move h u.high
  exact ⟨Nat.le_trans ((v.2 x).mp hx).1 stepX.2,
    Nat.le_trans stepY.1 (Nat.add_le_add_right ((v.2 y).mp hy).2 d)⟩

private theorem Bounds.shift (u : Bounds p l h) (v : Bounds q l' h')
    (forward : ∀ x, p x → ∃ y, q y ∧ Near d x y)
    (backward : ∀ y, q y → ∃ x, p x ∧ Near d y x) :
    Near d l l' ∧ Near d h h' := by
  have a := u.transport v forward
  have b := v.transport u backward
  exact ⟨⟨b.1, a.1⟩, a.2, b.2⟩

theorem section_interval (hr : r < R) (ha : a * a + a * a ≤ R * R) :
    Bounds (InOctant r R a) (lower r a) (upper R a) := by
  obtain ⟨b, hb⟩ := (section_iff hr).mpr ha
  obtain ⟨guard, low, high⟩ := section_bounds.mp hb
  exact ⟨Nat.le_trans low high, fun t => section_bounds.trans
    ⟨And.right, fun ht => ⟨guard, ht⟩⟩⟩

/-- Equation (4.3) follows by taking d = 1. -/
theorem section_shift (hr : r < R) (ha : a * a + a * a ≤ R * R)
    (hc : c * c + c * c ≤ R * R) (step : Near d a c) :
    Near d (lower r a) (lower r c) ∧ Near d (upper R a) (upper R c) :=
  (section_interval hr ha).shift (section_interval hr hc)
    (fun _ w => section_transport hr w hc step)
    (fun _ w => section_transport hr w ha step.symm)

/-- This is max(0, ceil(b / S) − 1) on natural numbers. A point on a
    shared edge touches both incident bands. -/
def firstRow (S b : Nat) : Nat := (b - 1) / S

theorem firstRow_le (hS : 0 < S) : firstRow S b ≤ j ↔ b ≤ (j + 1) * S := by
  unfold firstRow
  have pos := Nat.le_mul_of_pos_left S (show 0 < j + 1 by omega)
  rw [← Nat.lt_succ_iff, Nat.div_lt_iff_lt_mul hS]
  change b - 1 < (j + 1) * S ↔ b ≤ (j + 1) * S
  omega

/-- Equation (4.4), including the lower shared edge and the axis. -/
theorem row_bounds (hS : 0 < S) (ext : Bounds (Projected r R S i) l h) :
    Bounds (Active r R S i) (firstRow S l) (h / S) := by
  have lh := ext.1
  refine ⟨Nat.div_le_div_right (show l - 1 ≤ h by omega), ?_⟩
  intro t
  rw [firstRow_le hS, Nat.le_div_iff_mul_le hS]
  constructor
  · rintro ⟨x, y, hw, hx, hy⟩
    obtain ⟨lo, hi⟩ := (ext.2 y).mp ⟨x, hw, hx⟩
    exact ⟨Nat.le_trans lo hy.2, Nat.le_trans hy.1 hi⟩
  · rintro ⟨lo, hi⟩
    obtain ⟨x, hw, hx⟩ := (ext.2 (max l (t * S))).mpr (by omega)
    have := (Band.start t S).2
    exact ⟨x, _, hw, hx, Nat.le_max_right _ _, by omega⟩

theorem Band.near (x : Band S i a) (y : Band S i b) : Near S a b := by
  unfold Band at x y
  rw [Nat.succ_mul] at x y
  unfold Near
  omega

private theorem project_to_seam (hr : r < R) (ha : a * a + a * a ≤ R * R)
    (src : Band S i a) (dst : Band S k a) (x : Nat) (px : Projected r R S i x) :
    ∃ y, Projected r R S k y ∧ Near S x y := by
  obtain ⟨b, p, hb⟩ := px
  obtain ⟨y, q, hop⟩ := section_transport hr p ha (hb.near src)
  exact ⟨y, ⟨a, q, dst⟩, hop⟩

/-- Adjacent columns have seam sections within S of both height extrema. -/
theorem projection_shift (hr : r < R)
    (left : Bounds (Projected r R S i) l h)
    (right : Bounds (Projected r R S (i + 1)) l' h') :
    Near S l l' ∧ Near S h h' := by
  obtain ⟨x, p, w⟩ := right.low
  have sq := Nat.mul_self_le_mul_self w.1
  have seam := Nat.le_trans (Nat.add_le_add sq sq) p.diagonal
  exact left.shift right
    (project_to_seam hr seam (Band.stop i S) (Band.start (i + 1) S))
    (project_to_seam hr seam (Band.start (i + 1) S) (Band.stop i S))

private theorem Near.div (hS : 0 < S) (h : Near S a b) : Near 1 (a / S) (b / S) := by
  have ab := Nat.div_le_div_right (c := S) h.1
  have ba := Nat.div_le_div_right (c := S) h.2
  rw [Nat.add_div_right _ hS] at ab ba
  exact ⟨ab, ba⟩

/-- Lemma 4.2. The bottom and top active rows each move by at most one,
    including when the last column has only one integer section. -/
theorem endpoint_step (hr : r < R) (hS : 0 < S)
    (left : Bounds (Active r R S i) l h)
    (right : Bounds (Active r R S (i + 1)) l' h') :
    Near 1 l l' ∧ Near 1 h h' := by
  obtain ⟨m, M, u⟩ := projection_bounds hr left.low
  obtain ⟨n, N, v⟩ := projection_bounds hr right.low
  obtain ⟨lo, hi⟩ := projection_shift hr u v
  obtain ⟨rfl, rfl⟩ := left.unique (row_bounds hS u)
  obtain ⟨rfl, rfl⟩ := right.unique (row_bounds hS v)
  have sub : Near S (m - 1) (n - 1) := by
    unfold Near at *
    omega
  exact ⟨sub.div hS, hi.div hS⟩

/-! ## The exact endpoint scan (§3.3)

The code below is an executable specification. The endpoint search needs
only the results of the first and last successful tests. It never assumes
a fixed bound on how many inactive candidate rows it may need to discard.
-/

/-- The inner arc and the diagonal give independent lower screens. -/
def candidateLo (r S i : Nat) : Nat :=
  max (i - 1) (firstRow S (ceilRoot (r * r - (i + 1) * S * ((i + 1) * S))))

def candidateHi (R S i : Nat) : Nat := upper R (i * S) / S

/-- The outer screen must first reject a column entirely beyond the circle. -/
def Bracket (r R S i j : Nat) : Prop :=
  i * S ≤ R ∧ candidateLo r S i ≤ j ∧ j ≤ candidateHi R S i

theorem bracket_iff (hS : 0 < S) :
    Bracket r R S i j ↔
      i ≤ j + 1 ∧
      r * r ≤ (i + 1) * S * ((i + 1) * S) + (j + 1) * S * ((j + 1) * S) ∧
      i * S * (i * S) + j * S * (j * S) ≤ R * R := by
  unfold Bracket candidateLo candidateHi upper
  rw [Nat.max_le, firstRow_le hS, ceilRoot_le, Nat.le_div_iff_mul_le hS, le_floorRoot]
  constructor
  · rintro ⟨guard, ⟨dgn, lo⟩, hi⟩
    have := Nat.mul_self_le_mul_self guard
    omega
  · rintro ⟨dgn, lo, hi⟩
    exact ⟨le_of_square_le (by omega), ⟨by omega, by omega⟩, by omega⟩

theorem active_bracket (hS : 0 < S) (hj : Active r R S i j) : Bracket r R S i j := by
  obtain ⟨x, y, ⟨xy, lo, hi⟩, ⟨xlo, xhi⟩, ⟨ylo, yhi⟩⟩ := hj
  apply (bracket_iff hS).mpr
  exact ⟨Nat.le_of_mul_le_mul_right (Nat.le_trans xlo (Nat.le_trans xy yhi)) hS,
    Nat.le_trans lo (Nat.add_le_add (Nat.mul_self_le_mul_self xhi) (Nat.mul_self_le_mul_self yhi)),
    Nat.le_trans (Nat.add_le_add (Nat.mul_self_le_mul_self xlo) (Nat.mul_self_le_mul_self ylo)) hi⟩

/-- The fast reject in the host code uses the lowest octant-feasible
    ordinate, which can be higher than the bottom of the square. -/
def cornerScreen (r R S i j : Nat) : Bool :=
  let x := i * S
  let y := max (j * S) x
  let X := (i + 1) * S
  let Y := (j + 1) * S
  decide (x ≤ Y ∧ r * r ≤ X * X + Y * Y ∧ x * x + y * y ≤ R * R)

theorem corner_safe (hj : Active r R S i j) : cornerScreen r R S i j = true := by
  obtain ⟨x, y, ⟨xy, lo, hi⟩, ⟨xlo, xhi⟩, ⟨ylo, yhi⟩⟩ := hj
  have yl : max (j * S) (i * S) ≤ y := Nat.max_le.mpr ⟨ylo, Nat.le_trans xlo xy⟩
  exact decide_eq_true ⟨by omega,
    Nat.le_trans lo (Nat.add_le_add (Nat.mul_self_le_mul_self xhi) (Nat.mul_self_le_mul_self yhi)),
    Nat.le_trans (Nat.add_le_add (Nat.mul_self_le_mul_self xlo) (Nat.mul_self_le_mul_self yl)) hi⟩

def columnTest (r R S j a : Nat) : Bool :=
  decide (a * a ≤ R * R ∧
    max (j * S) (lower r a) ≤ min ((j + 1) * S) (upper R a))

theorem columnTest_iff : columnTest r R S j a = true ↔ ∃ b, InOctant r R a b ∧ Band S j b := by
  rw [columnTest, decide_eq_true_eq]
  constructor
  · rintro ⟨guard, ok⟩
    refine ⟨max (j * S) (lower r a), section_bounds.mpr ⟨guard, ?_, ?_⟩, ?_, ?_⟩ <;> omega
  · rintro ⟨b, w, ⟨lo, hi⟩⟩
    obtain ⟨guard, inner, outer⟩ := section_bounds.mp w
    exact ⟨guard, by omega⟩

/-- Scan S + 1 integer columns, including the rightmost column. -/
def activeTest (r R S i j : Nat) : Bool :=
  cornerScreen r R S i j &&
    decide (∃ d, d ≤ S ∧ columnTest r R S j (i * S + d) = true)

theorem activeTest_iff : activeTest r R S i j = true ↔ Active r R S i j := by
  rw [activeTest, Bool.and_eq_true, decide_eq_true_eq]
  constructor
  · rintro ⟨_, d, hd, col⟩
    obtain ⟨b, p, y⟩ := columnTest_iff.mp col
    refine ⟨i * S + d, b, p, ?_, y⟩
    unfold Band
    rw [Nat.succ_mul]
    omega
  · intro h
    refine ⟨corner_safe h, ?_⟩
    obtain ⟨a, b, p, ⟨lo, hi⟩, hb⟩ := h
    rw [Nat.succ_mul] at hi
    exact ⟨a - i * S, by omega, by
      rw [Nat.add_sub_of_le lo]
      exact columnTest_iff.mpr ⟨b, p, hb⟩⟩

/-- Search n, n−1, …, 0. The test decides which actual row the offset
    represents, allowing the same loop to trim either end. -/
private def descend (ok : Nat → Bool) : Nat → Option Nat
  | 0 => if ok 0 then some 0 else none
  | n + 1 => if ok (n + 1) then some (n + 1) else descend ok n

private def LastHit (ok : Nat → Bool) (n : Nat) : Option Nat → Prop
  | none => ∀ t, t ≤ n → ok t ≠ true
  | some k => k ≤ n ∧ ok k = true ∧ ∀ t, t ≤ n → ok t = true → t ≤ k

private theorem descend_spec (ok : Nat → Bool) (n : Nat) :
    LastHit ok n (descend ok n) := by
  induction n with
  | zero =>
    rw [descend]
    split
    · rename_i hit
      exact ⟨Nat.le_refl _, hit, fun _ le _ => le⟩
    · rename_i miss
      intro t le
      exact (Nat.eq_zero_of_le_zero le).symm ▸ miss
  | succ n ih =>
    rw [descend]
    split
    · rename_i hit
      exact ⟨Nat.le_refl _, hit, fun _ le _ => le⟩
    · rename_i miss
      have prev (t : Nat) (le : t ≤ n + 1) (hit : ok t = true) : t ≤ n := by
        have ne : t ≠ n + 1 := by intro e; subst t; exact miss hit
        omega
      cases state : descend ok n with
      | none =>
        rw [state] at ih
        exact fun t le hit => ih t (prev t le hit) hit
      | some k =>
        rw [state] at ih
        obtain ⟨kn, success, last⟩ := ih
        exact ⟨Nat.le_succ_of_le kn, success, fun t le hit => last t (prev t le hit) hit⟩

/-- Trim the high end first. Only then scan upward as far as that endpoint. -/
def trim (ok : Nat → Bool) (lo hi : Nat) : Option (Nat × Nat) :=
  if lo ≤ hi then
    match descend (fun t => ok (lo + t)) (hi - lo) with
    | none => none
    | some offset =>
      match descend (fun t => ok (lo + offset - t)) offset with
      | none => none
      | some back => some (lo + offset - back, lo + offset)
  else none

private def Ends (ok : Nat → Bool) : Option (Nat × Nat) → Prop
  | none => ∀ t, ok t ≠ true
  | some (lo, hi) => ok lo = true ∧ ok hi = true ∧
      ∀ t, ok t = true → lo ≤ t ∧ t ≤ hi

private theorem trim_spec (ok : Nat → Bool) (lo hi : Nat)
    (bracket : ∀ t, ok t = true → lo ≤ t ∧ t ≤ hi) : Ends ok (trim ok lo hi) := by
  unfold trim
  split
  · have down := descend_spec (fun t => ok (lo + t)) (hi - lo)
    cases top : descend (fun t => ok (lo + t)) (hi - lo) with
    | none =>
      rw [top] at down
      intro j hit
      obtain ⟨jl, ju⟩ := bracket j hit
      exact down (j - lo) (by omega) (by simpa only [Nat.add_sub_of_le jl] using hit)
    | some d =>
      rw [top] at down
      obtain ⟨_, dh, high⟩ := down
      have upper (j : Nat) (hit : ok j = true) : lo ≤ j ∧ j ≤ lo + d := by
        obtain ⟨jl, ju⟩ := bracket j hit
        have := high (j - lo) (by omega) (by simpa only [Nat.add_sub_of_le jl] using hit)
        omega
      dsimp only
      have up := descend_spec (fun t => ok (lo + d - t)) d
      cases bot : descend (fun t => ok (lo + d - t)) d with
      | none =>
        rw [bot] at up
        exact False.elim (up 0 (Nat.zero_le d) dh)
      | some b =>
        rw [bot] at up
        obtain ⟨_, bh, low⟩ := up
        refine ⟨bh, dh, ?_⟩
        intro j hit
        obtain ⟨jl, ju⟩ := upper j hit
        have thisHit : ok (lo + d - (lo + d - j)) = true := by
          rw [show lo + d - (lo + d - j) = j by omega]
          exact hit
        have := low (lo + d - j) (by omega) thisHit
        omega
  · intro j hit
    have := bracket j hit
    omega

def rows (r R S i : Nat) : Option (Nat × Nat) :=
  if i * S ≤ R then trim (activeTest r R S i) (candidateLo r S i) (candidateHi R S i)
  else none

def selects (j : Nat) : Option (Nat × Nat) → Bool
  | none => false
  | some (lo, hi) => decide (lo ≤ j ∧ j ≤ hi)

/-- Corollary 4.3. The actual bracket and two endpoint searches, followed
    by filling the interval, include precisely the occupied closed squares. -/
theorem exact_enumeration (hr : r < R) (hS : 0 < S) :
    selects j (rows r R S i) = true ↔ Active r R S i j := by
  have cover (t : Nat) (hit : activeTest r R S i t = true) :=
    active_bracket hS (activeTest_iff.mp hit)
  have ends : Ends (activeTest r R S i) (rows r R S i) := by
    unfold rows
    split
    · exact trim_spec _ _ _ (fun t hit => (cover t hit).2)
    · rename_i beyond
      exact fun t hit => beyond (cover t hit).1
  cases result : rows r R S i with
  | none =>
    rw [result] at ends
    exact ⟨fun h => False.elim (Bool.false_ne_true h),
      fun p => False.elim (ends j (activeTest_iff.mpr p))⟩
  | some pair =>
    obtain ⟨lo, hi⟩ := pair
    rw [result] at ends
    obtain ⟨a, b, all⟩ := ends
    rw [selects, decide_eq_true_eq]
    exact ⟨fun w => active_interval hr (activeTest_iff.mp a) (activeTest_iff.mp b) w.1 w.2,
      fun p => all j (activeTest_iff.mpr p)⟩

/-! ## Column-major job numbers (§3.3)

The first identifier in each tower is the total height of the preceding
towers. We prove strict order and absence of gaps, so every active tile
occurs once in the finite list.
-/

def rowStart (r R S i : Nat) : Nat :=
  match rows r R S i with
  | none => 0
  | some (lo, _) => lo

def height (r R S i : Nat) : Nat :=
  match rows r R S i with
  | none => 0
  | some (lo, hi) => hi + 1 - lo

theorem active_slice (hr : r < R) (hS : 0 < S) :
    Active r R S i j ↔ rowStart r R S i ≤ j ∧ j < rowStart r R S i + height r R S i := by
  rw [← exact_enumeration hr hS]
  unfold rowStart height
  cases rows r R S i with
  | none => simp [selects]
  | some pair =>
    obtain ⟨lo, hi⟩ := pair
    simp only [selects, decide_eq_true_eq]
    omega

def firstId (r R S : Nat) : Nat → Nat
  | 0 => 0
  | i + 1 => firstId r R S i + height r R S i

def Job.number (t : Job r R S) : Nat :=
  firstId r R S t.col + (t.row - rowStart r R S t.col)

def jobCount (r R S : Nat) : Nat := firstId r R S (columnCount R S)

theorem firstId_mono (lt : i ≤ j) : firstId r R S i ≤ firstId r R S j := by
  induction lt with
  | refl => exact Nat.le_refl _
  | step _ ih =>
    rw [firstId]
    exact Nat.le_trans ih (Nat.le_add_right _ _)

theorem Job.number_bounds (t : Job r R S) (hr : r < R) (hS : 0 < S) :
    firstId r R S t.col ≤ t.number ∧ t.number < firstId r R S (t.col + 1) := by
  have ht := (active_slice hr hS).mp t.active
  unfold Job.number
  rw [firstId]
  omega

private theorem Job.earlier (hr : r < R) (hS : 0 < S) (lt : t.col < u.col) :
    t.number < u.number :=
  Nat.lt_of_lt_of_le (t.number_bounds hr hS).2
    (Nat.le_trans (firstId_mono (show t.col + 1 ≤ u.col from lt))
      (u.number_bounds hr hS).1)

theorem job_order (hr : r < R) (hS : 0 < S) :
    t.number < u.number ↔ t.col < u.col ∨ (t.col = u.col ∧ t.row < u.row) := by
  rcases Nat.lt_trichotomy t.col u.col with lt | eq | gt
  · exact ⟨fun _ => .inl lt, fun _ => Job.earlier hr hS lt⟩
  · have ht := ((active_slice hr hS).mp t.active).1
    have hu := ((active_slice hr hS).mp u.active).1
    unfold Job.number
    rw [eq] at ht ⊢
    omega
  · have rev := Job.earlier hr hS gt
    omega

theorem number_injective (hr : r < R) (hS : 0 < S) (eq : t.number = u.number) : t = u := by
  have f := job_order (t := t) (u := u) hr hS
  have b := job_order (t := u) (u := t) hr hS
  exact Job.ext (by omega) (by omega)

private theorem in_column (hr : r < R) (hS : 0 < S) (lo : firstId r R S i ≤ n)
    (hi : n < firstId r R S (i + 1)) :
    ∃ t : Job r R S, t.col = i ∧ t.number = n := by
  rw [firstId] at hi
  let j := rowStart r R S i + (n - firstId r R S i)
  have active : Active r R S i j := (active_slice hr hS).mpr (by unfold j; omega)
  refine ⟨⟨i, j, active⟩, rfl, ?_⟩
  change firstId r R S i + (j - rowStart r R S i) = n
  unfold j
  omega

private theorem in_prefix (hr : r < R) (hS : 0 < S) (lt : n < firstId r R S i) :
    ∃ t : Job r R S, t.number = n := by
  induction i with
  | zero => exact False.elim (Nat.not_lt_zero n lt)
  | succ i ih =>
    by_cases old : n < firstId r R S i
    · exact ih old
    · obtain ⟨t, _, eq⟩ := in_column hr hS (Nat.le_of_not_gt old) lt
      exact ⟨t, eq⟩

theorem number_range (hr : r < R) (hS : 0 < S) :
    n < jobCount r R S ↔ ∃ t : Job r R S, t.number = n := by
  refine ⟨fun h => in_prefix hr hS h, ?_⟩
  rintro ⟨t, rfl⟩
  exact Nat.lt_of_lt_of_le (t.number_bounds hr hS).2
    (firstId_mono (show t.col + 1 ≤ columnCount R S from t.col_lt hr hS))

/-- The finite ranges used by the grid builder select exactly the job type
    used by the survey. No extra assumption on the selected set is needed. -/
theorem listed_job (hr : r < R) (hS : 0 < S) :
    (i < columnCount R S ∧ selects j (rows r R S i) = true) ↔
      ∃ t : Job r R S, t.col = i ∧ t.row = j := by
  rw [exact_columns hr hS, exact_enumeration hr hS]
  constructor
  · rintro ⟨_, active⟩
    exact ⟨⟨i, j, active⟩, rfl, rfl⟩
  · rintro ⟨t, rfl, rfl⟩
    exact ⟨⟨_, t.active⟩, t.active⟩

end TileOp.Grid
