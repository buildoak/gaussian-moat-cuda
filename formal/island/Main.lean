import TileOp.IslandCheck

/-!
Read a packed grid walk and check the resulting drawing. Parsing is
outside the soundness proof. The proof applies to any drawing that
reaches the Boolean test, regardless of how it was produced.
-/

open TileOp.IslandCheck

private def vertex (x y : Int) : Bool :=
  decide (0 ≤ x ∧ x ≤ 500000 ∧ 66000000 ≤ y ∧ y ≤ 67500000)

/-- Sort the horizontal crossings. Equal ordinates cancel in pairs.
    Pair the remaining endpoints in descending order. -/
private def intervals (events : List Int) : Except String (List Span) :=
  pairs (events.mergeSort.foldl toggle []) []
where
  toggle (stack : List Int) (v : Int) : List Int :=
    match stack with
    | u :: us => if u == v then us else v :: stack
    | [] => [v]
  pairs : List Int → List Span → Except String (List Span)
    | [], out => .ok out
    | [_], _ => .error "unpaired column endpoint"
    | hi :: lo :: rest, out => pairs rest ((lo, hi) :: out)

private def decode (bs : ByteArray) : Except String Drawing := do
  let mut endLine := 0
  while endLine < min bs.size 96 && bs[endLine]! != 10 do
    endLine := endLine + 1
  if endLine ≥ min bs.size 96 then throw "missing header or line break"
  let some line := String.fromUTF8? (bs.extract 0 endLine) | throw "invalid header"
  let ["gaussian-cut-v1", xStr, yStr, nStr] := line.splitOn " " | throw "invalid header"
  let some x0 := xStr.toNat? | throw "invalid x"
  let some y0 := yStr.toNat? | throw "invalid y"
  let some n := nStr.toNat? | throw "invalid step count"
  if line != s!"gaussian-cut-v1 {x0} {y0} {n}" then throw "noncanonical header"
  if n < 4 || n > 130000000 || !vertex x0 y0 then throw "out-of-bounds header"
  let start := endLine + 1
  if bs.size != start + (n+3)/4 then throw "incorrect payload length"
  if n%4 != 0 && bs[bs.size-1]!.toNat >>> (2*(n%4)) != 0 then throw "nonzero padding"
  let mut x : Int := x0
  let mut y : Int := y0
  let mut events : Array (List Int) := Array.replicate 500001 []
  let mut width := 0
  let mut count := 0
  for i in [:n] do
    let dir := bs[start+i/4]!.toNat >>> (2*(i%4)) &&& 3
    let oldX := x
    match dir with
    | 0 => x := x + 1
    | 1 => y := y + 1
    | 2 => x := x - 1
    | _ => y := y - 1
    if !vertex x y then throw "vertex outside the supported box"
    if x != oldX then
      count := count + 1
      if count > 27000000 then throw "too many horizontal crossings"
      let col := (min x oldX).toNat
      width := max width (col + 1)
      events := events.modify col (fun ys => y :: ys)
  if x != (x0 : Int) || y != (y0 : Int) then throw "open outline"
  let mut g := Array.emptyWithCapacity width
  for col in [:width] do
    let spans ← intervals (events.getD col [])
    g := g.push spans
  return g

private def describe (g : Drawing) : String := Id.run do
  let mut count := 0
  let mut area := 0
  for col in g do
    for s in col do
      count := count + 1
      area := area + (s.2 - s.1).toNat
  return s!"columns={g.size} intervals={count} area={area}"

def main (args : List String) : IO UInt32 := do
  let [file] := args | do
    IO.eprintln "usage: island-check FILE.cut"
    return 2
  let bytes ← IO.FS.readBinFile file
  match decode bytes with
  | .error message =>
    IO.eprintln s!"invalid outline: {message}"
    return 2
  | .ok g =>
    IO.println (describe g)
    (← IO.getStdout).flush
    let t ← IO.monoMsNow
    let pass := check g
    IO.println s!"TileOp.IslandCheck.check = {pass}"
    let elapsed := (← IO.monoMsNow) - t
    IO.println s!"check_ms={elapsed}"
    return if pass then 0 else 1
