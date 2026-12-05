`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/05/2026 02:25:11 PM
// Design Name: 
// Module Name: regfile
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


module regfile(
    output reg [63:0] BusA,
    output reg [63:0] BusB,
    input wire [63:0] BusW,
    input wire [4:0] RA,
    input wire [4:0] RB,
    input wire [4:0] RW,
    input wire RegWr,
    input wire Clk
    );
    //declares an array of 31 regsiters each 64 bits
    reg[63:0] registers[0:30];
    integer i;
    initial  for(i = 0; i<31; i=i+1) registers[i] = 64'd0;
    //writing
always @(posedge Clk)
        begin
            if(RegWr && (RW!=5'd31))
                registers[RW] <=BusW;
        end
//reading
always@(*)
    begin
        if(RA == 5'd31) BusA = 64'd0;
        else BusA = registers[RA];
    end
always@(*)
    begin
        if(RB == 5'd31) BusB = 64'd0;
        else BusB = registers[RB];
    end
endmodule
