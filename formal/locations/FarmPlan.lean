import FarmScan

/-!
# How do we read the bytes without trusting the drawing?

Ask for one list of components in the halo and one on each strip.
We check each partition by growing a tree and testing for escapes.
The least point in a component gives its root. Keep only roots of
groups reaching a strip. This suffices here since we also check
that the marks at both circles are empty.

Compare the resulting drawing with the ideal emitter. Agreement
includes the order of the ports and the actual dense numbers on
them. Only then will we count bytes.
-/

namespace TileOp.Landings.Side
open Radial Local Ink
open Worked (Sites Groups Partition anchor vertical)

set_option Elab.async false

structure Plan where
  tile : field.Tile
  points : Sites
  groups : Groups
  ports : Grid.Face → Groups
  saved : List Nat

namespace Plan
variable (d : Plan)

instance (t : field.Tile) (f : Grid.Face) (p : Point) :
    Decidable (Grid.Strip 24 6 t.col t.row f p.1.toNat p.2.toNat) := by
  cases f <;> simp only [Grid.Strip,Grid.Halo,Grid.WideBand,Grid.Near] <;> infer_instance

def onFace (f : Grid.Face) (p : Point) :=
  decide (Grid.Strip 24 6 d.tile.col d.tile.row f p.1.toNat p.2.toNat)

def strip (f : Grid.Face) := d.points.filter (d.onFace f)

def visible (p : Point) :=
  [Grid.Face.bottom,.top,.left,.right].any fun f => d.onFace f p

def key (p : Point) := Bitmap.address (origin d.tile) 37 p

def rootAtPoint (p : Point) :=
  d.points.idxOf (anchor ((d.groups.find? fun g => g.contains p).getD []))

def mask := (List.range d.points.length).map fun i => d.saved.contains i

def name (p : Point) : Nat :=
  let i := d.rootAtPoint p
  if d.mask[i]? = some true then rank d.mask i + 1 else 0

def names (f : Grid.Face) := (d.ports f).map fun g => d.name (anchor g)

def entries (f : Grid.Face) := (d.ports f).map fun g => (· ∈ g)

def fields : Packet.Fields where
  count j := (d.ports (Annulus.face j)).length
  label j k := ((d.names (Annulus.face j))[k]?).getD 0
  inner := fun _ => false
  outer := fun _ => false
  status := if d.points.isEmpty then 2 else 0

structure Checked (G : Point → Prop) : Prop where
  halo : ∀ p, p ∈ d.points ↔ site field G d.tile p
  ordered : d.points.Pairwise (fun p q => d.key p < d.key q)
  indices : ∀ p ∈ d.points, d.points[d.points.idxOf p]? = some p
  components : Partition d.points (Edge (· ∈ d.points) 40) vertical d.groups
  least : ∀ g ∈ d.groups, ∀ p ∈ g,
    d.rootAtPoint p = d.points.idxOf (anchor g) ∧ d.rootAtPoint p ≤ d.points.idxOf p
  faces : ∀ f, Partition (d.strip f) (Edge (· ∈ d.strip f) 40) (Annulus.axes f) (d.ports f)
  unmarked : ∀ p ∈ d.points, ¬ field.innerTest p ∧ ¬ field.outerTest p
  keep : ∀ p ∈ d.points, d.visible p = true → d.rootAtPoint p ∈ d.saved
  used : ∀ i ∈ d.saved, ∃ p ∈ d.points, d.rootAtPoint p = i ∧ d.visible p = true

end Plan

variable {d : Plan} {G : Point → Prop} {p q : Point} {f : Grid.Face}

namespace Plan.Checked

private theorem unique {X : Type} {lt : X → X → Prop} {xs ys : List X}
    (strict : ∀ x y, lt x y → lt y x → False)
    (left : xs.Pairwise lt) (right : ys.Pairwise lt)
    (same : ∀ x, x ∈ xs ↔ x ∈ ys) : xs = ys := by
  classical
  have once (zs : List X) (ord : zs.Pairwise lt) (x : X) (mem : x ∈ zs) :
      zs.count x = 1 := by
    induction zs with
    | nil => contradiction
    | cons z zs ih =>
      obtain ⟨first,later⟩ := List.pairwise_cons.mp ord
      by_cases eq : z = x
      · subst z
        have absent : x ∉ zs := fun h => strict _ _ (first _ h) (first _ h)
        rw [List.count_cons_self,List.count_eq_zero_of_not_mem absent]
      · rw [List.count_cons_of_ne eq]
        exact ih later ((List.mem_cons.mp mem).resolve_left (Ne.symm eq))
  apply List.Perm.eq_of_sorted (fun _ _ _ _ a b => False.elim (strict _ _ a b)) left right
  apply List.perm_iff_count.mpr
  intro p
  by_cases mem : p ∈ xs
  · rw [once _ left p mem,once _ right p ((same p).mp mem)]
  · rw [List.count_eq_zero_of_not_mem mem,List.count_eq_zero_of_not_mem (mt (same p).mpr mem)]

