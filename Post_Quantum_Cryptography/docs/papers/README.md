> Evidence update: see [WOTS audit](WOTS/EVIDENCE_AUDIT.md) and [FORS audit](FORS/EVIDENCE_AUDIT.md). Older summaries below are reading suggestions, not verified comparison eligibility. Yildirim does not establish a SPHINCS+ FPGA accelerator baseline; SHARMONY is a hash reference; Trident does not establish FORS acceleration.

# SPHINCS+ / SLH-DSA FPGA & SoC Hardware Acceleration Literature

This directory contains research papers and preprints on hash-based signatures,
hardware accelerators and SoC integration. An IACR ePrint or arXiv listing alone
does not establish peer review. Check the paper's publication record and actual
PDF before citing its architecture, standard compliance or PPA results.

For the current WOTS project, start with the selective
[WOTS reading guide](../../../WOTS_Engine/learning/PAPER_READING_GUIDE.md).
For FORS, use the [selective FORS guide](../../../WOTS_Engine/learning/FORS_PAPER_READING_GUIDE.md).

---

## Papers Index

| # | File | Year | Title | Venue | Key Architectural Focus |
|---|------|------|-------|-------|-------------------------|
| 1 | [`2026_Bao_Trident_FPGA_XMSS_Tree_SLH_DSA.pdf`](./2026_Bao_Trident_FPGA_XMSS_Tree_SLH_DSA.pdf) | 2026 | **Trident: Efficient FPGA Acceleration of XMSS Tree in Post-Quantum Signature Scheme SLH-DSA** | IACR ePrint 2026/837 | Triangle hash unit (3 parallel hashes), WOTS+ chain acceleration, memory caching on UltraScale+ |
| 2 | [`2025_Deshpande_SPHINCSLET_Area_Efficient_Accelerator_SPHINCS+.pdf`](./2025_Deshpande_SPHINCSLET_Area_Efficient_Accelerator_SPHINCS+.pdf) | 2025 | **SPHINCSLET: An Area-Efficient Accelerator for the Full SPHINCS+ Digital Signature Algorithm** | IACR ePrint 2025/621 | First fully standard-compliant area-efficient accelerator on FPGA, covers full algorithm |
| 3 | [`2026_Zhang_Unified_HW_Arch_Stateful_Stateless_Hash_Signatures.pdf`](./2026_Zhang_Unified_HW_Arch_Stateful_Stateless_Hash_Signatures.pdf) | 2026 | **A Unified Hardware Architecture for Stateful and Stateless Hash-Based Key/Signature Generations** | IACR ePrint 2026/194 | Unified stateful (LMS/XMSS) & stateless (SPHINCS+) accelerator; 11 abstracted micro-tasks |
| 4 | [`2024_Saarinen_Accelerating_SLH_DSA_Single_Hash_Unit.pdf`](./2024_Saarinen_Accelerating_SLH_DSA_Single_Hash_Unit.pdf) | 2024 | **Accelerating SLH-DSA by Two Orders of Magnitude with a Single Hash Unit** | IACR ePrint 2024/367 | SoC Hub (Tampere Univ); SLotH accelerator coupled with RISC-V control core (Root-of-Trust) |
| 5 | [`2020_Amiet_FPGA_Based_SPHINCS+_Mind_The_Glitch.pdf`](./2020_Amiet_FPGA_Based_SPHINCS+_Mind_The_Glitch.pdf) | 2020 | **FPGA-based SPHINCS+ Implementations: Mind the Glitch** | IEEE DSD 2020 | 100x speedup over SW on Artix-7; fault injection & glitch vulnerability analysis |
| 6 | [`2026_Yildirim_NIST_PQC_Standards_FPGA_SoC_Acceleration.pdf`](./2026_Yildirim_NIST_PQC_Standards_FPGA_SoC_Acceleration.pdf) | 2026 | **Comparative Performance Analysis of NIST PQC Standards: From STM32 Software Limitations to FPGA-SoC Acceleration** | arXiv:2606.15744 | Hardware/Software co-design on Xilinx Zynq-7000 FPGA-SoC; benchmarking Cortex-M4 vs FPGA |
| 7 | [`2025_Dolmeta_HORCRUX_PQC_RISCV_eXtension_Architecture.pdf`](./2025_Dolmeta_HORCRUX_PQC_RISCV_eXtension_Architecture.pdf) | 2025 | **HORCRUX: A Lightweight PQC-RISC-V eXtension Architecture** | IACR ePrint 2025/1934 | Tightly coupled RISC-V Instruction-Set Extension (ISE) for PQC including SLH-DSA |
| 8 | [`2026_Anwar_SHARMONY_Composing_SHA2_SHA3_Crypto_Agile_PQC.pdf`](./2026_Anwar_SHARMONY_Composing_SHA2_SHA3_Crypto_Agile_PQC.pdf) | 2026 | **SHARMONY: Composing SHA-2 and SHA-3 Hardware for Crypto-Agile PQC** | IACR ePrint 2026/1572 | Unified cryptographic hash core sharing SHA-2 and SHA-3 hardware for agile PQC |
| 9 | [`2025_Jayalaxmi_Benchmarking_SLH_DSA_Hardware_Analysis.pdf`](./2025_Jayalaxmi_Benchmarking_SLH_DSA_Hardware_Analysis.pdf) | 2025 | **Benchmarking SLH-DSA: A Comparative Hardware Analysis Against Classical Digital Signatures for Post-Quantum Security** | IACR ePrint 2025/2273 | Hardware benchmarking of SLH-DSA on Artix-7/Kintex-7 vs classical algorithms (RSA, ECC) |
| 10 | [`2018_Wang_XMSS_Hardware_Accelerators_for_RISCV.pdf`](./2018_Wang_XMSS_Hardware_Accelerators_for_RISCV.pdf) | 2018 | **XMSS and Embedded Systems - XMSS Hardware Accelerators for RISC-V** | IACR ePrint 2018/1225 | Foundational RISC-V SoC co-design for hash-based trees via memory-mapped AXI bus |
| 11 | [`2021_Thoma_Configurable_Hardware_Implementation_XMSS.pdf`](./2021_Thoma_Configurable_Hardware_Implementation_XMSS.pdf) | 2021 | **A Configurable Hardware Implementation of XMSS** | IACR ePrint 2021/352 | Configurable tree-hash and WOTS hardware engine on Xilinx FPGAs |
| 12 | [`2025_Karl_Performance_Communication_Cost_Hash_Accelerators_PQC.pdf`](./2025_Karl_Performance_Communication_Cost_Hash_Accelerators_PQC.pdf) | 2025 | **Performance and Communication Cost of Hardware Accelerators for Hashing in Post-Quantum Cryptography** | ACM TECS 24(5), article 66; DOI 10.1145/3676965 | CPU coupling, FIFO sizing and communication/compute tradeoffs; a hash-accelerator study, not a WOTS-specific DMA design |
| 13 | [`2024_Thoma_Agile_Acceleration_Stateful_Hash_Signatures.pdf`](./2024_Thoma_Agile_Acceleration_Stateful_Hash_Signatures.pdf) | 2024 | **Agile Acceleration of Stateful Hash-based Signatures in Hardware** | ACM TECS 23(2), article 29; DOI 10.1145/3567426 | Parallel OTS chains, dynamically assigned hash cores, hash-bus control, Artix-7 area/time exploration; XMSS/LMS encoding differs from SLH-DSA |


