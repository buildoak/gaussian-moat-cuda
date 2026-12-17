import TileOp.CarryPair
import TileOp.TwoFarmStrip
import TileOp.TwoFarmPrime

/-!
# Port three at the 48-bit carry

The 114 primes in the strip centred at y = 16775168 form 13
components. Scan x first, then y. The third component is the
isolated pair P and Q on each of the two opposing faces.
-/

namespace TileOp.CarryPair.Ports
open Radial OctantCount Lucas
open Source34 (shell)
open TileOp.TwoFarm
set_option Elab.async false
set_option maxRecDepth 4096

private def location (i : Nat) : Point :=
  (262139 + (i/11 : Nat), 16775163 + (i%11 : Nat))

private theorem injective (i j : Nat) (h : location i = location j) : i = j := by
  simp only [location,Prod.mk.injEq] at h
  omega

private theorem box (p : Point) :
    shell.graph.strip lower .top p ↔ ∃ i, i < 2937 ∧ location i = p := by
  rw [strip_box]
  constructor
  · intro h
    refine ⟨(p.1-262139).toNat * 11 + (p.2-16775163).toNat,by omega,?_⟩
    apply Prod.ext <;> simp only [location] <;> omega
  · rintro ⟨i,lt,rfl⟩
    simp only [location]
    omega

/-! ## Indices in a spanning order inside each component -/

