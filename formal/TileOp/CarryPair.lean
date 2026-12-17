import TileOp.OuterPair

/-!
# What happens when a jump carries into bit 48?

Here the competing maxima are adjacent primes. They belong to one
group, they share a port, and the same tile counts them both. Their
squared norms straddle 2^48. Storing the norm unshifted in the high
field would choose the nearer prime.

This is a local test of the reporting arithmetic. The two primes
form an isolated component and contribute nothing to the count from
the origin.
-/

namespace TileOp.CarryPair

open Radial Lucas
open OuterPair (Pair Two sites screen)
open Source34 (shell)
open Source32.Census (Owns Measures)

set_option maxRecDepth 4096

variable {K : Int} {p : Point}

def P : Point := (262199,16775166)
def Q : Point := (262200,16775167)

theorem geometry :
    distSq P Q = 2 ∧ normSq P = 2^48 - 34067499 ∧ normSq Q = 2^48 + 7233 ∧
    normSq P < normSq Q := by decide

/-! ## The full component -/

private def p2 := certify 2 1 [] rfl
private def p3 := certify 3 2 [p2] rfl
private def p5 := certify 5 2 [p2, p2] rfl
private def p7 := certify 7 3 [p2, p3] rfl
private def p11 := certify 11 2 [p2, p5] rfl
private def p13 := certify 13 2 [p2, p2, p3] rfl
private def p29 := certify 29 2 [p2, p2, p7] rfl
private def p313 := certify 313 10 [p2, p2, p2, p3, p13] rfl
private def p397 := certify 397 5 [p2, p2, p3, p3, p11] rfl
private def p491 := certify 491 2 [p2, p5, p7, p7] rfl
private def p541 := certify 541 2 [p2, p2, p3, p3, p3, p5] rfl
private def p769 := certify 769 11 [p2, p2, p2, p2, p2, p2, p2, p2, p3] rfl
private def p983 := certify 983 5 [p2, p491] rfl
private def p6353 := certify 6353 3 [p2, p2, p2, p2, p397] rfl
private def p16231 := certify 16231 3 [p2, p3, p5, p541] rfl
private def p46141 := certify 46141 10 [p2, p2, p3, p5, p769] rfl
private def p97387 := certify 97387 2 [p2, p3, p16231] rfl
private def p737251 := certify 737251 2 [p2, p3, p5, p5, p5, p983] rfl
private def p44935335671 := certify 44935335671 7 [p2, p5, p46141, p97387] rfl
private def p23456245220263 := certify 23456245220263 3 [p2, p3, p3, p29, p44935335671] rfl
private def p281474942643157 := certify 281474942643157 2 [p2, p2, p3, p23456245220263] rfl
private def p281474976717889 := certify 281474976717889 7
    [p2, p2, p2, p2, p2, p2, p3, p313, p6353, p737251] rfl

theorem site_P : shell.graph.point P :=
  ⟨⟨.inl ⟨by decide,by decide,p281474942643157.certified⟩,by decide,by decide⟩,by decide,by decide⟩

theorem site_Q : shell.graph.point Q :=
  ⟨⟨.inl ⟨by decide,by decide,p281474976717889.certified⟩,by decide,by decide⟩,by decide,by decide⟩

theorem sizes : (sites P Q 34).length = 126 ∧ (sites P Q 40).length = 146 := by decide +kernel

theorem survivors : (sites P Q 40).filter screen = [P,Q] := by decide +kernel

theorem isolated (lo : 2 ≤ K) (cap : K ≤ 40) : Two P Q K := by
  refine ⟨⟨site_P.1.1,site_Q.1.1,by decide,Int.le_trans (by decide) lo⟩,?_⟩
  intro p q hp e
  have mem := OuterPair.pair_landing (by decide) (by decide) (Int.le_refl 40) cap hp e
  rw [survivors] at mem
  simpa only [List.mem_cons,List.not_mem_nil,or_false] using mem

