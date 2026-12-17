import TileOp.Ports

/-!
# Contracting the port graph

A host node is the pair of an active tile and a halo group to which at least
one of its ports refers. The two marks are defined on the group. Their
witnesses need not occur in the strip from which a port was constructed.
-/

namespace TileOp.Survey
variable {P T F : Type} (D : Survey P T F)

/-- The representation witness excludes stored flags of portless groups.
    No neighbour is required, so ports on exposed faces are retained. -/
structure Host where
  tile : T
  members : P → Prop
  represented : ∃ p : D.Port, p.tile = tile ∧ D.group p = members

def hostOf (p : D.Port) : D.Host := ⟨p.tile, D.group p, p, rfl, rfl⟩

def hostMark (I : P → Prop) (a : D.Host) : Prop := ∃ x, I x ∧ a.members x

def hostEdge (a b : D.Host) : Prop :=
  ∃ p q, D.hostOf p = a ∧ D.hostOf q = b ∧ D.bridge p q

/-- A frontier slot may be one of several references to the same host node. -/
def hostRight (right : F → Prop) (a : D.Host) : Prop :=
  ∃ p, D.hostOf p = a ∧ right p.face

variable {p q : D.Port} {a b : D.Host}

theorem host_ext (tile : a.tile = b.tile) (members : a.members = b.members) : a = b := by
  cases a
  cases b
  simp only at tile members
  cases tile
  cases members
  rfl

theorem host_surj (a : D.Host) : ∃ p, D.hostOf p = a := by
  obtain ⟨p, ht, hg⟩ := a.represented
  exact ⟨p, D.host_ext ht hg⟩

theorem host_eq_iff : D.hostOf p = D.hostOf q ↔ D.sameGroup p q :=
  ⟨fun e => ⟨congrArg Host.tile e, congrArg Host.members e⟩,
   fun e => D.host_ext e.1 e.2⟩

theorem host_mark (I : P → Prop) (p : D.Port) :
    D.hostMark I (D.hostOf p) ↔ D.mark I p := Iff.rfl

theorem host_symm (h : D.Valid) : ∀ a b, D.hostEdge a b → D.hostEdge b a := by
  rintro _ _ ⟨p, q, hp, hq, bridge⟩
  exact ⟨q, p, hq, hp, D.bridge_symm h bridge⟩

theorem host_adjacent (col : T → Nat) (right : F → Prop)
    (step : ∀ t f u g, D.opposite t f u g → col t < col u → col t + 1 = col u ∧ right f) :
    ∀ a b, D.hostEdge a b → col a.tile < col b.tile →
      col a.tile + 1 = col b.tile ∧ D.hostRight right a := by
  rintro a b ⟨p, q, rfl, rfl, bridge⟩ lt
  obtain ⟨cols, face⟩ := step _ _ _ _ bridge.1 lt
  exact ⟨cols, p, rfl, face⟩

/-- Projection deletes within-group steps. -/
theorem project (path : Reach D.portEdge p q) : Reach D.hostEdge (D.hostOf p) (D.hostOf q) := by
  apply path.map D.hostOf
  rintro r s (⟨_, same⟩ | bridge)
  · rw [D.host_eq_iff.mpr same]
    exact .refl
  · exact Reach.single ⟨r, s, rfl, rfl, bridge⟩

/-- A lift may start and finish at any ports representing the two host
    nodes. The choice at one bridge does not constrain the next choice. -/
theorem host_lift (path : Reach D.hostEdge a b) (hp : D.hostOf p = a) (hq : D.hostOf q = b) :
    Reach D.portEdge p q := by
  induction path generalizing q with
  | refl => exact D.group_walk (D.host_eq_iff.mp (hp.trans hq.symm))
  | step _ e ih =>
    obtain ⟨r, s, hr, hs, bridge⟩ := e
    have enter := (ih hr).step (show D.portEdge r s from .inr bridge)
    exact enter.trans (D.group_walk (D.host_eq_iff.mp (hs.trans hq.symm)))

theorem contraction_iff :
    Reach D.portEdge p q ↔ Reach D.hostEdge (D.hostOf p) (D.hostOf q) :=
  ⟨D.project, fun path => D.host_lift path rfl rfl⟩

/-- Whole-group flags are unchanged by contraction, in both directions. -/
theorem marked_contraction (I O : P → Prop) :
    Crossing D.portEdge (D.mark I) (D.mark O) ↔
    Crossing D.hostEdge (D.hostMark I) (D.hostMark O) := by
  constructor
  · rintro ⟨p, q, hi, ho, path⟩
    exact ⟨D.hostOf p, D.hostOf q, hi, ho, D.project path⟩
  · rintro ⟨a, b, hi, ho, path⟩
    obtain ⟨p, rfl⟩ := D.host_surj a
    obtain ⟨q, rfl⟩ := D.host_surj b
    exact ⟨p, q, hi, ho, D.host_lift path rfl rfl⟩

/-- Proposition 4.9, in the graph used by the host. -/
theorem host_iff (h : D.Valid) {I O : P → Prop}
    (inner : ∀ x, I x → D.point x) (outer : ∀ y, O y → D.point y)
    (sep : D.Separated I O) :
    Crossing D.edge I O ↔ Crossing D.hostEdge (D.hostMark I) (D.hostMark O) :=
  (D.port_iff h inner outer sep).trans (D.marked_contraction I O)

end TileOp.Survey
