# Lesson 2 — From functions to an SoC diagram

[Start here](README.md) · [Previous lesson](01_Understand_the_task.md) · [Next lesson](03_Write_a_preliminary_spec.md)

**Goal:** understand the roles of the blocks and describe one processing sequence. We will not choose detailed bus parameters or write Verilog yet.

## 1. Open the FPGA box

In Lesson 1, the FPGA system was a box that received data and returned results. Now we will explore one way to organize its contents.

**Learning proposal:** use a CPU to run a program, memory to hold data, and a hardware block to assist with computation. Your supervisor still needs to accept this approach, especially if the assignment requires the entire algorithm in RTL.

| Block | Role in this proposal |
|---|---|
| CPU | Run the program and coordinate work |
| Memory | Hold the program, data, and temporary results |
| Bus | Provide communication between blocks according to defined rules |
| Accelerator | Perform the assigned group of calculations in hardware |
| UART | Provide a simple connection to a computer for testing |

**Firmware** is the program the CPU runs. An **IP block** is a design block with a defined function and interface. An **accelerator** is an IP block intended to speed up processing; its name does not prove a speed improvement. That must be measured later.

## 2. An overview diagram for learning

```mermaid
flowchart TB
    HOST["Computer: sends test data"] <--> UART
    subgraph FPGA["Proposed design on Artix-7"]
        UART["UART"] <--> BUS["Bus"]
        CPU["CPU running firmware"] <--> BUS
        MEM["Memory"] <--> BUS
        ACC["Accelerator"] <--> BUS
    end
```

The arrows indicate data exchange; they do not mean every block can initiate transactions. In this example, the CPU controls the operations. The accelerator does not read system memory by itself; the CPU transfers data to it.

This is a preliminary functional diagram. Implementation will also require clocks, resets, and signal interfaces.

Artix-7 is an FPGA family with different resource capacities. We do not yet know the exact device or board, so memory capacity and achievable frequency remain open. [Source: AMD Artix-7](https://www.amd.com/en/products/adaptive-socs-and-fpgas/fpga/artix-7.html).

## 3. How does the CPU assign work to the accelerator?

Imagine a control panel with a start button and status lights. In digital design, similar functions are often represented by **registers** that the CPU reads and writes.

- `START`: request processing to begin.
- `BUSY`: processing is in progress.
- `DONE`: the result is ready.

These are illustrative names, not a finalized register map.

```mermaid
sequenceDiagram
    participant CPU as CPU
    participant IP as Accelerator
    CPU->>IP: Load data and configuration
    CPU->>IP: Write START
    IP->>IP: Process data
    CPU->>IP: Read status
    IP-->>CPU: DONE when the result is ready
    CPU->>IP: Read the result
```

The CPU may need to read the status repeatedly. This way of waiting is called **polling**. It is enough for this first lesson; interrupts and DMA can wait.

## 4. What is inside the accelerator?

```mermaid
flowchart LR
    IF["CPU interface"] <--> BUF["Data buffer"]
    IF --> CTRL["Controller"]
    CTRL --> CORE["Computation block"]
    BUF <--> CORE
```

A **buffer** holds data before or after processing. The **controller** decides which step runs and when. The **computation block**, also called the datapath, transforms the data.

The CPU coordinates the overall system through a program. The controller inside the IP coordinates smaller steps within the hardware. They have different scopes of responsibility.

**Proposal to investigate:** the accelerator supports a group of hash operations used by the algorithm, while firmware coordinates the larger flow. You do not need to choose or write a particular hash core in this lesson.

If the accelerator performs only part of the computation, the CPU must still complete the remaining steps. Do not call that block a complete signer simply because it is part of a signing system.

## 5. Return to Lan's example

In the hypothetical demo, the computer sends public test data through UART. The CPU receives it, runs firmware, assigns some calculations to the IP, and collects the results. The computer receives the output for comparison.

The source and storage location of test keys must be specified separately. This diagram does not require sending secret keys over UART and does not describe a complete key-protection mechanism.

### Follow the data: a proposed Sign example

A **block diagram** answers “Which parts exist?” A **dataflow diagram** answers “What data moves, where does it go, and which block changes it?” The `START` and `DONE` messages above are *control*. A message, key, intermediate value, and signature are *data*.

The following is a **CPU + accelerator learning proposal**. It assumes the CPU runs the larger SLH-DSA procedure and sends selected hash calculations to the IP. It is not a complete FIPS 205 algorithm diagram.

```mermaid
flowchart LR
    MSG["Message M"] --> SW["Firmware: coordinates Sign"]
    KEY["Secret key SK<br/>stored securely: TBD"] --> SW
    SW -->|"hash input<br/>intermediate values"| IN["IP input buffer"]
    IN --> HASH["Hash computation"]
    HASH -->|"hash result"| OUT["IP output buffer"]
    OUT --> SW
    SW --> SIG["Signature SIG"]
```

Trace one piece of data: firmware prepares a hash input, writes it to the IP input buffer, the IP computes a result, and firmware reads that result to continue signing. This exchange can happen many times; the diagram does not mean one hash call produces a complete signature. The secret-key source and storage mechanism remain open design questions. **Do not send a real SK over an unprotected demo interface.**

For **Verify**, replace SK with the public key PK and supply the message and signature; the final output is valid/invalid. For **KeyGen**, the output is a key pair. These are conceptual inputs and outputs; the full interfaces need more detail later.

Under a **full RTL proposal**, the dataflow boundary changes: the CPU gives the IP the inputs for a complete requested operation, and the IP performs the internal stages. This makes the IP substantially more complex. Neither proposal has been confirmed as the assignment.

## 6. Check your understanding and apply it

1. Are the CPU and accelerator the same block?
2. What is the buffer for?
3. If the IP computes only part of the algorithm, who performs the rest?
4. Is knowing “Artix-7” enough to promise a frequency and BRAM usage?
5. In the Sign diagram, is `START` control or data? Is the hash result control or data?

**Answer hints:** (1) No. (2) Holding data for processing and exchange. (3) Firmware in this proposal. (4) No; we need the exact device and tool results. (5) `START` is control; the hash result is data.

**Exercise:** look at the overview diagram and explain each block in one sentence. Then describe the path of one hash input and result through the Sign dataflow. Do not add more blocks yet.

**Optional reading:** the CPU–bus–IP discussion in the [Week11+12 report, in Vietnamese](../../docs/reports/BaoCaoNCKH_PQCK-Week11+12.docx). You do not need to reread the whole report.