theorem component (lo : 2 ≤ K) (cap : K ≤ 40) :
    Reach (Edge GPrime K) P p ↔ Pair P Q p :=
  (isolated lo cap).component (.inl rfl)

theorem no_origin (hp : Pair P Q p) : ¬ OriginReach GPrime 34 p :=
  (isolated (by decide) (by decide)).no_origin (by decide) (by decide) hp

theorem no_source (hp : Pair P Q p) : ¬ Source34.Source p := by
  intro h
  exact no_origin hp (Source34.source_reached h).2

/-! ## A shared face

The seam is y = 16,775,168. The lower and upper jobs have exactly the
same strip. Its component containing P is all of {P,Q} on either side.
-/

def lower : shell.Tile :=
  ⟨1024,65527,262199,16775166,Grid.ring_in_octant site_P,
   by unfold Grid.Band; decide,by unfold Grid.Band; decide⟩

def upper : shell.Tile :=
  ⟨1024,65528,262199,16775168,by unfold Grid.InOctant; decide,
    by unfold Grid.Band; decide,by unfold Grid.Band; decide⟩

theorem opposite : shell.graph.opposite lower .top upper .bottom := ⟨rfl,rfl⟩

theorem same_strip :
    shell.graph.strip lower .top p ↔ shell.graph.strip upper .bottom p := by
  rw [shell.valid.shared _ _ _ _ _ opposite,
    shell.valid.shared _ _ _ _ _ (shell.valid.opposite_symm _ _ _ _ opposite)]
  exact and_comm

theorem strip_box :
    shell.graph.strip lower .top p ↔
    262139 ≤ p.1 ∧ p.1 ≤ 262405 ∧ 16775163 ≤ p.2 ∧ p.2 ≤ 16775173 := by
  change Grid.Strip 256 shell.C 1024 65527 .top p.1.toNat p.2.toNat ↔ _
  rw [OuterPair.margin]
  unfold Grid.Strip Grid.Halo Grid.WideBand Grid.Near
  omega

theorem lower_sites : shell.graph.strip lower .top P ∧ shell.graph.strip lower .top Q :=
  ⟨strip_box.mpr (by decide),strip_box.mpr (by decide)⟩

theorem upper_sites : shell.graph.strip upper .bottom P ∧ shell.graph.strip upper .bottom Q :=
  ⟨same_strip.mp lower_sites.1,same_strip.mp lower_sites.2⟩

theorem lower_component :
    Reach (shell.graph.induced (shell.graph.strip lower .top)) P p ↔ Pair P Q p :=
  (isolated (by decide) (by decide)).restrict site_P site_Q lower_sites.1 lower_sites.2

theorem upper_component :
    Reach (shell.graph.induced (shell.graph.strip upper .bottom)) P p ↔ Pair P Q p :=
  (isolated (by decide) (by decide)).restrict site_P site_Q upper_sites.1 upper_sites.2

def lowerPort : shell.graph.Port :=
  ⟨lower,.top,Pair P Q,P,site_P,lower_sites.1,funext fun _ => propext lower_component.symm⟩

def upperPort : shell.graph.Port :=
  ⟨upper,.bottom,Pair P Q,P,site_P,upper_sites.1,funext fun _ => propext upper_component.symm⟩

theorem shared_port : shell.graph.bridge lowerPort upperPort := ⟨opposite,rfl⟩

/-- The first strip member uses the along-face coordinate first.
    The two possible union–find roots play no role in that choice. -/
def faceKey (u : shell.graph.Port) :=
  Survey.relative (Annulus.axes u.face) (shell.reference u.tile u.face)

theorem relative_coordinates :
    faceKey lowerPort P = (55,-2) ∧ faceKey lowerPort Q = (56,-1) ∧
    faceKey lowerPort = faceKey upperPort := ⟨rfl,rfl,rfl⟩

theorem representative :
    Survey.first (faceKey lowerPort) lowerPort.members P ∧
    Survey.first (faceKey upperPort) upperPort.members P := by
  have h : Survey.first (faceKey lowerPort) (Pair P Q) P := by
    refine ⟨.inl rfl,?_⟩
    rintro z (rfl | rfl) <;> unfold Survey.lex <;> decide
  exact ⟨h,h⟩

