`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/05/2026 02:50:12 PM
// Design Name: 
// Module Name: NextPC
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


module NextPC(
    output reg [63:0] NextPC,
    input [63:0] CurrentPC,
    input [63:0] SignExtImm64,
    input Branch,
    input ALUZero,
    input Uncondbranch
    );
always@(*)begin
    if((Branch&ALUZero)|Uncondbranch)
        NextPC = CurrentPC+SignExtImm64;
    else
        NextPC = CurrentPC+ 64'd4;
end
endmodule
