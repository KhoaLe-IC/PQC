# GMU integration and specification reference

[Primary report](https://cryptography.gmu.edu/athena/PQC/report/GMU_PQC_2020_SW_HW_v1.pdf)

Study sections 4.2–4.4 and Figures 1–2 for a ZCU102 CPU/FPGA test platform: ARM Cortex-A53, AXI DMA, input/output FIFOs, AXI Timer and adjustable accelerator clock. This is relevant to writing the interface and measurement sections of your specification.

Do not count this report as an implemented WOTS/FORS SoC baseline: its SPHINCS+ row cites an external HLS design. Its demonstrated software/hardware co-designs concern other PQC algorithms. The general DMA test platform does not prove that SPHINCS+ was integrated and measured on that platform.

This is a supplementary interface/methodology reference. It does not replace a WOTS/FORS algorithm-specific implementation specification.

## Formal interface specification

[PQC_HW_API.pdf](../../../../WOTS/Implementation_Reference/GMU/PQC_HW_API.pdf) is the authors’ actual hardware API specification, covering compliance, ports, transfer protocol and timing. Read it beside report section 4.4. It is generic PQC interface documentation; it is not a WOTS/FORS-specific SoC spec and does not establish DMA/DRAM support in any WOTS/FORS paper.
