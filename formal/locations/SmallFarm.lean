import InkSite
import TwentyFour

/-!
# Do the reports fit if I shrink the farms?

At side 24 and K = 40, split the halo into squares of five sites on a
side, clipping at the far edges. Any two sites in one square are within
a jump. We need eight by eight squares in the halo, but only eight by
three if we start afresh on a strip. This bounds both the number of
group labels and the total length of the four lists of ports. It works
for every arrangement of dots.
-/

namespace TileOp.Landings.Side
open Radial Local Ink

def field : Annulus :=
  ⟨40, 855000001, 855262145, 24, by decide, by decide, by decide,
    by change 2 * Grid.floorRoot 40 < 24
       rw [Annulus.margin_eq (n := 40) (c := 6) (by decide) (by decide)]
       decide, by decide⟩

theorem six : field.C = 6 :=
  Annulus.margin_eq (n := 40) (c := 6) (by decide) (by decide)

def farm : field.Tile := ⟨7330278, 34866771, active⟩

/-- Each new sample consumes one previously unused box. -/
private theorem tally {n : Nat} (boxes : List Nat) (box : Fin n → Nat)
    (mem : ∀ i, box i ∈ boxes) (inj : ∀ i j, box i = box j → i = j) :
    n ≤ boxes.length := by
  induction n generalizing boxes with
  | zero => omega
  | succ n ih =>
    have left := ih (boxes.erase (box 0)) (fun i => box i.succ)
      (fun i => (List.mem_erase_of_ne
        (fun eq => Fin.succ_ne_zero i (inj _ _ eq))).mpr (mem i.succ))
      (fun i j eq => Fin.succ_inj.mp (inj _ _ eq))
    rw [List.length_erase_of_mem (mem 0)] at left
    have := List.length_pos_of_mem (mem 0)
    omega

def rectangle (x y : Int) (cols rows : Nat) (p : Point) :=
  x ≤ p.1 ∧ p.1 < x + 5 * cols ∧ y ≤ p.2 ∧ p.2 < y + 5 * rows

/-- A rectangle with cols by rows boxes has room for at most that
    many samples from distinct components. -/
private theorem count {n : Nat} (x y : Int) (cols rows : Nat) (point : Fin n → Point)
    (bounds : ∀ i, rectangle x y cols rows (point i))
    (alone : ∀ i j, distSq (point i) (point j) ≤ 40 → i = j) :
    n ≤ cols * rows := by
  let a := fun i => ((point i).1 - x).toNat / 5
  let b := fun i => ((point i).2 - y).toNat / 5
  have room (i) : a i < cols ∧ b i < rows := by
    have h := bounds i
    unfold rectangle at h
    unfold a b
    omega
  rw [← List.length_range (n := cols * rows)]
  apply tally _ (fun i => a i + cols * b i)
  · intro i
    rw [List.mem_range]
    exact Nat.lt_of_lt_of_le (Nat.add_lt_add_right (room i).1 _)
      (by rw [Nat.add_comm, ← Nat.mul_succ]; exact Nat.mul_le_mul_left _ (room i).2)
  · intro i j eq
    have pos : 0 < cols := Nat.lt_of_le_of_lt (Nat.zero_le _) (room i).1
    have sameX := congrArg (fun z => z % cols) eq
    have sameY := congrArg (fun z => z / cols) eq
    simp only [Nat.add_mul_mod_self_left, Nat.mod_eq_of_lt (room i).1,
      Nat.mod_eq_of_lt (room j).1] at sameX
    simp only [Nat.add_mul_div_left _ _ pos, Nat.div_eq_of_lt (room i).1,
      Nat.div_eq_of_lt (room j).1, Nat.zero_add] at sameY
    have hi := bounds i
    have hj := bounds j
    unfold rectangle at hi hj
    unfold a at sameX
    unfold b at sameY
    apply alone
    exact Int.le_trans (distSq_of_box (S := 4) (by omega) (by omega)) (by decide)

variable {G : Point → Prop} (A : Encoding (graph field G) field.K field.C)

private theorem face_box (t : field.Tile) (f : Grid.Face) :
    ∃ x y c r, c * r = 24 ∧ ∀ p : Point, 0 ≤ p.1 → p.1 ≤ p.2 →
      Grid.Strip 24 6 t.col t.row f p.1.toNat p.2.toNat → rectangle x y c r p := by
  let x : Int := t.col * 24 - 6
  let y : Int := t.row * 24 - 6
  cases f
  case' left => refine ⟨x,y,3,8,rfl,?_⟩
  case' right => refine ⟨x+24,y,3,8,rfl,?_⟩
  case' bottom => refine ⟨x,y,8,3,rfl,?_⟩
  case' top => refine ⟨x,y+24,8,3,rfl,?_⟩
  all_goals
    intro p hx hy strip
    simp only [Grid.Strip,Grid.Halo,Grid.WideBand,Grid.Near] at strip
    unfold rectangle
    dsimp only [x,y]
    omega

