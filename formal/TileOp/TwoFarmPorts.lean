import TileOp.TwoFarm
import TileOp.TwoFarmStrip
import TileOp.TwoFarmPrime

/-!
# Which five ports does the western farm reach?

At x = 3587840 the strip extends five units to either side.
We number lattice sites first by increasing y, then by x.
The first two ports reached by group 6 have numbers 4 and 5.
This statement uses the order of the whole face, including
the components that cannot be reached from E.
-/

namespace TileOp.TwoFarm.Ports
open Radial OctantCount Lucas
open Source34 (shell)
set_option Elab.async false
set_option maxRecDepth 4096

private def location (i : Nat) : Point :=
  (3587835 + (i%11 : Nat), 24022779 + (i/11 : Nat))

private theorem injective (i j : Nat) (h : location i = location j) : i = j := by
  simp only [location,Prod.mk.injEq] at h
  omega

private theorem box (p : Point) :
    shell.graph.strip left .right p ↔ ∃ i, i < 2937 ∧ location i = p := by
  change Grid.Strip 256 shell.C 14014 93839 .right p.1.toNat p.2.toNat ↔ _
  rw [margin]
  unfold Grid.Strip Grid.Halo Grid.WideBand Grid.Near
  constructor
  · intro h
    refine ⟨(p.2-24022779).toNat * 11 + (p.1-3587835).toNat,by omega,?_⟩
    apply Prod.ext <;> simp only [location] <;> omega
  · rintro ⟨i,lt,rfl⟩
    simp only [location]
    omega

/-! ## Indices in a spanning order inside each component -/

private def rows : Strip.Rows :=
  [[49, 73, 83],
   [153, 159, 211, 255, 301],
   [229, 239],
   [389, 397, 413, 449, 491, 527],
   [565, 577, 585, 605, 609, 617, 661, 665, 709, 679, 691, 743, 747, 785, 819, 829, 847, 865, 911, 931, 953, 955, 967],
   [1013, 1017, 1033],
   [1097, 1109],
   [1135, 1159, 1207, 1261, 1275],
   [1309],
   [1421, 1435, 1477, 1479, 1429, 1439, 1473, 1481, 1531, 1563],
   [1615, 1655, 1667, 1699, 1701, 1715, 1723, 1727, 1769, 1779, 1819, 1795, 1843],
   [1893],
   [1969, 2015, 2061, 2021, 2099, 2103, 2011, 2023],
   [2255],
   [2371, 2383, 2393, 2403, 2405, 2425],
   [2489, 2519],
   [2539, 2549, 2581]]

def ports := Strip.entries location rows

/-! ## Lucas witnesses and the 89 batches of strip tests -/

