import TileOp.PrimeCertificate
import TileOp.Boundary

/-!
# Exact arithmetic for the large examples

Each certificate gives the integer, a Lucas witness and the already certified
prime factors of its predecessor, including multiplicities. The last
argument `rfl` asks the kernel to recompute all the tests.
-/

namespace TileOp.LargeExamples
open Lucas Radial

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
private def p173 := certify 173 2 [p2, p2, p43] rfl
private def p179 := certify 179 2 [p2, p89] rfl
private def p181 := certify 181 2 [p2, p2, p3, p3, p5] rfl
private def p191 := certify 191 19 [p2, p5, p19] rfl
private def p193 := certify 193 5 [p2, p2, p2, p2, p2, p2, p3] rfl
private def p197 := certify 197 2 [p2, p2, p7, p7] rfl
private def p227 := certify 227 2 [p2, p113] rfl
private def p229 := certify 229 6 [p2, p2, p3, p19] rfl
private def p233 := certify 233 3 [p2, p2, p2, p29] rfl
private def p239 := certify 239 7 [p2, p7, p17] rfl
private def p241 := certify 241 7 [p2, p2, p2, p2, p3, p5] rfl
private def p251 := certify 251 6 [p2, p5, p5, p5] rfl
private def p263 := certify 263 5 [p2, p131] rfl
private def p269 := certify 269 2 [p2, p2, p67] rfl
private def p271 := certify 271 6 [p2, p3, p3, p3, p5] rfl
private def p277 := certify 277 5 [p2, p2, p3, p23] rfl
private def p281 := certify 281 3 [p2, p2, p2, p5, p7] rfl
private def p283 := certify 283 3 [p2, p3, p47] rfl
private def p307 := certify 307 5 [p2, p3, p3, p17] rfl
private def p311 := certify 311 17 [p2, p5, p31] rfl
private def p313 := certify 313 10 [p2, p2, p2, p3, p13] rfl
private def p317 := certify 317 2 [p2, p2, p79] rfl
private def p331 := certify 331 3 [p2, p3, p5, p11] rfl
private def p349 := certify 349 2 [p2, p2, p3, p29] rfl
private def p367 := certify 367 6 [p2, p3, p61] rfl
private def p373 := certify 373 2 [p2, p2, p3, p31] rfl
private def p379 := certify 379 2 [p2, p3, p3, p3, p7] rfl
private def p397 := certify 397 5 [p2, p2, p3, p3, p11] rfl
private def p409 := certify 409 21 [p2, p2, p2, p3, p17] rfl
private def p419 := certify 419 2 [p2, p11, p19] rfl
private def p421 := certify 421 2 [p2, p2, p3, p5, p7] rfl
private def p431 := certify 431 7 [p2, p5, p43] rfl
private def p433 := certify 433 5 [p2, p2, p2, p2, p3, p3, p3] rfl
private def p439 := certify 439 15 [p2, p3, p73] rfl
private def p457 := certify 457 13 [p2, p2, p2, p3, p19] rfl
private def p479 := certify 479 13 [p2, p239] rfl
private def p487 := certify 487 3 [p2, p3, p3, p3, p3, p3] rfl
private def p499 := certify 499 7 [p2, p3, p83] rfl
private def p503 := certify 503 5 [p2, p251] rfl
private def p509 := certify 509 2 [p2, p2, p127] rfl
private def p541 := certify 541 2 [p2, p2, p3, p3, p3, p5] rfl
private def p563 := certify 563 2 [p2, p281] rfl
private def p577 := certify 577 5 [p2, p2, p2, p2, p2, p2, p3, p3] rfl
private def p593 := certify 593 3 [p2, p2, p2, p2, p37] rfl
private def p601 := certify 601 7 [p2, p2, p2, p3, p5, p5] rfl
private def p613 := certify 613 2 [p2, p2, p3, p3, p17] rfl
private def p617 := certify 617 3 [p2, p2, p2, p7, p11] rfl
private def p619 := certify 619 2 [p2, p3, p103] rfl
private def p653 := certify 653 2 [p2, p2, p163] rfl
private def p673 := certify 673 5 [p2, p2, p2, p2, p2, p3, p7] rfl
private def p677 := certify 677 2 [p2, p2, p13, p13] rfl
private def p683 := certify 683 5 [p2, p11, p31] rfl
private def p691 := certify 691 3 [p2, p3, p5, p23] rfl
private def p701 := certify 701 2 [p2, p2, p5, p5, p7] rfl
private def p727 := certify 727 5 [p2, p3, p11, p11] rfl
private def p743 := certify 743 5 [p2, p7, p53] rfl
private def p751 := certify 751 3 [p2, p3, p5, p5, p5] rfl
private def p761 := certify 761 6 [p2, p2, p2, p5, p19] rfl
private def p769 := certify 769 11 [p2, p2, p2, p2, p2, p2, p2, p2, p3] rfl
private def p773 := certify 773 2 [p2, p2, p193] rfl
private def p787 := certify 787 2 [p2, p3, p131] rfl
private def p821 := certify 821 2 [p2, p2, p5, p41] rfl
private def p839 := certify 839 11 [p2, p419] rfl
private def p853 := certify 853 2 [p2, p2, p3, p71] rfl
private def p911 := certify 911 17 [p2, p5, p7, p13] rfl
private def p937 := certify 937 5 [p2, p2, p2, p3, p3, p13] rfl
private def p953 := certify 953 3 [p2, p2, p2, p7, p17] rfl
private def p967 := certify 967 5 [p2, p3, p7, p23] rfl
private def p1013 := certify 1013 3 [p2, p2, p11, p23] rfl
private def p1019 := certify 1019 2 [p2, p509] rfl
private def p1021 := certify 1021 10 [p2, p2, p3, p5, p17] rfl
private def p1033 := certify 1033 5 [p2, p2, p2, p3, p43] rfl
private def p1091 := certify 1091 2 [p2, p5, p109] rfl
private def p1171 := certify 1171 2 [p2, p3, p3, p5, p13] rfl
private def p1201 := certify 1201 11 [p2, p2, p2, p2, p3, p5, p5] rfl
private def p1249 := certify 1249 7 [p2, p2, p2, p2, p2, p3, p13] rfl
private def p1259 := certify 1259 2 [p2, p17, p37] rfl
private def p1277 := certify 1277 2 [p2, p2, p11, p29] rfl
private def p1307 := certify 1307 2 [p2, p653] rfl
private def p1361 := certify 1361 3 [p2, p2, p2, p2, p5, p17] rfl
private def p1367 := certify 1367 5 [p2, p683] rfl
private def p1373 := certify 1373 2 [p2, p2, p7, p7, p7] rfl
private def p1409 := certify 1409 3 [p2, p2, p2, p2, p2, p2, p2, p11] rfl
private def p1451 := certify 1451 2 [p2, p5, p5, p29] rfl
private def p1487 := certify 1487 5 [p2, p743] rfl
private def p1523 := certify 1523 2 [p2, p761] rfl
private def p1571 := certify 1571 2 [p2, p5, p157] rfl
private def p1601 := certify 1601 3 [p2, p2, p2, p2, p2, p2, p5, p5] rfl
private def p1607 := certify 1607 5 [p2, p11, p73] rfl
private def p1667 := certify 1667 2 [p2, p7, p7, p17] rfl
private def p1669 := certify 1669 2 [p2, p2, p3, p139] rfl
private def p1733 := certify 1733 2 [p2, p2, p433] rfl
private def p1741 := certify 1741 2 [p2, p2, p3, p5, p29] rfl
private def p1801 := certify 1801 11 [p2, p2, p2, p3, p3, p5, p5] rfl
private def p1823 := certify 1823 5 [p2, p911] rfl
private def p1867 := certify 1867 2 [p2, p3, p311] rfl
private def p1889 := certify 1889 3 [p2, p2, p2, p2, p2, p59] rfl
private def p1973 := certify 1973 2 [p2, p2, p17, p29] rfl
private def p2017 := certify 2017 5 [p2, p2, p2, p2, p2, p3, p3, p7] rfl
private def p2161 := certify 2161 23 [p2, p2, p2, p2, p3, p3, p3, p5] rfl
private def p2203 := certify 2203 5 [p2, p3, p367] rfl
private def p2237 := certify 2237 2 [p2, p2, p13, p43] rfl
private def p2239 := certify 2239 3 [p2, p3, p373] rfl
private def p2309 := certify 2309 2 [p2, p2, p577] rfl
private def p2351 := certify 2351 13 [p2, p5, p5, p47] rfl
private def p2411 := certify 2411 6 [p2, p5, p241] rfl
private def p2549 := certify 2549 2 [p2, p2, p7, p7, p13] rfl
private def p2617 := certify 2617 5 [p2, p2, p2, p3, p109] rfl
private def p2657 := certify 2657 3 [p2, p2, p2, p2, p2, p83] rfl
private def p2663 := certify 2663 5 [p2, p11, p11, p11] rfl
private def p2801 := certify 2801 3 [p2, p2, p2, p2, p5, p5, p7] rfl
private def p2819 := certify 2819 2 [p2, p1409] rfl
private def p2897 := certify 2897 3 [p2, p2, p2, p2, p181] rfl
private def p2953 := certify 2953 13 [p2, p2, p2, p3, p3, p41] rfl
private def p3011 := certify 3011 2 [p2, p5, p7, p43] rfl
private def p3019 := certify 3019 2 [p2, p3, p503] rfl
private def p3037 := certify 3037 2 [p2, p2, p3, p11, p23] rfl
private def p3109 := certify 3109 6 [p2, p2, p3, p7, p37] rfl
private def p3271 := certify 3271 3 [p2, p3, p5, p109] rfl
private def p3391 := certify 3391 3 [p2, p3, p5, p113] rfl
private def p3407 := certify 3407 5 [p2, p13, p131] rfl
private def p3491 := certify 3491 2 [p2, p5, p349] rfl
private def p3529 := certify 3529 17 [p2, p2, p2, p3, p3, p7, p7] rfl
private def p3547 := certify 3547 2 [p2, p3, p3, p197] rfl
private def p3727 := certify 3727 3 [p2, p3, p3, p3, p3, p23] rfl
private def p3761 := certify 3761 3 [p2, p2, p2, p2, p5, p47] rfl
private def p3851 := certify 3851 2 [p2, p5, p5, p7, p11] rfl
private def p3881 := certify 3881 13 [p2, p2, p2, p5, p97] rfl
private def p4001 := certify 4001 3 [p2, p2, p2, p2, p2, p5, p5, p5] rfl
private def p4003 := certify 4003 2 [p2, p3, p23, p29] rfl
private def p4091 := certify 4091 2 [p2, p5, p409] rfl
private def p4111 := certify 4111 12 [p2, p3, p5, p137] rfl
private def p4201 := certify 4201 11 [p2, p2, p2, p3, p5, p5, p7] rfl
private def p4289 := certify 4289 3 [p2, p2, p2, p2, p2, p2, p67] rfl
private def p4363 := certify 4363 2 [p2, p3, p727] rfl
private def p5009 := certify 5009 3 [p2, p2, p2, p2, p313] rfl
private def p5639 := certify 5639 7 [p2, p2819] rfl
private def p5783 := certify 5783 7 [p2, p7, p7, p59] rfl
private def p6079 := certify 6079 17 [p2, p3, p1013] rfl
private def p6089 := certify 6089 3 [p2, p2, p2, p761] rfl
private def p6263 := certify 6263 5 [p2, p31, p101] rfl
private def p6607 := certify 6607 3 [p2, p3, p3, p367] rfl
private def p6761 := certify 6761 3 [p2, p2, p2, p5, p13, p13] rfl
private def p6781 := certify 6781 2 [p2, p2, p3, p5, p113] rfl
private def p6863 := certify 6863 5 [p2, p47, p73] rfl
private def p6983 := certify 6983 5 [p2, p3491] rfl
private def p7129 := certify 7129 7 [p2, p2, p2, p3, p3, p3, p3, p11] rfl
private def p7177 := certify 7177 10 [p2, p2, p2, p3, p13, p23] rfl
private def p7309 := certify 7309 6 [p2, p2, p3, p3, p7, p29] rfl
private def p7523 := certify 7523 2 [p2, p3761] rfl
private def p8069 := certify 8069 2 [p2, p2, p2017] rfl
private def p8167 := certify 8167 3 [p2, p3, p1361] rfl
private def p8237 := certify 8237 2 [p2, p2, p29, p71] rfl
private def p8501 := certify 8501 7 [p2, p2, p5, p5, p5, p17] rfl
private def p8677 := certify 8677 2 [p2, p2, p3, p3, p241] rfl
private def p8689 := certify 8689 13 [p2, p2, p2, p2, p3, p181] rfl
private def p8803 := certify 8803 2 [p2, p3, p3, p3, p163] rfl
private def p8893 := certify 8893 5 [p2, p2, p3, p3, p13, p19] rfl
private def p9439 := certify 9439 22 [p2, p3, p11, p11, p13] rfl
private def p9689 := certify 9689 3 [p2, p2, p2, p7, p173] rfl
private def p9907 := certify 9907 2 [p2, p3, p13, p127] rfl
private def p9923 := certify 9923 2 [p2, p11, p11, p41] rfl
private def p10061 := certify 10061 3 [p2, p2, p5, p503] rfl
private def p10093 := certify 10093 2 [p2, p2, p3, p29, p29] rfl
private def p10457 := certify 10457 3 [p2, p2, p2, p1307] rfl
private def p10601 := certify 10601 3 [p2, p2, p2, p5, p5, p53] rfl
private def p10939 := certify 10939 3 [p2, p3, p1823] rfl
private def p11279 := certify 11279 7 [p2, p5639] rfl
private def p12437 := certify 12437 2 [p2, p2, p3109] rfl
private def p12527 := certify 12527 5 [p2, p6263] rfl
private def p13337 := certify 13337 3 [p2, p2, p2, p1667] rfl
private def p13523 := certify 13523 2 [p2, p6761] rfl
private def p13711 := certify 13711 6 [p2, p3, p5, p457] rfl
private def p13967 := certify 13967 5 [p2, p6983] rfl
private def p14779 := certify 14779 3 [p2, p3, p3, p821] rfl
private def p14897 := certify 14897 3 [p2, p2, p2, p2, p7, p7, p19] rfl
private def p14947 := certify 14947 2 [p2, p3, p47, p53] rfl
private def p15149 := certify 15149 2 [p2, p2, p7, p541] rfl
private def p15329 := certify 15329 3 [p2, p2, p2, p2, p2, p479] rfl
private def p16139 := certify 16139 2 [p2, p8069] rfl
private def p18379 := certify 18379 3 [p2, p3, p3, p1021] rfl
private def p18439 := certify 18439 3 [p2, p3, p7, p439] rfl
private def p19289 := certify 19289 3 [p2, p2, p2, p2411] rfl
private def p21149 := certify 21149 3 [p2, p2, p17, p311] rfl
private def p22031 := certify 22031 7 [p2, p5, p2203] rfl
private def p22037 := certify 22037 2 [p2, p2, p7, p787] rfl
private def p22073 := certify 22073 3 [p2, p2, p2, p31, p89] rfl
private def p24971 := certify 24971 2 [p2, p5, p11, p227] rfl
private def p25471 := certify 25471 6 [p2, p3, p3, p5, p283] rfl
private def p26681 := certify 26681 6 [p2, p2, p2, p5, p23, p29] rfl
private def p29789 := certify 29789 2 [p2, p2, p11, p677] rfl
private def p30403 := certify 30403 5 [p2, p3, p3, p3, p563] rfl
private def p30713 := certify 30713 3 [p2, p2, p2, p11, p349] rfl
private def p30809 := certify 30809 3 [p2, p2, p2, p3851] rfl
private def p32371 := certify 32371 2 [p2, p3, p5, p13, p83] rfl
private def p33013 := certify 33013 5 [p2, p2, p3, p3, p7, p131] rfl
private def p34031 := certify 34031 7 [p2, p5, p41, p83] rfl
private def p35407 := certify 35407 6 [p2, p3, p3, p7, p281] rfl
private def p37991 := certify 37991 7 [p2, p5, p29, p131] rfl
private def p39901 := certify 39901 2 [p2, p2, p3, p5, p5, p7, p19] rfl
private def p39989 := certify 39989 2 [p2, p2, p13, p769] rfl
private def p41627 := certify 41627 2 [p2, p13, p1601] rfl
private def p43063 := certify 43063 3 [p2, p3, p7177] rfl
private def p45641 := certify 45641 11 [p2, p2, p2, p5, p7, p163] rfl
private def p45823 := certify 45823 3 [p2, p3, p7, p1091] rfl
private def p47743 := certify 47743 3 [p2, p3, p73, p109] rfl
private def p53093 := certify 53093 2 [p2, p2, p13, p1021] rfl
private def p53633 := certify 53633 3 [p2, p2, p2, p2, p2, p2, p2, p419] rfl
private def p59999 := certify 59999 7 [p2, p131, p229] rfl
private def p63421 := certify 63421 2 [p2, p2, p3, p5, p7, p151] rfl
private def p68581 := certify 68581 6 [p2, p2, p3, p3, p3, p5, p127] rfl
private def p68863 := certify 68863 3 [p2, p3, p23, p499] rfl
private def p71809 := certify 71809 7 [p2, p2, p2, p2, p2, p2, p2, p3, p11, p17] rfl
private def p73091 := certify 73091 2 [p2, p5, p7309] rfl
private def p78233 := certify 78233 3 [p2, p2, p2, p7, p11, p127] rfl
private def p89561 := certify 89561 3 [p2, p2, p2, p5, p2239] rfl
private def p90247 := certify 90247 5 [p2, p3, p13, p13, p89] rfl
private def p92569 := certify 92569 31 [p2, p2, p2, p3, p7, p19, p29] rfl
private def p99317 := certify 99317 2 [p2, p2, p7, p3547] rfl
private def p106187 := certify 106187 2 [p2, p53093] rfl
private def p110183 := certify 110183 5 [p2, p89, p619] rfl
private def p115211 := certify 115211 2 [p2, p5, p41, p281] rfl
private def p120689 := certify 120689 3 [p2, p2, p2, p2, p19, p397] rfl
private def p144667 := certify 144667 3 [p2, p3, p3, p3, p3, p19, p47] rfl
private def p150431 := certify 150431 7 [p2, p5, p7, p7, p307] rfl
private def p159463 := certify 159463 3 [p2, p3, p3, p3, p2953] rfl
private def p180883 := certify 180883 2 [p2, p3, p3, p13, p773] rfl
private def p183949 := certify 183949 6 [p2, p2, p3, p15329] rfl
private def p183979 := certify 183979 2 [p2, p3, p3, p3, p3407] rfl
private def p202879 := certify 202879 3 [p2, p3, p3, p3, p13, p17, p17] rfl
private def p208189 := certify 208189 2 [p2, p2, p3, p3, p5783] rfl
private def p210359 := certify 210359 7 [p2, p17, p23, p269] rfl
private def p213449 := certify 213449 3 [p2, p2, p2, p26681] rfl
private def p214163 := certify 214163 5 [p2, p13, p8237] rfl
private def p216233 := certify 216233 3 [p2, p2, p2, p151, p179] rfl
private def p218453 := certify 218453 2 [p2, p2, p13, p4201] rfl
private def p240259 := certify 240259 2 [p2, p3, p23, p1741] rfl
private def p275453 := certify 275453 2 [p2, p2, p68863] rfl
private def p355913 := certify 355913 3 [p2, p2, p2, p17, p2617] rfl
private def p357229 := certify 357229 7 [p2, p2, p3, p3, p9923] rfl
private def p360163 := certify 360163 3 [p2, p3, p3, p11, p17, p107] rfl
private def p365129 := certify 365129 3 [p2, p2, p2, p45641] rfl
private def p474557 := certify 474557 2 [p2, p2, p29, p4091] rfl
private def p542987 := certify 542987 2 [p2, p83, p3271] rfl
private def p547229 := certify 547229 2 [p2, p2, p11, p12437] rfl
private def p601831 := certify 601831 3 [p2, p3, p3, p3, p3, p5, p743] rfl
private def p634211 := certify 634211 6 [p2, p5, p63421] rfl
private def p661099 := certify 661099 2 [p2, p3, p110183] rfl
private def p670511 := certify 670511 14 [p2, p5, p19, p3529] rfl
private def p733169 := certify 733169 3 [p2, p2, p2, p2, p45823] rfl
private def p832757 := certify 832757 2 [p2, p2, p208189] rfl
private def p1072429 := certify 1072429 2 [p2, p2, p3, p7, p17, p751] rfl
private def p1079983 := certify 1079983 5 [p2, p3, p3, p59999] rfl
private def p1080223 := certify 1080223 7 [p2, p3, p11, p13, p1259] rfl
private def p1097377 := certify 1097377 5 [p2, p2, p2, p2, p2, p3, p7, p23, p71] rfl
private def p1101619 := certify 1101619 2 [p2, p3, p3, p7, p7, p1249] rfl
private def p1341023 := certify 1341023 5 [p2, p670511] rfl
private def p2088623 := certify 2088623 5 [p2, p41, p25471] rfl
private def p2806049 := certify 2806049 3 [p2, p2, p2, p2, p2, p7, p12527] rfl
private def p2847343 := certify 2847343 5 [p2, p3, p474557] rfl
private def p2883109 := certify 2883109 6 [p2, p2, p3, p240259] rfl
private def p3173633 := certify 3173633 3 [p2, p2, p2, p2, p2, p2, p2, p2, p7, p7, p11, p23] rfl
private def p3326069 := certify 3326069 2 [p2, p2, p29, p53, p541] rfl
private def p4268981 := certify 4268981 2 [p2, p2, p5, p213449] rfl
private def p4269877 := certify 4269877 2 [p2, p2, p3, p13, p101, p271] rfl
private def p4270957 := certify 4270957 5 [p2, p2, p3, p355913] rfl
private def p4272973 := certify 4272973 23 [p2, p2, p3, p11, p32371] rfl
private def p4274989 := certify 4274989 2 [p2, p2, p3, p41, p8689] rfl
private def p4277849 := certify 4277849 3 [p2, p2, p2, p29, p18439] rfl
private def p4278649 := certify 4278649 13 [p2, p2, p2, p3, p11, p19, p853] rfl
private def p4279433 := certify 4279433 3 [p2, p2, p2, p53, p10093] rfl
private def p4281337 := certify 4281337 15 [p2, p2, p2, p3, p3, p3, p3, p6607] rfl
private def p4283261 := certify 4283261 2 [p2, p2, p5, p214163] rfl
private def p4285861 := certify 4285861 2 [p2, p2, p3, p5, p61, p1171] rfl
private def p4286749 := certify 4286749 2 [p2, p2, p3, p357229] rfl
private def p4289617 := certify 4289617 5 [p2, p2, p2, p2, p3, p3, p29789] rfl
private def p4289717 := certify 4289717 2 [p2, p2, p1072429] rfl
private def p4290337 := certify 4290337 5 [p2, p2, p2, p2, p2, p3, p3, p14897] rfl
private def p4290641 := certify 4290641 3 [p2, p2, p2, p2, p5, p53633] rfl
private def p4293713 := certify 4293713 3 [p2, p2, p2, p2, p101, p2657] rfl
private def p4295209 := certify 4295209 11 [p2, p2, p2, p3, p191, p937] rfl
private def p4298113 := certify 4298113 11 [p2, p2, p2, p2, p2, p2, p2, p3, p3, p7, p13, p41] rfl
private def p4298929 := certify 4298929 7 [p2, p2, p2, p2, p3, p89561] rfl
private def p4301837 := certify 4301837 2 [p2, p2, p7, p11, p13967] rfl
private def p4301917 := certify 4301917 5 [p2, p2, p3, p37, p9689] rfl
private def p4302317 := certify 4302317 2 [p2, p2, p71, p15149] rfl
private def p4303157 := certify 4303157 2 [p2, p2, p11, p13, p7523] rfl
private def p4303501 := certify 4303501 7 [p2, p2, p3, p5, p5, p5, p19, p151] rfl
private def p4306109 := certify 4306109 2 [p2, p2, p107, p10061] rfl
private def p4306301 := certify 4306301 2 [p2, p2, p5, p5, p43063] rfl
private def p4306921 := certify 4306921 13 [p2, p2, p2, p3, p5, p19, p1889] rfl
private def p4307561 := certify 4307561 3 [p2, p2, p2, p5, p113, p953] rfl
private def p4307741 := certify 4307741 2 [p2, p2, p5, p43, p5009] rfl
private def p4308329 := certify 4308329 3 [p2, p2, p2, p131, p4111] rfl
private def p4308541 := certify 4308541 2 [p2, p2, p3, p5, p71809] rfl
private def p4310737 := certify 4310737 5 [p2, p2, p2, p2, p3, p31, p2897] rfl
private def p4311001 := certify 4311001 19 [p2, p2, p2, p3, p3, p5, p5, p5, p479] rfl
private def p4312177 := certify 4312177 5 [p2, p2, p2, p2, p3, p11, p8167] rfl
private def p4314953 := certify 4314953 3 [p2, p2, p2, p31, p127, p137] rfl
private def p4315529 := certify 4315529 6 [p2, p2, p2, p7, p7, p101, p109] rfl
private def p4318813 := certify 4318813 2 [p2, p2, p3, p3, p3, p39989] rfl
private def p4319453 := certify 4319453 2 [p2, p2, p109, p9907] rfl
private def p4319933 := certify 4319933 2 [p2, p2, p1079983] rfl
private def p4320109 := certify 4320109 10 [p2, p2, p3, p3, p3, p13, p17, p181] rfl
private def p4320893 := certify 4320893 2 [p2, p2, p1080223] rfl
private def p4323841 := certify 4323841 13 [p2, p2, p2, p2, p2, p2, p2, p2, p2, p3, p5, p563] rfl
private def p4326841 := certify 4326841 58 [p2, p2, p2, p3, p3, p5, p7, p17, p101] rfl
private def p4327241 := certify 4327241 6 [p2, p2, p2, p5, p251, p431] rfl
private def p4327361 := certify 4327361 3 [p2, p2, p2, p2, p2, p2, p5, p13523] rfl
private def p4327489 := certify 4327489 7 [p2, p2, p2, p2, p2, p2, p3, p3, p11, p683] rfl
private def p4328249 := certify 4328249 3 [p2, p2, p2, p89, p6079] rfl
private def p4328609 := certify 4328609 3 [p2, p2, p2, p2, p2, p17, p73, p109] rfl
private def p4329209 := certify 4329209 3 [p2, p2, p2, p13, p41627] rfl
private def p4331137 := certify 4331137 5 [p2, p2, p2, p2, p2, p2, p2, p3, p11279] rfl
private def p4331857 := certify 4331857 5 [p2, p2, p2, p2, p3, p90247] rfl
private def p4332677 := certify 4332677 2 [p2, p2, p79, p13711] rfl
private def p4335949 := certify 4335949 2 [p2, p2, p3, p3, p43, p2801] rfl
private def p4336093 := certify 4336093 2 [p2, p2, p3, p3, p3, p3, p3, p3, p1487] rfl
private def p4339289 := certify 4339289 3 [p2, p2, p2, p251, p2161] rfl
private def p4341193 := certify 4341193 5 [p2, p2, p2, p3, p180883] rfl
private def p4341593 := certify 4341593 3 [p2, p2, p2, p397, p1367] rfl
private def p4343497 := certify 4343497 5 [p2, p2, p2, p3, p71, p2549] rfl
private def p4343681 := certify 4343681 3 [p2, p2, p2, p2, p2, p2, p2, p5, p11, p617] rfl
private def p4343897 := certify 4343897 3 [p2, p2, p2, p542987] rfl
private def p4351757 := certify 4351757 2 [p2, p2, p677, p1607] rfl
private def p4352237 := certify 4352237 2 [p2, p2, p7, p37, p4201] rfl
private def p4355969 := certify 4355969 3 [p2, p2, p2, p2, p2, p2, p2, p34031] rfl
private def p4356353 := certify 4356353 3 [p2, p2, p2, p2, p2, p2, p2, p2, p7, p11, p13, p17] rfl
private def p4360273 := certify 4360273 15 [p2, p2, p2, p2, p3, p7, p19, p683] rfl
private def p4361113 := certify 4361113 5 [p2, p2, p2, p3, p3, p7, p17, p509] rfl
private def p4361593 := certify 4361593 5 [p2, p2, p2, p3, p263, p691] rfl
private def p4365521 := certify 4365521 3 [p2, p2, p2, p2, p5, p197, p277] rfl
private def p4366421 := certify 4366421 2 [p2, p2, p5, p233, p937] rfl
private def p4366837 := certify 4366837 5 [p2, p2, p3, p3, p101, p1201] rfl
private def p4368629 := certify 4368629 2 [p2, p2, p11, p43, p2309] rfl
private def p4369061 := certify 4369061 2 [p2, p2, p5, p218453] rfl
private def p4369949 := certify 4369949 2 [p2, p2, p11, p99317] rfl
private def p4372957 := certify 4372957 14 [p2, p2, p3, p3, p7, p7, p37, p67] rfl
private def p4374217 := certify 4374217 10 [p2, p2, p2, p3, p3, p3, p7, p11, p263] rfl
private def p4376993 := certify 4376993 3 [p2, p2, p2, p2, p2, p19, p23, p313] rfl
private def p4377089 := certify 4377089 3 [p2, p2, p2, p2, p2, p2, p2, p2, p2, p83, p103] rfl
private def p4377193 := certify 4377193 5 [p2, p2, p2, p3, p271, p673] rfl
private def p4377833 := certify 4377833 3 [p2, p2, p2, p547229] rfl
private def p4379273 := certify 4379273 3 [p2, p2, p2, p19, p47, p613] rfl
private def p4381049 := certify 4381049 3 [p2, p2, p2, p7, p78233] rfl
private def p4381549 := certify 4381549 2 [p2, p2, p3, p365129] rfl
private def p4382953 := certify 4382953 5 [p2, p2, p2, p3, p7, p7, p3727] rfl
private def p4383149 := certify 4383149 3 [p2, p2, p7, p7, p11, p19, p107] rfl
private def p4385461 := certify 4385461 2 [p2, p2, p3, p5, p73091] rfl
private def p4386061 := certify 4386061 14 [p2, p2, p3, p3, p5, p7, p59, p59] rfl
private def p4386517 := certify 4386517 5 [p2, p2, p3, p43, p8501] rfl
private def p4389509 := certify 4389509 2 [p2, p2, p1097377] rfl
private def p4389601 := certify 4389601 11 [p2, p2, p2, p2, p2, p3, p5, p5, p31, p59] rfl
private def p4389809 := certify 4389809 3 [p2, p2, p2, p2, p17, p16139] rfl
private def p4390181 := certify 4390181 2 [p2, p2, p5, p227, p967] rfl
private def p4390469 := certify 4390469 2 [p2, p2, p31, p35407] rfl
private def p4391941 := certify 4391941 2 [p2, p2, p3, p5, p7, p10457] rfl
private def p4394441 := certify 4394441 3 [p2, p2, p2, p5, p61, p1801] rfl
private def p4394737 := certify 4394737 5 [p2, p2, p2, p2, p3, p3, p3, p3, p3391] rfl
private def p4395817 := certify 4395817 5 [p2, p2, p2, p3, p3, p3, p47, p433] rfl
private def p4397893 := certify 4397893 2 [p2, p2, p3, p19, p19289] rfl
private def p4406201 := certify 4406201 3 [p2, p2, p2, p5, p5, p22031] rfl
private def p4406477 := certify 4406477 2 [p2, p2, p1101619] rfl
private def p4406957 := certify 4406957 2 [p2, p2, p29, p37991] rfl
private def p4407401 := certify 4407401 3 [p2, p2, p2, p5, p5, p22037] rfl
private def p4407917 := certify 4407917 2 [p2, p2, p127, p8677] rfl
private def p4408301 := certify 4408301 3 [p2, p2, p5, p5, p13, p3391] rfl
private def p4410841 := certify 4410841 11 [p2, p2, p2, p3, p5, p7, p59, p89] rfl
private def p4410961 := certify 4410961 29 [p2, p2, p2, p2, p3, p5, p18379] rfl
private def p4411369 := certify 4411369 17 [p2, p2, p2, p3, p3, p3, p13, p1571] rfl
private def p4414601 := certify 4414601 3 [p2, p2, p2, p5, p5, p22073] rfl
private def p4414777 := certify 4414777 7 [p2, p2, p2, p3, p183949] rfl
private def p4415357 := certify 4415357 2 [p2, p2, p11, p23, p4363] rfl
private def p4415497 := certify 4415497 5 [p2, p2, p2, p3, p183979] rfl
private def p4419773 := certify 4419773 2 [p2, p2, p7, p23, p6863] rfl
private def p4420613 := certify 4420613 2 [p2, p2, p7, p17, p37, p251] rfl
private def p4421213 := certify 4421213 2 [p2, p2, p163, p6781] rfl
private def p4716847 := certify 4716847 17 [p2, p3, p3, p3, p113, p773] rfl
private def p5030593 := certify 5030593 10 [p2, p2, p2, p2, p2, p2, p3, p7, p19, p197] rfl
private def p5068757 := certify 5068757 5 [p2, p2, p7, p7, p11, p2351] rfl
private def p5282443 := certify 5282443 2 [p2, p3, p3, p3, p11, p8893] rfl
private def p7590659 := certify 7590659 2 [p2, p41, p92569] rfl
private def p8424137 := certify 8424137 3 [p2, p2, p2, p7, p150431] rfl
private def p10452319 := certify 10452319 3 [p2, p3, p19, p277, p331] rfl
private def p11967139 := certify 11967139 2 [p2, p3, p3, p67, p9923] rfl
private def p13581457 := certify 13581457 5 [p2, p2, p2, p2, p3, p7, p83, p487] rfl
private def p19431101 := certify 19431101 2 [p2, p2, p5, p5, p13, p14947] rfl
private def p23422799 := certify 23422799 11 [p2, p7, p67, p24971] rfl
private def p23852971 := certify 23852971 7 [p2, p3, p3, p5, p47, p5639] rfl
private def p31694659 := certify 31694659 3 [p2, p3, p5282443] rfl
private def p36359797 := certify 36359797 2 [p2, p2, p3, p11, p275453] rfl
private def p46845599 := certify 46845599 11 [p2, p23422799] rfl
private def p50508883 := certify 50508883 14 [p2, p3, p3, p2806049] rfl
private def p62485613 := certify 62485613 2 [p2, p2, p7, p151, p14779] rfl
private def p89867347 := certify 89867347 2 [p2, p3, p29, p239, p2161] rfl
private def p197955631 := certify 197955631 12 [p2, p3, p3, p3, p5, p733169] rfl
private def p303053299 := certify 303053299 2 [p2, p3, p50508883] rfl
private def p631353433 := certify 631353433 11 [p2, p2, p2, p3, p19, p29, p47743] rfl
private def p694497043 := certify 694497043 2 [p2, p3, p3, p43, p233, p3851] rfl
private def p786223189 := certify 786223189 6 [p2, p2, p3, p3, p101, p216233] rfl
private def p984310883 := certify 984310883 2 [p2, p367, p1341023] rfl
private def p2100945047 := certify 2100945047 5 [p2, p331, p3173633] rfl
private def p2451053369 := certify 2451053369 3 [p2, p2, p2, p79, p1277, p3037] rfl
private def p3676697951 := certify 3676697951 11 [p2, p5, p5, p17, p101, p113, p379] rfl
private def p3968555029 := certify 3968555029 6 [p2, p2, p3, p37, p83, p113, p953] rfl
private def p4807835779 := certify 4807835779 3 [p2, p3, p59, p13581457] rfl
private def p5555688361 := certify 5555688361 14 [p2, p2, p2, p3, p5, p73, p634211] rfl
private def p6579354101 := certify 6579354101 2 [p2, p2, p5, p5, p11, p839, p7129] rfl
private def p8333964517 := certify 8333964517 5 [p2, p2, p3, p694497043] rfl
private def p41669326579 := certify 41669326579 10 [p2, p3, p11, p631353433] rfl
private def p83336320579 := certify 83336320579 2 [p2, p3, p7, p23, p541, p159463] rfl
private def p125009982221 := certify 125009982221 2 [p2, p2, p5, p30809, p202879] rfl
private def p1000019750453 := certify 1000019750453 2 [p2, p2, p4001, p62485613] rfl
private def p1000019760049 := certify 1000019760049 11 [p2, p2, p2, p2, p3, p3, p33013, p210359] rfl
private def p1000019895233 := certify 1000019895233 5
    [p2, p2, p2, p2, p2, p2, p37, p41, p97, p106187] rfl
