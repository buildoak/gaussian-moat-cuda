import SmallFarm
import PairsLost

/-!
# Change just the side

We keep the very same P, Z and Q, the same annulus and the same
jump. We even make the very same mistake at the second place.
Which farms now tell us that something happened?

We compare the ordered ports before comparing the letters. The
primes belonging to each port, even its ordinal, are unchanged.
The difference is in the answer when we ask if two particular
ports carry the same name.
-/

namespace TileOp.Landings.Side
open Radial FalseBridge Local Ink

theorem no_new_port (t : field.Tile) (f : Grid.Face) :
    ¬ (graph field wrong).strip t f Z ∧ ¬ (graph field wrong).strip t f Twin.Z' := by
  change ¬ Grid.Strip 24 field.C t.col t.row f Z.1.toNat Z.2.toNat ∧
    ¬ Grid.Strip 24 field.C t.col t.row f Twin.Z'.1.toNat Twin.Z'.2.toNat
  rw [six]
  constructor <;> intro h <;> have e := h.2 <;> cases f <;>
    simp only [Grid.Near,Z,Twin.Z'] at e <;> omega

/-- Each of the four port lists on *every* farm is the same, in order. -/
theorem all_ports (t : field.Tile) (f : Grid.Face) :
    (layout field GPrime).entries t f = (layout field wrong).entries t f := by
  classical
  have same : (fun z => (graph field GPrime).point z ∧ (graph field GPrime).strip t f z) =
      (fun z => (graph field wrong).point z ∧ (graph field wrong).strip t f z) := by
    funext z
    apply propext
    constructor
    · rintro ⟨⟨⟨h,p⟩,r⟩,u⟩
      exact ⟨⟨⟨.inl h,p⟩,r⟩,u⟩
    · rintro ⟨⟨⟨h,p⟩,r⟩,u⟩
      rcases h with real | rfl | rfl
      · exact ⟨⟨⟨real,p⟩,r⟩,u⟩
      · exact False.elim ((no_new_port t f).1 u)
      · exact False.elim ((no_new_port t f).2 u)
  let key := Survey.relative (Annulus.axes f) (field.reference t f)
  have compare (U V : Point → Prop) [u₁ : DecidablePred U] [v₁ : DecidablePred V] (eq : U = V)
      (u : ∀ p, U p → Bitmap.inBox (field.base t) field.pitch p)
      (v : ∀ p, V p → Bitmap.inBox (field.base t) field.pitch p) :
      (Bitmap.ofSquare U (field.base t) field.pitch (Nat.zero_lt_succ _) u).canonical 40 key =
      (Bitmap.ofSquare V (field.base t) field.pitch (Nat.zero_lt_succ _) v).canonical 40 key := by
    subst V
    rw [Subsingleton.elim v₁ u₁]
  apply compare _ _ same

/-- Use the list to find the slot of a port. Read its name from the bytes. -/
def Reads (entries : Grid.Face → List (Point → Prop)) (w : Packet.Wire)
    (f : Grid.Face) (x : Point) (n : Nat) : Prop :=
  ∃ k m, (entries f)[k]? = some m ∧ m x ∧ Packet.slot Annulus.face w f k n

/-- Do the two ports carry the same name? -/
def Together (entries : Grid.Face → List (Point → Prop)) (w : Packet.Wire)
    (f : Grid.Face) (x : Point) (g : Grid.Face) (y : Point) : Prop :=
  ∃ n, Reads entries w f x n ∧ Reads entries w g y n

section
variable {a : Annulus} {G : Point → Prop} {t : a.Tile} {prior : a.Tile → Prop}
  (ok : Packet.accepted (letter a G a.innerTest a.outerTest prior t))

private noncomputable abbrev report (a : Annulus) (G : Point → Prop) :=
  (layout a G).densify a.innerTest a.outerTest (valid a G)

include ok

private theorem reads_iff (f : Grid.Face) (x : Point) (n : Nat) :
    Reads ((layout a G).entries t) (letter a G a.innerTest a.outerTest prior t) f x n ↔
    ∃ p : (graph a G).Port, p.tile = t ∧ p.face = f ∧ p.members x ∧
      (report a G).name p = n := by
  have slots := (layout a G).emit_slot_at a.innerTest a.outerTest (valid a G)
    Annulus.face prior rfl Annulus.all_faces t ok f
  constructor
  · rintro ⟨k,m,entry,mem,slot⟩
    obtain ⟨p,pt,pf,pk,pn⟩ := (slots k n).mp slot
    have pos := (report a G).position p
    rw [pt,pf,pk] at pos
    have same : p.members = m := Option.some.inj (pos.symm.trans entry)
    exact ⟨p,pt,pf,by rw [same]; exact mem,pn⟩
  · rintro ⟨p,rfl,rfl,mem,rfl⟩
    exact ⟨_,_,(report a G).position p,mem,
      (slots _ _).mpr ⟨p,rfl,rfl,rfl,rfl⟩⟩

/-- Any accepted letter answers this question about the entire halo. -/
theorem together_iff {f g : Grid.Face} {x y : Point}
    (px : (graph a G).point x) (sx : (graph a G).strip t f x)
    (py : (graph a G).point y) (sy : (graph a G).strip t g y) :
    Together ((layout a G).entries t) (letter a G a.innerTest a.outerTest prior t) f x g y ↔
    Reach ((graph a G).induced ((graph a G).halo t)) x y := by
  let D := graph a G
  have v := valid a G
  constructor
  · rintro ⟨n,r,s⟩
    obtain ⟨p,pt,_,xp,pn⟩ := (reads_iff ok f x n).mp r
    obtain ⟨q,qt,_,yq,qn⟩ := (reads_iff ok g y n).mp s
    have eq := ((report a G).name_iff v rfl a.bound (pt.trans qt.symm)).mp (pn.trans qn.symm)
    have path : D.group q y := D.group_mem yq
    rw [← eq, D.group_eq v xp,pt] at path
    exact path
  · intro path
    obtain ⟨p,pt,pf,xp⟩ := D.port_exists px sx
    obtain ⟨q,qt,qg,yq⟩ := D.port_exists py sy
    have joined : D.group p y := by rw [D.group_eq v xp,pt]; exact path
    have same := D.group_overlap v (pt.trans qt.symm) joined (D.group_mem yq)
    have eq := ((report a G).name_iff v rfl a.bound same.1).mpr same.2
    exact ⟨_,(reads_iff ok f x _).mpr ⟨p,pt,pf,xp,eq⟩,
      (reads_iff ok g y _).mpr ⟨q,qt,qg,yq,rfl⟩⟩

end

/-- Fix the prime graph's lists even when reading the other letter. -/
def Reveals (t : field.Tile) (prior : field.Tile → Prop)
    (f : Grid.Face) (x : Point) (g : Grid.Face) (y : Point) : Prop :=
  let lists := (layout field GPrime).entries t
  ¬ Together lists (field.packets field.ideal prior t) f x g y ∧
  Together lists (letter field wrong field.innerTest field.outerTest prior t) f x g y

variable {t : field.Tile} {f g : Grid.Face} {x y z : Point} {prior : field.Tile → Prop}

theorem different (change : Reveals t prior f x g y) :
    field.packets field.ideal prior t ≠
      letter field wrong field.innerTest field.outerTest prior t := by
  intro same
  have yes := change.2
  rw [← same] at yes
  exact change.1 yes

private theorem via (ok : prior t)
    (px : (graph field GPrime).point x) (sx : (graph field GPrime).strip t f x)
    (py : (graph field GPrime).point y) (sy : (graph field GPrime).strip t g y)
    (pz : (graph field wrong).point z) (hz : (graph field wrong).halo t z)
    (no : ¬ Reach (Edge GPrime 40) x y)
    (xz : x ≠ z) (zy : z ≠ y) (first : distSq x z ≤ 40) (last : distSq z y ≤ 40) :
    Reveals t prior f x g y := by
  let I := field.innerTest
  let O := field.outerTest
  have good (G : Point → Prop) := (accepted (G := G) t I O prior).mpr ok
  have qx : (graph field wrong).point x := ⟨⟨.inl px.1.1,px.1.2⟩,px.2⟩
  have qy : (graph field wrong).point y := ⟨⟨.inl py.1.1,py.1.2⟩,py.2⟩
  constructor
  · intro yes
    have path := (together_iff (good GPrime) px sx py sy).mp yes
    apply no
    apply path.mono
    rintro u v ⟨_,_,pu,pv,edge⟩
    exact ⟨pu.1.1,pv.1.1,edge⟩
  · have lists := funext (all_ports t)
    rw [lists]
    apply (together_iff (good wrong) qx sx qy sy).mpr
    have hx := (valid field GPrime).strip_inside _ _ _ sx
    have hy := (valid field GPrime).strip_inside _ _ _ sy
    exact (Reach.single ⟨hx,hz,qx,pz,xz,first⟩).step ⟨hz,hy,pz,qy,zy,last⟩

/-- The new connection goes from the top strip to the right strip. -/
theorem top_right (ok : prior farm) : Reveals farm prior .top P .right Q := by
  refine via (z := Z) ok
    ⟨⟨prime_P,by decide,by decide⟩,by decide,by decide⟩ ?_
    ⟨⟨prime_Q,by decide,by decide⟩,by decide,by decide⟩ ?_
    ⟨⟨.inr (.inl rfl),by decide,by decide⟩,by decide,by decide⟩ ?_
    false_bridge.2 (by decide) (by decide) (by decide) (by decide)
  · change Grid.Strip 24 field.C 7330278 34866771 .top P.1.toNat P.2.toNat
    rw [six]
    exact (which_strips .top).1.mpr rfl
  · change Grid.Strip 24 field.C 7330278 34866771 .right Q.1.toNat Q.2.toNat
    rw [six]
    exact (which_strips .right).2.1.mpr rfl
  · change Grid.Halo 24 field.C 7330278 34866771 Z.1.toNat Z.2.toNat
    rw [six]
    exact works.1

def secondFarm : field.Tile :=
  ⟨11704478,33651596,280907479,807638314,by unfold Grid.InOctant; decide,
    by unfold Grid.Band; decide,by unfold Grid.Band; decide⟩

def above : Point := (280907477,807638320)

/-- Two primes on one vertical line, ten apart. Here the second
    jump uses the entire allowance. -/
theorem other_jumps :
    Twin.A = (280907477,807638310) ∧
    distSq Twin.A Twin.Z' = 20 ∧ distSq Twin.Z' above = 40 ∧
    distSq Twin.A above = 100 := by decide

/-- A lies on two strips. Both of its appearances now carry the name
    of the group behind the port of the prime ten units above it. -/
theorem other_ports (ok : prior secondFarm) :
    Reveals secondFarm prior .left Twin.A .left above ∧
    Reveals secondFarm prior .bottom Twin.A .left above := by
  have realA : GPrime Twin.A := (Twin.six_neighbours.mpr List.mem_cons_self).1
  have realB : GPrime above := (Twin.six_neighbours.mpr (by decide)).1
  have no : ¬ Reach (Edge GPrime 40) Twin.A above :=
    fun h => (by decide : above ≠ Twin.A) (Twin.singleton.mp h)
  have hit (side : Grid.Face) (s : side = .left ∨ side = .bottom) :
      Reveals secondFarm prior side Twin.A .left above := by
    refine via (z := Twin.Z') ok
      ⟨⟨realA,by decide,by decide⟩,by decide,by decide⟩ ?_
      ⟨⟨realB,by decide,by decide⟩,by decide,by decide⟩ ?_
      ⟨⟨.inr (.inr rfl),by decide,by decide⟩,by decide,by decide⟩ ?_
      no (by decide) (by decide) (by decide) (by decide)
    · change Grid.Strip 24 field.C 11704478 33651596 side Twin.A.1.toNat Twin.A.2.toNat
      rw [six]
      rcases s with rfl | rfl <;>
        simp [Grid.Strip,Grid.Halo,Grid.WideBand,Grid.Near,other_jumps.1]
    · change Grid.Strip 24 field.C 11704478 33651596 .left above.1.toNat above.2.toNat
      rw [six]
      simp [Grid.Strip,Grid.Halo,Grid.WideBand,Grid.Near,above]
    · change Grid.Halo 24 field.C 11704478 33651596 Twin.Z'.1.toNat Twin.Z'.2.toNat
      rw [six]
      unfold Grid.Halo Grid.WideBand
      decide
  exact ⟨hit .left (.inl rfl),hit .bottom (.inr rfl)⟩

/-- Take the earlier stages to have succeeded at both farms. The letter
    changes in each case. No slot numbers or labels are assumed. -/
theorem two_changes :
    field.packets field.ideal (fun _ => True) farm ≠
      letter field wrong field.innerTest field.outerTest (fun _ => True) farm ∧
    field.packets field.ideal (fun _ => True) secondFarm ≠
      letter field wrong field.innerTest field.outerTest (fun _ => True) secondFarm :=
  ⟨different (top_right (prior := fun _ => True) trivial),
    different (other_ports (prior := fun _ => True) trivial).1⟩

end TileOp.Landings.Side
