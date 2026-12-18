import TileOp.Walk

/-!
# The 42 jumps round the missing prime

Start at (444, 60010405) and rejoin the walk at (442, 60010533).
All 43 sites, including both endpoints, have their own norm certificates.
The long walk is used only when we put the two pieces back on the ends.
-/

namespace TileOp.Splice
open Lucas Radial Walk
set_option maxRecDepth 4096
namespace Norms

theorem p2 : IsPrime 2 := check_sound 2 1 [] rfl
theorem p3 : IsPrime 3 := check_sound 3 2 [⟨2, p2⟩] rfl
theorem p5 : IsPrime 5 := check_sound 5 2 [⟨2, p2⟩, ⟨2, p2⟩] rfl
theorem p7 : IsPrime 7 := check_sound 7 3 [⟨2, p2⟩, ⟨3, p3⟩] rfl
theorem p11 : IsPrime 11 := check_sound 11 2 [⟨2, p2⟩, ⟨5, p5⟩] rfl
theorem p13 : IsPrime 13 := check_sound 13 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨3, p3⟩] rfl
theorem p17 : IsPrime 17 := check_sound 17 3 [⟨2, p2⟩, ⟨2, p2⟩, ⟨2, p2⟩, ⟨2, p2⟩] rfl
theorem p19 : IsPrime 19 := check_sound 19 2 [⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩] rfl
theorem p23 : IsPrime 23 := check_sound 23 5 [⟨2, p2⟩, ⟨11, p11⟩] rfl
theorem p29 : IsPrime 29 := check_sound 29 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨7, p7⟩] rfl
theorem p31 : IsPrime 31 := check_sound 31 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨5, p5⟩] rfl
theorem p37 : IsPrime 37 := check_sound 37 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩] rfl
theorem p41 : IsPrime 41 := check_sound 41 6 [⟨2, p2⟩, ⟨2, p2⟩, ⟨2, p2⟩, ⟨5, p5⟩] rfl
theorem p43 : IsPrime 43 := check_sound 43 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨7, p7⟩] rfl
theorem p47 : IsPrime 47 := check_sound 47 5 [⟨2, p2⟩, ⟨23, p23⟩] rfl
theorem p53 : IsPrime 53 := check_sound 53 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨13, p13⟩] rfl
theorem p59 : IsPrime 59 := check_sound 59 2 [⟨2, p2⟩, ⟨29, p29⟩] rfl
theorem p61 : IsPrime 61 := check_sound 61 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨3, p3⟩, ⟨5, p5⟩] rfl
theorem p67 : IsPrime 67 := check_sound 67 2 [⟨2, p2⟩, ⟨3, p3⟩, ⟨11, p11⟩] rfl
theorem p73 : IsPrime 73 := check_sound 73 5 [⟨2, p2⟩, ⟨2, p2⟩, ⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩] rfl
theorem p79 : IsPrime 79 := check_sound 79 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨13, p13⟩] rfl
theorem p83 : IsPrime 83 := check_sound 83 2 [⟨2, p2⟩, ⟨41, p41⟩] rfl
theorem p89 : IsPrime 89 := check_sound 89 3 [⟨2, p2⟩, ⟨2, p2⟩, ⟨2, p2⟩, ⟨11, p11⟩] rfl
theorem p97 : IsPrime 97 := check_sound 97 5
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩] rfl
theorem p101 : IsPrime 101 := check_sound 101 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨5, p5⟩, ⟨5, p5⟩] rfl
theorem p103 : IsPrime 103 := check_sound 103 5 [⟨2, p2⟩, ⟨3, p3⟩, ⟨17, p17⟩] rfl
theorem p107 : IsPrime 107 := check_sound 107 2 [⟨2, p2⟩, ⟨53, p53⟩] rfl
theorem p109 : IsPrime 109 := check_sound 109 6 [⟨2, p2⟩, ⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩, ⟨3, p3⟩] rfl
theorem p113 : IsPrime 113 := check_sound 113 3 [⟨2, p2⟩, ⟨2, p2⟩, ⟨2, p2⟩, ⟨2, p2⟩, ⟨7, p7⟩] rfl
theorem p127 : IsPrime 127 := check_sound 127 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩, ⟨7, p7⟩] rfl
theorem p131 : IsPrime 131 := check_sound 131 2 [⟨2, p2⟩, ⟨5, p5⟩, ⟨13, p13⟩] rfl
theorem p137 : IsPrime 137 := check_sound 137 3 [⟨2, p2⟩, ⟨2, p2⟩, ⟨2, p2⟩, ⟨17, p17⟩] rfl
theorem p139 : IsPrime 139 := check_sound 139 2 [⟨2, p2⟩, ⟨3, p3⟩, ⟨23, p23⟩] rfl
theorem p149 : IsPrime 149 := check_sound 149 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨37, p37⟩] rfl
theorem p157 : IsPrime 157 := check_sound 157 5 [⟨2, p2⟩, ⟨2, p2⟩, ⟨3, p3⟩, ⟨13, p13⟩] rfl
theorem p163 : IsPrime 163 := check_sound 163 2 [⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩, ⟨3, p3⟩, ⟨3, p3⟩] rfl
theorem p179 : IsPrime 179 := check_sound 179 2 [⟨2, p2⟩, ⟨89, p89⟩] rfl
theorem p181 : IsPrime 181 := check_sound 181 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩, ⟨5, p5⟩] rfl
theorem p191 : IsPrime 191 := check_sound 191 19 [⟨2, p2⟩, ⟨5, p5⟩, ⟨19, p19⟩] rfl
theorem p193 : IsPrime 193 := check_sound 193 5
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩] rfl
theorem p199 : IsPrime 199 := check_sound 199 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩, ⟨11, p11⟩] rfl
theorem p211 : IsPrime 211 := check_sound 211 2 [⟨2, p2⟩, ⟨3, p3⟩, ⟨5, p5⟩, ⟨7, p7⟩] rfl
theorem p233 : IsPrime 233 := check_sound 233 3 [⟨2, p2⟩, ⟨2, p2⟩, ⟨2, p2⟩, ⟨29, p29⟩] rfl
theorem p241 : IsPrime 241 := check_sound 241 7
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨5, p5⟩] rfl
theorem p251 : IsPrime 251 := check_sound 251 6 [⟨2, p2⟩, ⟨5, p5⟩, ⟨5, p5⟩, ⟨5, p5⟩] rfl
theorem p257 : IsPrime 257 := check_sound 257 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩] rfl
theorem p263 : IsPrime 263 := check_sound 263 5 [⟨2, p2⟩, ⟨131, p131⟩] rfl
theorem p269 : IsPrime 269 := check_sound 269 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨67, p67⟩] rfl
theorem p277 : IsPrime 277 := check_sound 277 5 [⟨2, p2⟩, ⟨2, p2⟩, ⟨3, p3⟩, ⟨23, p23⟩] rfl
theorem p283 : IsPrime 283 := check_sound 283 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨47, p47⟩] rfl
theorem p331 : IsPrime 331 := check_sound 331 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨5, p5⟩, ⟨11, p11⟩] rfl
theorem p367 : IsPrime 367 := check_sound 367 6 [⟨2, p2⟩, ⟨3, p3⟩, ⟨61, p61⟩] rfl
theorem p379 : IsPrime 379 := check_sound 379 2 [⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩, ⟨3, p3⟩, ⟨7, p7⟩] rfl
theorem p383 : IsPrime 383 := check_sound 383 5 [⟨2, p2⟩, ⟨191, p191⟩] rfl
theorem p389 : IsPrime 389 := check_sound 389 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨97, p97⟩] rfl
theorem p397 : IsPrime 397 := check_sound 397 5 [⟨2, p2⟩, ⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩, ⟨11, p11⟩] rfl
theorem p419 : IsPrime 419 := check_sound 419 2 [⟨2, p2⟩, ⟨11, p11⟩, ⟨19, p19⟩] rfl
theorem p433 : IsPrime 433 := check_sound 433 5
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨3, p3⟩] rfl
theorem p439 : IsPrime 439 := check_sound 439 15 [⟨2, p2⟩, ⟨3, p3⟩, ⟨73, p73⟩] rfl
theorem p461 : IsPrime 461 := check_sound 461 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨5, p5⟩, ⟨23, p23⟩] rfl
theorem p463 : IsPrime 463 := check_sound 463 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨7, p7⟩, ⟨11, p11⟩] rfl
theorem p467 : IsPrime 467 := check_sound 467 2 [⟨2, p2⟩, ⟨233, p233⟩] rfl
theorem p487 : IsPrime 487 := check_sound 487 3
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨3, p3⟩] rfl
theorem p491 : IsPrime 491 := check_sound 491 2 [⟨2, p2⟩, ⟨5, p5⟩, ⟨7, p7⟩, ⟨7, p7⟩] rfl
theorem p499 : IsPrime 499 := check_sound 499 7 [⟨2, p2⟩, ⟨3, p3⟩, ⟨83, p83⟩] rfl
theorem p509 : IsPrime 509 := check_sound 509 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨127, p127⟩] rfl
theorem p523 : IsPrime 523 := check_sound 523 2 [⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩, ⟨29, p29⟩] rfl
theorem p593 : IsPrime 593 := check_sound 593 3 [⟨2, p2⟩, ⟨2, p2⟩, ⟨2, p2⟩, ⟨2, p2⟩, ⟨37, p37⟩] rfl
theorem p599 : IsPrime 599 := check_sound 599 7 [⟨2, p2⟩, ⟨13, p13⟩, ⟨23, p23⟩] rfl
theorem p601 : IsPrime 601 := check_sound 601 7
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩,
     ⟨5, p5⟩, ⟨5, p5⟩] rfl
