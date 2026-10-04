# AXIOS — WOTS+ SoC comparison evidence

[Author manuscript](https://tanvirarafin.github.io/assets/pdf/pact_2025.pdf) · [Conference program](https://pact2025.github.io/program) · [Implementation](https://github.com/SPIRE-GMU/AXIOS)

Wu and Arafin, PACT 2025, DOI 10.1109/PACT65351.2025.00033. The author PDF retains unfilled ACM template metadata claiming 2018; use the actual PACT publication identity, not that template text. It is an author manuscript, not the final publisher PDF.

Architecture: ARM host plus programmable logic and AI Engines on Versal VCK190. Evaluates XMSS key generation with n=32, h=10, w=16. No FORS implementation is established.

| Scope | Resources / timing | Evidence |
|---|---|---|
| WOTS+ | 3028 LUT, 3591 FF, 1536 slices, **60 AIE tiles** | Table 6, visually checked |
| WOTS+ public-key generation | 921902 AIE cycles, 1250 MHz, 737.5 microseconds | Table 3 |
| XMSS configuration | 15738 LUT, 21638 FF, 4820 slices, **395 AIE tiles** | Table 6, visually checked |
| XMSS key generation | approximately 0.13 s | Tables 3/5 |

BRAM and DSP counts are not given in these tables. PL LUT/FF numbers cover infrastructure while computation runs in hardened AIE tiles: never present them as the entire computing cost. AIE clock is not FPGA fabric Fmax. Do not compare XMSS WOTS+ n=32 latency directly against SLH-DSA n=16 without explaining the workload difference. Sign/Verify are not demonstrated by the evaluated KeyGen datapath.

Source documentation includes build instructions and host/data-mover/graph code. This is useful implementation evidence, not a complete author-issued Artix-7 multi-lane DMA/DRAM specification. No reimplementation or synthesis was performed.
