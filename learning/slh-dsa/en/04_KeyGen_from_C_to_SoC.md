# Lesson 4 — Trace KeyGen from C to a preliminary SoC design

[Start here](README.md) · [Previous lesson](03_Write_a_preliminary_spec.md)

**Goal:** understand exactly what this cloned C repo does during KeyGen, then turn that call path into a *candidate* block diagram. The diagram is for review, not a complete RTL specification.

## 1. Use one configuration

For this walkthrough, use `sphincs-shake-128f` with `THASH=simple`. The repo's `ref/Makefile` defaults to **SHA2-128f**, so specify the configuration explicitly when building. Do not mix outputs from different parameter sets or hash variants.

From the `Post_Quantum_Cryptography` repository root:

```bash
make -C software/sphincsplus-dev/ref test PARAMS=sphincs-shake-128f THASH=simple
```

This command runs the local FORS and SPHINCS+ tests. It is a useful software sanity check, not proof that an FPGA design or a FIPS 205 implementation is correct. The network demo and stress tools are unnecessary for this KeyGen study.

## 2. Read this call path, in this order

| Order | File and function | One question to answer |
|---|---|---|
| 1 | [`ref/api.h`](../../../software/sphincsplus-dev/ref/api.h): key sizes and KeyGen API | What are the public inputs and outputs? |
| 2 | [`ref/sign.c`](../../../software/sphincsplus-dev/ref/sign.c): `crypto_sign_keypair` | Where do the random seed bytes come from? |
| 3 | Same file: `crypto_sign_seed_keypair` | How are the seed pieces copied into SK and PK? |
| 4 | [`ref/merkle.c`](../../../software/sphincsplus-dev/ref/merkle.c): `merkle_gen_root` | Why must KeyGen compute the top-tree root? |
| 5 | [`ref/utilsx1.c`](../../../software/sphincsplus-dev/ref/utilsx1.c): `treehashx1` | Where are intermediate tree nodes kept? |
| 6 | [`ref/wotsx1.c`](../../../software/sphincsplus-dev/ref/wotsx1.c): `wots_gen_leafx1` | How is one WOTS leaf generated? |
| 7 | [`ref/hash_shake.c`](../../../software/sphincsplus-dev/ref/hash_shake.c): `prf_addr`; [`ref/thash_shake_simple.c`](../../../software/sphincsplus-dev/ref/thash_shake_simple.c): `thash` | Which paths call SHAKE256? |

Stop after you can explain the arrows below. You do not need to understand every loop or macro on the first pass.

## 3. The actual KeyGen flow in this C implementation

```mermaid
flowchart TD
    RNG["randombytes: 3n-byte seed"] --> COPY["Copy three n-byte seed parts"]
    COPY --> SK0["SK.seed, SK.prf, PK.seed"]
    SK0 --> ROOT["Compute top-tree root"]
    ROOT --> SK["SK = SK.seed || SK.prf || PK.seed || PK.root"]
    ROOT --> PK["PK = PK.seed || PK.root"]
```

For the chosen configuration, `n = 16` bytes. Therefore the seed is **48 bytes**, the secret key **64 bytes**, and the public key **32 bytes**. Read these sizes from `params-sphincs-shake-128f.h` and the formulas in `params.h`; do not memorize them as sizes for every parameter set.

The root computation follows another path:

```mermaid
flowchart TD
    ROOT["merkle_gen_root"] --> TH["treehashx1: visit top-tree leaves"]
    TH --> LEAF["wots_gen_leafx1: generate each leaf"]
    LEAF --> PRF["prf_addr: derive secret chain starts"]
    LEAF --> CHAIN["Repeated thash: WOTS chains"]
    LEAF --> COMP["thash: compress WOTS public key to a leaf"]
    TH --> NODE["thash: combine left and right tree nodes"]
    NODE --> ROOTOUT["PK.root"]
```

For this configuration, the top subtree height is `SPX_FULL_HEIGHT / SPX_D = 66 / 22 = 3`, so this root computation visits **8 leaves**. `treehashx1` stores temporary nodes on a small software stack. Those facts help you ask what hardware buffer and controller might be needed; they do not yet specify a physical RAM size.

## 4. Separate dataflow from control

**Data:** seed, address, current chain value, leaf, tree node, root, PK, SK.

**Control:** which leaf or chain step to compute next, when to combine nodes, start/busy/done, and error handling.

In the C implementation, loops and function calls provide control; arrays and stack variables hold data. On FPGA, these often become a controller and buffers/RAM, with a reusable hash datapath.

| Observation in C | Candidate hardware responsibility |
|---|---|
| `randombytes(seed, ...)` | Randomness interface; its trusted source is an open design requirement |
| `memcpy` into SK and PK | Key assembly/storage; this could remain in firmware initially |
| Address setters | Address generator or firmware-supplied address fields |
| `prf_addr` and `thash` | A SHAKE256-based engine with the required input formatting |
| Repeated WOTS chain loop | Chain counter and buffer for the current value |
| `treehashx1` stack | Temporary node buffer and tree traversal controller |

**A C function is not automatically a separate IP core.** The same hash datapath can serve PRF, chain, leaf compression, and tree-node hashing. Conversely, a full KeyGen IP needs more than just a SHAKE core: it must arrange addresses, visit leaves, manage intermediate nodes, and assemble the root.

## 5. One preliminary architecture to discuss

```mermaid
flowchart LR
    CPU["CPU firmware<br/>requests KeyGen and assembles keys"] -->|"seed and command"| IF["IP interface"]
    IF --> CTRL["Root-generation controller"]
    CTRL --> ADR["Address and counters"]
    CTRL --> BUF["Chain and node buffers"]
    ADR --> HASH["Reusable SHAKE256 engine"]
    BUF <--> HASH
    HASH -->|"root"| IF
    IF --> CPU
```

This is a **CPU + accelerator proposal**: CPU obtains the seed and builds PK/SK; the IP computes the top-tree root. The design could be split differently. In particular, whether the CPU may perform part of KeyGen and how a trusted random source is provided must be confirmed before calling this the project architecture.

For a first SoC specification, write each block's *job* and the data entering and leaving it. Leave bus protocol, register offsets, exact BRAM use, cycle counts, and Artix-7 fit as TBD until investigated.

## 6. Important repo-specific checks

- The cloned fork originally had a `ref/api.h` comment listing the PK pieces in the opposite order from `ref/sign.c`. The KeyGen naming cleanup corrected the comment to match the executed code: `PK.seed || PK.root`. This is a reminder to verify comments against code and the final standard.
- This is a SPHINCS+ research fork. Use its C dataflow for learning, but use [FIPS 205](https://nvlpubs.nist.gov/nistpubs/FIPS/NIST.FIPS.205.pdf) to define final SLH-DSA requirements. `robust` and Haraka configurations should not silently enter an FIPS 205 design.
- The keygen test program in `ref/test/` writes binary key files. For the first learning pass, the local `make ... test` command above avoids that network-demo workflow.

## 7. Your small deliverable

Write a one-page KeyGen note containing:

1. Input and output sizes for **only** the selected configuration.
2. The call path from `crypto_sign_keypair` to `PK.root`.
3. One dataflow diagram with seed, root, SK, and PK.
4. Three candidate hardware jobs and the questions still open.

If you can explain that page without reading the code aloud, you are ready to draft the KeyGen architecture. **Sign**, then **Verify**, are the later SLH-DSA stages; **Encaps** belongs to a KEM such as ML-KEM, not this signature algorithm.
