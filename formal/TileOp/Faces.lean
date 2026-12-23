import TileOp.ThreeRows
import TileOp.Interface

/-!
# Which identification can we erase? (§E.5)

Use exactly the ports, groups, whole-group marks and bridges of the paper.
Keep the equalities within each face. The four readings of the reports
differ only in the equalities between faces. The two terminals account
for every possible change of group through equal marks.
-/
namespace TileOp.ThreeRows.Faces

open Radial
set_option maxRecDepth 8192
set_option maxHeartbeats 4000000

def ring : Annulus :=
  ⟨4,45,57,5,by decide,by decide,by decide,
    by change 2 * Grid.floorRoot 4 < 5
       rw [Annulus.margin_eq (n := 4) (c := 2) (by decide) (by decide)]
       decide, by decide⟩

private theorem margin : ring.C = 2 := Annulus.margin_eq (by decide) (by decide)

abbrev G := ring.graph
abbrev Port := G.Port
abbrev Rule := Port → Port → Prop

/-- A bridge is always available. For an internal step, compare the two
    group names only on the same face or when the rule permits it. -/
def edge (allow : Rule) (p q : Port) : Prop :=
  G.bridge p q ∨ (G.sameGroup p q ∧ (p.face = q.face ∨ allow p q))

def reported (allow : Rule) : Prop :=
  Reach (Interface.augmented (edge allow) (G.mark inn) (G.mark out))
    Interface.Site.inside Interface.Site.outside

def split : Rule := fun _ _ => False
def whole : Rule := fun _ _ => True

private def baseRow (j : Nat) : Grid.Face → Nat
  | .bottom => j-1
  | _ => j

private def base (p : Port) := baseRow p.tile.row p.face

private theorem aligned (t u : ring.Tile) (f g : Grid.Face) (o : Grid.Opposite t f u g) :
    baseRow t.row f = baseRow u.row g := by
  cases f <;> cases g <;> simp [Grid.Opposite,baseRow] at o ⊢ <;> omega

private theorem confined {p : Port} {x : Point} (h : G.group p x) : window (base p) x := by
  obtain ⟨pt,box⟩ := G.group_valid ring.valid h
  have a : 0 ≤ x.1 := pt.1.2.1
  have b : x.1 ≤ x.2 := pt.1.2.2
  change Grid.Halo 5 ring.C p.tile.col p.tile.row x.1.toNat x.2.toNat at box
  rw [margin] at box
  have y := box.2
  unfold Grid.WideBand at y
  unfold window base
  cases p.face <;> simp only [baseRow] <;> omega

private theorem conserve {p q : Port} (h : Reach (edge split) p q) :
    base p = base q ∧ Reach G.portEdge p q := by
  induction h with
  | refl => exact ⟨rfl,.refl⟩
  | @step u v _ e ih =>
    rcases e with b | ⟨g,h|h⟩
    · exact ⟨ih.1.trans (aligned _ _ _ _ b.1),ih.2.step (.inr b)⟩
    · exact ⟨ih.1.trans (by unfold base; rw [g.1,h]),ih.2.trans (G.group_walk g)⟩
    · exact False.elim h

/-- Splitting the faces of every tile loses the crossing even with the original marks. -/
theorem lost : ¬reported split := by
  intro yes
  obtain ⟨p,q,⟨x,a,u⟩,⟨y,b,v⟩,w⟩ := (Interface.terminals _ _ _).mp yes
  obtain ⟨same,path⟩ := conserve w
  apply no_pair (base p) a b (confined u) _ (G.descend ring.valid u v path)
  rw [same]
  exact confined v

private def low : ring.Tile := ⟨4,8,23,40, by unfold Grid.InOctant Grid.Band ring; decide⟩
private def middle : ring.Tile := ⟨4,9,20,47, by unfold Grid.InOctant Grid.Band ring; decide⟩
private def high : ring.Tile := ⟨4,10,20,53, by unfold Grid.InOctant Grid.Band ring; decide⟩

