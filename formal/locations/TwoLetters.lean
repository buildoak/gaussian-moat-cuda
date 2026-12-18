import ChangedPorts
import InkRoots

/-!
# Could there be a third letter?

There is no dependence on dots in the rest of the plane. We make
this precise for the ideal encoder instead of assuming it from the
way we describe the farms.
-/

namespace TileOp.Ink
open Radial Local

variable {a : Annulus} {G H : Point → Prop} {t : a.Tile}

/-- The same set of dots gives the same bitmap, point order and
    root numbers in this tile. -/
private theorem local_scan (eq : site a G t = site a H t) :
    ((layout a G).bits t).sites = ((layout a H).bits t).sites ∧
    root a G t = root a H t := by
  classical
  let scan := fun {V : Point → Prop} (b : Bitmap V) =>
    (b.sites, labels b.index (b.scan a.K a.C))
  have compare (U V : Point → Prop) [d : DecidablePred U] [e : DecidablePred V] (same : U = V)
      (u : ∀ p, U p → Bitmap.inBox (a.base t) a.pitch p)
      (v : ∀ p, V p → Bitmap.inBox (a.base t) a.pitch p) :
      scan (Bitmap.ofSquare U (a.base t) a.pitch (Nat.zero_lt_succ _) u) =
      scan (Bitmap.ofSquare V (a.base t) a.pitch (Nat.zero_lt_succ _) v) := by
    subst V
    rw [Subsingleton.elim e d]
  have h : scan ((layout a G).bits t) = scan ((layout a H).bits t) := by
    have fits (P : Point → Prop) (p : Point) (h : site a P t p) :
        Bitmap.inBox (a.base t) a.pitch p := by
      have hx : 0 ≤ p.1 := h.1.1.2.1
      have hy : p.1 ≤ p.2 := h.1.1.2.2
      have halo : Grid.Halo a.S a.C t.col t.row p.1.toNat p.2.toNat := h.2
      unfold Grid.Halo Grid.WideBand at halo
      rw [Nat.succ_mul,Nat.succ_mul] at halo
      simp only [Bitmap.inBox,Annulus.base,Annulus.pitch]
      omega
    unfold site at eq
    exact compare _ _ eq (fits G) (fits H)
  exact Prod.mk.inj h

/-- Instead of asking which member of the port the encoder chose,
    read the number at any member. -/
private theorem label_in_slot (G I O : Point → Prop) (f : Grid.Face) (k n : Nat) :
    ((layout a G).densify I O (valid a G)).row t f k n ↔
    ∃ m : Point → Prop, ((layout a G).entries t f)[k]? = some m ∧
      ∃ x, m x ∧ label a G I O t x = n := by
  let A := (layout a G).densify I O (valid a G)
  constructor
  · rintro ⟨p,rfl,rfl,rfl,rfl⟩
    exact ⟨_,A.position p,A.sample p,A.member p,rfl⟩
  · rintro ⟨m,entry,x,hx,rfl⟩
    have hk := (List.getElem?_eq_some_iff.mp entry).choose
    obtain ⟨_,p,rfl,rfl,rfl,_⟩ := (A.row_count (valid a G) rfl t f k).mpr hk
    have same : p.members = m := Option.some.inj ((A.position p).symm.trans entry)
    have member : p.members x := by rw [same]; exact hx
    have seen := (graph a G).group_mem member
    have good := (graph a G).group_valid (valid a G) seen
    have eq := (halo_label (graph a G) (valid a G) rfl a.bound p
      (A.bits p.tile) (A.member p) good).mpr seen
    exact ⟨p,rfl,rfl,rfl,congrArg (A.rename p.tile) eq⟩


/-- With the same local input and strip lists, every byte agrees.
    Neither the other halos nor the other letters enter this calculation. -/
