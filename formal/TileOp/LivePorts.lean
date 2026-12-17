import TileOp.LiveBound

/-!
# Counting right-face entries before contraction

Two ports can refer to the same group. Two groups can be connected by
the part of the graph already scanned. Here we charge for every slot
on the right face of every job in one column, before either reduction.

Pick one prime per port. In a square of side d+1 lattice sites, all the
chosen primes from one row lie in one strip component. The same square
can meet several rows, so retain the row modulo two or three as well.
The result is a count for the mathematical reports with no byte limit.
-/

namespace TileOp.Annulus

open Grid Radial

/-! ## The sum over the actual right face lists -/

private theorem distinct_at {α : Type} {n : Nat} (f : Fin n → α)
    (inject : ∀ i j, f i = f j → i = j) : (List.ofFn f).Nodup := by
  rw [List.Nodup, List.pairwise_iff_getElem]
  intro i j hi hj lt eq
  rw [List.getElem_ofFn, List.getElem_ofFn] at eq
  exact Nat.ne_of_lt lt (congrArg Fin.val (inject _ _ eq))

variable (a : Annulus)

private def jobAt (i : Nat) (j : Fin (height a.r a.R a.S i)) : a.Tile :=
  ⟨i, rowStart a.r a.R a.S i + j.val,
    (active_slice a.radii a.side).mpr ⟨Nat.le_add_right _ _, Nat.add_lt_add_left j.isLt _⟩⟩

/-- Every active row, including a job touching only a closed edge. -/
def columnJobs (i : Nat) : List a.Tile := List.ofFn (a.jobAt i)

theorem columnJobs_nodup (i : Nat) : (a.columnJobs i).Nodup := by
  apply distinct_at
  intro j k equal
  exact Fin.ext (Nat.add_left_cancel (congrArg Grid.Job.row equal))

theorem columnJobs_mem (i : Nat) (t : a.Tile) : t ∈ a.columnJobs i ↔ t.col = i := by
  rw [columnJobs, List.mem_ofFn]
  constructor
  · rintro ⟨j, rfl⟩
    rfl
  intro col
  have active := t.active
  rw [col] at active
  obtain ⟨lo, hi⟩ := (active_slice a.radii a.side).mp active
  let j : Fin (height a.r a.R a.S i) := ⟨t.row - rowStart a.r a.R a.S i, by omega⟩
  exact ⟨j, Job.ext col.symm (Nat.add_sub_of_le lo)⟩

/-- This is the total number of right slots. Repeated group names
    occupy separate slots and contribute separately. -/
def rightEntries (A : a.Reports) (i : Nat) : Nat :=
  ((a.columnJobs i).map fun t => (A.entries t .right).length).sum

variable {a} (A : a.Reports)

private theorem face_list (t : a.Tile) :
    ∃ ps : List a.graph.Port, ps.length = (A.entries t .right).length ∧
      ps.Nodup ∧ ∀ p, p ∈ ps ↔ p.tile = t ∧ p.face = .right := by
  let N := (A.entries t .right).length
  have get (j : Fin N) :
      ∃ p : a.graph.Port, p.tile = t ∧ p.face = .right ∧ A.slot p = j.val := by
    obtain ⟨_, p, tile, face, slot, _⟩ :=
      (A.row_count a.valid rfl t .right j.val).mpr j.isLt
    exact ⟨p, tile, face, slot⟩
  let port := fun j => Classical.choose (get j)
  have value (j : Fin N) :
      (port j).tile = t ∧ (port j).face = .right ∧ A.slot (port j) = j.val :=
    Classical.choose_spec (get j)
  refine ⟨List.ofFn port, List.length_ofFn, distinct_at port ?_, ?_⟩
  · intro j k eq
    exact Fin.ext ((value j).2.2.symm.trans ((congrArg A.slot eq).trans (value k).2.2))
  · intro p
    rw [List.mem_ofFn]
    constructor
    · rintro ⟨j, rfl⟩
      exact ⟨(value j).1, (value j).2.1⟩
    rintro ⟨tile, face⟩
    have pos := A.position p
    rw [tile, face] at pos
    let j : Fin N := ⟨A.slot p, (List.getElem?_eq_some_iff.mp pos).choose⟩
    refine ⟨j, A.address_inj ?_⟩
    simp only [Local.Encoding.address, tile, face, (value j).1, (value j).2.1, (value j).2.2]
    rfl

