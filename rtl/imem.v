`timescale 1ns/1ps

module imem #(
    parameter DEPTH = 256,      // number of 32-bit words (must be a power of 2)
    parameter INIT_FILE = ""    // hex file loaded with $readmemh, one 32-bit word per line
)(
    input [31:0] addr,          // byte address (word aligned), from the PC
    output [31:0] instr         // instruction word at addr
);
    reg [31:0] mem [0:DEPTH-1];

    // byte address -> word index, drops addr[1:0] (instructions are word aligned)
    wire [$clog2(DEPTH)-1:0] word_index = addr[$clog2(DEPTH)+1:2];

    // fill with NOP (addi x0, x0, 0) so an unprogrammed word is harmless, then load the program
    integer i;
    initial begin
        for (i = 0; i < DEPTH; i = i + 1)
            mem[i] = 32'h00000013;
        if (INIT_FILE != "")
            $readmemh(INIT_FILE, mem);
    end

    // combinational read, read-only (no clk, no write port)
    assign instr = mem[word_index];

endmodule