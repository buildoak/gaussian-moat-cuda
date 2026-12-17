import TileOp.OneJump

/-!
# What happens in the last unit of width?

At width 184847 the long walk finishes at T. Go back twenty jumps to F
and take a different turn. The first 23 jumps lead to G. From there
another twelve take us to U, or six to V. Either way we can finish
outside the four, without crossing P—A.

All three endpoints have the same last *integer* width. Their actual
cutoffs differ. The short walks and their arithmetic need no upper bound.
To rule out other routes we need a separate upper bound, `UpperU`.
Two experiments can supply it. The proof for the scan with P—A
deleted is here. The other experiment is in LastThree.
-/

namespace TileOp.LastMetre
open Radial Lucas LastFour OneJump Overgraph Overgraph.Radius

/-- Offsets are relative to T. Each list below gives the landing sites
    in order, omitting the starting point of that segment. -/
def F := shift (-18) (-70)
def G := shift 51 (-83)
def H := shift 51 (-59)
def U := shift 41 (-41)
def V := shift 56 (-56)

/-- The original stretch between F and P, read backwards. -/
def back : List Point :=
  [shift (-17) (-13), shift (-22) (-10), shift (-25) (-15), shift (-28) (-20),
   shift (-31) (-25), shift (-32) (-28), shift (-36) (-30), shift (-40) (-34),
   shift (-38) (-40), shift (-40) (-46), shift (-34) (-46), shift (-32) (-50),
   shift (-34) (-56), shift (-29) (-59), shift (-24) (-62), shift (-18) (-64),
   F]

def trunk : List Point :=
  [shift (-20) (-74), shift (-16) (-78), shift (-13) (-81), shift (-15) (-85),
   shift (-9) (-87), shift (-4) (-84), shift (-2) (-88), shift 4 (-88),
   shift 8 (-90), shift 10 (-94), shift 16 (-92), shift 18 (-98),
   shift 24 (-100), shift 26 (-94), shift 29 (-93), shift 34 (-92),
   shift 39 (-93), shift 41 (-91), shift 46 (-94), shift 47 (-95),
   shift 53 (-95), shift 51 (-89), G]

def branchU : List Point :=
  [shift 47 (-79), shift 43 (-77), shift 41 (-71), shift 35 (-69),
   shift 31 (-67), shift 34 (-62), shift 34 (-58), shift 31 (-53),
   shift 33 (-47), shift 35 (-45), shift 37 (-41), U]

def branchV : List Point :=
  [shift 51 (-79), shift 52 (-74), shift 51 (-69), shift 49 (-65),
   H, V]

def viaU := trunk ++ branchU
def viaV := trunk ++ branchV

/-- H is the penultimate site on the way to V. The continuation to
    a fourth finish branches off here in LastThree. -/
def viaH := trunk ++ branchV.dropLast

theorem norms : normSq U = 731341114162543901 ∧ normSq V = 731341113857150681 := by
  decide

theorem order : normSq C < normSq V ∧ normSq V < normSq U ∧ normSq U < normSq T := by
  decide

theorem distinct : T ≠ U ∧ T ≠ V ∧ U ≠ V := by decide

/-! ## Lucas certificates for the 59 sites

Each line gives the integer, a witness and the complete factorization
of its predecessor using earlier lines. The lists at the end put the
certificates in walking order.
-/

