`timescale 1ns / 1ps
// ---------------------------------------------------------------------------
// wots_accel_avalon — Intel/Altera top (Qsys / Platform Designer component),
// e.g. Cyclone II EP2C35 on DE2 with Nios II.
//
// Test:  make -C sim avalon   (needs your wots_accel_core first)
// Plain Verilog-2005 only. Keep the port names: Platform Designer infers
// the interfaces from the avs_ / asi_ / aso_ / ins_ prefixes.
//
// Interfaces and the rules you must meet
//   avs_s0  : Avalon-MM slave for the CSRs.
//             - WORD addressing: avs_s0_address is the word index; the core
//               wants a byte address (section 1 of wots_accel_core.v).
//             - readLatency = 1, no waitrequest: readdata is sampled by the
//               host on the cycle after read. Check whether the core's
//               reg_rdata timing already meets this.
//   asi_in  : Avalon-ST sink   <- SGDMA (memory-to-stream), job frames
//   aso_out : Avalon-ST source -> SGDMA (stream-to-memory), results
//             Both: 32-bit, readyLatency = 0, packets.
//             - endofpacket marks the last word of the batch (core s_last /
//               m_last).
//             - aso_out_startofpacket must be 1 on the FIRST output word of
//               the batch and on the first word after every endofpacket.
//               The core has no such signal: you generate it.
//             - asi_in_startofpacket is an input you may ignore (the frame
//               RX counts words); say so in a comment if you do.
//   ins_irq : interrupt sender, level high (core irq).
//
// BYTE_SWAP: Avalon-ST with 4 symbols per beat puts the FIRST symbol in the
// HIGH-order bits by default, while the core expects memory byte 0 in
// bits [7:0]. With BYTE_SWAP = 1 every 32-bit beat is byte-reversed at BOTH
// stream ports (in and out). With BYTE_SWAP = 0 data passes unchanged.
// The testbench runs with BYTE_SWAP = 1.
//
// The testbench (tb_wots_accel_avalon.v) checks: ID, all output words for
// 3 modes, startofpacket / endofpacket on every output word, DONE at IRQ.
//
// ---------------------------------------------------------------------------
module wots_accel_avalon #(
    parameter NUM_LANES = 1,       // EP2C35 has ~33k LEs: start with one lane
    parameter BYTE_SWAP = 1
)(
    input  wire        clk,
    input  wire        reset_n,

    input  wire [5:0]  avs_s0_address,
    input  wire        avs_s0_read,
    input  wire        avs_s0_write,
    input  wire [31:0] avs_s0_writedata,
    output wire [31:0] avs_s0_readdata,

    input  wire [31:0] asi_in_data,
    input  wire        asi_in_valid,
    output wire        asi_in_ready,
    input  wire        asi_in_startofpacket,
    input  wire        asi_in_endofpacket,

    output wire [31:0] aso_out_data,
    output wire        aso_out_valid,
    input  wire        aso_out_ready,
    output reg         aso_out_startofpacket,
    output wire        aso_out_endofpacket,

    output wire        ins_irq_irq
);

    // Optional byte swap on both stream ports
    function [31:0] byte_swap32;
        input [31:0] data;
        begin
            byte_swap32 = {data[7:0], data[15:8], data[23:16], data[31:24]};
        end
    endfunction

    wire [31:0] s_data = BYTE_SWAP? byte_swap32(asi_in_data) : asi_in_data;
    wire [31:0] m_data;
    assign aso_out_data = BYTE_SWAP? byte_swap32(m_data) : m_data;
    // Mark the first accepted beat of each output batch.

    reg aso_startofpacket_q;
    always @(posedge clk) begin
        if (!reset_n) begin
            aso_out_startofpacket <= 1'b1;
        end
        else if (aso_out_valid && aso_out_ready) aso_out_startofpacket <= aso_out_endofpacket;
    end

    wots_accel_core #(.NUM_LANES(NUM_LANES)) u_core (
        .clk(clk),
        .rst_n(reset_n),

        .reg_wr(avs_s0_write),
        .reg_rd(avs_s0_read),
        .reg_addr({avs_s0_address, 2'b00}),
        .reg_wdata(avs_s0_writedata),
        .reg_rdata(avs_s0_readdata),

        .s_valid(asi_in_valid),
        .s_ready(asi_in_ready),
        .s_data(s_data),
        .s_last(asi_in_endofpacket),

        .m_valid(aso_out_valid),
        .m_ready(aso_out_ready),
        .m_data(m_data),
        .m_last(aso_out_endofpacket),

        .irq(ins_irq_irq)
    );
endmodule
