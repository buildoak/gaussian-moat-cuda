#!/usr/bin/env python3
"""Rebuild the fixed Lean library from source and audit each named theorem.

Run from anywhere with the Lean version in lean-toolchain on PATH.
No Lake cache or third-party packages are used. Long walk instances have
their own generator and checks in paths/.
"""
from __future__ import annotations

import argparse
from collections import Counter
from graphlib import TopologicalSorter
import hashlib
import os
from pathlib import Path
import re
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
MODULE = re.compile(r"(TileOp(?:\.[a-zA-Z0-9_]+)?|Std)")
ID = r"[A-Za-z_][A-Za-z0-9_'.]*"
DECL = re.compile(rf"(private )?(?:theorem|lemma)\s+({ID})(?:\s|$)")
ALLOWED = {"propext", "Quot.sound", "Classical.choice"}


def require(ok: bool, message: str) -> None:
    if not ok:
        raise ValueError(message)


def source_lines(text: str):
    # This project uses ordinary comments (possibly nested) and no syntax
    # extensions. The declaration index is deliberately tied to that style.
    depth = 0
    for original in text.splitlines():
        line = []
        i = 0
        while i < len(original):
            if original.startswith("/-", i):
                depth += 1
                i += 2
            elif depth and original.startswith("-/", i):
                depth -= 1
                i += 2
            elif not depth and original.startswith("--", i):
                break
            elif not depth and original[i] == '"':
                m = re.match(r'"(?:\\.|[^"\\])*"', original[i:])
                require(m is not None, "unsupported multi-line string")
                i += m.end()
                line.append(" ")
            else:
                if not depth:
                    line.append(original[i])
                i += 1
        yield "".join(line).strip()
    require(depth == 0, "unclosed comment")


def index(text: str, *, modules=MODULE) -> tuple[list[str], list[tuple[str, bool]]]:
    deps, names, stack = [], [], []
    for line in source_lines(text):
        if line.startswith("import "):
            dep = line[7:]
            require(modules.fullmatch(dep) is not None, "unexpected import " + dep)
            deps.append(dep)
        elif line.startswith("namespace "):
            stack.append(line[10:])
        elif line.startswith("end "):
            require(stack and stack.pop() == line[4:], "unbalanced " + line)
        elif re.search(r"\b(theorem|lemma)\b", line):
            decl = DECL.match(line)
            require(decl is not None, "unexpected theorem syntax " + line)
            names.append((".".join(stack + [decl[2]]), bool(decl[1])))
        else:
            require(not re.search(r"\b(axiom|sorry|admit|native_decide|unsafe|extern|"
                                  r"implemented_by|run_tac|run_cmd|elab|macro)\b", line),
                    "unexpected proof dependency " + line)
    require(not stack, "unclosed namespace")
    return deps, names


def inspect(output: str, names: list[tuple[str, bool]]) -> Counter:
    lines = re.sub(r"\n +", " ", output).splitlines()
    require(len(lines) == len(names), f"got {len(lines)} audit lines for {len(names)} theorems\n{output[:1600]}")
    counts = Counter()
    for (name, private), line in zip(names, lines):
        result = re.fullmatch(r"'(.+)' (?:does not depend on any axioms|depends on axioms: \[([^\]]+)\])", line)
        require(result is not None, "unexpected Lean output " + line)
        actual = result[1]
        if private:
            require(actual.startswith("_private.") and actual.endswith("." + name), line)
        else:
            require(actual == name, f"expected {name}, got {actual}")
        axioms = set(result[2].split(", ")) if result[2] else set()
        require(axioms <= ALLOWED, "unexpected axiom " + line)
        counts["private" if private else "public"] += 1
        counts["axiom-free"] += int(not axioms)
        counts.update(axioms)
    return counts


def run(verbose: bool, statements: bool = False) -> None:
    want = (HERE / "lean-toolchain").read_text().strip().split(":v")[-1]
    version = subprocess.check_output(["lean", "--version"], cwd=HERE, text=True).strip()
    require(f"version {want}," in version, f"expected Lean {want}, got {version}")
    print(version, flush=True)
    files = [HERE / "TileOp.lean", *sorted((HERE / "TileOp").rglob("*.lean"))]
    contents = {p.relative_to(HERE).with_suffix("").as_posix().replace("/", "."): p.read_text()
                for p in files}
    data = {module: index(s) for module, s in contents.items()}
    require(sorted(data["TileOp"][0]) == sorted(set(data) - {"TileOp"}), "check TileOp.lean imports")
    graph = {k: [d for d in deps if d != "Std"] for k, (deps, _) in data.items()}
    fingerprint = hashlib.sha256()
    for k in sorted(contents):
        fingerprint.update((k + "\0" + contents[k] + "\0").encode())
    counts = Counter()
    with tempfile.TemporaryDirectory(prefix="tileop-lean-") as tmp:
        base = Path(tmp).resolve()
        env = dict(os.environ, LEAN_PATH=str(base))
        for k in TopologicalSorter(graph).static_order():
            names = data[k][1]
            src = base / (k.replace(".", "/") + ".lean")
            src.parent.mkdir(parents=True, exist_ok=True)
            body = contents[k] + "\n" + "".join("#print axioms " + n + "\n" for n, _ in names)
            src.write_text(body)
            cmd = ["lean", "--root=" + str(base), "--trust=0", "-j1", "-DwarningAsError=true",
                   "-o", str(src.with_suffix(".olean")), str(src)]
            checked = subprocess.run(cmd, cwd=HERE, env=env, text=True, stdout=subprocess.PIPE)
            if checked.returncode:
                print(checked.stdout)
                checked.check_returncode()
            counts.update(inspect(checked.stdout, names))
            print(f"PASS {k} ({len(names)})", flush=True)
            if verbose:
                print(checked.stdout, end="")
        # Read the same declarations we have just checked, without using Lake's cache.
        reader = base / "Read.lean"
        reader.write_bytes((HERE / reader.name).read_bytes())
        index(reader.read_text())
        guide = subprocess.run(
            ["lean", "--root=" + str(base), "--trust=0", "-j1", "-DwarningAsError=true", str(reader)],
            cwd=HERE, env=env, text=True, stdout=subprocess.PIPE,
        )
        if statements or guide.returncode:
            print(guide.stdout, end="")
        guide.check_returncode()
        print("PASS Read.lean (statements and exercises)")
    print("Modules", len(files) - 1, "plus umbrella")
    print("Theorems", counts["public"] + counts["private"], dict(sorted(counts.items())))
    print("Library SHA-256", fingerprint.hexdigest())


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--verbose", action="store_true", help="show each theorem's axiom dependencies")
    parser.add_argument("--statements", action="store_true", help="print the statements in the reading guide to §4")
    args = parser.parse_args()
    run(args.verbose, args.statements)