private theorem join_lists {ts : List a.Tile} (unique : ts.Nodup) :
    ∃ ps : List a.graph.Port,
      ps.length = (ts.map fun t => (A.entries t .right).length).sum ∧
      ps.Nodup ∧ ∀ p, p ∈ ps ↔ p.tile ∈ ts ∧ p.face = .right := by
  induction ts with
  | nil => exact ⟨[], rfl, List.nodup_nil, by simp⟩
  | cons t ts ih =>
    obtain ⟨fresh, tail⟩ := List.nodup_cons.mp unique
    obtain ⟨ps, n, first, row⟩ := face_list A t
    obtain ⟨qs, m, later, rest⟩ := ih tail
    refine ⟨ps ++ qs, ?_, List.nodup_append.mpr ⟨first, later, ?_⟩, ?_⟩
    · rw [List.length_append, n, m, List.map_cons, List.sum_cons]
    · intro p hp q hq eq
      subst q
      have tile := ((row p).mp hp).1
      exact fresh (tile ▸ ((rest p).mp hq).1)
    · intro p
      rw [List.mem_append, row, rest, List.mem_cons]
      grind

/-- The entries enumerate exactly the tile-qualified right ports.
    No spacing beyond the ordinary annulus contract is used here. -/
theorem rightEntries_list (i : Nat) :
    ∃ ps : List a.graph.Port, ps.length = a.rightEntries A i ∧
      ps.Nodup ∧ ∀ p, p ∈ ps ↔ p.tile.col = i ∧ p.face = .right := by
  obtain ⟨ps, count, unique, all⟩ := join_lists A (a.columnJobs_nodup i)
  exact ⟨ps, count, unique, fun p => by rw [all, a.columnJobs_mem]⟩

/-! ## Counting boxes using integers -/

/-- The largest integer d for which 2d² ≤ K. -/
def squareStep (a : Annulus) : Nat := floorRoot (a.K.toNat / 2)

/-- The square specialization of the frontier box count. -/
def rightBoxes (a : Annulus) : Nat := liveBound (a.R - a.r) a.C a.squareStep a.squareStep

theorem squareStep_spec (a : Annulus) :
    2 * (a.squareStep * a.squareStep) ≤ a.K.toNat ∧
      a.K.toNat < 2 * ((a.squareStep + 1) * (a.squareStep + 1)) := by
  obtain ⟨lo, hi⟩ := floorRoot_spec (a.K.toNat / 2)
  unfold squareStep
  omega

theorem squareStep_le (a : Annulus) : a.squareStep ≤ a.C :=
  le_floorRoot.mpr (by have := a.squareStep_spec.1; omega)

private theorem square_jump (a : Annulus) : 2 * (a.squareStep : Int) ^ 2 ≤ a.K := by
  have step := Int.ofNat_le.mpr a.squareStep_spec.1
  rw [Int.toNat_of_nonneg a.jump, Int.natCast_mul, Int.natCast_mul] at step
  simpa only [Int.pow_succ, Int.pow_zero, Int.one_mul] using step

/-- At most three blocks of d+1 sites span all 2C+1 abscissae.
    This strict inequality also covers K = 0. -/
theorem squareStep_three (a : Annulus) : 2 * a.C < 3 * (a.squareStep + 1) := by
  apply Nat.lt_of_not_ge
  intro many
  have h := Nat.mul_self_le_mul_self many
  have scale (k x : Nat) : k * x * (k * x) = (k * k) * (x * x) := by ac_rfl
  rw [scale 3, scale 2] at h
  have first : a.C * a.C ≤ a.K.toNat := (floorRoot_spec _).1
  have second := a.squareStep_spec.2
  omega

