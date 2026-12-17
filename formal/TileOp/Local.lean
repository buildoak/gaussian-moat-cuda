import TileOp.Host
import TileOp.Radial

/-!
# From occupied sites to local components

The input to Lemma 4.1 is a correct occupancy test. Three results
connect the computation in §3.2 to the host graph in §4.

* `Bitmap.scan_pass` and `Bitmap.strip_pass` construct the two edge
  streams. `Parents.Trace.reference` relates a completed pass of parent
  updates, even in another order, to the labels used here.
* `canonicalEncoding` constructs the face lists. `Encoding.verdict`
  compares the graph of their slots with the initial crossing question.
* `Encoding.emit_node_at`, `emit_edge_at`, `emit_right_at` and
  `emit_marks_at` recover the graph from accepted 256-byte records.

This is a mathematical reference implementation. The proof does not
certify the primality oracle, the CUDA memory model or a particular run.
-/

namespace TileOp.Local

/-! ## Compact indices -/

/-- The positions of the set bits, in row-major order. -/
def packed : List Bool → List Nat
  | [] => []
  | false :: tail => (packed tail).map Nat.succ
  | true :: tail => 0 :: (packed tail).map Nat.succ

def rank (bits : List Bool) (i : Nat) := (bits.take i).count true

theorem packed_length (bits : List Bool) : (packed bits).length = bits.count true := by
  induction bits with
  | nil => rfl
  | cons b bs ih => cases b <;> simp [packed, ih]

/-- Looking up the packed position and counting earlier set bits are
    inverse operations precisely at the occupied positions. -/
theorem rank_lookup (bits : List Bool) (i k : Nat) :
    (packed bits)[k]? = some i ↔ bits[i]? = some true ∧ rank bits i = k := by
  induction bits generalizing i k with
  | nil => simp [packed]
  | cons b bs ih =>
    unfold rank at ih ⊢
    cases b <;> cases i <;> cases k <;>
      simp [packed, Option.map_eq_some_iff, ih]

theorem rank_injective {bits : List Bool} {i j : Nat} (hi : bits[i]? = some true)
    (hj : bits[j]? = some true) (same : rank bits i = rank bits j) : i = j := by
  have a := (rank_lookup bits i (rank bits j)).mpr ⟨hi, same⟩
  have b := (rank_lookup bits j (rank bits j)).mpr ⟨hj, rfl⟩
  exact Option.some.inj (a.symm.trans b)

theorem rank_range (bits : List Bool) (k : Nat) :
    k < bits.count true ↔ ∃ i, bits[i]? = some true ∧ rank bits i = k := by
  rw [← packed_length]
  constructor
  · intro h
    exact ⟨(packed bits)[k], (rank_lookup _ _ _).mp (List.getElem?_eq_getElem h)⟩
  · rintro ⟨i, hi, hk⟩
    obtain ⟨h, _⟩ := List.getElem?_eq_some_iff.mp ((rank_lookup _ _ _).mpr ⟨hi, hk⟩)
    exact h

/-- A row prefix plus the rank within this row gives the flat rank.
    The same decomposition applies to machine words inside a row. -/
theorem rank_split (prev row after : List Bool) {x : Nat} (hx : x ≤ row.length) :
    rank (prev ++ row ++ after) (prev.length + x) = prev.count true + rank row x := by
  unfold rank
  rw [List.append_assoc, List.take_length_add_append, List.take_append_of_le_length hx,
      List.count_append]

theorem unpack {h x : Nat} (y : Nat) (hx : x < h) :
    (h * y + x) / h = y ∧ (h * y + x) % h = x := by
  have hh : h > 0 := by omega
  rw [Nat.mul_add_div hh, Nat.div_eq_of_lt hx, Nat.add_zero,
      Nat.mul_add_mod, Nat.mod_eq_of_lt hx]
  exact ⟨rfl, rfl⟩

/-! ## A half-stencil for an undirected graph -/

abbrev Pair := Int × Int

def norm (d : Pair) := d.1 * d.1 + d.2 * d.2
def earlier (d : Pair) := d.2 < 0 ∨ (d.2 = 0 ∧ d.1 < 0)
def offset (p q : Pair) : Pair := (q.1 - p.1, q.2 - p.2)

def axis (C : Nat) : List Int :=
  (List.range (2 * C + 1)).map fun (n : Nat) => (n : Int) - C

def box (C : Nat) : List Pair :=
  (axis C).flatMap fun a => (axis C).map fun b => (a, b)

def stencil (K : Int) (C : Nat) : List Pair :=
  (box C).filter fun d => decide (norm d ≤ K ∧ (d.2 < 0 ∨ (d.2 = 0 ∧ d.1 < 0)))

theorem axis_mem (C : Nat) (x : Int) :
    x ∈ axis C ↔ -(C : Int) ≤ x ∧ x ≤ C := by
  simp only [axis, List.mem_map, List.mem_range]
  constructor
  · rintro ⟨i, hi, rfl⟩
    omega
  · intro hx
    exact ⟨(x + C).toNat, by omega, by omega⟩

theorem axis_nodup (C : Nat) : (axis C).Nodup := by
  apply List.pairwise_map.mpr
  apply List.nodup_range.imp
  intro a b ne
  change (a : Int) - C ≠ (b : Int) - C
  omega

private theorem rows_nodup {α β : Type} (as : List α) (row : α → List β)
    (ha : as.Nodup) (hb : ∀ a, (row a).Nodup) :
    (as.flatMap fun a => (row a).map fun b => (a, b)).Nodup := by
  induction as with
  | nil => exact List.Pairwise.nil
  | cons a tail ih =>
    obtain ⟨absent, ht⟩ := List.nodup_cons.mp ha
    rw [List.flatMap_cons]
    apply List.pairwise_append.mpr
    refine ⟨List.pairwise_map.mpr ((hb a).imp ?_), ih ht, ?_⟩
    · intro x y ne eq
      exact ne (congrArg Prod.snd eq)
    · intro x hx y hy eq
      obtain ⟨b, _, rfl⟩ := List.mem_map.mp hx
      obtain ⟨z, hz, rest⟩ := List.mem_flatMap.mp hy
      obtain ⟨w, _, rfl⟩ := List.mem_map.mp rest
      have az : a = z := congrArg Prod.fst eq
      exact absent (az.symm ▸ hz)

theorem stencil_nodup (K : Int) (C : Nat) : (stencil K C).Nodup :=
  List.Pairwise.filter _
    (rows_nodup (axis C) (fun _ => axis C) (axis_nodup C) (fun _ => axis_nodup C))

private theorem nonneg_square (x : Int) : 0 ≤ x * x := by
  rw [← Int.natAbs_mul_self]
  exact Int.natCast_nonneg _

private theorem coordinate_bound {C : Nat} {x : Int}
    (hx : x * x < ((C : Int) + 1) * (C + 1)) : -(C : Int) ≤ x ∧ x ≤ C := by
  constructor
  · apply Classical.byContradiction
    intro h
    have cmp := Int.mul_self_le_mul_self (a := (C : Int) + 1) (b := -x)
      (by omega) (by omega)
    rw [Int.neg_mul_neg] at cmp
    omega
  · apply Classical.byContradiction
    intro h
    have cmp := Int.mul_self_le_mul_self (a := (C : Int) + 1) (b := x)
      (by omega) (by omega)
    omega

/-- Any collar at least as wide as the floor of the jump bound contains
    every offset in the table. -/
theorem stencil_mem {K : Int} {C : Nat} (bound : K < ((C : Int) + 1) * (C + 1))
    (d : Pair) : d ∈ stencil K C ↔ norm d ≤ K ∧ earlier d := by
  unfold stencil
  rw [List.mem_filter, decide_eq_true_eq]
  constructor
  · exact fun h => h.2
  · intro h
    refine ⟨?_, h⟩
    have h₁ := nonneg_square d.1
    have h₂ := nonneg_square d.2
    have dist := h.1
    unfold norm at dist
    have dx := (axis_mem C d.1).mpr (coordinate_bound (by omega))
    have dy := (axis_mem C d.2).mpr (coordinate_bound (by omega))
    exact List.mem_flatMap.mpr ⟨d.1, dx, List.mem_map.mpr ⟨d.2, dy, rfl⟩⟩

theorem offset_symm (p q : Pair) : norm (offset q p) = norm (offset p q) := by
  unfold norm offset
  simp only [← Int.neg_sub q.1 p.1, ← Int.neg_sub q.2 p.2, Int.neg_mul_neg]

/-- Each distinct in-range pair gives a lookup in one orientation. -/
theorem stencil_iff {K : Int} {C : Nat} (bound : K < ((C : Int) + 1) * (C + 1))
    (p q : Pair) :
    (offset p q ∈ stencil K C ∨ offset q p ∈ stencil K C) ↔
    p ≠ q ∧ norm (offset p q) ≤ K := by
  rw [stencil_mem bound, stencil_mem bound, offset_symm p q]
  obtain ⟨a, b⟩ := p
  obtain ⟨c, d⟩ := q
  simp only [earlier, offset, ne_eq, Prod.mk.injEq]
  omega

theorem stencil_exclusive {K : Int} {C : Nat} (bound : K < ((C : Int) + 1) * (C + 1))
    (p q : Pair) : offset p q ∈ stencil K C → offset q p ∉ stencil K C := by
  rw [stencil_mem bound, show (offset q p ∉ stencil K C) = ¬ (offset q p ∈ stencil K C) from rfl,
    stencil_mem bound]
  simp only [earlier, offset]
  omega

theorem stencil_36 : (stencil 36 6).length = 56 := by decide +kernel
theorem stencil_40 : (stencil 40 6).length = 64 := by decide +kernel

/-! ## Unions on an arbitrary completed edge stream -/

variable {α : Type}

/-- The effect of linking the larger current root to the smaller one,
    viewed on component labels instead of mutable parent pointers. -/
def merge (label : α → Nat) (ab : α × α) (x : α) : Nat :=
  if label x = label ab.1 ∨ label x = label ab.2 then
    min (label ab.1) (label ab.2)
  else label x

def labels (initial : α → Nat) (pairs : List (α × α)) : α → Nat :=
  pairs.foldl merge initial

/-- No pre-existing class splits, and only the endpoint classes join. -/
theorem merge_iff (label : α → Nat) (ab : α × α) (x y : α) :
    merge label ab x = merge label ab y ↔
    label x = label y ∨
    (label x = label ab.1 ∧ label y = label ab.2) ∨
    (label x = label ab.2 ∧ label y = label ab.1) := by
  unfold merge
  split <;> split <;> omega

theorem keep (pairs : List (α × α)) {label : α → Nat} {x y : α}
    (same : label x = label y) : labels label pairs x = labels label pairs y := by
  induction pairs generalizing label with
  | nil => exact same
  | cons ab tail ih => exact ih ((merge_iff label ab x y).mpr (.inl same))

theorem joined (pairs : List (α × α)) (label : α → Nat) {x y : α}
    (seen : (x, y) ∈ pairs) : labels label pairs x = labels label pairs y := by
  induction pairs generalizing label with
  | nil => exact False.elim (List.not_mem_nil seen)
  | cons ab tail ih =>
    rcases List.mem_cons.mp seen with rfl | later
    · exact keep tail ((merge_iff label (x, y) x y).mpr (.inr (.inl ⟨rfl, rfl⟩)))
    · exact ih (merge label ab) later

/-- A completed pass may traverse pairs in any order. Even duplicate
    visits are harmless. Points outside the graph need no distinct IDs. -/
structure Pass (v : α → Prop) (e : α → α → Prop) (pairs : List (α × α)) : Prop where
  ends : ∀ x y, e x y → v x ∧ v y
  symm : ∀ x y, e x y → e y x
  legal : ∀ ab, ab ∈ pairs → e ab.1 ab.2
  covers : ∀ x y, e x y → (x,y) ∈ pairs ∨ (y,x) ∈ pairs

variable {v : α → Prop} {e : α → α → Prop} {pairs : List (α × α)}
  {initial : α → Nat} {x y : α}

private theorem sound (ends : ∀ a b, e a b → v a ∧ v b)
    (symm : ∀ a b, e a b → e b a)
    (legal : ∀ ab : α × α, ab ∈ pairs → e ab.1 ab.2)
    (inv : ∀ a b, v a → v b → initial a = initial b → Reach e a b)
    (hx : v x) (hy : v y) (same : labels initial pairs x = labels initial pairs y) :
    Reach e x y := by
  induction pairs generalizing initial with
  | nil => exact inv x y hx hy same
  | cons ab tail ih =>
    have edge := legal ab List.mem_cons_self
    obtain ⟨va, vb⟩ := ends _ _ edge
    apply ih (initial := merge initial ab) (fun p hp => legal p (List.mem_cons_of_mem ab hp)) _ same
    intro a b ha hb eq
    rcases (merge_iff initial ab a b).mp eq with old | ⟨left, right⟩ | ⟨left, right⟩
    · exact inv _ _ ha hb old
    · exact ((inv _ _ ha va left).step edge).trans (inv _ _ vb hb right.symm)
    · exact ((inv _ _ ha vb left).step (symm _ _ edge)).trans (inv _ _ va hb right.symm)