private def p2 := certifyBlock 2 1 [] (by decide +kernel)
private def p3 := certifyBlock 3 2 [p2] (by decide +kernel)
private def p5 := certifyBlock 5 2 [p2, p2] (by decide +kernel)
private def p7 := certifyBlock 7 3 [p2, p3] (by decide +kernel)
private def p11 := certifyBlock 11 2 [p2, p5] (by decide +kernel)
private def p13 := certifyBlock 13 2 [p2, p2, p3] (by decide +kernel)
private def p17 := certifyBlock 17 3 [p2, p2, p2, p2] (by decide +kernel)
private def p19 := certifyBlock 19 2 [p2, p3, p3] (by decide +kernel)
private def p23 := certifyBlock 23 5 [p2, p11] (by decide +kernel)
private def p29 := certifyBlock 29 2 [p2, p2, p7] (by decide +kernel)
private def p31 := certifyBlock 31 3 [p2, p3, p5] (by decide +kernel)
private def p37 := certifyBlock 37 2 [p2, p2, p3, p3] (by decide +kernel)
private def p41 := certifyBlock 41 6 [p2, p2, p2, p5] (by decide +kernel)
private def p43 := certifyBlock 43 3 [p2, p3, p7] (by decide +kernel)
private def p47 := certifyBlock 47 5 [p2, p23] (by decide +kernel)
private def p53 := certifyBlock 53 2 [p2, p2, p13] (by decide +kernel)
private def p59 := certifyBlock 59 2 [p2, p29] (by decide +kernel)
private def p61 := certifyBlock 61 2 [p2, p2, p3, p5] (by decide +kernel)
private def p67 := certifyBlock 67 2 [p2, p3, p11] (by decide +kernel)
private def p71 := certifyBlock 71 7 [p2, p5, p7] (by decide +kernel)
private def p73 := certifyBlock 73 5 [p2, p2, p2, p3, p3] (by decide +kernel)
private def p79 := certifyBlock 79 3 [p2, p3, p13] (by decide +kernel)
private def p83 := certifyBlock 83 2 [p2, p41] (by decide +kernel)
private def p89 := certifyBlock 89 3 [p2, p2, p2, p11] (by decide +kernel)
private def p97 := certifyBlock 97 5 [p2, p2, p2, p2, p2, p3] (by decide +kernel)
private def p101 := certifyBlock 101 2 [p2, p2, p5, p5] (by decide +kernel)
private def p103 := certifyBlock 103 5 [p2, p3, p17] (by decide +kernel)
private def p107 := certifyBlock 107 2 [p2, p53] (by decide +kernel)
private def p109 := certifyBlock 109 6 [p2, p2, p3, p3, p3] (by decide +kernel)
private def p113 := certifyBlock 113 3 [p2, p2, p2, p2, p7] (by decide +kernel)
private def p127 := certifyBlock 127 3 [p2, p3, p3, p7] (by decide +kernel)
private def p131 := certifyBlock 131 2 [p2, p5, p13] (by decide +kernel)
private def p137 := certifyBlock 137 3 [p2, p2, p2, p17] (by decide +kernel)
private def p139 := certifyBlock 139 2 [p2, p3, p23] (by decide +kernel)
private def p149 := certifyBlock 149 2 [p2, p2, p37] (by decide +kernel)
private def p151 := certifyBlock 151 6 [p2, p3, p5, p5] (by decide +kernel)
private def p157 := certifyBlock 157 5 [p2, p2, p3, p13] (by decide +kernel)
private def p163 := certifyBlock 163 2 [p2, p3, p3, p3, p3] (by decide +kernel)
private def p167 := certifyBlock 167 5 [p2, p83] (by decide +kernel)
private def p173 := certifyBlock 173 2 [p2, p2, p43] (by decide +kernel)
private def p179 := certifyBlock 179 2 [p2, p89] (by decide +kernel)
private def p181 := certifyBlock 181 2 [p2, p2, p3, p3, p5] (by decide +kernel)
private def p193 := certifyBlock 193 5 [p2, p2, p2, p2, p2, p2, p3] (by decide +kernel)
private def p199 := certifyBlock 199 3 [p2, p3, p3, p11] (by decide +kernel)
private def p211 := certifyBlock 211 2 [p2, p3, p5, p7] (by decide +kernel)
private def p223 := certifyBlock 223 3 [p2, p3, p37] (by decide +kernel)
private def p227 := certifyBlock 227 2 [p2, p113] (by decide +kernel)
private def p229 := certifyBlock 229 6 [p2, p2, p3, p19] (by decide +kernel)
private def p233 := certifyBlock 233 3 [p2, p2, p2, p29] (by decide +kernel)
private def p239 := certifyBlock 239 7 [p2, p7, p17] (by decide +kernel)
private def p241 := certifyBlock 241 7 [p2, p2, p2, p2, p3, p5] (by decide +kernel)
private def p251 := certifyBlock 251 6 [p2, p5, p5, p5] (by decide +kernel)
private def p257 := certifyBlock 257 3 [p2, p2, p2, p2, p2, p2, p2, p2] (by decide +kernel)
private def p263 := certifyBlock 263 5 [p2, p131] (by decide +kernel)
private def p269 := certifyBlock 269 2 [p2, p2, p67] (by decide +kernel)
private def p271 := certifyBlock 271 6 [p2, p3, p3, p3, p5] (by decide +kernel)
private def p277 := certifyBlock 277 5 [p2, p2, p3, p23] (by decide +kernel)
private def p283 := certifyBlock 283 3 [p2, p3, p47] (by decide +kernel)
private def p293 := certifyBlock 293 2 [p2, p2, p73] (by decide +kernel)
private def p307 := certifyBlock 307 5 [p2, p3, p3, p17] (by decide +kernel)
private def p311 := certifyBlock 311 17 [p2, p5, p31] (by decide +kernel)
private def p313 := certifyBlock 313 10 [p2, p2, p2, p3, p13] (by decide +kernel)
private def p331 := certifyBlock 331 3 [p2, p3, p5, p11] (by decide +kernel)
private def p373 := certifyBlock 373 2 [p2, p2, p3, p31] (by decide +kernel)
private def p389 := certifyBlock 389 2 [p2, p2, p97] (by decide +kernel)
private def p397 := certifyBlock 397 5 [p2, p2, p3, p3, p11] (by decide +kernel)
private def p401 := certifyBlock 401 3 [p2, p2, p2, p2, p5, p5] (by decide +kernel)
private def p409 := certifyBlock 409 21 [p2, p2, p2, p3, p17] (by decide +kernel)
private def p419 := certifyBlock 419 2 [p2, p11, p19] (by decide +kernel)
private def p431 := certifyBlock 431 7 [p2, p5, p43] (by decide +kernel)
private def p439 := certifyBlock 439 15 [p2, p3, p73] (by decide +kernel)
private def p479 := certifyBlock 479 13 [p2, p239] (by decide +kernel)
private def p499 := certifyBlock 499 7 [p2, p3, p83] (by decide +kernel)
private def p509 := certifyBlock 509 2 [p2, p2, p127] (by decide +kernel)
private def p541 := certifyBlock 541 2 [p2, p2, p3, p3, p3, p5] (by decide +kernel)
private def p547 := certifyBlock 547 2 [p2, p3, p7, p13] (by decide +kernel)
private def p557 := certifyBlock 557 2 [p2, p2, p139] (by decide +kernel)
private def p571 := certifyBlock 571 3 [p2, p3, p5, p19] (by decide +kernel)
private def p577 := certifyBlock 577 5 [p2, p2, p2, p2, p2, p2, p3, p3] (by decide +kernel)
private def p587 := certifyBlock 587 2 [p2, p293] (by decide +kernel)
private def p593 := certifyBlock 593 3 [p2, p2, p2, p2, p37] (by decide +kernel)
private def p619 := certifyBlock 619 2 [p2, p3, p103] (by decide +kernel)
private def p641 := certifyBlock 641 3 [p2, p2, p2, p2, p2, p2, p2, p5] (by decide +kernel)
private def p643 := certifyBlock 643 11 [p2, p3, p107] (by decide +kernel)
private def p659 := certifyBlock 659 2 [p2, p7, p47] (by decide +kernel)
private def p673 := certifyBlock 673 5 [p2, p2, p2, p2, p2, p3, p7] (by decide +kernel)
private def p683 := certifyBlock 683 5 [p2, p11, p31] (by decide +kernel)
private def p691 := certifyBlock 691 3 [p2, p3, p5, p23] (by decide +kernel)
private def p727 := certifyBlock 727 5 [p2, p3, p11, p11] (by decide +kernel)
private def p733 := certifyBlock 733 6 [p2, p2, p3, p61] (by decide +kernel)
private def p739 := certifyBlock 739 3 [p2, p3, p3, p41] (by decide +kernel)
private def p751 := certifyBlock 751 3 [p2, p3, p5, p5, p5] (by decide +kernel)
private def p757 := certifyBlock 757 2 [p2, p2, p3, p3, p3, p7] (by decide +kernel)
private def p769 := certifyBlock 769 11 [p2, p2, p2, p2, p2, p2, p2, p2, p3] (by decide +kernel)
private def p811 := certifyBlock 811 3 [p2, p3, p3, p3, p3, p5] (by decide +kernel)
private def p821 := certifyBlock 821 2 [p2, p2, p5, p41] (by decide +kernel)
private def p823 := certifyBlock 823 3 [p2, p3, p137] (by decide +kernel)
private def p853 := certifyBlock 853 2 [p2, p2, p3, p71] (by decide +kernel)
private def p863 := certifyBlock 863 5 [p2, p431] (by decide +kernel)
private def p877 := certifyBlock 877 2 [p2, p2, p3, p73] (by decide +kernel)
private def p883 := certifyBlock 883 2 [p2, p3, p3, p7, p7] (by decide +kernel)
private def p953 := certifyBlock 953 3 [p2, p2, p2, p7, p17] (by decide +kernel)
private def p977 := certifyBlock 977 3 [p2, p2, p2, p2, p61] (by decide +kernel)
private def p997 := certifyBlock 997 7 [p2, p2, p3, p83] (by decide +kernel)
private def p1013 := certifyBlock 1013 3 [p2, p2, p11, p23] (by decide +kernel)
private def p1019 := certifyBlock 1019 2 [p2, p509] (by decide +kernel)
private def p1033 := certifyBlock 1033 5 [p2, p2, p2, p3, p43] (by decide +kernel)
private def p1039 := certifyBlock 1039 3 [p2, p3, p173] (by decide +kernel)
private def p1049 := certifyBlock 1049 3 [p2, p2, p2, p131] (by decide +kernel)
private def p1051 := certifyBlock 1051 7 [p2, p3, p5, p5, p7] (by decide +kernel)
private def p1061 := certifyBlock 1061 2 [p2, p2, p5, p53] (by decide +kernel)
private def p1063 := certifyBlock 1063 3 [p2, p3, p3, p59] (by decide +kernel)
private def p1091 := certifyBlock 1091 2 [p2, p5, p109] (by decide +kernel)
private def p1097 := certifyBlock 1097 3 [p2, p2, p2, p137] (by decide +kernel)
private def p1103 := certifyBlock 1103 5 [p2, p19, p29] (by decide +kernel)
private def p1117 := certifyBlock 1117 2 [p2, p2, p3, p3, p31] (by decide +kernel)
private def p1223 := certifyBlock 1223 5 [p2, p13, p47] (by decide +kernel)
private def p1229 := certifyBlock 1229 2 [p2, p2, p307] (by decide +kernel)
private def p1289 := certifyBlock 1289 6 [p2, p2, p2, p7, p23] (by decide +kernel)
private def p1319 := certifyBlock 1319 13 [p2, p659] (by decide +kernel)
private def p1373 := certifyBlock 1373 2 [p2, p2, p7, p7, p7] (by decide +kernel)
private def p1423 := certifyBlock 1423 3 [p2, p3, p3, p79] (by decide +kernel)
private def p1433 := certifyBlock 1433 3 [p2, p2, p2, p179] (by decide +kernel)
private def p1451 := certifyBlock 1451 2 [p2, p5, p5, p29] (by decide +kernel)
private def p1453 := certifyBlock 1453 2 [p2, p2, p3, p11, p11] (by decide +kernel)
private def p1483 := certifyBlock 1483 2 [p2, p3, p13, p19] (by decide +kernel)
private def p1609 := certifyBlock 1609 7 [p2, p2, p2, p3, p67] (by decide +kernel)
private def p1613 := certifyBlock 1613 3 [p2, p2, p13, p31] (by decide +kernel)
private def p1693 := certifyBlock 1693 2 [p2, p2, p3, p3, p47] (by decide +kernel)
private def p1699 := certifyBlock 1699 3 [p2, p3, p283] (by decide +kernel)
private def p1721 := certifyBlock 1721 3 [p2, p2, p2, p5, p43] (by decide +kernel)
private def p1789 := certifyBlock 1789 6 [p2, p2, p3, p149] (by decide +kernel)
private def p1801 := certifyBlock 1801 11 [p2, p2, p2, p3, p3, p5, p5] (by decide +kernel)
private def p1847 := certifyBlock 1847 5 [p2, p13, p71] (by decide +kernel)
private def p1861 := certifyBlock 1861 2 [p2, p2, p3, p5, p31] (by decide +kernel)
private def p1871 := certifyBlock 1871 14 [p2, p5, p11, p17] (by decide +kernel)
private def p1889 := certifyBlock 1889 3 [p2, p2, p2, p2, p2, p59] (by decide +kernel)
private def p1907 := certifyBlock 1907 2 [p2, p953] (by decide +kernel)
private def p1931 := certifyBlock 1931 2 [p2, p5, p193] (by decide +kernel)
private def p1951 := certifyBlock 1951 3 [p2, p3, p5, p5, p13] (by decide +kernel)
private def p1973 := certifyBlock 1973 2 [p2, p2, p17, p29] (by decide +kernel)
private def p1999 := certifyBlock 1999 3 [p2, p3, p3, p3, p37] (by decide +kernel)
private def p2029 := certifyBlock 2029 2 [p2, p2, p3, p13, p13] (by decide +kernel)
private def p2039 := certifyBlock 2039 7 [p2, p1019] (by decide +kernel)
private def p2089 := certifyBlock 2089 7 [p2, p2, p2, p3, p3, p29] (by decide +kernel)
private def p2099 := certifyBlock 2099 2 [p2, p1049] (by decide +kernel)
private def p2141 := certifyBlock 2141 2 [p2, p2, p5, p107] (by decide +kernel)
private def p2237 := certifyBlock 2237 2 [p2, p2, p13, p43] (by decide +kernel)
private def p2251 := certifyBlock 2251 7 [p2, p3, p3, p5, p5, p5] (by decide +kernel)
private def p2309 := certifyBlock 2309 2 [p2, p2, p577] (by decide +kernel)
private def p2351 := certifyBlock 2351 13 [p2, p5, p5, p47] (by decide +kernel)
private def p2381 := certifyBlock 2381 3 [p2, p2, p5, p7, p17] (by decide +kernel)
private def p2383 := certifyBlock 2383 5 [p2, p3, p397] (by decide +kernel)
private def p2411 := certifyBlock 2411 6 [p2, p5, p241] (by decide +kernel)
private def p2447 := certifyBlock 2447 5 [p2, p1223] (by decide +kernel)
private def p2521 := certifyBlock 2521 17 [p2, p2, p2, p3, p3, p5, p7] (by decide +kernel)
private def p2551 := certifyBlock 2551 6 [p2, p3, p5, p5, p17] (by decide +kernel)
private def p2591 := certifyBlock 2591 7 [p2, p5, p7, p37] (by decide +kernel)
private def p2593 := certifyBlock 2593 7 [p2, p2, p2, p2, p2, p3, p3, p3, p3] (by decide +kernel)
private def p2647 := certifyBlock 2647 3 [p2, p3, p3, p3, p7, p7] (by decide +kernel)
private def p2753 := certifyBlock 2753 3 [p2, p2, p2, p2, p2, p2, p43] (by decide +kernel)
private def p2857 := certifyBlock 2857 11 [p2, p2, p2, p3, p7, p17] (by decide +kernel)
private def p2887 := certifyBlock 2887 5 [p2, p3, p13, p37] (by decide +kernel)
private def p2917 := certifyBlock 2917 5 [p2, p2, p3, p3, p3, p3, p3, p3] (by decide +kernel)
private def p2953 := certifyBlock 2953 13 [p2, p2, p2, p3, p3, p41] (by decide +kernel)
private def p2969 := certifyBlock 2969 3 [p2, p2, p2, p7, p53] (by decide +kernel)
private def p3037 := certifyBlock 3037 2 [p2, p2, p3, p11, p23] (by decide +kernel)
private def p3187 := certifyBlock 3187 2 [p2, p3, p3, p3, p59] (by decide +kernel)
private def p3449 := certifyBlock 3449 3 [p2, p2, p2, p431] (by decide +kernel)
private def p3767 := certifyBlock 3767 5 [p2, p7, p269] (by decide +kernel)
private def p3823 := certifyBlock 3823 3 [p2, p3, p7, p7, p13] (by decide +kernel)
private def p3851 := certifyBlock 3851 2 [p2, p5, p5, p7, p11] (by decide +kernel)
private def p3881 := certifyBlock 3881 13 [p2, p2, p2, p5, p97] (by decide +kernel)
private def p3907 := certifyBlock 3907 2 [p2, p3, p3, p7, p31] (by decide +kernel)
private def p3947 := certifyBlock 3947 2 [p2, p1973] (by decide +kernel)
private def p3989 := certifyBlock 3989 2 [p2, p2, p997] (by decide +kernel)
private def p4057 := certifyBlock 4057 5 [p2, p2, p2, p3, p13, p13] (by decide +kernel)
private def p4157 := certifyBlock 4157 2 [p2, p2, p1039] (by decide +kernel)
private def p4457 := certifyBlock 4457 3 [p2, p2, p2, p557] (by decide +kernel)
private def p4507 := certifyBlock 4507 2 [p2, p3, p751] (by decide +kernel)
private def p4561 := certifyBlock 4561 11 [p2, p2, p2, p2, p3, p5, p19] (by decide +kernel)
private def p5039 := certifyBlock 5039 11 [p2, p11, p229] (by decide +kernel)
private def p5051 := certifyBlock 5051 2 [p2, p5, p5, p101] (by decide +kernel)
private def p5113 := certifyBlock 5113 19 [p2, p2, p2, p3, p3, p71] (by decide +kernel)
private def p5351 := certifyBlock 5351 11 [p2, p5, p5, p107] (by decide +kernel)
private def p5477 := certifyBlock 5477 2 [p2, p2, p37, p37] (by decide +kernel)
private def p5581 := certifyBlock 5581 6 [p2, p2, p3, p3, p5, p31] (by decide +kernel)
private def p5651 := certifyBlock 5651 2 [p2, p5, p5, p113] (by decide +kernel)
private def p5701 := certifyBlock 5701 2 [p2, p2, p3, p5, p5, p19] (by decide +kernel)
private def p5843 := certifyBlock 5843 2 [p2, p23, p127] (by decide +kernel)
private def p5867 := certifyBlock 5867 5 [p2, p7, p419] (by decide +kernel)
private def p5939 := certifyBlock 5939 2 [p2, p2969] (by decide +kernel)
private def p6359 := certifyBlock 6359 13 [p2, p11, p17, p17] (by decide +kernel)
private def p6563 := certifyBlock 6563 5 [p2, p17, p193] (by decide +kernel)
private def p6569 := certifyBlock 6569 3 [p2, p2, p2, p821] (by decide +kernel)
private def p6791 := certifyBlock 6791 7 [p2, p5, p7, p97] (by decide +kernel)
private def p6977 := certifyBlock 6977 3 [p2, p2, p2, p2, p2, p2, p109] (by decide +kernel)
private def p7069 := certifyBlock 7069 2 [p2, p2, p3, p19, p31] (by decide +kernel)
private def p7177 := certifyBlock 7177 10 [p2, p2, p2, p3, p13, p23] (by decide +kernel)
private def p7211 := certifyBlock 7211 2 [p2, p5, p7, p103] (by decide +kernel)
private def p7237 := certifyBlock 7237 2 [p2, p2, p3, p3, p3, p67] (by decide +kernel)
private def p7321 := certifyBlock 7321 7 [p2, p2, p2, p3, p5, p61] (by decide +kernel)
private def p7459 := certifyBlock 7459 2 [p2, p3, p11, p113] (by decide +kernel)
private def p7591 := certifyBlock 7591 6 [p2, p3, p5, p11, p23] (by decide +kernel)
private def p7691 := certifyBlock 7691 2 [p2, p5, p769] (by decide +kernel)
private def p7703 := certifyBlock 7703 5 [p2, p3851] (by decide +kernel)
private def p7757 := certifyBlock 7757 2 [p2, p2, p7, p277] (by decide +kernel)
private def p7817 := certifyBlock 7817 3 [p2, p2, p2, p977] (by decide +kernel)
private def p7901 := certifyBlock 7901 2 [p2, p2, p5, p5, p79] (by decide +kernel)
private def p8623 := certifyBlock 8623 3 [p2, p3, p3, p479] (by decide +kernel)
private def p8707 := certifyBlock 8707 5 [p2, p3, p1451] (by decide +kernel)
private def p8713 := certifyBlock 8713 5 [p2, p2, p2, p3, p3, p11, p11] (by decide +kernel)
private def p8969 := certifyBlock 8969 3 [p2, p2, p2, p19, p59] (by decide +kernel)
private def p9227 := certifyBlock 9227 2 [p2, p7, p659] (by decide +kernel)
private def p9439 := certifyBlock 9439 22 [p2, p3, p11, p11, p13] (by decide +kernel)
private def p9833 := certifyBlock 9833 3 [p2, p2, p2, p1229] (by decide +kernel)
private def p10103 := certifyBlock 10103 5 [p2, p5051] (by decide +kernel)
private def p10159 := certifyBlock 10159 3 [p2, p3, p1693] (by decide +kernel)
private def p10259 := certifyBlock 10259 2 [p2, p23, p223] (by decide +kernel)
private def p10289 := certifyBlock 10289 3 [p2, p2, p2, p2, p643] (by decide +kernel)
private def p10453 := certifyBlock 10453 5 [p2, p2, p3, p13, p67] (by decide +kernel)
private def p10631 := certifyBlock 10631 11 [p2, p5, p1063] (by decide +kernel)
private def p12157 := certifyBlock 12157 2 [p2, p2, p3, p1013] (by decide +kernel)
private def p13127 := certifyBlock 13127 5 [p2, p6563] (by decide +kernel)
private def p13649 := certifyBlock 13649 3 [p2, p2, p2, p2, p853] (by decide +kernel)
private def p13931 := certifyBlock 13931 2 [p2, p5, p7, p199] (by decide +kernel)
private def p14831 := certifyBlock 14831 11 [p2, p5, p1483] (by decide +kernel)
private def p15233 := certifyBlock 15233 3 [p2, p2, p2, p2, p2, p2, p2, p7, p17] (by decide +kernel)
private def p15319 := certifyBlock 15319 3 [p2, p3, p3, p23, p37] (by decide +kernel)
private def p15383 := certifyBlock 15383 5 [p2, p7691] (by decide +kernel)
private def p16127 := certifyBlock 16127 5 [p2, p11, p733] (by decide +kernel)
private def p16273 := certifyBlock 16273 7 [p2, p2, p2, p2, p3, p3, p113] (by decide +kernel)
private def p16519 := certifyBlock 16519 3 [p2, p3, p2753] (by decide +kernel)
private def p17159 := certifyBlock 17159 7 [p2, p23, p373] (by decide +kernel)
private def p17389 := certifyBlock 17389 2 [p2, p2, p3, p3, p3, p7, p23] (by decide +kernel)
private def p17737 := certifyBlock 17737 7 [p2, p2, p2, p3, p739] (by decide +kernel)
private def p17939 := certifyBlock 17939 2 [p2, p8969] (by decide +kernel)
private def p18803 := certifyBlock 18803 5 [p2, p7, p17, p79] (by decide +kernel)
private def p21001 := certifyBlock 21001 11 [p2, p2, p2, p3, p5, p5, p5, p7] (by decide +kernel)
private def p21517 := certifyBlock 21517 5 [p2, p2, p3, p11, p163] (by decide +kernel)
private def p23833 := certifyBlock 23833 5 [p2, p2, p2, p3, p3, p331] (by decide +kernel)
private def p28549 := certifyBlock 28549 2 [p2, p2, p3, p3, p13, p61] (by decide +kernel)
private def p28571 := certifyBlock 28571 2 [p2, p5, p2857] (by decide +kernel)
private def p28597 := certifyBlock 28597 2 [p2, p2, p3, p2383] (by decide +kernel)
private def p29017 := certifyBlock 29017 5 [p2, p2, p2, p3, p3, p13, p31] (by decide +kernel)
private def p31321 := certifyBlock 31321 7 [p2, p2, p2, p3, p3, p3, p5, p29] (by decide +kernel)
private def p32203 := certifyBlock 32203 2 [p2, p3, p3, p1789] (by decide +kernel)
private def p32609 := certifyBlock 32609 3 [p2, p2, p2, p2, p2, p1019] (by decide +kernel)
private def p33247 := certifyBlock 33247 5 [p2, p3, p3, p1847] (by decide +kernel)
private def p34261 := certifyBlock 34261 2 [p2, p2, p3, p5, p571] (by decide +kernel)
private def p34319 := certifyBlock 34319 19 [p2, p17159] (by decide +kernel)
private def p35437 := certifyBlock 35437 6 [p2, p2, p3, p2953] (by decide +kernel)
private def p37379 := certifyBlock 37379 2 [p2, p11, p1699] (by decide +kernel)
private def p44029 := certifyBlock 44029 6 [p2, p2, p3, p3, p1223] (by decide +kernel)
private def p45569 := certifyBlock 45569 3 [p2, p2, p2, p2, p2, p2, p2, p2, p2, p89] (by decide +kernel)
private def p46327 := certifyBlock 46327 3 [p2, p3, p7, p1103] (by decide +kernel)
private def p47297 := certifyBlock 47297 3 [p2, p2, p2, p2, p2, p2, p739] (by decide +kernel)
private def p47407 := certifyBlock 47407 3 [p2, p3, p7901] (by decide +kernel)
private def p48593 := certifyBlock 48593 3 [p2, p2, p2, p2, p3037] (by decide +kernel)
private def p50873 := certifyBlock 50873 3 [p2, p2, p2, p6359] (by decide +kernel)
private def p52249 := certifyBlock 52249 13 [p2, p2, p2, p3, p7, p311] (by decide +kernel)
private def p52711 := certifyBlock 52711 23 [p2, p3, p5, p7, p251] (by decide +kernel)
private def p53993 := certifyBlock 53993 3 [p2, p2, p2, p17, p397] (by decide +kernel)
private def p54413 := certifyBlock 54413 2 [p2, p2, p61, p223] (by decide +kernel)
private def p54629 := certifyBlock 54629 3 [p2, p2, p7, p1951] (by decide +kernel)
private def p56207 := certifyBlock 56207 5 [p2, p157, p179] (by decide +kernel)
private def p56489 := certifyBlock 56489 3 [p2, p2, p2, p23, p307] (by decide +kernel)
private def p61027 := certifyBlock 61027 2 [p2, p3, p7, p1453] (by decide +kernel)
private def p61141 := certifyBlock 61141 6 [p2, p2, p3, p5, p1019] (by decide +kernel)
private def p77191 := certifyBlock 77191 6 [p2, p3, p5, p31, p83] (by decide +kernel)
private def p78191 := certifyBlock 78191 11 [p2, p5, p7, p1117] (by decide +kernel)
private def p81509 := certifyBlock 81509 2 [p2, p2, p7, p41, p71] (by decide +kernel)
private def p82073 := certifyBlock 82073 3 [p2, p2, p2, p10259] (by decide +kernel)
private def p84827 := certifyBlock 84827 2 [p2, p7, p73, p83] (by decide +kernel)
private def p86069 := certifyBlock 86069 2 [p2, p2, p21517] (by decide +kernel)
private def p87743 := certifyBlock 87743 5 [p2, p19, p2309] (by decide +kernel)
private def p90679 := certifyBlock 90679 3 [p2, p3, p7, p17, p127] (by decide +kernel)
private def p96763 := certifyBlock 96763 5 [p2, p3, p16127] (by decide +kernel)
private def p100003 := certifyBlock 100003 2 [p2, p3, p7, p2381] (by decide +kernel)
private def p100343 := certifyBlock 100343 5 [p2, p11, p4561] (by decide +kernel)
private def p100649 := certifyBlock 100649 3 [p2, p2, p2, p23, p547] (by decide +kernel)
private def p101719 := certifyBlock 101719 3 [p2, p3, p3, p5651] (by decide +kernel)
private def p106727 := certifyBlock 106727 10 [p2, p17, p43, p73] (by decide +kernel)
private def p108827 := certifyBlock 108827 2 [p2, p54413] (by decide +kernel)
private def p112979 := certifyBlock 112979 2 [p2, p56489] (by decide +kernel)
private def p120551 := certifyBlock 120551 7 [p2, p5, p5, p2411] (by decide +kernel)
private def p125941 := certifyBlock 125941 2 [p2, p2, p3, p5, p2099] (by decide +kernel)
private def p128813 := certifyBlock 128813 2 [p2, p2, p32203] (by decide +kernel)
private def p133321 := certifyBlock 133321 28 [p2, p2, p2, p3, p5, p11, p101] (by decide +kernel)
private def p133733 := certifyBlock 133733 2 [p2, p2, p67, p499] (by decide +kernel)
private def p137143 := certifyBlock 137143 13 [p2, p3, p3, p19, p401] (by decide +kernel)
private def p137273 := certifyBlock 137273 3 [p2, p2, p2, p17159] (by decide +kernel)
private def p164147 := certifyBlock 164147 2 [p2, p82073] (by decide +kernel)
private def p171427 := certifyBlock 171427 2 [p2, p3, p28571] (by decide +kernel)
private def p173891 := certifyBlock 173891 2 [p2, p5, p17389] (by decide +kernel)
private def p181777 := certifyBlock 181777 5 [p2, p2, p2, p2, p3, p7, p541] (by decide +kernel)
private def p202061 := certifyBlock 202061 2 [p2, p2, p5, p10103] (by decide +kernel)
private def p217219 := certifyBlock 217219 3 [p2, p3, p41, p883] (by decide +kernel)
private def p224513 := certifyBlock 224513 3 [p2, p2, p2, p2, p2, p2, p2, p2, p877] (by decide +kernel)
private def p243109 := certifyBlock 243109 2 [p2, p2, p3, p3, p3, p2251] (by decide +kernel)
private def p257627 := certifyBlock 257627 2 [p2, p128813] (by decide +kernel)
private def p263803 := certifyBlock 263803 2 [p2, p3, p7, p11, p571] (by decide +kernel)
private def p270421 := certifyBlock 270421 6 [p2, p2, p3, p5, p4507] (by decide +kernel)
private def p274777 := certifyBlock 274777 5 [p2, p2, p2, p3, p107, p107] (by decide +kernel)
private def p282389 := certifyBlock 282389 2 [p2, p2, p227, p311] (by decide +kernel)
private def p336767 := certifyBlock 336767 7 [p2, p23, p7321] (by decide +kernel)
private def p389663 := certifyBlock 389663 5 [p2, p7, p13, p2141] (by decide +kernel)
private def p400523 := certifyBlock 400523 2 [p2, p23, p8707] (by decide +kernel)
private def p404123 := certifyBlock 404123 2 [p2, p202061] (by decide +kernel)
private def p409471 := certifyBlock 409471 15 [p2, p3, p5, p13649] (by decide +kernel)
private def p415379 := certifyBlock 415379 2 [p2, p17, p19, p643] (by decide +kernel)
private def p457271 := certifyBlock 457271 11 [p2, p5, p11, p4157] (by decide +kernel)
private def p492007 := certifyBlock 492007 3 [p2, p3, p43, p1907] (by decide +kernel)
private def p526459 := certifyBlock 526459 2 [p2, p3, p87743] (by decide +kernel)
private def p550279 := certifyBlock 550279 3 [p2, p3, p3, p19, p1609] (by decide +kernel)
private def p551753 := certifyBlock 551753 5 [p2, p2, p2, p17, p4057] (by decide +kernel)
private def p779327 := certifyBlock 779327 5 [p2, p389663] (by decide +kernel)
private def p836449 := certifyBlock 836449 7 [p2, p2, p2, p2, p2, p3, p8713] (by decide +kernel)
private def p878153 := certifyBlock 878153 3 [p2, p2, p2, p11, p17, p587] (by decide +kernel)
private def p1175989 := certifyBlock 1175989 2 [p2, p2, p3, p11, p59, p151] (by decide +kernel)
private def p1330337 := certifyBlock 1330337 3 [p2, p2, p2, p2, p2, p7, p5939] (by decide +kernel)
private def p1360159 := certifyBlock 1360159 3 [p2, p3, p29, p7817] (by decide +kernel)
private def p1459457 := certifyBlock 1459457 3
    [p2, p2, p2, p2, p2, p2, p2, p2, p5701] (by decide +kernel)
