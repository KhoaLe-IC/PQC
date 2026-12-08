# WOTS controller unit test

Run from the project root:

```sh
make -C sim controller
make -C sim controller LANES=1
make -C sim controller LANES=4
```

The default is two lanes. The target regenerates deterministic vectors, compiles
with Verilog-2005, and runs `tb_wots_controller.v`. A failure calls `$fatal(1)` so
Make exits unsuccessfully. The testbench does not modify or force DUT internals.

## What is connected

- A synchronous RAM model supplies the existing job-slot read interface.
- Mock chain lanes accept real commands and return synthetic, distinct 128-bit
  values after different delays. Each lane holds its endpoint until accepted.
- A mock SHAKE responder accepts and checks the entire 608-byte compression
  message, then returns its precomputed Python hashlib digest in two beats.
- The output consumer applies reproducible backpressure.

`scripts/gen_controller_vectors.py` creates six jobs: KeyGen, Sign, PK_FROM_SIG,
then the same modes with different data. Only the initial reset is asserted.
The generator uses the existing software reference for the expected WOTS digits.
Synthetic endpoints are intentionally independent of the command fields: the
scoreboard separately checks command fields and returned-value routing.

## Checks

- Every chain 0..34 dispatched exactly once, correct PRF/start/step fields.
- Correct seeds/ADRS sent to lanes and signature element paired with each chain.
- Endpoint completion counts and ordered signature output.
- Compression request lengths/tag and ownership after all endpoints are collected.
- All 76 accepted compression beats: public seed, reconstructed ADRS_PK, endpoints.
- Request, command, hash-input and output payload stability during stalls.
- Correct response assembly, output last markers and no extra output after completion.
- Exactly one slot release, idle cleanup, secret-seed clearing and timeouts.

The timing numbers printed are **mock-environment cycles**, not WOTS performance
measurements. This unit test does not validate real chain hashes, the actual
SHAKE service, Frame RX stream parsing, DMA/bus integration, reset in mid-job,
all possible arbitration timings, or standards compliance. Use the existing
lane/SHAKE/system regressions for those layers. It shares `digits_of` with the
project reference, so it is not an independent validation of that reference.

A corruption check was also performed: changing one expected compression byte
caused the scoreboard to report a mismatch and exit unsuccessfully; the original
vector was restored afterward.
