import TileOp.FromOne
import TileOp.Island
import TileOp.OctantCount

/-!
# Two pairs of consecutive Gaussian prime norms

In the order A, B and again in the order C, D the norm increases
by four. The first walk from the tip ends at A. The other one ends
at D. On each walk we pass through the same 415 initial jumps.

We can also ask which points belong to the same component before
asking how to reach the tip from 1+i. See `formal/adjacent` for the
walks and `verification/island` for the separate check of the cut.
-/

namespace TileOp.Adjacent
open Radial Lucas FromOne

set_option Elab.async false
set_option maxRecDepth 4096

def A : Point := (33128478,58085963)
def B : Point := (34036,66869081)
def C : Point := (25266,66869101)
def D : Point := (33128500,58085969)

theorem norms :
    normSq A = 4471475152233853 ∧ normSq B = normSq A + 4 ∧
    normSq C = 4471477306918957 ∧ normSq D = normSq C + 4 ∧
    normSq B < normSq C ∧ normSq D < normSq tip36 := by decide

/-! ## Four Lucas certificates and their factors -/

private theorem p2 : IsPrime 2 := check_sound 2 1 [] rfl
private theorem p3 : IsPrime 3 := check_sound 3 2 [⟨2, p2⟩] rfl
private theorem p5 : IsPrime 5 := check_sound 5 2 [⟨2, p2⟩, ⟨2, p2⟩] rfl
private theorem p7 : IsPrime 7 := check_sound 7 3 [⟨2, p2⟩, ⟨3, p3⟩] rfl
private theorem p11 : IsPrime 11 := check_sound 11 2 [⟨2, p2⟩, ⟨5, p5⟩] rfl
private theorem p13 : IsPrime 13 := check_sound 13 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨3, p3⟩] rfl
private theorem p17 : IsPrime 17 := check_sound 17 3 [⟨2, p2⟩, ⟨2, p2⟩, ⟨2, p2⟩, ⟨2, p2⟩] rfl
private theorem p19 : IsPrime 19 := check_sound 19 2 [⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩] rfl
private theorem p23 : IsPrime 23 := check_sound 23 5 [⟨2, p2⟩, ⟨11, p11⟩] rfl
private theorem p29 : IsPrime 29 := check_sound 29 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨7, p7⟩] rfl
private theorem p37 : IsPrime 37 := check_sound 37 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩] rfl
private theorem p43 : IsPrime 43 := check_sound 43 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨7, p7⟩] rfl
private theorem p61 : IsPrime 61 := check_sound 61 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨3, p3⟩, ⟨5, p5⟩] rfl
private theorem p67 : IsPrime 67 := check_sound 67 2 [⟨2, p2⟩, ⟨3, p3⟩, ⟨11, p11⟩] rfl
private theorem p71 : IsPrime 71 := check_sound 71 7 [⟨2, p2⟩, ⟨5, p5⟩, ⟨7, p7⟩] rfl
private theorem p137 : IsPrime 137 := check_sound 137 3 [⟨2, p2⟩, ⟨2, p2⟩, ⟨2, p2⟩, ⟨17, p17⟩] rfl
private theorem p149 : IsPrime 149 := check_sound 149 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨37, p37⟩] rfl
private theorem p191 : IsPrime 191 := check_sound 191 19 [⟨2, p2⟩, ⟨5, p5⟩, ⟨19, p19⟩] rfl
private theorem p383 : IsPrime 383 := check_sound 383 5 [⟨2, p2⟩, ⟨191, p191⟩] rfl
private theorem p823 : IsPrime 823 := check_sound 823 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨137, p137⟩] rfl
private theorem p967 : IsPrime 967 := check_sound 967 5 [⟨2, p2⟩, ⟨3, p3⟩, ⟨7, p7⟩, ⟨23, p23⟩] rfl
private theorem p1973 : IsPrime 1973 := check_sound 1973 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨17, p17⟩, ⟨29, p29⟩] rfl
private theorem p3613 : IsPrime 3613 := check_sound 3613 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨7, p7⟩,
     ⟨43, p43⟩] rfl
