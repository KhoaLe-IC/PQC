# SLH-DSA IP / SoC discussion context

Updated: 2026-10-07. This is a baseline for continuing the discussion, not a completed specification or implementation evidence. The user's latest instructions may change this baseline.

## Goal and existing components

- The user wants to design an **IP that implements the SLH-DSA algorithm**; the SoC is for integrating and testing the IP.
- The user reports having a SHAKE256 IP built by someone else. Its interface has not been identified/verified in this discussion.
- Do not independently switch to running SLH-DSA on the CPU and offloading only hashes.

## Architecture figures used as discussion references

- [Merged IP diagram](merged/slh-dsa-ip-full.svg), [PNG](merged/slh-dsa-ip-full.png): controller on the left; datapath at the upper right; internal bus and shared memory below; wrapper at the bottom. The user requested and agreed to combine the IP/datapath into one figure.
- [FSM](structural/03-controller-fsm.svg) and [SoC](structural/04-soc.svg) are supporting figures.
- [Review](ARCHITECTURE_REVIEW.md) records points needing clarification; [Rev. B notes](REV_B_NOTES.md) records choices included in the revision.

The option shown in these figures includes one shared SHAKE core, hierarchical FSMs, one hash request in flight, shared TreeHash for FORS/XMSS, SRAM staging, a CSR/RX/TX wrapper, and firmware-managed DMA replay. This is a functional baseline the user requested after review; it does not mean every interface/execution schedule has been finalized.

**Latest choice, 2026-10-07:** the user favors and selected two separate tree-processing controllers for FORS and XMSS as the discussion baseline. Shared TreeHash is not a constraint on the new option. The older SVG/PNG figures still depict the earlier shared-tree option. The editable draw.io document added on 2026-10-11 depicts the two-controller option; it does not replace the older reference images. One shared SHAKE256 remains the current baseline; no additional core or simultaneous execution of two hashes has been selected. Separate controllers do not automatically imply separate physical RAM or prove speedup.

The CPU acts as host/driver in this approach; DMA transfers data. WOTS/FORS/XMSS need both control and supporting logic, but a dedicated hash core for each block is not assumed.

## Editable diagram artifact — 2026-10-11

The user requested a professional, editable draw.io file based on the five PNG references in `docs/archive/diagram-references/`. Created [SLH_DSA_Accelerator_SoC.drawio](diagrams/current/SLH_DSA_Accelerator_SoC.drawio) with SoC integration, combined accelerator/controller/datapath, and controller FSM pages. It uses separate FORS/XMSS tree controllers and one shared SHAKE256. Interface details remain proposals from the existing draft; requesting this drawing does not approve them. Native XML checks and matching preview inspection were performed; a draw.io editor round-trip was not performed.

## Current learning starting point

The user wants the AI to act as a thinking partner and assume they do not yet know the architecture. Their own model is: internal RAM + controller + WOTS engine + FORS engine + XMSS engine + hash core + hash formatter.

Work with the user to check and assign functions starting from this model. Do not require them to accept or memorize the entire earlier diagram before discussing it.

The user clarified that they imagine WOTS/FORS/XMSS engines with their own computational datapaths and are leaning toward an XMSS controller. Continue evaluating this model; it does not confirm a dedicated hash core per engine. Separate datapaths can still share one SHAKE. Do not retain shared-tree organization as a mandatory constraint while the user is considering a different engine partitioning.

Questions already explained: R uses PRFmsg, and the digest uses Hmsg; message preprocessing can be a separate function that calls shared SHAKE and extracts md/idx_tree/idx_leaf for FORS and the hypertree. An XMSS controller handles one tree/layer; hypertree scheduling still needs an assigned owner. These are AI proposals for assigning responsibilities, not automatically finalized module boundaries. Hash sharing, message preprocessing placement, and the XMSS/hypertree boundary still need specification.

## Unresolved / unverified items

