# Bài 2 — Từ chức năng đến sơ đồ SoC

[Trang bắt đầu](README.md) · [Bài trước](01_Hieu_nhiem_vu.md) · [Bài tiếp theo](03_Viet_spec_so_bo.md)

**Mục tiêu:** hiểu vai trò các khối và kể được một lượt xử lý. Chưa chọn chi tiết bus hoặc viết Verilog.

## 1. Mở chiếc hộp FPGA

Trong bài 1, FPGA là một hộp nhận dữ liệu và trả kết quả. Bây giờ ta thử một cách tổ chức bên trong hộp.

**Đề xuất học tập:** dùng CPU chạy chương trình, bộ nhớ giữ dữ liệu và một khối phần cứng hỗ trợ tính toán. Phương án này còn phải được người hướng dẫn chấp nhận, đặc biệt nếu đề bài yêu cầu toàn bộ thuật toán bằng RTL.

| Khối | Vai trò trong phương án này |
|---|---|
| CPU | Chạy chương trình và điều phối công việc |
| Bộ nhớ | Giữ chương trình, dữ liệu và kết quả tạm |
| Bus | Đường giao tiếp có quy tắc giữa các khối |
| Accelerator | Phần cứng thực hiện nhóm phép tính được giao |
| UART | Giao tiếp đơn giản với máy tính để thử nghiệm |

**Firmware** là chương trình CPU chạy. **IP** là một khối thiết kế có chức năng và giao diện xác định. **Accelerator** là IP hỗ trợ tăng tốc; tên gọi không chứng minh nó nhanh hơn, điều đó cần đo sau.

## 2. Sơ đồ tổng thể để học

```mermaid
flowchart TB
    HOST["Máy tính: gửi dữ liệu thử"] <--> UART
    subgraph FPGA["Thiết kế dự kiến trên Artix-7"]
        UART["UART"] <--> BUS["Bus"]
        CPU["CPU chạy firmware"] <--> BUS
        MEM["Bộ nhớ"] <--> BUS
        ACC["Accelerator"] <--> BUS
    end
```

Các mũi tên biểu diễn trao đổi dữ liệu, không khẳng định mọi khối đều tự khởi tạo giao dịch. Trong ví dụ này, CPU chủ động điều khiển. Accelerator không tự đọc bộ nhớ hệ thống; CPU chuyển dữ liệu cho nó.

Đây là sơ đồ chức năng sơ bộ. Khi triển khai còn phải bổ sung clock, reset và giao diện tín hiệu.

