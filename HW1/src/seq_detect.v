`default_nettype none

module seq_detect (
    input wire clk,
    input wire reset_n,
    input wire serial_in,
    input wire valid,
    output reg out
);

    localparam IDLE  = 3'b000;
    localparam FIRST_BIT  = 3'b001;
    localparam SECOND_BIT  = 3'b010;
    localparam THIRD_BIT  = 3'b011;
    localparam FOURTH_BIT  = 3'b100;

    reg [2:0] state, next_state;

    always @(*) begin
        next_state = state;
        out = 1'b0;

        if (valid) begin
            case (state)
                IDLE: if (serial_in) next_state = IDLE; else next_state = FIRST_BIT;

                FIRST_BIT: if (serial_in) next_state = SECOND_BIT; else next_state = state;

                SECOND_BIT: if (serial_in) next_state = IDLE; else next_state = THIRD_BIT;

                THIRD_BIT: if (serial_in) next_state = SECOND_BIT; else next_state = FOURTH_BIT;

                FOURTH_BIT: if (serial_in) next_state = SECOND_BIT; else next_state = FIRST_BIT;

                default: next_state = state;
            endcase

            if ((state == FOURTH_BIT) && (serial_in == 1'b1))
                out = 1'b1;
            else
                out = 1'b0;
        end
        else begin
            next_state = state;
            out = 1'b0;
        end
    end

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n)
            state <= IDLE;
        else
            state <= next_state;
    end
     
endmodule