# SLH-DSA IP — functional inputs, outputs, and interfaces v0.1

Date: 2026-10-07. Status: **proposal for joint review**, not a finalized RTL port list or register specification.

## 1. Scope and choices

The user selected two separate tree-processing controllers for FORS and XMSS, with the engines' own datapaths, as the baseline. One shared SHAKE256 is currently assumed. Its interface has not been inspected. Do not replace the selected two controllers with shared TreeHash.

The following are new proposals, not presumed user approvals:

- Engines receive command descriptors and return completion; long data resides in internal RAM and is identified by buffer references.
- Key/parameter context is loaded for a job and remains stable until it ends; descriptors reference the context rather than retransmitting the entire key.
- The top controller contains the hypertree scheduler. Message Processing, parser/packer, ADRS, and comparator are functional responsibilities; RTL may be combined after interfaces are finalized.
- One host job is active, and the backend accepts one hash request at a time. The two tree controllers have separate contexts; overlap scheduling is unresolved. Two controllers do not imply two simultaneous hashes.
- Pure SLH-DSA is the illustrative case. Prehash, parameter set, port widths, clock/reset, CSR offsets, and memory map remain open.

## 2. Data is different from physical ports

`SK.seed`, `PK.seed`, `ADRS`, and `sig_ref` here describe information an engine needs, not a requirement for a separate port per field. Context registers, RAM, or descriptors may supply them.

| Name | Algorithmic meaning / size |
|---|---|
| `n` | Byte count of secret seed, public seed, randomizer, and node; parameter-set dependent |
| `ADRS` | 32-byte string for SHAKE variants; FIPS 205 field encoding |
| `md` | FORS digest portion; k × a used bits stored in ceil(k × a / 8) bytes |
| `idx_tree` | Lowest-layer XMSS tree index; h − h′ used bits after masking |
| `idx_leaf` | Lowest-layer leaf/keypair index; h′ used bits after masking |
| `wots_message` | An n-byte value such as FORS public key or a lower-layer root, not the entire user message |
| `sig_wots` | len × n bytes |
| `sig_fors` | k × (a + 1) × n bytes |
| `sig_xmss` | (len + h′) × n bytes |
| `sig_slh` | (1 + k × (a + 1) + h + d × len) × n bytes |

RAM/stream/hash transport width does not follow from these sizes. `n bytes` does not imply an n-byte parallel port.

## 3. Proposed common interface conventions

### 3.1 Engine command / completion

Propose two communication directions per engine:

```text
Caller → Engine: cmd_valid, cmd_ready, cmd_payload
Engine → Caller: rsp_valid, rsp_ready, rsp_payload
```

- Accept a command only when `cmd_valid` and `cmd_ready` are both 1 at the clock edge. The caller holds payload stable while valid=1, ready=0.
- The engine holds response and payload stable until accepted. Optional `busy` is status, not a handshake replacement.
- Propose one unfinished command per engine; accept the next only after the previous response is accepted. Overlap requires an intentional rule change.
- `cmd_payload`: operation, immutable context reference, input/output/scratch references, indices, and required address fields.
- `rsp_payload`: status, output references/byte counts, and small values if register return is selected. Operation names, packing, and bit widths remain provisional.
- Return success only after output is ready and engine RAM writes are acknowledged. Engine completion does not mean DMA has transferred output to SoC memory.
- Specify `clk`, reset polarity/synchronous behavior, abort, and zeroization before RTL. Do not assume separate pins for every module yet.

### 3.2 Buffer references and context

Propose `buffer_ref = {local_offset, byte_length}` in internal RAM. `scratch_ref` identifies the engine's permitted region; capacity must be checked. `context_ref` identifies loaded key/parameter context protected from overwrite.

Internal RAM addresses differ from SoC physical memory addresses. WOTS/FORS/XMSS engines do not use local references to access DDR or control DMA themselves. The wrapper/driver/front-end loads and exports data.

Context includes parameter set, SK.seed/SK.prf when required, PK.seed/PK.root, mode, and job information. Mutable FORS/XMSS/ADRS registers must belong to separate engine contexts; do not use one mutable ADRS shared by both controllers under interleaved scheduling.

### 3.3 Hash service

Propose descriptor-based requests/responses with input/output bytes transported over multiple beats:

