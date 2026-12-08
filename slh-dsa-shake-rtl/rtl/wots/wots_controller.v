`timescale 1ns / 1ps
`include "wots_defs.vh"
// ===========================================================================
// wots_controller — STUDENT TODO (scheduling + compression + output)
// Owns one job at a time in one of three modes (latched in mode_q):
//   PKGEN       : 35 x (PRF + 15 F)            -> T_len -> 16-byte PK
//   SIGN        : 35 x (PRF + digit[i] F)      -> 35 chain values, in order
//   PK_FROM_SIG : 35 x ((15 - digit[i]) F from sig[i]) -> T_len -> 16-byte PK
// Test: make -C sim system   (needs wots_base_w and wots_chain_lane too)
// ===========================================================================
//
// PROVIDED below: mode latch, context load from the job slot (C_LOAD),
// PK output handshake (C_OUT), base_w instance, endpoint RAM instance,
// constant T_len request fields. Everything marked TODO is yours.
//
// ---- Job slot (from wots_frame_rx) ----------------------------------------
//   slot_valid   : a complete job is waiting in the slot.
//   slot_rd_en / slot_rd_addr -> slot_rd_data ONE CYCLE LATER (sync RAM).
//     entry 0 PK.seed, 1 ADRS[0..15], 2 ADRS[16..31], 3 msg,
//     entry 4 = SK.seed (PKGEN, SIGN)   or   4+i = sig[i] (PK_FROM_SIG)
//   slot_release : one-cycle pulse when you will not read this slot again.
//     Release as EARLY as possible: RX then loads the next job while you
//     finish this one = job-level pipelining. PKGEN/SIGN can release right
//     after C_LOAD (everything is in registers); PK_FROM_SIG after the last
//     sig[i] read.
//
// ---- Chain dispatch (TODO) ------------------------------------------------
//   For i = 0..34 give ONE free lane the command (payload shared by all
//   lanes, cmd_valid[k] selects lane k; keep it stable until accepted):
//     mode         cmd_prf  cmd_start  cmd_steps       cmd_value
//     PKGEN        1        0          15              don't care
//     SIGN         1        0          digit[i]        don't care
//     PK_FROM_SIG  0        digit[i]   15 - digit[i]   sig[i] (read slot 4+i)
//   Design question: which lane gets chain i? (fixed i % NUM_LANES, or first
//   free lane?) Chain lengths differ per digit: measure the difference.
//
// ---- Endpoint collection (TODO) -------------------------------------------
//   Lanes finish out of order. When ep_valid[k], write ep_value (128 bits of
//   lane k) to endpoint RAM address ep_chain (lane k), assert ep_ready[k].
//   One RAM write port: one lane per cycle. Count to 35. Endpoints arrive
//   WHILE you are still dispatching.
//
// ---- After 35 endpoints ---------------------------------------------------
//   PKGEN, PK_FROM_SIG -> T_len (TODO):
//     One SHAKE256 call over 608 bytes through service 0 (hash_own = 1):
//       bytes   0..15   PK.seed
//       bytes  16..47   ADRS_PK: bytes 0..15 and 20..23 from the job ADRS,
//                       byte 19 = 8'h01 (WOTS_PK), all other bytes 0
//       bytes  48..607  endpoint[0] || ... || endpoint[34]
//     = 76 input beats of 64 bits (beat b = bytes 8b..8b+7, byte 8b in [7:0]).
//     Endpoint RAM has 1-cycle read latency: issue the read for endpoint e
//     BEFORE the beat that needs it. Result: 2 beats -> pk_q, then C_OUT.
//     Set hash_own only when lane 0 and service 0 are idle (all endpoints
//     collected guarantees that); drop it after the result is taken.
//   SIGN -> signature output (TODO, state C_SOUT):
//     Send endpoint[0..34] in chain order on out_* (one 128-bit entry per
//     transfer, out_last on entry 34). Mind the RAM read latency: out_data
//     must be valid whenever out_valid is high. No T_len in SIGN.
//
// ---- Security / extensions ------------------------------------------------
//   - Clear sk_seed_q when the job ends (provided in C_OUT; do it in C_SOUT too).
//   - Optional: start job k+1 on lanes 1..N-1 while service 0 runs T_len(k).
//   - Optional: error = 1 on an impossible condition.
// ===========================================================================
module wots_controller #(
    parameter NUM_LANES = 2,
    parameter TAG_W     = 4
) (
    input wire       clk,
    input wire       rst_n,
    input wire [1:0] mode,   // batch mode from CSR

    input  wire         slot_valid,
    output reg          slot_rd_en,
    output reg  [  5:0] slot_rd_addr,
    input  wire [127:0] slot_rd_data,
    output reg          slot_release,

    output reg [127:0] pk_seed,
    output reg [127:0] sk_seed,
    output reg [255:0] adrs_base,

    output reg  [NUM_LANES-1:0] cmd_valid,
    input  wire [NUM_LANES-1:0] cmd_ready,
    output reg                  cmd_prf,
    output reg  [          5:0] cmd_chain,
    output reg  [          3:0] cmd_start,
    output reg  [          3:0] cmd_steps,
    output reg  [        127:0] cmd_value,

    input  wire [    NUM_LANES-1:0] ep_valid,
    output reg  [    NUM_LANES-1:0] ep_ready,
    input  wire [  NUM_LANES*6-1:0] ep_chain,
    input  wire [NUM_LANES*128-1:0] ep_value,

    output reg              hash_own,
    output reg              h_req_valid,
    input  wire             h_req_ready,
    output reg  [     15:0] h_req_in_len,
    output reg  [      7:0] h_req_out_len,
    output reg  [TAG_W-1:0] h_req_tag,
    output reg              h_in_valid,
    input  wire             h_in_ready,
    output reg  [     63:0] h_in_data,
    input  wire             h_res_valid,
    output reg              h_res_ready,
    input  wire [     63:0] h_res_data,
    input  wire             h_res_last,

    output reg          out_valid,
    input  wire         out_ready,
    output reg  [127:0] out_data,
    output reg          out_last,

    output reg busy,
    output reg wait_slot,
    output reg error
);

    localparam [2:0] C_IDLE = 3'd0;
    localparam [2:0] C_LOAD = 3'd1;  // provided
    localparam [2:0] C_DISP = 3'd2;  // TODO: dispatch + endpoint collection
    localparam [2:0] C_TLEN = 3'd3;  // TODO: T_len (split into more states if you like)
    localparam [2:0] C_OUT = 3'd6;  // provided: 16-byte PK
    localparam [2:0] C_SOUT = 3'd7;  // TODO: SIGN output, 35 entries

    localparam [2:0] S_IDLE = 3'd0;
    localparam [2:0] S_READ = 3'd1;
    localparam [2:0] S_CAPTURE = 3'd2;
    localparam [2:0] S_SEND = 3'd3;
    localparam [2:0] S_ADVANCE = 3'd4;
    localparam [2:0] S_WAITRES = 3'd5;
    localparam [2:0] S_REQ = 3'd6;

    reg [2:0] current_state;
    reg [2:0] next_state;
    reg [2:0] internal_state;
    reg [1:0] mode_q;

    // job context
    reg [127:0] pk_seed_q, adrs_lo_q, adrs_hi_q, msg_q, sk_seed_q;
    reg  [127:0] value_q;
    reg  [127:0] pk_q;

    wire         mode_pkgen = (mode_q == `WOTS_MODE_PKGEN);
    wire         mode_sign = (mode_q == `WOTS_MODE_SIGN);
    wire         mode_pk_from_sig = (mode_q == `WOTS_MODE_PK_FROM_SIG);

    // context load bookkeeping (provided)
    reg  [  2:0] load_count;
    reg          load_valid;
    reg  [  2:0] load_index;
    wire [  2:0] load_last = mode_pk_from_sig ? 3'd3 : 3'd4;  // entry 4 = SK.seed

    reg  [  6:0] dispatch_count;
    reg  [  5:0] ep_count;
    reg          request_sent;
    reg  [255:0] adrs_pk;
    // ---------------- digits (your wots_base_w) -----------------------------
    wire [139:0] digits;
    wots_base_w u_bw (
        .msg(msg_q),
        .digits(digits)
    );
    // digit i = digits[4*i +: 4]   (not used by PKGEN)

    // ---------------- endpoint RAM: 35 x 128 bits ---------------------------
    reg             ep_we;  // TODO: drive from your endpoint arbiter
    reg     [  5:0] ep_waddr;
    reg     [127:0] ep_wdata;
    reg             ep_re;  // TODO: drive from your T_len / SIGN output logic
    reg     [  5:0] ep_raddr;
    wire    [127:0] ep_rdata;  // valid one cycle after ep_re

    integer         index;
    integer cmd_selected_lane, cmd_found;
    integer ep_selected_lane, ep_found;

    sdp_ram #(
        .DATA_W(128),
        .ADDR_W(6)
    ) u_ep_ram (
        .clk  (clk),
        .we   (ep_we),
        .waddr(ep_waddr),
        .wdata(ep_wdata),
        .re   (ep_re),
        .raddr(ep_raddr),
        .rdata(ep_rdata)
    );

    always @(*) begin
        // TODO: endpoint write port (arbiter over ep_valid) and read port
        ep_we    = 1'b0;
        ep_waddr = 6'd0;
        ep_wdata = 128'd0;
        ep_re    = 1'b0;
        ep_raddr = 6'd0;

        case (current_state)
            C_DISP: begin
                if (|(ep_ready & ep_valid)) begin
                    ep_we = 1'b1;
                    ep_waddr = ep_chain[one_hot_encoder(ep_ready)*6+:6];
                    ep_wdata = ep_value[one_hot_encoder(ep_ready)*128+:128];
                end
            end
            C_TLEN: begin
                if (internal_state == S_READ) begin
                    if (dispatch_count >= 6 && dispatch_count < 76) begin
                        ep_re = 1'b1;
                        ep_raddr = ((dispatch_count - 6) >> 1'b1);
                    end
                end
            end
            C_SOUT: begin
                if (internal_state == S_READ) begin
                    if (ep_count < 6'd35) begin
                        ep_re = 1'b1;
                        ep_raddr = ep_count;
                    end
                end
            end
        endcase
    end

    always @(*) begin
        adrs_pk = 256'b0;
        adrs_pk[127:0] = adrs_lo_q;
        adrs_pk[159:128] = {8'h01, 24'h0};
        adrs_pk[191:160] = adrs_hi_q[63:32];
    end

    // ---------------- main FSM ----------------------------------------------
    always @(*) begin
        next_state = current_state;

        if (!rst_n) begin
            next_state = C_IDLE;
        end else begin
            case (current_state)
                C_IDLE: begin
                    if (slot_valid) begin
                        next_state = C_LOAD;
                    end
                end
                C_LOAD: begin
                    if (load_valid && (load_index == load_last)) begin
                        next_state = C_DISP;
                    end
                end
                C_DISP: begin
                    if (|(ep_ready & ep_valid) && (ep_count >= 6'd34)) begin
                        if (dispatch_count == 7'd35) begin
                            if (mode_sign) next_state = C_SOUT;
                            else if (mode_pkgen || mode_pk_from_sig) next_state = C_TLEN;
                        end else begin
                            next_state = C_IDLE;
                        end
                    end
                end
                C_TLEN: begin
                    if (h_res_ready && h_res_valid && h_res_last) next_state = C_OUT;
                end
                C_OUT: begin
                    if (out_valid && out_ready) begin
                        next_state = C_IDLE;
                    end
                end
                C_SOUT: begin
                    if (out_valid && out_ready && ep_count == 6'd34) next_state = C_IDLE;
                end
                default: next_state = C_IDLE;
            endcase
        end
    end

    always @(posedge clk) begin
        if (!rst_n) begin
            current_state  <= C_IDLE;
            internal_state <= S_IDLE;
            mode_q         <= `WOTS_MODE_PK_FROM_SIG;
            pk_seed_q      <= 128'd0;
            adrs_lo_q      <= 128'd0;
            adrs_hi_q      <= 128'd0;
            msg_q          <= 128'd0;
            sk_seed_q      <= 128'd0;
            pk_q           <= 128'd0;
            load_count     <= 3'd0;
            load_valid     <= 1'b0;
            load_index     <= 3'd0;
            slot_rd_en     <= 1'b0;
            slot_rd_addr   <= 6'd0;
            slot_release   <= 1'b0;
            dispatch_count <= 7'd0;
            value_q        <= 128'b0;
            cmd_valid      <= {NUM_LANES{1'b0}};
            cmd_prf        <= 1'b0;
            cmd_chain      <= 6'b0;
            cmd_start      <= 4'b0;
            cmd_steps      <= 4'b0;
            cmd_value      <= 128'b0;
            ep_ready       <= {NUM_LANES{1'b0}};
            ep_count       <= 6'b0;
            request_sent   <= 1'b0;
            hash_own       <= 1'b0;
            h_req_valid    <= 1'b0;
            h_req_in_len   <= `WOTS_TLEN_IN_BYTES;
            h_req_out_len  <= `WOTS_HASH_OUT_BYTES;
            h_req_tag      <= NUM_LANES;
            h_in_valid     <= 1'b0;
            h_in_data      <= 64'b0;
            h_res_ready    <= 1'b0;
            out_valid      <= 1'b0;
            out_data       <= 1'b0;
            out_last       <= 1'b0;
        end else begin
            current_state <= next_state;
            slot_rd_en    <= 1'b0;
            slot_release  <= 1'b0;
            load_valid    <= 1'b0;

            // capture context entries one cycle after their read (provided)
            if (load_valid) begin
                case (load_index)
                    3'd0:    pk_seed_q <= slot_rd_data;
                    3'd1:    adrs_lo_q <= slot_rd_data;
                    3'd2:    adrs_hi_q <= slot_rd_data;
                    3'd3:    msg_q <= slot_rd_data;
                    default: sk_seed_q <= slot_rd_data;
                endcase
            end

            case (current_state)
                C_IDLE: begin
                    if (slot_valid) begin
                        mode_q <= mode;
                        load_count <= 3'd0;
                        request_sent <= 1'b0;
                    end
                end

                // Read entries 0..3 (PK_FROM_SIG) or 0..4 (PKGEN / SIGN)
                // back-to-back; data arrives one cycle later.
                C_LOAD: begin
                    if (load_count <= load_last) begin
                        slot_rd_en   <= 1'b1;
                        slot_rd_addr <= {3'd0, load_count};
                        load_count   <= load_count + 3'd1;
                    end
                    if (slot_rd_en) begin
                        load_valid <= 1'b1;
                        load_index <= slot_rd_addr[2:0];
                    end
                    if (load_valid && (load_index == load_last)) begin
                        // The last context entry is written on this edge;
                        // digits are valid from the next cycle on.
                        // TODO: reset your dispatch / endpoint counters here,
                        //       and release the slot now for PKGEN / SIGN.
                        dispatch_count <= 7'd0;
                        ep_count <= 6'd0;

                        slot_release <= (mode_pkgen || mode_sign);

                        internal_state <= (mode_pk_from_sig) ? S_READ : S_SEND;
                    end
                end

                C_DISP: begin
                    // TODO: dispatch 35 chains (table above), pulse
                    //       slot_release (PK_FROM_SIG: after the last sig[i]
                    //       read), collect endpoints, then after 35:
                    //       SIGN -> C_SOUT, otherwise -> C_TLEN.
                    case (internal_state)
                        S_IDLE: begin
                            hash_own <= 1'b0;
                            slot_rd_en <= 1'b0;
                            cmd_valid <= 1'b0;
                            slot_rd_addr <= 6'b0;
                            value_q <= 128'b0;
                            cmd_prf <= 1'b0;
                            cmd_chain <= 6'b0;
                            cmd_start <= 4'b0;
                            cmd_steps <= 4'b0;
                            cmd_value <= 128'b0;

                            internal_state <= (dispatch_count < 7'd35) ? S_READ : S_IDLE;
                        end
                        S_READ: begin
                            if (dispatch_count < 7'd35) begin
                                if (mode_pk_from_sig) begin
                                    slot_rd_en   <= 1'b1;
                                    slot_rd_addr <= 4 + dispatch_count;
                                end
                            end

                            internal_state <= (dispatch_count < 7'd35) ? S_CAPTURE : S_IDLE;
                        end
                        S_CAPTURE: begin
                            slot_rd_en <= 1'b0;
                            value_q <= slot_rd_data;

                            internal_state <= (slot_rd_en) ? S_CAPTURE : S_SEND;
                        end
                        S_SEND: begin
                            if (dispatch_count < 7'd35) begin
                                cmd_valid <= ((cmd_found)? ({{(NUM_LANES - 1){1'b0}}, 1'b1} << cmd_selected_lane)
                                             : {NUM_LANES{1'b0}}) ;
                                cmd_prf <= !mode_pk_from_sig;
                                cmd_chain <= dispatch_count;
                                cmd_start <= (mode_pk_from_sig)? digits[dispatch_count * 4 +: 4] : 4'd0;
                                cmd_steps <= (mode_pkgen)? 4'd15
                                            : (mode_sign)? digits[dispatch_count * 4 +: 4]
                                            : (mode_pk_from_sig)? (15 - digits[dispatch_count * 4 +: 4])
                                            : 4'd0;
                                cmd_value <= (mode_pk_from_sig)? value_q : digits[dispatch_count * 4 +: 4];
                            end
                            internal_state <= (cmd_found) ? S_ADVANCE : S_SEND;
                        end
                        S_ADVANCE: begin
                            if (|(cmd_valid & cmd_ready)) begin
                                dispatch_count <= dispatch_count + 1;
                                cmd_valid <= 1'b0;

                                if (dispatch_count == 7'd34) begin
                                    slot_release   <= (mode_pk_from_sig);
                                    internal_state <= S_IDLE;
                                end else begin
                                    internal_state <= (mode_pk_from_sig) ? S_READ : S_SEND;
                                end
                            end else begin
                                internal_state <= S_ADVANCE;
                            end
                        end
                    endcase


                    if (ep_count < 6'd35) begin
                        ep_ready <= (ep_found)? ({{(NUM_LANES - 1){1'b0}}, 1'b1} << ep_selected_lane)
                                    : {NUM_LANES{1'b0}};

                        if (|(ep_valid & ep_ready)) begin
                            ep_count <= ep_count + 1;
                        end

                        if (|(ep_ready & ep_valid) && (ep_count == 6'd34)) begin
                            ep_ready <= {NUM_LANES{1'b0}};
                        end
                    end else ep_ready <= {NUM_LANES{1'b0}};

                end
                C_TLEN: begin
                    // TODO: request (608 bytes), 76 input beats, 2 result
                    //       beats into pk_q, then current_state <= C_OUT.

                    case (internal_state)
                        S_IDLE: begin
                            hash_own <= 1'b1;
                            h_req_valid <= 1'b0;
                            h_req_in_len <= `WOTS_TLEN_IN_BYTES;
                            h_req_out_len <= `WOTS_HASH_OUT_BYTES;
                            h_req_tag <= NUM_LANES;
                            h_in_valid <= 1'b0;
                            h_in_data <= 64'd0;
                            h_res_ready <= 1'b0;
                            dispatch_count <= 7'd0;

                            if (request_sent)
                                internal_state <= (dispatch_count < 7'd76) ? S_READ : S_IDLE;
                            else internal_state <= S_REQ;
                        end
                        S_READ: begin
                            internal_state <= S_CAPTURE;
                        end
                        S_CAPTURE: begin
                            if (dispatch_count < 7'd2) value_q <= pk_seed_q[dispatch_count*64+:64];
                            else if (dispatch_count < 7'd6)
                                value_q <= adrs_pk[(dispatch_count-2)*64+:64];
                            else
                                value_q <= (dispatch_count % 2 == 0)? ep_rdata[63:0] : ep_rdata[127:64];
                            internal_state <= S_SEND;
                        end
                        S_SEND: begin
                            h_in_valid <= 1'b1;
                            h_in_data <= value_q;
                            internal_state <= S_ADVANCE;
                        end
                        S_ADVANCE: begin
                            if (h_in_valid && h_in_ready) begin
                                h_in_valid <= 1'b0;

                                if (dispatch_count < 7'd76) begin
                                    dispatch_count <= dispatch_count + 1;
                                end

                                if (dispatch_count == 7'd75) begin
                                    internal_state <= S_WAITRES;
                                end else internal_state <= S_READ;
                            end else internal_state <= S_ADVANCE;
                        end
                        S_WAITRES: begin
                            h_res_ready <= !(h_res_valid && h_res_ready && h_res_last);
                            if (h_res_valid && h_res_ready) begin
                                if (h_res_last) begin
                                    pk_q[127:64] <= h_res_data;
                                    internal_state <= S_IDLE;
                                    hash_own <= 1'b0;
                                end else begin
                                    pk_q[63:0] <= h_res_data;
                                    internal_state <= S_WAITRES;
                                end
                            end else internal_state <= S_WAITRES;
                        end
                        S_REQ: begin
                            h_req_valid <= !(h_req_valid && h_req_ready);
                            h_req_in_len <= `WOTS_TLEN_IN_BYTES;
                            h_req_out_len <= `WOTS_HASH_OUT_BYTES;
                            h_req_tag <= NUM_LANES;
                            dispatch_count <= 6'd0;

                            internal_state <= (h_req_valid && h_req_ready) ? S_IDLE : S_REQ;
                            request_sent <= (h_req_valid && h_req_ready);
                        end
                    endcase
                end

                C_OUT: begin
                    sk_seed_q <= 128'd0;
                    out_valid <= 1'b1;
                    out_data  <= pk_q;
                    out_last  <= 1'b1;
                    if (out_valid && out_ready) begin
                        out_valid <= 1'b0;
                        out_last  <= 1'b0;
                    end
                end

                C_SOUT: begin
                    // TODO: stream endpoint[0..34] from the RAM, clear sk_seed_q,
                    //       then current_state <= C_IDLE.
                    sk_seed_q <= 128'd0;
                    case (internal_state)
                        S_IDLE: begin
                            out_valid <= 1'b0;
                            out_data <= 128'b0;
                            out_last <= 1'b0;
                            ep_count <= 6'd0;
                            internal_state <= (ep_count < 6'd35) ? S_READ : S_IDLE;
                        end
                        S_READ: begin
                            internal_state <= S_CAPTURE;
                        end
                        S_CAPTURE: begin
                            value_q <= ep_rdata;
                            internal_state <= S_SEND;
                        end
                        S_SEND: begin
                            out_valid <= 1'b1;
                            out_data <= value_q;
                            out_last <= (ep_count == 6'd34);
                            internal_state <= S_ADVANCE;
                        end
                        S_ADVANCE: begin
                            if (out_valid && out_ready) begin
                                out_valid <= 1'b0;
                                if (ep_count < 6'd35) begin
                                    ep_count <= ep_count + 1;
                                end

                                if (ep_count == 6'd34) begin
                                    internal_state <= S_IDLE;
                                end else internal_state <= S_READ;
                            end
                        end
                    endcase
                end
                default: current_state <= C_IDLE;
            endcase
        end
    end

    always @(*) begin
        pk_seed           = pk_seed_q;
        sk_seed           = sk_seed_q;
        adrs_base         = {adrs_hi_q, adrs_lo_q};
        busy              = 1'b1;
        wait_slot         = 1'b0;
        error             = 1'b0;
        cmd_selected_lane = 0;
        cmd_found         = 0;
        ep_selected_lane  = 0;
        ep_found          = 0;

        case (current_state)
            C_IDLE: begin
                busy = 1'b0;
                wait_slot = !slot_valid;
            end
            C_LOAD: begin
            end
            C_DISP: begin
                //cmd_control
                cmd_selected_lane = 0;
                cmd_found = 0;

                for (index = 0; index < NUM_LANES; index = index + 1) begin
                    if (!cmd_found && cmd_ready[index]) begin
                        cmd_selected_lane = index;
                        cmd_found = 1;
                    end
                end

                //endpoint control
                ep_selected_lane = 0;
                ep_found = 0;

                for (index = 0; index < NUM_LANES; index = index + 1) begin
                    if (!ep_found && ep_valid[index]) begin
                        ep_selected_lane = index;
                        ep_found = 1;
                    end
                end

                if (|(ep_ready & ep_valid) && (ep_count >= 6'd34) && (dispatch_count != 6'd35))
                    error = 1'b1;
            end
            C_TLEN: begin
            end
            C_OUT: begin
            end
            C_SOUT: begin
            end
        endcase
    end

    function [$clog2(NUM_LANES - 1) : 0] one_hot_encoder;
        input [NUM_LANES - 1 : 0] value;
        integer bit_index;
        begin
            one_hot_encoder = {NUM_LANES{1'b0}};
            for (bit_index = 0; bit_index < NUM_LANES; bit_index = bit_index + 1) begin
                one_hot_encoder = one_hot_encoder | ((value[bit_index]) ? bit_index : 0);
            end
        end
    endfunction
endmodule
