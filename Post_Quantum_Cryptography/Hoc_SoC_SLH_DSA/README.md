# Bắt đầu học SoC SLH-DSA

[English edition](en/README.md)

Bộ bài học dành cho lần đầu thiết kế SoC mật mã trên FPGA Artix-7. Mục tiêu trong 3–4 ngày là hiểu và viết được bản đề xuất sơ bộ để trao đổi với người hướng dẫn. Chưa đặt mục tiêu hoàn thành RTL hay chứng minh thiết kế vừa FPGA.

## Đọc theo từng bước

| Buổi | Tài liệu | Đầu ra của bạn |
|---|---|---|
| 1 | [Bài 1 — Hiểu nhiệm vụ](01_Hieu_nhiem_vu.md) | Giải thích được KeyGen, Sign và Verify |
| 2 | [Bài 2 — Từ chức năng đến SoC](02_Tu_chuc_nang_den_SoC.md) | Vẽ và giải thích một sơ đồ khối |
| 3 | [Bài 3 — Viết spec sơ bộ](03_Viet_spec_so_bo.md) | Điền bản đề xuất để review |
| 4, nếu có | Đọc lại bản đề xuất với người hướng dẫn | Sửa các giả định và ghi việc tiếp theo |

Khi bạn sẵn sàng khảo sát mã nguồn C tham chiếu, hãy tiếp tục với [Bài 4 — Truy vết KeyGen từ C sang SoC](04_KeyGen_tu_C_den_SoC.md). Bài học này sử dụng kho mã nguồn trong `software/sphincsplus-dev` và có thể học độc lập với lịch trình 3–4 ngày ở trên.

Mỗi buổi có thể chia thành hai lượt 20–30 phút. Đây là gợi ý nhịp học, không phải thời hạn phải hiểu bài. Chỉ đọc bài tiếp theo khi bạn giải thích được ý chính của bài hiện tại bằng lời của mình.

## Cách dùng tài liệu

- Các file là Markdown UTF-8, có sơ đồ trong khối mã `mermaid` và liên kết tương đối để dễ di chuyển cả thư mục.
- Xem bằng chế độ đọc/preview có hỗ trợ Mermaid trong trình soạn thảo của bạn. Nếu chỉ thấy mã sơ đồ, bạn vẫn có thể đọc phần giải thích ngay dưới hình; việc hiển thị phụ thuộc trình xem và cấu hình hỗ trợ Mermaid.
- Không cần đọc các nguồn cuối bài ngay. Chúng giúp tra cứu khi cần, không phải danh sách bài tập bổ sung.
- Phần **Theo chuẩn** là kiến thức đối chiếu nguồn chính thức. Phần **Ví dụ học tập** và **Đề xuất dự án** là lựa chọn để học, chưa phải yêu cầu được giao.
- Sơ đồ được đơn giản hóa để học vai trò và luồng xử lý; chúng chưa phải sơ đồ kết nối tín hiệu dùng trực tiếp để viết RTL.

## Những gì đã biết và chưa biết

**Đã biết:** nền tảng Artix-7; bạn mới học SoC; thời gian chuẩn bị khoảng 3–4 ngày; cần viết spec và architecture.

**Chưa chốt:** mã board/chip cụ thể; chức năng bắt buộc; có được dùng CPU chạy một phần thuật toán không; deadline có yêu cầu mô phỏng hoặc RTL không.

Bạn có thể dùng câu này để hỏi người hướng dẫn:

> Em đang chuẩn bị spec và sơ đồ sơ bộ cho Artix-7. Thầy/anh cho em xác nhận chức năng bắt buộc là KeyGen, Sign hay Verify, và có được kết hợp firmware với accelerator không? Đầu ra đợt này cần tài liệu hay cả RTL/mô phỏng?

## Khi thấy khó

Ghi đúng một câu hỏi, ví dụ: “Em chưa hiểu CPU khác controller của IP ở đâu.” Mang câu đó trao đổi trước khi đọc tiếp. Không cần tự học thêm toàn bộ bus, Keccak hoặc cây Merkle để giải quyết một chỗ chưa rõ.

Tài liệu được biên soạn ngày 13/09/2026 cho bối cảnh dự án này. Đây là tài liệu nhập môn và bản khung review, không phải đặc tả triển khai mật mã hoàn chỉnh.
