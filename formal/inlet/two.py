"""Try just the first two jumps of the proof of §6.19."""

from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess

from replay import FORMAL, common_parts, input_route, v


def main():
    progress = input_route().points[:3]
    v.require(progress[2] == (39436269, 53289080), "different second jump")
    route = v.Route(36, 66_294_372, 66_294_390, progress)
    print("Three primes on the big walk", *progress, sep="\n", flush=True)
    subprocess.run(["lake", "build", "TileOp.Walk"], cwd=FORMAL, check=True)
    certs = v.lucas(route.values)
    with TemporaryDirectory() as tmp:
        work = Path(tmp)
        for key, text in v.sources(route, certs, jumps=1):
            modules = common_parts(text, 8) if key == "Shared" else [(key, text)]
            for name, data in modules:
                (work / f"{name}.lean").write_text(data, encoding="utf-8")
                v.run_lean(work, name)
        print("Coordinates read back", v.read_back(work, route))
    print("Checked the two jumps. For the remaining 860,101 run replay.py.")


if __name__ == "__main__":
    main()
