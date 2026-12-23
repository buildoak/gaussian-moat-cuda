import TileOp.FourCut
import TileOp.Worked

/-!
# Two neighbours, four reports (§3.2.5)

Set K = 4, side 5, margin 2 and inner radius 35. Look at columns
2 and 3 in row 7. Move the outer circle from 47 to 48. Do we
need to change a single connection in either report?

We start with the prime list certified in FourCut. For each tile
we verify a proposed partition of its whole halo and of each strip.
The bitmap, order of the roots, packed labels and mark bits all
refer to the mathematical emitter used for the two verdicts in
FourCut. We compare every byte, including padding.
-/

namespace TileOp.Annulus.FourCut.Letters
open Radial Worked Local
set_option Elab.async false
set_option maxRecDepth 4096

/-- A drawing can propose any lists. We check them before using them. -/
structure Drawing where
  col : Nat
  points : Sites
  groups : Groups
  ports : Grid.Face → Groups

namespace Drawing

variable (d : Drawing)

private instance (i x y : Nat) : Decidable (Grid.Halo 5 2 i 7 x y) := by
  unfold Grid.Halo Grid.WideBand
  infer_instance

private instance (i x y : Nat) (f : Grid.Face) : Decidable (Grid.Strip 5 2 i 7 f x y) := by
  cases f <;> simp only [Grid.Strip,Grid.Near] <;> infer_instance

def selected (R : Nat) := FourCut.sites.filter fun p =>
  decide (normSq p ≤ (R : Int)^2 ∧ Grid.Halo 5 2 d.col 7 p.1.toNat p.2.toNat)

def strip (f : Grid.Face) := d.points.filter fun p =>
  decide (Grid.Strip 5 2 d.col 7 f p.1.toNat p.2.toNat)

def corner : Point := ((d.col * 5 : Nat) - (2 : Int),33)

def mask := Bitmap.mask (· ∈ d.points) d.corner 10

def root (p : Point) :=
  d.points.idxOf (anchor ((d.groups.find? fun g => g.contains p).getD []))

def roots := (List.range d.points.length).map fun i =>
  d.points.any fun p => d.root p == i

def label (p : Point) := d.groups.findIdx (fun g => g.contains p) + 1

def list (f : Grid.Face) := (d.ports f).map fun g => d.label (anchor g)

def inner (p : Point) := decide (normSq p ≤ 37^2)
def outer (R : Nat) (p : Point) := decide (((R : Int) - 2)^2 ≤ normSq p)

def marked (test : Point → Bool) (j : Nat) :=
  d.points.any fun p => test p && d.label p == j+1

def fields (R : Nat) : Packet.Fields where
  count j := (d.ports (face j)).length
  label j k := ((d.list (face j))[k]?).getD 0
  inner := d.marked inner
  outer := d.marked (outer R)
  status := if d.points.isEmpty then 2 else 0

def entries (f : Grid.Face) : List (Point → Prop) := (d.ports f).map fun g => (· ∈ g)

structure Checked : Prop where
  selected : ∀ R ∈ [47,48], d.points = d.selected R
  packed : (Local.packed d.mask).map (Bitmap.coordinate d.corner 10) = d.points
  indices : ∀ p ∈ d.points, d.points[d.points.idxOf p]? = some p
  components : Partition d.points (Edge (· ∈ d.points) 4) vertical d.groups
  least : ∀ g ∈ d.groups, ∀ p ∈ g,
    d.root p = d.points.idxOf (anchor g) ∧ d.root p ≤ d.points.idxOf p
  numbered : ∀ p ∈ d.points, d.roots[d.root p]? = some true ∧
    rank d.roots (d.root p) + 1 = d.label p
  faces : ∀ f, Partition (d.strip f) (Edge (· ∈ d.strip f) 4) (axes f) (d.ports f)
  constant : ∀ f, ∀ g ∈ d.ports f, ∀ p ∈ g, d.label p = d.label (anchor g)
  marks : ∀ R ∈ [47,48], ∀ p ∈ d.points,
    (inner p = true ↔ (normSq p - 35^2 - 4)^2 ≤ 4 * 35^2 * 4) ∧
    (outer R p = true ↔ ((R : Int)^2 - normSq p + 4)^2 ≤ 4 * (R : Int)^2 * 4) ∧
    ¬ (inner p = true ∧ outer R p = true)

end Drawing