```text
Client → Hash service: hash_req_valid/ready, hash_req
Hash service → Client: hash_rsp_valid/ready, hash_rsp
```

`hash_req`: primitive opcode, context reference, ADRS snapshot if applicable, payload source, payload byte count, output destination, and output length. Define the message stream source; do not use a fictitious local_ref for SoC memory.

The hash command/arbiter selects a client and retains ownership through request completion, including output consumption and destination writes where applicable. Do not interleave input bytes from different requests. While the backend is busy, clients hold requests or wait; do not overwrite an executing descriptor/ADRS.

Proposed primitive opcodes: `PRF`, `F`, `H`, `T_L`, `PRFMSG`, `HMSG`. Chain iteration belongs to the WOTS controller here; an autonomous chain command in the core is not assumed.

### 3.4 Memory service

```text
Client → Memory controller: mem_req_valid/ready, mem_req
Memory controller → Client: mem_rsp_valid/ready, mem_rsp
```

Requests contain read/write, local address, write data, and byte enables. Responses contain read data or write acknowledgement and error status. Beat width, alignment, and outstanding count remain unresolved; one request in flight on a shared service port is a possible starting point. The memory controller retains owner information when returning responses. Do not assume every controller may access every buffer.

Clients: wrapper RX/TX, Message Processing/parser/packer, WOTS/FORS/XMSS engines, and the hash service for operand reads/result writes. Priority/progress rules must prevent one owner waiting for RAM while another holds resources it cannot release.

## 4. Top SLH-DSA controller + hypertree scheduler

**Receives from wrapper:** job operation (KeyGen/Sign/Verify), key/parameter context, message/context length, input/output capacities, and deterministic/hedged Sign mode. Message transfer/replay is contracted through the front-end and driver; engines do not fetch SoC memory themselves.

**Sends:** commands to Message Processing, FORS, and XMSS; parser/packer enable; comparator enable; replay/status events to the wrapper. XMSS calls WOTS in this proposal to preserve clear ownership; top does not concurrently issue another WOTS command while XMSS uses it.

**Receives back:** engine completion, FORS pk, XMSS root, I/O progress/errors, and comparator result.

**Returns to wrapper:** busy, IP completion, operation status, replay request/phase, output length, and Verify result valid/ok. An invalid signature is an algorithmic false result, distinct from command, bounds, transport, or engine faults.

The hypertree scheduler uses idx_tree/idx_leaf/layer to call XMSS across layers and passes the lower-layer root as the next layer's n-byte message. KeyGen needs only the highest-layer tree root; it does not run FORS.

## 5. Message Processing

**Commands from top:** `SIGN_PREP` or `VERIFY_PREP` (provisional names), parameter/key context, ctx bytes/length, message byte count, input phase/source. Verify needs n-byte R extracted from the signature before Hmsg. Sign needs SK.prf and opt_rand; randomness source/module boundary remain unresolved.

**Input data:** M and ctx; R for Verify; key fields through context. Propose that the front-end constructs Pure M′ = byte(0) || byte(ctx_length) || ctx || M, with valid ctx_length. If the caller supplies M′ already framed, define a distinct mode/interface to avoid prefixing twice.

**Calls:** `PRFMSG` for Sign's R; `HMSG` for Sign/Verify's digest. Sign processes two M′ passes: report replay after PRFmsg, then wait for the front-end/driver's second pass. Both must use identical M/ctx. Verify does not generate R and needs only one M′ pass for Hmsg.

**Outputs:** R, md, idx_tree, idx_leaf with valid/completion/status; store in context/RAM and return references to top. Use outputs only after extraction/masking finishes. FORS receives md; its address uses tree/keypair indices; the hypertree scheduler receives indices for the lowest XMSS layer.

## 6. FORS engine — separate tree controller

| Proposed command | Inputs | Outputs |
|---|---|---|
| `FORS_SIGN_PK` | md_ref; SK.seed/PK.seed through context; FORS address fields; sig_dst, pk_dst, scratch_ref | SIG_FORS in RAM; n-byte FORS pk; completion/status |
| `FORS_PK_FROM_SIG` | md_ref, sig_fors_ref; PK.seed; FORS address fields; pk_dst, scratch_ref | n-byte candidate FORS pk; completion/status |

