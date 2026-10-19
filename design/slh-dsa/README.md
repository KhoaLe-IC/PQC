# SLH-DSA IP — proposed architecture

This is a functional design for discussion, not a figure extracted from a paper or a verified RTL diagram. Assumed scope: SHAKE-based SLH-DSA supporting KeyGen, Sign, and Verify; the CPU runs the driver, and the IP executes the algorithm. One existing SHAKE256 is shared. Its interface has not been inspected.

- `slh-dsa-detailed.png`: 2200 × 1940 image.
- `slh-dsa-detailed.svg`: scalable vector image.
- `draw.py`: image-generation source.

## How to read it

1. Top: CPU / memory / DMA / accelerator connected within the SoC. AXI is a proposed choice. DMA has separate memory and stream ports; the stream connects directly to the IP.
2. Middle: wrapper, controller, context, algorithm engines, ADRS/hash scheduler, fabric, RAM, and SHAKE adapter. These are functional blocks, not necessarily separate RTL modules. Grouped ports represent engine connections to shared services rather than a linear algorithm flow. Requests/results travel in both directions and require arbitration.
3. Bottom: job-level FSM and algorithm branches. DONE returns to IDLE after acknowledge/clear; ERROR needs recovery. Branches do not specify a cycle-level schedule.

## Items to specify before RTL

- Parameter set: one fixed set or multiple SHAKE sets; do not infer SHA2 support from a SHAKE core.
- Pure SLH-DSA only or also HashSLH-DSA. The diagram illustrates Pure framing. Prehash support requires OID/prehash handling and a decision on whether the IP or host performs it.
- During signing, PRFmsg and Hmsg both read M′; use DMA replay or buffering. Define transfer flow, length, and who triggers the second read.
- Inspect the SHAKE core: I/O, endianness, ready/valid, init/reset, squeeze length, multiple blocks, and padding. Do not assume whether the core handles padding or only provides the Keccak permutation.
- CSR offsets/widths, DMA protocol, RAM partitioning/capacity, ownership, response tags, errors/abort, and TX/DMA completion.
- Secret provisioning and clear/zeroization; side-channel/fault protection is a separate requirement, not established by the diagram.
- Quantify area/latency/power goals. One shared hash core limits resource duplication, but no area or energy measurements exist yet.

## Basis

[NIST FIPS 205](https://nvlpubs.nist.gov/nistpubs/FIPS/NIST.FIPS.205.pdf): §4 hashing/addressing; §5 WOTS+; §6 XMSS; §7 hypertree; §8 FORS; §9 Algorithms 18–20; §10 external framing. NIST specifies the algorithm, not the bus, DMA, SRAM, or RTL partitioning shown here.

The vector image was rendered and visually inspected. The experimental archify viewer failed layout validation and was not delivered as a validated product; its JSON source is only an overall experiment.
