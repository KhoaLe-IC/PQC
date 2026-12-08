`timescale 1ns / 1ps
`include "keccak_defs.vh"
// ---------------------------------------------------------------------------
// shake256_service — reusable SHAKE256 hash service around the unmodified
// upstream shake256_sponge + shake256_pad_block (keccak-mlkem @ ba2f2e0).
//
// Three ready/valid channels (transfer = valid && ready at posedge clk):
//   1. Request : req_in_len bytes to absorb (0..65535), req_out_len bytes to
//                return (1..OUT_BUF_BYTES), req_tag returned with the result.
//   2. Input   : exactly ceil(req_in_len/8) beats of 64 bits. Byte k of the
//                message is in_data[8*(k%8) +: 8] of beat k/8. Unused bytes
//                of a partial final beat are ignored.
//   3. Result  : ceil(req_out_len/8) beats of 64 bits, res_last on the final
//                one. Bytes past req_out_len in the final beat are further
//                SHAKE output bytes, not zeros.
//
// Request acceptance means "issued", not "finished". The client must send
// the input beats of a request before the service accepts another request.
//
// Overlap (pipelining inside the service):
//   - The front end (collect + pad) owns block_buf; the sponge XORs a block into
//     its own state in one cycle, so block_buf is free again during the 48-cycle
//     permutation. The next block — or the next request's first block — is
//     collected while the core permutes.
//   - The back end retains the result in res_buf so the sponge can finish
//     while the client is still draining result beats.
// Only one hash is inside the sponge at a time (the upstream core limit).
//
// Limits: one squeeze block (out_len <= 136, further limited by OUT_BUF_BYTES).
// ---------------------------------------------------------------------------
module shake256_service #(
    parameter TAG_W         = 4,
    parameter OUT_BUF_BYTES = 16      // multiple of 8, 8..136
)(
    input  wire              clk,
    input  wire              rst_n,

    input  wire              req_valid,
    output wire              req_ready,
    input  wire [15:0]       req_in_len,
    input  wire [7:0]        req_out_len,
    input  wire [TAG_W-1:0]  req_tag,

    input  wire              in_valid,
    output wire              in_ready,
    input  wire [63:0]       in_data,

    output wire              res_valid,
    input  wire              res_ready,
    output wire [63:0]       res_data,
    output wire              res_last,
    output wire [TAG_W-1:0]  res_tag,

    output wire              busy
);

    localparam RATE_BYTES = `SHAKE256_RATE_BYTES;   // 136
    localparam OUT_BITS   = OUT_BUF_BYTES * 8;

    localparam [1:0] FE_IDLE    = 2'd0;
    localparam [1:0] FE_COLLECT = 2'd1;
    localparam [1:0] FE_HAND    = 2'd2;

    // ---------------- front end: request + byte collection + padding --------
    reg  [1:0]        fe_state;
    reg  [15:0]       job_in_len;     // total message length of current request
    reg  [15:0]       rem_len;        // bytes from the current block start to message end
    reg  [7:0]        pos;            // bytes placed into block_buf for this block
    reg  [7:0]        job_out_len;
    reg  [TAG_W-1:0]  job_tag;
    reg               started;        // sponge start issued for current request
    reg  [1087:0]     block_buf;

    wire        block_final    = (rem_len < RATE_BYTES);
    wire [7:0]  block_target   = block_final ? rem_len[7:0] : RATE_BYTES[7:0];
    wire        block_complete = (pos >= block_target);
    wire [7:0]  block_left     = block_target - pos;
    wire [7:0]  beat_bytes   = (block_left < 8'd8) ? block_left : 8'd8;

    assign req_ready = (fe_state == FE_IDLE);
    assign in_ready  = (fe_state == FE_COLLECT) && !block_complete;

    wire req_fire = req_valid && req_ready;
    wire in_fire  = in_valid && in_ready;

    // Final-block padding by the upstream helper (msg_len < 136 here)
    wire [1087:0] pad_block0;
    wire [1087:0] pad_block1_unused;
    wire          need_block2_unused;

    shake256_pad_block u_pad (
        .msg_block_in   (block_buf),
        .msg_len_bytes  (block_target),
        .pad_block0_out (pad_block0),
        .pad_block1_out (pad_block1_unused),
        .need_block2    (need_block2_unused)
    );

    // ---------------- sponge ------------------------------------------------
    reg               core_busy;
    reg  [7:0]        core_out_len;
    reg  [TAG_W-1:0]  core_tag;

    wire [15:0] job_nblock = job_in_len / RATE_BYTES + 16'd1;

    wire        core_start    = (fe_state == FE_HAND) && !started && !core_busy;
    wire        absorb_valid  = (fe_state == FE_HAND) && started;
    wire        absorb_ready;
    wire [1087:0] absorb_in   = block_final ? pad_block0 : block_buf;
    wire        absorb_fire   = absorb_valid && absorb_ready;

    wire        squeeze_valid;
    wire        squeeze_ready;
    wire [1087:0] squeeze_out;
    wire        core_done;

    shake256_sponge #(
        .BLOCK_WIDTH (16)
    ) u_sponge (
        .clk           (clk),
        .rst_n         (rst_n),
        .absorb_valid  (absorb_valid),
        .absorb_in     (absorb_in),
        .absorb_ready  (absorb_ready),
        .squeeze_ready (squeeze_ready),
        .squeeze_valid (squeeze_valid),
        .squeeze_out   (squeeze_out),
        .start         (core_start),
        .done          (core_done),
        .input_blocks  (job_nblock),
        .output_blocks (16'd1)
    );

    always @(posedge clk) begin
        if (!rst_n) begin
            fe_state    <= FE_IDLE;
            job_in_len  <= 16'd0;
            rem_len     <= 16'd0;
            pos         <= 8'd0;
            job_out_len <= 8'd0;
            job_tag     <= {TAG_W{1'b0}};
            started     <= 1'b0;
            block_buf     <= 1088'd0;
        end else begin
            case (fe_state)
                FE_IDLE: begin
                    if (req_fire) begin
                        job_in_len  <= req_in_len;
                        rem_len     <= req_in_len;
                        pos         <= 8'd0;
                        job_tag     <= req_tag;
                        started     <= 1'b0;
                        if (req_out_len == 8'd0)
                            job_out_len <= 8'd1;
                        else if (req_out_len > OUT_BUF_BYTES)
                            job_out_len <= OUT_BUF_BYTES;
                        else
                            job_out_len <= req_out_len;
                        fe_state    <= FE_COLLECT;
                    end
                end
                FE_COLLECT: begin
                    if (in_fire) begin
                        block_buf[{pos, 3'b000} +: 64] <= in_data;
                        pos <= pos + beat_bytes;
                    end
                    if (block_complete)
                        fe_state <= FE_HAND;
                end
                FE_HAND: begin
                    if (core_start)
                        started <= 1'b1;
                    if (absorb_fire) begin
                        if (block_final) begin
                            fe_state <= FE_IDLE;
                        end else begin
                            rem_len  <= rem_len - RATE_BYTES;
                            pos      <= 8'd0;
                            fe_state <= FE_COLLECT;
                        end
                    end
                end
                default: fe_state <= FE_IDLE;
            endcase
        end
    end

    // core_busy covers start .. done. A new start is only issued when the
    // sponge has returned to its IDLE state.
    always @(posedge clk) begin
        if (!rst_n) begin
            core_busy    <= 1'b0;
            core_out_len <= 8'd0;
            core_tag     <= {TAG_W{1'b0}};
        end else begin
            if (core_start) begin
                core_busy    <= 1'b1;
                core_out_len <= job_out_len;
                core_tag     <= job_tag;
            end else if (core_done) begin
                core_busy    <= 1'b0;
            end
        end
    end

    // ---------------- back end: retained result buffer ----------------------
    reg               res_full;
    reg  [OUT_BITS-1:0] res_buf;
    reg  [4:0]        res_beat;
    reg  [4:0]        res_nbeats;
    reg  [TAG_W-1:0]  res_tag_q;

    assign squeeze_ready = !res_full;
    wire   squeeze_fire  = squeeze_valid && squeeze_ready;

    assign res_valid = res_full;
    assign res_data  = res_buf[{res_beat, 6'b000000} +: 64];
    assign res_last  = (res_beat == res_nbeats - 5'd1);
    assign res_tag   = res_tag_q;
    wire   res_fire  = res_valid && res_ready;

    always @(posedge clk) begin
        if (!rst_n) begin
            res_full   <= 1'b0;
            res_buf    <= {OUT_BITS{1'b0}};
            res_beat   <= 5'd0;
            res_nbeats <= 5'd0;
            res_tag_q  <= {TAG_W{1'b0}};
        end else begin
            if (squeeze_fire) begin
                res_full   <= 1'b1;
                res_buf    <= squeeze_out[OUT_BITS-1:0];
                res_beat   <= 5'd0;
                res_nbeats <= (core_out_len + 8'd7) >> 3;
                res_tag_q  <= core_tag;
            end else if (res_fire) begin
                if (res_last)
                    res_full <= 1'b0;
                else
                    res_beat <= res_beat + 5'd1;
            end
        end
    end

    assign busy = (fe_state != FE_IDLE) || core_busy || res_full;

endmodule
