# SLH-DSA variable map — KeyGen, Sign, Verify

Scope: algorithm-level variables in FIPS 205 final (13 August 2024), Algorithms 1–25 and Sections 4–11. “Three modes” is interpreted as KeyGen, Sign, Verify. All six parameter configurations and both hash families are covered for algorithm data sizes. SHAKE formatter details are included for this project's SHAKE256 baseline. This is a reference map, not an approved RTL register/RAM map.

Source: [FIPS 205](https://nvlpubs.nist.gov/nistpubs/FIPS/NIST.FIPS.205.pdf); locally inspected PDF (local-only reference). Section and algorithm references below refer to the final standard. Numeric derived sizes below are calculated from its formulas.

Notation: B = bytes, b = bits; K/S/V = KeyGen/Sign/Verify. A size in B is a byte-string length. An integer width in b is a derived unsigned value width, not a prescribed RTL port width. The same pseudocode name can mean different things in different functions. Arrays may be streamed or aliased; their logical sizes must not simply be added to estimate RAM.

## 1. Parameter dictionary

| Symbol | Purpose / definition |
|---|---|
| `n` | Byte length of seeds, tree nodes, compressed public keys, and signature elements |
| `h` | Total hypertree height |
| `d` | Number of XMSS layers |
| `h′ = h/d` | Height of one XMSS tree |
| `a` | Height of one FORS tree; bits selecting one leaf |
| `k` | Number of FORS trees |
| `t = 2^a` | Leaves per FORS tree |
| `lgw = 4`, `w = 16` | WOTS digit width and base |
| `len1 = 2n` | Number of message digits in WOTS |
| `len2 = 3` | Number of checksum digits |
| `len = 2n+3` | Number of WOTS chains / signature elements |
| `m` | Hmsg output bytes: `ceil(ka/8)+ceil((h−h′)/8)+ceil(h′/8)` |
| `ℓ` | Number of n-byte elements compressed by Tℓ; `len` for WOTS, `k` for FORS |

Each column below applies to both `SLH-DSA-SHAKE-*` and `SLH-DSA-SHA2-*` (12 named parameter sets total). These are parameter values, not register widths. Source: Section 11, Table 2; WOTS derivations in Section 5.

| Quantity | 128s | 128f | 192s | 192f | 256s | 256f |
|---|---:|---:|---:|---:|---:|---:|
| n (B) | 16 | 16 | 24 | 24 | 32 | 32 |
| h | 63 | 66 | 63 | 66 | 64 | 68 |
| d | 7 | 22 | 7 | 22 | 8 | 17 |
| h′ | 9 | 3 | 9 | 3 | 8 | 4 |
| a | 12 | 6 | 14 | 8 | 14 | 9 |
| k | 14 | 33 | 17 | 33 | 22 | 35 |
| t | 4096 | 64 | 16384 | 256 | 16384 | 512 |
| len1 | 32 | 32 | 48 | 48 | 64 | 64 |
| len2 | 3 | 3 | 3 | 3 | 3 | 3 |
| len | 35 | 35 | 51 | 51 | 67 | 67 |
| m (B) | 30 | 34 | 39 | 42 | 47 | 49 |

## 2. Keys, message processing, and top-level outputs

Sources: Algorithms 18–25, Sections 9–10. `M_internal` below is a clarifying label: Algorithm 19/20 call it `M`; external Algorithms 22–25 construct it as `M′`.

| Variable | Purpose | Logical size | Modes |
|---|---|---|---|
| `SK.seed` | Generates WOTS and FORS secret elements through PRF | n B | K output; S input |
| `SK.prf` | Secret key for message randomization PRFmsg | n B | K output; S input |
| `PK.seed` | Public seed for domain separation in hash functions | n B | K/S/V |
| `PK.root` | Root of the top XMSS tree; verification reference | n B | K output; S/V input |
| `SK` | `SK.seed ∥ SK.prf ∥ PK.seed ∥ PK.root` | 4n B | K/S |
| `PK` | `PK.seed ∥ PK.root` | 2n B | K/V |
| `M` (external) | Application message | L B, application-dependent | S/V |
| `ctx` | Application context | C B, 0 ≤ C ≤ 255 | S/V |
| `toByte(|ctx|,1)` | Context length in message prefix | 1 B | S/V |
| Domain separator | Pure = 0; pre-hash = 1 | 1 B | S/V |
| `PH` | Selected pre-hash function; an identifier, not digest data | Encoding implementation-dependent | S/V, pre-hash |
| `OID` | DER identifier of pre-hash function | 11 B for four examples in Algorithms 23/25 | S/V, pre-hash |
| `PH_M` | Pre-hash of application message | 32 B for SHA-256/SHAKE128 examples; 64 B for SHA-512/SHAKE256 examples | S/V, pre-hash |
| `M′`, `M_internal` | Domain-separated input to internal signing/verifying | Pure: 2+C+L B; pre-hash: 2+C+|OID|+|PH_M| B | S/V |
| `addrnd` | Fresh additional random input for hedged signing | n B | S |
| `opt_rand` | `addrnd`, or `PK.seed` for deterministic signing | n B | S |
| `R` | Message randomizer, PRFmsg output; first signature element | n B | S produces; V reads |
| `digest` | Hmsg output from R, public key, internal message | m B | S/V |
| `md` | FORS message slice of digest | ceil(ka/8) B; first ka bits used | S/V |
| `tmp_idx_tree` | Byte slice before conversion/masking | ceil((h−h′)/8) B | S/V |
| `tmp_idx_leaf` | Byte slice before conversion/masking | ceil(h′/8) B | S/V |
| `idx_tree` | Bottom XMSS tree selector; shifts right by h′ per HT layer | h−h′ b initially | S/V |
| `idx_leaf` | WOTS/FORS key selector within current XMSS tree | h′ b | S/V |
| `PK_FORS` | Compressed FORS public key; message for bottom XMSS | n B | S/V |
| `SIG_FORS` | k selected secret elements with their authentication paths | k(a+1)n B | S produces; V consumes |
| `SIG_HT` | d XMSS signatures | (h+d·len)n B | S produces; V consumes |
| `SIG` | `R ∥ SIG_FORS ∥ SIG_HT` | [1+k(a+1)+h+d·len]n B | S output; V input |
| Boolean result | Whether reconstructed top root equals PK.root | 1 b logically | V output |
| `NULL`, `⊥` | Empty/failure markers, depending on use | No prescribed serialized width | K/S/V error paths |

KeyGen computes only the top-layer XMSS root. It does not process a message, compute R/md, or generate a FORS signature. Verify requires no SK.seed, SK.prf, or fresh signing randomness. Pure and pre-hash versions have the same key/signature sizes. SHA-256/SHAKE128 pre-hash examples are appropriate only for category 1; see Section 10.2.2 for other pre-hash requirements.

| Quantity | 128s | 128f | 192s | 192f | 256s | 256f |
|---|---:|---:|---:|---:|---:|---:|
| Each seed / node / R / PK_FORS (B) | 16 | 16 | 24 | 24 | 32 | 32 |
| SK (B) | 64 | 64 | 96 | 96 | 128 | 128 |
| PK (B) | 32 | 32 | 48 | 48 | 64 | 64 |
| digest (B) | 30 | 34 | 39 | 42 | 47 | 49 |
| md (B) | 21 | 25 | 30 | 33 | 39 | 40 |
| md meaningful bits | 168 | 198 | 238 | 264 | 308 | 315 |
| tmp_idx_tree (B) | 7 | 8 | 7 | 8 | 7 | 8 |
| idx_tree (b) | 54 | 63 | 54 | 63 | 56 | 64 |
| tmp_idx_leaf (B) | 2 | 1 | 2 | 1 | 1 | 1 |
| idx_leaf (b) | 9 | 3 | 9 | 3 | 8 | 4 |
| SIG_FORS (B) | 2912 | 3696 | 6120 | 7128 | 10560 | 11200 |
| SIG_HT (B) | 4928 | 13376 | 10080 | 28512 | 19200 | 38624 |
| SIG (B) | 7856 | 17088 | 16224 | 35664 | 29792 | 49856 |

## 3. WOTS variables

Sources: Algorithms 5–8. WOTS is used in all three modes: generating the top XMSS tree in K, signatures/tree leaves in S, and candidate public keys in V.

| Variable / scope | Purpose | Size / range |
|---|---|---|
| `M` in wots_sign / wots_pkFromSig | FORS public key or lower XMSS root being signed | n B, not the application message |
| `X` in chain | Starting chain value | n B |
| `tmp` in chain | Current chain value | n B |
| `sk` | One PRF-derived chain secret | n B; K/S only |
| `i`, `s` in chain | Start position and number of hash steps | Each 0..15; 4 b each; i+s ≤ 15 |
| `j` in chain | Hash step address | Executed values 0..14; 4 b sufficient |
| `i` in wots_* | Chain number | 0..len−1; ceil(log2(len)) b |
| `msg` before checksum append | Base-16 message digits | len1 × 4 b |
| `msg` after append | Message plus checksum digits | len × 4 b packed; len B if one byte per digit |
| `csum` before shift | Sum of `15−msg[i]` | 0..30n; ceil(log2(30n+1)) b |
| `csum` after shift | Checksum shifted left 4 for byte encoding | 0..480n; 13/14/14 b for n=16/24/32; serialized in 2 B |
| `sig`, `sig_ots` | Selected chain value for each chain | len × n B |
| `tmp[i]` in wots_pkGen / wots_pkFromSig | Chain endpoints for compression | n B each; len·n B total |
| `pk`, `pksig` | Compressed WOTS public key, also an XMSS leaf | n B |
| `skADRS`, `wotspkADRS` | Domain-specific copies of address | 32 B each in SHAKE; see address section |

Zero hash steps return the input unchanged; a signature digit of zero still produces a signature element.

| Quantity | 128s | 128f | 192s | 192f | 256s | 256f |
|---|---:|---:|---:|---:|---:|---:|
| WOTS signature / endpoint array (B) | 560 | 560 | 1224 | 1224 | 2144 | 2144 |
| Packed msg digits (b) | 140 | 140 | 204 | 204 | 268 | 268 |
| Chain index value width (b) | 6 | 6 | 6 | 6 | 7 | 7 |
| Unshifted checksum width (b) | 9 | 9 | 10 | 10 | 10 | 10 |

## 4. XMSS and hypertree variables

Sources: Algorithms 9–13. Local names `k` and `j` below are loop/index variables; they must not be confused with the global FORS parameter k.

| Variable / scope | Purpose | Size / range | Modes |
|---|---|---|---|
| `i` in xmss_node | Target node index at height z | 0..2^(h′−z)−1; up to h′ b | K/S |
| `z` in xmss_node | Target subtree height | 0..h′; ceil(log2(h′+1)) b | K/S |
| `node`, `lnode`, `rnode` | Subtree root, left child, right child | n B each; child pair 2n B | K/S |
| `idx` in xmss_sign / xmss_pkFromSig | Selected WOTS leaf | h′ b | S/V |
| `j` in xmss_sign | Authentication path level | 0..h′−1 | S |
| Local `k` in xmss_sign | Sibling index `(idx >> j) XOR 1` | Up to h′ b | S |
| `AUTH` | XMSS authentication path | h′ × n B | S/V |
| `sig` in XMSS | WOTS signature component | len·n B | S/V |
| `SIG_XMSS` | One WOTS signature followed by AUTH | (len+h′)n B | S/V |
| `M` in XMSS / HT | FORS public key or lower-layer root | n B | S/V |
| `node[0]`, `node[1]` in xmss_pkFromSig | Current and next candidate root | n B each; 2n B if both retained | S/V |
| Local `k` in xmss_pkFromSig | Authentication path level | 0..h′−1 | S/V |
| `root` in ht_sign | Current XMSS root to sign at next layer | n B | S |
| `node` in ht_verify | Current reconstructed XMSS root | n B | V |
| `SIG_tmp` | Current layer's XMSS signature | (len+h′)n B | S/V |
| `j` in ht_sign / ht_verify | Current hypertree layer | 0..d−1; ceil(log2(d)) b | S/V |
| `ADRS` in HT / KeyGen | Current layer/tree address | 32 B | K/S/V |

The FIPS node algorithms are recursive. Multiple recursive calls may retain child nodes and indices. The per-variable sizes above do not specify total stack size. An iterative RTL traversal needs a separately defined schedule and stack format.

| Quantity | 128s | 128f | 192s | 192f | 256s | 256f |
|---|---:|---:|---:|---:|---:|---:|
| XMSS AUTH (B) | 144 | 48 | 216 | 72 | 256 | 128 |
| One SIG_XMSS / SIG_tmp (B) | 704 | 608 | 1440 | 1296 | 2400 | 2272 |
| XMSS height z width (b) | 4 | 2 | 4 | 2 | 4 | 3 |
| HT layer index width (b) | 3 | 5 | 3 | 5 | 3 | 5 |

## 5. FORS variables

Sources: Algorithms 14–17. FORS runs in S/V, not in top-level KeyGen.

| Variable / scope | Purpose | Size / range |
|---|---|---|
| `md` | Message bits selecting leaves | ceil(ka/8) B; ka meaningful bits |
| `indices` | k selected leaf indices from base_2b(md,a,k) | k × a b packed; each index 0..2^a−1 |
| `i` in fors_sign / fors_pkFromSig | FORS tree number | 0..k−1; ceil(log2(k)) b |
| `idx` in fors_skGen | Secret-element index across forest | 0..k·2^a−1; a+ceil(log2(k)) b |
| `i` in fors_node | Global node index at height z | 0..k·2^(a−z)−1; up to a+ceil(log2(k)) b |
| `z` in fors_node | Target subtree height | 0..a; ceil(log2(a+1)) b |
| `sk` | Selected / generated secret element | n B |
| `node`, `lnode`, `rnode` in fors_node | Root and child values | n B each |
| `j` in sign / pkFromSig | Authentication path level | 0..a−1 |
| `s` in fors_sign | Local sibling index `(indices[i] >> j) XOR 1` | Up to a b |
| `AUTH`, `auth` | Authentication path for one FORS tree | a·n B; each entry n B |
| `node[0]`, `node[1]` in fors_pkFromSig | Current and next reconstructed node | n B each |
| `root[i]` in fors_pkFromSig | Root of FORS tree i | n B; root array k·n B |
| `pk`, `PK_FORS` | Hash compression of k roots | n B |
| `SIG_FORS` | k repetitions of selected sk followed by its AUTH | k(a+1)n B |
| `skADRS`, `forspkADRS` | Secret generation / root compression address copies | 32 B each for SHAKE |

| Quantity | 128s | 128f | 192s | 192f | 256s | 256f |
|---|---:|---:|---:|---:|---:|---:|
| One FORS AUTH (B) | 192 | 96 | 336 | 192 | 448 | 288 |
| FORS root array (B) | 224 | 528 | 408 | 792 | 704 | 1120 |
| Packed indices (b) | 168 | 198 | 238 | 264 | 308 | 315 |
| Forest global index width (b) | 16 | 12 | 19 | 14 | 19 | 15 |
| FORS height z width (b) | 4 | 3 | 4 | 4 | 4 | 4 |

## 6. ADRS field map

Source: Sections 4.2–4.3, Figures 2–9 and Table 1. ADRS is a domain-separated hash address, not an SRAM address. All encoded integers use big-endian byte order.

| Byte slice [start:end) | Field | Encoded size | Meaning |
|---|---|---|---|
| [0:4) | layer address | 4 B | XMSS layer, 0..d−1; FORS uses 0 |
| [4:16) | tree address | 12 B | XMSS tree within layer; at most 64 meaningful bits across the six sets |
| [16:20) | type | 4 B | Domain selector 0..6 |
| [20:24) | Key pair / padding | 4 B | WOTS/FORS key index; zero for TREE |
| [24:28) | Chain / height / padding | 4 B | WOTS chain index, tree node height, or zero |
| [28:32) | Hash / tree index / padding | 4 B | WOTS hash step, global FORS node index, XMSS node index, or zero |

| Type | Value | Final three words |
|---|---:|---|
| WOTS_HASH | 0 | key pair, chain, hash step |
| WOTS_PK | 1 | key pair, 0, 0 |
| TREE | 2 | 0, tree height, tree index |
| FORS_TREE | 3 | key pair, tree height, global forest tree index |
| FORS_ROOTS | 4 | key pair, 0, 0 |
| WOTS_PRF | 5 | key pair, chain, 0 |
| FORS_PRF | 6 | key pair, 0, global secret index |

`setTypeAndClear` clears the last 12 B before setting type-specific fields. `ADRS`, `skADRS`, `wotspkADRS`, and `forspkADRS` have the same structure; their simultaneous physical storage is an implementation choice.

For SHA2 only, `ADRSc` is 22 B: layer 1 B + tree 8 B + type 1 B + final fields 12 B, constructed as `ADRS[3] ∥ ADRS[8:16] ∥ ADRS[19] ∥ ADRS[20:32]`. Do not use this compressed input for SHAKE.

## 7. Hash inputs and outputs — SHAKE family

Source: Section 11.1. `M_internal` means the already prefixed internal message; `L_int = |M_internal|`. Sizes exclude SHAKE padding. Every primitive uses SHAKE256, even for the 128 parameter sets.

| Function | Exact byte order absorbed | Input size | Output size | Modes |
|---|---|---|---|---|
| PRF | PK.seed ∥ ADRS ∥ SK.seed | 2n+32 B | n B | K/S |
| PRFmsg | SK.prf ∥ opt_rand ∥ M_internal | 2n+L_int B | n B = R | S |
| Hmsg | R ∥ PK.seed ∥ PK.root ∥ M_internal | 3n+L_int B | m B = digest | S/V |
| F | PK.seed ∥ ADRS ∥ M1 | 2n+32 B | n B | K/S/V |
| H | PK.seed ∥ ADRS ∥ M2 | 3n+32 B | n B | K/S/V |
| T_len | PK.seed ∥ ADRS ∥ chain endpoints | (len+1)n+32 B | n B | K/S/V |
| T_k | PK.seed ∥ ADRS ∥ FORS roots | (k+1)n+32 B | n B | S/V |

`M1` is n B, `M2` is 2n B, and generic `Mℓ` is ℓn B. These names denote primitive inputs, not extra copies required in RAM.

SHA2 has the same algorithm-level input/output variable sizes, but its primitive internals differ: ADRSc, SHA-256/SHA-512, HMAC and MGF1, with truncation. The above absorption lengths/order are specifically the SHAKE definitions and cannot be reused as SHA2 formatter instructions (see Sections 11.2.1–11.2.2).

## 8. Conversion helpers and local scalar variables

Sources: Algorithms 1–4. Generic parameters in helpers are local: helper `n` means requested byte length; it need not equal the security parameter n.

| Variable / scope | Purpose | Size / bound |
|---|---|---|
| `max_checksum` in gen_len2 | Maximum WOTS checksum | 30n; 9/10/10 b for n=16/24/32 |
| `capacity` in gen_len2 | Representable digit capacity, w^len2 | 16, 256, then 4096; 13 b including final value |
| `len2` in gen_len2 | Computed checksum digit count | 1..3; 2 b; normally precomputed constant 3 |
| `X`, `n` in toInt | Input string and byte count | X: n B; count width depends on supported length |
| `total` in toInt | Accumulated big-endian integer | Up to 8n b |
| `x`, `n` in toByte | Integer and output byte count | x fits requested n B for valid encoding |
| `total` in toByte | Remaining integer while emitting bytes | Same value width as x |
| `S` in toByte | Encoded output string | n B |
| `i` in conversion loops | Current byte index | 0..n−1 |
| `X` in base_2b | Input bytes to unpack | At least ceil(out_len·b/8) B |
| `b` | Digit width | 4 for WOTS; a for FORS |
| `out_len` | Number of requested digits | len1 or len2 for WOTS; k for FORS |
| `in` | Input byte cursor | 0..ceil(out_len·b/8), includes final count |
| `out` | Output digit index | 0..out_len−1 |
| `bits` | Number of buffered bits | 0..b+7; ceil(log2(b+8)) b |
| `total` in base_2b | Bit reservoir | b+7 b with finite-width truncation; max 21 b for listed parameters |
| `baseb` | Output digit array | out_len × b b logically |

The mathematical base_2b pseudocode does not explicitly discard consumed high bits of total. A finite reservoir may discard them because later outputs use only the relevant low bits. FIPS Section 4.4 explicitly permits b+7-bit storage. Helper loop counters implemented with an end sentinel may need another bit beyond the executed-index width.

## 9. Mode dependency map and hardware implications

| Function / data family | KeyGen | Sign | Verify |
|---|---|---|---|
| Random seed generation | SK.seed, SK.prf, PK.seed | addrnd for hedged variant | None |
| Message prefix / optional pre-hash | — | Used | Used |
| PRFmsg / R generation | — | Used | R is read from SIG |
| Hmsg / md / tree and leaf selectors | — | Used | Used |
| FORS secret/tree generation | — | Used | — |
| FORS root reconstruction/compression | — | Used in Algorithm 19 | Used |
| WOTS secret/endpoint generation | Used for top tree | Used for signatures and tree leaves | — |
| WOTS signature to public key | — | Used by FIPS signing reconstruction | Used |
| XMSS subtree generation | Top-layer root only | Authentication paths | — |
| XMSS signature to root | — | Used between HT layers | Used through all layers |
| Hypertree layer scheduling | Top layer fixed | Used | Used |
| Output | SK and PK | SIG | Boolean |

A practical RTL planning baseline, **not a selected project decision**:

- A shared n-byte data register can be 256 b wide if all six parameter configurations are supported; only the selected n bytes are active.
- Hmsg output needs at most 49 B = 392 b; selected tree/leaf values need at most 64 b / 9 b. The encoded ADRS tree field remains 96 b for SHAKE.
- WOTS chain position/step counts need 4 value bits; the chain number needs at most 7 value bits. A loop storing a terminal count must be checked separately.
- WOTS checksum serialized scratch can be 16 b. An unshifted checksum alone needs at most 10 b.
- A global FORS node index needs at most 19 value bits across these parameter configurations; ADRS encodes it in 32 b.
- Message length, SRAM pointers, DMA lengths, job opcode, FSM state, ready/valid, and error codes have no widths prescribed by FIPS 205. They require an IP interface/schedule decision.
- SHAKE256's Keccak state is 1600 b and its rate is 1088 b = 136 B. Extra round/intermediate registers and absorb/squeeze counters depend on the SHAKE core implementation, which has not been inspected here.
- Signature size is not a minimum internal RAM requirement. Streaming, message replay, address copies, recursive/iterative traversal, and concurrent live values determine physical storage. Full pure signing reads the internal message in both PRFmsg and Hmsg, so a streaming design must supply it twice or retain it.

This map covers standard algorithm variables, not every signal in an unspecified RTL implementation. Names such as tmp, node, sig, M, i, j, k, s, and total must be interpreted with their function scope.
