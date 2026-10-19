# SLH-DSA — diagrams following the sketch layout

This is the post-review functional architecture, arranged according to the user's reference sketch. It is neither a figure copied from a paper nor a verified RTL diagram.

1. [IP overview](01-ip-overview.svg): controller on the left; datapath at the upper right; internal bus in the middle; context/shared memory below the bus; wrapper at the bottom. Connections at the datapath boundary represent grouped ports; figure 02 shows their internal endpoints.
2. [Datapath](02-datapath.svg): prefix/ADRS inputs, message streaming, hash adapter/core/result, local chain feedback, auxiliary logic, memory fabric, and comparator. The control port lists signal groups to blocks; it is not a newly specified bus.
3. [Controller and FSM](03-controller-fsm.svg): IDLE → CHECK/LOAD → EXECUTE → DRAIN → DONE → IDLE loop, ERROR/recovery branch, subcontrollers, and shared tree/hash services. Errors in active states must also lead to ERROR; only one illustrative branch is drawn to avoid overlapping wires. DRAIN may not need to wait for TX for Verify without output payload.
4. [SoC](04-soc.svg): CPU/program/data memory above the system interconnect; DMA and IP below; RX/TX streams directly connect DMA–IP.

Each figure has a PNG with the same basename. Generation source: `../draw_structural.py`.

One SHAKE256 and one hash request in flight are selected; firmware handles replay requests and starts the second MM2S pass. Shared SRAM stages WOTS endpoints before T_len and FORS roots before T_k. F iterations start new hashes, not reuse of earlier sponge state. These are project choices; paper performance is not inferred.

The SHAKE interface, parameter set, CSR/memory map, RAM capacity/ports, endianness, reset/abort/zeroization, and security/module boundary remain unresolved. Seeds/addrnd sources are not assumed to be an internal TRNG. A common clock/reset is an initial proposal; different clocks require defined CDC handling. Crossings without junctions do not indicate electrical connections.

Each figure was rendered and visually inspected. Architecture references: SPHINCSLET, Huang, Jang, and `../ARCHITECTURE_REVIEW.md`.
