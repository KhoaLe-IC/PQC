# CSEM secure-boot report — conditional system reference

Title: Resilient cryptography for Internet of Things devices. Authors: S. Fatnassi, J. Belloy, F. Valencia, L. Meier, D. Vizár.

[Institutional full text](https://yoda.csem.ch/server/api/core/bitstreams/b397b07c-983b-4c03-bd59-b4366c880a8a/content) · DOI printed in report: 10.83152/csem-23.

Document type: short institutional research report, not verified as a peer-reviewed accelerator paper. Keep outside the qualifying paper count.

The technical approach describes an Artix-7 slice-based Keccak accelerator configured by RISC-V via APB, with DMA data transfer. One permutation takes approximately 1600 cycles. Full SPHINCS+ verification speedup is reported as 6.7× for 128s; the 10.9× figure combines acceleration with C9 parameters. Reported boot time changes from about 4.1 s to 0.38 s. Do not attribute the C9 gain solely to hardware.

The report states about 28 kGE unprotected and 74 kGE masked. It does not establish the process, synthesis boundary and FPGA resource mapping needed to compare those areas with Artix-7 LUT/FF results. No LUT, FF, BRAM, DSP or full FORS/WOTS-only latency is provided.

Useful lessons: hash offload inside a real CPU boot workflow, separating APB control from DMA transfer, and distinguishing hash/verification/boot latency. A register-level implementation specification was not supplied in this document. Both WOTS and FORS execute within SPHINCS+ firmware; this report does not prove independent WOTS/FORS engines.
