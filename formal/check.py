#!/usr/bin/env python3
"""Rebuild the fixed Lean library from source and audit each named theorem.

Run from anywhere with the Lean version in lean-toolchain on PATH.
No Lake cache or third-party packages are used. For the two recorded reports and the
header data, run farm/replay.py and table/replay.py separately.
"""
from __future__ import annotations

import argparse
from collections import Counter
from graphlib import TopologicalSorter
import hashlib
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
MODULE = re.compile(r"(TileOp(?:\.[a-zA-Z0-9_]+)?|Std)")
ID = r"[A-Za-z_][A-Za-z0-9_'.]*"
KIND = r"theorem|lemma|def|abbrev|structure|inductive"
DECL = re.compile(rf"(private )?(?:noncomputable )?({KIND})\s+({ID})(?:\s|$)")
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


def index(text: str, *, modules=MODULE) -> tuple[list[str], list[tuple[str, bool, bool]]]:
    deps, names, stack = [], [], []
    for line in source_lines(text):
        require(not re.search(r"\b(axiom|axioms|sorry|admit|native_decide|unsafe|extern|"
                              r"implemented_by|run_tac|run_cmd|elab|macro|sorryAx|"
                              r"ofReduceBool|ofReduceNat|trustCompiler)\b",
                              line.removeprefix("#print axioms ")),
                "unexpected proof dependency " + line)
        if line.startswith("import "):
            dep = line[7:]
            require(modules.fullmatch(dep) is not None, "unexpected import " + dep)
            deps.append(dep)
        elif line.startswith("namespace "):
            stack.append(line[10:])
        elif line.startswith("end "):
            require(stack and stack.pop() == line[4:], "unbalanced " + line)
        elif re.search(rf"\b({KIND})\b", line):
            decl = DECL.match(line)
            require(decl is not None, "unexpected declaration syntax " + line)
            names.append((".".join(stack + [decl[3]]), bool(decl[1]), decl[2] in ("lemma", "theorem")))
    require(not stack, "unclosed namespace")
    return deps, names


def inspect(output: str, names: list[tuple[str, bool, bool]]) -> Counter:
    lines = re.sub(r"\n +", " ", output).splitlines()
    require(len(lines) == len(names), f"got {len(lines)} audit lines for {len(names)} declarations\n{output[:1600]}")
    counts = Counter()
    for (name, private, theorem), line in zip(names, lines):
        result = re.fullmatch(r"'(.+)' (?:does not depend on any axioms|depends on axioms: \[([^\]]+)\])", line)
        require(result is not None, "unexpected Lean output " + line)
        actual = result[1]
        if private:
            require(actual.startswith("_private.") and actual.endswith("." + name), line)
        else:
            require(actual == name, f"expected {name}, got {actual}")
        axioms = set(result[2].split(", ")) if result[2] else set()
        require(axioms <= ALLOWED, "unexpected axiom " + line)
        kind = "theorems" if theorem else "other declarations"
        counts[("private " if private else "public ") + kind] += 1
        counts["axiom-free"] += int(not axioms)
        counts.update(axioms)
    return counts


def prepare(work: Path, root: str, modules=MODULE):
    """Resolve imports from source. Reject a supplementary file outside the closure."""
    pending = [root]
    graph, declarations = {}, {}
    while pending:
        key = pending.pop()
        if key in graph:
            continue
        rel = Path(key.replace(".", "/") + ".lean")
        src = work / rel
        if key == "TileOp" or key.startswith("TileOp."):
            src.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(HERE / rel, src)
        imports, names = index(src.read_text(), modules=modules)
        graph[key] = [m for m in imports if m != "Std"]
        declarations[key] = src, names
        pending.extend(graph[key])
    paths = {src for src, _ in declarations.values()}
    require(paths == set(work.rglob("*.lean")), "unread Lean file")
    if root == "TileOp":
        expected = {p.relative_to(HERE).with_suffix("").as_posix().replace("/", ".")
                    for p in (HERE / "TileOp").rglob("*.lean")}
        require(sorted(graph[root]) == sorted(expected), "check TileOp.lean imports")
    fingerprint = hashlib.sha256()
    for key in sorted(graph):
        fingerprint.update(key.encode() + b"\0" + declarations[key][0].read_bytes() + b"\0")
    print("Source SHA-256", fingerprint.hexdigest(), flush=True)
    return [declarations[key] for key in TopologicalSorter(graph).static_order()]


