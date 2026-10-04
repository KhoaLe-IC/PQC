# Strict same-function SoC accelerator baseline audit

Updated 2 October 2026. This audit implements the user's latest requirement:
**at least five papers for WOTS+ and at least five for FORS, describing SoC
accelerators with the same functional baseline and reporting LUT, FF and Fmax.**
Earlier catalogue counts (13 WOTS / 9 FORS PDFs) do not establish this requirement.

## Qualification contract

A qualified row needs primary evidence for all of the following:

1. Implemented CPU/host plus accelerator integration, not a hypothetical SoC connection.
2. A named operation matching the comparison group: WOTS PKGen, WOTS Sign or
   WOTS PKFromSig; FORS Sign or FORS PKFromSig. A single chain/FORS leaf is a
   different operation, not a complete job.
3. LUT and FF numbers with an explicit resource boundary for the measured
   configuration. Do not combine one configuration's area with another's timing.
4. Explicit maximum-frequency evidence (Fmax or identified maximum achievable
   clock), not just an operating clock, a timing target or an AIE tile clock.
5. Operation-level cycles/latency/throughput to establish functional performance.
6. Algorithm, hash, parameters, lane/core count and DMA inclusion recorded.
   Different lane counts are accepted. Different FPGA devices are not automatic
   exclusions. Algorithm/parameter differences remain explicit compatibility issues.

A missing value is NR or unverified, never zero. Whole-signature timing cannot
be relabelled WOTS/FORS timing. Multiple lane configurations are not multiple
papers. Extended papers share a design family and must not be presented as
independent implementations.

## Current result

**Five qualified papers per direction have not been demonstrated.** No five-paper
operation group currently passes all checks. The entries below remain candidates,
not an approved benchmark set. This audit does not prove such papers do not exist.

| Local research family | Function evidence | LUT/FF evidence | Fmax evidence | Qualification gap |
|---|---|---|---|---|
| Wang 2018 | Chain; WOTS-only generation discussion; XMSS leaf | Main SoC tables use ALM/register; separate WOTS synthesis uses combinational/register cells | Explicit Fmax in Chain/Leaf tables | No matching complete WOTS LUT/FF/Fmax row; no implemented FORS job |
| Ghosh 2019 | WOTS key generation, Sign/Verify engine | ALM/combinational/register cells | FPGA Fmax not established; ASIC 125 MHz target is separate | Required LUT/FF/Fmax tuple missing; custom Keccak-400 differs |
| Kumar 2020 | WOTS PKFromSig with 1/2/4/8 chain units | LUT/FF per reconstruction configuration, Table I | Meets 200 MHz timing constraint; reported time uses 100 MHz | Constraint is not maximum-frequency evidence; XMSS SHA256 n=32 differs from SLH-DSA SHAKE n=16 |
| SLotH 2024 | Autonomous chain and combined FORS PRF/F; whole SLH-DSA | System/incremental LUT; consult source tables for FF scope | 100 MHz constraint, not reported Fmax | No complete WOTS/FORS job resource/timing tuple |
| Wagner 2022/2024 | Chain/root hardware; complete signature verification | LUT/FF by SHA2+ configuration | All designs can run at 100 MHz; not maximum clock | Full verification timing does not isolate WOTS/FORS; shared family |
| Karl 2024/2025 | Generic hash interfaces; whole SPHINCS+ | Baseline and incremental LUT/FF | 2025 paper explicitly states maximum frequency 150 MHz | No operation-level WOTS/FORS timing or dedicated job boundary; shared family |
| Zhang 2025 | Separate WOTS PKGen/Sign/Verify and FORS Sign/Verify cycles | 10225 LUT / 4612 FF, processor/coprocessor scope | Table reports 105 MHz; inspected prose does not establish its maximum-frequency method | Resolve frequency definition and correspondence of area/timing/core-count configurations |
| HORCRUX 2025/2026 | Instruction/primitive acceleration; 2025 operation breakdown; revised 2026 kernels | Multi-PQC extension/platform LUT/FF | 2026 Table VI labels fmax=42 MHz for This Work | 2025 and 2026 cannot be mixed into one qualifying tuple; need matching operation, version and resource boundary |
| QUASAR 2026 | Firmware plus generic Keccak; whole SLH-DSA | Whole system 5487 LUT / 2668 FF | Author timing-derived Fmax 117.34 MHz, operation at 110 MHz | No isolated complete WOTS/FORS operation result |
| AXIOS 2025 | WOTS PKGen on Versal AIE | PL LUT/FF plus 60 AIE tiles for WOTS | 1250 MHz AIE clock, not PL Fmax | Required computing-resource/Fmax baseline absent; no FORS implementation |

Sources for these local entries and existing metric qualifications:
[WOTS catalogue](../../WOTS/EVIDENCE_AUDIT.md) and
[FORS catalogue](../../FORS/EVIDENCE_AUDIT.md).
For copies of this audit inside the reading directories, use the top-level
comparison folders for the authoritative metric source.

## Additional screening this pass

