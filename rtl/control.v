`timescale 1ns/1ps

module control (
    input [6:0] opcode,        // instr[6:0]
    input [2:0] funct3,        // instr[14:12], only used to tell BEQ from BNE
    input zero,                // ALU zero flag, only used by branches
    output reg reg_write,      // to regfile write_enable
    output reg mem_write,      // to dmem mem_write
    output reg alu_src,        // ALU b input: 0 = rs2_data, 1 = imm
    output reg [1:0] ALUOp,    // to alu_control
    output reg [1:0] imm_sel,  // to immgen
    output reg [1:0] wb_sel,   // regfile rd_data select
    output reg [1:0] pc_sel    // to pc
);
    localparam OPC_RTYPE  = 7'b0110011, // ADD, SUB, AND, OR, XOR, SLT
               OPC_ITYPE  = 7'b0010011, // ADDI, ANDI, ORI
               OPC_LOAD   = 7'b0000011, // LW
               OPC_STORE  = 7'b0100011, // SW
               OPC_BRANCH = 7'b1100011, // BEQ, BNE
               OPC_JAL    = 7'b1101111,
               OPC_JALR   = 7'b1100111;

    localparam F3_BEQ = 3'b000,
               F3_BNE = 3'b001;

    localparam OP_ADD   = 2'b00,
               OP_SUB   = 2'b01,
               OP_RTYPE = 2'b10,
               OP_ITYPE = 2'b11;

    localparam IMM_I = 2'b00,
               IMM_S = 2'b01,
               IMM_B = 2'b10,
               IMM_J = 2'b11;

    localparam ALU_B_RS2 = 1'b0,
               ALU_B_IMM = 1'b1;

    localparam WB_ALU = 2'b00, // ALU result
               WB_MEM = 2'b01, // dmem read_data
               WB_PC4 = 2'b10; // pc_plus4 (link value)

    localparam PC_PLUS4 = 2'b00,
               PC_REL   = 2'b01,
               PC_JALR  = 2'b10;

    always @(*) begin
        // safe defaults: write nothing and fall through to PC + 4.
        // every output is assigned here, so no latches are inferred
        reg_write = 1'b0;
        mem_write = 1'b0;
        alu_src   = ALU_B_RS2;
        ALUOp     = OP_ADD;
        imm_sel   = IMM_I;
        wb_sel    = WB_ALU;
        pc_sel    = PC_PLUS4;

        case (opcode)
            OPC_RTYPE: begin
                reg_write = 1'b1;
                ALUOp     = OP_RTYPE;
            end
            OPC_ITYPE: begin
                reg_write = 1'b1;
                alu_src   = ALU_B_IMM;
                ALUOp     = OP_ITYPE;
            end
            OPC_LOAD: begin
                reg_write = 1'b1;
                alu_src   = ALU_B_IMM;
                wb_sel    = WB_MEM;
            end
            OPC_STORE: begin
                mem_write = 1'b1;
                alu_src   = ALU_B_IMM;
                imm_sel   = IMM_S;
            end
            OPC_BRANCH: begin
                ALUOp   = OP_SUB;   // compare rs1 and rs2
                imm_sel = IMM_B;
                case (funct3)
                    F3_BEQ:  pc_sel = zero ? PC_REL : PC_PLUS4;
                    F3_BNE:  pc_sel = zero ? PC_PLUS4 : PC_REL;
                    default: pc_sel = PC_PLUS4; // unsupported branch: not taken
                endcase
            end
            OPC_JAL: begin
                reg_write = 1'b1;
                imm_sel   = IMM_J;
                wb_sel    = WB_PC4;
                pc_sel    = PC_REL;
            end
            OPC_JALR: begin
                reg_write = 1'b1;
                alu_src   = ALU_B_IMM;
                wb_sel    = WB_PC4;
                pc_sel    = PC_JALR;
            end
            default: ; // unsupported opcode: keep the safe defaults
        endcase
    end

endmodule