private def p1576007 := certifyBlock 1576007 5 [p2, p23, p34261] (by decide +kernel)
private def p1812689 := certifyBlock 1812689 3 [p2, p2, p2, p2, p277, p409] (by decide +kernel)
private def p1894729 := certifyBlock 1894729 13 [p2, p2, p2, p3, p11, p7177] (by decide +kernel)
private def p2192471 := certifyBlock 2192471 7 [p2, p5, p7, p31321] (by decide +kernel)
private def p2238413 := certifyBlock 2238413 2 [p2, p2, p11, p50873] (by decide +kernel)
private def p2482807 := certifyBlock 2482807 3 [p2, p3, p19, p29, p751] (by decide +kernel)
private def p2917309 := certifyBlock 2917309 2 [p2, p2, p3, p243109] (by decide +kernel)
private def p3069551 := certifyBlock 3069551 7 [p2, p5, p5, p11, p5581] (by decide +kernel)
private def p3144257 := certifyBlock 3144257 3 [p2, p2, p2, p2, p2, p2, p73, p673] (by decide +kernel)
private def p3242891 := certifyBlock 3242891 2 [p2, p5, p7, p46327] (by decide +kernel)
private def p3368773 := certifyBlock 3368773 2 [p2, p2, p3, p3, p11, p47, p181] (by decide +kernel)
private def p3838253 := certifyBlock 3838253 2 [p2, p2, p11, p83, p1051] (by decide +kernel)
private def p4110853 := certifyBlock 4110853 6 [p2, p2, p3, p67, p5113] (by decide +kernel)
private def p5572159 := certifyBlock 5572159 13 [p2, p3, p17, p54629] (by decide +kernel)
private def p5585497 := certifyBlock 5585497 5 [p2, p2, p2, p3, p7, p33247] (by decide +kernel)
private def p6137503 := certifyBlock 6137503 6 [p2, p3, p7, p29, p5039] (by decide +kernel)
private def p6139103 := certifyBlock 6139103 5 [p2, p3069551] (by decide +kernel)
private def p6970571 := certifyBlock 6970571 2 [p2, p5, p47, p14831] (by decide +kernel)
private def p7834591 := certifyBlock 7834591 3 [p2, p3, p3, p3, p5, p29017] (by decide +kernel)
private def p10117957 := certifyBlock 10117957 2 [p2, p2, p3, p19, p199, p223] (by decide +kernel)
private def p10431263 := certifyBlock 10431263 10 [p2, p37, p73, p1931] (by decide +kernel)
private def p10563121 := certifyBlock 10563121 22
    [p2, p2, p2, p2, p3, p3, p5, p17, p863] (by decide +kernel)
