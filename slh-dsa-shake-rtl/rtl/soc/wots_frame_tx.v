`timescale 1ns / 1ps
// ---------------------------------------------------------------------------
// wots_frame_tx — engine output entries (16 bytes each) -> DMA stream (32-bit).
// A job's output is a sequence of entries, the final one marked out_last:
//   PKGEN / PK_FROM_SIG : 1 entry  (16-byte PK)
//   SIGN                : 35 entries (sig[0..34], 560 bytes)
// Each entry becomes 4 words (byte 0 in bits [7:0]). TLAST is asserted on the
// final word of the batch, which ends the S2MM transfer in AXI DMA simple
// mode / SGDMA stream-to-memory.
// The one-entry buffer frees the engine as soon as an entry is copied, so the
// output of job k drains while job k+1 computes.
// ---------------------------------------------------------------------------
module wots_frame_tx (
    input  wire         clk,
    input  wire         rst_n,

    input  wire         start,
    input  wire [15:0]  job_count,

    input  wire         out_valid,
    output wire         out_ready,
    input  wire [127:0] out_data,
    input  wire         out_last,

    output wire         m_valid,
    input  wire         m_ready,
    output wire [31:0]  m_data,
    output wire         m_last,

    output wire         all_sent,
    output wire [15:0]  jobs_sent
);

    reg  [15:0]  jobs_left;
    reg  [15:0]  sent_q;
    reg          has_data;
    reg          buffered_job_last;
    reg  [127:0] buf_q;
    reg  [1:0]   beat_index;

    assign out_ready = !has_data && (jobs_left != 16'd0);
    assign m_valid   = has_data;
    assign m_data    = buf_q[{beat_index, 5'b00000} +: 32];
    assign m_last    = (beat_index == 2'd3) && buffered_job_last && (jobs_left == 16'd1);
    assign all_sent  = (jobs_left == 16'd0);
    assign jobs_sent = sent_q;

    always @(posedge clk) begin
        if (!rst_n) begin
            jobs_left <= 16'd0;
            sent_q    <= 16'd0;
            has_data  <= 1'b0;
            buffered_job_last  <= 1'b0;
            buf_q     <= 128'd0;
            beat_index      <= 2'd0;
        end else if (start) begin
            jobs_left <= job_count;
            sent_q    <= 16'd0;
            has_data  <= 1'b0;
            beat_index      <= 2'd0;
        end else begin
            if (out_valid && out_ready) begin
                buf_q    <= out_data;
                buffered_job_last <= out_last;
                has_data <= 1'b1;
                beat_index     <= 2'd0;
            end else if (m_valid && m_ready) begin
                if (beat_index == 2'd3) begin
                    has_data <= 1'b0;
                    if (buffered_job_last) begin
                        jobs_left <= jobs_left - 16'd1;
                        sent_q    <= sent_q + 16'd1;
                    end
                end
                beat_index <= beat_index + 2'd1;
            end
        end
    end

endmodule
