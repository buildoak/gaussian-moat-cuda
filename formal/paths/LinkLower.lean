import Crossing
import Endpoints

namespace TileOp.PaperRoute
open Overgraph Endpoints

theorem reached36 :
    Reached 36 72739560 72772312 72772328 5295808621046761 (2533144, 72728205) :=
  (Endpoints.lower route).1

theorem exact36 (bound : Upper (Kept 72739560) 36 72739560 72772328 5295808621046761) :
    Conclusions 36 72739560 72772312 72772328 5295808621046761 :=
  (Endpoints.lower route).2 bound

#check reached36
#check exact36
#print axioms reached36
#print axioms exact36
end TileOp.PaperRoute
