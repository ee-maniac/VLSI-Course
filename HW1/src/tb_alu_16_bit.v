`default_nettype none
`timescale 1ns/1ps

module tb_alu_16_bit;

    reg [15:0] A;
    reg [15:0] B;
    reg [2:0] op;
    wire [15:0] X;
    wire Z;
    wire cout;

    alu_16_bit dut (
        .A(A),
        .B(B),
        .op(op),
        .X(X),
        .Z(Z),
        .cout(cout)
    );

    integer fi, fo;
    integer n_total, n_pass, n_fail;
    real accuracy;

    reg [15:0] a_in;
    reg [15:0] b_in; 
    reg [2:0] op_in;
    reg [15:0] x_exp;
    reg z_exp;
    reg c_exp;

    initial begin
        n_total = 0; 
        n_pass = 0; 
        n_fail = 0;

        fi = $fopen("inputs.txt", "r");
        fo = $fopen("output.txt", "r");

        //reset
        A = 16'b0; 
        B = 16'b0; 
        op = 3'b0;
        #5;

        begin : alu_test_loop
            while (!$feof(fi) && !$feof(fo)) begin
                if ($fscanf(fi, "%h %h %h", a_in, b_in, op_in) != 3) disable alu_test_loop;
                if ($fscanf(fo, "%h %b %b", x_exp, z_exp, c_exp) != 3) disable alu_test_loop;

                A = a_in;
                B = b_in;
                op = op_in;
                #5; //wait for output

                n_total = n_total + 1;

                if (X !== x_exp || Z !== z_exp || cout !== c_exp) begin
                    n_fail = n_fail + 1;
                    if (n_fail <= 10) //floodgate
                        $display("FAIL @%0d: A=%h B=%h op=%h  DUT{X,Z,C}={%h,%b,%b}  EXP{%h,%b,%b}", n_total, a_in, b_in, op_in,
                            X, Z, cout, x_exp, z_exp, c_exp);
                end else begin
                    n_pass = n_pass + 1;
                end
            end
        end

        $fclose(fi);
        $fclose(fo);

        accuracy = (n_total > 0) ? ((n_pass * 100.0) / n_total) : 0.0;

        $display("");
        $display("========================================");
        $display("  Total : %0d", n_total);
        $display("  Pass  : %0d", n_pass);
        $display("  Fail  : %0d", n_fail);
        $display("  Accuracy: %0.2f%%", accuracy);
        $display("  %s", (n_fail == 0) ? "RESULT: PASS" : "RESULT: FAIL");
        $display("========================================");

        $finish;
    end

endmodule