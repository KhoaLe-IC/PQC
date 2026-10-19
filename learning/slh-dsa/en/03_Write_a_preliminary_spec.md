# Lesson 3 — Write a preliminary specification from what you understand

[Start here](README.md) · [Previous lesson](02_From_functions_to_SoC.md)

After this lesson: [trace KeyGen from the cloned C repo](04_KeyGen_from_C_to_SoC.md).

**Goal:** prepare a short proposal for your supervisor's feedback. You do not yet need a document detailed enough for someone else to implement the RTL immediately.

## 1. How do specification and architecture differ?

A **specification**, or **spec**, describes what the system must do and its expected behavior. The **architecture** describes how its blocks are organized to meet those requirements.

Learning example:

- Requirement: the system returns the result of a signature verification test.
- Proposed architecture: a CPU runs firmware, works with an accelerator, and sends the result over UART.

The first statement does not automatically require the second. This is why you must distinguish assigned requirements from your proposed choices.

```mermaid
flowchart LR
    A["Assigned requirements"] --> B["Choose an organization"]
    B --> C["Diagrams and descriptions"]
    C --> D["Review with your supervisor"]
    D --> E["Revise and add details"]
```

## 2. Describe observable behavior

“The system works well” is difficult to test. “The system does not accept another request while processing” is clearer.

| Vague statement | Clearer proposed statement |
|---|---|
| The IP is fast | Measure cycles from command acceptance to result availability; the target is not yet defined |
| The IP has status information | The control logic provides busy and completion status |
| Verification is correct | Results for the selected test cases must match the reference results |

The right-hand statements are still proposals for review. Later, you will add details such as register addresses, field widths, and update timing.

## 3. A template for you to fill in

You can copy the following section into a separate file after completing the first two lessons. Use **TBD** for unresolved details. TBD means “to be determined”; it is not a default value.

### Proposed title

Experimental SLH-DSA SoC on an Artix-7 FPGA

### Objective

The proposed system will perform [operation to be confirmed] to demonstrate [purpose]. This submission contains a preliminary specification and diagrams for review; the expected deliverables must be confirmed with the person assigning the project.

### Scope and decision status

| Item | Current status |
|---|---|
| FPGA family | Artix-7, selected |
| Exact device and board | TBD |
| Required KeyGen/Sign/Verify operations | TBD |
| CPU combined with accelerator | Proposed, not confirmed |
| Algorithm parameter set | TBD |
| Firmware responsibilities | TBD after confirming the RTL scope |
| UART demo | Proposed |
| Frequency, resources, and latency | No measurements yet |

### Inputs and outputs

After review, keep only the rows for the assigned operations. This is a conceptual summary; the complete implementation interface will add configuration, context, and randomness where needed.

| Operation | Main inputs | Main outputs |
|---|---|---|
| KeyGen | Configuration and a suitable source of randomness | Key pair |
| Sign | Message, secret key | Signature |
| Verify | Message, signature, public key | Valid/invalid |

### Proposed architecture

Use the block diagram and Sign dataflow diagram from Lesson 2. Write one sentence for each block and trace one input through to its output. State explicitly: “The accelerator performs …; firmware performs …”. Keep TBD where you are unsure. Do not relabel the accelerator “full RTL SLH-DSA” before designing all the required functionality.

### Proposed behavior

- REQ-01: the system processes one request at a time.
- REQ-02: a new request received while busy is rejected without changing the active operation.
- REQ-03: completion is reported only when the result can be read.
- REQ-04: after reset, an old result is not reported as a new valid result.

### Planned checks

| Check | Expected result |
|---|---|
| A correct case from the reference model | Result matches the reference |
| A modified-message case, if Verify is supported | Invalid |
| Send another request while busy | New request rejected; active operation unaffected |
| Reset during an operation | An incomplete result is not reported as valid |

Mark each check as **not run**, **passed**, or **failed**. Do not write “verified” simply because you have written a test table.

### Questions for your supervisor

1. Which operations are required?
2. Which parts must be implemented in RTL?
3. Does this submission require code, simulation, or a demo?

### Details to add in a later version

Exact byte interfaces, parameter set and mode, randomness source, key storage and erasure, clock/reset behavior, register map, memory capacity, errors, and complete tests. This preliminary version does not replace those specifications.

## 4. Review your draft before submission

- Can I explain every block in my own words?
- Do the diagrams and text assign work in the same way?
- Have I distinguished proposals from confirmed requirements?
- Have I accidentally included unmeasured MHz, LUT counts, or execution times?
- Have I listed the open questions?

## 5. Final understanding check

**Question:** should you independently add “must use AXI and achieve 100 MHz” to this specification?

**Hint:** not yet. Include it only as a confirmed requirement or a clearly justified design target. Any claim that the target has been achieved needs separate evidence.

**Final exercise:** fill in the objective, describe the five blocks, and mark the TBD items. A short draft you understand is enough for the first discussion. After feedback, we can expand it into an implementation specification.