set_option maxRecDepth 4096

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
private def p71 := certify 71 7 [p2, p5, p7] rfl
private def p73 := certify 73 5 [p2, p2, p2, p3, p3] rfl
private def p79 := certify 79 3 [p2, p3, p13] rfl
private def p83 := certify 83 2 [p2, p41] rfl
private def p89 := certify 89 3 [p2, p2, p2, p11] rfl
private def p97 := certify 97 5 [p2, p2, p2, p2, p2, p3] rfl
private def p101 := certify 101 2 [p2, p2, p5, p5] rfl
private def p103 := certify 103 5 [p2, p3, p17] rfl
private def p107 := certify 107 2 [p2, p53] rfl
private def p109 := certify 109 6 [p2, p2, p3, p3, p3] rfl
private def p113 := certify 113 3 [p2, p2, p2, p2, p7] rfl
private def p127 := certify 127 3 [p2, p3, p3, p7] rfl
private def p131 := certify 131 2 [p2, p5, p13] rfl
private def p137 := certify 137 3 [p2, p2, p2, p17] rfl
private def p139 := certify 139 2 [p2, p3, p23] rfl
private def p149 := certify 149 2 [p2, p2, p37] rfl
private def p151 := certify 151 6 [p2, p3, p5, p5] rfl
private def p157 := certify 157 5 [p2, p2, p3, p13] rfl
private def p163 := certify 163 2 [p2, p3, p3, p3, p3] rfl
private def p167 := certify 167 5 [p2, p83] rfl
private def p173 := certify 173 2 [p2, p2, p43] rfl
private def p179 := certify 179 2 [p2, p89] rfl
private def p181 := certify 181 2 [p2, p2, p3, p3, p5] rfl
private def p191 := certify 191 19 [p2, p5, p19] rfl
private def p193 := certify 193 5 [p2, p2, p2, p2, p2, p2, p3] rfl
private def p197 := certify 197 2 [p2, p2, p7, p7] rfl
private def p199 := certify 199 3 [p2, p3, p3, p11] rfl
private def p211 := certify 211 2 [p2, p3, p5, p7] rfl
private def p223 := certify 223 3 [p2, p3, p37] rfl
private def p227 := certify 227 2 [p2, p113] rfl
private def p229 := certify 229 6 [p2, p2, p3, p19] rfl
private def p233 := certify 233 3 [p2, p2, p2, p29] rfl
private def p239 := certify 239 7 [p2, p7, p17] rfl
private def p251 := certify 251 6 [p2, p5, p5, p5] rfl
private def p257 := certify 257 3 [p2, p2, p2, p2, p2, p2, p2, p2] rfl
private def p263 := certify 263 5 [p2, p131] rfl
private def p269 := certify 269 2 [p2, p2, p67] rfl
private def p271 := certify 271 6 [p2, p3, p3, p3, p5] rfl
private def p277 := certify 277 5 [p2, p2, p3, p23] rfl
private def p281 := certify 281 3 [p2, p2, p2, p5, p7] rfl
private def p283 := certify 283 3 [p2, p3, p47] rfl
private def p307 := certify 307 5 [p2, p3, p3, p17] rfl
private def p311 := certify 311 17 [p2, p5, p31] rfl
private def p347 := certify 347 2 [p2, p173] rfl
private def p353 := certify 353 3 [p2, p2, p2, p2, p2, p11] rfl
private def p359 := certify 359 7 [p2, p179] rfl
private def p419 := certify 419 2 [p2, p11, p19] rfl
private def p421 := certify 421 2 [p2, p2, p3, p5, p7] rfl
private def p433 := certify 433 5 [p2, p2, p2, p2, p3, p3, p3] rfl
private def p439 := certify 439 15 [p2, p3, p73] rfl
private def p443 := certify 443 2 [p2, p13, p17] rfl
private def p449 := certify 449 3 [p2, p2, p2, p2, p2, p2, p7] rfl
private def p461 := certify 461 2 [p2, p2, p5, p23] rfl
private def p463 := certify 463 3 [p2, p3, p7, p11] rfl
private def p467 := certify 467 2 [p2, p233] rfl
private def p487 := certify 487 3 [p2, p3, p3, p3, p3, p3] rfl
private def p499 := certify 499 7 [p2, p3, p83] rfl
private def p503 := certify 503 5 [p2, p251] rfl
private def p509 := certify 509 2 [p2, p2, p127] rfl
private def p521 := certify 521 3 [p2, p2, p2, p5, p13] rfl
private def p523 := certify 523 2 [p2, p3, p3, p29] rfl
private def p577 := certify 577 5 [p2, p2, p2, p2, p2, p2, p3, p3] rfl
private def p593 := certify 593 3 [p2, p2, p2, p2, p37] rfl
private def p607 := certify 607 3 [p2, p3, p101] rfl
private def p617 := certify 617 3 [p2, p2, p2, p7, p11] rfl
private def p631 := certify 631 3 [p2, p3, p3, p5, p7] rfl
private def p659 := certify 659 2 [p2, p7, p47] rfl
private def p673 := certify 673 5 [p2, p2, p2, p2, p2, p3, p7] rfl
private def p709 := certify 709 2 [p2, p2, p3, p59] rfl
private def p719 := certify 719 11 [p2, p359] rfl
private def p727 := certify 727 5 [p2, p3, p11, p11] rfl
private def p733 := certify 733 6 [p2, p2, p3, p61] rfl
private def p743 := certify 743 5 [p2, p7, p53] rfl
private def p751 := certify 751 3 [p2, p3, p5, p5, p5] rfl
private def p761 := certify 761 6 [p2, p2, p2, p5, p19] rfl
private def p809 := certify 809 3 [p2, p2, p2, p101] rfl
private def p821 := certify 821 2 [p2, p2, p5, p41] rfl
private def p829 := certify 829 2 [p2, p2, p3, p3, p23] rfl
private def p839 := certify 839 11 [p2, p419] rfl
private def p853 := certify 853 2 [p2, p2, p3, p71] rfl
private def p887 := certify 887 5 [p2, p443] rfl
private def p937 := certify 937 5 [p2, p2, p2, p3, p3, p13] rfl
private def p947 := certify 947 2 [p2, p11, p43] rfl
private def p953 := certify 953 3 [p2, p2, p2, p7, p17] rfl
private def p967 := certify 967 5 [p2, p3, p7, p23] rfl
private def p1021 := certify 1021 10 [p2, p2, p3, p5, p17] rfl
private def p1031 := certify 1031 14 [p2, p5, p103] rfl
private def p1093 := certify 1093 5 [p2, p2, p3, p7, p13] rfl
private def p1103 := certify 1103 5 [p2, p19, p29] rfl
private def p1109 := certify 1109 2 [p2, p2, p277] rfl
private def p1123 := certify 1123 2 [p2, p3, p11, p17] rfl
private def p1181 := certify 1181 7 [p2, p2, p5, p59] rfl
private def p1217 := certify 1217 3 [p2, p2, p2, p2, p2, p2, p19] rfl
private def p1229 := certify 1229 2 [p2, p2, p307] rfl
private def p1231 := certify 1231 3 [p2, p3, p5, p41] rfl
private def p1289 := certify 1289 6 [p2, p2, p2, p7, p23] rfl
private def p1433 := certify 1433 3 [p2, p2, p2, p179] rfl
private def p1439 := certify 1439 7 [p2, p719] rfl
private def p1483 := certify 1483 2 [p2, p3, p13, p19] rfl
private def p1487 := certify 1487 5 [p2, p743] rfl
private def p1511 := certify 1511 11 [p2, p5, p151] rfl
private def p1523 := certify 1523 2 [p2, p761] rfl
private def p1553 := certify 1553 3 [p2, p2, p2, p2, p97] rfl
private def p1571 := certify 1571 2 [p2, p5, p157] rfl
private def p1709 := certify 1709 3 [p2, p2, p7, p61] rfl
private def p1847 := certify 1847 5 [p2, p13, p71] rfl
private def p1913 := certify 1913 3 [p2, p2, p2, p239] rfl
private def p1931 := certify 1931 2 [p2, p5, p193] rfl
private def p2063 := certify 2063 5 [p2, p1031] rfl
private def p2069 := certify 2069 2 [p2, p2, p11, p47] rfl
private def p2081 := certify 2081 3 [p2, p2, p2, p2, p2, p5, p13] rfl
private def p2083 := certify 2083 2 [p2, p3, p347] rfl
private def p2267 := certify 2267 2 [p2, p11, p103] rfl
private def p2273 := certify 2273 3 [p2, p2, p2, p2, p2, p71] rfl
private def p2389 := certify 2389 2 [p2, p2, p3, p199] rfl
private def p2459 := certify 2459 2 [p2, p1229] rfl
private def p2549 := certify 2549 2 [p2, p2, p7, p7, p13] rfl
private def p2617 := certify 2617 5 [p2, p2, p2, p3, p109] rfl
private def p2713 := certify 2713 5 [p2, p2, p2, p3, p113] rfl
private def p2749 := certify 2749 6 [p2, p2, p3, p229] rfl
private def p2803 := certify 2803 2 [p2, p3, p467] rfl
private def p3109 := certify 3109 6 [p2, p2, p3, p7, p37] rfl
private def p3299 := certify 3299 2 [p2, p17, p97] rfl
private def p3413 := certify 3413 2 [p2, p2, p853] rfl
private def p3499 := certify 3499 2 [p2, p3, p11, p53] rfl
private def p3541 := certify 3541 7 [p2, p2, p3, p5, p59] rfl
private def p3709 := certify 3709 2 [p2, p2, p3, p3, p103] rfl
private def p4049 := certify 4049 3 [p2, p2, p2, p2, p11, p23] rfl
private def p4261 := certify 4261 2 [p2, p2, p3, p5, p71] rfl
private def p4483 := certify 4483 2 [p2, p3, p3, p3, p83] rfl
private def p4507 := certify 4507 2 [p2, p3, p751] rfl
private def p4561 := certify 4561 11 [p2, p2, p2, p2, p3, p5, p19] rfl
private def p4919 := certify 4919 13 [p2, p2459] rfl
private def p5099 := certify 5099 2 [p2, p2549] rfl
private def p5521 := certify 5521 11 [p2, p2, p2, p2, p3, p5, p23] rfl
private def p5701 := certify 5701 2 [p2, p2, p3, p5, p5, p19] rfl
private def p5987 := certify 5987 2 [p2, p41, p73] rfl
private def p6563 := certify 6563 5 [p2, p17, p193] rfl
private def p6619 := certify 6619 2 [p2, p3, p1103] rfl
private def p6959 := certify 6959 7 [p2, p7, p7, p71] rfl
private def p7549 := certify 7549 2 [p2, p2, p3, p17, p37] rfl
private def p7573 := certify 7573 2 [p2, p2, p3, p631] rfl
private def p7603 := certify 7603 2 [p2, p3, p7, p181] rfl
private def p8191 := certify 8191 17 [p2, p3, p3, p5, p7, p13] rfl
private def p8329 := certify 8329 7 [p2, p2, p2, p3, p347] rfl
private def p8431 := certify 8431 3 [p2, p3, p5, p281] rfl
private def p8933 := certify 8933 2 [p2, p2, p7, p11, p29] rfl
private def p9041 := certify 9041 3 [p2, p2, p2, p2, p5, p113] rfl
private def p9439 := certify 9439 22 [p2, p3, p11, p11, p13] rfl
private def p10211 := certify 10211 6 [p2, p5, p1021] rfl
private def p10333 := certify 10333 5 [p2, p2, p3, p3, p7, p41] rfl
private def p10453 := certify 10453 5 [p2, p2, p3, p13, p67] rfl
private def p10639 := certify 10639 6 [p2, p3, p3, p3, p197] rfl
private def p10837 := certify 10837 2 [p2, p2, p3, p3, p7, p43] rfl
private def p11213 := certify 11213 2 [p2, p2, p2803] rfl
private def p11783 := certify 11783 5 [p2, p43, p137] rfl
private def p12373 := certify 12373 2 [p2, p2, p3, p1031] rfl
private def p12569 := certify 12569 3 [p2, p2, p2, p1571] rfl
private def p12697 := certify 12697 7 [p2, p2, p2, p3, p23, p23] rfl
private def p12853 := certify 12853 5 [p2, p2, p3, p3, p3, p7, p17] rfl
private def p13127 := certify 13127 5 [p2, p6563] rfl
private def p13997 := certify 13997 2 [p2, p2, p3499] rfl
private def p14779 := certify 14779 3 [p2, p3, p3, p821] rfl
private def p18047 := certify 18047 5 [p2, p7, p1289] rfl
private def p19681 := certify 19681 11 [p2, p2, p2, p2, p2, p3, p5, p41] rfl
private def p21157 := certify 21157 2 [p2, p2, p3, p41, p43] rfl
private def p23291 := certify 23291 6 [p2, p5, p17, p137] rfl
private def p26171 := certify 26171 2 [p2, p5, p2617] rfl
private def p26393 := certify 26393 3 [p2, p2, p2, p3299] rfl
private def p27077 := certify 27077 2 [p2, p2, p7, p967] rfl
private def p27277 := certify 27277 6 [p2, p2, p3, p2273] rfl
private def p27367 := certify 27367 3 [p2, p3, p4561] rfl
private def p28603 := certify 28603 2 [p2, p3, p3, p7, p227] rfl
private def p28669 := certify 28669 6 [p2, p2, p3, p2389] rfl
private def p36767 := certify 36767 5 [p2, p31, p593] rfl
private def p36791 := certify 36791 17 [p2, p5, p13, p283] rfl
private def p36901 := certify 36901 2 [p2, p2, p3, p3, p5, p5, p41] rfl
private def p37493 := certify 37493 2 [p2, p2, p7, p13, p103] rfl
private def p45341 := certify 45341 2 [p2, p2, p5, p2267] rfl
private def p45841 := certify 45841 7 [p2, p2, p2, p2, p3, p5, p191] rfl
private def p46807 := certify 46807 3 [p2, p3, p29, p269] rfl
private def p48353 := certify 48353 3 [p2, p2, p2, p2, p2, p1511] rfl
private def p49921 := certify 49921 23 [p2, p2, p2, p2, p2, p2, p2, p2, p3, p5, p13] rfl
private def p51413 := certify 51413 2 [p2, p2, p12853] rfl
private def p53549 := certify 53549 2 [p2, p2, p11, p1217] rfl
private def p57847 := certify 57847 3 [p2, p3, p31, p311] rfl
private def p59467 := certify 59467 2 [p2, p3, p11, p17, p53] rfl
private def p68087 := certify 68087 5 [p2, p59, p577] rfl
private def p71807 := certify 71807 5 [p2, p7, p23, p223] rfl
private def p73583 := certify 73583 5 [p2, p36791] rfl
private def p75571 := certify 75571 2 [p2, p3, p5, p11, p229] rfl
private def p76031 := certify 76031 7 [p2, p5, p7603] rfl
private def p89821 := certify 89821 2 [p2, p2, p3, p3, p5, p499] rfl
private def p103393 := certify 103393 5 [p2, p2, p2, p2, p2, p3, p3, p359] rfl
private def p104971 := certify 104971 2 [p2, p3, p5, p3499] rfl
private def p111721 := certify 111721 17 [p2, p2, p2, p3, p5, p7, p7, p19] rfl
private def p123083 := certify 123083 2 [p2, p19, p41, p79] rfl
private def p123731 := certify 123731 2 [p2, p5, p12373] rfl
private def p126241 := certify 126241 7 [p2, p2, p2, p2, p2, p3, p5, p263] rfl
private def p127669 := certify 127669 2 [p2, p2, p3, p10639] rfl
private def p148537 := certify 148537 10 [p2, p2, p2, p3, p3, p2063] rfl
private def p153059 := certify 153059 2 [p2, p103, p743] rfl
private def p158359 := certify 158359 11 [p2, p3, p26393] rfl
private def p170441 := certify 170441 3 [p2, p2, p2, p5, p4261] rfl
private def p178691 := certify 178691 2 [p2, p5, p107, p167] rfl
private def p179033 := certify 179033 3 [p2, p2, p2, p7, p23, p139] rfl
private def p211571 := certify 211571 2 [p2, p5, p21157] rfl
private def p216617 := certify 216617 3 [p2, p2, p2, p27077] rfl
private def p219977 := certify 219977 3 [p2, p2, p2, p31, p887] rfl
private def p242069 := certify 242069 2 [p2, p2, p73, p829] rfl
private def p246167 := certify 246167 5 [p2, p123083] rfl
private def p247463 := certify 247463 5 [p2, p123731] rfl
private def p251443 := certify 251443 2 [p2, p3, p3, p61, p229] rfl
private def p275047 := certify 275047 3 [p2, p3, p45841] rfl
private def p318691 := certify 318691 3 [p2, p3, p3, p5, p3541] rfl
private def p347951 := certify 347951 7 [p2, p5, p5, p6959] rfl
private def p373183 := certify 373183 3 [p2, p3, p37, p41, p41] rfl
private def p428851 := certify 428851 11 [p2, p3, p3, p5, p5, p953] rfl
private def p449699 := certify 449699 2 [p2, p37, p59, p103] rfl
private def p468869 := certify 468869 2 [p2, p2, p251, p467] rfl
private def p472457 := certify 472457 3 [p2, p2, p2, p73, p809] rfl
private def p478243 := certify 478243 2 [p2, p3, p3, p163, p163] rfl
private def p549169 := certify 549169 7 [p2, p2, p2, p2, p3, p17, p673] rfl
private def p564983 := certify 564983 5 [p2, p11, p61, p421] rfl
private def p666403 := certify 666403 2 [p2, p3, p11, p23, p439] rfl
private def p788393 := certify 788393 3 [p2, p2, p2, p11, p17, p17, p31] rfl
private def p887267 := certify 887267 2 [p2, p47, p9439] rfl
private def p906751 := certify 906751 3 [p2, p3, p3, p5, p5, p5, p13, p31] rfl
private def p1057631 := certify 1057631 7 [p2, p5, p7, p29, p521] rfl
private def p1072147 := certify 1072147 2 [p2, p3, p178691] rfl
private def p1201327 := certify 1201327 7 [p2, p3, p7, p28603] rfl
private def p1224473 := certify 1224473 3 [p2, p2, p2, p153059] rfl
private def p1341089 := certify 1341089 3 [p2, p2, p2, p2, p2, p7, p5987] rfl
private def p1439329 := certify 1439329 7 [p2, p2, p2, p2, p2, p3, p11, p29, p47] rfl
private def p1887199 := certify 1887199 3 [p2, p3, p151, p2083] rfl
private def p1912147 := certify 1912147 2 [p2, p3, p318691] rfl
private def p2066929 := certify 2066929 11 [p2, p2, p2, p2, p3, p17, p17, p149] rfl
private def p2148397 := certify 2148397 2 [p2, p2, p3, p179033] rfl
private def p2308939 := certify 2308939 2 [p2, p3, p347, p1109] rfl
private def p2714807 := certify 2714807 5 [p2, p29, p46807] rfl
private def p2900903 := certify 2900903 5 [p2, p53, p27367] rfl
private def p3105979 := certify 3105979 2 [p2, p3, p617, p839] rfl
private def p3174251 := certify 3174251 6 [p2, p5, p5, p5, p12697] rfl
private def p3530729 := certify 3530729 3 [p2, p2, p2, p109, p4049] rfl
private def p3998419 := certify 3998419 2 [p2, p3, p666403] rfl
private def p3999733 := certify 3999733 17 [p2, p2, p3, p11, p157, p193] rfl
private def p4135721 := certify 4135721 6 [p2, p2, p2, p5, p103393] rfl
private def p5440507 := certify 5440507 2 [p2, p3, p906751] rfl
private def p5635519 := certify 5635519 3 [p2, p3, p7, p109, p1231] rfl
private def p5876443 := certify 5876443 2 [p2, p3, p3, p3, p11, p13, p761] rfl
private def p6430453 := certify 6430453 6 [p2, p2, p3, p7, p37, p2069] rfl
private def p7258001 := certify 7258001 6 [p2, p2, p2, p2, p5, p5, p5, p19, p191] rfl
private def p11250913 := certify 11250913 5 [p2, p2, p2, p2, p2, p3, p163, p719] rfl
private def p14693677 := certify 14693677 2 [p2, p2, p3, p1224473] rfl
private def p16362337 := certify 16362337 5 [p2, p2, p2, p2, p2, p3, p170441] rfl
private def p19121471 := certify 19121471 13 [p2, p5, p1912147] rfl
private def p20295551 := certify 20295551 19 [p2, p5, p5, p11, p36901] rfl
private def p25394009 := certify 25394009 3 [p2, p2, p2, p3174251] rfl
private def p27866269 := certify 27866269 2 [p2, p2, p3, p3, p3, p3, p3, p28669] rfl
private def p28504621 := certify 28504621 10 [p2, p2, p3, p3, p5, p158359] rfl
private def p30409669 := certify 30409669 22 [p2, p2, p3, p3, p3, p3, p17, p5521] rfl
private def p32155919 := certify 32155919 11 [p2, p179, p89821] rfl
private def p33704617 := certify 33704617 10 [p2, p2, p2, p3, p11, p127669] rfl
private def p35941459 := certify 35941459 2 [p2, p3, p7, p113, p7573] rfl
private def p38563271 := certify 38563271 13 [p2, p5, p463, p8329] rfl
private def p50906507 := certify 50906507 2 [p2, p7, p277, p13127] rfl
private def p64662137 := certify 64662137 3 [p2, p2, p2, p7, p11, p104971] rfl
private def p67312963 := certify 67312963 3 [p2, p3, p3, p17, p219977] rfl
private def p88599629 := certify 88599629 2 [p2, p2, p13, p163, p10453] rfl
private def p90060349 := certify 90060349 2 [p2, p2, p3, p7, p1072147] rfl
private def p105716777 := certify 105716777 3 [p2, p2, p2, p11, p1201327] rfl
private def p135386971 := certify 135386971 2 [p2, p3, p5, p19, p23, p23, p449] rfl
private def p203152073 := certify 203152073 3 [p2, p2, p2, p25394009] rfl
private def p234012677 := certify 234012677 2 [p2, p2, p31, p1887199] rfl
private def p256940213 := certify 256940213 2 [p2, p2, p137, p468869] rfl
private def p269301803 := certify 269301803 7 [p2, p7, p11, p23, p76031] rfl
private def p359414591 := certify 359414591 7 [p2, p5, p35941459] rfl
private def p385871029 := certify 385871029 2 [p2, p2, p3, p32155919] rfl
private def p454218977 := certify 454218977 3 [p2, p2, p2, p2, p2, p43, p89, p3709] rfl
private def p477806033 := certify 477806033 3 [p2, p2, p2, p2, p11, p2714807] rfl
private def p813321721 := certify 813321721 23 [p2, p2, p2, p3, p3, p5, p97, p23291] rfl
private def p816098771 := certify 816098771 2 [p2, p5, p17, p53, p53, p1709] rfl
private def p824659079 := certify 824659079 17 [p2, p523, p788393] rfl
private def p955612067 := certify 955612067 2 [p2, p477806033] rfl
private def p1313329253 := certify 1313329253 2 [p2, p2, p83, p1439, p2749] rfl
private def p1580392141 := certify 1580392141 2 [p2, p2, p3, p5, p107, p246167] rfl
private def p3472444621 := certify 3472444621 6 [p2, p2, p3, p3, p3, p5, p6430453] rfl
private def p3524381893 := certify 3524381893 2 [p2, p2, p3, p3, p73, p1341089] rfl
private def p4384569961 := certify 4384569961 22
    [p2, p2, p2, p3, p3, p3, p5, p17, p19, p12569] rfl
