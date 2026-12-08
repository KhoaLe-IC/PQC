`timescale 1ns / 1ps
`include "wots_defs.vh"
// Controller unit test: synchronous slot RAM, delayed mock chain lanes and
// mock SHAKE responder. Does NOT test actual WOTS/Keccak computation.
// Run from sim/: make controller LANES=2
module tb_wots_controller;
`ifdef TB_NUM_LANES
    localparam LANES = `TB_NUM_LANES;
`else
    localparam LANES = 2;
`endif
    reg clk = 0;
    always #5 clk = ~clk;
    reg rst_n = 0, active = 0, slot_valid = 0;
    reg [1:0] mode = 0;
    wire slot_rd_en, slot_release;
    wire [5:0] slot_rd_addr;
    reg [127:0] slot_rd_data = 0;
    reg [127:0] slots[0:233], endpoints[0:209], public_keys[0:5];
    reg [7:0] digits[0:209];
    reg [63:0] stream[0:455];
    wire [127:0] pk_seed, sk_seed;
    wire [255:0] adrs_base;
    wire [LANES-1:0] cmd_valid, ep_ready;
    reg [LANES-1:0] cmd_ready = 0, ep_valid = 0;
    wire cmd_prf;
    wire [5:0] cmd_chain;
    wire [3:0] cmd_start, cmd_steps;
    wire [127:0] cmd_value;
    reg [LANES*6-1:0] ep_chain = 0;
    reg [LANES*128-1:0] ep_value = 0;
    wire hash_own, h_req_valid, h_in_valid, h_res_ready;
    wire [15:0] h_req_in_len;
    wire [7:0] h_req_out_len;
    wire [3:0] h_req_tag;
    wire [63:0] h_in_data;
    reg h_req_ready = 0, h_in_ready = 0, h_res_valid = 0, h_res_last = 0;
    reg [63:0] h_res_data = 0;
    wire out_valid, out_last, busy, wait_slot, error;
    wire [127:0] out_data;
    reg out_ready = 0;
    integer job, cycle, errors = 0, commands, collected, requests, beats, responses, outputs, releases;
    integer lane, timer[0:LANES-1], chain[0:LANES-1], expected_outputs;
    reg [34:0] seen;
    reg pending_request = 0, pending_input = 0, pending_output = 0, pending_command = 0;
    reg [27:0] held_request;
    reg [63:0] held_input;
    reg [128:0] held_output;
    reg [LANES+142:0] held_command;

    wots_controller #(.NUM_LANES(LANES)) dut (
        .clk(clk), .rst_n(rst_n), .mode(mode),
        .slot_valid(slot_valid), .slot_rd_en(slot_rd_en),
        .slot_rd_addr(slot_rd_addr), .slot_rd_data(slot_rd_data), .slot_release(slot_release),
        .pk_seed(pk_seed), .sk_seed(sk_seed), .adrs_base(adrs_base),
        .cmd_valid(cmd_valid), .cmd_ready(cmd_ready), .cmd_prf(cmd_prf),
        .cmd_chain(cmd_chain), .cmd_start(cmd_start), .cmd_steps(cmd_steps), .cmd_value(cmd_value),
        .ep_valid(ep_valid), .ep_ready(ep_ready), .ep_chain(ep_chain), .ep_value(ep_value),
        .hash_own(hash_own), .h_req_valid(h_req_valid), .h_req_ready(h_req_ready),
        .h_req_in_len(h_req_in_len), .h_req_out_len(h_req_out_len), .h_req_tag(h_req_tag),
        .h_in_valid(h_in_valid), .h_in_ready(h_in_ready), .h_in_data(h_in_data),
        .h_res_valid(h_res_valid), .h_res_ready(h_res_ready),
        .h_res_data(h_res_data), .h_res_last(h_res_last),
        .out_valid(out_valid), .out_ready(out_ready), .out_data(out_data), .out_last(out_last),
        .busy(busy), .wait_slot(wait_slot), .error(error)
    );

    task fail;
        input [511:0] reason;
        begin
            errors = errors + 1;
            $display("FAIL job=%0d cycle=%0d: %0s", job, cycle, reason);
            if (errors >= 20) $fatal(1, "Too many failures");
        end
    endtask

    // Drive test inputs away from the DUT sampling edge. Deterministic stalls
    // make failures reproducible; lanes retain endpoints until acknowledged.
    always @(negedge clk) begin
        if (active) begin
            h_req_ready = (requests == 0) && (cycle % 7 < 3);
            h_in_ready = (requests == 1) && (beats < 76) && (cycle % 11 < 6);
            out_ready = (cycle % 13 < 5);
            if (!h_res_valid && beats == 76 && responses < 2 && cycle % 5 == 0) begin
                h_res_valid = 1;
                h_res_last = (responses == 1);
                h_res_data = public_keys[job][responses*64 +: 64];
            end
        end
    end

    always @(posedge clk) begin
        if (rst_n && active) begin
            cycle = cycle + 1;
            if (slot_rd_en) begin
                if (!slot_valid || slot_rd_addr >= 39) fail("Read from unavailable/out-of-range job slot");
                slot_rd_data <= slots[job*39 + slot_rd_addr];
            end
            if (slot_release) begin
                releases = releases + 1;
                if (!slot_valid) fail("Repeated slot release");
                slot_valid <= 0;
            end
            if (error !== 0) fail("Controller asserted error or unknown");
            if (pending_request && (!h_req_valid || {h_req_in_len,h_req_out_len,h_req_tag} !== held_request)) fail("Request changed while stalled");
            if (pending_input && (!h_in_valid || h_in_data !== held_input)) fail("Hash input changed while stalled");
            if (pending_output && (!out_valid || {out_last,out_data} !== held_output)) fail("Output changed while stalled");
            if (pending_command && {cmd_valid,cmd_prf,cmd_chain,cmd_start,cmd_steps,cmd_value} !== held_command) fail("Command changed while stalled");
            pending_request = h_req_valid && !h_req_ready;
            held_request = {h_req_in_len,h_req_out_len,h_req_tag};
            pending_input = h_in_valid && !h_in_ready;
            held_input = h_in_data;
            pending_output = out_valid && !out_ready;
            held_output = {out_last,out_data};
            pending_command = (|cmd_valid) && !(|(cmd_valid & cmd_ready));
            held_command = {cmd_valid,cmd_prf,cmd_chain,cmd_start,cmd_steps,cmd_value};

            for (lane = 0; lane < LANES; lane = lane + 1) begin
                if (cmd_valid[lane] && cmd_ready[lane]) begin
                    if (cmd_chain >= 35) fail("Chain index outside 0..34");
                    else begin
                        if (seen[cmd_chain]) fail("Duplicate chain command");
                        seen[cmd_chain] = 1;
                        if (cmd_prf !== (mode != 2)) fail("Wrong PRF selection");
                        if (cmd_start !== (mode == 2 ? digits[job*35+cmd_chain][3:0] : 4'd0)) fail("Wrong chain start");
                        if (cmd_steps !== (mode == 0 ? 4'd15 : mode == 1 ? digits[job*35+cmd_chain][3:0] : 4'd15-digits[job*35+cmd_chain][3:0])) fail("Wrong chain steps");
                        if (mode == 2 && cmd_value !== slots[job*39+4+cmd_chain]) fail("Signature paired with wrong chain");
                        if (pk_seed !== slots[job*39] || adrs_base !== {slots[job*39+2],slots[job*39+1]}) fail("Wrong lane job context");
                        if (mode != 2 && sk_seed !== slots[job*39+4]) fail("Wrong secret seed");
                    end
                    commands = commands + 1;
                    cmd_ready[lane] <= 0;
                    timer[lane] = 10 + (cmd_chain*7 + lane*13) % 53;
                    chain[lane] = cmd_chain;
                end else if (ep_valid[lane] && ep_ready[lane]) begin
                    collected = collected + 1;
                    ep_valid[lane] <= 0;
                    // Re-advertise readiness only after response consumption.
                    cmd_ready[lane] <= 1;
                end else if (timer[lane] > 0) begin
                    timer[lane] = timer[lane] - 1;
                    if (timer[lane] == 0) begin
                        ep_valid[lane] <= 1;
                        ep_chain[lane*6 +: 6] <= chain[lane];
                        ep_value[lane*128 +: 128] <= endpoints[job*35+chain[lane]];
                    end
                end
            end
            if (h_req_valid && h_req_ready) begin
                requests = requests + 1;
                if (mode == 1 || requests != 1 || h_req_in_len !== 608 || h_req_out_len !== 16 || h_req_tag !== LANES) fail("Wrong compression request");
                if (collected != 35 || hash_own !== 1) fail("Compression began before endpoints/ownership ready");
            end
            if (h_in_valid && h_in_ready) begin
                if (beats >= 76) fail("Extra compression input beat");
                else if (h_in_data !== stream[job*76+beats]) fail("Compression input bytes differ");
                if (hash_own !== 1) fail("Ownership lost during compression");
                beats = beats + 1;
            end
            if (h_res_valid && h_res_ready) begin
                if (hash_own !== 1) fail("Ownership lost before response consumption");
                responses = responses + 1;
                h_res_valid <= 0;
                h_res_last <= 0;
            end
            if (out_valid && out_ready) begin
                if (outputs >= expected_outputs) fail("Extra output entry");
                else if (out_data !== (mode == 1 ? endpoints[job*35+outputs] : public_keys[job])) fail("Wrong output data/order");
                if (out_last !== (outputs == expected_outputs-1)) fail("Wrong output last marker");
                outputs = outputs + 1;
            end
        end
    end

    initial begin
        $readmemh("vectors/controller_slots.memh", slots);
        $readmemh("vectors/controller_digits.memh", digits);
        $readmemh("vectors/controller_endpoints.memh", endpoints);
        $readmemh("vectors/controller_stream.memh", stream);
        $readmemh("vectors/controller_pk.memh", public_keys);
        repeat (3) @(negedge clk);
        #1 rst_n = 1;
        for (job = 0; job < 6; job = job + 1) begin
            @(negedge clk); #1;
            mode = job % 3;
            commands=0; collected=0; requests=0; beats=0; responses=0; outputs=0; releases=0; cycle=0; seen=0;
            expected_outputs = (mode == 1) ? 35 : 1;
            pending_request=0; pending_input=0; pending_output=0; pending_command=0;
            h_res_valid=0; h_res_last=0; cmd_ready={LANES{1'b1}}; ep_valid=0;
            for (lane=0; lane<LANES; lane=lane+1) begin timer[lane]=0; chain[lane]=0; end
            slot_valid=1; active=1;
            while (cycle < 10000 && outputs < expected_outputs) begin @(negedge clk); #1; end
            if (outputs != expected_outputs) fail("Timeout waiting for complete output");
            // Watch for extra transfers after completion, without resetting DUT.
            repeat (6) begin @(negedge clk); #1; end
            if (commands != 35 || collected != 35 || seen !== {35{1'b1}}) fail("Missing/extra chain work");
            if (releases != 1 || slot_valid !== 0) fail("Slot ownership not released exactly once");
            if (mode != 1 && (requests != 1 || beats != 76 || responses != 2)) fail("Incomplete compression transaction");
            if (mode == 1 && (requests != 0 || beats != 0)) fail("Sign unexpectedly requested compression");
            if (busy !== 0 || out_valid !== 0 || hash_own !== 0 || sk_seed !== 0) fail("Completion cleanup failed");
            active=0;
            $display("Checked job %0d mode=%0d commands=%0d endpoints=%0d output_entries=%0d cycles=%0d",job,mode,commands,collected,outputs,cycle);
        end
        if (errors) $fatal(1,"Controller test failed: %0d errors",errors);
        $display("PASS tb_wots_controller: six jobs, all modes, no resets between jobs");
        $finish;
    end
    initial begin
        #2000000;
        $fatal(1,"Global test timeout");
    end
endmodule
