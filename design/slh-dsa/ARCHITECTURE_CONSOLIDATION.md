# Architecture consolidation — 2026-10-11

## Scope and agreed baseline

The accelerator implements SLH-DSA hardware; the CPU runs the driver, configures jobs/DMA and handles status and replay. The SoC is its integration/test platform. The user has an existing third-party SHAKE256 IP; its exact behavior and ports remain unverified. Separate FORS and XMSS tree controllers have supporting datapaths and share one SHAKE core. Independent controllers do not imply simultaneous hash execution.

The user accepted the protocol recommendation after the AXI discussion:

| Path | Protocol |
|---|---|
| CPU to accelerator CSR | AXI4-Lite |
| CPU to DMA CSR | AXI4-Lite |
| DMA MM2S to accelerator RX | AXI4-Stream |
| Accelerator TX to DMA S2MM | AXI4-Stream |
| DMA to system RAM | AXI4 memory-mapped |

The system interconnect therefore carries memory and control interfaces; it is not exclusively AXI4-Lite. Internal engine/hash/memory interfaces need not use AXI. Protocol selection is a baseline, not proof of optimal area, power or latency. Reference: AMD AXI DMA PG021, Core Overview, https://docs.amd.com/r/en-US/pg021_axi_dma/Core-Overview . CPU instruction/data interfaces depend on the selected CPU/platform.

## Functional organization and implementation status

- Top Controller: operation dispatch, hypertree scheduling, job state, overall completion and error coordination.
- Message Processing: Pure framing, PRFmsg/R for Sign, Hmsg for Sign/Verify, digest/index extraction. Sign's two passes require identical message/context.
- JOB / I/O POLICY: functional view of replay/I/O coordination. AI recommendation is implementation inside Top Controller, with stream handshake logic in the wrapper. It is not a confirmed standalone RTL module. Its drawn links are functional control relationships.
- FORS/XMSS/WOTS: engine control and supporting datapaths. XMSS invokes WOTS; engine-local mutable ADRS is captured with each shared hash request.
- Hash formatter: constructs opcode-specific hash input bytes.
- SHAKE adapter: initializes independent hashes, translates the formatter interface to the existing core protocol, and sequences input/output. Core inspection determines padding ownership and whether a sponge wrapper is needed. No finalized RTL interface is claimed.
- Key/job-state storage: logical view of key, parameter and working-state storage. Final register/RAM placement and access rights remain open. Mutable ADRS resides with engines, not in a single shared mutable address register.
- Local RAM/memory service: shared operand, node, authentication path and stream staging storage; detailed ports, capacity and lifetimes remain open.
- Root comparator: candidate root versus PK.root; Top Controller consumes valid/equality for Verify status.
- SoC wrapper: AXI4-Lite register access, AXI4-Stream RX/TX, framing, status and optional IRQ.

Firmware starts the second MM2S pass on a replay request. The IP does not program DMA registers. Output use requires relevant DMA completion as well as IP completion; Verify needs input consumption and result status but no mandatory TX payload. Invalid signatures are distinct from execution faults.

## Diagram and remaining work

Primary artifact: ../../design/slh-dsa/diagrams/current/SLH_DSA_Accelerator_SoC_Single_Page.drawio . SoC left, expanded IP right, job FSM below both. Wider routing corridors and larger labels are retained. Blocks describe functions; not every box is a separate RTL module. FSM shows the job lifecycle, not all algorithm states.

Still specify parameter set, operation scope, Pure/HashSLH-DSA, widths, address map, stream segment ordering, TLAST/TKEEP semantics, stalls, DMA replay/completion, clocks/reset, RAM and security requirements. Inspect the SHAKE IP before fixing the adapter. No RTL functionality, performance or standards compliance is established by the diagram.

## Controller revision

The user approved distinct KeyGen, Sign and Verify sequences beneath the shared job lifecycle. Updated the primary diagram accordingly. JOB/I/O Policy is now removed as a separate box; its responsibilities belong to Top Controller. The earlier bullet describing its logical box is historical. One controller module with a latched operation is proposed, while FORS and XMSS retain their engine controllers. The common EXECUTE→FINISH I/O arrow summarizes completion of the expanded selected sequence; it is not an additional bypass. An invalid signature follows normal Verify result completion; execution faults follow ERROR/recovery. Detailed algorithm FSMs remain unimplemented.
