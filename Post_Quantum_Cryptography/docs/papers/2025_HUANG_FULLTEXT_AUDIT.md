# Huang 2025 full-text evidence audit

Source: An-Efficient-and-Reconfigurable-Post-Quantum-Crypto-Processor-for-SPHINCS.pdf
DOI: 10.1109/TCSI.2025.3544341.
Visually checked PDF pages 4, 5, 8 and 9 (printed 2255, 2256, 2259, 2260).

## Scope

Figure 3 is a dedicated full-hardware SPHINCS+ implementation: control unit,
hash input logic, Keccak core, memory, signature generator and I/O interface.
Table V explicitly labels this work HW, whereas SLotH is HW/SW. No general
CPU running SLH-DSA firmware or CPU/bus/DMA/DDR SoC integration is established
by this architecture. Do not count it as such merely because its name includes
crypto-processor or because a Zynq device is used.

## Verified full-core metrics

| Item | Artix-7 XC7A100T | UltraScale+ XCZU3EG |
|---|---:|---:|
| LUT | 29410 | 29172 |
| FF | 14090 | 14076 |
| BRAM | 4 | 4 |
| DSP | 0 | 0 |
| Frequency, results prose | 179 MHz | 325 MHz |
| KeyGen, 128-bit set | 0.082 ms | 0.045 ms |
| Sign, 128-bit set | 1.950 ms | 1.074 ms |
| Verify, 128-bit set | 0.154 ms | 0.085 ms |

Table V gives 179.8 MHz for Artix-7, while results prose rounds to 179 MHz.
Retain this distinction. Table II gives 14.7/349.0/27.7 kcycles for the
128-bit KeyGen/Sign/Verify. Verify results are averaged over 10000 runs.
Table I parameters: n=128 bits, t=35, omega=4, k=33, a=6, r=3, D=22;
consistent with the 128f structure, but not proof of final FIPS 205 compliance.

## WOTS/FORS breakdown is not isolated engine area

Table III is for SPHINCS+256, not the 128-bit parameter set.
- WOTS+ public key: Sign 891344 cycles; Verify 30005 cycles.
- FORS public key: Sign 101838 cycles; Verify '-' (0%).
- FORS tree: Sign 117250 cycles; Verify 6550 cycles.

These are the author's stage labels inside the complete implementation.
Do not equate them with a single standalone WOTS_PK_FROM_SIG or
FORS_PK_FROM_SIG invocation without tracing their counting boundaries.
Table IV has full-core component area, not separate WOTS and FORS area.
Control unit 2507 LUT/391 FF; Keccak 20966 LUT/6420 FF;
hash input logic 3888 LUT/4558 FF. These blocks are shared.

## Useful architecture reference

Sections III-B/C: eight-round Keccak unrolling with four 1600-bit pipeline
buffers; four concurrent hash contexts; unified chain-address generator;
out-of-order Verify scheduling independently reassigns four banks.
Section III-E: grouped subtrees and segmented signature streaming reduce
memory pressure. These are useful to both WOTS and FORS design, without
requiring replication of the entire full-hardware architecture.

## Qualification

Qualifies as a full-hardware SPHINCS+ comparator with LUT/FF and full algorithm
latency. Does not resolve the strict CPU+accelerator SoC baseline requirement,
nor isolated WOTS/FORS baseline requirements. Use as a separate full-hardware
reference if architecture heterogeneity is explicitly allowed.
