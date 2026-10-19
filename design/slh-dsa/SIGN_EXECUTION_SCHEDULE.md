# Signing execution schedule: discussion proposal

This is a qualitative schedule for SLH-DSA-SHAKE-128f, not measured cycles or verified RTL behavior. Column widths do not represent execution time. The current baseline has one shared SHAKE256 core and one hash request in flight. CPU manages DMA and replay.

## A. Strictly sequential interpretation to avoid

| Activity | Load | Compute R | Replay/load | Compute Hmsg | FORS | Hypertree | Output transfer |
|---|---|---|---|---|---|---|---|
| DMA RX | Entire first pass | Idle | Entire second pass | Idle | Idle | Idle | Idle |
| Shared hash service | Idle | PRFmsg | Idle | Hmsg | FORS requests | XMSS/WOTS requests | Idle |
| DMA TX | Idle | Idle | Idle | Idle | Idle | Idle | Entire signature |

This interpretation requires enough message/output storage. It is not a necessary consequence of the job FSM and is not the selected implementation.

## B. Proposed overlap, subject to implementation checks

| Activity | Setup | First message pass | Replay setup | Second message pass | FORS signing | Hypertree signing | Finish |
|---|---|---|---|---|---|---|---|
| DMA RX | Driver configures transfer | Feed message/context | Driver restarts MM2S | Feed identical message/context | Additional input if specified | Additional input if specified | Complete required RX |
| Shared SHAKE service | Initialize request | PRFmsg absorbs incoming bytes; finishes R | Initialize Hmsg | Hmsg absorbs incoming bytes; finishes digest | FORS PRF/F/H/T requests | XMSS/WOTS PRF/F/H/T requests | Finish outstanding request |
| Controller | Validate descriptor; latch mode | Track first pass | Request replay; await readiness | Extract md/tree/leaf when digest is ready | Coordinate FORS | Iterate 22 XMSS layers | Check completion conditions |
| DMA TX | Prepare receive buffer | No signature output yet | R may be staged | R may be transferred if output protocol permits | Transfer completed R/FORS prefix if producer supports ordered streaming | Transfer completed XMSS signature portions | Drain pending output |
| Local buffering | Load key/context | RX FIFO or bounded staging | Retain R/context | RX FIFO or bounded staging | Tree scratch + bounded TX staging | Tree scratch + bounded TX staging | Retire/clear job data |

DMA TX overlap is a proposal, not an established engine capability. Engines must emit signature elements in serialization order or buffer/reorder them. If the output consumer stalls, the producer must retain data and apply backpressure. Do not assume DMA TX can run concurrently with DMA RX without checking the selected DMA.

## Algorithm dependencies

```mermaid
flowchart LR
    P1[First pass: PRFmsg] --> R[R ready]
    R --> P2[Second pass: Hmsg]
    P2 --> D[Digest and indices ready]
    D --> F[FORS signature and public key]
    F --> X[Hypertree: 22 XMSS layers]
    X --> C[Computation complete]
```

This shows dependencies of the main results. FORS output transfer may overlap later computation; it does not mean a single SHAKE core executes FORS and XMSS hashes simultaneously. Some implementation-specific preparatory work may be possible earlier, but is not scheduled here.

## Intended meaning of top-level states

- CHECK/LOAD: validate configuration and acquire context required to start; do not inherently require full-message buffering.
- EXECUTE: run the selected algorithm, with DMA RX/TX and buffering active when permitted.
- FINISH I/O: wait for outstanding work/output to settle; do not postpone all output until this state.
- DONE: latch job status after the defined IP completion condition. Driver also checks relevant DMA completion before consuming host output memory.
- ERROR: stop issuing new work and perform defined recovery; ordinary backpressure is not an error.

These are proposed state semantics. Streaming support, transaction completion conditions and abort behavior remain to be implemented and verified.

## Where delay can come from

1. Waiting for a complete message before starting absorption.
2. Waiting for the complete signature before starting TX.
3. Firmware latency between first and second message passes.
4. RAM read/write overhead and formatter gaps between hash requests.
5. Shared-core contention: only one hash request in flight.
6. DMA/system-memory bandwidth and output backpressure.
7. Necessary dependency chains, including successive WOTS chain steps.

Overlap helps only when independent work exists and the relevant resources can operate concurrently. No numerical speedup is claimed. Measure stage durations and overlapping intervals; adding their durations directly would double-count overlapped work.

## Discussion with supervisor

Show the current FSM beside schedule B. Ask which wait or dependency is problematic. Distinguish a diagram ambiguity from an actual implementation bottleneck.

Next verification work: characterize SHAKE request/absorb/squeeze timing; define input framing and DMA replay; define ordered signature emission; choose bounded buffer sizes; then collect hash utilization, request gaps, transfer stalls, replay delay and complete signing latency from simulation. Do not promise a latency before these inputs are known.
