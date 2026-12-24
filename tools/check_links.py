#!/usr/bin/env python3
# /// script
# requires-python = ">=3.8"
# dependencies = []
# ///
"""Check local Markdown navigation offline with python3 -B tools/check_links.py.

Checks paths, headings, HTML anchors, line ranges and PDF filenames/signatures.
Does not fetch external URLs or inspect PDF contents or page counts.
"""

import argparse
from functools import lru_cache
from html import unescape
import os
from pathlib import Path
import re
import shutil
import subprocess
from urllib.parse import unquote, urlsplit

ROOT = Path(__file__).resolve().parents[1]

# Six records quote paths from the working trees used for the original audits.
# The history guides and links *into* these records are always checked.
HISTORICAL = {
    "legacy/campaign-sqrt-40/tiles-compositor/AUDIT-FINAL.md",
    "legacy/docs-cuda-v1/supportive/2026-04-09-validator-alignment-plan.md",
    "legacy/docs-cuda-v1/supportive/2026-04-14-k36-pipeline-audit.md",
    "legacy/docs-cuda-v1/supportive/2026-04-14-mathematical-audit.md",
    "legacy/docs-cuda-v1/supportive/2026-04-23-profiling-anomalies-investigation.md",
    "legacy/docs-cuda-v1/supportive/campaign_sqrt_36_plan.md",
}


def files(tracked_only=False):
    """Include new files but keep ignored build products out of Git checkouts."""
    if (ROOT / ".git").exists() and shutil.which("git"):
        args = ["git", "ls-files", "--cached", "-z"]
        if not tracked_only:
            args.extend(["--others", "--exclude-standard"])
        raw = subprocess.check_output(args, cwd=ROOT)
        for name in os.fsdecode(raw).split("\0"):
            if name and (ROOT / name).is_file():
                yield name
    else:
        for directory, folders, names in os.walk(ROOT):
            folders[:] = [f for f in folders if f not in {".git", ".lake", "__pycache__"}]
            for name in names:
                yield (Path(directory) / name).relative_to(ROOT).as_posix()


def spaces(match):
    """Mask literal text without moving any links to a different line."""
    return re.sub(r"[^\n]", " ", match.group())


@lru_cache(None)
def prose(name):
    """Remove code blocks and comments, preserving source line numbers."""
    lines = []
    fence = None
    for line in (ROOT / name).read_text(encoding="utf-8").splitlines():
        if fence:
            if re.fullmatch(r" {0,3}" + fence[0] + "{%d,} *" % len(fence), line):
                fence = None
            line = ""
        elif match := re.match(r" {0,3}(`{3,}|~{3,})", line):
            fence = match[1]
            line = ""
        elif line.startswith(("    ", "\t")):
            line = ""
        lines.append(line)
    return re.sub(r"<!--.*?(?:-->|\Z)", spaces, "\n".join(lines), flags=re.S)


# Inline links and images (also nested image links), reference definitions and
# HTML links. Ignore footnote definitions: these introduce ordinary prose.
DESTINATION = r"(?:<([^>\n]+)>|((?:\\.|[^\s()\\]|\([^()\n]*\))+))"
LINK = re.compile(
    rf"""\]\(\s*{DESTINATION}(?:\s+(?:"[^"]*"|'[^']*'|\([^)]*\)))?\s*\)"""
    rf"""|^ {{0,3}}\[(?!\^)[^\]\n]+\]:\s*{DESTINATION}"""
    r"""|<(?:a|img)\b[^>]*?\s(?:href|src)\s*=\s*(?:"([^"]+)"|'([^']+)'|([^\s>]+))""",
    re.M | re.I,
)
INLINE_CODE = re.compile(r"(?<!`)(`+)(?!`)(?:(?!\n\n).)*?(?<!`)\1(?!`)", re.S)


def links(name):
    text = INLINE_CODE.sub(spaces, prose(name))
    for match in LINK.finditer(text):
        destination = next(value for value in match.groups() if value is not None)
        start = match.start()
        prefix = text[text.rfind("\n", 0, start) + 1 : start]
        image = match[0].lower().startswith("<img") or bool(re.search(r"!\[[^\]\n]*$", prefix))
        yield 1 + text.count("\n", 0, start), unescape(re.sub(r"\\([()])", r"\1", destination)), image


