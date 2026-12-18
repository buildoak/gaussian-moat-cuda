# /// script
# requires-python = ">=3.9"
# dependencies = []
# ///
"""Prove which two landings first pass the reported K36 distance."""

from verify import JUMPS_PER_PIECE, balanced, require


def last_two(route, jumps=JUMPS_PER_PIECE):
    """Only the last piece has a tail. Every earlier landing must pass the bound."""
    first = route.points[0]
    count = len(route.points) - 1
    i, rest = divmod(count - 1, jumps)
    require(route.k == 36 and count >= 2 and rest > 0, "need both landings in the final piece")
    c, d = route.points[-2:]
    pieces = "\n".join(
        f"private theorem low{k} : Within {jumps} xs{k} [] := whole rfl rfl" for k in range(i)
    )
    assembled = balanced([f"low{k}" for k in range(i + 1)], lambda a, b: f"(join {a} {b})")
    return f"""import Crossing

namespace TileOp.PaperRoute
open Radial
set_option maxRecDepth 4096
set_option maxHeartbeats 2000000

private def below (z : Point) : Bool :=
  decide (normSq z ≤ normSq (58086090,33129139))

/-- A piece has n initial landings within the distance, followed by an explicit tail. -/
private def Within (n : Nat) (xs tail : List Point) : Prop :=
  ∃ ys : List Point, xs = ys ++ tail ∧ ys.length = n ∧ ys.all below = true

private theorem whole {{n : Nat}} {{xs : List Point}}
    (len : xs.length = n) (bounds : xs.all below = true) : Within n xs [] :=
  ⟨xs, (List.append_nil xs).symm, len, bounds⟩

private theorem join {{n m : Nat}} {{xs ys tail : List Point}}
    (left : Within n xs []) (right : Within m ys tail) : Within (n + m) (xs ++ ys) tail := by
  obtain ⟨a, ha, na, ca⟩ := left
  obtain ⟨b, hb, nb, cb⟩ := right
  refine ⟨a ++ b, ?_, ?_, ?_⟩
  · rw [ha, List.append_nil, hb, List.append_assoc]
  · rw [List.length_append, na, nb]
  · rw [List.all_append, ca, cb]
    rfl

{pieces}
private theorem low{i} : Within {rest - 1} xs{i} [{c}, {d}] :=
  ⟨xs{i}.take {rest - 1}, rfl, rfl, rfl⟩

private theorem joined : Within {count - 2} landings [{c}, {d}] :=
  {assembled}

theorem guest_last_two :
    ∃ earlier : List Point, landings = earlier ++ [{c}, {d}] ∧
      earlier.length = {count - 2} ∧
      (∀ z ∈ {first} :: earlier, normSq z ≤ normSq (58086090,33129139)) ∧
      normSq (58086090,33129139) < normSq {c} ∧
      normSq (58086090,33129139) < normSq {d} := by
  obtain ⟨early, eq, len, ok⟩ := joined
  refine ⟨early, eq, len, ?_, by decide, by decide⟩
  intro z mem
  rcases List.mem_cons.mp mem with rfl | inside
  · decide
  · exact of_decide_eq_true (List.all_eq_true.mp ok z inside)

#check guest_last_two
#print axioms guest_last_two
end TileOp.PaperRoute
"""
