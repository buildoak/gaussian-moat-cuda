import TileOp.PeakPair

/-!
# Eight units to the left of J

Stand at W, a Gaussian prime between H and L in order of distance
from the origin. We can put an outer mark on it at radius 855,208,012.
Can it finish a crossing?

Before answering, keep that circle fixed and move the inner circle
from 855,207,971 to 855,207,972. The first possible start in W's
component is C. Eight jumps take us from C to W.

The calculation is local. We open up all 24 disks in the plane.
No information from an annulus scan is used.
-/

namespace TileOp.Neighbor

open Radial Lucas PeakCollar PeakPair
open Overgraph Overgraph.Radius OneJump

set_option Elab.async false
set_option maxRecDepth 8192

variable {p q : Point} {r R : Int}

def W := offset (-8) 0
def C := offset (-34) (-26)
abbrev outerRadius : Int := 855208012
abbrev firstRadius : Int := 855207972

theorem coordinates :
    W = (98423865,849525442) ∧ normSq W = 731380733806833589 ∧
    C = (98423839,849525416) ∧ normSq C = 731380684513470977 ∧
    distSq W J = 64 := by decide

theorem order :
    normSq H < normSq W ∧ normSq W < normSq L ∧ normSq L < normSq J := by decide

/-- The last integer widths counting from 855,000,001. These test
    the outer mark alone. They do not presume that we can get there. -/
theorem widths :
    lastWidth (normSq H) = 208010 ∧ lastWidth (normSq W) = 208011 ∧
    lastWidth (normSq L) = 208012 ∧ lastWidth (normSq J) = 208012 :=
  ⟨last_H, LastMetre.last_by_tests (w := 208011) (by decide) (by decide), last_L, last_J⟩

theorem last_contact : LastThree.StrictBracket W 855208012488455535843 := by
  unfold LastThree.StrictBracket Past
  rw [sum_iff (normSq_nonneg _) (by decide) (by decide),
    ratio_sum (by decide) (by decide) (normSq_nonneg _) (by decide)]
  decide

/-- In trillionths the critical inner radius |C| - √40 is strictly
    between a and a+1. In the upper test we add 1 to the scaled
    squared norm of C, making the comparison strict. -/
theorem first_contact :
    let a : Int := 855207971019827837750
    ¬ SqrtSumLE (normSq C * 10^24) (a^2) (40 * 10^24) ∧
    SqrtSumLE (normSq C * 10^24 + 1) ((a+1)^2) (40 * 10^24) := by decide

theorem radii :
    855207977344383158087^2 < normSq C * 10^24 ∧
    normSq C * 10^24 < 855207977344383158088^2 ∧
    855208006163900215506^2 < normSq W * 10^24 ∧
    normSq W * 10^24 < 855208006163900215507^2 := by decide

/-! ## Twenty-four primes and their Lucas certificates -/

def points : List Point :=
  [C, offset (-31) (-25), offset (-27) (-23), offset (-39) (-21), offset (-37) (-21),
   offset (-36) (-20), offset (-26) (-20), offset (-44) (-18), offset (-31) (-17),
   offset (-24) (-16), offset (-26) (-14), offset (-22) (-12), offset (-20) (-12),
   offset (-19) (-11), offset (-25) (-9), offset (-21) (-9), offset (-19) (-7),
   offset (-28) (-6), offset (-23) (-5), offset (-10) (-4), offset (-22) (-2),
   offset (-14) (-2), offset (-19) (-1), W]