- Configurable XMSS and Agile Acceleration report FPGA LUT/FF/Fmax, but the
  published complete-XMSS resource/timing boundary is not a CPU-integrated
  WOTS operation. They cannot fill the SoC WOTS count by renaming the workload.
- SPHINCSLET and Mind the Glitch remain complete RTL architecture references,
  not verified CPU-integrated WOTS/FORS operation tuples.
- Rechecked local Unified Hardware Architecture 2026, Low-Power SPHINCS+ 2025,
  Benchmarking SLH-DSA 2025 and Scalable Multiple PQC 2024 for integration/frequency
  evidence. No new qualifying operation-level SoC tuple was established.
- New search leads: Taiwanese thesis 113NTUS5427169 (AXI4 stateless hash-based
  signature IP), and 113NTNU5392029 (Chipyard/RoCC SPHINCS+ platform). These are
  theses, not additional qualifying papers; full metrics and separate publications
  remain to be checked. Do not add them to either paper count.

## Pending primary full texts

PESA (10.1109/CANDAR64496.2024.00037), OSA
(10.1007/978-981-96-4285-4_32), RVSLH
(10.1109/TVLSI.2025.3543352), Huang TCSI 2025
(10.1109/TCSI.2025.3544341), and Huang ISCAS 2024
(10.1109/ISCAS58744.2024.10558654) need full-text inspection before operation,
resource scope and Fmax can be accepted. Abstract claims alone are insufficient.
No author was contacted and no published core was reimplemented or synthesized.

## Next evidence actions

1. Resolve primary timing definitions and configuration correspondence for Zhang
   and the revised HORCRUX, without treating old-version data as current-version results.
2. Seek publicly released manuscripts/artifacts for PESA/OSA/RVSLH/Huang and trace
   their WOTS/FORS measurement boundaries; not just whole SPHINCS+ tables.
3. Follow newly located institutional records to identify actual paper publications.
4. Build separate operation-group tables; accept a five-paper baseline only when
   every row satisfies the qualification contract above.

The goal remains active and unmet. This stricter audit supersedes any earlier
statement that the PDF catalogue by itself provides enough same-function baselines.

The two Taiwanese institutional-record URLs returned a CAPTCHA page on direct
access in this pass. Indexed abstracts remain leads only; no full text or new
qualified paper was obtained from them.

## Public-access revalidation — 2026-10-02

The latest pass did not establish a new qualifying paper. Different lane counts
remain acceptable; operation and resource/measurement boundaries must match.

- The Politecnico Noack thesis endpoint
  https://iris.polito.it/retrieve/4cef8d5f-51aa-4a7c-a766-febf7443a147/final_thesis_noack_converted.pdf
  returned HTTP 403 with curl; browser-source access also failed. Its indexed
  bibliography is not evidence for RVSLH implementation metrics.
- Targeted searches for RVSLH manuscripts/GitHub artifacts and PESA/OSA public
  manuscripts did not yield an inspectable new primary full text this pass.
  This records the access/search outcome, not a claim that no public copy exists.
- The official SOICT 2024 program lists OSA, confirming the conference record
  only: https://soict.org/wp-content/uploads/2024/12/SOICT_2024_POSTER_SESSIONS_PROGRAM-021224.pdf
  A program does not verify LUT, FF, Fmax or operation latency.
- SPHINCSLET's author-hosted PDF is publicly indexed at
  https://caslab.io/publications/deshpande2025sphincslet.pdf . It remains a
  complete RTL architecture reference rather than a newly qualifying SoC
  WOTS/FORS operation baseline. No second copy is counted as another paper.

Verified five-paper groups: not established for WOTS or FORS. No inaccessible
paper, duplicate manuscript or operating-clock figure was promoted to a
qualified baseline. The objective remains unmet.

## Impasse audit — 2026-10-02

Repeated public-source searches and primary-source rechecks have not produced
five qualifying same-operation SoC papers in either direction. This is an
evidence/access impasse, not proof that the required papers do not exist.

Revalidated this pass:
- Berthet 2021 institutional record (https://arodes.hes-so.ch/record/8071?ln=fr)
  returned HTTP 403. Its abstract confirms a coprocessor publication but not
  actual CPU integration or isolated WOTS/FORS measurements.
- Yildirim/Tokluoglu 2026 (https://arxiv.org/abs/2606.15744) accelerates
  Dilithium/NTT; SPHINCS+ is a software workload. It cannot fill either group.
- Research Square rs-8344989 is the already screened Jayalaxmi full-SLH-DSA
  benchmarking manuscript, not a newly independent operation-level SoC baseline.
- Zhang's local full text still does not establish the maximum-frequency
  definition of its 105 MHz figure. HORCRUX 2026 still reports chain/root
  kernels and whole-algorithm results, not a matching complete WOTS/FORS job
  tuple. Old-version job results must not be attached to the revised hardware.

Resumption requires new inspectable primary evidence (for example, released
accepted manuscripts or author-provided matching operation/resource/Fmax
measurements). Full texts alone do not guarantee qualification. Author contact
has not been authorized or performed. Scope, five-paper requirement and acceptance
of different lane counts are unchanged. No success claim is justified.