/-- Port identity uses the actual jump endpoints in the two strips. -/
def selected (p q : Port) : Prop :=
  p.tile = middle ∧ p.face = .bottom ∧ p.members (20,47) ∧
  q.tile = middle ∧ q.face = .top ∧ q.members (20,49)

def one : Rule := fun p q => selected p q ∨ selected q p

/-- Forget only the connections between faces of (4,9). -/
def skip : Rule := fun p q => p.tile ≠ middle ∧ q.tile ≠ middle

private theorem bridgeAt {x : Point} {t u : ring.Tile} {f g : Grid.Face}
    (pt : site x) (strip : Grid.Strip 5 2 t.col t.row f x.1.toNat x.2.toNat)
    (opp : Grid.Opposite t f u g) :
    ∃ p q : Port, p.tile = t ∧ p.face = f ∧ p.members x ∧ q.tile = u ∧
      q.face = g ∧ q.members x ∧ G.bridge p q := by
  have hs : G.strip t f x := by
    change Grid.Strip 5 ring.C t.col t.row f x.1.toNat x.2.toNat
    rw [margin]
    exact strip
  obtain ⟨p,a,b,c⟩ := G.port_exists pt hs
  have op : G.opposite p.tile p.face u g := by rw [a,b]; exact opp
  obtain ⟨q,d,e,l,_⟩ := G.copy_port ring.valid p op
  exact ⟨p,q,a,b,c,d,e,l.2 ▸ c,l⟩

private theorem carry {t : ring.Tile} {j : Nat} (col : t.col = 4) (row : t.row = j)
    {p : Port} (tile : p.tile = t) {x y : Point} (m : p.members x)
    (w : Reach (Edge (halo j) 4) x y) : G.group p y := by
  have covers (z : Point) (h : halo j z) : G.halo t z := by
    change Grid.Halo 5 ring.C t.col t.row z.1.toNat z.2.toNat
    rw [col,row,margin]
    unfold Grid.Halo Grid.WideBand
    unfold halo at h
    omega
  rw [G.group_at ring.valid (G.group_mem m),tile]
  exact w.mono fun _ _ e => ⟨covers _ e.1,covers _ e.2.1,e.1.1,e.2.1.1,e.2.2⟩

private theorem arrive {p : Port} (t : p.tile = low) (x : p.members (20,47)) :
    G.mark inn p := by
  refine ⟨(23,40),three.1,carry (j := 8) rfl rfl t x ?_⟩
  exact three.2.2.1.symm (edge_symm _ _)

private theorem enough (r : Rule) (h : ∀ p q, selected p q → r p q) : reported r := by
  have first := three.2.2.2.1
  obtain ⟨a,b,ta,_,ma,tb,fb,mb,ab⟩ := bridgeAt (t:=low) (u:=middle)
    (f:=.top) (g:=.bottom) first.1.1
    (by unfold Grid.Strip Grid.Halo Grid.WideBand Grid.Near low; decide) ⟨rfl,rfl⟩
  obtain ⟨c,d,tc,fc,mc,td,_,md,cd⟩ := bridgeAt (t:=middle) (u:=high)
    (f:=.top) (g:=.bottom) first.2.1.1
    (by unfold Grid.Strip Grid.Halo Grid.WideBand Grid.Near middle; decide) ⟨rfl,rfl⟩
  have atEnd := carry (j:=10) rfl rfl td md three.2.2.2.2
  have step := carry (j:=9) rfl rfl tb mb (Reach.single first)
  have group := G.group_overlap ring.valid (tb.trans tc.symm) step (G.group_mem mc)
  have bc : edge r b c := .inr ⟨group,.inr (h _ _ ⟨tb,fb,mb,tc,fc,mc⟩)⟩
  apply (Interface.terminals _ _ _).mpr
  exact ⟨a,d,arrive ta ma,⟨_,three.2.1,atEnd⟩,((Reach.single (.inl ab)).step bc).step (.inl cd)⟩

theorem all_letters : reported whole := enough whole (fun _ _ _ => trivial)

theorem restore : reported one := enough one (fun _ _ h => .inl h)