private def p11625001 := certifyBlock 11625001 13
    [p2, p2, p2, p3, p5, p5, p5, p5, p5, p5, p31] (by decide +kernel)
private def p14610047 := certifyBlock 14610047 5 [p2, p11, p149, p4457] (by decide +kernel)
private def p18602189 := certifyBlock 18602189 2 [p2, p2, p11, p619, p683] (by decide +kernel)
private def p18935899 := certifyBlock 18935899 3 [p2, p3, p29, p108827] (by decide +kernel)
private def p19974121 := certifyBlock 19974121 11 [p2, p2, p2, p3, p5, p23, p7237] (by decide +kernel)
private def p20273761 := certifyBlock 20273761 17
    [p2, p2, p2, p2, p2, p3, p3, p3, p5, p13, p19, p19] (by decide +kernel)
private def p20692141 := certifyBlock 20692141 2 [p2, p2, p3, p5, p7, p19, p2593] (by decide +kernel)
private def p20902529 := certifyBlock 20902529 3
    [p2, p2, p2, p2, p2, p2, p2, p73, p2237] (by decide +kernel)
private def p22780817 := certifyBlock 22780817 3 [p2, p2, p2, p2, p17, p61, p1373] (by decide +kernel)
private def p23029519 := certifyBlock 23029519 13 [p2, p3, p3838253] (by decide +kernel)
private def p25148273 := certifyBlock 25148273 3 [p2, p2, p2, p2, p269, p5843] (by decide +kernel)
private def p34073047 := certifyBlock 34073047 3 [p2, p3, p3, p7, p270421] (by decide +kernel)
private def p35026969 := certifyBlock 35026969 11 [p2, p2, p2, p3, p1459457] (by decide +kernel)
private def p43327171 := certifyBlock 43327171 3 [p2, p3, p3, p3, p5, p23, p6977] (by decide +kernel)
private def p52047997 := certifyBlock 52047997 14
    [p2, p2, p3, p7, p7, p11, p13, p619] (by decide +kernel)
private def p54395609 := certifyBlock 54395609 3 [p2, p2, p2, p79, p86069] (by decide +kernel)
private def p67896967 := certifyBlock 67896967 3 [p2, p3, p23, p492007] (by decide +kernel)
private def p83341637 := certifyBlock 83341637 2 [p2, p2, p7, p863, p3449] (by decide +kernel)
private def p95355187 := certifyBlock 95355187 3 [p2, p3, p19, p836449] (by decide +kernel)
private def p97380373 := certifyBlock 97380373 2 [p2, p2, p3, p167, p48593] (by decide +kernel)
private def p99690961 := certifyBlock 99690961 11 [p2, p2, p2, p2, p3, p5, p415379] (by decide +kernel)
private def p99880757 := certifyBlock 99880757 2 [p2, p2, p29, p41, p21001] (by decide +kernel)
private def p125175157 := certifyBlock 125175157 2 [p2, p2, p3, p10431263] (by decide +kernel)
private def p131591363 := certifyBlock 131591363 2 [p2, p7, p7, p727, p1847] (by decide +kernel)
private def p150562613 := certifyBlock 150562613 2 [p2, p2, p19, p53, p37379] (by decide +kernel)
private def p154350017 := certifyBlock 154350017 3
    [p2, p2, p2, p2, p2, p2, p1289, p1871] (by decide +kernel)
private def p177701759 := certifyBlock 177701759 7 [p2, p13, p239, p28597] (by decide +kernel)
private def p199099139 := certifyBlock 199099139 6 [p2, p7, p17, p19, p44029] (by decide +kernel)
private def p204540659 := certifyBlock 204540659 2 [p2, p7, p14610047] (by decide +kernel)
private def p255044479 := certifyBlock 255044479 3 [p2, p3, p13, p37, p67, p1319] (by decide +kernel)
private def p259310591 := certifyBlock 259310591 13 [p2, p5, p7, p11, p336767] (by decide +kernel)
private def p300896587 := certifyBlock 300896587 3 [p2, p3, p3, p3, p5572159] (by decide +kernel)
private def p318931439 := certifyBlock 318931439 7 [p2, p7, p22780817] (by decide +kernel)
private def p325851769 := certifyBlock 325851769 19
    [p2, p2, p2, p3, p3, p3, p11, p137143] (by decide +kernel)
