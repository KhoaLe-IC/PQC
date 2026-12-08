`timescale 1ns / 1ps
`include "wots_defs.vh"
// Avalon bus-functional model, not a Nios II/SGDMA/SRAM simulation.
// Array words have the exact CPU memory ordering used by the C demos.
module wots_de2_demo_case #(
    parameter MODE = 0, IN_WORDS = 20, OUT_WORDS = 4,
    parameter NUM_LANES = 1
) ();
    reg clk = 0;
    always #10 clk = ~clk;
    reg reset_n = 0;
    reg [31:0] in_mem [0:IN_WORDS-1];
    reg [31:0] exp_mem [0:OUT_WORDS-1];
    reg [5:0] avs_s0_address = 0;
    reg avs_s0_read = 0, avs_s0_write = 0;
    reg [31:0] avs_s0_writedata = 0;
    wire [31:0] avs_s0_readdata;
    reg [31:0] asi_in_data = 0;
    reg asi_in_valid = 0, asi_in_startofpacket = 0, asi_in_endofpacket = 0;
    wire asi_in_ready;
    wire [31:0] aso_out_data;
    wire aso_out_valid, aso_out_startofpacket, aso_out_endofpacket, ins_irq_irq;
    reg aso_out_ready = 0;
    integer received = 0, cycles = 0, sent = 0;
    reg [31:0] status, value;
    reg held = 0;
    reg [33:0] held_payload;

    wots_accel_avalon #(.NUM_LANES(NUM_LANES), .BYTE_SWAP(1)) dut (
        .clk(clk), .reset_n(reset_n),
        .avs_s0_address(avs_s0_address), .avs_s0_read(avs_s0_read), .avs_s0_write(avs_s0_write),
        .avs_s0_writedata(avs_s0_writedata), .avs_s0_readdata(avs_s0_readdata),
        .asi_in_data(asi_in_data), .asi_in_valid(asi_in_valid), .asi_in_ready(asi_in_ready),
        .asi_in_startofpacket(asi_in_startofpacket), .asi_in_endofpacket(asi_in_endofpacket),
        .aso_out_data(aso_out_data), .aso_out_valid(aso_out_valid), .aso_out_ready(aso_out_ready),
        .aso_out_startofpacket(aso_out_startofpacket), .aso_out_endofpacket(aso_out_endofpacket),
        .ins_irq_irq(ins_irq_irq)
    );
    function [31:0] swap;
        input [31:0] v;
        begin swap = {v[7:0], v[15:8], v[23:16], v[31:24]}; end
    endfunction
    task csr_write;
        input [7:0] a;
        input [31:0] d;
        begin
            @(negedge clk); avs_s0_address = a[7:2]; avs_s0_writedata = d; avs_s0_write = 1;
            @(negedge clk); avs_s0_write = 0;
        end
    endtask
    task csr_read;
        input [7:0] a;
        output [31:0] d;
        begin
            @(negedge clk); avs_s0_address = a[7:2]; avs_s0_read = 1;
            @(negedge clk); d = avs_s0_readdata; avs_s0_read = 0;
        end
    endtask

    // Deterministic stalls exercise valid/ready and packet retention.
    always @(negedge clk)
        if (reset_n) aso_out_ready = ((cycles % 7) >= 2);
    always @(posedge clk) begin
        if (reset_n) begin
            cycles = cycles + 1;
            if (held && (!aso_out_valid || {aso_out_data,aso_out_startofpacket,aso_out_endofpacket} !== held_payload))
                $fatal(1, "Output changed while stalled");
            held = aso_out_valid && !aso_out_ready;
            held_payload = {aso_out_data,aso_out_startofpacket,aso_out_endofpacket};
            if (aso_out_valid && aso_out_ready) begin
                if (received >= OUT_WORDS) $fatal(1, "Extra output beat");
                if (swap(aso_out_data) !== exp_mem[received])
                    $fatal(1, "mode=%0d word=%0d got=%h expected=%h", MODE,
                           received, swap(aso_out_data), exp_mem[received]);
                if (aso_out_startofpacket !== (received == 0) || aso_out_endofpacket !== (received == OUT_WORDS-1))
                    $fatal(1, "Incorrect output SOP/EOP at word %0d", received);
                received = received + 1;
            end
        end
    end

    initial begin
        repeat (8) @(negedge clk);
        reset_n = 1;
        csr_read(`WOTS_CSR_ID, value);
        if (value !== `WOTS_ID_VALUE) $fatal(1, "Wrong ID: %h", value);
        csr_write(`WOTS_CSR_STATUS, 6);
        csr_write(`WOTS_CSR_MODE, MODE);
        csr_write(`WOTS_CSR_JOB_COUNT, 1);
        // Also test IRQ generation; the C demos use polling only.
        csr_write(`WOTS_CSR_IRQ_EN, 3);
        csr_write(`WOTS_CSR_CTRL, 1);
        for (sent = 0; sent < IN_WORDS; sent = sent + 1) begin
            @(negedge clk);
            asi_in_valid = 1; asi_in_data = swap(in_mem[sent]);
            asi_in_startofpacket = (sent == 0); asi_in_endofpacket = (sent == IN_WORDS-1);
            @(posedge clk);
            while (!asi_in_ready) @(posedge clk);
            @(negedge clk); asi_in_valid = 0; asi_in_startofpacket = 0; asi_in_endofpacket = 0;
        end
        // Poll the same DONE/ERROR bits as the C applications.
        status = 0;
        while (!status[1]) begin
            csr_read(`WOTS_CSR_STATUS, status);
            if (status[2]) $fatal(1, "WOTS ERROR: STATUS=%h", status);
        end
        if (status[0] || received != OUT_WORDS || !ins_irq_irq)
            $fatal(1, "Completion mismatch: status=%h words=%0d ins_irq_irq=%b", status, received, ins_irq_irq);
        csr_read(`WOTS_CSR_JOBS_DONE, value);
        if (value !== 1) $fatal(1, "JOBS_DONE=%h", value);
        csr_read(`WOTS_CSR_ERROR_CODE, value);
        if (value !== 0) $fatal(1, "ERROR_CODE=%h", value);
        csr_read(`WOTS_CSR_CYC_TOTAL, value);
        $display("mode=%0d cycles=%0d input=%0d bytes output=%0d bytes", MODE, value, IN_WORDS*4, OUT_WORDS*4);
        csr_write(`WOTS_CSR_STATUS, 2);
        csr_read(`WOTS_CSR_STATUS, status);
        if (ins_irq_irq || status[1]) $fatal(1, "DONE/IRQ failed to clear");
        repeat (12) @(negedge clk);
        $display("PASS DE2 Avalon demo mode=%0d, one job, lanes=%0d", MODE, NUM_LANES);
        $finish;
    end
    // Simulation-time watchdog: 200k clocks, well above one-lane PKGEN.
    // This is not a host wall-clock execution timeout.
    initial begin
        repeat (200000) @(posedge clk);
        $fatal(1, "Watchdog: mode=%0d sent=%0d received=%0d", MODE, sent, received);
    end
endmodule
