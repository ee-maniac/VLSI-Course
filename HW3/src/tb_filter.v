`timescale 1ns/1ps
`default_nettype none

module tb_filter;

    reg clk;
    reg reset_n;
    reg [7:0] x_in;

    wire [7:0] z_orig;
    wire [7:0] z_opt;

    //6-cycle delay line to align combinational z_orig with registered z_opt
    reg  [7:0] z_orig_d1, z_orig_d2, z_orig_d3, z_orig_d4, z_orig_d5, z_orig_d6;
    integer cycle_cnt;
    integer errors;

    original_filter u_orig (
        .clk (clk),
        .reset_n (reset_n),
        .x_in (x_in),
        .z_out (z_orig)
    );

    optimized_filter u_opt (
        .clk (clk),
        .reset_n (reset_n),
        .x_in (x_in),
        .z_out (z_opt)
    );

    //10 ns clock period (100 MHz)
    initial clk = 1'b0;
    always #5 clk = ~clk;

    //shift register and automatic comparison on posedge clk
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            z_orig_d1 <= 8'd0;
            z_orig_d2 <= 8'd0;
            z_orig_d3 <= 8'd0;
            z_orig_d4 <= 8'd0;
            z_orig_d5 <= 8'd0;
            z_orig_d6 <= 8'd0;
            cycle_cnt <= 0;
            errors <= 0;
        end else begin
            z_orig_d1 <= z_orig;
            z_orig_d2 <= z_orig_d1;
            z_orig_d3 <= z_orig_d2;
            z_orig_d4 <= z_orig_d3;
            z_orig_d5 <= z_orig_d4;
            z_orig_d6 <= z_orig_d5;
            cycle_cnt <= cycle_cnt + 1;

            if (cycle_cnt >= 5) begin
                if (z_opt !== z_orig_d5) begin
                    $display("MISMATCH at cycle %0d: z_opt = %0d, expected z_orig = %0d", cycle_cnt, z_opt, z_orig_d5);
                    errors <= errors + 1;
                end else begin
                    $display("MATCH at cycle %0d: z_opt = %0d == z_orig = %0d", cycle_cnt, z_opt, z_orig_d5);
                end
            end
        end
    end

    //stimulus (updated on negedge clk to avoid setup/hold races)
    integer i;
    initial begin
        reset_n = 1'b0;
        x_in = 8'd0;

        repeat (2) @(negedge clk);
        reset_n = 1'b1;

        //impulse test
        x_in = 8'd1;
        @(negedge clk);
        x_in = 8'd0;
        repeat (8) @(negedge clk);

        //step test
        x_in = 8'd2;
        repeat (8) @(negedge clk);

        //pseudo-random stream
        for (i = 0; i < 20; i = i + 1) begin
            x_in = $random & 8'h0F;
            @(negedge clk);
        end

        repeat (6) @(negedge clk);

        if (errors == 0)
            $display("\n=== TEST PASSED: 0 mismatches ===");
        else
            $display("\n=== TEST FAILED: %0d mismatches ===", errors);

        $finish;
    end

endmodule