private def p4597788659 := certify 4597788659 2 [p2, p149, p1511, p10211] rfl
private def p4721839501 := certify 4721839501 10 [p2, p2, p3, p5, p5, p5, p7, p449699] rfl
private def p5113399597 := certify 5113399597 2 [p2, p2, p3, p29, p14693677] rfl
private def p6698637167 := certify 6698637167 5 [p2, p13, p179, p1439329] rfl
private def p6828426767 := certify 6828426767 5 [p2, p7, p83, p5876443] rfl
private def p7644896537 := certify 7644896537 3 [p2, p2, p2, p955612067] rfl
private def p7878376813 := certify 7878376813 6 [p2, p2, p3, p41, p223, p71807] rfl
private def p8678699261 := certify 8678699261 13 [p2, p2, p5, p7, p11, p5635519] rfl
private def p11202097747 := certify 11202097747 2 [p2, p3, p7, p14779, p18047] rfl
private def p16519756837 := certify 16519756837 2 [p2, p2, p3, p11, p11, p47, p242069] rfl
private def p25022030513 := certify 25022030513 3 [p2, p2, p2, p2, p139, p11250913] rfl
private def p26307419767 := certify 26307419767 5 [p2, p3, p4384569961] rfl
private def p28645908199 := certify 28645908199 3 [p2, p3, p157, p30409669] rfl
private def p30223703077 := certify 30223703077 2 [p2, p2, p3, p7, p839, p428851] rfl
private def p71351740781 := certify 71351740781 2 [p2, p2, p5, p53, p67312963] rfl
private def p108854998429 := certify 108854998429 6 [p2, p2, p3, p11, p824659079] rfl
private def p114583632797 := certify 114583632797 2 [p2, p2, p28645908199] rfl
private def p149024575979 := certify 149024575979 2 [p2, p29, p29, p88599629] rfl
private def p157844518603 := certify 157844518603 2 [p2, p3, p26307419767] rfl
private def p239058450193 := certify 239058450193 5 [p2, p2, p2, p2, p3, p17, p277, p1057631] rfl
private def p338715549901 := certify 338715549901 2
    [p2, p2, p3, p3, p5, p5, p7, p13, p4135721] rfl
