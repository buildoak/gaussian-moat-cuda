import TileOp.FourCut
import TileOp.Worked

/-!
# Why can't I slide one tower up by a unit?

Take the wider of the two little annuli, with radii 35 and 48,
side 5 and jump 2. The left and right squares start at x = 20 and
x = 25. Put both bottoms at y = 30, then raise just the left one.

Both farmers still have four entries. Even the two ports in third
place have the same number of primes. What happens if I join them?

The shifted square is a proposed change of geometry. It is deliberately
outside the snapped grid of §4. We use exact primes throughout.
-/

namespace TileOp.Slide
open Radial Worked Annulus.FourCut

/-! ## Check the proposed lists against every prime in the rectangles -/

/-- Horizontal bounds a through b, inclusive. The square starts at
    height y. Its halo extends two units past each end of the side. -/
def box (a b y : Int) : Sites :=
  Annulus.FourCut.sites.filter fun p =>
    decide (a ≤ p.1 ∧ p.1 ≤ b ∧ y-2 ≤ p.2 ∧ p.2 ≤ y+7)

theorem box_iff (a b y : Int) (p : Point) :
    p ∈ box a b y ↔ Ring (Oct GPrime) 35 48 p ∧
      a ≤ p.1 ∧ p.1 ≤ b ∧ y-2 ≤ p.2 ∧ p.2 ≤ y+7 := by
  rw [box,List.mem_filter,decide_eq_true_eq,sites_iff]
  rfl

def A : Sites := [(25,28)]
def B : Sites := [(23,30),(23,32)]
def C : Sites := [(26,31),(27,32)]
def D : Sites := [(24,35),(26,35)]
def E : Sites := [(23,38),(25,38)]

/-- In the left halo D can walk to the inner collar. In the right
    halo C can walk to the outer one. Each list starts at its first
    point in (y,x) order and adds a neighbour at each step. -/
def fromI : Sites := [(20,31),(20,33),(21,34),(22,35)] ++ D
def toO : Sites := C ++ [(28,33),(29,34),(29,36),(28,37),(30,37)]

structure Row where
  y : Int
  ports : Groups
  left : Groups
  right : Groups

def lower : Row where
  y := 30
  ports := [A,B,C,D]
  left := [A,B,fromI,C,[(18,35),(19,36),(18,37)]]
  right := [A,B,[(29,30),(30,31)],toO,[(32,33)],D]

def raised : Row where
  y := 31
  ports := [B,C,D,E]
  left := [B,fromI,C,[(18,35),(19,36),(18,37)],E]
  right := [B,[(29,30),(30,31)],toO,[(32,33)],D,E]

def rows := [lower,raised]

def jumps (a b y : Int) := Edge (· ∈ box a b y) 4

variable {r : Row} {p q : Point} {g : Sites}

theorem partitions (hr : r ∈ rows) :
    Partition (box 23 27 r.y) (jumps 23 27 r.y) vertical r.ports ∧
    Partition (box 18 27 r.y) (jumps 18 27 r.y) vertical r.left ∧
    Partition (box 23 32 r.y) (jumps 23 32 r.y) vertical r.right := by
  have test : ∀ t ∈ rows,
      valid (box 23 27 t.y) (near 4) vertical t.ports = true ∧
      valid (box 18 27 t.y) (near 4) vertical t.left = true ∧
      valid (box 23 32 t.y) (near 4) vertical t.right = true := by decide +kernel
  obtain ⟨s,l,h⟩ := test r hr
  exact ⟨certify_jumps s,certify_jumps l,certify_jumps h⟩

/-- The actual halo intersection after the slide has just three
    components. Both C and D are still present on both sides. -/
theorem overlap :
    let left := box 18 27 raised.y
    let right := box 23 32 lower.y
    Partition (left.filter fun p => decide (p ∈ right))
      (Edge (fun p => p ∈ left ∧ p ∈ right) 4) vertical [B,C,D] := by
  let left := box 18 27 raised.y
  let right := box 23 32 lower.y
  have common : (fun p => p ∈ left ∧ p ∈ right) =
      (· ∈ left.filter fun p => decide (p ∈ right)) := by
    funext p
    simp only [List.mem_filter,decide_eq_true_eq]
  dsimp only
  rw [common]
  exact certify_jumps (by decide +kernel)

/-- Four entries in each list. The two third entries both contain
    two primes. The other entries need not have equal sizes. -/
theorem sizes :
    lower.ports.map List.length = [1,2,2,2] ∧
    raised.ports.map List.length = [2,2,2,2] ∧
    lower.ports[2]? = some C ∧ raised.ports[2]? = some D ∧
    (∀ r ∈ rows, C ∈ r.ports ∧ D ∈ r.ports) := by decide +kernel

theorem gap :
    (∀ p ∈ C, ∀ q ∈ D, 10 ≤ distSq p q) ∧
    (27,32) ∈ C ∧ (26,35) ∈ D ∧ distSq (27,32) (26,35) = 10 := by decide +kernel

/-- No halo group is dropped. With side 5 and margin 2 the two
    vertical face strips already cover every integer column. -/
