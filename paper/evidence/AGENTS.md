# Tracing a measurement

Read the caption and row in the matching edition. Record the jump limit, both radii, geometry, measurement boundary and device. Find the unique match in [rows.csv](tested-source/rows.csv) and [builds.csv](tested-source/builds.csv). A second device can share the radii. Use the group and row together.

Follow [the source checker](tested-source/README.md) from the repository root. With Python 3.10 or later, replace GROUP and ROW in the command below.

```sh
python3 -B paper/evidence/tested-source/verify.py --case GROUP/ROW
```

If the table is absent, run the same command with `--records-only` to check the evidence independently of the [additional input](../../distribution/README.md). State explicitly that the executable sources have yet to be reconstructed.

Check the source revision, executable digest, arguments, record and reported timing. Read the saved checks for this run. Name the first missing input if reconstruction fails. The source checker applies patches and checks saved files in memory. It neither builds the executable nor repeats a scan. A recorded digest alone does not show that a binary was rebuilt.

For a positive result, locate and verify the actual walk separately. For a negative, identify coverage, early-exit policy, overflow and boundary checks, and explain the role of any sample. State which checks you ran personally. Preserve the manifest and the original records.

Even a single selected case validates the wider record set. Include both measurement directories and the witness records. A missing positive witness can prevent the checker from reporting on a negative case. See [the December inventory](release/README.md) for the scope of the saved checks.
