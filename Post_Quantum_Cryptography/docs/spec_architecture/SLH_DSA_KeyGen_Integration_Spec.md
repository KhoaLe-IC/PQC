# SLH-DSA KeyGen Accelerator Integration Specification

**Document status:** Draft design contract  
**Repository status:** Integration RTL is under development  
**Normative language:** `SHALL`, `SHALL NOT`, `MUST`, and `MUST NOT` state mandatory requirements. `SHOULD` states design recommendations. `TBD` (To Be Decided) identifies an unresolved design decision. `UNVERIFIED` identifies a claim without current implementation evidence.

---

## 1. Purpose and Scope

This document defines the integration specification for a hardware accelerator implementing Key Generation (KeyGen) of the Stateless Hash-Based Digital Signature Standard (NIST FIPS 205 / SPHINCS+).

The accelerator combines the following modular IP blocks:

| IP Block | Responsibility |
| :--- | :--- |
| `host-wrapper` | Memory-mapped host interface (AXI4-Lite baseline). Manages CSRs, seed inputs (`SK.seed`, `SK.prf`, `PK.seed`), output latching (`PK.root`), control/status handshake, and interrupt generation. |
| `keygen-sequencer` | Top-level Master FSM orchestrator. Drives overall KeyGen flow across 8 Merkle leaves at top Hypertree Layer 21, issues control handshakes to worker sub-FSMs, and asserts final completion. |
| `wots-leaf-engine` | Sub-FSM 1 worker. Executes WOTS+ one-time signature generation ($35\text{ chains} \times 15\text{ steps}$), controls chain/step indexing, writes chain tops to scratchpad RAM, and drives leaf compression. |
| `wots-scratchpad` | Dedicated dual-port on-chip RAM ($35 \times 128\text{-bit} = 560\text{ bytes}$). Port A interfaces `wots-leaf-engine` for chain top writes; Port B streams 560B directly to the hash subsystem. |
| `tree-hash-logic` | Sub-FSM 2 worker. Implements Merkle TreeHash algorithm, manages stack pointer, detects height collisions, controls leaf push, pair popping, and parent node compression. |
| `tree-stack-mem` | Dedicated stack storage ($3 \times 128\text{-bit} = 48\text{ bytes}$). Holds intermediate left-hand Merkle nodes and streams 32-byte node pairs directly to the hash subsystem. |
| `adrs-formatter` | Pure combinational 256-bit ADRS wire-multiplexing unit. Assembles FIPS 205 domain addresses on-the-fly from controller state counters. |
| `hash-stream-serializer` | Stream serializer and input arbiter. Multiplexes seeds, ADRS, RAM/Stack payloads into compliant absorption blocks for the underlying hash core. |
| `hash-keccak-core` | Stateless cryptographic permutation core implementing Keccak-p[1600] / SHAKE256 (with compile-time option for SHA2-256). Shared across all hash operations. |

The primary FPGA integration target is the **AMD/Xilinx Artix-7 (XC7A35T / XC7A100T)** and **Intel Cyclone IV/II** families. ASIC synthesis compatibility is preserved as a downstream design goal.

### 1.1 Normative references

- NIST FIPS 205, *Stateless Hash-Based Digital Signature Standard (SLH-DSA)*.
- NIST FIPS 202, *SHA-3 Standard: Permutation-Based Hash and Extendable-Output Functions*.
- NIST FIPS 180-4, *Secure Hash Standard (SHS)*.
- IEEE 1800-2017, *IEEE Standard for SystemVerilog—Unified Hardware Design, Specification, and Verification Language*.
- AMBA AXI4-Lite Protocol Specification, ARM IHI 0022E.

### 1.2 Non-goals

- Haraka hash function variants `SHALL NOT` be supported in this IP core.
- The "Slow" parameter set family (`-s`, optimized for signature size at the cost of execution time) `SHALL NOT` be targeted. The architecture strictly targets the "Fast" parameter family (`-f`).
- Signature generation (`Sign`) and signature verification (`Verify`) are out of scope for this KeyGen-only IP; however, sub-units `SHOULD` preserve clean modularity for future reuse in a unified Sign/Verify core.
- Side-channel resistance (DPA/CPA masking), fault injection hardening, and physical tamper resistance are `NOT CLAIMED` in this baseline version.

