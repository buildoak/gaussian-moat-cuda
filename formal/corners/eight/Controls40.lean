import Lower40

/-! Local kernel checks for likely mistakes in preparing the rows. -/
namespace TileOp.Corridor.Controls
set_option Elab.async false

theorem first : prices [(404,0)] 6 8415 = true ∧ prices [(404,1)] 6 8415 = false ∧
    prices [(404,1)] 7 8415 = true := by decide +kernel

theorem last : prices [(404,0)] 32761 8415 = true ∧ prices [(404,16829)] 32762 8415 = false ∧
    prices [(404,16830)] 32762 8415 = true := by decide +kernel

theorem axis : blank 0 11 11 = false ∧ blank 0 9 0 = true ∧ blank 0 15 0 = false ∧
    blank 0 15 3 = true ∧ blank 0 15 15 = false := by decide +kernel

theorem single : test (fun _ => []) (fun _ => []) (fun _ => []) 32768 [0] = true ∧
    test (fun _ => []) (fun _ => []) (fun _ => []) 32768 [] = false ∧
    test (fun _ => []) (fun _ => []) (fun _ => []) 32768 [0,0] = false := by decide +kernel

/-- At height six the first five norms are 36 (axis),37,40,45,52.
    Skip x=1, the sole mark. -/
theorem off_axis : scan 6 5 0 [(1,2)] [0,5,3,13] = true ∧
    scan 6 5 0 [(1,2)] [0,5,3,13,1] = false ∧
    scan 6 5 0 [(1,2)] [0,5,3,0] = false ∧
    scan 6 5 0 [(1,2)] [0,5,3,52] = false ∧
    scan 6 5 0 [] [0,37,5,3,13] = false := by decide +kernel

theorem one_missing : erasedRow 10451 [(449,0),(450,2),(451,4)] = [(449,0),(451,4)] ∧
    erasedRow 10450 [(449,0),(450,2),(451,4)] = [(449,0),(450,2),(451,4)] ∧
    narrowRow [(449,0),(450,2),(451,4)] = [(449,0),(450,2)] := by decide +kernel

def trial (dx dt k : Nat) : Rates := fun t =>
  if t = 0 then [(435,0)] else if t = dt then [(435 + dx,k)] else []

theorem edge : agrees (trial 6 2 2) 0 = true ∧ agrees (trial 6 2 3) 0 = false ∧
    agrees (trial 6 3 3) 0 = true ∧ agrees (trial 2 6 3) 0 = false ∧
    agrees (trial 3 6 3) 0 = true ∧
    agrees (fun _ => [(441,2),(435,0)]) 0 = false ∧
    agrees (fun _ => [(435,0),(435,0)]) 0 = false ∧
    agrees (fun _ => [(435,0),(441,3)]) 0 = false := by decide +kernel

theorem flags : checkpoints [(444,5332)] 10405 2700 = true ∧
    checkpoints [(446,5332)] 10405 2700 = false ∧
    checkpoints [(444,5332)] 10404 2700 = false ∧
    checkpoints [(444,5331)] 10404 2700 = true ∧
    checkpoints [(442,5416)] 10533 2708 = true ∧
    checkpoints [(442,5416)] 10532 2708 = false ∧
    checkpoints [(442,5400)] 10532 2708 = true := by decide +kernel

end TileOp.Corridor.Controls