private def p367267422971 := certify 367267422971 2 [p2, p5, p7, p7, p13997, p53549] rfl
private def p372834917003 := certify 372834917003 2 [p2, p17, p17, p727, p887267] rfl
private def p522864482003 := certify 522864482003 2 [p2, p1931, p135386971] rfl
private def p1271552495903 := certify 1271552495903 5 [p2, p13, p107, p1847, p247463] rfl
private def p5976180071857 := certify 5976180071857 11
    [p2, p2, p2, p2, p3, p3, p75571, p549169] rfl
private def p10528952000143 := certify 10528952000143 3 [p2, p3, p564983, p3105979] rfl
private def p11176431943031 := certify 11176431943031 11 [p2, p5, p23, p37, p1313329253] rfl
private def p14326536110339 := certify 14326536110339 2 [p2, p937, p7644896537] rfl
private def p33315462170413 := certify 33315462170413 2 [p2, p2, p3, p67, p1487, p27866269] rfl
private def p50437315008001 := certify 50437315008001 14
    [p2, p2, p2, p2, p2, p2, p2, p2, p2, p3, p3, p3, p5, p5, p5, p137, p257, p829] rfl
private def p107297694704881 := certify 107297694704881 13
    [p2, p2, p2, p2, p3, p3, p5, p149024575979] rfl
private def p127057171024943 := certify 127057171024943 5 [p2, p211, p8933, p33704617] rfl
private def p161088324525901 := certify 161088324525901 2
    [p2, p2, p3, p3, p3, p5, p5, p37, p3413, p472457] rfl
private def p630466446186221 := certify 630466446186221 2 [p2, p2, p5, p7, p149, p30223703077] rfl
private def p725536748487839 := certify 725536748487839 7 [p2, p7, p139, p372834917003] rfl
private def p2257225533394969 := certify 2257225533394969 23
    [p2, p2, p2, p3, p10837, p8678699261] rfl
private def p8706441778164029 := certify 8706441778164029 2
    [p2, p2, p433, p4483, p7549, p148537] rfl
private def p60945089388091151 := certify 60945089388091151 11
    [p2, p5, p5, p11, p1553, p71351740781] rfl
private def p60945090702653683 := certify 60945090702653683 2
    [p2, p3, p3, p3, p7, p439, p367267422971] rfl
private def p182835253840146319 := certify 182835253840146319 3
    [p2, p3, p3, p709, p14326536110339] rfl
private def p731340993347590541 := certify 731340993347590541 3
    [p2, p2, p5, p227, p161088324525901] rfl
private def p731340998103636409 := certify 731340998103636409 7
    [p2, p2, p2, p3, p41, p3109, p239058450193] rfl
private def p731341000624176517 := certify 731341000624176517 5
    [p2, p2, p3, p7, p19, p41, p11176431943031] rfl
private def p731341000685255353 := certify 731341000685255353 5
    [p2, p2, p2, p3, p7, p7, p29, p197, p108854998429] rfl
private def p731341000766693857 := certify 731341000766693857 5
    [p2, p2, p2, p2, p2, p3, p7, p11, p53, p113, p16519756837] rfl
private def p731341005278424493 := certify 731341005278424493 2
    [p2, p2, p3, p7, p347951, p25022030513] rfl
