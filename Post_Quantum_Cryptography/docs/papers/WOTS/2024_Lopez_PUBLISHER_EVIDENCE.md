# López–Cumplido (2024): primary-source evidence

[Publisher article](https://doi.org/10.1145/3653459) · [Author implementation](https://github.com/JonathanLopez2/steel_riscv_sphincs)

Design and Implementation of Hardware-Software Architecture Based on Hashes for SPHINCS+. TRETS 17(4), article 54.

Status: primary publisher HTML tables verified; journal PDF not downloaded. The separately saved 2023 thesis is not the journal PDF.

| Evidence | Published result |
|---|---|
| SoC integration | Steel RISC-V with tightly coupled hash units; complete SPHINCS+ runs in firmware |
| Table 5, Steel baseline | 2480 LUT, 2652 FF, 16 BRAM |
| Table 5, Steel + SHAKE | 5611 LUT, 2652 FF, 16 BRAM |
| Table 6, Keccak unit | 2528 LUT, 0 FF, 0 BRAM; 100 MHz |
| Table 7, SHAKE-128f-simple speedup | KeyGen 13.95×, Sign 13.92×, Verify 12.54× |

Do not treat the system-minus-baseline LUT difference as the isolated Keccak module area: the publisher reports these at different boundaries. Table 7 provides speedup, not absolute cycles. No WOTS-only or FORS-only latency was verified. This is a conditional whole-system comparator, not a dedicated accelerator baseline.
