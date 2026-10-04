# WOTS selected comparison papers

Selection updated 2026-10-02 following the user's final choices.

## Selected publications

- [2025_Zhang_Accelerating_SPHINCS+_RISC_V_Multi_Core_Systems.pdf](../../2025_Zhang_Accelerating_SPHINCS+_RISC_V_Multi_Core_Systems.pdf)
- [2020_Kumar_Post_Quantum_Secure_Boot.pdf](../../2020_Kumar_Post_Quantum_Secure_Boot.pdf)
- [2025_Dolmeta_HORCRUX_PQC_RISCV_eXtension_Architecture.pdf](../../2025_Dolmeta_HORCRUX_PQC_RISCV_eXtension_Architecture.pdf)

## Comparison boundaries

Zhang and HORCRUX resources cover a processor/coprocessor or multi-algorithm extension; Kumar reports the WOTS reconstruction module. Hashes and parameter sets differ. These are three SoC-related comparison sources, not three equivalent standalone WOTS implementations. Fmax is no longer required. Use operation-specific cycles; any latency calculated from cycles/clock must be labelled estimated and tied to the corresponding configuration. Do not infer board-level or DMA-inclusive latency.

Keep each paper's operation, hash, parameter set, resource scope and measurement
method visible in the comparison table. Operating clock is not Fmax. Do not
combine metrics from different configurations or HORCRUX versions. NR means
not reported or not verified, never zero. The earlier strict five-paper goal
is not a claim satisfied by this selection.

## Other material

Unselected comparison PDFs and previous survey/source-reference documents were
moved to [Paper_Selection_Archive_2026-10-02](../../archive). The broader learning collections
under `Post_Quantum_Cryptography/docs/papers/WOTS` and `FORS` are retained.
