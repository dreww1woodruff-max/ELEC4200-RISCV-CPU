`timescale 1ns/1ps

module cpu_tb;
reg clk, reset;

// loaded from tb/cpu_test.hex
soc #(.INIT_FILE("tb/cpu_test.hex")) DUT (
    .clk(clk),
    .reset(reset)
);

always #5 clk = ~clk;

integer pass_count, fail_count;

task check;
    input [31:0] got;
    input [31:0] exp;
    input [8*16-1:0] name;
    begin
        if (got === exp) begin
            $display("PASS: %s  value=%08h", name, got);
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: %s  expected=%08h got=%08h", name, exp, got);
            fail_count = fail_count + 1;
        end
    end
endtask

initial begin
    pass_count = 0;
    fail_count = 0;
    clk = 0;


    // hold reset for two rising edges so the reset write block is exercised
    reset = 1;
    repeat (2) @(posedge clk);
    #1;
    check(DUT.pc, 32'h0, "PC AFTER RESET");
    check(DUT.u_cpu.u_regfile.registers[1], 32'hxxxxxxxx, "NO WRITE IN RST");
    @(negedge clk) reset = 0;

    // far more cycles than the program needs, it ends in a jump-to-self
    repeat (100) @(posedge clk);
    #1;

    check(DUT.u_cpu.u_regfile.registers[1],  32'd10,       "ADDI");
    check(DUT.u_cpu.u_regfile.registers[2],  32'hFFFFFFFD, "ADDI NEGATIVE");
    check(DUT.u_cpu.u_regfile.registers[3],  32'd7,        "ADD");
    check(DUT.u_cpu.u_regfile.registers[4],  32'd13,       "SUB");
    check(DUT.u_cpu.u_regfile.registers[5],  32'd8,        "AND");
    check(DUT.u_cpu.u_regfile.registers[6],  32'hFFFFFFFF, "OR");
    check(DUT.u_cpu.u_regfile.registers[7],  32'hFFFFFFF7, "XOR");
    check(DUT.u_cpu.u_regfile.registers[8],  32'd1,        "SLT");
    check(DUT.u_cpu.u_regfile.registers[9],  32'd2,        "ANDI");
    check(DUT.u_cpu.u_regfile.registers[10], 32'd15,       "ORI");
    check(DUT.u_dmem.mem[2],                 32'd13,       "SW");
    check(DUT.u_cpu.u_regfile.registers[11], 32'd13,       "LW");
    check(DUT.u_cpu.u_regfile.registers[12], 32'd10,       "BNE LOOP");
    check(DUT.u_cpu.u_regfile.registers[13], 32'hxxxxxxxx, "SKIPPED CODE");
    check(DUT.u_cpu.u_regfile.registers[14], 32'd1,        "BNE NOT TAKEN");
    check(DUT.u_cpu.u_regfile.registers[15], 32'd1,        "BEQ NOT TAKEN");
    check(DUT.u_cpu.u_regfile.registers[16], 32'h58,       "JAL LINK");
    check(DUT.u_cpu.u_regfile.registers[17], 32'd5,        "JALR TARGET");
    check(DUT.u_cpu.u_regfile.registers[18], 32'h64,       "JALR LINK");
    check(DUT.pc,                            32'h6C,       "HALT LOOP");

    $display("%0d passed, %0d failed", pass_count, fail_count);
    $finish;
end

endmodule