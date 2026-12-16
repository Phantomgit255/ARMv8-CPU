`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/05/2026 02:36:48 PM
// Design Name: 
// Module Name: signext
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

`define Itype 3'b000
`define Dtype 3'b001
`define CBtype 3'b010
`define Btype 3'b011
`define MOVZtype 3'b100
module signext(
    output reg [63:0] SignExOut,
    input [25:0] Instruction,
    input [2:0] SignOp);
 always@(*) begin
    case(SignOp)
    //{{nuber_of_copies{sign_bit}}, original_bits}
        `Itype: begin
            SignExOut = {52'b0,Instruction[21:10]};
            end
         `Dtype: begin
            SignExOut = {{55{Instruction[20]}}, Instruction[20:12]};
           end
          `CBtype: begin
            SignExOut = {{43{Instruction[23]}}, Instruction[23:5], 2'b00};
           end
          `Btype: begin
            SignExOut = {{36{Instruction[25]}}, Instruction[25:0], 2'b00};
           end
          `MOVZtype:begin
            SignExOut = {48'b0, Instruction[20:5]}<<{Instruction[22:21], 4'b0000};
            end
           3'b101: begin
    SignExOut = {49'b0, Instruction[21:10], 3'b000};
end
           default: begin 
            SignExOut = 64'b0;
           end
          endcase
         end
 
endmodule
