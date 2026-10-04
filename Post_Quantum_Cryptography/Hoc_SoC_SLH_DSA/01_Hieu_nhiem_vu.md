# Bài 1 — Hiểu nhiệm vụ trước khi thiết kế

[Trang bắt đầu](README.md) · [Bài tiếp theo](02_Tu_chuc_nang_den_SoC.md)

**Mục tiêu:** sau bài này, bạn giải thích được hệ thống nhận gì, trả gì và vì sao cần ba chức năng. Hôm nay chưa học toán hay RTL.

## 1. Một ví dụ xuyên suốt

**Ví dụ học tập:** Lan gửi cho Minh nội dung `Cho phep cap nhat phien ban 2`. Minh muốn kiểm tra nội dung nhận được có đúng với nội dung Lan đã ký hay không.

Bạn có thể hình dung chữ ký số như một phần dữ liệu đi kèm thông điệp để bên nhận kiểm tra. Hình dung này chỉ giúp hiểu mục đích; chữ ký số không phải ảnh chữ ký viết tay hay một con dấu có thể dán lại tùy ý.

**Theo chuẩn:** FIPS 205 quy định SLH-DSA, một thuật toán chữ ký dựa trên hàm băm, phát triển từ SPHINCS+. Chữ ký phục vụ xác thực và phát hiện sửa đổi dữ liệu. [Nguồn: NIST FIPS 205](https://csrc.nist.gov/pubs/fips/205/final).

Trong ví dụ này, thông điệp vẫn có thể đọc được. Đừng coi việc ký là cách giấu nội dung.

## 2. Ba công việc chính

| Tên | Cách hiểu ban đầu |
|---|---|
| KeyGen | Tạo một cặp khóa |
| Sign | Dùng khóa bí mật để tạo chữ ký cho thông điệp |
| Verify | Dùng khóa công khai để kiểm tra thông điệp và chữ ký |

Khóa bí mật viết tắt là **SK**; khóa công khai là **PK**. Trong ví dụ, Lan giữ SK. Minh có PK tương ứng qua một cách phân phối đáng tin cậy. Nhận một PK bất kỳ từ người gửi chưa đủ để biết đó là khóa của Lan.

```mermaid
flowchart TD
    KG["KeyGen"] --> SK["SK: Lan giữ bí mật"]
    KG --> PK["PK: Minh dùng để kiểm tra"]
    M["Thông điệp"] --> S["Sign"]
    SK --> S
    S --> SIG["Chữ ký"]
    M --> V["Verify"]
    SIG --> V
    PK --> V
    V --> R["Hợp lệ hoặc không hợp lệ"]
```

Đọc hình từ trên xuống: tạo khóa trước; ký dùng SK; kiểm tra dùng PK. Hình chỉ biểu diễn các dữ liệu chính. API đầy đủ còn có cấu hình, context và cách cấp ngẫu nhiên; để bài học sau. [Đối chiếu: FIPS 205, mục 9–10](https://nvlpubs.nist.gov/nistpubs/FIPS/NIST.FIPS.205.pdf).

## 3. Theo dõi một lần sử dụng

**Ví dụ học tập:**

1. Lan chuẩn bị cặp khóa thử nghiệm.
2. Lan ký nội dung về phiên bản 2.
3. Minh nhận nội dung và chữ ký, rồi kiểm tra bằng PK đã biết.
4. Trong bài thử thứ hai, ta đổi nội dung thành phiên bản 3 nhưng giữ chữ ký cũ. Kết quả mong đợi là không hợp lệ.

Đừng nhầm “Verify hợp lệ” với “phần mềm cập nhật chắc chắn tốt”. Quyết định cho phép cập nhật còn thuộc ứng dụng. Trong bài này, ta chỉ quan sát kết quả kiểm tra chữ ký.

## 4. Dự án của bạn nằm ở đâu?

**Đề xuất dự án để trao đổi:** tạo hệ thống trên Artix-7 thực hiện một số hoặc toàn bộ ba công việc trên. Chức năng bắt buộc chưa được xác nhận.

```mermaid
flowchart LR
    A["Dữ liệu thử nghiệm"] --> B["Hệ thống trên FPGA"]
    B --> C["Kết quả để đối chiếu"]
```

Ở thời điểm này, bạn được phép coi bên trong FPGA là một hộp chưa mở. Trước tiên hãy mô tả hộp đó phải làm gì. Cách tổ chức CPU và phần cứng sẽ đến ở bài 2.

Ba tên dễ nhầm:

- **FIPS 205:** tài liệu chuẩn cần đối chiếu.
- **SLH-DSA:** thuật toán được triển khai.
- **Artix-7:** nền tảng FPGA dự kiến chứa thiết kế của bạn.

## 5. Tự kiểm tra

Hãy trả lời trước khi nhìn gợi ý:

1. Minh cần SK của Lan để Verify không?
2. Sign tạo ra thứ gì?
3. Vì sao cần thử thay đổi thông điệp?
4. Hiện tại chúng ta đã biết chức năng nào bắt buộc phải chạy trên FPGA chưa?

**Gợi ý đối chiếu:** (1) Không, dùng PK tương ứng. (2) Chữ ký. (3) Kiểm tra hệ thống có phát hiện thay đổi trong ca thử đó không. (4) Chưa; cần xác nhận với người giao việc.

## 6. Việc nhỏ để hoàn thành hôm nay

Viết ba câu bằng lời của bạn:

> KeyGen dùng để …
>
> Sign nhận … và tạo …
>
> Verify nhận … và trả …

Sau đó thêm một câu: “Dự án của em dự kiến …; phần chưa chốt là …”. Nếu làm được, bạn đã đủ nền để sang bài 2.

**Chưa cần học:** cấu trúc cây, WOTS+, FORS, công thức băm và số chu kỳ xử lý.