theorem p619 : IsPrime 619 := check_sound 619 2 [⟨2, p2⟩, ⟨3, p3⟩, ⟨103, p103⟩] rfl
theorem p631 : IsPrime 631 := check_sound 631 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩, ⟨5, p5⟩, ⟨7, p7⟩] rfl
theorem p653 : IsPrime 653 := check_sound 653 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨163, p163⟩] rfl
theorem p673 : IsPrime 673 := check_sound 673 5
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩,
     ⟨7, p7⟩] rfl
theorem p839 : IsPrime 839 := check_sound 839 11 [⟨2, p2⟩, ⟨419, p419⟩] rfl
theorem p859 : IsPrime 859 := check_sound 859 2 [⟨2, p2⟩, ⟨3, p3⟩, ⟨11, p11⟩, ⟨13, p13⟩] rfl
theorem p877 : IsPrime 877 := check_sound 877 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨3, p3⟩, ⟨73, p73⟩] rfl
theorem p947 : IsPrime 947 := check_sound 947 2 [⟨2, p2⟩, ⟨11, p11⟩, ⟨43, p43⟩] rfl
theorem p953 : IsPrime 953 := check_sound 953 3 [⟨2, p2⟩, ⟨2, p2⟩, ⟨2, p2⟩, ⟨7, p7⟩, ⟨17, p17⟩] rfl
theorem p1013 : IsPrime 1013 := check_sound 1013 3 [⟨2, p2⟩, ⟨2, p2⟩, ⟨11, p11⟩, ⟨23, p23⟩] rfl
theorem p1087 : IsPrime 1087 := check_sound 1087 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨181, p181⟩] rfl
theorem p1091 : IsPrime 1091 := check_sound 1091 2 [⟨2, p2⟩, ⟨5, p5⟩, ⟨109, p109⟩] rfl
theorem p1103 : IsPrime 1103 := check_sound 1103 5 [⟨2, p2⟩, ⟨19, p19⟩, ⟨29, p29⟩] rfl
theorem p1109 : IsPrime 1109 := check_sound 1109 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨277, p277⟩] rfl
theorem p1163 : IsPrime 1163 := check_sound 1163 5 [⟨2, p2⟩, ⟨7, p7⟩, ⟨83, p83⟩] rfl
theorem p1187 : IsPrime 1187 := check_sound 1187 2 [⟨2, p2⟩, ⟨593, p593⟩] rfl
theorem p1201 : IsPrime 1201 := check_sound 1201 11
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨5, p5⟩,
     ⟨5, p5⟩] rfl
