import TileOp.Basic

/-!
# Connectivity through strip components

In §§4.1–4.4 a tile sees the global graph induced on its halo. A port is
an entire component of one strip, with both tile and face tags. The graph
of reports connects different ports of one halo group and joins matching
ports across a shared face. No assumption on component labels or on
global connectedness is part of the interface.
-/

namespace TileOp

/-- `P` is the ambient lattice, `T` the active tiles, and `F` their face names.
    Only the graph predicates `point` and `edge` include the global clipping. -/
structure Survey (P T F : Type) where
  point : P → Prop
  edge : P → P → Prop
  proper : T → P → Prop
  halo : T → P → Prop
  strip : T → F → P → Prop
  opposite : T → F → T → F → Prop

namespace Survey
variable {P T F : Type} (D : Survey P T F)

/-- The tiles meet on a full face. -/
def Facing (t u : T) : Prop := ∃ f g, D.opposite t f u g

/-- Local geometry and edge facts. In particular, `overlap` needs only a
    common active neighbour at a diagonal, never a diagonal bridge. -/
structure Valid : Prop where
  ends : ∀ x y, D.edge x y → D.point x ∧ D.point y
  symm : ∀ x y, D.edge x y → D.edge y x
  cover : ∀ x, D.point x → ∃ t, D.proper t x
  inside : ∀ t x, D.proper t x → D.halo t x
  jump : ∀ t x y, D.proper t x → D.edge x y → D.halo t y
  margin : ∀ t x, D.halo t x → ¬ D.proper t x → ∃ f, D.strip t f x
  strip_inside : ∀ t f x, D.strip t f x → D.halo t x
  opposite_symm : ∀ t f u g, D.opposite t f u g → D.opposite u g t f
  shared : ∀ t f u g x, D.opposite t f u g → (D.strip t f x ↔ D.halo t x ∧ D.halo u x)
  overlap : ∀ t u x, D.point x → D.halo t x → D.halo u x →
    t = u ∨ D.Facing t u ∨ ∃ v, D.Facing t v ∧ D.Facing v u ∧ D.halo v x

/-- The diameter bound (4.7) applies to a proper square, not its halo. -/
def Separated (I O : P → Prop) : Prop :=
  ∀ t x y, I x → O y → D.proper t x → D.proper t y → False

/-- Induced edges. To include isolated vertices, components have an explicit
    start vertex in the indicated region. -/
def induced (region : P → Prop) (x y : P) : Prop := region x ∧ region y ∧ D.edge x y

/-- The full component of one strip, identified by its members. -/
structure Port where
  tile : T
  face : F
  members : P → Prop
  component : ∃ x, D.point x ∧ D.strip tile face x ∧
    members = Reach (D.induced (D.strip tile face)) x

/-- The full halo group behind a port, including any non-strip vertices. -/
def group (p : D.Port) (x : P) : Prop :=
  ∃ w, p.members w ∧ Reach (D.induced (D.halo p.tile)) w x

def mark (I : P → Prop) (p : D.Port) : Prop := ∃ x, I x ∧ D.group p x

def bridge (p q : D.Port) : Prop :=
  D.opposite p.tile p.face q.tile q.face ∧ p.members = q.members

def sameGroup (p q : D.Port) : Prop := p.tile = q.tile ∧ D.group p = D.group q

def portEdge (p q : D.Port) : Prop := (p ≠ q ∧ D.sameGroup p q) ∨ D.bridge p q

variable {x y : P} {t u : T} {f g : F} {p q : D.Port}

theorem induced_symm (h : D.Valid) (r : P → Prop) :
    ∀ a b, D.induced r a b → D.induced r b a :=
  fun a b e => ⟨e.2.1, e.1, h.symm a b e.2.2⟩

theorem stay (h : D.Valid) {r : P → Prop} (hx : D.point x) (hr : r x)
    (path : Reach (D.induced r) x y) : D.point y ∧ r y := by
  cases path with
  | refl => exact ⟨hx, hr⟩
  | step _ e => exact ⟨(h.ends _ _ e.2.2).2, e.2.1⟩

theorem global_walk {r : P → Prop} (path : Reach (D.induced r) x y) : Reach D.edge x y :=
  path.mono fun _ _ e => e.2.2

