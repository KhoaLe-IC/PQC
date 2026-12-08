# WOTS+ and SHAKE256 RTL

This is the first implementation milestone for an FPGA SLH-DSA-SHAKE-128f accelerator. It implements the WOTS+ operations `PKGEN`, `SIGN` and `PK_FROM_SIG` (public-key recovery). FORS, XMSS and complete SLH-DSA KeyGen, Sign and Verify are planned.

## Simulate from a clean clone

Use GNU Make, Python 3 and Icarus Verilog. The `all` target also needs Verilator. Run these commands from this project directory.

```sh
make -C sim shake base_w lane controller LANES=2
make -C sim system avalon LANES=2
make -C sim firmware_vectors
```

Use `LANES=1` to select the single-lane configuration in the controller and wrapper tests. `system` and `avalon` run all three WOTS+ modes with four jobs per batch by default. The Python scripts generate deterministic inputs and expected outputs. With a different `NJOBS`, run `make -C sim vectors NJOBS=<count>` first to replace the existing vectors.

`make -C sim regression_axi` and `make -C sim regression_avalon` exercise 100 cases per mode with one WOTS job per start. Both use the same arrays as the bare-metal regressions. `make -C sim firmware_headers` regenerates their C headers.

## Source layout

| Directory | Contents |
| --- | --- |
| [`rtl/wots/`](rtl/wots/) | Job controller, base-w conversion, chain lanes and hash routing |
| [`rtl/shake/`](rtl/shake/) | SHAKE256 service with 64-bit ready/valid streams |
| [`rtl/third_party/`](rtl/third_party/) | Vendored Keccak permutation, sponge and padding RTL |
| [`rtl/common/`](rtl/common/) and [`rtl/include/`](rtl/include/) | Shared memory and WOTS+ definitions |
| [`rtl/soc/`](rtl/soc/) | AXI and Avalon wrappers, CSR control and stream framing |
| [`tb/`](tb/) and [`scripts/`](scripts/) | Self-checking testbenches, Python reference and vector tools |
| [`sw/`](sw/) | Bare-metal examples for KV260 and DE2, requiring the corresponding platform or BSP |

The published milestone covers RTL and simulation. The complete Vivado and Quartus board builds are deferred. See the [interfaces](docs/interfaces.md) for frame sizes, register offsets and SHAKE256 handshakes.

## Attribution

The [vendored Keccak RTL](rtl/third_party/keccak-mlkem/) carries the [upstream Apache-2.0 license](rtl/third_party/keccak-mlkem/LICENSE) and [revision record](rtl/third_party/keccak-mlkem/UPSTREAM.json). A license for original project code has yet to be selected. See the [repository attribution notes](../THIRD_PARTY.md).
