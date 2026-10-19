# Topic: ADRS address structure in FIPS 205 / SPHINCS+ from an RTL perspective

## 1. What is ADRS and why is it needed?

In traditional hash-based signatures (Merkle Signature Scheme), hashes require very strong *collision resistance* because they share one hash space.

In **SLH-DSA (FIPS 205)** / **SPHINCS+**, the **32-byte (256-bit) ADRS (Address)** structure turns the global hash into independent local hash functions:
$$\text{Output} = \text{Hash}(\text{PK.seed} \parallel \text{ADRS} \parallel \text{Input})$$

### Why ADRS matters:
1. **Multi-target attack protection:** Including the precise hash coordinates (layer, tree, leaf, chain, and step) in the input prevents an attacker from reusing hash results across branches.
2. **Hardware concept (RTL):** ADRS is not an algebraic operation. In hardware, it is simply **a 256-bit register** (`logic [255:0] adrs_reg`) whose fields are directly concatenated from FSM counters.

---

## 2. 256-bit ADRS layout in RTL

According to NIST FIPS 205, ADRS consists of exactly eight 32-bit words (big-endian format). Represent it as a 256-bit vector in RTL:

```
Bit: 255          223          159        127         95          63          31         0
     ┌────────────┬────────────┬──────────┬───────────┬───────────┬───────────┬──────────┐
     │   Layer    │    Tree    │   Type   │  Word 4   │  Word 5   │  Word 6   │  Word 7  │
     │  Address   │  Address   │          │ (Keypair) │  (Chain/  │  (Hash/   │  (Key &  │
     │            │            │          │           │  Height)  │  Index)   │   Mask)  │
     └────────────┴────────────┴──────────┴───────────┴───────────┴───────────┴──────────┘
Width:  32 bit       64 bit     32 bit     32 bit      32 bit      32 bit      32 bit
Byte:    [0 .. 3]    [4 .. 11]  [12 .. 15] [16 .. 19]  [20 .. 23]  [24 .. 27]  [28 .. 31]
```

### Field details:

| Field | Size | RTL bit position | Meaning and conventions |
| :--- | :---: | :---: | :--- |
| **Layer Address** | 32 bit | `adrs[255:224]` | Subtree layer in the hypertree ($0 \le \text{layer} < d$). For configuration `128f`, $d=22$, during **KeyGen**, the highest layer is fixed at $21$ (`32'd21`). |
| **Tree Address** | 64 bit | `adrs[223:160]` | Merkle tree coordinate within that layer ($0 \le \text{tree} < 2^{63}$). During **KeyGen**, the unique top tree has coordinate $0$ (`64'd0`). |
| **Type** | 32 bit | `adrs[159:128]` | Hash operation type (see section 3 below). |
| **Word 4** | 32 bit | `adrs[127:96]` | Usually `keypair_address`: selects the WOTS+ leaf or FORS subtree index. |
| **Word 5** | 32 bit | `adrs[95:64]` | Depends on `Type`: chain index (`chain_address`) or node height (`tree_height`). |
| **Word 6** | 32 bit | `adrs[63:32]` | Depends on `Type`: hash step (`hash_address`) or tree node index (`tree_index`). |
| **Word 7** | 32 bit | `adrs[31:0]` | `key_and_mask`: Always `0` for the `simple` version (standard FIPS 205). |

---

## 3. Types in FIPS 205 (`adrs[159:128]`)

The meaning of Words 4, 5, and 6 depends on the **Type** field:

```
                                    ┌─── Type = 5 (WOTSPRF)   ──> Generate sk_i from SK.seed
                                    │
                                    ├─── Type = 0 (WOTS_HASH)  ──> Hash each WOTS+ chain step
               ┌─ WOTS+ Domain ─────┤
               │                    └─── Type = 1 (WOTSPK)     ──> Compress chains into a Merkle leaf
               │
ADRS Type ─────┼─ Merkle Domain ────┬─── Type = 2 (HASHTREE)   ──> Combine 2 Merkle nodes (left + right)
               │
               │                    ┌─── Type = 6 (FORSPRF)    ──> Generate secret for a FORS tree
               └─ FORS Domain ──────┼─── Type = 3 (FORSTREE)   ──> Combine FORS tree nodes
                                    └─── Type = 4 (FORSPK)     ──> Compress FORS roots into PK
```