`FORS_SIGN_PK` is a combined design operation: generate the signature and corresponding pk so top can proceed with the hypertree. It is not claimed to be a standard primitive with that name. It may implement reference sign followed by pkFromSig, or capture roots during signing under an equivalent schedule verified later.

FORS retains its own indices, tree/node counters, stack/auth state, and ADRS; accesses RAM through the memory service; and calls PRF/F/H/T_L through the hash service. It does not return a complete SLH-DSA Verify verdict or receive the whole message M to compute Hmsg.

Separate controllers do not require separate physical SRAMs: top/memory control assigns separate scratch ranges, with explicit ownership of the FORS-pk transfer buffer.

## 7. XMSS engine — separate tree controller

| Proposed command | Inputs | Outputs |
|---|---|---|
| `XMSS_ROOTGEN` | SK.seed/PK.seed; layer/tree address; root_dst, scratch_ref | One n-byte XMSS tree root |
| `XMSS_SIGN_ROOT` | n-byte message_ref; leaf_idx; SK.seed/PK.seed; layer/tree; sig_dst, root_dst, scratch_ref | SIG_XMSS in RAM and corresponding tree root |
| `XMSS_PK_FROM_SIG` | n-byte message_ref; SIG_XMSS_ref; leaf_idx; PK.seed; layer/tree; root_dst, scratch_ref | One candidate XMSS tree root |

`XMSS_SIGN_ROOT` is also a proposed combined operation because top may need the root for the next layer; reference xmss_sign returns only the signature. Signing followed by root reconstruction or an equivalent root-generation schedule is possible. No implemented combined optimization is claimed yet.

XMSS calls WOTS to generate leaves/public keys, sign, or reconstruct WOTS pk from signatures. XMSS retains its own stack/node/height/auth state, calls H through the hash service, and uses the memory service. It receives one n-byte message per command, not the entire application message M. Under this proposed responsibility split, it does not iterate through all hypertree layers itself.

Preparing auth paths before FORS completion is a possible extension; v0.1 does not yet require a separate command or overlap schedule.

## 8. WOTS engine

The default caller is XMSS. Address context includes layer/tree/keypair; WOTS retains chain/hash counters and updates address types/fields per primitive.

| Proposed command | Inputs | Outputs |
|---|---|---|
| `WOTS_PKGEN` | SK.seed/PK.seed; address; pk_dst, scratch_ref | n-byte compressed WOTS pk, used as an XMSS leaf |
| `WOTS_SIGN` | n-byte message_ref; SK.seed/PK.seed; address; sig_dst, scratch_ref | len × n-byte WOTS signature in RAM |
| `WOTS_PK_FROM_SIG` | n-byte message_ref; sig_wots_ref; PK.seed; address; pk_dst, scratch_ref | n-byte candidate compressed WOTS pk |

WOTS contains base-w/checksum logic, chain registers/counters, signature capture, and endpoint staging; it calls PRF/F/T_L. Zero-length chains must complete through capture/bypass without waiting for a nonexistent hash_done.

WOTS_PK_FROM_SIG does not return true/false: it constructs a candidate pk; Verify's verdict depends on the final root at top/comparator.

## 9. ADRS/context logic

This function may be distributed across engines; a centralized ADRS generator is not mandatory. Inputs are base address fields and type/chain/hash/height/index updates; output is a 32-byte ADRS snapshot for the hash request. Clear fields according to FIPS 205 when changing type. If both engines retain state, each has its own mutable ADRS; the hash service latches a snapshot so addresses cannot change during a request.

Key/context registers receive data through provisioning/front-end and provide read access to functions that need it; define access rights and clear policy. Host seed input alone does not establish compliance with cryptographic-module randomness requirements.

## 10. Hash formatter, adapter, and SHAKE core

The hash service contains arbitration/ownership, formatter, adapter, and core. The formatter receives primitive/context/ADRS/payload and outputs a byte sequence with input/output byte counts for the adapter.

For the SHAKE instantiation in FIPS 205 §11.1:

