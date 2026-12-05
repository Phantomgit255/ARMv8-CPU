`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/05/2026 02:12:29 PM
// Design Name: 
// Module Name: alu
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

`define AND 4'b0000
`define OR 4'b0001
`define ADD 4'b0010
`define SUB 4'b0110 
`define PassB 4'b0111
`define EOR 4'b0011
module alu(
    output reg[63:0] BusW,
    input [63:0] BusA,
    input [63:0] BusB,
    input [3:0] ALUCtrl,
    output Zero
    );
always @(*) begin
    case(ALUCtrl)
        `AND:BusW = BusA&BusB;
        `OR:BusW = BusA|BusB;
        `ADD:BusW = BusA+BusB;
        `SUB:BusW = BusA-BusB;
        `PassB:BusW = BusB;
        `EOR:BusW = BusA^BusB;
        default:BusW = 64'b0;
     endcase
    end
 assign Zero = (BusW == 64'b0);
endmodule