/-- The two shell parameters and the tile to which a drawing belongs. -/
structure ForTile (a : Annulus) (t : a.Tile) (d : Drawing) : Prop where
  jump : a.K = 4
  side : a.S = 5
  margin : a.C = 2
  start : a.r = 35
  stop : a.R ∈ [47,48]
  col : t.col = d.col
  row : t.row = 7
  accepted : Packet.accepted (wire a t)
  ok : d.Checked

variable {a : Annulus} {t : a.Tile} {d : Drawing} {p q : Point}
  {f : Grid.Face} {g : Sites} {i : Nat}

namespace ForTile

theorem halo (h : ForTile a t d) :
    p ∈ d.points ↔ a.graph.point p ∧ a.graph.halo t p := by
  rw [h.ok.selected _ h.stop,Drawing.selected,List.mem_filter,decide_eq_true_eq,sites_iff]
  change Ring (Oct GPrime) 35 48 p ∧ _ ↔
    Ring (Oct GPrime) a.r a.R p ∧ Grid.Halo a.S a.C t.col t.row p.1.toNat p.2.toNat
  rw [h.col,h.row,h.start,h.side,h.margin]
  have bound : (a.R : Int)^2 ≤ 48^2 := by
    have top := h.stop
    simp at top
    rcases top with e|e <;> rw [e] <;> decide
  unfold Ring
  constructor
  · exact fun ⟨⟨point,inside,_⟩,top,box⟩ => ⟨⟨point,inside,top⟩,box⟩
  · exact fun ⟨⟨point,inside,top⟩,box⟩ => ⟨⟨point,inside,Int.le_trans top bound⟩,top,box⟩

theorem strip (h : ForTile a t d) :
    p ∈ d.strip f ↔ a.graph.point p ∧ a.graph.strip t f p := by
  rw [Drawing.strip,List.mem_filter,decide_eq_true_eq,h.halo]
  have eq : a.graph.strip t f p ↔ Grid.Strip 5 2 d.col 7 f p.1.toNat p.2.toNat := by
    change Grid.Strip a.S a.C t.col t.row f p.1.toNat p.2.toNat ↔ _
    rw [h.col,h.row,h.side,h.margin]
  rw [← eq]
  exact ⟨fun ⟨x,y⟩ => ⟨x.1,y⟩,fun ⟨x,y⟩ => ⟨⟨x,a.valid.strip_inside _ _ _ y⟩,y⟩⟩

/-! ## The ideal bitmap and its compact root numbers -/

theorem sites (h : ForTile a t d) : (a.ideal.bits t).sites = d.points := by
  classical
  have start : a.base t = d.corner := by
    unfold base Drawing.corner
    rw [h.col,h.row,h.side,h.margin]
    rfl
  have width : a.pitch = 10 := by unfold pitch; rw [h.side,h.margin]
  have bitmap : (a.ideal.bits t).bits = d.mask := by
    change Bitmap.mask (fun p => a.graph.point p ∧ a.graph.halo t p) (a.base t) a.pitch = _
    rw [start,width]
    unfold Drawing.mask Bitmap.mask
    apply List.map_congr_left
    intro i _
    apply Bool.eq_iff_iff.mpr
    simp only [decide_eq_true_eq]
    exact h.halo.symm
  change (Local.packed (a.ideal.bits t).bits).map (Bitmap.coordinate (a.base t) a.pitch) = _
  rw [bitmap,start,width,h.ok.packed]

private theorem index (h : ForTile a t d) (hp : p ∈ d.points) :
    (a.ideal.bits t).index p = d.points.idxOf p :=
  (((a.ideal.bits t).sites_lookup p _).mp (by rw [h.sites]; exact h.ok.indices p hp)).2

private noncomputable abbrev root (a : Annulus) (t : a.Tile) :=
  rootAt a.graph a.K a.C a.ideal.bits t

private theorem connected (h : ForTile a t d) (hp : p ∈ d.points) (hq : q ∈ d.points) :
    root a t p = root a t q ↔ Reach (Edge (· ∈ d.points) 4) p q := by
  have eq : (fun z => a.graph.point z ∧ a.graph.halo t z) = (· ∈ d.points) :=
    funext fun _ => propext h.halo.symm
  rw [← h.jump,← eq]
  exact labels_iff ((a.ideal.bits t).scan_pass a.bound) (a.ideal.bits t).index_inj
    (h.halo.mp hp) (h.halo.mp hq)