@lru_cache(None)
def anchors(name):
    text = prose(name)
    html = INLINE_CODE.sub(spaces, text)
    ids = set(re.findall(r"""<[^>]+?\s(?:id|name)\s*=\s*["']([^"']+)["']""", html, re.I))
    used = set()
    for match in re.finditer(r"^ {0,3}(?:#{1,6}[ \t]+(.+?)|([^\n]+)\n {0,3}(?:=+|-+)) *$", text, re.M):
        title = re.sub(r" +#+$", "", match[1] or match[2])
        title = re.sub(r"!?\[([^]]*)\]\([^)]*\)", r"\1", title)
        title = unescape(re.sub(r"<[^>]*>", "", title))
        base = re.sub(r"[^\w -]", "", title.strip().lower()).replace(" ", "-")
        slug = base
        suffix = 0
        while slug in used:
            suffix += 1
            slug = f"{base}-{suffix}"
        used.add(slug)
    return ids | used


def check(source, url, inventory, image):
    if url.scheme == "file":
        return "local file URL"
    path = unquote(url.path)
    fragment = unquote(url.fragment)
    if path.startswith("/"):
        target = path[1:]
    elif path:
        target = (Path(source).parent / path).as_posix()
    else:
        target = source
    target = os.path.normpath(target).replace(os.sep, "/")
    if target == ".." or target.startswith("../"):
        return "outside repository"
    if target not in inventory:
        return "missing path"
    dest = ROOT / target
    if dest.is_dir():
        if image:
            return "expected an image file"
        if not fragment:
            return
        target = (Path(target) / "README.md").as_posix()
        if target not in inventory:
            return "directory has no README.md for this anchor"
        dest = ROOT / target
    elif path.endswith("/"):
        return "expected a directory"

    if dest.suffix.lower() == ".pdf":
        with dest.open("rb") as stream:
            if stream.read(5) != b"%PDF-":
                return "invalid PDF header"
        if fragment and not re.fullmatch(r"page=[1-9]\d*", fragment):
            return "invalid PDF page link"
    elif fragment:
        lines = re.fullmatch(r"L(\d+)(?:-L?(\d+))?", fragment)
        if lines:
            with dest.open("rb") as stream:
                count = sum(1 for _ in stream)
            if not 1 <= int(lines[1]) <= int(lines[2] or lines[1]) <= count:
                return f"invalid line range ({count} lines)"
        elif dest.suffix.lower() in {".md", ".markdown"} and fragment not in anchors(target):
            return "missing heading or anchor"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--history", action="store_true", help="include the original audit records")
    parser.add_argument("--tracked-only", action="store_true", help="check the Git edition without untracked files")
    args = parser.parse_args()
    # Never follow an archived symlink to a document outside the checkout.
    names = {
        name
        for name in files(args.tracked_only)
        if not (ROOT / name).is_symlink() or ROOT in (ROOT / name).resolve().parents
    }
    directories = {parent.as_posix() for name in names for parent in Path(name).parents}
    inventory = names | directories
    docs = {n for n in names if n.lower().endswith((".md", ".markdown"))}
    skipped = set() if args.history else docs & HISTORICAL
    failed = checked = 0
    for source in sorted(docs - skipped):
        for line, destination, image in links(source):
            try:
                url = urlsplit(destination)
            except ValueError:
                problem = "invalid URL"
            else:
                if url.scheme != "file" and (url.scheme or url.netloc):
                    continue
                problem = check(source, url, inventory, image)
            checked += 1
            if problem:
                print(f"{source}:{line}: {problem}: {destination}")
                failed += 1
    print(
        f"{checked} local links in {len(docs - skipped)} files, {failed} broken, "
        f"{len(skipped)} historical records skipped"
    )
    return int(bool(failed))


if __name__ == "__main__":
    raise SystemExit(main())