theorem port_exists (hx : D.point x) (hs : D.strip t f x) :
    ∃ p : D.Port, p.tile = t ∧ p.face = f ∧ p.members x :=
  ⟨⟨t, f, Reach (D.induced (D.strip t f)) x, x, hx, hs, rfl⟩, rfl, rfl, .refl⟩

theorem port_nonempty (p : D.Port) : ∃ x, p.members x := by
  obtain ⟨w, _, _, eq⟩ := p.component
  exact ⟨w, eq.symm ▸ (show Reach (D.induced (D.strip p.tile p.face)) w w from .refl)⟩

theorem member_valid (h : D.Valid) (hx : p.members x) :
    D.point x ∧ D.strip p.tile p.face x := by
  obtain ⟨w, hw, hs, eq⟩ := p.component
  rw [eq] at hx
  exact D.stay h hw hs hx

/-- Two ports on the same face are either disjoint or identical as sets.
    Any one member suffices to reconstruct its entire strip component. -/
theorem members_eq (h : D.Valid) (hx : p.members x) :
    p.members = Reach (D.induced (D.strip p.tile p.face)) x := by
  obtain ⟨w, _, _, eq⟩ := p.component
  rw [eq] at hx ⊢
  funext y
  exact propext ⟨fun e => (hx.symm (D.induced_symm h _)).trans e, hx.trans⟩

/-- Lemma 4.1. A port determines exactly one halo group. There is no
    assumption that the port exhausts this group. -/
theorem group_eq (h : D.Valid) (hx : p.members x) :
    D.group p = Reach (D.induced (D.halo p.tile)) x := by
  funext y
  apply propext
  constructor
  · rintro ⟨z, hz, path⟩
    rw [D.members_eq h hx] at hz
    exact (hz.mono (d := D.induced (D.halo p.tile)) fun _ _ e =>
      ⟨h.strip_inside _ _ _ e.1, h.strip_inside _ _ _ e.2.1, e.2.2⟩).trans path
  · exact fun path => ⟨x, hx, path⟩

theorem group_mem (hx : p.members x) : D.group p x := ⟨x, hx, .refl⟩

theorem group_valid (h : D.Valid) (hx : D.group p x) :
    D.point x ∧ D.halo p.tile x := by
  obtain ⟨w, hw, path⟩ := hx
  obtain ⟨vp, vs⟩ := D.member_valid h hw
  exact D.stay h vp (h.strip_inside _ _ _ vs) path

theorem group_step (hx : D.group p x) (e : D.induced (D.halo p.tile) x y) : D.group p y := by
  obtain ⟨w, hw, path⟩ := hx
  exact ⟨w, hw, path.step e⟩

theorem group_at (h : D.Valid) (hx : D.group p x) :
    D.group p = Reach (D.induced (D.halo p.tile)) x := by
  obtain ⟨w, hw, path⟩ := hx
  rw [D.group_eq h hw]
  funext y
  exact propext ⟨fun e => (path.symm (D.induced_symm h _)).trans e, path.trans⟩

theorem within_group (h : D.Valid) (hx : D.group p x) (hy : D.group p y) :
    Reach D.edge x y := by
  rw [D.group_at h hx] at hy
  exact D.global_walk hy

theorem group_overlap (h : D.Valid) (same : p.tile = q.tile)
    (hp : D.group p x) (hq : D.group q x) : D.sameGroup p q :=
  ⟨same, by rw [D.group_at h hp, D.group_at h hq, same]⟩

theorem group_walk (same : D.sameGroup p q) : Reach D.portEdge p q := by
  by_cases eq : p = q
  · exact eq ▸ Reach.refl
  · exact Reach.single (.inl ⟨eq, same⟩)

/-- Neighbours independently see exactly the same strip, including corners. -/
theorem shared_strip (h : D.Valid) (opp : D.opposite t f u g) :
    D.strip t f = D.strip u g := by
  funext x
  exact propext <| (h.shared t f u g x opp).trans <|
    and_comm.trans (h.shared u g t f x (h.opposite_symm _ _ _ _ opp)).symm

