# SLH-DSA job FSM and operation workflows

Design note — 2026-10-15. Target: SLH-DSA-SHAKE-128f.

## Purpose and status

The architecture diagram separates **job states** from **operation actions**. A workflow box is not a new RTL module, nor necessarily one RTL state. Each box identifies the action, its owner and its exit condition. The controller may use multiple internal states to implement one action.

This is a functional integration baseline. Component verification comes first; scheduling changes follow measured latency, utilization and stalls. The figure does not establish achieved performance, concurrent DMA capability or standards compliance.

## Reading the job FSM

| State | Owner/action | Exit condition |
|---|---|---|
| IDLE | Top Controller accepts a new job when ready | START accepted |
| CHECK/LOAD | Validate job fields; acquire required key/context; latch operation | Required context ready and job accepted for execution |
| EXECUTE | Dispatch exactly one selected workflow | Workflow computation complete and all generated output is retained or accepted |
| FINISH I/O | Settle remaining IP-side input/output and pending requests | Required transfers settled; no unaccounted output or work remains |
| DONE | Latch completion and result until acknowledged | Host acknowledge/clear |
| ERROR | Latch fault; stop new work; coordinate recovery | Outstanding activity resolved and defined recovery completed |

START, readiness, completion and acknowledge are proposed semantic events; exact RTL ports and CSR bits remain to be specified. Reset must initialize controllers and interfaces before accepting a job. Clearing an error flag alone is not sufficient to recover a stalled engine or outstanding transaction.

IP completion and DMA completion are different. The host checks relevant DMA completion before consuming output in system RAM. The IP cannot infer final system-memory commitment solely from accepting its last TX stream beat.

## KeyGen workflow

1. **Prepare key material — Top Controller/context storage.** Acquire SK.seed, SK.prf and PK.seed, each 16 bytes. Randomness generation/provisioning remains to be specified. Exit when required seed context is valid.
2. **Generate top root — XMSS, WOTS and shared hash service.** Top Controller selects the top hypertree layer; XMSS generates its height-3 tree using WOTS leaves. Exit when the 16-byte PK.root is ready. KeyGen does not need to construct every hypertree layer.
3. **Assemble keys — Top Controller/wrapper.** Serialize SK.seed || SK.prf || PK.seed || PK.root (64 bytes) and PK.seed || PK.root (32 bytes). Exit only when required output bytes are accepted or safely retained for later transmission. Physical key export/access policy remains open.
4. **Return to job FSM.** FINISH I/O settles pending output; DONE records completion.

## Sign workflow

1. **Generate R — Message Processing.** With SK.prf and the chosen opt_rand policy, consume the first formatted-message pass and request PRFmsg through the shared hash service. Exit when the 16-byte R is ready. Message absorption may proceed as RX bytes arrive if the adapter supports it.
2. **Replay and compute digest — host/Top Controller/Message Processing.** Top requests replay through the wrapper/status contract; the host configures the second DMA pass. Message Processing computes Hmsg using R, public-key context and the same formatted message. Exit after digest extraction provides md, idx_tree and idx_leaf. Hmsg output is 34 bytes; md includes unused padding bits and must be interpreted according to the algorithm, not as an arbitrary byte-aligned FORS message.
3. **FORS signature and public key — FORS Engine.** Use md and address context to produce the FORS signature and its public key. Separate tree control does not imply a separate SHAKE core. Exit when the FORS public key is valid and generated signature elements remain accounted for in buffers or accepted transfers.
4. **Hypertree signing — Top Controller → XMSS → WOTS.** The Top Controller schedules 22 layers, updates layer/tree/leaf context, and passes each layer's root onward. XMSS controls one height-3 tree operation and invokes WOTS. Exit after all required signature elements are produced; pending TX may still require FINISH I/O. Total signature length is 17,088 bytes, not a requirement to allocate a full-signature internal buffer.

The main dependencies are R → Hmsg → FORS public key → hypertree. One shared SHAKE services one request at a time. Output transfer can potentially overlap later computation, but independent simultaneous hash execution is not assumed.

## Verify workflow

1. **Parse R and compute digest — wrapper/Message Processing.** Receive the 16-byte R from the signature and the formatted message; compute Hmsg and extract indices. Input serialization order must allow this or provide buffering. No PRFmsg is used to regenerate R.
2. **Reconstruct FORS public key — FORS Engine.** Consume md and FORS signature elements. Exit when candidate FORS public key is ready.
3. **Reconstruct top root — Top Controller → XMSS → WOTS.** Reconstruct across 22 layers using signature elements, address context and the current root/message value. Exit when candidate top root is ready.
4. **Compare and report — Root Comparator/Top Controller.** Compare candidate root with PK.root. A completed mismatch is VERIFY_OK=0 with a valid result; it is not an execution fault. Malformed-input handling requires a defined policy. Verify does not require a TX payload in the current proposal.

## Interface and memory responsibilities

| Boundary | Contract to specify |
|---|---|
| Top ↔ engine | Command acceptance, input/context snapshot, busy/completion, faults |
| Engine ↔ hash service | Opcode, operand source/length, ADRS snapshot, owner, result acceptance |
| Engine ↔ local memory | Read/write requests, addresses, arbitration, responses and ownership |
| DMA ↔ wrapper | AXI4-Stream ready/valid, framing, byte enables and last-beat semantics |
| Wrapper ↔ job control | START, status, replay request/acknowledge, completion and abort |

The requester retains unaccepted commands/data. A producer retains valid output under backpressure. Hash results must return to the accepted request owner. Exact port names, widths, FIFO depths and timeout policies are not finalized.

Shared SRAM/BRAM holds intermediate nodes and staged data. Key/job-state storage is a logical responsibility implemented with registers and/or RAM. Engines own their mutable ADRS and local counters; Top owns job and hypertree sequencing. Buffer lifetimes must prevent overwrite before consumption.

## Overlap and measurement

CHECK/LOAD does not inherently require complete message buffering. EXECUTE may include RX and TX. FINISH I/O waits for remaining transfers rather than starting all output only afterward. These are intended semantics; ordered output, DMA concurrency and backpressure support must be verified.

Instrument context ready, R ready, replay request/first accepted beat, digest ready, FORS completion, hypertree completion, last TX acceptance, IP done and relevant DMA done. Count hash utilization, request gaps, memory waits and stream stalls. Overlapping counters are not additive components of latency.

Compare the correct baseline against controlled scheduling variants on the same configuration. Do not label the FSM optimal before those results exist.

## Supervisor discussion

Explain: “The upper row is the job FSM. Lower rows expand what EXECUTE does and name the responsible modules. They express dependencies, not a fully serialized transfer schedule. I will verify component behavior first and then measure whether overlap reduces end-to-end latency.”

Ask which dependency or wait is considered unnecessary and identify whether the concern refers to algorithm work, transfer scheduling or implementation overhead.
