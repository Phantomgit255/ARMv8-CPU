`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/11/2026 03:21:10 PM
// Design Name: 
// Module Name: div_unit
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

//64 bit accepts numbers from 0 to 2^64-1
module div_unit(
    input Clk,
    input reset,
    input start,
    input [63:0] dividend, //(Rn)
    input [63:0] divisor, //Rm
    input is_signed,
    output  reg busy,
    output  reg done,
    output wire [63:0] quotient,
    output  wire [63:0] remainder

    );
    
    //internal wires and registers
    reg [63:0] divisor_reg; //stores divisor
    reg [6:0] count; //how many division steps completed, 64 bits
    reg[63:0] q_reg;
    reg [64:0] r_reg;
    reg neg_q;
    reg neg_r;
    wire        dividend_neg = is_signed & dividend[63];
    wire        divisor_neg  = is_signed & divisor[63];
    wire [63:0] dividend_abs = dividend_neg ? (~dividend + 64'd1) : dividend;
    wire [63:0] divisor_abs  = divisor_neg  ? (~divisor  + 64'd1) : divisor;
    wire[64:0] shifted_rem;
    wire[64:0] divisor_extended;
    //shift the remainder left + the next bit of the dividend
    // let 1101 be our dividend and quotient, 0000 our remainder
    //shifted rem = 00001
    assign shifted_rem = {r_reg[63:0], q_reg[63]};
    //Our final shifted remainder is 65 bits so we need the divisor to also be 65 bits
    assign divisor_extended = {1'b0, divisor_reg};
    //we use non-blocking as its for regsiters in clocked verilog blocks.
    always @(posedge Clk) begin
        if(reset) begin 
            q_reg <= 0; r_reg <= 0; divisor_reg <= 0; count <= 0;
            neg_q <= 0; neg_r <= 0; busy <= 0; done <= 0;
         end
         else begin
            done<=0;
            if(start && !busy && !done) begin
                if(divisor == 64'd0) begin
                     q_reg <= 0; r_reg <= 0;
                    neg_q <= 0; neg_r <= 0;
                    done  <= 1;
                 end
                 else begin
                q_reg<= dividend_abs;
                    r_reg<= 0;
                    divisor_reg <= divisor_abs;
                    neg_q<= dividend_neg ^ divisor_neg;
                    neg_r<= dividend_neg;
                    count<= 0;
                    busy <= 1;
             end
           end
            else if(busy) begin
                if(shifted_rem >= divisor_extended) begin
                    r_reg <= shifted_rem - divisor_extended;
                    q_reg <= {q_reg[62:0], 1'b1};
                 end
                 
                 else begin
                    r_reg <= shifted_rem;
                    q_reg <= {q_reg[62:0],1'b0};
                  end
                  
                  if(count == 7'd63) begin
                    busy<=0;
                    done<=1;
                   end
                   
                   count <= count + 1'b1;
               end
           end
        end
    assign quotient  = neg_q ? (~q_reg + 64'd1) : q_reg;
    assign remainder = neg_r ? (~r_reg + 64'd1) : r_reg;
endmodule
