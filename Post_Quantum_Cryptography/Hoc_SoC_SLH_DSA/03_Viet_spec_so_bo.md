# Bài 3 — Viết spec sơ bộ từ những gì đã hiểu

[Trang bắt đầu](README.md) · [Bài trước](02_Tu_chuc_nang_den_SoC.md)

Sau bài này: [truy vết KeyGen từ repo C tham chiếu](04_KeyGen_tu_C_den_SoC.md).

**Mục tiêu:** chuẩn bị một bản đề xuất ngắn để người hướng dẫn góp ý. Bạn chưa phải viết tài liệu đủ chi tiết để người khác triển khai RTL ngay.

## 1. Spec và architecture khác nhau thế nào?

**Spec** mô tả hệ thống cần làm gì và hành vi mong đợi. **Architecture** mô tả cách tổ chức các khối để đáp ứng yêu cầu đó.

Ví dụ học tập:

- Yêu cầu: hệ thống trả về kết quả của ca kiểm tra chữ ký.
- Kiến trúc đề xuất: CPU chạy firmware, phối hợp với accelerator và gửi kết quả qua UART.

Yêu cầu thứ nhất không tự động bắt buộc kiến trúc thứ hai. Đó là lý do bạn cần phân biệt điều được giao với điều mình đề xuất.

```mermaid
flowchart LR
    A["Yêu cầu được giao"] --> B["Chọn cách tổ chức"]
    B --> C["Sơ đồ và mô tả"]
    C --> D["Review với người hướng dẫn"]
    D --> E["Sửa và bổ sung chi tiết"]
```

## 2. Viết hành vi có thể quan sát

“Hệ thống hoạt động tốt” khó kiểm tra. “Khi đang xử lý, hệ thống không nhận thêm yêu cầu mới” rõ hơn.

| Câu còn mơ hồ | Câu đề xuất rõ hơn |
|---|---|
| IP xử lý nhanh | Đo số chu kỳ từ lúc chấp nhận lệnh đến lúc kết quả sẵn sàng; mục tiêu chưa chốt |
| IP có trạng thái | Phần điều khiển cung cấp trạng thái đang xử lý và hoàn tất |
| Hệ thống kiểm tra đúng | Kết quả các ca thử đã chọn phải khớp kết quả tham chiếu |

Những câu trong cột phải vẫn là đề xuất để review. Sau này cần bổ sung chi tiết như địa chỉ thanh ghi, số bit và thời điểm cập nhật.

## 3. Khung để bạn điền

Bạn có thể sao chép phần dưới sang file riêng khi đã học xong hai bài đầu. Dùng chữ **TBD** cho phần chưa chốt; TBD nghĩa là “cần xác định”, không phải giá trị mặc định.

### Tên đề xuất

SoC thử nghiệm SLH-DSA trên FPGA Artix-7

### Mục tiêu

Hệ thống dự kiến thực hiện [chức năng cần xác nhận] để minh họa [mục đích]. Đầu ra đợt này là spec và sơ đồ sơ bộ để review; mức đầu ra phải được người giao việc xác nhận.

### Phạm vi và trạng thái quyết định

| Nội dung | Trạng thái hiện tại |
|---|---|
| Họ FPGA | Artix-7, đã được chọn |
| Mã chip và board | TBD |
| Chức năng KeyGen/Sign/Verify bắt buộc | TBD |
| CPU kết hợp accelerator | Đề xuất, chưa xác nhận |
| Bộ tham số thuật toán | TBD |
| Firmware thực hiện phần nào | TBD sau khi xác nhận phạm vi RTL |
| Demo qua UART | Đề xuất |
| Tần số, tài nguyên và độ trễ | Chưa có kết quả đo |

### Input và output

Chỉ giữ các dòng thuộc chức năng được giao sau khi review. Đây là tóm tắt khái niệm; giao diện triển khai đầy đủ sẽ bổ sung cấu hình, context và ngẫu nhiên khi cần.

| Chức năng | Dữ liệu chính | Kết quả chính |
|---|---|---|
| KeyGen | Cấu hình và nguồn ngẫu nhiên phù hợp | Cặp khóa |
| Sign | Thông điệp, khóa bí mật | Chữ ký |
| Verify | Thông điệp, chữ ký, khóa công khai | Hợp lệ/không hợp lệ |

### Kiến trúc đề xuất

Dùng sơ đồ khối và sơ đồ dataflow Sign của bài 2. Viết một câu cho từng khối và theo dõi một đầu vào đến đầu ra của nó. Ghi rõ: “Accelerator thực hiện …; firmware thực hiện …”. Nếu chưa biết, giữ TBD. Không đổi nhãn accelerator thành “SLH-DSA full RTL” khi chưa thiết kế đủ chức năng.

### Hành vi đề xuất

- REQ-01: hệ thống xử lý một yêu cầu tại một thời điểm.
- REQ-02: yêu cầu mới khi đang bận bị từ chối và không thay đổi công việc đang chạy.
- REQ-03: chỉ báo hoàn tất khi kết quả có thể đọc được.
- REQ-04: sau reset, không báo một kết quả cũ là kết quả hợp lệ mới.

### Cách kiểm tra dự kiến

| Kiểm tra | Kết quả mong đợi |
|---|---|
| Một ca đúng từ mô hình tham chiếu | Kết quả khớp tham chiếu |
| Ca thay đổi thông điệp, nếu có Verify | Không hợp lệ |
| Gửi thêm yêu cầu khi bận | Từ chối yêu cầu mới, tác vụ hiện tại không đổi |
| Reset giữa tác vụ | Không công bố kết quả dở dang là hợp lệ |

Ghi trạng thái mỗi kiểm tra là **chưa chạy**, **đã chạy đạt** hoặc **đã chạy lỗi**. Không ghi “đã kiểm chứng” chỉ vì đã viết bảng test.

### Nội dung cần người hướng dẫn xác nhận

1. Chức năng nào bắt buộc?
2. Phần nào phải bằng RTL?
3. Đợt nộp này có cần code, mô phỏng hoặc demo không?

### Chi tiết sẽ bổ sung ở bản sau

Giao diện byte chính xác, bộ tham số/mode, nguồn ngẫu nhiên, nơi giữ và cách xóa khóa, clock/reset, register map, dung lượng bộ nhớ, lỗi và test đầy đủ. Bản sơ bộ này chưa thay thế những đặc tả đó.

## 4. Tự review trước khi nộp

- Tôi giải thích được mỗi khối bằng lời của mình chưa?
- Sơ đồ và phần chữ có cùng cách chia công việc không?
- Tôi có ghi rõ đâu là đề xuất, đâu là yêu cầu đã chốt không?
- Tôi có vô tình ghi số MHz, LUT hoặc thời gian xử lý chưa đo không?
- Tôi đã liệt kê các câu hỏi còn mở chưa?

## 5. Câu tự kiểm tra cuối bài

**Câu hỏi:** “Phải dùng AXI và đạt 100 MHz” có nên tự điền vào bản spec này không?

**Gợi ý:** chưa. Chỉ ghi khi đó là yêu cầu đã được xác nhận hoặc mục tiêu thiết kế có lý do rõ ràng; kết quả đạt được phải có bằng chứng riêng.

**Bài tập cuối:** điền phần mục tiêu, mô tả năm khối và đánh dấu các TBD. Một bản ngắn bạn hiểu rõ là đủ cho cuộc trao đổi đầu tiên; sau phản hồi, chúng ta mới mở rộng thành spec triển khai.
