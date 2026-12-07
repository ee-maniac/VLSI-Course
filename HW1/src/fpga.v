`default_nettype none

module memory (
    input wire clk,
    input wire load_en,
    input wire [37:0] bit_stream,
    output reg [37:0] rom
);

    always @(posedge clk) begin
        if (load_en)
            rom <= bit_stream;
    end
     
endmodule

module CLB (
    input wire clk,
    input wire reset_n,
    input wire [15:0] table_cells,
    input wire mux_select,
    input wire [3:0] cell_select,
    output wire out
);

    wire pre_out;
    reg register;

    assign pre_out = table_cells[cell_select];

    always @(negedge reset_n or posedge clk) begin
        if (~reset_n)
            register <= 1'b0;
        else
            register <= pre_out;
    end

    assign out = mux_select ? register : pre_out;
     
endmodule

module fpga #(
    `ifndef SYNTHESIS
        parameter [8*64-1:0] BITSTREAM_FILE = "default.txt"
    `else
        parameter [37:0] BITSTREAM = 38'b00011011001100110011000010001000100000
    `endif
)(
    input wire clk,
    input wire rst,
    input wire [3:0] CLBA_select,
    input wire [3:0] CLBB_select,
    output wire CLBb_O
);

    wire [37:0] rom;

    `ifndef SYNTHESIS
        // -------------------------------------------------------------
        // Simulation-Only Logic: File reading and ROM initialization
        // -------------------------------------------------------------
        reg load_en = 1'b0;
        reg [37:0] bit_stream;
    
        initial begin : file_read
            integer fd, dummy;
            fd = $fopen(BITSTREAM_FILE, "r");
            if (fd == 0) begin
                $display("FATAL: Could not open bitstream file: %0s", BITSTREAM_FILE);
                $finish;
            end
            
            dummy = $fscanf(fd, "%b", bit_stream);
            $fclose(fd);
    
            wait(rst == 1'b1);

            #40 load_en = 1'b1; 
            #40 load_en = 1'b0;
        end
    
        memory config_rom (
            .clk(clk),
            .load_en(load_en),
            .bit_stream(bit_stream),
            .rom(rom)
        );
    `else
        // -------------------------------------------------------------
        // Synthesis Logic: Fixed ROM tie-off for hardware elaboration
        // -------------------------------------------------------------
        assign rom = BITSTREAM;
    `endif

    wire A_out;

    CLB CLBA(.clk(clk), .reset_n(rst), .table_cells(rom[15:0]), .mux_select(rom[16]), .cell_select(CLBA_select), .out(A_out));

    wire [3:0] mux_ctrl = rom[37:34];

    wire [3:0] CLB_AB_select = (mux_ctrl & {4{A_out}}) | (~mux_ctrl & CLBB_select); //generates 4 two to one mux, sram bits are mux selectors

    CLB CLBB(.clk(clk), .reset_n(rst), .table_cells(rom[32:17]), .mux_select(rom[33]), .cell_select(CLB_AB_select), .out(CLBb_O));

endmodule