private def p1000023779297 := certify 1000023779297 3 [p2, p2, p2, p2, p2, p23, p179, p7590659] rfl
private def p1000023904981 := certify 1000023904981 6 [p2, p2, p3, p3, p5, p5555688361] rfl
private def p1000025813021 := certify 1000025813021 2 [p2, p2, p5, p13, p73, p1733, p30403] rfl
private def p1000027856521 := certify 1000027856521 17
    [p2, p2, p2, p3, p3, p3, p3, p5, p7, p11, p19, p113, p1867] rfl
private def p1000029774553 := certify 1000029774553 10 [p2, p2, p2, p3, p17, p2451053369] rfl
private def p1000029842033 := certify 1000029842033 3 [p2, p2, p2, p2, p13, p4807835779] rfl
private def p1000029880769 := certify 1000029880769 6
    [p2, p2, p2, p2, p2, p2, p17, p29, p31694659] rfl
private def p1000031856569 := certify 1000031856569 3 [p2, p2, p2, p47, p431, p701, p8803] rfl
private def p1000033784221 := certify 1000033784221 7 [p2, p2, p3, p5, p115211, p144667] rfl
private def p1000035789061 := certify 1000035789061 14 [p2, p2, p3, p5, p7, p11, p601, p360163] rfl
private def p1000035846949 := certify 1000035846949 7 [p2, p2, p3, p83336320579] rfl
private def p1000039856689 := certify 1000039856689 7 [p2, p2, p2, p2, p3, p3, p191, p36359797] rfl
private def p1000041832549 := certify 1000041832549 2 [p2, p2, p3, p3, p11, p23, p1601, p68581] rfl
private def p1000043808461 := certify 1000043808461 2 [p2, p2, p5, p17, p1033, p2847343] rfl
private def p1000043837417 := certify 1000043837417 3 [p2, p2, p2, p13, p107, p89867347] rfl
private def p1000049746093 := certify 1000049746093 5 [p2, p2, p3, p37, p3407, p661099] rfl
private def p1000049842373 := certify 1000049842373 2 [p2, p2, p7, p17, p2100945047] rfl
private def p1000053784601 := certify 1000053784601 3
    [p2, p2, p2, p5, p5, p13, p317, p727, p1669] rfl
