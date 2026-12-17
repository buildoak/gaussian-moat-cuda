"""Check the witnesses used as input to CudaMontgomery.Input.

Run from the repository root or pass its path as the first argument.
The check concerns source data. It does not claim that these bases detect
all composites or that a particular GPU received these bytes.
"""
from hashlib import sha256
from pathlib import Path
import re
from struct import pack
import sys


def words(path):
    source = path.read_text(encoding="utf-8")
    start = "inline constexpr std::uint16_t kFj64Table[262144] = {"
    if source.count(start) != 1:
        raise ValueError(f"Unexpected definition in {path.name}")
    body, end, _ = source.split(start)[1].partition("};")
    if not end:
        raise ValueError(f"Unterminated table in {path.name}")
    cells = [v.strip() for v in body.strip().removesuffix(",").split(",")]
    if len(cells) != 262144:
        raise ValueError(f"Expected 262144 entries in {path.name}")
    if any(not re.fullmatch(r"[1-9][0-9]*", v) for v in cells):
        raise ValueError(f"Expected positive decimal constants in {path.name}")
    result = list(map(int, cells))
    if max(result) >= 2**16:
        raise ValueError(f"Witness outside uint16_t in {path.name}")
    return result


def main(root):
    cpp = root / "tiles-maxxing/cpp-campaign-v2/include/campaign"
    cuda = root / "tiles-maxxing/cuda-campaign-v2-sqrt-36/include/cuda_campaign"
    bases = words(cuda / "fj64_table.cuh")
    if bases != words(cpp / "fj64_table.h"):
        raise ValueError("The two source tables differ")
    digest = sha256(pack("<262144H", *bases)).hexdigest()
    expected = re.findall(
        r'kFj64WitnessTableSha256\s*=\s*"([0-9a-f]{64})"',
        (cpp / "campaign_constants.h").read_text(encoding="utf-8"),
    )
    if [digest] != expected:
        raise ValueError("The little-endian byte digest disagrees with the pinned digest")
    if (bases[45376], bases[210529], bases[101784], bases[110066]) != (155, 197, 207, 77):
        raise ValueError("Check the four second bases in ApparentExit.lean and TrySix.lean")
    if bases[36822] != 75:
        raise ValueError("Check the second base for jump 6,147,977 in Eleven.lean")
    print(f"PASS CPU and GPU headers agree on all {len(bases)} positive witnesses")
    print(f"Minimum {min(bases)}   Maximum {max(bases)}")
    print(f"SHA-256 over little-endian words {digest}")


if __name__ == "__main__":
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else Path.cwd())
