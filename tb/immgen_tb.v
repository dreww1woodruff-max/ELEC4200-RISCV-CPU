`timescale 1ns/1ps

module immgen_tb;
reg [31:0] instr;
reg [1:0] imm_sel;
wire [31:0] imm;

immgen DUT (
    .instr(instr),
    .imm_sel(imm_sel),
    .imm(imm)
);

localparam IMM_I = 2'b00,
           IMM_S = 2'b01,
           IMM_B = 2'b10,
           IMM_J = 2'b11;

integer pass_count, fail_count;

// drive one instruction word and compare imm against the expected value
task check;
    input [1:0] sel;
    input [31:0] word;
    input [31:0] expected;
    input [8*24-1:0] name;
    begin
        imm_sel = sel; instr = word;
        #10;
        if (imm === expected) begin
            $display("PASS: %s  instr=%08h imm=%08h", name, word, imm);
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: %s  instr=%08h expected=%08h got=%08h",
                     name, word, expected, imm);
            fail_count = fail_count + 1;
        end
    end
endtask

initial begin
    pass_count = 0;
    fail_count = 0;
    instr = 0; imm_sel = IMM_I;

    // I-type (ADDI, LW, JALR). The -20xx offsets are the MMIO addresses reached from x0
    check(IMM_I, 32'h00A00293, 32'h0000000A, "ADDI +10");
    check(IMM_I, 32'hFFF00093, 32'hFFFFFFFF, "ADDI -1");
    check(IMM_I, 32'h7FF00093, 32'h000007FF, "ADDI max +2047");
    check(IMM_I, 32'h80002283, 32'hFFFFF800, "LW -2048 (switches)");
    check(IMM_I, 32'h80C02303, 32'hFFFFF80C, "LW -2036 (UART TX)");
    check(IMM_I, 32'h004080E7, 32'h00000004, "JALR +4");

    // S-type (SW): imm is split across instr[31:25] and instr[11:7]
    check(IMM_S, 32'h0062A423, 32'h00000008, "SW +8");
    check(IMM_S, 32'h80602423, 32'hFFFFF808, "SW -2040 (7seg)");
    check(IMM_S, 32'hFE62AFA3, 32'hFFFFFFFF, "SW -1");
    check(IMM_S, 32'h7E62AFA3, 32'h000007FF, "SW max +2047");

    // B-type (BEQ, BNE): 13-bit offset, bit 0 is always 0, imm[11] comes from instr[7]
    check(IMM_B, 32'h00208463, 32'h00000008, "BEQ +8");
    check(IMM_B, 32'hFE209EE3, 32'hFFFFFFFC, "BNE -4");
    check(IMM_B, 32'h002080E3, 32'h00000800, "BEQ +2048 (imm11)");
    check(IMM_B, 32'h7E209FE3, 32'h00000FFE, "BNE max +4094");
    check(IMM_B, 32'h80208063, 32'hFFFFF000, "BEQ min -4096");
    check(IMM_B, 32'hFE419FE3, 32'hFFFFFFFE, "BNE -2");

    // J-type (JAL): 21-bit offset, bit 0 is always 0
    check(IMM_J, 32'h005000EF, 32'h00000804, "JAL +2052 (isa.md)");
    check(IMM_J, 32'hFFDFF06F, 32'hFFFFFFFC, "JAL -4");
    check(IMM_J, 32'h001000EF, 32'h00000800, "JAL +2048 (imm11)");
    check(IMM_J, 32'h000010EF, 32'h00001000, "JAL +4096 (imm12)");
    check(IMM_J, 32'h7FFFF0EF, 32'h000FFFFE, "JAL max +1048574");
    check(IMM_J, 32'h800000EF, 32'hFFF00000, "JAL min -1048576");

    // same word, different imm_sel must pick a different decode (BEQ +8 word)
    check(IMM_I, 32'h00208463, 32'h00000002, "BEQ word as I");
    check(IMM_S, 32'h00208463, 32'h00000008, "BEQ word as S");

    $display("%0d passed, %0d failed", pass_count, fail_count);
    $finish;
end

endmodule