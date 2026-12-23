"""Render selected dialogue only. No agent client, transcript source or network access."""
import argparse
import html
import json
from pathlib import Path
import re

folder = Path(__file__).resolve().parent
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--check", action="store_true", help="compare without writing")
args = parser.parse_args()
records = 0
for directory in sorted(p for p in (folder / "sessions").iterdir() if p.is_dir()):
    doc = (directory / "notes.md").read_text(encoding="utf-8")
    events = json.loads((directory / "dialogue.json").read_text(encoding="utf-8"))
    if len(events) != doc.count("<!-- quote -->"):
        raise SystemExit(f"Quote count changed in {directory.name}")
    for event in events:
        if set(event) != {"speaker", "date", "selection", "text"}:
            raise SystemExit("Unexpected dialogue fields")
        body = event["text"]
        if re.search(r"https?://|file:|@|/Users/|/home/|<!--|!\[|\]\(", body):
            raise SystemExit("Inspect possible link, markup or identifier")
        heading = " · ".join(event[k] for k in ("speaker", "date", "selection"))
        quoted = "\n".join(("> " + html.escape(line, quote=False)).rstrip()
                           for line in body.splitlines())
        doc = doc.replace("<!-- quote -->", f"**{heading}**\n\n{quoted}", 1)
        records += 1
    doc += "\n[Verbatim text in JSON](dialogue.json) · [Editorial notes](notes.md) · [More episodes](../../README.md)\n"
    p = directory / "README.md"
    if args.check:
        if p.read_text(encoding="utf-8") != doc:
            raise SystemExit(f"Stale reading copy in {directory.name}")
    else:
        p.write_text(doc, encoding="utf-8")
print(f"{records} selections. Reading copies agree with the supplied dialogue and notes.")
