# PQC hardware and SoC research

FPGA implementation, architecture and learning material for post-quantum cryptography, focused on the WOTS+ accelerator and the planned SLH-DSA-SHAKE-128f IP.

## Start here

- [WOTS+ and SHAKE256 RTL](slh-dsa-shake-rtl/README.md) contains the source, simulation commands and AXI/Avalon interfaces for the first implementation milestone.
- [SLH-DSA design context](design/slh-dsa/DESIGN_CONTEXT.md) records the full-IP design decisions and open questions.
- [Editable architecture](design/slh-dsa/diagrams/current/SLH_DSA_Accelerator_SoC_Single_Page.drawio), [preview](design/slh-dsa/diagrams/current/SLH_DSA_Single_Page.png) and [operation workflows](design/slh-dsa/FSM_AND_OPERATION_WORKFLOWS.md) describe the planned design.
- [SLH-DSA learning guide](learning/slh-dsa/README.md) explains the algorithm.

## Repository layout

```text
slh-dsa-shake-rtl/  WOTS+, SHAKE256, testbenches and bare-metal examples
design/slh-dsa/    Architecture, specifications and editable diagrams
hardware/legacy/   Earlier Quartus project shell and SHAKE256 snapshot
software/          SPHINCS+ reference submodule
learning/slh-dsa/  Learning material
docs/              Public documentation and collaboration guides
scripts/           Diagram generation and repository checks
templates/         Engineering templates
```

The [SPHINCS+ reference checkout](software/README.md) can be initialized with `git submodule update --init --recursive`. The RTL simulation has its own Python reference and can run immediately after a regular clone.

See [third-party attribution](THIRD_PARTY.md) and the [publication checklist](docs/PUBLISHING.md) for repository boundaries. The [older WOTS repository](https://github.com/KhoaLe-IC/wots_engine) contains earlier project materials.
