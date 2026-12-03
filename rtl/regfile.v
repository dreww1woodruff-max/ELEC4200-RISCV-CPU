`timescale 1ns/1ps

module regfile (
    input clk,
    input write_enable, // high = write rd this cycle
    input [4:0] rs1_addr,
    input [4:0] rs2_addr,
    input [4:0] rd_addr,
    input [31:0] rd_data,
    output [31:0] rs1_data,
    output [31:0] rs2_data
);
    reg [31:0] registers [0:31];

    // combinational reads, x0 always reads as zero
    assign rs1_data = (rs1_addr == 5'd0) ? 32'b0 : registers[rs1_addr];
    assign rs2_data = (rs2_addr == 5'd0) ? 32'b0 : registers[rs2_addr];

    // synchronous write, ignored when disabled or when rd is x0
    always @(posedge clk) begin
        if (write_enable && (rd_addr != 5'd0))
            registers[rd_addr] <= rd_data;
    end

endmodule