| 14 | [`2024_Wagner_Stateful_or_Stateless_Secure_Boot_Hash_Signatures.pdf`](./2024_Wagner_Stateful_or_Stateless_Secure_Boot_Hash_Signatures.pdf) | 2024 | **Extended version—to be, or not to be stateful: post-quantum secure boot using hash-based signatures** | Journal of Cryptographic Engineering; DOI 10.1007/s13389-024-00362-4 | SHA-256/OpenTitan Merkle root reconstruction for SPHINCS+ FORS/MSS verification |
| 15 | [`2025_Zhou_HERO_Sign_FORS_Tree_Fusion_GPU_Preprint.pdf`](./2025_Zhou_HERO_Sign_FORS_Tree_Fusion_GPU_Preprint.pdf) | 2025 preprint | **HERO-Sign: Hierarchical Tuning and Efficient Compiler-Time GPU Optimizations for SPHINCS+ Signature Generation** | arXiv:2512.23969v1; reports HPCA 2026 acceptance | FORS tree fusion and resource-aware parallelism on GPU; not FPGA RTL |

---

## Detailed Architectural Summaries

### 1. Bao et al. (2026) — Trident
- **Title:** *Trident: Efficient FPGA Acceleration of XMSS Tree in Post-Quantum Signature Scheme SLH-DSA*
- **Authors:** Tianyou Bao, Joshua Ennis, Kirill Morozov, Jiafeng Xie (Villanova Univ. & Univ. of North Texas)
- **Contribution:** Identifies WOTS+ and XMSS tree construction as the primary bottleneck in SLH-DSA. Proposes a triangle hash unit architecture allowing parallel execution of up to 3 hash computations simultaneously. Implements on Xilinx UltraScale+ with up to 8.6× speedup in signing and 34.6× area-delay product (ADP) improvement for SLH-DSA-128s.

