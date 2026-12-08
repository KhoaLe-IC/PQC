`timescale 1ns / 1ps
`include "vec_cfg.vh"
// Self-checking test of shake256_service against hashlib.shake_256 vectors.
// Requests are issued back-to-back with random input gaps and random result
// back-pressure. Lengths cover 0, the 135/136/137 boundaries and multi-block
// messages (608 bytes = WOTS T_len).
module tb_shake256_service;

    localparam OUT_BUF_BYTES = 32;
    localparam NC = `SHAKE_NCASES;

    reg clk = 1'b0;
    reg rst_n = 1'b0;
    always #5 clk = ~clk;

    reg  [63:0] cases   [0:NC-1];
    reg  [63:0] msg_mem [0:4095];
    reg  [63:0] exp_mem [0:1023];

    reg         req_valid;
    wire        req_ready;
    reg  [15:0] req_in_len;
    reg  [7:0]  req_out_len;
    reg  [3:0]  req_tag;
    reg         in_valid;
    wire        in_ready;
    reg  [63:0] in_data;
    wire        res_valid;
    reg         res_ready;
    wire [63:0] res_data;
    wire        res_last;
    wire [3:0]  res_tag;
    wire        busy;

    shake256_service #(.TAG_W(4), .OUT_BUF_BYTES(OUT_BUF_BYTES)) dut (
        .clk(clk), .rst_n(rst_n),
        .req_valid(req_valid), .req_ready(req_ready), .req_in_len(req_in_len),
        .req_out_len(req_out_len), .req_tag(req_tag),
        .in_valid(in_valid), .in_ready(in_ready), .in_data(in_data),
        .res_valid(res_valid), .res_ready(res_ready), .res_data(res_data),
        .res_last(res_last), .res_tag(res_tag), .busy(busy)
    );

    integer errors = 0;
    integer seed = 7;

    // ---------------- driver: requests + input beats ------------------------
    integer dc, db, nbeats, moff;
    initial begin
        $readmemh("vectors/shake_case.memh", cases);
        $readmemh("vectors/shake_msg.memh", msg_mem);
        $readmemh("vectors/shake_exp.memh", exp_mem);
        req_valid = 0; in_valid = 0; req_in_len = 0; req_out_len = 0;
        req_tag = 0; in_data = 0;
        repeat (4) @(posedge clk);
        rst_n <= 1'b1;
        for (dc = 0; dc < NC; dc = dc + 1) begin
            @(posedge clk);
            req_valid   <= 1'b1;
            req_in_len  <= cases[dc][63:48];
            req_out_len <= cases[dc][47:40];
            req_tag     <= dc[3:0];
            @(posedge clk);
            while (!req_ready) @(posedge clk);
            req_valid <= 1'b0;
            nbeats = (cases[dc][63:48] + 7) / 8;
            moff   = cases[dc][39:20];
            db = 0;
            while (db < nbeats) begin
                if (($random(seed) & 3) == 0) begin
                    in_valid <= 1'b0;
                    @(posedge clk);
                end else begin
                    in_valid <= 1'b1;
                    in_data  <= msg_mem[moff + db];
                    @(posedge clk);
                    while (!in_ready) @(posedge clk);
                    db = db + 1;
                end
            end
            in_valid <= 1'b0;
        end
    end

    // ---------------- monitor: results --------------------------------------
    integer mc = 0, mb = 0;
    always @(posedge clk) begin
        res_ready <= (($random(seed) & 3) != 0);
        if (rst_n && res_valid && res_ready) begin
            if (res_data !== exp_mem[cases[mc][19:0] + mb]) begin
                $display("FAIL case %0d len %0d beat %0d: got %h exp %h", mc,
                         cases[mc][63:48], mb, res_data, exp_mem[cases[mc][19:0] + mb]);
                errors = errors + 1;
            end
            if (res_tag !== mc[3:0]) begin
                $display("FAIL case %0d: tag %0d", mc, res_tag);
                errors = errors + 1;
            end
            if (res_last !== (mb == (cases[mc][47:40] + 7) / 8 - 1)) begin
                $display("FAIL case %0d: res_last at beat %0d", mc, mb);
                errors = errors + 1;
            end
            if (res_last) begin
                mc = mc + 1;
                mb = 0;
                if (mc == NC) begin
                    if (errors == 0) $display("PASS tb_shake256_service: %0d cases", NC);
                    else $display("FAIL tb_shake256_service: %0d errors", errors);
                    $finish;
                end
            end else begin
                mb = mb + 1;
            end
        end
    end

    initial begin
        #2000000;
        $display("FAIL tb_shake256_service: timeout after %0d cases", mc);
        $finish;
    end

endmodule