private def p400003763 := certifyBlock 400003763 2 [p2, p2591, p77191] (by decide +kernel)
private def p421330439 := certifyBlock 421330439 19 [p2, p67, p3144257] (by decide +kernel)
private def p435668767 := certifyBlock 435668767 3 [p2, p3, p13, p5585497] (by decide +kernel)
private def p518621183 := certifyBlock 518621183 5 [p2, p259310591] (by decide +kernel)
private def p652747309 := certifyBlock 652747309 14 [p2, p2, p3, p54395609] (by decide +kernel)
private def p806871239 := certifyBlock 806871239 11 [p2, p17, p17, p739, p1889] (by decide +kernel)
private def p860377009 := certifyBlock 860377009 11
    [p2, p2, p2, p2, p3, p23, p779327] (by decide +kernel)
private def p1562583877 := certifyBlock 1562583877 2 [p2, p2, p3, p7, p18602189] (by decide +kernel)
private def p1674115699 := certifyBlock 1674115699 2 [p2, p3, p17, p181, p90679] (by decide +kernel)
private def p1722070067 := certifyBlock 1722070067 2 [p2, p15319, p56207] (by decide +kernel)
private def p1805379523 := certifyBlock 1805379523 2 [p2, p3, p300896587] (by decide +kernel)
private def p2160900239 := certifyBlock 2160900239 7 [p2, p7, p154350017] (by decide +kernel)
private def p3092308099 := certifyBlock 3092308099 10 [p2, p3, p11, p439, p106727] (by decide +kernel)
private def p4297678991 := certifyBlock 4297678991 7 [p2, p5, p11, p71, p550279] (by decide +kernel)
private def p5823777919 := certifyBlock 5823777919 3 [p2, p3, p7, p1433, p96763] (by decide +kernel)
private def p6970700273 := certifyBlock 6970700273 3 [p2, p2, p2, p2, p435668767] (by decide +kernel)
private def p7360359737 := certifyBlock 7360359737 3 [p2, p2, p2, p53, p173, p100343] (by decide +kernel)
private def p10305503407 := certifyBlock 10305503407 6 [p2, p3, p3, p11, p52047997] (by decide +kernel)
private def p11201825849 := certifyBlock 11201825849 3 [p2, p2, p2, p7703, p181777] (by decide +kernel)
private def p11226350419 := certifyBlock 11226350419 2 [p2, p3, p17, p823, p133733] (by decide +kernel)
private def p12050149523 := certifyBlock 12050149523 2 [p2, p3823, p1576007] (by decide +kernel)
private def p17417547809 := certifyBlock 17417547809 3
    [p2, p2, p2, p2, p2, p5351, p101719] (by decide +kernel)
private def p20864891143 := certifyBlock 20864891143 3
    [p2, p3, p3, p3, p1721, p224513] (by decide +kernel)
private def p21664554277 := certifyBlock 21664554277 5 [p2, p2, p3, p1805379523] (by decide +kernel)
private def p26109618097 := certifyBlock 26109618097 5
    [p2, p2, p2, p2, p3, p17, p83, p239, p1613] (by decide +kernel)
private def p29062502501 := certifyBlock 29062502501 2
    [p2, p2, p5, p5, p5, p5, p11625001] (by decide +kernel)
private def p34141856759 := certifyBlock 34141856759 29 [p2, p31, p79, p6970571] (by decide +kernel)
private def p39733748581 := certifyBlock 39733748581 6
    [p2, p2, p3, p5, p227, p2917309] (by decide +kernel)
private def p41222013629 := certifyBlock 41222013629 2 [p2, p2, p10305503407] (by decide +kernel)
private def p75175519031 := certifyBlock 75175519031 7 [p2, p5, p397, p18935899] (by decide +kernel)
private def p84961592819 := certifyBlock 84961592819 2 [p2, p17, p47407, p52711] (by decide +kernel)
private def p85652247839 := certifyBlock 85652247839 7 [p2, p241, p177701759] (by decide +kernel)
private def p86658217109 := certifyBlock 86658217109 2 [p2, p2, p21664554277] (by decide +kernel)
private def p89934299561 := certifyBlock 89934299561 13
    [p2, p2, p2, p5, p7, p6791, p47297] (by decide +kernel)
private def p128590489009 := certifyBlock 128590489009 14
    [p2, p2, p2, p2, p3, p3, p3, p71, p1051, p3989] (by decide +kernel)
private def p170117588467 := certifyBlock 170117588467 3
    [p2, p3, p3, p7, p2447, p551753] (by decide +kernel)
private def p173316434219 := certifyBlock 173316434219 2 [p2, p86658217109] (by decide +kernel)
private def p213759536323 := certifyBlock 213759536323 2 [p2, p3, p18803, p1894729] (by decide +kernel)
private def p222127597231 := certifyBlock 222127597231 3
    [p2, p3, p5, p7, p7, p11, p19, p47, p15383] (by decide +kernel)
private def p250413378667 := certifyBlock 250413378667 3
    [p2, p3, p11, p397, p401, p23833] (by decide +kernel)
private def p409703967781 := certifyBlock 409703967781 6
    [p2, p2, p3, p5, p3767, p1812689] (by decide +kernel)
private def p472732752559 := certifyBlock 472732752559 3
    [p2, p3, p11, p17, p421330439] (by decide +kernel)
private def p797256636233 := certifyBlock 797256636233 3
    [p2, p2, p2, p7, p73, p757, p257627] (by decide +kernel)
private def p1031411871101 := certifyBlock 1031411871101 2
    [p2, p2, p5, p5, p13, p41, p1091, p17737] (by decide +kernel)
private def p1418194787593 := certifyBlock 1418194787593 5
    [p2, p2, p2, p3, p11, p257, p20902529] (by decide +kernel)
private def p1843659146713 := certifyBlock 1843659146713 5
    [p2, p2, p2, p3, p263, p1063, p274777] (by decide +kernel)
private def p2378923115741 := certifyBlock 2378923115741 2
    [p2, p2, p5, p5867, p20273761] (by decide +kernel)
private def p2458200865363 := certifyBlock 2458200865363 2
    [p2, p3, p11, p23, p37, p61, p131, p5477] (by decide +kernel)
private def p3072757886873 := certifyBlock 3072757886873 3
    [p2, p2, p2, p37, p139, p593, p125941] (by decide +kernel)
private def p4757846445343 := certifyBlock 4757846445343 5
    [p2, p3, p3, p81509, p3242891] (by decide +kernel)
private def p5672779150373 := certifyBlock 5672779150373 2 [p2, p2, p1418194787593] (by decide +kernel)
private def p7023533854349 := certifyBlock 7023533854349 2
    [p2, p2, p11, p2351, p67896967] (by decide +kernel)
private def p7374636586853 := certifyBlock 7374636586853 2 [p2, p2, p1843659146713] (by decide +kernel)
private def p12291186247027 := certifyBlock 12291186247027 2
    [p2, p3, p10289, p199099139] (by decide +kernel)
private def p16388111064067 := certifyBlock 16388111064067 3
    [p2, p3, p7, p67, p5823777919] (by decide +kernel)
private def p24582103133069 := certifyBlock 24582103133069 2
    [p2, p2, p13, p472732752559] (by decide +kernel)
private def p49164273732961 := certifyBlock 49164273732961 11
    [p2, p2, p2, p2, p2, p3, p3, p5, p34141856759] (by decide +kernel)
private def p49164610053841 := certifyBlock 49164610053841 11
    [p2, p2, p2, p2, p3, p5, p17, p12050149523] (by decide +kernel)
private def p49164802237729 := certifyBlock 49164802237729 7
    [p2, p2, p2, p2, p2, p3, p3, p79, p2160900239] (by decide +kernel)
private def p147492663256297 := certifyBlock 147492663256297 5
    [p2, p2, p2, p3, p3, p89, p97, p3881, p61141] (by decide +kernel)
private def p147493871031769 := certifyBlock 147493871031769 13
    [p2, p2, p2, p3, p223, p283, p97380373] (by decide +kernel)
private def p589966698930689 := certifyBlock 589966698930689 3
    [p2, p2, p2, p2, p2, p2, p2, p2, p2, p29, p39733748581] (by decide +kernel)
private def p589966809373189 := certifyBlock 589966809373189 2
    [p2, p2, p3, p3, p13, p19, p43, p67, p23029519] (by decide +kernel)
private def p589966850243077 := certifyBlock 589966850243077 2
    [p2, p2, p3, p389, p2917, p43327171] (by decide +kernel)
private def p589967167219289 := certifyBlock 589967167219289 3
    [p2, p2, p2, p6569, p11226350419] (by decide +kernel)
private def p589967179386449 := certifyBlock 589967179386449 3
    [p2, p2, p2, p2, p29, p73, p17417547809] (by decide +kernel)
private def p589967398087373 := certifyBlock 589967398087373 2
    [p2, p2, p171427, p860377009] (by decide +kernel)
private def p589967496362737 := certifyBlock 589967496362737 5
    [p2, p2, p2, p2, p3, p3, p103, p151, p9227, p28549] (by decide +kernel)
private def p589967537232649 := certifyBlock 589967537232649 37
    [p2, p2, p2, p3, p23, p47, p10159, p2238413] (by decide +kernel)
private def p589967590269773 := certifyBlock 589967590269773 2
    [p2, p2, p11, p13, p1031411871101] (by decide +kernel)
private def p589967796803557 := certifyBlock 589967796803557 5
    [p2, p2, p3, p17, p17, p170117588467] (by decide +kernel)
private def p589968181168517 := certifyBlock 589968181168517 2
    [p2, p2, p34319, p4297678991] (by decide +kernel)
private def p589968207687121 := certifyBlock 589968207687121 11
    [p2, p2, p2, p2, p3, p5, p2458200865363] (by decide +kernel)
private def p589968291611137 := certifyBlock 589968291611137 5
    [p2, p2, p2, p2, p2, p2, p2, p2, p2, p3, p282389, p1360159] (by decide +kernel)
private def p589968457275097 := certifyBlock 589968457275097 7
    [p2, p2, p2, p3, p3, p59, p263803, p526459] (by decide +kernel)
private def p589968635106293 := certifyBlock 589968635106293 2
    [p2, p2, p13, p13, p19, p29, p37, p233, p269, p683] (by decide +kernel)
private def p589968800770301 := certifyBlock 589968800770301 2
    [p2, p2, p5, p5, p7, p29, p29062502501] (by decide +kernel)
private def p589968949898821 := certifyBlock 589968949898821 2
    [p2, p2, p3, p5, p131, p164147, p457271] (by decide +kernel)
private def p589969005120161 := certifyBlock 589969005120161 3
    [p2, p2, p2, p2, p2, p5, p41, p89934299561] (by decide +kernel)
private def p589969031638793 := certifyBlock 589969031638793 3
    [p2, p2, p2, p13, p5672779150373] (by decide +kernel)
