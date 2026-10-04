---
title: "{{title}}"
date: {{date}} {{time}}
tags: [spec, hardware, soc, fpga]
status: draft
---

# Đặc tả Kỹ thuật: {{title}}

> [!NOTE]
> **Tài liệu tham chiếu:** NIST FIPS 205 / Báo cáo tuần NCKH  
> **Nền tảng mục tiêu:** FPGA Xilinx Artix-7 / Altera Cyclone II  
> **Tác giả:** {{author}}

---

## 1. Mục tiêu và Phạm vi
- **Chức năng chính:** 
- **Vai trò trong SoC:** (Accelerator độc lập / Ngoại vi kết nối qua Bus)

## 2. Giao diện Tín hiệu (Port List)

| Tên tín hiệu | Hướng | Độ rộng (bit) | Miền Clock | Mô tả chức năng |
| :--- | :---: | :---: | :---: | :--- |
| `clk` | In | 1 | System | Xung nhịp hệ thống |
| `rst_n` | In | 1 | System | Reset tích cực mức thấp (Asynchronous) |
| `start` | In | 1 | System | Xung kích hoạt bắt đầu thực thi |
| `ready` | Out | 1 | System | Báo hiệu module sẵn sàng nhận dữ liệu |
| `done` | Out | 1 | System | Báo hiệu hoàn thành tác vụ |

## 3. Bản đồ Thanh ghi (Register Map)

| Địa chỉ Offset | Tên thanh ghi | R/W | Giá trị mặc định | Mô tả |
| :---: | :--- | :---: | :---: | :--- |
| `0x00` | `REG_CTRL` | R/W | `0x0000_0000` | [0] Start, [1] Reset Core, [3:2] Mode |
| `0x04` | `REG_STATUS` | RO | `0x0000_0001` | [0] Ready, [1] Busy, [2] Done, [3] Error |
| `0x08` | `REG_DATA_IN` | WO | `0x0000_0000` | Cổng FIFO nạp dữ liệu vào lõi |
| `0x0C` | `REG_DATA_OUT` | RO | `0x0000_0000` | Cổng FIFO đọc dữ liệu kết quả ra |

## 4. Máy trạng thái điều khiển (FSM)

```mermaid
stateDiagram-v2
    [*] --> IDLE
    IDLE --> LOAD_DATA : start == 1
    LOAD_DATA --> PROCESS : buffer_full == 1
    PROCESS --> WRITE_BACK : calc_done == 1
    WRITE_BACK --> IDLE : ack == 1
```

## 5. Ước lượng Tài nguyên & Hiệu năng
- **Tài nguyên dự kiến:** ~`X` LUTs, ~`Y` FFs, ~`Z` BRAMs.
- **Tần số hoạt động mục tiêu:** `100 MHz`
- **Số chu kỳ xung nhịp (Latency):** `N` cycles