Artix-7 là một họ FPGA có các mức tài nguyên khác nhau. Chúng ta chưa có mã chip/board, nên chưa kết luận kích thước bộ nhớ hoặc tần số đạt được. [Nguồn: AMD Artix-7](https://www.amd.com/en/products/adaptive-socs-and-fpgas/fpga/artix-7.html).

## 3. CPU giao việc cho accelerator thế nào?

Hãy hình dung một bảng điều khiển gồm nút bắt đầu và đèn trạng thái. Trong thiết kế số, các chức năng tương tự thường được biểu diễn bằng **thanh ghi** mà CPU đọc/ghi.

- `START`: yêu cầu bắt đầu.
- `BUSY`: đang xử lý.
- `DONE`: kết quả sẵn sàng.

Đây là tên minh họa, chưa phải register map đã chốt.

```mermaid
sequenceDiagram
    participant CPU as CPU
    participant IP as Accelerator
    CPU->>IP: Nạp dữ liệu và cấu hình
    CPU->>IP: Ghi START
    IP->>IP: Xử lý dữ liệu
    CPU->>IP: Đọc trạng thái
    IP-->>CPU: DONE khi kết quả sẵn sàng
    CPU->>IP: Đọc kết quả
```

CPU có thể phải đọc trạng thái nhiều lần. Cách chờ này gọi là **polling**. Bài đầu chỉ cần cách này; chưa cần thiết kế interrupt hay DMA.

## 4. Bên trong accelerator có gì?

```mermaid
flowchart LR
    IF["Giao diện với CPU"] <--> BUF["Buffer giữ dữ liệu"]
    IF --> CTRL["Controller"]
    CTRL --> CORE["Khối tính toán"]
    BUF <--> CORE
```

**Buffer** giữ dữ liệu trước hoặc sau xử lý. **Controller** quyết định bước nào chạy lúc nào. **Khối tính toán**, còn gọi là datapath, thực hiện phép biến đổi dữ liệu.

CPU điều phối toàn hệ thống bằng chương trình. Controller trong IP điều phối các bước nhỏ bên trong phần cứng. Hai khối này có phạm vi công việc khác nhau.

**Đề xuất để khảo sát:** accelerator hỗ trợ nhóm phép băm dùng trong thuật toán, còn firmware điều phối luồng lớn. Trong bài này chưa cần chọn hash core cụ thể hay tự viết nó.

Nếu accelerator chỉ thực hiện một phần tính toán, CPU vẫn phải hoàn thành các bước còn lại. Không được gọi khối đó là bộ ký hoàn chỉnh chỉ vì nó nằm trong hệ thống ký số.

## 5. Gắn lại với ví dụ của Lan

Trong bản demo giả định, máy tính gửi dữ liệu công khai thử nghiệm qua UART. CPU nhận dữ liệu, chạy firmware, giao một phần tính toán cho IP rồi thu kết quả. Máy tính nhận kết quả để đối chiếu.

Nguồn và nơi lưu khóa thử nghiệm sẽ phải xác định riêng khi viết spec. Sơ đồ này không yêu cầu gửi khóa bí mật qua UART và chưa mô tả một cơ chế bảo vệ khóa hoàn chỉnh.

### Theo dõi dữ liệu: ví dụ Sign được đề xuất

**Sơ đồ khối** trả lời “Có những bộ phận nào?”. **Sơ đồ dataflow** trả lời “Dữ liệu nào di chuyển, đi đâu và khối nào biến đổi nó?”. `START` và `DONE` ở hình trước là *điều khiển*. Thông điệp, khóa, giá trị trung gian và chữ ký là *dữ liệu*.

Hình sau là **ví dụ học tập theo phương án CPU + accelerator**: CPU điều phối luồng SLH-DSA lớn và gửi một số phép băm cho IP. Đây chưa phải sơ đồ đầy đủ của thuật toán FIPS 205.

```mermaid
flowchart LR
    MSG["Thông điệp M"] --> SW["Firmware: điều phối Sign"]
    KEY["Khóa bí mật SK<br/>nơi lưu an toàn: TBD"] --> SW
    SW -->|"đầu vào phép băm<br/>giá trị trung gian"| IN["Buffer đầu vào IP"]
    IN --> HASH["Khối tính băm"]
    HASH -->|"kết quả băm"| OUT["Buffer đầu ra IP"]
    OUT --> SW
    SW --> SIG["Chữ ký SIG"]
```

Hãy theo một dữ liệu: firmware chuẩn bị đầu vào phép băm, ghi vào buffer của IP; IP tính và tạo kết quả; firmware đọc kết quả để tiếp tục ký. Việc trao đổi này có thể lặp lại nhiều lần; hình không có ý nói một lần băm tạo được cả chữ ký. Nguồn và cách lưu SK vẫn là quyết định chưa chốt. **Không gửi SK thật qua giao diện demo không được bảo vệ.**

Với **Verify**, thay SK bằng khóa công khai PK và cung cấp thông điệp cùng chữ ký; kết quả cuối là hợp lệ/không hợp lệ. Với **KeyGen**, kết quả là cặp khóa. Đây là input/output ở mức khái niệm; giao diện đầy đủ cần đặc tả thêm.

Trong **phương án full RTL**, ranh giới dữ liệu thay đổi: CPU đưa đầu vào của một thao tác hoàn chỉnh cho IP; IP tự xử lý các bước bên trong. IP khi đó phức tạp hơn nhiều. Chưa phương án nào được xác nhận là yêu cầu được giao.

## 6. Tự kiểm tra và áp dụng

1. CPU và accelerator có phải cùng một khối không?
2. Buffer dùng để làm gì?
3. Khi IP chỉ tính một phần thuật toán, ai thực hiện phần còn lại?
4. Biết “Artix-7” đã đủ để hứa số MHz và lượng BRAM chưa?
5. Trong hình Sign, `START` là tín hiệu điều khiển hay dữ liệu? Kết quả băm thuộc loại nào?

**Gợi ý:** (1) Không. (2) Giữ dữ liệu phục vụ xử lý/trao đổi. (3) Firmware trong phương án này. (4) Chưa, cần chip cụ thể và kết quả công cụ. (5) `START` là điều khiển; kết quả băm là dữ liệu.

**Bài tập:** nhìn sơ đồ tổng thể, giải thích mỗi khối bằng một câu. Sau đó kể đường đi của một đầu vào băm và kết quả trong sơ đồ Sign. Chưa cần vẽ thêm khối mới.

**Đọc thêm khi cần:** phần CPU–bus–IP trong [báo cáo Week11+12](../docs/reports/BaoCaoNCKH_PQCK-Week11+12.docx). Không cần đọc lại toàn bộ báo cáo.
