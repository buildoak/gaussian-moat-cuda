import TileOp.Four
import TileOp.PrimeCertificate

/-!
# How far apart are the two pictures in the introduction?

In §1.5 it is enough to find *one* pair separated by a squared
distance of eight, and to check that the picture contains no closer
pair. This includes the origin itself and every symmetry in the plane.

In §2.2 a vertical line and the outer edge of the computed set play
different roles. Two primes witness the distinction.
-/

namespace TileOp.Illustrations

open Radial Annulus

def track : List Point := [(19,44),(19,46),(20,47),(20,49),(20,51),(20,53)]

theorem walk : Four.shell.Witness track := Four.six_points

private theorem table :
    ∀ x ∈ ((0,0) :: Four.sites), ∀ y ∈ track,
      8 ≤ distSq x y ∧ (distSq x y = 8 → x = (17,42) ∧ y = (19,44)) := by
  decide +kernel

/-- For equality even the two folded endpoints are forced. -/
theorem gap {p q : Point} (hp : OriginReach GPrime 4 p) (hq : fold q ∈ track) :
    8 ≤ distSq p q ∧ (distSq p q = 8 → fold p = (17,42) ∧ fold q = (19,44)) := by
  have hit : fold p ∈ (0,0) :: Four.sites := by
    rcases (Four.origin_iff p).mp hp with rfl | inside
    · exact List.mem_cons.mpr (.inl (by decide))
    · exact List.mem_cons.mpr (.inr inside)
  have h := table _ hit _ hq
  have le := fold_nonexpansive p q
  exact ⟨Int.le_trans h.1 le,fun eq => h.2 (by omega)⟩

theorem attained :
    OriginReach GPrime 4 (17,42) ∧ (19,44) ∈ track ∧ distSq (17,42) (19,44) = 8 :=
  ⟨Four.endpoint.1, by decide, by decide⟩

set_option maxRecDepth 4096

private def p2 := Lucas.certify 2 1 [] rfl
private def p3 := Lucas.certify 3 2 [p2] rfl
private def p5 := Lucas.certify 5 2 [p2, p2] rfl
private def p11 := Lucas.certify 11 2 [p2, p5] rfl
private def p23 := Lucas.certify 23 5 [p2, p11] rfl
private def p7 := Lucas.certify 7 3 [p2, p3] rfl
private def p29 := Lucas.certify 29 2 [p2, p2, p7] rfl
private def p37 := Lucas.certify 37 2 [p2, p2, p3, p3] rfl
private def p1999 := Lucas.certify 1999 3 [p2, p3, p3, p3, p37] rfl
private def p31999992000001 := Lucas.certify 31999992000001 17 [p2, p2, p2, p2, p2, p2, p2, p2, p2, p3, p5, p5, p5, p5, p5, p5, p23, p29, p1999] rfl
private def p17 := Lucas.certify 17 3 [p2, p2, p2, p2] rfl
private def p71 := Lucas.certify 71 7 [p2, p5, p7] rfl
private def p73 := Lucas.certify 73 5 [p2, p2, p2, p3, p3] rfl
private def p877 := Lucas.certify 877 2 [p2, p2, p3, p73] rfl
private def p1657 := Lucas.certify 1657 11 [p2, p2, p2, p3, p3, p23] rfl
private def p19 := Lucas.certify 19 2 [p2, p3, p3] rfl
private def p4561 := Lucas.certify 4561 11 [p2, p2, p2, p2, p3, p5, p19] rfl
private def p31999960000013 := Lucas.certify 31999960000013 2 [p2, p2, p17, p71, p877, p1657, p4561] rfl

def inside : Point := (3999998,3999997)
def onLine : Point := (4000000,3999999)

/-- This is a legal step across the cut. It does not start at the origin. -/
theorem cut :
    Edge GPrime 26 inside onLine ∧ distSq inside onLine = 8 ∧
    inside.1 < 4000000 ∧ onLine.1 = 4000000 ∧ onLine.2 ≤ onLine.1 ∧
    5586757^2 < normSq onLine := by
  have a : GPrime inside := .inl ⟨by decide,by decide,p31999960000013.certified⟩
  have b : GPrime onLine := .inl ⟨by decide,by decide,p31999992000001.certified⟩
  exact ⟨⟨a,b,by decide,by decide⟩,by decide,by decide,by decide,by decide,by decide⟩

end TileOp.Illustrations
