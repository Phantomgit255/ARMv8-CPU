`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/18/2026 03:50:23 PM
// Design Name: 
// Module Name: tb_div_unit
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


module tb_div_unit;

    reg Clk;
    reg reset;
    reg start;

    reg [63:0] dividend;
    reg [63:0] divisor;
    reg is_signed;

    wire busy;
    wire done;
    wire [63:0] quotient;
    wire [63:0] remainder;

    integer test_num;
    integer timeout_count;
    integer pass_count;
    integer fail_count;

    // Instantiate divider
    div_unit DUT (
        .Clk(Clk),
        .reset(reset),
        .start(start),
        .dividend(dividend),
        .divisor(divisor),
        .is_signed(is_signed),
        .busy(busy),
        .done(done),
        .quotient(quotient),
        .remainder(remainder)
    );

    // Clock: 10 ns period
    always #5 Clk = ~Clk;

    // Self-checking division test
    task run_test;

        input [63:0] test_dividend;
        input [63:0] test_divisor;
        input test_signed;
        input [63:0] expected_quotient;
        input [63:0] expected_remainder;

        begin

            // Wait until previous operation has completed
            wait(done == 1'b0);

            // Apply inputs
            @(negedge Clk);

            dividend = test_dividend;
            divisor = test_divisor;
            is_signed = test_signed;
            start = 1'b1;

            @(negedge Clk);
            start = 1'b0;

            // Wait for completion
            timeout_count = 0;

            while ((done !== 1'b1) && (timeout_count < 100)) begin
                @(posedge Clk);
                #1;
                timeout_count = timeout_count + 1;
            end

            // Check results
            if (done !== 1'b1) begin

                $display("FAIL Test %0d: TIMEOUT", test_num);
                fail_count = fail_count + 1;

            end

            else if ((quotient === expected_quotient) &&
                     (remainder === expected_remainder)) begin

                $display("PASS Test %0d", test_num);
                $display("  Quotient  = %h", quotient);
                $display("  Remainder = %h", remainder);
                $display("  Completion cycles = %0d", timeout_count);

                pass_count = pass_count + 1;

            end

            else begin

                $display("FAIL Test %0d", test_num);
                $display("  Dividend          = %h", test_dividend);
                $display("  Divisor           = %h", test_divisor);
                $display("  Signed            = %b", test_signed);
                $display("  Expected Quotient = %h", expected_quotient);
                $display("  Actual Quotient   = %h", quotient);
                $display("  Expected Remainder= %h", expected_remainder);
                $display("  Actual Remainder  = %h", remainder);

                fail_count = fail_count + 1;

            end

            test_num = test_num + 1;

        end

    endtask


    initial begin

        Clk = 0;
        reset = 1;
        start = 0;

        dividend = 0;
        divisor = 0;
        is_signed = 0;

        test_num = 1;
        pass_count = 0;
        fail_count = 0;

        // Reset divider
        #20;
        reset = 0;

        // ==========================================
        // UNSIGNED DIVISION TESTS
        // ==========================================

        $display("\n========== UNSIGNED DIVISION TESTS ==========");

        // 100 / 7 = 14 remainder 2
        run_test(64'd100, 64'd7, 1'b0,
                 64'd14, 64'd2);

        // 700 / 7 = 100 remainder 0
        run_test(64'd700, 64'd7, 1'b0,
                 64'd100, 64'd0);

        // Dividend smaller than divisor
        // 5 / 7 = 0 remainder 5
        run_test(64'd5, 64'd7, 1'b0,
                 64'd0, 64'd5);

        // Zero dividend
        run_test(64'd0, 64'd7, 1'b0,
                 64'd0, 64'd0);

        // Maximum unsigned value divided by 1
        run_test(64'hFFFFFFFFFFFFFFFF, 64'd1, 1'b0,
                 64'hFFFFFFFFFFFFFFFF, 64'd0);

        // Maximum unsigned value divided by 3
        run_test(64'hFFFFFFFFFFFFFFFF, 64'd3, 1'b0,
                 64'h5555555555555555, 64'd0);


        // ==========================================
        // SIGNED DIVISION TESTS
        // ==========================================

        $display("\n========== SIGNED DIVISION TESTS ==========");

        // -100 / 7 = -14 remainder -2
        run_test(64'hFFFFFFFFFFFFFF9C, 64'd7, 1'b1,
                 64'hFFFFFFFFFFFFFFF2,
                 64'hFFFFFFFFFFFFFFFE);

        // 100 / -7 = -14 remainder 2
        run_test(64'd100, 64'hFFFFFFFFFFFFFFF9, 1'b1,
                 64'hFFFFFFFFFFFFFFF2, 64'd2);

        // -100 / -7 = 14 remainder -2
        run_test(64'hFFFFFFFFFFFFFF9C,
                 64'hFFFFFFFFFFFFFFF9, 1'b1,
                 64'd14,
                 64'hFFFFFFFFFFFFFFFE);

        // INT_MIN / -1
        run_test(64'h8000000000000000,
                 64'hFFFFFFFFFFFFFFFF, 1'b1,
                 64'h8000000000000000, 64'd0);


        // ==========================================
        // DIVISION BY ZERO
        // ==========================================

        $display("\n========== DIVISION BY ZERO TEST ==========");

        run_test(64'd100, 64'd0, 1'b0,
                 64'd0, 64'd0);


        // ==========================================
        // FINAL RESULTS
        // ==========================================

        $display("\n========== TEST SUMMARY ==========");
        $display("Total Tests = %0d", pass_count + fail_count);
        $display("Passed      = %0d", pass_count);
        $display("Failed      = %0d", fail_count);
        $display("=================================");

        if (fail_count == 0)
            $display("ALL DIVIDER TESTS PASSED!");
        else
            $display("DIVIDER TESTS FAILED!");

        $finish;

    end

endmodule
