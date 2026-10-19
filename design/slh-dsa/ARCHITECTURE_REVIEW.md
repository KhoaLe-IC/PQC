# Review of the selected SLH-DSA IP architecture

Date: 2026-10-06. Subject: `slh-dsa-selected.svg`, source `draw_selected.py`.

## Conclusion

The overall framework can remain: host CPU, DMA, wrapper, hierarchical FSMs, shared hash datapath, internal SRAM/BRAM, and WOTS chain feedback. The drawing is reasonable as a functional architecture but is insufficient as an RTL wiring document. Missing paths or descriptions below are documentation gaps, not evidence of errors in implemented RTL. The user's SHAKE256 core has not been verified; no synthesis, timing, area, or energy results exist for this architecture.

## Priority changes

| Priority | Observation in the diagram | Concrete proposal |
|---|---|---|
| Before RTL | Context/ADRS connects to FSMs and the adapter through commands, but operand paths to the formatter are missing. | Draw `context/ADRS → formatter`; define a hash descriptor with opcode, input/output lengths, source/destination, and a latched ADRS. Distinguish control from payload. |
| Before RTL | The RAM fabric has data paths, but explicit controller address/read/write paths are missing. | Add memory control and FSM request/response interfaces; define RX, TX, and hash access rights. This can reside in the fabric without a new general-purpose bus. |
| Before RTL | FSMs are assigned base-w, parsing, and signature capture, but their implementing datapath is unclear. | Identify where base-w/checksum, digest/index extraction, left/right node selection, signature parse/pack, and root comparison reside. These may be small logic within existing blocks rather than separate modules. |
| Before RTL | RESULT is shown as hash output; VERIFY_OK appears only as status. | Add candidate root + PK.root → comparator → verification result; assert result valid only after length checks and verification completion. Distinguish invalid signatures from bus/DMA errors. |
| Before RTL | The `addrnd/opt_rand` source is missing. | Define KeyGen seed inputs, deterministic/hedged signing, and the randomness source at the cryptographic-module/SoC level. Do not automatically add an internal TRNG. Arbitrary CPU-provided seeds do not establish FIPS module compliance. |
| Before RTL | Signing needs two M′ passes, but DMA replay has no contract. | Choose message replay from SoC RAM to avoid internal RAM scaling with message length, if requirements permit. Define the replay descriptor/command and whether firmware or hardware starts pass two. M/ctx must remain stable across both passes. Verify needs signature R before Hmsg; define the loading order of PK, R, message, and remaining signature. |
| Before RTL | Signature parse/pack lacks dedicated memory/TX connections; feedback shows only hash results. | Define `R || SIG_FORS || SIG_HT` ordering, offsets/counters, and WOTS/FORS/auth-path capture. TX must retain data during stalls. A WOTS chain may take zero steps: capture/bypass must not depend solely on hash_done. |
| Before RTL | BRAM size/ports and the storage schedule for WOTS pk/FORS-root compression are unresolved. | Define a memory map and buffer lifetimes. With one core and no sponge-state save/restore, completing chains then buffering `len*n` bytes for T_len is a simple option. FORS roots also need staging or another verified schedule. Do not assume T_len can retain a partial absorb state while the same core performs F/PRF. |
| Before RTL | Command/result ownership rules are missing. | Initially propose one hash request in flight; latch owner/descriptor/ADRS on acceptance and retain results until consumed. Define the active FSM and RAM ownership. Multiple-request schedulers/tag queues are unnecessary without an overlap requirement. |
| Before RTL | The job FSM has only Load/Execute/Drain/Done. | Define IDLE, CHECK/LOAD, EXECUTE, DRAIN, DONE, ERROR/recovery, START while busy, status clearing, reset/abort, and stream errors. The IP cannot infer DMA commitment to RAM without notification; the driver must combine IP and DMA completion. |
| Before integration | CPU → DMA CSR, IRQ, and clk/reset are unclear. | Draw the DMA control slave separately from the memory master and RX/TX streams. Show IRQ or specify polling; determine clock domains. Add CDC only if clocks differ, according to the actual interfaces. |

## Two common misunderstandings

1. **Local feedback feeds data back; it does not preserve SHAKE state.** Each F in a chain needs a new SHAKE computation on `PK.seed || ADRS_j || previous_value`, with ADRS updated for step j. The adapter/core must start the new hash correctly.
2. **An FSM does not replace supporting datapath logic.** An FSM issues controls; logic/registers are still needed to extract digest bits, calculate checksums, order nodes, store/capture signatures, and compare roots. The diagram may group them but must declare them clearly.

## Reducing resources without duplicating cores

Propose sharing a TreeHash/auth-path controller between FORS and XMSS, with different height/index parameters and leaf callbacks. SPHINCSLET §5.2 describes a parameterizable Merkle tree FSM for both. The WOTS+ controller serves XMSS leaf generation; the FORS controller serves FORS leaf generation. With one SHAKE core, start with a verifiable sequential schedule; actual area savings from shared tree control must be measured after synthesis.

Do not describe the hash-input formatter as handling every opcode with one formula: PRFmsg/Hmsg do not use ADRS and have different prefixes from F/H/T_l/PRF. Provide an opcode format table from FIPS 205 §11.1. Changing ADRS type must clear the final address fields according to §4.3.

## Decisions to finalize

- Specific SHAKE parameter set; fixed or selectable. SHAKE256 alone does not select 128/192/256.
- Pure SLH-DSA only or also HashSLH-DSA; who constructs M′. IP-generated Pure framing requires the domain byte, context length, and context per §10.
- Actual SHAKE interface: full XOF or permutation, width/endianness, block boundaries, padding, absorb/squeeze, final partial word, reset, and latency.
- CSR map, byte counts, buffer layout, stream framing, backpressure, status/error semantics, and DMA replay contract.
- Key-read permissions and zeroization policy for RAM, registers, FIFOs, and the core; the diagram proves no side-channel/fault resistance.

## Verification once RTL exists

Check primitives against the FIPS 205 reference, then WOTS/FORS/XMSS and complete KeyGen/Sign/Verify. Important cases: empty/block-crossing messages, context framing, zero-step WOTS chains, wrong signature lengths/contents, RX/TX stalls, two-pass replay, consecutive jobs without stale ADRS, and reset/error recovery. Only then evaluate latency including RAM/adapter/DMA, utilization, RAM footprint, and area/timing on the selected target.

## Evidence and limitations

- [NIST FIPS 205](https://nvlpubs.nist.gov/nistpubs/FIPS/NIST.FIPS.205.pdf): §4.3 ADRS clearing; §5 WOTS chains/checksum; §6–8 tree/signature operations; §9 Algorithms 18–20 and randomness; §10 external framing; §11.1 SHAKE input formats. This specifies the algorithm, not bus, DMA, or CSR.
- `2025_Deshpande_SPHINCSLET_Area_Efficient_Accelerator_SPHINCS+.pdf`: Fig.1, Fig.3, §5.1, and §5.2. The text confirms BRAM-backed hash operations, chain iterations, and a parameterizable Merkle tree FSM. The drawing's single-SHAKE-core architecture is a project adaptation, not a reported paper result.
- `An-Efficient-and-Reconfigurable-Post-Quantum-Crypto-Processor-for-SPHINCS.pdf`: §III.A, Fig.3–5, control/hash-input/memory/signature-generation organization. Do not assume its interfaces or performance carry over.

This review preserves the existing figure to distinguish the architecture under evaluation from the later revision.
