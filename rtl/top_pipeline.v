`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/12/2026 04:52:07 PM
// Design Name: 
// Module Name: top_pipeline
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////



`timescale 1ns / 1ps

module top_pipeline #(
    parameter IMEM_N    = 8,
    parameter DMEM_N    = 8,
    parameter IMEM_FILE = "C:/Users/praha/OneDrive/Desktop/ARMv8_CPU/tests/programs/program.hex"
)(
    input        Clk,
    input        reset,
    output [7:0] debug_pc,
    output reg   debug_sig
);

    wire [63:0] PC, DMemAddr, DMemWriteData, DMemReadData;
    wire [31:0] instruction;
    wire        DMemRead, DMemWrite;

    Imem #(.N(IMEM_N), .INIT_FILE(IMEM_FILE)) u_imem (
        .PC(PC),
        .instruction(instruction)
    );

    core_pipeline u_core_pipeline (
        .Clk(Clk),
        .reset(reset),
        .instruction(instruction),
        .PC(PC),
        .DMemReadData(DMemReadData),
        .DMemAddr(DMemAddr),
        .DMemWriteData(DMemWriteData),
        .DMemRead(DMemRead),
        .DMemWrite(DMemWrite)
    );

    dmem #(.N(DMEM_N)) u_dmem (
        .Clk(Clk),
        .Addr(DMemAddr),
        .WriteData(DMemWriteData),
        .MemRead(DMemRead),
        .MemWrite(DMemWrite),
        .ReadData(DMemReadData)
    );

    assign debug_pc = PC[9:2];

    always @(posedge Clk)
        debug_sig <= ^{PC, DMemAddr, DMemWriteData, DMemReadData};

endmodule
