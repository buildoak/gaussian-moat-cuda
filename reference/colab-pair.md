# Colab measurements, 19 December 2026

The T4 took a median of 7.011 seconds per pass over 107,490 tiles. The original log reports 6.671 seconds for the CUDA kernels and 0.186 seconds for the compositor. Allocation attempts produced no measurement for either the L4 or the G4. This record describes a calibration run. The [six notebook experiments](../notebooks/) run on a CPU.

Read the [historical checkout instructions](../legacy/recovered/) before using the original scripts. From the root, inspect the full comparison with

```sh
rev=$(python3 legacy/resolve.py 267ab1f)
git show "$rev:reference/colab-pair.md"
git show "$rev:reference/colab-t4.md"
```

The kernel archive came from the earlier `5abb772` revision. The new checkout separates the [FJ64 input](../distribution/). Use the licensed inputs for the relevant revision before comparing programs.