/-- Ordinary quotient rounded upwards for a positive divisor. -/
def ceilQuot (n k : Nat) : Nat := n / k + if n % k = 0 then 0 else 1

theorem square_rows (L d : Nat) :
    (L + d) / (d + 1) = ceilQuot L (d + 1) := by
  have eq := Nat.div_add_mod L (d + 1)
  rw [Nat.mul_comm] at eq
  have low := Nat.mod_lt L (show 0 < d + 1 by omega)
  unfold ceilQuot
  by_cases exact : L % (d + 1) = 0
  · rw [if_pos exact]
    change (L + d) / (d + 1) = L / (d + 1)
    apply Nat.div_eq_of_lt_le
    · omega
    · rw [Nat.succ_mul]; omega
  · rw [if_neg exact]
    apply Nat.div_eq_of_lt_le
    · rw [Nat.succ_mul]; omega
    · rw [Nat.succ_mul, Nat.succ_mul]; omega

/-- The horizontal factor counts sites. The vertical factor starts
    with one level even when the first and last heights coincide. -/
theorem rightBoxes_eq (a : Annulus) :
    a.rightBoxes = ceilQuot (2 * a.C + 1) (a.squareStep + 1) *
      (1 + ceilQuot (rise (a.R - a.r)) (a.squareStep + 1)) := by
  rw [rightBoxes, liveBound, ← square_rows, ← square_rows, Nat.add_assoc,
    Nat.add_comm 1 a.squareStep, Nat.add_div_right _ (by omega), Nat.add_comm 1]

/-- For K > 0 this is ⌈2W / √K⌉. The comparison below avoids any
    floating-point operations. -/
def scaledWidth (W K : Nat) : Nat := ceilRoot ((4 * (W * W) + K - 1) / K)

theorem scaledWidth_le {K W q : Nat} (positive : 0 < K) :
    scaledWidth W K ≤ q ↔ 4 * (W * W) ≤ q * q * K := by
  rw [scaledWidth, ceilRoot_le, Nat.div_le_iff_le_mul positive]
  omega

/-- The dependence on the inner radius disappears. The argument uses
    2L² ≤ 4W² ≤ q²K < 2q²(d+1)² for positive q. -/
theorem rightBoxes_scaled (a : Annulus) (positive : 0 < a.K) :
    a.rightBoxes ≤ 3 * (1 + scaledWidth (a.R - a.r) a.K.toNat) := by
  let W := a.R - a.r
  let q := scaledWidth W a.K.toNat
  let d := a.squareStep
  have horizontal : 2 * a.C / (d + 1) + 1 ≤ 3 :=
    (Nat.div_lt_iff_lt_mul (by omega : 0 < d + 1)).mpr a.squareStep_three
  have fit : rise W ≤ q * (d + 1) := by
    apply le_of_square_le
    have low : rise W * rise W ≤ 2 * W * W := (floorRoot_spec _).1
    rw [Nat.mul_assoc] at low
    have mid : 4 * (W * W) ≤ q * q * a.K.toNat :=
      (scaledWidth_le (by omega : 0 < a.K.toNat)).mp (Nat.le_refl _)
    have high : q * q * a.K.toNat ≤ q * q * (2 * ((d + 1) * (d + 1))) :=
      Nat.mul_le_mul_left _ (Nat.le_of_lt a.squareStep_spec.2)
    rw [show q * q * (2 * ((d + 1) * (d + 1))) = 2 * (q * (d + 1) * (q * (d + 1)))
      by ac_rfl] at high
    omega
  have vertical : (rise W + d) / (d + 1) ≤ q := by
    rw [Nat.div_le_iff_le_mul (by omega : 0 < d + 1)]
    omega
  rw [Nat.add_comm 1]
  exact Nat.mul_le_mul horizontal (Nat.succ_le_succ vertical)