private def p731341005929932781 := certify 731341005929932781 2
    [p2, p2, p5, p23, p151, p10528952000143] rfl
private def p731341007758245361 := certify 731341007758245361 31
    [p2, p2, p2, p2, p3, p5, p7, p37, p521, p1181, p19121471] rfl
private def p731341008043279901 := certify 731341008043279901 2
    [p2, p2, p5, p5, p7, p6619, p157844518603] rfl
private def p731341008267236161 := certify 731341008267236161 13
    [p2, p2, p2, p2, p2, p2, p3, p5, p31, p47, p522864482003] rfl
private def p731341010604539609 := certify 731341010604539609 6
    [p2, p2, p2, p7, p13, p19, p157, p937, p359414591] rfl
private def p731341010930294777 := certify 731341010930294777 3
    [p2, p2, p2, p11, p17, p59467, p73583, p111721] rfl
private def p731341012351414957 := certify 731341012351414957 2
    [p2, p2, p3, p11213, p51413, p105716777] rfl
private def p731341012473572233 := certify 731341012473572233 5
    [p2, p2, p2, p3, p5099, p5976180071857] rfl
private def p731341014831235729 := certify 731341014831235729 11
    [p2, p2, p2, p2, p3, p3, p503, p37493, p269301803] rfl
private def p731341015360585277 := certify 731341015360585277 2 [p2, p2, p182835253840146319] rfl
private def p731341015645620769 := certify 731341015645620769 19
    [p2, p2, p2, p2, p2, p3, p283, p5701, p4721839501] rfl
private def p731341017066742133 := certify 731341017066742133 2
    [p2, p2, p8191, p57847, p385871029] rfl
private def p731341018125442061 := certify 731341018125442061 2
    [p2, p2, p5, p7, p26171, p49921, p3998419] rfl
private def p731341020645982861 := certify 731341020645982861 6
    [p2, p2, p3, p5, p283, p478243, p90060349] rfl
private def p731341021822788449 := certify 731341021822788449 3
    [p2, p2, p2, p2, p2, p2900903, p7878376813] rfl
private def p731341021985664529 := certify 731341021985664529 7
    [p2, p2, p2, p2, p3, p1093, p2081, p6698637167] rfl
private def p731341025564906177 := certify 731341025564906177 3
    [p2, p2, p2, p2, p2, p2, p7, p7, p7, p33315462170413] rfl
private def p731341031538476141 := certify 731341031538476141 2
    [p2, p2, p5, p37, p101, p1433, p6828426767] rfl
private def p731341035239874889 := certify 731341035239874889 13
    [p2, p2, p2, p3, p37, p37, p37, p36767, p16362337] rfl
private def p731341036355601013 := certify 731341036355601013 2
    [p2, p2, p3, p11, p48353, p114583632797] rfl
private def p731341042475741713 := certify 731341042475741713 10
    [p2, p2, p2, p2, p3, p3, p7, p725536748487839] rfl
private def p731341043571108613 := certify 731341043571108613 2
    [p2, p2, p3, p4919, p27277, p454218977] rfl
private def p731341047333585869 := certify 731341047333585869 2
    [p2, p2, p53, p2713, p1271552495903] rfl
private def p731341048347514573 := certify 731341048347514573 2
    [p2, p2, p3, p11, p29, p37, p1487, p3472444621] rfl
private def p731341053184999001 := certify 731341053184999001 3
    [p2, p2, p2, p5, p5, p5, p211, p68087, p50906507] rfl
private def p731341055501943881 := certify 731341055501943881 3
    [p2, p2, p2, p5, p7, p17, p89, p283, p461, p1123, p11783] rfl
private def p731341055522303341 := certify 731341055522303341 6
    [p2, p2, p3, p5, p19, p487, p509, p733, p3530729] rfl
private def p731341057028914481 := certify 731341057028914481 6
    [p2, p2, p2, p2, p5, p17, p71, p373183, p20295551] rfl
private def p731341062697092209 := certify 731341062697092209 3
    [p2, p2, p2, p2, p31, p7258001, p203152073] rfl
private def p731341066724243161 := certify 731341066724243161 22
    [p2, p2, p2, p3, p5, p19, p947, p338715549901] rfl
private def p731341067616014501 := certify 731341067616014501 3
    [p2, p2, p5, p5, p5, p29, p50437315008001] rfl
private def p731341070462306329 := certify 731341070462306329 19
    [p2, p2, p2, p3, p463, p2308939, p28504621] rfl
private def p731341072657093813 := certify 731341072657093813 2
    [p2, p2, p3, p60945089388091151] rfl
private def p731341072819969957 := certify 731341072819969957 2
    [p2, p2, p3, p3, p3, p3, p2257225533394969] rfl
private def p731341074933319649 := certify 731341074933319649 3
    [p2, p2, p2, p2, p2, p7, p17, p659, p4507, p64662137] rfl
private def p731341075014757577 := certify 731341075014757577 3
    [p2, p2, p2, p19, p151, p9041, p3524381893] rfl
private def p731341076419571909 := certify 731341076419571909 2
    [p2, p2, p1439, p127057171024943] rfl
private def p731341077576016361 := certify 731341077576016361 3
    [p2, p2, p2, p5, p29, p630466446186221] rfl
private def p731341078756875133 := certify 731341078756875133 2
    [p2, p2, p3, p7, p13, p29, p29, p41, p83, p234012677] rfl
private def p731341079811523121 := certify 731341079811523121 3
    [p2, p2, p2, p2, p5, p29, p163, p607, p1483, p2148397] rfl
private def p731341080157634893 := certify 731341080157634893 5
    [p2, p2, p3, p3, p3, p3, p11, p251443, p816098771] rfl
private def p731341085035838533 := certify 731341085035838533 5
    [p2, p2, p3, p38563271, p1580392141] rfl
private def p731341087108468897 := certify 731341087108468897 5
    [p2, p2, p2, p2, p2, p3, p71, p107297694704881] rfl
private def p731341087536019069 := certify 731341087536019069 2
    [p2, p2, p3, p3, p3, p17, p271, p353, p19681, p211571] rfl
private def p731341088431844197 := certify 731341088431844197 2
    [p2, p2, p3, p60945090702653683] rfl
private def p731341092007031941 := certify 731341092007031941 2
    [p2, p2, p3, p3, p5, p7, p126241, p4597788659] rfl
private def p731341094486852749 := certify 731341094486852749 2
    [p2, p2, p3, p5440507, p11202097747] rfl
private def p731341097251707353 := certify 731341097251707353 3
    [p2, p2, p2, p37, p67, p45341, p813321721] rfl
private def p731341102089191941 := certify 731341102089191941 10
    [p2, p2, p3, p3, p5, p73, p216617, p256940213] rfl
private def p731341104202540961 := certify 731341104202540961 3
    [p2, p2, p2, p2, p2, p5, p89, p1523, p8431, p3999733] rfl
private def p731341109365778437 := certify 731341109365778437 2
    [p2, p2, p3, p7, p8706441778164029] rfl
private def p731341113857150681 := certify 731341113857150681 3
    [p2, p2, p2, p5, p13, p275047, p5113399597] rfl
private def p731341114162543901 := certify 731341114162543901 3
    [p2, p2, p5, p5, p179, p1913, p10333, p2066929] rfl

private def backProof : List Prime :=
  [p731341088431844197, p731341078756875133, p731341076419571909, p731341066724243161,
   p731341057028914481, p731341047333585869, p731341042475741713, p731341035239874889,
   p731341025564906177, p731341020645982861, p731341010930294777, p731341018125442061,
   p731341015645620769, p731341005929932781, p731341008267236161, p731341010604539609,
   p731341015360585277, p731341008043279901]
private def trunkProof : List Prime :=
  [p731341008043279901, p731341000766693857, p731341000685255353, p731341000624176517,
   p731340993347590541, p731340998103636409, p731341007758245361, p731341005278424493,
   p731341012473572233, p731341014831235729, p731341012351414957, p731341021985664529,
   p731341017066742133, p731341021822788449, p731341031538476141, p731341036355601013,
   p731341043571108613, p731341048347514573, p731341053184999001, p731341055522303341,
   p731341055501943881, p731341062697092209, p731341067616014501, p731341074933319649]
