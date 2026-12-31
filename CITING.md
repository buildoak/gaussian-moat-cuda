# Citing the paper and the code

Which part did you use?

- **The method or its proof.** Nick Oak, *Global Connectivity in Implicit Graphs via Independent Local Computations — The Gaussian Moat Problem at Trillion-Prime Scale*, manuscript dated 31 December 2026. [PDF](paper/manuscript.pdf) · [TeX source](paper/paper-source.zip) · [Editable sources](paper/editions/) · [Lean proofs](formal/).
- **The implementation.** Nick Oak, *Gaussian Moat CUDA*. Include the revision you ran or adapted, and preferably a link to the file. The [software metadata](CITATION.cff) points to the version of the CUDA code with the lower-radius check. The table below gives the earlier versions we actually ran.
- **A measurement.** Include the row, geometry, stopping rule and source identity in addition to the paper. There may be more than one time for the very same annulus. The [historical evidence](paper/evidence/) and [December checks](paper/evidence/release/) distinguish them.

There are [copyable BibTeX entries](CITATION.bib) for the software, paper, May snapshot and March working draft. Please replace the software revision and URL if you used an earlier checkout. One can cite an earlier implementation and a later explanation in the same sentence.

Historical measurements carry the original revision IDs. Links in this edition point to the corresponding trees in the [reviewed history](legacy/recovered/). For example, the May revision `1dc2fd5` corresponds to `6c174b7`. To translate a citation from the previous manuscript, look up its address in the [paper link table](legacy/paper-citations.tsv). The original address is an identifier and may no longer resolve.

## Which version?

The [edition record](RELEASE.md) pins the integrated scientific software at `0dc75486329e3ecb0cf44fbe762d37d60c87cb06`. Historical links below refer to the original Gaussian Moat CUDA repository. For research revisions in the table, [look up the corresponding local commit](legacy/recovered/).

| Material | Revision |
|---|---|
| March prototype, with coordinate-bearing contacts | [20 March](https://github.com/buildoak/gaussian-moat-cuda/tree/1340eb07faf331efe1ed20656c205d880d56d973/tile-probe) |
| Working draft of the transfer operator, superseded | [25 March, v0.2](https://github.com/buildoak/gaussian-moat-cuda/blob/3a88e752dbdc9f0c3d41c06695bda35409029111/research/2026-03-23-gpcto-methods.pdf) |
| Aligned strips, compact reports and CUDA pipeline in the same tree | [2 May](https://github.com/buildoak/gaussian-moat-cuda/tree/0559cfb2a45f59b902b2ef09d04315e0acb172b3) |
| Code alongside the consolidated May results | [26 May](https://github.com/buildoak/gaussian-moat-cuda/tree/6c174b777d8b642745c9a7737d893031ad2b3f0c) |
| December K36 and K40 reruns, corrected diagnostic tools and dispersed samples | `9380e08b4d708d683f4cd5c57147b9548f88840f` |
| The same kernels with the four-scan K32 driver | `32a1c4f9b09a51d51e10989d65a7d2dde80d28ef` |
| Two-pass path recovery for the width probes | `29c7f31694eb5eabbf3e9141a35c395b7cb3e953` |
| K32 run with component sizes and farthest points | `b44a78984a5035bac3587dbc26d32e0bb7a47005` |
| CUDA implementation of the small-radius guard | `319801eebcd2d0011def8d2e488d8df8ab8ea8da` |
| Independent CPU checkers, including the correction for $1+i$ and exact intervals for nonsquare K | `4068528df845ec52a3b67d2f33bf6d2bbfe674e1` |
| Extension of the component counts to K = 34 and revised sample coverage checks | `fffa7205e772e96de3b5de747430bbe6aed4629a` |
| Four K = 34 reports for direct comparison on the CPU and GPU | `204757e7f75a48ca180d95d3f253d56de4a89dd9` |

A repository snapshot that *contains* an experiment record does not necessarily identify the source used to *produce* it. Some of the May profiles did not record a build revision. We keep those identities unknown. See [how the code and paper developed](reference/tileop-history.md).

## If you used the GPU sieve

For the implementation in the May snapshot, the four useful places are the [residue code](https://github.com/buildoak/gaussian-moat-cuda/blob/6c174b777d8b642745c9a7737d893031ad2b3f0c/tiles-maxxing/cuda-campaign-v2-sqrt-36/src/kernel_sieve.cu#L17-L62), [cutoff and counts](https://github.com/buildoak/gaussian-moat-cuda/blob/6c174b777d8b642745c9a7737d893031ad2b3f0c/tiles-maxxing/cuda-campaign-v2-sqrt-36/include/cuda_campaign/constants.cuh#L24-L26), [GPU primality test](https://github.com/buildoak/gaussian-moat-cuda/blob/6c174b777d8b642745c9a7737d893031ad2b3f0c/tiles-maxxing/cuda-campaign-v2-sqrt-36/include/cuda_campaign/gpu_math.cuh#L167-L213) and [separate witness table instructions](distribution/).

For example, if this describes what you did, a useful methods sentence is

> We adapted the GPU sieve in Oak's *Gaussian Moat CUDA* (revision `1dc2fd5`), using the split and inert residue cases and the cutoff of 10,000. For the final primality test we used the hashed witness scheme of Forišek and Jančina.

Please credit [Forišek and Jančina](https://ceur-ws.org/Vol-1326/020-Forisek.pdf#page=7) for the method and [Eppie/euler](https://github.com/Eppie/euler/blob/d45112ecb86e4cca7946d3062c4d30a129947168/bench/FJ64_262K.cc) for the table implementation used here. The source header records that lineage. The specific contribution here is how I put prime generation and connectivity together for the Gaussian moat computation.
