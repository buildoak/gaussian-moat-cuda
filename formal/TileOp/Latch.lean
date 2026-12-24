import TileOp.Letters

/-!
# Which reports suffice to establish a crossing?

At K = 4, r = 35, R = 47 and S = 5 there are 28 tiles. Take
*any* subset of their correct reports. There are exactly two minimal
sets which connect the two marks by matching face slots. Write

      C   A          row 7
      D   B          row 6
      2   3          columns

We need A and either B or both C and D. In column order the latch is
clear through column 2 and set on completing column 3 (counting from
zero). Failure to find a crossing in a subset says nothing by itself
about the whole annulus.
-/

namespace TileOp.Annulus.FourCut.Latch
open Radial Local
set_option Elab.async false
set_option maxRecDepth 4096

abbrev A := Letters.right47
def B : narrow.Tile :=
  ⟨3,6,15,32,by unfold Grid.InOctant; decide,
    by unfold Grid.Band; decide,by unfold Grid.Band; decide⟩
abbrev C := Letters.left47
def D : narrow.Tile :=
  ⟨2,6,15,32,by unfold Grid.InOctant; decide,
    by unfold Grid.Band; decide,by unfold Grid.Band; decide⟩

abbrev LettersIn := narrow.Tile → Prop

/-- Decode only the given reports. A vertex is a label that actually
    occurs on a face in one of these reports. -/
