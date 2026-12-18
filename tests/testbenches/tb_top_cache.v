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

    integer pass_count = 0;
    integer fail_count = 0;

    reg previous_branch_taken;
    reg previous_div_stall;

    reg benchmark_done = 1'b0;
    reg test_failed = 1'b0;

    localparam [63:0] HALT_PC = 64'h50;
    localparam [31:0] HALT_INSTRUCTION = 32'h14000000;
    localparam [63:0] EXPECTED_RETIRED = 64'd21;

    localparam [63:0] EXPECTED_X1 = 64'd100;
    localparam [63:0] EXPECTED_X2 = 64'd7;
    localparam [63:0] EXPECTED_X3 = 64'd700;
    localparam [63:0] EXPECTED_X4 = 64'd100;
    localparam [63:0] EXPECTED_X5 = 64'd14;
    localparam [63:0] EXPECTED_X6 = -64'sd100;
    localparam [63:0] EXPECTED_X7 = -64'sd14;

    reg [63:0] measured_cycles;
    reg [63:0] measured_retired;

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


    // Main test sequence
    initial begin

        Clk = 1'b0;
        reset = 1'b1;

        previous_div_stall = 1'b0;
        previous_branch_taken = 1'b0;

        measured_cycles = 64'd0;
        measured_retired = 64'd0;

        #20;
        reset = 1'b0;

        // Wait until the final B . instruction reaches ID
        wait (DUT.CPU.ID_valid &&
              DUT.CPU.ID_PC == HALT_PC &&
              DUT.CPU.ID_Instruction == HALT_INSTRUCTION);

        $display("\n========== HALT INSTRUCTION DETECTED ==========");
        $display("Halt PC = %h", DUT.CPU.ID_PC);
        $display("Instruction = %h", DUT.CPU.ID_Instruction);
        $display("===============================================");

        // Wait until all expected instructions retire
        wait (DUT.CPU.retired_count >= EXPECTED_RETIRED);

        #1;

        // Capture performance measurements before memory drain
        measured_cycles = DUT.CPU.cycle_count;
        measured_retired = DUT.CPU.retired_count;

        benchmark_done = 1'b1;

        $display("\n========== INSTRUCTION EXECUTION COMPLETED ==========");
        $display("Measured Cycles    = %0d", measured_cycles);
        $display("Measured Retired   = %0d", measured_retired);
        $display("=====================================================");

        // Wait for pending write-buffer transactions to finish
        wait (DUT.wb_valid == 1'b0 &&
              DUT.arb_state == 2'b00);

        #1;

        $display("\n========== BENCHMARK COMPLETED ==========");
        $display("Final PC = %h", DUT.PC);
        $display("=========================================");


        // Write transaction counts
        $display("\n========== WRITE TRANSACTION COUNTS ==========");
        $display("CPU Store Count          = %0d", cpu_store_count);
        $display("Main Memory Write Count = %0d", memory_write_count);
        $display("==============================================");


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

        $display("CPU Cycle Counter    = %0d", measured_cycles);
        $display("CPU Retired Counter  = %0d", measured_retired);

        if (measured_retired > 0) begin

            $display("CPI                      = %0.4f",
                1.0 * measured_cycles / measured_retired);

            $display("IPC                      = %0.4f",
                1.0 * measured_retired / measured_cycles);

        end

        $display("Testbench Total Cycles   = %0d", total_cycles);
        $display("Testbench Retired Count  = %0d", retired_instructions);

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


        // Final main memory contents
        $display("\n========== FINAL DATA MEMORY ==========");

        // Data memory starts at physical address MEMORY_SIZE.
        // Data address 0 maps to memory block 256.
        // Each block contains two 64-bit words.

        $display("Data address 0x0  = %h",
                 DUT.MainMemory.memory[256][63:0]);

        $display("Data address 0x8  = %h",
                 DUT.MainMemory.memory[256][127:64]);

        $display("Data address 0x10 = %h",
                 DUT.MainMemory.memory[257][63:0]);

        $display("Data address 0x18 = %h",
                 DUT.MainMemory.memory[257][127:64]);

        $display("Data address 0x20 = %h",
                 DUT.MainMemory.memory[258][63:0]);

        $display("Data address 0x28 = %h",
                 DUT.MainMemory.memory[258][127:64]);

        $display("=======================================");


        // Write buffer status
        $display("\n========== WRITE BUFFER STATUS ==========");

        $display("wb_valid  = %b", DUT.wb_valid);
        $display("arb_state = %b", DUT.arb_state);
        $display("mem_ready = %b", DUT.mem_ready);

        $display("=========================================");


        // =========================================
        // AUTOMATIC VERIFICATION
        // =========================================

        $display("\n========== AUTOMATIC VERIFICATION ==========");


        // Retirement count
        if (measured_retired == EXPECTED_RETIRED) begin
            $display("PASS: Retired instruction count");
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: Retired count = %0d, expected %0d",
                     measured_retired, EXPECTED_RETIRED);
            fail_count = fail_count + 1;
        end


        // Register checks
        if (DUT.CPU.u_regfile.registers[1] === EXPECTED_X1) begin
            $display("PASS: X1");
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: X1");
            fail_count = fail_count + 1;
        end

        if (DUT.CPU.u_regfile.registers[2] === EXPECTED_X2) begin
            $display("PASS: X2");
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: X2");
            fail_count = fail_count + 1;
        end

        if (DUT.CPU.u_regfile.registers[3] === EXPECTED_X3) begin
            $display("PASS: X3");
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: X3");
            fail_count = fail_count + 1;
        end

        if (DUT.CPU.u_regfile.registers[4] === EXPECTED_X4) begin
            $display("PASS: X4");
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: X4");
            fail_count = fail_count + 1;
        end

        if (DUT.CPU.u_regfile.registers[5] === EXPECTED_X5) begin
            $display("PASS: X5");
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: X5");
            fail_count = fail_count + 1;
        end

        if (DUT.CPU.u_regfile.registers[6] === EXPECTED_X6) begin
            $display("PASS: X6");
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: X6");
            fail_count = fail_count + 1;
        end

        if (DUT.CPU.u_regfile.registers[7] === EXPECTED_X7) begin
            $display("PASS: X7");
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: X7");
            fail_count = fail_count + 1;
        end


        // Store count checks
        if (cpu_store_count == 2) begin
            $display("PASS: CPU accepted two stores");
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: CPU store count = %0d, expected 2",
                     cpu_store_count);
            fail_count = fail_count + 1;
        end

        if (memory_write_count == 2) begin
            $display("PASS: Main memory completed two writes");
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: Main memory write count = %0d, expected 2",
                     memory_write_count);
            fail_count = fail_count + 1;
        end


        // Memory-content checks
        // These expected values assume stores to addresses 0x0 and 0x8.
        if (DUT.MainMemory.memory[256][63:0] === 64'd700) begin
            $display("PASS: Data memory address 0x0");
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: Data memory address 0x0");
            fail_count = fail_count + 1;
        end

       if (DUT.MainMemory.memory[256][127:64] === 64'hFFFFFFFFFFFFFFE0) begin
    $display("PASS: Data memory address 0x8");
    pass_count = pass_count + 1;
end
else begin
    $display("FAIL: Data memory address 0x8");
    fail_count = fail_count + 1;
end
        

        // Write buffer and arbiter checks
        if (DUT.wb_valid === 1'b0) begin
            $display("PASS: Write buffer is empty");
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: Write buffer is not empty");
            fail_count = fail_count + 1;
        end

        if (DUT.arb_state === 2'b00) begin
            $display("PASS: Memory arbiter is idle");
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: Memory arbiter is not idle");
            fail_count = fail_count + 1;
        end

        if (DUT.mem_ready === 1'b1) begin
            $display("PASS: Main memory ready");
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: Main memory ready signal");
            fail_count = fail_count + 1;
        end


        $display("------------------------------------------");
        $display("TOTAL PASSED = %0d", pass_count);
        $display("TOTAL FAILED = %0d", fail_count);

        if (fail_count == 0)
            $display("OVERALL RESULT: PASS");
        else
            $display("OVERALL RESULT: FAIL");

        $display("==========================================");

        $finish;

    end


    // Simulation timeout
    initial begin
        #1000000;
        $display("\nERROR: Simulation timeout.");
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
    // Also display the CPU store address and data.
    always @(posedge Clk) begin

        if (!reset) begin

            if (DUT.DMemWrite && DUT.DCacheReady) begin

                cpu_store_count = cpu_store_count + 1;

                $display(
                    "CPU STORE | Address=%h | Data=%h",
                    DUT.DMemAddr,
                    DUT.DMemWriteData
                );

            end

            if (DUT.mem_write_request && DUT.mem_ready)
                memory_write_count = memory_write_count + 1;

        end
    end


    // CPU performance counters
    always @(posedge Clk) begin

        if (reset) begin

            total_cycles = 0;
            retired_instructions = 0;

            previous_branch_taken <= 1'b0;

            load_use_stall_cycles = 0;
            divider_stall_cycles = 0;
            multiplier_stall_cycles = 0;
            data_cache_stall_cycles = 0;
            branch_count = 0;

        end

        else if (!benchmark_done) begin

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

            if (DUT.CPU.branch_taken)
                $display(
                    "BRANCH EVENT | Time=%0t | ID_PC=%h | Instruction=%h",
                    $time,
                    DUT.CPU.ID_PC,
                    DUT.CPU.ID_Instruction
                );

            if (DUT.CPU.branch_taken && !previous_branch_taken)
                branch_count = branch_count + 1;

            previous_branch_taken <= DUT.CPU.branch_taken;

        end
    end
endmodule
