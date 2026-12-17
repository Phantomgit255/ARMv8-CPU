`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/17/2026 02:16:28 PM
// Design Name: 
// Module Name: tb_mul_unit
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

    integer test_count;
    integer pass_count;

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

    // 10 ns clock period
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk;
    end

    task run_test;
        input [63:0] a;
        input [63:0] b;
        input [63:0] expected;

        integer cycles;

        begin
            test_count = test_count + 1;
            cycles = 0;

            @(negedge Clk);
            operand_a = a;
            operand_b = b;
            start = 1;

            @(negedge Clk);
            start = 0;

            while ((done !== 1'b1) && (cycles < 70)) begin
                @(posedge Clk);
                #1;
                cycles = cycles + 1;
            end

            if (done === 1'b1 && result === expected) begin
                pass_count = pass_count + 1;
                $display("PASS Test %0d: A=%h B=%h Result=%h Cycles=%0d",
                         test_count, a, b, result, cycles);
            end
            else begin
                $display("FAIL Test %0d: A=%h B=%h", test_count, a, b);
                $display("     Expected=%h Got=%h Done=%b",
                         expected, result, done);
            end
        end
    endtask

    initial begin
        reset = 1;
        start = 0;
        operand_a = 0;
        operand_b = 0;
        test_count = 0;
        pass_count = 0;

        repeat (3) @(posedge Clk);
        @(negedge Clk);
        reset = 0;

        // Basic multiplication
        run_test(64'd5, 64'd3, 64'd15);

        // Multiplication by zero
        run_test(64'd12345, 64'd0, 64'd0);

        // Multiplication by one
        run_test(64'd987654321, 64'd1, 64'd987654321);

        // Check upper-bit truncation
        run_test(64'hFFFFFFFFFFFFFFFF, 64'd2,
                 64'hFFFFFFFFFFFFFFFE);

        // Check a shifted operand
        run_test(64'h123456789ABCDEF0, 64'h10,
                 64'h23456789ABCDEF00);

        // Check overflow beyond 64 bits
        run_test(64'h8000000000000000, 64'd2,
                 64'h0000000000000000);

        // Maximum unsigned operands
        run_test(64'hFFFFFFFFFFFFFFFF,
                 64'hFFFFFFFFFFFFFFFF,
                 64'h0000000000000001);

        $display("\n========== MULTIPLIER TEST SUMMARY ==========");
        $display("Passed: %0d / %0d", pass_count, test_count);

        if (pass_count == test_count)
            $display("ALL MULTIPLIER TESTS PASSED");
        else
            $display("MULTIPLIER TESTS FAILED");

        $finish;
    end

endmodule