private def p1000053813497 := certify 1000053813497 3 [p2, p2, p2, p1523, p3881, p21149] rfl
private def p1000055779841 := certify 1000055779841 3
    [p2, p2, p2, p2, p2, p2, p2, p2, p2, p5, p13, p23, p311, p4201] rfl
private def p1000055818369 := certify 1000055818369 14
    [p2, p2, p2, p2, p2, p2, p2, p3, p3, p3, p3, p29, p3326069] rfl
private def p1000057755877 := certify 1000057755877 7 [p2, p2, p3, p39901, p2088623] rfl
private def p1000057784701 := certify 1000057784701 7
    [p2, p2, p3, p5, p5, p13, p79, p1451, p2237] rfl
private def p1000057881301 := certify 1000057881301 6 [p2, p2, p3, p5, p5, p4003, p832757] rfl
private def p1000059847453 := certify 1000059847453 5 [p2, p2, p3, p3, p593, p46845599] rfl
private def p1000059857129 := certify 1000059857129 3 [p2, p2, p2, p127, p984310883] rfl
private def p1000061823353 := certify 1000061823353 5 [p2, p2, p2, p19, p6579354101] rfl
private def p1000061842673 := certify 1000061842673 3 [p2, p2, p2, p2, p17, p3676697951] rfl
private def p1000061881409 := certify 1000061881409 3
    [p2, p2, p2, p2, p2, p2, p43, p3011, p120689] rfl
