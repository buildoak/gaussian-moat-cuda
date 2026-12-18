import InkRoots

/-!
# What is missing from the 256 bytes?

These results compare two applications of the ordinary encoder
(`Local.Encoding.emit`). The letter carries neither the number of
unreported groups nor the number of sites. It does have an empty bit.
Take care not to fill or empty a whole halo.
-/

namespace TileOp.Ink
open Radial Local

variable {a : Annulus} {P Q I O : Point → Prop} {t : a.Tile} {x : Point}

private theorem marked (p : (graph a P).Port) (m : p.members x) :
    seen a P I O p.tile x := by
  have validMember := (graph a P).member_valid (valid a P) m
  exact ⟨(graph a P).group_valid (valid a P) ((graph a P).group_mem m),
    .inr (.inr ⟨p.face,validMember.2⟩)⟩

private theorem at_member (p : (graph a P).Port) (m : p.members x) :
    ((layout a P).densify I O (valid a P)).name p = label a P I O p.tile x := by
  have validMember := (graph a P).group_valid (valid a P) ((graph a P).group_mem m)
  have eq := (halo_label (graph a P) (valid a P) rfl a.bound p
    ((layout a P).bits p.tile) ((layout a P).member p) validMember).mpr ((graph a P).group_mem m)
  exact congrArg ((layout a P).dense I O p.tile) eq

private theorem past_end (f : Grid.Face) (k : Nat)
    (miss : ¬ k < ((layout a P).entries t f).length) :
    ((layout a P).densify I O (valid a P)).value t f k = 0 := by
  let A := (layout a P).densify I O (valid a P)
  have no : ¬∃ n, A.row t f k n := fun e =>
    miss ((A.row_count (valid a P) rfl t f k).mp e)
  rw [Encoding.value, dif_neg no]

namespace Change

variable (c : Change a P Q I O)
include c

/-- Identical entries in both strip lists allow both readers to
    pick a single site as an intermediary, regardless of which sites
    the actual encoding chose to represent the port. -/