def Won (U : LettersIn) (w : narrow.Tile → Packet.Wire) : Prop :=
  Crossing (fun x y : {x : narrow.Entry w // U x.tile} => narrow.matched w x.val y.val)
    (fun x => Packet.bit (w x.val.tile) 196 (x.val.label - 1) = true)
    (fun x => Packet.bit (w x.val.tile) 212 (x.val.label - 1) = true)

private abbrev Groups (U : LettersIn) := {x : narrow.graph.Host // U x.tile}

private def Linked (U : LettersIn) : Prop :=
  Crossing (fun x y : Groups U => narrow.graph.hostEdge x.val y.val)
    (fun x => narrow.graph.hostMark narrow.innerTest x.val)
    (fun x => narrow.graph.hostMark narrow.outerTest x.val)

/-- Rename a graph, preserving both marks. Every vertex on the
    receiving side must have a preimage. -/
private theorem rename {X Y : Type} {e : X → X → Prop} {f : Y → Y → Prop}
    {i o : X → Prop} {j u : Y → Prop} (g : X → Y) (onto : ∀ y, ∃ x, g x = y)
    (edge : ∀ x y, e x y ↔ f (g x) (g y))
    (left : ∀ x, i x ↔ j (g x)) (right : ∀ y, o y ↔ u (g y)) :
    Crossing e i o ↔ Crossing f j u := by
  constructor
  · rintro ⟨x,y,hx,hy,path⟩
    exact ⟨_,_,(left x).mp hx,(right y).mp hy,
      path.map g fun a b h => Reach.single ((edge a b).mp h)⟩
  · rintro ⟨x,y,hx,hy,path⟩
    let k := fun y => Classical.choose (onto y)
    have back (y) : g (k y) = y := Classical.choose_spec (onto y)
    exact ⟨_,_,(left _).mpr (show j (g (k x)) by rwa [back]),
      (right _).mpr (show u (g (k y)) by rwa [back]),
      path.map k fun a b h => Reach.single ((edge _ _).mpr (by rwa [back,back]))⟩

/-- The relationship between the two graphs needs genuine packets
    only at the addresses we actually read. -/
private theorem read (U : LettersIn) (w : narrow.Tile → Packet.Wire)
    (copy : ∀ t, U t → w t = wire narrow t) : Won U w ↔ Linked U := by
  let a := narrow
  let N := a.numbered a.ideal
  let X := {x : N.Node // U x.tile}
  let Y := {x : a.Entry w // U x.tile}
  let prior := fun _ : a.Tile => True
  have built : wire narrow = a.packets a.ideal prior := by
    apply narrow.word_packets
    · unfold Sieve.Supported
      rw [Letters.east47.margin]
      decide
    · decide
  have eq (t) (ht : U t) : w t = a.packets a.ideal prior t := by rw [copy t ht,built]
  have ok (t) : Packet.accepted (a.packets a.ideal prior t) :=
    built ▸ packets_accepted.1 t
  have entry (t) (ht : U t) (l : Nat) : Packet.occurs face (w t) l ↔
      ∃ x : N.Node, x.tile = t ∧ x.label = l := by
    rw [eq t ht]
    exact a.ideal.emit_node_at a.innerTest a.outerTest a.valid face prior rfl all_faces t (ok t) l
  let f : X → Y := fun x => ⟨⟨x.val.tile, x.val.label,
    (entry x.val.tile x.property x.val.label).mpr ⟨x.val,rfl,rfl⟩⟩,x.property⟩
  let g : X → Groups U := fun x => ⟨N.host x.val,by rw [N.host_tile]; exact x.property⟩
  let e := fun x y : X => N.nodeEdge x.val y.val
  let mark := fun I (x : X) => N.nodeMark I x.val
  suffices (Crossing e (mark a.innerTest) (mark a.outerTest) ↔ Won U w) ∧
           (Crossing e (mark a.innerTest) (mark a.outerTest) ↔ Linked U) from
    this.1.symm.trans this.2
  constructor
  · apply rename f
    · rintro ⟨⟨t,l,present⟩,seen⟩
      obtain ⟨x,rfl,rfl⟩ := (entry t seen l).mp present
      exact ⟨⟨x,seen⟩,rfl⟩
    · intro x y
      change N.nodeEdge x.val y.val ↔ Packet.join Grid.Opposite face w
        x.val.tile x.val.label y.val.tile y.val.label
      unfold Packet.join
      rw [eq _ x.property,eq _ y.property]
      exact (a.ideal.emit_edge_at a.innerTest a.outerTest a.valid face prior rfl all_faces
        x.val y.val (ok _) (ok _)).symm
    · intro x
      change N.nodeMark a.innerTest x.val ↔ Packet.bit (w x.val.tile) 196 (x.val.label - 1) = true
      rw [eq _ x.property]
      exact (a.ideal.emit_marks_at a.innerTest a.outerTest a.valid face prior x.val (ok _)).1.symm
    · intro x
      change N.nodeMark a.outerTest x.val ↔ Packet.bit (w x.val.tile) 212 (x.val.label - 1) = true
      rw [eq _ x.property]
      exact (a.ideal.emit_marks_at a.innerTest a.outerTest a.valid face prior x.val (ok _)).2.symm
  · apply rename g
    · rintro ⟨v,hv⟩
      obtain ⟨x,rfl⟩ := N.host_surj a.valid rfl a.bound v
      rw [N.host_tile] at hv
      exact ⟨⟨x,hv⟩,rfl⟩
    · exact fun x y => N.host_edge a.valid rfl a.bound x.val y.val
    · exact fun x => N.host_mark a.valid rfl a.bound a.innerTest x.val
    · exact fun x => N.host_mark a.valid rfl a.bound a.outerTest x.val

/-! ## One colouring for all the losing sets

Colour copies of primes, so that two diagonally adjacent tiles need not
agree. Only colours on matched faces have to agree. Start with a set
containing all nine starting primes. There is just one possible jump out
of that set. Two more small lists bring us to another forced jump.
-/

private def baseCamp : List Point :=
  [(1,36),(2,35),(5,36),(8,35),(9,34),(11,34),(15,32),(20,31),
   (25,26),(2,37),(8,37),(20,33),(25,28),(3,38),(7,38),(21,34),
   (3,40),(22,35),(1,40),(4,41),(24,35),(5,42),(26,35)]

private def pair : List Point := [(15,34),(16,35)]
private def bend : List Point := [(18,35),(18,37),(19,36)]

private theorem initial : ∀ p ∈ sites, narrow.innerTest p → p ∈ baseCamp := by
  unfold innerTest
  decide +kernel

private theorem short : ∀ p ∈ baseCamp ++ pair ++ bend, ¬ narrow.outerTest p := by
  unfold outerTest
  decide +kernel

private theorem from_base : ∀ p ∈ baseCamp, ∀ q ∈ sites, distSq p q ≤ 4 →
    q ∈ baseCamp ∨ (p = (15,32) ∧ q = (15,34)) := by decide +kernel

private theorem from_pair : ∀ p ∈ pair, ∀ q ∈ sites, distSq p q ≤ 4 →
    q ∈ baseCamp ∨ q ∈ pair ∨ (q = (18,35) ∧ q ∈ bend) := by decide +kernel

private theorem from_bend : ∀ p ∈ bend, ∀ q ∈ sites, distSq p q ≤ 4 →
    q ∈ pair ∨ q ∈ bend ∨ (p = (18,37) ∧ q = (17,38)) := by decide +kernel

private theorem listed {p : Point} (h : narrow.graph.point p) : p ∈ sites := by
  apply (sites_iff p).mpr
  exact ⟨h.1,h.2.1,Int.le_trans h.2.2 (by decide)⟩

variable {t u : narrow.Tile} {p q : Point} {U : LettersIn}

private theorem box (h : narrow.graph.halo t p) :
    (t.col * 5 ≤ p.1.toNat + 2 ∧ p.1.toNat ≤ (t.col+1) * 5 + 2) ∧
    (t.row * 5 ≤ p.2.toNat + 2 ∧ p.2.toNat ≤ (t.row+1) * 5 + 2) := by
  change Grid.Halo 5 narrow.C t.col t.row p.1.toNat p.2.toNat at h
  rw [Letters.east47.margin] at h
  exact h

/-- The first jump out of base camp fits in just two halos. -/
theorem first (h : narrow.graph.halo t (15,32)) (k : narrow.graph.halo t (15,34)) :
    t = B ∨ t = D := by
  have x := box h
  have y := box k
  have row : t.row = 6 := by omega
  have col : t.col = 3 ∨ t.col = 2 := by omega
  exact col.imp (fun z => Grid.Job.ext z row) (fun z => Grid.Job.ext z row)

/-- The last jump leaving the bend fits in a single halo. -/
theorem last (h : narrow.graph.halo t (18,37)) (k : narrow.graph.halo t (17,38)) :
    t = A := by
  have x := box h
  have y := box k
  exact Grid.Job.ext (show t.col = 3 by omega) (show t.row = 7 by omega)

private theorem pair_box (hp : p ∈ pair) (h : narrow.graph.halo t p) :
    (t.col = 2 ∨ t.col = 3) ∧ (t.row = 6 ∨ t.row = 7) := by
  have ht := box h
  simp [pair] at hp
  rcases hp with rfl | rfl <;> omega

private def Ready (U : LettersIn) : Prop := U B ∨ U C ∧ U D

private def red (U : LettersIn) (t : narrow.Tile) (p : Point) : Prop :=
  p ∈ baseCamp ∨ (p ∈ pair ∧ (t = D ∨ Ready U)) ∨ (p ∈ bend ∧ Ready U)

private theorem move (lose : ¬ (U A ∧ Ready U)) (ht : U t)
    (hp : red U t p) (step : narrow.graph.induced (narrow.graph.halo t) p q) :
    red U t q := by
  obtain ⟨x,y,_,hq,_,e⟩ := step
  have z := listed hq
  rcases hp with h | ⟨h,ready⟩ | ⟨h,ready⟩
  · rcases from_base p h q z e with ok | ⟨rfl,rfl⟩
    · exact .inl ok
    rcases first x y with rfl | rfl
    · exact .inr (.inl ⟨by decide,.inr (.inl ht)⟩)
    · exact .inr (.inl ⟨by decide,.inl rfl⟩)
  · rcases from_pair p h q z e with ok | ok | ⟨rfl,ok⟩
    · exact .inl ok
    · exact .inr (.inl ⟨ok,ready⟩)
    rcases ready with rfl | yes
    · have no : ¬ Grid.Halo 5 2 2 6 18 35 := by unfold Grid.Halo Grid.WideBand; decide
      exact False.elim (no (box y))
    · exact .inr (.inr ⟨ok,yes⟩)
  · rcases from_bend p h q z e with ok | ok | ⟨rfl,rfl⟩
    · exact .inr (.inl ⟨ok,.inr ready⟩)
    · exact .inr (.inr ⟨ok,ready⟩)
    exact False.elim (lose ⟨last x y ▸ ht,ready⟩)

private theorem same_index {f g} (opp : Grid.Opposite t f u g) :
    t.col = u.col ∨ t.row = u.row := by
  cases f <;> cases g <;> simp [Grid.Opposite] at opp <;> omega

/-- The two intermediate primes can be red on D and uncoloured on A.
    These are diagonal neighbours. To pass a mark from D to another
    such copy by a face requires B or C. -/
private theorem pass (ht : U t) (hu : U u) (h : red U t p)
    (face : t.col = u.col ∨ t.row = u.row) (halo : narrow.graph.halo u p) :
    red U u p := by
  rcases h with ok | ⟨ok,cond⟩ | ok
  · exact .inl ok
  · refine .inr (.inl ⟨ok,?_⟩)
    rcases cond with rfl | ready
    · obtain ⟨col,row⟩ := pair_box ok halo
      change 2 = u.col ∨ 6 = u.row at face
      rcases col with l | r
      · rcases row with b | a
        · exact .inl (Grid.Job.ext l b)
        · have eq : u = C := Grid.Job.ext l a
          exact .inr (.inr ⟨eq ▸ hu,ht⟩)
      · have eq : u = B := Grid.Job.ext r (show u.row = 6 by omega)
        exact .inr (.inl (eq ▸ hu))
    · exact .inr ready
  · exact .inr (.inr ok)


private theorem member {x : narrow.graph.Host} (h : x.members p) :
    narrow.graph.point p ∧ narrow.graph.halo x.tile p := by
  obtain ⟨port,rfl⟩ := narrow.graph.host_surj x
  exact narrow.graph.group_valid narrow.valid (p := port) h

private theorem saturation {x : narrow.graph.Host} (hp : x.members p) :
    x.members = Reach (narrow.graph.induced (narrow.graph.halo x.tile)) p := by
  obtain ⟨port,rfl⟩ := narrow.graph.host_surj x
  exact narrow.graph.group_at narrow.valid (p := port) hp

private def painted (U : LettersIn) (x : narrow.graph.Host) : Prop :=
  ∀ p, x.members p → red U x.tile p

private theorem spread (lose : ¬ (U A ∧ Ready U)) {x : narrow.graph.Host}
    (hx : U x.tile) (hp : x.members p) (start : red U x.tile p) : painted U x := by
  intro q hq
  rw [saturation hp] at hq
  clear hp
  induction hq with
  | refl => exact start
  | step _ e ih => exact move lose hx ih e

private theorem exchange (lose : ¬ (U A ∧ Ready U)) {x y : narrow.graph.Host}
    (hx : U x.tile) (hy : U y.tile) (edge : narrow.graph.hostEdge x y) (done : painted U x) :
    painted U y := by
  obtain ⟨a,b,rfl,rfl,opp,equal⟩ := edge
  obtain ⟨p,hp⟩ := narrow.graph.port_nonempty a
  have pa := narrow.graph.group_mem hp
  have pb := narrow.graph.group_mem (show b.members p by rwa [← equal])
  exact spread lose hy pb
    (pass hx hy (done p pa) (same_index opp) (narrow.graph.group_valid narrow.valid pb).2)

private theorem necessary (win : Linked U) : U A ∧ Ready U := by
  by_cases goal : U A ∧ Ready U
  · exact goal
  obtain ⟨x,y,⟨p,mark,hp⟩,finish,path⟩ := win
  have done : painted U y.val := by
    clear finish
    induction path with
    | refl => exact spread goal x.property hp (.inl (initial p (listed (member hp).1) mark))
    | @step u v _ e ih => exact exchange goal u.property v.property e ih
  obtain ⟨q,no,hq⟩ := finish
  apply False.elim
  refine short q ?_ no
  rcases done q hq with h | ⟨h,_⟩ | ⟨h,_⟩
  · exact List.mem_append.mpr (.inl (List.mem_append.mpr (.inl h)))
  · exact List.mem_append.mpr (.inl (List.mem_append.mpr (.inr h)))
  · exact List.mem_append.mpr (.inr h)

/-! ## A route through either winning set

The four tiles all see (15,34). Use the group containing that prime
on each available tile. B and D have the start. A has the finish.
-/

private theorem point (p : Point) (hp : p ∈ sites) (ok : normSq p ≤ 47^2) :
    narrow.graph.point p :=
  let h := (sites_iff p).mp hp
  ⟨h.1,h.2.1,ok⟩

private def At (x : narrow.graph.Host) (t : narrow.Tile) : Prop :=
  x.tile = t ∧ x.members (15,34)

private theorem unique {x y : narrow.graph.Host} (hx : At x t) (hy : At y t) : x = y := by
  obtain ⟨a,rfl⟩ := narrow.graph.host_surj x
  obtain ⟨b,rfl⟩ := narrow.graph.host_surj y
  exact narrow.graph.host_eq_iff.mpr
    (narrow.graph.group_overlap narrow.valid (hx.1.trans hy.1.symm) hx.2 hy.2)

private theorem common (tile : t = A ∨ t = B ∨ t = C ∨ t = D) :
    narrow.graph.halo t (15,34) := by
  change Grid.Halo 5 narrow.C t.col t.row 15 34
  rw [Letters.east47.margin]
  rcases tile with rfl | rfl | rfl | rfl <;> unfold Grid.Halo Grid.WideBand <;> decide

private theorem connect (left : t = A ∨ t = B ∨ t = C ∨ t = D)
    (right : u = A ∨ u = B ∨ u = C ∨ u = D) (face : Grid.Facing t u) :
    ∃ x y, At x t ∧ At y u ∧ narrow.graph.hostEdge x y := by
  obtain ⟨f,g,h⟩ := face
  have strip := (narrow.valid.shared _ _ _ _ _ h).mpr ⟨common left,common right⟩
  obtain ⟨a,rfl,rfl,hp⟩ := narrow.graph.port_exists (point _ (by decide) (by decide)) strip
  obtain ⟨b,ht,_,bridge,_⟩ := narrow.graph.copy_port narrow.valid a h
  have hb : b.members (15,34) := bridge.2 ▸ hp
  exact ⟨_,_,⟨rfl,narrow.graph.group_mem hp⟩,⟨ht,narrow.graph.group_mem hb⟩,
    a,b,rfl,rfl,bridge⟩

private theorem start {x : narrow.graph.Host} (hx : At x t) (tile : t = B ∨ t = D) :
    narrow.graph.hostMark narrow.innerTest x := by
  have halo : narrow.graph.halo t (15,32) := by
    change Grid.Halo 5 narrow.C t.col t.row 15 32
    rw [Letters.east47.margin]
    rcases tile with rfl | rfl <;> unfold Grid.Halo Grid.WideBand <;> decide
  refine ⟨(15,32),by unfold innerTest; decide,?_⟩
  rw [saturation hx.2, hx.1]
  exact Reach.single ⟨common (.inr (tile.imp_right (fun h => Or.inr h))), halo,
    point _ (by decide) (by decide), point _ (by decide) (by decide), by decide, by decide⟩

private theorem finish {x : narrow.graph.Host} (hx : At x A) :
    narrow.graph.hostMark narrow.outerTest x := by
  have path : Reach (Letters.jumps narrow A) (15,34) (17,42) := by
    have inA : Letters.jumps narrow A (15,34) (16,35) := by
      rw [Letters.east47.edges]
      unfold Edge
      decide +kernel
    have outA : Letters.jumps narrow A (17,38) (17,40) ∧
        Letters.jumps narrow A (17,40) (17,42) := by
      rw [Letters.east47.edges]
      unfold Edge
      decide +kernel
    obtain ⟨h,i,j,_⟩ := Letters.detour
    exact (((((Reach.single inA).step h).step i).step j).step outA.1).step outA.2
  refine ⟨(17,42),by unfold outerTest; decide,?_⟩
  rw [saturation hx.2,hx.1]
  exact path

private theorem enough (a : U A) (ok : Ready U) : Linked U := by
  rcases ok with b | ⟨c,d⟩
  · obtain ⟨x,y,hx,hy,e⟩ := connect (t := B) (u := A) (.inr (.inl rfl)) (.inl rfl)
      ⟨.top,.bottom,rfl,rfl⟩
    exact ⟨⟨x,hx.1.symm ▸ b⟩,⟨y,hy.1.symm ▸ a⟩, start hx (.inl rfl), finish hy,Reach.single e⟩
  · have c' : C = A ∨ C = B ∨ C = C ∨ C = D := .inr (.inr (.inl rfl))
    obtain ⟨x,y,hx,hy,e⟩ := connect (t := D) (.inr (.inr (.inr rfl))) c'
      ⟨.top,.bottom,rfl,rfl⟩
    obtain ⟨z,w,hz,hw,f⟩ := connect c' (u := A) (.inl rfl) ⟨.right,.left,rfl,rfl⟩
    obtain rfl := unique hy hz
    let mid : Groups U := ⟨y,hy.1.symm ▸ c⟩
    exact ⟨⟨x,hx.1.symm ▸ d⟩,⟨w,hw.1.symm ▸ a⟩, start hx (.inr rfl), finish hw,
      .step (b := mid) (Reach.single e) f⟩

/-- Necessary and sufficient for a positive using just the given reports.
    No condition is imposed on bytes outside U. -/
theorem which (U : LettersIn) (w : narrow.Tile → Packet.Wire)
    (correct : ∀ t, U t → w t = wire narrow t) :
    Won U w ↔ U A ∧ (U B ∨ U C ∧ U D) :=
  (read U w correct).trans ⟨necessary,fun h => enough h.1 h.2⟩

/-- The first three columns cannot set the latch. The fourth suffices.
    No report in a later column is inspected. -/
theorem latch (n : Nat) (w : narrow.Tile → Packet.Wire)
    (correct : ∀ t, t.col < n → w t = wire narrow t) :
    (narrow.decoded w n).span ↔ 4 ≤ n := by
  rw [decoded,Frontier.prefix_iff]
  change Won (fun t => t.col < n) w ↔ _
  rw [which _ _ correct]
  exact ⟨fun h => h.1, fun h => ⟨h,.inl h⟩⟩

theorem fourth (n : Nat) : (narrow.decoded (wire narrow) n).span ↔ 4 ≤ n :=
  latch n _ fun _ _ => rfl

end TileOp.Annulus.FourCut.Latch