/-- Lemma 4.1. Singleton IDs plus a completed pass recover precisely
    the connected components of the surveyed graph. -/
theorem labels_iff (pass : Pass v e pairs)
    (unique : ∀ a b, v a → v b → initial a = initial b → a = b)
    (hx : v x) (hy : v y) :
    labels initial pairs x = labels initial pairs y ↔ Reach e x y := by
  constructor
  · refine sound pass.ends pass.symm pass.legal ?_ hx hy
    intro a b ha hb eq
    rw [unique a b ha hb eq]
    exact .refl
  · intro path
    induction path with
    | refl => rfl
    | @step a b _ edge ih =>
      have prev := ih (pass.ends _ _ edge).1
      rcases pass.covers a b edge with forward | backward
      · exact prev.trans (joined pairs initial forward)
      · exact prev.trans (joined pairs initial backward).symm

/-- Relabelling just the retained roots cannot change any equality queried
    on those roots, provided their names are injective in this tile. -/
theorem renamed_iff (pass : Pass v e pairs)
    (unique : ∀ a b, v a → v b → initial a = initial b → a = b)
    (hx : v x) (hy : v y) (retain : Nat → Prop) (rename : Nat → Nat)
    (inj : ∀ i j, retain i → retain j → rename i = rename j → i = j)
    (rx : retain (labels initial pairs x)) (ry : retain (labels initial pairs y)) :
    rename (labels initial pairs x) = rename (labels initial pairs y) ↔ Reach e x y :=
  ⟨fun same => (labels_iff pass unique hx hy).mp (inj _ _ rx ry same),
   fun path => congrArg rename ((labels_iff pass unique hx hy).mpr path)⟩

theorem labels_le (base : α → Nat) (es : List (α × α)) (a : α) :
    labels base es a ≤ base a := by
  induction es generalizing base with
  | nil => exact Nat.le_refl _
  | cons ab tail ih =>
    apply Nat.le_trans (ih (merge base ab))
    unfold merge
    split <;> omega

/-- A current root must be an original ID of some member of its class. -/
private theorem root_origin (legal : ∀ ab : α × α, ab ∈ pairs → v ab.1 ∧ v ab.2)
    (base : α → Nat)
    (inv : ∀ a, v a → ∃ b, v b ∧ base a = base b ∧ base a = initial b) (hx : v x) :
    ∃ z, v z ∧ labels base pairs x = labels base pairs z ∧ labels base pairs x = initial z := by
  induction pairs generalizing base with
  | nil => exact inv x hx
  | cons ab tail ih =>
    obtain ⟨va, vb⟩ := legal ab List.mem_cons_self
    apply ih (base := merge base ab) (fun p hp => legal p (List.mem_cons_of_mem ab hp))
    intro a ha
    have picked : ∃ b, v b ∧ merge base ab a = merge base ab b ∧ merge base ab a = base b := by
      by_cases attached : base a = base ab.1 ∨ base a = base ab.2
      · by_cases order : base ab.1 ≤ base ab.2
        · exact ⟨ab.1, va, by simp [merge, attached], by simp only [merge, if_pos attached]; omega⟩
        · exact ⟨ab.2, vb, by simp [merge, attached], by simp only [merge, if_pos attached]; omega⟩
      · exact ⟨a, ha, rfl, by simp [merge, attached]⟩
    obtain ⟨b, hb, same, prior⟩ := picked
    obtain ⟨c, hc, equal, old⟩ := inv b hb
    exact ⟨c, hc, same.trans ((merge_iff base ab b c).mpr (.inl equal)), prior.trans old⟩

/-- Linking larger roots to smaller roots picks the least compact index
    of the complete component, independently of edge order. -/
theorem least_root (pass : Pass v e pairs)
    (unique : ∀ a b, v a → v b → initial a = initial b → a = b) (hx : v x) :
    ∃ z, v z ∧ Reach e x z ∧ labels initial pairs x = initial z ∧
      ∀ y, v y → Reach e x y → initial z ≤ initial y := by
  obtain ⟨z, hz, same, prior⟩ := root_origin (pairs := pairs) (initial := initial)
    (fun p hp => pass.ends _ _ (pass.legal p hp))
    initial (fun a ha => ⟨a, ha, rfl, rfl⟩) hx
  refine ⟨z, hz, (labels_iff pass unique hx hz).mp same, prior, ?_⟩
  intro y hy path
  rw [← prior, (labels_iff pass unique hx hy).mpr path]
  exact labels_le _ _ _

/-- With the same initial numbering, any two complete edge streams give
    identical root values, even when the visit orders differ. -/
theorem labels_independent {other : List (α × α)} (pass : Pass v e pairs)
    (second : Pass v e other) (unique : ∀ a b, v a → v b → initial a = initial b → a = b)
    (hx : v x) : labels initial pairs x = labels initial other x := by
  obtain ⟨a, ha, pa, ra, mina⟩ := least_root pass unique hx
  obtain ⟨b, hb, pb, rb, minb⟩ := least_root second unique hx
  rw [ra, rb]
  exact Nat.le_antisymm (mina b hb pb) (minb a ha pa)

/-! ## The halo stencil and the strip all-pairs pass -/

/-- A correct occupancy bitmap for a clipped set of points. Out-of-range
    coordinates may be encoded with a sentinel past the end of `bits`.
    The two inverse laws refer only to occupied sites. -/
structure Bitmap (V : Pair → Prop) where
  bits : List Bool
  site : Pair → Nat
  coord : Nat → Pair
  occupied : ∀ p, bits[site p]? = some true ↔ V p
  decode : ∀ p, V p → coord (site p) = p
  encode : ∀ i, bits[i]? = some true → site (coord i) = i

def move (p d : Pair) : Pair := (p.1 + d.1, p.2 + d.2)

theorem offset_move (p d : Pair) : offset p (move p d) = d := by
  apply Prod.ext <;> simp only [offset, move] <;> omega

theorem move_offset (p q : Pair) : move p (offset p q) = q := by
  apply Prod.ext <;> simp only [offset, move] <;> omega

theorem offset_norm (p q : Pair) : norm (offset p q) = Radial.distSq p q := by
  rw [← offset_symm p q]
  simp only [offset, norm, Radial.distSq]
  grind

namespace Bitmap
variable {V : Pair → Prop} (B : Bitmap V) {K : Int} {C : Nat}

def sites := (packed B.bits).map B.coord
def index (p : Pair) := rank B.bits (B.site p)

theorem index_inj (p q : Pair) (hp : V p) (hq : V q) (eq : B.index p = B.index q) :
    p = q := by
  have same := rank_injective ((B.occupied _).mpr hp) ((B.occupied _).mpr hq) eq
  exact (B.decode p hp).symm.trans ((congrArg B.coord same).trans (B.decode q hq))

theorem sites_lookup (p : Pair) (k : Nat) : B.sites[k]? = some p ↔ V p ∧ B.index p = k := by
  rw [sites, List.getElem?_map, Option.map_eq_some_iff]
  constructor
  · rintro ⟨i, h, rfl⟩
    obtain ⟨bit, eq⟩ := (rank_lookup _ _ _).mp h
    rw [← B.occupied, index, B.encode i bit]
    exact ⟨bit, eq⟩
  · rintro ⟨hp, eq⟩
    exact ⟨B.site p, (rank_lookup _ _ _).mpr ⟨(B.occupied _).mpr hp, eq⟩, B.decode _ hp⟩

theorem sites_mem (p : Pair) : p ∈ B.sites ↔ V p := by
  rw [List.mem_iff_getElem]
  constructor
  · rintro ⟨k, hk, rfl⟩
    exact ((B.sites_lookup _ _).mp (List.getElem?_eq_getElem hk)).1
  · intro hp
    exact ⟨B.index p, List.getElem?_eq_some_iff.mp ((B.sites_lookup _ _).mpr ⟨hp, rfl⟩)⟩

theorem sites_nodup : B.sites.Nodup := by
  apply List.pairwise_iff_getElem.mpr
  intro i j hi hj lt eq
  have a := ((B.sites_lookup _ _).mp (List.getElem?_eq_getElem hi)).2
  have b := ((B.sites_lookup _ _).mp (List.getElem?_eq_getElem hj)).2
  exact (Nat.ne_of_lt lt) (a.symm.trans ((congrArg B.index eq).trans b))

/-- The mathematical stream of successful lookups. Materializing an edge
    list is unnecessary in the implementation. -/
def landings (K : Int) (C : Nat) (p : Pair) : List Pair :=
  ((stencil K C).map (move p)).filter fun q => decide (B.bits[B.site q]? = some true)

def scan (K : Int) (C : Nat) : List (Pair × Pair) :=
  B.sites.flatMap fun p => (B.landings K C p).map fun q => (p, q)

theorem scan_nodup (K : Int) (C : Nat) : (B.scan K C).Nodup := by
  apply rows_nodup _ _ B.sites_nodup
  intro p
  apply List.Pairwise.filter
  apply List.pairwise_map.mpr
  apply (stencil_nodup K C).imp
  intro a b ne eq
  apply ne
  exact (offset_move p a).symm.trans ((congrArg (offset p) eq).trans (offset_move p b))

theorem scan_mem (K : Int) (C : Nat) (p q : Pair) :
    (p,q) ∈ B.scan K C ↔ V p ∧ V q ∧ offset p q ∈ stencil K C := by
  simp only [scan, List.mem_flatMap, sites_mem, List.mem_map, Prod.mk.injEq,
    landings, List.mem_filter, decide_eq_true_eq, occupied]
  constructor
  · rintro ⟨a, ha, b, ⟨⟨d, hd, rfl⟩, hb⟩, rfl, rfl⟩
    exact ⟨ha, hb, (offset_move _ _).symm ▸ hd⟩
  · rintro ⟨hp, hq, mem⟩
    exact ⟨p, hp, q, ⟨⟨offset p q, mem, move_offset _ _⟩, hq⟩, rfl, rfl⟩

/-- No pair is visited in both orientations. Together with `scan_nodup`
    and `scan_edges`, this gives exactly one visit per undirected edge. -/
theorem scan_once (bound : K < ((C : Int) + 1) * (C + 1)) (p q : Pair) :
    (p,q) ∈ B.scan K C → (q,p) ∉ B.scan K C := by
  intro fwd rev
  exact stencil_exclusive bound p q ((B.scan_mem _ _ p q).mp fwd).2.2
    ((B.scan_mem _ _ q p).mp rev).2.2

theorem scan_edges (bound : K < ((C : Int) + 1) * (C + 1)) (p q : Pair) :
    ((p,q) ∈ B.scan K C ∨ (q,p) ∈ B.scan K C) ↔ Radial.Edge V K p q := by
  rw [B.scan_mem, B.scan_mem, Radial.Edge, ← offset_norm, ← stencil_iff bound]
  exact ⟨fun h => h.elim (fun a => ⟨a.1, a.2.1, .inl a.2.2⟩)
    (fun a => ⟨a.2.1, a.1, .inr a.2.2⟩),
    fun h => h.2.2.elim (fun a => .inl ⟨h.1, h.2.1, a⟩) (fun a => .inr ⟨h.2.1, h.1, a⟩)⟩

/-- A fresh all-pairs pass for a strip. Only the relative order of the
    unique indices matters when choosing one orientation. -/
def allPairs (K : Int) : List (Pair × Pair) :=
  B.sites.flatMap fun p =>
    (B.sites.filter fun q =>
      decide (B.index p < B.index q ∧ Radial.distSq p q ≤ K)).map fun q => (p, q)

theorem pairs_nodup (K : Int) : (B.allPairs K).Nodup := by
  apply rows_nodup _ _ B.sites_nodup
  intro p
  exact B.sites_nodup.filter _

theorem pairs_mem (K : Int) (p q : Pair) :
    (p,q) ∈ B.allPairs K ↔ V p ∧ V q ∧ B.index p < B.index q ∧ Radial.distSq p q ≤ K := by
  simp only [allPairs, List.mem_flatMap, sites_mem, List.mem_map, Prod.mk.injEq,
    List.mem_filter, decide_eq_true_eq]
  constructor
  · rintro ⟨a, ha, b, ⟨hb, lt, dist⟩, rfl, rfl⟩
    exact ⟨ha, hb, lt, dist⟩
  · rintro ⟨hp, hq, lt, dist⟩
    exact ⟨p, hp, q, ⟨hq, lt, dist⟩, rfl, rfl⟩