private def rows : Strip.Rows :=
  [[15, 49, 67, 85, 95, 111, 121, 117, 163, 171, 207, 211, 235, 237, 263, 243, 303, 329, 333, 373, 415, 439, 461],
   [409, 451, 465, 477],
   [663, 675],
   [755, 763, 771, 781],
   [841, 897, 931, 959, 975, 981, 993, 1009, 1033, 1061, 1065, 1093, 1121, 1149, 1167, 1183, 1225],
   [1293, 1335, 1371, 1381, 1413, 1459, 1467, 1473, 1497],
   [1559, 1589, 1619, 1639, 1665, 1673, 1683, 1711, 1671, 1745, 1747, 1759, 1785, 1811, 1771, 1783, 1795],
   [1877, 1887],
   [1963, 1965, 1971, 2005, 2013, 2037, 2059, 2105, 2143, 2161],
   [2221],
   [2299, 2343, 2379, 2339, 2437, 2385, 2463, 2477, 2505, 2531, 2533, 2567, 2597, 2615, 2625, 2665, 2675],
   [2757, 2779, 2785, 2821, 2773, 2845],
   [2911, 2929]]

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
private def p191 := certifyBlock 191 19 [p2, p5, p19] (by decide +kernel)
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
private def p281 := certifyBlock 281 3 [p2, p2, p2, p5, p7] (by decide +kernel)
private def p283 := certifyBlock 283 3 [p2, p3, p47] (by decide +kernel)
private def p293 := certifyBlock 293 2 [p2, p2, p73] (by decide +kernel)
private def p307 := certifyBlock 307 5 [p2, p3, p3, p17] (by decide +kernel)
private def p313 := certifyBlock 313 10 [p2, p2, p2, p3, p13] (by decide +kernel)
private def p317 := certifyBlock 317 2 [p2, p2, p79] (by decide +kernel)
private def p331 := certifyBlock 331 3 [p2, p3, p5, p11] (by decide +kernel)
private def p337 := certifyBlock 337 10 [p2, p2, p2, p2, p3, p7] (by decide +kernel)
private def p347 := certifyBlock 347 2 [p2, p173] (by decide +kernel)
private def p349 := certifyBlock 349 2 [p2, p2, p3, p29] (by decide +kernel)
private def p353 := certifyBlock 353 3 [p2, p2, p2, p2, p2, p11] (by decide +kernel)
private def p359 := certifyBlock 359 7 [p2, p179] (by decide +kernel)
private def p367 := certifyBlock 367 6 [p2, p3, p61] (by decide +kernel)
private def p373 := certifyBlock 373 2 [p2, p2, p3, p31] (by decide +kernel)
private def p379 := certifyBlock 379 2 [p2, p3, p3, p3, p7] (by decide +kernel)
private def p383 := certifyBlock 383 5 [p2, p191] (by decide +kernel)
private def p389 := certifyBlock 389 2 [p2, p2, p97] (by decide +kernel)
private def p397 := certifyBlock 397 5 [p2, p2, p3, p3, p11] (by decide +kernel)
private def p401 := certifyBlock 401 3 [p2, p2, p2, p2, p5, p5] (by decide +kernel)
private def p419 := certifyBlock 419 2 [p2, p11, p19] (by decide +kernel)
private def p421 := certifyBlock 421 2 [p2, p2, p3, p5, p7] (by decide +kernel)
private def p431 := certifyBlock 431 7 [p2, p5, p43] (by decide +kernel)
private def p433 := certifyBlock 433 5 [p2, p2, p2, p2, p3, p3, p3] (by decide +kernel)
private def p443 := certifyBlock 443 2 [p2, p13, p17] (by decide +kernel)
private def p449 := certifyBlock 449 3 [p2, p2, p2, p2, p2, p2, p7] (by decide +kernel)
private def p457 := certifyBlock 457 13 [p2, p2, p2, p3, p19] (by decide +kernel)
private def p461 := certifyBlock 461 2 [p2, p2, p5, p23] (by decide +kernel)
private def p467 := certifyBlock 467 2 [p2, p233] (by decide +kernel)
private def p487 := certifyBlock 487 3 [p2, p3, p3, p3, p3, p3] (by decide +kernel)
private def p491 := certifyBlock 491 2 [p2, p5, p7, p7] (by decide +kernel)
private def p503 := certifyBlock 503 5 [p2, p251] (by decide +kernel)
private def p509 := certifyBlock 509 2 [p2, p2, p127] (by decide +kernel)
private def p521 := certifyBlock 521 3 [p2, p2, p2, p5, p13] (by decide +kernel)
private def p541 := certifyBlock 541 2 [p2, p2, p3, p3, p3, p5] (by decide +kernel)
private def p547 := certifyBlock 547 2 [p2, p3, p7, p13] (by decide +kernel)
private def p563 := certifyBlock 563 2 [p2, p281] (by decide +kernel)
private def p577 := certifyBlock 577 5 [p2, p2, p2, p2, p2, p2, p3, p3] (by decide +kernel)
private def p599 := certifyBlock 599 7 [p2, p13, p23] (by decide +kernel)
private def p601 := certifyBlock 601 7 [p2, p2, p2, p3, p5, p5] (by decide +kernel)
private def p607 := certifyBlock 607 3 [p2, p3, p101] (by decide +kernel)
private def p617 := certifyBlock 617 3 [p2, p2, p2, p7, p11] (by decide +kernel)
private def p619 := certifyBlock 619 2 [p2, p3, p103] (by decide +kernel)
private def p641 := certifyBlock 641 3 [p2, p2, p2, p2, p2, p2, p2, p5] (by decide +kernel)
private def p653 := certifyBlock 653 2 [p2, p2, p163] (by decide +kernel)
private def p659 := certifyBlock 659 2 [p2, p7, p47] (by decide +kernel)
private def p661 := certifyBlock 661 2 [p2, p2, p3, p5, p11] (by decide +kernel)
private def p683 := certifyBlock 683 5 [p2, p11, p31] (by decide +kernel)
private def p701 := certifyBlock 701 2 [p2, p2, p5, p5, p7] (by decide +kernel)
private def p719 := certifyBlock 719 11 [p2, p359] (by decide +kernel)
private def p727 := certifyBlock 727 5 [p2, p3, p11, p11] (by decide +kernel)
private def p733 := certifyBlock 733 6 [p2, p2, p3, p61] (by decide +kernel)
private def p739 := certifyBlock 739 3 [p2, p3, p3, p41] (by decide +kernel)
private def p743 := certifyBlock 743 5 [p2, p7, p53] (by decide +kernel)
private def p751 := certifyBlock 751 3 [p2, p3, p5, p5, p5] (by decide +kernel)
private def p761 := certifyBlock 761 6 [p2, p2, p2, p5, p19] (by decide +kernel)
private def p769 := certifyBlock 769 11 [p2, p2, p2, p2, p2, p2, p2, p2, p3] (by decide +kernel)
private def p773 := certifyBlock 773 2 [p2, p2, p193] (by decide +kernel)
private def p797 := certifyBlock 797 2 [p2, p2, p199] (by decide +kernel)
private def p809 := certifyBlock 809 3 [p2, p2, p2, p101] (by decide +kernel)
private def p811 := certifyBlock 811 3 [p2, p3, p3, p3, p3, p5] (by decide +kernel)
private def p829 := certifyBlock 829 2 [p2, p2, p3, p3, p23] (by decide +kernel)
private def p839 := certifyBlock 839 11 [p2, p419] (by decide +kernel)
private def p857 := certifyBlock 857 3 [p2, p2, p2, p107] (by decide +kernel)
private def p863 := certifyBlock 863 5 [p2, p431] (by decide +kernel)
private def p877 := certifyBlock 877 2 [p2, p2, p3, p73] (by decide +kernel)
private def p883 := certifyBlock 883 2 [p2, p3, p3, p7, p7] (by decide +kernel)
private def p911 := certifyBlock 911 17 [p2, p5, p7, p13] (by decide +kernel)
private def p937 := certifyBlock 937 5 [p2, p2, p2, p3, p3, p13] (by decide +kernel)
private def p953 := certifyBlock 953 3 [p2, p2, p2, p7, p17] (by decide +kernel)
private def p971 := certifyBlock 971 6 [p2, p5, p97] (by decide +kernel)
private def p983 := certifyBlock 983 5 [p2, p491] (by decide +kernel)
private def p997 := certifyBlock 997 7 [p2, p2, p3, p83] (by decide +kernel)
private def p1019 := certifyBlock 1019 2 [p2, p509] (by decide +kernel)
private def p1031 := certifyBlock 1031 14 [p2, p5, p103] (by decide +kernel)
private def p1049 := certifyBlock 1049 3 [p2, p2, p2, p131] (by decide +kernel)
private def p1093 := certifyBlock 1093 5 [p2, p2, p3, p7, p13] (by decide +kernel)
private def p1103 := certifyBlock 1103 5 [p2, p19, p29] (by decide +kernel)
private def p1109 := certifyBlock 1109 2 [p2, p2, p277] (by decide +kernel)
private def p1123 := certifyBlock 1123 2 [p2, p3, p11, p17] (by decide +kernel)
private def p1129 := certifyBlock 1129 11 [p2, p2, p2, p3, p47] (by decide +kernel)
private def p1151 := certifyBlock 1151 17 [p2, p5, p5, p23] (by decide +kernel)
private def p1217 := certifyBlock 1217 3 [p2, p2, p2, p2, p2, p2, p19] (by decide +kernel)
private def p1229 := certifyBlock 1229 2 [p2, p2, p307] (by decide +kernel)
private def p1249 := certifyBlock 1249 7 [p2, p2, p2, p2, p2, p3, p13] (by decide +kernel)
private def p1277 := certifyBlock 1277 2 [p2, p2, p11, p29] (by decide +kernel)
private def p1279 := certifyBlock 1279 3 [p2, p3, p3, p71] (by decide +kernel)
private def p1283 := certifyBlock 1283 2 [p2, p641] (by decide +kernel)
private def p1319 := certifyBlock 1319 13 [p2, p659] (by decide +kernel)
private def p1367 := certifyBlock 1367 5 [p2, p683] (by decide +kernel)
private def p1373 := certifyBlock 1373 2 [p2, p2, p7, p7, p7] (by decide +kernel)
private def p1433 := certifyBlock 1433 3 [p2, p2, p2, p179] (by decide +kernel)
private def p1439 := certifyBlock 1439 7 [p2, p719] (by decide +kernel)
private def p1453 := certifyBlock 1453 2 [p2, p2, p3, p11, p11] (by decide +kernel)
private def p1481 := certifyBlock 1481 3 [p2, p2, p2, p5, p37] (by decide +kernel)
private def p1493 := certifyBlock 1493 2 [p2, p2, p373] (by decide +kernel)
private def p1499 := certifyBlock 1499 2 [p2, p7, p107] (by decide +kernel)
private def p1523 := certifyBlock 1523 2 [p2, p761] (by decide +kernel)
private def p1531 := certifyBlock 1531 2 [p2, p3, p3, p5, p17] (by decide +kernel)
private def p1567 := certifyBlock 1567 3 [p2, p3, p3, p3, p29] (by decide +kernel)
private def p1579 := certifyBlock 1579 3 [p2, p3, p263] (by decide +kernel)
private def p1607 := certifyBlock 1607 5 [p2, p11, p73] (by decide +kernel)
private def p1613 := certifyBlock 1613 3 [p2, p2, p13, p31] (by decide +kernel)
private def p1619 := certifyBlock 1619 2 [p2, p809] (by decide +kernel)
private def p1621 := certifyBlock 1621 2 [p2, p2, p3, p3, p3, p3, p5] (by decide +kernel)
private def p1693 := certifyBlock 1693 2 [p2, p2, p3, p3, p47] (by decide +kernel)
private def p1721 := certifyBlock 1721 3 [p2, p2, p2, p5, p43] (by decide +kernel)
private def p1733 := certifyBlock 1733 2 [p2, p2, p433] (by decide +kernel)
private def p1753 := certifyBlock 1753 7 [p2, p2, p2, p3, p73] (by decide +kernel)
private def p1847 := certifyBlock 1847 5 [p2, p13, p71] (by decide +kernel)
private def p1889 := certifyBlock 1889 3 [p2, p2, p2, p2, p2, p59] (by decide +kernel)
private def p1907 := certifyBlock 1907 2 [p2, p953] (by decide +kernel)
private def p1951 := certifyBlock 1951 3 [p2, p3, p5, p5, p13] (by decide +kernel)
private def p1973 := certifyBlock 1973 2 [p2, p2, p17, p29] (by decide +kernel)
private def p2063 := certifyBlock 2063 5 [p2, p1031] (by decide +kernel)
private def p2129 := certifyBlock 2129 3 [p2, p2, p2, p2, p7, p19] (by decide +kernel)
private def p2137 := certifyBlock 2137 10 [p2, p2, p2, p3, p89] (by decide +kernel)
private def p2141 := certifyBlock 2141 2 [p2, p2, p5, p107] (by decide +kernel)
private def p2143 := certifyBlock 2143 3 [p2, p3, p3, p7, p17] (by decide +kernel)
private def p2207 := certifyBlock 2207 5 [p2, p1103] (by decide +kernel)
private def p2213 := certifyBlock 2213 2 [p2, p2, p7, p79] (by decide +kernel)
private def p2269 := certifyBlock 2269 2 [p2, p2, p3, p3, p3, p3, p7] (by decide +kernel)
private def p2273 := certifyBlock 2273 3 [p2, p2, p2, p2, p2, p71] (by decide +kernel)
private def p2297 := certifyBlock 2297 5 [p2, p2, p2, p7, p41] (by decide +kernel)
private def p2309 := certifyBlock 2309 2 [p2, p2, p577] (by decide +kernel)
private def p2399 := certifyBlock 2399 11 [p2, p11, p109] (by decide +kernel)
private def p2411 := certifyBlock 2411 6 [p2, p5, p241] (by decide +kernel)
private def p2467 := certifyBlock 2467 2 [p2, p3, p3, p137] (by decide +kernel)
private def p2477 := certifyBlock 2477 2 [p2, p2, p619] (by decide +kernel)
private def p2551 := certifyBlock 2551 6 [p2, p3, p5, p5, p17] (by decide +kernel)
private def p2647 := certifyBlock 2647 3 [p2, p3, p3, p3, p7, p7] (by decide +kernel)
private def p2677 := certifyBlock 2677 2 [p2, p2, p3, p223] (by decide +kernel)
private def p2699 := certifyBlock 2699 2 [p2, p19, p71] (by decide +kernel)
private def p2749 := certifyBlock 2749 6 [p2, p2, p3, p229] (by decide +kernel)
private def p2879 := certifyBlock 2879 7 [p2, p1439] (by decide +kernel)
private def p2999 := certifyBlock 2999 17 [p2, p1499] (by decide +kernel)
private def p3109 := certifyBlock 3109 6 [p2, p2, p3, p7, p37] (by decide +kernel)
private def p3137 := certifyBlock 3137 3 [p2, p2, p2, p2, p2, p2, p7, p7] (by decide +kernel)
private def p3209 := certifyBlock 3209 3 [p2, p2, p2, p401] (by decide +kernel)
private def p3217 := certifyBlock 3217 5 [p2, p2, p2, p2, p3, p67] (by decide +kernel)
private def p3229 := certifyBlock 3229 6 [p2, p2, p3, p269] (by decide +kernel)
private def p3371 := certifyBlock 3371 2 [p2, p5, p337] (by decide +kernel)
private def p3467 := certifyBlock 3467 2 [p2, p1733] (by decide +kernel)
private def p3499 := certifyBlock 3499 2 [p2, p3, p11, p53] (by decide +kernel)
private def p3571 := certifyBlock 3571 2 [p2, p3, p5, p7, p17] (by decide +kernel)
private def p3593 := certifyBlock 3593 3 [p2, p2, p2, p449] (by decide +kernel)
private def p3823 := certifyBlock 3823 3 [p2, p3, p7, p7, p13] (by decide +kernel)
private def p3919 := certifyBlock 3919 3 [p2, p3, p653] (by decide +kernel)
private def p4003 := certifyBlock 4003 2 [p2, p3, p23, p29] (by decide +kernel)
private def p4127 := certifyBlock 4127 5 [p2, p2063] (by decide +kernel)
private def p4441 := certifyBlock 4441 21 [p2, p2, p2, p3, p5, p37] (by decide +kernel)
private def p4517 := certifyBlock 4517 2 [p2, p2, p1129] (by decide +kernel)
private def p4547 := certifyBlock 4547 2 [p2, p2273] (by decide +kernel)
private def p4567 := certifyBlock 4567 3 [p2, p3, p761] (by decide +kernel)
private def p4597 := certifyBlock 4597 5 [p2, p2, p3, p383] (by decide +kernel)
private def p4603 := certifyBlock 4603 2 [p2, p3, p13, p59] (by decide +kernel)
private def p4639 := certifyBlock 4639 3 [p2, p3, p773] (by decide +kernel)
private def p4799 := certifyBlock 4799 7 [p2, p2399] (by decide +kernel)
private def p4817 := certifyBlock 4817 3 [p2, p2, p2, p2, p7, p43] (by decide +kernel)
private def p4877 := certifyBlock 4877 2 [p2, p2, p23, p53] (by decide +kernel)
private def p4937 := certifyBlock 4937 3 [p2, p2, p2, p617] (by decide +kernel)
private def p5039 := certifyBlock 5039 11 [p2, p11, p229] (by decide +kernel)
private def p5399 := certifyBlock 5399 7 [p2, p2699] (by decide +kernel)
private def p5471 := certifyBlock 5471 7 [p2, p5, p547] (by decide +kernel)
private def p5651 := certifyBlock 5651 2 [p2, p5, p5, p113] (by decide +kernel)
private def p6067 := certifyBlock 6067 2 [p2, p3, p3, p337] (by decide +kernel)
private def p6101 := certifyBlock 6101 2 [p2, p2, p5, p5, p61] (by decide +kernel)
private def p6301 := certifyBlock 6301 10 [p2, p2, p3, p3, p5, p5, p7] (by decide +kernel)
private def p6317 := certifyBlock 6317 2 [p2, p2, p1579] (by decide +kernel)
private def p6353 := certifyBlock 6353 3 [p2, p2, p2, p2, p397] (by decide +kernel)
private def p6397 := certifyBlock 6397 2 [p2, p2, p3, p13, p41] (by decide +kernel)
private def p6491 := certifyBlock 6491 2 [p2, p5, p11, p59] (by decide +kernel)
private def p6961 := certifyBlock 6961 13 [p2, p2, p2, p2, p3, p5, p29] (by decide +kernel)
private def p7333 := certifyBlock 7333 6 [p2, p2, p3, p13, p47] (by decide +kernel)
private def p7549 := certifyBlock 7549 2 [p2, p2, p3, p17, p37] (by decide +kernel)
private def p7829 := certifyBlock 7829 2 [p2, p2, p19, p103] (by decide +kernel)
private def p7879 := certifyBlock 7879 3 [p2, p3, p13, p101] (by decide +kernel)
private def p8081 := certifyBlock 8081 3 [p2, p2, p2, p2, p5, p101] (by decide +kernel)
private def p8263 := certifyBlock 8263 3 [p2, p3, p3, p3, p3, p3, p17] (by decide +kernel)
private def p8501 := certifyBlock 8501 7 [p2, p2, p5, p5, p5, p17] (by decide +kernel)
private def p8941 := certifyBlock 8941 6 [p2, p2, p3, p5, p149] (by decide +kernel)
private def p9091 := certifyBlock 9091 3 [p2, p3, p3, p5, p101] (by decide +kernel)
private def p9257 := certifyBlock 9257 3 [p2, p2, p2, p13, p89] (by decide +kernel)
private def p9293 := certifyBlock 9293 2 [p2, p2, p23, p101] (by decide +kernel)
private def p9601 := certifyBlock 9601 13 [p2, p2, p2, p2, p2, p2, p2, p3, p5, p5] (by decide +kernel)
private def p9697 := certifyBlock 9697 10 [p2, p2, p2, p2, p2, p3, p101] (by decide +kernel)
private def p9767 := certifyBlock 9767 5 [p2, p19, p257] (by decide +kernel)
private def p11801 := certifyBlock 11801 3 [p2, p2, p2, p5, p5, p59] (by decide +kernel)
private def p11863 := certifyBlock 11863 3 [p2, p3, p3, p659] (by decide +kernel)
private def p12043 := certifyBlock 12043 2 [p2, p3, p3, p3, p223] (by decide +kernel)
private def p12391 := certifyBlock 12391 26 [p2, p3, p5, p7, p59] (by decide +kernel)
private def p13249 := certifyBlock 13249 7 [p2, p2, p2, p2, p2, p2, p3, p3, p23] (by decide +kernel)
private def p13367 := certifyBlock 13367 5 [p2, p41, p163] (by decide +kernel)
private def p13411 := certifyBlock 13411 2 [p2, p3, p3, p5, p149] (by decide +kernel)
private def p15307 := certifyBlock 15307 3 [p2, p3, p2551] (by decide +kernel)
private def p16189 := certifyBlock 16189 2 [p2, p2, p3, p19, p71] (by decide +kernel)
private def p16231 := certifyBlock 16231 3 [p2, p3, p5, p541] (by decide +kernel)
private def p16477 := certifyBlock 16477 2 [p2, p2, p3, p1373] (by decide +kernel)
private def p16561 := certifyBlock 16561 7 [p2, p2, p2, p2, p3, p3, p5, p23] (by decide +kernel)
private def p17749 := certifyBlock 17749 2 [p2, p2, p3, p3, p17, p29] (by decide +kernel)
private def p18049 := certifyBlock 18049 13 [p2, p2, p2, p2, p2, p2, p2, p3, p47] (by decide +kernel)
private def p18131 := certifyBlock 18131 7 [p2, p5, p7, p7, p37] (by decide +kernel)
private def p18143 := certifyBlock 18143 5 [p2, p47, p193] (by decide +kernel)
private def p18211 := certifyBlock 18211 7 [p2, p3, p5, p607] (by decide +kernel)
private def p18793 := certifyBlock 18793 5 [p2, p2, p2, p3, p3, p3, p3, p29] (by decide +kernel)
private def p18859 := certifyBlock 18859 2 [p2, p3, p7, p449] (by decide +kernel)
private def p20063 := certifyBlock 20063 5 [p2, p7, p1433] (by decide +kernel)
private def p20807 := certifyBlock 20807 5 [p2, p101, p103] (by decide +kernel)
private def p22469 := certifyBlock 22469 2 [p2, p2, p41, p137] (by decide +kernel)
private def p23059 := certifyBlock 23059 3 [p2, p3, p3, p3, p7, p61] (by decide +kernel)
private def p23291 := certifyBlock 23291 6 [p2, p5, p17, p137] (by decide +kernel)
private def p23603 := certifyBlock 23603 2 [p2, p11801] (by decide +kernel)
private def p24019 := certifyBlock 24019 2 [p2, p3, p4003] (by decide +kernel)
private def p24611 := certifyBlock 24611 13 [p2, p5, p23, p107] (by decide +kernel)
private def p24971 := certifyBlock 24971 2 [p2, p5, p11, p227] (by decide +kernel)
private def p24979 := certifyBlock 24979 2 [p2, p3, p23, p181] (by decide +kernel)
private def p25171 := certifyBlock 25171 3 [p2, p3, p5, p839] (by decide +kernel)
private def p25601 := certifyBlock 25601 3
    [p2, p2, p2, p2, p2, p2, p2, p2, p2, p2, p5, p5] (by decide +kernel)