/-- Restart the boxes at the near edge of each strip. -/
theorem ports (t : field.Tile) (f : Grid.Face) : (A.entries t f).length ≤ 24 := by
  let n := (A.entries t f).length
  let B := A.strips t f
  have rep (i : Fin n) : ∃ p ∈ B.sites,
      stripClass B field.K p = (A.entries t f)[i.val] :=
    (A.complete t f _).mp (List.getElem_mem i.isLt)
  let spot := fun i => Classical.choose (rep i)
  have spec (i) : spot i ∈ B.sites ∧ stripClass B field.K (spot i) = (A.entries t f)[i.val] :=
    Classical.choose_spec (rep i)
  have usable (i) := (B.sites_mem _).mp (spec i).1
  obtain ⟨x,y,c,r,size,box⟩ := face_box t f
  rw [← size]
  apply count x y c r spot
  · intro i
    have h : Grid.Strip 24 field.C t.col t.row f (spot i).1.toNat (spot i).2.toNat :=
      (usable i).2
    rw [six] at h
    exact box _ (usable i).1.1.2.1 (usable i).1.1.2.2 h
  · intro i j close
    have connected : Reach (Edge (fun p => (graph field G).point p ∧
        (graph field G).strip t f p) field.K) (spot i) (spot j) := by
      by_cases eq : spot i = spot j
      · rw [eq]; exact .refl
      exact Reach.single ⟨usable i,usable j,eq,close⟩
    have id := (labels_iff (B.strip_pass field.K) B.index_inj (usable i) (usable j)).mpr connected
    have same : (A.entries t f)[i.val] = (A.entries t f)[j.val] := by
      rw [← (spec i).2,← (spec j).2]
      funext z
      simp only [stripClass,id]
    have unique : (A.entries t f).Nodup :=
      (A.sorted t f).imp (by intro a b lt eq; rw [eq] at lt; exact Survey.before_asymm _ _ _ lt lt)
    apply Fin.ext
    exact List.getElem?_inj i.isLt unique (by rw [List.getElem?_eq_getElem i.isLt,
      List.getElem?_eq_getElem j.isLt,same])

/-- Even if every group had to be reported, the mask would suffice. -/
theorem labels (t : field.Tile) (I O : Point → Prop) :
    (A.rootMask I O t).count true ≤ 64 := by
  let n := (A.rootMask I O t).count true
  let B := A.bits t
  let name := fun p => A.dense I O t (rootAt (graph field G) field.K field.C A.bits t p)
  have rep (i : Fin n) : ∃ p ∈ B.sites, name p = i.val + 1 := by
    obtain ⟨j, ⟨p, hp, root, _⟩, label⟩ :=
      (A.dense_range I O t (i.val + 1)).mpr ⟨Nat.succ_pos _,i.isLt⟩
    exact ⟨p,hp,(congrArg (A.dense I O t) root).trans label⟩
  let spot := fun i => Classical.choose (rep i)
  have spec (i : Fin n) : spot i ∈ B.sites ∧ name (spot i) = i.val + 1 :=
    Classical.choose_spec (rep i)
  have usable (i) := (B.sites_mem _).mp (spec i).1
  apply count (t.col * 24 - 6) (t.row * 24 - 6) 8 8 spot
  · intro i
    have h : Grid.Halo 24 field.C t.col t.row (spot i).1.toNat (spot i).2.toNat := (usable i).2
    have lo : 0 ≤ (spot i).1 := (usable i).1.1.2.1
    have order : (spot i).1 ≤ (spot i).2 := (usable i).1.1.2.2
    rw [six] at h
    unfold Grid.Halo Grid.WideBand at h
    unfold rectangle
    omega
  · intro i j close
    have connected : Reach (Edge (site field G t) field.K) (spot i) (spot j) := by
      by_cases eq : spot i = spot j
      · rw [eq]; exact .refl
      exact Reach.single ⟨usable i,usable j,eq,close⟩
    have id := (labels_iff (B.scan_pass field.bound) B.index_inj (usable i) (usable j)).mpr connected
    have same : name (spot i) = name (spot j) := congrArg (A.dense I O t) id
    rw [(spec i).2,(spec j).2] at same
    exact Fin.ext (Nat.succ.inj same)

theorem capacities (t : field.Tile) (I O : Point → Prop) :
    A.capacities I O Annulus.face t := by
  refine ⟨?_, Nat.le_trans (labels A t I O) (by decide)⟩
  have h₀ := ports A t (Annulus.face 0)
  have h₁ := ports A t (Annulus.face 1)
  have h₂ := ports A t (Annulus.face 2)
  have h₃ := ports A t (Annulus.face 3)
  simp only [Packet.start]
  omega

theorem accepted (t : field.Tile) (I O : Point → Prop) (prior : field.Tile → Prop) :
    Packet.accepted (letter field G I O prior t) ↔ prior t := by
  rw [letter, Encoding.accepted_iff, and_iff_left (capacities _ _ _ _)]

end TileOp.Landings.Side
