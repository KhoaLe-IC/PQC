> Latest requirement: five same-function SoC papers per direction with LUT, FF and Fmax is **not yet met**. See [strict baseline audit](STRICT_SAME_FUNCTION_AUDIT.md); PDF counts below are a catalogue, not qualified baseline counts.

# FORS reading collection

These PDFs are copies; originals remain in the parent papers directory.

Read selected sections using the [reading guide](../../../../WOTS_Engine/learning/FORS_PAPER_READING_GUIDE.md).

Suggested reading order:

1. [2025_Deshpande_SPHINCSLET_Area_Efficient_Accelerator_SPHINCS+.pdf](../2025_Deshpande_SPHINCSLET_Area_Efficient_Accelerator_SPHINCS+.pdf)
2. [2026_Zhang_Unified_HW_Arch_Stateful_Stateless_Hash_Signatures.pdf](../2026_Zhang_Unified_HW_Arch_Stateful_Stateless_Hash_Signatures.pdf)
3. [2024_Wagner_Stateful_or_Stateless_Secure_Boot_Hash_Signatures.pdf](../2024_Wagner_Stateful_or_Stateless_Secure_Boot_Hash_Signatures.pdf)
4. [2025_Zhou_HERO_Sign_FORS_Tree_Fusion_GPU_Preprint.pdf](../2025_Zhou_HERO_Sign_FORS_Tree_Fusion_GPU_Preprint.pdf) — optional GPU parallelism reference, not FPGA RTL.

## SoC resource and performance comparison

See [SoC_Comparison](./SoC_Comparison/README.md).

## Additional SoC references for reading and comparison

- [2024_Saarinen_Accelerating_SLH_DSA_Single_Hash_Unit.pdf](../2024_Saarinen_Accelerating_SLH_DSA_Single_Hash_Unit.pdf)
- [2025_Zhang_Accelerating_SPHINCS+_RISC_V_Multi_Core_Systems.pdf](../2025_Zhang_Accelerating_SPHINCS+_RISC_V_Multi_Core_Systems.pdf)

See the [verified FORS comparison guide](../../../../WOTS_Engine/learning/FORS_SOC_COMPARISON.md) for exact reading sections and measurement boundaries.

Read Zhang Sections IV–V, Figure 6 and Tables 3–4 for parallel FORS processing. Read SLotH Section 4.1 for PRF + F leaf generation. Wagner addresses authentication-path reconstruction for Verify. Only Zhang supplies separate complete FORS operation cycle counts in the checked results.
