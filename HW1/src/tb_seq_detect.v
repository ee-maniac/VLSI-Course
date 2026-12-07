`default_nettype none
`timescale 1ns/1ps

module tb_seq_detect;

    reg clk;
    reg reset_n;
    reg serial_in;
    reg valid;
    wire out;

    seq_detect dut (
        .clk(clk),
        .reset_n(reset_n),
        .serial_in(serial_in),
        .valid(valid),
        .out(out)
    );

    localparam N = 25000;

    integer fi, fv, fo;
    integer n_total, n_pass, n_fail;
    integer k;
    integer ci, cv, co;
    reg exp_out;
    reg done;

    initial clk = 1'b1;
    always #5 clk = ~clk;

    initial begin
        n_total = 0;
        n_pass  = 0;
        n_fail  = 0;
        done    = 1'b0;

        fi = $fopen("input_stream.txt", "r");
        fv = $fopen("valid_stream.txt", "r");
        fo = $fopen("output_stream.txt", "r");

        reset_n = 1'b0;
        serial_in = 1'b0;
        valid = 1'b0;
        @(negedge clk);
        @(negedge clk);
        reset_n = 1'b1;

        for (k = 0; (k < N) && !done; k = k + 1) begin
            @(negedge clk);

            ci = $fgetc(fi);
            while (ci == 8'h20 || ci == 8'h0A || ci == 8'h0D) ci = $fgetc(fi);
            cv = $fgetc(fv);
            while (cv == 8'h20 || cv == 8'h0A || cv == 8'h0D) cv = $fgetc(fv);
            co = $fgetc(fo);
            while (co == 8'h20 || co == 8'h0A || co == 8'h0D) co = $fgetc(fo);

            if (ci == -1 || cv == -1 || co == -1) begin
                $display("WARNING: early EOF at k=%0d", k);
                done = 1'b1;
            end
            else begin
                serial_in = (ci == 8'h31) ? 1'b1 : 1'b0;   // '1' = 0x31
                valid = (cv == 8'h31) ? 1'b1 : 1'b0;
                exp_out = (co == 8'h31) ? 1'b1 : 1'b0;

                #1;

                n_total = n_total + 1;

                if (out !== exp_out) begin
                    n_fail = n_fail + 1;
                    if (n_fail <= 10)   //floodgate
                        $display("FAIL @%0d (k=%0d): bit=%b valid=%b  DUT.out=%b  EXP.out=%b", n_total, k, serial_in, valid, out, exp_out);
                end
                else begin
                    n_pass = n_pass + 1;
                end

                if ((k + 1) % 5000 == 0)
                    $display("  ... %0d bits processed", k + 1);
            end
        end

        $fclose(fi);
        $fclose(fv);
        $fclose(fo);

        $display("");
        $display("========================================");
        $display("  Sequence : 01001  (Mealy, overlapping)");
        $display("  Total    : %0d", n_total);
        $display("  Pass     : %0d", n_pass);
        $display("  Fail     : %0d", n_fail);
        $display("  %s", ((n_fail == 0) && (n_total == N)) ? "RESULT: PASS"
                                                          : "RESULT: FAIL");
        $display("========================================");

        $finish;
    end

endmodule