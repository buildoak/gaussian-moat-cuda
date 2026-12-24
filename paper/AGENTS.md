# Working on the manuscript

Start with [the edition record](../RELEASE.md), [assembly rules](editions/README.md) and [evidence guide](evidence/AGENTS.md). Source paths are relative to the repository root.

1. Identify the numbered claim, its hypotheses and the evidence that supports it. For a change in geometry, check the definitions in §1, construction in §3, proof in §4 and corresponding examples, diagrams and tests. A recorded detector verdict, a sampled audit and a verified walk answer different questions.
2. Edit the numbered Markdown and the figure sources. The build generates page references. Protect the wording of unrelated passages. When moving a heading, check links into the section and links returning from its appendices.
3. Run `bash paper/editions/build.sh --xelatex` then `bash paper/editions/build.sh --check` with the listed local dependencies. Allow a few minutes. Keep the printed PDF and source archive from the same build. Compare text, page breaks, diagrams, spacing, captions, links, bibliography and page count with the previous PDF. Explain any change outside the target pages.
4. Check a clean build before replacing the reading copy. Treat a broken cross-reference, a missing image, stale result or mismatched pinned edition as a failure. Update the release hashes after review.

Raw conversations, machine credentials and temporary outputs do not belong in a manuscript source bundle.