private def p25969 := certifyBlock 25969 7 [p2, p2, p2, p2, p3, p541] (by decide +kernel)
private def p30689 := certifyBlock 30689 3 [p2, p2, p2, p2, p2, p7, p137] (by decide +kernel)
private def p33353 := certifyBlock 33353 3 [p2, p2, p2, p11, p379] (by decide +kernel)
private def p34961 := certifyBlock 34961 3 [p2, p2, p2, p2, p5, p19, p23] (by decide +kernel)
private def p35449 := certifyBlock 35449 13 [p2, p2, p2, p3, p7, p211] (by decide +kernel)
private def p37879 := certifyBlock 37879 7 [p2, p3, p59, p107] (by decide +kernel)
private def p40343 := certifyBlock 40343 5 [p2, p23, p877] (by decide +kernel)
private def p42821 := certifyBlock 42821 2 [p2, p2, p5, p2141] (by decide +kernel)
private def p43399 := certifyBlock 43399 13 [p2, p3, p3, p2411] (by decide +kernel)
private def p43597 := certifyBlock 43597 2 [p2, p2, p3, p3, p7, p173] (by decide +kernel)
private def p44179 := certifyBlock 44179 2 [p2, p3, p37, p199] (by decide +kernel)
private def p44389 := certifyBlock 44389 2 [p2, p2, p3, p3, p3, p3, p137] (by decide +kernel)
private def p44587 := certifyBlock 44587 3 [p2, p3, p3, p2477] (by decide +kernel)
private def p44983 := certifyBlock 44983 3 [p2, p3, p3, p3, p7, p7, p17] (by decide +kernel)
private def p46141 := certifyBlock 46141 10 [p2, p2, p3, p5, p769] (by decide +kernel)
private def p46723 := certifyBlock 46723 2 [p2, p3, p13, p599] (by decide +kernel)
private def p48497 := certifyBlock 48497 3 [p2, p2, p2, p2, p7, p433] (by decide +kernel)
private def p48817 := certifyBlock 48817 5 [p2, p2, p2, p2, p3, p3, p3, p113] (by decide +kernel)
private def p50849 := certifyBlock 50849 3 [p2, p2, p2, p2, p2, p7, p227] (by decide +kernel)
private def p52571 := certifyBlock 52571 2 [p2, p5, p7, p751] (by decide +kernel)
private def p53161 := certifyBlock 53161 14 [p2, p2, p2, p3, p5, p443] (by decide +kernel)
private def p54547 := certifyBlock 54547 3 [p2, p3, p9091] (by decide +kernel)
private def p54629 := certifyBlock 54629 3 [p2, p2, p7, p1951] (by decide +kernel)
private def p55411 := certifyBlock 55411 2 [p2, p3, p5, p1847] (by decide +kernel)
private def p56923 := certifyBlock 56923 3 [p2, p3, p53, p179] (by decide +kernel)
private def p58171 := certifyBlock 58171 2 [p2, p3, p5, p7, p277] (by decide +kernel)
private def p58537 := certifyBlock 58537 7 [p2, p2, p2, p3, p3, p3, p271] (by decide +kernel)
private def p59981 := certifyBlock 59981 2 [p2, p2, p5, p2999] (by decide +kernel)
private def p69341 := certifyBlock 69341 3 [p2, p2, p5, p3467] (by decide +kernel)
private def p72467 := certifyBlock 72467 2 [p2, p19, p1907] (by decide +kernel)
private def p78241 := certifyBlock 78241 19 [p2, p2, p2, p2, p2, p3, p5, p163] (by decide +kernel)
private def p79411 := certifyBlock 79411 2 [p2, p3, p5, p2647] (by decide +kernel)
private def p81563 := certifyBlock 81563 2 [p2, p13, p3137] (by decide +kernel)
private def p83609 := certifyBlock 83609 3 [p2, p2, p2, p7, p1493] (by decide +kernel)
private def p84121 := certifyBlock 84121 13 [p2, p2, p2, p3, p5, p701] (by decide +kernel)
private def p86353 := certifyBlock 86353 10 [p2, p2, p2, p2, p3, p7, p257] (by decide +kernel)
private def p97073 := certifyBlock 97073 3 [p2, p2, p2, p2, p6067] (by decide +kernel)
private def p97387 := certifyBlock 97387 2 [p2, p3, p16231] (by decide +kernel)
private def p99367 := certifyBlock 99367 3 [p2, p3, p16561] (by decide +kernel)
private def p105143 := certifyBlock 105143 5 [p2, p52571] (by decide +kernel)
private def p106213 := certifyBlock 106213 2 [p2, p2, p3, p53, p167] (by decide +kernel)
private def p106501 := certifyBlock 106501 2 [p2, p2, p3, p5, p5, p5, p71] (by decide +kernel)
private def p118973 := certifyBlock 118973 2 [p2, p2, p7, p7, p607] (by decide +kernel)
private def p119503 := certifyBlock 119503 5 [p2, p3, p3, p3, p2213] (by decide +kernel)
private def p124601 := certifyBlock 124601 3 [p2, p2, p2, p5, p5, p7, p89] (by decide +kernel)
private def p128857 := certifyBlock 128857 5 [p2, p2, p2, p3, p7, p13, p59] (by decide +kernel)
private def p135461 := certifyBlock 135461 2 [p2, p2, p5, p13, p521] (by decide +kernel)
private def p136319 := certifyBlock 136319 7 [p2, p7, p7, p13, p107] (by decide +kernel)
private def p143137 := certifyBlock 143137 5 [p2, p2, p2, p2, p2, p3, p3, p7, p71] (by decide +kernel)
private def p143813 := certifyBlock 143813 2 [p2, p2, p157, p229] (by decide +kernel)
private def p148913 := certifyBlock 148913 3 [p2, p2, p2, p2, p41, p227] (by decide +kernel)
private def p153607 := certifyBlock 153607 3 [p2, p3, p25601] (by decide +kernel)
private def p169891 := certifyBlock 169891 2 [p2, p3, p5, p7, p809] (by decide +kernel)
private def p178349 := certifyBlock 178349 2 [p2, p2, p44587] (by decide +kernel)
private def p181927 := certifyBlock 181927 6 [p2, p3, p3, p3, p3, p1123] (by decide +kernel)
private def p184259 := certifyBlock 184259 2 [p2, p181, p509] (by decide +kernel)
private def p185131 := certifyBlock 185131 7 [p2, p3, p3, p5, p11, p11, p17] (by decide +kernel)
private def p204751 := certifyBlock 204751 3 [p2, p3, p3, p5, p5, p5, p7, p13] (by decide +kernel)
private def p207367 := certifyBlock 207367 5 [p2, p3, p17, p19, p107] (by decide +kernel)
private def p223757 := certifyBlock 223757 2 [p2, p2, p13, p13, p331] (by decide +kernel)
private def p227693 := certifyBlock 227693 2 [p2, p2, p56923] (by decide +kernel)
private def p236461 := certifyBlock 236461 2 [p2, p2, p3, p5, p7, p563] (by decide +kernel)
private def p236681 := certifyBlock 236681 3 [p2, p2, p2, p5, p61, p97] (by decide +kernel)
private def p237343 := certifyBlock 237343 3 [p2, p3, p7, p5651] (by decide +kernel)
private def p243403 := certifyBlock 243403 2 [p2, p3, p113, p359] (by decide +kernel)
private def p256469 := certifyBlock 256469 2 [p2, p2, p97, p661] (by decide +kernel)
private def p256721 := certifyBlock 256721 3 [p2, p2, p2, p2, p5, p3209] (by decide +kernel)
private def p278393 := certifyBlock 278393 3 [p2, p2, p2, p17, p23, p89] (by decide +kernel)
private def p289033 := certifyBlock 289033 5 [p2, p2, p2, p3, p12043] (by decide +kernel)
private def p299749 := certifyBlock 299749 2 [p2, p2, p3, p24979] (by decide +kernel)
private def p301423 := certifyBlock 301423 3 [p2, p3, p11, p4567] (by decide +kernel)
private def p316507 := certifyBlock 316507 2 [p2, p3, p17, p29, p107] (by decide +kernel)
private def p350429 := certifyBlock 350429 2 [p2, p2, p13, p23, p293] (by decide +kernel)
private def p375367 := certifyBlock 375367 3 [p2, p3, p73, p857] (by decide +kernel)
private def p397469 := certifyBlock 397469 2 [p2, p2, p99367] (by decide +kernel)
private def p403061 := certifyBlock 403061 3 [p2, p2, p5, p7, p2879] (by decide +kernel)
private def p408049 := certifyBlock 408049 7 [p2, p2, p2, p2, p3, p8501] (by decide +kernel)
private def p410561 := certifyBlock 410561 3 [p2, p2, p2, p2, p2, p2, p5, p1283] (by decide +kernel)
private def p414457 := certifyBlock 414457 10 [p2, p2, p2, p3, p7, p2467] (by decide +kernel)
private def p442061 := certifyBlock 442061 2 [p2, p2, p5, p23, p31, p31] (by decide +kernel)
private def p500579 := certifyBlock 500579 2 [p2, p13, p13, p1481] (by decide +kernel)
private def p572233 := certifyBlock 572233 10 [p2, p2, p2, p3, p113, p211] (by decide +kernel)
private def p572549 := certifyBlock 572549 2 [p2, p2, p143137] (by decide +kernel)
private def p579737 := certifyBlock 579737 3 [p2, p2, p2, p72467] (by decide +kernel)
private def p613667 := certifyBlock 613667 2 [p2, p17, p18049] (by decide +kernel)
private def p671287 := certifyBlock 671287 3 [p2, p3, p7, p11, p1453] (by decide +kernel)
private def p737251 := certifyBlock 737251 2 [p2, p3, p5, p5, p5, p983] (by decide +kernel)
private def p795943 := certifyBlock 795943 3 [p2, p3, p3, p7, p6317] (by decide +kernel)
private def p797729 := certifyBlock 797729 3 [p2, p2, p2, p2, p2, p97, p257] (by decide +kernel)
private def p835321 := certifyBlock 835321 23 [p2, p2, p2, p3, p5, p6961] (by decide +kernel)
private def p847949 := certifyBlock 847949 2 [p2, p2, p59, p3593] (by decide +kernel)
private def p856421 := certifyBlock 856421 7 [p2, p2, p5, p42821] (by decide +kernel)
private def p982783 := certifyBlock 982783 7 [p2, p3, p3, p71, p769] (by decide +kernel)
private def p1048783 := certifyBlock 1048783 3 [p2, p3, p7, p24971] (by decide +kernel)
private def p1119817 := certifyBlock 1119817 5 [p2, p2, p2, p3, p3, p103, p151] (by decide +kernel)
private def p1145099 := certifyBlock 1145099 2 [p2, p572549] (by decide +kernel)
private def p1584157 := certifyBlock 1584157 2 [p2, p2, p3, p7, p18859] (by decide +kernel)
private def p1670359 := certifyBlock 1670359 3 [p2, p3, p278393] (by decide +kernel)
private def p1690309 := certifyBlock 1690309 6 [p2, p2, p3, p3, p3, p3, p3, p37, p47] (by decide +kernel)
private def p1827257 := certifyBlock 1827257 3 [p2, p2, p2, p71, p3217] (by decide +kernel)
private def p1903513 := certifyBlock 1903513 5 [p2, p2, p2, p3, p13, p6101] (by decide +kernel)
private def p1954319 := certifyBlock 1954319 11 [p2, p61, p83, p193] (by decide +kernel)
private def p2413637 := certifyBlock 2413637 2 [p2, p2, p179, p3371] (by decide +kernel)
private def p2432237 := certifyBlock 2432237 2 [p2, p2, p461, p1319] (by decide +kernel)
private def p2559269 := certifyBlock 2559269 2 [p2, p2, p139, p4603] (by decide +kernel)
private def p3239627 := certifyBlock 3239627 2 [p2, p13, p124601] (by decide +kernel)
private def p3291667 := certifyBlock 3291667 2 [p2, p3, p7, p181, p433] (by decide +kernel)
private def p3367963 := certifyBlock 3367963 2 [p2, p3, p3, p13, p37, p389] (by decide +kernel)
private def p3445963 := certifyBlock 3445963 2 [p2, p3, p13, p44179] (by decide +kernel)
private def p5896699 := certifyBlock 5896699 3 [p2, p3, p982783] (by decide +kernel)
private def p6278507 := certifyBlock 6278507 2 [p2, p13, p113, p2137] (by decide +kernel)
private def p6515189 := certifyBlock 6515189 2 [p2, p2, p43, p37879] (by decide +kernel)
private def p6676093 := certifyBlock 6676093 2 [p2, p2, p3, p3, p53, p3499] (by decide +kernel)
private def p7093831 := certifyBlock 7093831 6 [p2, p3, p5, p236461] (by decide +kernel)
private def p7517201 := certifyBlock 7517201 6 [p2, p2, p2, p2, p5, p5, p18793] (by decide +kernel)
private def p9241957 := certifyBlock 9241957 2 [p2, p2, p3, p3, p256721] (by decide +kernel)
private def p9919717 := certifyBlock 9919717 6 [p2, p2, p3, p23, p127, p283] (by decide +kernel)
private def p10050847 := certifyBlock 10050847 3 [p2, p3, p13, p128857] (by decide +kernel)
private def p10740593 := certifyBlock 10740593 3 [p2, p2, p2, p2, p671287] (by decide +kernel)
private def p11110223 := certifyBlock 11110223 5 [p2, p71, p78241] (by decide +kernel)
private def p11472091 := certifyBlock 11472091 3 [p2, p3, p5, p7, p54629] (by decide +kernel)
private def p12442021 := certifyBlock 12442021 2 [p2, p2, p3, p5, p207367] (by decide +kernel)
private def p14618057 := certifyBlock 14618057 3 [p2, p2, p2, p1827257] (by decide +kernel)
private def p16018529 := certifyBlock 16018529 3 [p2, p2, p2, p2, p2, p500579] (by decide +kernel)
private def p16361749 := certifyBlock 16361749 6 [p2, p2, p3, p3, p13, p34961] (by decide +kernel)
private def p19223861 := certifyBlock 19223861 2 [p2, p2, p5, p23, p23, p23, p79] (by decide +kernel)
private def p19309097 := certifyBlock 19309097 3 [p2, p2, p2, p2413637] (by decide +kernel)
private def p20675779 := certifyBlock 20675779 2 [p2, p3, p3445963] (by decide +kernel)
private def p22220447 := certifyBlock 22220447 5 [p2, p11110223] (by decide +kernel)
private def p28823191 := certifyBlock 28823191 11 [p2, p3, p5, p11, p19, p4597] (by decide +kernel)
private def p30114757 := certifyBlock 30114757 6 [p2, p2, p3, p3, p7, p119503] (by decide +kernel)
private def p31888541 := certifyBlock 31888541 2 [p2, p2, p5, p331, p4817] (by decide +kernel)
private def p32916671 := certifyBlock 32916671 7 [p2, p5, p3291667] (by decide +kernel)
private def p37181483 := certifyBlock 37181483 2 [p2, p13, p17, p84121] (by decide +kernel)
private def p40990753 := certifyBlock 40990753 13
    [p2, p2, p2, p2, p2, p3, p3, p3, p11, p19, p227] (by decide +kernel)
