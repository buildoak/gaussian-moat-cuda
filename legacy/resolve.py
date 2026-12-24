"""Translate original research revision IDs into the local edition."""
import argparse
import csv
from pathlib import Path
import re
import subprocess

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("revision", nargs="?", help="7 to 40 hex characters of an original ID")
parser.add_argument("--check", action="store_true", help="verify the entire map against HEAD")
args = parser.parse_args()
root = Path(__file__).resolve().parent
with (root / "revisions.tsv").open(encoding="utf8") as stream:
    table = list(csv.DictReader(stream, delimiter="\t"))
pairs = {r["original"]: r["edition"] for r in table}
if (len(pairs) != len(table) or not pairs or
        any(not re.fullmatch("[a-f0-9]{40}", h) for h in pairs.keys() | set(pairs.values()))):
    raise SystemExit("Invalid or duplicated revision record.")
if args.check and not args.revision:
    available = set(subprocess.check_output(["git", "-C", root, "rev-list", "HEAD"], text=True).split())
    missing = set(pairs.values()) - available
    if missing:
        raise SystemExit(f"{len(missing)} mapped revisions unavailable. Use a full Git checkout.")
    print(f"{len(pairs)} original IDs, {len(set(pairs.values()))} distinct revisions reachable.")
elif args.revision and not args.check and re.fullmatch("[0-9a-fA-F]{7,40}", args.revision):
    matches = [h for k, h in pairs.items() if k.startswith(args.revision.lower())]
    if len(matches) != 1:
        parser.error("unknown or ambiguous original revision")
    print(matches[0])
else:
    parser.error("give one original revision or --check")
