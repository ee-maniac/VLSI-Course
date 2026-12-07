`timescale 1ns / 1ps
`default_nettype none

module tb_fpga;

    reg clk;
    reg rst;

    reg [3:0] in_A1, in_B1;
    reg [3:0] in_A2, in_B2;
    reg [3:0] in_A3, in_B3;
    reg [3:0] in_A4, in_B4;
    reg [3:0] in_A5, in_B5;

    wire out1, out2, out3, out4, out5;

    //---------------------------------------------------------
    //DUT Instantiations
    //---------------------------------------------------------

    fpga #(.BITSTREAM_FILE("first_function.txt")) uut1 (
        .clk(clk),
        .rst(rst),
        .CLBA_select(in_A1),
        .CLBB_select(in_B1),
        .CLBb_O(out1)
    );

    fpga #(.BITSTREAM_FILE("second_function.txt")) uut2 (
        .clk(clk),
        .rst(rst),
        .CLBA_select(in_A2),
        .CLBB_select(in_B2),
        .CLBb_O(out2)
    );

    fpga #(.BITSTREAM_FILE("third_function.txt")) uut3 (
        .clk(clk),
        .rst(rst),
        .CLBA_select(in_A3),
        .CLBB_select(in_B3),
        .CLBb_O(out3)
    );

    fpga #(.BITSTREAM_FILE("fourth_function.txt")) uut4 (
        .clk(clk),
        .rst(rst),
        .CLBA_select(in_A4),
        .CLBB_select(in_B4),
        .CLBb_O(out4)
    );

    fpga #(.BITSTREAM_FILE("fifth_function.txt")) uut5 (
        .clk(clk),
        .rst(rst),
        .CLBA_select(in_A5),
        .CLBB_select(in_B5),
        .CLBb_O(out5)
    );

    always #5 clk = ~clk;

    //=========================================================
    //Reference Golden Models
    //=========================================================

    //Problem 1: Truth Table
    function golden1;
        input a, b, c, d;
        reg [15:0] lut_table;
        begin
            lut_table = 16'b1000_1110_0111_0100;
            golden1 = lut_table[{a, b, c, d}];
        end
    endfunction

    //Problem 2: Combinational Equation
    function golden2;
        input a, b, c, d;
        begin
            golden2 = (!a | b) & (c | d);
        end
    endfunction

    //Problem 3: Registered Equation Core Logic
    function golden3;
        input a, b, c, d, e;
        begin
            golden3 = ((a | b) & (!c & d)) ^ e;
        end
    endfunction

    //Problems 4 & 5: 3-bit Unsigned Comparator
    function golden4;
        input [2:0] b, a;
        begin
            golden4 = (b >= a);
        end
    endfunction

    // =========================================================
    // Test Tasks (Automatic for Concurrent Fork/Join Memory Isolation)
    // =========================================================

    task automatic test_prob1;
        integer i;
        reg [3:0] abcd;
        reg expected;
        begin
            $display("\n--- Testing Problem 1 (Truth Table) ---");
            for (i = 0; i < 16; i = i + 1) begin
                abcd = i[3:0];
                in_A1 = 4'b0000;
                in_B1 = abcd;
                #1;
                expected = golden1(abcd[3], abcd[2], abcd[1], abcd[0]);
                if (out1 !== expected)
                    $display("Prob 1 FAIL: abcd=%b -> out=%b, exp=%b", abcd, out1, expected);
                else
                    $display("Prob 1 PASS: abcd=%b -> out=%b", abcd, out1);
            end
        end
    endtask

    task automatic test_prob2;
        integer i;
        reg [3:0] abcd;
        reg expected;
        begin
            $display("\n--- Testing Problem 2 (Combinational Equation) ---");
            for (i = 0; i < 16; i = i + 1) begin
                abcd = i[3:0];
                in_A2 = 4'b0000;
                in_B2 = abcd;
                #1;
                expected = golden2(abcd[3], abcd[2], abcd[1], abcd[0]);
                if (out2 !== expected)
                    $display("Prob 2 FAIL: abcd=%b -> out=%b, exp=%b", abcd, out2, expected);
                else
                    $display("Prob 2 PASS: abcd=%b -> out=%b", abcd, out2);
            end
        end
    endtask

    task automatic test_prob3;
        integer i;
        reg [3:0] abcd;
        reg e;
        reg expected;
        begin
            $display("\n--- Testing Problem 3 (Registered Equation) ---");
            for (i = 0; i < 32; i = i + 1) begin
                abcd = i[4:1];
                e    = i[0];
                in_A3 = abcd;
                in_B3 = {2'b00, e, 1'b0};

                @(posedge clk);
                #1;
                expected = golden3(abcd[3], abcd[2], abcd[1], abcd[0], e);
                if (out3 !== expected)
                    $display("Prob 3 FAIL: abcd=%b, e=%b -> out=%b, exp=%b", abcd, e, out3, expected);
                else
                    $display("Prob 3 PASS: abcd=%b, e=%b -> out=%b", abcd, e, out3);
            end
        end
    endtask

    task automatic test_prob4;
        integer i;
        reg [2:0] b;
        reg [2:0] a;
        reg expected;
        begin
            $display("\n--- Testing Problem 4 (Combinational Comparator) ---");
            for (i = 0; i < 64; i = i + 1) begin
                b = i[5:3];
                a = i[2:0];
                in_A4 = {b[1:0], a[1:0]};
                in_B4 = {b[2], a[2], 2'b00};
                #1;
                expected = golden4(b, a);
                if (out4 !== expected)
                    $display("Prob 4 FAIL: b=%0d, a=%0d -> out=%b, exp=%b", b, a, out4, expected);
                else
                    $display("Prob 4 PASS: b=%0d, a=%0d -> out=%b", b, a, out4);
            end
        end
    endtask

    task automatic test_prob5;
        integer i;
        reg [2:0] b;
        reg [2:0] a;
        reg expected;
        begin
            $display("\n--- Testing Problem 5 (Registered Comparator) ---");
            for (i = 0; i < 64; i = i + 1) begin
                b = i[5:3];
                a = i[2:0];
                in_A5 = {b[1:0], a[1:0]};
                in_B5 = {b[2], a[2], 2'b00};

                @(posedge clk);
                #1;
                expected = golden4(b, a);
                if (out5 !== expected)
                    $display("Prob 5 FAIL: b=%0d, a=%0d -> out=%b, exp=%b", b, a, out5, expected);
                else
                    $display("Prob 5 PASS: b=%0d, a=%0d -> out=%b", b, a, out5);
            end
        end
    endtask

    //=========================================================
    //Main Test Sequencer
    //=========================================================

    initial begin
        clk = 0;
        rst = 0;
        in_A1 = 0; in_B1 = 0;
        in_A2 = 0; in_B2 = 0;
        in_A3 = 0; in_B3 = 0;
        in_A4 = 0; in_B4 = 0;
        in_A5 = 0; in_B5 = 0;

        #20 rst = 1; //release reset at 20 ns

        //wait for internal bitstream loading
        $display("Waiting for internal bitstream configuration...");
        wait(uut1.load_en === 1'b1);
        wait(uut1.load_en === 1'b0);

        $display("=== Configuration Complete. Starting Tests ===\n");

        fork
            test_prob1;
            test_prob2;
            test_prob3;
            test_prob4;
            test_prob5;
        join

        $display("\n=== All Tests Complete ===");
        $finish;
    end

endmodule