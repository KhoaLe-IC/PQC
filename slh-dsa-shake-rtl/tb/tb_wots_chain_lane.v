`timescale 1ns / 1ps
`include "vec_cfg.vh"
// Checks one wots_chain_lane connected to a real shake256_service.
// Cases include zero-step chains (steps = 0), single steps at start 0 and 14,
// the full 15-step chain, and PRF-first commands (cmd_prf = 1, as used by
// PKGEN and SIGN) with 0, 1, 9 and 15 F steps. Endpoint back-pressure is
// randomised.
module tb_wots_chain_lane;

    localparam NC = `LANE_NCASES;

    reg clk = 1'b0;
    reg rst_n = 1'b0;
    always #5 clk = ~clk;

    reg [127:0] vec [0:7*NC-1];

    reg  [127:0] pk_seed;
    reg  [127:0] sk_seed;
    reg  [255:0] adrs_base;
    reg          cmd_valid;
    reg          cmd_prf;
    wire         cmd_ready;
    reg  [5:0]   cmd_chain;
    reg  [3:0]   cmd_start, cmd_steps;
    reg  [127:0] cmd_value;
    wire         ep_valid;
    reg          ep_ready;
    wire [5:0]   ep_chain;
    wire [127:0] ep_value;

    wire        req_valid, req_ready, in_valid, in_ready, res_valid, res_ready, res_last;
    wire [15:0] req_in_len;
    wire [7:0]  req_out_len;
    wire [3:0]  req_tag, res_tag;
    wire [63:0] in_data, res_data;
    wire        lane_busy, svc_busy;

    wots_chain_lane #(.LANE_ID(0), .TAG_W(4)) dut (
        .clk(clk), .rst_n(rst_n), .pk_seed(pk_seed), .sk_seed(sk_seed), .adrs_base(adrs_base),
        .cmd_valid(cmd_valid), .cmd_ready(cmd_ready), .cmd_prf(cmd_prf), .cmd_chain(cmd_chain),
        .cmd_start(cmd_start), .cmd_steps(cmd_steps), .cmd_value(cmd_value),
        .ep_valid(ep_valid), .ep_ready(ep_ready), .ep_chain(ep_chain), .ep_value(ep_value),
        .req_valid(req_valid), .req_ready(req_ready), .req_in_len(req_in_len),
        .req_out_len(req_out_len), .req_tag(req_tag),
        .in_valid(in_valid), .in_ready(in_ready), .in_data(in_data),
        .res_valid(res_valid), .res_ready(res_ready), .res_data(res_data),
        .res_last(res_last), .res_tag(res_tag), .busy(lane_busy)
    );

    shake256_service #(.TAG_W(4), .OUT_BUF_BYTES(16)) u_svc (
        .clk(clk), .rst_n(rst_n),
        .req_valid(req_valid), .req_ready(req_ready), .req_in_len(req_in_len),
        .req_out_len(req_out_len), .req_tag(req_tag),
        .in_valid(in_valid), .in_ready(in_ready), .in_data(in_data),
        .res_valid(res_valid), .res_ready(res_ready), .res_data(res_data),
        .res_last(res_last), .res_tag(res_tag), .busy(svc_busy)
    );

    integer c, errors, seed, cyc, t0;
    initial begin
        $readmemh("vectors/lane_vec.memh", vec);
        errors = 0; seed = 3; cyc = 0;
        cmd_valid = 0; ep_ready = 0;
        pk_seed = 0; sk_seed = 0; cmd_prf = 0; adrs_base = 0; cmd_chain = 0; cmd_start = 0; cmd_steps = 0; cmd_value = 0;
        repeat (4) @(posedge clk);
        rst_n <= 1'b1;
        for (c = 0; c < NC; c = c + 1) begin
            @(posedge clk);
            pk_seed   <= vec[7*c];
            adrs_base <= {vec[7*c+2], vec[7*c+1]};
            cmd_value <= vec[7*c+3];
            cmd_chain <= vec[7*c+4][5:0];
            cmd_start <= vec[7*c+4][11:8];
            cmd_steps <= vec[7*c+4][19:16];
            cmd_prf   <= vec[7*c+4][24];
            sk_seed   <= vec[7*c+5];
            cmd_valid <= 1'b1;
            t0 = cyc;
            @(posedge clk);
            while (!cmd_ready) @(posedge clk);
            cmd_valid <= 1'b0;
            // wait for the endpoint with random back-pressure
            while (!(ep_valid && ep_ready)) begin
                ep_ready <= (($random(seed) & 1) == 0);
                @(posedge clk);
            end
            ep_ready <= 1'b0;
            if (ep_value !== vec[7*c+6] || ep_chain !== vec[7*c+4][5:0]) begin
                errors = errors + 1;
                $display("FAIL case %0d (prf %0d start %0d steps %0d): got %h exp %h", c,
                         vec[7*c+4][24], vec[7*c+4][11:8], vec[7*c+4][19:16], ep_value, vec[7*c+6]);
            end else begin
                $display("ok   case %2d (prf %0d start %2d steps %2d) %0d cycles", c,
                         vec[7*c+4][24], vec[7*c+4][11:8], vec[7*c+4][19:16], cyc - t0);
            end
        end
        if (errors == 0) $display("PASS tb_wots_chain_lane: %0d cases", NC);
        else $display("FAIL tb_wots_chain_lane: %0d errors", errors);
        $finish;
    end

    always @(posedge clk) cyc <= cyc + 1;

    initial begin
        #5000000;
        $display("FAIL tb_wots_chain_lane: timeout");
        $finish;
    end

endmodule
