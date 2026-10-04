# Chuyên đề: Cấu trúc địa chỉ ADRS (Address Structure) trong FIPS 205 / SPHINCS+ từ góc nhìn RTL

## 1. ADRS là gì và tại sao lại cần nó?

Trong các chữ ký truyền thống dựa trên hàm băm (Merkle Signature Scheme), các hàm băm cần chống va chạm (*collision-resistant*) cực kỳ mạnh vì dùng chung một không gian băm.

Trong chuẩn **SLH-DSA (FIPS 205)** / **SPHINCS+**, cấu trúc **ADRS (Address)** dài **32 byte (256 bit)** được sinh ra để biến hàm băm toàn cục thành các hàm băm cục bộ độc lập:
$$\text{Output} = \text{Hash}(\text{PK.seed} \parallel \text{ADRS} \parallel \text{Input})$$

### Ý nghĩa sống còn của ADRS:
1. **Chống tấn công đa mục tiêu (Multi-target attack protection):** Bằng cách đưa tọa độ chính xác của hàm băm (tầng nào, cây nào, lá nào, chuỗi nào, bước nào) vào đầu vào băm, kẻ tấn công không thể tái sử dụng kết quả băm từ nhánh này sang nhánh khác.
2. **Khái niệm phần cứng (RTL):** ADRS không phải là phép toán đại số! Trong phần cứng, ADRS chỉ đơn giản là **một thanh ghi 256-bit** (`logic [255:0] adrs_reg`) gồm các trường bit được nối trực tiếp (`wire concatenation`) từ các bộ đếm trạng thái (FSM counters).

---

## 2. Bản đồ cấu trúc 256-bit ADRS trong RTL

Theo NIST FIPS 205, ADRS gồm đúng 8 từ 32-bit (Big-Endian format). Trong RTL, ta biểu diễn thành vector 256-bit:

```
Bit: 255          223          159        127         95          63          31         0
     ┌────────────┬────────────┬──────────┬───────────┬───────────┬───────────┬──────────┐
     │   Layer    │    Tree    │   Type   │  Word 4   │  Word 5   │  Word 6   │  Word 7  │
     │  Address   │  Address   │          │ (Keypair) │  (Chain/  │  (Hash/   │  (Key &  │
     │            │            │          │           │  Height)  │  Index)   │   Mask)  │
     └────────────┴────────────┴──────────┴───────────┴───────────┴───────────┴──────────┘
Độ rộng:  32 bit       64 bit     32 bit     32 bit      32 bit      32 bit      32 bit
Byte:    [0 .. 3]    [4 .. 11]  [12 .. 15] [16 .. 19]  [20 .. 23]  [24 .. 27]  [28 .. 31]
```

### Chi tiết các trường:

| Tên trường | Kích thước | Vị trí bit trong RTL | Ý nghĩa & Quy ước |
| :--- | :---: | :---: | :--- |
| **Layer Address** | 32 bit | `adrs[255:224]` | Tầng của Merkle con trong Hypertree ($0 \le \text{layer} < d$). Với cấu hình `128f`, $d=22$, lúc **KeyGen** tầng cao nhất cố định là $21$ (`32'd21`). |
| **Tree Address** | 64 bit | `adrs[223:160]` | Tọa độ cây Merkle trong tầng đó ($0 \le \text{tree} < 2^{63}$). Khi **KeyGen**, cây đỉnh duy nhất có tọa độ là $0$ (`64'd0`). |
| **Type** | 32 bit | `adrs[159:128]` | Loại phép toán băm (xem chi tiết mục 3 bên dưới). |
| **Word 4** | 32 bit | `adrs[127:96]` | Thường là `keypair_address`: chọn chỉ số của lá WOTS+ hoặc cây con FORS. |
| **Word 5** | 32 bit | `adrs[95:64]` | Thay đổi linh hoạt theo `Type`: Chỉ số chuỗi (`chain_address`) hoặc độ cao nút (`tree_height`). |
| **Word 6** | 32 bit | `adrs[63:32]` | Thay đổi linh hoạt theo `Type`: Bước băm (`hash_address`) hoặc chỉ số nút trong cây (`tree_index`). |
| **Word 7** | 32 bit | `adrs[31:0]` | `key_and_mask`: Luôn bằng `0` với phiên bản `simple` (FIPS 205 chuẩn). |

---

## 3. Các loại Type trong FIPS 205 (`adrs[159:128]`)

Ý nghĩa của Word 4, 5, 6 thay đổi dựa trên giá trị của trường **Type**:

