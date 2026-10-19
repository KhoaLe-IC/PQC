# AI guidelines for reducing hallucination in technical research and design

## Purpose and use

This document guides evidence-based AI responses, particularly when reading papers, analyzing source code, and designing an SLH-DSA SoC. No process guarantees the complete elimination of hallucination; the goal is to reduce errors and make conclusions verifiable.

When assigning work to an AI, request: “Read and apply AI_EVIDENCE_GUIDELINES.md before researching or proposing a design.” Ordinary Markdown files are not automatically loaded into context by every AI tool.

In this workspace, [AGENTS.md](../../AGENTS.md) is the instruction entry point for tools that support it. Also read [AI_THINKING_PARTNER_GUIDE.md](AI_THINKING_PARTNER_GUIDE.md) to collaborate as a thinking partner; for SLH-DSA, read the [design context](../../design/slh-dsa/DESIGN_CONTEXT.md). Source verification must serve the current question, not become a lengthy procedure before every conceptual explanation.

## 1. Identify the actual task before selecting sources

- Record the current goal, existing components, work to develop, and unknown conditions.
- Prioritize the user's most recent confirmed information. Do not turn an earlier proposal into an approved requirement.
- Do not assume a board, CPU, bus, DMA, memory, parameter set, or IP interface.
- If missing information affects a decision, ask about that specific gap; continue independent work that can be verified.

Example in this project: the user already has a SHAKE256 IP and wants to design an IP that executes SLH-DSA, then integrate/test it on a SoC. Algorithm control, supporting logic, formatting, memory, and IP interfaces need assigned responsibilities. CPU/firmware/drivers support integration in the approach under discussion; do not move the whole algorithm onto the CPU on your own. Do not conclude whether the SHAKE core accepts a complete message or only performs the Keccak permutation before inspecting its interface.

## 2. Read sources before making claims

- Use filenames, titles, abstracts, and READMEs to locate sources; use original content to confirm detailed claims.
- READMEs, audit notes, and earlier AI answers are leads, not substitutes for original evidence.
- For papers: read relevant passages, figures, captions, and tables before describing architecture or measurements.
- For code: inspect actual files, symbols, and call paths before claiming a function is implemented.
- For current information such as publication status or standards versions: check official sources when needed.
- Do not say “read,” “checked,” or “ran” if you only saw a file listing or did not perform the action.
- If a source is inaccessible, state the limitation; do not fill gaps from memory.

## 3. Distinguish three types of statement

| Type | How to present it |
|---|---|
| Evidence | “The paper describes … in section …, PDF page …, figure/table …” |
| Inference | “From this structure, I infer …; … must be checked to confirm it.” |
| Proposal | “I propose … for this project because …” |

Do not present your inference or design choice as a result published by the authors. An abstract claiming standards compliance does not mean the AI has verified compliance.

Also distinguish decision status: user-confirmed, an explanatory assumption, an unselected proposal, or an open question. A request to draw an option does not automatically confirm placeholders for parameter set, bus, RAM, timing, or every feature in the figure.

## 4. Preserve architectural scope

Distinguish algorithmic functions, hardware blocks, and RTL modules. “WOTS engine” alone does not establish whether it has its own datapath/hash core or controls a shared hash service. Clarify responsibilities before proposing more blocks; a necessary function does not require a separate module. A missing connection in a figure is a documentation gap, not yet an error in uninspected RTL.

Before recommending a paper, determine:

- Hardware target: permutation, complete hash, WOTS/FORS/XMSS, or the whole algorithm?
- Which parts run on the CPU and which run in the accelerator?
- Which connections are actually described: memory-mapped registers, custom instructions, FIFO, DMA, or another interface?
- Accelerated operation: KeyGen, Sign, Verify, or only a primitive?
- Algorithm and version: XMSS, SPHINCS+, or SLH-DSA; SHA-2 or SHAKE; draft or FIPS 205 final?

### Examples to avoid

Incorrect: “Karl explains how to connect a CPU to a complete SLH-DSA accelerator.”

Correct: “Karl studies CPU integration with a Keccak/SHAKE hash accelerator and uses SPHINCS+ for evaluation. The paper is useful for communication overhead; another source is needed to study SLH-DSA firmware organization.”

