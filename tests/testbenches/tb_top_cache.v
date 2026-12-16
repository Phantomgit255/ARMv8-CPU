`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/16/2026 01:17:44 PM
// Design Name: 
// Module Name: tb_top_cache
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


module tb_top_cache;

    reg Clk;
    reg reset;

    integer cpu_store_count = 0;
    integer memory_write_count = 0;

    reg previous_div_stall;

    top_cache #(
        .MEMORY_SIZE(4096),
        .MEMORY_LATENCY(5),
        .LOAD_PROGRAM(1)
    ) DUT (
        .Clk(Clk),
        .reset(reset)
    );

    // Clock
    always #5 Clk = ~Clk;

    // Reset and simulation duration
    initial begin
        Clk = 1'b0;
        reset = 1'b1;
        previous_div_stall = 1'b0;

        #20;
        reset = 1'b0;

        #5000;

        $display("\n========== SIMULATION TIMEOUT ==========");
        $display("Final PC = %h", DUT.PC);
        $display("========================================");

        // Final memory check
        $display("\n========== FINAL MEMORY CHECK ==========");

        $display("Instruction Block 0 = %h", DUT.MainMemory.memory[0]);
        $display("Data Block 272      = %h", DUT.MainMemory.memory[272]);

        $display("Expected Instruction Block 0 = f90080039b027c23d28000e2d2800c81");
        $display("Expected Data Block 272      = ffffffffffffffe000000000000002bc");

        if (DUT.MainMemory.memory[0] ==
            128'hf90080039b027c23d28000e2d2800c81)
            $display("PASS: Instruction memory remains unchanged.");
        else
            $display("FAIL: Instruction memory was modified.");

        if (DUT.MainMemory.memory[272] ==
            128'hffffffffffffffe000000000000002bc)
            $display("PASS: Data was written to the separate data region.");
        else
            $display("FAIL: Data memory contents do not match.");

        $display("========================================");

        // Write transaction counts
        $display("\n========== WRITE TRANSACTION COUNTS ==========");
        $display("CPU Store Count         = %0d", cpu_store_count);
        $display("Main Memory Write Count = %0d", memory_write_count);
        $display("===============================================");
        
        // I-cache statistics
$display("\n========== I-CACHE STATISTICS ==========");
$display("Accesses = %0d", DUT.ICache.access_count);
$display("Hits     = %0d", DUT.ICache.hit_count);
$display("Misses   = %0d", DUT.ICache.miss_count);

if (DUT.ICache.access_count > 0)
    $display("Hit Rate = %0.2f%%",
        100.0 * DUT.ICache.hit_count / DUT.ICache.access_count);

$display("========================================");

// D-cache statistics
$display("\n========== D-CACHE STATISTICS ==========");
$display("Accesses = %0d", DUT.DCache.access_count);
$display("Hits     = %0d", DUT.DCache.hit_count);
$display("Misses   = %0d", DUT.DCache.miss_count);

if (DUT.DCache.access_count > 0)
    $display("Hit Rate = %0.2f%%",
        100.0 * DUT.DCache.hit_count / DUT.DCache.access_count);

$display("========================================");

        $finish;
    end

    // Display important CPU events
    always @(posedge Clk) begin
        if (reset) begin
            previous_div_stall <= 1'b0;
        end
        else begin

            if (DUT.DMemRead || DUT.DMemWrite ||
                DUT.CPU.branch_taken ||
                (previous_div_stall && !DUT.CPU.div_stall)) begin

                $display(
                    "Time=%0t | PC=%h | Read=%b | Write=%b | Addr=%h | WriteData=%h | DCacheReady=%b | Branch=%b | DivStall=%b",
                    $time,
                    DUT.PC,
                    DUT.DMemRead,
                    DUT.DMemWrite,
                    DUT.DMemAddr,
                    DUT.DMemWriteData,
                    DUT.DCacheReady,
                    DUT.CPU.branch_taken,
                    DUT.CPU.div_stall
                );
            end

            previous_div_stall <= DUT.CPU.div_stall;
        end
    end

    // Display memory instructions in ID and EX stages
    always @(posedge Clk) begin
        if (!reset) begin

            if (DUT.CPU.ID_valid &&
                (DUT.CPU.ID_MemRead || DUT.CPU.ID_MemWrite)) begin

                $display(
                    "ID MEMORY | PC=%h | Instruction=%h | MemRead=%b | MemWrite=%b | Rn=%d | Rm=%d | Immediate=%h | ALUResult=%h",
                    DUT.CPU.ID_PC,
                    DUT.CPU.ID_Instruction,
                    DUT.CPU.ID_MemRead,
                    DUT.CPU.ID_MemWrite,
                    DUT.CPU.ID_Rn,
                    DUT.CPU.ID_Rm,
                    DUT.CPU.ID_Immediate,
                    DUT.CPU.ALU_Result
                );
            end

            if (DUT.CPU.EX_valid &&
                (DUT.CPU.EX_MemRead || DUT.CPU.EX_MemWrite)) begin

                $display(
                    "EX MEMORY | Addr=%h | WriteData=%h | MemRead=%b | MemWrite=%b",
                    DUT.CPU.EX_ALUResult,
                    DUT.CPU.EX_WriteData,
                    DUT.CPU.EX_MemRead,
                    DUT.CPU.EX_MemWrite
                );
            end
        end
    end

    // Count accepted CPU stores and completed memory writes
    always @(posedge Clk) begin
        if (!reset) begin

            if (DUT.DMemWrite && DUT.DCacheReady)
                cpu_store_count = cpu_store_count + 1;

            if (DUT.mem_write_request && DUT.mem_ready)
                memory_write_count = memory_write_count + 1;

        end
    end

endmodule 