# Hardware project files

`quartus_cyclone_ii/` contains the existing Quartus project and constraints. It is not proof that the full SLH-DSA accelerator has been implemented. Confirm board/device assignments before use. Current architecture and implementation status are documented in `design/slh-dsa/DESIGN_CONTEXT.md` at the repository root.

WOTS implementation work is maintained in the independent WOTS repository linked from the root README.

## SHAKE256 source

[Leader SHAKE256 implementation](third_party/keccak-mlkem/README.md) is vendored with its upstream license and exact revision recorded in [UPSTREAM.json](third_party/keccak-mlkem/UPSTREAM.json). Main module: `Implementation/rtl/modules/shake256_sponge.v`; tests: `Implementation/testbench/`. It requires an integration wrapper; download does not establish correctness or Cyclone II timing/resource results.
