`timescale 1ns/1ps

module dmem_tb;
reg clk;
reg mem_write;
reg [31:0] addr, write_data;
wire [31:0] read_data;

dmem DUT (
    .clk(clk),
    .mem_write(mem_write),
    .addr(addr),
    .write_data(write_data),
    .read_data(read_data)
);

initial clk = 0;
always #5 clk = ~clk;

integer pass_count, fail_count;

// drive one write, then wait for the clock edge and deassert mem_write
task write_mem;
    input [31:0] a;
    input [31:0] data;
    input en;
    begin
        addr = a; write_data = data; mem_write = en;
        @(posedge clk);
        #1;
        mem_write = 0;
    end
endtask

// read a word and compare against the expected value
task check;
    input [31:0] a;
    input [31:0] exp;
    input [8*16-1:0] name;
    begin
        addr = a;
        #10;
        if (exp === read_data) begin
            $display("PASS: %s  addr=%08h data=%08h", name, a, read_data);
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: %s  addr=%08h expected=%08h got=%08h", name, a, exp, read_data);
            fail_count = fail_count + 1;
        end
    end
endtask

initial begin
    pass_count = 0;
    fail_count = 0;
    mem_write = 0; addr = 0; write_data = 0;

    // unwritten memory reads 0
    check(32'h0, 32'h0, "INIT ZERO");

    // write then read back
    write_mem(32'h0, 32'hDEADBEEF, 1'b1);
    check(32'h0, 32'hDEADBEEF, "WRITE/READ 0");

    // mem_write = 0 must not change memory
    write_mem(32'h0, 32'h00000001, 1'b0);
    check(32'h0, 32'hDEADBEEF, "WE=0 HOLD");

    // consecutive words are separate (byte addresses 4 apart)
    write_mem(32'h4, 32'h11111111, 1'b1);
    write_mem(32'h8, 32'h22222222, 1'b1);
    check(32'h4, 32'h11111111, "WORD 1");
    check(32'h8, 32'h22222222, "WORD 2");
    check(32'h0, 32'hDEADBEEF, "NO SIDE EFFECT");

    // overwrite an existing word
    write_mem(32'h4, 32'hCAFEF00D, 1'b1);
    check(32'h4, 32'hCAFEF00D, "OVERWRITE");

    // last word in memory (DEPTH = 256, byte address 0x3FC)
    write_mem(32'h3FC, 32'hFFFFFFFF, 1'b1);
    check(32'h3FC, 32'hFFFFFFFF, "LAST WORD");

    // read is combinational: same-cycle read of a word being written returns the old value
    addr = 32'hC; write_data = 32'h12345678; mem_write = 1;
    #1;
    if (read_data === 32'h0) begin
        $display("PASS: OLD VALUE BEFORE EDGE");
        pass_count = pass_count + 1;
    end else begin
        $display("FAIL: OLD VALUE BEFORE EDGE got=%08h", read_data);
        fail_count = fail_count + 1;
    end
    @(posedge clk); #1; mem_write = 0;
    check(32'hC, 32'h12345678, "NEW VALUE AFTER");

    $display("%0d passed, %0d failed", pass_count, fail_count);
    $finish;
end

endmodule