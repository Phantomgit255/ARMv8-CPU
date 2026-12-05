`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/05/2026 03:59:55 PM
// Design Name: 
// Module Name: Imem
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


module Imem#(
    parameter N =8,
    parameter INIT_FILE = "program.hex")
    ( input[63:0] PC,
      output [31:0] instruction)
    ;
    reg [31:0] mem[0:(1<<N)-1];
    integer i;
    initial begin
        for(i=0; i<(1<<N); i=i+1)
            mem[i] = 32'd0;
        $readmemh(INIT_FILE, mem);
    end
    assign instruction = mem[PC[N+1:2]];
endmodule
