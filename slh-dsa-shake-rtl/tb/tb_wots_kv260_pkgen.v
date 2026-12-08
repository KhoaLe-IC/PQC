`timescale 1ns / 1ps
// One KV260 job, with the same vector as the corresponding DE2 demo.
module tb_wots_kv260_pkgen;
    wots_kv260_demo_case #(.MODE(0), .IN_WORDS(20),
                         .OUT_WORDS(4)) test ();
    initial begin
        test.in_mem[0] = 32'hd06a536e;
        test.in_mem[1] = 32'h2bc057c3;
        test.in_mem[2] = 32'hbf95f406;
        test.in_mem[3] = 32'hcb58c4f7;
        test.in_mem[4] = 32'h06000000;
        test.in_mem[5] = 32'h00000000;
        test.in_mem[6] = 32'h1b000000;
        test.in_mem[7] = 32'hc281a5d8;
        test.in_mem[8] = 32'h00000000;
        test.in_mem[9] = 32'h07000000;
        test.in_mem[10] = 32'h00000000;
        test.in_mem[11] = 32'h00000000;
        test.in_mem[12] = 32'h00000000;
        test.in_mem[13] = 32'h00000000;
        test.in_mem[14] = 32'h00000000;
        test.in_mem[15] = 32'h00000000;
        test.in_mem[16] = 32'h9a7677be;
        test.in_mem[17] = 32'h516c605c;
        test.in_mem[18] = 32'h9b2c5ccb;
        test.in_mem[19] = 32'h9096945e;
        test.exp_mem[0] = 32'hf581e8ba;
        test.exp_mem[1] = 32'h58fe3f23;
        test.exp_mem[2] = 32'h4ffaf27f;
        test.exp_mem[3] = 32'hdd655608;
    end
endmodule