private def p42151853 := certifyBlock 42151853 2 [p2, p2, p457, p23059] (by decide +kernel)
private def p42302539 := certifyBlock 42302539 3 [p2, p3, p3, p31, p47, p1613] (by decide +kernel)
private def p44142649 := certifyBlock 44142649 13 [p2, p2, p2, p3, p11, p271, p617] (by decide +kernel)
private def p46903657 := certifyBlock 46903657 5 [p2, p2, p2, p3, p1954319] (by decide +kernel)
private def p47039939 := certifyBlock 47039939 2 [p2, p11, p53, p40343] (by decide +kernel)
private def p48828541 := certifyBlock 48828541 7 [p2, p2, p3, p5, p23, p41, p863] (by decide +kernel)
private def p58762843 := certifyBlock 58762843 3 [p2, p3, p1531, p6397] (by decide +kernel)
private def p65833343 := certifyBlock 65833343 5 [p2, p32916671] (by decide +kernel)
private def p73639547 := certifyBlock 73639547 2 [p2, p17, p37, p58537] (by decide +kernel)
private def p83224259 := certifyBlock 83224259 6 [p2, p13, p23, p29, p4799] (by decide +kernel)
private def p88291597 := certifyBlock 88291597 2 [p2, p2, p3, p31, p237343] (by decide +kernel)
private def p89351257 := certifyBlock 89351257 5 [p2, p2, p2, p3, p281, p13249] (by decide +kernel)
private def p94079879 := certifyBlock 94079879 11 [p2, p47039939] (by decide +kernel)
private def p99041321 := certifyBlock 99041321 3 [p2, p2, p2, p5, p7, p17, p20807] (by decide +kernel)
private def p131052293 := certifyBlock 131052293 3 [p2, p2, p7, p349, p13411] (by decide +kernel)
private def p137665093 := certifyBlock 137665093 2 [p2, p2, p3, p11472091] (by decide +kernel)
private def p166448519 := certifyBlock 166448519 17 [p2, p83224259] (by decide +kernel)
private def p173287913 := certifyBlock 173287913 3 [p2, p2, p2, p7, p7, p442061] (by decide +kernel)
private def p191331247 := certifyBlock 191331247 3 [p2, p3, p31888541] (by decide +kernel)
private def p198507007 := certifyBlock 198507007 5 [p2, p3, p3, p43, p256469] (by decide +kernel)
private def p219200953 := certifyBlock 219200953 5 [p2, p2, p2, p3, p67, p136319] (by decide +kernel)
private def p239690447 := certifyBlock 239690447 5 [p2, p17, p727, p9697] (by decide +kernel)
private def p278273747 := certifyBlock 278273747 2 [p2, p47, p829, p3571] (by decide +kernel)
private def p343550309 := certifyBlock 343550309 2 [p2, p2, p31, p181, p15307] (by decide +kernel)
private def p395154863 := certifyBlock 395154863 5 [p2, p883, p223757] (by decide +kernel)
private def p424363339 := certifyBlock 424363339 3 [p2, p3, p3, p7, p3367963] (by decide +kernel)
private def p496176349 := certifyBlock 496176349 13 [p2, p2, p3, p17, p2432237] (by decide +kernel)
private def p544936297 := certifyBlock 544936297 5 [p2, p2, p2, p3, p37, p613667] (by decide +kernel)
private def p586367011 := certifyBlock 586367011 2 [p2, p3, p3, p5, p6515189] (by decide +kernel)
private def p610104037 := certifyBlock 610104037 2 [p2, p2, p3, p5471, p9293] (by decide +kernel)
private def p738407753 := certifyBlock 738407753 3 [p2, p2, p2, p229, p403061] (by decide +kernel)
private def p1410308233 := certifyBlock 1410308233 5 [p2, p2, p2, p3, p58762843] (by decide +kernel)
private def p1429620113 := certifyBlock 1429620113 3 [p2, p2, p2, p2, p89351257] (by decide +kernel)
private def p1490073707 := certifyBlock 1490073707 5 [p2, p11, p2207, p30689] (by decide +kernel)
private def p1532420339 := certifyBlock 1532420339 2 [p2, p19, p467, p86353] (by decide +kernel)
private def p1567932133 := certifyBlock 1567932133 6 [p2, p2, p3, p13, p10050847] (by decide +kernel)
private def p1699727639 := certifyBlock 1699727639 11 [p2, p7, p2699, p44983] (by decide +kernel)
private def p1706404933 := certifyBlock 1706404933 5 [p2, p2, p3, p3, p4937, p9601] (by decide +kernel)
private def p1816061449 := certifyBlock 1816061449 7
    [p2, p2, p2, p3, p17, p607, p7333] (by decide +kernel)
