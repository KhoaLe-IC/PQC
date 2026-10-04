# Post-Quantum Cryptography (PQC) Hardware & SoC Research Workspace

Không gian làm việc nghiên cứu và thiết kế phần cứng mật mã hậu lượng tử (**Post-Quantum Cryptography**), tập trung vào chuẩn **NIST FIPS 205 (SLH-DSA / SPHINCS+)** và kiến trúc bộ tăng tốc phần cứng (**SoC Hardware Accelerator**) trên nền tảng **FPGA Xilinx Artix-7**.

---

## 1. Cấu trúc Workspace Tổng thể

Workspace được tổ chức thành 2 dự án trọng tâm và các công cụ hỗ trợ ghi chú:

```
PQC/
├── README.md                                  # Tài liệu hướng dẫn & điều hướng tổng thể (file này)
├── Note_Design.md                             # Sổ tay ghi chép nhanh ý tưởng thiết kế
├── .gitignore                                 # Cấu hình git root
├── .obsidian/                                 # Cấu hình Obsidian Vault
├── _templates/                                # Mẫu nhật ký kỹ thuật & đặc tả (Obsidian Templates)
│
├── Post_Quantum_Cryptography/                 # [KHO TRI THỨC, TÀI LIỆU & THAM CHIẾU]
│   ├── README.md                              # Tổng quan tài liệu & lộ trình học tập PQC
│   ├── Hoc_SoC_SLH_DSA/                       # Giáo trình 5 bài học SoC SLH-DSA (C -> SoC RTL)
│   ├── hardware/                              # Thiết kế FPGA tham chiếu (Quartus Cyclone II)
│   ├── software/                              # Mã nguồn C chuẩn tham chiếu (sphincsplus-dev)
│   └── docs/
│       ├── papers/                            # Thư viện bài báo khoa học tập trung (30 PDFs gốc)
│       │   ├── README.md                      # Mục lục & phân loại 30 bài báo
│       │   ├── WOTS/                          # Tài liệu thẩm định & đối soát WOTS+ (EVIDENCE_AUDIT.md...)
│       │   ├── FORS/                          # Tài liệu thẩm định & đối soát FORS (EVIDENCE_AUDIT.md...)
│       │   └── archive/                       # Lưu trữ vết phân loại và lược sử khảo sát
│       ├── standards/                         # Tiêu chuẩn NIST FIPS 205 chính thức
│       ├── spec_architecture/                # Đặc tả tích hợp SLH-DSA KeyGen (TeX, PDF, SVG)
│       └── reports/                           # Báo cáo kỹ thuật định kỳ
│
└── WOTS_Engine/                               # [DỰ ÁN PHẦN CỨNG WOTS+ ACCELERATOR - GIT ĐỘC LẬP]
    ├── README.md                              # Giới thiệu kiến trúc WOTS+ Multi-Lane DMA Engine
    ├── rtl/                                   # Mã nguồn RTL (SystemVerilog / Verilog)
    ├── tb/                                    # Testbench mô phỏng & kiểm tra chức năng
    ├── sw/                                    # C driver, firmware API và cấu trúc Descriptor
    ├── docs/                                  # Đặc tả thiết kế kỹ thuật (WOTS_ACCELERATOR_SPEC.md...)
    └── learning/                              # 12 bài học chuyên sâu về thiết kế WOTS+ Engine
```

---

## 2. Hướng dẫn nhanh cho các thành phần chính

### A. Nghiên cứu lý thuyết & Tiêu chuẩn (`Post_Quantum_Cryptography`)
- **Tiêu chuẩn FIPS 205:** [NIST.FIPS.205.pdf](Post_Quantum_Cryptography/docs/standards/NIST.FIPS.205.pdf)
- **Giáo trình SoC SLH-DSA:** Bắt đầu từ [01_Hieu_nhiem_vu.md](Post_Quantum_Cryptography/Hoc_SoC_SLH_DSA/01_Hieu_nhiem_vu.md) đến [05_Cau_truc_dia_chi_ADRS_RTL.md](Post_Quantum_Cryptography/Hoc_SoC_SLH_DSA/05_Cau_truc_dia_chi_ADRS_RTL.md).
- **Kho bài báo khoa học:** Tham khảo [README.md](Post_Quantum_Cryptography/docs/papers/README.md) trong thư mục `docs/papers/` để tra cứu các công trình nghiên cứu từ 2018–2026.

### B. Dự án Phần cứng WOTS+ Engine (`WOTS_Engine`)
- **Đặc tả phần cứng chính thức:** [WOTS_ACCELERATOR_SPEC.md](WOTS_Engine/docs/WOTS_ACCELERATOR_SPEC.md) (Quy chuẩn thiết kế 2 lanes song song, pipeline, DMA và external RAM).
- **Kế hoạch triển khai:** [KE_HOACH_CHINH_THUC_SOC_FIPS205.md](WOTS_Engine/docs/KE_HOACH_CHINH_THUC_SOC_FIPS205.md).
- **Lộ trình tự học & bài tập:** Bắt đầu tại [WOTS_Engine/learning/README.md](WOTS_Engine/learning/README.md).

---

## 3. Quản lý Git & Đẩy lên GitHub
- **Thư mục gốc `PQC`:** Quản lý kho tri thức chung, tài liệu, tiêu chuẩn, và bài báo.
- **Thư mục `WOTS_Engine`:** Được cấu hình là một Git repository độc lập (`.git` riêng) và được liệt kê trong root `.gitignore`. Điều này cho phép bạn mở `WOTS_Engine` như một workspace riêng biệt trên VS Code/Vivado và push độc lập lên GitHub của bạn mà không bị lẫn lộn lịch sử commit với các tài liệu nghiên cứu bên ngoài.