private def p2 := certify 2 1 [] rfl
private def p3 := certify 3 2 [p2] rfl
private def p5 := certify 5 2 [p2, p2] rfl
private def p7 := certify 7 3 [p2, p3] rfl
private def p11 := certify 11 2 [p2, p5] rfl
private def p13 := certify 13 2 [p2, p2, p3] rfl
private def p17 := certify 17 3 [p2, p2, p2, p2] rfl
private def p19 := certify 19 2 [p2, p3, p3] rfl
private def p23 := certify 23 5 [p2, p11] rfl
private def p29 := certify 29 2 [p2, p2, p7] rfl
private def p31 := certify 31 3 [p2, p3, p5] rfl
private def p37 := certify 37 2 [p2, p2, p3, p3] rfl
private def p41 := certify 41 6 [p2, p2, p2, p5] rfl
private def p43 := certify 43 3 [p2, p3, p7] rfl
private def p47 := certify 47 5 [p2, p23] rfl
private def p53 := certify 53 2 [p2, p2, p13] rfl
private def p59 := certify 59 2 [p2, p29] rfl
private def p61 := certify 61 2 [p2, p2, p3, p5] rfl
private def p67 := certify 67 2 [p2, p3, p11] rfl
private def p73 := certify 73 5 [p2, p2, p2, p3, p3] rfl
private def p79 := certify 79 3 [p2, p3, p13] rfl
private def p83 := certify 83 2 [p2, p41] rfl
private def p89 := certify 89 3 [p2, p2, p2, p11] rfl
private def p103 := certify 103 5 [p2, p3, p17] rfl
private def p109 := certify 109 6 [p2, p2, p3, p3, p3] rfl
private def p113 := certify 113 3 [p2, p2, p2, p2, p7] rfl
private def p127 := certify 127 3 [p2, p3, p3, p7] rfl
private def p131 := certify 131 2 [p2, p5, p13] rfl
private def p137 := certify 137 3 [p2, p2, p2, p17] rfl
private def p139 := certify 139 2 [p2, p3, p23] rfl
private def p151 := certify 151 6 [p2, p3, p5, p5] rfl
private def p157 := certify 157 5 [p2, p2, p3, p13] rfl
private def p163 := certify 163 2 [p2, p3, p3, p3, p3] rfl
private def p167 := certify 167 5 [p2, p83] rfl
private def p173 := certify 173 2 [p2, p2, p43] rfl
private def p179 := certify 179 2 [p2, p89] rfl
private def p191 := certify 191 19 [p2, p5, p19] rfl
private def p193 := certify 193 5 [p2, p2, p2, p2, p2, p2, p3] rfl
private def p223 := certify 223 3 [p2, p3, p37] rfl
private def p233 := certify 233 3 [p2, p2, p2, p29] rfl
private def p241 := certify 241 7 [p2, p2, p2, p2, p3, p5] rfl
private def p271 := certify 271 6 [p2, p3, p3, p3, p5] rfl
private def p283 := certify 283 3 [p2, p3, p47] rfl
private def p307 := certify 307 5 [p2, p3, p3, p17] rfl
private def p347 := certify 347 2 [p2, p173] rfl
private def p359 := certify 359 7 [p2, p179] rfl
private def p383 := certify 383 5 [p2, p191] rfl
private def p397 := certify 397 5 [p2, p2, p3, p3, p11] rfl
private def p419 := certify 419 2 [p2, p11, p19] rfl
private def p461 := certify 461 2 [p2, p2, p5, p23] rfl
private def p467 := certify 467 2 [p2, p233] rfl
private def p487 := certify 487 3 [p2, p3, p3, p3, p3, p3] rfl
private def p491 := certify 491 2 [p2, p5, p7, p7] rfl
private def p499 := certify 499 7 [p2, p3, p83] rfl
private def p509 := certify 509 2 [p2, p2, p127] rfl
private def p521 := certify 521 3 [p2, p2, p2, p5, p13] rfl
private def p571 := certify 571 3 [p2, p3, p5, p19] rfl
private def p613 := certify 613 2 [p2, p2, p3, p3, p17] rfl
private def p653 := certify 653 2 [p2, p2, p163] rfl
private def p691 := certify 691 3 [p2, p3, p5, p23] rfl
private def p709 := certify 709 2 [p2, p2, p3, p59] rfl
private def p719 := certify 719 11 [p2, p359] rfl
private def p751 := certify 751 3 [p2, p3, p5, p5, p5] rfl
private def p757 := certify 757 2 [p2, p2, p3, p3, p3, p7] rfl
private def p937 := certify 937 5 [p2, p2, p2, p3, p3, p13] rfl
private def p977 := certify 977 3 [p2, p2, p2, p2, p61] rfl
private def p1009 := certify 1009 11 [p2, p2, p2, p2, p3, p3, p7] rfl
private def p1013 := certify 1013 3 [p2, p2, p11, p23] rfl
private def p1033 := certify 1033 5 [p2, p2, p2, p3, p43] rfl
private def p1093 := certify 1093 5 [p2, p2, p3, p7, p13] rfl
private def p1117 := certify 1117 2 [p2, p2, p3, p3, p31] rfl
private def p1163 := certify 1163 5 [p2, p7, p83] rfl
private def p1433 := certify 1433 3 [p2, p2, p2, p179] rfl
private def p1447 := certify 1447 3 [p2, p3, p241] rfl
private def p1453 := certify 1453 2 [p2, p2, p3, p11, p11] rfl
private def p1531 := certify 1531 2 [p2, p3, p3, p5, p17] rfl
private def p1583 := certify 1583 5 [p2, p7, p113] rfl
private def p1699 := certify 1699 3 [p2, p3, p283] rfl
private def p1931 := certify 1931 2 [p2, p5, p193] rfl
private def p1997 := certify 1997 2 [p2, p2, p499] rfl
private def p2011 := certify 2011 3 [p2, p3, p5, p67] rfl
private def p2161 := certify 2161 23 [p2, p2, p2, p2, p3, p3, p3, p5] rfl
private def p2351 := certify 2351 13 [p2, p5, p5, p47] rfl
private def p2383 := certify 2383 5 [p2, p3, p397] rfl
private def p2503 := certify 2503 3 [p2, p3, p3, p139] rfl
private def p2591 := certify 2591 7 [p2, p5, p7, p37] rfl
private def p2677 := certify 2677 2 [p2, p2, p3, p223] rfl
private def p3167 := certify 3167 5 [p2, p1583] rfl
private def p3301 := certify 3301 6 [p2, p2, p3, p5, p5, p11] rfl
private def p3359 := certify 3359 11 [p2, p23, p73] rfl
private def p3457 := certify 3457 7 [p2, p2, p2, p2, p2, p2, p2, p3, p3, p3] rfl
private def p3943 := certify 3943 3 [p2, p3, p3, p3, p73] rfl
private def p4703 := certify 4703 5 [p2, p2351] rfl
private def p4993 := certify 4993 5 [p2, p2, p2, p2, p2, p2, p2, p3, p13] rfl
private def p4999 := certify 4999 3 [p2, p3, p7, p7, p17] rfl
private def p5107 := certify 5107 2 [p2, p3, p23, p37] rfl
private def p5413 := certify 5413 5 [p2, p2, p3, p11, p41] rfl
private def p5441 := certify 5441 3 [p2, p2, p2, p2, p2, p2, p5, p17] rfl
private def p5653 := certify 5653 5 [p2, p2, p3, p3, p157] rfl
private def p6491 := certify 6491 2 [p2, p5, p11, p59] rfl
private def p7639 := certify 7639 7 [p2, p3, p19, p67] rfl
private def p7817 := certify 7817 3 [p2, p2, p2, p977] rfl
private def p7829 := certify 7829 2 [p2, p2, p19, p103] rfl
private def p7841 := certify 7841 12 [p2, p2, p2, p2, p2, p5, p7, p7] rfl
private def p8443 := certify 8443 2 [p2, p3, p3, p7, p67] rfl
private def p8599 := certify 8599 3 [p2, p3, p1433] rfl
private def p9533 := certify 9533 2 [p2, p2, p2383] rfl
private def p10091 := certify 10091 2 [p2, p5, p1009] rfl
private def p12983 := certify 12983 5 [p2, p6491] rfl
private def p13009 := certify 13009 7 [p2, p2, p2, p2, p3, p271] rfl
private def p13591 := certify 13591 3 [p2, p3, p3, p5, p151] rfl
private def p13829 := certify 13829 2 [p2, p2, p3457] rfl
private def p14389 := certify 14389 2 [p2, p2, p3, p11, p109] rfl
private def p15973 := certify 15973 7 [p2, p2, p3, p11, p11, p11] rfl
private def p16063 := certify 16063 5 [p2, p3, p2677] rfl
private def p16451 := certify 16451 7 [p2, p5, p5, p7, p47] rfl
private def p17489 := certify 17489 3 [p2, p2, p2, p2, p1093] rfl
private def p19997 := certify 19997 2 [p2, p2, p4999] rfl
private def p20183 := certify 20183 5 [p2, p10091] rfl
private def p28559 := certify 28559 11 [p2, p109, p131] rfl
private def p31231 := certify 31231 6 [p2, p3, p3, p5, p347] rfl
private def p32647 := certify 32647 3 [p2, p3, p5441] rfl
private def p37379 := certify 37379 2 [p2, p11, p1699] rfl
private def p44959 := certify 44959 3 [p2, p3, p59, p127] rfl
private def p48449 := certify 48449 3 [p2, p2, p2, p2, p2, p2, p757] rfl
private def p72623 := certify 72623 5 [p2, p11, p3301] rfl
private def p82913 := certify 82913 3 [p2, p2, p2, p2, p2, p2591] rfl
private def p103651 := certify 103651 2 [p2, p3, p5, p5, p691] rfl
private def p220163 := certify 220163 2 [p2, p31, p53, p67] rfl
private def p238709 := certify 238709 2 [p2, p2, p83, p719] rfl
private def p260023 := certify 260023 6 [p2, p3, p7, p41, p151] rfl
private def p361793 := certify 361793 3 [p2, p2, p2, p2, p2, p2, p5653] rfl
private def p490117 := certify 490117 2 [p2, p2, p3, p11, p47, p79] rfl
private def p709741 := certify 709741 6 [p2, p2, p3, p3, p5, p3943] rfl
private def p964823 := certify 964823 5 [p2, p467, p1033] rfl
private def p1270669 := certify 1270669 6 [p2, p2, p3, p7, p7, p2161] rfl
private def p1574161 := certify 1574161 11 [p2, p2, p2, p2, p3, p5, p7, p937] rfl
private def p1622053 := certify 1622053 5 [p2, p2, p3, p3, p3, p23, p653] rfl
private def p1783879 := certify 1783879 6 [p2, p3, p17, p17489] rfl
private def p1929647 := certify 1929647 5 [p2, p964823] rfl
private def p1930447 := certify 1930447 6 [p2, p3, p3, p3, p7, p5107] rfl
private def p2459843 := certify 2459843 2 [p2, p7, p11, p15973] rfl
private def p2600231 := certify 2600231 7 [p2, p5, p260023] rfl
private def p2772481 := certify 2772481 7 [p2, p2, p2, p2, p2, p2, p2, p2, p2, p3, p5, p19, p19] rfl
private def p4119383 := certify 4119383 5 [p2, p103, p19997] rfl
private def p5368901 := certify 5368901 2 [p2, p2, p5, p5, p53, p1013] rfl
private def p5478911 := certify 5478911 7 [p2, p5, p173, p3167] rfl
private def p5661203 := certify 5661203 2 [p2, p19, p19, p7841] rfl
private def p6100333 := certify 6100333 2 [p2, p2, p3, p7, p72623] rfl
private def p7239851 := certify 7239851 2 [p2, p5, p5, p29, p4993] rfl
private def p10957823 := certify 10957823 5 [p2, p5478911] rfl
private def p32021657 := certify 32021657 3 [p2, p2, p2, p41, p233, p419] rfl
private def p37297873 := certify 37297873 10 [p2, p2, p2, p2, p3, p3, p179, p1447] rfl
private def p61003331 := certify 61003331 6 [p2, p5, p6100333] rfl
private def p79414859 := certify 79414859 2 [p2, p4703, p8443] rfl
private def p98977433 := certify 98977433 3 [p2, p2, p2, p613, p20183] rfl
private def p136270273 := certify 136270273 5 [p2, p2, p2, p2, p2, p2, p3, p709741] rfl
private def p158829719 := certify 158829719 11 [p2, p79414859] rfl
private def p366019987 := certify 366019987 3 [p2, p3, p61003331] rfl
private def p906103687 := certify 906103687 3 [p2, p3, p3359, p44959] rfl
private def p1006057817 := certify 1006057817 3 [p2, p2, p2, p7829, p16063] rfl
private def p5092493953 := certify 5092493953 5
    [p2, p2, p2, p2, p2, p2, p2, p3, p7, p7, p13, p109, p191] rfl
