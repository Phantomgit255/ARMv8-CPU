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


module top #(
    parameter IMEM_N = 8,
    parameter DMEM_N = 8,
    parameter IMEM_FILE = "C:/Users/praha/OneDrive/Desktop/ARMv8_CPU/tests/programs/program.hex")(
    input Clk,
    input reset,
    output [7:0] debug_pc

    );
    //Connections between the CPU and Instr memory, data memory
    assign debug_pc = PC[9:2];
    wire [63:0] PC;
    wire [31:0] instruction;

    wire [63:0] DMemAddr;
    wire [63:0] DMemWriteData;
    wire [63:0] DMemReadData;
    
    wire DMemRead;
    wire DMemWrite;
    Imem #(.N(IMEM_N), .INIT_FILE(IMEM_FILE)) u_imem(.PC(PC), .instruction(instruction));
    core u_core(.Clk(Clk), .reset(reset), .instruction(instruction), .DMemReadData(DMemReadData), .PC(PC), .DMemAddr(DMemAddr), .DMemWriteData(DMemWriteData), .DMemRead(DMemRead), .DMemWrite(DMemWrite));
    dmem #(.N(DMEM_N)) u_dmem(.Clk(Clk), .Addr(DMemAddr), .WriteData(DMemWriteData), .MemRead(DMemRead), .MemWrite(DMemWrite), .ReadData(DMemReadData)); 
endmodule