private theorem p4261 : IsPrime 4261 := check_sound 4261 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨5, p5⟩,
     ⟨71, p71⟩] rfl
private theorem p14071 : IsPrime 14071 := check_sound 14071 7
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨5, p5⟩, ⟨7, p7⟩,
     ⟨67, p67⟩] rfl
private theorem p15473 : IsPrime 15473 := check_sound 15473 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨967, p967⟩] rfl
private theorem p17881 : IsPrime 17881 := check_sound 17881 7
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩,
     ⟨5, p5⟩, ⟨149, p149⟩] rfl
private theorem p46727 : IsPrime 46727 := check_sound 46727 5 [⟨2, p2⟩, ⟨61, p61⟩, ⟨383, p383⟩] rfl
private theorem p1251671 : IsPrime 1251671 := check_sound 1251671 13
    [⟨2, p2⟩, ⟨5, p5⟩,
     ⟨7, p7⟩, ⟨17881, p17881⟩] rfl
private theorem p2138897 : IsPrime 2138897 := check_sound 2138897 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨37, p37⟩, ⟨3613, p3613⟩] rfl
private theorem p7497401 : IsPrime 7497401 := check_sound 7497401 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨5, p5⟩,
     ⟨5, p5⟩, ⟨19, p19⟩,
     ⟨1973, p1973⟩] rfl
private theorem p12833383 : IsPrime 12833383 := check_sound 12833383 3
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨2138897, p2138897⟩] rfl
private theorem p51333533 : IsPrime 51333533 := check_sound 51333533 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨12833383, p12833383⟩] rfl
private theorem p277870963 : IsPrime 277870963 := check_sound 277870963 2
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨37, p37⟩, ⟨1251671, p1251671⟩] rfl
private theorem p844949953181 : IsPrime 844949953181 := check_sound 844949953181 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨5, p5⟩, ⟨823, p823⟩,
     ⟨51333533, p51333533⟩] rfl
private theorem p41402567656657 : IsPrime 41402567656657 := check_sound 41402567656657 10
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨4261, p4261⟩, ⟨7497401, p7497401⟩] rfl
private theorem p4471475152233853 : IsPrime 4471475152233853 := check_sound 4471475152233853 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨7, p7⟩,
     ⟨7, p7⟩, ⟨844949953181, p844949953181⟩] rfl
private theorem p4471475152233857 : IsPrime 4471475152233857 := check_sound 4471475152233857 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨13, p13⟩,
     ⟨61, p61⟩, ⟨67, p67⟩,
     ⟨14071, p14071⟩, ⟨46727, p46727⟩] rfl
private theorem p4471477306918957 : IsPrime 4471477306918957 := check_sound 4471477306918957 5
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨41402567656657, p41402567656657⟩] rfl
private theorem p4471477306918961 : IsPrime 4471477306918961 := check_sound 4471477306918961 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨5, p5⟩, ⟨13, p13⟩,
     ⟨15473, p15473⟩, ⟨277870963, p277870963⟩] rfl

theorem primes : Oct GPrime A ∧ Oct GPrime B ∧ Oct GPrime C ∧ Oct GPrime D :=
  ⟨⟨.inl ⟨by decide,by decide,p4471475152233853⟩,by decide⟩,
   ⟨.inl ⟨by decide,by decide,p4471475152233857⟩,by decide⟩,
   ⟨.inl ⟨by decide,by decide,p4471477306918957⟩,by decide⟩,
   ⟨.inl ⟨by decide,by decide,p4471477306918961⟩,by decide⟩⟩

/-! ## Consecutive in the whole plane -/

variable {p q : Point}