theorem same_value (t : a.Tile) (f : Grid.Face) (k : Nat) :
    ((layout a P).densify I O (valid a P)).value t f k =
    ((layout a Q).densify I O (valid a Q)).value t f k := by
  let A := (layout a P).densify I O (valid a P)
  let B := (layout a Q).densify I O (valid a Q)
  by_cases present : k < ((layout a P).entries t f).length
  · have present' := present
    rw [c.entries t f] at present'
    obtain ⟨p,hp,fp,kp,ep⟩ := (A.value_iff (valid a P) rfl t f k _).mp ⟨present,rfl⟩
    obtain ⟨q,hq,fq,kq,eq⟩ := (B.value_iff (valid a Q) rfl t f k _).mp ⟨present',rfl⟩
    have pslot := A.position p
    rw [hp,fp,kp] at pslot
    have qslot := B.position q
    rw [hq,fq,kq] at qslot
    change ((layout a P).entries t f)[k]? = some p.members at pslot
    rw [c.entries t f] at pslot
    have same := Option.some.inj (pslot.symm.trans qslot)
    obtain ⟨z,hz⟩ := (graph a P).port_nonempty p
    have hz' : q.members z := by rw [← same]; exact hz
    have mark : seen a P I O t z := hp ▸ marked p hz
    change A.value t f k = B.value t f k
    rw [← ep, ← eq]
    exact (at_member p hz).trans
      ((show label a P I O p.tile z = label a Q I O q.tile z by
        rw [hp,hq]; exact c.same_label mark).trans (at_member q hz').symm)
  · have absent := present
    rw [c.entries t f] at absent
    rw [past_end f k present,past_end f k absent]

/-- Both ORs can be compared one marked site at a time. This also
    covers a retained group which does not supply a port. -/
theorem mask (t : a.Tile) (J : Point → Prop) (why : ∀ p, J p → I p ∨ O p) :
    (layout a P).markBit I O J t = (layout a Q).markBit I O J t := by
  funext j
  rw [Bool.eq_iff_iff, Encoding.markBit_iff, Encoding.markBit_iff]
  constructor
  · rintro ⟨z,hz,hj,eq⟩
    have h : seen a P I O t z :=
      ⟨(((layout a P).bits t).sites_mem z).mp hz, (why z hj).imp_right Or.inl⟩
    exact ⟨z,(((layout a Q).bits t).sites_mem z).mpr (c.keep h.1),hj,
      (c.same_label h).symm.trans eq⟩
  · rintro ⟨z,hz,hj,eq⟩
    have h : seen a Q I O t z :=
      ⟨(((layout a Q).bits t).sites_mem z).mp hz, (why z hj).imp_right Or.inl⟩
    exact ⟨z,(((layout a P).bits t).sites_mem z).mpr (c.already h).1,hj,
      (c.same_label (c.already h)).trans eq⟩

theorem same_status (t : a.Tile)
    (occupied : ∀ z, (graph a Q).point z → (graph a Q).halo t z →
      ∃ p, (graph a P).point p ∧ (graph a P).halo t p) :
    (layout a P).statusByte t = (layout a Q).statusByte t := by
  have empty : ((layout a P).bits t).sites.isEmpty = ((layout a Q).bits t).sites.isEmpty := by
    rw [Bool.eq_iff_iff]
    simp only [List.isEmpty_iff, List.eq_nil_iff_forall_not_mem,
      Bitmap.sites_mem]
    exact ⟨fun old z hz => (occupied z hz.1 hz.2).elim fun p hp => old p hp,
      fun added z hz => added z (c.keep hz)⟩
  rw [Encoding.statusByte, Encoding.statusByte, empty]

/-- The two final capacity checks always give the same result.
    Candidate and prime storage are earlier checks. -/
theorem capacity (t : a.Tile) :
    (layout a P).capacities I O Annulus.face t ↔
    (layout a Q).capacities I O Annulus.face t := by
  have faces : (layout a P).entries t = (layout a Q).entries t := funext (c.entries t)
  unfold Encoding.capacities
  rw [faces, show ((layout a P).rootMask I O t).count true =
    ((layout a Q).rootMask I O t).count true from c.same_number t]

theorem encoded (t : a.Tile)
    (occupied : ∀ z, (graph a Q).point z → (graph a Q).halo t z →
      ∃ p, (graph a P).point p ∧ (graph a P).halo t p) :
    (layout a P).fields I O (valid a P) Annulus.face ((layout a P).statusByte t) t =
    (layout a Q).fields I O (valid a Q) Annulus.face ((layout a Q).statusByte t) t := by
  have faces : (layout a P).entries t = (layout a Q).entries t := funext (c.entries t)
  have tags : ((layout a P).densify I O (valid a P)).value t =
      ((layout a Q).densify I O (valid a Q)).value t :=
    funext fun f => funext (c.same_value t f)
  unfold Encoding.fields
  rw [faces,tags,c.mask t I (fun _ h => .inl h),c.mask t O (fun _ h => .inr h),
    c.same_status t occupied]

end Change

/-- All bytes agree. The common `prior` records earlier validity,
    including storage for the sieve candidates and occupied sites.
    No assumption about the root numbering or final capacity is needed. -/
theorem unchanged (a : Annulus) (P Q I O : Point → Prop) (prior : a.Tile → Prop)
    (le : ∀ z, P z → Q z)
    (hidden : ∀ z, (graph a Q).point z → ¬ P z → ∀ u, Reach (Edge Q a.K) z u →
      ¬ I u ∧ ¬ O u ∧ ∀ t f, ¬ (graph a Q).strip t f u)
    (occupied : ∀ t z, (graph a Q).point z → (graph a Q).halo t z →
      ∃ p, (graph a P).point p ∧ (graph a P).halo t p) :
    letter a P I O prior = letter a Q I O prior := by
  have c : Change a P Q I O := ⟨le,hidden⟩
  funext t
  unfold letter Encoding.emit
  have same := and_congr_right (a := prior t) fun _ => c.capacity t
  by_cases ok : prior t ∧ (layout a P).capacities I O Annulus.face t
  · rw [if_pos ok, if_pos (same.mp ok), c.encoded t (occupied t)]
  · rw [if_neg ok, if_neg (mt same.mpr ok)]

/-- To keep a halo nonempty it suffices that each new dot have
    an old neighbour. Since it is off every strip, every halo containing
    the dot contains the whole jump disk about it. -/
theorem with_neighbours (a : Annulus) (P Q I O : Point → Prop) (prior : a.Tile → Prop)
    (le : ∀ z, P z → Q z)
    (hidden : ∀ z, (graph a Q).point z → ¬ P z → ∀ u, Reach (Edge Q a.K) z u →
      ¬ I u ∧ ¬ O u ∧ ∀ t f, ¬ (graph a Q).strip t f u)
    (neighbours : ∀ z, (graph a Q).point z → ¬ P z →
      ∃ p, (graph a P).point p ∧ distSq z p ≤ a.K) :
    letter a P I O prior = letter a Q I O prior := by
  apply unchanged a P Q I O prior le hidden
  intro t z hz ht
  by_cases old : P z
  · exact ⟨z,⟨⟨old,hz.1.2⟩,hz.2⟩,ht⟩
  have proper : (graph a Q).proper t z := by
    apply Classical.byContradiction
    intro outside
    obtain ⟨f,hf⟩ := (valid a Q).margin t z ht outside
    exact (hidden z hz old z .refl).2.2 t f hf
  obtain ⟨p,hp,near⟩ := neighbours z hz old
  have c : Change a P Q I O := ⟨le,hidden⟩
  have ne : z ≠ p := fun eq => old (eq.symm ▸ hp.1.1)
  exact ⟨p,hp,(valid a Q).jump t z p proper ⟨hz,c.larger hp,ne,near⟩⟩

end TileOp.Ink
