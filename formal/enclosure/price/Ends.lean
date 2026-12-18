import Erase
import Ledger

/-!
# Finishing sooner

At landing 1,424 head four units to the right. We are in the final
six units of the disk and have saved one jump. Keep going to landing
1,425 instead, then jump six to the right for a third choice of finish.

The earlier finish is within a jump of each of
our other two finishes. We can decide between them after arriving there.

The two new primes need their own Lucas certificates. All earlier
landings, including their primality proofs, come from the original walk.
-/

namespace TileOp.Enclosure.Price
open Radial

set_option Elab.async false
set_option maxRecDepth 8192
set_option maxHeartbeats 8000000

-- From paths.verify.lucas applied to the two squared norms.
private def p2 := TwoFarm.certifyBlock 2 1
  [] (by decide +kernel)
private def p3 := TwoFarm.certifyBlock 3 2
  [p2] (by decide +kernel)
private def p5 := TwoFarm.certifyBlock 5 2
  [p2, p2] (by decide +kernel)
private def p7 := TwoFarm.certifyBlock 7 3
  [p2, p3] (by decide +kernel)
private def p11 := TwoFarm.certifyBlock 11 2
  [p2, p5] (by decide +kernel)
private def p13 := TwoFarm.certifyBlock 13 2
  [p2, p2, p3] (by decide +kernel)
private def p17 := TwoFarm.certifyBlock 17 3
  [p2, p2, p2, p2] (by decide +kernel)
private def p19 := TwoFarm.certifyBlock 19 2
  [p2, p3, p3] (by decide +kernel)
private def p31 := TwoFarm.certifyBlock 31 3
  [p2, p3, p5] (by decide +kernel)
private def p41 := TwoFarm.certifyBlock 41 6
  [p2, p2, p2, p5] (by decide +kernel)
private def p53 := TwoFarm.certifyBlock 53 2
  [p2, p2, p13] (by decide +kernel)
private def p61 := TwoFarm.certifyBlock 61 2
  [p2, p2, p3, p5] (by decide +kernel)
private def p83 := TwoFarm.certifyBlock 83 2
  [p2, p41] (by decide +kernel)
private def p239 := TwoFarm.certifyBlock 239 7
  [p2, p7, p17] (by decide +kernel)
private def p367 := TwoFarm.certifyBlock 367 6
  [p2, p3, p61] (by decide +kernel)
private def p373 := TwoFarm.certifyBlock 373 2
  [p2, p2, p3, p31] (by decide +kernel)
private def p1493 := TwoFarm.certifyBlock 1493 2
  [p2, p2, p373] (by decide +kernel)
private def p1913 := TwoFarm.certifyBlock 1913 3
  [p2, p2, p2, p239] (by decide +kernel)
private def p12161 := TwoFarm.certifyBlock 12161 3
  [p2, p2, p2, p2, p2, p2, p2, p5, p19] (by decide +kernel)
private def p19335991 := TwoFarm.certifyBlock 19335991 6
  [p2, p3, p5, p53, p12161] (by decide +kernel)
private def p589739641 := TwoFarm.certifyBlock 589739641 11
  [p2, p2, p2, p3, p5, p7, p367, p1913] (by decide +kernel)
private def p30666461333 := TwoFarm.certifyBlock 30666461333 2
  [p2, p2, p13, p589739641] (by decide +kernel)
private def p61332922667 := TwoFarm.certifyBlock 61332922667 2
  [p2, p30666461333] (by decide +kernel)
private def p182957146843 := TwoFarm.certifyBlock 182957146843 2
  [p2, p3, p19, p83, p19335991] (by decide +kernel)
private def p4395362495756233 := TwoFarm.certifyBlock 4395362495756233 15
  [p2, p2, p2, p3, p7, p11, p13, p182957146843] (by decide +kernel)
private def p4395362570007889 := TwoFarm.certifyBlock 4395362570007889 11
  [p2, p2, p2, p2, p3, p1493, p61332922667] (by decide +kernel)