theorem p1217 : IsPrime 1217 := check_sound 1217 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨19, p19⟩] rfl
theorem p1223 : IsPrime 1223 := check_sound 1223 5 [⟨2, p2⟩, ⟨13, p13⟩, ⟨47, p47⟩] rfl
theorem p1307 : IsPrime 1307 := check_sound 1307 2 [⟨2, p2⟩, ⟨653, p653⟩] rfl
theorem p1423 : IsPrime 1423 := check_sound 1423 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩, ⟨79, p79⟩] rfl
theorem p1451 : IsPrime 1451 := check_sound 1451 2 [⟨2, p2⟩, ⟨5, p5⟩, ⟨5, p5⟩, ⟨29, p29⟩] rfl
theorem p1471 : IsPrime 1471 := check_sound 1471 6 [⟨2, p2⟩, ⟨3, p3⟩, ⟨5, p5⟩, ⟨7, p7⟩, ⟨7, p7⟩] rfl
theorem p1553 : IsPrime 1553 := check_sound 1553 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨97, p97⟩] rfl
theorem p1831 : IsPrime 1831 := check_sound 1831 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨5, p5⟩, ⟨61, p61⟩] rfl
theorem p1901 : IsPrime 1901 := check_sound 1901 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨5, p5⟩, ⟨5, p5⟩,
     ⟨19, p19⟩] rfl
theorem p1907 : IsPrime 1907 := check_sound 1907 2 [⟨2, p2⟩, ⟨953, p953⟩] rfl
theorem p1931 : IsPrime 1931 := check_sound 1931 2 [⟨2, p2⟩, ⟨5, p5⟩, ⟨193, p193⟩] rfl
theorem p2053 : IsPrime 2053 := check_sound 2053 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨19, p19⟩] rfl
theorem p2207 : IsPrime 2207 := check_sound 2207 5 [⟨2, p2⟩, ⟨1103, p1103⟩] rfl
theorem p2221 : IsPrime 2221 := check_sound 2221 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨5, p5⟩,
     ⟨37, p37⟩] rfl
theorem p2297 : IsPrime 2297 := check_sound 2297 5
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨7, p7⟩,
     ⟨41, p41⟩] rfl
theorem p2351 : IsPrime 2351 := check_sound 2351 13 [⟨2, p2⟩, ⟨5, p5⟩, ⟨5, p5⟩, ⟨47, p47⟩] rfl
theorem p2377 : IsPrime 2377 := check_sound 2377 5
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨11, p11⟩] rfl
theorem p2617 : IsPrime 2617 := check_sound 2617 5
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩,
     ⟨109, p109⟩] rfl
theorem p2693 : IsPrime 2693 := check_sound 2693 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨673, p673⟩] rfl
theorem p2903 : IsPrime 2903 := check_sound 2903 5 [⟨2, p2⟩, ⟨1451, p1451⟩] rfl
theorem p3011 : IsPrime 3011 := check_sound 3011 2 [⟨2, p2⟩, ⟨5, p5⟩, ⟨7, p7⟩, ⟨43, p43⟩] rfl
theorem p3037 : IsPrime 3037 := check_sound 3037 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨11, p11⟩,
     ⟨23, p23⟩] rfl
theorem p3067 : IsPrime 3067 := check_sound 3067 2 [⟨2, p2⟩, ⟨3, p3⟩, ⟨7, p7⟩, ⟨73, p73⟩] rfl
theorem p3389 : IsPrime 3389 := check_sound 3389 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨7, p7⟩, ⟨11, p11⟩,
     ⟨11, p11⟩] rfl
theorem p3527 : IsPrime 3527 := check_sound 3527 5 [⟨2, p2⟩, ⟨41, p41⟩, ⟨43, p43⟩] rfl
theorem p3581 : IsPrime 3581 := check_sound 3581 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨5, p5⟩, ⟨179, p179⟩] rfl
theorem p3583 : IsPrime 3583 := check_sound 3583 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩, ⟨199, p199⟩] rfl
theorem p3767 : IsPrime 3767 := check_sound 3767 5 [⟨2, p2⟩, ⟨7, p7⟩, ⟨269, p269⟩] rfl
theorem p3889 : IsPrime 3889 := check_sound 3889 11
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨3, p3⟩] rfl
theorem p4073 : IsPrime 4073 := check_sound 4073 3 [⟨2, p2⟩, ⟨2, p2⟩, ⟨2, p2⟩, ⟨509, p509⟩] rfl
theorem p4481 : IsPrime 4481 := check_sound 4481 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨5, p5⟩,
     ⟨7, p7⟩] rfl
theorem p5231 : IsPrime 5231 := check_sound 5231 7 [⟨2, p2⟩, ⟨5, p5⟩, ⟨523, p523⟩] rfl
theorem p6011 : IsPrime 6011 := check_sound 6011 2 [⟨2, p2⟩, ⟨5, p5⟩, ⟨601, p601⟩] rfl
theorem p6793 : IsPrime 6793 := check_sound 6793 10
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩,
     ⟨283, p283⟩] rfl
theorem p7793 : IsPrime 7793 := check_sound 7793 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨487, p487⟩] rfl
theorem p7867 : IsPrime 7867 := check_sound 7867 3
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨19, p19⟩,
     ⟨23, p23⟩] rfl
theorem p8171 : IsPrime 8171 := check_sound 8171 2 [⟨2, p2⟩, ⟨5, p5⟩, ⟨19, p19⟩, ⟨43, p43⟩] rfl
theorem p9199 : IsPrime 9199 := check_sound 9199 3
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨7, p7⟩,
     ⟨73, p73⟩] rfl
theorem p9461 : IsPrime 9461 := check_sound 9461 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨5, p5⟩, ⟨11, p11⟩,
     ⟨43, p43⟩] rfl
theorem p9473 : IsPrime 9473 := check_sound 9473 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨37, p37⟩] rfl
theorem p10037 : IsPrime 10037 := check_sound 10037 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨13, p13⟩, ⟨193, p193⟩] rfl
theorem p10613 : IsPrime 10613 := check_sound 10613 2 [⟨2, p2⟩, ⟨2, p2⟩, ⟨7, p7⟩, ⟨379, p379⟩] rfl
theorem p13399 : IsPrime 13399 := check_sound 13399 3
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨7, p7⟩, ⟨11, p11⟩,
     ⟨29, p29⟩] rfl
theorem p18311 : IsPrime 18311 := check_sound 18311 13 [⟨2, p2⟩, ⟨5, p5⟩, ⟨1831, p1831⟩] rfl
theorem p18773 : IsPrime 18773 := check_sound 18773 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨13, p13⟩, ⟨19, p19⟩,
     ⟨19, p19⟩] rfl