/-! ## A coordinate for each square -/

private theorem code_lt {i j m n : Nat} (x : i < m) (y : j < n) :
    i + m * j < m * n := by
  apply Nat.lt_of_lt_of_le (Nat.add_lt_add_right x _)
  rw [Nat.add_comm, ← Nat.mul_succ]
  exact Nat.mul_le_mul_left _ y

private theorem code_eq {i j k l m : Nat} (x : i < m) (y : k < m)
    (equal : i + m * j = k + m * l) : i = k ∧ j = l := by
  have pos : 0 < m := Nat.lt_of_le_of_lt (Nat.zero_le _) x
  have low := congrArg (fun z => z % m) equal
  have high := congrArg (fun z => z / m) equal
  simp only [Nat.add_mul_mod_self_left, Nat.mod_eq_of_lt x, Nat.mod_eq_of_lt y] at low
  simp only [Nat.add_mul_div_left _ _ pos, Nat.div_eq_of_lt x, Nat.div_eq_of_lt y,
    Nat.zero_add] at high
  exact ⟨low, high⟩

/-- Anchor each block at the top of the section through its left
    edge. The annulus slopes by at most one unit per horizontal step
    in the octant. The diagonal and the last partial block are included. -/
private theorem headroom {r R b x y d : Nat} (hr : r < R)
    (point : InOctant r R x y) (lo : b ≤ x) (hi : x ≤ b + d) :
    y ≤ upper R b ∧ upper R b ≤ y + d + rise (R - r) := by
  have earlier := Nat.mul_self_le_mul_self lo
  have diag := point.diagonal
  have atTop := (section_interval (a := b) hr (by omega)).high
  have outer := point.2.2
  exact ⟨le_floorRoot.mpr (by omega), slab_span hr point atTop ⟨hi, by omega⟩⟩

private theorem boxes {r R : Nat} (hr : r < R) (C d seam : Nat) :
    ∃ code : Nat → Nat → Nat,
      (∀ x y, InOctant r R x y → Near C seam x →
        code x y < liveBound (R - r) C d d) ∧
      ∀ x y u v, InOctant r R x y → Near C seam x →
        InOctant r R u v → Near C seam u → code x y = code u v →
        Near d x u ∧ Near d y v := by
  let cols := 2 * C / (d + 1) + 1
  let rows := (rise (R - r) + d) / (d + 1) + 1
  let left := seam - C
  let band := fun x => (x - left) / (d + 1)
  let base := fun j => left + (d + 1) * j
  let peak := fun j => upper R (base j)
  let level := fun x y => (peak (band x) - y) / (d + 1)
  have pos : 0 < d + 1 := by omega
  have horizontal (x : Nat) (hx : Near C seam x) :
      band x < cols ∧ base (band x) ≤ x ∧ x ≤ base (band x) + d := by
    unfold Near at hx
    have lo : left ≤ x := by unfold left; omega
    have hi : x - left ≤ 2 * C := by unfold left; omega
    refine ⟨Nat.lt_succ_of_le (Nat.div_le_div_right hi), ?_⟩
    have := Nat.div_add_mod (x - left) (d + 1)
    have := Nat.mod_lt (x - left) pos
    unfold band base
    omega
  have vertical (x y : Nat) (point : InOctant r R x y) (hx : Near C seam x) :
      level x y < rows ∧ y + (d + 1) * level x y ≤ peak (band x) ∧
        peak (band x) ≤ y + (d + 1) * level x y + d := by
    obtain ⟨_, lo, hi⟩ := horizontal x hx
    have room : y ≤ peak (band x) ∧ peak (band x) ≤ y + d + rise (R - r) :=
      headroom hr point lo hi
    have size : peak (band x) - y ≤ rise (R - r) + d := by omega
    refine ⟨Nat.lt_succ_of_le (Nat.div_le_div_right size), ?_⟩
    have := Nat.div_add_mod (peak (band x) - y) (d + 1)
    have := Nat.mod_lt (peak (band x) - y) pos
    unfold level
    omega
  refine ⟨fun x y => band x + cols * level x y, ?_, ?_⟩
  · exact fun x y p hx => code_lt (horizontal x hx).1 (vertical x y p hx).1
  · intro x y u v p hx q hu same
    have a := horizontal x hx
    have b := horizontal u hu
    have c := vertical x y p hx
    have e := vertical u v q hu
    obtain ⟨first, second⟩ := code_eq a.1 b.1 same
    rw [first] at a
    rw [first, second] at c
    unfold Near
    omega

