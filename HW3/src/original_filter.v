`timescale 1ns/1ps
`default_nettype none

module original_filter(
    input wire clk,
    input wire reset_n,
    input wire [7:0] x_in,
    output reg [7:0] z_out
);
    
    reg [7:0] stage1_D1, stage1_D21, stage1_D22;
    reg [7:0] stage2_D1, stage2_D21, stage2_D22;

    reg [7:0] stage1_add1, stage1_add2, stage1_add3;
    reg [7:0] stage2_add1, stage2_add2, stage2_add3;
    reg [7:0] stage1_mult;
    reg [7:0] stage2_mult;

    reg [7:0] y;

    always @(posedge clk or negedge reset_n) begin
        if(!reset_n) begin
            stage1_D1 <= 8'b0000_0000;
            stage1_D21 <= 8'b0000_0000;
            stage1_D22 <= 8'b0000_0000;

            stage2_D1 <= 8'b0000_0000;
            stage2_D21 <= 8'b0000_0000;
            stage2_D22 <= 8'b0000_0000;
        end
        else begin
            stage1_D1 <= x_in;
            stage1_D21 <= stage1_add2;
            stage1_D22 <= stage1_D21;

            stage2_D1 <= y;
            stage2_D21 <= stage2_add2;
            stage2_D22 <= stage2_D21;
        end
    end

    always @(*) begin
        stage1_add1 = x_in + stage1_D22;
        stage1_mult = 2'b11 * stage1_add1;
        stage1_add2 = x_in + stage1_mult;
        stage1_add3 = stage1_D22 + stage1_mult;
        y = stage1_add3 + stage1_D1;

        stage2_add1 = y + stage2_D22;
        stage2_mult = 2'b11 * stage2_add1;
        stage2_add2 = y + stage2_mult;
        stage2_add3 = stage2_D22 + stage2_mult;
        z_out = stage2_add3 + stage2_D1;
    end

endmodule