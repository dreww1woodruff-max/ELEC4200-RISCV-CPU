`timescale 1ns/1ps

module immgen (
    input [31:0] instr,      // full instruction word
    input [1:0] imm_sel,     // which format to decode (see docs/interfaces.md)
    output reg [31:0] imm    // sign-extended immediate
);
    localparam IMM_I = 2'b00, // I-type: ADDI, ANDI, ORI, LW, JALR
               IMM_S = 2'b01, // S-type: SW
               IMM_B = 2'b10, // B-type: BEQ, BNE
               IMM_J = 2'b11; // J-type: JAL

    // every immediate is sign-extended from instr[31]
    always @(*) begin
        case (imm_sel)
            IMM_I: imm = {{20{instr[31]}}, instr[31:20]};
            IMM_S: imm = {{20{instr[31]}}, instr[31:25], instr[11:7]};
            IMM_B: imm = {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'b0};
            IMM_J: imm = {{11{instr[31]}}, instr[31], instr[19:12], instr[20], instr[30:21], 1'b0};
            default: imm = 32'b0;
        endcase
    end

endmodule