`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/15/2026 04:33:45 PM
// Design Name: 
// Module Name: top_cache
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


module top_cache #(
    parameter MEMORY_SIZE = 4096,
    parameter MEMORY_LATENCY = 5)(
    input wire Clk,
    input wire reset
    );
    
    wire [31:0] instruction;
    wire[63:0] PC;
    wire [63:0] DMemAddr;
    wire[63:0] DMemWriteData;
    wire [63:0] DMemReadData;
    wire DMemRead; 
    wire DMemWrite;
    wire ICacheReady; //tells CPU the requested Instruction is ready
    wire [127:0] ICacheData; //128 bit cache block
    wire ICacheMemRead; //Requests a block from main memory
    wire[63:0] ICacheMemAddr; //Address of the requested blcok
    wire ICacheMemReady; //Indicated the main memory completed the request
    wire [127:0] ICacheMemReadData;
endmodule