```
                                    ┌─── Type = 5 (WOTSPRF)   ──> Sinh sk_i từ SK.seed
                                    │
                                    ├─── Type = 0 (WOTS_HASH)  ──> Băm từng bước chuỗi WOTS+
               ┌─ WOTS+ Domain ─────┤
               │                    └─── Type = 1 (WOTSPK)     ──> Nén chuỗi thành lá Merkle
               │
ADRS Type ─────┼─ Merkle Domain ────┬─── Type = 2 (HASHTREE)   ──> Gom 2 nút Merkle (Trái + Phải)
               │
               │                    ┌─── Type = 6 (FORSPRF)    ──> Sinh secret cho cây FORS
               └─ FORS Domain ──────┼─── Type = 3 (FORSTREE)   ──> Gom nút trong cây FORS
                                    └─── Type = 4 (FORSPK)     ──> Nén các gốc FORS thành PK
```

### Bảng giải mã chi tiết các Type thường gặp:

| Type (hex/dec) | Tên FIPS 205 | Word 4 (`[127:96]`) | Word 5 (`[95:64]`) | Word 6 (`[63:32]`) | Khi nào dùng? |
| :---: | :--- | :--- | :--- | :--- | :--- |
| **`0`** | `WOTS_HASH` | `keypair_address` (0..7) | `chain_address` (0..34) | `hash_address` (0..14) | Băm 15 bước của từng chuỗi WOTS+ |
| **`1`** | `WOTSPK` | `keypair_address` (0..7) | `0` | `0` | Nén 35 đỉnh chuỗi thành 16 byte lá Merkle |
| **`2`** | `HASHTREE` | `0` | `tree_height` (1..3) | `tree_index` (vị trí nút) | Merkle TreeHash: gom nút trái và nút phải |
| **`3`** | `FORSTREE` | `keypair_address` | `tree_height` | `tree_index` | Ghép nút trong cây con FORS (lúc Ký) |
| **`4`** | `FORSPK` | `keypair_address` | `0` | `0` | Nén $k$ gốc cây FORS thành digest (lúc Ký) |
| **`5`** | `WOTSPRF` | `keypair_address` (0..7) | `chain_address` (0..34) | `0` | PRF sinh hạt giống $sk$ cho chuỗi WOTS+ |
| **`6`** | `FORSPRF` | `keypair_address` | `tree_index` | `0` | PRF sinh lá cây FORS (lúc Ký) |

---

## 4. Vòng đời ADRS trong quá trình sinh khóa (KeyGen)

