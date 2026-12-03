`timescale 1ns/1ps

module pc_tb;
reg clk;
reg reset;
reg [1:0] pc_sel;
reg [31:0] imm;
reg [31:0] rs1_data;
wire [31:0] pc;
wire [31:0] pc_plus4;

pc DUT (
    .clk(clk),
    .reset(reset),
    .pc_sel(pc_sel),
    .imm(imm),
    .rs1_data(rs1_data),
    .pc(pc),
    .pc_plus4(pc_plus4)
);

localparam PC_PLUS4 = 2'b00,
           PC_REL   = 2'b01,
           PC_JALR  = 2'b10;

// 10 ns clock
initial clk = 0;
always #5 clk = ~clk;

integer pass_count, fail_count;

// compare a 32-bit value against the expected one
task check;
    input [31:0] actual;
    input [31:0] expected;
    input [8*24-1:0] name;
    begin
        if (actual === expected) begin
            $display("PASS: %s  value=%08h", name, actual);
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: %s  expected=%08h got=%08h", name, expected, actual);
            fail_count = fail_count + 1;
        end
    end
endtask

// drive the selects, take one rising edge, then let the outputs settle
task step;
    input [1:0] sel;
    input [31:0] i;
    input [31:0] r1;
    begin
        pc_sel = sel; imm = i; rs1_data = r1;
        @(posedge clk);
        #1;
    end
endtask

initial begin
    pass_count = 0;
    fail_count = 0;
    reset = 1; pc_sel = PC_PLUS4; imm = 0; rs1_data = 0;

    // reset: PC is X until the first clock edge, then 0
    @(posedge clk); #1;
    check(pc, 32'h0, "RESET");
    check(pc_plus4, 32'h4, "RESET PLUS4");

    // reset held high overrides pc_sel
    step(PC_REL, 32'h100, 32'h0);
    check(pc, 32'h0, "RESET WINS");

    reset = 0;

    // sequential fetch
    step(PC_PLUS4, 32'h0, 32'h0);
    check(pc, 32'h4, "SEQ 1");
    step(PC_PLUS4, 32'h0, 32'h0);
    check(pc, 32'h8, "SEQ 2");
    check(pc_plus4, 32'hC, "PLUS4 AT 8");

    // imm and rs1 are ignored when pc_sel = PLUS4
    step(PC_PLUS4, 32'h1234, 32'hFFFF0000);
    check(pc, 32'hC, "SEQ IGNORES IMM");

    // PC + imm forward (BEQ/JAL): 0xC + 0x804 = 0x810 (isa.md offset 2052)
    step(PC_REL, 32'h804, 32'h0);
    check(pc, 32'h810, "REL +2052");

    // PC + imm backward: 0x810 - 4 = 0x80C
    step(PC_REL, 32'hFFFFFFFC, 32'h0);
    check(pc, 32'h80C, "REL -4");

    // PC + imm branch to self (offset 0) holds the PC
    step(PC_REL, 32'h0, 32'h0);
    check(pc, 32'h80C, "REL 0 (SELF)");

    // PC + imm ignores rs1
    step(PC_REL, 32'h10, 32'hDEADBEEF);
    check(pc, 32'h81C, "REL IGNORES RS1");

    // JALR: (rs1 + imm) & ~1, absolute target, PC is not part of it
    step(PC_JALR, 32'h8, 32'h100);
    check(pc, 32'h108, "JALR 100+8");

    // JALR clears bit 0 only
    step(PC_JALR, 32'h1, 32'h200);
    check(pc, 32'h200, "JALR CLEARS BIT0");
    step(PC_JALR, 32'h0, 32'h301);
    check(pc, 32'h300, "JALR ODD RS1");

    // JALR negative immediate: 0x400 - 8 = 0x3F8
    step(PC_JALR, 32'hFFFFFFF8, 32'h400);
    check(pc, 32'h3F8, "JALR NEG IMM");

    // JALR return (jr ra): imm = 0, target = rs1
    step(PC_JALR, 32'h0, 32'h20);
    check(pc, 32'h20, "JALR RETURN");

    // unused pc_sel = 11 falls back to PC + 4
    step(2'b11, 32'h50, 32'h50);
    check(pc, 32'h24, "SEL 11 = PLUS4");

    // link value is always the current PC + 4 and updates with PC
    check(pc_plus4, 32'h28, "PLUS4 AFTER SEL 11");

    // wraparound: 0xFFFFFFFC + 4 = 0
    step(PC_JALR, 32'h0, 32'hFFFFFFFC);
    check(pc, 32'hFFFFFFFC, "JALR TO TOP");
    step(PC_PLUS4, 32'h0, 32'h0);
    check(pc, 32'h0, "WRAP TO 0");

    // PC only changes on the clock edge: change inputs mid-cycle, PC must hold
    pc_sel = PC_REL; imm = 32'h40; #2;
    check(pc, 32'h0, "NO CHANGE BEFORE EDGE");
    @(posedge clk); #1;
    check(pc, 32'h40, "UPDATE ON EDGE");

    // reset mid-run returns to 0
    reset = 1;
    @(posedge clk); #1;
    check(pc, 32'h0, "RESET MID-RUN");

    $display("%0d passed, %0d failed", pass_count, fail_count);
    $finish;
end

endmodule