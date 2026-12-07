`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/06/2026 04:52:55 PM
// Design Name: 
// Module Name: condcheck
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


module condcheck(
    input [3:0] cond,
    input [3:0] Flags,
    output reg cond_true
    );
    wire N = Flags[3];
    wire Z = Flags[2];
    wire C = Flags[1];
    wire V = Flags[0];
    reg base;
always @(*) begin
    base = 1'b0;
    case(cond[3:1])
        3'b000: base = Z; //EQ/NE
        3'b001: base = C; //CS/HS 
        3'b010: base = N; //MI /PL
        3'b011: base = V; //VS/VC
        3'b100: base = C&~Z; //HI/LS
        3'b101: base = N==V; //GE/LT
        3'b110: base = (N==V)&~Z; //GT /LE
        3'b111: base = 1'b1; //AL/NV
        endcase
       if(cond == 4'b1111)
            cond_true = 1'b0;
       else if (cond[0])
            cond_true = ~base;
       else
            cond_true = base;
  end
    
    
endmodule