/-- A matched face yields a unique copy of each port, even if the halo
    groups behind the two copies differ. -/
theorem copy_port (h : D.Valid) (p : D.Port) (opp : D.opposite p.tile p.face u g) :
    ∃ q : D.Port, q.tile = u ∧ q.face = g ∧ D.bridge p q ∧
      ∀ r : D.Port, r.tile = u → r.face = g → D.bridge p r → r = q := by
  obtain ⟨x, hx, hs, he⟩ := p.component
  rw [D.shared_strip h opp] at hs he
  let q : D.Port := ⟨u, g, p.members, x, hx, hs, he⟩
  refine ⟨q, rfl, rfl, ⟨opp, rfl⟩, ?_⟩
  rintro ⟨t', f', m, _⟩ rfl rfl ⟨_, eq⟩
  change p.members = m at eq
  subst m
  rfl

theorem bridge_symm (h : D.Valid) (b : D.bridge p q) : D.bridge q p :=
  ⟨h.opposite_symm _ _ _ _ b.1, b.2.symm⟩

theorem port_symm (h : D.Valid) : ∀ p q, D.portEdge p q → D.portEdge q p := by
  rintro p q (⟨hne, he, hg⟩ | b)
  · exact .inl ⟨Ne.symm hne, he.symm, hg.symm⟩
  · exact .inr (D.bridge_symm h b)

/-- Switch from any port bearing `x`'s group to a port of an adjacent
    tile. The bridge joins copies of one actual strip component. -/
theorem transfer_face (h : D.Valid) (hp : D.group p x) (hu : D.halo u x)
    (face : D.Facing p.tile u) :
    ∃ q : D.Port, q.tile = u ∧ D.group q x ∧ Reach D.portEdge p q := by
  obtain ⟨f, g, hop⟩ := face
  obtain ⟨hx, ht⟩ := D.group_valid h hp
  have hs := (h.shared _ _ _ _ x hop).mpr ⟨ht, hu⟩
  obtain ⟨r, rt, rf, hr⟩ := D.port_exists hx hs
  rw [← rt, ← rf] at hop
  obtain ⟨q, qt, _, b, _⟩ := D.copy_port h r hop
  have first := D.group_walk (D.group_overlap h rt.symm hp (D.group_mem hr))
  rw [b.2] at hr
  exact ⟨q, qt, D.group_mem hr, first.step (.inr b)⟩

/-- The corner case is two face switches through a common active neighbour.
    Neither switch presupposes a port at the destination. -/
theorem transfer (h : D.Valid) (hp : D.group p x) (hu : D.halo u x) :
    ∃ q : D.Port, q.tile = u ∧ D.group q x ∧ Reach D.portEdge p q := by
  obtain ⟨hx, ht⟩ := D.group_valid h hp
  rcases h.overlap p.tile u x hx ht hu with eq | face | ⟨v, tv, vu, hv⟩
  · exact ⟨p, eq, hp, .refl⟩
  · exact D.transfer_face h hp hu face
  · obtain ⟨r, rt, hr, first⟩ := D.transfer_face h hp hv tv
    rw [← rt] at vu
    obtain ⟨q, qt, hq, second⟩ := D.transfer_face h hr hu vu
    exact ⟨q, qt, hq, first.trans second⟩

/-- Lift a prime walk one edge at a time. For each step, first transfer
    its start to a proper square. That square's halo covers the step. -/
theorem lift (h : D.Valid) (hp : D.group p x) (path : Reach D.edge x y) :
    ∃ q : D.Port, D.group q y ∧ Reach D.portEdge p q := by
  induction path with
  | refl => exact ⟨p, hp, .refl⟩
  | @step a b _ e ih =>
    obtain ⟨r, hr, first⟩ := ih
    obtain ⟨t, ht⟩ := h.cover a (h.ends _ _ e).1
    have ha := h.inside _ _ ht
    have hb := h.jump _ _ _ ht e
    obtain ⟨q, qt, hq, second⟩ := D.transfer h hr ha
    rw [← qt] at ha hb
    exact ⟨q, D.group_step hq ⟨ha, hb, e⟩, first.trans second⟩

