# PQC hardware and SoC research

Research, design notes and FPGA integration work for post-quantum cryptography, focused on WOTS+ acceleration and a future **SLH-DSA-SHAKE-128f** accelerator.

The immediate course project is the WOTS Accelerator SoC, with a defense scheduled for **21 November 2026**. The full SLH-DSA diagrams are functional design proposals; they are not evidence of completed RTL, measured performance or standards compliance. Cyclone II is the current course-project target; the exact board and final full-SLH-DSA platform remain open.

## Start here

- [Current design context](design/slh-dsa/DESIGN_CONTEXT.md): decisions, proposals and unresolved questions.
- [Editable architecture](design/slh-dsa/diagrams/current/SLH_DSA_Accelerator_SoC_Single_Page.drawio): SoC, accelerator internals and job/operation workflows.
- [Architecture preview](design/slh-dsa/diagrams/current/SLH_DSA_Single_Page.png).
- [FSM and operation explanation](design/slh-dsa/FSM_AND_OPERATION_WORKFLOWS.md).
- [WOTS implementation repository](https://github.com/KhoaLe-IC/wots_engine): maintained independently.
- [SLH-DSA learning guide](learning/slh-dsa/README.md).

## Repository layout

```text
PQC-git/
├── AGENTS.md
├── design/slh-dsa/       Architecture, specifications and editable diagrams
├── docs/                Public documentation and AI collaboration guides
├── hardware/            FPGA sources and attributed SHAKE256 dependency
├── software/            SPHINCS+ reference submodule
├── learning/slh-dsa/     Original learning material
├── scripts/             Generation and repository-checking tools
└── templates/           Engineering templates
```

Downloaded papers, standards PDFs, research reports, personal notes, archived references and the independent WOTS checkout are stored outside this Git repository in `../PQC-local/`.

## Generate diagrams

Requires Python 3, Pillow and the `rsvg-convert` executable (librsvg). From the repository root:

```bash
python3 scripts/diagrams/build_single_page.py
```

Outputs go to `design/slh-dsa/diagrams/current/`. SVG/PNG files are generator previews; the native `.drawio` source remains editable in diagrams.net. Existing validation records describe checks for their recorded revision, not all future edits.

## Reference checkout

`software/sphincsplus-dev` is a Git submodule. Clone with:

```bash
git clone --recurse-submodules <this-repository-url>
```

For an existing checkout:

```bash
git submodule update --init --recursive
```

The local `../PQC-local/checkouts/WOTS_Engine/` repository is deliberately independent. It is not downloaded by cloning this repository. See [third-party and nested repository notes](THIRD_PARTY.md).

## Collaboration and publishing

Read [AGENTS.md](AGENTS.md) for AI collaboration and source-verification rules. See the [publishing checklist](docs/PUBLISHING.md) before the first push. The reorganization did not commit, push, discard local changes or rewrite Git history.