/-! ## How often can the same square occur? -/

private theorem repeat_gap {i j m : Nat} (eq : i % m = j % m) (lt : i < j) :
    i + m ≤ j := by
  have hi := Nat.div_add_mod i m
  have hj := Nat.div_add_mod j m
  rw [eq] at hi
  have order : i / m < j / m := by
    apply Nat.lt_of_le_of_ne (Nat.div_le_div_right (Nat.le_of_lt lt))
    intro same
    rw [same] at hi
    omega
  have gap := Nat.mul_le_mul_left m (show i / m + 1 ≤ j / m from order)
  rw [Nat.mul_succ] at gap
  omega

private theorem row_gap {S C d k i j y z : Nat} (space : 2 * C + d < k * S)
    (p : WideBand S C i y) (q : WideBand S C j z) (near : Near d y z) :
    j < i + (k + 1) := by
  apply Nat.lt_of_not_ge
  intro far
  have gap := Nat.mul_le_mul_right S (show i + 1 + k ≤ j by omega)
  rw [Nat.add_mul] at gap
  have high := p.2
  have low := q.1
  have := near.2
  omega

private theorem one_row {S C d k i j y z : Nat} (space : 2 * C + d < k * S)
    (p : WideBand S C i y) (q : WideBand S C j z) (near : Near d y z)
    (colour : i % (k + 1) = j % (k + 1)) : i = j := by
  rcases Nat.lt_trichotomy i j with low | eq | high
  · exact False.elim (Nat.not_lt.mpr (repeat_gap colour low) (row_gap space p q near))
  · exact eq
  · exact False.elim (Nat.not_lt.mpr (repeat_gap colour.symm high) (row_gap space q p near.symm))

/-- In a single row both representatives lie in the very same strip.
    A direct jump therefore puts them in the same port, even if there
    are several ports with a common halo-group name. -/
private theorem one_port {p q : a.graph.Port} {x y : Point}
    (tile : p.tile = q.tile) (side : p.face = q.face)
    (hp : p.members x) (hq : q.members y)
    (hx : Near a.squareStep x.1.toNat y.1.toNat)
    (hy : Near a.squareStep x.2.toNat y.2.toNat) : p = q := by
  have px := a.graph.member_valid a.valid hp
  have py := a.graph.member_valid a.valid hq
  have jump : distSq x y ≤ a.K := by
    have x₁ : 0 ≤ x.1 := px.1.1.2.1
    have x₂ : x.1 ≤ x.2 := px.1.1.2.2
    have y₁ : 0 ≤ y.1 := py.1.1.2.1
    have y₂ : y.1 ≤ y.2 := py.1.1.2.2
    unfold Near at hx hy
    exact Int.le_trans (distSq_of_box (by omega) (by omega)) a.square_jump
  have same : p.members y := by
    rw [a.graph.members_eq a.valid hp]
    by_cases equal : x = y
    · rw [equal]; exact .refl
    rw [← tile, ← side] at py
    exact Reach.single ⟨px.2, py.2, px.1, py.1, equal, jump⟩
  have sets := a.graph.members_eq a.valid same
  rw [tile, side, ← a.graph.members_eq a.valid hq] at sets
  cases p
  cases q
  simp only at tile side sets
  cases tile
  cases side
  cases sets
  rfl