private def westLow : ring.Tile := ⟨3,8,20,41, by unfold Grid.InOctant Grid.Band ring; decide⟩
private def westMiddle : ring.Tile := ⟨3,9,20,47, by unfold Grid.InOctant Grid.Band ring; decide⟩
private def westHigh : ring.Tile := ⟨3,10,20,53, by unfold Grid.InOctant Grid.Band ring; decide⟩

private theorem across {x y : Point} {p q : Port} {t : ring.Tile}
    (tp : p.tile = t) (tq : q.tile = t) (west : t.col = 3)
    (a : p.members x) (b : q.members y) (w : Reach (G.induced (G.halo t)) x y) :
    edge skip p q := by
  have move : G.group p y := by
    rw [G.group_at ring.valid (G.group_mem a),tp]
    exact w
  have neq : t ≠ middle := by
    intro h
    have no : middle.col = 3 := h ▸ west
    contradiction
  exact .inr ⟨G.group_overlap ring.valid (tp.trans tq.symm) move (G.group_mem b),
    .inr ⟨tp ▸ neq,tq ▸ neq⟩⟩

private theorem fits (t : ring.Tile) (p : Point)
    (h : Grid.Halo 5 2 t.col t.row p.1.toNat p.2.toNat) : G.halo t p := by
  change Grid.Halo 5 ring.C t.col t.row p.1.toNat p.2.toNat
  rwa [margin]

/-- The same walk survives when only the middle tile has its faces split.
    Hand over twice at (20,47) and once at (20,49), via column 3. -/
theorem detour : reported skip := by
  have jump := three.2.2.2.1
  obtain ⟨a,b,ta,_,ma,tb,_,mb,ab⟩ := bridgeAt (t:=low) (u:=westLow)
    (f:=.left) (g:=.right) jump.1.1
    (by unfold Grid.Strip Grid.Halo Grid.WideBand Grid.Near low; decide) ⟨rfl,rfl⟩
  obtain ⟨c,d,tc,_,mc,td,_,md,cd⟩ := bridgeAt (t:=westLow) (u:=westMiddle)
    (f:=.top) (g:=.bottom) jump.1.1
    (by unfold Grid.Strip Grid.Halo Grid.WideBand Grid.Near westLow; decide) ⟨rfl,rfl⟩
  obtain ⟨e,f,te,_,me,tf,_,mf,ef⟩ := bridgeAt (t:=westMiddle) (u:=westHigh)
    (f:=.top) (g:=.bottom) jump.2.1.1
    (by unfold Grid.Strip Grid.Halo Grid.WideBand Grid.Near westMiddle; decide) ⟨rfl,rfl⟩
  have bc := across tb tc rfl mb mc .refl
  have de : edge skip d e := by
    apply across td te rfl md me
    apply Reach.single
    have hd := (G.group_valid ring.valid (G.group_mem md)).2
    have he := (G.group_valid ring.valid (G.group_mem me)).2
    rw [td] at hd
    rw [te] at he
    exact ⟨hd,he,jump.1.1,jump.2.1.1,jump.2.2⟩
  have last : G.group f (20,53) := by
    rw [G.group_at ring.valid (G.group_mem mf),tf]
    have v : G.halo westHigh (20,49) := fits _ _ (by unfold Grid.Halo Grid.WideBand westHigh; decide)
    have w : G.halo westHigh (20,51) := fits _ _ (by unfold Grid.Halo Grid.WideBand westHigh; decide)
    have z : G.halo westHigh (20,53) := fits _ _ (by unfold Grid.Halo Grid.WideBand westHigh; decide)
    refine Reach.step (b := (20,51)) (Reach.single ⟨v,w,?_⟩) ⟨w,z,?_⟩
    all_goals change Edge site 4 _ _; unfold Edge site Ring Oct; decide
  apply (Interface.terminals _ _ _).mpr
  refine ⟨a,f,arrive ta ma,⟨_,three.2.1,last⟩,?_⟩
  exact ((((Reach.single (.inl ab)).step bc).step (.inl cd)).step de).step (.inl ef)

end TileOp.ThreeRows.Faces