[BLOCK_INTERFACES_DRAFT.md](BLOCK_INTERFACES_DRAFT.md), v0.1, dated 2026-10-07, was created in response to the request to define each block's inputs/outputs/interfaces together. It uses two separate tree controllers and proposes command/completion, hash request/result, memory request/response, and buffers in internal RAM. The protocols, operation names, and Message Processing/hypertree boundaries in this draft have not been approved by the user; it is not an RTL port list.

- Parameter set is now 128f (2026-10-13); SHAKE family follows the existing SHAKE256-core baseline. Pure/HashSLH-DSA support remains open. KeyGen/Sign/Verify remain the design target.
- SHAKE core: full XOF or permutation; ports, width, endianness, padding, absorb/squeeze, latency, reset, and state-saving capability.
- Final CPU/board/target, bus protocol/width, and clock domains. An older README mentioning Artix-7 does not automatically constrain the new discussion.
- CSR map, DMA replay contract, stream framing/order, RAM capacity/ports/lifetime, errors/abort/completion.
- Randomness source, key provisioning/export, zeroization, and side-channel/fault requirements.
- Working RTL, simulation, synthesis, timing, resources, and energy for this entire architecture have not been established by the figures.

## Source-use principles

SPHINCSLET, Huang, and Jang are references for particular aspects. Do not attribute this project's single-core architecture or interfaces to those authors. Do not assume every SPHINCS+ implementation is compatible with FIPS 205 final. The FIPS 205 algorithm specification and an IP interface specification are different types of document.

## Maintaining the baseline

When a new decision is made, update the relevant section and record the reason/person confirming it if consequential. Label an AI hypothesis as a proposal. Preserve enough history to distinguish an older figure, the current figure, and an idea being reconsidered.


## Single-page diagram layout — user request, 2026-10-11

The user requested one page with SoC architecture on the left, the expanded SLH-DSA IP on the right, and the job-level FSM below both. The primary editable artifact is now [SLH_DSA_Accelerator_SoC_Single_Page.drawio](diagrams/current/SLH_DSA_Accelerator_SoC_Single_Page.drawio). This supersedes the earlier three-page presentation preference, without finalizing proposed interfaces or implementation scope.

The exact generated XML was loaded in diagrams.net; native label clipping was fixed and final DOM overflow/console checks were clear. This verifies diagram import/rendering, not RTL or a save/export round-trip. Review details are in [DISPLAY_AND_CONTENT_REVIEW.md](diagrams/current/DISPLAY_AND_CONTENT_REVIEW.md).

## AXI protocol discussion — 2026-10-11

User preference under evaluation: AXI4-Lite for SoC control and AXI4-Stream for DMA–IP links. AI recommendation: AXI4-Lite for CPU access to accelerator/DMA CSRs; AXI4-Stream for MM2S→IP RX and IP TX→S2MM; full AXI4 memory-mapped for DMA↔system RAM bulk transfers. Do not interpret this as selecting AXI4-Lite for every system-memory transaction. Final protocols, widths and DMA implementation are not yet confirmed. Stream framing, last-beat byte enables, backpressure, replay and completion semantics remain to be specified. Internal engine/hash/RAM interfaces need not use AXI.

## Consolidated protocol baseline — 2026-10-11

The user accepted consolidation after the AXI recommendation. Baseline: AXI4-Lite for CPU access to IP/DMA CSRs, AXI4-Stream for DMA–IP RX/TX, AXI4 memory-mapped for DMA–RAM. See [ARCHITECTURE_CONSOLIDATION.md](ARCHITECTURE_CONSOLIDATION.md) for responsibilities, proposal status and open items. JOB/I/O Policy remains a functional view (AI recommendation: inside Top Controller); key/job storage remains a logical view; mutable ADRS is engine-local. SHAKE adapter scope awaits core inspection. These clarifications supersede ambiguous standalone-module implications in older diagrams.

## Controller modes and removal of policy box — 2026-10-11