theorem pairs_once (K : Int) (p q : Pair) :
    (p,q) ∈ B.allPairs K → (q,p) ∉ B.allPairs K := by
  rw [B.pairs_mem, show (q,p) ∉ B.allPairs K ↔ ¬ (q,p) ∈ B.allPairs K from Iff.rfl, B.pairs_mem]
  intro fwd rev
  exact Nat.lt_asymm fwd.2.2.1 rev.2.2.1

theorem pairs_edges (K : Int) (p q : Pair) :
    ((p,q) ∈ B.allPairs K ∨ (q,p) ∈ B.allPairs K) ↔ Radial.Edge V K p q := by
  rw [B.pairs_mem, B.pairs_mem, Radial.distSq_symm q p]
  constructor
  · rintro (⟨hp, hq, lt, dist⟩ | ⟨hq, hp, lt, dist⟩)
    · exact ⟨hp, hq, fun eq => (Nat.ne_of_lt lt) (congrArg B.index eq), dist⟩
    · exact ⟨hp, hq, fun eq => (Nat.ne_of_lt lt) (congrArg B.index eq.symm), dist⟩
  · rintro ⟨hp, hq, ne, dist⟩
    rcases Nat.lt_trichotomy (B.index p) (B.index q) with lt | eq | gt
    · exact .inl ⟨hp, hq, lt, dist⟩
    · exact False.elim (ne (B.index_inj p q hp hq eq))
    · exact .inr ⟨hq, hp, gt, dist⟩

/-- Every stream containing precisely the permitted unordered pairs
    qualifies. It need not use the same ordering as either reference pass. -/
theorem completed {pairs : List (Pair × Pair)}
    (hits : ∀ p q, ((p,q) ∈ pairs ∨ (q,p) ∈ pairs) ↔ Radial.Edge V K p q) :
    Pass V (Radial.Edge V K) pairs where
  ends := fun _ _ edge => ⟨edge.1, edge.2.1⟩
  symm := Radial.edge_symm V K
  legal := fun ab present => (hits ab.1 ab.2).mp (.inl present)
  covers := fun a b => (hits a b).mpr

theorem scan_pass (bound : K < ((C : Int) + 1) * (C + 1)) :
    Pass V (Radial.Edge V K) (B.scan K C) := completed (B.scan_edges bound)

theorem strip_pass (K : Int) :
    Pass V (Radial.Edge V K) (B.allPairs K) := completed (B.pairs_edges K)

end Bitmap

variable {T F : Type} (D : Survey Pair T F) {K : Int} {C : Nat}

/-- Clipping the global jump graph to a region amounts to clipping its
    vertex predicate to that region. -/
theorem clip (edge : D.edge = Radial.Edge D.point K) (region : Pair → Prop) :
    D.induced region = Radial.Edge (fun p => D.point p ∧ region p) K := by
  funext p q
  apply propext
  rw [Survey.induced, edge]
  exact ⟨fun h => ⟨⟨h.2.2.1, h.1⟩, ⟨h.2.2.2.1, h.2.1⟩, h.2.2.2.2⟩,
         fun h => ⟨h.1.2, h.2.1.2, h.1.1, h.2.1.1, h.2.2⟩⟩

/-- A separate strip pass reconstructs the entire port of each member. -/
theorem strip_label (h : D.Valid) (edge : D.edge = Radial.Edge D.point K)
    (p : D.Port) (B : Bitmap (fun z => D.point z ∧ D.strip p.tile p.face z))
    {x y : Pair} (hx : p.members x) (hy : D.point y ∧ D.strip p.tile p.face y) :
    labels B.index (B.allPairs K) x = labels B.index (B.allPairs K) y ↔ p.members y := by
  rw [D.members_eq h hx, clip D edge]
  exact labels_iff (B.strip_pass K) B.index_inj (D.member_valid h hx) hy

/-- With the full halo bitmap, the label attached to any member of the
    port describes its entire local group, including off-strip points. -/
theorem halo_label (h : D.Valid) (edge : D.edge = Radial.Edge D.point K)
    (bound : K < ((C : Int) + 1) * (C + 1))
    (p : D.Port) (B : Bitmap (fun z => D.point z ∧ D.halo p.tile z))
    {x y : Pair} (hx : p.members x) (hy : D.point y ∧ D.halo p.tile y) :
    labels B.index (B.scan K C) x = labels B.index (B.scan K C) y ↔ D.group p y := by
  rw [D.group_eq h hx, clip D edge]
  exact labels_iff (B.scan_pass bound) B.index_inj (D.group_valid h (D.group_mem hx)) hy

/-! ## Reports addressed by tile, face and ordinal

The strip pass supplies the entries to be sorted. The packed record contains
the group name at each position and the two marks for that group. The proof
keeps the pre-compression lists only to relate these positions back to
the mathematical port graph. No matching relation is assumed in the record.
-/

/-- The class found by the strip pass for one of its occupied sites. -/
def stripClass {V : Pair → Prop} (B : Bitmap V) (K : Int) (x y : Pair) : Prop :=
  y ∈ B.sites ∧ labels B.index (B.allPairs K) x = labels B.index (B.allPairs K) y

theorem strip_class_eq (h : D.Valid) (edge : D.edge = Radial.Edge D.point K)
    (p : D.Port) (B : Bitmap (fun z => D.point z ∧ D.strip p.tile p.face z))
    {x : Pair} (hx : p.members x) : stripClass B K x = p.members := by
  funext y
  apply propext
  constructor
  · rintro ⟨site, same⟩
    exact (strip_label D h edge p B hx ((B.sites_mem _).mp site)).mp same
  · intro hy
    have valid := D.member_valid h hy
    exact ⟨(B.sites_mem _).mpr valid, (strip_label D h edge p B hx valid).mpr hy⟩

/-- The unordered collection of all classes computed by the fresh strip
    pass agrees exactly with the semantic collection on that face. -/
theorem strip_classes (h : D.Valid) (edge : D.edge = Radial.Edge D.point K)
    (t : T) (f : F) (B : Bitmap (fun z => D.point z ∧ D.strip t f z))
    (a : Pair → Prop) :
    (∃ x, x ∈ B.sites ∧ stripClass B K x = a) ↔
    ∃ p : D.Port, p.tile = t ∧ p.face = f ∧ p.members = a := by
  constructor
  · rintro ⟨x, site, rfl⟩
    obtain ⟨hx, hs⟩ := (B.sites_mem _).mp site
    obtain ⟨p, rfl, rfl, hp⟩ := D.port_exists hx hs
    exact ⟨p, rfl, rfl, (strip_class_eq D h edge p B hp).symm⟩
  · rintro ⟨p, rfl, rfl, rfl⟩
    obtain ⟨x, hx⟩ := D.port_nonempty p
    exact ⟨x, (B.sites_mem _).mpr (D.member_valid h hx), strip_class_eq D h edge p B hx⟩

def rootAt (K : Int) (C : Nat) (bits : ∀ t, Bitmap (fun z => D.point z ∧ D.halo t z))
    (t : T) : Pair → Nat := labels (bits t).index ((bits t).scan K C)

/-- Local execution contract. The complete strip classes are sorted in
    translated coordinate frames. The recorded slot and sample belong
    to the port. Names need only be lossless within a tile on the roots
    actually referenced by its ports. -/
structure Encoding (K : Int) (C : Nat) where
  bits : ∀ t, Bitmap (fun z => D.point z ∧ D.halo t z)
  strips : ∀ t f, Bitmap (fun z => D.point z ∧ D.strip t f z)
  axes : T → F → Pair → Pair
  origin : T → F → Pair
  aligned : ∀ t f u g, D.opposite t f u g → axes t f = axes u g
  entries : T → F → List (Pair → Prop)
  complete : ∀ t f a, a ∈ entries t f ↔
    ∃ x, x ∈ (strips t f).sites ∧ stripClass (strips t f) K x = a
  sorted : ∀ t f, (entries t f).Pairwise
    (Survey.before (Survey.relative (axes t f) (origin t f)))
  slot : D.Port → Nat
  position : ∀ p : D.Port, (entries p.tile p.face)[slot p]? = some p.members
  sample : D.Port → Pair
  member : ∀ p : D.Port, p.members (sample p)
  rename : T → Nat → Nat
  lossless : ∀ p q : D.Port, p.tile = q.tile →
    rename p.tile (rootAt D K C bits p.tile (sample p)) =
      rename q.tile (rootAt D K C bits q.tile (sample q)) →
    rootAt D K C bits p.tile (sample p) = rootAt D K C bits q.tile (sample q)

namespace Encoding
variable {D : Survey Pair T F} (A : Encoding D K C)

/-- A strip's vertex list can be obtained by filtering the occupied
    halo sites. No second primality computation is needed. -/
theorem strip_filter (h : D.Valid) (t : T) (f : F) (x : Pair) :
    x ∈ (A.strips t f).sites ↔ x ∈ (A.bits t).sites ∧ D.strip t f x := by
  rw [Bitmap.sites_mem, Bitmap.sites_mem]
  exact ⟨fun m => ⟨⟨m.1, h.strip_inside _ _ _ m.2⟩, m.2⟩, fun m => ⟨m.1.1, m.2⟩⟩

def name (p : D.Port) : Nat := A.rename p.tile (rootAt D K C A.bits p.tile (A.sample p))

def flag (I : Pair → Prop) (p : D.Port) : Prop :=
  ∃ z, z ∈ (A.bits p.tile).sites ∧ I z ∧
    rootAt D K C A.bits p.tile (A.sample p) = rootAt D K C A.bits p.tile z

def address (p : D.Port) : T × F × Nat := (p.tile, p.face, A.slot p)

/-- After packing, the only tests are address, local name, opposite
    face and matching slot. No coordinates are read. -/
def link (p q : D.Port) : Prop :=
  (A.address p ≠ A.address q ∧ p.tile = q.tile ∧ A.name p = A.name q) ∨
  (D.opposite p.tile p.face q.tile q.face ∧ A.slot p = A.slot q)

theorem address_inj {p q : D.Port} (eq : A.address p = A.address q) : p = q := by
  have hp := A.position p
  have hq := A.position q
  simp only [address, Prod.mk.injEq] at eq
  rw [eq.1, eq.2.1, eq.2.2] at hp
  have sets := Option.some.inj (hp.symm.trans hq)
  cases p
  cases q
  simp only at eq sets
  obtain ⟨rfl, rfl, _⟩ := eq
  cases sets
  rfl

theorem ordered (h : D.Valid) (edge : D.edge = Radial.Edge D.point K) (t : T) (f : F) :
    D.Ordered t f (Survey.relative (A.axes t f) (A.origin t f)) (A.entries t f) :=
  ⟨fun a => (A.complete t f a).trans (strip_classes D h edge t f (A.strips t f) a), A.sorted t f⟩

theorem slot_iff (h : D.Valid) (edge : D.edge = Radial.Edge D.point K)
    {p q : D.Port} (opp : D.opposite p.tile p.face q.tile q.face) :
    D.bridge p q ↔ A.slot p = A.slot q := by
  have left := A.ordered h edge p.tile p.face
  have right := A.ordered h edge q.tile q.face
  rw [← A.aligned _ _ _ _ opp] at right
  obtain ⟨hi, hp⟩ := List.getElem?_eq_some_iff.mp (A.position p)
  obtain ⟨hj, hq⟩ := List.getElem?_eq_some_iff.mp (A.position q)
  exact D.ordinal_bridge_iff h opp left right hi hj hp hq

/-- The resulting bit may have been set by any point of the halo group.
    An OR over the scanned sites is an existential test over that group. -/
theorem flag_eq (h : D.Valid) (edge : D.edge = Radial.Edge D.point K)
    (bound : K < ((C : Int) + 1) * (C + 1)) (I : Pair → Prop) : A.flag I = D.mark I := by
  funext p
  apply propext
  constructor
  · rintro ⟨z, site, hi, same⟩
    have valid := ((A.bits p.tile).sites_mem _).mp site
    exact ⟨z, hi, (halo_label D h edge bound p (A.bits p.tile) (A.member p) valid).mp same⟩
  · rintro ⟨z, hi, hz⟩
    have valid := D.group_valid h hz
    exact ⟨z, ((A.bits p.tile).sites_mem _).mpr valid, hi,
           (halo_label D h edge bound p (A.bits p.tile) (A.member p) valid).mpr hz⟩

