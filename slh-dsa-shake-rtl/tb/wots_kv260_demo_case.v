`timescale 1ns / 1ps
`include "wots_defs.vh"
// AXI bus-functional model for Cortex-A53 CSR and AXI DMA stream traffic.
// Array words have the exact CPU memory ordering used by the C demos.
module wots_kv260_demo_case #(
    parameter MODE = 0, IN_WORDS = 20, OUT_WORDS = 4,
    parameter NUM_LANES = 2
) ();
    reg aclk = 0;
    always #5 aclk = ~aclk;
    reg aresetn = 0;
    reg [31:0] in_mem [0:IN_WORDS-1];
    reg [31:0] exp_mem [0:OUT_WORDS-1];
    reg [7:0] s_axi_awaddr = 0, s_axi_araddr = 0;
    reg [31:0] s_axi_wdata = 0;
    reg s_axi_awvalid = 0, s_axi_wvalid = 0, s_axi_bready = 0;
    reg s_axi_arvalid = 0, s_axi_rready = 0;
    wire s_axi_awready, s_axi_wready, s_axi_bvalid;
    wire s_axi_arready, s_axi_rvalid;
    wire [1:0] s_axi_bresp, s_axi_rresp;
    wire [31:0] s_axi_rdata;
    reg [31:0] s_axis_tdata = 0;
    reg s_axis_tvalid = 0, s_axis_tlast = 0;
    wire s_axis_tready;
    wire [31:0] m_axis_tdata;
    wire [3:0] m_axis_tkeep;
    wire m_axis_tvalid, m_axis_tlast, irq;
    reg m_axis_tready = 0;
    integer received = 0, cycles = 0, sent = 0;
    reg [31:0] status, value;
    reg held = 0;
    reg [36:0] held_payload;

    wots_accel_axi #(.NUM_LANES(NUM_LANES)) dut (
        .aclk(aclk), .aresetn(aresetn),
        .s_axi_awaddr(s_axi_awaddr), .s_axi_awprot(3'b000),
        .s_axi_awvalid(s_axi_awvalid), .s_axi_awready(s_axi_awready),
        .s_axi_wdata(s_axi_wdata), .s_axi_wstrb(4'hf),
        .s_axi_wvalid(s_axi_wvalid), .s_axi_wready(s_axi_wready),
        .s_axi_bresp(s_axi_bresp), .s_axi_bvalid(s_axi_bvalid), .s_axi_bready(s_axi_bready),
        .s_axi_araddr(s_axi_araddr), .s_axi_arprot(3'b000),
        .s_axi_arvalid(s_axi_arvalid), .s_axi_arready(s_axi_arready),
        .s_axi_rdata(s_axi_rdata), .s_axi_rresp(s_axi_rresp),
        .s_axi_rvalid(s_axi_rvalid), .s_axi_rready(s_axi_rready),
        .s_axis_tdata(s_axis_tdata), .s_axis_tkeep(4'hf),
        .s_axis_tvalid(s_axis_tvalid), .s_axis_tready(s_axis_tready), .s_axis_tlast(s_axis_tlast),
        .m_axis_tdata(m_axis_tdata), .m_axis_tkeep(m_axis_tkeep),
        .m_axis_tvalid(m_axis_tvalid), .m_axis_tready(m_axis_tready), .m_axis_tlast(m_axis_tlast),
        .irq(irq)
    );

`ifdef TB_COMPARE_ENGINE
    wire engine_passed;
    tb_wots_engine_throughput #(
        .NUM_LANES(NUM_LANES), .NJOBS(1), .TEST_MODE(MODE),
        .WAIT_FOR_START(1), .FINISH_ON_PASS(0)
    ) engine_only (
        .start(dut.u_core.slot_valid), .passed(engine_passed)
    );
`endif

    // Exercise both AW-first and W-first transactions. Each channel completes
    // independently and holds VALID until its own handshake.
    task csr_write;
        input [7:0] addr;
        input [31:0] data;
        reg aw_first;
        begin
            aw_first = addr[2];
            fork
                begin
                    repeat (aw_first ? 1 : 4) @(negedge aclk);
                    s_axi_awaddr = addr;
                    s_axi_awvalid = 1;
                    @(posedge aclk);
                    while (s_axi_awready !== 1'b1) @(posedge aclk);
                    @(negedge aclk); s_axi_awvalid = 0;
                end
                begin
                    repeat (aw_first ? 4 : 1) @(negedge aclk);
                    s_axi_wdata = data;
                    s_axi_wvalid = 1;
                    @(posedge aclk);
                    while (s_axi_wready !== 1'b1) @(posedge aclk);
                    @(negedge aclk); s_axi_wvalid = 0;
                end
            join
            while (s_axi_bvalid !== 1'b1) @(negedge aclk);
            repeat (2) begin
                @(negedge aclk);
                if ({s_axi_bvalid,s_axi_bresp} !== 3'b100)
                    $fatal(1, "B response lost, unstable or not OKAY at %h", addr);
            end
            s_axi_bready = 1;
            @(negedge aclk); s_axi_bready = 0;
        end
    endtask

    task csr_read;
        input [7:0] addr;
        output [31:0] data;
        begin
            @(negedge aclk); s_axi_araddr = addr; s_axi_arvalid = 1;
            @(posedge aclk);
            while (s_axi_arready !== 1'b1) @(posedge aclk);
            @(negedge aclk); s_axi_arvalid = 0;
            while (s_axi_rvalid !== 1'b1) @(negedge aclk);
            data = s_axi_rdata;
            repeat (2) begin
                @(negedge aclk);
                if ({s_axi_rvalid,s_axi_rresp,s_axi_rdata} !== {3'b100,data})
                    $fatal(1, "R response lost, unstable or not OKAY at %h", addr);
            end
            s_axi_rready = 1;
            @(negedge aclk); s_axi_rready = 0;
        end
    endtask

    // Deterministic stalls exercise valid/ready and packet retention.
    always @(negedge aclk)
        if (aresetn) m_axis_tready = ((cycles % 7) >= 2);
    always @(posedge aclk) begin
        if (aresetn) begin
            cycles = cycles + 1;
            if (held && (!m_axis_tvalid || {m_axis_tdata,m_axis_tkeep,m_axis_tlast} !== held_payload))
                $fatal(1, "Output changed while stalled");
            held = m_axis_tvalid && !m_axis_tready;
            held_payload = {m_axis_tdata,m_axis_tkeep,m_axis_tlast};
            if (m_axis_tvalid && m_axis_tready) begin
                if (received >= OUT_WORDS) $fatal(1, "Extra output beat");
                if (m_axis_tdata !== exp_mem[received])
                    $fatal(1, "mode=%0d word=%0d got=%h expected=%h", MODE,
                           received, m_axis_tdata, exp_mem[received]);
                if (m_axis_tkeep !== 4'hf || m_axis_tlast !== (received == OUT_WORDS-1))
                    $fatal(1, "Incorrect output TKEEP/TLAST at word %0d", received);
                received = received + 1;
            end
        end
    end

    initial begin
        repeat (8) @(negedge aclk);
        aresetn = 1;
        csr_read(`WOTS_CSR_ID, value);
        if (value !== `WOTS_ID_VALUE) $fatal(1, "Wrong ID: %h", value);
        csr_write(`WOTS_CSR_CTRL, 2);
        csr_write(`WOTS_CSR_STATUS, 6);
        csr_write(`WOTS_CSR_MODE, MODE);
        csr_write(`WOTS_CSR_JOB_COUNT, 1);
        // Also test IRQ generation; the C demos use polling only.
        csr_write(`WOTS_CSR_IRQ_EN, 3);
        csr_write(`WOTS_CSR_CTRL, 1);
        for (sent = 0; sent < IN_WORDS; sent = sent + 1) begin
            @(negedge aclk);
            s_axis_tvalid = 1; s_axis_tdata = in_mem[sent];
            s_axis_tlast = (sent == IN_WORDS-1);
            @(posedge aclk);
            while (!s_axis_tready) @(posedge aclk);
            @(negedge aclk); s_axis_tvalid = 0; s_axis_tlast = 0;
        end
        // Poll the same DONE/ERROR bits as the C applications.
        status = 0;
        while (!status[1]) begin
            csr_read(`WOTS_CSR_STATUS, status);
            if (status[2]) $fatal(1, "WOTS ERROR: STATUS=%h", status);
        end
        if (status[0] || received != OUT_WORDS || !irq)
            $fatal(1, "Completion mismatch: status=%h words=%0d irq=%b", status, received, irq);
        csr_read(`WOTS_CSR_JOBS_DONE, value);
        if (value !== 1) $fatal(1, "JOBS_DONE=%h", value);
        csr_read(`WOTS_CSR_ERROR_CODE, value);
        if (value !== 0) $fatal(1, "ERROR_CODE=%h", value);
        csr_read(`WOTS_CSR_CYC_TOTAL, value);
        $display("mode=%0d cycles=%0d input=%0d bytes output=%0d bytes", MODE, value, IN_WORDS*4, OUT_WORDS*4);
        csr_write(`WOTS_CSR_STATUS, 2);
        csr_read(`WOTS_CSR_STATUS, status);
        if (irq || status[1]) $fatal(1, "DONE/IRQ failed to clear");
        repeat (12) @(negedge aclk);
        $display("PASS KV260 AXI demo mode=%0d, one job, lanes=%0d", MODE, NUM_LANES);
`ifdef TB_COMPARE_ENGINE
        wait (engine_passed);
        $display("PASS AXI and engine waveform comparison mode=%0d", MODE);
`endif
        $finish;
    end
    // Simulation-time watchdog: 200k clocks, well above two-lane PKGEN.
    // This is not a host wall-clock execution timeout.
    initial begin
        repeat (200000) @(posedge aclk);
        $fatal(1, "Watchdog: mode=%0d sent=%0d received=%0d", MODE, sent, received);
    end
endmodule
