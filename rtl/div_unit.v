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
    reg [5:0] count; //how many division steps completed, 64 bits
    reg[63:0] q_reg;
    reg [65:0] r_reg;
    reg neg_q;
    reg neg_r;
    wire        dividend_neg = is_signed & dividend[63];
    wire        divisor_neg  = is_signed & divisor[63];
    wire [63:0] dividend_abs = dividend_neg ? (~dividend + 64'd1) : dividend;
    wire [63:0] divisor_abs  = divisor_neg  ? (~divisor  + 64'd1) : divisor;
    wire[65:0] shifted_rem;
    wire[65:0] divisor_extended;
    wire [65:0] divisor_2;
    wire [65:0] divisor_3;
    //shift the remainder left + the next bit of the dividend
    // let 1101 be our dividend and quotient, 0000 our remainder
    //shifted rem = 00001
    assign shifted_rem = {r_reg[63:0], q_reg[63:62]};
    //Our final shifted remainder is 65 bits so we need the divisor to also be 65 bits
    assign divisor_extended = {2'b00, divisor_reg};
    assign divisor_2 = divisor_extended <<1 ;
    assign divisor_3 = divisor_extended + divisor_2;
    wire [65:0] rem_stage1;
    wire [65:0] rem_stage2;
    wire [65:0] rem_stage3;
    wire [1:0] quotient_digit;
    assign rem_stage1 = shifted_rem - divisor_extended;
    assign rem_stage2 = shifted_rem - divisor_2;
    assign rem_stage3 = shifted_rem - divisor_3;
    assign quotient_digit = (shifted_rem >= divisor_3) ? 2'd3 : (shifted_rem >= divisor_2) ? 2'd2 :(shifted_rem >= divisor_extended) ? 2'd1 :
    2'd0;
    reg [65:0] selected_remainder;

always @(*) begin
    case (quotient_digit)
        2'd3: selected_remainder = rem_stage3;
        2'd2: selected_remainder = rem_stage2;
        2'd1: selected_remainder = rem_stage1;
        default: selected_remainder = shifted_rem;
    endcase
end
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

    r_reg <= selected_remainder;
    q_reg <= {q_reg[61:0], quotient_digit};
    if(count == 6'd31) begin
        busy <= 0;
        done <= 1;
    end
 count <= count + 6'd1;

end
           end
        end
    assign quotient  = neg_q ? (~q_reg + 64'd1) : q_reg;
    assign remainder = neg_r ? (~r_reg[63:0] + 64'd1) : r_reg[63:0];
endmodule