private theorem early_site : Ring (Oct GPrime) 66294377 66297531 early :=
  Walk.site_sound (c:=p4395362495756233) (by decide +kernel)

private theorem third_site : Ring (Oct GPrime) 66294377 66297531 third :=
  Walk.site_sound (c:=p4395362570007889) (by decide +kernel)

def fast : List Point := journey.take 1307 ++ [early]
def alternative : List Point := journey.take 1308 ++ [third]

/-- Keep the first m jumps and choose a new landing for jump m+1. -/
private theorem last_jump {p q a z : Point} {m n : Nat} {xs : List Point}
    (h : Walk.Checked 36 66294377 66297531 p n xs q)
    (at_m : (p :: xs)[m]? = some a)
    (site : Ring (Oct GPrime) 66294377 66297531 z)
    (step : a ≠ z ∧ distSq a z ≤ 36) :
    Walk.Checked 36 66294377 66297531 p (m+1) (xs.take m ++ [z]) z := by
  induction m generalizing p n xs with
  | zero =>
    have eq := Option.some.inj at_m
    subst p
    exact .jump ⟨h.first,site,step⟩ (.stop site)
  | succ m ih =>
    cases h with
    | stop => simp at at_m
    | jump edge rest =>
      exact .jump edge (ih rest (by simpa only [List.getElem?_cons_succ] using at_m))

theorem ends :
    Walk.Checked 36 66294377 66297531 middle 1308 fast early ∧
    Walk.Checked 36 66294377 66297531 middle 1309 alternative third :=
  ⟨last_jump (m:=1307) (a:=(39411808,53311083)) walk (by decide +kernel)
    early_site (by decide),
   last_jump (m:=1308) (a:=(39411811,53311080)) walk (by decide +kernel)
    third_site (by decide)⟩

theorem last_turn :
    journey.drop 1306 = [(39411808,53311083),(39411811,53311080),peak] ∧
    distSq (39411808,53311083) early = 16 ∧
    distSq (39411808,53311083) peak = 68 ∧
    distSq (39411808,53311083) third = 90 ∧
    distSq (39411811,53311080) peak = 26 ∧
    distSq (39411811,53311080) third = 36 ∧
    distSq early third = 34 ∧ distSq early peak = 20 ∧ distSq third peak = 2 :=
  by decide +kernel

/-- We can even get to the other two finishes via the first. -/
theorem fork :
    Walk.Checked 36 66294377 66297531 middle 1309 (fast ++ [peak]) peak ∧
    Walk.Checked 36 66294377 66297531 middle 1309 (fast ++ [third]) third :=
  ⟨ends.1.append (m:=1) (.jump ⟨early_site,walk.last,by decide,by decide⟩ (.stop walk.last)),
   ends.1.append (m:=1) (.jump ⟨early_site,third_site,by decide,by decide⟩ (.stop third_site))⟩

theorem last_six :
    66297530^2 < normSq early ∧ normSq early < normSq third ∧
    normSq third < normSq peak ∧ normSq peak < 66297531^2 ∧
    Outer GPrime 36 66294129 66297536 early ∧ Outer GPrime 36 66294129 66297536 third :=
  ⟨by decide,by decide,by decide,by decide,
    ⟨⟨early_site.1.1,by decide,by decide⟩,by decide⟩,
    ⟨⟨third_site.1.1,by decide,by decide⟩,by decide⟩⟩

private theorem expand {r R : Int} {p q : Point} {n : Nat} {xs : List Point}
    (lower : 0 ≤ r) (inner : r ≤ 66294377) (outer : 66297531 ≤ R)
    (h : Walk.Checked 36 66294377 66297531 p n xs q) :
    Walk.Checked 36 r R p n xs q := by
  have keep : ∀ p, Ring (Oct GPrime) 66294377 66297531 p → Ring (Oct GPrime) r R p :=
    fun _ site => ⟨site.1, Int.le_trans (sq_mono lower inner) site.2.1,
      Int.le_trans site.2.2 (sq_mono (by decide) outer)⟩
  induction h with
  | stop site => exact .stop (keep _ site)
  | jump edge _ ih => exact .jump ⟨keep _ edge.1,ih.first,edge.2.2⟩ ih