private def leftProof : List Prime :=
  [p731341075014757577, p731341072657093813, p731341077576016361, p731341072819969957,
   p731341070462306329, p731341080157634893, p731341085035838533, p731341087536019069,
   p731341097251707353, p731341102089191941, p731341109365778437, p731341114162543901]
private def rightProof : List Prime :=
  [p731341079811523121, p731341087108468897, p731341092007031941, p731341094486852749,
   p731341104202540961, p731341113857150681]

/-! ## The two continuations from F -/

theorem from_P : Walk.Checked 40 855000001 855184848 P 17 back F :=
  Walk.of_check 40 855000001 855184848 P F back backProof rfl

theorem to_G : Walk.Checked 40 855000001 855184848 F 23 trunk G :=
  Walk.of_check 40 855000001 855184848 F G trunk trunkProof rfl

theorem to_U : Walk.Checked 40 855000001 855184848 F 35 viaU U :=
  Walk.of_check 40 855000001 855184848 F U viaU (trunkProof ++ leftProof) rfl

theorem to_V : Walk.Checked 40 855000001 855184848 F 29 viaV V :=
  Walk.of_check 40 855000001 855184848 F V viaV (trunkProof ++ rightProof) rfl

theorem to_H : Walk.Checked 40 855000001 855184848 F 28 viaH H :=
  Walk.of_check 40 855000001 855184848 F H viaH (trunkProof ++ rightProof.dropLast) rfl

theorem viaU_unique : viaU.Nodup := by decide +kernel

theorem viaV_unique : viaV.Nodup := by decide +kernel

theorem back_out : ∀ z ∈ back, ¬ Inside z := by decide +kernel

theorem viaU_out : ∀ z ∈ viaU, ¬ Inside z := by decide +kernel

theorem viaV_out : ∀ z ∈ viaV, ¬ Inside z := by decide +kernel

theorem viaH_out : ∀ z ∈ viaH, ¬ Inside z := by decide +kernel

variable {p q : Point} {n i : Nat} {xs ys : List Point} {R : Bound} {m : Int}

/-- A checked extension whose landings all avoid the four stays in the
    exterior graph, even if the starting walk visited some sites twice. -/
theorem extend (start : ReachedOutside p)
    (route : Walk.Checked 40 inner 855184848 p n xs q)
    (clear : ∀ z ∈ xs, ¬ Inside z) : ReachedOutside q := by
  induction route with
  | stop => exact start
  | @jump u v z _ tail e _ ih =>
    have ok : Ring Outside inner wide v :=
      ⟨⟨e.2.1.1,clear _ List.mem_cons_self⟩,e.2.1.2.1,Int.le_trans e.2.1.2.2 (by decide)⟩
    obtain ⟨site,x,hx,path⟩ := start
    exact ih ⟨ok,x,hx,path.step ⟨site,ok,e.2.2⟩⟩
      (fun w hw => clear _ (List.mem_cons_of_mem _ hw))

theorem reach_F (start : ReachedOutside P) : ReachedOutside F := extend start from_P back_out

theorem reach_U_from_F (start : ReachedOutside F) : ReachedOutside U :=
  extend start to_U viaU_out

theorem reach_V_from_F (start : ReachedOutside F) : ReachedOutside V :=
  extend start to_V viaV_out

theorem reach_U (start : ReachedOutside P) : ReachedOutside U :=
  reach_U_from_F (reach_F start)

theorem reach_V (start : ReachedOutside P) : ReachedOutside V :=
  reach_V_from_F (reach_F start)

theorem witness_U (start : ReachedOutside P) : Witness (normSq U) := ⟨U,reach_U start,rfl⟩

theorem witness_V (start : ReachedOutside P) : Witness (normSq V) := ⟨V,reach_V start,rfl⟩

/-- Every genuine route to T already supplies the starting point for
    these alternatives. In particular N(P) cannot be an exterior bound. -/
theorem minimum_U (bound : CutUpper m) (hit : Reached T) : normSq U ≤ m :=
  exterior_upper bound U (reach_U (reach_P hit))

theorem above_P (hit : Reached T) : ¬ CutUpper (normSq P) :=
  fun bound => (by decide : ¬ normSq U ≤ normSq P) (minimum_U bound hit)

/-- The closed outer collar admits equality at either alternative. -/
theorem at_U (hit : Reached T) : Without (sum (normSq U) 40) :=
  at_equality (witness_U (reach_P hit))

theorem at_V (hit : Reached T) : Without (sum (normSq V) 40) :=
  at_equality (witness_V (reach_P hit))

private theorem real_site (h : Ring (Oct GPrime) inner 855184848 p) :
    Site (ratio 855184848 1) p := by
  refine ⟨⟨h.1.1,h.2.1,?_⟩,h.1.2⟩
  apply (inside_ratio (by decide) (by decide)).mpr
  simpa using h.2.2

private theorem end_of (walk : Walk.Checked 40 inner 855184848 p n xs q)
    (start : Start p) (finish : SqrtSumLE (855184848^2) (normSq q) 40) :
    Ends (ratio 855184848 1) q := by
  refine ⟨⟨real_site walk.last,p,real_site walk.first,start,
    walk.reach.mono fun _ _ e => ⟨real_site e.1,real_site e.2.1,e.2.2⟩⟩,?_⟩
  unfold Finish
  rw [ratio_sum (by decide) (by decide) (normSq_nonneg _) (by decide)]
  simpa using finish

/-- Splice at F. No scan result is needed to exhibit three distinct
    finishes at the same integer width. This makes no claim that these
    are all the possible finishes. -/
theorem three_finishes (toF : Walk.Checked 40 855000001 855184848 p i xs F)
    (toT : Walk.Checked 40 855000001 855184848 p n ys T) (start : Start p) :
    Ends (ratio 855184848 1) T ∧ Ends (ratio 855184848 1) U ∧ Ends (ratio 855184848 1) V :=
  ⟨end_of toT start (by decide),end_of (toF.append to_U) start (by decide),
    end_of (toF.append to_V) start (by decide)⟩

/-! ## What an upper bound needs to say

We can use either of two experiments. Remove P—A and bound the sites
still reachable. Or leave the graph intact and leave three sites out
of the maximum. Both can imply the following statement about genuine
walks. The first implication uses the unique way into the four.
-/

/-- In the original graph of primes, only T can lie beyond U among
    all sites reached from the inner collar in the wide annulus. -/
def UpperU : Prop := ∀ z, Reached z → z = T ∨ normSq z ≤ normSq U

theorem of_cut (bound : CutUpper (normSq U)) : UpperU := by
  intro z hit
  rcases inside_or_bounded bound hit with (rfl | rfl | rfl | rfl) | le
  · decide
  · decide
  · decide
  · exact .inl rfl
  · exact .inr le

theorem upper_T (bound : UpperU) (hit : Reached q) : normSq q ≤ normSq T := by
  rcases bound _ hit with rfl | h
  · exact Int.le_refl _
  · exact Int.le_trans h (by decide)

/-- There is room between T and the edge of the scan. Induct along
    any genuine walk from the inner collar. Its next step stays in the
    scan, even if the proposed crossing radius lies beyond the scan. -/
