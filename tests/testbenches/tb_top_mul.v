`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/17/2026 03:02:31 PM
// Design Name: 
// Module Name: tb_top_mul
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


module tb_mul_unit;

    reg Clk;
    reg reset;
    reg start;
    reg [63:0] operand_a;
    reg [63:0] operand_b;

    wire busy;
    wire done;
    wire [63:0] result;

    mul_unit uut (
        .Clk(Clk),
        .reset(reset),
        .start(start),
        .operand_a(operand_a),
        .operand_b(operand_b),
        .busy(busy),
        .done(done),
        .result(result)
    );

    always #5 Clk = ~Clk;

    initial begin
        Clk = 0;
        reset = 1;
        start = 0;
        operand_a = 0;
        operand_b = 0;

        #20;
        reset = 0;

        // Test 1: 5 * 7 = 35
        @(negedge Clk);
        operand_a = 64'd5;
        operand_b = 64'd7;
        start = 1;

        @(negedge Clk);
        start = 0;

        wait(done);
        if (result == 64'd35)
            $display("PASS: 5 * 7 = 35");
        else
            $display("FAIL: 5 * 7, got %d", result);

        // Test 2: 100 * 7 = 700
        @(negedge Clk);
        operand_a = 64'd100;
        operand_b = 64'd7;
        start = 1;

        @(negedge Clk);
        start = 0;

        wait(done);
        if (result == 64'd700)
            $display("PASS: 100 * 7 = 700");
        else
            $display("FAIL: 100 * 7, got %d", result);

        // Test 3: low 64 bits of a large product
        @(negedge Clk);
        operand_a = 64'hFFFFFFFFFFFFFFFF;
        operand_b = 64'd2;
        start = 1;

        @(negedge Clk);
        start = 0;

        wait(done);
        if (result == 64'hFFFFFFFFFFFFFFFE)
            $display("PASS: large multiplication");
        else
            $display("FAIL: large multiplication, got %h", result);

        #20;
        $finish;
    end

endmodule
