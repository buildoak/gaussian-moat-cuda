import Crossing
import Endpoints

namespace TileOp.PaperRoute
open Overgraph Endpoints

theorem reached40 :
    Reached 40 855000001 855208013 855262145 731380735381615493 (98423873, 849525442) :=
  (Endpoints.forty route).1

theorem exact40 (bound : Upper (Kept 855000001) 40 855000001 855262145 731380735381615493) :
    Conclusions 40 855000001 855208013 855262145 731380735381615493 :=
  (Endpoints.forty route).2 bound

#check reached40
#check exact40
#print axioms reached40
#print axioms exact40
end TileOp.PaperRoute