private theorem root_eq (h : ForTile a t d) (hp : p ∈ d.points) :
    root a t p = d.root p := by
  have block := h.ok.components
  obtain ⟨g,hg,mem⟩ := List.mem_flatten.mp (block.covers.mem_iff.mp hp)
  have first := (block.least g hg).1
  have ha := block.covers.mem_iff.mpr (List.mem_flatten.mpr ⟨g,hg,first⟩)
  have start : p ∈ (a.ideal.bits t).sites := h.sites.symm ▸ hp
  obtain ⟨z,hz,same,ranked,least⟩ := a.ideal.first_index a.bound t p start
  have hz' : z ∈ d.points := h.sites ▸ hz
  have zmem := (block.exact _ hg _ mem z).mp ((h.connected hp hz').mp same)
  have earlier := least (anchor g) (h.sites.symm ▸ ha)
    ((h.connected hp ha).mpr ((block.exact _ hg _ mem _).mpr first))
  have le := (h.ok.least g hg z zmem)
  rw [h.index hz',h.index ha] at earlier
  rw [root,ranked,h.index hz',(h.ok.least g hg p mem).1]
  omega

/-- The two horizontal strips here use rows 33 to 37 and 38 to 42.
    So every component has a port even if we erase all its marks.
    No label can disappear just because the outer circle moved. -/
private theorem visible (h : ForTile a t d) (hp : p ∈ d.points) :
    ∃ f, a.graph.strip t f p := by
  have box := (h.halo.mp hp).2
  change Grid.Halo a.S a.C t.col t.row p.1.toNat p.2.toNat at box
  rw [h.col,h.row,h.side,h.margin] at box
  change ∃ f, Grid.Strip a.S a.C t.col t.row f p.1.toNat p.2.toNat
  rw [h.col,h.row,h.side,h.margin]
  have y := box.2
  unfold Grid.WideBand at y
  by_cases lo : p.2.toNat ≤ 37
  · exact ⟨.bottom,box,by simp only [Grid.Near]; omega⟩
  · exact ⟨.top,box,by simp only [Grid.Near]; omega⟩

private theorem roots (h : ForTile a t d) (I O : Point → Prop) :
    a.ideal.rootMask I O t = d.roots := by
  unfold Encoding.rootMask Drawing.roots
  rw [h.sites]
  apply List.map_congr_left
  intro i _
  apply Bool.eq_iff_iff.mpr
  simp only [List.any_eq_true,decide_eq_true_eq,beq_iff_eq]
  constructor
  · rintro ⟨z,hz,eq,_⟩
    exact ⟨z,hz,(h.root_eq hz).symm.trans eq⟩
  · rintro ⟨z,hz,eq⟩
    exact ⟨z,hz,(h.root_eq hz).trans eq,.inr (.inr (h.visible hz))⟩

private theorem dense (h : ForTile a t d) (I O : Point → Prop) (hp : p ∈ d.points) :
    a.ideal.dense I O t (root a t p) = d.label p := by
  rw [Encoding.dense,h.roots,h.root_eq hp,if_pos (h.ok.numbered p hp).1]
  exact (h.ok.numbered p hp).2

/-! ## Port order and the value in every face slot -/

private theorem unique {key : Worked.Key} {xs ys : List (Point → Prop)}
    (left : a.graph.Ordered t f key xs) (right : a.graph.Ordered t f key ys) :
    xs = ys := by
  classical
  have once (xs : List (Point → Prop)) (ord : xs.Pairwise (Survey.before key))
      (p : Point → Prop) (mem : p ∈ xs) : xs.count p = 1 := by
    induction xs with
    | nil => contradiction
    | cons q qs ih =>
      obtain ⟨start,later⟩ := List.pairwise_cons.mp ord
      by_cases eq : q = p
      · subst q
        have absent : p ∉ qs :=
          fun h => Survey.before_asymm _ _ _ (start _ h) (start _ h)
        rw [List.count_cons_self,List.count_eq_zero_of_not_mem absent]
      · rw [List.count_cons_of_ne eq]
        exact ih later ((List.mem_cons.mp mem).resolve_left (Ne.symm eq))
  apply List.Perm.eq_of_sorted
    (fun _ _ _ _ x y => False.elim (Survey.before_asymm _ _ _ x y)) left.2 right.2
  apply List.perm_iff_count.mpr
  intro p
  have both := (left.1 p).trans (right.1 p).symm
  by_cases mem : p ∈ xs
  · rw [once _ left.2 p mem,once _ right.2 p (both.mp mem)]
  · rw [List.count_eq_zero_of_not_mem mem,List.count_eq_zero_of_not_mem (mt both.mpr mem)]

private theorem strip_edges (h : ForTile a t d) (f : Grid.Face) :
    a.graph.induced (a.graph.strip t f) = Edge (· ∈ d.strip f) 4 := by
  have eq : (fun z => a.graph.point z ∧ a.graph.strip t f z) = (· ∈ d.strip f) :=
    funext fun _ => propext h.strip.symm
  rw [Local.clip a.graph (K := a.K) rfl,eq,h.jump]

theorem ordered (h : ForTile a t d) (f : Grid.Face) :
    a.graph.Ordered t f (axes f) (d.entries f) := by
  have part := h.ok.faces f
  constructor
  · intro pred
    rw [Drawing.entries,List.mem_map]
    constructor
    · rintro ⟨g,hg,rfl⟩
      have mem := (part.least g hg).1
      have place := h.strip.mp (part.covers.mem_iff.mpr (List.mem_flatten.mpr ⟨g,hg,mem⟩))
      have eq : (· ∈ g) = Reach (a.graph.induced (a.graph.strip t f)) (anchor g) := by
        rw [h.strip_edges]
        exact funext fun _ => propext (part.exact _ hg _ mem _).symm
      exact ⟨⟨t,f,_,_,place.1,place.2,eq⟩,rfl,rfl,rfl⟩
    · rintro ⟨u,ht,hf,rfl⟩
      obtain ⟨x,hx,onFace,eq⟩ := u.component
      rw [ht,hf] at onFace eq
      have mem := h.strip.mpr ⟨hx,onFace⟩
      obtain ⟨g,hg,hg'⟩ := List.mem_flatten.mp (part.covers.mem_iff.mp mem)
      refine ⟨g,hg,?_⟩
      rw [eq,h.strip_edges]
      exact funext fun _ => propext (part.exact _ hg _ hg' _).symm
  · rw [Drawing.entries,List.pairwise_map]
    exact part.ordered

theorem entries (h : ForTile a t d) (f : Grid.Face) :
    a.ideal.entries t f = d.entries f := by
  have std : a.graph.Ordered t f (Survey.relative (axes f) (a.reference t f))
      (a.ideal.entries t f) := a.ideal.ordered a.valid rfl t f
  have ord := std.2
  rw [Survey.before_relative] at ord
  exact unique ⟨std.1,ord⟩ (h.ordered f)

private theorem value (h : ForTile a t d) (I O : Point → Prop) (f : Grid.Face) (k : Nat) :
    (a.ideal.densify I O a.valid).value t f k = ((d.list f)[k]?).getD 0 := by
  classical
  let B := a.ideal.densify I O a.valid
  have tab : B.entries t f = d.entries f := h.entries f
  change B.value t f k = _
  by_cases used : ∃ n, B.row t f k n
  · obtain ⟨n,row⟩ := used
    have val := ((B.value_iff a.valid rfl t f k n).mpr row).2
    obtain ⟨u,ht,hf,slot,rfl⟩ := row
    have pos := B.position u
    rw [ht,hf,slot,tab,Drawing.entries,List.getElem?_map] at pos
    obtain ⟨g,atSlot,mem⟩ := Option.map_eq_some_iff.mp pos
    have hg := List.mem_of_getElem? atSlot
    have inside := B.member u
    rw [← mem] at inside
    have place := (h.ok.faces f).covers.mem_iff.mpr (List.mem_flatten.mpr ⟨g,hg,inside⟩)
    have hp : B.sample u ∈ d.points := (List.mem_filter.mp place).1
    rw [val,Drawing.list,List.getElem?_map,atSlot]
    change a.ideal.dense I O u.tile (root a u.tile (B.sample u)) = d.label (anchor g)
    rw [ht,h.dense I O hp]
    exact h.ok.constant _ _ hg _ inside
  · have unused : (B.entries t f).length ≤ k :=
      Nat.le_of_not_gt (mt (B.row_count a.valid rfl t f k).mpr used)
    rw [tab,Drawing.entries,List.length_map] at unused
    rw [Encoding.value,dif_neg used,Drawing.list,List.getElem?_map,
        List.getElem?_eq_none unused]
    rfl

private theorem marked (h : ForTile a t d) (I O J : Point → Prop) (test : Point → Bool)
    (same : ∀ p ∈ d.points, test p = true ↔ J p) :
    a.ideal.markBit I O J t = d.marked test := by
  funext j
  apply Bool.eq_iff_iff.mpr
  rw [Encoding.markBit_iff,h.sites,Drawing.marked,List.any_eq_true]
  apply exists_congr
  intro z
  apply and_congr_right
  intro hz
  change J z ∧ a.ideal.dense I O t (root a t z) = j+1 ↔ _
  rw [h.dense I O hz,Bool.and_eq_true,beq_iff_eq,same z hz]

private theorem tests (h : ForTile a t d) (hp : p ∈ d.points) :
    (Drawing.inner p = true ↔ a.wordInner p) ∧ (Drawing.outer a.R p = true ↔ a.wordOuter p) := by
  have size : Sieve.Supported a.R a.S a.C := by
    rw [h.side,h.margin]
    have top := h.stop
    simp at top
    rcases top with e|e <;> rw [e] <;> unfold Sieve.Supported <;> decide
  have ⟨wi,wo⟩ := a.word_tests size (by rw [h.jump]; decide) (h.halo.mp hp).1
  have ⟨lo,hi,_⟩ := h.ok.marks a.R h.stop p hp
  rw [wi,wo,innerTest,outerTest,h.jump,h.start]
  exact ⟨lo,hi⟩

/-- The complete noncomputable reference emitter agrees with the
    finite drawing on the active slots and on the unused bytes. -/
theorem packet (h : ForTile a t d) : wire a t = Packet.encode (d.fields a.R) := by
  have emit : wire a t = Packet.encode
      (a.ideal.fields a.wordInner a.wordOuter a.valid face (a.ideal.statusByte t) t) :=
    a.ideal.emit_valid a.wordInner a.wordOuter a.valid face (fun _ => True) t h.accepted
  have counts : (fun j => (a.ideal.entries t (face j)).length) =
      (fun j => (d.ports (face j)).length) := by
    funext j
    rw [h.entries,Drawing.entries,List.length_map]
  have values : (fun j => (a.ideal.densify a.wordInner a.wordOuter a.valid).value t (face j)) =
      (fun j k => ((d.list (face j))[k]?).getD 0) :=
    funext fun _ => funext fun _ => h.value _ _ _ _
  have inside := h.marked a.wordInner a.wordOuter a.wordInner Drawing.inner
    (fun _ hp => (h.tests hp).1)
  have outside := h.marked a.wordInner a.wordOuter a.wordOuter (Drawing.outer a.R)
    (fun _ hp => (h.tests hp).2)
  rw [emit,Encoding.fields,Drawing.fields,counts,values,inside,outside,
    Encoding.statusByte,h.sites]

end ForTile

/-! ## Two drawings

The two tiles have the same ten primes in the common strip.
A list within a component starts with its least point and
adds one neighbour at a time. -/

def first : Sites := [(15,34),(16,35)]
def second : Sites := [(13,38),(15,38),(17,38),(16,39),(17,40),(17,42)]
def third : Sites := [(14,41),(13,42)]

def seam : Groups := [first,second,third]

def west : Drawing where
  col := 2
  points := [(9,34),(11,34),(15,34),(8,35),(16,35),(8,37),(13,38),(15,38),
    (17,38),(10,39),(16,39),(11,40),(17,40),(14,41),(13,42),(17,42)]
  groups := [[(9,34),(11,34),(8,35),(8,37)],first,second,[(10,39),(11,40)],third]
  ports
    | .bottom => [[(8,35),(8,37),(9,34),(11,34)],first]
    | .top => [[(10,39),(11,40)],[(13,38),(15,38),(16,39),(17,38),(17,40),(17,42)],
        [(13,42),(14,41)]]
    | .left => [[(9,34),(11,34),(8,35),(8,37)],[(10,39),(11,40)]]
    | .right => seam

def east : Drawing where
  col := 3
  points := [(20,33),(15,34),(21,34),(16,35),(18,35),(22,35),(19,36),(18,37),
    (13,38),(15,38),(17,38),(16,39),(17,40),(14,41),(20,41),(13,42),(17,42)]
  groups := [[(20,33),(21,34),(22,35)],
    [(15,34),(16,35),(18,35),(19,36),(18,37),(17,38),(15,38),(16,39),(17,40),(13,38),(17,42)],
    third,[(20,41)]]
  ports
    | .bottom => [[(15,34),(16,35),(18,35),(18,37),(19,36)],[(20,33),(21,34),(22,35)]]
    | .top => [[(13,38),(15,38),(16,39),(17,38),(17,40),(17,42)],[(13,42),(14,41)],[(20,41)]]
    | .left => seam
    | .right => [[(20,33),(21,34),(22,35)],[(18,35),(19,36),(18,37)],[(20,41)]]

theorem west_checked : west.Checked where
  selected := by decide +kernel
  packed := by decide +kernel
  indices := by decide +kernel
  components := certify_jumps (by decide +kernel)
  least := by decide +kernel
  numbered := by decide +kernel
  faces := by intro f; cases f <;> exact certify_jumps (by decide +kernel)
  constant := by intro f; cases f <;> decide +kernel
  marks := by decide +kernel

theorem east_checked : east.Checked where
  selected := by decide +kernel
  packed := by decide +kernel
  indices := by decide +kernel
  components := certify_jumps (by decide +kernel)
  least := by decide +kernel
  numbered := by decide +kernel
  faces := by intro f; cases f <;> exact certify_jumps (by decide +kernel)
  constant := by intro f; cases f <;> decide +kernel
  marks := by decide +kernel

def left47 : narrow.Tile :=
  ⟨2,7,11,35,by unfold Grid.InOctant; decide,
    by unfold Grid.Band; decide,by unfold Grid.Band; decide⟩

def right47 : narrow.Tile :=
  ⟨3,7,16,35,by unfold Grid.InOctant; decide,
    by unfold Grid.Band; decide,by unfold Grid.Band; decide⟩

def left48 : wide.Tile :=
  ⟨2,7,11,35,by unfold Grid.InOctant; decide,
    by unfold Grid.Band; decide,by unfold Grid.Band; decide⟩

def right48 : wide.Tile :=
  ⟨3,7,16,35,by unfold Grid.InOctant; decide,
    by unfold Grid.Band; decide,by unfold Grid.Band; decide⟩

private theorem two : Grid.floorRoot 4 = 2 := margin_eq (by decide) (by decide)

theorem west47 : ForTile narrow left47 west :=
  ⟨rfl,rfl,two,rfl,by decide,rfl,rfl,packets_accepted.1 _,west_checked⟩

theorem east47 : ForTile narrow right47 east :=
  ⟨rfl,rfl,two,rfl,by decide,rfl,rfl,packets_accepted.1 _,east_checked⟩

theorem west48 : ForTile wide left48 west :=
  ⟨rfl,rfl,two,rfl,by decide,rfl,rfl,packets_accepted.2 _,west_checked⟩

theorem east48 : ForTile wide right48 east :=
  ⟨rfl,rfl,two,rfl,by decide,rfl,rfl,packets_accepted.2 _,east_checked⟩

def jumps (a : Annulus) (t : a.Tile) := a.graph.induced (a.graph.halo t)

theorem ForTile.edges (h : ForTile a t d) : jumps a t = Edge (· ∈ d.points) 4 := by
  have eq : (fun z => a.graph.point z ∧ a.graph.halo t z) = (· ∈ d.points) :=
    funext fun _ => propext h.halo.symm
  rw [jumps,Local.clip a.graph (K := a.K) rfl,eq,h.jump]

theorem unchanged :
    (narrow.ideal.bits left47).sites = (wide.ideal.bits left48).sites ∧
    (narrow.ideal.bits right47).sites = (wide.ideal.bits right48).sites ∧
    jumps narrow left47 = jumps wide left48 ∧ jumps narrow right47 = jumps wide right48 :=
  ⟨west47.sites.trans west48.sites.symm,east47.sites.trans east48.sites.symm,
    west47.edges.trans west48.edges.symm,east47.edges.trans east48.edges.symm⟩

def shared := seam.map fun g => (· ∈ g)

/-- All ten strip primes, in three ports. The actual ordered entries
    in both reports are the same sets in the same positions. -/
theorem facing :
    seam.flatten.Nodup ∧ seam.flatten.length = 10 ∧ seam.map List.length = [2,6,2] ∧
    (∀ p, p ∈ seam.flatten ↔ p ∈ west.points ∧ p ∈ east.points) ∧
    narrow.ideal.entries left47 .right = shared ∧ narrow.ideal.entries right47 .left = shared ∧
    wide.ideal.entries left48 .right = shared ∧ wide.ideal.entries right48 .left = shared ∧
    west.list .right = [2,3,5] ∧ east.list .left = [2,2,3] := by
  refine ⟨by decide,by decide,by decide,?_,west47.entries _,east47.entries _,
    west48.entries _,east48.entries _,by decide,by decide⟩
  intro p
  have onStrip : p ∈ seam.flatten ↔ p ∈ west.strip .right :=
    (west_checked.faces .right).covers.mem_iff.symm
  have opp : narrow.graph.opposite left47 .right right47 .left := ⟨rfl,rfl⟩
  rw [onStrip,west47.strip,narrow.valid.shared _ _ _ _ _ opp,west47.halo,east47.halo]
  exact ⟨fun ⟨a,b,c⟩ => ⟨⟨a,b⟩,a,c⟩,fun ⟨⟨a,b⟩,_,c⟩ => ⟨a,b,c⟩⟩

/-! ## Why can the eastern tile join the first two ports? -/

theorem detour :
    jumps narrow right47 (16,35) (18,35) ∧
    jumps narrow right47 (18,35) (18,37) ∧
    jumps narrow right47 (18,37) (17,38) ∧
    (18,35) ∉ seam.flatten ∧ (18,37) ∉ seam.flatten := by
  rw [east47.edges]
  unfold Edge
  decide +kernel

/-- The middle jump of the detour also has a two-jump alternative. -/
theorem alternative :
    jumps narrow right47 (18,35) (19,36) ∧ jumps narrow right47 (19,36) (18,37) := by
  rw [east47.edges]
  unfold Edge
  decide +kernel

theorem connection (hp : p ∈ first) (hq : q ∈ second) :
    ¬ Reach (jumps narrow left47) p q ∧ Reach (jumps narrow right47) p q := by
  rw [west47.edges,east47.edges]
  have westSide := west_checked.components.exact first (by decide) p hp q
  have westOnly : ∀ y ∈ second, y ∉ first := by decide
  have both : ∀ x ∈ first ++ second, x ∈ (east.groups[1]'(by decide)) := by decide +kernel
  exact ⟨fun path => westOnly q hq (westSide.mp path),
    (east_checked.components.exact _ (List.getElem_mem (by decide : 1 < east.groups.length))
      p (both p (List.mem_append.mpr (.inl hp))) q).mpr (both q (List.mem_append.mpr (.inr hq)))⟩

private theorem required {e : Point → Point → Prop} {x y : Point} (P : Point → Prop)
    (path : Reach e p q) (start : P p) (finish : ¬ P q)
    (only : ∀ u v, P u → ¬ P v → e u v → u = x ∧ v = y) : e x y := by
  induction path with
  | refl => exact False.elim (finish start)
  | @step u v _ edge ih =>
    by_cases prior : P u
    · obtain ⟨rfl,rfl⟩ := only u v prior finish edge
      exact edge
    · exact ih prior

set_option synthInstance.maxSize 256 in
/-- Delete either end of the detour and the two ports separate.
    This holds even if the walk can go back and forth. -/
theorem forced {e : Point → Point → Prop}
    (sub : ∀ x y, e x y → jumps narrow right47 x y)
    (hp : p ∈ first) (hq : q ∈ second) (path : Reach e p q) :
    e (16,35) (18,35) ∧ e (18,37) (17,38) := by
  have separate : ∀ u ∈ first, ∀ v ∈ second, u ≠ v := by decide
  have firstExit : ∀ u ∈ first, ∀ v ∈ east.points, distSq u v ≤ 4 →
      v ∉ first → u = (16,35) ∧ v = (18,35) := by decide +kernel
  have lastEntry : ∀ u ∈ east.points, ∀ v ∈ second, distSq u v ≤ 4 →
      u ∉ second → u = (18,37) ∧ v = (17,38) := by decide +kernel
  rw [east47.edges] at sub
  constructor
  · apply required (· ∈ first) path hp (fun bad => separate _ bad _ hq rfl)
    intro u v a b edge
    obtain ⟨_,hv,_,close⟩ := sub u v edge
    exact firstExit _ a _ hv close b
  · apply required (· ∉ second) path (fun bad => separate _ hp _ bad rfl) (fun bad => bad hq)
    intro u v a b edge
    obtain ⟨hu,_,_,close⟩ := sub u v edge
    exact lastEntry _ hu _ (Classical.byContradiction b) close a

/-! ## One more unit of radius -/

theorem ForTile.outer_sites (h : ForTile a t d) :
    p ∈ d.points.filter (Drawing.outer a.R) ↔ a.graph.halo t p ∧ a.outer p := by
  have test (hp : p ∈ d.points) : Drawing.outer a.R p = true ↔ a.outer p := by
    have hr : a.K ≤ (a.r : Int)^2 := by rw [h.jump,h.start]; decide
    have pt : Ring (Oct GPrime) a.r a.R p := (h.halo.mp hp).1
    rw [Annulus.outer,outer_iff_test pt a.jump hr,h.jump]
    exact (h.ok.marks _ h.stop p hp).2.1
  rw [List.mem_filter]
  constructor
  · exact fun ⟨hp,mark⟩ => ⟨(h.halo.mp hp).2,(test hp).mp mark⟩
  · rintro ⟨halo,mark⟩
    have hp := h.halo.mpr ⟨mark.1,halo⟩
    exact ⟨hp,(test hp).mpr mark⟩

/-- At 47 one of the two primes with an outer mark occurs in both
    halos. At 48 neither tile has any outer mark. -/
theorem causes (p : Point) :
    (narrow.graph.halo left47 p ∧ narrow.outer p ↔ p = (17,42)) ∧
    (narrow.graph.halo right47 p ∧ narrow.outer p ↔ p = (20,41) ∨ p = (17,42)) ∧
    ¬ (wide.graph.halo left48 p ∧ wide.outer p) ∧
    ¬ (wide.graph.halo right48 p ∧ wide.outer p) := by
  have a : west.points.filter (Drawing.outer 47) = [(17,42)] := by decide +kernel
  have b : east.points.filter (Drawing.outer 47) = [(20,41),(17,42)] := by decide +kernel
  have c : west.points.filter (Drawing.outer 48) = [] := by decide +kernel
  have d : east.points.filter (Drawing.outer 48) = [] := by decide +kernel
  rw [← west47.outer_sites,← east47.outer_sites,← west48.outer_sites,← east48.outer_sites,
    show narrow.R = 47 from rfl,show wide.R = 48 from rfl,a,b,c,d]
  simp

theorem labels :
    normSq (17,42) = 2053 ∧ normSq (20,41) = 2081 ∧
    west.label (17,42) = 3 ∧ east.label (17,42) = 2 ∧ east.label (20,41) = 4 := by
  decide +kernel

/-! ## Reading all 256 bytes, offsets starting at zero -/

def bytes (w : Packet.Wire) : List Nat := (List.range 256).map (Packet.read w)

theorem bytes_length (w : Packet.Wire) : (bytes w).length = 256 := by simp [bytes]

def leftBytes (mask : Nat) : List Nat :=
  [2,3,2,3, 1,2, 4,3,5, 1,4, 2,3,5] ++ List.replicate 182 0 ++
    [1] ++ List.replicate 15 0 ++ [mask] ++ List.replicate 43 0

def rightBytes (mask : Nat) : List Nat :=
  [2,3,3,3, 2,1, 2,3,4, 2,2,3, 1,2,4] ++ List.replicate 197 0 ++
    [mask] ++ List.replicate 43 0

theorem letters :
    bytes (wire narrow left47) = leftBytes 4 ∧
    bytes (wire narrow right47) = rightBytes 10 ∧
    bytes (wire wide left48) = leftBytes 0 ∧
    bytes (wire wide right48) = rightBytes 0 := by
  rw [west47.packet,east47.packet,west48.packet,east48.packet]
  decide +kernel

/-- Return every changed position with its old and new contents. -/
def changes (w z : Packet.Wire) : List (Nat × Nat × Nat) :=
  ((bytes w).zip (bytes z)).zipIdx.filterMap fun ((x,y),i) =>
    if x == y then none else some (i,x,y)

theorem single_byte :
    changes (wire narrow left47) (wire wide left48) = [(212,4,0)] ∧
    changes (wire narrow right47) (wire wide right48) = [(212,10,0)] := by
  obtain ⟨a,b,c,d⟩ := letters
  unfold changes
  rw [a,b,c,d]
  decide +kernel

/-- Skip the counts and earlier faces. The face order in the wire
    format is bottom, top, left, right. -/
def readFace (w : Packet.Wire) (f : Nat) : List Nat :=
  let pos := 4 + Packet.start (Packet.read w) f
  (List.range (Packet.read w f)).map fun k => Packet.read w (pos + k)

theorem readback :
    readFace (wire narrow left47) 3 = [2,3,5] ∧
    readFace (wire narrow right47) 2 = [2,2,3] ∧
    readFace (wire wide left48) 3 = [2,3,5] ∧
    readFace (wire wide right48) 2 = [2,2,3] := by
  rw [west47.packet,east47.packet,west48.packet,east48.packet]
  decide +kernel

end TileOp.Annulus.FourCut.Letters
