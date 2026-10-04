# WOTS literature evidence audit

This is an evidence catalogue, not a claim of ten qualified independent baselines. Whole-system timing cannot establish standalone accelerator superiority. Missing metrics are not zero. Conference/journal extensions share the family shown below.

Available full-text publications in this catalogue: **13**; research families: **10**. Full-text availability does not imply operation-level comparability.

| Publication / PDF | Family | Integration / scope | Resource evidence | Performance evidence and limits | Primary source |
|---|---|---|---|---|---|
| [Wang](../../2018_Wang_XMSS_Hardware_Accelerators_for_RISCV.pdf) | Wang | Murax RISC-V APB WOTS-chain accelerator | Murax+Chain 4350 ALM/6220 registers; 91.6 MHz | Chain 6910 cycles including CPU interaction; XMSS parameters differ | [Source](https://eprint.iacr.org/2018/1225) |
| [Ghosh](../../2019_Ghosh_Lightweight_Post_Quantum_Secure_Digital_Signature_IoT_Motes.pdf) | Ghosh | Quark processor and FPGA WOTS engine | 1521 ALM; 2963 combinational cells; 2337 register cells | WOTS PKGen 349600; Sign/Verify 176944 cycles; custom Keccak-400 | See original paper bibliography and existing WOTS comparison guide |
| [Kumar](../../2020_Kumar_Post_Quantum_Secure_Boot.pdf) | Kumar | ITUS RISC-V memory-mapped XMSS verification unit | WOTS reconstruction 1-chain 3301 LUT/5367 FF | 1/2/4/8 chains: 129851/71523/42807/20500 cycles; XMSS n=32 | [Source](https://past.date-conference.com/proceedings-archive/2020/pdf/0438.pdf) |
| [SLotH](../../2024_Saarinen_Accelerating_SLH_DSA_Single_Hash_Unit.pdf) | SLotH | MMIO hash accelerator; chain and FORS leaf support | CPU 3023 LUT; plain Keccak 5582 additional LUT; 32 BRAM tiles; no DSP | Full SLH-DSA cycles; primitive timing is not full FORS timing | [Source](https://eprint.iacr.org/2024/367) |
| [Wagner 2022](../../2022_Wagner_Stateful_or_Stateless_Secure_Boot.pdf) | Wagner | OpenTitan hash, chain and Merkle-root offload | Configuration-dependent LUT/FF, Table 2 | Full signature verification; no full FORS-only latency | [Source](https://eprint.iacr.org/2022/1198) |
| [Wagner 2024](../../2024_Wagner_Stateful_or_Stateless_Secure_Boot_Hash_Signatures.pdf) | Wagner | Extended journal version of 2022 work | SPX simple 5060 LUT/3360 FF; Merkle-tree simple 5920/4070 | Full verification; accelerator resources exclude whole CPU system | [Source](https://doi.org/10.1007/s13389-024-00362-4) |
| [Zhang 2025](../../2025_Zhang_Accelerating_SPHINCS+_RISC_V_Multi_Core_Systems.pdf) | Zhang | RISC-V processor and hash coprocessor | 10225 LUT; 4612 FF; 105 MHz, Table 3 | Table 4: WOTS PKGen 439718 cycles; FORS Sign 5604758 cycles | [Source](https://doi.org/10.23919/ICS.2025.3579338) |
| [Karl 2024](../../2024_Karl_Impact_Hash_Primitives_Communication_SPHINCS+.pdf) | Karl | PULPino hardware/software hash offload | Baseline 16038 LUT/10050 FF; LSU adds 8215/1890 | 128f-simple LSU: K 1724534; S 42597665; V 2457742 cycles | [Source](https://eprint.iacr.org/2023/1767) |
| [Karl 2025](../../2025_Karl_Performance_Communication_Cost_Hash_Accelerators_PQC.pdf) | Karl | Extended hash communication study | Baseline 14334 LUT/8720 FF; LSU adds 8154/1881 | Full SPHINCS+ kilocycles; no standalone WOTS/FORS operation timing | [Source](https://doi.org/10.1145/3676965) |
| [HORCRUX 2025](../../2025_Dolmeta_HORCRUX_PQC_RISCV_eXtension_Architecture.pdf) | HORCRUX | X-HEEP custom instruction extension | Extension 2820 LUT/395 registers; baseline 33642/27314 | Table 13 has FORS and WOTS reconstruction cycles; multi-PQC extension area | [Source](https://eprint.iacr.org/2025/1934) |
| [HORCRUX 2026](../../2026_Dolmeta_HORCRUX_Complete_PQC_RISC_V.pdf) | HORCRUX | Revised X-HEEP architecture; preprint | Whole system 91826 LUT/37179 registers/256 BRAM/20 DSP | Full SLH-DSA and primitive cycles; no verified full FORS-only job latency | [Source](https://arxiv.org/abs/2607.13939) |
| [QUASAR 2026](../../2026_QUASAR_Quantum_Readiness_RISC_V.pdf) | QUASAR | CV32E40P plus AXI4-Lite hash accelerator | Whole SoC 5487 LUT/2668 FF/21 BRAM/7 DSP | SHAKE128f: K 26.6M; S 626.6M; V 38.0M cycles; no WOTS/FORS breakdown | [Source](https://doi.org/10.3390/electronics15102154) |

## AXIOS added

[AXIOS evidence](./AXIOS_EVIDENCE.md): a new WOTS+ SoC implementation with operation-specific timing and PL plus AIE resources. This raises available publication/family counts, not the number of directly comparable Artix-7 baselines. It contributes no FORS baseline.

## Pending evidence — not counted as qualified baselines

- PESA (2024), DOI 10.1109/CANDAR64496.2024.00037: full resource/performance tables still need primary full text.
- OSA (2025), DOI 10.1007/978-981-96-4285-4_32: published SoC-related architecture; full resource tables unavailable in the inspected abstract.
- RVSLH (2025), DOI 10.1109/TVLSI.2025.3543352: primary full-text metrics pending.
- López/Cumplido (2024), DOI 10.1145/3653459: primary web resource table inspected; journal PDF pending; Table 7 provides relative speedup, not absolute timing. A downloaded thesis is a separate document, not a substitute for the journal paper.

## Acceptance boundaries

A direct comparison requires the same operation and compatible parameter set. Report CPU/accelerator/whole-system area separately. Do not convert ALM to LUT by an invented fixed factor. Do not treat target frequency as measured Fmax. DMA and DRAM integration need their own measured overhead. Extensions from one family are not independent baselines.

## Interface documentation

The SLotH source snapshot in the reading folder provides concrete register, driver and RTL evidence. It is not an author-issued complete multi-lane DMA/DRAM specification. The strict requirement for ten independent SoC implementations with comparable operation-level resources/performance remains unfulfilled.

## Latest access check

The NAIST institutional thesis R019749 lists PESA and OSA only in the publication list; it does not supply their implementation/resource tables and was not retained as a comparison PDF. The UIT thesis catalogue identifies FCE-2025-029 as an OSA implementation thesis, but no public thesis PDF was verified. This does not resolve the outstanding paper metrics.

## López primary performance table resolved

See [publisher evidence card](./2024_Lopez_PUBLISHER_EVIDENCE.md). Table 7 reports whole-system speedup (SHAKE-128f-simple: 13.95× / 13.92× / 12.54× for KeyGen / Sign / Verify). The former pending absolute-performance-table note must not imply that Table 7 contains absolute cycles. PDF access and operation-level timing remain unresolved.

The Ghanem 2026 author PDF was added only to the reading collection. Its automotive MCU hash offload is instructive, but it supplies no LUT/FF/BRAM/DSP area baseline for an FPGA WOTS/FORS core.

## CSEM supplementary system report

[Evidence and limitations](./Supplementary_Reports/CSEM_EVIDENCE.md): verified RISC-V/APB/DMA integration and full SPHINCS+ verify results, but no isolated WOTS/FORS metrics and no verified FPGA area mapping. Retained separately as an institutional report; not counted as another qualifying paper.
