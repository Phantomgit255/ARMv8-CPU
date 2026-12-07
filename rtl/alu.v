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
`define LSL 4'b1000
`define LSR 4'b1001
`define ASR 4'b1010
`define MUL 4'b1011
`define UDIV 4'b1100
`define SDIV 4'b1101
module alu(
    output reg[63:0] BusW,
    input [63:0] BusA,
    input [63:0] BusB,
    input [3:0] ALUCtrl,
    output Zero,
    output Neg,
    output reg Carry,
    output reg Overflow
    );
    wire[64:0] add_ext = {1'b0, BusA} + {1'b0, BusB};
    wire[64:0] sub_ext = {1'b0, BusA} + {1'b0, ~BusB} + 65'b1;
always @(*) begin
    case(ALUCtrl)
        `AND:BusW = BusA&BusB;
        `OR:BusW = BusA|BusB;
        `ADD:BusW = BusA+BusB;
        `SUB:BusW = BusA-BusB;
        `PassB:BusW = BusB;
        `EOR:BusW = BusA^BusB;
        `LSL: BusW = BusA<<BusB[5:0];
        `LSR: BusW = BusA>>BusB[5:0];
        `ASR: BusW = $signed(BusA) >>> BusB[5:0];
        `MUL: BusW = BusA*BusB;
        `UDIV: begin
            if(BusB == 64'd0)
                BusW = 64'd0;
            else
                BusW = BusA/BusB;
          end
         `SDIV: begin
            if(BusB == 64'd0)
                BusW = 64'd0;
            else
                BusW = $signed(BusA)/$signed(BusB);
             end
                
        default:BusW = 64'b0;
     endcase
    end
 assign Zero = (BusW == 64'b0);
 assign Neg = BusW[63];
 
 always@(*) begin
    case(ALUCtrl)
        `ADD: begin
            Carry = add_ext[64];
            Overflow = ~(BusA[63]^BusB[63])&(BusA[63]^BusW[63]);
            end
        `SUB: begin
            Carry = sub_ext[64];
            Overflow = (BusA[63]^BusB[63])&(BusA[63]^BusW[63]);
            end
         default: begin
            Carry = 1'b0;
            Overflow = 1'b0;
         end
         endcase
     end
         
endmodule
