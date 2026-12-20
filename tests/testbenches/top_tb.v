`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/19/2026 02:49:07 AM
// Design Name: 
// Module Name: top_tb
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
`timescale 1ns / 1ps
// ============================================================================
// top_tb  --  one-click benchmark + regression suite for the ARMv8_CPU project
//
//   * Runs 10 programs IN PARALLEL (one CPU instance per program).
//   * Self-checking: every register (X0..X30), the retired-instruction count and
//     the store count are compared to golden values from an independent Python
//     model of the ARMv8 subset (armv8_model.py).  PASS/FAIL is about
//     CORRECTNESS, not just completion.
//   * Prints a summary table and writes benchmark_summary.csv.
//
// SETUP (one time): put the 10 .hex files in one folder and set BENCH_DIR below
// (absolute path, forward slashes, trailing slash) -- or pass +define+BENCH_DIR.
// Then: set top_tb as the simulation top and run 'Run All'.
// ============================================================================
`ifndef BENCH_DIR
  `define BENCH_DIR "C:/Users/praha/OneDrive/Desktop/ARMv8_CPU/tests/programs/benchmarks/"   // <-- EDIT ME
`endif

`define ROW(r, label) \
    $display("| %s | %5d | %6d | %5.2f | %5.2f | %6.1f | %6.2f | %6.2f | %5d | %5d | %5d | %s |", \
        label, r.retired, r.cycles, (r.retired ? 1.0*r.cycles/r.retired : 0.0), (r.cycles ? 1.0*r.retired/r.cycles : 0.0), \
        ((r.cycles ? 1.0*r.retired/r.cycles : 0.0)*1000.0/CLK_PERIOD_NS), \
        (r.ic_acc ? 100.0*r.ic_hit/r.ic_acc : 0.0), (r.dc_acc ? 100.0*r.dc_hit/r.dc_acc : 100.0), \
        r.ldu_stalls, r.div_stalls, r.mul_stalls, (r.pass ? " PASS" : " FAIL"));

