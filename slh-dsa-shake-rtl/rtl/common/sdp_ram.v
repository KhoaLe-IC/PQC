`timescale 1ns / 1ps
// Simple dual-port RAM: one write port, one read port, 1-cycle read latency.
// Written in the template both Vivado (BRAM/LUTRAM) and Quartus (M4K/M9K)
// infer. rdata holds its value while re = 0. Read-during-write to the same
// address returns the old data; do not rely on it.
module sdp_ram #(
    parameter DATA_W = 128,
    parameter ADDR_W = 7
)(
    input  wire              clk,
    input  wire              we,
    input  wire [ADDR_W-1:0] waddr,
    input  wire [DATA_W-1:0] wdata,
    input  wire              re,
    input  wire [ADDR_W-1:0] raddr,
    output reg  [DATA_W-1:0] rdata
);

    reg [DATA_W-1:0] mem [0:(1<<ADDR_W)-1];

    always @(posedge clk) begin
        if (we)
            mem[waddr] <= wdata;
        if (re)
            rdata <= mem[raddr];
    end

endmodule