private def p2097303347 := certifyBlock 2097303347 2 [p2, p23, p1367, p33353] (by decide +kernel)
private def p2859240227 := certifyBlock 2859240227 2 [p2, p1429620113] (by decide +kernel)
private def p3360973591 := certifyBlock 3360973591 3
    [p2, p3, p3, p5, p13, p733, p3919] (by decide +kernel)
private def p3761626619 := certifyBlock 3761626619 2 [p2, p17, p139, p795943] (by decide +kernel)
private def p4430446519 := certifyBlock 4430446519 6 [p2, p3, p738407753] (by decide +kernel)
private def p7020726511 := certifyBlock 7020726511 6 [p2, p3, p5, p7, p421, p79411] (by decide +kernel)
private def p7264245797 := certifyBlock 7264245797 2 [p2, p2, p1816061449] (by decide +kernel)
private def p7460642489 := certifyBlock 7460642489 3 [p2, p2, p2, p13, p739, p97073] (by decide +kernel)
private def p10983113369 := certifyBlock 10983113369 3 [p2, p2, p2, p8081, p169891] (by decide +kernel)
private def p13773489133 := certifyBlock 13773489133 2 [p2, p2, p3, p13, p88291597] (by decide +kernel)
private def p16418276309 := certifyBlock 16418276309 10 [p2, p2, p7, p586367011] (by decide +kernel)
private def p18946905343 := certifyBlock 18946905343 3 [p2, p3, p193, p16361749] (by decide +kernel)
private def p20379030569 := certifyBlock 20379030569 3
    [p2, p2, p2, p13, p17, p29, p397469] (by decide +kernel)
private def p20396731669 := certifyBlock 20396731669 2 [p2, p2, p3, p1699727639] (by decide +kernel)
private def p20444157709 := certifyBlock 20444157709 2 [p2, p2, p3, p13, p131052293] (by decide +kernel)
private def p21460431511 := certifyBlock 21460431511 3
    [p2, p3, p3, p5, p7, p7, p1049, p4639] (by decide +kernel)
private def p24613073663 := certifyBlock 24613073663 5 [p2, p29, p424363339] (by decide +kernel)
private def p26217881959 := certifyBlock 26217881959 3 [p2, p3, p23603, p185131] (by decide +kernel)
private def p37529996761 := certifyBlock 37529996761 21
    [p2, p2, p2, p3, p3, p3, p5, p59, p739, p797] (by decide +kernel)
private def p40864564739 := certifyBlock 40864564739 2 [p2, p23, p29, p1217, p25171] (by decide +kernel)
private def p42416379073 := certifyBlock 42416379073 5
    [p2, p2, p2, p2, p2, p2, p3, p3, p73639547] (by decide +kernel)
private def p44935335671 := certifyBlock 44935335671 7 [p2, p5, p46141, p97387] (by decide +kernel)
private def p45399189461 := certifyBlock 45399189461 2 [p2, p2, p5, p2677, p847949] (by decide +kernel)
private def p67597225687 := certifyBlock 67597225687 5
    [p2, p3, p3, p449, p461, p18143] (by decide +kernel)
private def p90564680177 := certifyBlock 90564680177 3
    [p2, p2, p2, p2, p17, p31, p10740593] (by decide +kernel)
private def p104871527837 := certifyBlock 104871527837 2 [p2, p2, p26217881959] (by decide +kernel)
private def p105658864783 := certifyBlock 105658864783 5
    [p2, p3, p107, p373, p433, p1019] (by decide +kernel)
private def p116120004443 := certifyBlock 116120004443 2 [p2, p13, p13, p343550309] (by decide +kernel)
private def p142446989603 := certifyBlock 142446989603 2
    [p2, p23, p97, p179, p178349] (by decide +kernel)
private def p143903421841 := certifyBlock 143903421841 31
    [p2, p2, p2, p2, p3, p5, p29, p20675779] (by decide +kernel)
private def p304626578329 := certifyBlock 304626578329 7
    [p2, p2, p2, p3, p3, p3, p1410308233] (by decide +kernel)
private def p366503993417 := certifyBlock 366503993417 3
    [p2, p2, p2, p11, p19, p219200953] (by decide +kernel)
private def p404418118303 := certifyBlock 404418118303 3
    [p2, p3, p3, p3, p11, p53, p59, p239, p911] (by decide +kernel)
private def p572103522773 := certifyBlock 572103522773 2
    [p2, p2, p227, p12391, p50849] (by decide +kernel)
private def p670178629699 := certifyBlock 670178629699 2 [p2, p3, p106501, p1048783] (by decide +kernel)
private def p733008023647 := certifyBlock 733008023647 3
    [p2, p3, p17, p353, p1523, p13367] (by decide +kernel)
private def p913879777631 := certifyBlock 913879777631 7
    [p2, p5, p101, p3823, p236681] (by decide +kernel)
private def p1497207877871 := certifyBlock 1497207877871 23
    [p2, p5, p23, p131, p157, p316507] (by decide +kernel)
private def p3198579870721 := certifyBlock 3198579870721 29
    [p2, p2, p2, p2, p2, p2, p2, p2, p2, p2, p3, p5, p13, p16018529] (by decide +kernel)
private def p3198580061449 := certifyBlock 3198580061449 7
    [p2, p2, p2, p3, p509, p5399, p48497] (by decide +kernel)
private def p4691252941937 := certifyBlock 4691252941937 5
    [p2, p2, p2, p2, p11, p17, p1567932133] (by decide +kernel)
private def p7818747403007 := certifyBlock 7818747403007 5
    [p2, p29, p79, p1706404933] (by decide +kernel)
private def p11728129690177 := certifyBlock 11728129690177 5
    [p2, p2, p2, p2, p2, p2, p3, p2749, p22220447] (by decide +kernel)
private def p17592191684017 := certifyBlock 17592191684017 5
    [p2, p2, p2, p2, p3, p366503993417] (by decide +kernel)
private def p23456240632849 := certifyBlock 23456240632849 7
    [p2, p2, p2, p2, p3, p233, p2097303347] (by decide +kernel)
private def p23456245220263 := certifyBlock 23456245220263 3
    [p2, p3, p3, p29, p44935335671] (by decide +kernel)
private def p70368750735097 := certifyBlock 70368750735097 5
    [p2, p2, p2, p3, p11, p6301, p42302539] (by decide +kernel)
private def p281474816299069 := certifyBlock 281474816299069 2
    [p2, p2, p3, p7, p997, p3360973591] (by decide +kernel)
private def p281474832028969 := certifyBlock 281474832028969 7
    [p2, p2, p2, p3, p3, p105143, p37181483] (by decide +kernel)
private def p281474847227921 := certifyBlock 281474847227921 6
    [p2, p2, p2, p2, p5, p73, p653, p1693, p43597] (by decide +kernel)
private def p281474847760669 := certifyBlock 281474847760669 2
    [p2, p2, p3, p347, p67597225687] (by decide +kernel)
private def p281474849325097 := certifyBlock 281474849325097 5
    [p2, p2, p2, p3, p3, p3, p3, p3, p3, p3, p7, p7, p7, p46903657] (by decide +kernel)
private def p281474855616817 := certifyBlock 281474855616817 13
    [p2, p2, p2, p2, p3, p3, p17, p211, p544936297] (by decide +kernel)
private def p281474880786577 := certifyBlock 281474880786577 10
    [p2, p2, p2, p2, p3, p3, p3, p37, p71, p4547, p54547] (by decide +kernel)
private def p281474887594189 := certifyBlock 281474887594189 6
    [p2, p2, p3, p23456240632849] (by decide +kernel)
private def p281474888671513 := certifyBlock 281474888671513 5
    [p2, p2, p2, p3, p3, p7879, p496176349] (by decide +kernel)
private def p281474890769833 := certifyBlock 281474890769833 5
    [p2, p2, p2, p3, p101, p116120004443] (by decide +kernel)
private def p281474894966569 := certifyBlock 281474894966569 11
    [p2, p2, p2, p3, p41, p1607, p2129, p83609] (by decide +kernel)
private def p281474897032201 := certifyBlock 281474897032201 13
    [p2, p2, p2, p3, p5, p5, p23, p20396731669] (by decide +kernel)
private def p281474899666921 := certifyBlock 281474899666921 19
    [p2, p2, p2, p3, p3, p3, p3, p3, p3, p5, p229, p42151853] (by decide +kernel)
private def p281474906508253 := certifyBlock 281474906508253 2
    [p2, p2, p3, p3, p7818747403007] (by decide +kernel)
private def p281474915402521 := certifyBlock 281474915402521 17
    [p2, p2, p2, p3, p3, p3, p5, p7, p101, p1619, p227693] (by decide +kernel)
private def p281474920149673 := certifyBlock 281474920149673 7
    [p2, p2, p2, p3, p151, p449, p1277, p135461] (by decide +kernel)
private def p281474922248473 := certifyBlock 281474922248473 5
    [p2, p2, p2, p3, p4877, p43399, p55411] (by decide +kernel)
private def p281474923252301 := certifyBlock 281474923252301 2
    [p2, p2, p5, p5, p1889, p1490073707] (by decide +kernel)
private def p281474923795577 := certifyBlock 281474923795577 3
    [p2, p2, p2, p7, p59, p73, p3109, p375367] (by decide +kernel)
private def p281474924301209 := certifyBlock 281474924301209 3
    [p2, p2, p2, p11, p106213, p30114757] (by decide +kernel)
private def p281474926912117 := certifyBlock 281474926912117 2
    [p2, p2, p3, p3, p7, p97, p599, p19223861] (by decide +kernel)
private def p281474929041497 := certifyBlock 281474929041497 3
    [p2, p2, p2, p2143, p16418276309] (by decide +kernel)
private def p281474933204317 := certifyBlock 281474933204317 5
    [p2, p2, p3, p41, p572103522773] (by decide +kernel)
private def p281474942643157 := certifyBlock 281474942643157 2
    [p2, p2, p3, p23456245220263] (by decide +kernel)
private def p281474945257489 := certifyBlock 281474945257489 31
    [p2, p2, p2, p2, p3, p503, p937, p12442021] (by decide +kernel)
private def p281474954723021 := certifyBlock 281474954723021 3
    [p2, p2, p5, p241, p257, p1249, p181927] (by decide +kernel)
private def p281474955743489 := certifyBlock 281474955743489 11
    [p2, p2, p2, p2, p2, p2, p2, p2, p13, p29, p31, p94079879] (by decide +kernel)
private def p281474958375997 := certifyBlock 281474958375997 6
    [p2, p2, p3, p7, p11, p304626578329] (by decide +kernel)
private def p281474963116429 := certifyBlock 281474963116429 2
    [p2, p2, p3, p67, p18131, p19309097] (by decide +kernel)
private def p281474964719057 := certifyBlock 281474964719057 3
    [p2, p2, p2, p2, p1903513, p9241957] (by decide +kernel)
