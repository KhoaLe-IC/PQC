# Lesson 4 — Trace KeyGen from C to a preliminary SoC design

[Start page](README.md) · [Previous lesson](03_Viet_spec_so_bo.md) · [English edition](en/04_KeyGen_from_C_to_SoC.md)

**Goal:** Understand exactly what the reference C code does during KeyGen, then turn its call sequence into a *candidate* block diagram. This diagram supports discussion and review, not a complete RTL specification.

## 1. Use a single configuration

Use `sphincs-shake-128f` with `THASH=simple` here. The repository's `ref/Makefile` defaults to **SHA2-128f**, so explicitly select the configuration when building. Do not mix outputs from different parameter sets or hash variants.

From the `Post_Quantum_Cryptography` repository root:

```bash
make -C software/sphincsplus-dev/ref test PARAMS=sphincs-shake-128f THASH=simple
```

This runs the internal FORS and SPHINCS+ tests. It is a software smoke check, not proof of FPGA correctness or a correct FIPS 205 implementation. Network demos and stress testing are unnecessary for this KeyGen study.

## 2. Read the call sequence in this order

| Order | File and function | One question to answer |
|---|---|---|
| 1 | [`ref/api.h`](../../software/sphincsplus-dev/ref/api.h): key sizes and KeyGen API | What are the public inputs and outputs? |
| 2 | [`ref/sign.c`](../../software/sphincsplus-dev/ref/sign.c): `crypto_sign_keypair` | Where do the random seed bytes come from? |
| 3 | Same file: `crypto_sign_seed_keypair` | How are seed portions copied into SK and PK? |
| 4 | [`ref/merkle.c`](../../software/sphincsplus-dev/ref/merkle.c): `merkle_gen_root` | Why must KeyGen compute the top-tree root? |
| 5 | [`ref/utilsx1.c`](../../software/sphincsplus-dev/ref/utilsx1.c): `treehashx1` | Where are intermediate tree nodes stored? |
| 6 | [`ref/wotsx1.c`](../../software/sphincsplus-dev/ref/wotsx1.c): `wots_gen_leafx1` | How is a WOTS leaf generated? |
| 7 | [`ref/hash_shake.c`](../../software/sphincsplus-dev/ref/hash_shake.c): `prf_addr`; [`ref/thash_shake_simple.c`](../../software/sphincsplus-dev/ref/thash_shake_simple.c): `thash` | Which paths call SHAKE256? |

Stop once you can explain the arrows below. You do not need to understand every loop or macro on the first reading.

## 3. Actual KeyGen flow in the C code

![Actual KeyGen flow in the C code](diagrams/04_keygen_flow_c.svg)

> 💡 **Interactive exploration:** [Open the interactive Archify diagram (fullscreen / presentation)](diagrams/04_keygen_flow_c.html)

For the selected configuration, `n = 16` bytes. The seed is therefore **48 bytes**, the secret key **64 bytes**, and the public key **32 bytes**. Read these sizes from `params-sphincs-shake-128f.h` and the formulas in `params.h`; do not memorize them as fixed for every parameter set.

Root computation follows this flow:

![Detailed top-tree root computation flow](diagrams/04_root_computation_flow.svg)

> 💡 **Interactive exploration:** [Open the interactive Archify diagram (fullscreen / presentation)](diagrams/04_root_computation_flow.html)

For this configuration, the top subtree height is `SPX_FULL_HEIGHT / SPX_D = 66 / 22 = 3`, so root computation visits **8 leaves**. `treehashx1` stores temporary nodes on a small software stack. These details suggest possible hardware buffers and controllers; they do not directly specify physical RAM capacity.

## 4. Separate dataflow from control

**Data:** seeds, addresses, current chain values, leaves, tree nodes, root, PK, SK.

**Control:** selecting the next leaf or chain step, deciding when to combine nodes, start/busy/done signaling, and error handling.

In C, loops and function calls provide control; arrays and stack variables store data. On an FPGA, these typically become controllers (FSMs) and buffers/RAM, together with a reusable hash datapath.

| Observation in C | Candidate hardware responsibility |
|---|---|
| `randombytes(seed, ...)` | Randomness interface; a trusted source is an open design requirement |
| `memcpy` into SK and PK | Key assembly/storage; initially may remain in firmware |
| Address-setting functions | Address generator or firmware-provided address fields |
| `prf_addr` and `thash` | SHAKE256-based accelerator with required input formatting |
| Repeated WOTS chain loops | Chain counters and current-value buffers |
| `treehashx1` stack | Temporary-node buffer and tree-traversal controller |

**One C function does not automatically become a separate IP core.** The same hash datapath can serve PRF, chains, leaf compression, and tree-node hashing. Conversely, a complete KeyGen IP needs more than a SHAKE core: it must sequence ADRS, traverse leaves, manage intermediate nodes, and assemble the root.

## 5. A preliminary architecture for discussion

![Preliminary SoC architecture for SPHINCS+ KeyGen](diagrams/04_preliminary_soc_arch.svg)

> 💡 **Interactive exploration:** [Open the interactive Archify diagram (fullscreen / presentation)](diagrams/04_preliminary_soc_arch.html)

This is a **CPU + accelerator proposal**: the CPU receives seeds and constructs PK/SK; hardware computes the top-tree root. Other partitions are possible. Whether the CPU may perform part of KeyGen and how trusted randomness is supplied must be confirmed before treating this as the project's official architecture.

For the first SoC specification, write each block's *responsibility* and input/output data. Leave bus protocol, register offsets, exact BRAM capacity, cycle counts, and Artix-7 fit as TBD until investigated.

## 6. Important repository notes

- The original fork had a comment in `ref/api.h` listing PK portions in the reverse order from `ref/sign.c`. The group corrected it to match the implementation: `PK.seed || PK.root`. Always cross-check comments against code and the official standard.
- This is a SPHINCS+ research fork. Use its C dataflow for learning, but use official [NIST FIPS 205](https://nvlpubs.nist.gov/nistpubs/FIPS/NIST.FIPS.205.pdf) to define final SLH-DSA requirements. Do not independently add `robust` or Haraka configurations to a FIPS 205 design.
- The keygen test program in `ref/test/` writes binary key files. For the first lesson, the `make ... test` command above avoids this more complex network-demo workflow.

## 7. Your small deliverable

Write one page of KeyGen notes covering:

1. Input/output sizes for **only** the selected configuration.
2. The call sequence from `crypto_sign_keypair` to `PK.root`.
3. A dataflow diagram with seed, root, SK, PK.
4. Three candidate hardware responsibilities and open questions.

If you can explain this page without reading every line of code aloud, you are ready to sketch the KeyGen architecture. **Sign**, then **Verify**, are the next SLH-DSA stages; **Encaps** belongs to a KEM such as ML-KEM, not this signature algorithm.
