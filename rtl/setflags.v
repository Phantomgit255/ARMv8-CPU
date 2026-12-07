`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/06/2026 04:42:28 PM
// Design Name: 
// Module Name: setflags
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


module setflags(
    input Clk,
    input Setflags,
    input [3:0] FlagsIn,
    output reg[3:0] Flags
    );
    initial Flags = 4'b0000;
    always @(posedge Clk)
        if(Setflags) Flags<=FlagsIn;
endmodule