theorem p20441 : IsPrime 20441 := check_sound 20441 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨5, p5⟩,
     ⟨7, p7⟩, ⟨73, p73⟩] rfl
theorem p20521 : IsPrime 20521 := check_sound 20521 11
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨5, p5⟩, ⟨19, p19⟩] rfl
theorem p21487 : IsPrime 21487 := check_sound 21487 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨3581, p3581⟩] rfl
theorem p22093 : IsPrime 22093 := check_sound 22093 6
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨7, p7⟩,
     ⟨263, p263⟩] rfl
theorem p24113 : IsPrime 24113 := check_sound 24113 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨11, p11⟩, ⟨137, p137⟩] rfl
theorem p26119 : IsPrime 26119 := check_sound 26119 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩, ⟨1451, p1451⟩] rfl
theorem p26479 : IsPrime 26479 := check_sound 26479 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩, ⟨1471, p1471⟩] rfl
theorem p27919 : IsPrime 27919 := check_sound 27919 3
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨11, p11⟩, ⟨47, p47⟩] rfl
theorem p28051 : IsPrime 28051 := check_sound 28051 2
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨5, p5⟩, ⟨5, p5⟩,
     ⟨11, p11⟩, ⟨17, p17⟩] rfl
theorem p37547 : IsPrime 37547 := check_sound 37547 2 [⟨2, p2⟩, ⟨18773, p18773⟩] rfl
theorem p39097 : IsPrime 39097 := check_sound 39097 5
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨181, p181⟩] rfl
theorem p40093 : IsPrime 40093 := check_sound 40093 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨13, p13⟩,
     ⟨257, p257⟩] rfl
theorem p50923 : IsPrime 50923 := check_sound 50923 2
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨23, p23⟩, ⟨41, p41⟩] rfl
theorem p52631 : IsPrime 52631 := check_sound 52631 13
    [⟨2, p2⟩, ⟨5, p5⟩,
     ⟨19, p19⟩, ⟨277, p277⟩] rfl
theorem p54667 : IsPrime 54667 := check_sound 54667 2 [⟨2, p2⟩, ⟨3, p3⟩, ⟨3, p3⟩, ⟨3037, p3037⟩] rfl
theorem p55711 : IsPrime 55711 := check_sound 55711 3
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨5, p5⟩,
     ⟨619, p619⟩] rfl
theorem p56827 : IsPrime 56827 := check_sound 56827 2
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨7, p7⟩,
     ⟨11, p11⟩, ⟨41, p41⟩] rfl
theorem p66697 : IsPrime 66697 := check_sound 66697 5
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩,
     ⟨7, p7⟩, ⟨397, p397⟩] rfl
theorem p70687 : IsPrime 70687 := check_sound 70687 5
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨7, p7⟩, ⟨11, p11⟩,
     ⟨17, p17⟩] rfl
theorem p79867 : IsPrime 79867 := check_sound 79867 2
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨17, p17⟩,
     ⟨29, p29⟩] rfl
theorem p81817 : IsPrime 81817 := check_sound 81817 5
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩,
     ⟨7, p7⟩, ⟨487, p487⟩] rfl
theorem p82757 : IsPrime 82757 := check_sound 82757 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨17, p17⟩, ⟨1217, p1217⟩] rfl
theorem p96461 : IsPrime 96461 := check_sound 96461 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨5, p5⟩, ⟨7, p7⟩,
     ⟨13, p13⟩, ⟨53, p53⟩] rfl
theorem p114689 : IsPrime 114689 := check_sound 114689 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨7, p7⟩] rfl
theorem p127733 : IsPrime 127733 := check_sound 127733 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨11, p11⟩, ⟨2903, p2903⟩] rfl
theorem p128819 : IsPrime 128819 := check_sound 128819 2 [⟨2, p2⟩, ⟨29, p29⟩, ⟨2221, p2221⟩] rfl
theorem p145423 : IsPrime 145423 := check_sound 145423 3
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨2693, p2693⟩] rfl
theorem p154247 : IsPrime 154247 := check_sound 154247 5 [⟨2, p2⟩, ⟨233, p233⟩, ⟨331, p331⟩] rfl
theorem p183761 : IsPrime 183761 := check_sound 183761 6
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨5, p5⟩, ⟨2297, p2297⟩] rfl
theorem p336803 : IsPrime 336803 := check_sound 336803 2 [⟨2, p2⟩, ⟨47, p47⟩, ⟨3583, p3583⟩] rfl
theorem p766399 : IsPrime 766399 := check_sound 766399 3 [⟨2, p2⟩, ⟨3, p3⟩, ⟨127733, p127733⟩] rfl
theorem p794923 : IsPrime 794923 := check_sound 794923 2
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨19, p19⟩, ⟨19, p19⟩,
     ⟨367, p367⟩] rfl
theorem p818171 : IsPrime 818171 := check_sound 818171 2 [⟨2, p2⟩, ⟨5, p5⟩, ⟨81817, p81817⟩] rfl
theorem p917513 : IsPrime 917513 := check_sound 917513 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨114689, p114689⟩] rfl
theorem p984007 : IsPrime 984007 := check_sound 984007 5
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨54667, p54667⟩] rfl
theorem p1335689 : IsPrime 1335689 := check_sound 1335689 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨199, p199⟩,
     ⟨839, p839⟩] rfl
theorem p1608371 : IsPrime 1608371 := check_sound 1608371 6
    [⟨2, p2⟩, ⟨5, p5⟩,
     ⟨17, p17⟩, ⟨9461, p9461⟩] rfl
theorem p1636343 : IsPrime 1636343 := check_sound 1636343 5 [⟨2, p2⟩, ⟨818171, p818171⟩] rfl
theorem p2087689 : IsPrime 2087689 := check_sound 2087689 11
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩,
     ⟨37, p37⟩, ⟨2351, p2351⟩] rfl
theorem p2460301 : IsPrime 2460301 := check_sound 2460301 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨5, p5⟩,
     ⟨5, p5⟩, ⟨59, p59⟩,
     ⟨139, p139⟩] rfl
theorem p2588819 : IsPrime 2588819 := check_sound 2588819 2
    [⟨2, p2⟩, ⟨367, p367⟩,
     ⟨3527, p3527⟩] rfl