/-- Group names have meaning only after the tile identities agree. -/
theorem name_iff (h : D.Valid) (edge : D.edge = Radial.Edge D.point K)
    (bound : K < ((C : Int) + 1) * (C + 1)) {p q : D.Port} (tile : p.tile = q.tile) :
    A.name p = A.name q ↔ D.group p = D.group q := by
  have qmem := D.group_mem (A.member q)
  have valid := D.group_valid h qmem
  rw [← tile] at valid
  have compare := halo_label D h edge bound p (A.bits p.tile) (A.member p) valid
  constructor
  · intro eq
    have raw := A.lossless p q tile eq
    rw [← tile] at raw
    exact (D.group_overlap h tile (compare.mp raw) qmem).2
  · intro eq
    rw [← eq] at qmem
    unfold name
    rw [← tile]
    exact congrArg (A.rename p.tile) (compare.mpr qmem)

/-- The record-only tests induce exactly the port graph. -/
theorem link_eq (h : D.Valid) (edge : D.edge = Radial.Edge D.point K)
    (bound : K < ((C : Int) + 1) * (C + 1)) : A.link = D.portEdge := by
  funext p q
  apply propext
  constructor
  · rintro (⟨different, tile, eq⟩ | ⟨opp, slot⟩)
    · exact .inl ⟨fun e => different (congrArg A.address e), tile,
                  (A.name_iff h edge bound tile).mp eq⟩
    · exact .inr ((A.slot_iff h edge opp).mpr slot)
  · rintro (⟨different, tile, eq⟩ | bridge)
    · exact .inl ⟨fun e => different (A.address_inj e), tile,
                  (A.name_iff h edge bound tile).mpr eq⟩
    · exact .inr ⟨bridge.1, (A.slot_iff h edge bridge.1).mp bridge⟩

/-- The finite crossing question survives all local report reductions. -/
theorem verdict (h : D.Valid) (edge : D.edge = Radial.Edge D.point K)
    (bound : K < ((C : Int) + 1) * (C + 1)) {I O : Pair → Prop}
    (inner : ∀ x, I x → D.point x) (outer : ∀ y, O y → D.point y)
    (sep : D.Separated I O) :
    Crossing D.edge I O ↔ Crossing A.link (A.flag I) (A.flag O) := by
  rw [A.link_eq h edge bound, A.flag_eq h edge bound I, A.flag_eq h edge bound O]
  exact D.port_iff h inner outer sep

end Encoding

/-! ## Constructing the ordered lists

Here is a reference implementation. Sort the sites, retain only the first
member of each class, then record that class. This also supplies a witness
to the sorting and coverage conditions in `Encoding`.
-/

namespace Bitmap
variable {V : Pair → Prop} (B : Bitmap V)

private def keyLE (key : Pair → Pair) (x y : Pair) : Bool :=
  decide ((key x).1 < (key y).1 ∨ ((key x).1 = (key y).1 ∧ (key x).2 ≤ (key y).2))

private theorem keyLE_iff (key : Pair → Pair) (x y : Pair) :
    keyLE key x y = true ↔ ¬ Survey.lex (key y) (key x) := by
  simp only [keyLE, decide_eq_true_eq, Survey.lex]
  omega

private theorem sorted (xs : List Pair) (key : Pair → Pair) :
    (xs.mergeSort (keyLE key)).Pairwise (fun x y => keyLE key x y = true) := by
  apply List.sorted_mergeSort
  · intro a b c
    simp only [keyLE_iff, Survey.lex]
    omega
  · intro a b
    simp only [Bool.or_eq_true, keyLE_iff, Survey.lex]
    omega

private theorem first_of_sorted (xs : List Pair) (key : Pair → Pair) (pred : Pair → Prop)
    (hs : xs.Pairwise (fun x y => keyLE key x y = true))
    (w : ∃ x ∈ xs, pred x) : ∃ x ∈ xs, pred x ∧ ∀ y ∈ xs, pred y → keyLE key x y = true := by
  induction xs with
  | nil => simp at w
  | cons x xs ih =>
    obtain ⟨head, tail⟩ := List.pairwise_cons.mp hs
    by_cases h : pred x
    · refine ⟨x, .head _, h, ?_⟩
      intro y hy _
      rcases List.mem_cons.mp hy with rfl | m
      · simp only [keyLE_iff, Survey.lex]
        omega
      · exact head y m
    · obtain ⟨z, hz, hp⟩ := w
      have m := (List.mem_cons.mp hz).resolve_left (fun eq => h (eq ▸ hp))
      obtain ⟨y, hy, py, least⟩ := ih tail ⟨z, m, hp⟩
      refine ⟨y, .tail _ hy, py, ?_⟩
      intro a ha pa
      exact least a ((List.mem_cons.mp ha).resolve_left (fun eq => h (eq ▸ pa))) pa

private def representatives (K : Int) (key : Pair → Pair) : List Pair :=
  (B.sites.mergeSort (keyLE key)).filter fun x =>
    B.sites.all fun y =>
      decide (labels B.index (B.allPairs K) x ≠ labels B.index (B.allPairs K) y) ||
        keyLE key x y

private theorem representative_iff (K : Int) (key : Pair → Pair) (x : Pair) :
    x ∈ B.representatives K key ↔ Survey.first key (stripClass B K x) x := by
  simp only [representatives, List.mem_filter, List.mem_mergeSort, List.all_eq_true,
             Bool.or_eq_true, decide_eq_true_eq, keyLE_iff]
  constructor
  · rintro ⟨hx, least⟩
    refine ⟨⟨hx, rfl⟩, ?_⟩
    rintro y ⟨hy, eq⟩
    exact (least y hy).resolve_left (fun ne => ne eq)
  · rintro ⟨⟨hx, _⟩, least⟩
    refine ⟨hx, ?_⟩
    intro y hy
    by_cases eq : labels B.index (B.allPairs K) x = labels B.index (B.allPairs K) y
    · exact .inr (least y ⟨hy, eq⟩)
    · exact .inl eq

def canonical (K : Int) (key : Pair → Pair) : List (Pair → Prop) :=
  (B.representatives K key).map (stripClass B K)

theorem canonical_mem (K : Int) (key : Pair → Pair) (a : Pair → Prop) :
    a ∈ B.canonical K key ↔ ∃ x ∈ B.sites, stripClass B K x = a := by
  rw [canonical, List.mem_map]
  constructor
  · rintro ⟨x, hx, eq⟩
    exact ⟨x, ((B.representative_iff K key x).mp hx).1.1, eq⟩
  · rintro ⟨x, hx, rfl⟩
    let idAt := labels B.index (B.allPairs K)
    obtain ⟨r, hr, same, least⟩ := first_of_sorted _ key (fun z => idAt x = idAt z)
      (sorted B.sites key) ⟨x, List.mem_mergeSort.mpr hx, rfl⟩
    refine ⟨r, (B.representative_iff K key r).mpr ?_, ?_⟩
    · refine ⟨⟨List.mem_mergeSort.mp hr, rfl⟩, ?_⟩
      rintro y ⟨hy, eq⟩
      exact (keyLE_iff _ _ _).mp (least y (List.mem_mergeSort.mpr hy) (same.trans eq))
    · funext z
      change (z ∈ B.sites ∧ idAt r = idAt z) = (z ∈ B.sites ∧ idAt x = idAt z)
      rw [same]

theorem canonical_sorted (K : Int) (key : Pair → Pair)
    (inj : ∀ x y, key x = key y → x = y) :
    (B.canonical K key).Pairwise (Survey.before key) := by
  have uniq : (B.sites.mergeSort (keyLE key)).Pairwise (· ≠ ·) :=
    (List.mergeSort_perm _ _).symm.nodup B.sites_nodup
  have strict : (B.sites.mergeSort (keyLE key)).Pairwise
      (fun x y => Survey.lex (key x) (key y)) := by
    apply ((sorted B.sites key).and uniq).imp
    rintro x y ⟨le, ne⟩
    have diff : ¬ ((key x).1 = (key y).1 ∧ (key x).2 = (key y).2) :=
      fun eq => ne (inj x y (Prod.ext eq.1 eq.2))
    rw [keyLE_iff] at le
    unfold Survey.lex at *
    omega
  apply List.pairwise_map.mpr
  have sr : (B.representatives K key).Pairwise (fun x y => Survey.lex (key x) (key y)) :=
    strict.filter _
  apply sr.imp_of_mem
  intro x y hx hy lt
  exact (Survey.before_first ((B.representative_iff _ _ _).mp hx)
    ((B.representative_iff _ _ _).mp hy)).mpr lt

end Bitmap

/-- Exact input masks suffice to build an ordered report. This version
    keeps the raw root numbers. The verdict also permits any injective
    renaming on the referenced roots. Choice attaches proof witnesses to
    semantic ports, outside the finite computation of the lists. -/
noncomputable def canonicalEncoding (h : D.Valid) (edge : D.edge = Radial.Edge D.point K)
    (C : Nat) (bits : ∀ t, Bitmap (fun z => D.point z ∧ D.halo t z))
    (strips : ∀ t f, Bitmap (fun z => D.point z ∧ D.strip t f z))
    (axes : T → F → Pair → Pair) (origin : T → F → Pair)
    (inj : ∀ t f x y, axes t f x = axes t f y → x = y)
    (aligned : ∀ t f u g, D.opposite t f u g → axes t f = axes u g) : Encoding D K C := by
  let key := fun t f => Survey.relative (axes t f) (origin t f)
  let entries := fun t f => (strips t f).canonical K (key t f)
  have distinct : ∀ t f x y, key t f x = key t f y → x = y := by
    intro t f x y eq
    simp only [key, Survey.relative, Prod.mk.injEq] at eq
    apply inj t f
    apply Prod.ext <;> omega
  have indexed : ∀ p : D.Port, ∃ i : Nat, (entries p.tile p.face)[i]? = some p.members := by
    intro p
    apply List.mem_iff_getElem?.mp
    apply ((strips p.tile p.face).canonical_mem _ _ _).mpr
    apply (strip_classes D h edge _ _ _ _).mpr
    exact ⟨p, rfl, rfl, rfl⟩
  exact {
    bits, strips, axes, origin, aligned, entries
    complete := fun t f => (strips t f).canonical_mem K (key t f)
    sorted := fun t f => (strips t f).canonical_sorted K (key t f) (distinct t f)
    slot := fun p => Classical.choose (indexed p)
    position := fun p => Classical.choose_spec (indexed p)
    sample := fun p => Classical.choose (D.port_nonempty p)
    member := fun p => Classical.choose_spec (D.port_nonempty p)
    rename := fun _ n => n
    lossless := fun _ _ _ => id
  }

/-! ## Constructing a local bitmap from its vertex test

Take `base = (i S - C, j S - C)` and `width = S + 2 C + 1` for the
inclusive halo. A clipped face can reuse this square. Coordinates below
zero are allowed, and an out-of-bounds lookup uses a sentinel.
-/

namespace Bitmap

def inBox (base : Pair) (width : Nat) (p : Pair) : Prop :=
  base.1 ≤ p.1 ∧ p.1 < base.1 + width ∧ base.2 ≤ p.2 ∧ p.2 < base.2 + width

instance (base : Pair) (width : Nat) (p : Pair) : Decidable (inBox base width p) := by
  unfold inBox
  infer_instance

def address (base : Pair) (width : Nat) (p : Pair) : Nat :=
  if inBox base width p then width * (p.2 - base.2).toNat + (p.1 - base.1).toNat
  else width * width

def coordinate (base : Pair) (width i : Nat) : Pair :=
  (base.1 + (i % width : Nat), base.2 + (i / width : Nat))

theorem address_inside {base p : Pair} {width : Nat} (h : inBox base width p) :
    address base width p < width * width := by
  rw [address, if_pos h]
  have hy : (p.2 - base.2).toNat + 1 ≤ width := by unfold inBox at h; omega
  have step := Nat.mul_le_mul_left width hy
  rw [Nat.mul_succ] at step
  unfold inBox at h
  omega

theorem decode_inside {base p : Pair} {width : Nat} (h : inBox base width p) :
    coordinate base width (address base width p) = p := by
  rw [address, if_pos h]
  unfold inBox at h
  have hx : (p.1 - base.1).toNat < width := by omega
  obtain ⟨y, x⟩ := unpack (p.2 - base.2).toNat hx
  rw [coordinate, x, y]
  apply Prod.ext <;> simp only <;> omega

theorem encode_inside (base : Pair) {width i : Nat} (hw : 0 < width)
    (hi : i < width * width) : address base width (coordinate base width i) = i := by
  have hx := Nat.mod_lt i hw
  have hy := (Nat.div_lt_iff_lt_mul hw).mpr hi
  have inside : inBox base width (coordinate base width i) := by
    simp only [inBox, coordinate]
    have hx₀ := Int.natCast_nonneg (i % width)
    have hy₀ := Int.natCast_nonneg (i / width)
    omega
  rw [address, if_pos inside]
  have cancel (a : Int) (n : Nat) : (a + n - a).toNat = n := by omega
  simp only [coordinate, cancel]
  exact Nat.div_add_mod i width