theorem visible {x y : Int} (h : p ∈ box (x-2) (x+7) y) :
    p ∈ box (x-2) (x+2) y ∨ p ∈ box (x+3) (x+7) y := by
  rw [box_iff] at h
  rw [box_iff,box_iff]
  rcases h with ⟨site,lo,hi,rest⟩
  by_cases side : p.1 ≤ x+2
  · exact .inl ⟨site,lo,side,rest⟩
  · exact .inr ⟨site,by omega,hi,rest⟩

def label (gs : Groups) (p : Point) := gs.findIdx (fun h => h.contains p) + 1

def face (gs ports : Groups) := ports.map fun g => label gs (anchor g)

theorem labels :
    face lower.left lower.ports = [1,2,4,3] ∧
    face lower.right lower.ports = [1,2,4,6] ∧
    face raised.left raised.ports = [1,3,2,5] ∧
    face raised.right raised.ports = [1,3,5,6] ∧
    ∀ t ∈ rows, ∀ gs ∈ [t.left,t.right], ∀ g ∈ t.ports, ∀ p ∈ g,
      label gs p = label gs (anchor g) := by decide +kernel

/-! ## Which port gets which mark? -/

def reaches (a b y : Int) (p : Point) (mark : Point → Prop) :=
  ∃ q, mark q ∧ Reach (jumps a b y) p q

private def painted (gs : Groups) (test : Point → Bool) :=
  (gs.filter fun h => h.any test).flatten

private theorem read_mark {a b y : Int} {gs : Groups}
    {test : Point → Bool} {mark : Point → Prop}
    (part : Partition (box a b y) (jumps a b y) vertical gs)
    (hp : p ∈ box a b y) (spec : ∀ q ∈ box a b y, test q = true ↔ mark q) :
    reaches a b y p mark ↔ p ∈ painted gs test := by
  have site {g : Sites} (hg : g ∈ gs) {z : Point} (hz : z ∈ g) : z ∈ box a b y :=
    part.covers.mem_iff.mpr (List.mem_flatten.mpr ⟨g,hg,hz⟩)
  simp only [painted,List.mem_flatten,List.mem_filter,List.any_eq_true]
  constructor
  · rintro ⟨q,hit,walk⟩
    obtain ⟨g,hg,atP⟩ := List.mem_flatten.mp (part.covers.mem_iff.mp hp)
    have atQ := (part.exact g hg p atP q).mp walk
    exact ⟨g,⟨hg,q,atQ,(spec q (site hg atQ)).mpr hit⟩,atP⟩
  · rintro ⟨g,⟨hg,q,atQ,hit⟩,atP⟩
    exact ⟨q,(spec q (site hg atQ)).mp hit,(part.exact g hg p atP q).mpr atQ⟩

private def inner (p : Point) := decide (SqrtSumLE (normSq p) (35^2) 4)
private def outer (p : Point) := decide (SqrtSumLE (48^2) (normSq p) 4)

private theorem inner_ok (a b y : Int) (p : Point) (h : p ∈ box a b y) :
    inner p = true ↔ wide.inner p := by
  rw [inner,decide_eq_true_eq]
  exact ⟨fun mark => ⟨((box_iff _ _ _ _).mp h).1,mark⟩,And.right⟩

private theorem outer_ok (a b y : Int) (p : Point) (h : p ∈ box a b y) :
    outer p = true ↔ wide.outer p := by
  rw [outer,decide_eq_true_eq]
  exact ⟨fun mark => ⟨((box_iff _ _ _ _).mp h).1,mark⟩,And.right⟩

/-- At either height every member of D sees the inner collar on the
    left and every member of C sees the outer collar on the right.
    These are all the marks on the two lists. -/
theorem marks (hr : r ∈ rows) (hg : g ∈ r.ports) (hp : p ∈ g) :
    (reaches 18 27 r.y p wide.inner ↔ g = D) ∧
    (reaches 23 32 r.y p wide.outer ↔ g = C) ∧
    ¬ reaches 18 27 r.y p wide.outer ∧
    ¬ reaches 23 32 r.y p wide.inner := by
  have test : ∀ t ∈ rows, ∀ port ∈ t.ports, ∀ x ∈ port,
      x ∈ box 18 27 t.y ∧ x ∈ box 23 32 t.y ∧
      (x ∈ painted t.left inner ↔ port = D) ∧
      (x ∈ painted t.right outer ↔ port = C) ∧
      x ∉ painted t.left outer ∧ x ∉ painted t.right inner := by
    set_option synthInstance.maxSize 256 in decide +kernel
  obtain ⟨inL,inR,result⟩ := test r hr g hg p hp
  obtain ⟨_,l,h⟩ := partitions hr
  rwa [read_mark l inL (inner_ok _ _ _),read_mark h inR (outer_ok _ _ _),
    read_mark l inL (outer_ok _ _ _),read_mark h inR (inner_ok _ _ _)]