Đối với cấu hình `sphincs-shake-128f` ($h=66, d=22, h'=3$):
Cây trên đỉnh nằm ở **Layer 21**, có độ cao $h'=3$, gồm $2^3 = 8$ lá Merkle.

```
+================================================================================+
| FSM Giai đoạn 1: Khởi tạo toàn cục (INIT)                                      |
|   adrs[255:224] <= 32'd21;  // Tầng 21                                         |
|   adrs[223:160] <= 64'd0;   // Cây số 0                                        |
+================================================================================+
                                 │
                                 ▼
+================================================================================+
| FSM Giai đoạn 2: Lặp từng lá Merkle (leaf_idx = 0 .. 7)                        |
|   adrs[127:96] <= leaf_idx;                                                    |
|                                                                                |
|   1. Sinh 35 hạt giống sk_0..sk_34:                                            |
|      - adrs[159:128] <= 32'd5;        // Type = WOTSPRF                        |
|      - adrs[95:64]   <= chain_idx;    // 0 .. 34                               |
|      - adrs[63:32]   <= 32'd0;                                                 |
|      - Gọi PRF(SK.seed, ADRS) -> sk_i                                          |
|                                                                                |
|   2. Băm 15 bước cho mỗi chuỗi:                                                |
|      - adrs[159:128] <= 32'd0;        // Type = WOTS_HASH                      |
|      - adrs[95:64]   <= chain_idx;    // 0 .. 34                               |
|      - adrs[63:32]   <= step_idx;     // 0 .. 14                               |
|      - Gọi Hash(PK.seed, ADRS, buffer) -> buffer                               |
|                                                                                |
|   3. Nén 35 đỉnh thành 16 byte lá Merkle:                                      |
|      - adrs[159:128] <= 32'd1;        // Type = WOTSPK                         |
|      - adrs[95:64]   <= 32'd0;                                                 |
|      - adrs[63:32]   <= 32'd0;                                                 |
|      - Nén SHAKE256(PK.seed || ADRS || 35_dinh) -> 16B Leaf Node               |
+================================================================================+
                                 │
                                 ▼
+================================================================================+
| FSM Giai đoạn 3: Gom cây Merkle TreeHash (Đưa đẩy Stack)                       |
|   - adrs[159:128] <= 32'd2;        // Type = HASHTREE                          |
|   - adrs[127:96]  <= 32'd0;                                                    |
|   - adrs[95:64]   <= tree_height;  // 1 .. 3                                   |
|   - adrs[63:32]   <= tree_index;   // Chỉ số node ở tầng đó                    |
|   - Nén SHAKE256(PK.seed || ADRS || Node_Left || Node_Right) -> Node_Cha       |
+================================================================================+
```

---

## 5. Mẫu cài đặt SystemVerilog cho ADRS

Module sau đây minh họa cách tổ chức khối phát sinh ADRS độc lập trong RTL, giúp FSM điều khiển dễ dàng mà không tốn tài nguyên tính toán:

```systemverilog
//==============================================================================
// Module: adrs_gen
// Description: Bộ sinh địa chỉ ADRS 256-bit chuẩn FIPS 205 cho SLH-DSA
//==============================================================================
module adrs_gen (
    // Bộ đếm và tín hiệu từ FSM
    input  logic [2:0]  mode_sel,     // 0: IDLE, 1: WOTSPRF, 2: WOTS_HASH, 3: WOTSPK, 4: HASHTREE
    input  logic [4:0]  layer_idx,    // Tầng của Merkle (0..21)
    input  logic [63:0] tree_addr,    // Tọa độ cây Merkle (64 bit)
    input  logic [2:0]  leaf_idx,     // Chỉ số lá WOTS (0..7)
    input  logic [5:0]  chain_idx,    // Chỉ số chuỗi WOTS (0..34)
    input  logic [3:0]  step_idx,     // Chỉ số bước băm (0..14)
    input  logic [2:0]  tree_height,  // Độ cao nút Merkle (1..3)
    input  logic [2:0]  tree_index,   // Vị trí nút Merkle

    // Đầu ra 256-bit cấp thẳng cho bộ đệm băm (SHAKE256 / SHA256)
    output logic [255:0] adrs_out
);

    // Hằng số định danh Type theo NIST FIPS 205
    localparam logic [31:0] TYPE_WOTS_HASH = 32'd0;
    localparam logic [31:0] TYPE_WOTSPK    = 32'd1;
    localparam logic [31:0] TYPE_HASHTREE  = 32'd2;
    localparam logic [31:0] TYPE_WOTSPRF   = 32'd5;

    // Từng từ 32-bit bên trong ADRS
    logic [31:0] w_layer;
    logic [63:0] w_tree;
    logic [31:0] w_type;
    logic [31:0] w_word4;
    logic [31:0] w_word5;
    logic [31:0] w_word6;
    logic [31:0] w_word7;

    // Phân bổ các trường cố định
    assign w_layer = {27'd0, layer_idx};
    assign w_tree  = tree_addr;
    assign w_word7 = 32'd0; // key_and_mask luôn = 0 trong THASH simple

    // Logic tổ hợp gán giá trị theo chế độ hoạt động (mode_sel)
    always_comb begin
        case (mode_sel)
            // 1) Sinh khóa bí mật WOTS+: PRF(SK.seed, ADRS)
            3'd1: begin
                w_type  = TYPE_WOTSPRF;
                w_word4 = {29'd0, leaf_idx};
                w_word5 = {26'd0, chain_idx};
                w_word6 = 32'd0;
            end

            // 2) Băm từng bước chuỗi: Hash(PK.seed, ADRS, buffer)
            3'd2: begin
                w_type  = TYPE_WOTS_HASH;
                w_word4 = {29'd0, leaf_idx};
                w_word5 = {26'd0, chain_idx};
                w_word6 = {28'd0, step_idx};
            end

            // 3) Nén 35 đỉnh chuỗi thành 16 byte lá Merkle
            3'd3: begin
                w_type  = TYPE_WOTSPK;
                w_word4 = {29'd0, leaf_idx};
                w_word5 = 32'd0;
                w_word6 = 32'd0;
            end

            // 4) Merkle TreeHash: gom nút trái + phải lên nút cha
            3'd4: begin
                w_type  = TYPE_HASHTREE;
                w_word4 = 32'd0;
                w_word5 = {29'd0, tree_height};
                w_word6 = {29'd0, tree_index};
            end

            default: begin
                w_type  = 32'd0;
                w_word4 = 32'd0;
                w_word5 = 32'd0;
                w_word6 = 32'd0;
            end
        endcase
    end

    // Đóng gói 256-bit theo quy ước Big-Endian của FIPS 205
    assign adrs_out = {w_layer, w_tree, w_type, w_word4, w_word5, w_word6, w_word7};

endmodule
```

---

## 6. Tổng kết bài học cho kỹ sư phần cứng

1. **Không có phép tính số học phức tạp:** ADRS chỉ là **ghép dây** (`concatenation`) giữa các thanh ghi bộ đếm chu kỳ của FSM.
2. **Chi phí phần cứng gần như bằng 0:** Module sinh ADRS hầu như chỉ tốn một vài MUX nhỏ để chọn giữa `mode_sel`. Không cần DSP hay bộ cộng/nhân lớn.
3. **Thứ tự truyền vào hàm băm:** Luôn nhớ kiểm tra quy ước Big-Endian để đảm bảo tương thích 100% với file kiểm thử C (NIST Known Answer Tests - KAT).
