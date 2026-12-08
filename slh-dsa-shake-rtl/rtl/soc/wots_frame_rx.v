`timescale 1ns / 1ps
`include "wots_defs.vh"
// ---------------------------------------------------------------------------
// wots_frame_rx — DMA input stream (32-bit) -> two-slot (ping-pong) job buffer.
//
// One job frame is written as 128-bit entries (frame length set by the mode
// latched at start):
//   PK_FROM_SIG : 156 words = 624 B: 0 PK.seed | 1..2 ADRS | 3 msg | 4..38 sig[0..34]
//   PKGEN, SIGN :  20 words =  80 B: 0 PK.seed | 1..2 ADRS | 3 msg | 4 SK.seed
//                 (PKGEN ignores msg but the field is still sent)
// Word k of an entry holds entry bytes 4k..4k+3 (byte 0 in bits [7:0]).
//
// While the engine computes the job in one slot, the next job streams into
// the other slot (job-level pipeline: RX(k+1) overlaps COMPUTE(k)). The
// stream is back-pressured only when both slots are full.
//
// TLAST: allowed at the end of any job (one DMA transfer per job) or only at
// the end of the batch. err_early_last flags TLAST inside a job;
// err_no_last flags a batch that ends without TLAST.
// ---------------------------------------------------------------------------
module wots_frame_rx (
    input  wire         clk,
    input  wire         rst_n,

    input  wire         start,          // pulse: begin a batch
    input  wire [15:0]  job_count,
    input  wire [1:0]   mode,           // sampled at start

    input  wire         s_valid,
    output wire         s_ready,
    input  wire [31:0]  s_data,
    input  wire         s_last,

    // engine side: read port of the slot currently owned by the engine
    output wire         slot_valid,
    input  wire         slot_rd_en,
    input  wire [5:0]   slot_rd_addr,
    output wire [127:0] slot_rd_data,
    input  wire         slot_release,   // pulse: engine no longer reads this slot

    output reg          err_early_last,
    output reg          err_no_last,
    output wire         active          // still expecting input words
);

    reg  [15:0] jobs_left;
    reg  [7:0]  word_cnt;               // 0..155 inside the current job
    reg  [95:0] pack;                   // first three words of an entry
    reg         wr_slot, rd_slot;
    reg  [1:0]  full;
    reg  [7:0]  last_word;              // frame words - 1 for this batch

    assign active  = (jobs_left != 16'd0);
    assign s_ready = active && !full[wr_slot];
    wire   s_fire  = s_valid && s_ready;
    wire   job_end = (word_cnt == last_word);

    wire          ram_we    = s_fire && (word_cnt[1:0] == 2'd3);
    wire [6:0]    ram_waddr = {wr_slot, word_cnt[7:2]};
    wire [127:0]  ram_wdata = {s_data, pack};

    sdp_ram #(.DATA_W(128), .ADDR_W(7)) u_slots (
        .clk   (clk),
        .we    (ram_we),
        .waddr (ram_waddr),
        .wdata (ram_wdata),
        .re    (slot_rd_en),
        .raddr ({rd_slot, slot_rd_addr}),
        .rdata (slot_rd_data)
    );

    assign slot_valid = full[rd_slot];

    wire fill_done = s_fire && job_end;

    always @(posedge clk) begin
        if (!rst_n) begin
            jobs_left      <= 16'd0;
            word_cnt       <= 8'd0;
            pack           <= 96'd0;
            wr_slot        <= 1'b0;
            rd_slot        <= 1'b0;
            full           <= 2'b00;
            err_early_last <= 1'b0;
            err_no_last    <= 1'b0;
            last_word      <= `WOTS_FRAME_WORDS_PFS - 8'd1;
        end else if (start) begin
            jobs_left      <= job_count;
            last_word      <= (mode == `WOTS_MODE_PK_FROM_SIG) ? `WOTS_FRAME_WORDS_PFS - 8'd1
                                                              : `WOTS_FRAME_WORDS_KEY - 8'd1;
            word_cnt       <= 8'd0;
            wr_slot        <= 1'b0;
            rd_slot        <= 1'b0;
            full           <= 2'b00;
            err_early_last <= 1'b0;
            err_no_last    <= 1'b0;
        end else begin
            if (s_fire) begin
                case (word_cnt[1:0])
                    2'd0: pack[31:0]  <= s_data;
                    2'd1: pack[63:32] <= s_data;
                    2'd2: pack[95:64] <= s_data;
                    default: ;
                endcase
                if (s_last && !job_end)
                    err_early_last <= 1'b1;
                if (job_end && (jobs_left == 16'd1) && !s_last)
                    err_no_last <= 1'b1;
                if (job_end) begin
                    word_cnt  <= 8'd0;
                    wr_slot   <= ~wr_slot;
                    jobs_left <= jobs_left - 16'd1;
                end else begin
                    word_cnt  <= word_cnt + 8'd1;
                end
            end
            // A slot is filled only while empty and released only while
            // full, so the two updates never target the same slot.
            if (fill_done)
                full[wr_slot] <= 1'b1;
            if (slot_release && full[rd_slot]) begin
                full[rd_slot] <= 1'b0;
                rd_slot       <= ~rd_slot;
            end
        end
    end

endmodule