theorem p3018607 : IsPrime 3018607 := check_sound 3018607 3
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨19, p19⟩, ⟨26479, p26479⟩] rfl
theorem p3200861 : IsPrime 3200861 := check_sound 3200861 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨5, p5⟩, ⟨13, p13⟩,
     ⟨13, p13⟩, ⟨947, p947⟩] rfl
theorem p3782069 : IsPrime 3782069 := check_sound 3782069 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨251, p251⟩, ⟨3767, p3767⟩] rfl
theorem p4010423 : IsPrime 4010423 := check_sound 4010423 5
    [⟨2, p2⟩, ⟨13, p13⟩,
     ⟨154247, p154247⟩] rfl
theorem p4268609 : IsPrime 4268609 := check_sound 4268609 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨66697, p66697⟩] rfl
theorem p5652349 : IsPrime 5652349 := check_sound 5652349 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨13, p13⟩,
     ⟨19, p19⟩, ⟨1907, p1907⟩] rfl
theorem p6837937 : IsPrime 6837937 := check_sound 6837937 5
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨7, p7⟩,
     ⟨47, p47⟩, ⟨433, p433⟩] rfl
theorem p8537219 : IsPrime 8537219 := check_sound 8537219 2 [⟨2, p2⟩, ⟨4268609, p4268609⟩] rfl
theorem p8759693 : IsPrime 8759693 := check_sound 8759693 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨17, p17⟩, ⟨128819, p128819⟩] rfl
theorem p10063387 : IsPrime 10063387 := check_sound 10063387 2
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨157, p157⟩, ⟨1187, p1187⟩] rfl
theorem p12170989 : IsPrime 12170989 := check_sound 12170989 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨233, p233⟩, ⟨1451, p1451⟩] rfl
theorem p22021723 : IsPrime 22021723 := check_sound 22021723 5
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨19, p19⟩,
     ⟨19, p19⟩, ⟨3389, p3389⟩] rfl
theorem p28464067 : IsPrime 28464067 := check_sound 28464067 5
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨149, p149⟩,
     ⟨10613, p10613⟩] rfl
theorem p28752121 : IsPrime 28752121 := check_sound 28752121 7
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨5, p5⟩,
     ⟨79867, p79867⟩] rfl
theorem p29072419 : IsPrime 29072419 := check_sound 29072419 2
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨593, p593⟩, ⟨8171, p8171⟩] rfl
theorem p37037569 : IsPrime 37037569 := check_sound 37037569 19
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩,
     ⟨24113, p24113⟩] rfl
theorem p51436597 : IsPrime 51436597 := check_sound 51436597 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨631, p631⟩,
     ⟨6793, p6793⟩] rfl
theorem p88086893 : IsPrime 88086893 := check_sound 88086893 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨22021723, p22021723⟩] rfl
theorem p121709891 : IsPrime 121709891 := check_sound 121709891 2
    [⟨2, p2⟩, ⟨5, p5⟩,
     ⟨12170989, p12170989⟩] rfl
theorem p134673193 : IsPrime 134673193 := check_sound 134673193 13
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨37, p37⟩,
     ⟨41, p41⟩, ⟨137, p137⟩] rfl
theorem p176173787 : IsPrime 176173787 := check_sound 176173787 2
    [⟨2, p2⟩, ⟨88086893, p88086893⟩] rfl
theorem p290264309 : IsPrime 290264309 := check_sound 290264309 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨499, p499⟩, ⟨145423, p145423⟩] rfl
theorem p345025453 : IsPrime 345025453 := check_sound 345025453 5
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨28752121, p28752121⟩] rfl
theorem p726546253 : IsPrime 726546253 := check_sound 726546253 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨79, p79⟩,
     ⟨766399, p766399⟩] rfl
theorem p746605417 : IsPrime 746605417 := check_sound 746605417 5
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩,
     ⟨1109, p1109⟩, ⟨28051, p28051⟩] rfl
theorem p777892463 : IsPrime 777892463 := check_sound 777892463 5
    [⟨2, p2⟩, ⟨29, p29⟩,
     ⟨59, p59⟩, ⟨103, p103⟩,
     ⟨2207, p2207⟩] rfl
theorem p938438983 : IsPrime 938438983 := check_sound 938438983 3
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨13, p13⟩,
     ⟨4010423, p4010423⟩] rfl
theorem p973679129 : IsPrime 973679129 := check_sound 973679129 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨121709891, p121709891⟩] rfl
theorem p1132580599 : IsPrime 1132580599 := check_sound 1132580599 3
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨31, p31⟩, ⟨1013, p1013⟩,
     ⟨6011, p6011⟩] rfl
theorem p2389060781 : IsPrime 2389060781 := check_sound 2389060781 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨5, p5⟩, ⟨73, p73⟩,
     ⟨1636343, p1636343⟩] rfl
theorem p4667354779 : IsPrime 4667354779 := check_sound 4667354779 10
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨777892463, p777892463⟩] rfl
theorem p6278702561 : IsPrime 6278702561 := check_sound 6278702561 7
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨5, p5⟩,
     ⟨13, p13⟩, ⟨3018607, p3018607⟩] rfl
theorem p6357879097 : IsPrime 6357879097 := check_sound 6357879097 14
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩,
     ⟨17, p17⟩, ⟨1163, p1163⟩,
     ⟨13399, p13399⟩] rfl
theorem p12533967389 : IsPrime 12533967389 := check_sound 12533967389 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨29, p29⟩, ⟨2053, p2053⟩,
     ⟨52631, p52631⟩] rfl
theorem p12557405123 : IsPrime 12557405123 := check_sound 12557405123 2
    [⟨2, p2⟩, ⟨6278702561, p6278702561⟩] rfl
theorem p20638059269 : IsPrime 20638059269 := check_sound 20638059269 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨47, p47⟩, ⟨1553, p1553⟩,
     ⟨70687, p70687⟩] rfl
theorem p22455613879 : IsPrime 22455613879 := check_sound 22455613879 3
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨97, p97⟩, ⟨4073, p4073⟩,
     ⟨9473, p9473⟩] rfl
theorem p23027669827 : IsPrime 23027669827 := check_sound 23027669827 2
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨7, p7⟩, ⟨97, p97⟩,
     ⟨5652349, p5652349⟩] rfl
