`timescale 1ns/1ps

module pc (
    input clk,
    input reset,                // synchronous, active high: PC goes to 0
    input [1:0] pc_sel,         // next-PC select (see interfaces.md)
    input [31:0] imm,           // sign-extended immediate from immgen (B or J)
    input [31:0] rs1_data,      // base register value for JALR
    output reg [31:0] pc,       // current instruction byte address, to imem
    output [31:0] pc_plus4      // PC + 4, the link value written to rd by JAL/JALR
);
    localparam PC_PLUS4 = 2'b00,
               PC_REL   = 2'b01,    // PC + imm (taken BEQ/BNE, JAL)
               PC_JALR  = 2'b10;    // (rs1 + imm) & ~1

    assign pc_plus4 = pc + 32'd4;

    wire [31:0] pc_target   = pc + imm;
    wire [31:0] jalr_target = (rs1_data + imm) & 32'hFFFFFFFE;

    reg [31:0] pc_next;
    always @(*) begin
        case (pc_sel)
            PC_REL:  pc_next = pc_target;
            PC_JALR: pc_next = jalr_target;
            default: pc_next = pc_plus4;    // 00, and 11 (unused) falls back to PC + 4
        endcase
    end

    always @(posedge clk) begin
        if (reset)
            pc <= 32'b0;
        else
            pc <= pc_next;
    end

endmodule