private theorem gap (hp : Oct GPrime p) (large : 2 < normSq p)
    (diff : normSq q = normSq p + 4) (z : Point) (hz : GPrime z)
    (later : normSq p < normSq z) : normSq q ≤ normSq z := by
  have first := Boundary.gprime_norm hp.1
  have laterPrime := Boundary.gprime_norm hz
  omega

/-- The comparison includes primes on the axes. -/
theorem consecutive :
    (∀ z, GPrime z → normSq A < normSq z → normSq B ≤ normSq z) ∧
    (∀ z, GPrime z → normSq C < normSq z → normSq D ≤ normSq z) :=
  ⟨gap primes.1 (by decide) norms.2.1, gap primes.2.2.1 (by decide) norms.2.2.2.1⟩

/-- The first available larger norm determines the point up to symmetry. -/
theorem next_orbits (z : Point) (hz : GPrime z) :
    (normSq A < normSq z → normSq z ≤ normSq B → fold z = B) ∧
    (normSq C < normSq z → normSq z ≤ normSq D → fold z = D) := by
  have folded : Oct GPrime (fold z) := ⟨(gprime_fold z).mpr hz,fold_octant z⟩
  exact ⟨fun lo hi => OctantCount.norm_unique folded primes.2.1
    ((normSq_fold z).trans (Int.le_antisymm hi (consecutive.1 z hz lo))),
    fun lo hi => OctantCount.norm_unique folded primes.2.2.2
    ((normSq_fold z).trans (Int.le_antisymm hi (consecutive.2 z hz lo)))⟩

/-- Scale lengths by 10^8. Adding 1 to the larger *squared* length
    makes each original difference of radii strictly less than 3/10^8. -/
theorem radii :
    SqrtSumLE (normSq B * 100000000^2 + 1) (normSq A * 100000000^2) (3^2) ∧
    SqrtSumLE (normSq D * 100000000^2 + 1) (normSq C * 100000000^2) (3^2) := by decide

theorem separation : 34000000^2 < distSq A B ∧ 34000000^2 < distSq C D := by decide

/-! ## Six jumps from A to D

Step back from A to the fork and take the other branch. We can check
these six jumps without using any part of the path to the fork.
-/

private theorem p31 : IsPrime 31 := check_sound 31 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨5, p5⟩] rfl
private theorem p79 : IsPrime 79 := check_sound 79 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨13, p13⟩] rfl
private theorem p101 : IsPrime 101 := check_sound 101 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨5, p5⟩, ⟨5, p5⟩] rfl
private theorem p103 : IsPrime 103 := check_sound 103 5 [⟨2, p2⟩, ⟨3, p3⟩, ⟨17, p17⟩] rfl
private theorem p139 : IsPrime 139 := check_sound 139 2 [⟨2, p2⟩, ⟨3, p3⟩, ⟨23, p23⟩] rfl
private theorem p193 : IsPrime 193 := check_sound 193 5
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩] rfl
private theorem p239 : IsPrime 239 := check_sound 239 7 [⟨2, p2⟩, ⟨7, p7⟩, ⟨17, p17⟩] rfl
private theorem p257 : IsPrime 257 := check_sound 257 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩] rfl
private theorem p557 : IsPrime 557 := check_sound 557 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨139, p139⟩] rfl
private theorem p1033 : IsPrime 1033 := check_sound 1033 5
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩,
     ⟨43, p43⟩] rfl
private theorem p1237 : IsPrime 1237 := check_sound 1237 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨3, p3⟩, ⟨103, p103⟩] rfl
private theorem p1327 : IsPrime 1327 := check_sound 1327 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨13, p13⟩, ⟨17, p17⟩] rfl
private theorem p1543 : IsPrime 1543 := check_sound 1543 5 [⟨2, p2⟩, ⟨3, p3⟩, ⟨257, p257⟩] rfl
private theorem p1597 : IsPrime 1597 := check_sound 1597 11
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨7, p7⟩,
     ⟨19, p19⟩] rfl