/-! ## Two views of the port, one count

A strip can have more points than the part of the group owned by
the tile. Here the upper tile owns neither point.
-/

theorem groups (u : shell.graph.Port) (members : u.members = Pair P Q) :
    shell.graph.group u p ↔ Pair P Q p := by
  constructor
  · rintro ⟨w,hw,path⟩
    rw [members] at hw
    have full : Reach (Edge GPrime 34) w p := (shell.graph.global_walk path).mono fun _ _ e =>
      ⟨e.1.1.1,e.2.1.1.1,e.2.2⟩
    exact ((isolated (by decide) (by decide)).component hw).mp full
  · exact fun h => ⟨p,by rw [members]; exact h,.refl⟩

theorem ownership :
    Owns shell lower P ∧ Owns shell lower Q ∧ ¬ Owns shell upper P ∧ ¬ Owns shell upper Q := by
  unfold Owns
  decide

def owned (u : shell.graph.Port) (p : Point) := shell.graph.group u p ∧ Owns shell u.tile p

theorem lower_iff : owned lowerPort p ↔ Pair P Q p := by
  rw [owned,groups lowerPort rfl]
  refine ⟨And.left,fun h => ⟨h,?_⟩⟩
  rcases h with rfl | rfl
  · exact ownership.1
  · exact ownership.2.1

theorem none_above : ¬ owned upperPort p := by
  rw [owned,groups upperPort rfl]
  rintro ⟨rfl | rfl,h⟩
  · exact ownership.2.2.1 h
  · exact ownership.2.2.2 h

/-! ## The carry

Both coordinate bytes fit. In the old format, shifting Q's norm by
sixteen would lose exactly 2^48 from the decoded norm, leaving 7,233.
-/

open PackedPeak (key oldKey byteX byteY decode maximum restore)

theorem offsets :
    byteX (key P) = 55 ∧ byteY (key P) = 254 ∧
    byteX (key Q) = 56 ∧ byteY (key Q) = 255 := by decide +kernel

theorem old_words :
    oldKey P = 18446741841061951486 ∧ oldKey Q = 474036479 ∧
    (oldKey Q >>> 16).toNat = 7233 ∧ max (oldKey P) (oldKey Q) = oldKey P := by
  decide +kernel

theorem new_words :
    key P = 4611685460265482238 ∧ key Q = 4611686018545891583 ∧
    decode (key P) = 281474942643157 ∧ decode (key Q) = 281474976717889 := by
  decide +kernel

theorem winner :
    maximum [P,Q] = key Q ∧ maximum [Q,P] = key Q ∧
    restore lower.col lower.row (maximum [P,Q]) = Q ∧
    ((decode (maximum [P,Q])).toNat : Int) = normSq Q := by decide +kernel

/-- The same two-prime port contributes two owned sites below and
    zero above, in the census's count-and-maximum specification. -/
theorem weights :
    Measures (owned lowerPort) ⟨2,(decode (maximum [P,Q])).toNat⟩ ∧
    Measures (owned upperPort) ⟨0,(decode (maximum [])).toNat⟩ := by
  constructor
  · refine ⟨⟨[P,Q],by decide,?_,rfl⟩,?_,.inr ⟨Q,lower_iff.mpr (.inr rfl),winner.2.2.2.symm⟩⟩
    · intro z
      rw [lower_iff]
      simp only [Pair,List.mem_cons,List.not_mem_nil,or_false]
    · intro z hz
      change normSq z ≤ ((decode (maximum [P,Q])).toNat : Int)
      rw [winner.2.2.2]
      rcases lower_iff.mp hz with rfl | rfl <;> decide
  · exact ⟨⟨[],by decide,fun z => ⟨fun h => False.elim (List.not_mem_nil h),
        fun h => False.elim (none_above h)⟩,rfl⟩,
      fun _ h => False.elim (none_above h),.inl rfl⟩

end TileOp.CarryPair