private def p5436622123 := certify 5436622123 5 [p2, p3, p906103687] rfl
private def p21799584941 := certify 21799584941 3 [p2, p2, p5, p7, p307, p491, p1033] rfl
private def p50924939531 := certify 50924939531 7 [p2, p5, p5092493953] rfl
private def p101849879063 := certify 101849879063 5 [p2, p50924939531] rfl
private def p203699758127 := certify 203699758127 5 [p2, p101849879063] rfl
private def p288513100853 := certify 288513100853 2 [p2, p2, p37379, p1929647] rfl
private def p320118304223 := certify 320118304223 5 [p2, p82913, p1930447] rfl
private def p840837590083 := certify 840837590083 2 [p2, p3, p3, p3, p7, p7, p29, p10957823] rfl
private def p1257990763151 := certify 1257990763151 11 [p2, p5, p5, p11, p1453, p1574161] rfl
private def p1378299209291 := certify 1378299209291 2 [p2, p5, p137, p1006057817] rfl
private def p2893348839893 := certify 2893348839893 2 [p2, p2, p7, p7, p461, p32021657] rfl
private def p5315884951513 := certify 5315884951513 5 [p2, p2, p2, p3, p521, p1931, p220163] rfl
private def p6402366084461 := certify 6402366084461 2 [p2, p2, p5, p320118304223] rfl
private def p8536189155031 := certify 8536189155031 6 [p2, p3, p3, p3, p5, p139, p179, p1270669] rfl
private def p8866510233457 := certify 8866510233457 5 [p2, p2, p2, p2, p3, p1163, p158829719] rfl
private def p11259633135391 := certify 11259633135391 6 [p2, p3, p5, p179, p509, p4119383] rfl
private def p39809531409539 := certify 39809531409539 2 [p2, p11, p73, p9533, p2600231] rfl
private def p85361891550311 := certify 85361891550311 17 [p2, p5, p8536189155031] rfl
private def p106739740728613 := certify 106739740728613 2 [p2, p2, p3, p3, p67, p7817, p5661203] rfl
private def p124046928836191 := certify 124046928836191 3 [p2, p3, p3, p5, p1378299209291] rfl
private def p3585199445113063 := certify 3585199445113063 5 [p2, p3, p7, p85361891550311] rfl
private def p7313807106623551 := certify 7313807106623551 7
    [p2, p3, p5, p5, p13, p13, p288513100853] rfl
private def p731380684513470977 := certify 731380684513470977 5
    [p2, p2, p2, p2, p2, p2, p2, p2, p2, p19, p13829, p5436622123] rfl
private def p731380686803064853 := certify 731380686803064853 2
    [p2, p2, p3, p17, p3585199445113063] rfl
private def p731380690988557277 := certify 731380690988557277 2
    [p2, p2, p271, p7639, p16451, p5368901] rfl