### Detailed decoding of common Types:

| Type (hex/dec) | FIPS 205 name | Word 4 (`[127:96]`) | Word 5 (`[95:64]`) | Word 6 (`[63:32]`) | Usage |
| :---: | :--- | :--- | :--- | :--- | :--- |
| **`0`** | `WOTS_HASH` | `keypair_address` (0..7) | `chain_address` (0..34) | `hash_address` (0..14) | Hash each WOTS+ chain for 15 steps |
| **`1`** | `WOTSPK` | `keypair_address` (0..7) | `0` | `0` | Compress 35 chain endpoints into a 16-byte Merkle leaf |
| **`2`** | `HASHTREE` | `0` | `tree_height` (1..3) | `tree_index` (node position) | Merkle TreeHash: combine left and right nodes |
| **`3`** | `FORSTREE` | `keypair_address` | `tree_height` | `tree_index` | Combine nodes in a FORS subtree (signing) |
| **`4`** | `FORSPK` | `keypair_address` | `0` | `0` | Compress $k$ FORS tree roots into a digest (signing) |
| **`5`** | `WOTSPRF` | `keypair_address` (0..7) | `chain_address` (0..34) | `0` | PRF generates $sk$ seeds for WOTS+ chains |
| **`6`** | `FORSPRF` | `keypair_address` | `tree_index` | `0` | PRF generates FORS tree leaves (signing) |

---

## 4. ADRS lifecycle during key generation (KeyGen)