private theorem p3319 : IsPrime 3319 := check_sound 3319 6 [⟨2, p2⟩, ⟨3, p3⟩, ⟨7, p7⟩, ⟨79, p79⟩] rfl
private theorem p4001 : IsPrime 4001 := check_sound 4001 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨5, p5⟩,
     ⟨5, p5⟩, ⟨5, p5⟩] rfl
private theorem p4201 : IsPrime 4201 := check_sound 4201 11
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩,
     ⟨5, p5⟩, ⟨5, p5⟩,
     ⟨7, p7⟩] rfl
private theorem p4357 : IsPrime 4357 := check_sound 4357 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨11, p11⟩, ⟨11, p11⟩] rfl
private theorem p33191 : IsPrime 33191 := check_sound 33191 7 [⟨2, p2⟩, ⟨5, p5⟩, ⟨3319, p3319⟩] rfl
private theorem p78509 : IsPrime 78509 := check_sound 78509 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨19, p19⟩, ⟨1033, p1033⟩] rfl
private theorem p2588899 : IsPrime 2588899 := check_sound 2588899 2
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨13, p13⟩, ⟨33191, p33191⟩] rfl
private theorem p3966923 : IsPrime 3966923 := check_sound 3966923 2
    [⟨2, p2⟩, ⟨43, p43⟩,
     ⟨193, p193⟩, ⟨239, p239⟩] rfl
private theorem p4182721 : IsPrime 4182721 := check_sound 4182721 17
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨5, p5⟩,
     ⟨4357, p4357⟩] rfl
private theorem p245949227 : IsPrime 245949227 := check_sound 245949227 2
    [⟨2, p2⟩, ⟨31, p31⟩,
     ⟨3966923, p3966923⟩] rfl
private theorem p545951587 : IsPrime 545951587 := check_sound 545951587 2
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨19, p19⟩, ⟨61, p61⟩,
     ⟨78509, p78509⟩] rfl
private theorem p978603823 : IsPrime 978603823 := check_sound 978603823 3
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨7, p7⟩, ⟨2588899, p2588899⟩] rfl
private theorem p272385278201 : IsPrime 272385278201 := check_sound 272385278201 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨5, p5⟩,
     ⟨5, p5⟩, ⟨7, p7⟩,
     ⟨29, p29⟩, ⟨1597, p1597⟩,
     ⟨4201, p4201⟩] rfl
private theorem p9805870015237 : IsPrime 9805870015237 := check_sound 9805870015237 6
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨272385278201, p272385278201⟩] rfl
private theorem p124207665203263 : IsPrime 124207665203263 := check_sound 124207665203263 3
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨1237, p1237⟩, ⟨4001, p4001⟩,
     ⟨4182721, p4182721⟩] rfl
private theorem p4471475002488961 : IsPrime 4471475002488961 := check_sound 4471475002488961 7
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩,
     ⟨5, p5⟩, ⟨17, p17⟩,
     ⟨557, p557⟩, ⟨245949227, p245949227⟩] rfl
private theorem p4471475732204521 : IsPrime 4471475732204521 := check_sound 4471475732204521 11
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩,
     ⟨5, p5⟩, ⟨13, p13⟩,
     ⟨29, p29⟩, ⟨101, p101⟩,
     ⟨978603823, p978603823⟩] rfl
private theorem p4471475947317469 : IsPrime 4471475947317469 := check_sound 4471475947317469 6
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨124207665203263, p124207665203263⟩] rfl
private theorem p4471476709717229 : IsPrime 4471476709717229 := check_sound 4471476709717229 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨1327, p1327⟩, ⟨1543, p1543⟩,
     ⟨545951587, p545951587⟩] rfl
private theorem p4471476726948073 : IsPrime 4471476726948073 := check_sound 4471476726948073 5
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩,
     ⟨19, p19⟩, ⟨9805870015237, p9805870015237⟩] rfl