private def p731380692024486797 := certify 731380692024486797 2 [p2, p2, p28559, p6402366084461] rfl
private def p731380692418182137 := certify 731380692418182137 3
    [p2, p2, p2, p11, p67, p124046928836191] rfl
private def p731380694314080653 := certify 731380694314080653 2
    [p2, p2, p1997, p12983, p14389, p490117] rfl
private def p731380696137401017 := certify 731380696137401017 20
    [p2, p2, p2, p3, p7, p491, p8866510233457] rfl
private def p731380696282557493 := certify 731380696282557493 5
    [p2, p2, p3, p1117, p2503, p21799584941] rfl
private def p731380700395471589 := certify 731380700395471589 2
    [p2, p2, p7, p11, p73, p238709, p136270273] rfl
private def p731380703472456277 := certify 731380703472456277 2
    [p2, p2, p3, p571, p106739740728613] rfl
private def p731380706476862593 := certify 731380706476862593 11
    [p2, p2, p2, p2, p2, p2, p2, p3, p17, p2011, p31231, p1783879] rfl
private def p731380710662355101 := certify 731380710662355101 3
    [p2, p2, p5, p5, p7313807106623551] rfl
private def p731380711056050509 := certify 731380711056050509 2
    [p2, p2, p3, p1531, p39809531409539] rfl
private def p731380712951949077 := certify 731380712951949077 2
    [p2, p2, p751, p2459843, p98977433] rfl
private def p731380715168964593 := certify 731380715168964593 3
    [p2, p2, p2, p2, p8599, p5315884951513] rfl
private def p731380715956355393 := certify 731380715956355393 3
    [p2, p2, p2, p2, p2, p2, p13591, p840837590083] rfl
private def p731380719675574121 := certify 731380719675574121 3
    [p2, p2, p2, p5, p487, p709, p32647, p1622053] rfl
private def p731380719748152541 := certify 731380719748152541 2
    [p2, p2, p3, p5, p11, p383, p2893348839893] rfl
private def p731380722358863469 := certify 731380722358863469 2
    [p2, p2, p3, p23, p13009, p203699758127] rfl
private def p731380726616934613 := certify 731380726616934613 2
    [p2, p2, p3, p23, p7239851, p366019987] rfl
private def p731380727652863801 := certify 731380727652863801 3
    [p2, p2, p2, p5, p5, p271, p361793, p37297873] rfl
private def p731380729227645481 := certify 731380729227645481 11
    [p2, p2, p2, p3, p5, p127, p167, p103651, p2772481] rfl
private def p731380729942457797 := certify 731380729942457797 2
    [p2, p2, p3, p5413, p11259633135391] rfl
private def p731380733806833589 := certify 731380733806833589 7
    [p2, p2, p3, p48449, p1257990763151] rfl

private def proofs : List Prime :=
  [p731380684513470977, p731380686803064853, p731380690988557277, p731380692024486797,
   p731380692418182137, p731380694314080653, p731380696282557493, p731380696137401017,
   p731380700395471589, p731380703472456277, p731380706476862593, p731380710662355101,
   p731380711056050509, p731380712951949077, p731380715168964593, p731380715956355393,
   p731380719748152541, p731380719675574121, p731380722358863469, p731380726616934613,
   p731380727652863801, p731380729227645481, p731380729942457797, p731380733806833589]

private theorem certified : ∀ p ∈ points,
    (proofs.any fun c => Walk.site firstRadius outerRadius p c) = true := by
  decide +kernel

theorem member (h : p ∈ points) : Ring (Oct GPrime) firstRadius outerRadius p := by
  obtain ⟨_,_,ok⟩ := List.any_eq_true.mp (certified p h)
  exact Walk.site_sound ok

theorem prime (h : p ∈ points) : GPrime p := (member h).1.1

theorem count : points.Nodup ∧ points.length = 24 ∧ W ∈ points ∧ C ∈ points :=
  by decide +kernel

theorem closest (h : p ∈ points) :
    (p = C ∨ normSq C < normSq p) ∧ (p = W ∨ normSq p < normSq W) := by
  have small : ∀ z ∈ points,
      (z = C ∨ normSq C < normSq z) ∧ (z = W ∨ normSq z < normSq W) := by decide +kernel
  exact small _ h

/-! ## Every possible landing, in the whole plane

Each displacement has both coordinates in [-6,6]. Place a rectangle
around the 24 closed disks. Filter this box once by the arithmetic
test and then by distance to any center.
-/

private def point (i : Nat) : Point :=
  (98423823 + ((i%49 : Nat) : Int),849525410 + ((i/49 : Nat) : Int))

private def box : List Point := (List.range 1911).map point

private def nearby (q : Point) : Bool := points.any fun p => decide (distSq p q ≤ 40)

def sites := box.filter nearby

private theorem centers : ∀ z ∈ points,
    98423829 ≤ z.1 ∧ z.1 ≤ 98423865 ∧ 849525416 ≤ z.2 ∧ z.2 ≤ 849525442 := by
  decide +kernel

theorem mem_sites : q ∈ sites ↔ ∃ p ∈ points, distSq p q ≤ 40 := by
  simp only [sites,List.mem_filter,nearby,List.any_eq_true,decide_eq_true_eq]
  refine ⟨And.right, fun h => ⟨?_,h⟩⟩
  obtain ⟨p,hp,d⟩ := h
  have := centers _ hp
  have := bounds_of_distSq (C := 6) (by decide) (by decide) d
  let x := (q.1 - 98423823).toNat
  let y := (q.2 - 849525410).toNat
  have hx : x < 49 := by unfold x; omega
  have hy : y < 39 := by unfold y; omega
  refine List.mem_map.mpr ⟨x + 49*y, List.mem_range.mpr (by omega), ?_⟩
  unfold point x y
  apply Prod.ext <;> dsimp <;> omega

theorem distinct : sites.Nodup := by
  unfold sites box List.Nodup
  apply List.Pairwise.filter
  apply List.pairwise_map.mpr
  apply List.pairwise_lt_range.imp
  intro i j lt eq
  have hx := congrArg Prod.fst eq
  have hy := congrArg Prod.snd eq
  simp only [point] at hx hy
  omega

/-- Only a one-sided test is needed. The actual primes all have
    separate Lucas certificates. -/
private def screen (q : Point) : Bool :=
  let n := (normSq q).toNat
  decide (n%2 ≠ 0) && decide (residue 64 n 2 (n-1) = 1)