private def p589969113378781 := certifyBlock 589969113378781 7
    [p2, p2, p3, p5, p53, p1861, p99690961] (by decide +kernel)
private def p589969142081477 := certifyBlock 589969142081477 2
    [p2, p2, p23, p37, p173316434219] (by decide +kernel)
private def p589969168600121 := certifyBlock 589969168600121 3
    [p2, p2, p2, p5, p9439, p1562583877] (by decide +kernel)
private def p589969360782817 := certifyBlock 589969360782817 13
    [p2, p2, p2, p2, p2, p3, p7, p7, p7, p7, p17, p150562613] (by decide +kernel)
private def p589969389485521 := certifyBlock 589969389485521 14
    [p2, p2, p2, p2, p3, p3, p5, p11, p84827, p878153] (by decide +kernel)
private def p589969459058249 := certifyBlock 589969459058249 3
    [p2, p2, p2, p1789, p41222013629] (by decide +kernel)
private def p589969514279617 := certifyBlock 589969514279617 5
    [p2, p2, p2, p2, p2, p2, p3, p3072757886873] (by decide +kernel)
private def p589969581668249 := certifyBlock 589969581668249 3
    [p2, p2, p2, p31, p7459, p318931439] (by decide +kernel)
private def p589969732980997 := certifyBlock 589969732980997 2
    [p2, p2, p3, p3, p3, p217219, p25148273] (by decide +kernel)
private def p589969761683741 := certifyBlock 589969761683741 3
    [p2, p2, p5, p2551, p9833, p1175989] (by decide +kernel)
private def p589969910812421 := certifyBlock 589969910812421 2
    [p2, p2, p5, p37, p797256636233] (by decide +kernel)
private def p589970062125209 := certifyBlock 589970062125209 3
    [p2, p2, p2, p53, p13931, p99880757] (by decide +kernel)
private def p589970102995237 := certifyBlock 589970102995237 2
    [p2, p2, p3, p313, p7591, p20692141] (by decide +kernel)
private def p589970170383961 := certifyBlock 589970170383961 28
    [p2, p2, p2, p3, p5, p47, p1097, p95355187] (by decide +kernel)
private def p589970268659413 := certifyBlock 589970268659413 2
    [p2, p2, p3, p3, p19, p2647, p325851769] (by decide +kernel)
private def p589970475193657 := certifyBlock 589970475193657 5
    [p2, p2, p2, p3, p24582103133069] (by decide +kernel)
private def p589970556933733 := certifyBlock 589970556933733 2
    [p2, p2, p3, p3, p3, p13, p13, p641, p1423, p35437] (by decide +kernel)
private def p589970653025189 := certifyBlock 589970653025189 2
    [p2, p2, p147492663256297] (by decide +kernel)
private def p589970667376561 := certifyBlock 589970667376561 34
    [p2, p2, p2, p2, p3, p5, p400523, p6137503] (by decide +kernel)
private def p589970722597981 := certifyBlock 589970722597981 2
    [p2, p2, p3, p5, p29, p100649, p3368773] (by decide +kernel)
private def p589970898245537 := certifyBlock 589970898245537 3
    [p2, p2, p2, p2, p2, p83, p222127597231] (by decide +kernel)
private def p589970926948241 := certifyBlock 589970926948241 3
    [p2, p2, p2, p2, p5, p7374636586853] (by decide +kernel)
private def p589971010872409 := certifyBlock 589971010872409 7
    [p2, p2, p2, p3, p11, p31, p139, p518621183] (by decide +kernel)
private def p589971284795533 := certifyBlock 589971284795533 14
    [p2, p2, p3, p49164273732961] (by decide +kernel)
private def p589971340016977 := certifyBlock 589971340016977 5
    [p2, p2, p2, p2, p3, p15233, p806871239] (by decide +kernel)
private def p589971433924493 := certifyBlock 589971433924493 2
    [p2, p2, p1801, p10453, p7834591] (by decide +kernel)
private def p589971544367377 := certifyBlock 589971544367377 5
    [p2, p2, p2, p2, p3, p149, p659, p125175157] (by decide +kernel)
private def p589971765253193 := certifyBlock 589971765253193 3
    [p2, p2, p2, p7, p7, p29, p31, p1674115699] (by decide +kernel)
private def p589971998306413 := certifyBlock 589971998306413 2
    [p2, p2, p3, p3, p16388111064067] (by decide +kernel)
private def p589972067879261 := certifyBlock 589972067879261 3
    [p2, p2, p5, p11, p127, p1999, p10563121] (by decide +kernel)
private def p589972188305629 := certifyBlock 589972188305629 6
    [p2, p2, p3, p3, p2351, p6970700273] (by decide +kernel)
private def p589972683115033 := certifyBlock 589972683115033 5
    [p2, p2, p2, p3, p7, p41, p85652247839] (by decide +kernel)
private def p589972740520489 := certifyBlock 589972740520489 11
    [p2, p2, p2, p3, p13, p53, p16273, p2192471] (by decide +kernel)
private def p589972752687881 := certifyBlock 589972752687881 3
    [p2, p2, p2, p5, p29, p3187, p12157, p13127] (by decide +kernel)
private def p589972781390617 := certifyBlock 589972781390617 5
    [p2, p2, p2, p3, p3, p3, p13, p2521, p83341637] (by decide +kernel)
private def p589972930519813 := certifyBlock 589972930519813 2
    [p2, p2, p3, p7, p269, p26109618097] (by decide +kernel)
private def p589972932703769 := certifyBlock 589972932703769 3
    [p2, p2, p2, p31, p2378923115741] (by decide +kernel)
private def p589972944871169 := certifyBlock 589972944871169 3
    [p2, p2, p2, p2, p2, p2, p2, p2, p41, p137273, p409471] (by decide +kernel)
private def p589972959222533 := certifyBlock 589972959222533 2
    [p2, p2, p31, p4757846445343] (by decide +kernel)
private def p589973163573293 := certifyBlock 589973163573293 2
    [p2, p2, p31, p37, p128590489009] (by decide +kernel)
private def p589973300535137 := certifyBlock 589973300535137 3
    [p2, p2, p2, p2, p2, p7, p31, p84961592819] (by decide +kernel)
private def p589973550123961 := certifyBlock 589973550123961 7
    [p2, p2, p2, p3, p3, p5, p17, p241, p400003763] (by decide +kernel)
private def p589973713604641 := certifyBlock 589973713604641 13
    [p2, p2, p2, p2, p2, p3, p3, p5, p409703967781] (by decide +kernel)
private def p589973768826181 := certifyBlock 589973768826181 10
    [p2, p2, p3, p5, p43, p1013, p2887, p78191] (by decide +kernel)
private def p589973905788089 := certifyBlock 589973905788089 3
    [p2, p2, p2, p112979, p652747309] (by decide +kernel)
private def p589973920139453 := certifyBlock 589973920139453 3
    [p2, p2, p19, p31, p250413378667] (by decide +kernel)
private def p589973989712381 := certifyBlock 589973989712381 2
    [p2, p2, p5, p7, p13, p31, p41, p255044479] (by decide +kernel)
private def p589974014047321 := certifyBlock 589974014047321 13
    [p2, p2, p2, p3, p3, p3, p5, p7, p3907, p19974121] (by decide +kernel)
private def p589974016231189 := certifyBlock 589974016231189 2
    [p2, p2, p3, p3, p3, p37, p1061, p7757, p17939] (by decide +kernel)
private def p589974222766057 := certifyBlock 589974222766057 5
    [p2, p2, p2, p3, p19, p41, p89, p2039, p173891] (by decide +kernel)
private def p589974263636249 := certifyBlock 589974263636249 3
    [p2, p2, p2, p251, p8623, p34073047] (by decide +kernel)
private def p589974316673933 := certifyBlock 589974316673933 2
    [p2, p2, p41, p2089, p1722070067] (by decide +kernel)
private def p589974427117057 := certifyBlock 589974427117057 5
    [p2, p2, p2, p2, p2, p2, p2, p2, p2, p3, p271, p10631, p133321] (by decide +kernel)
private def p589974537560197 := certifyBlock 589974537560197 2
    [p2, p2, p3, p811, p45569, p1330337] (by decide +kernel)
private def p589974741911297 := certifyBlock 589974741911297 3
    [p2, p2, p2, p2, p2, p2, p2, p2, p7, p1033, p3187, p100003] (by decide +kernel)
private def p589975071056989 := certifyBlock 589975071056989 2
    [p2, p2, p3, p23, p61027, p35026969] (by decide +kernel)
private def p589975277592013 := certifyBlock 589975277592013 5
    [p2, p2, p3, p13, p1223, p3092308099] (by decide +kernel)
private def p589975279775857 := certifyBlock 589975279775857 15
    [p2, p2, p2, p2, p3, p3, p13, p179, p32609, p53993] (by decide +kernel)
private def p589975320646093 := certifyBlock 589975320646093 2
    [p2, p2, p3, p49164610053841] (by decide +kernel)
private def p589975334997469 := certifyBlock 589975334997469 6
    [p2, p2, p3, p7, p7, p404123, p2482807] (by decide +kernel)
private def p589975484127077 := certifyBlock 589975484127077 2
    [p2, p2, p147493871031769] (by decide +kernel)
private def p589975661959469 := certifyBlock 589975661959469 2
    [p2, p2, p7069, p20864891143] (by decide +kernel)
private def p589975664143297 := certifyBlock 589975664143297 5
    [p2, p2, p2, p2, p2, p2, p3, p19, p1229, p131591363] (by decide +kernel)
private def p589976320251481 := certifyBlock 589976320251481 26
    [p2, p2, p2, p3, p5, p23, p213759536323] (by decide +kernel)
private def p589976843765317 := certifyBlock 589976843765317 2
    [p2, p2, p3, p7, p7023533854349] (by decide +kernel)
private def p589976898986989 := certifyBlock 589976898986989 6
    [p2, p2, p3, p3, p31, p52249, p10117957] (by decide +kernel)
private def p589976939857297 := certifyBlock 589976939857297 5
    [p2, p2, p2, p2, p3, p12291186247027] (by decide +kernel)
private def p589976980727609 := certifyBlock 589976980727609 3
    [p2, p2, p2, p67, p109, p211, p397, p120551] (by decide +kernel)
private def p589976995078973 := certifyBlock 589976995078973 3
    [p2, p2, p29, p691, p7360359737] (by decide +kernel)
private def p589977076819601 := certifyBlock 589977076819601 3
    [p2, p2, p2, p2, p5, p5, p7211, p204540659] (by decide +kernel)
private def p589977350744269 := certifyBlock 589977350744269 2
    [p2, p2, p3, p2029, p3947, p6139103] (by decide +kernel)
private def p589977473355289 := certifyBlock 589977473355289 7
    [p2, p2, p2, p3, p3, p109, p75175519031] (by decide +kernel)