private def p281474967279013 := certifyBlock 281474967279013 2
    [p2, p2, p3, p13, p257, p7020726511] (by decide +kernel)
private def p281474967867521 := certifyBlock 281474967867521 3
    [p2, p2, p2, p2, p2, p2, p2, p5, p7, p41, p1532420339] (by decide +kernel)
private def p281474971510349 := certifyBlock 281474971510349 3
    [p2, p2, p7, p11, p913879777631] (by decide +kernel)
private def p281474974658201 := certifyBlock 281474974658201 3
    [p2, p2, p2, p5, p5, p31, p45399189461] (by decide +kernel)
private def p281474975707501 := certifyBlock 281474975707501 10
    [p2, p2, p3, p5, p5, p5, p5, p37529996761] (by decide +kernel)
private def p281474976263777 := certifyBlock 281474976263777 3
    [p2, p2, p2, p2, p2, p17, p17, p47, p97, p6676093] (by decide +kernel)
private def p281474976717889 := certifyBlock 281474976717889 7
    [p2, p2, p2, p2, p2, p2, p3, p313, p6353, p737251] (by decide +kernel)
private def p281474980380673 := certifyBlock 281474980380673 11
    [p2, p2, p2, p2, p2, p2, p2, p2, p2, p2, p2, p2, p2, p2, p2, p2, p2, p2, p2, p3, p13, p13, p461, p2297] (by decide +kernel)
private def p281474980913153 := certifyBlock 281474980913153 3
    [p2, p2, p2, p2, p2, p2, p2, p2, p2, p2, p2, p2, p2, p13, p17749, p148913] (by decide +kernel)
private def p281474995645721 := certifyBlock 281474995645721 6
    [p2, p2, p2, p5, p35449, p198507007] (by decide +kernel)
private def p281474996142157 := certifyBlock 281474996142157 6
    [p2, p2, p3, p3229, p7264245797] (by decide +kernel)
private def p281474996646533 := certifyBlock 281474996646533 2
    [p2, p2, p13, p1439, p3761626619] (by decide +kernel)
private def p281475002940389 := certifyBlock 281475002940389 2
    [p2, p2, p70368750735097] (by decide +kernel)
private def p281475005091149 := certifyBlock 281475005091149 2
    [p2, p2, p11, p31, p1499, p137665093] (by decide +kernel)
private def p281475006634597 := certifyBlock 281475006634597 2
    [p2, p2, p3, p601, p46723, p835321] (by decide +kernel)
private def p281475008185489 := certifyBlock 281475008185489 7
    [p2, p2, p2, p2, p3, p13, p1621, p278273747] (by decide +kernel)
private def p281475010338889 := certifyBlock 281475010338889 7
    [p2, p2, p2, p3, p29, p404418118303] (by decide +kernel)
private def p281475014479873 := certifyBlock 281475014479873 10
    [p2, p2, p2, p2, p2, p2, p2, p2, p2, p2, p2, p2, p3, p1567, p14618057] (by decide +kernel)
private def p281475018134449 := certifyBlock 281475018134449 11
    [p2, p2, p2, p2, p3, p379, p9767, p1584157] (by decide +kernel)
private def p281475019698277 := certifyBlock 281475019698277 5
    [p2, p2, p3, p1093, p21460431511] (by decide +kernel)
private def p281475022844161 := certifyBlock 281475022844161 7
    [p2, p2, p2, p2, p2, p2, p2, p2, p3, p3, p3, p5, p47, p173287913] (by decide +kernel)
private def p281475023921989 := certifyBlock 281475023921989 10
    [p2, p2, p3, p13, p131, p13773489133] (by decide +kernel)
private def p281475024473581 := certifyBlock 281475024473581 2
    [p2, p2, p3, p5, p7, p670178629699] (by decide +kernel)
private def p281475025990117 := certifyBlock 281475025990117 2
    [p2, p2, p3, p7, p37, p90564680177] (by decide +kernel)
private def p281475028623449 := certifyBlock 281475028623449 3
    [p2, p2, p2, p11, p3198579870721] (by decide +kernel)
private def p281475031819717 := certifyBlock 281475031819717 5
    [p2, p2, p3, p3, p3, p3, p7, p7, p131, p661, p204751] (by decide +kernel)
private def p281475032819273 := certifyBlock 281475032819273 3
    [p2, p2, p2, p23291, p25969, p58171] (by decide +kernel)
private def p281475038116717 := certifyBlock 281475038116717 5
    [p2, p2, p3, p47, p5039, p99041321] (by decide +kernel)
private def p281475044906789 := certifyBlock 281475044906789 2
    [p2, p2, p24611, p2859240227] (by decide +kernel)
private def p281475045407513 := certifyBlock 281475045407513 3
    [p2, p2, p2, p11, p3198580061449] (by decide +kernel)
private def p281475049578509 := certifyBlock 281475049578509 2
    [p2, p2, p103, p797729, p856421] (by decide +kernel)
private def p281475050627101 := certifyBlock 281475050627101 2
    [p2, p2, p3, p5, p5, p11, p243403, p350429] (by decide +kernel)
private def p281475050711581 := certifyBlock 281475050711581 2
    [p2, p2, p3, p3, p5, p11, p743, p191331247] (by decide +kernel)
private def p281475053800313 := certifyBlock 281475053800313 3
    [p2, p2, p2, p53, p579737, p1145099] (by decide +kernel)
private def p281475054306961 := certifyBlock 281475054306961 13
    [p2, p2, p2, p2, p3, p5, p24019, p48828541] (by decide +kernel)
private def p281475066944273 := certifyBlock 281475066944273 3
    [p2, p2, p2, p2, p17592191684017] (by decide +kernel)
private def p281475067943077 := certifyBlock 281475067943077 2
    [p2, p2, p3, p7, p17, p61, p22469, p143813] (by decide +kernel)
private def p281475071636713 := certifyBlock 281475071636713 7
    [p2, p2, p2, p3, p389, p683, p44142649] (by decide +kernel)
private def p281475073188097 := certifyBlock 281475073188097 10
    [p2, p2, p2, p2, p2, p2, p2, p2, p3, p23, p53161, p299749] (by decide +kernel)
private def p281475077384257 := certifyBlock 281475077384257 15
    [p2, p2, p2, p2, p2, p2, p3, p7, p43, p11863, p410561] (by decide +kernel)
private def p281475081039749 := certifyBlock 281475081039749 2
    [p2, p2, p47, p1497207877871] (by decide +kernel)
private def p281475081080449 := certifyBlock 281475081080449 34
    [p2, p2, p2, p2, p2, p2, p2, p3, p733008023647] (by decide +kernel)
private def p281475082604557 := certifyBlock 281475082604557 2
    [p2, p2, p3, p3, p3, p17, p37, p1279, p3239627] (by decide +kernel)
private def p281475089430629 := certifyBlock 281475089430629 2
    [p2, p2, p179, p153607, p2559269] (by decide +kernel)
private def p281475091528429 := certifyBlock 281475091528429 13
    [p2, p2, p3, p7, p79, p42416379073] (by decide +kernel)
private def p281475093120997 := certifyBlock 281475093120997 2
    [p2, p2, p3, p163, p143903421841] (by decide +kernel)
private def p281475098334217 := certifyBlock 281475098334217 5
    [p2, p2, p2, p3, p3, p3, p7829, p166448519] (by decide +kernel)
private def p281475101514661 := certifyBlock 281475101514661 2
    [p2, p2, p3, p5, p73, p79, p487, p1670359] (by decide +kernel)
private def p281475110410069 := certifyBlock 281475110410069 2
    [p2, p2, p3, p953, p24613073663] (by decide +kernel)
private def p281475112564249 := certifyBlock 281475112564249 11
    [p2, p2, p2, p3, p11728129690177] (by decide +kernel)
private def p281475114606341 := certifyBlock 281475114606341 2
    [p2, p2, p5, p97, p1753, p8941, p9257] (by decide +kernel)
private def p281475119824993 := certifyBlock 281475119824993 7
    [p2, p2, p2, p2, p2, p3, p3, p131, p7460642489] (by decide +kernel)
private def p281475121922233 := certifyBlock 281475121922233 5
    [p2, p2, p2, p3, p7, p41, p40864564739] (by decide +kernel)
private def p281475126652141 := certifyBlock 281475126652141 2
    [p2, p2, p3, p3, p3, p5, p69341, p7517201] (by decide +kernel)
private def p281475127748161 := certifyBlock 281475127748161 19
    [p2, p2, p2, p2, p2, p2, p3, p3, p5, p47, p971, p1123, p1907] (by decide +kernel)
private def p281475128245109 := certifyBlock 281475128245109 2
    [p2, p2, p7, p2269, p4430446519] (by decide +kernel)
private def p281475131392709 := certifyBlock 281475131392709 2
    [p2, p2, p11, p16189, p395154863] (by decide +kernel)
private def p281475134540381 := certifyBlock 281475134540381 3
    [p2, p2, p5, p11, p1109, p9697, p118973] (by decide +kernel)
private def p281475138737389 := certifyBlock 281475138737389 2
    [p2, p2, p3, p572233, p40990753] (by decide +kernel)
private def p281475152877641 := certifyBlock 281475152877641 3
    [p2, p2, p2, p5, p971, p1229, p5896699] (by decide +kernel)
private def p281475156576101 := certifyBlock 281475156576101 3
    [p2, p2, p5, p5, p83, p20063, p1690309] (by decide +kernel)
private def p281475158094173 := certifyBlock 281475158094173 2
    [p2, p2, p7, p16477, p610104037] (by decide +kernel)
private def p281475161240153 := certifyBlock 281475161240153 3
    [p2, p2, p2, p11, p313, p349, p359, p81563] (by decide +kernel)
private def p281475162824809 := certifyBlock 281475162824809 11
    [p2, p2, p2, p3, p809, p2309, p6278507] (by decide +kernel)
private def p281475163337513 := certifyBlock 281475163337513 3
    [p2, p2, p2, p1721, p20444157709] (by decide +kernel)
private def p281475166483613 := certifyBlock 281475166483613 2
    [p2, p2, p53, p2297, p3137, p184259] (by decide +kernel)
private def p281475167532329 := certifyBlock 281475167532329 3
    [p2, p2, p2, p7, p11, p408049, p1119817] (by decide +kernel)
private def p281475170219029 := certifyBlock 281475170219029 2
    [p2, p2, p3, p1151, p20379030569] (by decide +kernel)
private def p281475176516221 := certifyBlock 281475176516221 11
    [p2, p2, p3, p5, p4691252941937] (by decide +kernel)
private def p281475177565781 := certifyBlock 281475177565781 2
    [p2, p2, p5, p11, p44389, p28823191] (by decide +kernel)
private def p281475180714509 := certifyBlock 281475180714509 2
    [p2, p2, p11, p61, p104871527837] (by decide +kernel)
private def p281475183863309 := certifyBlock 281475183863309 2
    [p2, p2, p7093831, p9919717] (by decide +kernel)
private def p281475194801753 := certifyBlock 281475194801753 3
    [p2, p2, p2, p7, p7, p367, p6491, p301423] (by decide +kernel)
private def p281475195345793 := certifyBlock 281475195345793 5
    [p2, p2, p2, p2, p2, p2, p2, p3, p3, p7, p19, p317, p1283, p4517] (by decide +kernel)
