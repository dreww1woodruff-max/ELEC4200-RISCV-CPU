`timescale 1ns/1ps

// wrapper: CPU + instruction memory + data memory (see docs/interfaces.md)
module soc #(
    parameter IMEM_DEPTH = 256, // instruction words (power of 2)
    parameter DMEM_DEPTH = 256, // data words (power of 2)
    parameter INIT_FILE  = ""   // program hex file, passed to imem
)(
    input clk,
    input reset                 // synchronous, active high
);
    // instruction side
    wire [31:0] pc;
    wire [31:0] instr;

    // data bus: the MMIO decoder goes between these wires and dmem
    wire [31:0] data_addr;
    wire [31:0] data_wdata;
    wire        data_we;
    wire [31:0] data_rdata;

    cpu u_cpu (
        .clk(clk),
        .reset(reset),
        .pc(pc),
        .instr(instr),
        .data_addr(data_addr),
        .data_wdata(data_wdata),
        .data_we(data_we),
        .data_rdata(data_rdata)
    );

    imem #(
        .DEPTH(IMEM_DEPTH),
        .INIT_FILE(INIT_FILE)
    ) u_imem (
        .addr(pc),
        .instr(instr)
    );

    dmem #(
        .DEPTH(DMEM_DEPTH)
    ) u_dmem (
        .clk(clk),
        .mem_write(data_we),
        .addr(data_addr),
        .write_data(data_wdata),
        .read_data(data_rdata)
    );

endmodule