private def p1000063837897 := certify 1000063837897 5 [p2, p2, p2, p3, p41669326579] rfl
private def p1000063886317 := certify 1000063886317 2
    [p2, p2, p3, p11, p11, p47, p73, p197, p1019] rfl
private def p1000065756101 := certify 1000065756101 2 [p2, p2, p5, p5, p1973, p5068757] rfl
private def p1000065900941 := certify 1000065900941 2 [p2, p2, p5, p10601, p4716847] rfl
private def p1000069785049 := certify 1000069785049 7 [p2, p2, p2, p3, p97, p149, p2883109] rfl
private def p1000069794673 := certify 1000069794673 5 [p2, p2, p2, p2, p3, p13, p2663, p601831] rfl
private def p1000069823593 := certify 1000069823593 5
    [p2, p2, p2, p3, p3, p3, p3, p7, p61, p271, p13337] rfl
private def p1000069871953 := certify 1000069871953 5 [p2, p2, p2, p2, p3, p1741, p11967139] rfl
private def p1000071847813 := certify 1000071847813 2 [p2, p2, p3, p421, p197955631] rfl
private def p1000075742041 := certify 1000075742041 7 [p2, p2, p2, p3, p5, p8333964517] rfl
private def p1000075867309 := certify 1000075867309 6 [p2, p2, p3, p3, p7, p3968555029] rfl
private def p1000075886701 := certify 1000075886701 2 [p2, p2, p3, p5, p5, p11, p303053299] rfl
private def p1000075896409 := certify 1000075896409 11 [p2, p2, p2, p3, p53, p786223189] rfl
private def p1000077756497 := certify 1000077756497 3
    [p2, p2, p2, p2, p7, p13, p53, p1373, p9439] rfl
