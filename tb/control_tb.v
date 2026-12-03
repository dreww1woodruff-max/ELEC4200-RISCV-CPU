`timescale 1ns/1ps

module control_tb;
reg [6:0] opcode;
reg [2:0] funct3;
reg zero;
wire reg_write, mem_write, alu_src;
wire [1:0] ALUOp, imm_sel, wb_sel, pc_sel;

control DUT (
    .opcode(opcode),
    .funct3(funct3),
    .zero(zero),
    .reg_write(reg_write),
    .mem_write(mem_write),
    .alu_src(alu_src),
    .ALUOp(ALUOp),
    .imm_sel(imm_sel),
    .wb_sel(wb_sel),
    .pc_sel(pc_sel)
);

localparam OPC_RTYPE  = 7'b0110011,
           OPC_ITYPE  = 7'b0010011,
           OPC_LOAD   = 7'b0000011,
           OPC_STORE  = 7'b0100011,
           OPC_BRANCH = 7'b1100011,
           OPC_JAL    = 7'b1101111,
           OPC_JALR   = 7'b1100111;

localparam OP_ADD = 2'b00, OP_SUB = 2'b01, OP_RTYPE = 2'b10, OP_ITYPE = 2'b11;
localparam IMM_I = 2'b00, IMM_S = 2'b01, IMM_B = 2'b10, IMM_J = 2'b11;
localparam WB_ALU = 2'b00, WB_MEM = 2'b01, WB_PC4 = 2'b10;
localparam PC_PLUS4 = 2'b00, PC_REL = 2'b01, PC_JALR = 2'b10;

// expected value meaning "don't care for this instruction"
localparam       X1 = 1'bx;
localparam [1:0] X2 = 2'bxx;

integer pass_count, fail_count;
integer i, k;

// drive one instruction's fields and compare every output that matters
task check;
    input [6:0] opc;
    input [2:0] f3;
    input z;
    input e_reg_write;
    input e_mem_write;
    input e_alu_src;
    input [1:0] e_ALUOp;
    input [1:0] e_imm_sel;
    input [1:0] e_wb_sel;
    input [1:0] e_pc_sel;
    input [8*16-1:0] name;
    begin
        opcode = opc; funct3 = f3; zero = z;
        #10;
        // write enables and pc_sel are never don't-care
        if (reg_write === e_reg_write &&
            mem_write === e_mem_write &&
            pc_sel    === e_pc_sel &&
            (e_alu_src === X1 || alu_src === e_alu_src) &&
            (e_ALUOp   === X2 || ALUOp   === e_ALUOp) &&
            (e_imm_sel === X2 || imm_sel === e_imm_sel) &&
            (e_wb_sel  === X2 || wb_sel  === e_wb_sel)) begin
            $display("PASS: %s", name);
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: %s  opcode=%b funct3=%b zero=%b", name, opc, f3, z);
            $display("      expected rw=%b mw=%b src=%b ALUOp=%b imm=%b wb=%b pc=%b",
                     e_reg_write, e_mem_write, e_alu_src, e_ALUOp,
                     e_imm_sel, e_wb_sel, e_pc_sel);
            $display("      got      rw=%b mw=%b src=%b ALUOp=%b imm=%b wb=%b pc=%b",
                     reg_write, mem_write, alu_src, ALUOp, imm_sel, wb_sel, pc_sel);
            fail_count = fail_count + 1;
        end
    end
endtask

initial begin
    pass_count = 0;
    fail_count = 0;

    //    opcode      f3      z     rw    mw    src   ALUOp     imm    wb      pc
    // R-type: every funct3 and both zero values must give the same controls
    for (i = 0; i < 8; i = i + 1) begin
        check(OPC_RTYPE, i[2:0], 1'b0, 1'b1, 1'b0, 1'b0, OP_RTYPE, X2, WB_ALU, PC_PLUS4, "R-TYPE z=0");
        check(OPC_RTYPE, i[2:0], 1'b1, 1'b1, 1'b0, 1'b0, OP_RTYPE, X2, WB_ALU, PC_PLUS4, "R-TYPE z=1");
    end

    // I-type arithmetic
    check(OPC_ITYPE, 3'b000, 1'b0, 1'b1, 1'b0, 1'b1, OP_ITYPE, IMM_I, WB_ALU, PC_PLUS4, "ADDI");
    check(OPC_ITYPE, 3'b111, 1'b0, 1'b1, 1'b0, 1'b1, OP_ITYPE, IMM_I, WB_ALU, PC_PLUS4, "ANDI");
    check(OPC_ITYPE, 3'b110, 1'b1, 1'b1, 1'b0, 1'b1, OP_ITYPE, IMM_I, WB_ALU, PC_PLUS4, "ORI zero=1");

    // load and store
    check(OPC_LOAD,  3'b010, 1'b0, 1'b1, 1'b0, 1'b1, OP_ADD, IMM_I, WB_MEM, PC_PLUS4, "LW");
    check(OPC_LOAD,  3'b010, 1'b1, 1'b1, 1'b0, 1'b1, OP_ADD, IMM_I, WB_MEM, PC_PLUS4, "LW zero=1");
    check(OPC_STORE, 3'b010, 1'b0, 1'b0, 1'b1, 1'b1, OP_ADD, IMM_S, X2,     PC_PLUS4, "SW");
    check(OPC_STORE, 3'b010, 1'b1, 1'b0, 1'b1, 1'b1, OP_ADD, IMM_S, X2,     PC_PLUS4, "SW zero=1");

    // branches: taken and not taken
    check(OPC_BRANCH, 3'b000, 1'b1, 1'b0, 1'b0, 1'b0, OP_SUB, IMM_B, X2, PC_REL,   "BEQ taken");
    check(OPC_BRANCH, 3'b000, 1'b0, 1'b0, 1'b0, 1'b0, OP_SUB, IMM_B, X2, PC_PLUS4, "BEQ not taken");
    check(OPC_BRANCH, 3'b001, 1'b0, 1'b0, 1'b0, 1'b0, OP_SUB, IMM_B, X2, PC_REL,   "BNE taken");
    check(OPC_BRANCH, 3'b001, 1'b1, 1'b0, 1'b0, 1'b0, OP_SUB, IMM_B, X2, PC_PLUS4, "BNE not taken");

    // unsupported branch funct3 values are never taken
    for (i = 2; i < 8; i = i + 1) begin
        check(OPC_BRANCH, i[2:0], 1'b0, 1'b0, 1'b0, 1'b0, OP_SUB, IMM_B, X2, PC_PLUS4, "BR UNSUPP z=0");
        check(OPC_BRANCH, i[2:0], 1'b1, 1'b0, 1'b0, 1'b0, OP_SUB, IMM_B, X2, PC_PLUS4, "BR UNSUPP z=1");
    end

    // jumps: always taken, whatever zero is
    check(OPC_JAL,  3'b000, 1'b0, 1'b1, 1'b0, X1, OP_ADD, IMM_J, WB_PC4, PC_REL,  "JAL");
    check(OPC_JAL,  3'b111, 1'b1, 1'b1, 1'b0, X1, OP_ADD, IMM_J, WB_PC4, PC_REL,  "JAL zero=1");
    check(OPC_JALR, 3'b000, 1'b0, 1'b1, 1'b0, X1, OP_ADD, IMM_I, WB_PC4, PC_JALR, "JALR");
    check(OPC_JALR, 3'b000, 1'b1, 1'b1, 1'b0, X1, OP_ADD, IMM_I, WB_PC4, PC_JALR, "JALR zero=1");

    // every other opcode must not write anything or redirect the PC
    for (k = 0; k < 128; k = k + 1) begin
        if (k[6:0] != OPC_RTYPE && k[6:0] != OPC_ITYPE && k[6:0] != OPC_LOAD &&
            k[6:0] != OPC_STORE && k[6:0] != OPC_BRANCH && k[6:0] != OPC_JAL &&
            k[6:0] != OPC_JALR)
            check(k[6:0], 3'b000, 1'b1, 1'b0, 1'b0, X1, X2, X2, X2, PC_PLUS4, "UNSUPPORTED OPC");
    end

    // before the first reset the PC is X, so the instruction is X too
    check(7'bx, 3'bx, 1'bx, 1'b0, 1'b0, X1, X2, X2, X2, PC_PLUS4, "X OPCODE");

    $display("%0d passed, %0d failed", pass_count, fail_count);
    $finish;
end

endmodule