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
    integer total_cycles = 0;
    integer retired_instructions = 0;

    integer load_use_stall_cycles = 0;
    integer divider_stall_cycles = 0;
    integer multiplier_stall_cycles = 0;
    integer data_cache_stall_cycles = 0;
    integer branch_count = 0;

    reg previous_branch_taken;
    reg previous_div_stall;

    top_cache #(
        .MEMORY_SIZE(4096),
        .MEMORY_LATENCY(5),
        .LOAD_PROGRAM(1),
        .PROGRAM_FILE("C:/Users/praha/OneDrive/Desktop/ARMv8_CPU/tests/programs/program.hex")
    ) DUT (
        .Clk(Clk),
        .reset(reset)
    );

    // Clock
    always #5 Clk = ~Clk;

    // Reset and benchmark completion
    initial begin
        Clk = 1'b0;
        reset = 1'b1;
        previous_div_stall = 1'b0;
        previous_branch_taken = 1'b0;

        #20;
        reset = 1'b0;

        // Wait for the first taken branch
        wait (branch_count == 1);

        // Allow the pipeline to drain
        repeat (3) @(posedge Clk);
        #1;

        $display("\n========== BENCHMARK COMPLETED ==========");
        $display("Final PC = %h", DUT.PC);
        $display("=========================================");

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

        // CPU performance
        $display("\n========== CPU PERFORMANCE ==========");
        $display("Total Cycles             = %0d", total_cycles);
        $display("Retired Instructions     = %0d", retired_instructions);

        if (retired_instructions > 0) begin
            $display("CPI                      = %0.4f",
                1.0 * total_cycles / retired_instructions);

            $display("IPC                      = %0.4f",
                1.0 * retired_instructions / total_cycles);
        end

        $display("Load-Use Stall Cycles    = %0d", load_use_stall_cycles);
        $display("Divider Stall Cycles     = %0d", divider_stall_cycles);
        $display("Multiplier Stall Cycles  = %0d", multiplier_stall_cycles);
        $display("Data Cache Stall Cycles  = %0d", data_cache_stall_cycles);
        $display("Branches Taken           = %0d", branch_count);
        $display("======================================");

        // Final register values
        $display("\n========== FINAL REGISTER VALUES ==========");
        $display("X1 = %h", DUT.CPU.u_regfile.registers[1]);
        $display("X2 = %h", DUT.CPU.u_regfile.registers[2]);
        $display("X3 = %h", DUT.CPU.u_regfile.registers[3]);
        $display("X4 = %h", DUT.CPU.u_regfile.registers[4]);
        $display("X5 = %h", DUT.CPU.u_regfile.registers[5]);
        $display("X6 = %h", DUT.CPU.u_regfile.registers[6]);
        $display("X7 = %h", DUT.CPU.u_regfile.registers[7]);
        $display("============================================");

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

    // CPU performance counters
    always @(posedge Clk) begin
        if (reset) begin
            total_cycles = 0;
            retired_instructions = 0;

            previous_div_stall <= 1'b0;
            previous_branch_taken <= 1'b0;

            load_use_stall_cycles = 0;
            divider_stall_cycles = 0;
            multiplier_stall_cycles = 0;
            data_cache_stall_cycles = 0;
            branch_count = 0;
        end
        else begin
            total_cycles = total_cycles + 1;

            if (DUT.CPU.WB_valid && !DUT.CPU.data_cache_stall)
                retired_instructions = retired_instructions + 1;

            if (DUT.CPU.load_use_stall)
                load_use_stall_cycles = load_use_stall_cycles + 1;

            if (DUT.CPU.div_stall)
                divider_stall_cycles = divider_stall_cycles + 1;

            if (DUT.CPU.mul_stall)
                multiplier_stall_cycles = multiplier_stall_cycles + 1;

            if (DUT.CPU.data_cache_stall)
                data_cache_stall_cycles = data_cache_stall_cycles + 1;

            // Display every taken branch event
            if (DUT.CPU.branch_taken)
                $display(
                    "BRANCH EVENT | Time=%0t | ID_PC=%h | Instruction=%h",
                    $time,
                    DUT.CPU.ID_PC,
                    DUT.CPU.ID_Instruction
                );

            // Count rising edges of branch_taken
            if (DUT.CPU.branch_taken && !previous_branch_taken)
                branch_count = branch_count + 1;

            previous_branch_taken <= DUT.CPU.branch_taken;
        end
    end

endmodule