def audit_plan(names):
    """Check large families of generated Lucas terms in blocks.

    A declaration referring to a list of constants has the union of their
    axiom dependencies. This avoids traversing the common arithmetic proofs
    again for each prime. Named theorems always get individual queries.
    """
    bundles = [name for name, private, theorem in names
               if private and not theorem and re.fullmatch(r"TileOp\.(Farm|East)\.p[0-9]+", name)]
    declarations = "\n"
    if bundles:
        grouped = set(bundles)
        names = [d for d in names if d[0] not in grouped]
        for start in range(0, len(bundles), 128):
            label = f"primeAudit{start}"
            values = ", ".join(bundles[start:start + 128])
            declarations += f"private def {label} : List TileOp.Lucas.Prime := [{values}]\n"
            names.append((label, True, False))
        print(f"Grouped {len(bundles)} private certificates in blocks of at most 128", flush=True)
    return declarations + "".join(f"#print axioms {n}\n" for n, _, _ in names), names


def verify(work: Path, modules, verbose=False, *, guide=False, statements=False):
    want = (HERE / "lean-toolchain").read_text().strip().split(":v")[-1]
    version = subprocess.check_output(["lean", "--version"], cwd=HERE, text=True).strip()
    require(f"version {want}," in version, f"expected Lean {want}, got {version}")
    print(version, flush=True)
    env = dict(os.environ, LEAN_PATH=str(work), LEAN_NUM_THREADS="1")
    cmd = ["lean", "--root=" + str(work), "--trust=0", "-j1", "-s131072", "-DwarningAsError=true"]
    totals, added = Counter(), Counter()
    for src, names in modules:
        original = src.read_bytes()
        directives, queries = audit_plan(names)
        try:
            src.write_bytes(original + directives.encode())
            result = subprocess.run(cmd + ["-o", str(src.with_suffix(".olean")), str(src)],
                                    cwd=HERE, env=env, text=True, stdout=subprocess.PIPE)
        finally:
            src.write_bytes(original)
        if result.returncode:
            print(result.stdout)
            result.check_returncode()
        counts = inspect(result.stdout, queries)
        totals.update(counts)
        if src.parent == work:
            added.update(counts)
        print("PASS", src.relative_to(work), f"({len(names)} declarations)", flush=True)
        if verbose:
            print(result.stdout, end="")
    if guide:
        reader = work / "Read.lean"
        shutil.copyfile(HERE / reader.name, reader)
        index(reader.read_text())
        result = subprocess.run(cmd + [str(reader)], cwd=HERE, env=env, text=True,
                                stdout=subprocess.PIPE)
        if statements or result.returncode:
            print(result.stdout, end="")
        result.check_returncode()
        print("PASS Read.lean (statements and exercises)")
    else:
        print("Supplement only", dict(sorted(added.items())))
    print("Modules", len(modules), "including dependencies")
    print("Theorems", totals["public theorems"] + totals["private theorems"])
    print("Axiom audit", dict(sorted(totals.items())))


def supplement(description, generate, root, imports):
    """Generate an example in an empty directory and replay it with all dependencies."""
    parser = argparse.ArgumentParser(description=description)
    parser.add_argument("--out", type=Path, help="keep the expanded proof in a new directory")
    parser.add_argument("--sources", action="store_true", help="write sources only, requires --out")
    parser.add_argument("--verbose", action="store_true", help="show axiom dependencies")
    args = parser.parse_args()

    def run(work):
        generate(work)
        modules = prepare(work, root, imports)
        if args.sources:
            print("Sources only. No Lean proof has been checked.")
        else:
            verify(work, modules, args.verbose)

    if args.out:
        work = args.out.resolve()
        work.mkdir(parents=True, exist_ok=False)
        run(work)
    elif args.sources:
        parser.error("--sources requires --out")
    else:
        with tempfile.TemporaryDirectory(prefix="tileop-lean-") as tmp:
            run(Path(tmp).resolve())


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--verbose", action="store_true", help="show axiom dependencies")
    parser.add_argument("--statements", action="store_true", help="print the statements in Read.lean")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="tileop-lean-") as tmp:
        work = Path(tmp).resolve()
        verify(work, prepare(work, "TileOp"), args.verbose, guide=True, statements=args.statements)