/-- Report edges yield concrete prime walks, including for a zero-length
    report walk and arbitrary endpoints of the represented halo groups. -/
theorem descend (h : D.Valid) (hp : D.group p x) (hq : D.group q y)
    (path : Reach D.portEdge p q) : Reach D.edge x y := by
  induction path generalizing y with
  | refl => exact D.within_group h hp hq
  | @step a b _ e ih =>
    rcases e with ⟨_, _, hg⟩ | bridge
    · rw [← hg] at hq
      exact ih hq
    · obtain ⟨z, hz⟩ := D.port_nonempty a
      have prefixPath := ih (D.group_mem hz)
      rw [bridge.2] at hz
      exact prefixPath.trans (D.within_group h (D.group_mem hz) hq)

/-- Lemma 4.6, including the extension to all points of represented groups. -/
theorem represented_iff (h : D.Valid) (hp : D.group p x) (hq : D.group q y) :
    Reach D.edge x y ↔ Reach D.portEdge p q := by
  constructor
  · intro path
    obtain ⟨r, hr, first⟩ := D.lift h hp path
    obtain ⟨s, st, hs, second⟩ := D.transfer h hr (D.group_valid h hq).2
    exact (first.trans second).trans (D.group_walk (D.group_overlap h st hs hq))
  · exact D.descend h hp hq

theorem port_prime_iff (h : D.Valid) (hp : p.members x) (hq : q.members y) :
    Reach D.edge x y ↔ Reach D.portEdge p q :=
  D.represented_iff h (D.group_mem hp) (D.group_mem hq)

/-- The omitted component has no strip contact on this tile. -/
def Portless (t : T) (x : P) : Prop :=
  ¬ ∃ p : D.Port, p.tile = t ∧ D.group p x

/-- The first vertex of a halo path outside the proper square would
    itself give a port, independently of any neighbouring tile. -/
theorem portless_inside (h : D.Valid) (hx : D.point x) (ht : D.halo t x)
    (none : D.Portless t x) (path : Reach (D.induced (D.halo t)) x y) : D.proper t y := by
  apply Classical.byContradiction
  intro outside
  obtain ⟨hy, hut⟩ := D.stay h hx ht path
  obtain ⟨f, hs⟩ := h.margin t y hut outside
  obtain ⟨p, pt, _, hp⟩ := D.port_exists hy hs
  apply none
  refine ⟨p, pt, y, hp, ?_⟩
  rw [pt]
  exact path.symm (D.induced_symm h _)

/-- Lemma 4.8. Induct along any global walk from the omitted group. Each
    reached vertex is in the proper square and every next step stays in
    the halo. This proves closure even for walks which turn back. -/
theorem portless_closed (h : D.Valid) (hx : D.point x) (ht : D.halo t x)
    (none : D.Portless t x) (path : Reach D.edge x y) :
    D.proper t y ∧ Reach (D.induced (D.halo t)) x y := by
  induction path with
  | refl => exact ⟨D.portless_inside h hx ht none .refl, .refl⟩
  | step _ e ih =>
    have next := ih.2.step (show D.induced (D.halo t) _ _ from
      ⟨h.inside _ _ ih.1, h.jump _ _ _ ih.1 e, e⟩)
    exact ⟨D.portless_inside h hx ht none next, next⟩

theorem portless_component (h : D.Valid) (hx : D.point x) (ht : D.halo t x)
    (none : D.Portless t x) :
    Reach D.edge x = Reach (D.induced (D.halo t)) x := by
  funext y
  exact propext ⟨fun path => (D.portless_closed h hx ht none path).2, D.global_walk⟩

/-- Even if the report stores flags for an omitted group, it cannot
    store both collar witnesses in that group. -/
theorem portless_no_crossing (h : D.Valid) (hx : D.point x) (ht : D.halo t x)
    (none : D.Portless t x) {I O : P → Prop} (sep : D.Separated I O)
    {z : P} (py : Reach D.edge x y) (pz : Reach D.edge x z) (hi : I y) (ho : O z) : False :=
  sep t y z hi ho (D.portless_closed h hx ht none py).1 (D.portless_closed h hx ht none pz).1

/-- A walk which goes beyond the proper square must have encountered a
    port of the start group on this tile. -/
