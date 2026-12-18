import Ink

/-!
# Can I also do this in an empty tile?

Here is a small annulus where one composite dot sits clear of every
strip and collar and has no neighbour at all. There are no Gaussian
primes in its halo. Both reports pass their checks. They differ in
exactly one byte.
-/

namespace TileOp.Ink.Empty
open Radial Local

private theorem margin : Grid.floorRoot 2 = 1 := by
  have lo := Grid.le_floorRoot.mpr (show 1 * 1 ≤ 2 by decide)
  have hi : ¬ 2 ≤ Grid.floorRoot 2 := mt Grid.le_floorRoot.mp (by decide)
  omega

def shell : Annulus :=
  ⟨2, 317, 327, 5, by decide, by decide, by decide,
    by change 2 * Grid.floorRoot 2 < 5; rw [margin]; decide, by decide⟩

def job : shell.Tile :=
  ⟨26,59,132,297,by unfold Grid.InOctant Grid.Band; decide⟩

def dot : Point := (132,297)

def extra (p : Point) : Prop := GPrime p ∨ p = dot

private def atSite (i j : Fin 8) : Point := (129 + i.val,294 + j.val)

/-- For each of the 64 positions we either have a factor of the norm
    or are outside both the shell and the jump disk about the new dot. -/
private theorem factors : ∀ i j : Fin 8,
    let p := atSite i j
    let n := (normSq p).toNat
    normSq p ≤ 327 ^ 2 ∨ distSq dot p ≤ 2 →
    ∃ d : Fin 194, d.val ≠ 1 ∧ d.val ≠ n ∧ d.val ∣ n := by
  decide +kernel

private theorem clear (p : Point) (x : 129 ≤ p.1 ∧ p.1 ≤ 136)
    (y : 294 ≤ p.2 ∧ p.2 ≤ 301) (h : normSq p ≤ 327 ^ 2 ∨ distSq dot p ≤ 2) :
    ¬ GPrime p := by
  let i : Fin 8 := ⟨(p.1 - 129).toNat, by omega⟩
  let j : Fin 8 := ⟨(p.2 - 294).toNat, by omega⟩
  have here : atSite i j = p := by
    apply Prod.ext <;> simp only [atSite,i,j] <;> omega
  have check := factors i j
  dsimp only at check
  rw [here] at check
  obtain ⟨d,one,self,dvd⟩ := check h
  rintro (⟨_,_,prime⟩ | ⟨axis,_⟩ | ⟨axis,_⟩)
  · exact (prime.2 d.val dvd).elim one self
  · omega
  · omega

private theorem alone {u : Point} (h : Reach (Edge extra shell.K) dot u) : u = dot := by
  induction h with
  | refl => rfl
  | step _ e ih =>
    subst_vars
    rcases e.2.1 with prime | equal
    · have close : distSq dot _ ≤ 2 := e.2.2.2
      have b := bounds_of_distSq (C := 1) (by decide) (by decide) close
      simp only [dot] at b
      exact False.elim (clear _ (by omega) (by omega) (.inr close) prime)
    · exact equal

theorem hidden : Change shell GPrime extra shell.innerTest shell.outerTest := by
  refine ⟨fun _ h => .inl h,?_⟩
  intro p hp new u path
  have hp' := hp.1.1.resolve_left new
  subst p
  have hu := alone path
  subst u
  refine ⟨by unfold Annulus.innerTest; decide,by unfold Annulus.outerTest; decide,?_⟩
  intro t f touch
  change Grid.Strip 5 shell.C t.col t.row f 132 297 at touch
  rw [show shell.C = 1 from margin] at touch
  cases f <;> simp only [Grid.Strip, Grid.Near] at touch <;> omega

private theorem empty (p : Point) : ¬ site shell GPrime job p := by
  intro h
  have halo : Grid.Halo 5 shell.C 26 59 p.1.toNat p.2.toNat := h.2
  rw [show shell.C = 1 from margin] at halo
  unfold Grid.Halo Grid.WideBand at halo
  exact clear p (by omega) (by omega) (.inl h.1.2.2) h.1.1.1

private theorem filled : site shell extra job dot := by
  refine ⟨⟨⟨.inr rfl,by decide,by decide⟩,by decide,by decide⟩,?_⟩
  change Grid.Halo 5 shell.C 26 59 132 297
  rw [show shell.C = 1 from margin]
  unfold Grid.Halo Grid.WideBand
  decide

theorem witness : (∀ p, ¬ site shell GPrime job p) ∧
    site shell extra job dot ∧ ¬ GPrime dot :=
  ⟨empty,filled,fun prime =>
    empty dot ⟨⟨⟨prime,filled.1.1.2⟩,filled.1.2⟩,filled.2⟩⟩

private theorem fits : (layout shell GPrime).capacities
    shell.innerTest shell.outerTest Annulus.face job := by
  have no : number shell GPrime shell.innerTest shell.outerTest job ≤ 128 := by
    apply Nat.le_of_not_lt
    intro many
    obtain ⟨p,h,_⟩ := (range (a := shell) (t := job) (P := GPrime)
      (I := shell.innerTest) (O := shell.outerTest) 1).mpr ⟨by decide,by omega⟩
    exact empty p h.1
  refine ⟨?_,no⟩
  have nil (f : Grid.Face) : (layout shell GPrime).entries job f = [] := by
    apply List.eq_nil_iff_forall_not_mem.mpr
    intro v hv
    obtain ⟨p,hp,_⟩ := ((layout shell GPrime).complete job f v).mp hv
    exact empty p ((((layout shell GPrime).bits job).sites_mem p).mp
      (((layout shell GPrime).strip_filter (valid shell GPrime) job f p).mp hp).1)
  simp only [nil, List.length_nil]
  decide