private def p1000077881921 := certify 1000077881921 3
    [p2, p2, p2, p2, p2, p2, p5, p13, p23, p10452319] rfl
private def p1000079848093 := certify 1000079848093 2 [p2, p2, p3, p13, p761, p8424137] rfl
private def p1000079857769 := certify 1000079857769 3 [p2, p2, p2, p125009982221] rfl
private def p1000079906269 := certify 1000079906269 2 [p2, p2, p3, p4289, p19431101] rfl
private def p74525561706157 := certify 74525561706157 2 [p2, p2, p3, p11, p3019, p6089, p30713] rfl
private def p589977476476321 := certify 589977476476321 7
    [p2, p2, p2, p2, p2, p3, p5, p227, p227, p23852971] rfl
private def p4471533702369421 := certify 4471533702369421 2 [p2, p2, p3, p5, p74525561706157] rfl
private def p34847200007756789 := certify 34847200007756789 2
    [p2, p2, p29, p53, p103, p10939, p5030593] rfl
private def p696944000155135781 := certify 696944000155135781 2 [p2, p2, p5, p34847200007756789] rfl

/-- Norms in the order of Figure 11. -/
def haloPrimes : List Prime :=
  [p1000019750453, p1000019760049, p1000019895233, p1000023779297, p1000023904981,
   p1000025813021, p1000027856521, p1000029774553, p1000029842033, p1000029880769,
   p1000031856569, p1000033784221, p1000035789061, p1000035846949, p1000039856689,
   p1000041832549, p1000043808461, p1000043837417, p1000049746093, p1000049842373,
   p1000053784601, p1000053813497, p1000055779841, p1000055818369, p1000057755877,
   p1000057784701, p1000057881301, p1000059847453, p1000059857129, p1000061823353,
   p1000061842673, p1000061881409, p1000063837897, p1000063886317, p1000065756101,
   p1000065900941, p1000069785049, p1000069794673, p1000069823593, p1000069871953,
   p1000071847813, p1000075742041, p1000075867309, p1000075886701, p1000075896409,
   p1000077756497, p1000077881921, p1000079848093, p1000079857769, p1000079906269]