theorem exit_port (h : D.Valid) (hx : D.point x) (ht : D.halo t x)
    (path : Reach D.edge x y) (outside : ¬ D.proper t y) :
    ∃ p : D.Port, p.tile = t ∧ D.group p x := by
  apply Classical.byContradiction
  intro none
  exact outside (D.portless_closed h hx ht none path).1

/-- Proposition 4.9. Both ends of a crossing are represented, though
    neither endpoint has to lie in a strip. -/
theorem port_iff (h : D.Valid) {I O : P → Prop}
    (inner : ∀ a, I a → D.point a) (outer : ∀ a, O a → D.point a)
    (sep : D.Separated I O) :
    Crossing D.edge I O ↔ Crossing D.portEdge (D.mark I) (D.mark O) := by
  constructor
  · rintro ⟨a, b, hi, ho, path⟩
    have ha := inner a hi
    have hb := outer b ho
    obtain ⟨s, hs⟩ := h.cover a ha
    obtain ⟨t, ht⟩ := h.cover b hb
    obtain ⟨p, _, hp⟩ := D.exit_port h ha (h.inside s a hs) path (sep s a b hi ho hs)
    obtain ⟨q, _, hq⟩ := D.exit_port h hb (h.inside t b ht) (path.symm h.symm)
      (fun ht' => sep t a b hi ho ht' ht)
    exact ⟨p, q, ⟨a, hi, hp⟩, ⟨b, ho, hq⟩, (D.represented_iff h hp hq).mp path⟩
  · rintro ⟨p, q, ⟨a, hi, hp⟩, ⟨b, ho, hq⟩, path⟩
    exact ⟨a, b, hi, ho, D.descend h hp hq path⟩

/-- Strict lexicographic comparison of along-face and depth coordinates. -/
def lex (a b : Int × Int) : Prop := a.1 < b.1 ∨ (a.1 = b.1 ∧ a.2 < b.2)

/-- Express the minimum comparison without choosing an arbitrary union–find
    root. For a finite nonempty strip, compare the two first members. -/
def before (key : P → Int × Int) (a b : P → Prop) : Prop :=
  ∃ x, a x ∧ ∀ y, b y → lex (key x) (key y)

def first (key : P → Int × Int) (a : P → Prop) (x : P) : Prop :=
  a x ∧ ∀ z, a z → ¬ lex (key z) (key x)

theorem before_first {key : P → Int × Int} {a b : P → Prop}
    (ha : first key a x) (hb : first key b y) :
    before key a b ↔ lex (key x) (key y) := by
  constructor
  · rintro ⟨z, hz, h⟩
    have h₁ := ha.2 z hz
    have h₂ := h y hb.1
    unfold lex at *
    omega
  · intro lt
    refine ⟨x, ha.1, ?_⟩
    intro z hz
    have h := hb.2 z hz
    unfold lex at *
    omega

theorem before_asymm (key : P → Int × Int) (a b : P → Prop) :
    before key a b → before key b a → False := by
  rintro ⟨x, hx, ha⟩ ⟨y, hy, hb⟩
  have l := ha y hy
  have r := hb x hx
  unfold lex at l r
  omega

/-- Both faces can use different coordinate origins. This includes
    subtracting S on the upper or right face. -/
def relative (key : P → Int × Int) (origin : Int × Int) (x : P) : Int × Int :=
  ((key x).1 - origin.1, (key x).2 - origin.2)

theorem before_relative (key : P → Int × Int) (origin : Int × Int) :
    before (relative key origin) = before key := by
  have shifted : ∀ x y, lex (relative key origin x) (relative key origin y) =
      lex (key x) (key y) := by
    intro x y
    apply propext
    simp only [lex, relative]
    omega
  funext a b
  simp only [before, shifted]

/-- A complete, strictly sorted component list is unique. The argument
    uses neither the local root numbers nor the prime enumeration order. -/
