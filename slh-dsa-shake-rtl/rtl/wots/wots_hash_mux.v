`timescale 1ns / 1ps
// ---------------------------------------------------------------------------
// wots_hash_mux — static 2:1 owner select in front of one shake256_service.
// sel = 0: client A (chain lane 0) owns the service.
// sel = 1: client B (controller, for T_len) owns the service.
// Not an arbiter: the controller changes sel only when both clients and the
// service are idle (no request in flight, result drained). The non-owner
// sees ready = 0 and valid = 0 on every channel.
// ---------------------------------------------------------------------------
module wots_hash_mux #(
    parameter TAG_W = 4
)(
    input  wire              sel,

    // client A
    input  wire              a_req_valid,
    output wire              a_req_ready,
    input  wire [15:0]       a_req_in_len,
    input  wire [7:0]        a_req_out_len,
    input  wire [TAG_W-1:0]  a_req_tag,
    input  wire              a_in_valid,
    output wire              a_in_ready,
    input  wire [63:0]       a_in_data,
    output wire              a_res_valid,
    input  wire              a_res_ready,

    // client B
    input  wire              b_req_valid,
    output wire              b_req_ready,
    input  wire [15:0]       b_req_in_len,
    input  wire [7:0]        b_req_out_len,
    input  wire [TAG_W-1:0]  b_req_tag,
    input  wire              b_in_valid,
    output wire              b_in_ready,
    input  wire [63:0]       b_in_data,
    output wire              b_res_valid,
    input  wire              b_res_ready,

    // to service (res_data / res_last / res_tag are broadcast to both)
    output wire              s_req_valid,
    input  wire              s_req_ready,
    output wire [15:0]       s_req_in_len,
    output wire [7:0]        s_req_out_len,
    output wire [TAG_W-1:0]  s_req_tag,
    output wire              s_in_valid,
    input  wire              s_in_ready,
    output wire [63:0]       s_in_data,
    input  wire              s_res_valid,
    output wire              s_res_ready
);

    assign s_req_valid   = sel ? b_req_valid   : a_req_valid;
    assign s_req_in_len  = sel ? b_req_in_len  : a_req_in_len;
    assign s_req_out_len = sel ? b_req_out_len : a_req_out_len;
    assign s_req_tag     = sel ? b_req_tag     : a_req_tag;
    assign s_in_valid    = sel ? b_in_valid    : a_in_valid;
    assign s_in_data     = sel ? b_in_data     : a_in_data;
    assign s_res_ready   = sel ? b_res_ready   : a_res_ready;

    assign a_req_ready = !sel && s_req_ready;
    assign a_in_ready  = !sel && s_in_ready;
    assign a_res_valid = !sel && s_res_valid;
    assign b_req_ready =  sel && s_req_ready;
    assign b_in_ready  =  sel && s_in_ready;
    assign b_res_valid =  sel && s_res_valid;

endmodule
