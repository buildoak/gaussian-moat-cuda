import TileOp.Distance

/-!
Run the verified Boolean test on two proposed labellings. The file
reader is outside the proof. The statement of Distance.sound applies
to every function one could get back from the reader.
-/

open TileOp TileOp.Radial TileOp.Distance

private abbrev Table := Std.HashMap Point (Nat × Nat)

/-- A positive code is one more than the proposed distance. A zero
    means that the landing has been left out of that graph. -/
private def readTable (path : System.FilePath) : IO (Except String Table) :=
  IO.FS.withFile path .read fun file => do
    let mut table : Table := ∅
    repeat
      let line ← file.getLine
      if line.isEmpty then break
      let [a,b,u,v] := line.trim.splitOn " " | return .error "expected x y old-code new-code"
      let some x := a.toNat? | return .error "invalid x"
      let some y := b.toNat? | return .error "invalid y"
      let some old := u.toNat? | return .error "invalid old code"
      let some new := v.toNat? | return .error "invalid new code"
      let p : Point := (x, y)
      if !clipped p then return .error "point outside the octant annulus"
      if old > 10333 || new > 9757 then return .error "code out of range"
      if table.contains p then return .error "duplicate point"
      table := table.insert p (old, new)
    return .ok table

private def change (f : Point → Nat) (atPoint : Point) (value : Nat) (p : Point) : Nat :=
  if p = atPoint then value else f p

private def reject (name : String) (b : Bool) : IO Unit := do
  if b then throw (IO.userError s!"control passed unexpectedly: {name}")
  IO.println s!"rejected {name}"

/-- For a quick rejection we may repeat a troublesome tile at the
    beginning (Distance.control_tiles and Distance.repeat_tile). -/
private def controls (old new : Point → Nat) : IO Unit := do
  let pivot : Point := (6707576,79730841)
  let first := (26186,311400) :: archived
  let middle := (26201,311448) :: archived
  let last := (26200,311461) :: archived
  reject "nonzero start" (check first 10332 (change old start 2))
  reject "omitted prime X" (check middle 10332 (change old pivot 0))
  reject "steep jump to X" (check middle 10332 (change old pivot (old pivot + 2)))
  reject "10333 jumps" (check last 10333 old)
  reject "9757 jumps" (check ((26200,311461) :: extra :: archived) 9757 new)
  reject "old labels with extra tile" (check (extra :: archived) 10332 old)

private def runCheck (tiles : List Walk.Splice.Tile) (goal : Nat) (f : Point → Nat) : IO Bool := do
  let pass := check tiles goal f
  IO.println s!"TileOp.Distance.check tiles={tiles.length} jumps={goal} result={pass}"
  (← IO.getStdout).flush
  return pass

def main (args : List String) : IO UInt32 := do
  let test := args.head? == some "--controls"
  let [name] := (if test then args.drop 1 else args) | do
    IO.eprintln "usage: distance-check [--controls] LABELS"
    return 2
  match ← readTable name with
  | .error message =>
    IO.eprintln s!"invalid labels: {message}"
    return 2
  | .ok table =>
    let old (p : Point) := (table.getD p (0,0)).1
    let new (p : Point) := (table.getD p (0,0)).2
    IO.println s!"label rows={table.size}"
    for p in [start, (6707576,79730841), (6707227,79731368), finish] do
      IO.println s!"codes at ({p.1},{p.2}) old={old p} new={new p}"
    (← IO.getStdout).flush
    if test then controls old new
    (← IO.getStdout).flush
    let a ← runCheck archived 10332 old
    let b ← runCheck (extra :: archived) 9756 new
    return if a && b then 0 else 1
