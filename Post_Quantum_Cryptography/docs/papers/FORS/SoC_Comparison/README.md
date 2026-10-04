# FORS selected comparison papers

Selection updated 2026-10-02 following the user's final choices.

## Selected publications

- [2025_Zhang_Accelerating_SPHINCS+_RISC_V_Multi_Core_Systems.pdf](../../2025_Zhang_Accelerating_SPHINCS+_RISC_V_Multi_Core_Systems.pdf)
- [2025_Dolmeta_HORCRUX_PQC_RISCV_eXtension_Architecture.pdf](../../2025_Dolmeta_HORCRUX_PQC_RISCV_eXtension_Architecture.pdf)
- [2024_Wagner_Stateful_or_Stateless_Secure_Boot_Hash_Signatures.pdf](../../2024_Wagner_Stateful_or_Stateless_Secure_Boot_Hash_Signatures.pdf)

## Comparison boundaries

Zhang and HORCRUX provide FORS operation cycle breakdowns. Wagner 2024 is the explicitly accepted near-match third source: SHA-2+ with Merkle-root support in OpenTitan. Its 5920 LUT / 4070 FF describe the accelerator configuration, not the entire SoC. Complete FORS-only performance is NR; use it for architecture/resource context, not performance ranking. These three PDFs are not three fully qualifying FORS performance baselines.

Keep each paper's operation, hash, parameter set, resource scope and measurement
method visible in the comparison table. Operating clock is not Fmax. Do not
combine metrics from different configurations or HORCRUX versions. NR means
not reported or not verified, never zero. The earlier strict five-paper goal
is not a claim satisfied by this selection.

## Other material

Unselected comparison PDFs and previous survey/source-reference documents were
moved to [Paper_Selection_Archive_2026-10-02](../../archive). The broader learning collections
under `Post_Quantum_Cryptography/docs/papers/WOTS` and `FORS` are retained.