### 2. Deshpande et al. (2025) — SPHINCSLET
- **Title:** *SPHINCSLET: An Area-Efficient Accelerator for the Full SPHINCS+ Digital Signature Algorithm*
- **Authors:** Sanjay Deshpande, Yongseok Lee, Cansu Karakuzu, Jakub Szefer, Yunheung Paek (Yale Univ., Seoul National Univ., Hasso Plattner Inst.)
- **Contribution:** The first fully standard-compliant area-efficient FPGA accelerator for the entire SPHINCS+ / SLH-DSA scheme. Balances area and latency by utilizing shared Keccak/SHA engines and pipelined tree traversal, providing concrete RTL metrics on Artix-7 and UltraScale+.

### 3. Zhang et al. (2026) — Unified Stateful & Stateless Architecture
- **Title:** *A Unified Hardware Architecture for Stateful and Stateless Hash-Based Key/Signature Generations*
- **Authors:** Yechu Zhang, Yuxuan Chu, Yaodong Wei, Yueqin Dai, Qiu Shen, Jing Tian (Nanjing Univ.)
- **Contribution:** Unifies LMS, XMSS, and SPHINCS+ into a single configurable RTL engine. Decomposes algorithmic execution into 11 parameterized micro-tasks managed by a centralized control module, avoiding FSM state explosion while maximizing hardware reuse.

### 4. Saarinen (2024) — SLotH Accelerator
- **Title:** *Accelerating SLH-DSA by Two Orders of Magnitude with a Single Hash Unit*
- **Authors:** Markku-Juhani O. Saarinen (SoC Hub Research Centre, Tampere Univ.)
- **Contribution:** Proposes "SLotH", an accelerator core coupled to a RISC-V root-of-trust microcontroller. Tailors hash padding and serialization logic specifically for SLH-DSA's ADRS and chain formats. Demonstrates 100×+ performance increase over software while retaining a minimal area budget.

### 5. Amiet et al. (2020) — SPHINCS+ FPGA & Glitch Resistance
- **Title:** *FPGA-based SPHINCS+ Implementations: Mind the Glitch*
- **Authors:** Dorian Amiet, Lukas Leuenberger, Andreas Curiger, Paul Zbinden (HSR Rapperswil & Securosys)
- **Contribution:** One of the earliest complete hardware implementations of SPHINCS+ on Artix-7, reaching 100× acceleration over C reference code. Crucially examines physical security, demonstrating how clock glitching can compromise private keys and proposing hardware redundancy defenses.

### 6. Yildirim & Tokluoglu (2026) — STM32 Limitations to FPGA-SoC
- **Title:** *Comparative Performance Analysis of NIST PQC Standards: From STM32 Software Limitations to FPGA-SoC Acceleration*
- **Authors:** Mustafa Akif Yildirim, Osman Tokluoglu (Ankara Yildirim Beyazit Univ.)
- **Contribution:** Benchmarks Cortex-M4 software execution against a Xilinx Zynq-7000 FPGA-SoC coprocessor system. Highlights the extreme latency penalty of pure-software SPHINCS+ on microcontrollers and demonstrates the architectural necessity of FPGA hardware offloading via AXI interfaces.

### 7. Dolmeta et al. (2025) — HORCRUX
- **Title:** *HORCRUX: A Lightweight PQC-RISC-V eXtension Architecture*
- **Authors:** Alessandra Dolmeta, Valeria Piscopo, Guido Masera, Maurizio Martina, Michael Hutter (Politecnico di Torino, Univ. Bundeswehr Munich, PQShield)
- **Contribution:** Defines custom RISC-V instruction-set extensions (ISE) to accelerate PQC operations (including Keccak, SHA-2, and SLH-DSA operations) within an open-source RISC-V SoC pipeline.

### 8. Anwar et al. (2026) — SHARMONY
- **Title:** *SHARMONY: Composing SHA-2 and SHA-3 Hardware for Crypto-Agile PQC*
- **Authors:** Liga Anwar, Carlos Andres Lara-Nino, Jong-Yeon Park, Michael Hutter (Univ. Bundeswehr Munich, PQShield)
- **Contribution:** Directly addresses the cryptographic agility requirement of NIST PQC (where algorithms use either SHA-2 or SHAKE/Keccak). Synthesizes a unified, resource-shared hash core optimized for high frequency and minimal area.

### 9. Jayalaxmi et al. (2025) — Benchmarking SLH-DSA Hardware
- **Title:** *Benchmarking SLH-DSA: A Comparative Hardware Analysis Against Classical Digital Signatures for Post-Quantum Security*
- **Authors:** Jayalaxmi H et al. (Acharya Inst. of Technology)
- **Contribution:** Implements SLH-DSA on Xilinx Artix-7 / Kintex-7 and provides comparative hardware figures (LUTs, FFs, BRAMs, cycle count, power) against RSA-2048/4096 and ECDSA P-256.

