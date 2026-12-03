`timescale 1ns/1ps

module regfile_tb;
reg clk;
reg write_enable;
reg [4:0] rs1_addr, rs2_addr, rd_addr;
reg [31:0] rd_data;
wire [31:0] rs1_data, rs2_data;

regfile DUT (
    .clk(clk),
    .write_enable(write_enable),
    .rs1_addr(rs1_addr),
    .rs2_addr(rs2_addr),
    .rd_addr(rd_addr),
    .rd_data(rd_data),
    .rs1_data(rs1_data),
    .rs2_data(rs2_data)
);

initial clk = 0;
always #5 clk = ~clk;

integer pass_count, fail_count;

// drive one write, then wait for the clock edge and deassert write_enable
task write_reg;
    input [4:0] addr;
    input [31:0] data;
    input en;
    begin
        rd_addr = addr; rd_data = data; write_enable = en;
        @(posedge clk);
        #1;
        write_enable = 0;
    end
endtask

// read both ports and compare against expected values
task check;
    input [4:0] r1, r2;
    input [31:0] exp1, exp2;
    input [8*16-1:0] name;
    begin
        rs1_addr = r1; rs2_addr = r2;
        #10;
        if (exp1 === rs1_data && exp2 === rs2_data) begin
            $display("PASS: %s  rs1=x%0d:%08h rs2=x%0d:%08h",
                     name, r1, rs1_data, r2, rs2_data);
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: %s  rs1=x%0d expected=%08h got=%08h  rs2=x%0d expected=%08h got=%08h",
                     name, r1, exp1, rs1_data, r2, exp2, rs2_data);
            fail_count = fail_count + 1;
        end
    end
endtask

initial begin
    pass_count = 0;
    fail_count = 0;
    write_enable = 0; rd_addr = 0; rd_data = 0; rs1_addr = 0; rs2_addr = 0;

    // write then read back on both ports
    write_reg(5'd5, 32'hDEADBEEF, 1'b1);
    check(5'd5, 5'd5, 32'hDEADBEEF, 32'hDEADBEEF, "WRITE/READ x5");

    // x0 stays zero even when written
    write_reg(5'd0, 32'h11111111, 1'b1);
    check(5'd0, 5'd0, 32'h0, 32'h0, "WRITE x0");

    // write_enable = 0 must not change the register
    write_reg(5'd5, 32'h00000001, 1'b0);
    check(5'd5, 5'd0, 32'hDEADBEEF, 32'h0, "WE=0 HOLD");

    // two different registers read at the same time
    write_reg(5'd3, 32'h00000005, 1'b1);
    write_reg(5'd4, 32'h00000010, 1'b1);
    check(5'd3, 5'd4, 32'h5, 32'h10, "RS1/RS2 INDEP");
    check(5'd4, 5'd3, 32'h10, 32'h5, "RS1/RS2 SWAP");

    // overwrite an existing value
    write_reg(5'd3, 32'hCAFEF00D, 1'b1);
    check(5'd3, 5'd4, 32'hCAFEF00D, 32'h10, "OVERWRITE x3");

    // highest register and all ones
    write_reg(5'd31, 32'hFFFFFFFF, 1'b1);
    check(5'd31, 5'd5, 32'hFFFFFFFF, 32'hDEADBEEF, "WRITE x31");

    // write only changes the target register
    write_reg(5'd10, 32'hA5A5A5A5, 1'b1);
    check(5'd3, 5'd31, 32'hCAFEF00D, 32'hFFFFFFFF, "NO SIDE EFFECT");

    $display("%0d passed, %0d failed", pass_count, fail_count);
    $finish;
end

endmodule