private theorem covered_length {α : Type} {xs ys : List α}
    (unique : xs.Nodup) (sub : xs ⊆ ys) : xs.length ≤ ys.length := by
  classical
  induction xs generalizing ys with
  | nil => exact Nat.zero_le _
  | cons x xs ih =>
    obtain ⟨absent, tail⟩ := List.nodup_cons.mp unique
    have hit : x ∈ ys := sub List.mem_cons_self
    have rest : xs ⊆ ys.erase x := by
      intro y hy
      have ne : y ≠ x := fun eq => absent (eq ▸ hy)
      exact (List.mem_erase_of_ne ne).mpr (sub (List.mem_cons_of_mem _ hy))
    have len := ih tail rest
    rw [List.length_erase_of_mem hit] at len
    have := List.length_pos_of_mem hit
    rw [List.length_cons]
    omega

/-- The count is independent of order, samples and local group names. -/
theorem rightEntries_eq (B : a.Reports) (i : Nat) :
    a.rightEntries A i = a.rightEntries B i := by
  obtain ⟨ps, plen, pu, pa⟩ := rightEntries_list A i
  obtain ⟨qs, qlen, qu, qa⟩ := rightEntries_list B i
  rw [← plen, ← qlen]
  exact Nat.le_antisymm (covered_length pu fun {p} hp => (qa p).mpr ((pa p).mp hp))
    (covered_length qu fun {q} hq => (pa q).mpr ((qa q).mp hq))

/-- Count any list of distinct mathematical right ports in one
    column. The key is the square of a representative and the tile
    row modulo k+1. This statement requires no supplied reports. -/
theorem right_ports {i k : Nat} {ps : List a.graph.Port}
    (space : 2 * a.C + a.squareStep < k * a.S)
    (unique : ps.Nodup) (right : ∀ p ∈ ps, p.tile.col = i ∧ p.face = .right) :
    ps.length ≤ (k + 1) * a.rightBoxes := by
  let point := fun p => a.ideal.sample p
  let seam := (i + 1) * a.S
  have site (p : a.graph.Port) (hp : p ∈ ps) :
      InOctant a.r a.R (point p).1.toNat (point p).2.toNat ∧
      Near a.C seam (point p).1.toNat ∧ WideBand a.S a.C p.tile.row (point p).2.toNat := by
    obtain ⟨valid, strip⟩ := a.graph.member_valid a.valid (a.ideal.member p)
    rw [(right p hp).2] at strip
    have near : Near a.C ((p.tile.col + 1) * a.S) (point p).1.toNat := strip.2
    rw [(right p hp).1] at near
    exact ⟨ring_in_octant valid, near, strip.1.2⟩
  obtain ⟨code, range, same⟩ := boxes a.radii a.C a.squareStep seam
  let colour := fun p : a.graph.Port => p.tile.row % (k + 1)
  let cell := fun p => code (point p).1.toNat (point p).2.toNat
  let key := fun p => colour p + (k + 1) * cell p
  have low (p : a.graph.Port) : colour p < k + 1 :=
    Nat.mod_lt _ (Nat.succ_pos _)
  have inside : ps.map key ⊆ List.range ((k + 1) * a.rightBoxes) := by
    intro j hj
    obtain ⟨p, hp, rfl⟩ := List.mem_map.mp hj
    obtain ⟨loc, cut, _⟩ := site p hp
    exact List.mem_range.mpr (code_lt (low p) (range _ _ loc cut))
  have distinct : (ps.map key).Nodup := by
    rw [List.Nodup, List.pairwise_map]
    apply List.Pairwise.imp_of_mem _ unique
    intro p q hp hq ne eq
    obtain ⟨cp, sp, rp⟩ := site p hp
    obtain ⟨cq, sq, rq⟩ := site q hq
    obtain ⟨modulo, equal⟩ := code_eq (low p) (low q) eq
    obtain ⟨horizontal, vertical⟩ := same _ _ _ _ cp sp cq sq equal
    have row := one_row space rp rq vertical modulo
    have col := (right p hp).1.trans (right q hq).1.symm
    have face := (right p hp).2.trans (right q hq).2.symm
    exact ne (one_port (a := a) (Job.ext col row) face
      (a.ideal.member p) (a.ideal.member q) horizontal vertical)
  simpa only [List.length_map, List.length_range] using covered_length distinct inside

