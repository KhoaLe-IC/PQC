# SoC scope decision after additional source screening

Date: 2026-10-03. This is a feasibility assessment, not a delivery guarantee.

## Two options

A: CPU schedules standalone WOTS+ or FORS jobs. Compare engine resources and engine latency with other engines.

B: CPU runs the complete SLH-DSA reference firmware and offloads selected WOTS+ or FORS routines. Compare whole-system resources and complete algorithm latency, and separately measure the accelerator contribution.

Both options retain a WOTS+/FORS accelerator. Option B does not require implementing the hypertree, XMSS and the entire signature algorithm in RTL.

## Evidence outcome

| Source | What is available | Status for option B |
|---|---|---|
| Karl 2025, DOI 10.1145/3676965 | PULPino baseline and accelerator resource increments; full SPHINCS+ operation cycles | Candidate; reconstruct a matching whole-system configuration, label summed area and converted latency |
| Zhang 2025, DOI 10.23919/ICS.2025.3579338 | Processor/coprocessor LUT/FF and full SPHINCS+ operation cycles | Candidate; use the matching single-core configuration, not multicore speed with single-core area |
| QUASAR 2026, DOI 10.3390/electronics15102154 | Whole SoC LUT/FF and full SLH-DSA operation cycles | Candidate; multi-PQC area, distinguish from an SLH-only system |
| HORCRUX 2026, https://arxiv.org/abs/2607.13939 | Whole SoC LUT/FF and full SLH-DSA operation kcycles | Additional conditional source; preprint, multi-PQC system, simulation timings |

These are system-level comparators, not four isolated WOTS or FORS engine baselines. FPGA, parameter set, hash, firmware version, measurement method and resource boundary must accompany the table. A lower LUT figure alone cannot establish a better accelerator.

For option A, the current audit does not establish three matching engine baselines. Kumar 2020 provides isolated WOTS reconstruction figures for XMSS/SHA-256, with different chain count and hash from SLH-DSA-SHAKE-128f. No three isolated FORS baselines have been established. Whole-processor resources alongside FORS-only cycles do not fix this mismatch.

## Read-only source search

Lopez 2024 publisher text (https://doi.org/10.1145/3653459) exposes Table 5 with Steel+SHAKE 5611 LUT, 2652 FF. Table 7 gives relative speedups, not absolute latency/throughput. This search did not establish matching absolute operation timings, so it is not counted as an additional complete baseline.

RVSLH institutional record (https://scholars.cityu.edu.hk/en/publications/rvslh-acceleration-of-postquantum-standard-slh-dsa-with-customize/) verifies Artix-7 and RISC-V integration. It does not expose the required resource and operation-time tables. PESA and OSA remain pending full-text evidence. Metadata or an abstract alone is insufficient.

No additional fully verified fifth source was obtained. Two sets of three papers with at most one shared paper require at least five distinct qualified designs. The current evidence does not establish that requirement. HORCRUX 2025 and 2026 are not independent designs for that count.

## Implementation recommendation

Choose B with one accelerator per student's system. Reuse a working CPU/bus platform, DDR controller, DMA and the existing SHAKE backend. Keep one parameter set: SLH-DSA-SHAKE-128f. Implement the accelerator as the contribution and keep the remaining algorithm in C.

WOTS: start with PKFromSig and complete Verify; add PKGen/Sign only after this passes. PKFromSig alone does not accelerate signing. FORS: start with PKFromSig and complete Verify; tree generation/authentication paths needed for Sign add considerably more work. A Verify-only measurement must be compared with Verify, not Sign.

Do not treat DMA overlap as proof of hash pipelining. Document the backend's actual pipeline stages, independent-lane execution and transfer/compute overlap separately. If the supplied SHAKE core has no suitable pipeline, the pipeline requirement needs an explicit implementation decision.

## One-month gates

1. Days 1–3: boot CPU on the actual board, run software-only Verify, test DDR and DMA loopback, confirm SHAKE vectors and interface. If these fail, a one-month integrated delivery is not supported by current evidence.
2. Days 4–10: one-lane engine against C golden vectors, including address encoding and variable chain counts/tree indices.
3. Days 11–17: two lanes, verified buffering and pipeline, DMA input/output, stall and error handling.
4. Days 18–23: firmware offload, complete Verify correctness including invalid signatures, cycle and transfer counters.
5. Days 24–30: place-and-route, board measurements, baseline/one-lane/two-lane experiments, report and slides. Additional modes only if the critical path is already complete.

In the inspected WOTS_Engine directories, rtl and tb currently contain README files; sw contains a README and register header. That supports specification readiness, not a tested RTL/firmware implementation. Other external/platform projects may exist elsewhere and were not established as working board integrations here.

## Reporting boundaries

Report accelerator-only LUT/FF and whole implemented SoC LUT/FF separately, explicitly including or excluding DDR controller, DMA and interconnect. Compare the same full operation externally; compare software-only, one-lane and two-lane versions internally to attribute speedup to the design. Internal variants supplement the three-paper comparison and do not replace it.

The literature path is stronger for B. Three published candidates are available for a qualified system-level comparison; acceptance and comparability are not guaranteed. The stricter requirement for two mostly distinct three-paper sets remains unmet.
