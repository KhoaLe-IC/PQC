`timescale 1ns / 1ps
`ifdef TB_FIRMWARE_REGRESSION
`include "firmware_vec_cfg.vh"
`else
`include "vec_cfg.vh"
`endif
`include "wots_defs.vh"
// Full accelerator test through the Avalon wrapper (Cyclone II / Qsys flow).
// Models an Avalon-MM master with readLatency 1 and SGDMA-like Avalon-ST
// endpoints that put the first memory byte in bits [31:24] (BYTE_SWAP = 1).
// Runs PKGEN, SIGN and PK_FROM_SIG batches; checks every output word,
// startofpacket/endofpacket and the interrupt, then prints batch throughput.
//   +define+TB_NUM_LANES=n   number of chain lanes (default 1)
//   +define+TB_NO_STALL      disable injected Avalon-ST stalls
module tb_wots_accel_avalon;

`ifdef TB_NUM_LANES
    localparam NUM_LANES = `TB_NUM_LANES;
`else
    localparam NUM_LANES = 1;
`endif
`ifdef TB_FIRMWARE_REGRESSION
    localparam FIRMWARE_REGRESSION = 1;
    localparam NJOBS = `FW_NJOBS;
`else
    localparam FIRMWARE_REGRESSION = 0;
    localparam NJOBS = `SYS_NJOBS;
`endif
    localparam CLK_PERIOD_NS = 20;  // DE2 oscillator
    localparam real CLK_HZ = 1.0e9 / CLK_PERIOD_NS;

    reg clk = 1'b0;
    reg reset_n = 1'b0;
    always #(CLK_PERIOD_NS / 2) clk = ~clk;

    reg  [31:0] in_mem  [0:156*NJOBS-1];
    reg  [31:0] exp_mem [0:140*NJOBS-1];
    integer     in_words, out_words;

    reg  [5:0]  address;
    reg         read, write;
    reg  [31:0] writedata;
    wire [31:0] readdata;
    reg  [31:0] si_data;
    reg         si_valid, si_sop, si_eop;
    wire        si_ready;
    wire [31:0] so_data;
    wire        so_valid, so_sop, so_eop;
    reg         so_ready;
    wire        irq;

    wots_accel_avalon #(.NUM_LANES(NUM_LANES), .BYTE_SWAP(1)) dut (
        .clk(clk), .reset_n(reset_n),
        .avs_s0_address(address), .avs_s0_read(read), .avs_s0_write(write),
        .avs_s0_writedata(writedata), .avs_s0_readdata(readdata),
        .asi_in_data(si_data), .asi_in_valid(si_valid), .asi_in_ready(si_ready),
        .asi_in_startofpacket(si_sop), .asi_in_endofpacket(si_eop),
        .aso_out_data(so_data), .aso_out_valid(so_valid), .aso_out_ready(so_ready),
        .aso_out_startofpacket(so_sop), .aso_out_endofpacket(so_eop),
        .ins_irq_irq(irq)
    );

    function [31:0] bswap32;
        input [31:0] v;
        begin
            bswap32 = {v[7:0], v[15:8], v[23:16], v[31:24]};
        end
    endfunction

    integer seed = 5;
    integer errors = 0;

    `include "wots_wrapper_vectors.vh"

    task av_write(input [7:0] byte_addr, input [31:0] d);
    begin
        @(posedge clk);
        address <= byte_addr[7:2]; writedata <= d; write <= 1'b1;
        @(posedge clk);
        write <= 1'b0;
    end
    endtask

    task av_read(input [7:0] byte_addr, output [31:0] d);
    begin
        @(posedge clk);
        address <= byte_addr[7:2]; read <= 1'b1;
        @(posedge clk);
        read <= 1'b0;
        @(posedge clk);          // readLatency = 1: data valid one cycle after read
        d = readdata;
    end
    endtask

    integer wi;
    reg src_go = 1'b0;
    always @(posedge src_go) begin
        wi = 0;
        while (wi < in_words) begin
`ifndef TB_NO_STALL
            if (($random(seed) & 7) == 0) begin
                si_valid <= 1'b0;
                @(posedge clk);
            end else
`endif
            begin
                si_valid <= 1'b1;
                si_data  <= bswap32(in_mem[input_base + wi]);
                si_sop   <= (wi == 0);
                si_eop   <= (wi == in_words - 1);
                @(posedge clk);
                while (!si_ready) @(posedge clk);
                wi = wi + 1;
            end
        end
        si_valid <= 1'b0;
    end

    integer oi = 0;
    always @(posedge clk) begin
`ifdef TB_NO_STALL
        so_ready <= 1'b1;