theorem p25067934779 : IsPrime 25067934779 := check_sound 25067934779 2
    [⟨2, p2⟩, ⟨12533967389, p12533967389⟩] rfl
theorem p25114810247 : IsPrime 25114810247 := check_sound 25114810247 5
    [⟨2, p2⟩, ⟨12557405123, p12557405123⟩] rfl
theorem p27351923009 : IsPrime 27351923009 := check_sound 27351923009 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨113, p113⟩, ⟨3782069, p3782069⟩] rfl
theorem p28668729373 : IsPrime 28668729373 := check_sound 28668729373 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨2389060781, p2389060781⟩] rfl
theorem p32623570939 : IsPrime 32623570939 := check_sound 32623570939 2
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨7, p7⟩, ⟨7, p7⟩,
     ⟨29, p29⟩, ⟨491, p491⟩,
     ⟨7793, p7793⟩] rfl
theorem p62726438179 : IsPrime 62726438179 := check_sound 62726438179 2
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨20441, p20441⟩, ⟨56827, p56827⟩] rfl
theorem p87079292701 : IsPrime 87079292701 := check_sound 87079292701 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨5, p5⟩,
     ⟨5, p5⟩, ⟨290264309, p290264309⟩] rfl
theorem p119642897971 : IsPrime 119642897971 := check_sound 119642897971 2
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨5, p5⟩,
     ⟨19, p19⟩, ⟨19, p19⟩,
     ⟨1223, p1223⟩, ⟨3011, p3011⟩] rfl
theorem p131202931729 : IsPrime 131202931729 := check_sound 131202931729 19
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨11, p11⟩,
     ⟨101, p101⟩, ⟨2460301, p2460301⟩] rfl
theorem p165104474153 : IsPrime 165104474153 := check_sound 165104474153 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨20638059269, p20638059269⟩] rfl
theorem p219054123397 : IsPrime 219054123397 := check_sound 219054123397 5
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨1901, p1901⟩, ⟨3200861, p3200861⟩] rfl
theorem p360846864629 : IsPrime 360846864629 := check_sound 360846864629 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨29, p29⟩, ⟨107, p107⟩,
     ⟨29072419, p29072419⟩] rfl
theorem p419140068551 : IsPrime 419140068551 := check_sound 419140068551 7
    [⟨2, p2⟩, ⟨5, p5⟩,
     ⟨5, p5⟩, ⟨7, p7⟩,
     ⟨7, p7⟩, ⟨17, p17⟩,
     ⟨10063387, p10063387⟩] rfl
theorem p688840097507 : IsPrime 688840097507 := check_sound 688840097507 2
    [⟨2, p2⟩, ⟨11, p11⟩,
     ⟨19, p19⟩, ⟨241, p241⟩,
     ⟨6837937, p6837937⟩] rfl
theorem p829017345521 : IsPrime 829017345521 := check_sound 829017345521 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨5, p5⟩, ⟨7, p7⟩,
     ⟨13, p13⟩, ⟨13, p13⟩,
     ⟨8759693, p8759693⟩] rfl
theorem p1020763126171 : IsPrime 1020763126171 := check_sound 1020763126171 3
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨5, p5⟩, ⟨79, p79⟩,
     ⟨859, p859⟩, ⟨55711, p55711⟩] rfl
theorem p1157215369363 : IsPrime 1157215369363 := check_sound 1157215369363 3
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨13, p13⟩, ⟨43, p43⟩,
     ⟨345025453, p345025453⟩] rfl
theorem p1278855209447 : IsPrime 1278855209447 := check_sound 1278855209447 5
    [⟨2, p2⟩, ⟨137, p137⟩,
     ⟨4667354779, p4667354779⟩] rfl
theorem p1314324740383 : IsPrime 1314324740383 := check_sound 1314324740383 3
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨219054123397, p219054123397⟩] rfl
theorem p5174224124191 : IsPrime 5174224124191 := check_sound 5174224124191 3
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨5, p5⟩, ⟨11, p11⟩,
     ⟨89, p89⟩, ⟨176173787, p176173787⟩] rfl
theorem p7629780232621 : IsPrime 7629780232621 := check_sound 7629780232621 6
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨5, p5⟩,
     ⟨7, p7⟩, ⟨13, p13⟩,
     ⟨461, p461⟩, ⟨336803, p336803⟩] rfl
theorem p10115900872373 : IsPrime 10115900872373 := check_sound 10115900872373 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨19, p19⟩, ⟨82757, p82757⟩,
     ⟨1608371, p1608371⟩] rfl
theorem p16077017629793 : IsPrime 16077017629793 := check_sound 16077017629793 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨7, p7⟩,
     ⟨7, p7⟩, ⟨1201, p1201⟩,
     ⟨8537219, p8537219⟩] rfl
theorem p18756518067449 : IsPrime 18756518067449 := check_sound 18756518067449 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨7, p7⟩,
     ⟨461, p461⟩, ⟨726546253, p726546253⟩] rfl
theorem p30010405903843 : IsPrime 30010405903843 := check_sound 30010405903843 3
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨7, p7⟩, ⟨13, p13⟩,
     ⟨1931, p1931⟩, ⟨28464067, p28464067⟩] rfl
theorem p450157858867229 : IsPrime 450157858867229 := check_sound 450157858867229 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨4481, p4481⟩, ⟨25114810247, p25114810247⟩] rfl
theorem p900312837235807 : IsPrime 900312837235807 := check_sound 900312837235807 3
    [⟨2, p2⟩, ⟨3, p3⟩,
     ⟨181, p181⟩, ⟨829017345521, p829017345521⟩] rfl
theorem p900315597713869 : IsPrime 900315597713869 := check_sound 900315597713869 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨7, p7⟩, ⟨96461, p96461⟩,
     ⟨37037569, p37037569⟩] rfl
theorem p3601248708461161 : IsPrime 3601248708461161 := check_sound 3601248708461161 11
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩,
     ⟨5, p5⟩, ⟨30010405903843, p30010405903843⟩] rfl
theorem p3601249068522713 : IsPrime 3601249068522713 := check_sound 3601249068522713 5
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨17, p17⟩,
     ⟨53, p53⟩, ⟨101, p101⟩,
     ⟨163, p163⟩, ⟨1087, p1087⟩,
     ⟨27919, p27919⟩] rfl