private theorem sorted_sites {V : Point → Prop} (b : Bitmap V) :
    b.sites.Pairwise (fun p q => b.site p < b.site q) := by
  apply List.pairwise_iff_getElem.mpr
  intro i j hi hj lt
  obtain ⟨px,x⟩ := (b.sites_lookup _ _).mp (List.getElem?_eq_getElem hi)
  obtain ⟨py,y⟩ := (b.sites_lookup _ _).mp (List.getElem?_eq_getElem hj)
  rcases Nat.lt_trichotomy (b.site b.sites[i]) (b.site b.sites[j]) with less | same | more
  · exact less
  · unfold Bitmap.index at x y
    rw [same] at x
    omega
  · have reverse := rank_strict ((b.occupied _).mpr py) ((b.occupied _).mpr px) more
    unfold Bitmap.index at x y
    omega

variable (h : d.Checked G)
include h

theorem sites : ((layout field G).bits d.tile).sites = d.points := by
  let b := (layout field G).bits d.tile
  have base : field.base d.tile = origin d.tile := by
    unfold Annulus.base origin
    rw [six]
    rfl
  have width : field.pitch = 37 := by unfold Annulus.pitch; rw [six]; rfl
  have ord : d.points.Pairwise (fun p q => b.site p < b.site q) := by
    change d.points.Pairwise (fun p q =>
      Bitmap.address (field.base d.tile) field.pitch p < Bitmap.address (field.base d.tile) field.pitch q)
    rw [base,width]
    exact h.ordered
  exact unique (fun _ _ => Nat.lt_asymm) (sorted_sites b) ord
    (fun x => (b.sites_mem x).trans (h.halo x).symm)

private theorem index (hp : p ∈ d.points) :
    ((layout field G).bits d.tile).index p = d.points.idxOf p :=
  ((((layout field G).bits d.tile).sites_lookup p _).mp
    (by rw [h.sites]; exact h.indices p hp)).2

private theorem connected (hp : p ∈ d.points) (hq : q ∈ d.points) :
    root field G d.tile p = root field G d.tile q ↔ Reach (Edge (· ∈ d.points) 40) p q := by
  let b := (layout field G).bits d.tile
  have eq : site field G d.tile = (· ∈ d.points) := funext fun z => propext (h.halo z).symm
  rw [← eq]
  exact labels_iff (b.scan_pass field.bound) b.index_inj ((h.halo p).mp hp) ((h.halo q).mp hq)

