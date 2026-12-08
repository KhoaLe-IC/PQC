`timescale 1ns / 1ps
`include "vec_cfg.vh"
// Checks wots_base_w (digits + checksum) against the Python reference.
// Vectors include all-00, all-ff and a5 messages (spec table 4.2).
module tb_wots_base_w;

    localparam NC = `BW_NCASES;

    reg  [127:0] msg_mem [0:NC-1];
    reg  [139:0] dig_mem [0:NC-1];
    reg  [127:0] msg;
    wire [139:0] digits;
    integer i, j, errors;

    wots_base_w dut (.msg(msg), .digits(digits));

    initial begin
        $readmemh("vectors/bw_msg.memh", msg_mem);
        $readmemh("vectors/bw_dig.memh", dig_mem);
        errors = 0;
        for (i = 0; i < NC; i = i + 1) begin
            msg = msg_mem[i];
            #1;
            if (digits !== dig_mem[i]) begin
                errors = errors + 1;
                $display("FAIL case %0d msg %h", i, msg);
                for (j = 0; j < 35; j = j + 1)
                    if (digits[4*j +: 4] !== dig_mem[i][4*j +: 4])
                        $display("  digit[%0d] got %0d exp %0d", j, digits[4*j +: 4], dig_mem[i][4*j +: 4]);
            end
        end
        if (errors == 0) $display("PASS tb_wots_base_w: %0d cases", NC);
        else $display("FAIL tb_wots_base_w: %0d errors", errors);
        $finish;
    end

endmodule
