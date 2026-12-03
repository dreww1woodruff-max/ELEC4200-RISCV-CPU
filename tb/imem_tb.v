`timescale 1ns/1ps

module imem_tb;
reg [31:0] addr;
wire [31:0] instr;
wire [31:0] instr_empty;

// loaded from tb/imem_test.hex (run vvp from the project root so the path resolves)
imem #(.INIT_FILE("tb/imem_test.hex")) DUT (
    .addr(addr),
    .instr(instr)
);

// no INIT_FILE: every word should be the NOP fill
imem DUT_EMPTY (
    .addr(addr),
    .instr(instr_empty)
);

integer pass_count, fail_count;

// set the address, wait, and compare the instruction against the expected value
task check;
    input [31:0] a;
    input [31:0] exp;
    input [8*16-1:0] name;
    begin
        addr = a;
        #1;
        if (exp === instr) begin
            $display("PASS: %s  addr=%08h instr=%08h", name, a, instr);
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: %s  addr=%08h expected=%08h got=%08h", name, a, exp, instr);
            fail_count = fail_count + 1;
        end
    end
endtask

// no program loaded
task check_empty;
    input [31:0] a;
    input [31:0] exp;
    input [8*16-1:0] name;
    begin
        addr = a;
        #1;
        if (exp === instr_empty) begin
            $display("PASS: %s  addr=%08h instr=%08h", name, a, instr_empty);
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: %s  addr=%08h expected=%08h got=%08h", name, a, exp, instr_empty);
            fail_count = fail_count + 1;
        end
    end
endtask

initial begin
    pass_count = 0;
    fail_count = 0;
    addr = 0;

    // program words from the hex file (encodings match docs/isa.md worked examples)
    check(32'h0,   32'h00A00293, "WORD 0 ADDI");
    check(32'h4,   32'h006283B3, "WORD 1 ADD");
    check(32'h8,   32'h0062A423, "WORD 2 SW");
    check(32'hC,   32'h005000EF, "WORD 3 JAL");

    // a word the file did not set reads as NOP
    check(32'h10,  32'h00000013, "UNSET = NOP");
    check(32'h200, 32'h00000013, "MIDDLE = NOP");

    // last word in memory (DEPTH = 256, byte address 0x3FC)
    check(32'h3FC, 32'h0000006F, "LAST WORD");

    // addr[1:0] is ignored, so any byte offset inside a word returns that word
    check(32'h1,   32'h00A00293, "OFFSET 1");
    check(32'h2,   32'h00A00293, "OFFSET 2");
    check(32'h3,   32'h00A00293, "OFFSET 3");
    check(32'h5,   32'h006283B3, "WORD 1 OFFSET");

    // addresses past the end wrap (upper bits ignored): 0x400 is word 0 again
    check(32'h400, 32'h00A00293, "WRAP");

    // read is combinational: changing addr changes instr with no clock
    addr = 32'h0; #1;
    addr = 32'h8; #1;
    if (instr === 32'h0062A423) begin
        $display("PASS: COMBINATIONAL");
        pass_count = pass_count + 1;
    end else begin
        $display("FAIL: COMBINATIONAL got=%08h", instr);
        fail_count = fail_count + 1;
    end

    // instance with no program is all NOPs
    check_empty(32'h0,   32'h00000013, "EMPTY WORD 0");
    check_empty(32'h3FC, 32'h00000013, "EMPTY LAST");

    $display("%0d passed, %0d failed", pass_count, fail_count);
    $finish;
end

endmodule