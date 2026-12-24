"""Run short offline checks of the Paper I edition. No network or compilation."""
from pathlib import Path
import argparse
import hashlib
import re
import subprocess
import sys

root = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--files-only", action="store_true", help="omit the Git history checks")
args = parser.parse_args()
if sys.version_info < (3, 12) or not __debug__:
    sys.exit("Use Python 3.12 or later, with assertions enabled.")
pins = {}
for row in (root / "SHA256SUMS").read_text(encoding="utf8").splitlines():
    digest, name = row.split("  ", 1)
    path = root / name
    if name in pins or not path.resolve().is_relative_to(root) or path.is_symlink():
        sys.exit(f"Invalid manifest entry {name}")
    with path.open("rb") as stream:
        if hashlib.file_digest(stream, "sha256").hexdigest() != digest:
            sys.exit(f"Changed file {name}")
    pins[name] = digest
if "paper/manuscript.pdf" not in pins:
    sys.exit("No manuscript identity")
release = (root / "RELEASE.md").read_text(encoding="utf8")
citation = (root / "CITATION.cff").read_text(encoding="utf8")
match = re.search(r'^commit: "([0-9a-f]{40})"$', citation, re.M)
if not match or pins["paper/manuscript.pdf"] not in release:
    sys.exit("Check the software revision or PDF pin.")
revision = match[1]
for file in ("RELEASE.md", "CITING.md", "CITATION.bib", "paper/editions/back.md"):
    expected = revision[:12] if file.endswith("back.md") else revision
    if expected not in (root / file).read_text(encoding="utf8"):
        sys.exit(f"Software revision mismatch in {file}")
if not args.files_only:
    subprocess.run(["git", "merge-base", "--is-ancestor", revision, "HEAD"], cwd=root, check=True)
    tracked = subprocess.check_output(["git", "ls-files", "-z"], cwd=root).decode().split("\0")
    if set(tracked) - {"", "SHA256SUMS"} != set(pins):
        sys.exit("Manifest and tracked file inventory disagree.")
print(f"PASS  {len(pins)} edition files")
jobs = [
    ["tools/check_links.py", "--history", "--tracked-only"],
    ["paper/diagrams/join.py"],
    ["paper/diagrams/portless.py"],
    ["verification/compare-paths/check_receipts.py"],
    ["verification/compare-curves/check.py", "--receipt-only"],
    ["verification/compare-curves/pairs.py"],
    ["paper/evidence/tested-source/verify.py", "--records-only"],
    ["paper/evidence/connectivity/check.py"],
    ["paper/evidence/components/check.py"],
    ["paper/evidence/supplement/verify.py"],
    ["paper/evidence/usage/check.py"],
    ["notebooks/test_notebook.py"],
    ["research-process/render.py", "--check"],
    ["research-process/study/study.py"],
]
if not args.files_only:
    jobs.append(["legacy/resolve.py", "--check"])
for job in jobs:
    result = subprocess.run([sys.executable, "-E", "-s", "-S", "-B", *job], cwd=root,
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    if result.returncode:
        sys.exit(f"FAILED  {' '.join(job)}\n{result.stdout}")
    print("PASS ", *job, flush=True)
print("Offline checks passed. No large scan, full certificate or Lean proof was rerun.")