def mask (V : Pair → Prop) [DecidablePred V] (base : Pair) (width : Nat) : List Bool :=
  (List.range (width * width)).map fun i => decide (V (coordinate base width i))

theorem mask_lookup (V : Pair → Prop) [DecidablePred V] (base : Pair) (width i : Nat) :
    (mask V base width)[i]? = some true ↔ i < width * width ∧ V (coordinate base width i) := by
  rw [mask, List.getElem?_map]
  by_cases hi : i < width * width
  · simp [hi]
  · rw [List.getElem?_eq_none (by simp; omega)]
    simp [hi]

/-- An exact predicate on a bounded square constructs all input fields of
    a local bitmap, including the inverses for its occupied indices. -/
def ofSquare (V : Pair → Prop) [DecidablePred V] (base : Pair) (width : Nat)
    (hw : 0 < width) (cover : ∀ p, V p → inBox base width p) : Bitmap V where
  bits := mask V base width
  site := address base width
  coord := coordinate base width
  occupied := by
    intro p
    rw [mask_lookup]
    constructor
    · rintro ⟨lt, occupied⟩
      by_cases inside : inBox base width p
      · rwa [decode_inside inside] at occupied
      · rw [address, if_neg inside] at lt
        omega
    · intro hp
      have inside := cover p hp
      rw [decode_inside inside]
      exact ⟨address_inside inside, hp⟩
  decode := fun p hp => decode_inside (cover p hp)
  encode := fun _ hi => encode_inside base hw ((mask_lookup _ _ _ _).mp hi).1

end Bitmap

/-! ## Reading the host graph from the report

The face lists store one label per occupied slot. A node is now a pair
of a tile and a number, with a proof that it occurs in such a list.
Matching slots defines edges. The semantic group behind this encoding
serves only to prove that this is the graph of the contraction theorem.
-/

namespace Encoding
variable {D : Survey Pair T F} (A : Encoding D K C)

/-- The label stored at a face-list position. -/
def row (t : T) (f : F) (k label : Nat) : Prop :=
  ∃ p : D.Port, p.tile = t ∧ p.face = f ∧ A.slot p = k ∧ A.name p = label

theorem row_unique {t : T} {f : F} {k i j : Nat} (hi : A.row t f k i) (hj : A.row t f k j) :
    i = j := by
  obtain ⟨p, rfl, rfl, rfl, rfl⟩ := hi
  obtain ⟨q, ht, hf, hk, rfl⟩ := hj
  have eq : A.address q = A.address p := by simp only [address, ht, hf, hk]
  exact congrArg A.name (A.address_inj eq).symm

theorem row_count (h : D.Valid) (edge : D.edge = Radial.Edge D.point K)
    (t : T) (f : F) (k : Nat) : (∃ i, A.row t f k i) ↔ k < (A.entries t f).length := by
  constructor
  · rintro ⟨_, p, rfl, rfl, rfl, _⟩
    exact (List.getElem?_eq_some_iff.mp (A.position p)).choose
  · intro hk
    obtain ⟨p, rfl, rfl, hp⟩ :=
      ((A.ordered h edge t f).1 _).mp (List.getElem_mem hk)
    refine ⟨A.name p, p, rfl, rfl, ?_, rfl⟩
    obtain ⟨hs, he⟩ := List.getElem?_eq_some_iff.mp (A.position p)
    have eq := he.trans hp
    have order := List.pairwise_iff_getElem.mp (A.sorted p.tile p.face)
    rcases Nat.lt_trichotomy (A.slot p) k with lt | e | gt
    · have bad := order (A.slot p) k hs hk lt
      rw [eq] at bad
      exact False.elim (Survey.before_asymm _ _ _ bad bad)
    · exact e
    · have bad := order k (A.slot p) hk hs gt
      rw [eq] at bad
      exact False.elim (Survey.before_asymm _ _ _ bad bad)

structure Node where
  tile : T
  label : Nat
  occurs : ∃ f k, A.row tile f k label

def node (p : D.Port) : A.Node :=
  ⟨p.tile, A.name p, p.face, A.slot p, p, rfl, rfl, rfl, rfl⟩

def nodeEdge (a b : A.Node) : Prop :=
  ∃ f g k, D.opposite a.tile f b.tile g ∧ A.row a.tile f k a.label ∧ A.row b.tile g k b.label

def nodeRight (right : F → Prop) (a : A.Node) : Prop :=
  ∃ f k, right f ∧ A.row a.tile f k a.label

def nodeMark (I : Pair → Prop) (a : A.Node) : Prop :=
  ∃ p, A.node p = a ∧ A.flag I p

theorem node_ext {a b : A.Node} (tile : a.tile = b.tile) (label : a.label = b.label) :
    a = b := by
  cases a
  cases b
  simp only at tile label
  cases tile
  cases label
  rfl

theorem node_surj (a : A.Node) : ∃ p, A.node p = a := by
  obtain ⟨_, _, p, ht, _, _, hl⟩ := a.occurs
  exact ⟨p, A.node_ext ht hl⟩

noncomputable def host (a : A.Node) : D.Host := D.hostOf (Classical.choose (A.node_surj a))

theorem host_tile (a : A.Node) : (A.host a).tile = a.tile :=
  congrArg Node.tile (Classical.choose_spec (A.node_surj a))

variable (h : D.Valid) (edge : D.edge = Radial.Edge D.point K)
  (bound : K < ((C : Int) + 1) * (C + 1))
include h edge bound

theorem host_eq {p q : D.Port} : D.hostOf p = D.hostOf q ↔ A.node p = A.node q := by
  rw [D.host_eq_iff]
  constructor
  · rintro ⟨tile, same⟩
    exact A.node_ext tile ((A.name_iff h edge bound tile).mpr same)
  · intro eq
    have tile : p.tile = q.tile := congrArg Node.tile eq
    exact ⟨tile, (A.name_iff h edge bound tile).mp (congrArg Node.label eq)⟩

theorem host_node (p : D.Port) : A.host (A.node p) = D.hostOf p :=
  (A.host_eq h edge bound).mpr (Classical.choose_spec (A.node_surj (A.node p)))

theorem host_surj (b : D.Host) : ∃ a, A.host a = b := by
  obtain ⟨p, rfl⟩ := D.host_surj b
  exact ⟨A.node p, A.host_node h edge bound p⟩

theorem host_inj {a b : A.Node} (eq : A.host a = A.host b) : a = b := by
  obtain ⟨p, rfl⟩ := A.node_surj a
  obtain ⟨q, rfl⟩ := A.node_surj b
  rw [A.host_node h edge bound, A.host_node h edge bound] at eq
  exact (A.host_eq h edge bound).mp eq

theorem host_of_iff (p : D.Port) (a : A.Node) : D.hostOf p = A.host a ↔ A.node p = a := by
  rw [← A.host_node h edge bound p]
  exact ⟨A.host_inj h edge bound, congrArg A.host⟩

theorem host_edge (a b : A.Node) : A.nodeEdge a b ↔ D.hostEdge (A.host a) (A.host b) := by
  constructor
  · rintro ⟨f, g, _, opp, ⟨p, pt, pf, rfl, pn⟩, ⟨q, qt, qf, slot, qn⟩⟩
    have facing : D.opposite p.tile p.face q.tile q.face := by rwa [pt, pf, qt, qf]
    exact ⟨p, q, (A.host_of_iff h edge bound p a).mpr (A.node_ext pt pn),
      (A.host_of_iff h edge bound q b).mpr (A.node_ext qt qn),
      (A.slot_iff h edge facing).mpr slot.symm⟩
  · rintro ⟨p, q, hp, hq, bridge⟩
    have pnode := (A.host_of_iff h edge bound p a).mp hp
    have qnode := (A.host_of_iff h edge bound q b).mp hq
    subst a b
    exact ⟨p.face, q.face, A.slot p, bridge.1,
      ⟨p, rfl, rfl, rfl, rfl⟩, ⟨q, rfl, rfl, ((A.slot_iff h edge bridge.1).mp bridge).symm, rfl⟩⟩

theorem host_mark (I : Pair → Prop) (a : A.Node) :
    A.nodeMark I a ↔ D.hostMark I (A.host a) := by
  constructor
  · rintro ⟨p, rfl, flag⟩
    rw [A.host_node h edge bound, D.host_mark]
    rwa [A.flag_eq h edge bound I] at flag
  · intro mark
    obtain ⟨p, rfl⟩ := A.node_surj a
    rw [A.host_node h edge bound, D.host_mark] at mark
    exact ⟨p, rfl, by rwa [A.flag_eq h edge bound I]⟩

theorem host_right (right : F → Prop) (a : A.Node) :
    A.nodeRight right a ↔ D.hostRight right (A.host a) := by
  constructor
  · rintro ⟨_, _, r, p, pt, rfl, _, pn⟩
    exact ⟨p, (A.host_of_iff h edge bound p a).mpr (A.node_ext pt pn), r⟩
  · rintro ⟨p, hp, r⟩
    have pnode := (A.host_of_iff h edge bound p a).mp hp
    subst a
    exact ⟨p.face, A.slot p, r, p, rfl, rfl, rfl, rfl⟩

end Encoding

/-! ## One-based group numbers

Section 3.2.4 marks groups using all their members. Keep a group if
a member is in a strip or a collar. Number the kept groups in order of
first appearance among *all* primes. Since linking chooses the smaller
index, that first appearance is exactly the root's own index.
-/

theorem rank_strict {bits : List Bool} {i j : Nat} (hi : bits[i]? = some true)
    (hj : bits[j]? = some true) (lt : i < j) : rank bits i < rank bits j := by
  apply Nat.lt_of_le_of_ne _ (fun eq => (Nat.ne_of_lt lt) (rank_injective hi hj eq))
  have sub := (List.take_sublist i (bits.take j)).count_le true
  rwa [List.take_take, Nat.min_eq_left (Nat.le_of_lt lt)] at sub

namespace Encoding
variable {D : Survey Pair T F} (A : Encoding D K C)

theorem first_index (bound : K < ((C : Int) + 1) * (C + 1))
    (t : T) (x : Pair) (hx : x ∈ (A.bits t).sites) :
    ∃ z ∈ (A.bits t).sites, rootAt D K C A.bits t x = rootAt D K C A.bits t z ∧
      rootAt D K C A.bits t x = (A.bits t).index z ∧
      ∀ y ∈ (A.bits t).sites, rootAt D K C A.bits t x = rootAt D K C A.bits t y →
        (A.bits t).index z ≤ (A.bits t).index y := by
  have valid := ((A.bits t).sites_mem _).mp hx
  have pass := (A.bits t).scan_pass bound
  have inj := (A.bits t).index_inj
  obtain ⟨z, hz, path, root, least⟩ := least_root pass inj valid
  refine ⟨z, ((A.bits t).sites_mem _).mpr hz, (labels_iff pass inj valid hz).mpr path, root, ?_⟩
  intro y hy same
  have vy := ((A.bits t).sites_mem _).mp hy
  exact least y vy ((labels_iff pass inj valid vy).mp same)

variable (I O : Pair → Prop)

def retained (t : T) (i : Nat) : Prop :=
  ∃ z ∈ (A.bits t).sites, rootAt D K C A.bits t z = i ∧
    (I z ∨ O z ∨ ∃ f, D.strip t f z)

/-- Each index refers to a prime record. A set bit means that the
    record is a root whose group has at least one visible member. -/
noncomputable def rootMask (t : T) : List Bool := by
  classical
  exact (List.range (A.bits t).sites.length).map fun i =>
    (A.bits t).sites.any fun z =>
      decide (rootAt D K C A.bits t z = i ∧ (I z ∨ O z ∨ ∃ f, D.strip t f z))

theorem rootMask_iff (t : T) (i : Nat) :
    (A.rootMask I O t)[i]? = some true ↔ A.retained I O t i := by
  rw [rootMask, List.getElem?_map]
  by_cases hi : i < (A.bits t).sites.length
  · rw [List.getElem?_range hi]
    simp only [Option.map_some, Option.some.injEq, List.any_eq_true, decide_eq_true_eq, retained]
  · rw [List.getElem?_eq_none (by simp; omega)]
    constructor
    · simp
    · rintro ⟨x, site, rfl, _⟩
      have hx := ((A.bits t).sites_mem _).mp site
      have lookup := ((A.bits t).sites_lookup x _).mpr ⟨hx, rfl⟩
      obtain ⟨lt, _⟩ := List.getElem?_eq_some_iff.mp lookup
      exact False.elim (hi (Nat.lt_of_le_of_lt (labels_le _ _ x) lt))

/-- Zero is reserved for omitted groups. -/
noncomputable def dense (t : T) (i : Nat) : Nat :=
  if (A.rootMask I O t)[i]? = some true then rank (A.rootMask I O t) i + 1 else 0