def viaFork : List Point :=
  [(33128481, 58085960), (33128485, 58085964), (33128490, 58085963),
     (33128493, 58085968), (33128498, 58085965), D]

theorem six : Walk.Checked 36 66868920 66869528 A 6 viaFork D :=
  Walk.of_check _ _ _ _ _ viaFork
    [⟨4471475152233853, p4471475152233853⟩, ⟨4471475002488961, p4471475002488961⟩,
     ⟨4471475732204521, p4471475732204521⟩, ⟨4471475947317469, p4471475947317469⟩,
     ⟨4471476726948073, p4471476726948073⟩, ⟨4471476709717229, p4471476709717229⟩,
     ⟨4471477306918961, p4471477306918961⟩] (by decide +kernel)

theorem linked : Reach (Edge GPrime 36) A D :=
  six.reach.mono fun _ _ e => ⟨e.1.1.1,e.2.1.1.1,e.2.2⟩

/-! ## Two components in the full plane -/

/-- Fold each jump in the plane. If the endpoints fold to the same
    point, membership persists without a jump in the octant. -/
theorem stays {U : Point → Prop} (cut : Island.Cut U) (member : U (fold p))
    (path : Reach (Edge GPrime 36) p q) : U (fold q) := by
  induction path with
  | refl => exact member
  | @step x y _ jump ih =>
    by_cases eq : fold x = fold y
    · exact eq ▸ ih
    exact cut.closed _ _ ih
      ⟨⟨(gprime_fold x).mpr jump.1,fold_octant x⟩,
       ⟨(gprime_fold y).mpr jump.2.1,fold_octant y⟩,eq,
       Int.le_trans (fold_nonexpansive x y) jump.2.2.2⟩

structure TwoComponents : Prop where
  ad : Reach (Edge GPrime 36) A D
  bc : Reach (Edge GPrime 36) B C
  ab : ¬ Reach (Edge GPrime 36) A B
  ac : ¬ Reach (Edge GPrime 36) A C
  db : ¬ Reach (Edge GPrime 36) D B
  dc : ¬ Reach (Edge GPrime 36) D C

/-- A single separation suffices. Neither route to 1+i is needed. -/
theorem separated {U : Point → Prop} (cut : Island.Cut U) (a : ¬ U A) (b : U B)
    (bc : Reach (Edge GPrime 36) B C) : TwoComponents := by
  have ab : ¬ Reach (Edge GPrime 36) A B :=
    fun h => a (stays (p := B) (q := A) cut b (h.symm (edge_symm _ _)))
  have ac : ¬ Reach (Edge GPrime 36) A C :=
    fun h => ab (h.trans (bc.symm (edge_symm _ _)))
  exact ⟨linked,bc,ab,ac,fun h => ab (linked.trans h),fun h => ac (linked.trans h)⟩

/-! ## Two independent tests for access from 1+i -/

theorem inside {U : Point → Prop} (cut : Island.Cut U) (member : U (fold p)) :
    ¬ SeedReach GPrime 36 p :=
  fun path => cut.outside (stays cut member (path.symm (edge_symm _ _)))

theorem excluded {U : Point → Prop} (cut : Island.Cut U) (b : U B) (c : U C) :
    ¬ SeedReach GPrime 36 B ∧ ¬ SeedReach GPrime 36 C :=
  ⟨inside cut b,inside cut c⟩

theorem reached {xs ys : List Point}
    (toA : Walk.Checked 36 66868920 66869528 tip36 416 xs A)
    (toD : Walk.Checked 36 66868920 66869528 tip36 420 ys D)
    (tip : SeedReach GPrime 36 tip36) :
    SeedReach GPrime 36 A ∧ SeedReach GPrime 36 D :=
  ⟨(toA.seed_iff_end List.mem_cons_self).mp tip,
   (toD.seed_iff_end List.mem_cons_self).mp tip⟩

end TileOp.Adjacent