---

## 2. Configuration & Parameter Sets

### 2.1 SLH-DSA Parameter Sets

The hardware architecture `SHALL` be parameterized to designate **`SLH-DSA-SHAKE-128f`** as the primary baseline implementation, while retaining structural generics for scaling to Category 3 and Category 5 security levels:

| Parameter Set | Hash Function Core | Security Category | $n$ (bytes) | $h$ (total) | $d$ (layers) | $h'$ (sub-tree) | $w$ | $len$ |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **SLH-DSA-SHAKE-128f** (Target) | SHAKE256 (Keccak-p[1600]) | Category 1 | **16** | **66** | **22** | **3** | **16** | **35** |
| **SLH-DSA-SHA2-128f** (Alternative) | SHA2-256 (FIPS 180-4) | Category 1 | 16 | 66 | 22 | 3 | 16 | 35 |
| **SLH-DSA-192f** (Scalable) | SHA2 / SHAKE | Category 3 | 24 | 66 | 22 | 3 | 16 | 51 |
| **SLH-DSA-256f** (Scalable) | SHA2 / SHAKE | Category 5 | 32 | 68 | 17 | 4 | 16 | 67 |

### 2.2 Memory Dimensions & Representations

- **Baseline Data Width ($n$):** All secret seeds, public seeds, hash outputs, and node hashes represent 128-bit blocks ($n = 16\text{ bytes}$).
- **Byte and Bit Ordering:** Vector serialization and ADRS fields `SHALL` strictly adhere to the big-endian format prescribed by NIST FIPS 205.
- **WOTS Scratchpad RAM:** 
  - For baseline 128f, the active capacity `SHALL` be exactly $35 \times 128\text{-bit} = \mathbf{560\text{ bytes}}$.
  - The physical RAM macro `MAY` be synthesized up to $67 \times 256\text{-bit} = 2144\text{ bytes}$ if multi-parameter scalability is enabled at compile time.
