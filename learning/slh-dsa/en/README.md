# Getting started with an SLH-DSA SoC

These lessons are for your first cryptographic SoC project on an Artix-7 FPGA. The goal for the 3–4 day preparation period is to understand and write a preliminary proposal for discussion with your supervisor. Completing the RTL or proving that the design fits the FPGA is not the goal of these lessons.

## Read one step at a time

| Session | Material | Your output |
|---|---|---|
| 1 | [Lesson 1 — Understand the task](01_Understand_the_task.md) | Explain KeyGen, Sign, and Verify |
| 2 | [Lesson 2 — From functions to an SoC](02_From_functions_to_SoC.md) | Draw and explain a block diagram |
| 3 | [Lesson 3 — Write a preliminary specification](03_Write_a_preliminary_spec.md) | Fill in a proposal for review |
| 4, if available | Review the proposal with your supervisor | Revise assumptions and identify the next steps |

When you are ready to inspect the cloned C code, continue with [Lesson 4 — Trace KeyGen from C to SoC](04_KeyGen_from_C_to_SoC.md). It uses the repo in `software/sphincsplus-dev` and can be studied independently of the 3–4 day schedule above.

You can split each session into two 20–30 minute periods. This is a suggested pace, not a deadline for understanding. Move on only when you can explain the main idea of the current lesson in your own words.

## How to use the materials

- The files use UTF-8 Markdown, diagrams in `mermaid` code blocks, and relative links so you can move the folder easily.
- Use a reading or preview mode that supports Mermaid. If you see only diagram code, read the explanation below it; rendering depends on your viewer and its Mermaid support.
- You do not need to read the linked sources immediately. They are references, not extra assignments.
- **From the standard** identifies material checked against official sources. **Learning example** and **Project proposal** identify teaching choices, not confirmed project requirements.
- Diagrams simplify roles and processing flow. They are not signal-level wiring diagrams ready for RTL implementation.

## What we know and what remains open

**Known:** Artix-7 platform; you are new to SoC design; approximately 3–4 days for preparation; a specification and architecture are needed.

**Open:** exact board and device; required operations; whether a CPU may execute part of the algorithm; whether simulation or RTL is required by the deadline.

You can ask your supervisor:

> I am preparing a preliminary specification and architecture for Artix-7. Could you confirm which operations are required: KeyGen, Sign, or Verify? May I combine firmware with an accelerator? Does this submission require only documentation, or RTL and simulation as well?

## When something feels difficult

Write down one specific question, such as: “I do not understand how the CPU differs from the IP controller.” Discuss that question before reading further. You do not need to study all of bus design, Keccak, or Merkle trees to resolve one unclear point.

Prepared on September 13, 2026, for this project context. These are introductory lessons and a review framework, not a complete cryptographic implementation specification.

[Vietnamese edition](../README.md)