/-- Norms in the left halo of Figure 12. -/
def contactPrimes : List Prime :=
  [p4268981, p4269877, p4270957, p4272973, p4274989, p4277849, p4278649, p4279433,
   p4281337, p4283261, p4285861, p4286749, p4289617, p4289717, p4290337, p4290641,
   p4293713, p4295209, p4298113, p4298929, p4301837, p4301917, p4302317, p4303157,
   p4303501, p4306109, p4306301, p4306921, p4307561, p4307741, p4308329, p4308541,
   p4310737, p4311001, p4312177, p4314953, p4315529, p4318813, p4319453, p4319933,
   p4320109, p4320893, p4323841, p4326841, p4327241, p4327361, p4327489, p4328249,
   p4328609, p4329209, p4331137, p4331857, p4332677, p4335949, p4336093, p4339289,
   p4341193, p4341593, p4343497, p4343681, p4343897, p4351757, p4352237, p4355969,
   p4356353, p4360273, p4361113, p4361593, p4365521, p4366421, p4366837, p4368629,
   p4369061, p4369949, p4372957, p4374217, p4376993, p4377089, p4377193, p4377833,
   p4379273, p4381049, p4381549, p4382953, p4383149, p4385461, p4386061, p4386517,
   p4389509, p4389601, p4389809, p4390181, p4390469, p4391941, p4394441, p4394737,
   p4395817, p4397893, p4406201, p4406477, p4406957, p4407401, p4407917, p4408301,
   p4410841, p4410961, p4411369, p4414601, p4414777, p4415357, p4415497, p4419773,
   p4420613, p4421213]