theorem omitted_iff (t : T) (i : Nat) : A.dense I O t i = 0 ↔ ¬ A.retained I O t i := by
  rw [dense, ← A.rootMask_iff I O t i]
  split <;> simp_all

theorem dense_rank {t : T} {i : Nat} (keep : A.retained I O t i) :
    A.dense I O t i = rank (A.rootMask I O t) i + 1 :=
  if_pos ((A.rootMask_iff I O t i).mpr keep)

theorem dense_inj {t : T} {i j : Nat} (hi : A.retained I O t i) (hj : A.retained I O t j)
    (eq : A.dense I O t i = A.dense I O t j) : i = j := by
  rw [A.dense_rank I O hi, A.dense_rank I O hj] at eq
  exact rank_injective ((A.rootMask_iff I O t i).mpr hi)
    ((A.rootMask_iff I O t j).mpr hj) (Nat.succ.inj eq)

theorem dense_order {t : T} {i j : Nat} (hi : A.retained I O t i) (hj : A.retained I O t j)
    (lt : i < j) : A.dense I O t i < A.dense I O t j := by
  rw [A.dense_rank I O hi, A.dense_rank I O hj]
  exact Nat.succ_lt_succ (rank_strict ((A.rootMask_iff I O t i).mpr hi)
    ((A.rootMask_iff I O t j).mpr hj) lt)

/-- The labels assigned to retained groups form the interval from 1 to
    the number of retained roots, including the case of no such groups. -/
theorem dense_range (t : T) (k : Nat) :
    (∃ i, A.retained I O t i ∧ A.dense I O t i = k) ↔
      1 ≤ k ∧ k ≤ (A.rootMask I O t).count true := by
  constructor
  · rintro ⟨i, hi, rfl⟩
    rw [A.dense_rank I O hi]
    exact ⟨by omega, (rank_range _ _).mpr ⟨i, (A.rootMask_iff I O t i).mpr hi, rfl⟩⟩
  · rintro ⟨hk, upper⟩
    obtain ⟨i, bit, index⟩ := (rank_range (A.rootMask I O t) (k - 1)).mp (by omega)
    have keep := (A.rootMask_iff I O t i).mp bit
    refine ⟨i, keep, ?_⟩
    rw [A.dense_rank I O keep, index]
    omega

theorem port_retained (h : D.Valid) (p : D.Port) :
    A.retained I O p.tile (rootAt D K C A.bits p.tile (A.sample p)) := by
  have valid := D.group_valid h (D.group_mem (A.member p))
  exact ⟨A.sample p, ((A.bits p.tile).sites_mem _).mpr valid, rfl,
    .inr (.inr ⟨p.face, (D.member_valid h (A.member p)).2⟩)⟩

/-- Replace any lossless names with the specified one-based numbering. -/
noncomputable def densify (h : D.Valid) : Encoding D K C :=
  { A with
    rename := A.dense I O
    lossless := by
      intro p q tile same
      have hp := A.port_retained I O h p
      rw [tile] at hp same ⊢
      exact A.dense_inj I O hp (A.port_retained I O h q) same }

theorem label_bounds (h : D.Valid) (p : D.Port) :
    1 ≤ (A.densify I O h).name p ∧
    (A.densify I O h).name p ≤ (A.rootMask I O p.tile).count true :=
  (A.dense_range I O p.tile _).mp ⟨_, A.port_retained I O h p, rfl⟩

end Encoding

/-! ## The finite record in Appendix A.4

The layout below is a mathematical byte array. It uses the four count
bytes, a *shared* area for 192 label bytes, two 16-byte masks, an opaque
status byte and 27 reserved bytes. These results concern capacity-valid
records. They do not certify a particular device's writes or status.
-/

namespace Packet

abbrev Byte := Fin 256
abbrev Wire := Fin 256 → Byte

/-- Bits are indexed starting at zero. The first bit is the low bit. -/
def packBits (bits : Nat → Bool) (base : Nat) : Nat → Nat
  | 0 => 0
  | n + 1 => 2 * packBits bits (base + 1) n + (bits base).toNat

theorem pack_lt (bits : Nat → Bool) (base n : Nat) : packBits bits base n < 2 ^ n := by
  induction n generalizing base with
  | zero => simp [packBits]
  | succ n ih =>
    have lt := ih (base + 1)
    rw [packBits, Nat.pow_succ]
    cases bits base <;> simp <;> omega

theorem unpack_bit (bits : Nat → Bool) (base n k : Nat) (hk : k < n) :
    (packBits bits base n).testBit k = bits (base + k) := by
  induction n generalizing base k with
  | zero => omega
  | succ n ih =>
    rw [packBits]
    cases k with
    | zero =>
      rw [Nat.testBit_zero, Nat.mul_add_mod, Nat.add_zero]
      cases bits base <;> rfl
    | succ k =>
      rw [Nat.testBit_succ, Nat.mul_add_div (by decide : 0 < 2),
        Nat.div_eq_of_lt (by cases bits base <;> decide : (bits base).toNat < 2), Nat.add_zero]
      rw [ih (base+1) k (by omega), show base + 1 + k = base + k.succ by omega]

def start (count : Nat → Nat) : Nat → Nat
  | 0 => 0
  | i + 1 => start count i + count i

theorem monotone (count : Nat → Nat) {i n : Nat} (le : i ≤ n) : start count i ≤ start count n := by
  induction le with
  | refl => exact Nat.le_refl _
  | step _ ih => rw [start]; omega

/-- A report before flattening. Face indices 0 through 3 stand for
    bottom, top, left, right. Mask indices run from 0 to 127. -/
structure Fields where
  count : Nat → Nat
  label : Nat → Nat → Nat
  inner : Nat → Bool
  outer : Nat → Bool
  status : Byte

variable (R : Fields)

def Fits : Prop :=
  start R.count 4 ≤ 192 ∧ ∀ f k, f < 4 → k < R.count f → R.label f k < 256

def payload (p : Nat) : Nat → Nat
  | 0 => 0
  | n + 1 =>
    if p < start R.count n then payload p n
    else if p < start R.count (n + 1) then R.label n (p - start R.count n)
    else 0

theorem offset_lt {f k n : Nat} (hf : f < n) (hk : k < R.count f) :
    start R.count f + k < start R.count n := by
  have step := monotone R.count (show f + 1 ≤ n from hf)
  rw [start] at step
  omega

theorem payload_at {f k n : Nat} (hf : f < n) (hk : k < R.count f) :
    payload R (start R.count f + k) n = R.label f k := by
  induction n with
  | zero => omega
  | succ n ih =>
    rw [payload]
    by_cases eq : f = n
    · subst f
      rw [if_neg (by omega), if_pos (offset_lt R hf hk), Nat.add_sub_cancel_left]
    · have lt : f < n := by omega
      rw [if_pos (offset_lt R lt hk)]
      exact ih lt

def field (p : Nat) : Nat :=
  if p < 4 then R.count p
  else if p < 196 then payload R (p - 4) 4
  else if p < 212 then packBits R.inner (8 * (p - 196)) 8
  else if p < 228 then packBits R.outer (8 * (p - 212)) 8
  else if p = 228 then R.status.val
  else 0

def encode : Wire := fun p => ⟨field R p.val % 256, Nat.mod_lt _ (by decide)⟩

def read (w : Wire) (p : Nat) : Nat := if h : p < 256 then (w ⟨p,h⟩).val else 0

theorem at_byte {p : Nat} (hp : p < 256) (h : field R p < 256) :
    read (encode R) p = field R p := by
  rw [read, dif_pos hp]
  exact Nat.mod_eq_of_lt h

theorem count_at (fits : Fits R) {f : Nat} (hf : f < 4) :
    read (encode R) f = R.count f := by
  have le := monotone R.count (show f + 1 ≤ 4 from hf)
  rw [start] at le
  have cap := fits.1
  have eq : field R f = R.count f := if_pos hf
  rw [at_byte R (by omega) (by rw [eq]; omega), eq]

theorem start_at (fits : Fits R) {f : Nat} (hf : f ≤ 4) :
    start (read (encode R)) f = start R.count f := by
  induction f with
  | zero => rfl
  | succ f ih => rw [start, start, ih (by omega), count_at R fits (by omega)]

def entry (w : Wire) (f k label : Nat) : Prop :=
  k < read w f ∧ read w (4 + (start (read w) f + k)) = label

/-- All four lists may refer to the same group numbers. Each list uses
    exactly its own slots in the shared array. -/
theorem entry_iff (fits : Fits R) {f : Nat} (hf : f < 4) (k label : Nat) :
    entry (encode R) f k label ↔ k < R.count f ∧ R.label f k = label := by
  rw [entry, count_at R fits hf, start_at R fits (by omega)]
  by_cases hk : k < R.count f
  · have cap := fits.1
    have lt := offset_lt R hf hk
    have eq : field R (4 + (start R.count f + k)) = R.label f k := by
      rw [field, if_neg (by omega), if_pos (by omega), Nat.add_sub_cancel_left]
      exact payload_at R hf hk
    rw [at_byte R (by omega) (by rw [eq]; exact fits.2 f k hf hk), eq]
  · simp [hk]

def bit (w : Wire) (offset index : Nat) : Bool :=
  (read w (offset + index / 8)).testBit (index % 8)

theorem inner_at {i : Nat} (hi : i < 128) : bit (encode R) 196 i = R.inner i := by
  have eq : field R (196 + i / 8) = packBits R.inner (8 * (i / 8)) 8 := by
    rw [field, if_neg (by omega), if_neg (by omega), if_pos (by omega), Nat.add_sub_cancel_left]
  rw [bit, at_byte R (by omega) (by rw [eq]; exact pack_lt _ _ 8), eq,
    unpack_bit _ _ _ _ (by omega), Nat.div_add_mod]

theorem outer_at {i : Nat} (hi : i < 128) : bit (encode R) 212 i = R.outer i := by
  have eq : field R (212 + i / 8) = packBits R.outer (8 * (i / 8)) 8 := by
    rw [field, if_neg (by omega), if_neg (by omega), if_neg (by omega),
      if_pos (by omega), Nat.add_sub_cancel_left]
  rw [bit, at_byte R (by omega) (by rw [eq]; exact pack_lt _ _ 8), eq,
    unpack_bit _ _ _ _ (by omega), Nat.div_add_mod]

theorem status_at : read (encode R) 228 = R.status.val := at_byte R (by decide) R.status.isLt

theorem padding {k : Nat} (unused : start R.count 4 ≤ k) (inside : k < 192) :
    read (encode R) (4 + k) = 0 := by
  have le := Nat.le_trans (monotone R.count (by decide : 3 ≤ 4)) unused
  have eq : field R (4 + k) = 0 := by
    rw [field, if_neg (by omega), if_pos (by omega), Nat.add_sub_cancel_left]
    change payload R k (3 + 1) = 0
    rw [payload, if_neg (Nat.not_lt.mpr le), if_neg (Nat.not_lt.mpr unused)]
  rw [at_byte R (by omega) (by omega), eq]

theorem reserved {p : Nat} (hp : 229 ≤ p) (lt : p < 256) : read (encode R) p = 0 := by
  have eq : field R p = 0 := by rw [field, if_neg (by omega), if_neg (by omega),
    if_neg (by omega), if_neg (by omega), if_neg (by omega)]
  rw [at_byte R lt (by omega), eq]

end Packet

namespace Encoding
variable {D : Survey Pair T F} (A : Encoding D K C)

noncomputable def value (t : T) (f : F) (k : Nat) : Nat := by
  classical
  exact if h : ∃ n, A.row t f k n then Classical.choose h else 0

theorem value_iff (h : D.Valid) (edge : D.edge = Radial.Edge D.point K)
    (t : T) (f : F) (k n : Nat) :
    k < (A.entries t f).length ∧ A.value t f k = n ↔ A.row t f k n := by
  rw [← A.row_count h edge t f k]
  by_cases found : ∃ n, A.row t f k n
  · rw [value, dif_pos found]
    have row := Classical.choose_spec found
    exact ⟨fun e => e.2 ▸ row, fun hn => ⟨found, A.row_unique row hn⟩⟩
  · exact ⟨fun e => False.elim (found e.1), fun hn => False.elim (found ⟨n, hn⟩)⟩

variable (I O : Pair → Prop)

/-- Group bit `j` is the OR over all matching records for label `j + 1`.
    This also stores the marks of retained groups that have no port. -/
noncomputable def markBit (J : Pair → Prop) (t : T) (j : Nat) : Bool := by
  classical
  exact (A.bits t).sites.any fun x =>
    decide (J x ∧ A.dense I O t (rootAt D K C A.bits t x) = j + 1)

theorem markBit_iff (J : Pair → Prop) (t : T) (j : Nat) :
    A.markBit I O J t j = true ↔
      ∃ x ∈ (A.bits t).sites, J x ∧ A.dense I O t (rootAt D K C A.bits t x) = j + 1 := by
  simp only [markBit, List.any_eq_true, decide_eq_true_eq]

