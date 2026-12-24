# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Restore the three FJ64 headers from a local copy of Andrew Epstein's FJ64_262K.cc.

See distribution/README.md for the upstream revision. Only the integer literals
are used. The input is never compiled or executed.
"""
import argparse
from hashlib import sha256
import os
from pathlib import Path
import struct
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[1]
SOURCE = "bed45835a46a5b7e404150d3e7168b5f683fe2e51b7d8f01fc75d0945b5e8ed5"
WORDS = "92b8b0ea7ae8703a3fae4f7a1581dd0d04e041bde4eb1d23621a8f39846e909c"
CAMPAIGN = "fddf40e3439aab81fd4be7e712c6703441cb461bc5f9a3791ac94d380a7973ab"
LEGACY = "legacy/campaign-sqrt-40/tile_cuda_multi_kernel/include/fj64_262k_table.h"
HEADERS = {
    "tiles-maxxing/cpp-campaign-v2/include/campaign/fj64_table.h": CAMPAIGN,
    "tiles-maxxing/cuda-campaign-v2-sqrt-36/include/cuda_campaign/fj64_table.cuh": CAMPAIGN,
    LEGACY: "fd8f593d22f63aac81466d1ea0263c6731bf07e2e175b0ee8eae880cfd2f54ed",
}

# Preserve the exact comments and formatting of the measured sources.
PROLOGUE = """// FJ64_262K lookup table - 262144 uint16_t witness entries
// Source: Eppie/euler (Forisek & Jancina deterministic MR for n < 2^64)
// Algorithm: base-2 MR first, then bases[hash(n)] for 1 additional witness.
// 2 total MR rounds.
#pragma once

#include <cstdint>

"""


def render(path: Path) -> dict[str, bytes]:
    if not path.is_file():
        raise ValueError(f"expected a local file at {path}")
    data = path.read_bytes()
    if sha256(data).hexdigest() != SOURCE:
        raise ValueError("unexpected source SHA-256. Use the original FJ64_262K.cc with LF endings")
    block = data.partition(b"bases[] = {")[2].partition(b"}")[0]
    values = list(map(int, block.strip().removesuffix(b",").split(b",")))
    if len(values) != 262144 or not 0 < min(values) <= max(values) < 65536:
        raise ValueError("expected 262,144 positive 16-bit entries")
    if sha256(struct.pack("<262144H", *values)).hexdigest() != WORDS:
        raise ValueError("unexpected digest for the ordered witnesses")

    rows = [", ".join(map(str, values[i:i + 16])) for i in range(0, len(values), 16)]
    body = "    " + ",\n    ".join(rows) + "\n};\n"
    campaign = (PROLOGUE + "namespace campaign {\n\n"
                "inline constexpr std::uint16_t kFj64Table[262144] = {\n"
                + body + "\n}  // namespace campaign\n").encode()
    legacy = (PROLOGUE + "static constexpr uint16_t FJ64_262K_TABLE[262144] = {\n" + body).encode()
    return {name: legacy if name == LEGACY else campaign for name in HEADERS}


def install(pending: dict[Path, bytes]) -> None:
    # Stage complete files first. Linking cannot clobber a concurrent writer.
    with TemporaryDirectory(prefix=".fj64-", dir=ROOT) as directory:
        staged = {}
        for path, data in pending.items():
            path.parent.mkdir(parents=True, exist_ok=True)
            temp = Path(directory) / path.name
            temp.write_bytes(data)
            temp.chmod(0o600)
            staged[path] = temp
        created = []
        try:
            for path, temp in staged.items():
                os.link(temp, path)
                created.append(path)
        except BaseException:
            for path in created:
                if not path.is_symlink() and path.exists() and path.samefile(staged[path]):
                    path.unlink()
            raise


def prepare(source: Path | None) -> None:
    generated = render(source) if source else {}
    pending = {}
    for name, digest in HEADERS.items():
        path = ROOT / name
        if path.is_symlink() or path.parent.resolve() != path.parent:
            raise ValueError(f"unexpected symbolic link in the path to {name}")
        # The reduced source archive omits the entire legacy directory.
        if name != LEGACY and not path.parent.is_dir():
            raise ValueError(f"incomplete checkout at {path.parent}")
        if path.exists():
            if not path.is_file() or sha256(path.read_bytes()).hexdigest() != digest:
                raise ValueError(f"refusing to replace unexpected file {name}")
        elif source is None:
            raise ValueError(f"missing {name}. Supply the upstream file first")
        else:
            if sha256(generated[name]).hexdigest() != digest:
                raise ValueError(f"reconstructed bytes differ for {name}")
            pending[path] = generated[name]

    if pending:
        install(pending)
    print(f"Verified all three FJ64 headers. Created {len(pending)}.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("source", type=Path, nargs="?", help="path to the original FJ64_262K.cc")
    mode.add_argument("--check", action="store_true", help="verify existing headers without writing")
    args = parser.parse_args()
    try:
        prepare(args.source)
    except (OSError, ValueError, RuntimeError) as error:
        parser.exit(1, f"Cannot verify the headers — {error}. See distribution/README.md\n")
