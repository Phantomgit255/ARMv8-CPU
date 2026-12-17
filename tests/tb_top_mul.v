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

module tb_top_mul;

    reg Clk;
    reg reset;

    wire [63:0] debug_pc;
    wire [31:0] debug_instruction;
    wire [63:0] debug_dmem_addr;
    wire [63:0] debug_dmem_wdata;
    wire [63:0] debug_dmem_rdata;
    wire debug_dmem_read;
    wire debug_dmem_write;

    integer errors;

    top_cache uut (
        .Clk(Clk),
        .reset(reset),
        .debug_pc(debug_pc),
        .debug_instruction(debug_instruction),
        .debug_dmem_addr(debug_dmem_addr),
        .debug_dmem_wdata(debug_dmem_wdata),
        .debug_dmem_rdata(debug_dmem_rdata),
        .debug_dmem_read(debug_dmem_read),
        .debug_dmem_write(debug_dmem_write)
    );

    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk;
    end

    initial begin
        reset = 1;
        errors = 0;

        #20;
        reset = 0;

        // Allow both multiplications and all memory stores to complete.
        #10000;

        $display("\n========== MULTIPLIER INTEGRATION TEST ==========");

        // Physical data memory block 272: addresses 0x100 and 0x108
        if (uut.MainMemory.memory[272][63:0] == 64'd700)
            $display("PASS: X3 * X2 stored correctly = 700");
        else begin
            $display("FAIL: First multiplication = %0d",
                     uut.MainMemory.memory[272][63:0]);
            errors = errors + 1;
        end

        if (uut.MainMemory.memory[272][127:64] == 64'd800)
            $display("PASS: Dependent ADD after first MUL = 800");
        else begin
            $display("FAIL: First dependent ADD = %0d",
                     uut.MainMemory.memory[272][127:64]);
            errors = errors + 1;
        end

        // Physical data memory block 273: addresses 0x110 and 0x118
        if (uut.MainMemory.memory[273][63:0] == 64'd700)
            $display("PASS: Second multiplication = 700");
        else begin
            $display("FAIL: Second multiplication = %0d",
                     uut.MainMemory.memory[273][63:0]);
            errors = errors + 1;
        end

        if (uut.MainMemory.memory[273][127:64] == 64'd800)
            $display("PASS: Dependent ADD after second MUL = 800");
        else begin
            $display("FAIL: Second dependent ADD = %0d",
                     uut.MainMemory.memory[273][127:64]);
            errors = errors + 1;
        end

        $display("\n========== TEST SUMMARY ==========");

        if (errors == 0)
            $display("ALL MULTIPLIER INTEGRATION TESTS PASSED");
        else
            $display("TEST FAILED: %0d errors", errors);

        $display("Final PC = %h", debug_pc);

        $finish;
    end

endmodule