User approved improving the diagram with separate KeyGen, Sign and Verify control sequences under the shared job lifecycle. One Top Controller module with a latched operation and distinct sequences is the proposed RTL organization; this does not select three independent top controllers. Removed the standalone JOB/I/O POLICY box and merged replay/I/O coordination into Top Controller. Existing Message Processing↔Top and Top↔wrapper links carry that coordination. The single-page diagram now expands execution into three mode rows, retains the SoC/IP above, and is 3500×3000 drawing units. Mode rows are conceptual sequences; transfer/computation overlap and detailed state transitions remain to be specified.

### Diagram presentation update — 2026-10-11

User requested the supplied plain engineering reference style: square boxes, monochrome connectors, white/light-gray fills and concise centered module labels. HOST / ACCELERATOR CONTRACT and INTEGRATION ITEMS TO SPECIFY may contain detailed text despite the two-sentence module limit. This is a presentation decision; architecture capabilities and open integration questions are unchanged.

## Parameter selection — 2026-10-13

User selected 128f. With the existing SHAKE256 baseline, diagram now targets SLH-DSA-SHAKE-128f: n=16 bytes, h=66, d=22, h′=3, a=6, k=33, w=16, WOTS len=35, Hmsg output m=34 bytes. PK=32 bytes, SK=64 bytes, signature=17,088 bytes (FIPS 205 Table 2 and key structure). This does not fix bus widths, total SRAM capacity, physical key storage, Pure/prehash support, randomness source, hash-core interface or latency targets. Signature length is not a requirement to buffer the entire signature internally.

## Staged project clarification — 2026-10-13

User confirmed the immediate project is a WOTS Accelerator SoC implemented on
an Altera Cyclone II FPGA for the SoC course final defense. The WOTS work is
to be inherited as the foundation for later SLH-DSA-SHAKE-128f implementation.
Exact Cyclone II board/device is unconfirmed. This supersedes the older Artix-7
target for the WOTS course project. It does not establish that the later full
SLH-DSA implementation must use the same FPGA, two hash lanes, or the WOTS
CPU/offload partition. Those integration/reuse choices require discussion.
The older WOTS Verify-first release profile and schedule are draft baselines,
not newly confirmed course-defense requirements by this clarification.

## System bus and external memory revision — 2026-10-14

User selected full AXI4 for all system-bus connections, including accelerator and DMA control-register access. DMA–accelerator transport remains AXI4-Stream. This supersedes the earlier AXI4-Lite CSR decision. Actual CPU/DMA vendor IP compatibility with full AXI4 slave control interfaces must be checked; adapters may be needed if existing IP exposes AXI4-Lite. No AXI4-Lite path is depicted in the requested architecture.

User requested external SRAM behind an SRAM controller attached to the system interconnect. Physical board/device selection is deferred. Diagram uses a generic external SRAM verification model, not a selected vendor part or verified board timing. Accelerator-local working SRAM/BRAM remains distinct. Controller converts AXI4 transactions to the external SRAM protocol; exact timings, widths, capacity, burst behavior and error handling remain to be specified.

## Unified memory and verification boot — 2026-10-14

User approved external SRAM holding program and system data in separate address regions, with simulation testbench loading the compiled program while CPU reset is held and releasing reset afterward. Removed separate program-memory box from current single-page diagram. Reset-vector/address mapping must match program placement. Testbench initialization is simulation infrastructure, not an on-chip bootloader or standalone board boot mechanism. Physical startup/loading remains open.

Restored supervisor peripheral branch: full AXI4 interconnect → AXI4-to-APB bridge → generic APB peripheral controller → external device. USB was only an example; peripheral protocol/type remains unselected. Single peripheral uses a direct APB link; multiple peripherals would require APB address decode/interconnect. No extra unexplained AXI bridge is assumed.

### Explicit APB bus — user request

User requested an explicit APB bus between the AXI4-to-APB bridge and peripheral controller in the diagram. Bridge is APB master; peripheral is APB slave. Peripheral type remains unspecified; external device is connected through peripheral I/O, not directly through APB.

## Restore original SoC organization — 2026-10-15