`define CSV(r, label) \
    $fdisplay(fd, "%0s,%0d,%0d,%0.4f,%0.4f,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0s", label, r.retired, r.cycles, \
        (r.retired ? 1.0*r.cycles/r.retired : 0.0), (r.cycles ? 1.0*r.retired/r.cycles : 0.0), r.ic_acc, r.ic_hit, r.dc_acc, r.dc_hit, \
        r.ldu_stalls, r.div_stalls, r.mul_stalls, r.dcache_stalls, r.taken_branches, (r.pass ? "PASS" : "FAIL"));

module top_tb;
    localparam integer CLK_PERIOD_NS = 12;     // matches fpga/constraints.xdc (83.3 MHz, timing met)

    reg Clk, reset;
    integer fd, n_fail;

    initial Clk = 1'b0;
    always #(CLK_PERIOD_NS/2) Clk = ~Clk;

    bench_runner #(.NAME("mixed"), .BENCH_ID(0), .PROGRAM_FILE({`BENCH_DIR, "mixed.hex"}),
        .HALT_PC(64'h50), .EXPECTED_RETIRED(21), .EXPECTED_STORES(2)) r_mixed (.Clk(Clk), .reset(reset));
    bench_runner #(.NAME("alu"), .BENCH_ID(1), .PROGRAM_FILE({`BENCH_DIR, "alu.hex"}),
        .HALT_PC(64'h50), .EXPECTED_RETIRED(21), .EXPECTED_STORES(0)) r_alu (.Clk(Clk), .reset(reset));
    bench_runner #(.NAME("dependencies"), .BENCH_ID(2), .PROGRAM_FILE({`BENCH_DIR, "dependencies.hex"}),
        .HALT_PC(64'h50), .EXPECTED_RETIRED(21), .EXPECTED_STORES(0)) r_dependencies (.Clk(Clk), .reset(reset));
    bench_runner #(.NAME("memory_cache"), .BENCH_ID(3), .PROGRAM_FILE({`BENCH_DIR, "memory_cache.hex"}),
        .HALT_PC(64'h50), .EXPECTED_RETIRED(21), .EXPECTED_STORES(4)) r_memory_cache (.Clk(Clk), .reset(reset));
    bench_runner #(.NAME("load_dependencies"), .BENCH_ID(4), .PROGRAM_FILE({`BENCH_DIR, "load_dependencies.hex"}),
        .HALT_PC(64'h50), .EXPECTED_RETIRED(21), .EXPECTED_STORES(3)) r_load_dependencies (.Clk(Clk), .reset(reset));
    bench_runner #(.NAME("branches"), .BENCH_ID(5), .PROGRAM_FILE({`BENCH_DIR, "branches.hex"}),
        .HALT_PC(64'h50), .EXPECTED_RETIRED(19), .EXPECTED_STORES(0)) r_branches (.Clk(Clk), .reset(reset));
    bench_runner #(.NAME("mul_div"), .BENCH_ID(6), .PROGRAM_FILE({`BENCH_DIR, "mul_div.hex"}),
        .HALT_PC(64'h50), .EXPECTED_RETIRED(21), .EXPECTED_STORES(0)) r_mul_div (.Clk(Clk), .reset(reset));
    bench_runner #(.NAME("loop_alu"), .BENCH_ID(7), .PROGRAM_FILE({`BENCH_DIR, "loop_alu.hex"}),
        .HALT_PC(64'h18), .EXPECTED_RETIRED(4003), .EXPECTED_STORES(0)) r_loop_alu (.Clk(Clk), .reset(reset));
    bench_runner #(.NAME("loop_unrolled"), .BENCH_ID(8), .PROGRAM_FILE({`BENCH_DIR, "loop_unrolled.hex"}),
        .HALT_PC(64'h34), .EXPECTED_RETIRED(5503), .EXPECTED_STORES(0)) r_loop_unrolled (.Clk(Clk), .reset(reset));
    bench_runner #(.NAME("loop_mem"), .BENCH_ID(9), .PROGRAM_FILE({`BENCH_DIR, "loop_mem.hex"}),
        .HALT_PC(64'h24), .EXPECTED_RETIRED(5005), .EXPECTED_STORES(1)) r_loop_mem (.Clk(Clk), .reset(reset));

    initial begin
        reset = 1'b1;
        repeat (2) @(posedge Clk);
        #1 reset = 1'b0;

        wait (r_mixed.finished && r_alu.finished && r_dependencies.finished && r_memory_cache.finished && r_load_dependencies.finished && r_branches.finished && r_mul_div.finished && r_loop_alu.finished && r_loop_unrolled.finished && r_loop_mem.finished);
        #5;

        n_fail = 0;
        if (!r_mixed.pass) n_fail = n_fail + 1;
        if (!r_alu.pass) n_fail = n_fail + 1;
        if (!r_dependencies.pass) n_fail = n_fail + 1;
        if (!r_memory_cache.pass) n_fail = n_fail + 1;
        if (!r_load_dependencies.pass) n_fail = n_fail + 1;
        if (!r_branches.pass) n_fail = n_fail + 1;
        if (!r_mul_div.pass) n_fail = n_fail + 1;
        if (!r_loop_alu.pass) n_fail = n_fail + 1;
        if (!r_loop_unrolled.pass) n_fail = n_fail + 1;
        if (!r_loop_mem.pass) n_fail = n_fail + 1;

        $display("");
        $display("==================================================================================================================");
        $display("  ARMv8_CPU BENCHMARK SUITE   (5-stage pipeline, forwarding, 2-way I/D caches, clock = %0d ns / %0.1f MHz)", CLK_PERIOD_NS, 1000.0/CLK_PERIOD_NS);
        $display("==================================================================================================================");
        $display("| benchmark          | instr | cycles |   CPI |   IPC |   MIPS |   I$ %% |   D$ %% | ldUse | divSt | mulSt | check |");
        $display("|--------------------|-------|--------|-------|-------|--------|--------|--------|-------|-------|-------|-------|");
        `ROW(r_mixed, "mixed             ")
        `ROW(r_alu, "alu               ")
        `ROW(r_dependencies, "dependencies      ")
        `ROW(r_memory_cache, "memory_cache      ")
        `ROW(r_load_dependencies, "load_dependencies ")
        `ROW(r_branches, "branches          ")
        `ROW(r_mul_div, "mul_div           ")
        `ROW(r_loop_alu, "loop_alu          ")
        `ROW(r_loop_unrolled, "loop_unrolled     ")
        `ROW(r_loop_mem, "loop_mem          ")
        $display("==================================================================================================================");
        $display("  Steady-state loops (loop_*) show real pipeline behaviour. The 21-instruction programs are dominated by");
        $display("  cold-start I-cache misses and multi-cycle MUL/DIV, so their CPI is not representative.");
        $display("  'check' = all 31 registers + retired count + store count match the golden model.");
        if (n_fail == 0) $display("  RESULT: ALL 10 BENCHMARKS PASSED");
        else             $display("  RESULT: %0d of 10 BENCHMARKS FAILED", n_fail);
        $display("==================================================================================================================");

        fd = $fopen("benchmark_summary.csv", "w");
        if (fd != 0) begin
            $fdisplay(fd, "benchmark,instr,cycles,cpi,ipc,icache_access,icache_hits,dcache_access,dcache_hits,load_use_stalls,divider_stalls,multiplier_stalls,dcache_stalls,branches_taken,status");
        `CSV(r_mixed, "mixed")
        `CSV(r_alu, "alu")
        `CSV(r_dependencies, "dependencies")
        `CSV(r_memory_cache, "memory_cache")
        `CSV(r_load_dependencies, "load_dependencies")
        `CSV(r_branches, "branches")
        `CSV(r_mul_div, "mul_div")
        `CSV(r_loop_alu, "loop_alu")
        `CSV(r_loop_unrolled, "loop_unrolled")
        `CSV(r_loop_mem, "loop_mem")
            $fclose(fd);
        end
        $finish;
    end
endmodule


// ============================================================================
// bench_runner: one complete CPU (top_cache) + checker for ONE program.
// Measures cycles/CPI/cache/stall statistics and compares ALL registers, the
// retired-instruction count and the store count against golden values that were
// produced by an independent Python model of the ARMv8 subset (armv8_model.py).
// ============================================================================
module bench_runner #(
    parameter NAME = "bench",
    parameter PROGRAM_FILE = "program.hex",
    parameter integer BENCH_ID = 0,
    parameter [63:0] HALT_PC = 64'h50,
    parameter integer EXPECTED_RETIRED = 21,
    parameter integer EXPECTED_STORES = 0,
    parameter integer TIMEOUT_NS = 2000000
)(
    input Clk,
    input reset
);
    // ---- results (read hierarchically by top_tb) ----
    reg        finished;
    reg        timed_out;
    reg        pass;
    reg [63:0] cycles, retired;
    integer    ic_acc, ic_hit, ic_miss, dc_acc, dc_hit, dc_miss;
    integer    ldu_stalls, div_stalls, mul_stalls, dcache_stalls, taken_branches;
    integer    cpu_stores, mem_writes;
    integer    reg_errors;
    reg        retired_ok, stores_ok;

    reg        measuring;
    reg [63:0] exp_reg [0:30];
    integer    k;

    top_cache #(
        .MEMORY_SIZE(4096),
        .MEMORY_LATENCY(5),
        .LOAD_PROGRAM(1),
        .PROGRAM_FILE(PROGRAM_FILE)
    ) DUT (
        .Clk(Clk),
        .reset(reset)
    );

    // ---- golden register values (generated from armv8_model.py) ----
    task set_exp;
        input integer r;
        input [63:0] v;
        begin exp_reg[r] = v; end
    endtask

    initial begin
        for (k = 0; k < 31; k = k + 1) exp_reg[k] = 64'd0;   // unlisted registers must be 0
        case (BENCH_ID)
      0: begin // mixed
        set_exp(1, 64'h0000000000000064);
        set_exp(2, 64'h0000000000000007);
        set_exp(3, 64'h00000000000002bc);
        set_exp(4, 64'h0000000000000064);
        set_exp(5, 64'h000000000000000e);
        set_exp(6, 64'hffffffffffffff9c);
        set_exp(7, 64'hfffffffffffffff2);
        set_exp(9, 64'h0000000000000001);
        set_exp(10, 64'h000000000000000c);
        set_exp(11, 64'h0000000000001000);
        set_exp(12, 64'h0000000000000020);
        set_exp(13, 64'hfffffffffffff000);
        set_exp(14, 64'hffffffffffffffe0);
        set_exp(15, 64'h01ffffffffffffe0);
        set_exp(16, 64'h00000000000002bc);
        set_exp(17, 64'hffffffffffffffe0);
      end
      1: begin // alu
        set_exp(1, 64'h0000000000000064);
        set_exp(2, 64'h0000000000000007);
        set_exp(3, 64'h000000000000006b);
        set_exp(4, 64'h0000000000000064);
        set_exp(5, 64'h0000000000000004);
        set_exp(6, 64'h0000000000000067);
        set_exp(7, 64'h0000000000000063);
        set_exp(8, 64'h0000000000000068);
        set_exp(9, 64'h0000000000000064);
        set_exp(10, 64'h00000000000000f0);
        set_exp(11, 64'h0000000000007800);
        set_exp(12, 64'h00000000000000f0);
        set_exp(13, 64'h8000000000000000);
        set_exp(14, 64'hff00000000000000);
        set_exp(15, 64'h000000000000006b);
        set_exp(16, 64'h000000000000005d);
        set_exp(17, 64'h0000000000000004);
      end
      2: begin // dependencies
        set_exp(1, 64'h0000000000000003);
        set_exp(2, 64'h0000000000000004);
        set_exp(3, 64'h0000000000000007);
        set_exp(4, 64'h000000000000000b);
        set_exp(5, 64'h0000000000000008);
        set_exp(6, 64'h000000000000000f);
        set_exp(7, 64'h0000000000000017);
        set_exp(8, 64'h000000000000000c);
        set_exp(9, 64'h000000000000000f);
        set_exp(10, 64'h0000000000000004);
        set_exp(11, 64'h000000000000000d);
        set_exp(12, 64'h0000000000000008);
        set_exp(13, 64'h0000000000000015);
        set_exp(14, 64'h000000000000000d);
        set_exp(15, 64'h0000000000000010);
        set_exp(16, 64'h000000000000000c);
        set_exp(17, 64'h0000000000000013);
        set_exp(18, 64'h0000000000000010);
        set_exp(19, 64'h0000000000000014);
      end
      3: begin // memory_cache
        set_exp(1, 64'h0000000000000100);
        set_exp(2, 64'h0000000000001234);
        set_exp(3, 64'h0000000000001234);
        set_exp(4, 64'h0000000000001235);
        set_exp(5, 64'h0000000000001235);
        set_exp(6, 64'h0000000000002469);
        set_exp(7, 64'h0000000000002469);
        set_exp(8, 64'h0000000000001234);
        set_exp(9, 64'h000000000000369d);
        set_exp(10, 64'h000000000000369d);
      end
      4: begin // load_dependencies
        set_exp(1, 64'h0000000000000180);
        set_exp(2, 64'h000000000000000f);
        set_exp(3, 64'h000000000000000f);
        set_exp(4, 64'h000000000000001e);
        set_exp(5, 64'h000000000000002d);
        set_exp(6, 64'h000000000000002d);
        set_exp(7, 64'h000000000000000f);
        set_exp(8, 64'h000000000000003c);
        set_exp(9, 64'h0000000000000011);
        set_exp(10, 64'h0000000000000020);
        set_exp(11, 64'h0000000000000020);
        set_exp(12, 64'h0000000000000040);
        set_exp(13, 64'h0000000000000020);
        set_exp(14, 64'h0000000000000060);
      end
      5: begin // branches
        set_exp(2, 64'h0000000000000007);
        set_exp(3, 64'h000000000000000b);
        set_exp(4, 64'h0000000000000012);
      end
      6: begin // mul_div
        set_exp(1, 64'h0000000000000064);
        set_exp(2, 64'h0000000000000007);
        set_exp(3, 64'h00000000000002bc);
        set_exp(4, 64'h0000000000000064);
        set_exp(5, 64'h0000000000000064);
        set_exp(6, 64'hffffffffffffff9c);
        set_exp(7, 64'hfffffffffffffff2);
        set_exp(8, 64'h2492492492492484);
        set_exp(9, 64'h0000000000001324);
        set_exp(10, 64'h00000000000002bc);
        set_exp(11, 64'hffffffffffffff9e);
        set_exp(12, 64'hfffffffffffffff2);
        set_exp(13, 64'h00000000000015e0);
        set_exp(14, 64'h0000000000001324);
        set_exp(15, 64'h00000000000085fc);
        set_exp(16, 64'h0000000000001324);
        set_exp(17, 64'hffffffffffffffff);
      end
      7: begin // loop_alu
        set_exp(2, 64'h000000000007a314);
      end
      8: begin // loop_unrolled
        set_exp(3, 64'h00000000000001f4);
        set_exp(4, 64'h00000000000001f4);
        set_exp(5, 64'h00000000000001f4);
        set_exp(6, 64'h00000000000001f4);
        set_exp(7, 64'h00000000000001f4);
        set_exp(8, 64'h00000000000001f4);
        set_exp(9, 64'h00000000000001f4);
        set_exp(10, 64'h00000000000001f4);
      end
      9: begin // loop_mem
        set_exp(2, 64'h0000000000001388);
        set_exp(4, 64'h0000000000000005);
        set_exp(5, 64'h0000000000000005);
      end
        default: ;
        endcase
    end

    // ---- main flow: run to the halt sentinel, snapshot, then check ----
    initial begin
        finished = 0; timed_out = 0; pass = 0; measuring = 1;
        cycles = 0; retired = 0;
        ic_acc = 0; ic_hit = 0; ic_miss = 0; dc_acc = 0; dc_hit = 0; dc_miss = 0;
        ldu_stalls = 0; div_stalls = 0; mul_stalls = 0; dcache_stalls = 0; taken_branches = 0;
        cpu_stores = 0; mem_writes = 0; reg_errors = 0; retired_ok = 0; stores_ok = 0;

        wait (reset == 1'b0);
        // The sentinel is "B ." (0x14000000) at HALT_PC.
        wait (DUT.CPU.ID_valid && DUT.CPU.ID_PC == HALT_PC && DUT.CPU.ID_Instruction == 32'h14000000);
        wait (DUT.CPU.retired_count >= EXPECTED_RETIRED);
        #1;
        cycles  = DUT.CPU.cycle_count;
        retired = DUT.CPU.retired_count;
        ic_acc = DUT.ICache.access_count; ic_hit = DUT.ICache.hit_count; ic_miss = DUT.ICache.miss_count;
        dc_acc = DUT.DCache.access_count; dc_hit = DUT.DCache.hit_count; dc_miss = DUT.DCache.miss_count;
        measuring = 0;

        // let the write buffer / arbiter drain so store counts are final
        wait (DUT.wb_valid == 1'b0 && DUT.arb_state == 2'b00);
        #1;

        // ---- checks ----
        retired_ok = (retired == EXPECTED_RETIRED);
        stores_ok  = (cpu_stores == EXPECTED_STORES) && (mem_writes == EXPECTED_STORES);
        for (k = 0; k < 31; k = k + 1) begin
            if (DUT.CPU.u_regfile.registers[k] !== exp_reg[k]) begin
                reg_errors = reg_errors + 1;
                $display("  [FAIL] %0s: X%0d expected %h, got %h", NAME, k, exp_reg[k], DUT.CPU.u_regfile.registers[k]);
            end
        end
        if (!retired_ok) $display("  [FAIL] %0s: retired %0d, expected %0d", NAME, retired, EXPECTED_RETIRED);
        if (!stores_ok)  $display("  [FAIL] %0s: stores cpu=%0d mem=%0d, expected %0d", NAME, cpu_stores, mem_writes, EXPECTED_STORES);
        pass = (reg_errors == 0) && retired_ok && stores_ok;
        finished = 1;
    end

    // ---- watchdog ----
    initial begin
        #(TIMEOUT_NS);
        if (!finished) begin
            timed_out = 1; pass = 0; finished = 1;
            $display("  [FAIL] %0s: TIMEOUT (program never reached its halt sentinel; check PROGRAM_FILE path)", NAME);
        end
    end

    // ---- event counters ----
    reg prev_taken;
    initial prev_taken = 1'b0;
    always @(posedge Clk) begin
        if (reset) prev_taken <= 1'b0;
        else begin
            if (measuring || !finished) begin
                if (DUT.DMemWrite && DUT.DCacheReady) cpu_stores = cpu_stores + 1;
                if (DUT.mem_write_request && DUT.mem_ready) mem_writes = mem_writes + 1;
            end
            if (measuring) begin
                if (DUT.CPU.load_use_stall)   ldu_stalls    = ldu_stalls + 1;
                if (DUT.CPU.div_stall)        div_stalls    = div_stalls + 1;
                if (DUT.CPU.mul_stall)        mul_stalls    = mul_stalls + 1;
                if (DUT.CPU.data_cache_stall) dcache_stalls = dcache_stalls + 1;
                if (DUT.CPU.branch_taken && !prev_taken) taken_branches = taken_branches + 1;
            end
            prev_taken <= DUT.CPU.branch_taken;
        end
    end
endmodule