/- Table 3 of Tinsman, DOI 10.20944/preprints202612.0779.v1.
   For the displayed radius r in thousandths, the bounds r ± 1/2
   on 1000√n give the two strict inequalities after squaring and
   clearing denominators.
   These facts concern the points themselves. They make no assertion
   about a path from the origin or the largest reachable norm. -/

theorem k34 : GPrime (24023000, 3587889) ∧
    normSq (24023000, 3587889) = 589977476476321 ∧
    ((2 * 24289451959 - 1 : Nat) ^ 2 < 4000000 * 589977476476321 ∧
      4000000 * 589977476476321 < (2 * 24289451959 + 1 : Nat) ^ 2) :=
  ⟨Or.inl ⟨by decide, by decide, p589977476476321.certified⟩, by decide, by decide⟩

theorem k36 : GPrime (58086090, 33129139) ∧
    normSq (58086090, 33129139) = 4471533702369421 ∧
    ((2 * 66869527457 - 1 : Nat) ^ 2 < 4000000 * 4471533702369421 ∧
      4000000 * 4471533702369421 < (2 * 66869527457 + 1 : Nat) ^ 2) :=
  ⟨Or.inl ⟨by decide, by decide, p4471533702369421.certified⟩, by decide, by decide⟩

theorem k40 : GPrime (825296609, 125815370) ∧
    normSq (825296609, 125815370) = 696944000155135781 ∧
    ((2 * 834831719663 - 1 : Nat) ^ 2 < 4000000 * 696944000155135781 ∧
      4000000 * 696944000155135781 < (2 * 834831719663 + 1 : Nat) ^ 2) :=
  ⟨Or.inl ⟨by decide, by decide, p696944000155135781.certified⟩, by decide, by decide⟩

open Boundary

/-- A one-step property in the full Gaussian lattice. -/
def LocalMaximum (K : Int) (p : Point) : Prop :=
  ∀ q, GPrime q → distSq p q ≤ K → normSq q ≤ normSq p

/-- Displacements to strictly larger norms. The box with margin 6
    contains every displacement under consideration, including at K = 40. -/
def outwardMoves (K : Int) (p : Point) : List Point :=
  (moves 6 K).filter fun v => decide (normSq p < normSq (move p v))

