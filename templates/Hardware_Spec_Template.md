---
title: "{{title}}"
date: {{date}} {{time}}
tags: [spec, hardware, soc, fpga]
status: draft
---

# Technical Specification: {{title}}

> [!NOTE]
> **References:** NIST FIPS 205 / Weekly research report  
> **Target platform:** FPGA Xilinx Artix-7 / Altera Cyclone II  
> **Author:** {{author}}

---

## 1. Goals and Scope
- **Main function:** 
- **Role in the SoC:** (Standalone accelerator / Bus-connected peripheral)

## 2. Signal Interface (Port List)

| Signal name | Direction | Width (bits) | Clock domain | Functional description |
| :--- | :---: | :---: | :---: | :--- |
| `clk` | In | 1 | System | System clock |
| `rst_n` | In | 1 | System | Active-low reset (asynchronous) |
| `start` | In | 1 | System | Pulse to start execution |
| `ready` | Out | 1 | System | Indicates that the module is ready to accept data |
| `done` | Out | 1 | System | Indicates operation completion |

## 3. Register Map (Register Map)

| Address offset | Register name | R/W | Default value | Description |
| :---: | :--- | :---: | :---: | :--- |
| `0x00` | `REG_CTRL` | R/W | `0x0000_0000` | [0] Start, [1] Reset Core, [3:2] Mode |
| `0x04` | `REG_STATUS` | RO | `0x0000_0001` | [0] Ready, [1] Busy, [2] Done, [3] Error |
| `0x08` | `REG_DATA_IN` | WO | `0x0000_0000` | FIFO port for loading data into the core |
| `0x0C` | `REG_DATA_OUT` | RO | `0x0000_0000` | FIFO port for reading output data |

## 4. Control State Machine (FSM)

```mermaid
stateDiagram-v2
    [*] --> IDLE
    IDLE --> LOAD_DATA : start == 1
    LOAD_DATA --> PROCESS : buffer_full == 1
    PROCESS --> WRITE_BACK : calc_done == 1
    WRITE_BACK --> IDLE : ack == 1
```

## 5. Resource and Performance Estimates
- **Estimated resources:** ~`X` LUTs, ~`Y` FFs, ~`Z` BRAMs.
- **Target operating frequency:** `100 MHz`
- **Clock cycles (latency):** `N` cycles