`else
        so_ready <= (($random(seed) & 3) != 0);
`endif
        if (reset_n && so_valid && so_ready) begin
            if (oi >= out_words || bswap32(so_data) !== exp_mem[output_base + oi]) begin
                errors = errors + 1;
                $display("FAIL %0s case %0d word %0d: got %h exp %h",
                         mode_name(active_mode), first_job + oi / output_words_per_job + 1,
                         oi % output_words_per_job, bswap32(so_data), exp_mem[output_base + oi]);
            end
            if (so_sop !== (oi == 0) || so_eop !== (oi == out_words - 1)) begin
                errors = errors + 1;
                $display("FAIL %0s case %0d SOP/EOP at word %0d (SOP=%b EOP=%b)",
                         mode_name(active_mode), first_job + 1, oi, so_sop, so_eop);
            end
            oi = oi + 1;
        end
    end

    reg [31:0] v;
    reg [31:0] batch_cycles [0:2];

    task run_batch(input [1:0] mode, input integer start_job, input integer jobs);
    begin
        active_mode = mode;
        first_job = start_job;
        input_base = start_job * input_words_per_job;
        output_base = start_job * output_words_per_job;
        in_words = jobs * input_words_per_job;
        out_words = jobs * output_words_per_job;
        oi = 0;
        av_write(`WOTS_CSR_MODE, mode);
        av_write(`WOTS_CSR_JOB_COUNT, jobs);
        av_write(`WOTS_CSR_IRQ_EN, 32'd3);
        av_write(`WOTS_CSR_CTRL, 32'd1);
        src_go = 1'b1;
        wait (irq);
        src_go = 1'b0;
        av_read(`WOTS_CSR_STATUS, v);
        if (v[1] !== 1'b1 || v[2] !== 1'b0 || v[31:16] !== jobs[15:0] || oi != out_words) begin
            errors = errors + 1;
            $display("FAIL %0s case %0d STATUS %h, %0d/%0d words",
                     mode_name(mode), start_job + 1, v, oi, out_words);
        end
        if (!FIRMWARE_REGRESSION) begin
            av_read(`WOTS_CSR_CYC_TOTAL, v);
            if ((v > 0) !== 1'b1) begin
                errors = errors + 1;
                $display("FAIL %0s invalid CYC_TOTAL = %h", mode_name(mode), v);
            end
            batch_cycles[mode] = v;
        end
        av_write(`WOTS_CSR_STATUS, 32'h2);
    end
    endtask

    task print_throughput(input [1:0] mode);
        $display("THROUGHPUT %0s: %0.2f job/s (lanes=%0d, jobs=%0d, cycles=%0d, clock=%0.2f MHz)",
                 mode_name(mode), NJOBS * CLK_HZ / batch_cycles[mode],
                 NUM_LANES, NJOBS, batch_cycles[mode], CLK_HZ / 1.0e6);
    endtask

    initial begin
        if (!$value$plusargs("WOTS_VECTOR_DIR=%s", vector_dir))
            vector_dir = FIRMWARE_REGRESSION ? "build/firmware_vectors" : "vectors";
        si_valid = 0; si_sop = 0; si_eop = 0; si_data = 0;
        in_words = 0; out_words = 0;
        address = 0; read = 0; write = 0; writedata = 0; so_ready = 0;
        repeat (8) @(posedge clk);
        reset_n <= 1'b1;
        repeat (4) @(posedge clk);
        av_read(`WOTS_CSR_ID, v);
        if (v !== `WOTS_ID_VALUE) begin
            errors = errors + 1;
            $display("FAIL ID register %h", v);
        end
        run_mode(`WOTS_MODE_PKGEN);
        run_mode(`WOTS_MODE_SIGN);
        run_mode(`WOTS_MODE_PK_FROM_SIG);
        if (errors == 0) begin
            if (!FIRMWARE_REGRESSION) begin
                print_throughput(`WOTS_MODE_PKGEN);
                print_throughput(`WOTS_MODE_SIGN);
                print_throughput(`WOTS_MODE_PK_FROM_SIG);
            end
            $display("PASS tb_wots_accel_avalon: 3 modes x %0d jobs, %0d lanes", NJOBS, NUM_LANES);
        end else begin
            $fatal(1, "FAIL tb_wots_accel_avalon: %0d errors", errors);
        end
        $finish;
    end

    initial begin
        #(FIRMWARE_REGRESSION ? 3 * NJOBS * 4000000 : 150000000);
        $fatal(1, "FAIL tb_wots_accel_avalon: timeout in %0s case %0d, %0d/%0d words out",
               mode_name(active_mode), first_job + 1, oi, out_words);
    end

endmodule
