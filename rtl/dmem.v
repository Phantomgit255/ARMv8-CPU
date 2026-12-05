`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/05/2026 04:32:55 PM
// Design Name: 
// Module Name: dmem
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


module dmem #(
    parameter N = 8)(
    input Clk,
    input [63:0] Addr,
    input [63:0] WriteData,
    input MemRead,
    input MemWrite,
    output [63:0] ReadData
    );
    
    reg[63:0] mem[0:(1<<N)-1];
    integer i; 
    initial
        for(i=0; i<(1<<N); i=i+1)
            mem[i] = 64'd0;
    always@(posedge Clk)
        if(MemWrite)
            mem[Addr[N+2:3]] <= WriteData;
    assign ReadData = MemRead ? mem[Addr[N+2:3]]: 64'd0;
endmodule