theorem same_here (eq : site a G t = site a H t)
    (lists : (layout a G).entries t = (layout a H).entries t)
    (I O : Point → Prop) (prior : a.Tile → Prop) :
    letter a G I O prior t = letter a H I O prior t := by
  let A := layout a G
  let B := layout a H
  obtain ⟨dots,roots⟩ := local_scan eq
  have mask : A.rootMask I O t = B.rootMask I O t := by
    classical
    let bits := fun (ps : List Point) (r : Point → Nat) =>
      (List.range ps.length).map fun i => ps.any fun z =>
        decide (r z = i ∧ (I z ∨ O z ∨ ∃ f, (graph a G).strip t f z))
    change bits (A.bits t).sites (root a G t) = bits (B.bits t).sites (root a H t)
    rw [dots,roots]
  have numbers : label a G I O t = label a H I O t := by
    funext p
    unfold label Encoding.dense
    rw [roots,mask]
  have marks (J : Point → Prop) : A.markBit I O J t = B.markBit I O J t := by
    funext j
    rw [Bool.eq_iff_iff,Encoding.markBit_iff,Encoding.markBit_iff]
    change (∃ p ∈ (A.bits t).sites, J p ∧ label a G I O t p = j+1) ↔
      (∃ p ∈ (B.bits t).sites, J p ∧ label a H I O t p = j+1)
    rw [dots,numbers]
  have same : (A.densify I O (valid a G)).row t = (B.densify I O (valid a H)).row t := by
    funext f k n
    apply propext
    rw [label_in_slot,label_in_slot,lists,numbers]
  have names : (A.densify I O (valid a G)).value t = (B.densify I O (valid a H)).value t := by
    funext f k
    unfold Encoding.value
    rw [same]
  have capacity : A.capacities I O Annulus.face t ↔ B.capacities I O Annulus.face t := by
    unfold Encoding.capacities
    rw [lists,mask]
  have status : A.statusByte t = B.statusByte t := by
    unfold Encoding.statusByte
    rw [dots]
  have fields : A.fields I O (valid a G) Annulus.face (A.statusByte t) t =
      B.fields I O (valid a H) Annulus.face (B.statusByte t) t := by
    unfold Encoding.fields
    rw [lists,names,marks,marks,status]
  unfold letter Encoding.emit
  split
  · rename_i h
    rw [fields,if_pos ⟨h.1,capacity.mp h.2⟩]
  · rename_i h
    rw [if_neg (fun k => h ⟨k.1,capacity.mpr k.2⟩)]

end TileOp.Ink

namespace TileOp.Landings.Side
open Radial FalseBridge Local Ink

variable {t : field.Tile}

private theorem elsewhere (first : t ≠ farm) (second : t ≠ secondFarm) :
    site field GPrime t = site field wrong t := by
  funext p
  apply propext
  constructor
  · rintro ⟨⟨⟨h,o⟩,r⟩,u⟩
    exact ⟨⟨⟨.inl h,o⟩,r⟩,u⟩
  · rintro ⟨⟨⟨h,o⟩,r⟩,u⟩
    change Grid.Halo 24 field.C t.col t.row p.1.toNat p.2.toNat at u
    rw [six] at u
    rcases h with real | rfl | rfl
    · exact ⟨⟨⟨real,o⟩,r⟩,by rw [← six] at u; exact u⟩
    · apply False.elim
      apply first
      simp only [Grid.Halo,Grid.WideBand,Z] at u
      apply Grid.Job.ext <;> simp only [farm] <;> omega
    · apply False.elim
      apply second
      simp only [Grid.Halo,Grid.WideBand,Twin.Z'] at u
      apply Grid.Job.ext <;> simp only [secondFarm] <;> omega

/-- The complete list of changed letters, including the possible
    suppression of a report due to a failure at an earlier stage. -/
theorem which (prior : field.Tile → Prop) (t : field.Tile) :
    field.packets field.ideal prior t ≠
      letter field wrong field.innerTest field.outerTest prior t ↔
    prior t ∧ (t = farm ∨ t = secondFarm) := by
  constructor
  · intro changed
    rw [← original] at changed
    constructor
    · apply Classical.byContradiction
      intro stop
      have failure (G : Point → Prop) :
          letter field G field.innerTest field.outerTest prior t = Packet.overflow := by
        apply Encoding.emit_failed
        exact fun ok => stop ((accepted (G := G) t _ _ prior).mp ok)
      exact changed ((failure GPrime).trans (failure wrong).symm)
    · apply Classical.byContradiction
      intro other
      have eq := elsewhere (t := t) (fun e => other (.inl e)) (fun e => other (.inr e))
      exact changed (same_here eq (funext (all_ports t)) _ _ prior)
  · rintro ⟨ok,rfl | rfl⟩
    · exact different (top_right ok)
    · exact different (other_ports ok).1

/-- No earlier failure. Give me an arbitrary farm and I can tell
    you whether its letter will have changed. -/
theorem exactly_two (t : field.Tile) :
    field.packets field.ideal (fun _ => True) t ≠
      letter field wrong field.innerTest field.outerTest (fun _ => True) t ↔
    t = farm ∨ t = secondFarm := by
  rw [which, true_and]

theorem distinct_farms : farm ≠ secondFarm :=
  fun eq => (by decide : farm.col ≠ secondFarm.col) (congrArg Grid.Job.col eq)

end TileOp.Landings.Side
