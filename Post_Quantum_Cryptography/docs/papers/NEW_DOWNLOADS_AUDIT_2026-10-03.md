# Audit of three newly supplied PDFs

## RVSLH 2025

File: RVSLH-Acceleration-of-Postquantum-Standard-SLH-DSA-With-Customized-RISC-V-Processor.pdf
DOI: 10.1109/TVLSI.2025.3543352.

Visually checked PDF pages 3 and 4 (printed 2001, 2002).
Table II, Ours / Artix-7: 13474 LUT, 5574 FF, 24 BRAM, 5 DSP, 185 MHz.
These are processor-system synthesis results, not isolated WOTS/FORS resources.
Table I, Ours / 128f-simple: KeyGen 6123 kcycles, Sign 152437 kcycles,
Verify 8635 kcycles. At 185 MHz, converted estimates are 33.097 ms,
823.984 ms, and 46.676 ms respectively. Cycles were recorded in VCS
simulation using the CSR timer; do not call these board measurements.

Table II's 904 ms performance combines the three operations: their cycle sum
167195 kcycles divided by 185 MHz is about 903.757 ms. It is NOT Verify
latency or Sign latency. The prose uses SPHINCS+ NIST Round 3 reference code,
so the title alone does not establish final FIPS 205 firmware compatibility.

Status: newly verified system-level comparator using SHAKE. No separate
engine area/performance pair is established.

## PESA 2024

File: PESA-Power-Efficient-SPHINCS-Accelerator-for-Multi-Domain-Security-Applications-on-FPGA-SoC.pdf
DOI: 10.1109/CANDAR64496.2024.00037.

Visually checked Table I / Figure 6 on PDF page 6 (printed 236).
SHA256-128f-simple: 12049 LUT, 10542 FF, 20.5 BRAM, 200 MHz;
Keypair 0.42 ms, Sign 10.49 ms, Verify 0.68 ms.

Architecture: Cortex-A53 hard processing system, PetaLinux, FPD-DMA,
external DDR, AXI and a programmable-logic whole-SPHINCS+ accelerator
sharing four SHA-256 cores. CPU orchestrates the accelerator and runs
reference software for checking; this is not the same firmware partition
as a CPU offloading only WOTS or FORS.

LUT/FF numbers describe fabric implementation and cannot include the hard
ARM CPU. Do not compare these with CPU-inclusive Artix-7 soft-core totals
as equal whole-chip areas. Figure 6 breaks down signing routine cycles but
does not provide isolated WOTS or FORS LUT/FF. SHA-256 differs from the
proposed SHAKE implementation.

Status: newly verified system-level comparator with explicit hash and
resource-boundary qualifications; not an isolated engine baseline.

PESA Table I also quotes absolute timings for Lopez 2024. Those are a
secondary citation and do not independently verify Lopez's original
timing method or resolve its missing primary evidence.

## SLotH 2024

File: 2024-367.pdf. ePrint identifier 2024/367.
Table 2, PDF page 15, lists Artix-7 LUT and ASIC kGE but not FF.
This supplies a full text reference, not an additional qualifying design
if the existing SLotH paper is already counted. FF criterion remains unmet.

## Consequence for selection

RVSLH adds a strong SHAKE system comparator. PESA adds a SHA-256 system
comparator with a hard-CPU/fabric resource mismatch. Together with Karl,
Zhang and QUASAR, five published system-level sources are now identified
with LUT/FF and operation performance, subject to each source's stated
configuration and boundary checks. This is NOT five homogeneous
CPU-inclusive whole-SoC area measurements or five engine baselines.

An exploratory allocation sharing one paper is WOTS system: Karl, Zhang,
RVSLH; FORS system: RVSLH, QUASAR, PESA. Assignment does not mean the papers
implement the same offloaded engine. Both tables must benchmark the same
complete operation. PESA should be marked heterogeneous/secondary comparison
for area, not used to claim a smaller whole SoC. If that boundary mismatch
is unacceptable, this allocation does not meet the stricter requirement.