theorem reachable_fold (bound : UpperU) (first : Vertex inner R p) (start : Start p)
    (path : Reach (Edge (Vertex inner R) 40) p q) : Reached (fold q) := by
  have lifts := fun z => (gprime_fold z).mpr
  induction path with
  | refl =>
    have low : normSq p ≤ wide^2 := by
      apply Int.le_of_not_gt
      intro high
      have bad : SqrtSumLE (wide^2) (inner^2) 40 :=
        SqrtSumLE.mono start (sq_nonneg _) (by decide) (Int.le_of_lt high)
          (Int.le_refl _) (Int.le_refl _)
      exact (by decide : ¬ SqrtSumLE (wide^2) (inner^2) 40) bad
    have base : Ring GPrime inner wide p := ⟨first.1,first.2.1,low⟩
    have ok := fold_ring lifts base
    exact ⟨ok,fold p,⟨ok,by rw [normSq_fold]; exact start⟩,.refl⟩
  | @step u v _ e ih =>
    have small := upper_T bound ih
    rw [normSq_fold] at small
    have safe : ¬ SqrtSumLE (wide^2) (normSq u) 40 := by
      intro h
      apply (by decide : ¬ SqrtSumLE (wide^2) (normSq T) 40)
      exact h.mono (normSq_nonneg _) (by decide) (Int.le_refl _) small (Int.le_refl _)
    have a : Ring GPrime inner wide u :=
      ⟨e.1.1,e.1.2.1,Int.le_trans small (by decide)⟩
    have b : Ring GPrime inner wide v :=
      ⟨e.2.1.1,e.2.1.2.1,Int.le_of_lt (landing_before_outer safe e.2.2.2)⟩
    obtain ⟨_,x,hx,walk⟩ := ih
    exact ⟨fold_ring lifts b,x,hx,walk.trans (fold_step lifts ⟨a,b,e.2.2⟩)⟩

theorem reached_of_site (bound : UpperU) (hit : Arrives R q) : Reached q := by
  obtain ⟨last,x,first,start,path⟩ := hit
  have real := reachable_fold bound first.1 start
    (path.mono fun _ _ e => ⟨e.1.1,e.2.1.1,e.2.2⟩)
  have fixed : fold q = q := by
    obtain ⟨a,b⟩ := last.2
    rw [fold_formula]
    apply Prod.ext <;> dsimp <;> omega
  rwa [fixed] at real

private theorem shorter (finish : Finish R q) (le : normSq q ≤ m) : Le R (sum m 40) := by
  have h := sum_mono (normSq_nonneg q) (by decide : (0:Int) ≤ 40) le (Int.le_refl 40)
  exact fun a b hb hi => finish a b hb (h a b hb hi)

theorem original_upper (bound : UpperU) (hit : Across 40 inner R) :
    Le R (sum (normSq T) 40) := by
  obtain ⟨x,y,⟨first,start⟩,⟨_,finish⟩,path⟩ := hit
  have le := upper_T bound (reachable_fold bound first start path)
  rw [normSq_fold] at le
  exact shorter (q := y) finish le

theorem deleted_upper (bound : UpperU) (hit : Without R) : Le R (sum (normSq U) 40) := by
  obtain ⟨x,y,⟨first,start⟩,⟨last,finish⟩,route⟩ := hit
  have arrived : Arrives R y := ⟨last,x,first,start,route.mono fun _ _ e => e.1⟩
  apply shorter finish
  apply (bound y (reached_of_site bound arrived)).resolve_left
  intro eq
  have inside : Inside y := by rw [eq]; decide
  have input := forced_entry (by decide : (40:Int) ≤ 49)
    (fun _ _ e => ⟨e.1.1.1.1,e.1.2.1.1.1,e.1.2.2⟩) (not_in_inner start) route inside
  exact input.2 (.inl ⟨rfl,rfl⟩)

/-! ## The half-open interval

A crossing through P already places the inner collar strictly inside
the chosen outer circle. If that circle is too small even to contain
P, deleting the jump has no effect.
-/

private theorem fold_site (h : Vertex inner R q) : Site R (fold q) := by
  refine ⟨⟨(gprime_fold _).mpr h.1,?_⟩,fold_octant q⟩
  rw [normSq_fold]
  exact h.2

private theorem outside_P (absent : ¬ Site R P) (hit : Across 40 inner R) : Without R := by
  obtain ⟨x,y,⟨first,start⟩,⟨last,finish⟩,path⟩ := hit
  refine ⟨fold x,fold y,⟨fold_site first,?_⟩,⟨fold_site last,?_⟩,path.map fold ?_⟩
  · unfold Start
    rw [normSq_fold]
    exact start
  · unfold Finish
    rw [normSq_fold]
    exact finish
  intro u v e
  by_cases eq : fold u = fold v
  · rw [eq]
    exact .refl
  have a := fold_site e.1
  have b := fold_site e.2.1
  refine Reach.single ⟨⟨a,b,eq,Int.le_trans (fold_nonexpansive u v) e.2.2.2⟩,?_⟩
  rintro (⟨left,_⟩ | ⟨_,right⟩)
  · exact absent (left ▸ a)
  · exact absent (right ▸ b)

private theorem outer_allows_inner (site : Site R P) : Le (sum (inner^2) 40) R := by
  have upper : sum (inner^2) 40 855000008 1 :=
    (sum_iff (by decide) (by decide) (by decide)).mpr (by decide)
  intro a b hb hi
  have rootP := site.1.2.2 a b hb hi
  have small : 855000008*b ≤ a := by
    apply Int.le_of_not_gt
    intro h
    have neg := sq_strict rootP.1 h
    have lower := Int.mul_le_mul_of_nonneg_left
      (by decide : 855000008^2 ≤ normSq P) (sq_nonneg b)
    rw [show (855000008*b)^2 = b^2*855000008^2 by grind] at neg
    exact Int.not_le.mpr neg (Int.le_trans lower rootP.2)
  exact sum_upward _ _ _ _ _ _ (by decide) hb upper (by simpa using small)

/-- No assumption on a scan is needed for this direction. If a crossing
    exists and U reaches the collar, there is a crossing avoiding P—A. -/
theorem alternative (hit : Reached T) (up : Upward R) (span : Across 40 inner R)
    (le : Le R (sum (normSq U) 40)) : Without R := by
  by_cases site : Site R P
  · exact without_of_witness (witness_U (reach_P hit)) up (outer_allows_inner site) le
  · exact outside_P site span

theorem restore (hit : Without R) : Across 40 inner R := by
  obtain ⟨x,y,⟨first,start⟩,⟨last,finish⟩,path⟩ := hit
  exact ⟨x,y,⟨first.1,start⟩,⟨last.1,finish⟩,
    path.mono fun _ _ e => ⟨e.1.1.1,e.1.2.1.1,e.1.2.2⟩⟩

private theorem past_gap (up : Upward R) (far : Past (normSq U) R) : Gap 40 inner R := by
  refine ⟨up,fun h => far ?_⟩
  have upper : sum (inner^2) (4*40) 855000014 1 :=
    (sum_iff (by decide) (by decide) (by decide)).mpr (by decide)
  have lower : Le (ratio 855000014 1) (sum (normSq U) 40) :=
    (ratio_sum (by decide) (by decide) (by decide) (by decide)).mpr (by decide)
  intro a b hb le
  have order := lower a b hb le
  exact h a b hb (sum_upward _ _ _ _ _ _ (by decide) hb upper
    (by simpa [ratio] using order))

/-- At any real outer radius, a crossing exists and P—A is indispensable
    exactly between the two cutoffs, with equality only at the top. -/
theorem interval (bound : UpperU) (hit : Reached T) (up : Upward R) :
    Across 40 inner R ∧ ¬ Without R ↔ Past (normSq U) R ∧ Le R (sum (normSq T) 40) := by
  constructor
  · rintro ⟨span,needed⟩
    exact ⟨fun le => needed (alternative hit up span le),original_upper bound span⟩
  · rintro ⟨far,le⟩
    exact ⟨from_norm (by decide) (past_gap up far) ⟨wide,T,hit,rfl⟩ le,
      fun avoid => far (deleted_upper bound avoid)⟩

theorem interval_U (bound : CutUpper (normSq U)) (hit : Reached T) (up : Upward R) :
    Across 40 inner R ∧ ¬ Without R ↔ Past (normSq U) R ∧ Le R (sum (normSq T) 40) :=
  interval (of_cut bound) hit up

/-! ## Which walks need the jump? -/

/-- An outer circle past the cutoff of m already contains T whenever
    the distance in radius from √m to T is at most one jump. -/
theorem contains_T (up : Upward R) (far : Past m R) (hm : 0 ≤ m)
    (close : SqrtSumLE (normSq T) m 40) : Le (root (normSq T)) R := by
  have fit := (root_sum (normSq_nonneg T) hm (by decide)).mpr close
  intro a b hb hi
  apply fit a b hb
  apply Classical.byContradiction
  intro bad
  apply far
  intro c d hd bound
  exact up a b c d hb hd hi (Int.le_of_not_gt fun gt =>
    bad (sum_upward _ _ c d a b hd hb bound (Int.le_of_lt gt)))

