# Additional whole-algorithm SLH-DSA SoC sources

Screened 2026-10-03. Current criterion: CPU/accelerator integration, LUT and FF,
and whole Sign/Verify performance. Resource boundary and benchmark configuration
must be stated. This does not qualify standalone WOTS/FORS engine baselines.

## HORCRUX 2026 — additional conditional system comparator

Primary: https://arxiv.org/abs/2607.13939 (preprint; not established here as a
peer-reviewed publication). Local PDF:
`2026_Dolmeta_HORCRUX_Complete_PQC_RISC_V.pdf`.

- Table V, PDF page 11: X-HEEP + HORCRUX 91826 LUT, 37179 registers,
  256 BRAM, 20 DSP. Baseline 71630 LUT, 32750 registers; extension increment
  20196 LUT, 4429 registers. This is a multi-PQC system, not an SLH-only engine.
- Table IV, PDF page 10: SLH-DSA-128-fs optimized KeyGen 1905 kcycles,
  Sign 45335 kcycles, Verify 2930 kcycles. Units are kcycles, not cycles.
- Measurements use a SystemVerilog testbench with performance counters and
  averages over 100 KAT executions; do not call these board-measured latencies.
- FPGA maximum frequency 42 MHz (Table VI / accompanying prose). Converting
  cycles to time at that frequency is an estimate, not a published board timing.
- Do not mix 2025 job breakdowns with 2026 resource figures. Use only one
  HORCRUX version per comparison and do not count them as independent designs.

## Sources not yet qualified

- SLotH / Saarinen 2024, https://eprint.iacr.org/2024/367:
  full firmware and accelerator, full algorithm cycles. Table 2 reports LUT/kGE,
  not matching full-system FF. Still missing FF under the present contract.
- Lopez/Cumplido 2024, https://doi.org/10.1145/3653459:
  resource table available; performance Table 7 reports relative speedups,
  not absolute latency/throughput. Not a complete additional baseline.
- RVSLH 2025, https://doi.org/10.1109/TVLSI.2025.3543352:
  primary abstract verifies customized RISC-V and FPGA evaluation; full-text
  LUT/FF and operation timing not verified in this pass.
- PESA 2024, https://doi.org/10.1109/CANDAR64496.2024.00037;
  OSA 2025, https://doi.org/10.1007/978-981-96-4285-4_32:
  still awaiting inspectable primary resource/performance tables.
- Bozoglu/Cinar/Ors, SIU 2026,
  https://doi.org/10.1109/SIU71813.2026.11636748:
  institutional abstract confirms Hornet RISC-V acceleration and simulation;
  no qualifying LUT/FF and absolute operation latency established.
- ITRI CAVP A7363, https://csrc.nist.gov/projects/cryptographic-algorithm-validation-program/details?product=20116:
  implementation validation record, not a paper with PPA measurements.

## New practical reference, not a counted research paper

Teng Lin, 2026, Keccak Acceleration for Post-Quantum Cryptography: A DMA-Enhanced
RISC-V Architecture, https://lup.lub.lu.se/student-papers/record/9230814.
Institutional record confirms a master's thesis, X-HEEP FPGA integration,
DMA Keccak offload and SPHINCS+-SHAKE workload evaluation. Especially relevant
for DMA invocation overhead. Full PDF retrieval failed in this pass; no LUT/FF
or exact Sign/Verify time accepted. Do not count a thesis as a conference/journal
paper without explicit acceptance of that source type.

## Selection consequence

HORCRUX 2026 supplies one additional conditional whole-system data source beyond
Karl/Zhang/QUASAR. This alone does not establish two three-paper sets sharing
at most one paper: that requires at least five distinct qualified sources.
No new fully verified fifth source was obtained in this pass.
