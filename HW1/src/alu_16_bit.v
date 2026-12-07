`default_nettype none

module alu_16_bit (
    input wire [15:0] A,
    input wire [15:0] B,
    input wire [2:0] op,
    output reg [15:0] X,
    output wire Z,
    output reg cout
);

    always @(*) begin
        cout = 1'b0;
        X = 16'b0;
    
        case (op)
            3'b000: {cout,X} = A + B; //ADD
            3'b001: {cout,X} = A - B; //SUB
            3'b010: X = ~(A | B); //NOR
            3'b011: X = ~(A & B); //NAND
            3'b100: X = A ~^ B; //XNOR
            default: {cout,X} = 17'b0;
        endcase
    end

    assign Z = ~|X;
    
endmodule