private theorem compact (hp : p ∈ d.points) : root field G d.tile p = d.rootAtPoint p := by
  have block := h.components
  obtain ⟨g,hg,mem⟩ := List.mem_flatten.mp (block.covers.mem_iff.mp hp)
  have first := (block.least g hg).1
  have ha := block.covers.mem_iff.mpr (List.mem_flatten.mpr ⟨g,hg,first⟩)
  have start : p ∈ ((layout field G).bits d.tile).sites := h.sites.symm ▸ hp
  obtain ⟨z,hz,same,ranked,least⟩ := (layout field G).first_index field.bound d.tile p start
  have hz' : z ∈ d.points := h.sites ▸ hz
  have zmem := (block.exact _ hg _ mem z).mp ((h.connected hp hz').mp same)
  have earlier := least (anchor g) (h.sites.symm ▸ ha)
    ((h.connected hp ha).mpr ((block.exact _ hg _ mem _).mpr first))
  have le := h.least g hg z zmem
  rw [h.index hz',h.index ha] at earlier
  rw [root,ranked,h.index hz',(h.least g hg p mem).1]
  omega

omit h in
private theorem on_face (f : Grid.Face) (p : Point) :
    d.onFace f p = true ↔ (graph field G).strip d.tile f p := by
  change d.onFace f p = true ↔
    Grid.Strip 24 field.C d.tile.col d.tile.row f p.1.toNat p.2.toNat
  rw [six,Plan.onFace,decide_eq_true_eq]

omit h in
private theorem visible (p : Point) :
    d.visible p = true ↔ ∃ f, (graph field G).strip d.tile f p := by
  rw [Plan.visible,List.any_eq_true]
  constructor
  · rintro ⟨g,_,hit⟩
    exact ⟨g,(on_face (d := d) (G := G) g p).mp hit⟩
  · rintro ⟨g,hit⟩
    exact ⟨g,by cases g <;> simp,(on_face (d := d) (G := G) g p).mpr hit⟩

private theorem roots :
    (layout field G).rootMask field.innerTest field.outerTest d.tile = d.mask := by
  unfold Encoding.rootMask Plan.mask
  rw [h.sites]
  apply List.map_congr_left
  intro i _
  apply Bool.eq_iff_iff.mpr
  simp only [List.any_eq_true,decide_eq_true_eq,List.contains_iff_mem]
  constructor
  · rintro ⟨z,hz,rfl,mark⟩
    have showPort : ∃ f, (graph field G).strip d.tile f z :=
      (mark.resolve_left (h.unmarked z hz).1).resolve_left (h.unmarked z hz).2
    have keep := h.keep z hz ((visible (d := d) (G := G) z).mpr showPort)
    rwa [← h.compact hz] at keep
  · intro mem
    obtain ⟨z,hz,eq,port⟩ := h.used i mem
    exact ⟨z,hz,(h.compact hz).trans eq,.inr (.inr ((visible (d := d) (G := G) z).mp port))⟩

private theorem dense (hp : p ∈ d.points) :
    label field G field.innerTest field.outerTest d.tile p = d.name p := by
  rw [label,Encoding.dense,h.roots,h.compact hp]
  rfl

private theorem strip :
    p ∈ d.strip f ↔ (graph field G).point p ∧ (graph field G).strip d.tile f p := by
  rw [Plan.strip,List.mem_filter,h.halo,on_face (G := G)]
  exact ⟨fun ⟨x,y⟩ => ⟨x.1,y⟩,fun ⟨x,y⟩ => ⟨⟨x,(valid field G).strip_inside _ _ _ y⟩,y⟩⟩

private theorem strip_edges (f : Grid.Face) :
    (graph field G).induced ((graph field G).strip d.tile f) = Edge (· ∈ d.strip f) 40 := by
  have eq : (fun z => (graph field G).point z ∧ (graph field G).strip d.tile f z) =
      (· ∈ d.strip f) := funext fun _ => propext h.strip.symm
  rw [Local.clip _ (K := field.K) rfl,eq]
  rfl

/-- The lists of ports are *ordered* lists of components. -/
private theorem ordered_ports (f : Grid.Face) :
    (graph field G).Ordered d.tile f (Annulus.axes f) (d.entries f) := by
  have part := h.faces f
  constructor
  · intro pred
    rw [Plan.entries,List.mem_map]
    constructor
    · rintro ⟨g,hg,rfl⟩
      have mem := (part.least g hg).1
      have place := h.strip.mp (part.covers.mem_iff.mpr (List.mem_flatten.mpr ⟨g,hg,mem⟩))
      have eq : (· ∈ g) =
          Reach ((graph field G).induced ((graph field G).strip d.tile f)) (anchor g) := by
        rw [h.strip_edges]
        exact funext fun _ => propext (part.exact _ hg _ mem _).symm
      exact ⟨⟨d.tile,f,_,_,place.1,place.2,eq⟩,rfl,rfl,rfl⟩
    · rintro ⟨u,ht,hf,rfl⟩
      obtain ⟨x,hx,onFace,eq⟩ := u.component
      rw [ht,hf] at onFace eq
      have mem := h.strip.mpr ⟨hx,onFace⟩
      obtain ⟨g,hg,hg'⟩ := List.mem_flatten.mp (part.covers.mem_iff.mp mem)
      refine ⟨g,hg,?_⟩
      rw [eq,h.strip_edges]
      exact funext fun _ => propext (part.exact _ hg _ hg' _).symm
  · rw [Plan.entries,List.pairwise_map]
    exact part.ordered

theorem entries (f : Grid.Face) : (layout field G).entries d.tile f = d.entries f := by
  have std : (graph field G).Ordered d.tile f
      (Survey.relative (Annulus.axes f) (field.reference d.tile f)) ((layout field G).entries d.tile f) :=
    (layout field G).ordered (valid field G) rfl d.tile f
  have ord := std.2
  rw [Survey.before_relative] at ord
  exact unique (Survey.before_asymm _) ord (h.ordered_ports f).2
    (fun p => (std.1 p).trans ((h.ordered_ports f).1 p).symm)

private theorem value (f : Grid.Face) (k : Nat) :
    ((layout field G).densify field.innerTest field.outerTest (valid field G)).value
      d.tile f k = ((d.names f)[k]?).getD 0 := by
  classical
  let B := (layout field G).densify field.innerTest field.outerTest (valid field G)
  have tab : B.entries d.tile f = d.entries f := h.entries f
  change B.value d.tile f k = _
  by_cases used : ∃ n, B.row d.tile f k n
  · obtain ⟨n,row⟩ := used
    have val := ((B.value_iff (valid field G) rfl d.tile f k n).mpr row).2
    obtain ⟨u,ht,hf,slot,rfl⟩ := row
    have pos := B.position u
    rw [ht,hf,slot,tab,Plan.entries,List.getElem?_map] at pos
    obtain ⟨g,atSlot,mem⟩ := Option.map_eq_some_iff.mp pos
    have hg := List.mem_of_getElem? atSlot
    have first := ((h.faces f).least g hg).1
    have inside : u.members (anchor g) := by rw [← mem]; exact first
    have place := (h.faces f).covers.mem_iff.mpr (List.mem_flatten.mpr ⟨g,hg,first⟩)
    have hp : anchor g ∈ d.points := (List.mem_filter.mp place).1
    have member := (graph field G).group_mem inside
    have same := (halo_label (graph field G) (valid field G) rfl field.bound u
      (B.bits u.tile) (B.member u) ((graph field G).group_valid (valid field G) member)).mpr member
    have tag : B.name u = label field G field.innerTest field.outerTest u.tile (anchor g) :=
      congrArg (B.rename u.tile) same
    rw [val,tag,ht,h.dense hp,Plan.names,List.getElem?_map,atSlot]
    rfl
  · have unused : (B.entries d.tile f).length ≤ k :=
      Nat.le_of_not_gt (mt (B.row_count (valid field G) rfl d.tile f k).mpr used)
    rw [tab,Plan.entries,List.length_map] at unused
    rw [Encoding.value,dif_neg used,Plan.names,List.getElem?_map,List.getElem?_eq_none unused]
    rfl

private theorem blank (J : Point → Prop) (clear : ∀ p ∈ d.points, ¬ J p) :
    (layout field G).markBit field.innerTest field.outerTest J d.tile = fun _ => false := by
  funext j
  apply Bool.eq_false_iff.mpr
  rw [ne_eq,Encoding.markBit_iff,h.sites]
  rintro ⟨p,hp,yes,_⟩
  exact clear p hp yes

theorem retained :
    Ink.number field G field.innerTest field.outerTest d.tile = d.mask.count true :=
  congrArg (List.count true) h.roots

theorem packet :
    letter field G field.innerTest field.outerTest (fun _ => True) d.tile =
      Packet.encode d.fields := by
  let A := layout field G
  let I := field.innerTest
  let O := field.outerTest
  have ok := (accepted (G := G) d.tile I O (fun _ => True)).mpr trivial
  have emit := A.emit_valid I O (valid field G) Annulus.face (fun _ => True) d.tile ok
  have counts : (fun j => (A.entries d.tile (Annulus.face j)).length) =
      (fun j => (d.ports (Annulus.face j)).length) := by
    funext j
    rw [h.entries,Plan.entries,List.length_map]
  have values : (fun j => (A.densify I O (valid field G)).value d.tile (Annulus.face j)) =
      (fun j k => ((d.names (Annulus.face j))[k]?).getD 0) :=
    funext fun _ => funext fun _ => h.value _ _
  have noI := h.blank I (fun p hp => (h.unmarked p hp).1)
  have noO := h.blank O (fun p hp => (h.unmarked p hp).2)
  unfold letter
  rw [emit,Encoding.fields,Plan.fields,counts,values,noI,noO,Encoding.statusByte,h.sites]

end Plan.Checked
end TileOp.Landings.Side
