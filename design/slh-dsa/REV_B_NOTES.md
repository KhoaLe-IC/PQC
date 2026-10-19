# SLH-DSA architecture Rev. B

Image: `slh-dsa-revised.png` (2600 × 2370). Vector: `slh-dsa-revised.svg`. Generation source: `draw_revised.py`.

This revision replaces the selected version for architecture discussion; it does not modify or validate any RTL. The SVG was rendered to PNG and inspected after layout corrections.

## Changes after review

- Separated the control plane and datapath; FSMs issue commands, while the auxiliary datapath performs base-w/checksum, digest extraction, node ordering, and signature capture.
- Added a shared tree controller for FORS/XMSS; hash command ownership and one request in flight.
- Drew context/ADRS → formatter, RX M′ → formatter, chain data feedback, root → comparator, and operand/result paths through the memory fabric.
- Added a root comparator, signature/message front-end, memory controller, and staging for WOTS endpoints/FORS roots.
- The main message resides in SoC memory. The IP reports replay requests through CSR/IRQ; firmware reads status and starts the second DMA pass. The IP is not assumed to control DMA itself.
- IP_DONE requires computation to finish and TX data to be accepted; the driver additionally checks DMA completion before output memory is usable. For Verify without mandatory TX payload, completion depends on input/verification completion.
- Identified seeds/addrnd provisioning, deterministic opt_rand, error/recovery, and clear/reset policy.

## Connection conventions

`C` ports group control and completion signals connected to the control plane; they are not a new physical bus or a specified protocol. The memory fabric represents memory requests/responses and access ownership; a general-purpose crossbar is not required. Crossing data paths without junction dots use white gaps to distinguish separate connections.

Context load/save and latching PK.root from context for the comparator are represented by grouped connections/captions; every wire is not drawn across the entire diagram. The SoC RX/TX endpoint is the datapath front-end. This is a multipart functional diagram, not a netlist or pin-level schematic.

## Remaining limitations

The actual SHAKE256 interface, parameter set, CSR map, memory capacity/ports, stream packet order, and clock/reset must be finalized before RTL. Pure framing is illustrated; 0 and |ctx| in the expression are prefix bytes, not character strings. Message/context remain stable during replay; the front-end reconstructs identical M′ for both passes. Every F chain step starts a new hash, not a continuation of the previous sponge state.

The randomness source and cryptographic-module boundary are unresolved; the figure assumes no internal TRNG and proves neither FIPS validation nor side-channel protection. Key export illustrates a functional interface; export permissions/provisioning must be specified for the system.

References: SPHINCSLET Fig.1/Fig.3/§5.2, Huang Fig.3–5, Jang Fig.7–9; algorithm checked against FIPS 205. Core count, firmware replay, and the specific organization are project proposals.