User explicitly confirmed restoring CPU + separate Program Memory + System Data RAM + DMA + SLH-DSA IP arrangement, removing external SRAM/controller and APB peripheral branch from the current diagram. Retain AXI4 system bus and CSR interfaces, AXI4-Stream DMA–IP, and double-ended block-arrow bus appearance. IP internals and FSM remain. This supersedes external-memory/unified-program-data/APB additions as the current figure baseline. Memory implementation and startup-loading/reset-vector mechanism remain open; no physical memory technology is selected by the restored abstract boxes.

## Execution overlap discussion — 2026-10-15

User authorized developing a timing schedule to investigate supervisor concern about FSM delay. SIGN_EXECUTION_SCHEDULE.md compares a strictly sequential interpretation with proposed streaming RX/hash and TX/computation overlap. This is qualitative, not measured or approved RTL scheduling. CHECK/LOAD need not buffer the whole message; FINISH I/O is proposed to drain outstanding transfers. Main R → Hmsg → FORS public key → hypertree dependencies remain. One shared SHAKE core still executes one request at a time. DMA concurrency, ordered signature emission and buffer sizing must be verified.

## FSM presentation clarification — 2026-10-15

User requested clearer supervisor-facing FSM after agreeing to develop/characterize component modules before optimizing schedule. Diagram now labels FSM as functional integration baseline, marks operation rows as dependency summaries rather than cycle-level states, shows proposed overlapping RX/TX activity, and clarifies FINISH I/O waits for remaining transfers. Sign steps explicitly identify R/digest/FORS readiness. No overlap or performance claim is verified by this figure.

### Workflow explanation artifact

User approved improving self-contained workflow explanations and writing a matching design note. FSM_AND_OPERATION_WORKFLOWS.md explains job states, action owners, exit conditions, interfaces, memory lifetimes and proposed overlap. Diagram distinguishes actual job states from algorithm workflow actions; detailed RTL scheduling remains open.

## Confirmed course requirements — 2026-10-19

User supplied course brief and selected Altera Cyclone II / Quartus with Avalon system bus and external SRAM. This supersedes AXI4 for the immediate WOTS course SoC; it does not automatically select the later full-SLH-DSA bus. The DMA/accelerator streaming interface must be specified for the Avalon system; do not assume AXI4-Stream is mandatory or automatically replace it without clarification.

Required: demonstrate parallelism and pipelining; DMA data transfer; external RAM access (SRAM for Altera; DRAM for Xilinx according to course brief); compare against three papers dated 2015 or later; PowerPoint architecture/optimization/pipeline/parallelism presentation and Word report. Defense deadline: 21 November 2026.

User explicitly requires numerical Power–Performance–Area comparisons, not merely architecture differences. Record FPGA/device, operation, parameter set, clock, resource boundary, measurement method and power conditions for each result. Never infer area/power/speedup from architecture alone, equate Intel LE/ALM with Xilinx LUT, or present tool estimates as board measurements. Verify whether each paper reports all PPA dimensions; missing power must remain unavailable, not invented. Parallelism need not mean duplicate SHAKE cores; actual concurrent work and pipeline stages must be demonstrated by timing/simulation and measured results. Concrete implementation remains to be selected.

### Comparison requirement clarification — 2026-10-19

User clarified: numerical performance and hardware resources are mandatory; power is optional. This supersedes interpreting the earlier PPA request as requiring all three metrics in every paper. Missing power no longer disqualifies a source. Matching operation, hash, parameters and measurement boundary still matters. The qualified shortlist and limitations are recorded in [PAPER_COMPARISON_SHORTLIST.md](PAPER_COMPARISON_SHORTLIST.md).

## Public RTL milestone — 2026-12-08

The user selected a single GitHub project directory for the staged implementation. [`slh-dsa-shake-rtl/`](../../slh-dsa-shake-rtl/README.md) starts with WOTS+ and the SHAKE256 service. FORS, XMSS and the full SLH-DSA controller are planned additions. The published WOTS engine instantiates one SHAKE256 service per configured chain lane and uses service 0 for endpoint compression. SHAKE sharing for the full IP remains a design question.
