`default_nettype none

module atan #(
    parameter D = 4, //accepting 2's complement x and y from -8 to 7.99...
    parameter W = 24, //fractional bits
    parameter N = 24 //stage, iterations
)
(
    input wire clk,
    input wire reset_n,
    input wire valid_in,
    input wire signed [D+W-1:0] x_in,
    input wire signed [D+W-1:0] y_in,
    output wire valid_out,
    output wire signed [W+3-1:0] angle_out //covering -4 to 3.99...
);

    function integer clog2;
        input integer value;
        begin
            value = value - 1;
            for (clog2 = 0; value > 0; clog2 = clog2 + 1)
                value = value >> 1;
        end
    endfunction

    localparam GM = 2; //guard MSB bits for intermediate arithmatics
    localparam GL = clog2(N); //guard LSB bits for intermediate arithmatics

    //==== LUT generation ====//
    reg [W+GL+3-1:0] atan_table [0:N];

    initial begin
        $readmemh("atan_table.mem", atan_table);
    end
    //==== LUT generation ====//

    reg signed [D+W+GM+GL-1:0] x [0:N];
    reg signed [D+W+GM+GL-1:0] y [0:N];
    reg signed [W+GL+3-1:0] z [0:N];
    reg [N:0] valid;

    integer i;

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            valid[0] <= 0;
            x[0] <= 0;
            y[0] <= 0;
            z[0] <= 0;
        end

        else if (valid_in) begin
            valid[0] <= 1'b1;

            case (x_in[D + W - 1])
                1'b0: begin //y is non negative
                    x[0] <= {{GM{x_in[D+W-1]}}, x_in, {GL{1'b0}}};
                    y[0] <= {{GM{y_in[D+W-1]}}, y_in, {GL{1'b0}}};
                    z[0] <= 0;
                end

                1'b1: begin //y is negative
                    x[0] <= -{{GM{x_in[D+W-1]}}, x_in, {GL{1'b0}}};
                    y[0] <= -{{GM{y_in[D+W-1]}}, y_in, {GL{1'b0}}};

                    if (y_in[D + W - 1] == 1'b0)
                        z[0] <= $signed(atan_table[N]);
                    else
                        z[0] <= -$signed(atan_table[N]);
                end

                default: begin
                    x[0] <= {{GM{x_in[D+W-1]}}, x_in, {GL{1'b0}}};
                    y[0] <= {{GM{y_in[D+W-1]}}, y_in, {GL{1'b0}}};
                    z[0] <= 0;
                end
            endcase
        end
        else
            valid[0] <= 1'b0;
        
    end

    genvar j;

    generate
        for (j = 0; j < N; j = j + 1) begin : stages
            reg signed [D+W+GM+GL-1:0] x_value, y_value, shifted_xj, shifted_yj;
            reg signed [W+GL+3-1:0] z_value;

            always @(posedge clk or negedge reset_n) begin
                if (!reset_n) begin
                    valid[j+1] <= 1'b0;
                        x[j+1] <= 0;
                        y[j+1] <= 0;
                        z[j+1] <= 0;
                end
                else begin
                    valid[j+1] <= valid[j];
                    x[j+1] <= x_value;
                    y[j+1] <= y_value;
                    z[j+1] <= z_value;
                end
            end

            always @(*) begin
                shifted_xj = x[j] >>> j;
                shifted_yj = y[j] >>> j;

                if(y[j][D+W+GM+GL-1] == 1'b0) begin
                    x_value = x[j] + shifted_yj;
                    y_value = y[j] - shifted_xj;
                    z_value = z[j] + $signed(atan_table[j]);
                end
                else begin
                    x_value = x[j] - shifted_yj;
                    y_value = y[j] + shifted_xj;
                    z_value = z[j] - $signed(atan_table[j]);
                end
            end

        end
    endgenerate

    assign valid_out = valid[N];

    wire signed [W+GL+3-1:0] z_rounded;
    assign z_rounded = z[N] + (z[N][W+GL+2] ? -(1 <<< (GL-1)) : (1 <<< (GL-1))); //round the truncate the final iteration angle
    assign angle_out = z_rounded >>> GL;

endmodule