For configuration `sphincs-shake-128f` ($h=66, d=22, h'=3$):
The top tree is at **Layer 21**, has height $h'=3$, and contains $2^3 = 8$ Merkle leaves.

```
+================================================================================+
| FSM phase 1: global initialization (INIT)                                      |
|   adrs[255:224] <= 32'd21;  // Layer 21                                         |
|   adrs[223:160] <= 64'd0;   // Tree 0                                        |
+================================================================================+
                                 │
                                 ▼
+================================================================================+
| FSM phase 2: iterate over Merkle leaves (leaf_idx = 0 .. 7)                        |
|   adrs[127:96] <= leaf_idx;                                                    |
|                                                                                |
|   1. Generate 35 seeds sk_0..sk_34:                                            |
|      - adrs[159:128] <= 32'd5;        // Type = WOTSPRF                        |
|      - adrs[95:64]   <= chain_idx;    // 0 .. 34                               |
|      - adrs[63:32]   <= 32'd0;                                                 |
|      - Call PRF(SK.seed, ADRS) -> sk_i                                          |
|                                                                                |
|   2. Hash each chain for 15 steps:                                                |
|      - adrs[159:128] <= 32'd0;        // Type = WOTS_HASH                      |
|      - adrs[95:64]   <= chain_idx;    // 0 .. 34                               |
|      - adrs[63:32]   <= step_idx;     // 0 .. 14                               |
|      - Call Hash(PK.seed, ADRS, buffer) -> buffer                               |
|                                                                                |
|   3. Compress 35 endpoints into a 16-byte Merkle leaf:                                      |
|      - adrs[159:128] <= 32'd1;        // Type = WOTSPK                         |
|      - adrs[95:64]   <= 32'd0;                                                 |
|      - adrs[63:32]   <= 32'd0;                                                 |
|      - Nén SHAKE256(PK.seed || ADRS || 35_endpoints) -> 16B Leaf Node               |
+================================================================================+
                                 │
                                 ▼
+================================================================================+
| FSM phase 3: Merkle TreeHash (stack push/pop)                       |
|   - adrs[159:128] <= 32'd2;        // Type = HASHTREE                          |
|   - adrs[127:96]  <= 32'd0;                                                    |
|   - adrs[95:64]   <= tree_height;  // 1 .. 3                                   |
|   - adrs[63:32]   <= tree_index;   // Node index at that level                    |
|   - Nén SHAKE256(PK.seed || ADRS || Node_Left || Node_Right) -> Parent_Node       |
+================================================================================+
```

---

## 5. Example SystemVerilog ADRS implementation

The following module illustrates a separate RTL ADRS generator, simplifying FSM control without computational resources:

```systemverilog
//==============================================================================
// Module: adrs_gen
// Description: FIPS 205 256-bit ADRS generator for SLH-DSA
//==============================================================================
module adrs_gen (
    // Counters and signals from the FSM
    input  logic [2:0]  mode_sel,     // 0: IDLE, 1: WOTSPRF, 2: WOTS_HASH, 3: WOTSPK, 4: HASHTREE
    input  logic [4:0]  layer_idx,    // Merkle layer (0..21)
    input  logic [63:0] tree_addr,    // Merkle tree coordinate (64 bit)
    input  logic [2:0]  leaf_idx,     // WOTS leaf index (0..7)
    input  logic [5:0]  chain_idx,    // WOTS chain index (0..34)
    input  logic [3:0]  step_idx,     // Hash step index (0..14)
    input  logic [2:0]  tree_height,  // Merkle node height (1..3)
    input  logic [2:0]  tree_index,   // Merkle node position

    // 256-bit output directly supplied to the hash buffer (SHAKE256 / SHA256)
    output logic [255:0] adrs_out
);

    // Type constants according to NIST FIPS 205
    localparam logic [31:0] TYPE_WOTS_HASH = 32'd0;
    localparam logic [31:0] TYPE_WOTSPK    = 32'd1;
    localparam logic [31:0] TYPE_HASHTREE  = 32'd2;
    localparam logic [31:0] TYPE_WOTSPRF   = 32'd5;

    // Individual words within ADRS
    logic [31:0] w_layer;
    logic [63:0] w_tree;
    logic [31:0] w_type;
    logic [31:0] w_word4;
    logic [31:0] w_word5;
    logic [31:0] w_word6;
    logic [31:0] w_word7;

    // Assign fixed fields
    assign w_layer = {27'd0, layer_idx};
    assign w_tree  = tree_addr;
    assign w_word7 = 32'd0; // key_and_mask always = 0 in THASH simple

    // Combinational assignments by operating mode (mode_sel)
    always_comb begin
        case (mode_sel)
            // 1) Generate WOTS+ secret keys: PRF(SK.seed, ADRS)
            3'd1: begin
                w_type  = TYPE_WOTSPRF;
                w_word4 = {29'd0, leaf_idx};
                w_word5 = {26'd0, chain_idx};
                w_word6 = 32'd0;
            end

            // 2) Hash each chain step: Hash(PK.seed, ADRS, buffer)
            3'd2: begin
                w_type  = TYPE_WOTS_HASH;
                w_word4 = {29'd0, leaf_idx};
                w_word5 = {26'd0, chain_idx};
                w_word6 = {28'd0, step_idx};
            end

            // 3) Compress 35 chain endpoints into a 16-byte Merkle leaf
            3'd3: begin
                w_type  = TYPE_WOTSPK;
                w_word4 = {29'd0, leaf_idx};
                w_word5 = 32'd0;
                w_word6 = 32'd0;
            end

            // 4) Merkle TreeHash: combine left + right nodes into parent
            3'd4: begin
                w_type  = TYPE_HASHTREE;
                w_word4 = 32'd0;
                w_word5 = {29'd0, tree_height};
                w_word6 = {29'd0, tree_index};
            end

            default: begin
                w_type  = 32'd0;
                w_word4 = 32'd0;
                w_word5 = 32'd0;
                w_word6 = 32'd0;
            end
        endcase
    end

    // Pack 256 bits according to the FIPS 205 big-endian convention
    assign adrs_out = {w_layer, w_tree, w_type, w_word4, w_word5, w_word6, w_word7};

endmodule
```

---

## 6. Takeaways for hardware engineers

1. **No complex arithmetic:** ADRS is simply **wire concatenation** of FSM cycle-counter registers.
2. **Almost zero hardware cost:** The ADRS generator mainly requires a few small MUXes selected by `mode_sel`. No DSPs or large adders/multipliers are needed.
3. **Hash input order:** Always check the big-endian convention to ensure full compatibility with C test files (NIST Known Answer Tests - KAT).