### 10. Wang et al. (2018) — XMSS Accelerators for RISC-V
- **Title:** *XMSS and Embedded Systems - XMSS Hardware Accelerators for RISC-V*
- **Authors:** Wen Wang, Bernhard Jungk, Julian Wälde, Shuwen Deng, Naina Gupta, Jakub Szefer, Ruben Niederhagen (Yale Univ., TU Darmstadt, Fraunhofer SIT)
- **Contribution:** Foundational architecture for connecting hash-based signature accelerators to a RISC-V processor via memory-mapped AXI buses, optimizing memory transfers and hardware scheduling.

### 11. Thoma & Güneysu (2021) — Configurable XMSS Hardware
- **Title:** *A Configurable Hardware Implementation of XMSS*
- **Authors:** Jan Philipp Thoma, Tim Güneysu (Ruhr Univ. Bochum & DFKI)
- **Contribution:** Proposes parameterized RTL blocks for WOTS chain computation, ADRS tracking, and Merkle tree reduction, offering practical design patterns directly transferable to SLH-DSA sub-modules.

### 12. Karl, Schupp & Sigl (2025) — Hash accelerator communication cost

- **Downloaded:** 1 October 2026; 31-page PDF checked with `pdfinfo` and text extraction.
- **Publisher:** [ACM DOI](https://doi.org/10.1145/3676965).
- **Download source:** [Fraunhofer institutional repository](https://publica-rest.fraunhofer.de/server/api/core/bitstreams/62370613-ab72-412b-bdd1-e72fa635143a/content).
- **Read first:** Sections 3.2–3.5, PDF pages 6–7; Section 4.1, pages 8–10.
- **Use for this project:** compare communication and computation costs, justify local buffering and define measurements. The current project's DMA, descriptor and multi-lane WOTS contracts remain separate design choices.
- **Compatibility:** use the standard SHAKE256 discussion. The Ascon and round-reduced experiments are not FIPS 205 SHAKE-128f implementations to copy.

### 13. Thoma, Hartlief & Güneysu (2024) — Configurable OTS/hash parallelism

- **Downloaded:** 1 October 2026; PDF title and DOI checked, text extraction successful.
- **Publisher:** [ACM DOI](https://doi.org/10.1145/3567426).
- **Download source:** [Ruhr University Bochum institutional PDF](https://hss-opus.ub.ruhr-uni-bochum.de/opus4/files/12710/ThomaJanPhilippTrans2.pdf). ACM's direct PDF returned 403, but the public institutional copy downloaded successfully.
- **Read first:** Section 4.2.1 (OTS acceleration), PDF page 9; Sections 4.3–4.4 (hash bus and chain parallelism), pages 10–12; Section 5.1.2 (XMSS evaluation), pages 16–18.
- **Use for this project:** separate chain contexts from physical hash cores; examine tagged completion, scheduling, dependency and area/time tradeoffs.
- **Compatibility:** this is XMSS/LMS, not FIPS 205 SLH-DSA. Its WOTS+ masks, PRF workload, L-tree and BDS traversal must not replace the project's final-standard F, ADRS and T_len rules. Shared-hash-bus choices are comparisons to our per-lane backend baseline, not automatic spec changes.

### 14. Wagner, Oberhansl & Schink (2024) — FORS verification root engine

- **Downloaded:** 1 October 2026; 18-page publisher PDF; title and relevant text checked.
- **Source:** [Publisher PDF](https://link.springer.com/content/pdf/10.1007/s13389-024-00362-4.pdf).
- **Read first:** Section 4.2, Merkle root computation, PDF pages 8–9.
- **Use:** autonomous authentication-path processing, left/right node selection and local intermediate-digest retention.
- **Limit:** SHA-256/OpenTitan; this does not supply a SHAKE-128f FORS signing engine.

### 15. Zhou & Wang — HERO-Sign, saved 2025 preprint

- **Downloaded:** 1 October 2026; 13-page arXiv v1 PDF; title and FORS sections checked.
- **Source:** [arXiv v1 PDF](https://arxiv.org/pdf/2512.23969v1).
- **Read first:** Sections III.A–B and Figure 3, PDF pages 4–5.
- **Use:** conceptual parallelism and memory/resource tradeoffs across independent FORS trees.
- **Limit:** GPU study; no FPGA PPA or RTL architecture is established by this paper. The saved preprint reports HPCA 2026 acceptance.

### 16. Shengnan Zhang et al. (2025) — RISC-V multi-core SPHINCS+

- Publisher: https://doi.org/10.23919/ICS.2025.3579338
- Saved: `2025_Zhang_Accelerating_SPHINCS+_RISC_V_Multi_Core_Systems.pdf`.
- Tables 3–4: Artix-7 implementation resources and separate WOTS+/FORS cycle counts; Sections IV–V: multi-core parallelism and simulation methodology.
- See the FORS/SoC_Comparison collection for verified numbers and scope limits.
