# Course-project comparison shortlist

Updated 2026-10-19. User requirement: three papers from 2015 onward, numerical performance and resources mandatory, power optional. Course target: WOTS + SHAKE accelerator SoC, Cyclone II, Quartus, Avalon, DMA, external SRAM. Later full SLH-DSA project remains distinct.

These papers satisfy the presence of performance/resource statistics. They do **not** establish three equivalent standalone SLH-DSA-SHAKE-128f WOTS implementations. Selection below is an AI recommendation, not a user-confirmed implementation scope.

## 1. Zhang et al., 2025

**Accelerating SPHINCS+ Using RISC-V Domain-Specific Processor on Multi-Core Systems**. [Publisher DOI](https://doi.org/10.23919/ICS.2025.3579338).

Local full text: `PQC-local/references/papers/2025_Zhang_Accelerating_SPHINCS+_RISC_V_Multi_Core_Systems.pdf` relative to the outer PQC workspace.

Verified in PDF page 7 / printed page 155, Tables 3–4; tables visually inspected after rendering.

- SPHINCS+-SHAKE256-128f-simple; n=16, w=16.
- Table 3, This Work: Artix-7, 105 MHz, 10,225 LUT, 4,612 FF. Full SPHINCS+ keygen/sign/verify: 33.7 / 835.1 / 49.9 ms.
- Table 4, WOTS+: key generation 439,718 cycles; sign 203,008; verify 245,946.
- Resource count describes the paper's hardware design, **not an isolated WOTS RTL module**. Keep Table 4 operation timing and Table 3 resource boundary explicit; do not label that area WOTS-only. Section V describes hardware/software and simulation evaluation; do not call these DMA-inclusive board timings.
- Power: no verified numerical result in this audit; optional.
- Best relevance: matching SHAKE/128f family and operation-specific WOTS cycle counts. SPHINCS+ version is not automatically identical to final FIPS 205 SLH-DSA.

## 2. Kumar et al., 2020

**Post-Quantum Secure Boot**. [Original DATE proceedings PDF](https://past.date-conference.com/proceedings-archive/2020/pdf/0438.pdf).

Local full text: `PQC-local/references/papers/2020_Kumar_Post_Quantum_Secure_Boot.pdf`.

Verified Section IV, PDF pages 3–4, Table I on PDF page 4 / printed page 1585.

Platform: Xilinx KC705, xc7k325tffg900-2. XMSS-SHA2_10_256, n=32, w=16, 67 chains. WOTS public-key reconstruction from signature:

| Parallel chains | LUT | FF | Cycles |
|---|---:|---:|---:|
| 1 | 3,301 | 5,367 | 129,851 |
| 2 | 6,134 | 9,394 | 71,523 |
| 4 | 12,408 | 17,621 | 42,807 |
| 8 | 24,159 | 33,637 | 20,500 |

The authors mark these WOTS timings data-dependent. They are not worst-case constants. Full SVU/XMSS counts are separate rows and must not replace WOTS-only resources. DMA overhead is not established by these WOTS cycle counts. No quantitative power result verified.

Best relevance: explicit WOTS block resource/performance trade-offs and chain parallelism. SHA-256, n=32 and XMSS hash construction differ from our intended SHAKE, n=16 case; raw latency ratios do not establish an improvement over this design.

## 3. Mohan et al., 2020

**ASIC Accelerator in 28 nm for the Post-Quantum Digital Signature Scheme XMSS**. [Author-hosted PDF](https://caslab.io/publications/mohan2020asic.pdf).

Local full text: `PQC-local/references/papers/2020_Mohan_ASIC_Accelerator_XMSS_Leaf_FPGA_Comparison.pdf`.

Verified Section IV-B, Table III (FPGA results). Use FPGA rows, not ASIC area/power rows.

| Artix-7 configuration | LUT | FF | BRAM count | Fmax MHz | Cycles | Reported time ms |
|---|---:|---:|---:|---:|---:|---:|
| Non-pipelined leaf | 6,289 | 8,597 | 16 | 90.9 | 296,144 | 3.3 |
| Pipelined leaf | 10,351 | 14,788 | 16 | 161.3 | 302,859 | 1.9 |

Table III also reports 96 / 240 mW at the respective Fmax; treat as author-reported power, with measurement methodology requiring further qualification before an energy comparison. These are **XMSS leaf accelerators including WOTS and L-tree**, using SHA-256; they are not isolated WOTS or complete SLH-DSA results. BRAM count is retained in the paper's units, without assuming equivalence to Intel memory blocks.

Best relevance: quantified pipeline trade-off. Fewer milliseconds can result from higher frequency even when cycle count increases.

## How to use the shortlist

1. Present operation, hash, n/w/chains, FPGA, clock, resources and resource boundary beside every timing result. Record power as NR when unavailable.
2. Report our WOTS accelerator resources separately from the whole SoC. Measure both accelerator cycles and end-to-end CPU/DMA/SRAM latency.
3. Keep Intel LE, registers and embedded memory as reported by Quartus. Do not equate one LE to one Xilinx LUT, or rank cross-family area efficiency from raw counts.
4. Use Zhang for SHAKE-family operation comparison, Kumar for WOTS reconstruction/parallelism and Mohan for pipeline trade-offs. Do not compute one global speedup ranking across their different operations.
5. For convincing optimization evidence, build our own baseline and optimized configurations on the same FPGA, with identical workload, clock constraints and synthesis settings. Published cross-platform statistics then supply context. Reproducing another author's RTL on our FPGA is stronger only when source availability, licensing and parameter compatibility are verified.

The three-paper numerical comparison is feasible under the clarified requirement. A claim that our design outperforms three equivalent WOTS implementations remains unsupported.
