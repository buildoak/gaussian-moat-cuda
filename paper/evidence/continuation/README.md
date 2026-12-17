# Two tests of what survives a radial cut

Suppose I stop a run, write everything I think I need to disk, and come back tomorrow. How do I know I have kept the right information? Even an answer of “yes, the two runs crossed” would leave me uneasy. A lost connection could first matter one band later.

On 9 June 2026 we took the K36 band from radius 60,000,000 to 60,008,192. We processed it in one piece and then as two bands of width 4,096. Both computations found a crossing. More importantly, the final handoffs had the same canonical SHA-256 digest. The two additional measurements used only the split computation. Their comparator was disabled, so the recorded false values in equality fields tell us nothing about agreement.

On 12 June the question concerned the origin. At the end of K26 continuation chunk 45, radius 385,024, the source was still live. The target had yet to enter the search. The harness projected 38,101 seconds against an allowance of 14,000 and rejected the run on time. The chunk finished. The origin search did not.

[Selected fields from the six saved records](diagnostics.json) preserve the distinction. These are historical diagnostics. They give neither a general theorem about handoffs nor a certified endpoint. Each digest labelled `sha256_original` identifies the complete source file before extraction. The digest fields inside a result concern the handoffs themselves.