noncomputable def report (P : Point → Prop) :=
  letter shell P shell.innerTest shell.outerTest (fun _ => True) job

private theorem accepted (P : Point → Prop)
    (cap : (layout shell P).capacities shell.innerTest shell.outerTest Annulus.face job) :
    Packet.accepted (report P) :=
  ((layout shell P).accepted_iff shell.innerTest shell.outerTest (valid shell P)
    Annulus.face (fun _ => True) job).mpr ⟨trivial, cap⟩

private theorem status (P : Point → Prop) (h : Packet.accepted (report P)) :
    Packet.read (report P) 228 = ((layout shell P).statusByte job).val := by
  unfold report letter at *
  rw [Encoding.emit_valid _ _ _ _ _ _ job h,Packet.status_at]
  rfl

theorem before : Packet.accepted (report GPrime) ∧ Packet.read (report GPrime) 228 = 2 := by
  have ok := accepted GPrime fits
  have none : ((layout shell GPrime).bits job).sites.isEmpty = true := by
    simp only [List.isEmpty_iff, List.eq_nil_iff_forall_not_mem, Bitmap.sites_mem]
    exact empty
  refine ⟨ok,?_⟩
  rw [status GPrime ok, Encoding.statusByte, if_pos none]
  rfl

theorem after : Packet.accepted (report extra) ∧ Packet.read (report extra) 228 = 0 := by
  have ok := accepted extra ((hidden.capacity job).mp fits)
  have some : ¬ ((layout shell extra).bits job).sites.isEmpty = true := by
    simp only [List.isEmpty_iff, List.eq_nil_iff_forall_not_mem, Bitmap.sites_mem]
    exact fun none => none dot filled
  refine ⟨ok,?_⟩
  rw [status extra ok, Encoding.statusByte, if_neg some]
  rfl

private theorem other (r : Packet.Fields) (b : Packet.Byte) (p : Fin 256) (h : p.val ≠ 228) :
    Packet.encode r p = Packet.encode {r with status := b} p := by
  apply Fin.ext
  change Packet.field r p.val % 256 = Packet.field {r with status := b} p.val % 256
  rw [Packet.field,Packet.field,if_neg h,if_neg h]
  rfl

/-- The two ordinary encodings disagree at precisely byte 228. -/
theorem difference (p : Fin 256) : report GPrime p ≠ report extra p ↔ p.val = 228 := by
  constructor
  · intro different
    apply Classical.byContradiction
    intro elsewhere
    apply different
    have ok := before.1
    have ok' := after.1
    have faces : (layout shell GPrime).entries job = (layout shell extra).entries job :=
      funext (hidden.entries job)
    have values : ((layout shell GPrime).densify shell.innerTest shell.outerTest
        (valid shell GPrime)).value job = ((layout shell extra).densify shell.innerTest
        shell.outerTest (valid shell extra)).value job := funext fun f =>
      funext (hidden.same_value job f)
    unfold report letter at *
    rw [Encoding.emit_valid _ _ _ _ _ _ job ok,Encoding.emit_valid _ _ _ _ _ _ job ok',
      other _ ((layout shell extra).statusByte job) p elsewhere]
    unfold Encoding.fields
    rw [faces,values,hidden.mask job _ (fun _ h => .inl h),hidden.mask job _ (fun _ h => .inr h)]
  · intro here equal
    have h : Packet.read (report GPrime) 228 = Packet.read (report extra) 228 := by
      rw [← here,Packet.read,Packet.read,dif_pos p.isLt,dif_pos p.isLt]
      exact congrArg Fin.val equal
    rw [before.2,after.2] at h
    exact absurd h (by decide)

/-- Exactly one byte in the entire collection changes. -/
theorem one_byte (t : shell.Tile) (p : Fin 256) :
    letter shell GPrime shell.innerTest shell.outerTest (fun _ => True) t p ≠
    letter shell extra shell.innerTest shell.outerTest (fun _ => True) t p ↔
      t = job ∧ p.val = 228 := by
  by_cases here : t = job
  · subst t
    exact (difference p).trans (iff_and_self.mpr (fun _ => rfl))
  have same := hidden.encoded t (by
    intro z present halo
    rcases present.1.1 with prime | rfl
    · exact ⟨z,⟨⟨prime,present.1.2⟩,present.2⟩,halo⟩
    change Grid.Halo 5 shell.C t.col t.row 132 297 at halo
    rw [show shell.C = 1 from margin] at halo
    unfold Grid.Halo Grid.WideBand at halo
    exact False.elim (here (Grid.Job.ext (by change t.col = 26; omega)
      (by change t.row = 59; omega))))
  unfold letter Encoding.emit
  by_cases ok : (layout shell GPrime).capacities shell.innerTest shell.outerTest Annulus.face t
  · rw [if_pos ⟨trivial,ok⟩,if_pos ⟨trivial,(hidden.capacity t).mp ok⟩,same]
    simp [here]
  · rw [if_neg (fun h => ok h.2),if_neg (fun h => ok ((hidden.capacity t).mpr h.2))]
    simp [here]

end TileOp.Ink.Empty
