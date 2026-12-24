# Looking up an old revision

Historical identifiers in the paper, measurements and chronology name the original objects. Paper I has one active line on main. The [branch guide](../branches.md) records the earlier public branches and the local experiments. In a full checkout, use the [crosswalk](../revisions.tsv) to read the corresponding tree without changing your working files.

```sh
python3 -B legacy/resolve.py --check
rev=$(python3 legacy/resolve.py b233775)
git show "$rev:INVENTORY.md"
```

The [branch index](../branches.tsv) records the 16 old local heads. The [revision map](../revisions.tsv) includes earlier identifiers, so several rows can resolve to the same object. An ID in a measurement remains the original experimental ID. The [source checker](../../paper/evidence/tested-source/) reconstructs the measured files. Git alone does not identify the binary that ran.

## What changed in this edition

We preserved the original repositories separately. In the reviewed copies we replaced private author addresses with a project no-reply address, generalised machine paths and removed account and session identifiers where found. We withheld generated build products, a hosted-site configuration, a third-party paper and the large upstream witness arrays. Use the [separate input](../../distribution/) for current builds. Earlier snapshots can require their original dependencies or paths. A changed ancestor changes the identifier of its descendants. The earlier May history cleanup also left a number of aliases.

These changes apply to the reviewed copies. A full clone can also contain the original public commits with their earlier metadata and files.

The [first public Rust release](../rust.md) has two snapshots. The earlier one used Git links to three subprojects. The replacement included their files. The small test correction follows at `fcc57fd`. An unfinished dispatcher experiment is preserved in the history as an experiment. Inspect the change with `git show -m "$(python3 legacy/resolve.py 3883f6c)"`. The independent explainer is available at `d36878b`, under `dist/`. Its text reflects the research at the time.

The May cleanup had dropped a large machine snapshot at `39c233b`. Its mapped revision preserves only the two [sweep](run_sweep.py) [drivers](run_sweep_current.py) on the preceding tree. The machine image, profiling output and raw logs stay outside this edition. The [rectangular calibration](calibration.md) is another recovered historical note. Treat old verdicts as records of the tests then in use.

[Back to the history](../README.md)
