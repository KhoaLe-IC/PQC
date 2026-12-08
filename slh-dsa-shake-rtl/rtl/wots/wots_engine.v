`timescale 1ns / 1ps
`include "wots_defs.vh"
// ---------------------------------------------------------------------------
// wots_engine — WOTS+ PKGEN / SIGN / PK_FROM_SIG engine (structural only).
//
//   wots_controller ──cmd──> wots_chain_lane[0..NUM_LANES-1] ──> shake256_service[i]
//         ^   1│                       │
//         │   └───────── T_len ───────┼──> wots_hash_mux ──> shake256_service[0]
//         └──────── endpoints ────────┘
//
// Parallelism: NUM_LANES independent chain lanes, each with its own SHAKE
// service (its own Keccak core), so NUM_LANES chain hashes run at once.
// The controller borrows service 0 for the 608-byte T_len compression.
//
// The external ports of this module are the contract with the SoC plumbing
// (wots_accel_core). You may re-partition the inside (controller / lanes)
// as long as these ports keep their meaning:
//   slot_*  : read the 39-entry job slot (1-cycle read latency), release it
//   out_*   : job output as 16-byte entries, out_last on the job's last one
//             (PKGEN/PK_FROM_SIG: 1 entry = PK; SIGN: 35 entries = sig[0..34])
//   perf_*  : wired here from the service ports, independent of your code
// ---------------------------------------------------------------------------
module wots_engine #(
    parameter NUM_LANES = 2,           // 1..15
    parameter TAG_W     = 4
)(
    input  wire                 clk,
    input  wire                 rst_n,
    input  wire [1:0]           mode,

    input  wire                 slot_valid,
    output wire                 slot_rd_en,
    output wire [5:0]           slot_rd_addr,
    input  wire [127:0]         slot_rd_data,
    output wire                 slot_release,

    output wire                 out_valid,
    input  wire                 out_ready,
    output wire [127:0]         out_data,
    output wire                 out_last,

    output wire                 busy,
    output wire                 error,
    output wire [NUM_LANES-1:0] perf_hash_fire,   // service request accepted
    output wire [NUM_LANES-1:0] perf_svc_busy,    // service non-idle
    output wire                 perf_wait_slot    // engine idle, no job loaded
);

    // ---------------- controller <-> lanes ----------------------------------
    wire [127:0]             pk_seed;
    wire [127:0]             sk_seed;
    wire [255:0]             adrs_base;
    wire [NUM_LANES-1:0]     cmd_valid, cmd_ready;
    wire                     cmd_prf;
    wire [5:0]               cmd_chain;
    wire [3:0]               cmd_start, cmd_steps;
    wire [127:0]             cmd_value;
    wire [NUM_LANES-1:0]     ep_valid, ep_ready;
    wire [NUM_LANES*6-1:0]   ep_chain;
    wire [NUM_LANES*128-1:0] ep_value;
    wire [NUM_LANES-1:0]     lane_busy;

    // controller's hash client (T_len)
    wire              hash_own;
    wire              h_req_valid, h_req_ready;
    wire [15:0]       h_req_in_len;
    wire [7:0]        h_req_out_len;
    wire [TAG_W-1:0]  h_req_tag;
    wire              h_in_valid, h_in_ready;
    wire [63:0]       h_in_data;
    wire              h_res_valid, h_res_ready;

    // lane hash clients, flattened
    wire [NUM_LANES-1:0]       l_req_valid, l_req_ready;
    wire [NUM_LANES*16-1:0]    l_req_in_len;
    wire [NUM_LANES*8-1:0]     l_req_out_len;
    wire [NUM_LANES*TAG_W-1:0] l_req_tag;
    wire [NUM_LANES-1:0]       l_in_valid, l_in_ready;
    wire [NUM_LANES*64-1:0]    l_in_data;
    wire [NUM_LANES-1:0]       l_res_valid, l_res_ready;

    // service ports, flattened
    wire [NUM_LANES-1:0]       s_req_valid, s_req_ready;
    wire [NUM_LANES*16-1:0]    s_req_in_len;
    wire [NUM_LANES*8-1:0]     s_req_out_len;
    wire [NUM_LANES*TAG_W-1:0] s_req_tag;
    wire [NUM_LANES-1:0]       s_in_valid, s_in_ready;
    wire [NUM_LANES*64-1:0]    s_in_data;
    wire [NUM_LANES-1:0]       s_res_valid, s_res_ready, s_res_last;
    wire [NUM_LANES*64-1:0]    s_res_data;
    wire [NUM_LANES*TAG_W-1:0] s_res_tag;
    wire [NUM_LANES-1:0]       s_busy;

    wots_controller #(
        .NUM_LANES (NUM_LANES),
        .TAG_W     (TAG_W)
    ) u_ctrl (
        .clk           (clk),
        .rst_n         (rst_n),
        .mode          (mode),
        .slot_valid    (slot_valid),
        .slot_rd_en    (slot_rd_en),
        .slot_rd_addr  (slot_rd_addr),
        .slot_rd_data  (slot_rd_data),
        .slot_release  (slot_release),
        .pk_seed       (pk_seed),
        .sk_seed       (sk_seed),
        .adrs_base     (adrs_base),
        .cmd_valid     (cmd_valid),
        .cmd_ready     (cmd_ready),
        .cmd_prf       (cmd_prf),
        .cmd_chain     (cmd_chain),
        .cmd_start     (cmd_start),
        .cmd_steps     (cmd_steps),
        .cmd_value     (cmd_value),
        .ep_valid      (ep_valid),
        .ep_ready      (ep_ready),
        .ep_chain      (ep_chain),
        .ep_value      (ep_value),
        .hash_own      (hash_own),
        .h_req_valid   (h_req_valid),
        .h_req_ready   (h_req_ready),
        .h_req_in_len  (h_req_in_len),
        .h_req_out_len (h_req_out_len),
        .h_req_tag     (h_req_tag),
        .h_in_valid    (h_in_valid),
        .h_in_ready    (h_in_ready),
        .h_in_data     (h_in_data),
        .h_res_valid   (h_res_valid),
        .h_res_ready   (h_res_ready),
        .h_res_data    (s_res_data[63:0]),
        .h_res_last    (s_res_last[0]),
        .out_valid     (out_valid),
        .out_ready     (out_ready),
        .out_data      (out_data),
        .out_last      (out_last),
        .busy          (busy),
        .wait_slot     (perf_wait_slot),
        .error         (error)
    );

    genvar g;
    generate
        for (g = 0; g < NUM_LANES; g = g + 1) begin : g_lane
            wots_chain_lane #(
                .LANE_ID (g),
                .TAG_W   (TAG_W)
            ) u_lane (
                .clk          (clk),
                .rst_n        (rst_n),
                .pk_seed      (pk_seed),
                .sk_seed      (sk_seed),
                .adrs_base    (adrs_base),
                .cmd_valid    (cmd_valid[g]),
                .cmd_ready    (cmd_ready[g]),
                .cmd_prf      (cmd_prf),
                .cmd_chain    (cmd_chain),
                .cmd_start    (cmd_start),
                .cmd_steps    (cmd_steps),
                .cmd_value    (cmd_value),
                .ep_valid     (ep_valid[g]),
                .ep_ready     (ep_ready[g]),
                .ep_chain     (ep_chain[g*6 +: 6]),
                .ep_value     (ep_value[g*128 +: 128]),
                .req_valid    (l_req_valid[g]),
                .req_ready    (l_req_ready[g]),
                .req_in_len   (l_req_in_len[g*16 +: 16]),
                .req_out_len  (l_req_out_len[g*8 +: 8]),
                .req_tag      (l_req_tag[g*TAG_W +: TAG_W]),
                .in_valid     (l_in_valid[g]),
                .in_ready     (l_in_ready[g]),
                .in_data      (l_in_data[g*64 +: 64]),
                .res_valid    (l_res_valid[g]),
                .res_ready    (l_res_ready[g]),
                .res_data     (s_res_data[g*64 +: 64]),
                .res_last     (s_res_last[g]),
                .res_tag      (s_res_tag[g*TAG_W +: TAG_W]),
                .busy         (lane_busy[g])
            );

            if (g == 0) begin : g_mux
                wots_hash_mux #(.TAG_W(TAG_W)) u_mux (
                    .sel           (hash_own),
                    .a_req_valid   (l_req_valid[0]),
                    .a_req_ready   (l_req_ready[0]),
                    .a_req_in_len  (l_req_in_len[15:0]),
                    .a_req_out_len (l_req_out_len[7:0]),
                    .a_req_tag     (l_req_tag[TAG_W-1:0]),
                    .a_in_valid    (l_in_valid[0]),
                    .a_in_ready    (l_in_ready[0]),
                    .a_in_data     (l_in_data[63:0]),
                    .a_res_valid   (l_res_valid[0]),
                    .a_res_ready   (l_res_ready[0]),
                    .b_req_valid   (h_req_valid),
                    .b_req_ready   (h_req_ready),
                    .b_req_in_len  (h_req_in_len),
                    .b_req_out_len (h_req_out_len),
                    .b_req_tag     (h_req_tag),
                    .b_in_valid    (h_in_valid),
                    .b_in_ready    (h_in_ready),
                    .b_in_data     (h_in_data),
                    .b_res_valid   (h_res_valid),
                    .b_res_ready   (h_res_ready),
                    .s_req_valid   (s_req_valid[0]),
                    .s_req_ready   (s_req_ready[0]),
                    .s_req_in_len  (s_req_in_len[15:0]),
                    .s_req_out_len (s_req_out_len[7:0]),
                    .s_req_tag     (s_req_tag[TAG_W-1:0]),
                    .s_in_valid    (s_in_valid[0]),
                    .s_in_ready    (s_in_ready[0]),
                    .s_in_data     (s_in_data[63:0]),
                    .s_res_valid   (s_res_valid[0]),
                    .s_res_ready   (s_res_ready[0])
                );
            end else begin : g_direct
                assign s_req_valid[g]              = l_req_valid[g];
                assign l_req_ready[g]              = s_req_ready[g];
                assign s_req_in_len[g*16 +: 16]    = l_req_in_len[g*16 +: 16];
                assign s_req_out_len[g*8 +: 8]     = l_req_out_len[g*8 +: 8];
                assign s_req_tag[g*TAG_W +: TAG_W] = l_req_tag[g*TAG_W +: TAG_W];
                assign s_in_valid[g]               = l_in_valid[g];
                assign l_in_ready[g]               = s_in_ready[g];
                assign s_in_data[g*64 +: 64]       = l_in_data[g*64 +: 64];
                assign l_res_valid[g]              = s_res_valid[g];
                assign s_res_ready[g]              = l_res_ready[g];
            end

            shake256_service #(
                .TAG_W         (TAG_W),
                .OUT_BUF_BYTES (16)
            ) u_svc (
                .clk         (clk),
                .rst_n       (rst_n),
                .req_valid   (s_req_valid[g]),
                .req_ready   (s_req_ready[g]),
                .req_in_len  (s_req_in_len[g*16 +: 16]),
                .req_out_len (s_req_out_len[g*8 +: 8]),
                .req_tag     (s_req_tag[g*TAG_W +: TAG_W]),
                .in_valid    (s_in_valid[g]),
                .in_ready    (s_in_ready[g]),
                .in_data     (s_in_data[g*64 +: 64]),
                .res_valid   (s_res_valid[g]),
                .res_ready   (s_res_ready[g]),
                .res_data    (s_res_data[g*64 +: 64]),
                .res_last    (s_res_last[g]),
                .res_tag     (s_res_tag[g*TAG_W +: TAG_W]),
                .busy        (s_busy[g])
            );

            assign perf_hash_fire[g] = s_req_valid[g] && s_req_ready[g];
            assign perf_svc_busy[g]  = s_busy[g];
        end
    endgenerate

endmodule