private theorem keeps (mem : q ∈ sites) (gp : GPrime q) : screen q = true := by
  obtain ⟨p,h,d⟩ := mem_sites.mp mem
  have := centers _ h
  have := bounds_of_distSq (C := 6) (by decide) (by decide) d
  have low : 0 + 849525410^2 ≤ normSq q :=
    Int.add_le_add (sq_nonneg _) (sq_mono (by decide) (by omega))
  have high : normSq q ≤ 98423871^2 + 849525448^2 :=
    Int.add_le_add (sq_mono (by omega) (by omega)) (sq_mono (by omega) (by omega))
  rcases gp with ⟨_,_,pn⟩ | ⟨axis,_,_⟩ | ⟨axis,_,_⟩
  · have unit : ¬ (normSq q).toNat ∣ 2 :=
      fun dvd => by have := Nat.le_of_dvd (by decide : 0 < 2) dvd; omega
    have odd : (normSq q).toNat%2 ≠ 0 :=
      fun eq => by have := pn.2 2 (Nat.dvd_of_mod_eq_zero eq); omega
    simp only [screen,Bool.and_eq_true,decide_eq_true_eq]
    exact ⟨odd,fermat_residue pn unit (by omega)⟩
  · omega
  · omega

/-- Check three rows at a time. This bounds the kernel memory used by
    any one reduction. Lengths count all sites in the disks, even
    when the arithmetic test discarded them. -/
