`timescale 1ns / 1ps
// ===========================================================================
// wots_base_w — STUDENT TODO
// Message -> 35 base-16 digits (32 message nibbles + 3 checksum nibbles).
// Purely combinational. Test: make -C sim base_w
// ===========================================================================
//
// Inputs / outputs
//   msg    : 16-byte message, byte j in msg[8*j +: 8]
//   digits : digit i in digits[4*i +: 4], i = 0..34
//
// Required behaviour (FIPS 205 Alg. 4 base_2b + Alg. 7 lines 3-6, lg_w = 4):
//   digit[2j]   = high nibble of byte j
//   digit[2j+1] = low  nibble of byte j            (j = 0..15)
//   csum        = sum over i = 0..31 of (15 - digit[i])     -> range 0..480
//   digit[32]   = (csum >> 8) & 0xF
//   digit[33]   = (csum >> 4) & 0xF
//   digit[34]   =  csum       & 0xF
//
// Self-check examples:
//   msg = 16 x 00 -> csum = 0x1E0 -> last three digits 1, 14, 0
//   msg = 16 x FF -> csum = 0x000 -> last three digits 0, 0, 0
//   msg = 16 x A5 -> csum = 0x0F0 -> last three digits 0, 15, 0
//
// Things to think about before you write it:
//   - How wide must the checksum adder be? What happens if it is too narrow?
//   - Which nibble of a byte is "first"? (Hint: FIPS reads bits MSB-first.)
//   - A 32-input adder is a long combinational path. Is it on the critical
//     path of your design? (It only changes once per job.)
// ===========================================================================
module wots_base_w (
    input  wire [127:0] msg,
    output reg [139:0] digits
);

    reg [79:0] two_sum;
    reg [47:0] four_sum;
    reg [27:0] eight_sum;
    reg [15:0] sixteen_sum;
    reg [8:0] check_sum;
    integer index;

    always @(*) begin
        two_sum = 4'h0;
        four_sum = 6'h0;
        eight_sum = 7'h0;
        sixteen_sum = 8'h0;
        check_sum = 9'h0;

        for (index = 0; index < 16; index = index + 1) begin
            two_sum[index * 5 +: 5] = (5'd15 - msg[(2 * index) * 4 +: 4]) + (5'd15 - msg[(2 * index + 1) * 4 +: 4]);
        end

        for (index = 0; index < 8; index = index + 1) begin
            four_sum[index * 6 +: 6] = two_sum[(2 * index) * 5 +: 5] + two_sum[(2 * index + 1) * 5 +: 5];
        end

        for (index = 0; index < 4; index = index + 1) begin
            eight_sum[index * 7 +: 7] = four_sum[(2 * index) * 6 +: 6] + four_sum[(2 * index + 1) * 6 +: 6];
        end

        for (index = 0; index < 2; index = index + 1) begin
            sixteen_sum[index * 8 +: 8] = eight_sum[(2 * index) * 7 +: 7] + eight_sum[(2 * index + 1) * 7 +: 7];
        end

        check_sum = sixteen_sum[15:8] + sixteen_sum[7:0];

        for (index = 0; index < 35; index = index + 1) begin
            if (index < 32) begin
                digits[index * 4 +: 4] = (index % 2 == 0)? msg[(index + 1) * 4 +: 4] : msg[(index - 1)*4 +: 4];
            end
            else begin
                digits[index * 4 +: 4] = (check_sum >> (34 - index) *4 ) & 4'hf;
            end
        end
    end
endmodule
