"""Two kernel-checked portions of the walk. The single jump between them
will be supplied directly in the proof."""
import sys


def emit(work, formal, path):
    sys.path.insert(0, str(formal))
    from paths import verify as v

    def segment(module, low, route, first, last, name):
        values = [x*x + y*y for x, y in route]
        certs = v.lucas(values)
        lines = ["import TileOp.TwoFarmPrime", "import TileOp.Walk", "import Check", "",
                 "namespace TileOp.Enclosure", "open Radial Walk",
                 "set_option Elab.async false", "set_option maxRecDepth 8192",
                 "set_option maxHeartbeats 8000000", ""]
        if name == "approach":
            lines.extend(["def runner : Point := (39409466,53308589)",
                          "def common : Point := (39409739,53308690)", ""])
        for n, (a, fs) in sorted(certs.items()):
            args = ", ".join(f"p{q}" for q in fs)
            lines.append(f"private def p{n} := TwoFarm.certifyBlock {n} {a} [{args}] (by decide +kernel)")
        names = []
        parts = []
        for i, start in enumerate(range(0, len(route)-1, 64)):
            points = route[start:start+65]
            norms = values[start:start+65]
            names.append(f"{name}Steps{i}")
            parts.append(f"{name}Part{i}")
            lines += ["",
                f"private def {names[-1]} : List Point :=",
                "  "+v.literal([str(z) for z in points[1:]], 3), "",
                f"private theorem {parts[-1]} : Checked 36 {low} 66297531 {points[0]} {len(points)-1} {names[-1]} {points[-1]} :=",
                f"  of_check _ _ _ _ _ {names[-1]}",
                "  "+v.literal([f"p{n}" for n in norms], 4)+" (by decide +kernel)"]
        theorem = "walk" if name == "journey" else "lead"
        lines += ["", f"def {name} : List Point :=",
                  "  "+v.balanced(names, lambda a,b:f"({a} ++ {b})"), "",
                  f"theorem {theorem} : Checked 36 {low} 66297531 {first} {len(route)-1} {name} {last} :=",
                  "  "+v.balanced(parts, lambda a,b:f"(Checked.append {a} {b})"),
                  "", "end TileOp.Enclosure", ""]
        (work/(module+".lean")).write_text("\n".join(lines))
        return len(certs)

    if len(path) != 1427 or [path[i] for i in (0,116,117,1426)] != [
        (39409466,53308589), (39409739,53308690), (39409741,53308694), (39411816,53311081)
    ]:
        raise ValueError("the four landmarks on the walk")
    return (segment("Approach", 66294129, path[:117], "runner", "common", "approach") +
            segment("Journey", 66294377, path[117:], "middle", "peak", "journey"))
