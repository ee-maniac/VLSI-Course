`timescale 1ns / 1ps
`default_nettype none

module tb_atan;

    // =========================================================================
    // Testbench & DUT Parameters
    // =========================================================================
    parameter integer D = 4;
    parameter integer W = 24;
    parameter integer N = 24;
    parameter integer NUM_VECTORS = 1000;
    parameter real CLK_PERIOD  = 20.0;

    localparam integer IN_WIDTH  = D + W;
    localparam integer OUT_WIDTH = W + 3;

    // =========================================================================
    // DUT Interface Signals
    // =========================================================================
    reg clk;
    reg reset_n;
    reg valid_in;
    reg signed [IN_WIDTH-1:0] x_in;
    reg signed [IN_WIDTH-1:0] y_in;
    wire valid_out;
    wire signed [OUT_WIDTH-1:0] angle_out;

    // =========================================================================
    // Stimulus, Expected Reference Memories & File Handle
    // =========================================================================
    // Each line of test_vectors_in.mem has two hex words: <x_hex> <y_hex>
    reg [IN_WIDTH-1:0] input_mem [0 : 2*NUM_VECTORS - 1];
    reg signed [OUT_WIDTH-1:0] expected_mem [0 : NUM_VECTORS - 1];

    integer out_file;
    integer in_idx;
    integer out_count;
    integer error_count;
    integer watchdog_cycles;

    // =========================================================================
    // Device Under Test (DUT) Instantiation
    // =========================================================================
    atan #(
        .D(D),
        .W(W),
        .N(N)
    ) dut (
        .clk       (clk),
        .reset_n   (reset_n),
        .valid_in  (valid_in),
        .x_in      (x_in),
        .y_in      (y_in),
        .valid_out (valid_out),
        .angle_out (angle_out)
    );

    // =========================================================================
    // Clock Generation
    // =========================================================================
    initial clk = 1'b0;
    always #(CLK_PERIOD / 2.0) clk = ~clk;

    // =========================================================================
    // Main Stimulus Process
    // =========================================================================
    reg [8*128-1:0] out_fname;
    
    initial begin
        // Load test vectors and golden fixed-point outputs from MATLAB
        $readmemh("test_vectors_in.mem", input_mem);
        $readmemh("expected_out.mem", expected_mem);

        $sformat(out_fname, "verilog_out_W%0dN%0d.txt", W, N);
            out_file = $fopen(out_fname, "w");
            if (out_file == 0) begin
                $display("ERROR: Failed to open %0s for writing.", out_fname);
                $finish;
            end

        // Initialize signals and apply active-low reset
        reset_n = 1'b0;
        valid_in = 1'b0;
        x_in = {IN_WIDTH{1'b0}};
        y_in = {IN_WIDTH{1'b0}};
        out_count = 0;
        error_count = 0;

        repeat (50) @(posedge clk);
        @(negedge clk);
        reset_n = 1'b1;

        // Stream all test vectors back to back (1 sample per clock cycle)
        for (in_idx = 0; in_idx < NUM_VECTORS; in_idx = in_idx + 1) begin
            @(negedge clk);
            valid_in = 1'b1;
            x_in = input_mem[2 * in_idx];
            y_in = input_mem[2 * in_idx + 1];
        end

        // Deassert valid_in and let the pipeline drain
        @(negedge clk);
        valid_in = 1'b0;
        x_in = {IN_WIDTH{1'b0}};
        y_in = {IN_WIDTH{1'b0}};

        // Wait until all NUM_VECTORS outputs are captured
        watchdog_cycles = 0;
        while ((out_count < NUM_VECTORS) && (watchdog_cycles < N + 50)) begin
            @(posedge clk);
            watchdog_cycles = watchdog_cycles + 1;
        end

        $fclose(out_file);

        // Final verification summary
        $display("=========================================================");
        $display("Simulation Complete | W = %0d, N = %0d", W, N);
        $display("Vectors Captured : %0d / %0d", out_count, NUM_VECTORS);
        $display("Mismatches       : %0d", error_count);
        if ((out_count == NUM_VECTORS) && (error_count == 0))
            $display("STATUS: PASS (100%% bit-exact match with MATLAB)");
        else
            $display("STATUS: FAIL");
        $display("=========================================================");

        $finish;
    end

    // =========================================================================
    // Output Monitor, Logger & Self-Checker
    // =========================================================================
    always @(posedge clk) begin
        if (reset_n && valid_out) begin
            // Write fixed width hex output for MATLAB post-processing
            $fwrite(out_file, "%h\n", angle_out);

            // Compare against MATLAB fixed-point reference
            if (out_count < NUM_VECTORS) begin
                if (angle_out !== expected_mem[out_count]) begin
                    $display("MISMATCH at sample %0d: DUT = %0d (0x%h), Expected = %0d (0x%h)",
                             out_count, angle_out, angle_out,
                             expected_mem[out_count], expected_mem[out_count]);
                    error_count = error_count + 1;
                end
            end
            out_count = out_count + 1;
        end
    end

endmodule