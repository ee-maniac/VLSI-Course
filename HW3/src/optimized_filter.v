`timescale 1ns/1ps
`default_nettype none

module optimized_filter(
    input wire clk,
    input wire reset_n,
    input wire [7:0] x_in,
    output reg [7:0] z_out
);
    
    reg [7:0] stage1_D1, stage1_D2, stage1_D3, stage1_D41, stage1_D42, stage1_D51, stage1_D52;
    reg [7:0] stage2_D1, stage2_D2, stage2_D3, stage2_D41, stage2_D42, stage2_D51, stage2_D52;

    reg [7:0] stage1_add1, stage1_add2, stage1_add3;
    reg [7:0] stage2_add1, stage2_add2, stage2_add3;
    reg [7:0] stage1_mult;
    reg [7:0] stage2_mult;

    reg [7:0] y;
    reg [7:0] y_D;

    always @(posedge clk or negedge reset_n) begin
        if(!reset_n) begin
            stage1_D1 <= 8'b0000_0000;
            stage1_D2 <= 8'b0000_0000;
            stage1_D3 <= 8'b0000_0000;
            stage1_D41 <= 8'b0000_0000;
            stage1_D42 <= 8'b0000_0000;
            stage1_D51 <= 8'b0000_0000;
            stage1_D52 <= 8'b0000_0000;

            y_D <= 8'b0000_0000;

            stage2_D1 <= 8'b0000_0000;
            stage2_D2 <= 8'b0000_0000;
            stage2_D3 <= 8'b0000_0000;
            stage2_D41 <= 8'b0000_0000;
            stage2_D42 <= 8'b0000_0000;
            stage2_D51 <= 8'b0000_0000;
            stage2_D52 <= 8'b0000_0000;
        end
        else begin
            stage1_D41 <= x_in;
            stage1_D42 <= stage1_D41;
            stage1_D3 <= stage1_D42;
            stage1_D1 <= stage1_add1;
            stage1_D2 <= stage1_mult;
            stage1_D51 <= stage1_add2;
            stage1_D52 <= stage1_D51;

            y_D <= y;

            stage2_D41 <= y_D;
            stage2_D42 <= stage2_D41;
            stage2_D3 <= stage2_D42;
            stage2_D1 <= stage2_add1;
            stage2_D2 <= stage2_mult;
            stage2_D51 <= stage2_add2;
            stage2_D52 <= stage2_D51;
        end
    end

    always @(*) begin
        stage1_add2 = stage1_D42 + stage1_D2;
        stage1_add1 = x_in + stage1_add2;
        stage1_mult = 2'b11 * stage1_D1;
        stage1_add3 = stage1_D52 + stage1_D2;
        y = stage1_add3 + stage1_D3;

        stage2_add2 = stage2_D42 + stage2_D2;
        stage2_add1 = y_D + stage2_add2;
        stage2_mult = 2'b11 * stage2_D1;
        stage2_add3 = stage2_D52 + stage2_D2;
        z_out = stage2_add3 + stage2_D3;
    end

endmodule