theorem markBit_unused (J : Pair → Prop) (t : T) (j : Nat)
    (unused : (A.rootMask I O t).count true ≤ j) : A.markBit I O J t j = false := by
  apply Bool.eq_false_iff.mpr
  intro bit
  obtain ⟨x, _, _, label⟩ := (A.markBit_iff I O J t j).mp bit
  have keep : A.retained I O t (rootAt D K C A.bits t x) := by
    apply Classical.byContradiction
    intro drop
    have zero := (A.omitted_iff I O t _).mpr drop
    omega
  have hi := ((A.dense_range I O t _).mp ⟨_, keep, label⟩).2
  omega

theorem markBit_port (h : D.Valid) (J : Pair → Prop) (p : D.Port) :
    A.markBit I O J p.tile ((A.densify I O h).name p - 1) = true ↔
      (A.densify I O h).flag J p := by
  have pos := (A.label_bounds I O h p).1
  rw [A.markBit_iff, Nat.sub_add_cancel pos]
  constructor
  · rintro ⟨x, site, marked, label⟩
    have keep : A.retained I O p.tile (rootAt D K C A.bits p.tile x) := by
      apply Classical.byContradiction
      intro drop
      have zero := (A.omitted_iff I O p.tile _).mpr drop
      omega
    exact ⟨x, site, marked, A.dense_inj I O (A.port_retained I O h p) keep label.symm⟩
  · rintro ⟨x, site, marked, same⟩
    exact ⟨x, site, marked, congrArg (A.dense I O p.tile) same.symm⟩

theorem markBit_node (h : D.Valid) (J : Pair → Prop) (a : (A.densify I O h).Node) :
    A.markBit I O J a.tile (a.label - 1) = true ↔ (A.densify I O h).nodeMark J a := by
  constructor
  · intro bit
    obtain ⟨p, rfl⟩ := (A.densify I O h).node_surj a
    exact ⟨p, rfl, (A.markBit_port I O h J p).mp bit⟩
  · rintro ⟨p, rfl, flag⟩
    exact (A.markBit_port I O h J p).mpr flag

variable (h : D.Valid) (face : Nat → F) (status : Packet.Byte) (t : T)

/-- Only indices 0, 1, 2, 3 of the face assignment are read. -/
noncomputable def fields : Packet.Fields where
  count := fun j => (A.entries t (face j)).length
  label := fun j k => (A.densify I O h).value t (face j) k
  inner := A.markBit I O I t
  outer := A.markBit I O O t
  status := status

def capacities : Prop :=
  Packet.start (fun j => (A.entries t (face j)).length) 4 ≤ 192 ∧
    (A.rootMask I O t).count true ≤ 128

theorem fits (edge : D.edge = Radial.Edge D.point K)
    (cap : A.capacities I O face t) : Packet.Fits (A.fields I O h face status t) := by
  refine ⟨cap.1, ?_⟩
  intro j k _ hk
  have row := ((A.densify I O h).value_iff h edge t (face j) k _).mp ⟨hk, rfl⟩
  obtain ⟨p, ht, _, _, name⟩ := row
  have label := (A.label_bounds I O h p).2
  rw [name, ht] at label
  exact Nat.lt_of_le_of_lt (Nat.le_trans label cap.2) (by decide : 128 < 256)

/-- Reading a position using the counts of the preceding faces recovers
    precisely the corresponding one-based label in the host graph. -/
theorem decode_entry (edge : D.edge = Radial.Edge D.point K)
    (cap : A.capacities I O face t) {j : Nat} (hj : j < 4) (k n : Nat) :
    Packet.entry (Packet.encode (A.fields I O h face status t)) j k n ↔
      (A.densify I O h).row t (face j) k n := by
  rw [Packet.entry_iff _ (A.fits I O h face status t edge cap) hj]
  exact (A.densify I O h).value_iff h edge t (face j) k n

/-- Either mark may come from a prime that appears in no strip. -/
theorem decode_marks (a : (A.densify I O h).Node)
    (cap : A.capacities I O face a.tile) :
    let w := Packet.encode (A.fields I O h face status a.tile)
    (Packet.bit w 196 (a.label - 1) = true ↔ (A.densify I O h).nodeMark I a) ∧
    (Packet.bit w 212 (a.label - 1) = true ↔ (A.densify I O h).nodeMark O a) := by
  have i : a.label - 1 < 128 := by
    obtain ⟨p, rfl⟩ := (A.densify I O h).node_surj a
    change (A.densify I O h).name p - 1 < 128
    have le := Nat.le_trans (A.label_bounds I O h p).2 cap.2
    omega
  dsimp only
  rw [Packet.inner_at _ i, Packet.outer_at _ i]
  exact ⟨A.markBit_node I O h I a, A.markBit_node I O h O a⟩

end Encoding

/-! ## Reading accepted records

A failed earlier stage or a capacity violation emits only the overflow
bit. Empty surveys carry the empty bit. Acceptance is a local status
test, separate from the global requirement that the campaign consumed
the correct set of records.
-/

namespace Packet

def overflow : Wire := fun p => if p.val = 228 then 1 else 0

def accepted (w : Wire) : Prop := (read w 228).testBit 0 = false

def empty (w : Wire) : Prop := (read w 228).testBit 1 = true

theorem reject_overflow : ¬ accepted overflow := by unfold accepted; decide +kernel

theorem overflow_zero {p : Nat} (diff : p ≠ 228) : read overflow p = 0 := by
  rw [read]
  split
  · simp [overflow, diff]
  · rfl

/-- The remaining predicates inspect only the supplied bytes and the
    names of the four faces. The caller supplies the neighbour geometry. -/
def slot (face : Nat → F) (w : Wire) (f : F) (k n : Nat) : Prop :=
  ∃ j, j < 4 ∧ face j = f ∧ entry w j k n

def occurs (face : Nat → F) (w : Wire) (n : Nat) : Prop := ∃ f k, slot face w f k n

def touches (face : Nat → F) (w : Wire) (right : F → Prop) (n : Nat) : Prop :=
  ∃ f k, right f ∧ slot face w f k n

def join (opposite : T → F → T → F → Prop) (face : Nat → F)
    (w : T → Wire) (t : T) (n : Nat) (u : T) (m : Nat) : Prop :=
  ∃ f g k, opposite t f u g ∧ slot face (w t) f k n ∧ slot face (w u) g k m

end Packet

namespace Encoding
variable {D : Survey Pair T F} (A : Encoding D K C)
  (I O : Pair → Prop) (h : D.Valid) (face : Nat → F) (prior : T → Prop)

def statusByte (t : T) : Packet.Byte := if (A.bits t).sites.isEmpty then 2 else 0

/-- `prior t` means that there has been no earlier failure for this tile,
    including candidate and prime-record overflows. -/
noncomputable def emit (t : T) : Packet.Wire := by
  classical
  exact if prior t ∧ A.capacities I O face t
    then Packet.encode (A.fields I O h face (A.statusByte t) t)
    else Packet.overflow

theorem accepted_iff (t : T) :
    Packet.accepted (A.emit I O h face prior t) ↔ prior t ∧ A.capacities I O face t := by
  rw [emit]
  split
  · rename_i valid
    refine ⟨fun _ => valid, fun _ => ?_⟩
    rw [Packet.accepted, Packet.status_at]
    change (A.statusByte t).val.testBit 0 = false
    rw [statusByte]
    split <;> rfl
  · rename_i invalid
    exact ⟨fun ok => False.elim (Packet.reject_overflow ok), fun v => False.elim (invalid v)⟩

theorem emit_valid (t : T) (ok : Packet.accepted (A.emit I O h face prior t)) :
    A.emit I O h face prior t = Packet.encode (A.fields I O h face (A.statusByte t) t) := by
  rw [emit, if_pos ((A.accepted_iff I O h face prior t).mp ok)]

theorem emit_failed (t : T) (bad : ¬ Packet.accepted (A.emit I O h face prior t)) :
    A.emit I O h face prior t = Packet.overflow := by
  rw [emit, if_neg (fun valid => bad ((A.accepted_iff I O h face prior t).mpr valid))]

theorem emit_empty (t : T) (ok : Packet.accepted (A.emit I O h face prior t)) :
    Packet.empty (A.emit I O h face prior t) ↔ (A.bits t).sites = [] := by
  rw [Packet.empty, A.emit_valid I O h face prior t ok, Packet.status_at]
  change (A.statusByte t).val.testBit 1 = true ↔ _
  rw [statusByte]
  cases (A.bits t).sites with
  | nil => decide +kernel
  | cons _ _ => simp [Nat.testBit_add_one]

theorem skip_empty (t : T) (ok : Packet.accepted (A.emit I O h face prior t))
    (empty : Packet.empty (A.emit I O h face prior t)) :
    ∀ a : (A.densify I O h).Node, a.tile ≠ t := by
  have nil := (A.emit_empty I O h face prior t ok).mp empty
  intro a eq
  obtain ⟨p, rfl⟩ := (A.densify I O h).node_surj a
  change p.tile = t at eq
  have site := ((A.bits p.tile).sites_mem _).mpr (D.group_valid h (D.group_mem (A.member p)))
  rw [eq, nil] at site
  exact List.not_mem_nil site

variable (edge : D.edge = Radial.Edge D.point K)
  (allFaces : ∀ f, ∃ j : Nat, j < 4 ∧ face j = f)
  (ok : ∀ t, Packet.accepted (A.emit I O h face prior t))

section
/-- These local forms only require acceptance of the queried records.
    They also apply inside a proper prefix of the scheduled columns. -/
theorem emit_marks_at (a : (A.densify I O h).Node)
    (ha : Packet.accepted (A.emit I O h face prior a.tile)) :
    (Packet.bit (A.emit I O h face prior a.tile) 196 (a.label - 1) = true ↔
      (A.densify I O h).nodeMark I a) ∧
    (Packet.bit (A.emit I O h face prior a.tile) 212 (a.label - 1) = true ↔
      (A.densify I O h).nodeMark O a) := by
  rw [A.emit_valid I O h face prior a.tile ha]
  exact A.decode_marks I O h face (A.statusByte a.tile) a
    (((A.accepted_iff I O h face prior a.tile).mp ha).2)

include edge allFaces

theorem emit_slot_at (t : T) (ht : Packet.accepted (A.emit I O h face prior t))
    (f : F) (k n : Nat) :
    Packet.slot face (A.emit I O h face prior t) f k n ↔
      (A.densify I O h).row t f k n := by
  have cap := ((A.accepted_iff I O h face prior t).mp ht).2
  rw [A.emit_valid I O h face prior t ht]
  constructor
  · rintro ⟨j, hj, rfl, entry⟩
    exact (A.decode_entry I O h face _ t edge cap hj k n).mp entry
  · intro row
    obtain ⟨j, hj, rfl⟩ := allFaces f
    exact ⟨j, hj, rfl, (A.decode_entry I O h face _ t edge cap hj k n).mpr row⟩

theorem emit_node_at (t : T) (ht : Packet.accepted (A.emit I O h face prior t)) (n : Nat) :
    Packet.occurs face (A.emit I O h face prior t) n ↔
      ∃ a : (A.densify I O h).Node, a.tile = t ∧ a.label = n := by
  simp only [Packet.occurs, A.emit_slot_at I O h face prior edge allFaces t ht]
  exact ⟨fun occurs => ⟨⟨t, n, occurs⟩, rfl, rfl⟩, by rintro ⟨a, rfl, rfl⟩; exact a.occurs⟩

theorem emit_edge_at (a b : (A.densify I O h).Node)
    (ha : Packet.accepted (A.emit I O h face prior a.tile))
    (hb : Packet.accepted (A.emit I O h face prior b.tile)) :
    Packet.join D.opposite face (A.emit I O h face prior) a.tile a.label b.tile b.label ↔
      (A.densify I O h).nodeEdge a b := by
  simp only [Packet.join, A.emit_slot_at I O h face prior edge allFaces a.tile ha,
    A.emit_slot_at I O h face prior edge allFaces b.tile hb, nodeEdge]

theorem emit_right_at (right : F → Prop) (a : (A.densify I O h).Node)
    (ha : Packet.accepted (A.emit I O h face prior a.tile)) :
    Packet.touches face (A.emit I O h face prior a.tile) right a.label ↔
      (A.densify I O h).nodeRight right a := by
  simp only [Packet.touches, A.emit_slot_at I O h face prior edge allFaces a.tile ha, nodeRight]

end

