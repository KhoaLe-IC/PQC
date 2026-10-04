# Post-Quantum Cryptography & Hardware/SoC Research (PQC-Keyless)

Nghiên cứu khoa học và thiết kế hệ thống SoC (System-on-Chip) tăng tốc các thuật toán **Mật mã Hậu lượng tử (Post-Quantum Cryptography - PQC)** chuẩn hóa bởi NIST:
- **FIPS 203 (ML-KEM / CRYSTALS-Kyber)** — Cơ chế đóng gói khóa (Key Encapsulation Mechanism).
- **FIPS 204 (ML-DSA / CRYSTALS-Dilithium)** — Chữ ký số dựa trên mạng tinh thể (Lattice-based Signature).
- **FIPS 205 (SLH-DSA / SPHINCS+)** — Chữ ký số phi trạng thái dựa trên hàm băm (Stateless Hash-based Signature).

---

## 📁 Cấu trúc Thư mục (Repository Layout)

Kho mã nguồn được chuẩn hóa theo mô hình dự án phần cứng – phần mềm SoC:

```text
Post_Quantum_Cryptography/
├── README.md                      # Giới thiệu tổng quan và hướng dẫn dự án
├── .gitignore                     # Bỏ qua tệp build Quartus, binaries C, tệp tạm
│
├── docs/                          # Tài liệu nghiên cứu và tiêu chuẩn kỹ thuật
│   ├── reports/                   # 9 báo cáo NCKH tuần (từ Week 1 đến Week 13+14)
│   └── standards/                 # Tiêu chuẩn chính thức NIST FIPS 205 (PDF)
│
├── hardware/                      # Thiết kế phần cứng & Dự án FPGA
│   └── quartus_cyclone_ii/        # Dự án Quartus II nhắm chip Altera EP2C35F672C6
│       ├── PQC.qpf                # Tệp dự án Quartus Prime
│       └── PQC.qsf                # Thiết lập gán chân và tham số phần cứng
│
├── software/                      # Mã nguồn phần mềm và triển khai tham chiếu C
│   └── sphincsplus-dev/           # Bản fork tham chiếu thuật toán SPHINCS+ / SLH-DSA
│       ├── ref/                   # Bản cài đặt chuẩn C (Reference implementation)
│       └── sha2-avx2/             # Bản cài đặt tối ưu SIMD AVX2
│
└── Hoc_SoC_SLH_DSA/               # Bộ bài học thiết kế SoC mật mã SLH-DSA (Song ngữ)
    ├── README.md                  # Hướng dẫn lộ trình học (Tiếng Việt)
    ├── 01_Hieu_nhiem_vu.md        # Bài 1: Hiểu nhiệm vụ trước khi thiết kế
    ├── 02_Tu_chuc_nang_den_SoC.md # Bài 2: Từ chức năng thuật toán đến kiến trúc SoC
    ├── 03_Viet_spec_so_bo.md      # Bài 3: Viết bản đặc tả sơ bộ (Preliminary Spec)
    ├── 04_KeyGen_tu_C_den_SoC.md  # Bài 4: Truy vết KeyGen từ C sang thiết kế phần cứng
    └── en/                        # Phiên bản tiếng Anh hoàn chỉnh (English Edition)
        ├── README.md
        ├── 01_Understand_the_task.md
        ├── 02_From_functions_to_SoC.md
        ├── 03_Write_a_preliminary_spec.md
        └── 04_KeyGen_from_C_to_SoC.md
```

---

## 🚀 Hướng dẫn Bắt đầu Nhanh (Quickstart)

### 1. Kiểm thử phần mềm tham chiếu SPHINCS+ (C Implementation)
Từ thư mục gốc `Post_Quantum_Cryptography`:

```bash
# Biên dịch và chạy kiểm thử với cấu hình sphincs-shake-128f
make -C software/sphincsplus-dev/ref test PARAMS=sphincs-shake-128f THASH=simple

# Dọn dẹp các tệp nhị phân sau khi test
make -C software/sphincsplus-dev/ref clean
```

### 2. Mở dự án phần cứng trên Quartus Prime
- Khởi động **Quartus II (hoặc Quartus Prime)**.
- Mở tệp dự án: `hardware/quartus_cyclone_ii/PQC.qpf`.
- Chip mục tiêu: `Cyclone II EP2C35F672C6` (hoặc cấu hình lại cho dòng FPGA khác như Xilinx Artix-7 tùy bài toán).

### 3. Lộ trình tự học thiết kế SoC
Mở thư mục `Hoc_SoC_SLH_DSA/README.md` (hoặc `Hoc_SoC_SLH_DSA/en/README.md`) bằng **Obsidian** hoặc trình đọc Markdown có hỗ trợ Mermaid để theo dõi toàn bộ 4 bài học trực quan.

---

## 📚 Tài liệu Nghiên cứu
- Các báo cáo đo kiểm thực nghiệm qua từng tuần (trên x86, ARM64, RISC-V QEMU, ESP32 và tải stress test) được lưu trữ đầy đủ trong [`docs/reports/`](docs/reports/).
- Tiêu chuẩn gốc của Viện Tiêu chuẩn và Công nghệ Quốc gia Hoa Kỳ (NIST) đặt tại [`docs/standards/NIST.FIPS.205.pdf`](docs/standards/NIST.FIPS.205.pdf).