theorem p3601249788649421 : IsPrime 3601249788649421 := check_sound 3601249788649421 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨5, p5⟩, ⟨137, p137⟩,
     ⟨1314324740383, p1314324740383⟩] rfl
theorem p3601250268732749 : IsPrime 3601250268732749 := check_sound 3601250268732749 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨31, p31⟩, ⟨463, p463⟩,
     ⟨62726438179, p62726438179⟩] rfl
theorem p3601250628831497 : IsPrime 3601250628831497 := check_sound 3601250628831497 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨73, p73⟩,
     ⟨179, p179⟩, ⟨37547, p37547⟩,
     ⟨917513, p917513⟩] rfl
theorem p3601250748814333 : IsPrime 3601250748814333 := check_sound 3601250748814333 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨9199, p9199⟩,
     ⟨32623570939, p32623570939⟩] rfl
theorem p3601250988889217 : IsPrime 3601250988889217 := check_sound 3601250988889217 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨13, p13⟩,
     ⟨47, p47⟩, ⟨97, p97⟩,
     ⟨21487, p21487⟩, ⟨22093, p22093⟩] rfl
theorem p3601251108918769 : IsPrime 3601251108918769 := check_sound 3601251108918769 14
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨2617, p2617⟩,
     ⟨28668729373, p28668729373⟩] rfl
theorem p3601251228899501 : IsPrime 3601251228899501 := check_sound 3601251228899501 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨5, p5⟩, ⟨5, p5⟩,
     ⟨5, p5⟩, ⟨11, p11⟩,
     ⟨877, p877⟩, ⟨746605417, p746605417⟩] rfl
theorem p3601251228904877 : IsPrime 3601251228904877 := check_sound 3601251228904877 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨39097, p39097⟩, ⟨23027669827, p23027669827⟩] rfl
theorem p3601251228927101 : IsPrime 3601251228927101 := check_sound 3601251228927101 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨5, p5⟩, ⟨5, p5⟩,
     ⟨7, p7⟩, ⟨43, p43⟩,
     ⟨119642897971, p119642897971⟩] rfl
theorem p3601251228942557 : IsPrime 3601251228942557 := check_sound 3601251228942557 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨7, p7⟩, ⟨7, p7⟩,
     ⟨211, p211⟩, ⟨87079292701, p87079292701⟩] rfl
theorem p3601251348943229 : IsPrime 3601251348943229 := check_sound 3601251348943229 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨900312837235807, p900312837235807⟩] rfl
theorem p3601251468950209 : IsPrime 3601251468950209 := check_sound 3601251468950209 11
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨18756518067449, p18756518067449⟩] rfl
theorem p3601251468990193 : IsPrime 3601251468990193 := check_sound 3601251468990193 5
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨179, p179⟩,
     ⟨419140068551, p419140068551⟩] rfl
theorem p3601251708997421 : IsPrime 3601251708997421 := check_sound 3601251708997421 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨5, p5⟩, ⟨499, p499⟩,
     ⟨360846864629, p360846864629⟩] rfl
theorem p3601251709002989 : IsPrime 3601251709002989 := check_sound 3601251709002989 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨40093, p40093⟩, ⟨22455613879, p22455613879⟩] rfl
theorem p3601251949073633 : IsPrime 3601251949073633 := check_sound 3601251949073633 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨7, p7⟩,
     ⟨16077017629793, p16077017629793⟩] rfl
theorem p3601252309131289 : IsPrime 3601252309131289 := check_sound 3601252309131289 11
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨7, p7⟩,
     ⟨7, p7⟩, ⟨1020763126171, p1020763126171⟩] rfl
theorem p3601252429149217 : IsPrime 3601252429149217 := check_sound 3601252429149217 5
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩,
     ⟨17, p17⟩, ⟨599, p599⟩,
     ⟨1423, p1423⟩, ⟨2588819, p2588819⟩] rfl
theorem p3601253149272533 : IsPrime 3601253149272533 := check_sound 3601253149272533 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨13, p13⟩, ⟨383, p383⟩,
     ⟨183761, p183761⟩, ⟨984007, p984007⟩] rfl
theorem p3601253629354141 : IsPrime 3601253629354141 := check_sound 3601253629354141 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨5, p5⟩, ⟨467, p467⟩,
     ⟨20521, p20521⟩, ⟨2087689, p2087689⟩] rfl
theorem p3601254229457657 : IsPrime 3601254229457657 := check_sound 3601254229457657 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨389, p389⟩,
     ⟨1157215369363, p1157215369363⟩] rfl
theorem p3601254949581173 : IsPrime 3601254949581173 := check_sound 3601254949581173 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨13, p13⟩, ⟨439, p439⟩,
     ⟨3067, p3067⟩, ⟨51436597, p51436597⟩] rfl
theorem p3601255309639129 : IsPrime 3601255309639129 := check_sound 3601255309639129 11
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩,
     ⟨3, p3⟩, ⟨7867, p7867⟩,
     ⟨6357879097, p6357879097⟩] rfl
theorem p3601256029766597 : IsPrime 3601256029766597 := check_sound 3601256029766597 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨1307, p1307⟩, ⟨688840097507, p688840097507⟩] rfl
theorem p3601256269797113 : IsPrime 3601256269797113 := check_sound 3601256269797113 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨59, p59⟩,
     ⟨7629780232621, p7629780232621⟩] rfl
theorem p3601256269802753 : IsPrime 3601256269802753 := check_sound 3601256269802753 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨11, p11⟩, ⟨1278855209447, p1278855209447⟩] rfl
theorem p3601256509833421 : IsPrime 3601256509833421 := check_sound 3601256509833421 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨5, p5⟩,
     ⟨59, p59⟩, ⟨1091, p1091⟩,
     ⟨18311, p18311⟩, ⟨50923, p50923⟩] rfl
theorem p3601256749871633 : IsPrime 3601256749871633 := check_sound 3601256749871633 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨103, p103⟩, ⟨163, p163⟩,
     ⟨10037, p10037⟩, ⟨1335689, p1335689⟩] rfl
theorem p3601257469995509 : IsPrime 3601257469995509 := check_sound 3601257469995509 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨794923, p794923⟩, ⟨1132580599, p1132580599⟩] rfl
theorem p3601258070097593 : IsPrime 3601258070097593 := check_sound 3601258070097593 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨47, p47⟩,
     ⟨73, p73⟩, ⟨131202931729, p131202931729⟩] rfl