include ok in
theorem emit_marks (a : (A.densify I O h).Node) :
    (Packet.bit (A.emit I O h face prior a.tile) 196 (a.label - 1) = true ↔
      (A.densify I O h).nodeMark I a) ∧
    (Packet.bit (A.emit I O h face prior a.tile) 212 (a.label - 1) = true ↔
      (A.densify I O h).nodeMark O a) :=
  A.emit_marks_at I O h face prior a (ok a.tile)

include edge allFaces ok

theorem emit_slot (t : T) (f : F) (k n : Nat) :
    Packet.slot face (A.emit I O h face prior t) f k n ↔
      (A.densify I O h).row t f k n :=
  A.emit_slot_at I O h face prior edge allFaces t (ok t) f k n

theorem emit_node (t : T) (n : Nat) :
    Packet.occurs face (A.emit I O h face prior t) n ↔
      ∃ a : (A.densify I O h).Node, a.tile = t ∧ a.label = n :=
  A.emit_node_at I O h face prior edge allFaces t (ok t) n

theorem emit_edge (a b : (A.densify I O h).Node) :
    Packet.join D.opposite face (A.emit I O h face prior) a.tile a.label b.tile b.label ↔
      (A.densify I O h).nodeEdge a b :=
  A.emit_edge_at I O h face prior edge allFaces a b (ok a.tile) (ok b.tile)

theorem emit_right (right : F → Prop) (a : (A.densify I O h).Node) :
    Packet.touches face (A.emit I O h face prior a.tile) right a.label ↔
      (A.densify I O h).nodeRight right a :=
  A.emit_right_at I O h face prior edge allFaces right a (ok a.tile)

end Encoding

/-! ## Refinement by a decreasing parent forest

The argument above merged the labels of whole classes. A single parent
change implements exactly that operation. The target of a successful
link need not still be a root. It can have moved down since the earlier
lookup. The source, checked by compare-and-swap, must still be a root.

The statements below are for completed operations on mathematical
arrays. They do not model a particular memory system or assert that
concurrent kernel invocations meet the read and write assumptions.
-/

namespace Parents

structure Forest where
  parent : Nat → Nat
  root : Nat → Nat
  decreasing : ∀ i, parent i ≤ i
  stable : ∀ i, root (parent i) = root i
  terminal : ∀ i, parent i = i → root i = i

def singletons : Forest where
  parent := id
  root := id
  decreasing := fun _ => Nat.le_refl _
  stable := fun _ => rfl
  terminal := fun _ _ => rfl

def follow (parent : Nat → Nat) : Nat → Nat → Nat
  | 0, i => i
  | n + 1, i => if parent i = i then i else follow parent n (parent i)

namespace Forest
variable (S : Forest)

/-- At most `i` descents from index `i` reach a terminal entry, and it is
    exactly the represented root. The bound uses no tree-height estimate. -/
theorem find (n i : Nat) (enough : i ≤ n) :
    follow S.parent n i = S.root i ∧ S.parent (S.root i) = S.root i ∧ S.root i ≤ i := by
  have dec := S.decreasing i
  induction n generalizing i with
  | zero =>
    have stop : S.parent i = i := by omega
    rw [S.terminal i stop]
    exact ⟨rfl, stop, Nat.le_refl _⟩
  | succ n ih =>
    rw [follow]
    split
    · rename_i stop
      rw [S.terminal i stop]
      exact ⟨rfl, stop, Nat.le_refl _⟩
    · have lt : S.parent i ≤ n := by omega
      have found := ih (S.parent i) lt (S.decreasing _)
      rw [S.stable] at found
      exact ⟨found.1, found.2.1, Nat.le_trans found.2.2 dec⟩

theorem root_le (i : Nat) : S.root i ≤ i := (S.find i i (Nat.le_refl _)).2.2

theorem fixed (i : Nat) : S.parent (S.root i) = S.root i := (S.find i i (Nat.le_refl _)).2.1

theorem idempotent (i : Nat) : S.root (S.root i) = S.root i :=
  S.terminal _ (S.fixed i)

/-- Compression can update any subset of records without changing a
    single component or representative. -/
def compress (write : Nat → Bool) : Forest where
  parent := fun i => if write i then S.root i else S.parent i
  root := S.root
  decreasing := by intro i; split; exact S.root_le i; exact S.decreasing i
  stable := by intro i; split; exact S.idempotent i; exact S.stable i
  terminal := by
    intro i
    split
    · exact id
    · exact S.terminal i

/-- A successful conditional link changes exactly one parent. -/
def link (hi lo : Nat) (lt : lo < hi) (live : S.parent hi = hi) : Forest where
  parent := fun i => if i = hi then lo else S.parent i
  root := fun i => if S.root i = hi then S.root lo else S.root i
  decreasing := by
    intro i
    split
    · omega
    · exact S.decreasing i
  stable := by
    intro i
    by_cases target : i = hi
    · subst i
      simp [S.terminal hi live]
    · rw [if_neg target, S.stable]
  terminal := by
    intro i endp
    by_cases target : i = hi
    · subst i
      simp at endp
      omega
    · rw [if_neg target] at endp
      rw [S.terminal i endp, if_neg target]

theorem link_decreases (hi lo : Nat) (lt : lo < hi) (live : S.parent hi = hi) (i : Nat) :
    (S.link hi lo lt live).parent i ≤ S.parent i := by
  simp only [link]
  split
  · rename_i eq
    rw [eq, live]
    exact Nat.le_of_lt lt
  · exact Nat.le_refl _

theorem link_preserves (hi lo : Nat) (lt : lo < hi) (live : S.parent hi = hi)
    {x y : Nat} (same : S.root x = S.root y) :
    (S.link hi lo lt live).root x = (S.link hi lo lt live).root y := by
  simp only [link, same]

/-- Each endpoint is still in the class of its observed representative.
    The lower representative may now be internal to that class. -/
theorem link_merge (hi lo : Nat) (lt : lo < hi) (live : S.parent hi = hi)
    (x y : Nat) (ends : (S.root x = hi ∧ S.root y = S.root lo) ∨
      (S.root y = hi ∧ S.root x = S.root lo)) (i : Nat) :
    (S.link hi lo lt live).root i = merge S.root (x,y) i := by
  have lower := S.root_le lo
  simp only [link, merge]
  split <;> split <;> omega

/-- Completed unions, disregarding unsuccessful retries. A failed
    compare-and-swap performs no write and completes no edge. -/
inductive Commit (x y : Nat) : Forest → Prop
  | already (eq : S.root x = S.root y) : Commit x y S
  | write (hi lo : Nat) (lt : lo < hi) (live : S.parent hi = hi)
      (ends : (S.root x = hi ∧ S.root y = S.root lo) ∨ (S.root y = hi ∧ S.root x = S.root lo)) :
      Commit x y (S.link hi lo lt live)

theorem commit_merge {x y : Nat} {U : Forest} (done : S.Commit x y U) (i : Nat) :
    U.root i = merge S.root (x, y) i := by
  cases done with
  | already eq => simp only [merge]; split <;> omega
  | write hi lo lt live ends => exact S.link_merge hi lo lt live x y ends i

theorem can_commit (x y : Nat) : ∃ U, S.Commit x y U := by
  rcases Nat.lt_trichotomy (S.root x) (S.root y) with lt | eq | gt
  · exact ⟨_, .write _ _ lt (S.fixed y) (.inr ⟨rfl, (S.idempotent x).symm⟩)⟩
  · exact ⟨_, .already eq⟩
  · exact ⟨_, .write _ _ gt (S.fixed x) (.inl ⟨rfl, (S.idempotent y).symm⟩)⟩

end Forest

/-- A history lists edges in completion order. Optional compression
    steps consume no edges and can appear between any two commits. -/
inductive Trace (index : α → Nat) : Forest → List (α × α) → Forest → Prop
  | done (S : Forest) : Trace index S [] S
  | compress {S U : Forest} {es : List (α × α)} (write : Nat → Bool)
      (tail : Trace index (S.compress write) es U) : Trace index S es U
  | step {S M U : Forest} {es : List (α × α)} {x y : α}
      (op : S.Commit (index x) (index y) M) (tail : Trace index M es U) :
      Trace index S ((x, y) :: es) U

variable {index : α → Nat} {S U : Forest} {es : List (α × α)}

/-- A serial execution exists for every requested ordering. -/
theorem executable (index : α → Nat) (S : Forest) (es : List (α × α)) :
    ∃ U, Trace index S es U := by
  induction es generalizing S with
  | nil => exact ⟨S, .done S⟩
  | cons ab tail ih =>
    obtain ⟨M, op⟩ := S.can_commit (index ab.1) (index ab.2)
    obtain ⟨U, tr⟩ := ih M
    exact ⟨U, .step op tr⟩

theorem Trace.preserves (tr : Trace index S es U) {i j : Nat}
    (eq : S.root i = S.root j) : U.root i = U.root j := by
  induction tr with
  | done => exact eq
  | compress _ _ ih => exact ih eq
  | step op _ ih =>
    apply ih
    rw [Forest.commit_merge _ op, Forest.commit_merge _ op]
    exact (merge_iff _ _ _ _).mpr (.inl eq)

theorem Trace.nonincreasing (tr : Trace index S es U) (i : Nat) : U.parent i ≤ S.parent i := by
  induction tr with
  | done => exact Nat.le_refl _
  | @compress S _ _ write _ ih =>
    apply Nat.le_trans ih
    simp only [Forest.compress]
    split
    · rw [← S.stable i]
      exact S.root_le _
    · exact Nat.le_refl _
  | @step S _ _ _ _ _ op _ ih =>
    apply Nat.le_trans ih
    cases op with
    | already => exact Nat.le_refl _
    | write hi lo lt live _ => exact S.link_decreases hi lo lt live i

/-- Once a lookup has read a non-self parent, a later conditional
    write requiring this entry still to be a root cannot succeed. -/
theorem Trace.no_return (tr : Trace index S es U) (i : Nat) (changed : S.parent i ≠ i) :
    U.parent i ≠ i := by
  have dec := S.decreasing i
  have now := tr.nonincreasing i
  omega

/-- A lookup may follow pointers read at different times. Every observed
    pointer comes from a state with a history leading to the current one. -/
inductive Seen (index : α → Nat) (U : Forest) (start : Nat) : Nat → Prop
  | beginAt : Seen index U start start
  | read {S : Forest} {es : List (α × α)} {i : Nat} (seen : Seen index U start i)
      (since : Trace index S es U) : Seen index U start (S.parent i)

theorem Seen.same {i j : Nat} (seen : Seen index U i j) : U.root i = U.root j := by
  induction seen with
  | beginAt => rfl
  | @read S _ i _ tr ih => exact ih.trans (tr.preserves (S.stable i)).symm

/-- Even a stale target is safe when the larger observed representative
    passes its conditional write. -/
theorem commit_observed {x y hi lo : Nat} (left : Seen index U x hi)
    (right : Seen index U y lo) (lt : lo < hi) (live : U.parent hi = hi) :
    U.Commit x y (U.link hi lo lt live) :=
  .write hi lo lt live (.inl ⟨left.same.trans (U.terminal hi live), right.same⟩)

theorem coincident {x y i : Nat} (left : Seen index U x i) (right : Seen index U y i) :
    U.Commit x y U :=
  .already (left.same.trans right.same.symm)

/-- The parent implementation refines the whole-class merge used in
    the component proof. This works for arbitrary indices and edge order. -/
theorem Trace.computed (tr : Trace index S es U) (x : α) :
    U.root (index x) = labels (S.root ∘ index) es x := by
  induction tr with
  | done => rfl
  | compress _ _ ih => exact ih
  | @step S M _ es a b op _ ih =>
    have update : M.root ∘ index = merge (S.root ∘ index) (a,b) := by
      funext z
      exact S.commit_merge op (index z)
    rw [update] at ih
    exact ih

theorem Trace.compressed (tr : Trace index singletons es U) (x : α) :
    (U.compress (fun _ => true)).parent (index x) = labels index es x :=
  tr.computed x

/-- A completed parent computation agrees record by record with any
    reference pass through the same graph, in particular the implicit
    halo scan or the independent strip scan. -/
theorem Trace.reference (tr : Trace index singletons es U) (pass : Pass v e es)
    (reference : Pass v e pairs) (unique : ∀ a b, v a → v b → index a = index b → a = b)
    (hx : v x) : (U.compress (fun _ => true)).parent (index x) = labels index pairs x :=
  (tr.compressed x).trans (labels_independent pass reference unique hx)

theorem Trace.partition (tr : Trace index singletons es U) (pass : Pass v e es)
    (unique : ∀ a b, v a → v b → index a = index b → a = b)
    (hx : v x) (hy : v y) :
    (U.compress (fun _ => true)).parent (index x) =
      (U.compress (fun _ => true)).parent (index y) ↔ Reach e x y := by
  rw [tr.compressed, tr.compressed]
  exact labels_iff pass unique hx hy

end Parents

end TileOp.Local
