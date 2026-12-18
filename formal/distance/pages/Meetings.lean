import NoShorter
import SpliceResult
import Segment
import Five

/-!
# If the two impalas meet again

Both walks have the same starting and finishing points. The lower
bounds apply even to a competitor who picks two different ones.
-/

namespace TileOp.PaperRoute
open Distance Radial Walk Walk.Splice

set_option Elab.async false
set_option maxRecDepth 4096

/-- The first walk is optimal on the old land. The second is optimal
    when we add the halo of one more tile. -/
theorem best :
    Minimum tiles 10332 ∧ Minimum (extraTile :: tiles) 9756 := by
  obtain ⟨a,b⟩ := Paper.minimum_lengths
  exact ⟨⟨⟨_,_,_,old_walk,old_covered,by decide,by decide⟩,a.cross⟩,
         ⟨⟨_,_,_,route,extra.all,by decide,by decide⟩,b.cross⟩⟩

/-- Between the two meetings, 753 jumps on the old land and 177
    on the larger drawing. No assumptions on either label function. -/
theorem between_meetings :
    Shortest tiles (6707576,79730841) (6707227,79731368) 753 ∧
    Shortest (extraTile :: tiles) (6707576,79730841) (6707227,79731368) 177 :=
  ⟨shortest_part best.1.2 old_walk old_covered (by decide) (by decide)
     (by decide : 8154 ≤ 8154 + 753) exchange.oldX exchange.oldY,
   shortest_part best.2.2 route extra.all (by decide) (by decide)
     (by decide : 8154 ≤ 8154 + 177) exchange.newX exchange.newY⟩

/-- The part of both lists starting with the return to Y. -/
noncomputable def homeward : List Point := (6707227,79731368) :: aEnd

theorem back_home :
    ((6703874,79718621) :: original).drop 8907 = homeward ∧
    ((6703874,79718621) :: changed).drop 8331 = homeward := by
  have a : ((6703874,79718621) :: original).drop 8907 = homeward :=
    tail_from (walkaStart.append detour_walk) aEnd
  exact ⟨a,exchange.after.symm.trans a⟩

/-- The very first jump from Y goes four units up. There are
    1,426 distinct primes on this stretch, all on the old land. -/
theorem familiar :
    homeward.length = 1426 ∧ homeward.Nodup ∧ Covered tiles homeward ∧
    homeward.take 2 = [(6707227,79731368),(6707227,79731372)] := by
  refine ⟨?_, ?_, ?_, rfl⟩
  · rw [homeward,List.length_cons,walkaEnd.count]
  · rw [← back_home.1]
    exact List.Pairwise.drop simple_old
  · rw [← back_home.1]
    exact fun z m => old_covered z (List.mem_of_mem_drop m)

/-- If I add the extra square, how many of the old distances
    from the inner collar to these primes change? All of them. -/
theorem every_stop {i : Nat} {z : Point} (atZ : (homeward.drop i).head? = some z) :
    FirstVisit tiles z (8907+i) ∧ FirstVisit (extraTile :: tiles) z (8331+i) := by
  refine ⟨arrival best.1.2 old_walk old_covered (by decide) (by decide) ?_,
          arrival best.2.2 route extra.all (by decide) (by decide) ?_⟩
  · rwa [← List.drop_drop,back_home.1]
  · rwa [← List.drop_drop,back_home.2]

/-- Compare with the five sites in Five.lean. -/
theorem four_up :
    FirstVisit tiles (6707227,79731372) 8908 ∧
    FirstVisit (extraTile :: tiles) (6707227,79731372) 8332 :=
  every_stop (i:=1) rfl

/-- The prices actually written on the two drawings, starting at Y.
    The distance change in every_stop follows from optimality alone.
    Identifying the entries in the two tables uses the checks on prices. -/
theorem both_prices {i : Nat} {z : Point} (atZ : (homeward.drop i).head? = some z) :
    Paper.At Paper.before z (8907+i) ∧ Paper.At Paper.after z (8331+i) := by
  obtain ⟨a,b⟩ := Paper.validated Paper.all_squares Paper.pages
  refine ⟨a.price_at old_walk old_covered (by decide) (by decide) ?_,
          b.price_at route extra.all (by decide) (by decide) ?_⟩
  · rwa [← List.drop_drop,back_home.1]
  · rwa [← List.drop_drop,back_home.2]

theorem two_rows :
    (Paper.At Paper.before (6707227,79731368) 8907 ∧ Paper.At Paper.after (6707227,79731368) 8331) ∧
    (Paper.At Paper.before (6707227,79731372) 8908 ∧ Paper.At Paper.after (6707227,79731372) 8332) :=
  ⟨both_prices (i:=0) rfl,both_prices (i:=1) rfl⟩

end TileOp.PaperRoute
