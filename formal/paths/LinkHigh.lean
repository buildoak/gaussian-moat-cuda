import Calibration
import Endpoints

namespace TileOp.PaperRoute
open Overgraph Endpoints

theorem reachedHigh :
    Reached 36 80000000 80015787 80015790 6402525242690821 (6707370, 79734161) :=
  (Endpoints.high extended).1

theorem exactHigh (bound : Wide 6402525242690821) :
    Conclusions 36 80000000 80015787 80015790 6402525242690821 :=
  (Endpoints.high extended).2 bound

#check reachedHigh
#check exactHigh
#print axioms reachedHigh
#print axioms exactHigh
end TileOp.PaperRoute
