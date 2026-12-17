# Citing the paper and the code

Which part did you use?

- **The method or its proof.** Nick Oak, *Independent Tile Operators for Gaussian Moat Computation*, manuscript dated 17 December 2026. [Paper and source](paper/main-appendix/) · [Lean proofs](formal/).
- **The implementation.** Nick Oak, *Gaussian Moat CUDA*. Include the revision you ran or adapted, and preferably a link to the file. The [software metadata](CITATION.cff) identifies the last code revision in the December experiments.
- **A measurement.** Include the row, geometry, stopping rule and source identity in addition to the paper. There may be more than one time for the very same annulus. The [historical evidence](paper/evidence/) and [December checks](paper/evidence/release/) distinguish them.

There are [copyable BibTeX entries](CITATION.bib) for the software, paper, May snapshot and March working draft. Please replace the software revision and URL if you used an earlier checkout. One can cite an earlier implementation and a later explanation in the same sentence.

## Which version?

| Material | Revision |
|---|---|
| March prototype, with coordinate-bearing contacts | [20 March](https://github.com/buildoak/gaussian-moat-cuda/tree/64efd42a789af4e5eaef36b77dbb9a4c9960ad25/tile-probe) |
| Working draft of the transfer operator, superseded | [25 March, v0.2](https://github.com/buildoak/gaussian-moat-cuda/blob/a53ee9f17edcab31fc11314cf2b3bc2756651d42/research/2026-03-23-gpcto-methods.pdf) |
| Aligned strips, compact reports and CUDA pipeline in the same tree | [2 May](https://github.com/buildoak/gaussian-moat-cuda/tree/8c91a869d228c85ed684cfcba0076cf1627aff17) |
| Code alongside the consolidated May results | [26 May](https://github.com/buildoak/gaussian-moat-cuda/tree/1dc2fd5fd0d8296861ebd0d9a2162bff3198b1cc) |
| December K36 and K40 reruns, corrected diagnostic tools and dispersed samples | `9380e08b4d708d683f4cd5c57147b9548f88840f` |
| The same kernels with the four-scan K32 driver | `32a1c4f9b09a51d51e10989d65a7d2dde80d28ef` |

A repository snapshot that *contains* an experiment record does not necessarily identify the source used to *produce* it. Some of the May profiles did not record a build revision. We keep those identities unknown. See [how the code and paper developed](reference/tileop-history.md).

## If you used the GPU sieve

For the implementation in the May snapshot, the four useful places are the [residue code](https://github.com/buildoak/gaussian-moat-cuda/blob/1dc2fd5fd0d8296861ebd0d9a2162bff3198b1cc/tiles-maxxing/cuda-campaign-v2-sqrt-36/src/kernel_sieve.cu#L17-L62), [cutoff and counts](https://github.com/buildoak/gaussian-moat-cuda/blob/1dc2fd5fd0d8296861ebd0d9a2162bff3198b1cc/tiles-maxxing/cuda-campaign-v2-sqrt-36/include/cuda_campaign/constants.cuh#L24-L26), [GPU primality test](https://github.com/buildoak/gaussian-moat-cuda/blob/1dc2fd5fd0d8296861ebd0d9a2162bff3198b1cc/tiles-maxxing/cuda-campaign-v2-sqrt-36/include/cuda_campaign/gpu_math.cuh#L167-L213) and [witness table](https://github.com/buildoak/gaussian-moat-cuda/blob/1dc2fd5fd0d8296861ebd0d9a2162bff3198b1cc/tiles-maxxing/cuda-campaign-v2-sqrt-36/include/cuda_campaign/fj64_table.cuh#L1-L4).

For example, if this describes what you did, a useful methods sentence is

> We adapted the GPU sieve in Oak's *Gaussian Moat CUDA* (revision `1dc2fd5`), using the split and inert residue cases and the cutoff of 10,000. For the final primality test we used the hashed witness scheme of Forišek and Jančina.

Please credit [Forišek and Jančina](https://ceur-ws.org/Vol-1326/020-Forisek.pdf#page=7) for the method and [Eppie/euler](https://github.com/Eppie/euler/blob/d45112ecb86e4cca7946d3062c4d30a129947168/bench/FJ64_262K.cc) for the table implementation used here. The source header records that lineage. The specific contribution here is how I put prime generation and connectivity together for the Gaussian moat computation.