/-- Once T fits, the entire walk to any reachable site fits. Every
    prefix ends at a reachable site, so it too lies no farther than T. -/
theorem arrives (bound : UpperU) (fits : Le (root (normSq T)) R) (hit : Reached q) :
    Arrives R q := by
  obtain ⟨_,x,hx,path⟩ := hit
  have site {z : Point} (h : Ring (Oct GPrime) inner wide z)
      (walk : Reach (Edge (Ring (Oct GPrime) inner wide) 40) x z) : Site R z := by
    have le := upper_T (q := z) bound ⟨h,x,hx,walk⟩
    have small := (root_iff (normSq_nonneg T)).mpr le
    exact ⟨⟨h.1.1,h.2.1,fun a b hb hi => small a b hb (fits a b hb hi)⟩,h.1.2⟩
  induction path with
  | refl => exact ⟨site hx.1 .refl,x,site hx.1 .refl,hx.2,.refl⟩
  | step route e ih =>
    have b := site e.2.1 (route.step e)
    obtain ⟨a,p,first,start,walk⟩ := ih e.1
    exact ⟨b,p,first,start,walk.step ⟨a,b,e.2.2⟩⟩

theorem only_T_after_U (bound : UpperU) (far : Past (normSq U) R) (hit : Ends R q) :
    q = T :=
  (bound _ (reached_of_site bound hit.1)).resolve_right fun h => far (shorter hit.2 h)

theorem last_interval (bound : UpperU) (hit : Reached T)
    (up : Upward R) (far : Past (normSq U) R) :
    Ends R q ↔ q = T ∧ Le R (sum (normSq T) 40) := by
  constructor
  · intro h
    obtain rfl := only_T_after_U bound far h
    exact ⟨rfl,h.2⟩
  · rintro ⟨rfl,finish⟩
    exact ⟨arrives bound (contains_T up far (by decide) (by decide)) hit,finish⟩

/-- Let E contain the directed steps of a crossing in the canonical
    octant. Above U's cutoff the walk must include P → A and end at T. -/
theorem forced {E : Point → Point → Prop} (bound : UpperU) (far : Past (normSq U) R)
    (steps : ∀ u v, E u v → Edge (Site R) 40 u v)
    (first : Site R p) (start : Start p) (last : Site R q) (finish : Finish R q)
    (path : Reach E p q) : q = T ∧ E P A := by
  have h := only_T_after_U bound far ⟨⟨last,p,first,start,path.mono steps⟩,finish⟩
  have inside : Inside q := by rw [h]; decide
  exact ⟨h,forced_entry (by decide : (40:Int) ≤ 49) (fun u v e =>
    ⟨(steps u v e).1.1.1,(steps u v e).2.1.1.1,(steps u v e).2.2⟩)
    (not_in_inner start) path inside⟩

/-- Both cutoffs for disjoint collars, with or without P—A. -/
theorem cutoffs (bound : UpperU) (hit : Reached T) (valid : Gap 40 inner R) :
    (Across 40 inner R ↔ Le R (sum (normSq T) 40)) ∧
    (Without R ↔ Le R (sum (normSq U) 40)) := by
  have reachT := from_norm (by decide : (0:Int) ≤ 40) valid
    (m := normSq T) ⟨wide,T,hit,rfl⟩
  refine ⟨⟨original_upper bound,reachT⟩,deleted_upper bound,fun le => ?_⟩
  have small := sum_mono (normSq_nonneg U) (by decide : (0:Int) ≤ 40)
    (by decide : normSq U ≤ normSq T) (Int.le_refl 40)
  exact alternative hit valid.1 (reachT fun a b hb hi => le a b hb (small a b hb hi)) le

/-! ## The last integer and the first twelve decimal places -/

theorem brackets :
    Bracket U 855184848427444735786 ∧ Bracket V 855184848248890810952 := by
  constructor <;> unfold Bracket <;>
    rw [sum_iff (normSq_nonneg _) (by decide) (by decide),
      sum_iff (normSq_nonneg _) (by decide) (by decide)] <;> decide

theorem last_by_tests {w : Nat}
    (lo : SqrtSumLE ((inner+(w:Int))^2) (normSq q) 40)
    (hi : ¬ SqrtSumLE ((inner+(w:Int)+1)^2) (normSq q) 40) :
    lastWidth (normSq q) = w := by
  have hm := normSq_nonneg q
  have hw : 0 ≤ inner+(w:Int) := by unfold inner; omega
  have a := (lastWidth_exact hm hw).mp lo
  rw [Int.add_assoc] at hi
  have b : ¬ (w:Int)+1 ≤ lastWidth (normSq q) :=
    fun h => hi ((lastWidth_exact hm (by omega : 0 ≤ inner+((w:Int)+1))).mpr h)
  omega

theorem last_U : lastWidth (normSq U) = 184847 :=
  last_by_tests (w := 184847) (by decide) (by decide)

theorem last_V : lastWidth (normSq V) = 184847 :=
  last_by_tests (w := 184847) (by decide) (by decide)

theorem at_T (bound : UpperU) (hit : Reached T) :
    (Across 40 inner (sum (normSq T) 40) ∧ ¬ Without (sum (normSq T) 40)) ∧
      ∀ z, Ends (sum (normSq T) 40) z ↔ z = T := by
  have far : Past (normSq U) (sum (normSq T) 40) := by
    intro le
    have a : sum (normSq U) 40 8551848485 10 :=
      (sum_iff (by decide) (by decide) (by decide)).mpr (by decide)
    have b := le _ _ (by decide) a
    exact (by decide : ¬ Fits (normSq T) 40 8551848485 10)
      ((sum_iff (by decide) (by decide) (by decide)).mp b)
  have exactT : Le (sum (normSq T) 40) (sum (normSq T) 40) := fun _ _ _ h => h
  exact ⟨(interval bound hit (sum_upward _ _)).mpr ⟨far,exactT⟩,
    fun _ => (last_interval bound hit (sum_upward _ _) far).trans (and_iff_left exactT)⟩

/-- For every integer width the deletion leaves the answer unchanged,
    even if the collars overlap. -/
theorem same_answer (bound : UpperU) (hit : Reached T) (w : Nat) :
    Crosses GPrime 40 inner (inner+(w:Int)) ↔ Without (ratio (inner+(w:Int)) 1) := by
  have lo : 0 ≤ inner+(w:Int) := by unfold inner; omega
  rw [← integer_across (by decide) lo]
  have up : Upward (ratio (inner+(w:Int)) 1) := by
    intro a b c d hb hd h le
    unfold ratio at *
    apply Int.le_of_mul_le_mul_right _ hb
    have := Int.mul_le_mul_of_nonneg_right h (Int.le_of_lt hd)
    grind
  refine ⟨fun span => alternative hit up span ?_,restore⟩
  have h := (integer_finish (normSq_nonneg T) w).mp (original_upper bound span)
  rw [integer_finish (normSq_nonneg U),last_U]
  rwa [last_T] at h

theorem widths (bound : UpperU) (hit : Reached T) {w : Nat} (gap : 12 < w) :
    (Crosses GPrime 40 inner (inner+(w:Int)) ↔ w ≤ 184847) ∧
    (Without (ratio (inner+(w:Int)) 1) ↔ w ≤ 184847) := by
  have valid := integer_gap (K := 40) (r := inner) (W := inner+(w:Int))
    (by decide) (by decide) (by omega)
  have lo : 0 ≤ inner+(w:Int) := by unfold inner; omega
  obtain ⟨original,cut⟩ := cutoffs bound hit valid
  rw [← integer_across (by decide) lo,original,cut,
    integer_finish (normSq_nonneg T),integer_finish (normSq_nonneg U),last_T,last_U]
  omega

theorem widths_U (bound : CutUpper (normSq U)) (hit : Reached T) {w : Nat} (gap : 12 < w) :
    (Crosses GPrime 40 inner (inner+(w:Int)) ↔ w ≤ 184847) ∧
    (Without (ratio (inner+(w:Int)) 1) ↔ w ≤ 184847) :=
  widths (of_cut bound) hit gap

end TileOp.LastMetre