private theorem ordered_unique {α : Type} {r : α → α → Prop}
    (asym : ∀ a b, r a b → r b a → False)
    {xs ys : List α} (hx : xs.Pairwise r) (hy : ys.Pairwise r)
    (agree : ∀ a, a ∈ xs ↔ a ∈ ys) : xs = ys := by
  induction xs generalizing ys with
  | nil =>
    cases ys with
    | nil => rfl
    | cons b bs => exact False.elim (List.not_mem_nil ((agree b).mpr (by simp)))
  | cons a as ih =>
    cases ys with
    | nil => exact False.elim (List.not_mem_nil ((agree a).mp (by simp)))
    | cons b bs =>
      obtain ⟨left, tailA⟩ := List.pairwise_cons.mp hx
      obtain ⟨right, tailB⟩ := List.pairwise_cons.mp hy
      have heads : a = b := by
        apply Classical.byContradiction
        intro ne
        have ha := (List.mem_cons.mp ((agree a).mp (by simp))).resolve_left ne
        have hb := (List.mem_cons.mp ((agree b).mpr (by simp))).resolve_left (Ne.symm ne)
        exact asym a b (left b hb) (right a ha)
      subst b
      congr 1
      apply ih tailA tailB
      intro z
      by_cases same : z = a
      · subst z
        exact ⟨fun m => False.elim (asym a a (left a m) (left a m)),
               fun m => False.elim (asym a a (right a m) (right a m))⟩
      · simpa only [List.mem_cons, same, false_or] using agree z

/-- Each entry is the member set of a port. Its position, rather than this
    set, is the identifier actually used on the wire. -/
def Ordered (t : T) (f : F) (key : P → Int × Int) (l : List (P → Prop)) : Prop :=
  (∀ a, a ∈ l ↔ ∃ p : D.Port, p.tile = t ∧ p.face = f ∧ p.members = a) ∧
  l.Pairwise (before key)

theorem face_lists_eq (h : D.Valid) (opp : D.opposite t f u g)
    {key : P → Int × Int} {origin₁ origin₂ : Int × Int} {l r : List (P → Prop)}
    (a : D.Ordered t f (relative key origin₁) l)
    (b : D.Ordered u g (relative key origin₂) r) : l = r := by
  obtain ⟨ma, sa⟩ := a
  obtain ⟨mb, sb⟩ := b
  rw [before_relative] at sa sb
  apply ordered_unique (before_asymm key) sa sb
  intro members
  rw [ma, mb]
  constructor
  · rintro ⟨p, rfl, rfl, rfl⟩
    obtain ⟨q, qt, qf, bridge, _⟩ := D.copy_port h p opp
    exact ⟨q, qt, qf, bridge.2.symm⟩
  · rintro ⟨q, rfl, rfl, rfl⟩
    obtain ⟨p, pt, pf, bridge, _⟩ := D.copy_port h q (h.opposite_symm _ _ _ _ opp)
    exact ⟨p, pt, pf, bridge.2.symm⟩

/-- Lemma 4.1, ordinal formulation. The zero-based indices `i,j` denote
    ports numbered `i+1,j+1` in the paper. Equality of the indices is
    exactly the semantic bridge relation used by the graph proof. -/
theorem ordinal_bridge_iff (h : D.Valid) (opp : D.opposite p.tile p.face q.tile q.face)
    {key : P → Int × Int} {origin₁ origin₂ : Int × Int} {l r : List (P → Prop)}
    (a : D.Ordered p.tile p.face (relative key origin₁) l)
    (b : D.Ordered q.tile q.face (relative key origin₂) r)
    {i j : Nat} (hi : i < l.length) (hj : j < r.length)
    (hp : l[i] = p.members) (hq : r[j] = q.members) :
    D.bridge p q ↔ i = j := by
  have eq := D.face_lists_eq h opp a b
  subst r
  constructor
  · intro bridge
    have same : l[i] = l[j] := hp.trans (bridge.2.trans hq.symm)
    have order := List.pairwise_iff_getElem.mp a.2
    rcases Nat.lt_trichotomy i j with lt | he | gt
    · have e := order i j hi hj lt
      rw [same] at e
      exact False.elim (before_asymm _ _ _ e e)
    · exact he
    · have e := order j i hj hi gt
      rw [same] at e
      exact False.elim (before_asymm _ _ _ e e)
  · rintro rfl
    exact ⟨opp, hp.symm.trans hq⟩

end Survey
end TileOp
