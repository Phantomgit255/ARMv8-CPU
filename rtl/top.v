`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/07/2026 06:44:37 PM
// Design Name: 
// Module Name: top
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

module top #(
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
        .PC(PC), .instruction(instruction)
    );

    core u_core (
        .Clk(Clk), .reset(reset),
        .instruction(instruction), .DMemReadData(DMemReadData),
        .PC(PC), .DMemAddr(DMemAddr), .DMemWriteData(DMemWriteData),
        .DMemRead(DMemRead), .DMemWrite(DMemWrite)
    );

    dmem #(.N(DMEM_N)) u_dmem (
        .Clk(Clk), .Addr(DMemAddr), .WriteData(DMemWriteData),
        .MemRead(DMemRead), .MemWrite(DMemWrite), .ReadData(DMemReadData)
    );

    assign debug_pc = PC[9:2];

    // Observation tap: one flop that depends on every wide bus, so synthesis keeps the full 64-bit design
    always @(posedge Clk)
        debug_sig <= ^{PC, DMemAddr, DMemWriteData, DMemReadData};
endmodule