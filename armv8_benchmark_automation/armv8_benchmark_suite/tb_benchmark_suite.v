`timescale 1ns / 1ps

module tb_benchmark_suite #(
    parameter PROGRAM_FILE = "C:/Users/praha/OneDrive/Desktop/ARMv8_CPU/tests/programs/program.hex",
    parameter integer EXPECTED_RETIRED = 21,
    parameter [63:0] HALT_PC = 64'h50
);

    reg Clk;
    reg reset;
    reg benchmark_done;

    integer cpu_store_count;
    integer memory_write_count;
    integer load_use_stall_cycles;
    integer divider_stall_cycles;
    integer multiplier_stall_cycles;
    integer data_cache_stall_cycles;
    integer branch_count;
    reg previous_branch_taken;

    integer measured_icache_accesses, measured_icache_hits, measured_icache_misses;
    integer measured_dcache_accesses, measured_dcache_hits, measured_dcache_misses;
    reg [63:0] measured_cycles;
    reg [63:0] measured_retired;

    top_cache #(
        .MEMORY_SIZE(4096),
        .MEMORY_LATENCY(5),
        .LOAD_PROGRAM(1),
        .PROGRAM_FILE(PROGRAM_FILE)
    ) DUT (
        .Clk(Clk),
        .reset(reset)
    );

    always #5 Clk = ~Clk;

    initial begin
        Clk = 1'b0;
        reset = 1'b1;
        benchmark_done = 1'b0;
        cpu_store_count = 0;
        memory_write_count = 0;
        load_use_stall_cycles = 0;
        divider_stall_cycles = 0;
        multiplier_stall_cycles = 0;
        data_cache_stall_cycles = 0;
        branch_count = 0;
        previous_branch_taken = 1'b0;

        measured_icache_accesses = 0;
        measured_icache_hits = 0;
        measured_icache_misses = 0;
        measured_dcache_accesses = 0;
        measured_dcache_hits = 0;
        measured_dcache_misses = 0;
        measured_cycles = 0;
        measured_retired = 0;

        repeat (2) @(posedge Clk);
        #1 reset = 1'b0;

        // The sentinel is B . at byte address 0x50.
        wait (DUT.CPU.ID_valid &&
              DUT.CPU.ID_PC == HALT_PC &&
              DUT.CPU.ID_Instruction == 32'h14000000);

        // The sentinel retires only after all earlier in-order instructions.
        wait (DUT.CPU.retired_count >= EXPECTED_RETIRED);
        #1;

        measured_cycles = DUT.CPU.cycle_count;
        measured_retired = DUT.CPU.retired_count;

        measured_icache_accesses = DUT.ICache.access_count;
        measured_icache_hits = DUT.ICache.hit_count;
        measured_icache_misses = DUT.ICache.miss_count;
        measured_dcache_accesses = DUT.DCache.access_count;
        measured_dcache_hits = DUT.DCache.hit_count;
        measured_dcache_misses = DUT.DCache.miss_count;

        benchmark_done = 1'b1;

        // Wait for the write buffer and shared-memory arbiter to become idle.
        wait (DUT.wb_valid == 1'b0 && DUT.arb_state == 2'b00);
        #1;

        $display("BENCHMARK_RESULT_BEGIN");
        $display("PROGRAM_FILE=%s", PROGRAM_FILE);
        $display("CYCLES=%0d", measured_cycles);
        $display("RETIRED=%0d", measured_retired);
        if (measured_retired > 0) begin
            $display("CPI=%0.4f", 1.0 * measured_cycles / measured_retired);
            $display("IPC=%0.4f", 1.0 * measured_retired / measured_cycles);
        end
        $display("LOAD_USE_STALLS=%0d", load_use_stall_cycles);
        $display("DIVIDER_STALLS=%0d", divider_stall_cycles);
        $display("MULTIPLIER_STALLS=%0d", multiplier_stall_cycles);
        $display("DATA_CACHE_STALLS=%0d", data_cache_stall_cycles);
        $display("BRANCHES_TAKEN=%0d", branch_count);
        $display("CPU_STORES=%0d", cpu_store_count);
        $display("MEMORY_WRITES=%0d", memory_write_count);
        $display("ICACHE_ACCESS=%0d", measured_icache_accesses);
        $display("ICACHE_HITS=%0d", measured_icache_hits);
        $display("ICACHE_MISSES=%0d", measured_icache_misses);
        $display("DCACHE_ACCESS=%0d", measured_dcache_accesses);
        $display("DCACHE_HITS=%0d", measured_dcache_hits);
        $display("DCACHE_MISSES=%0d", measured_dcache_misses);
        $display("X1=%h", DUT.CPU.u_regfile.registers[1]);
        $display("X2=%h", DUT.CPU.u_regfile.registers[2]);
        $display("X3=%h", DUT.CPU.u_regfile.registers[3]);
        $display("X4=%h", DUT.CPU.u_regfile.registers[4]);
        $display("X5=%h", DUT.CPU.u_regfile.registers[5]);
        $display("X6=%h", DUT.CPU.u_regfile.registers[6]);
        $display("X7=%h", DUT.CPU.u_regfile.registers[7]);
        $display("X8=%h", DUT.CPU.u_regfile.registers[8]);
        $display("X9=%h", DUT.CPU.u_regfile.registers[9]);
        $display("X10=%h", DUT.CPU.u_regfile.registers[10]);
        $display("WB_VALID=%b", DUT.wb_valid);
        $display("ARB_STATE=%b", DUT.arb_state);
        $display("MEM_READY=%b", DUT.mem_ready);
        $display("BENCHMARK_RESULT_END");
        $finish;
    end

    // Watchdog prevents a failed benchmark from hanging the batch run.
    initial begin
        #2000000;
        $display("BENCHMARK_TIMEOUT");
        $finish;
    end

    always @(posedge Clk) begin
        if (reset) begin
            previous_branch_taken <= 1'b0;
        end
        else begin
            // Transaction counts include write-buffer drain.
            if (DUT.DMemWrite && DUT.DCacheReady)
                cpu_store_count = cpu_store_count + 1;
            if (DUT.mem_write_request && DUT.mem_ready)
                memory_write_count = memory_write_count + 1;

            if (!benchmark_done) begin
                if (DUT.CPU.load_use_stall)
                    load_use_stall_cycles = load_use_stall_cycles + 1;
                if (DUT.CPU.div_stall)
                    divider_stall_cycles = divider_stall_cycles + 1;
                if (DUT.CPU.mul_stall)
                    multiplier_stall_cycles = multiplier_stall_cycles + 1;
                if (DUT.CPU.data_cache_stall)
                    data_cache_stall_cycles = data_cache_stall_cycles + 1;

                if (DUT.CPU.branch_taken && !previous_branch_taken)
                    branch_count = branch_count + 1;
            end
            previous_branch_taken <= DUT.CPU.branch_taken;
        end
    end

endmodule
