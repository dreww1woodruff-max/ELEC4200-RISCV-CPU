`timescale 1ns/1ps

module dmem #(
    parameter DEPTH = 256 // number of 32-bit words
)(
    input clk,
    input mem_write, // high = write write_data to addr at the next rising edge
    input [31:0] addr, // byte address (word aligned for LW/SW)
    input [31:0] write_data, // rs2 value for SW
    output [31:0] read_data // word at addr, for LW
);
    reg [31:0] mem [0:DEPTH-1];

    // byte address -> word index, drops addr[1:0] (LW/SW are word accesses only)
    wire [$clog2(DEPTH)-1:0] word_index = addr[$clog2(DEPTH)+1:2];

    // zero memory at time 0 so unwritten words read 0 instead of X in simulation
    integer i;
    initial begin
        for (i = 0; i < DEPTH; i = i + 1)
            mem[i] = 32'b0;
    end

    // combinational read
    assign read_data = mem[word_index];

    // synchronous write
    always @(posedge clk) begin
        if (mem_write)
            mem[word_index] <= write_data;
    end

endmodule