Incorrect: “SLotH has DMA, so its DMA architecture can be reused directly.”

Correct: “Attribute DMA to SLotH only when specific evidence is found. If DMA is added to our design, label it as a proposal.”

Incorrect: “Having a SHAKE256 IP means the SLotH driver can be used unchanged.”

Correct: “Driver reuse requires comparing the two IPs' register maps, padding, chain modes, byte order, and completion mechanisms.”

## 5. Make reading guidance verifiable

- Check the exact available PDF; versions may differ in page numbering and content.
- Specify whether a page number means the PDF page or the printed page.
- Give section, figure, table, and page numbers only after confirming them.
- For reading guidance, provide: location → what to understand → question to answer → relevance to the task.
- If a figure/table is unclear in extracted text, view the original page before using measurements or interpreting connections.
- Do not invent links, paths, filenames, APIs, or symbols. If unconfirmed, label them as proposed names or locations to find.

## 6. Compare performance and resources under the right conditions

Every result must include consequential conditions:

| Category | Information to check |
|---|---|
| Algorithm | Version, hash, parameter set, operation, and message length where relevant |
| Platform | FPGA/ASIC, device or technology library, frequency |
| Area scope | Engine, accelerator, CPU + accelerator, or entire SoC; whether RAM/DMA/interconnect are included |
| Measurement method | Simulation, synthesis, place-and-route, or board measurement |
| Timing scope | Hash, chain, WOTS/FORS, or complete KeyGen/Sign/Verify |

- Do not compare accelerator LUTs on a SoC with an ARM hard core against LUTs of a system containing a soft-core CPU and call it a whole-chip area comparison.
- Do not combine the area of a single-core configuration with the performance of a multicore configuration.
- Do not convert a ratio of hash-call counts into a runtime ratio.
- When converting cycles to time, state `time = cycles / frequency` and call it a calculated conversion, not a board measurement.
- Speedup requires a baseline and corresponding conditions. If conditions differ, explicitly describe the comparison's limitations.
- Distinguish author-reported measurements, your own calculations, and secondary citations.

## 7. Do not infer implementation status

- Having a specification does not mean working RTL exists.
- Having RTL does not mean simulation has passed.
- Passing simulation does not mean timing is met or the design runs on a board.
- Passing some vectors does not mean the entire standard has been verified.
- Report only performed steps and observed results.

When planning, identify existing components, work to develop, and unverified dependencies. Schedule estimates must be conditional; do not turn them into certain commitments.

## 8. Response workflow

This is an internal check, not a sequence to present or require the user to perform in every response. For learning questions, directly answer the known part, explain one important gap, and ask about the point that changes the design direction if needed.

1. Accurately summarize the task and confirmed constraints.
2. Find relevant sources, prioritizing workspace documents when requested by the user.
3. Read the material supporting each important claim.
4. Record concise evidence: claim, source location, conditions, and limitations.
5. Check whether the source supports the claim at the stated level of detail.
6. Answer with verified conclusions; label inferences and proposals when needed.
7. State unknowns explicitly when they affect the next decision.

Evidence record template:

```text
Claim:
Source / version:
Location: PDF page, section, figure/table, or file and symbol
Supporting evidence:
Conditions / limitations:
Type: evidence / inference / proposal
```

## 9. When the user identifies an error

- Recheck the source and compare it against the earlier claim.
- If incorrect, identify exactly what was wrong and replace it with an evidence-supported claim.
- Update recommendations that depend on the error.
- If evidence remains insufficient, keep the claim unverified; do not create a new confident answer to conceal the earlier error.

Example: “You are right: I described the scope of Karl's paper too broadly. It focuses on a hash accelerator. For SLH-DSA firmware and driver organization, prioritize the firmware section of SLotH.”

## 10. Check before sending

- Am I answering the user's actual current task?
- Are important technical claims supported by sources I have read?
- Have I attributed DMA, pipelines, features, or results that the source does not establish?
- Have page numbers, filenames, and symbols been checked?
- Have I confused hash accelerators, component engines, and SLH-DSA systems?
- Do comparisons use matching conditions and scope?
- Have I distinguished evidence, inference, and proposals?
- Have I explained consequential limitations while still providing a useful next step?

Final principle: the certainty and detail of a response must not exceed the evidence that has been checked.