private def p589977585982417 := certifyBlock 589977585982417 10
    [p2, p2, p2, p2, p3, p181, p16519, p4110853] (by decide +kernel)
private def p589977626852749 := certifyBlock 589977626852749 2
    [p2, p2, p3, p49164802237729] (by decide +kernel)
private def p589977763815133 := certifyBlock 589977763815133 6
    [p2, p2, p3, p3, p7, p11, p19, p11201825849] (by decide +kernel)

private def witnesses : List Prime :=
  [p589966698930689, p589966809373189, p589966850243077, p589967167219289, p589967179386449,
   p589967398087373, p589967590269773, p589967796803557, p589967496362737, p589967537232649,
   p589968181168517, p589968207687121, p589968291611137, p589968457275097, p589968635106293,
   p589968800770301, p589968949898821, p589969005120161, p589969031638793, p589969113378781,
   p589969142081477, p589969168600121, p589969360782817, p589969389485521, p589969581668249,
   p589969459058249, p589969514279617, p589969732980997, p589969761683741, p589969910812421,
   p589970062125209, p589970102995237, p589970170383961, p589970268659413, p589970475193657,
   p589970556933733, p589970653025189, p589970667376561, p589970722597981, p589970898245537,
   p589970926948241, p589971010872409, p589971284795533, p589971340016977, p589971433924493,
   p589971544367377, p589971765253193, p589971998306413, p589972067879261, p589972188305629,
   p589972683115033, p589972752687881, p589972930519813, p589972944871169, p589972740520489,
   p589972781390617, p589972932703769, p589972959222533, p589973163573293, p589973300535137,
   p589973550123961, p589973713604641, p589973768826181, p589973905788089, p589973920139453,
   p589973989712381, p589974016231189, p589974014047321, p589974222766057, p589974263636249,
   p589974427117057, p589974316673933, p589974537560197, p589974741911297, p589975071056989,
   p589975277592013, p589975484127077, p589975320646093, p589975664143297, p589975661959469,
   p589975279775857, p589975334997469, p589976320251481, p589976843765317, p589976898986989,
   p589976939857297, p589976980727609, p589976995078973, p589977076819601, p589977350744269,
   p589977473355289, p589977585982417, p589977626852749, p589977763815133]

private def batches : List Nat :=
  [0x2000014800000800000a000002000032800000800000a00000201d7da800000800000a000002562bea800000800001a00000200002c8000008067baa00000200000280000080000060000020000028000008000022000002000001800000800001a000002,
   0x3fd000001000001400000400001d00000100001b40000040000050000010000034000004000005000001000004400000400000000000100078940000040000050000010000044000004000007000001000000c0000040000050000010000034000004000003,
   0x20000028000008000022000002000014800000800001a000002000002800000800001a000002000002800000800000000000200004e800000800000a0000020000b08000008000006000002000000000000800000a00000200000180000080007a2000002,
   0x500000100000a4000004000049000001000003400000400000b00000100000140000040007790000010000014000004000035000001000001400000400000700000100000440000040001fd000001000000c0000040000050000010000194000004000003,
   0x200000280000080013b2000002000000000000800011200000200000280000080000000000020000ba800000800000a0000020000028000008000baa0000027c9ad88000008000006000002000002800000800002200000200000180000080000da000002,
   0xd00000100000140000040000290000010118b640000040000050000010000904000004000011000001000045400000400000500000100000340000040000ad0000010000094000004000005000001000000c0000040000350000010000014000004000003,
   0x2000000000000800000a0000020000e6800000800000a000002003f30800000800006a000002000024800000800000a00000200000280000080000000000020000068000008000006000002000012800000800001a000002000001800000800000a000002,
   0x1d00000100004640000040000050000010000014000004000000000001000009400000400069d000001000001400000400001d00000100000140000040094690000010000014000004000000000001000000c00000414217d0000010000034000004000003,
   0x2023c848000008000052000002000002800000800002200000200000680000080000da0000020000028000008000022000002000038800000800000a000002000030800000800000600000200551c8000008001312000002000001800000800000a000002,
   0x890000010000044000004000005000001000001400000400000d00000100000940000040000050000010000034000004000c61000001000237400000400000500000100008e4000004000005000001000000c0000040000000000010000014000004000003,
   0x20000b0800000800000a000002000006800000800000a00000200000e800000800000a000002000003800000801258a00000200000b80000080016a20000020000028000008000006000002000002800000800004a0000020000018000008000b02000002,
   0x9d000001000001400000400055d0000010000000000004000005000001002218400000400000500000100000940000040000110000010000034000004000005000001000003400000400000d000001000000c000004000005000001000002c000004000003,
   0x20000028000008000022000002000014800000800006a00000200000280000080000220000020000028000008000000000002000006800000800000a000002000a92800000800000600000200002c800000800000a0000020000018000008000000000002,
   0x5000001000096400000400003d00000100003940000040000110000010000014000004000000000001000001400000401a3b1000001000001400000400044500000100002240000041b756d000001000000c0000040000050000010000044000004000003,
   0x2000002800000800000000000200000680000080a5b7a000002000002800000800001a000002000006800000800000a000002000002800000800016a000002000ecc8000008000006000002000002800000800015a00000200000180000080000ca000002,
   0x10000014000004000199000001000004400000400000500000113368640000040000250000010000074000004000005000001000639400000403a2f100000100023a4000004000005000001000000c0000040013490000010000014000004000003,
   0x2000008800000800000a00000201bdd0800000800000a0000020000068000008000092000002000012800000800000a00000200000280000080016ba00000200000880000080000060000020000068000008006242000002000001800000800000a000002,
   0x1d00000100000f4000004000005000001000001400000400000000000100409c40000040000e5000001000001400000400000000000100000140000040000070000010000014000004000011000001000000c0000040000000000010000224000004000003,
   0x2000140800000800006a000002000002800000800003a0000020000000000008000ba20000020000028000008000022000002000000000000800000a0000020000000000008000006000002000006800000800003a000002000001800000800000a000002,
   0xd000001000001c00000400000500000100000140000040002650000010000254000004000005000001004590400000400000d0000010d7eec40000040000050000010000b14000004000005000001000000c0000040000490000010000014000004000003,
   0x2000000000000800000a0000020000a8800000800000a000002000008800000800000a000002000000000000800004a00000201fb30800000800003a000002000002800000800000600000200000280000080000000000020000018000008000000000002,
   0x154100000100000140000040000250000010000034000004000005000001000004400000400000500000100000f400000400000000000100016640000040000050000010000704000004000011000001000000c00000400000500000100000a4000004000003,
   0x200000280000080017ba000002000008800000800001a00000200000280000080000000000020000028000008000000000002000008800000800000a0000020000a88000008000006000002000326800000800000a000002000001800000800000e000002,
   0x5000001000011c00000400001d000001000000000000400006d000001000001400000400001d000001000001400000400000d0000010000014000004000071000001000003400000400000d000001000000c0000040000050000010000164000004000003,
   0x2000002800000800001a000002000000000000800013a0000020000028000008000092000002000003800000800000a000002000002800000800001a00000209e5e680000080000060000020000028000009ac0cba000002000001800000800004a000002,
   0x110000010000014000004000053000001000005c00000400000500000100000000000040000490000010000044000004000005000001000025400000400000d00000100000a4000004000005000001000000c0000040000000000010000014000004000003,
   0x2000012800000800000a000002000008800000800000a000002000003800000800060200000200001a800000800000a0000020000028000008005572000002000056800000800000600000200000000000080017ea000002000001800000800000a000002,
   0x5ad000001000025400000400000500000100000140000040082fd000001000003400000400000000000100000140000040000e50000010000014000004005e3100000100000140000040006a1000001000000c0000040000110000010000034000004000003,
   0x20000000000008000000000002000002800000800001a000002000008800000800001a000002000002800000800018a000002001482800000800000a00000200000e8000008000006000002000000000000800001a000002000001800000800000a000002,
   0x25000001000564400000400000500000100000140000040002dd0000013c05e64000004000005000001000007400000401c17100000100000440000040000050000010000000000004000005000001000000c0000040000b50000010000014000004000003,
   0x2000bae800000800000a000002000000000000800000a000002000000000000800000a00000200003680000080000b200000200000680000080002c200000200000280000080000060000020000028000008000052000002000001800000800003a000002,
   0xd00000100000140000040002c50000010000074000004000005000001000012400000400000500000100b5c0400000402293d00000100000340000040000050000010000000000004000029000001000000c00000400000500000100085f4000004000003,
   0x2000002800000800027a00000200001a800000800124a000002000002800000861a902000002000002800000800117a00000200000e800000800000a000002000006800000800000600000216c8d4800000800000a0000020000018000008000022000002,
   0x5000001000001c00000400000d000001000004400000436d6c900000100000140000040000000000010000014000004000095000001000001400000400006500000100044e4000004000000000001000000c000004000005000001000002c000004000003,
   0x2000002800000800003a00000200001280000080009620000020000028000008331f5a000002000024800000800000a000002000002800000800000000000200001280000080000060000020000028000008000022000002000001800000800001a000002,
   0x13d000001000001400000402be6500000102d0cf40000040000050000010000074000004000641000001000003400000400000500000100002d40000040002810000010000044000004000005000001000000c0000040000000000010000014000004000003,
   0x200004a800000800000a000002000006800000800000a0000023c80308000008000aba000002000000000000800000a00000200000280000080000220000020000068000008000006000002000012800000800030a000002000001800000800000a000002,
   0x209000001000031400000400000500000100000140000040003d100000100012a4000004000035000001000001400000400001d00000100000140000040000e5000001000001400000400000d000001000000c00000400006d0000010000824000004000003,
   0x2000006800000800039a000002000002800000800004a0000020038ac800000800000000000200000280000080146aa000002000006800000800000a00000200007880000080000060000020000000000008000022000002000001800000800000a000002,
   0x228550000010000044000004000005000001000001400000400001d0000010000000000004000005000001001d6240000040012d100000100004e400000400000500000100417d4000004000005000001000000c00000400000d0000010000014000004000003,
   0x200000e800000800000a000002000006800000800000a000002000003800000800000a000002000006800000800003a00000200001a8000008000016000002000002800000800000600000200000280000080000520000020000018000008000022000002,
   0x3500000100000140000047a5d110000010000494000004000005000001000022400000400000500000100001b40000040001fd000001000016400000400000500000100004f4000004000025000001000000c0000040000050000010000fc4000004000003,
   0x200000280000080b2202000002000044800000800002200000200000280000080001d2000002000002800000800001a000002000012800000800000a0000020000148000008000006000002000006800000800000a0000020000018000008077d52000002,
   0x5000001000004400000400000d000001000585400000400001d00000100000140000040000000000010000014000004000000000001000001400000400000d0000010000000000004000007000001000000c0000040000050000010000000000004000003,
   0x200000280000080000000000020000000000008000000000002000002800000800000000000200b478800000800000a000002000002800000800001a000002000008800000800000600000200000280000080006e200000200000180000080004d2000002,
   0xd00000100000140000040001a5000001002253400000400000500000100001640000040001150000010001604000004000005000001000007400000400000700000100000a4000004000005000001000000c0000040000110000010000014000004000003,
   0x20000e0800000800000a000002000032800000800000a0000020009ce80000080000220000020003bc800000800000a00000200000280000080000000000020004708000008000006000002000024800000800003a000002000001800000800000a000002,
   0x1145000001000001c000004000005000001000001400000400000b000001000007400000400000d00000100000140000040006d900000100000140000040000000000010000014000004006e29000001000000c00000400000d0000010000044000004000003,
   0x2000000000000800003a000002000002800000800001a0000020000128000008000022000002000002800000a7b6f1200000200a398800000800000a000002035480800000800000600000200000880000080000da000002000001800000800000a000002,
   0x67510000010a6e76400000400000500000100000140000040000490000010000034000004000005000001001b0d400000400000d00000100003940000040000050000010000034000004000005000001000000c0000040000250000010000014000004000003,
   0x2000008800000800000a00000200001e800000800000a000002000150800000800000a0000020000128000008000000000002000284800000800001a00000200000280000080000060000020000028000008000000000002000001800000800000e000002,
   0x1000001400000400076d00000100000740000040000050000010000634000004000005000001000000000000400000000000100000a400000400000500000100000f4000004000011000001000000c00000400000500000100000d4000004000003,
   0x2000002800000800001a00000223ad44800000800004a0000020000028000008000052000002000002800000800001a00000200009e800000800000a0000020000000000008000006000002000000000000800000a000002000001800000800001a000002,
   0x5000001000000000000400001100000100013f40000047879fd00000100000140000040000000000010000014000004000101000001000001400000400001d0000010000394000004000059000001000000c0000040000050000010000034000004000003,
   0x200000280000080410ba0000023fc02c800000800001a000002000002800000800001a000002000006800000800000a000002000002800000800000000000200005a8000008000006000002000002800000800001a000002000001800000800045a000002,
   0x14bd00000100000140000040000000000010000034000004000005000001000004400000400001100000100000940000040000050000015125a540000040000c5000001019e304000004000005000001000000c0000040000000000010000014000004000003,
   0x2020d56800000800000a000002000008800000800000a000002000216800000800003a000002002358800000800000a00000200000280000080002a2000002057530800000800000600000200529a8000008009472000002000001800000800000a000002,
   0xd00000100000340000040000050000010000014000004001675000001000012400000424b68d000001000001400000400002900000100000140000040000000000010000014000004000007000001000000c00000400035900000100120f4000004000003,
   0x200003880000080dd4b2000002000002800000800006a000002000060800000800013a0000020000028000008000b5a000002000030800000800000a0000020000068000008000006000002000008800000800001a000002000001800000800000a000002,
   0x110000010000db40000040000050000010000014000004000071000001000000000000400000500000100000340000040000250000010025e940000040000050000010004274000004000005000001000000c0000040018350000010000014000004000003,
   0x2000000000000800000a000002000008800000800000a000002000006800000800000a0000020050ba800000800005200000200004a80000080121820000020000028000008000006000002000002800000880f3d2000002000001800000800001a000002,
   0x2500000100000140000040000f100000100004340000040000050000010000044000004000005000001000003400000400004900000100038740000040000050000010000000000004000000000001000000c0000040000050000010000000000004000003,
   0x2000002800000800012a00000200000680000080000c2000002000002800000800015a000002000002800000800003a000002000000000000800000a000002000006800000800000600000200001e800000800000a00000200000180000096c8302000002,
   0x500000100001c400000400001100000100004040000040000000000010000014000004000000000001000001400000400006d0000010000014000004000035000001000003400000400000d000001000000c0000040000050000010000074000004000003,
   0x200000280000080f193a000002000078800000800003a00000200000280000080070fa0000027cbfc8800000800000a0000020000028000009073b2200000200009c8000008000006000002000002800000800013a000002000001800000800000e000002,
   0x1d000001000001400000400003d0000010002f8400000400000500000100001b400000400003d00000100023a4000004000005000001000004400000400074500000100000d4000004000005000001000000c00000400000d0000010000014000004000003,
   0x2000008800000800000a000002000006800000800000a0000020001f2800000800001a000002000003800000800000a000002000002800000800052a000002001f86800000800000600000200004a8000009497722000002000001800000800000a000002,
   0x16c990000010000074000004000005000001000001400000400000d0000010000be4000004004c0d000001000001400000400002900000100000140000040000250000010000014000004000061000001000000c0000040000250000010000724000004000003,
   0x200008680000080000c2000002000002800000809535a00000200000380000080004d2000002000002800000800001a00000200004a800000800000a00000200000000000080000060000020000068000008000022000002000001800000800000a000002,
   0xeb9000001000cde4000004000005000001000001400000400000b00000100000a4000004000005000001000004400000400003d0000010020ac40000040000050000010000044000004000005000001000000c000004005c050000010000014000004000003,
   0x20000e6800000800000a000002000d44800000800000a000002000062800000800000a0000023ddbdc800000813715200000200000e800000800001a00000200000280000080000060000020000028000008000baa000002000001800000800022a000002,
   0xd0000010000014000004000000000001000005c000004000005000001035e694000004000005000001000016400000400000d00000100012740000040000050000010000044000004000007000001000000c0000040000050000010000874000004000003,
   0x2000002800000800000000000200000000000093e2ed200000200000280000080000520000020000028000008000000000002000008800000800000a0000020000448000008000006000002000000000000800000a00000200000180000080002ba000002,
   0x500000100000440000040000710000010000034000004021401000001000001400000400000d0000010000014000004000000000001000001400000400000700000100001240000040001c9000001000000c0000040000050000010000184000004000003,
   0x20000028000008000322000002000038800000800001a000002000002800000a8e9a9a0000020000b0800000800000a000002000002800000800020200000200000e8000008000006000002000002800000800006a0000020000018000008000022000002,
   0x1d00000100000140000040e6e4500000100000d40000040000050000010000034000004058e610000011876ad4000004000005000001000000000000406afe10000010000034000004000005000001000000c0000040006f10000010000014000004000003,
   0x2000000000000800000a000002000024800000800000a00000200001e80000080052d2000002000bdc800000800000a000002000002800000800001a0000020000000000008000006000002000056800000800003a000002000001800000800000a000002,
   0x16d9000001000004400000400000500000100000140000040000250000010001bf40000040003b90000010000014000004000061000001000001400000400000d0000010000014000004000000000001000000c000004000065000001000002c000004000003,
   0x100000080000040000020000010000008000004000002000001000000800000400000200000100000080000040000020000010000008000004000002000002000008800000400000200000100000000000080000b2000002000001800000800000a000002,
   0x100000080000040000020000010000008000004000002000001000000800000400000200000100000080000040000020000010000008000004000002000001000000800000400000200000100000080000040000020000010000008000004000002000001,
   0x100000080000040000020000010000008000004000002000001000000800000400000200000100000080000040000020000010000008000004000002000001000000800000400000200000100000080000040000020000010000008000004000002000001,
   0x100000080000040000020000010000008000004000002000001000000800000400000200000100000080000040000020000010000008000004000002000001000000800000400000200000100000080000040000020000010000008000004000002000001,
   0x100000080000040000020000010000008000004000002000001000000800000400000200000100000080000040000020000010000008000004000002000001000000800000400000200000100000080000040000020000010000008000004000002000001,
   0x100000080000040000020000010000008000004000002000001000000800000400000200000100000080000040000020000010000008000004000002000001000000800000400000200000100000080000040000020000010000008000004000002000001,
   0x100000080000040000020000010000008000004000002000001000000800000400000200000100000080000040000020000010000008000004000002000001000000800000400000200000100000080000040000020000010000008000004000002000001,
   0x100000080000040000020000010000008000004000002000001000000800000400000200000100000080000040000020000010000008000004000002000001000000800000400000200000100000080000040000020000010000008000004000002000001,
   0x100000080000040000020000010000008000004000002000001000000800000400000200000100000080000040000020000010000008000004000002000001000000800000400000200000100000080000040000020000010000008000004000002000001,
   0x100000080000040000020000010000008000004000002000001000000800000400000200000100000080000040000020000010000008000004000002000001000000800000400000200000100000080000040000020000010000008000004000002000001,
   0x100000080000040000020000010000008000004000002000001000000800000400000200000100000080000040000020000010000008000004000002000001000000800000400000200000100000080000040000020000010000008000004000002000001]

