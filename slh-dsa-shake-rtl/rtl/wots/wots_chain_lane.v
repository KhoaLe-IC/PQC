`timescale 1ns / 1ps
`include "wots_defs.vh"
// ===========================================================================
// wots_chain_lane — STUDENT TODO (core of the design)
// Runs one WOTS chain: optionally X <- PRF first (PKGEN / SIGN), then
// X <- F(PK.seed, ADRS(chain, step), X) for `steps` consecutive steps starting
// at hash address `start`, using one shake256_service as its hash backend.
// Test: make -C sim lane
// ===========================================================================
//
// 1. Command (from controller). Transfer when cmd_valid && cmd_ready.
//      cmd_chain : chain index i (0..34)
//      cmd_start : first hash address  (= digit[i] for PK_FROM_SIG)
//      cmd_steps : number of F calls   (= 15 - digit[i]); MAY BE ZERO
//      cmd_value : starting chain value (sig[i]), byte k in [8k +: 8]
//      cmd_prf   : 1 = first compute X = PRF(...) and ignore cmd_value
//    pk_seed / sk_seed / adrs_base are stable for the whole job.
//
//    What the controller sends per mode (you check this in the controller):
//      PKGEN       : prf = 1, start = 0,        steps = 15
//      SIGN        : prf = 1, start = 0,        steps = digit[i]  (may be 0!)
//      PK_FROM_SIG : prf = 0, start = digit[i], steps = 15 - digit[i]
//    With prf = 1 and steps = 0 the lane still does the PRF (SIGN, digit 0).
//    With prf = 0 and steps = 0 it returns cmd_value without hashing.
//
// 2. Hash requests (to shake256_service; read its header for the contract).
//    The PRF call (FIPS 205 Alg. 6/7, PRF = SHAKE256(PK.seed || ADRS || SK.seed)):
//      same request/beat format as F, but message bytes 48..63 = SK.seed and
//      the ADRS is type WOTS_PRF = 5 (byte 19 = 8'h05), chain i, hash 0.
//      Its result becomes X. It is NOT an F step: hash address and steps
//      left do not change.
//    Each F call:
//      req   : in_len = 64 (`WOTS_F_IN_BYTES), out_len = 16, tag = LANE_ID
//      input : 8 beats of 64 bits. Message bytes, in order:
//                bytes  0..15  PK.seed
//                bytes 16..47  ADRS for this step (32 bytes, see below)
//                bytes 48..63  current chain value X
//              Beat b carries message bytes 8b..8b+7, byte 8b in bits [7:0].
//      result: 2 beats of 64 bits = new X (bytes 0..7, then 8..15),
//              res_last on the second beat.
//
// 3. ADRS for F (32 bytes; FIPS integer fields are BIG-endian):
//      bytes  0..3   layer     <- copy adrs_base bytes 0..3
//      bytes  4..15  tree      <- copy adrs_base bytes 4..15
//      bytes 16..19  type      =  WOTS_HASH = 0   -> 00 00 00 00
//      bytes 20..23  keypair   <- copy adrs_base bytes 20..23
//      bytes 24..27  chain     =  i               -> 00 00 00 i
//      bytes 28..31  hash      =  current step j  -> 00 00 00 j
//    adrs_base byte k is adrs_base[8k +: 8]. Example: chain 2, step 7 gives
//    byte 27 = 8'h02 and byte 31 = 8'h07, everything else in 24..31 zero.
//
// 4. Endpoint (to controller): after the last step (or immediately when
//    steps == 0) hold ep_valid with ep_chain / ep_value until ep_ready.
//
// Rules you must respect (each one is a classic bug):
//   - valid must not wait for ready; once valid is high, keep the payload
//     stable until the transfer happens.
//   - Request accepted != hash done. Send all 8 input beats after the request.
//   - Commit a step (step++, steps_left--) only on the LAST result beat.
//   - Nonblocking assignment: in the cycle you capture the result, the
//     formatter still sees the OLD X. Do not issue the next request with
//     stale data in the same edge.
//   - Never issue an F with hash address 15.
//   - SK.seed is secret: do not leave it in registers you do not need.
//
// Suggested states: IDLE -> REQ -> SEND(8 beats) -> WAIT_RES(2 beats)
//                   -> (REQ again | DONE) -> IDLE
// The PRF can reuse REQ/SEND/WAIT_RES with a "prf phase" flag that changes
// the formatter (type, hash field, last 16 bytes) and the commit rule.
// Measured target with the provided service: about 65 cycles per F.
// Optimisation idea once it works: the service accepts the next request
// while its core is still permuting — but one chain cannot use that (each step
// needs the previous result). Two chains sharing one service could.
// ===========================================================================
`timescale 1ps/1ps
`include "../include/wots_defs.vh"

