`timescale 1ns/1ps

module alu_control_tb;
reg [1:0] ALUOp;
reg [2:0] funct3;
reg funct7_b5;
wire [3:0] alu_ctrl;

alu_control DUT (
    .ALUOp(ALUOp),
    .funct3(funct3),
    .funct7_b5(funct7_b5),
    .alu_ctrl(alu_ctrl)
);

localparam      OP_ADD = 2'b00, //force add
                OP_SUB = 2'b01, // force subtract/compare
                OP_RTYPE = 2'b10, // decode {funct7_b5, funct3}
                OP_ITYPE = 2'b11; // decode funct3, bit 30 forced to 0

localparam      ADD = 4'b0000,
                SUB = 4'b1000,
                AND = 4'b0111,
                OR  = 4'b0110,
                XOR = 4'b0100,
                SLT = 4'b0010;
                

integer pass_count, fail_count;

task check;
    input [1:0] op;
    input [2:0] f3;
    input       f7b5;
    input [3:0] expected;
    input [8*8-1:0] name;
    begin
        ALUOp = op; funct3 = f3; funct7_b5 = f7b5;
        #10;
        if (expected === alu_ctrl) begin
            $display("PASS: %s  ALUOp=%b funct3=%b b30=%b alu_ctrl=%b",
                     name, ALUOp, funct3, funct7_b5, alu_ctrl);
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: %s  ALUOp=%b funct3=%b b30=%b expected=%b, got=%b",
                     name, ALUOp, funct3, funct7_b5, expected, alu_ctrl);
            fail_count = fail_count + 1;
        end
    end
endtask

initial begin
    pass_count = 0;
    fail_count = 0;

    // R-type
    check(OP_RTYPE, 3'b000, 1'b0, ADD, "ADD");
    check(OP_RTYPE, 3'b000, 1'b1, SUB, "SUB");
    check(OP_RTYPE, 3'b111, 1'b0, AND, "AND");
    check(OP_RTYPE, 3'b110, 1'b0, OR,  "OR");
    check(OP_RTYPE, 3'b100, 1'b0, XOR, "XOR");
    check(OP_RTYPE, 3'b010, 1'b0, SLT, "SLT");

    // I-type arithmetic
    check(OP_ITYPE, 3'b000, 1'b0, ADD, "ADDI");
    check(OP_ITYPE, 3'b111, 1'b0, AND, "ANDI");
    check(OP_ITYPE, 3'b110, 1'b0, OR,  "ORI");

    // bit 30 set (negative immediate) must be ignored
    check(OP_ITYPE, 3'b000, 1'b1, ADD, "ADDI b30");
    check(OP_ITYPE, 3'b111, 1'b1, AND, "ANDI b30");

    // forced ADD: loads, stores, jumps
    check(OP_ADD, 3'b010, 1'b0, ADD, "LW");
    check(OP_ADD, 3'b010, 1'b0, ADD, "SW");
    check(OP_ADD, 3'b000, 1'b0, ADD, "JALR");
    check(OP_ADD, 3'b111, 1'b1, ADD, "JAL");

    // forced ADD/SUB ignore the function fields
    check(OP_ADD, 3'b111, 1'b1, ADD, "ADD any");
    check(OP_SUB, 3'b000, 1'b0, SUB, "SUB f=0");
    check(OP_SUB, 3'b111, 1'b1, SUB, "SUB f=1");

    $display("%0d passed, %0d failed", pass_count, fail_count);
    $finish;
end
endmodule