private theorem checked : Strip.Exact location rows left .right :=
  Strip.coverage (ws := batches) (cs := witnesses) box
    (by decide +kernel) (by decide +kernel)

theorem counts :
    Counts (Strip.StripPrime left .right) 94 ∧
    Counts (Strip.StripPrime right .left) 94 := by
  have h := Strip.count checked injective (by decide +kernel) (n := 94) (by decide +kernel)
  refine ⟨h,?_⟩
  unfold Strip.StripPrime at *
  rw [← shell.graph.shared_strip shell.valid opposite]
  exact h

theorem ordered :
    ports.length = 17 ∧ Strip.Ordered left .right ports ∧ Strip.Ordered right .left ports := by
  have first : Strip.Ordered left .right ports :=
    Strip.ordered checked (by decide +kernel) (by decide +kernel)
  exact ⟨by decide,first,Strip.facing opposite first⟩

/-- The shared entries on both faces. Subtract one from the
    port numbers in the paper to index a Lean list. -/
theorem positions :
    ports[3]? = some gate4.members ∧ ports[4]? = some gate5.members ∧
    ports[9]? = some gate10.members ∧ ports[10]? = some gate11.members ∧
    ports[12]? = some gate13.members :=
  ⟨Strip.position (port := gate4.west) (pred := Strip.members location (rows[3]'(by decide)))
      ordered.2.1 rfl gate4.start (by unfold Strip.members; decide +kernel),
   Strip.position (port := gate5.west) (pred := Strip.members location (rows[4]'(by decide)))
      ordered.2.1 rfl gate5.start (by unfold Strip.members; decide +kernel),
   Strip.position (port := gate10.west) (pred := Strip.members location (rows[9]'(by decide)))
      ordered.2.1 rfl gate10.start (by unfold Strip.members; decide +kernel),
   Strip.position (port := gate11.west) (pred := Strip.members location (rows[10]'(by decide)))
      ordered.2.1 rfl gate11.start (by unfold Strip.members; decide +kernel),
   Strip.position (port := gate13.west) (pred := Strip.members location (rows[12]'(by decide)))
      ordered.2.1 rfl gate13.start (by unfold Strip.members; decide +kernel)⟩

end TileOp.TwoFarm.Ports