theorem rightEntries_by_spacing (i k : Nat)
    (space : 2 * a.C + a.squareStep < k * a.S) :
    a.rightEntries A i ≤ (k + 1) * a.rightBoxes := by
  obtain ⟨ps, count, unique, exact⟩ := rightEntries_list A i
  rw [← count]
  exact right_ports (i := i) space unique fun p hp => (exact p).mp hp

/-- The ordinary assumption 2C < S is enough for three rows per box. -/
theorem rightEntries_bound (i : Nat) : a.rightEntries A i ≤ 3 * a.rightBoxes := by
  have side : 2 * a.C < a.S := a.spacing
  have := a.squareStep_le
  exact rightEntries_by_spacing A i 2 (by omega)

/-- With more space between opposite rows, two colours suffice. -/
theorem rightEntries_spaced (i : Nat) (space : 2 * a.C + a.squareStep < a.S) :
    a.rightEntries A i ≤ 2 * a.rightBoxes :=
  rightEntries_by_spacing A i 1 (by rw [Nat.one_mul]; exact space)

/-- At any positive squared jump, at most 9(1 + ⌈2W/√K⌉) right entries. -/
theorem rightEntries_scaled (i : Nat) (positive : 0 < a.K) :
    a.rightEntries A i ≤ 9 * (1 + scaledWidth (a.R - a.r) a.K.toNat) := by
  apply Nat.le_trans (rightEntries_bound A i)
  exact Nat.le_trans (Nat.mul_le_mul_left 3 (a.rightBoxes_scaled positive))
    (Nat.le_of_eq (Nat.mul_assoc 3 3 _).symm)

theorem rightEntries_spaced_scaled (i : Nat) (positive : 0 < a.K)
    (space : 2 * a.C + a.squareStep < a.S) :
    a.rightEntries A i ≤ 6 * (1 + scaledWidth (a.R - a.r) a.K.toNat) := by
  apply Nat.le_trans (rightEntries_spaced A i space)
  exact Nat.le_trans (Nat.mul_le_mul_left 2 (a.rightBoxes_scaled positive))
    (Nat.le_of_eq (Nat.mul_assoc 2 3 _).symm)

/-! ## Counts for two of the shells

These are upper bounds for the full list in a column. No inference
about one tile fitting a fixed report format follows from them.
-/

theorem lower36_right (B : lower36.Reports) (i : Nat) :
    lower36.rightEntries B i ≤ 55614 := by
  have c : lower36.C = 6 := margin_eq (by decide) (by decide)
  have d : lower36.squareStep = 4 := margin_eq (by decide) (by decide)
  have h : rise (lower36.R - lower36.r) = 46340 := margin_eq (by decide) (by decide)
  have space : 2 * lower36.C + lower36.squareStep < lower36.S := by
    rw [c, d]
    decide
  have cap := rightEntries_spaced B i space
  rw [rightBoxes, liveBound, c, d, h] at cap
  exact cap

theorem selected40_right (B : selected40.Reports) (i : Nat) :
    selected40.rightEntries B i ≤ 444882 := by
  have c : selected40.C = 6 := margin_eq (by decide) (by decide)
  have d : selected40.squareStep = 4 := margin_eq (by decide) (by decide)
  have h : rise (selected40.R - selected40.r) = 370727 := margin_eq (by decide) (by decide)
  have space : 2 * selected40.C + selected40.squareStep < selected40.S := by
    rw [c, d]
    decide
  have cap := rightEntries_spaced B i space
  rw [rightBoxes, liveBound, c, d, h] at cap
  exact cap

end TileOp.Annulus