- **Tree Stack Memory:** 
  - For baseline 128f ($h'=3$), the stack depth `SHALL` be 3 entries ($3 \times 128\text{-bit} = \mathbf{48\text{ bytes}}$).
  - Implemented entirely using distributed register flip-flops with parallel height comparators.

---

## 3. Top-Level Architecture & Ownership

![SLH-DSA KeyGen Top-Level Hardware Architecture](./figures/keygen_top_architecture.png)
*Figure 3.1: Top-level hardware architecture of the proposed SLH-DSA KeyGen accelerator, delineating the Master-Worker FSM hierarchy, combinational ADRS generator, dedicated dual-port memory paths, and the unified cryptographic hash engine (supporting SHAKE256 and SHA2-256).*

### 3.1 Ownership Matrix

To prevent logic duplication and ensure strict encapsulation:

1. **`keygen-sequencer` owns the global operational schedule:**
   - Owns the Merkle leaf generation loop index ($leaf\_idx = 0 \dots 7$).
   - Owns the static top-layer coordinates: $layer = 21$ ($d-1$), $tree\_addr = 0$.
   - Owns the sequencing between leaf computation and tree combination.
   - `keygen-sequencer` `SHALL NOT` manage internal chain/step counters or micro-address generation.
2. **`wots-leaf-engine` owns the WOTS+ algorithmic transforms:**
   - Owns the chain index counter ($0 \dots 34$) and step index counter ($0 \dots 14$).
   - Controls write transactions into `wots-scratchpad` via Port A (drives address and write-enable; the 16-byte chain top data bus connects directly from `hash-keccak-core`).
   - Drives ADRS sub-fields (`type = WOTSPRF`, `type = WOTS_HASH`, `type = WOTSPK`).
   - Reports `leaf_done` with the 16-byte leaf digest back to `keygen-sequencer`.
3. **`tree-hash-logic` owns Merkle tree reduction:**
   - Owns the stack pointer (`stack_ptr[1:0]`) and intermediate height registers (`stack_height[0..2]`).
   - Evaluates height collision rules between incoming nodes and top-of-stack, receiving `hash_done` from the hash core to advance FSM states.
   - Issues `push` and `pop` control to `tree-stack-mem` (the 16-byte node data bus connects directly from `hash-keccak-core`).
   - Manages node pair extraction from `tree-stack-mem` for parent hash reduction.
   - Latches and presents the final root digest (`PK.root`) when leaf 7 is fully reduced at height 3.
4. **`adrs-formatter` owns big-endian domain address packing:**
   - Implements combinational muxing for Layer, Tree, Type, and Words 4–7.
   - `SHALL NOT` contain state flip-flops or independent clocking logic.
5. **`hash-stream-serializer` owns data formatting and core arbitration:**
   - Arbitrates input requests from `wots-scratchpad`, `tree-stack-mem`, and seeds.
   - Assembles multi-word streams into Keccak absorb blocks ($r = 136\text{ bytes}$).
   - Guarantees mutual exclusion: WOTS chaining and TreeHash compression `SHALL NEVER` collide.
6. **`hash-keccak-core` owns cryptographic permutation:**
   - Implements the 24-round Keccak-p[1600] permutation state engine.
   - Operates statelessly; does not infer high-level SPHINCS+ context.

---

## 4. Functional Requirements

| ID | Requirement Statement |
| :--- | :--- |
| **KGN-FUNC-001** | The accelerator `SHALL` generate valid Public Key (`PK.seed` \|\| `PK.root`, 32 bytes) and Secret Key (`SK.seed` \|\| `SK.prf` \|\| `PK.seed` \|\| `PK.root`, 64 bytes) strictly compliant with NIST FIPS 205 Section 9.1 (`slh_keygen`). |
| **KGN-FUNC-002** | Top-layer Merkle tree generation `SHALL` execute at layer index $d-1 = 21$ and tree address $0$. |
| **KGN-FUNC-003** | The accelerator `SHALL` evaluate exactly 8 Merkle leaf nodes ($leaf\_idx = 0 \dots 7$), where each leaf corresponds to a dedicated 35-chain WOTS+ public key. |
| **KGN-FUNC-004** | Each WOTS+ leaf computation `SHALL` perform: (1) 35 PRF evaluations to generate $sk_0 \dots sk_{34}$; (2) $35 \times 15 = 525$ chain hash steps; (3) 1 WOTSPK compression absorbing 608 bytes ($16\text{B } PK.seed + 32\text{B } ADRS + 560\text{B } RAM$) to yield a 16-byte leaf. |
| **KGN-FUNC-005** | Intermediate chain tops (35 entries $\times$ 16 bytes) `SHALL` be buffered in `wots-scratchpad` and streamed directly to `hash-stream-serializer` without traversing general-purpose registers. |
| **KGN-FUNC-006** | Merkle tree reduction `SHALL` execute on-the-fly via `tree-hash-logic` utilizing a 3-entry stack. At no point `SHALL` more than 3 intermediate node hashes be retained concurrently. |
| **KGN-FUNC-007** | A unified hash core `SHALL` be shared across all cryptographic evaluations: PRF ($48\text{B}$ in), WOTS Hash ($64\text{B}$ in), WOTSPK ($608\text{B}$ in), and TreeHash ($80\text{B}$ in). |
| **KGN-FUNC-008** | ADRS generation `SHALL` be purely combinational, presenting the packed 256-bit big-endian address vector synchronously within the cycle requested. |
| **KGN-FUNC-009** | Input seed vectors (`SK.seed`, `SK.prf`, `PK.seed`) `SHALL` remain stable and protected within dedicated ingress buffers throughout the KeyGen operation. |
| **KGN-FUNC-010** | Upon completion, `PK.root` (16 bytes) `SHALL` be latched into accessible status registers and an interrupt pulse (`irq_done`) `SHALL` be asserted. |

---

## 5. Internal Command & Handshake Contract

Inter-module communication between the Master FSM (`keygen-sequencer`) and Worker Sub-FSMs (`wots-leaf-engine`, `tree-hash-logic`) `SHALL` follow a synchronous request/acknowledge protocol:

![Internal Command and Handshake Protocol](./figures/keygen_handshake_protocol.png)
*Figure 5.1: Synchronous command-response handshake timing sequence between Master FSM (`keygen-sequencer`) and Worker Sub-FSMs (`wots-leaf-engine`, `tree-hash-logic`).*

### 5.1 Handshake Rules

| ID | Requirement Statement |
| :--- | :--- |
| **KGN-CMD-001** | `cmd_start` `SHALL` be asserted only when the target worker asserts `cmd_ready` (or when `cmd_busy` is low). |
| **KGN-CMD-002** | Parameter signals (`leaf_idx`, `mode_sel`, `node_in`) `SHALL` remain stable on all cycles where `cmd_start` is high. |
| **KGN-CMD-003** | `keygen-sequencer` `SHALL NOT` issue a new command to any worker until the currently active worker returns `cmd_done` or an error trap occurs. |
| **KGN-CMD-004** | `cmd_done` `SHALL` be a single-cycle pulse accompanied by valid output data (`leaf_out` or `root_out`). |
| **KGN-CMD-005** | The hash arbiter `SHALL` guarantee atomic multi-block absorb sequences for `WOTSPK` (5 blocks $\times 136\text{B}$) without interleaving single-block hash requests. |

---

## 6. Compute-IP Adaptation & Datapath Architecture

The computational units are adapted to preserve modular isolation while maximizing throughput:

### 6.1 Hash Subsystem Adapter (`hash-stream-serializer`)

The serializer interfaces between variable-length buffer sources and the fixed-width Keccak state engine:

- **Absorb Rate ($r$):** 1088 bits = 136 bytes per Keccak-p[1600] permutation block.
- **Padding:** Implements standard SHAKE256 domain suffix `0x1F` and pad10*1 rule according to FIPS 202.
- **Absorption Sizing:**
  - *PRF Mode ($48\text{B}$):* Absorbs 16B `SK.seed` + 32B `ADRS` in 1 block (padding appended at byte 48).
  - *Chaining Step ($64\text{B}$):* Absorbs 16B `PK.seed` + 32B `ADRS` + 16B `Chain_Buffer` in 1 block.
  - *TreeHash Step ($80\text{B}$):* Absorbs 16B `PK.seed` + 32B `ADRS` + 16B `Left` + 16B `Right` in 1 block.
  - *Leaf Compression ($608\text{B}$):* Absorbs 16B `PK.seed` + 32B `ADRS` + 560B `Scratchpad_RAM` across $\lceil 608 / 136 \rceil = 5$ sequential blocks.

### 6.2 WOTS Scratchpad Memory Adapter

- **Port A (Write/Control):** 128-bit synchronous write port. Addressed by `wots-leaf-engine` ($0 \dots 34$). Latches each 16-byte chain top when a chain completes step 14.
- **Port B (Read/Stream):** 128-bit synchronous read port. Controlled by `hash-stream-serializer`. Streams $35 \times 128\text{-bit}$ words sequentially into the Keccak absorb pipeline during `WOTSPK` compression.

### 6.3 Tree Stack Memory Adapter

- Implemented as a register file of $3 \times 128\text{-bit}$ registers (`stack_mem[0..2]`) plus a 2-bit pointer (`stack_ptr`) and three 3-bit height tags (`stack_height[0..2]`).
- When a new leaf or parent node arrives:
  - If `stack_ptr == 0` or `new_height != stack_height[stack_ptr - 1]`: `PUSH` operation latches node and height, increments `stack_ptr`.
  - If `new_height == stack_height[stack_ptr - 1]`: `POP` operation exposes `Left = stack_mem[stack_ptr - 1]` and `Right = new_node`, decrements `stack_ptr`, and dispatches a `HASHTREE` compression request.

---

## 7. Host Interface Specification

The core is decoupled from the host bus using an explicit wrapper boundary.

### 7.1 AXI4-Lite Control & Status Registers (CSRs)

Base Address: `0x000` (Word-aligned 32-bit registers):

| Offset | Register Name | Access | Reset Value | Description |
| :---: | :--- | :---: | :---: | :--- |
| `0x000` | `CTRL_REG` | R/W | `0x00000000` | Bit 0: `START` (Write 1 to trigger KeyGen)<br>Bit 1: `AUTO_SEED` (0: External AXI seed, 1: Internal TRNG)<br>Bit 2: `IE` (Interrupt Enable) |
| `0x004` | `STATUS_REG` | RO | `0x00000000` | Bit 0: `BUSY` (1: Accelerator active)<br>Bit 1: `DONE` (1: KeyGen complete, cleared on CTRL write)<br>Bit 2: `ERROR` (1: Invalid parameter or fault) |
| `0x010`–`0x01C` | `SK_SEED_REG[0..3]` | WO | `0x00000000` | 16-byte `SK.seed` input (Write-Only for security) |
| `0x020`–`0x02C` | `SK_PRF_REG[0..3]` | WO | `0x00000000` | 16-byte `SK.prf` input (Write-Only for security) |
| `0x030`–`0x03C` | `PK_SEED_REG[0..3]` | R/W | `0x00000000` | 16-byte `PK.seed` input |
| `0x040`–`0x04C` | `PK_ROOT_REG[0..3]` | RO | `0x00000000` | 16-byte `PK.root` generated output |
| `0x050` | `CYCLE_CNT_REG` | RO | `0x00000000` | 32-bit execution cycle counter for performance profiling |

---

## 8. Clock, Reset, CDC, and RDC

| ID | Requirement Statement |
| :--- | :--- |
| **KGN-CLK-001** | The KeyGen accelerator core `SHALL` operate synchronously within a single primary clock domain (`clk`) to maximize routing efficiency on cost-effective FPGAs. |
| **KGN-RST-001** | The reset signal (`rst_n`) `SHALL` be asynchronous active-low. Internal deassertion `MUST` be synchronized to the rising edge of `clk` to eliminate metastability hazards. |
| **KGN-CDC-001** | If an asynchronous host bus (e.g. PCIe/AXI on different clock) is integrated, standard 2-FF synchronizers or asynchronous FIFOs `SHALL` be isolated entirely within `host-wrapper`. |
| **KGN-CLK-002** | False-path and multicycle constraints `SHALL NOT` be applied to functional control or datapath registers without formal timing exception review. |

---

## 9. Performance and Resource Targets

Target budgets are estimated for the baseline configuration **`SLH-DSA-SHAKE-128f-simple`**:

### 9.1 Cycle Count & Latency Budget

Based on a round-based Keccak-p[1600] core (1 cycle / round = 24 cycles per permutation):

- **PRF Invocations ($48\text{B}$):** $8 \times 35 = 280\text{ calls} \times \approx 30\text{ cycles} = \mathbf{8,400\text{ cycles}}$.
- **Chain Hash Steps ($64\text{B}$):** $8 \times 35 \times 15 = 4,200\text{ calls} \times \approx 31\text{ cycles} = \mathbf{130,200\text{ cycles}}$.
- **WOTSPK Compressions ($608\text{B}$):** $8\text{ calls} \times \approx 162\text{ cycles} = \mathbf{1,296\text{ cycles}}$.
- **TreeHash Node Reductions ($80\text{B}$):** $7\text{ calls} \times \approx 32\text{ cycles} = \mathbf{224\text{ cycles}}$.
- **FSM State & Memory Overhead:** $\approx \mathbf{1,500\text{ cycles}}$.
- **Total Estimated Execution Latency:** $\approx \mathbf{141,620\text{ clock cycles}}$.
  - *At 100 MHz:* $\mathbf{1.41\text{ ms}}$ execution time.
  - *At 150 MHz:* $\mathbf{0.94\text{ ms}}$ execution time.

### 9.2 FPGA Resource Utilization Budget

Estimated for AMD/Xilinx Artix-7 (`xc7a35ticsg324-1L`):

| Resource Type | Budget / Estimated Usage | Target Device Capacity | Utilization Ratio |
| :--- | :---: | :---: | :---: |
| **Slice LUTs** | $\approx 4,500$ | 20,800 | $\approx 21.6\%$ |
| **Slice Registers (FFs)** | $\approx 2,800$ | 41,600 | $\approx 6.7\%$ |
| **Block RAM (BRAM36K)** | **1.0** (for 560B WOTS RAM) | 50 | $\mathbf{2.0\%}$ |
| **DSP48E1 Slices** | **0** | 90 | $\mathbf{0.0\%}$ |

---

## 10. Security & Hardening Requirements

| ID | Requirement Statement |
| :--- | :--- |
| **KGN-SEC-001** | **Zeroization Policy:** All secret-bearing registers and memory slots (`SK.seed`, `SK.prf`, `wots-scratchpad`, and intermediate PRF buffers) `MUST` be zeroized synchronously upon assertion of `rst_n` or upon explicit abort commands. |
| **KGN-SEC-002** | **Readback Protection:** Registers containing secret seeds (`SK_SEED_REG`, `SK_PRF_REG`) `SHALL` be strictly write-only from the host interface. Any host read attempt to these addresses `SHALL` return all zeros (`0x00000000`). |
| **KGN-SEC-003** | **Uninitialized State Containment:** The datapath `SHALL NOT` release, absorb, or combine registers whose valid flag has not been asserted by the controlling FSM. |
| **KGN-SEC-004** | **Fault Integrity:** If an illegal state transition occurs, the sequencer `SHALL` latch an error flag in `STATUS_REG[2]`, abort the hash pipeline, and invalidate all output registers. |

---

## 11. Verification and Traceability

Verification closure requires bidirectional traceability against NIST FIPS 205:

1. **Golden Software Reference:** All hardware outputs `SHALL` match bit-for-bit with the official NIST SPHINCS+ reference implementation (`sphincs-shake-128f-simple`).
2. **Unit-Level Verification:**
   - `hash-keccak-core`: Verified against NIST FIPS 202 KAT vectors.
   - `adrs-formatter`: Unit testbench verifies big-endian bit slicing against software trace logs across all 8 leaves, 35 chains, and 15 steps.
   - `wots-leaf-engine`: Verified by comparing generated 16-byte leaf digests against intermediate outputs of `wots_gen_leaf()`.
   - `tree-hash-logic`: Verified using pre-computed leaf arrays to confirm correct stack push/pop behavior and root convergence.
3. **End-to-End Self-Checking Testbench:**
   - Injects standard NIST Known Answer Test (KAT) seeds:
     - `SK.seed = 0x000102030405060708090A0B0C0D0E0F`
     - `SK.prf  = 0x101112131415161718191A1B1C1D1E1F`
     - `PK.seed = 0x202122232425262728292A2B2C2D2E2F`
   - Monitors `irq_done`, reads `PK_ROOT_REG`, and executes immediate SystemVerilog assertion checks against the golden `PK.root`.

---

## 12. Implementation and Signoff Gates

Prior to tapeout or bitstream release, the integration deliverables `SHALL` include:

- Synthesizable SystemVerilog RTL matching IEEE 1800-2017.
- Complete requirements-to-test traceability matrix mapping all `KGN-FUNC-*` and `KGN-SEC-*` items.
- Zero-error Lint report (SpyGlass / Verilator) under strict coding rules.
- Structural CDC and RDC verification signoff reports.
- Static Timing Analysis (STA) report proving closure at target frequency ($f_{max} \ge 100\text{ MHz}$) across worst-case operating corners.
- Reproducible simulation scripts supporting Vivado Simulator, Questa/ModelSim, and Verilator.

---

## 13. Open Decisions

| ID | Decision Item | Current Proposed Architecture | Status |
| :---: | :--- | :--- | :---: |
| **KGN-OPN-001** | **Host Bus Interface** | Baseline is AXI4-Lite 32-bit. APB3 wrapper will be maintained as a compile-time option for microcontrollers. | `TBD` |
| **KGN-OPN-002** | **Internal Arbiter Interconnect** | Dedicated valid/ready streaming channel rather than full AXI4-Stream to save $\approx 300\text{ LUTs}$. | `TBD` |
| **KGN-OPN-003** | **SHA2 vs SHAKE Core Binding** | Hardware package parameters will select between `keccak_core.sv` and `sha256_core.sv` at top elaboration. | `TBD` |
| **KGN-OPN-004** | **TRNG Hard IP Inclusion** | External seed injection via AXI4-Lite is baseline; integrated ring-oscillator TRNG hook reserved for SoC integration. | `TBD` |

---
*Document approved for Phase 1 RTL Implementation.*
