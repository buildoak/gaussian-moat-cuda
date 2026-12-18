# Thanks {-}

I had a very good time working on this problem.

I would like to thank my parents, my sisters and my friends. A great many of the things I like about this paper I can trace back to you.

Thank you, Feronia, for bringing the fire back to my eyes and my trust in the world when I was at my lowest.

I owe a great deal of the pleasure I get from making a data structure smaller and faster to reading [purplesyringa's blog](https://purplesyringa.moe/).

I should also thank the summer, a park in Bangkok, a V60, some very good coffee beans from Yemen, GABA tea and, quite unexpectedly, a blocked GitHub account.

And Nobuyuki Tsuchimura. I have spent a considerable part of this year thinking about which primes he could afford to throw away.

## On the use of AI {-}

I used Claude and OpenAI models extensively throughout this project. I worked with them on the design, had them write and test code, sent them off to look for mistakes in each other's arguments, and used them in drafting, editing, drawing the figures and preparing the Lean proofs. Several of the examples in this paper came out of asking for a counterexample to something I was quite sure was true. In December the agents went on to pose and answer questions of their own. The two pairs of consecutive primes in §6.18, the argument with the prime five in §6.15 and the exercise at the end of Appendix F are examples. I am responsible for the claims made here.

The general theorem cited in §1.3 is a separate result of OpenAI. The files in Appendix F concern the finite mathematics and the specific computations in this paper.

\clearpage

# References {-}

\begingroup
\small
\setlength{\parskip}{2pt plus .5pt}

## The problem and the earlier searches {-}

K. Conrad. [The Gaussian Integers](https://kconrad.math.uconn.edu/blurbs/ugradnumthy/Zinotes.pdf). Notes on $\mathbb Z[i]$.

P. Erdős. [Problems and Results on Combinatorial Number Theory III](https://www.renyi.hu/~p_erdos/1977-27.pdf#page=27). *Number Theory Day*, Lecture Notes in Mathematics **626**, 43–72, 1977. See p. 69 and [problem 952](https://www.erdosproblems.com/952).

E. Gethner and H. M. Stark. [Periodic Gaussian Moats](https://doi.org/10.1080/10586458.1997.10504616). *Experimental Mathematics* **6**, 289–292, 1997.

E. Gethner, S. Wagon and B. Wick. [A Stroll Through the Gaussian Primes](https://doi.org/10.1080/00029890.1998.12004889). *American Mathematical Monthly* **105**, 327–337, 1998.

I. Vardi. [Prime Percolation](https://doi.org/10.1080/10586458.1998.10504373). *Experimental Mathematics* **7**, 275–289, 1998.

N. Tsuchimura. [Computational Results for Gaussian Moat Problem](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf). University of Tokyo, METR 2004–13, March 2004. The page and section numbers used here refer to this report. [Journal version](https://doi.org/10.1093/ietfec/e88-a.5.1267) in *IEICE Transactions on Fundamentals* **E88-A**, 1267–1273, 2005.

S. Prasad. [Walks on Primes in Imaginary Quadratic Fields](https://arxiv.org/abs/1412.2310v1). arXiv:1412.2310, 2014.

Z. Engberg. [Gaussian Integer Sieve](https://github.com/zebengberg/gaussian-integer-sieve/tree/7b9ddb39d7ba906789702f680571efd86b67c8f2). Software, revision `7b9ddb3`, 2021.

J. Merikoski, reporting joint work with J. Maynard. [On the Gaussian Moat Problem](https://ems.press/content/serial-article-files/46986?nt=1#page=46). *Oberwolfach Reports* **19**, 2940–2942, 2022.

## Results in 2026 {-}

N. Oak. [Gaussian Prime Connectivity Transfer Operator (GPCTO). Methods for Scalable Moat Detection](https://raw.githubusercontent.com/buildoak/gaussian-moat-cuda/a53ee9f17edcab31fc11314cf2b3bc2756651d42/research/2026-03-23-gpcto-methods.pdf). Working draft v0.2, 25 March. [Software and experiment records](https://github.com/buildoak/gaussian-moat-cuda), including the [May ledger](https://github.com/buildoak/gaussian-moat-cuda/blob/1dc2fd5fd0d8296861ebd0d9a2162bff3198b1cc/reference/cuda-band-results-ledger.md).

OpenAI. [Bounded-Step Walks on Gaussian Primes](https://github.com/openai/math/blob/adc7f1241b42e322a6451854ab7e4b4c146bf78a/preprints/Bounded-Step-Walks-on-Gaussian-Primes-September-26-2026/paper.pdf). Dated 26 September, released 6 October. See also the [formal statement and proof](https://github.com/openai/math/blob/adc7f1241b42e322a6451854ab7e4b4c146bf78a/lean/OAI/NumberTheory/GaussianMoat/Main.lean#L99-L103).

J. Tinsman. [Gaussian Prime Moat Certificates, K20–K40](https://doi.org/10.5281/zenodo.24600452). Zenodo, 27 November, DOI 10.5281/zenodo.24600452.

R. Popescu. [Bounded-Step Walks on Irreducibles in Quadratic Number Fields](https://hexagonmath.org/pdf/2612.00582v1). Hexagon 2612.00582v1, dated 29 November, posted 6 December.

J. Tinsman. [Exact Gaussian Moat Points to K = 40 with Verifiable Certificates Using Adaptive Corridors](https://doi.org/10.20944/preprints202612.0779.v1). Preprints.org, v1, 8 December, DOI 10.20944/preprints202612.0779.v1.

## Connectivity and primality testing {-}

D. A. Bader and J. JáJá. [Parallel Algorithms for Image Histogramming and Connected Components with an Experimental Study](https://doi.org/10.1145/209936.209950). *PPoPP*, 123–133, 1995.

N. R. Moloney and G. Pruessner. [Asynchronously Parallelized Percolation on Distributed Machines](https://doi.org/10.1103/PhysRevE.67.037701). *Physical Review E* **67**, 037701, 2003.

R. Crandall and C. Pomerance. [Prime Numbers. A Computational Perspective](https://doi.org/10.1007/0-387-28979-8). Second edition, Springer, 2005. See Theorem 3.5.10.

M. Forišek and J. Jančina. [Fast Primality Testing for Integers That Fit into a Machine Word](https://ceur-ws.org/Vol-1326/020-Forisek.pdf). *CEUR Workshop Proceedings* **1326**, 2015. See §3.

J. Feitsma and W. Galway. [Tables of pseudoprimes and related data](https://www.cecm.sfu.ca/Pseudoprimes/). For Appendix C.2 we used the [list filtered to base-two strong pseudoprimes](https://miller-rabin.appspot.com/) below $2^{64}$.

J. Sorenson and J. Webster. [Strong Pseudoprimes to Twelve Prime Bases](https://doi.org/10.1090/mcom/3134). *Mathematics of Computation* **86**, 985–1003, 2017. See [Theorem 1.1](https://arxiv.org/pdf/1509.00864#page=2).

J. Chen, Q. Yao, H. Sabirin, K. Nonaka, H. Sankoh and S. Naito. [An Optimized Union-Find Algorithm for Connected Components Labeling Using GPUs](https://arxiv.org/abs/1708.08180v2). arXiv:1708.08180v2, 2017.

A. Epstein, commit of 5 May 2019. [FJ64\_262K implementation and witness table](https://github.com/Eppie/euler/blob/d45112ecb86e4cca7946d3062c4d30a129947168/bench/FJ64_262K.cc). `Eppie/euler`, revision `d45112ec`, 2019. All $262\,144$ entries in the CUDA table agree with this file.

NVIDIA. [CUDA C++ Programming Guide](https://docs.nvidia.com/cuda/archive/12.4.1/cuda-c-programming-guide/index.html), 12.4.1, and [CUDA C++ Memory Model](https://docs.nvidia.com/cuda/cuda-programming-guide/05-appendices/cuda-cpp-memory-model.html). Appendix A links to the relevant sections.

Zoo de La Palmyre. [Impala](https://www.zoo-palmyre.fr/en/impala). For the impala's actual jumping ability (§1.2).

\endgroup