theorem outward_nodup (K : Int) (p : Point) : (outwardMoves K p).Nodup :=
  List.Pairwise.filter _ (moves_nodup _ _)

theorem mem_outward {K : Int} (hk : K ≤ 40) (p v : Point) :
    v ∈ outwardMoves K p ↔ normSq v ≤ K ∧ normSq p < normSq (move p v) := by
  rw [outwardMoves, List.mem_filter, decide_eq_true_eq, mem_moves_iff (by omega)]

/- Pair each outward displacement with a proper divisor of the new norm.
   A missing or extra divisor fails the check. We also verify that the
   destination is off both axes. -/
private def composite (q : Point) (d : Nat) : Bool :=
  let n := (normSq q).toNat
  decide (q.1 ≠ 0 ∧ q.2 ≠ 0 ∧ 2 ≤ d ∧ d < n ∧ n % d = 0)

private def checkMoves (p : Point) : List Point → List Nat → Bool
  | [], [] => true
  | v :: vs, d :: ds => composite (move p v) d && checkMoves p vs ds
  | _, _ => false

private theorem excludes {p v : Point} {vs : List Point} {ds : List Nat}
    (h : checkMoves p vs ds = true) (hv : v ∈ vs) : ¬ GPrime (move p v) := by
  induction vs generalizing ds with
  | nil => contradiction
  | cons w ws ih =>
    cases ds with
    | nil => contradiction
    | cons d ds =>
      rw [checkMoves, Bool.and_eq_true] at h
      rcases List.mem_cons.mp hv with eq | tail
      · subst w
        obtain ⟨hx, hy, lo, hi, hd⟩ := of_decide_eq_true h.1
        rintro (hp | hp | hp)
        · rcases hp.2.2.2 d (Nat.dvd_of_mod_eq_zero hd) with he | he <;> omega
        · exact hx hp.1
        · exact hy hp.1
      · exact ih h.2 tail

private theorem local_of_divisors {K : Int} {p : Point} (hk : K ≤ 40) (ds : List Nat)
    (ok : checkMoves p (outwardMoves K p) ds = true) : LocalMaximum K p := by
  intro q hq hd
  apply Int.le_of_not_gt
  intro ho
  let v : Point := (q.1 - p.1, q.2 - p.2)
  have he : move p v = q := by apply Prod.ext <;> dsimp [move, v] <;> omega
  have hv : v ∈ outwardMoves K p := by
    rw [mem_outward hk, he]
    rw [distSq_symm] at hd
    exact ⟨hd, ho⟩
  exact excludes ok hv (he.symm ▸ hq)

theorem k34_local : (outwardMoves 34 (24023000, 3587889)).length = 54 ∧
    LocalMaximum 34 (24023000, 3587889) :=
  ⟨by decide +kernel, local_of_divisors (by decide)
    [2, 13, 2, 173, 2, 29, 2, 3, 2, 5, 2, 202109, 2, 3, 2, 50789, 2, 13,
     2, 137, 2, 5, 2, 5, 2, 29, 2, 5, 2, 5, 2, 409, 2, 13, 2, 8053,
     2, 5, 4733, 2, 5, 2, 3, 2, 29, 2, 5, 29, 2, 17, 2, 5, 2, 13] rfl⟩

theorem k36_local : (outwardMoves 36 (58086090, 33129139)).length = 56 ∧
    LocalMaximum 36 (58086090, 33129139) :=
  ⟨by decide +kernel, local_of_divisors (by decide)
    [233, 2, 2, 5, 2, 41, 2, 3, 2, 41, 2, 5, 5, 2, 29, 2, 5, 2,
     137, 2, 17, 2, 5, 2, 5, 2, 13, 2, 5, 2, 5, 2, 3, 2, 1021561, 2,
     433, 2, 3, 233, 2, 5, 2, 29, 2, 53, 2, 5, 137, 2, 13, 2, 5, 2,
     31, 1277] rfl⟩

theorem k40_local : (outwardMoves 40 (825296609, 125815370)).length = 64 ∧
    LocalMaximum 40 (825296609, 125815370) :=
  ⟨by decide +kernel, local_of_divisors (by decide)
    [2, 5, 2, 13, 2, 977, 2, 3, 2, 41, 2, 109, 2, 3, 2, 1429, 2, 5,
     2, 569, 2, 17, 2, 5, 2, 17, 2, 5, 2, 1181329, 2, 41, 269, 2, 13, 2,
     5, 2, 5, 2, 1786613, 2, 7, 5, 2, 3, 2, 89, 2, 109, 2, 3, 5, 2,
     97, 2, 26645369, 2, 5, 135637, 2, 5, 2, 269441] rfl⟩

theorem k4_local : (outwardMoves 4 (10, 9)).length = 6 ∧
    LocalMaximum 4 (10, 9) :=
  ⟨by decide +kernel, local_of_divisors (by decide)
    [2, 13, 5, 2, 13, 3] rfl⟩

private theorem advance {p : Point} (h : Reach (Edge GPrime 4) (1, 1) p ∧ GPrime p)
    (q : Point) (c : Lucas.Prime)
    (ok : q.1 ≠ 0 ∧ q.2 ≠ 0 ∧ (normSq q).toNat = c.value ∧ p ≠ q ∧ distSq p q ≤ 4) :
    Reach (Edge GPrime 4) (1, 1) q ∧ GPrime q := by
  obtain ⟨hx, hy, he, ne, hd⟩ := ok
  have hq : GPrime q := .inl ⟨hx, hy, he.symm ▸ c.certified⟩
  exact ⟨h.1.step ⟨h.2, hq, ne, hd⟩, hq⟩

/-- The limitation is real even when a path to the proposed point is known.
    At K = 4, one walk reaches 10 + 9i and cannot step farther out from
    there. Another walk from the same seed reaches 12 + 7i, farther out. -/
theorem local_not_global :
    Reach (Edge GPrime 4) (1, 1) (10, 9) ∧ LocalMaximum 4 (10, 9) ∧
    Reach (Edge GPrime 4) (1, 1) (12, 7) ∧ normSq (10, 9) < normSq (12, 7) := by
  have h0 : Reach (Edge GPrime 4) (1, 1) (1, 1) ∧ GPrime (1, 1) :=
    ⟨.refl, .inl ⟨by decide, by decide, p2.certified⟩⟩
  have h1 := advance h0 (2, 1) p5 (by decide)
  have h2 := advance h1 (3, 2) p13 (by decide)
  have h3 := advance h2 (5, 2) p29 (by decide)
  have h4 := advance h3 (5, 4) p41 (by decide)
  have h5 := advance h4 (6, 5) p61 (by decide)
  have h6 := advance h5 (8, 5) p89 (by decide)
  have h7 := advance h6 (8, 7) p113 (by decide)
  have h8 := advance h7 (10, 7) p149 (by decide)
  exact ⟨(advance h8 (10, 9) p181 (by decide)).1, k4_local.2,
    (advance h8 (12, 7) p193 (by decide)).1, by decide⟩

end TileOp.LargeExamples