theorem fast_finish {r R : Int} (lo : 66294371 ≤ r) (hi : r ≤ 66294373)
    (past : 66297531 ≤ R) :
    Walk.Checked 36 r R middle 1308 fast early :=
  expand (by omega) (by omega) past ends.1

theorem third_finish {r R : Int} (lo : 66294371 ≤ r) (hi : r ≤ 66294373)
    (past : 66297531 ≤ R) :
    Walk.Checked 36 r R middle 1309 alternative third :=
  expand (by omega) (by omega) past ends.2

/-- Keep the road up to and including u, then use a new road from u. -/
private theorem reroute {p q u z : Point} {r R : Int} {n k : Nat} {xs ys : List Point}
    (pre : List Point)
    (h : Walk.Checked 36 r R p n (pre ++ u :: xs) q)
    (rest : Walk.Checked 36 r R u k ys z) :
    Walk.Checked 36 r R p (k + 1 + pre.length) (pre ++ u :: ys) z := by
  induction pre generalizing p n with
  | nil =>
    rw [List.nil_append] at h
    cases h with
    | jump edge _ => exact .jump edge rest
  | cons v pre ih =>
    rw [List.cons_append] at h
    cases h with
    | jump edge tail => exact .jump edge (ih tail)

private theorem join_four {p z : Point} (m : p ∈ launches) {r : Int} {n : Nat} {xs : List Point}
    (lo : 66294371 ≤ r) (hi : r ≤ 66294373)
    (h : Walk.Checked 36 r 66297536 middle n xs z)
    (far : SqrtSumLE (66297536^2) (normSq z) 36) :
    Other p ∧ Inner GPrime 36 r 66297536 p ∧ Outer GPrime 36 r 66297536 z ∧
    Walk.Checked 36 r 66297536 p (n+1) (middle :: xs) z := by
  obtain ⟨a,b,_,original⟩ := four m lo hi (R:=66297536) (by decide) (by decide)
  exact ⟨a,b,⟨⟨h.last.1.1,h.last.2⟩,far⟩,reroute [] original h⟩

theorem fast_four {p : Point} (m : p ∈ launches) {r : Int}
    (lo : 66294371 ≤ r) (hi : r ≤ 66294373) :
    Other p ∧ Inner GPrime 36 r 66297536 p ∧ Outer GPrime 36 r 66297536 early ∧
    Walk.Checked 36 r 66297536 p 1309 (middle :: fast) early :=
  join_four m lo hi (fast_finish lo hi (by decide)) (by decide)

theorem third_four {p : Point} (m : p ∈ launches) {r : Int}
    (lo : 66294371 ≤ r) (hi : r ≤ 66294373) :
    Other p ∧ Inner GPrime 36 r 66297536 p ∧ Outer GPrime 36 r 66297536 third ∧
    Walk.Checked 36 r 66297536 p 1310 (middle :: alternative) third :=
  join_four m lo hi (third_finish lo hi (by decide)) (by decide)

private theorem from_second {q : Point} {n : Nat} {xs : List Point}
    (route : Walk.Checked 36 66294377 66297531 middle n xs q) :
    Walk.Checked 36 66294129 66297531 runner (n+116)
      (approach.take 115 ++ middle :: xs) q := by
  have h := reroute (approach.take 115) shorter
    (expand (by decide) (by decide) (by decide) route)
  rw [List.length_take,lead.count] at h
  exact h

theorem fast_runner :
    Walk.Checked 36 66294129 66297531 runner 1424
      (approach.take 115 ++ middle :: fast) early := from_second ends.1

theorem third_runner :
    Walk.Checked 36 66294129 66297531 runner 1425
      (approach.take 115 ++ middle :: alternative) third := from_second ends.2

end TileOp.Enclosure.Price
