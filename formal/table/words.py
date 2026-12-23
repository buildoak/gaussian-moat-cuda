"""Prepare the complete table of second bases for the Lean checks."""
from hashlib import sha256
from pathlib import Path
import re
import shutil
from struct import pack, unpack
import sys

HERE = Path(__file__).resolve().parent
K = 10
PAGE = 1 << K
SIZE = 1 << 18
DIGEST = "92b8b0ea7ae8703a3fae4f7a1581dd0d04e041bde4eb1d23621a8f39846e909c"


def read_back(path: Path) -> list[int]:
    """Read the actual tree back from its root, visiting left before right."""
    leaves = {}
    branches = {}
    root = None
    for line in path.read_text(encoding="utf-8").splitlines():
        leaf = re.fullmatch(r"private def (\w+) := page (\d+) 0x([0-9a-f]+) rfl", line)
        node = re.fullmatch(r"private def (\w+) : Pages (\d+) := join (\w+) (\w+)", line)
        end = re.fullmatch(r"def pages : Pages 262144 := (\w+)", line)
        if leaf:
            count = 1 << int(leaf[2])
            if count != PAGE or len(leaf[3]) != count * 4 or leaf[1] in leaves:
                raise ValueError("Malformed or repeated leaf")
            data = int(leaf[3], 16).to_bytes(count * 2, "little")
            leaves[leaf[1]] = unpack(f"<{count}H", data)
        elif node:
            if node[1] in branches:
                raise ValueError("Repeated join")
            branches[node[1]] = int(node[2]), node[3], node[4]
        elif end:
            if root is not None:
                raise ValueError("Repeated root")
            root = end[1]
        elif line.startswith(("def ", "private def ")):
            raise ValueError("Unrecognised node")

    def visit(key, size):
        if size == PAGE:
            return list(leaves.pop(key))
        n, left, right = branches.pop(key)
        if n != size:
            raise ValueError("Incorrect page count")
        return visit(left, n // 2) + visit(right, n // 2)

    result = visit(root, SIZE)
    if branches or leaves:
        raise ValueError("Unused node")
    return result


def emit(work: Path, formal: Path) -> list[int]:
    """Check both headers, write ordinary Lean sources and return the words."""
    sys.path.insert(0, str(formal))
    try:
        import verify_positivity as source
    finally:
        sys.path.pop(0)
    source.main(formal.parent)
    cuda = formal.parent / "tiles-maxxing/cuda-campaign-v2-sqrt-36/include/cuda_campaign"
    values = source.words(cuda / "fj64_table.cuh")
    if sha256(pack(f"<{SIZE}H", *values)).hexdigest() != DIGEST:
        raise ValueError("Unexpected table digest")
    lines = ["import WordBits", "", "namespace TileOp.Landings.Word", "",
             "-- In each hexadecimal integer the rightmost four digits give the first word.",
             "set_option Elab.async false", ""]
    names = []
    for i in range(0, SIZE, PAGE):
        # Rightmost digits are the first 16-bit word.
        x = pack(f">{PAGE}H", *reversed(values[i:i + PAGE])).hex()
        name = f"leaf{i // PAGE}"
        lines.append(f"private def {name} := page {K} 0x{x} rfl")
        names.append(name)
    width = PAGE
    while len(names) > 1:
        lines.append("")
        width *= 2
        halves = names
        names = []
        for i in range(0, len(halves), 2):
            name = f"node{width}_{i // 2}"
            lines.append(f"private def {name} : Pages {width} := join {halves[i]} {halves[i + 1]}")
            names.append(name)
    lines.extend(["", f"def pages : Pages {SIZE} := {names[0]}",
                  "", "end TileOp.Landings.Word", ""])
    path = work / "WordData.lean"
    path.write_text("\n".join(lines), encoding="utf-8")
    if read_back(path) != values:
        raise ValueError("Decoded Lean words differ from source")
    for name in ("WordBits.lean", "WordZero.lean", "Table.lean"):
        shutil.copyfile(HERE / name, work / name)
    return values
