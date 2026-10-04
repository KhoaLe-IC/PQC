# Bài 4 — Truy vết KeyGen từ C sang thiết kế SoC sơ bộ

[Trang bắt đầu](README.md) · [Bài trước](03_Viet_spec_so_bo.md) · [English edition](en/04_KeyGen_from_C_to_SoC.md)

**Mục tiêu:** hiểu chính xác mã nguồn C tham chiếu thực hiện những gì trong quá trình KeyGen, sau đó chuyển chuỗi gọi hàm đó thành một sơ đồ khối *ứng viên*. Sơ đồ này phục vụ thảo luận và review, chưa phải là đặc tả RTL hoàn chỉnh.

## 1. Sử dụng một cấu hình duy nhất

Trong phần này, chúng ta sử dụng `sphincs-shake-128f` với `THASH=simple`. Tệp `ref/Makefile` của kho mã nguồn mặc định cấu hình **SHA2-128f**, vì vậy hãy chỉ định cấu hình rõ ràng khi biên dịch. Không trộn lẫn đầu ra từ các bộ tham số hoặc biến thể hàm băm khác nhau.

Từ thư mục gốc của kho `Post_Quantum_Cryptography`:

```bash
make -C software/sphincsplus-dev/ref test PARAMS=sphincs-shake-128f THASH=simple
```

Lệnh này sẽ chạy các bài kiểm tra FORS và SPHINCS+ nội bộ. Đây là bước kiểm tra hoạt động ở mức phần mềm, chưa phải bằng chứng chứng minh thiết kế FPGA hay việc triển khai FIPS 205 là chính xác. Các công cụ demo mạng hay stress test là chưa cần thiết cho nghiên cứu KeyGen này.

## 2. Đọc chuỗi gọi hàm theo đúng thứ tự này

| Thứ tự | Tệp và hàm | Một câu hỏi cần trả lời |
|---|---|---|
| 1 | [`ref/api.h`](../software/sphincsplus-dev/ref/api.h): kích thước khóa và API KeyGen | Đầu vào và đầu ra công khai là gì? |
| 2 | [`ref/sign.c`](../software/sphincsplus-dev/ref/sign.c): `crypto_sign_keypair` | Các byte seed ngẫu nhiên đến từ đâu? |
| 3 | Cùng tệp: `crypto_sign_seed_keypair` | Các phần seed được sao chép vào SK và PK như thế nào? |
| 4 | [`ref/merkle.c`](../software/sphincsplus-dev/ref/merkle.c): `merkle_gen_root` | Vì sao KeyGen phải tính toán gốc cây trên cùng (top-tree root)? |
| 5 | [`ref/utilsx1.c`](../software/sphincsplus-dev/ref/utilsx1.c): `treehashx1` | Các nút cây trung gian được lưu giữ ở đâu? |
| 6 | [`ref/wotsx1.c`](../software/sphincsplus-dev/ref/wotsx1.c): `wots_gen_leafx1` | Một lá WOTS được tạo ra như thế nào? |
| 7 | [`ref/hash_shake.c`](../software/sphincsplus-dev/ref/hash_shake.c): `prf_addr`; [`ref/thash_shake_simple.c`](../software/sphincsplus-dev/ref/thash_shake_simple.c): `thash` | Những đường dẫn nào gọi đến SHAKE256? |

Dừng lại sau khi bạn có thể giải thích được các mũi tên dưới đây. Bạn không cần phải hiểu tường tận từng vòng lặp hay macro trong lần đọc đầu tiên.

## 3. Luồng KeyGen thực tế trong mã nguồn C

![Sơ đồ luồng KeyGen thực tế trong mã nguồn C](diagrams/04_keygen_flow_c.svg)

> 💡 **Khám phá tương tác:** [Mở sơ đồ tương tác Archify (Toàn màn hình / Trình chiếu)](diagrams/04_keygen_flow_c.html)

Đối với cấu hình đã chọn, `n = 16` bytes. Do đó, seed là **48 bytes**, khóa bí mật (secret key) là **64 bytes**, và khóa công khai (public key) là **32 bytes**. Hãy đọc các kích thước này từ `params-sphincs-shake-128f.h` và các công thức trong `params.h`; không nên ghi nhớ chúng như kích thước cố định cho mọi bộ tham số.

Quá trình tính toán root diễn ra theo luồng sau:

![Chi tiết luồng tính toán Top-Tree Root](diagrams/04_root_computation_flow.svg)

> 💡 **Khám phá tương tác:** [Mở sơ đồ tương tác Archify (Toàn màn hình / Trình chiếu)](diagrams/04_root_computation_flow.html)

Đối với cấu hình này, chiều cao cây con trên cùng là `SPX_FULL_HEIGHT / SPX_D = 66 / 22 = 3`, vì vậy quá trình tính root này duyệt qua **8 lá**. `treehashx1` lưu trữ các nút tạm thời trên một ngăn xếp (stack) nhỏ trong phần mềm. Những chi tiết này giúp bạn hình dung bộ đệm phần cứng (buffer) và bộ điều khiển (controller) nào có thể cần thiết; chúng chưa chỉ định trực tiếp dung lượng RAM vật lý.

## 4. Tách biệt luồng dữ liệu (Dataflow) khỏi luồng điều khiển (Control)

**Dữ liệu (Data):** seed, address, giá trị chuỗi hiện tại, leaf, nút cây, root, PK, SK.

