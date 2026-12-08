`timescale 1ns / 1ps
`ifdef TB_FIRMWARE_REGRESSION
`include "firmware_vec_cfg.vh"
`else
`include "vec_cfg.vh"
`endif
`include "wots_defs.vh"
// Full accelerator test through the AXI wrapper, standing in for the PS and
// the AXI DMA: AXI4-Lite CSR writes/reads, an MM2S-like source with random
// gaps, and an S2MM-like sink with random TREADY. Runs three batches of
// SYS_NJOBS jobs back to back (PKGEN, SIGN, PK_FROM_SIG) and checks every
// output word, TLAST placement, STATUS and IRQ, then prints batch throughput.
//   +define+TB_NUM_LANES=n   number of chain lanes (default 2)
//   +define+TB_NO_STALL      disable random stream stalls (for clean timing)
module tb_wots_accel_axi;

`ifdef TB_NUM_LANES
    localparam NUM_LANES = `TB_NUM_LANES;
`else
    localparam NUM_LANES = 2;
`endif
`ifdef TB_FIRMWARE_REGRESSION
    localparam FIRMWARE_REGRESSION = 1;
    localparam NJOBS = `FW_NJOBS;
`else
    localparam FIRMWARE_REGRESSION = 0;
    localparam NJOBS = `SYS_NJOBS;
`endif
    localparam CLK_PERIOD_NS = 10;
    localparam real CLK_HZ = 1.0e9 / CLK_PERIOD_NS;

    reg aclk = 1'b0;
    reg aresetn = 1'b0;
    always #(CLK_PERIOD_NS / 2.0) aclk = ~aclk;

    reg  [31:0] in_mem  [0:156*NJOBS-1];
    reg  [31:0] exp_mem [0:140*NJOBS-1];
    integer     in_words, out_words;     // per batch

    reg  [7:0]  awaddr, araddr;
    reg         awvalid, wvalid, bready, arvalid, rready;
    reg  [31:0] wdata;
    wire        awready, wready, bvalid, arready, rvalid;
    wire [1:0]  bresp, rresp;
    wire [31:0] rdata;

    reg  [31:0] s_tdata;
    reg         s_tvalid, s_tlast;
    wire        s_tready;
    wire [31:0] m_tdata;
    wire [3:0]  m_tkeep;
    wire        m_tvalid, m_tlast;
    reg         m_tready;
    wire        irq;

    wots_accel_axi #(.NUM_LANES(NUM_LANES)) dut (
        .aclk(aclk), .aresetn(aresetn),
        .s_axi_awaddr(awaddr), .s_axi_awprot(3'd0), .s_axi_awvalid(awvalid), .s_axi_awready(awready),
        .s_axi_wdata(wdata), .s_axi_wstrb(4'hF), .s_axi_wvalid(wvalid), .s_axi_wready(wready),
        .s_axi_bresp(bresp), .s_axi_bvalid(bvalid), .s_axi_bready(bready),
        .s_axi_araddr(araddr), .s_axi_arprot(3'd0), .s_axi_arvalid(arvalid), .s_axi_arready(arready),
        .s_axi_rdata(rdata), .s_axi_rresp(rresp), .s_axi_rvalid(rvalid), .s_axi_rready(rready),
        .s_axis_tdata(s_tdata), .s_axis_tkeep(4'hF), .s_axis_tvalid(s_tvalid),
        .s_axis_tready(s_tready), .s_axis_tlast(s_tlast),
        .m_axis_tdata(m_tdata), .m_axis_tkeep(m_tkeep), .m_axis_tvalid(m_tvalid),
        .m_axis_tready(m_tready), .m_axis_tlast(m_tlast),
        .irq(irq)
    );

    integer seed = 11;
    integer errors = 0;

    `include "wots_wrapper_vectors.vh"

    task axil_write(input [7:0] a, input [31:0] d);
    begin
        @(posedge aclk);
        awaddr <= a; wdata <= d; awvalid <= 1'b1; wvalid <= 1'b1; bready <= 1'b1;
        @(posedge aclk);
        while (!(awready && wready)) @(posedge aclk);
        awvalid <= 1'b0; wvalid <= 1'b0;
        while (!bvalid) @(posedge aclk);
        @(posedge aclk);
        bready <= 1'b0;
    end
    endtask

    task axil_read(input [7:0] a, output [31:0] d);
    begin
        @(posedge aclk);
        araddr <= a; arvalid <= 1'b1; rready <= 1'b1;
        @(posedge aclk);
        while (!arready) @(posedge aclk);
        arvalid <= 1'b0;
        while (!rvalid) @(posedge aclk);
        d = rdata;
        @(posedge aclk);
        rready <= 1'b0;
    end
    endtask

    // ---------------- MM2S stand-in: one packet per batch ------------------
    integer wi;
    reg     src_go = 1'b0;
    always @(posedge src_go) begin
        wi = 0;
        while (wi < in_words) begin
`ifndef TB_NO_STALL
            if (($random(seed) & 7) == 0) begin
                s_tvalid <= 1'b0;
                @(posedge aclk);
            end else
`endif
            begin
                s_tvalid <= 1'b1;
                s_tdata  <= in_mem[input_base + wi];
                s_tlast  <= (wi == in_words - 1);
                @(posedge aclk);
                while (!s_tready) @(posedge aclk);
                wi = wi + 1;
            end
        end
        s_tvalid <= 1'b0;
        s_tlast  <= 1'b0;
    end

    // ---------------- S2MM stand-in: check words ----------------------------
    integer oi = 0;
    always @(posedge aclk) begin
`ifndef TB_NO_STALL
        m_tready <= (($random(seed) & 3) != 0);
`else
        m_tready <= 1'b1;
`endif
        if (aresetn && m_tvalid && m_tready) begin
            if (oi >= out_words || m_tdata !== exp_mem[output_base + oi]) begin
                errors = errors + 1;
                $display("FAIL %0s case %0d word %0d: got %h exp %h",
                         mode_name(active_mode), first_job + oi / output_words_per_job + 1,
                         oi % output_words_per_job, m_tdata, exp_mem[output_base + oi]);
            end
            if (m_tkeep !== 4'hf || m_tlast !== (oi == out_words - 1)) begin
                errors = errors + 1;
                $display("FAIL %0s case %0d TKEEP/TLAST at word %0d",
                         mode_name(active_mode), first_job + 1, oi);
            end
            oi = oi + 1;
        end
    end

    reg [31:0] v;
    reg [31:0] c_total, c_engine, c_hash, c_svc, c_wait, c_rx, c_tx;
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
        axil_write(`WOTS_CSR_MODE, mode);
        axil_write(`WOTS_CSR_JOB_COUNT, jobs);
        axil_write(`WOTS_CSR_IRQ_EN, 32'd3);
        axil_write(`WOTS_CSR_CTRL, 32'd1);
        src_go = 1'b1;
        wait (irq);
        src_go = 1'b0;
        axil_read(`WOTS_CSR_STATUS, v);
        if (v[1] !== 1'b1 || v[2] !== 1'b0 || v[31:16] !== jobs[15:0]) begin
            errors = errors + 1;
            $display("FAIL %0s case %0d STATUS at IRQ = %h", mode_name(mode), start_job + 1, v);
        end
        if (oi != out_words) begin
            errors = errors + 1;
            $display("FAIL %0s case %0d: %0d of %0d output words",
                     mode_name(mode), start_job + 1, oi, out_words);
        end
        if (!FIRMWARE_REGRESSION) begin
            axil_read(`WOTS_CSR_CYC_TOTAL,  c_total);
            batch_cycles[mode] = c_total;
            axil_read(`WOTS_CSR_CYC_ENGINE, c_engine);
            axil_read(`WOTS_CSR_HASH_COUNT, c_hash);
            axil_read(`WOTS_CSR_SVC_BUSY,   c_svc);
            axil_read(`WOTS_CSR_WAIT_SLOT,  c_wait);
            axil_read(`WOTS_CSR_RX_STALL,   c_rx);
            axil_read(`WOTS_CSR_TX_STALL,   c_tx);
            $display("mode %0d (%s): total=%0d engine=%0d hashes=%0d svc_busy=%0d wait_slot=%0d rx_stall=%0d tx_stall=%0d",
                     mode, mode == 0 ? "PKGEN      " : mode == 1 ? "SIGN       " : "PK_FROM_SIG",
                     c_total, c_engine, c_hash, c_svc, c_wait, c_rx, c_tx);
            if ((c_total > 0) === 1'b1) begin
                $display("         lanes=%0d cycles/job=%0d service utilisation=%0d%%",
                         NUM_LANES, c_total / NJOBS, (c_svc * 100) / (c_total * NUM_LANES));
            end else begin
                errors = errors + 1;
                $display("FAIL mode %0d invalid CYC_TOTAL = %h", mode, c_total);
            end
        end
        axil_write(`WOTS_CSR_STATUS, 32'h2);
        repeat (2) @(posedge aclk);
        if (irq !== 1'b0) begin
            errors = errors + 1;
            $display("FAIL %0s case %0d IRQ not cleared", mode_name(mode), start_job + 1);
        end
    end
    endtask

    task print_throughput(input [8*11-1:0] mode_name, input [31:0] cycles);
        $display("THROUGHPUT %0s: %0.2f job/s (lanes=%0d, jobs=%0d, cycles=%0d, clock=%0.2f MHz)",
                 mode_name, NJOBS * CLK_HZ / cycles, NUM_LANES, NJOBS, cycles, CLK_HZ / 1.0e6);
    endtask

    initial begin
        if (!$value$plusargs("WOTS_VECTOR_DIR=%s", vector_dir))
            vector_dir = FIRMWARE_REGRESSION ? "build/firmware_vectors" : "vectors";
        s_tvalid = 0; s_tlast = 0; s_tdata = 0;
        awaddr = 0; araddr = 0; awvalid = 0; wvalid = 0; bready = 0;
        arvalid = 0; rready = 0; wdata = 0; m_tready = 0;
        in_words = 0; out_words = 0;
        repeat (8) @(posedge aclk);
        aresetn <= 1'b1;
        repeat (4) @(posedge aclk);

        axil_read(`WOTS_CSR_ID, v);
        if (v !== `WOTS_ID_VALUE) begin
            errors = errors + 1;
            $display("FAIL ID register %h", v);
        end
        axil_read(`WOTS_CSR_VERSION, v);
        $display("VERSION = %h (lanes = %0d, modes = %b)", v, v[15:8], v[18:16]);

        // undefined mode 3 must be rejected without starting
        axil_write(`WOTS_CSR_MODE, 32'd3);
        axil_write(`WOTS_CSR_CTRL, 32'd1);
        axil_read(`WOTS_CSR_STATUS, v);
        if (v[0] !== 1'b0 || v[2] !== 1'b1) begin
            errors = errors + 1;
            $display("FAIL bad-mode START not rejected, STATUS=%h", v);
        end
        axil_write(`WOTS_CSR_STATUS, 32'h6);

        run_mode(`WOTS_MODE_PKGEN);
        run_mode(`WOTS_MODE_SIGN);
        run_mode(`WOTS_MODE_PK_FROM_SIG);

        if (errors == 0) begin
            if (!FIRMWARE_REGRESSION) begin
                print_throughput("PKGEN", batch_cycles[`WOTS_MODE_PKGEN]);
                print_throughput("SIGN", batch_cycles[`WOTS_MODE_SIGN]);
                print_throughput("PK_FROM_SIG", batch_cycles[`WOTS_MODE_PK_FROM_SIG]);
            end
            $display("PASS tb_wots_accel_axi: 3 modes x %0d jobs, %0d lanes", NJOBS, NUM_LANES);
        end else begin
            $fatal(1, "FAIL tb_wots_accel_axi: %0d errors", errors);
        end
        $finish;
    end

    initial begin
        #(FIRMWARE_REGRESSION ? 3 * NJOBS * 4000000 : 60000000);
        $fatal(1, "FAIL tb_wots_accel_axi: timeout in %0s case %0d, %0d/%0d words out",
               mode_name(active_mode), first_job + 1, oi, out_words);
    end

endmodule