module wots_chain_lane #(
    parameter LANE_ID = 0,
    parameter TAG_W   = 4
) (
    input  wire                            clk,
    input  wire                            rst_n,

    input  wire             [127:0]        pk_seed,
    input  wire             [127:0]        sk_seed,
    input  wire             [255:0]        adrs_base,

    input  wire                            cmd_valid,
    output reg                             cmd_ready,
    input  wire                            cmd_prf,
    input  wire             [5:0]          cmd_chain,
    input  wire             [3:0]          cmd_start,
    input  wire             [3:0]          cmd_steps,
    input  wire             [127:0]        cmd_value,

    output reg                             ep_valid,
    input  wire                            ep_ready,
    output reg              [5:0]          ep_chain,
    output reg              [127:0]        ep_value,

    output reg                             req_valid,
    input  wire                            req_ready,
    output reg              [15:0]         req_in_len,
    output reg              [7:0]          req_out_len,
    output reg              [TAG_W-1:0]    req_tag,

    output reg                             in_valid,
    input  wire                            in_ready,
    output reg              [63:0]         in_data,

    input  wire                            res_valid,
    output reg                             res_ready,
    input  wire             [63:0]         res_data,
    input  wire                            res_last,
    input  wire             [TAG_W-1:0]    res_tag,

    output reg                             busy
);

    // TODO: state register, chain registers (chain, step, steps_left, X,
    //       prf phase), beat counter, ADRS/message formatter, and the FSM.

    localparam IDLE     = 3'b000;
    localparam REQ      = 3'b001;
    localparam SEND     = 3'b010;
    localparam WAIT_RES = 3'b011;
    localparam DONE     = 3'b100;

    reg [2:0]    current_state;
    reg [2:0]    next_state;

    reg [5:0]    chain_index;
    reg [3:0]    current_hash_address;
    reg [3:0]    remaining_f_steps;
    reg [127:0]  current_chain_value;
    reg          prf_phase_flag;
    reg [255:0]  wots_adrs;
    reg [4:0]    remaining_beats;
    reg [3:0]    beats_sent;

    always @(*) begin
        if (!rst_n) begin
            next_state = IDLE;
        end else begin
            next_state = current_state;
            case (current_state)
                IDLE:
                    if (cmd_valid && cmd_ready) begin
                        if (!cmd_prf && cmd_steps == 4'd0)
                            next_state = DONE;
                        else
                            next_state = REQ;
                    end
                REQ:
                    if (req_valid && req_ready)
                        next_state = SEND;
                SEND:
                    if (remaining_beats == 5'd1 && in_valid && in_ready)
                        next_state = WAIT_RES;
                WAIT_RES:
                    if (res_valid && res_ready && res_last) begin
                        if ((prf_phase_flag && remaining_f_steps == 4'd0) ||
                            (!prf_phase_flag && remaining_f_steps <= 4'd1))
                            next_state = DONE;
                        else
                            next_state = REQ;
                    end
                DONE:
                    if (ep_valid && ep_ready)
                        next_state = IDLE;

                default: next_state = current_state;
            endcase
        end
    end

    always @(*) begin
        if (!rst_n) begin
            in_data = 64'b0;
            wots_adrs            = 256'b0;
        end else begin
            wots_adrs[127:0]     = adrs_base[127:0];
            wots_adrs[159:128]   = (prf_phase_flag) ? {8'd5, 24'd0} : 32'd0;
            wots_adrs[191:160]   = adrs_base[191:160];
            wots_adrs[223:192]   = {2'b0, chain_index, 24'd0};
            wots_adrs[255:224]   = (prf_phase_flag) ? 32'd0 : {4'd0, current_hash_address, 24'd0};
            if (beats_sent < 2) begin
                in_data = pk_seed[64 * beats_sent +: 64];
            end else if (beats_sent >= 2 && beats_sent < 6) begin
                in_data = wots_adrs[64 * (beats_sent - 2) +: 64];
            end else if (beats_sent >= 6 && beats_sent < 8) begin
                in_data = (prf_phase_flag)
                    ? sk_seed[64 * (beats_sent - 6) +: 64]
                    : current_chain_value[64 * (beats_sent - 6) +: 64];
            end else begin
                in_data = 256'd0;
            end
        end
    end

    always @(posedge clk) begin
        if (!rst_n) begin
            current_state          <= IDLE;
            cmd_ready              <= 1'b1;
            ep_valid               <= 1'b0;
            ep_chain               <= 6'b0;
            ep_value               <= 128'b0;
            req_valid              <= 1'b0;
            req_in_len             <= 16'b0;
            req_out_len            <= 16'b0;
            req_tag                <= LANE_ID;
            in_valid               <= 1'b0;
            res_ready              <= 1'b0;
            busy                   <= 1'b0;
        end else begin
            cmd_ready              <= 1'b0;
            ep_valid               <= 1'b0;
            req_valid              <= 1'b0;
            in_valid               <= 1'b0;
            res_ready              <= 1'b0;
            current_state          <= next_state;

            case (current_state)
                IDLE: begin
                    cmd_ready              <= 1'b1;
                    if (cmd_valid && cmd_ready) begin
                        chain_index            <= cmd_chain;
                        remaining_f_steps      <= cmd_steps;
                        current_chain_value    <= cmd_value;
                        prf_phase_flag         <= cmd_prf;
                        busy                   <= 1'b1;
                        current_hash_address   <= cmd_start;
                    end

                    if (cmd_valid && cmd_ready) begin
                        cmd_ready              <= 1'b0;
                    end
                end

                REQ: begin
                    req_valid              <= 1'b1;
                    req_in_len             <= `WOTS_F_IN_BYTES;
                    req_out_len            <= `WOTS_HASH_OUT_BYTES;
                    req_tag                <= LANE_ID;

                    if (req_ready && req_valid) begin
                        remaining_beats        <= 5'd8;
                        beats_sent             <= 4'd0;
                        req_valid              <= 1'b0;
                        in_valid               <= 1'b1;
                    end
                end

                SEND: begin
                    in_valid               <= 1'b1;
                    if (remaining_beats != 5'd0 && in_ready && in_valid) begin
                        if (beats_sent <= 8)
                            beats_sent             <= beats_sent + 1;
                        remaining_beats        <= remaining_beats - 1;
                        if (remaining_beats == 5'd1 && in_ready && in_valid) begin
                            in_valid               <= 1'b0;
                            remaining_beats        <= 5'd2;
                            res_ready              <= 1'b1;
                        end
                    end
                end

                WAIT_RES: begin
                    res_ready              <= 1'b1;
                    if (remaining_beats != 5'd0 && res_valid && res_ready) begin
                        current_chain_value[(2 - remaining_beats) * 64 +: 64] <= res_data;
                        remaining_beats        <= remaining_beats - 1;
                    end

                    if (remaining_beats <= 5'd1 && res_valid && res_ready) begin
                        if (!prf_phase_flag) begin
                            remaining_f_steps      <= remaining_f_steps - 1;
                            current_hash_address   <= current_hash_address + 1;
                        end
                        prf_phase_flag         <= 1'b0;
                        res_ready              <= 1'b0;
                    end
                end

                DONE: begin
                    ep_chain               <= chain_index;
                    ep_value               <= current_chain_value;
                    ep_valid               <= 1'b1;
                    if (ep_ready && ep_valid) begin
                        ep_valid               <= 1'b0;
                        busy                   <= 1'b0;
                    end
                end
            endcase
        end
    end
endmodule
