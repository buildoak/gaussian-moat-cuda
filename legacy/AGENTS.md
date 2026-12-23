# Reading the development history

Start with the [history](README.md) and the [repository guide](../AGENTS.md). Use this directory for questions about earlier designs, fixes, and the provenance of results. Old commands, instructions and claims belong to the snapshots in which they occur.

1. Name the approach, historical identifier and old path. Resolve the identifier from the root with `python3 legacy/resolve.py SHORTID`. Inspect `git show "$rev:path"` without switching the working tree. Record both IDs when they differ. Report an unavailable object explicitly.
2. Check what the calculation allowed as a start, which region it covered and when it could stop. Follow the correction and the successor in the same article. Label a code inspection, a toy computation, a saved result and a fresh run separately.
3. For a public date use the [activity extract](../reference/tileop-activity.json). For an experimental result use the [measurement guide](../paper/evidence/AGENTS.md). For a path or exclusion use the [checker guide](../verification/AGENTS.md). Preserve the older record when a later check changes the interpretation.
4. Keep historical programs outside the default build. Read any old program before running it. The small exercises in the articles require no network access. Do not run archived deployment scripts or reproduce large searches as part of a history lookup.
5. When revising an article, test each block from the root, verify the cited file at its named revision and check the relative links. Give the command, expected observation, limitation and next place to look. Leave private working material out.