**Điều khiển (Control):** chọn lá hoặc bước chuỗi nào cần tính tiếp theo, khi nào kết hợp các nút, tín hiệu start/busy/done, và xử lý lỗi.

Trong mã nguồn C, các vòng lặp và lệnh gọi hàm đảm nhận việc điều khiển; mảng và biến stack lưu trữ dữ liệu. Trên FPGA, những thành phần này thường trở thành bộ điều khiển (FSM) và bộ đệm/RAM, kết hợp với một khối tính toán băm (hash datapath) có thể tái sử dụng.

| Quan sát trong mã nguồn C | Trách nhiệm phần cứng ứng viên |
|---|---|
| `randombytes(seed, ...)` | Giao diện sinh số ngẫu nhiên; nguồn tin cậy là một yêu cầu thiết kế còn mở |
| `memcpy` vào SK và PK | Ghép và lưu trữ khóa; ban đầu có thể giữ lại trong firmware |
| Các hàm thiết lập address | Bộ sinh địa chỉ (address generator) hoặc các trường địa chỉ do firmware cung cấp |
| `prf_addr` và `thash` | Một khối tăng tốc dựa trên SHAKE256 với định dạng đầu vào yêu cầu |
| Vòng lặp chuỗi WOTS lặp lại | Bộ đếm chuỗi và bộ đệm lưu giá trị hiện tại |
| Ngăn xếp `treehashx1` | Bộ đệm nút tạm thời và bộ điều khiển duyệt cây |

**Một hàm C không tự động trở thành một IP core riêng biệt.** Cùng một khối tính toán băm (hash datapath) có thể phục vụ PRF, chuỗi băm, nén lá, và băm nút cây. Ngược lại, một IP KeyGen hoàn chỉnh cần nhiều hơn là một lõi SHAKE đơn thuần: nó phải sắp xếp địa chỉ (ADRS), duyệt các lá, quản lý các nút trung gian, và tổng hợp nên root.

## 5. Một kiến trúc sơ bộ để thảo luận

![Kiến trúc SoC sơ bộ cho khối SPHINCS+ KeyGen](diagrams/04_preliminary_soc_arch.svg)

> 💡 **Khám phá tương tác:** [Mở sơ đồ tương tác Archify (Toàn màn hình / Trình chiếu)](diagrams/04_preliminary_soc_arch.html)

Đây là một **đề xuất kết hợp CPU + bộ tăng tốc (accelerator)**: CPU nhận seed và xây dựng PK/SK; IP Core phần cứng tính toán gốc cây trên cùng. Thiết kế hoàn toàn có thể phân chia theo cách khác. Cụ thể, việc CPU có được phép thực hiện một phần của KeyGen hay không và nguồn ngẫu nhiên tin cậy được cấp như thế nào là những câu hỏi cần được xác nhận trước khi coi đây là kiến trúc chính thức của dự án.

Đối với bản đặc tả SoC đầu tiên, hãy viết *nhiệm vụ* của từng khối và dữ liệu đi vào/đi ra khỏi khối đó. Hãy để giao thức bus, địa chỉ thanh ghi (register offset), dung lượng BRAM chính xác, số chu kỳ xung nhịp và độ khớp với Artix-7 dưới dạng TBD cho đến khi được khảo sát kỹ.

## 6. Các lưu ý quan trọng trong kho mã nguồn

- Bản fork ban đầu có một dòng chú thích trong `ref/api.h` liệt kê thứ tự các phần của PK ngược với cách triển khai trong `ref/sign.c`. Nhóm đã đính chính chú thích khớp với mã thực thi: `PK.seed || PK.root`. Đây là bài học cần luôn đối chiếu chú thích với mã nguồn và tiêu chuẩn chính thức.
- Đây là bản fork nghiên cứu của SPHINCS+. Hãy sử dụng luồng dữ liệu C của nó để học tập, nhưng dùng tài liệu chính thức [NIST FIPS 205](https://nvlpubs.nist.gov/nistpubs/FIPS/NIST.FIPS.205.pdf) để định nghĩa các yêu cầu SLH-DSA cuối cùng. Các cấu hình `robust` và Haraka không nên tự ý đưa vào thiết kế FIPS 205.
- Chương trình kiểm thử keygen trong `ref/test/` có ghi các tệp khóa dạng nhị phân. Trong lượt học đầu tiên, lệnh `make ... test` ở trên giúp tránh quy trình demo mạng phức tạp này.

## 7. Đầu ra nhỏ của bạn

Hãy viết một trang ghi chú về KeyGen bao gồm:

1. Kích thước đầu vào và đầu ra cho **duy nhất** cấu hình đã chọn.
2. Chuỗi gọi hàm từ `crypto_sign_keypair` đến `PK.root`.
3. Một sơ đồ luồng dữ liệu với seed, root, SK, và PK.
4. Ba nhiệm vụ phần cứng ứng viên và các câu hỏi còn mở.

Nếu bạn có thể giải thích trang ghi chú đó mà không cần đọc to từng dòng mã nguồn, bạn đã sẵn sàng phác thảo kiến trúc KeyGen. **Sign**, sau đó là **Verify**, là các giai đoạn tiếp theo của SLH-DSA; **Encaps** thuộc về cơ chế KEM như ML-KEM, không thuộc về thuật toán chữ ký này.
