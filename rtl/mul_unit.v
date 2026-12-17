`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/17/2026 02:00:52 PM
// Design Name: 
// Module Name: mul_unit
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


module mul_unit(
    input Clk,
    input reset,
    input start,
    input [63:0] operand_a,
    input [63:0] operand_b,
    output reg busy,
    output reg done,
    output wire [63:0] result
    );
    reg [63:0] multiplicand;
    reg [63:0] multiplier;
    reg [63:0] product;
    reg [63:0] count;
    
    assign result = product;
    always@(posedge Clk) begin
        if(reset) begin
            multiplicand <= 64'd0;
             multiplier   <= 64'd0;
            product      <= 64'd0;
            count        <= 7'd0;
            busy         <= 1'b0;
            done         <= 1'b0;
          end
          else begin
            done <= 1'b0;
            if(start && !busy) begin
                multiplicand <= operand_a;
                multiplier<= operand_b;
                product<=64'd0;
                count<=7'd0;
                busy<=1'b1;
                end
                else if(busy) begin
                    //if (1)
                    if(multiplier[0]) begin
                        product <= product+multiplicand;
                      end
                    multiplicand <= multiplicand << 1;
                    multiplier <= multiplier >> 1;
                    if(count == 7'd63) begin
                        busy <= 1'b0;
                        done <= 1'b1;
                        
                      end
                    count <= count + 1'b1;
                  end
                 end
                 end
                        
                    
endmodule