| Primitive | SHAKE256 input byte sequence | Output |
|---|---|---|
| PRF | PK.seed || ADRS || SK.seed | n bytes |
| F | PK.seed || ADRS || M1 | n bytes |
| H | PK.seed || ADRS || M2 | n bytes |
| T_L | PK.seed || ADRS || M_L | n bytes |
| PRFMSG | SK.prf || opt_rand || M′ | n bytes |
| HMSG | R || PK.seed || PK.root || M′ | m bytes before extraction/masking |

M1/M2/M_L lengths follow the primitive and parameter set; commands must not change formulas. PRFMSG/HMSG do not include ADRS. Do not add robust-SPHINCS+ masking when targeting the FIPS 205 SHAKE instantiation.

The adapter accepts bytes/init/lengths and returns output bytes/completion/errors. The adapter–core ports are **undetermined**: inspect whether the core is a full SHAKE XOF or Keccak permutation; which side handles padding/absorb/squeeze; data width/endianness; ready/valid; partial blocks; and reset. Do not invent a port list for the existing core.

## 11. Parser/packer, comparator, and wrapper

Parser/packer receives RX streams and phase/expected lengths from top; writes keys/context/signature parts to RAM; and supplies M/ctx to Message Processing. For export, it reads R, SIG_FORS, SIG_HT in signature order, or key bytes for KeyGen. These functions may be combined with Message Processing/wrapper; a fourth large engine is not mandatory.

Propose stream handshake with valid/ready, data, valid byte count or byte mask, and an end-of-transfer marker. Pin names and AXI-Stream compliance are unresolved. Define keys/message/signature/phase boundaries; do not assume one last marker distinguishes every input. Hold data/framing stable during stalls until accepted.

The comparator receives candidate root, expected PK.root, and enable after verification has checked sufficient input; it returns result valid and equality. Top uses equality and input validity for VERIFY_OK, while error flags represent execution/communication faults. Wrong signature length means Verify false; detailed specifications must distinguish malformed/truncated transport policy.

The wrapper accepts CSR writes and RX, and returns CSR reads/status/IRQ and TX. CSR logic needs operation/context configuration, START, BUSY, replay phase/request, IP_DONE, VERIFY_VALID/OK, output length, and error/clear semantics; offsets/widths remain open. The IP does not directly access DMA CSR in the current firmware-replay baseline.

Sign/KeyGen IP_DONE requires finished computation and accepted TX output beats. The driver still checks DMA_DONE before using SoC memory. Verify needs no TX payload to return a boolean, so it does not wait for a nonexistent output stream. The driver must coordinate memory/DMA errors with IP status.

## 12. Communication example: XMSS calls WOTS

```text
1. XMSS prepares an n-byte message in RAM and the WOTS address.
2. XMSS sends WOTS_SIGN {context_ref, message_ref, address, sig_dst, scratch_ref}.
3. On cmd_valid && cmd_ready, WOTS accepts the command and retains context.
4. WOTS reads message → base-w/checksum → PRF/F calls through the hash service.
5. WOTS writes signature elements to sig_dst, including elements needing 0 F steps.
6. After writes are acknowledged, WOTS returns rsp_valid {OK, sig_dst, byte_count}.
7. XMSS accepts the response and uses the output for SIG_XMSS / root according to the command.
```

If the reference path is used to obtain the root, XMSS may then call WOTS_PK_FROM_SIG and combine auth nodes. Do not assume WOTS_SIGN returns a public key when its interface does not require one.

## 13. Items to finalize next

Proposed discussion order: WOTS command contract → XMSS–WOTS ownership → FORS command contract → memory layout → hash-service transport → front-end/DMA phases → CSR and port widths. Select the parameter set before calculating buffer capacities and bit widths. Inspect the actual core interface before designing the SHAKE adapter.

This draft does not require every detail to be decided in one turn. Do not add multiple cores, a shared tree engine, or a new physical bus merely from functional interface names.

## 14. Sources and evidence level

- [FIPS 205 final, official NIST page](https://csrc.nist.gov/pubs/fips/205/final), local PDF (local-only reference): Algorithms 6–8 WOTS, 9–11 XMSS, 12–13 hypertree, 15–17 FORS, 18–20 whole algorithm; §10 framing; §11.1 SHAKE formulas.
- Algorithm data and sizes were checked against the standard. Command names, buffer references, valid/ready contract, module boundaries, and ownership here are **design proposals**, not NIST-specified interfaces or confirmed interfaces of the existing core.