private def p281475197997197 := certifyBlock 281475197997197 2
    [p2, p2, p7, p37, p4127, p65833343] (by decide +kernel)
private def p281475198997529 := certifyBlock 281475198997529 3
    [p2, p2, p2, p37, p47, p48817, p414457] (by decide +kernel)
private def p281475203244617 := certifyBlock 281475203244617 3
    [p2, p2, p2, p181, p811, p239690447] (by decide +kernel)
private def p281475214232473 := certifyBlock 281475214232473 5
    [p2, p2, p2, p3, p3, p3, p13, p1607, p7549, p8263] (by decide +kernel)
private def p281475215781913 := certifyBlock 281475215781913 5
    [p2, p2, p2, p3, p3, p37, p105658864783] (by decide +kernel)
private def p281475225224029 := certifyBlock 281475225224029 2
    [p2, p2, p3, p3, p11, p41, p59981, p289033] (by decide +kernel)
private def p281475225775609 := certifyBlock 281475225775609 7
    [p2, p2, p2, p3, p619, p18946905343] (by decide +kernel)
private def p281475229420733 := certifyBlock 281475229420733 2
    [p2, p2, p43, p149, p10983113369] (by decide +kernel)
private def p281475251455529 := certifyBlock 281475251455529 3
    [p2, p2, p2, p13, p19, p142446989603] (by decide +kernel)
private def p281475262998973 := certifyBlock 281475262998973 6
    [p2, p2, p3, p3, p7, p7, p1973, p4441, p18211] (by decide +kernel)

private def witnesses : List Prime :=
  [p281474945257489, p281474980380673, p281474847227921, p281475082604557, p281475049578509,
   p281474849325097, p281474816299069, p281475050627101, p281475119824993, p281475019698277,
   p281475121922233, p281474887594189, p281474955743489, p281475022844161, p281475158094173,
   p281474855616817, p281475025990117, p281475161240153, p281474926912117, p281475163337513,
   p281475098334217, p281475166483613, p281475167532329, p281474897032201, p281474832028969,
   p281474933204317, p281474967279013, p281474942643157, p281474976717889, p281475081039749,
   p281474980913153, p281474880786577, p281474847760669, p281475018134449, p281475054306961,
   p281475089430629, p281474923252301, p281475091528429, p281474924301209, p281474958375997,
   p281475126652141, p281475194801753, p281475028623449, p281475162824809, p281474996646533,
   p281475198997529, p281475032819273, p281474899666921, p281475067943077, p281475002940389,
   p281475073188097, p281475008185489, p281475110410069, p281475077384257, p281475045407513,
   p281475114606341, p281475014479873, p281475215781913, p281474915402521, p281475152877641,
   p281475053800313, p281474954723021, p281474888671513, p281475023921989, p281474923795577,
   p281474890769833, p281475093120997, p281475225224029, p281475128245109, p281475195345793,
   p281475229420733, p281474996142157, p281475131392709, p281474894966569, p281474929041497,
   p281474963116429, p281475134540381, p281475101514661, p281475071636713, p281475138737389,
   p281474971510349, p281475006634597, p281474906508253, p281474974658201, p281474975707501,
   p281475044906789, p281475214232473, p281475081080449, p281475251455529, p281474920149673,
   p281474922248473, p281475024473581, p281475156576101, p281475127748161, p281475225775609,
   p281475262998973, p281474995645721, p281475197997197, p281474964719057, p281475031819717,
   p281475066944273, p281474967867521, p281475203244617, p281475170219029, p281475038116717,
   p281475005091149, p281475176516221, p281475177565781, p281475010338889, p281475112564249,
   p281474976263777, p281475180714509, p281475183863309, p281475050711581]

