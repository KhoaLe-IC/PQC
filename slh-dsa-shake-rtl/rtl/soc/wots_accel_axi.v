`timescale 1ns / 1ps
// AXI4-Lite CSR and AXI4-Stream wrapper for wots_accel_core.
//
// Contracts:
// - CSR addresses are byte addresses; core reg_addr is aligned to 4 bytes.
// - Core reads are synchronous: reg_rdata updates after the read edge.
// - Core has one address port: arbitrate simultaneous read/write requests.
// - AW and W are independent channels and may arrive in either order.
// - Retain BVALID while !BREADY; retain RVALID/RDATA while !RREADY.
// - Reset pending transactions and response-valid registers on !aresetn.
// - CSR accesses use full 32-bit writes. The wrapper ignores WSTRB.
// - Streams use 32-bit beats, all four bytes valid, TLAST ends the batch.
// - No Avalon-style byte swap is needed for this AXI connection.

module wots_accel_axi #(
    parameter NUM_LANES = 1
)(
    (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 aclk CLK" *)
    (* X_INTERFACE_PARAMETER = "ASSOCIATED_BUSIF s_axi:s_axis:m_axis, ASSOCIATED_RESET aresetn" *)
    input  wire        aclk,
    (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 aresetn RST" *)
    (* X_INTERFACE_PARAMETER = "POLARITY ACTIVE_LOW" *)
    input  wire        aresetn,

    input  wire [7:0]  s_axi_awaddr,
    input  wire [2:0]  s_axi_awprot,
    input  wire        s_axi_awvalid,
    output wire        s_axi_awready,
    input  wire [31:0] s_axi_wdata,
    input  wire [3:0]  s_axi_wstrb,
    input  wire        s_axi_wvalid,
    output wire        s_axi_wready,
    output wire [1:0]  s_axi_bresp,
    output reg         s_axi_bvalid,
    input  wire        s_axi_bready,
    input  wire [7:0]  s_axi_araddr,
    input  wire [2:0]  s_axi_arprot,
    input  wire        s_axi_arvalid,
    output wire        s_axi_arready,
    output wire [31:0] s_axi_rdata,
    output wire [1:0]  s_axi_rresp,
    output reg         s_axi_rvalid,
    input  wire        s_axi_rready,

    input  wire [31:0] s_axis_tdata,
    input  wire [3:0]  s_axis_tkeep,
    input  wire        s_axis_tvalid,
    output wire        s_axis_tready,
    input  wire        s_axis_tlast,

    output wire [31:0] m_axis_tdata,
    output wire [3:0]  m_axis_tkeep,
    output wire        m_axis_tvalid,
    input  wire        m_axis_tready,
    output wire        m_axis_tlast,

    (* X_INTERFACE_INFO = "xilinx.com:signal:interrupt:1.0 irq INTERRUPT" *)
    (* X_INTERFACE_PARAMETER = "SENSITIVITY LEVEL_HIGH" *)
    output wire        irq
);
    reg aw_seen, w_seen;
    reg [7:0] aw_q;
    reg [31:0] w_q;

    assign s_axi_awready = !aw_seen && !s_axi_bvalid;
    assign s_axi_wready = !w_seen && !s_axi_bvalid;

    wire wr_fire = aw_seen && w_seen && !s_axi_bvalid;

    always @(posedge aclk) begin
        if (!aresetn) begin
            aw_seen <= 1'b0;
            w_seen <= 1'b0;
        end
        else begin
            if (s_axi_awvalid && s_axi_awready) begin
                aw_seen <= 1'b1;
                aw_q <= s_axi_awaddr;
            end
            if (s_axi_wvalid && s_axi_wready) begin
                w_seen <= 1'b1;
                w_q <= s_axi_wdata;
            end
            if (wr_fire) begin
                aw_seen <= 1'b0;
                w_seen <= 1'b0;
            end
        end
    end

    assign s_axi_bresp = 2'b00;

    assign s_axi_arready = !s_axi_rvalid && !wr_fire;
    wire rd_fire = s_axi_arvalid && s_axi_arready;
    assign s_axi_rresp = 2'b00;

    always @(posedge aclk) begin
        if (!aresetn) begin
            s_axi_bvalid <= 1'b0;
            s_axi_rvalid <= 1'b0;
        end
        else begin
            if (wr_fire) begin
                s_axi_bvalid <= 1'b1;
            end
            else if (s_axi_bvalid && s_axi_bready) begin
                s_axi_bvalid <= 1'b0;
            end
            if (rd_fire) begin
                s_axi_rvalid <= 1'b1;
            end
            else if (s_axi_rvalid && s_axi_rready) begin
                s_axi_rvalid <= 1'b0;
            end
        end
    end

    wire [7:0] reg_addr = wr_fire? {aw_q[7:2], 2'b00} : {s_axi_araddr[7:2], 2'b00};

    assign m_axis_tkeep = 4'b1111;

    wots_accel_core #(.NUM_LANES(NUM_LANES)) u_core (
        .clk(aclk),
        .rst_n(aresetn),

        .reg_wr(wr_fire),
        .reg_rd(rd_fire),
        .reg_addr(reg_addr),
        .reg_wdata(w_q),
        .reg_rdata(s_axi_rdata),

        .s_valid(s_axis_tvalid),
        .s_ready(s_axis_tready),
        .s_data(s_axis_tdata),
        .s_last(s_axis_tlast),

        .m_valid(m_axis_tvalid),
        .m_ready(m_axis_tready),
        .m_data(m_axis_tdata),
        .m_last(m_axis_tlast),

        .irq(irq)
    );
endmodule