theorem paths (hr : r ∈ rows) :
    wide.inner (20,31) ∧ wide.outer (29,36) ∧
    (∀ p ∈ D, Reach (jumps 18 27 r.y) (20,31) p) ∧
    (∀ q ∈ C, Reach (jumps 23 32 r.y) q (29,36)) := by
  have test : ∀ t ∈ rows, fromI ∈ t.left ∧ toO ∈ t.right := by decide +kernel
  have west : ∀ p ∈ D, p ∈ fromI := by decide
  have east : ∀ q ∈ C, q ∈ toO := by decide
  obtain ⟨_,l,h⟩ := partitions hr
  refine ⟨⟨(sites_iff _).mp (by decide),by decide⟩,
    ⟨(sites_iff _).mp (by decide),by decide⟩,?_,?_⟩
  · exact fun p hp => (l.exact fromI (test r hr).1 _ (by decide) p).mpr (west p hp)
  · exact fun q hq => (h.exact toO (test r hr).2 q (east q hq) _).mpr (by decide)

/-! ## Join the first to the first, the second to the second, ... -/

/-- Give each halo its own copy of a point. The only way from one copy
    of the graph to the other is via an entry in the two lists. -/
inductive Copy where
  | west : Point → Copy
  | east : Point → Copy

def point : Copy → Point
  | .west x | .east x => x

/-- The proposed shortcut. An entry represents a connected port, so
    joining two entries lets us pass between any two of their members. -/
def pair (left right : Row) (x y : Point) :=
  ∃ i : Nat, ∃ s t : Sites, left.ports[i]? = some s ∧ right.ports[i]? = some t ∧
    x ∈ s ∧ y ∈ t

def link (left right : Row) : Copy → Copy → Prop
  | .west x,.west y => jumps 18 27 left.y x y
  | .east x,.east y => jumps 23 32 right.y x y
  | .west x,.east y => pair left right x y
  | .east x,.west y => pair left right y x

def reports (left right : Row) :=
  Crossing (link left right) (wide.inner ∘ point) (wide.outer ∘ point)

private theorem local_edge {a b y : Int} (e : jumps a b y p q) : wide.graph.edge p q :=
  ⟨((box_iff _ _ _ _).mp e.1).1,((box_iff _ _ _ _).mp e.2.1).1,e.2.2⟩

private theorem same_port (hr : r ∈ rows) (bridge : pair r r p q) :
    Reach wide.graph.edge p q := by
  obtain ⟨i,s,t,atL,atR,hp,hq⟩ := bridge
  have eq : s = t := Option.some.inj (atL.symm.trans atR)
  subst t
  have walk := ((partitions hr).1.exact s (List.mem_of_getElem? atL) p hp q).mpr hq
  exact walk.mono (fun _ _ => local_edge)

/-- If both bottoms are at the same height, even a walk going back
    and forth any number of times projects to an actual walk. -/
theorem aligned (hr : r ∈ rows) : ¬ reports r r := by
  rintro ⟨a,b,first,last,walk⟩
  apply no_span
  apply (gaussian_crosses_iff_octant 4 35 48).mpr
  refine ⟨point a,point b,first,last,walk.map point ?_⟩
  intro x y e
  cases x <;> cases y
  · exact Reach.single (local_edge e)
  · exact same_port hr e
  · exact (same_port hr e).symm wide.valid.symm
  · exact Reach.single (local_edge e)

/-- Pairing by position now joins components that cannot be joined
    even if the impala has the whole octant annulus at its disposal. -/
theorem third (hp : p ∈ D) (hq : q ∈ C) :
    pair raised lower p q ∧ ¬ Reach wide.graph.edge p q := by
  refine ⟨⟨2,D,C,rfl,rfl,hp,hq⟩,?_⟩
  intro middle
  obtain ⟨src,dst,west,east⟩ := paths (r := lower) (by simp [rows])
  apply no_span
  apply (gaussian_crosses_iff_octant 4 35 48).mpr
  exact ⟨_,_,src,dst,((west p hp).mono fun _ _ => local_edge).trans
    (middle.trans ((east q hq).mono fun _ _ => local_edge))⟩

/-- The spurious crossing uses the two closest points of D and C. -/
theorem shifted : reports raised lower := by
  obtain ⟨src,_,west,_⟩ := paths (r := raised) (by simp [rows])
  obtain ⟨_,dst,_,east⟩ := paths (r := lower) (by simp [rows])
  have arrive := west (26,35) (by decide)
  have depart := east (27,32) (by decide)
  have fake : link raised lower (.west (26,35)) (.east (27,32)) :=
    (third (p := (26,35)) (q := (27,32)) (by decide) (by decide)).1
  exact ⟨.west (20,31),.east (29,36),src,dst,
    ((arrive.map Copy.west (fun _ _ e => Reach.single e)).step fake).trans
      (depart.map Copy.east (fun _ _ e => Reach.single e))⟩

theorem false_positive :
    ¬ reports lower lower ∧ reports raised lower ∧ ¬ reports raised raised ∧ ¬ wide.crossing :=
  ⟨aligned (by simp [rows]),shifted,aligned (by simp [rows]),no_span⟩

end TileOp.Slide