private def batches : List Nat :=
  [0x2000002800000800003a00000200000280000080002720000020010c2800000800001a00000200416a8000008000006000002000000000000800000a000002000001800000800000a000002000006800000800000a00000200001a80000080000b2000002,
   0x5000001000030400000400000d000001000001400000400002500000100000140000040000030000010000044000004000000000001000000c00000400000500000100003c4000004000005000001000001400000400001100000100000a400000400000d,
   0x200001480000080000000000020000c8800000800000a000002000002800000800000a0000020000000000008000006000002000002800000800002200000200000180000080000220000020000028000008368fba000002114ec68000008000000000002,
   0xd000001000001c000004000011000001000102400000400000500000100000000000040000030000010000000000004000005000001000000c0000040000000000010000044000004000005000001000001400000400001d000001000007400000400000d,
   0x200000000000080343520000021dc11a800000800000a0000020000028000008000052000002000002800000800000600000200004a8000008000016000002000001800000800000a000002000006800000800000a00000200027e8000008000052000002,
   0x50000010000034000004000a31000001000001400000400045d0000010000014000004000003000001000001400000400001d000001000000c00000400001d000001000001400000401a64d0000010000000000004000005000001000005c000004000005,
   0x20000028000008ac548a000002000002800000800001a0000020009fc800000800039200000200000280000080000060000020000128000008000000000002000001800000800000000000200001e8000008000092000002000002800000800000a000002,
   0x10000014000004000005000001000003400000400148d0000010044f740000040000030000010001574000004000005000001000000c000004000000000001000765400000400000d00000100000000000040000000000010000014000004000011,
   0x200002c800000800000a00000200000e8000008021d8200000200000e800000800000a0000020000038000008000006000002000002800000800001a000002000001800000802244200000200008c8000008000022000002000002800000800000a000002,
   0x1000001400000400000500000100003a40000040000110000010000034000004000003000001000069400000400000d000001000000c0000040000050000010000014000004000265000001000000000000400000500000100000a4000004000005,
   0x2000002800000800002200000200000280000082324d2000002000003800000800004a0000020000148000008000006000002000572800000800000a000002000001800000800000a00000200004a800000800000a000002000000000000800001a000002,
   0x500000100014a4000004000035000001000001400000400000b000001000001400000400000300000100f68a40000040002a5000001000000c000004000005000001000000000000400000500000100000140000040000110000010000074000004000101,
   0x200001e800000800001a0000020e0cea800000800000a000002000002800000800000a00000200000000000080000060000020000028000008000000000002000001800000800003a000002000002800000800001a00000200001280000080fc2aa000002,
   0x100002b400000400028d000001000003400000400000500000100000000000040000030000010000074000004000005000001000000c0000040a8389000001000000000000400000500000100000140000040023c900000100000340000040001cd,
   0x200014a800000800023200000201aa12800000800000a00000200000280000080000220000020000028000008000006000002000000000000800030a000002000001800000800000a000002001cf2800000800000a0000020000000000008000022000002,
   0x5000001000003400000400166d00000100000140000040003b900000100000140000040000030000010000014000004000011000001000000c00000400000700000100000140000040025b1000001000004400000400000500000100e1314000004000005,
   0x200000280000081db2f2000002000002800000800002200000200004e800000800006a00000200000280000080000060000020000068000008002c32000002000001800000800001a0000020000c88000008000182000002000002800000800000a000002,
   0xd0000010000014000004000005000001000199400000400045500000100003a40000040000030000010000034000004000005000001000000c00000400009d00000100000f40000040000110000010002474000004d9c7f500000100000140000040f91e5,
   0x20000cc800000800000a00000210d9c68000008b6ac22000002000006800000800000a000002000024800000800000600000200000280000080000b2000002000001800000816cf3a0000020001e8800000800001a000002000002800000800000a000002,
   0x473395000001000001400000400000500000109b86b40000041449b900000100028e4000004000003000001006ab14000004000011000001000000c000004000005000001000001400000402f07d0000010000034000004000005000001000002c000004000005,
   0x200000280000080004ca00000200000280000080042b200000200000880000080000220000020000368000008000006000002000000000000800000a000002000001800000800000a00000200000e800000800000a000002000000000000800000e000002,
   0x500000100001c40000040003d1000001000001400000400000d00000100000140000040000030000010000034000004000bf5000001000000c0000040000050000010000034000004000005000001000001400000415df0d000001000004400000400003d,
   0x2000006800000800000000000200002c800000800000a000002000002800000800000a0000020000038000008000006000002000002800000800003a000002000001800000800011200000200000280000080013120000020000728000008979b0a000002,
   0x4fd00000100009a400000400003d000001000004400000400000500000100000000000040000030000011a1bc84000004000005000001000000c000004000000000001000e5e400000400000500000100000140000040000000000010001954000004000025,
   0x2000006800000800004a00000200000e800000800000a000002000002800000800db8200000200000280000080000060000020002ea8000008000f9a000002000001800000800000a000002000008800000800000a0000020000068000008955f12000002,
   0x50000010000074000004000119000001000001400000400000d00000100000140000040000030000010000014000004000000000001000000c0000040000110000010000014000004002b3d00000100001940000040000050000010000044000004000005,
   0x200000280000080000e2000002000002800000803105200000200015e800000800001a00000200000280000080000060000020000e48000008000016000002000001800000800030a0000020000068000008142c72000002000002800000800000a000002,
   0x2390000010000014000004000005000001005ebf400000400003500000100000440000040000030000010000124000004000005000001000000c00000400000d000001011c8540000040000070000010000000000004000035000001000001400000400000d,
   0x2000012800000800000a0000020000d2800000800054a000002000006800000800000a0000020000088000008000006000002000002800000800005200000200000180000080000b2000002000000000000800003a000002000002800000800000a000002,
   0xd0000010000014000004000005000001004a4c40000040000000000010000044000004000003000001000000000000400000d000001000000c000004000005000001000001400000400001100000100050840000040000050000010000000000004000005,
   0x2000002800000800006a000002000002800000802f20a0000020000b08000008000d0a000002000000000000800000600000200000e800000800000a000002000001800000800000a000002000006800000800000a00000200000000000080000ca000002,
   0x5000001000001c000004000071000001000001400000404bba5000001000001400000400000300000100001b4000004001a05000001000000c0000040000050000010000000000004000005000001000001400000400000d0000010019f94000004000115,
   0x2000008800000800003a000002000012800000800000a000002000002800000800000a00000200008c80000080000060000020000028000008000022000002000001800000800000000000200000280000080000000000020000068000008000022000002,
   0x100009a400000400001d000001000003400000400000500000100000740000040000030000010000044000004000005000001000000c00000400002900000100000a4000004000005000001000001400000400000000000100163c40000040003e5,
   0x2000014800000800001a000002000000000000800000a000002000002800000800011200000200000280000080000060000020012d8800000800001a000002000001800000800000a00000200a1ca800000800000a000002000320800000800000e000002,
   0x5000001008ecb400000400000000000100000140000040000170000010000014000004000003000001000001400000400000d000001000000c00000400000000000100000140000044c68f100000100000940000040000050000010000304000004000005,
   0x2000002800000800067a000002000002800000800004a00000200000880000080000c200000200000280000080000060000020000e680000080000220000020000018000008000022000002001172800000800015a000002000002800000800000a000002,
   0x82b500000100000140000040000050000010326344000004000071000001000003400000400000300000101d8834000004000005000001000000c00000400000d00000100000440000040002a1000001000003400000400000000000100000140000040043a9,
   0x200009e800000800000a0000020012988000008000472000002000003800000800000a00000200001a8000008000006000002000002800000800007a0000020000018000008025aa2000002000080800000800001a000002000002800000800000a000002,
   0xd8d0000010000014000004000005000001000003400000400394d00000103cee04000004000003000001000007400000400003d000001000000c000004000005000001000001400000400002500000100000000000040000050000010000034000004000005,
   0x20000028000008000052000002000002800000800001a000002000012800000802d6fa0000020000068000008000006000002000000000000800000a000002000001800000800000a000002001ca0800000800000a0000020000a880000086379b2000002,
   0x50000010000034000004000000000001000001400000400001d00000100000140000040000030000010000000000004067301000001000000c00000400000500000100008b40000040000050000010000014000004000059000001000002c000004000011,
   0x2167c588000008004522000002000000000000800000a000002000002800000800000a00000200009e8000008000006000002000002800000800006a000002000001800000800001a0000020000028000008000022000002000410800000800007a000002,
   0xd00000100006140000040000290000010000fc4000004000005000001000c5740000040000030000010000034000004000005000001000000c0000040000070000010000044000004000005000001000001400000400003500000100000340000040003f1,
   0x20000568000008000022000002000420800000800000a000002000002800000800000000000200000280000080000060000020000000000008000652000002000001800000800000a000002000000000000800000a000002000030800000800003a000002,
   0x5000001000001c00000400000d000001000001400000400144d00000100000140000040000030000010000014000004000025000001000000c000004000000000001000001400000400001d00000100000340000040000050000010000734000004000005,
   0x2000002800000800002200000200000280000080000e200000200006280000080000b2000002000002800000800000600000200000880000085f12c2000002000001800000800006a000002008ed68000008327cfa000002000002800000800000a000002,
   0x5ad000001000001400000400000500000100001c400000400000d00000100000940000040000030000010000034000004000005000001000000c00000400001d000001000003400000400000000000100000d40000040000250000010000014000004d5df55,
   0x2000006800000800000a000002000080800000821ab320000020005fa800000800000a000002000030800000800000600000200000280000080000160000020000018000008006aca000002001e428000008000000000002000002800000800000a000002,
   0x3d0000010000014000004000005000001000007400000400001d00000100000000000040000030000010000094000004000011000001000000c000004000005000001000001400000400000d00000100000440000040000050000010000000000004000005,
   0x200000280000080000b2000002000002800000800002200000200000000000080000000000020000038000008000006000002000000000000800000a000002000001800000800000a000002000032800000800000a000002000006800000800006a000002,
   0x50000010000044000004000000000001000001400000400000d000001000001400000400000300000100000a400000400a8e5000001000000c0000040000050000010000124000004000005000001000001400000400000d000001000005c000004000000,
   0x20000000000008000000000002000006800000800000a000002000002800000800000a0000020001aa800000800000600000200000280000080046b200000200000180000080054020000020000028000008144cb200000200000880000080000da000002,
   0x35000001000040400000400000d000001000096400000400000500000100000000000040000030000010000094000004000005000001000000c00000400000d000001000000000000400000500000100000140000040c0e050000010001d4400000400000d,
   0x200161c800000800000000000200001a800000800000a000002000002800000800002200000200000280000080000060000020000248000008000000000002000001800000800000a000002000212800000800000a0000020000000000008000000000002,
   0x500000100004540000040000c1000001000001400000400000b0000010000014000004000003000001000001400000400000d000001000000c0000040000350000010000014000004000007000001007a6a40000040000050000010000044000004000005,
   0x20000028000008000000000002000002800000800022a000002000038800000800003a0000020000028000008000006000002000008800000800001a00000200000180000080057320000020000068000008000b2a000002000002800000800000a000002,
   0x3d000001000001400000400000500000100000440000040000e500000100000740000040000030000010000254000004000005000001000000c00000400000700000102671c400000400003d000001000000000000400000d0000010000014000004000175,
   0x2000008800000800000a000002000030800000800001a000002000014800000800000a0000020048ce8000008000006000002000002800000800015a000002000001800000800009200000200000880000080005ea000002000002800000800000a000002,
   0x110000010000014000004000005000001000003400000400000000000100002740000040000030000010000000000004000000000001000000c000004000005000001000001400000400000d000001051f6740000040000050000010000044000004000005,
   0x2000002800000800001a00000200000280000080000000000020000148000008000052000002015bd68000008000006000002620fc6800000800000a000002000001800000800000a00000220da10800000800000a00000200017c8000008005d3a000002,
   0x50000011ae70b40000040003b90000010000014000004000000000001000001400000400000300000107d328400000400000d000001000000c0000040000050000010000034000004000005000001000001400000400001d0000010000074000004000000,
   0x20236cc80000080000e20000020acb2a800000800000a000002000002800000800000a00000200000880000080000060000020000028000008000000000002000001800000800005200000200000280000080000ca000002000008800000800000e000002,
   0x21d0000010000094000004000049000001000000000000400000500000100000340000040000030000010000a34000004000005000001000000c00000400000d00000100001840000040000050000010000014000004000095000001000002c000004000095,
   0x2000000000000800001a000002000008800000800000a000002000002800000800001a000002000002800000800000600000200003680000081b8a02000002000001800000800000a000002000918800000800000a000002000240800000875e902000002,
   0x5000001000007400000400006100000100000140000040008bd00000100000140000040000030000010000014000004000000000001000000c000004000025000001000001400000400002900000100000440000040000050000010000034000004000005,
   0x20000028000008054d22000002000002800000800001a00000200000380000094e86fa00000200000280000080000060000020004208000008000022000002000001800000800001a00000200001a8000008000772000002000002800000800000a000002,
   0x250000010000014000004000005000001000004400000402af5900000100003940000040000030000010000044000004000005000001000000c000004000049000001000000000000400003500000100002b400000400033d0000010000014000004000509,
   0x2000ff0800000800000a0000020061d680000080000ca00000200004a800000800000a00000221c8ca8000008000006000002000002800000800039a000002000001800000800001a000002000014800000800007a000002000002800000800000a000002,
   0xd000001000001400000400000500000100000a4000004000b5100000100000000000040000030000010000034000004005761000001000000c00000400000500000100000140000040000070000010000c140000040000050000010000034000004000005,
   0x20000028000008000000000002000002800000800006a000002000006800000800018a00000200005a8000008000006000002000ec4800000800000a000002000001800000800000a000002000060800000800000a00000200001a80000080000c2000002,
   0x50000010e6f5e400000400000d00000100000140000040002bd000001000001400000400000300000100000740000040000f1000001000000c000004000005000001000004400000400000500000100000140000040031190000010000994000004000000,
   0x20000388000008000092000002000006800000800000a000002000002800000800000a0000020000568000008000006000002000002800000800009200000200000180000080000000000020000028000008000022000002000000000000800001a000002,
   0x1d000001000001c0000040000000000010000194000004000005000001008e9c40000040000030000010000034000004000005000001000000c0000040c52bd000001000003400000400000500000100000140000040002f9000001000a184000004000011,
   0x2000006800000800006a0000022fe74c800000800000a0000020000028000008000000000002000002800000800000600000200000680000080934e2000002000001800000800000a000002000012800000800000a00000200003680000080024e2000002,
   0x50000010000000000004000029000001000001400000400002500000100000140000040000030000010000014000004000445000001000000c000004000065000001000001400000400000d00000101917a40000040000050000010000000000004000005,
   0x2000002800000800016a00000200000280000080000000000020000000000008000182000002000002800000800000600000200001e800000800004a00000200000180000080000c20000020000248000008000022000002000002800000800000a000002,
   0x710000010000014000004000005000001000000000000400000b00000100004e400000400000300000100cb654000004000005000001000000c0000040000110000010000044000004006731000001000007400000400000d000001000001400000400001d,
   0x2000378800000800000a0000020000068000008000232000002000000000000800000a0000020000038000008000006000002000002800000800013a00000200000180000080000220000020000068000008008bb2000002000002800000800000a000002,
   0x59500000100000140000040000050000010000704000004000199000001000009400000400000300000100000000000040001fd000001000000c00000400000500000100000140000040000000000010000cd400000400000500000100000f4000004000005,
   0x20000028000008000022000002000002800000800000000000200000380000080003fa0000020002cc8000008000006000002000008800000800000a000002000001800000800000a00000204bcea800000800000a00000200001480000080099e2000002,
   0x500000100000a4000004002ba900000100000140000040000110000010000014000004000003000001000432400000400000d000001000000c000004000005000001000159400000400000500000100000140000040000ad000001000000000000400000d,
   0x20010508000008e9daa200000200000e800000800000a000002000002800000800000a0000020000b08000008000006000002000002800000800001a00000200000180000080000da000002000002800000800004a0000020010588000008000022000002,
   0x15d000001000003400000400003d000001000018400000400000500000100012740000040000030000010000000000004000005000001000000c000004001a210000010001604000004000005000001000001400000400000d00000100000a4000004000035,
   0x20000148000008003dfa00000200004e800000800000a000002000002800000800004a000002000002800000800000600000202852c8000008000000000002000001800000800000a000002000000000000800000a0000020000068000008000000000002,
   0x500000100000440000043ffbc50000010000014000004008ebd00000100000140000040000030000010000014000004000000000001000000c000004000007000001000001400000400000d0000010000124000004000005000001000002c000004000005,
   0x2000002800000800001a000002000002800000800428200000200001280000080000520000020000028000008000006000002000362800000800001a00000200000180000080022b2000002000000000000800003a000002000002800000800000a000002,
   0x290000010000014000004000005000001000ffa4000004007685000001000003400000400000300000100000f4000004000005000001000000c000004024a2d00000100000340000040000650000010000bd400000400d02100000100000140000040006cd,
   0x2002616800000800000a00000200142e8000008000000000002000008800000800000a0000020000128000008000006000002000002800000800003a00000200000180000080000c200000200000000000080aceca000002000002800000800000a000002]

private theorem checked : Strip.Exact location rows lower .top :=
  Strip.coverage (ws := batches) (cs := witnesses) box
    (by decide +kernel) (by decide +kernel)

theorem counts :
    Counts (Strip.StripPrime lower .top) 114 ∧
    Counts (Strip.StripPrime upper .bottom) 114 := by
  have h := Strip.count checked injective (by decide +kernel) (n := 114) (by decide +kernel)
  refine ⟨h,?_⟩
  unfold Strip.StripPrime at *
  rw [← shell.graph.shared_strip shell.valid opposite]
  exact h

theorem ordered :
    ports.length = 13 ∧ Strip.Ordered lower .top ports ∧ Strip.Ordered upper .bottom ports := by
  have first : Strip.Ordered lower .top ports :=
    Strip.ordered checked (by decide +kernel) (by decide +kernel)
  exact ⟨by decide,first,Strip.facing opposite first⟩

/-- Slot two is port three on both faces. -/
theorem third :
    ports[2]? = some lowerPort.members ∧ ports[2]? = some upperPort.members := by
  have pos : ports[2]? = some lowerPort.members :=
    Strip.position (port := lowerPort) (pred := Strip.members location (rows[2]'(by decide)))
      ordered.2.1 rfl (p := P) (.inl rfl) (by unfold Strip.members; decide +kernel)
  exact ⟨pos,pos⟩

end TileOp.CarryPair.Ports