private def block (i : Nat) := (List.range' (147*i) 147).map point

private def Audit (xs : List Point) (n : Nat) : Prop :=
  (xs.filter nearby).length = n ∧
  ∀ q ∈ (xs.filter screen).filter nearby, q ∈ points

private theorem Audit.append {xs ys : List Point} {n m : Nat}
    (left : Audit xs n) (right : Audit ys m) : Audit (xs ++ ys) (n+m) := by
  unfold Audit
  simp only [List.filter_append,List.length_append,List.mem_append]
  exact ⟨by rw [left.1,right.1],
    fun q h => h.elim (left.2 q) (right.2 q)⟩

private theorem audit0 : Audit (block 0) 25 := by
  unfold Audit
  decide +kernel

private theorem audit1 : Audit (block 1) 51 := by
  unfold Audit
  decide +kernel

private theorem audit2 : Audit (block 2) 70 := by
  unfold Audit
  decide +kernel

private theorem audit3 : Audit (block 3) 86 := by
  unfold Audit
  decide +kernel

private theorem audit4 : Audit (block 4) 96 := by
  unfold Audit
  decide +kernel

private theorem audit5 : Audit (block 5) 104 := by
  unfold Audit
  decide +kernel

private theorem audit6 : Audit (block 6) 91 := by
  unfold Audit
  decide +kernel

private theorem audit7 : Audit (block 7) 73 := by
  unfold Audit
  decide +kernel

private theorem audit8 : Audit (block 8) 90 := by
  unfold Audit
  decide +kernel

private theorem audit9 : Audit (block 9) 93 := by
  unfold Audit
  decide +kernel

private theorem audit10 : Audit (block 10) 90 := by
  unfold Audit
  decide +kernel

private theorem audit11 : Audit (block 11) 74 := by
  unfold Audit
  decide +kernel

private theorem audit12 : Audit (block 12) 38 := by
  unfold Audit
  decide +kernel

private theorem checked : Audit box 981 := by
  have split : box = block 0 ++ block 1 ++ block 2 ++ block 3 ++ block 4 ++
      block 5 ++ block 6 ++ block 7 ++ block 8 ++ block 9 ++ block 10 ++ block 11 ++
      block 12 := by decide +kernel
  rw [split]
  exact audit0.append audit1 |>.append audit2 |>.append audit3 |>.append audit4
    |>.append audit5 |>.append audit6 |>.append audit7 |>.append audit8
    |>.append audit9 |>.append audit10 |>.append audit11 |>.append audit12

theorem size : sites.length = 981 := checked.1

theorem landings (mem : q ∈ sites) : GPrime q ↔ q ∈ points := by
  refine ⟨fun hp => ?_,prime⟩
  obtain ⟨inBox,close⟩ := List.mem_filter.mp mem
  exact checked.2 _ (List.mem_filter.mpr ⟨List.mem_filter.mpr ⟨inBox,keeps mem hp⟩,close⟩)

theorem closed (mem : p ∈ points) (jump : Edge GPrime 40 p q) : q ∈ points :=
  (landings (mem_sites.mpr ⟨p,mem,jump.2.2.2⟩)).mp jump.2.1

/-! ## A spanning tree without an assumption of connectivity

Read the list in order. Each new point must be within one jump
of some point already on the list. -/

private def orderFromW : List Point :=
  [offset (-14) (-2), offset (-10) (-4), offset (-19) (-1), offset (-23) (-5),
   offset (-22) (-2), offset (-19) (-7), offset (-28) (-6), offset (-25) (-9),
   offset (-21) (-9), offset (-22) (-12), offset (-20) (-12), offset (-19) (-11),
   offset (-26) (-14), offset (-24) (-16), offset (-31) (-17), offset (-26) (-20),
   offset (-36) (-20), offset (-27) (-23), offset (-39) (-21), offset (-37) (-21), C,
   offset (-31) (-25), offset (-44) (-18)]

private def joins : List Point → List Point → Bool
  | _, [] => true
  | seen, q :: qs =>
      (seen.any fun p => decide (p ≠ q ∧ distSq p q ≤ 40)) && joins (q :: seen) qs

private theorem attached {seen rest : List Point}
    (ok : joins seen rest = true)
    (prev : ∀ z ∈ seen, z ∈ points ∧ Reach (Edge GPrime 40) W z)
    (sub : ∀ z ∈ rest, z ∈ points) :
    ∀ z ∈ rest, Reach (Edge GPrime 40) W z := by
  induction rest generalizing seen with
  | nil => simp
  | cons z zs ih =>
    simp only [joins,Bool.and_eq_true,List.any_eq_true,decide_eq_true_eq] at ok
    obtain ⟨⟨u,mem,edge⟩,tail⟩ := ok
    obtain ⟨inSet,route⟩ := prev _ mem
    have here := sub z List.mem_cons_self
    have toZ := route.step ⟨prime inSet,prime here,edge⟩
    have more : ∀ y ∈ z :: seen, y ∈ points ∧ Reach (Edge GPrime 40) W y := by
      intro y hy
      rcases List.mem_cons.mp hy with rfl | later
      · exact ⟨here,toZ⟩
      exact prev _ later
    intro y hy
    rcases List.mem_cons.mp hy with rfl | later
    · exact toZ
    exact ih tail more (fun _ hz => sub _ (List.mem_cons_of_mem _ hz)) _ later

theorem walk (h : p ∈ points) : Reach (Edge GPrime 40) W p := by
  have root : ∀ z ∈ [W], z ∈ points ∧ Reach (Edge GPrime 40) W z := by
    intro z hz
    obtain rfl := List.mem_singleton.mp hz
    exact ⟨count.2.2.1,.refl⟩
  have sub : ∀ z ∈ orderFromW, z ∈ points := by decide +kernel
  have all : ∀ z ∈ points, z = W ∨ z ∈ orderFromW := by decide +kernel
  rcases all p h with rfl | later
  · exact .refl
  exact attached (by decide +kernel) root sub p later

/-- All 24 primes form exactly one connected component in the full plane.
    Even a walk allowed to leave the octant or annulus has no extra stops. -/
theorem component (h : p ∈ points) : Reach (Edge GPrime 40) p q ↔ q ∈ points := by
  constructor
  · intro path
    induction path with
    | refl => exact h
    | step _ e ih => exact closed ih e
  · exact fun mem => ((walk h).symm (edge_symm _ _)).trans (walk mem)

theorem apart (h : p ∈ [J,L,H,(1,1)]) : ¬ Reach (Edge GPrime 40) W p := by
  have outside : ∀ z ∈ [J,L,H,(1,1)], z ∉ points := by decide +kernel
  exact fun path => outside _ h ((component count.2.2.1).mp path)

/-- Orient each link by increasing norm, so that we count it just once. -/
def links : List (Point × Point) :=
  points.flatMap fun p =>
    (points.filter fun q => decide (normSq p < normSq q ∧ distSq p q ≤ 40)).map (p, ·)

theorem link_iff :
    (p,q) ∈ links ↔ p ∈ points ∧ Edge GPrime 40 p q ∧ normSq p < normSq q := by
  simp only [links,List.mem_flatMap,List.mem_map,List.mem_filter,decide_eq_true_eq]
  constructor
  · rintro ⟨u,hu,v,⟨hv,lt,d⟩,eq⟩
    have x : u = p := congrArg Prod.fst eq
    have y : v = q := congrArg Prod.snd eq
    subst u v
    exact ⟨hu,⟨prime hu,prime hv,fun same => (Int.ne_of_lt lt) (congrArg normSq same),d⟩,lt⟩
  · rintro ⟨a,e,lt⟩
    exact ⟨p,a,q,⟨closed a e,lt,e.2.2.2⟩,rfl⟩

theorem link_count :
    links.Nodup ∧ links.length = 49 ∧
    ∀ p ∈ points, ∀ q ∈ points, normSq p = normSq q → p = q := by decide +kernel

theorem from_W : Edge GPrime 40 W q ↔ q = offset (-14) (-2) ∨ q = offset (-10) (-4) := by
  have small : ∀ z ∈ points, (W ≠ z ∧ distSq W z ≤ 40) →
      z = offset (-14) (-2) ∨ z = offset (-10) (-4) := by decide +kernel
  constructor
  · exact fun e => small _ (closed count.2.2.1 e) e.2.2
  · rintro (rfl | rfl) <;>
      exact ⟨prime count.2.2.1,prime (by decide),by decide,by decide⟩

/-! ## The eight jumps and the other shortest walks -/

def route : List Point :=
  [C, offset (-36) (-20), offset (-31) (-17), offset (-26) (-14), offset (-25) (-9),
   offset (-23) (-5), offset (-19) (-1), offset (-14) (-2), W]

private def witnesses : List Prime :=
  [p731380684513470977, p731380694314080653, p731380700395471589, p731380706476862593,
   p731380715168964593, p731380722358863469, p731380729942457797, p731380729227645481,
   p731380733806833589]

private def layers : List (List Point) :=
  [[W],
   [offset (-14) (-2), offset (-10) (-4)],
   [offset (-19) (-1)],
   [offset (-23) (-5), offset (-22) (-2), offset (-19) (-7)],
   [offset (-28) (-6), offset (-25) (-9), offset (-21) (-9), offset (-22) (-12),
   offset (-20) (-12), offset (-19) (-11)],
   [offset (-26) (-14), offset (-24) (-16)],
   [offset (-31) (-17), offset (-26) (-20)],
   [offset (-36) (-20), offset (-27) (-23)],
   [offset (-39) (-21), offset (-37) (-21), C, offset (-31) (-25)],
   [offset (-44) (-18)]]

theorem outward : Walk.Checked 40 firstRadius outerRadius C 8 route.tail W :=
  Walk.of_check 40 firstRadius outerRadius C W route.tail witnesses rfl

theorem inward : Walk.Checked 40 firstRadius outerRadius W 8 route.reverse.tail C :=
  Walk.of_check 40 firstRadius outerRadius W C route.reverse.tail witnesses.reverse rfl

theorem simple : route.Nodup ∧ route.head? = some C ∧ route.getLast? = some W := by
  decide +kernel

/-- Row zero contains W. On each subsequent jump a row number can
    decrease by at most one. -/
def level (p : Point) : Nat := layers.findIdx fun layer => decide (p ∈ layer)

private theorem slope (hp : p ∈ points) (edge : Edge GPrime 40 p q) :
    level p ≤ level q + 1 := by
  have test : ∀ x ∈ points, ∀ y ∈ points, distSq x y ≤ 40 → level x ≤ level y + 1 := by
    decide +kernel
  exact test _ hp _ (closed hp edge) edge.2.2.2

variable {n : Nat} {xs : List Point}

private theorem plane {r R : Int} (e : Edge (Ring (Oct GPrime) r R) 40 p q) :
    Edge GPrime 40 p q := ⟨e.1.1.1,e.2.1.1.1,e.2.2⟩

theorem lower (route : Walk.Checked 40 r R p n xs q) (hp : p ∈ points) :
    level p ≤ level q + n := by
  induction route with
  | stop => omega
  | jump e _ ih =>
    have := slope hp (plane e)
    have := ih (closed hp (plane e))
    omega

theorem shortest (path : Walk.Checked 40 r R C n xs W) : 8 ≤ n := by
  simpa only [show level C = 8 by decide,show level W = 0 by decide,Nat.zero_add] using
    lower path count.2.2.2

/-- Enumerate just the walks that descend one row at each step.
    The list of landings omits the first point, as in Walk.Checked. -/
private def descents : Nat → Point → List (List Point)
  | 0, p => if p = W then [[]] else []
  | n+1, p =>
    (points.filter fun q => decide (p ≠ q ∧ distSq p q ≤ 40 ∧ level q = n)).flatMap
      fun q => (descents n q).map (q :: ·)

private theorem descend_iff (h : p ∈ points) (eq : level p = n) :
    xs ∈ descents n p ↔ Walk.Checked 40 firstRadius outerRadius p n xs W := by
  induction n generalizing p xs with
  | zero =>
    constructor
    · intro mem
      by_cases same : p = W
      · simp only [descents,if_pos same,List.mem_singleton] at mem
        subst p xs
        exact .stop (member h)
      · simp [descents,same] at mem
    · intro path
      cases path
      simp [descents]
  | succ n ih =>
    simp only [descents,List.mem_flatMap,List.mem_filter,decide_eq_true_eq,List.mem_map]
    constructor
    · rintro ⟨q,⟨mem,ne,dist,lev⟩,ys,later,rfl⟩
      exact .jump ⟨member h,member mem,ne,dist⟩ ((ih mem lev).mp later)
    · intro path
      cases path with
      | @jump p q _ _ ys e rest =>
        have mem := closed h (plane e)
        have := slope h (plane e)
        have := lower rest mem
        have : level W = 0 := by decide
        have lev : level q = n := by omega
        exact ⟨q,⟨mem,e.2.2.1,e.2.2.2,lev⟩,ys,(ih mem lev).mpr rest,rfl⟩

def shortestWalks := descents 8 C

theorem complete : xs ∈ shortestWalks ↔ Walk.Checked 40 firstRadius outerRadius C 8 xs W :=
  descend_iff count.2.2.2 (by decide)

theorem four : shortestWalks.Nodup ∧ shortestWalks.length = 4 := by decide +kernel

/-- The only freedom on a shortest walk is to choose its fourth
    and fifth landings. C, the starting point, is at position zero. -/
def via (x y : Point) :=
  [offset (-36) (-20),offset (-31) (-17),offset (-26) (-14),x,y,
   offset (-19) (-1),offset (-14) (-2),W]

theorem choices : shortestWalks =
    [via (offset (-22) (-12)) (offset (-19) (-7)),
     via (offset (-20) (-12)) (offset (-19) (-7)),
     via (offset (-25) (-9)) (offset (-19) (-7)),
     via (offset (-25) (-9)) (offset (-23) (-5))] := by decide +kernel

/-! ## Can we keep going outwards?

On all four shortest walks the next to last jump takes us closer to
the origin. Allow the impala as many more jumps as it likes. Even
then there is only one way into the last three points.
-/

def A := offset (-19) (-1)
def B := offset (-14) (-2)
def tip := [B, offset (-10) (-4), W]

theorem drop :
    distSq A B = 26 ∧ normSq B + 714812316 = normSq A ∧
    855208003904580980155^2 < normSq A * 10^24 ∧
    normSq A * 10^24 < 855208003904580980156^2 ∧
    855208003486663752469^2 < normSq B * 10^24 ∧
    normSq B * 10^24 < 855208003486663752470^2 := by decide

theorem entrance (outside : p ∉ tip) (inside : q ∈ tip) :
    Edge GPrime 40 p q ↔ p = A ∧ q = B := by
  have sub : ∀ z ∈ tip, z ∈ points := by decide +kernel
  have test : ∀ x ∈ points, ∀ y ∈ tip,
      x ∉ tip → distSq x y ≤ 40 → x = A ∧ y = B := by decide +kernel
  constructor
  · intro e
    have hp := closed (sub q inside) (edge_symm _ _ _ _ e)
    exact test p hp q inside outside e.2.2.2
  · rintro ⟨rfl,rfl⟩
    exact ⟨prime (by decide),prime (by decide),by decide,by decide⟩

/-- This quantifies over every directed subgraph, including the edges
    used by a particular walk. No annulus restriction is needed. -/
theorem forced {e : Point → Point → Prop}
    (valid : ∀ u v, e u v → Edge GPrime 40 u v)
    (path : Reach e C W) : e A B := by
  have hit (z : Point) (h : Reach e C z) (last : z ∈ tip) : e A B := by
    induction h with
    | refl => exact False.elim ((by decide : C ∉ tip) last)
    | @step u v _ jump ih =>
      by_cases prior : u ∈ tip
      · exact ih prior
      obtain ⟨rfl,rfl⟩ := (entrance prior last).mp (valid _ _ jump)
      exact jump
  exact hit W path (by decide)

theorem no_monotone :
    ¬ Reach (fun u v => Edge GPrime 40 u v ∧ normSq u ≤ normSq v) C W := by
  intro path
  exact (by decide : ¬ normSq A ≤ normSq B) (forced (fun _ _ h => h.1) path).2

theorem consecutive (path : Walk.Checked 40 r R p n xs q)
    (first : p ∉ tip) (last : q ∈ tip) :
    ∃ before after, p :: xs = before ++ [A,B] ++ after := by
  induction path with
  | stop => exact False.elim (first last)
  | @jump p u q n xs e _ ih =>
    by_cases next : u ∈ tip
    · obtain ⟨rfl,rfl⟩ := (entrance first next).mp (plane e)
      exact ⟨[],xs,rfl⟩
    obtain ⟨before,after,eq⟩ := ih next last
    exact ⟨p :: before,after,congrArg (List.cons p) eq⟩

/-! ## Comparing possible last primes

A mark from the outer circle depends only on distance. W has one
at this radius, unlike H. There is still the matter of getting to W.
-/

theorem mark (hr : 0 ≤ r) (small : r ≤ 855208006) :
    Outer (Oct GPrime) 40 r outerRadius W :=
  ⟨⟨(member count.2.2.1).1, Int.le_trans (sq_mono hr small) (by decide), by decide⟩,
    by decide⟩

theorem marks :
    Outer (Oct GPrime) 40 855000001 outerRadius J ∧
    Outer (Oct GPrime) 40 855000001 outerRadius L ∧
    Outer (Oct GPrime) 40 855000001 outerRadius W ∧
    ¬ Outer (Oct GPrime) 40 855000001 outerRadius H :=
  ⟨⟨⟨to_J.last.1,by decide,by decide⟩,by decide⟩,
   ⟨⟨to_L.last.1,by decide,by decide⟩,by decide⟩,mark (by decide) (by decide),
   fun hit => (by decide : ¬ SqrtSumLE (outerRadius^2) (normSq H) 40) hit.2⟩

theorem only_finish (mem : p ∈ points) (hit : SqrtSumLE (outerRadius^2) (normSq p) 40) :
    p = W := by
  have test : ∀ z ∈ points, SqrtSumLE (outerRadius^2) (normSq z) 40 → z = W :=
    by decide +kernel
  exact test _ mem hit

theorem only_start (mem : p ∈ points) (hit : SqrtSumLE (normSq p) (firstRadius^2) 40) :
    p = C := by
  have test : ∀ z ∈ points, SqrtSumLE (normSq z) (firstRadius^2) 40 → z = C :=
    by decide +kernel
  exact test _ mem hit

/-- At every earlier nonnegative integer radius, no prime with an
    inner mark can get to W, even in the graph of the entire plane. -/
theorem no_entry (hr : 0 ≤ r) (early : r < firstRadius)
    (hit : SqrtSumLE (normSq p) (r^2) 40) : ¬ Reach (Edge GPrime 40) p W := by
  intro path
  have mem := (component count.2.2.1).mp (path.symm (edge_symm _ _))
  have low : normSq C ≤ normSq p := by
    rcases (closest mem).1 with same | lt
    · rw [same]; exact Int.le_refl _
    exact Int.le_of_lt lt
  have top : r ≤ 855207971 := by unfold firstRadius at early; omega
  have miss : ¬ SqrtSumLE (normSq C) (855207971^2) 40 := by decide
  exact miss (hit.mono (sq_nonneg _) (by decide) low (sq_mono hr top) (Int.le_refl _))

theorem no_arrival (hr : 0 ≤ r) (early : r < firstRadius) :
    ¬ Arrived (Oct GPrime) 40 r R W := by
  rintro ⟨_,_,source,path⟩
  exact no_entry hr early source.2 (path.mono fun _ _ => plane)

theorem original : ¬ Arrived (Oct GPrime) 40 855000001 outerRadius W :=
  no_arrival (by decide) (by decide)

theorem arrived : Arrived (Oct GPrime) 40 firstRadius outerRadius W :=
  ⟨outward.last,C,⟨outward.first,by decide⟩,outward.reach⟩

theorem changed :
    ¬ Arrived (Oct GPrime) 40 855207971 outerRadius W ∧
    Arrived (Oct GPrime) 40 855207972 outerRadius W ∧
    Crosses GPrime 40 855207972 outerRadius :=
  ⟨no_arrival (by decide) (by decide),arrived,outward.crossing (by decide) (by decide)⟩

/-- Every crossing to W at the first possible radius starts at C.
    The four shortest ones have been enumerated above. -/
theorem to_W (source : Inner (Oct GPrime) 40 firstRadius outerRadius p)
    (route : Walk.Checked 40 firstRadius outerRadius p n xs W) :
    p = C ∧ 8 ≤ n := by
  have path : Reach (Edge GPrime 40) p W := route.reach.mono fun _ _ => plane
  have mem := (component count.2.2.1).mp (path.symm (edge_symm _ _))
  obtain rfl := only_start mem source.2
  exact ⟨rfl,shortest route⟩

/-! ## All integer inner radii

Move the inner circle outward while keeping the finish in the ring.
If we lose part of the walk, restart at the landing immediately
after its last visit inside the new circle.
-/

theorem move_inner {P : Point → Prop} {K t : Int} (hk : 0 ≤ K)
    (old : Arrived P K r R p) (up : r^2 ≤ t^2) (fit : t^2 ≤ normSq p) :
    Arrived P K t R p := by
  obtain ⟨endpoint,x,first,path⟩ := old
  clear endpoint
  induction path with
  | refl =>
    have here : Ring P t R x := ⟨first.1.1,fit,first.1.2.2⟩
    exact ⟨here,x,⟨here,first.2.mono (sq_nonneg _) hk (Int.le_refl _) up (Int.le_refl _)⟩,
      .refl⟩
  | @step u v _ e ih =>
    have here : Ring P t R v := ⟨e.2.1.1,fit,e.2.1.2.2⟩
    by_cases low : normSq u < t^2
    · have jump := e.2.2.2
      rw [distSq_symm] at jump
      exact ⟨here,v,inner_of_witness here low jump,.refl⟩
    obtain ⟨before,y,source,prior⟩ := ih (Int.le_of_not_gt low)
    exact ⟨here,y,source,prior.step ⟨before,here,e.2.2⟩⟩

/-- Here the question is whether W can be the last prime.
    Other components may give crossings at other radii. -/
theorem finish_iff (hr : 0 ≤ r) :
    (Arrived (Oct GPrime) 40 r outerRadius W ∧ Outer (Oct GPrime) 40 r outerRadius W) ↔
      855207972 ≤ r ∧ r ≤ 855208006 := by
  constructor
  · rintro ⟨a,b⟩
    refine ⟨Int.le_of_not_gt (fun early => no_arrival hr early a),?_⟩
    have upper : normSq W < 855208007^2 := by decide
    have bound := b.1.2.1
    apply Classical.byContradiction
    intro h
    have large := sq_mono (show (0 : Int) ≤ 855208007 by decide) (show 855208007 ≤ r by omega)
    omega
  · rintro ⟨lo,hi⟩
    have m := mark hr hi
    exact ⟨move_inner (by decide) arrived (sq_mono (by decide) lo) m.1.2.1,m⟩

theorem turn (source : Inner (Oct GPrime) 40 firstRadius outerRadius p)
    (path : Walk.Checked 40 firstRadius outerRadius p n xs W) :
    ∃ before after, p :: xs = before ++ [A,B] ++ after := by
  obtain ⟨rfl,_⟩ := to_W source path
  exact consecutive path (by decide) (by decide)

/-- Moving the inner circle by this unit does not remove a single
    point of the component. It changes which point can start. -/
theorem unchanged (h : p ∈ points) :
    Ring (Oct GPrime) 855207971 outerRadius p ∧
    Ring (Oct GPrime) 855207972 outerRadius p := by
  have x := member h
  exact ⟨⟨x.1,Int.le_trans (by decide) x.2.1,x.2.2⟩,x⟩

theorem starting_point :
    ¬ Inner (Oct GPrime) 40 855207971 outerRadius C ∧
      Inner (Oct GPrime) 40 855207972 outerRadius C :=
  ⟨fun h => (by decide : ¬ SqrtSumLE (normSq C) (855207971^2) 40) h.2,
    ⟨member count.2.2.2,by decide⟩⟩

end TileOp.Neighbor