theorem p3601258790225237 : IsPrime 3601258790225237 := check_sound 3601258790225237 5
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨7, p7⟩, ⟨19, p19⟩,
     ⟨41, p41⟩, ⟨165104474153, p165104474153⟩] rfl
theorem p3601259510351141 : IsPrime 3601259510351141 := check_sound 3601259510351141 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨5, p5⟩, ⟨11, p11⟩,
     ⟨653, p653⟩, ⟨25067934779, p25067934779⟩] rfl
theorem p3601259990436937 : IsPrime 3601259990436937 := check_sound 3601259990436937 5
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨3, p3⟩,
     ⟨29, p29⟩, ⟨5174224124191, p5174224124191⟩] rfl
theorem p3601260710564789 : IsPrime 3601260710564789 := check_sound 3601260710564789 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨89, p89⟩, ⟨10115900872373, p10115900872373⟩] rfl
theorem p3601261310668949 : IsPrime 3601261310668949 := check_sound 3601261310668949 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨389, p389⟩, ⟨2377, p2377⟩,
     ⟨973679129, p973679129⟩] rfl
theorem p3601261910771341 : IsPrime 3601261910771341 := check_sound 3601261910771341 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨5, p5⟩,
     ⟨31, p31⟩, ⟨37, p37⟩,
     ⟨383, p383⟩, ⟨5231, p5231⟩,
     ⟨26119, p26119⟩] rfl
theorem p3601262390855477 : IsPrime 3601262390855477 := check_sound 3601262390855477 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨900315597713869, p900315597713869⟩] rfl
theorem p3601262870937833 : IsPrime 3601262870937833 := check_sound 3601262870937833 3
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨450157858867229, p450157858867229⟩] rfl
theorem p3601263351018433 : IsPrime 3601263351018433 := check_sound 3601263351018433 10
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨11, p11⟩,
     ⟨23, p23⟩, ⟨79, p79⟩,
     ⟨938438983, p938438983⟩] rfl
theorem p3601263591056977 : IsPrime 3601263591056977 := check_sound 3601263591056977 10
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨13, p13⟩,
     ⟨211, p211⟩, ⟨27351923009, p27351923009⟩] rfl
theorem p3601264071139453 : IsPrime 3601264071139453 := check_sound 3601264071139453 2
    [⟨2, p2⟩, ⟨2, p2⟩,
     ⟨3, p3⟩, ⟨3, p3⟩,
     ⟨191, p191⟩, ⟨3889, p3889⟩,
     ⟨134673193, p134673193⟩] rfl
end Norms

open Norms

noncomputable def around : List Point :=
    [(443, 60010408), (445, 60010414), (445, 60010418),
     (443, 60010422), (445, 60010426), (451, 60010426),
     (455, 60010428), (461, 60010430), (467, 60010430),
     (470, 60010427), (475, 60010426), (479, 60010424),
     (484, 60010421), (488, 60010425), (491, 60010426),
     (497, 60010428), (497, 60010432), (492, 60010435),
     (489, 60010436), (487, 60010442), (485, 60010446),
     (484, 60010451), (482, 60010457), (477, 60010460),
     (479, 60010466), (473, 60010468), (467, 60010468),
     (461, 60010470), (457, 60010472), (455, 60010478),
     (452, 60010483), (454, 60010489), (454, 60010495),
     (456, 60010499), (458, 60010505), (457, 60010510),
     (454, 60010515), (454, 60010519), (452, 60010523),
     (448, 60010527), (444, 60010529), (442, 60010533)]

theorem forty_two : Checked 40 60000000 60032768 (444, 60010405) 42 around (442, 60010533) :=
  of_check _ _ _ _ _ around
    [⟨3601248708461161, p3601248708461161⟩, ⟨3601249068522713, p3601249068522713⟩,
     ⟨3601249788649421, p3601249788649421⟩, ⟨3601250268732749, p3601250268732749⟩,
     ⟨3601250748814333, p3601250748814333⟩, ⟨3601251228899501, p3601251228899501⟩,
     ⟨3601251228904877, p3601251228904877⟩, ⟨3601251468950209, p3601251468950209⟩,
     ⟨3601251708997421, p3601251708997421⟩, ⟨3601251709002989, p3601251709002989⟩,
     ⟨3601251348943229, p3601251348943229⟩, ⟨3601251228927101, p3601251228927101⟩,
     ⟨3601250988889217, p3601250988889217⟩, ⟨3601250628831497, p3601250628831497⟩,
     ⟨3601251108918769, p3601251108918769⟩, ⟨3601251228942557, p3601251228942557⟩,
     ⟨3601251468990193, p3601251468990193⟩, ⟨3601251949073633, p3601251949073633⟩,
     ⟨3601252309131289, p3601252309131289⟩, ⟨3601252429149217, p3601252429149217⟩,
     ⟨3601253149272533, p3601253149272533⟩, ⟨3601253629354141, p3601253629354141⟩,
     ⟨3601254229457657, p3601254229457657⟩, ⟨3601254949581173, p3601254949581173⟩,
     ⟨3601255309639129, p3601255309639129⟩, ⟨3601256029766597, p3601256029766597⟩,
     ⟨3601256269802753, p3601256269802753⟩, ⟨3601256269797113, p3601256269797113⟩,
     ⟨3601256509833421, p3601256509833421⟩, ⟨3601256749871633, p3601256749871633⟩,
     ⟨3601257469995509, p3601257469995509⟩, ⟨3601258070097593, p3601258070097593⟩,
     ⟨3601258790225237, p3601258790225237⟩, ⟨3601259510351141, p3601259510351141⟩,
     ⟨3601259990436937, p3601259990436937⟩, ⟨3601260710564789, p3601260710564789⟩,
     ⟨3601261310668949, p3601261310668949⟩, ⟨3601261910771341, p3601261910771341⟩,
     ⟨3601262390855477, p3601262390855477⟩, ⟨3601262870937833, p3601262870937833⟩,
     ⟨3601263351018433, p3601263351018433⟩, ⟨3601263591056977, p3601263591056977⟩,
     ⟨3601264071139453, p3601264071139453⟩] rfl

end TileOp.Splice
