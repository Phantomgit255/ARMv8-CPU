# 64-bit ARMv8-Style Pipelined CPU

An educational **64-bit, five-stage, in-order processor** built from scratch in Verilog HDL and targeted to the AMD/Xilinx Artix-7 FPGA using Vivado 2023.1. This project began as a single-cycle CPU and evolved into a pipelined design with forwarding, hazard detection, multi-cycle arithmetic units, and separate instruction and data caches sharing an on-chip memory subsystem.

The objective was to explore computer architecture at the RTL level, verify architectural results, measure pipeline performance across different workloads, and evaluate the design's FPGA resource and timing trade-offs.

| Hardware implementation                              | Verification and performance                            |
| :--------------------------------------------------- | :------------------------------------------------------ |
| **5-stage pipeline**, 64-bit datapath                | **10/10** benchmark workloads passed                    |
| **83.33 MHz** (12 ns constrained clock)              | **1.19 CPI**, **0.84 IPC** on the unrolled loop         |
| **+0.430 ns WNS**, zero failing timing endpoints     | **70.0 MIPS** simulated throughput on the unrolled loop |
| **4,864 LUTs**, **7,791 flip-flops** after placement | **99.80% D-cache hit rate** on the memory loop          |
| Two 256-byte, 2-way set-associative caches           | Separate 64-bit multiplication and division units       |

> **Status:** RTL simulation verified; synthesized, placed and routed on the Artix-7 `xc7a35tcpg236-1` target. All specified timing constraints were met. The design has not been tested on a physical FPGA board. The performance figures are simulation-derived at the specified clock frequency, not on-board measurements.

## Contents

- [Development Journey](#development-journey)
- [Architecture](#architecture)
- [Instruction Set](#instruction-set)
- [Five-Stage Pipeline](#five-stage-pipeline)
- [Hazard Management and Forwarding](#hazard-management-and-forwarding)
- [Execution Units](#execution-units)
- [Cache and Memory Hierarchy](#cache-and-memory-hierarchy)
- [RTL Module Reference](#rtl-module-reference)
- [Functional Verification](#functional-verification)
- [Benchmark Results](#benchmark-results)
- [FPGA Implementation](#fpga-implementation)
- [Repository Structure](#repository-structure)
- [Getting Started](#getting-started)
- [Running Custom Programs](#running-custom-programs)
- [Limitations and Future Work](#limitations-and-future-work)

## Development Journey

| Phase                           | Design evolution                                                                                                                                    |
| ------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------- |
| Single-cycle CPU                | Implemented the register file, instruction decoder, ALU, immediate generation and basic instruction/data memory interfaces.                         |
| Pipelining                      | Introduced IF/ID, ID/EX, EX/MEM and MEM/WB registers to overlap instruction execution.                                                              |
| Pipeline control                | Added data bypassing, load-use interlocks, branch redirection and valid/stall/flush logic.                                                          |
| Multi-cycle arithmetic          | Integrated iterative multiplication and division with completion handshakes; used radix-4 division to process two quotient bits per iteration.      |
| Memory hierarchy                | Added separate 2-way instruction and data caches, shared backing memory, an arbiter and a single-entry write buffer.                                |
| Verification and implementation | Created directed tests and a self-checking 10-workload regression, investigated timing paths, and implemented the design on an Artix-7 FPGA target. |

A key engineering trade-off was multiplication. An experimental one-cycle DSP-based multiplier inferred 10 DSP48E1 blocks, but its long combinational path produced −1.161 ns setup slack at the 12 ns clock constraint. I retained the iterative implementation, restored its six-bit iteration counter, and prioritized a timing-clean design. DSP-based pipelining remains a future optimization, not part of this release.

## Architecture

### System overview

The current hardware hierarchy is `top_fpga → top_cache → core_pipeline`. The pipeline and cache interfaces are separated, while the two caches share one backing memory through an arbiter. The following functional block diagram is based on the implemented RTL; data and control details are simplified for readability.

```mermaid
flowchart LR
    subgraph CPU["core_pipeline — 64-bit CPU"]
        direction LR
        IF["IF · PC / PC+4"] --> P1["IF/ID"]
        P1 --> ID["ID · Decode / Register file / Immediate"]
        ID --> P2["ID/EX"]
        P2 --> EX["EX · ALU / MUL / DIV / NZCV / Branch"]
        EX --> P3["EX/MEM"]
        P3 --> MEM["MEM · Load / Store"]
        MEM --> P4["MEM/WB"]
        P4 --> WB["WB · Result select"]
        WB -->|"Write-back"| ID
        P3 -->|"EX/MEM bypass"| EX
        WB -->|"MEM/WB bypass"| EX
        EX -.->|"Target + flush"| IF
    end
    IF <-->|"Address / instruction"| IC["I-cache · 256 B"]
    MEM <-->|"Address / data"| DC["D-cache · 256 B"]
    IC <-->|"Refill"| ARB["Memory arbiter + write buffer"]
    DC <-->|"Refill / store"| ARB
    ARB <-->|"128-bit read / 64-bit write"| RAM["8 KiB backing memory"]
    H["Hazard and stall control"] -.-> IF
    H -.-> P1
    H -.-> P2
    H -.-> P3
    H -.-> P4
    IC -.->|"Ready"| H
    DC -.->|"Ready"| H
    EX -.->|"Multi-cycle completion"| H
```

### Baseline five-stage datapath

![Baseline five-stage CPU datapath](docs/images/CPU.drawio.png)

_The original conceptual datapath illustrates the basic five-stage design; the final RTL adds caching, bypassing, flags and multi-cycle execution. See the actual RTL schematics for authoritative circuit connections._

[Additional conceptual architecture illustration](docs/images/diagram_2.png) — a design aid, not an exact schematic. In the implemented RTL branches resolve in EX, branch offsets are already scaled by the immediate generator, both caches share the arbiter and backing memory, and there is no PC+4 link write-back path or CBNZ decode.

### Design specifications

| Feature                     | Configuration                                                                          |
| --------------------------- | -------------------------------------------------------------------------------------- |
| Instruction set             | Selected 64-bit AArch64/LEGv8-style instructions                                       |
| Instruction width           | 32 bits, fixed length                                                                  |
| Data path and PC            | 64 bits                                                                                |
| Register file               | 31 physical 64-bit registers (X0–X30); register index 31 reads zero and ignores writes |
| Pipeline                    | Single-issue, in-order, five stages                                                    |
| Condition flags             | NZCV (negative, zero, carry, overflow)                                                 |
| Multiplier                  | Iterative shift-and-add, 64 iterations, low 64-bit product                             |
| Divider                     | Radix-4 digit selection, 32 iterations for nonzero divisor, signed/unsigned            |
| Instruction and data caches | 256 B each; 2 ways, 8 sets, 16 B per block                                             |
| Backing memory              | 8 KiB total, partitioned into 4 KiB instruction and 4 KiB data regions                 |
| Memory latency parameter    | 5 cycles, plus controller/arbitration/handshake overhead                               |
| Implementation              | Verilog HDL, Vivado 2023.1, Artix-7                                                    |

## Instruction Set

The design uses selected AArch64 instruction encodings, a 64-bit register datapath, and ARM-style condition flags. It is an educational subset, not a full ARMv8-A implementation.

The following instructions are decoded by `control.v` in this revision:

| Category                | Instructions                           | Notes                                                                       |
| ----------------------- | -------------------------------------- | --------------------------------------------------------------------------- |
| Arithmetic              | `ADD`, `SUB` (register/immediate)      | 64-bit integer arithmetic; unshifted register and unshifted immediate forms |
| Flag-setting arithmetic | `ADDS`, `SUBS` (register)              | Updates NZCV                                                                |
| Logical                 | `AND`, `ORR`, `EOR`, `ANDS` (register) | Bitwise operations; ANDS updates flags                                      |
| Variable shifts         | `LSLV`, `LSRV`, `ASRV`                 | Shift amount uses the low six bits of the second operand                    |
| Move immediate          | `MOVZ`                                 | Zero-extends a 16-bit immediate with halfword placement                     |
| Multiply/divide         | `MUL`, `UDIV`, `SDIV`                  | Separate multi-cycle execution units                                        |
| Load/store              | `LDUR`, `STUR`, `LDR`, `STR`           | 64-bit aligned accesses; signed unscaled and unsigned scaled offsets        |
| Control flow            | `B`, `CBZ`, `B.cond`                   | PC-relative branches; conditional branches use NZCV                         |

The decoder uses instruction bits [31:21] and, for selected operations, bits [15:10]. The immediate generator expands arithmetic, memory and branch immediates; PC-relative branch offsets are multiplied by four during immediate generation. Register 31 behaves as XZR, not SP. Aliases such as CMP that encode a supported flag-setting operation with destination XZR can be expressed using the corresponding supported encoding.

Only the implemented forms should be used; the decoder does not validate every encoding field and does not implement full illegal-instruction exception handling.

## Five-Stage Pipeline

| Stage                   | Main responsibilities                                                                                                                      | Pipeline register after stage |
| ----------------------- | ------------------------------------------------------------------------------------------------------------------------------------------ | ----------------------------- |
| IF — Instruction Fetch  | Maintain PC, select PC+4 or branch target, consume a ready instruction from the I-cache                                                    | IF/ID                         |
| ID — Instruction Decode | Decode opcode/function, select register indices, read operands, extend immediate, generate control signals, bypass simultaneous write-back | ID/EX                         |
| EX — Execute            | Select forwarded operands, execute ALU/MUL/DIV, calculate memory address, update NZCV, resolve branches                                    | EX/MEM                        |
| MEM — Memory Access     | Issue load/store requests, wait for D-cache readiness, obtain selected 64-bit data word                                                    | MEM/WB                        |
| WB — Write Back         | Choose memory data or execution result, write the destination register when valid                                                          | Register file                 |

All four pipeline register modules are defined in `IF_ID.v`.

| Register | Payload (summary)                                                                                              |
| -------- | -------------------------------------------------------------------------------------------------------------- |
| IF/ID    | PC, 32-bit instruction, valid                                                                                  |
| ID/EX    | PC, instruction, two read operands, immediate, source/destination indices, decode control, valid               |
| EX/MEM   | Execution result/address, forwarded store data, destination index, flags, memory and write-back control, valid |
| MEM/WB   | Loaded data, execution result, destination index, write-back controls, valid                                   |

Stall logic preserves the appropriate in-flight state. Flush logic invalidates younger instructions, and valid bits help prevent squashed or incomplete instructions from writing architectural state.

## Hazard Management and Forwarding

### Data hazards (RAW)

The forwarding logic is implemented directly inside `core_pipeline.v`. It compares source indices of the EX instruction to valid destination indices further down the pipeline.

| ForwardA / ForwardB | Selected operand                                       |
| ------------------- | ------------------------------------------------------ |
| `00`                | Value carried by ID/EX                                 |
| `10`                | EX/MEM execution result, for a valid non-load producer |
| `01`                | MEM/WB write-back value                                |

EX/MEM forwarding takes precedence over MEM/WB, so the newer available value is selected. The design also bypasses a simultaneous write-back into the ID-stage register read values. The forwarded second operand is used for stores and CBZ as well as register-register arithmetic.

### Load-use hazard

A load's data is not yet available when an immediately dependent instruction reaches EX. The hazard logic checks the decoded source indices against the preceding load's destination. It holds the PC and IF/ID register and injects a bubble by flushing ID/EX when the pipeline can advance. The dependent instruction subsequently obtains the result through the write-back forwarding path.

### Branch and cache control

Branches resolve in EX. The target is the instruction PC plus its scaled immediate; the condition is unconditional, a zero test for CBZ, or a condition evaluated from NZCV. Taken branches redirect the PC and flush younger instructions in IF/ID and ID/EX.

An I-cache miss stops new useful fetches while older instructions may advance; a D-cache miss stalls the relevant pipeline registers until the data operation is ready. Multi-cycle arithmetic separately holds the PC and early stages and prevents an incomplete result from entering EX/MEM. The hazard and stall logic coordinates these conditions rather than treating them as independent pipeline stages.

## Execution Units

### ALU and condition flags

The combinational 64-bit ALU implements bitwise logic, addition, subtraction, shifts and a pass-through operation. Extended 65-bit addition/subtraction and sign-bit relationships generate carry and signed overflow; the result supplies zero and negative flags. `setflags.v` stores NZCV for flag-setting instructions, and `condcheck.v` evaluates the supported conditional branch conditions.

[View ALU RTL schematic (PDF)](docs/schematics/alu.pdf)

### Iterative multiplier

`mul_unit.v` implements a low-64-bit shift-and-add product without dedicated DSP blocks.

1. Latch both operands, clear the product register and start the six-bit iteration counter.
2. Conditionally add the multiplicand to the product when the multiplier's least significant bit is set.
3. Shift the multiplicand left and multiplier right each iteration.
4. Complete after 64 iterations; the low 64 bits are retained (arithmetic modulo 2^64).

The start/busy/done interface integrates multiplication into the pipeline without exposing a partial result as a completed instruction. This is a deliberately area/timing-conscious architecture; its long latency produces visible stalls in arithmetic-intensive workloads.

[View multiplier RTL schematic (PDF)](docs/schematics/mul.pdf)

### Radix-4 divider

`div_unit.v` processes two quotient bits at a time. It compares the shifted partial remainder with the divisor, twice the divisor and three times the divisor, selects a base-4 quotient digit, and subtracts the corresponding multiple.

The nonzero-divisor operation uses 32 iterations for a 64-bit quotient. Signed division converts operands to magnitudes and restores the sign of the quotient and remainder. Division by zero returns zero in this implementation. The CPU writes the quotient; the standalone module also exposes the remainder.

[View divider RTL schematic (PDF)](docs/schematics/div.pdf)

## Cache and Memory Hierarchy

### Cache organization

The I-cache and D-cache are separate instances of the same `cache.v` implementation. The chosen geometry is fixed by the current arrays and address slices; the module's parameter names do not imply arbitrary configurations are verified.

| Property           | I-cache                        | D-cache                                          |
| ------------------ | ------------------------------ | ------------------------------------------------ |
| Capacity (data)    | 256 B                          | 256 B                                            |
| Associativity      | 2-way                          | 2-way                                            |
| Sets × ways        | 8 × 2                          | 8 × 2                                            |
| Block size         | 16 B / 128 bits                | 16 B / 128 bits                                  |
| Contents per block | Four 32-bit instructions       | Two 64-bit words                                 |
| Replacement        | Invalid way first, then LRU    | Invalid way first, then LRU                      |
| Write policy       | Read-only at the CPU interface | Write-through, no-write-allocate on a write miss |

The 64-bit cache address is split as follows:

|       Tag        |   Set index    |  Byte offset   |
| :--------------: | :------------: | :------------: |
| [63:7] (57 bits) | [6:4] (3 bits) | [3:0] (4 bits) |

A lookup compares both ways' valid bits and tags. An instruction word is selected using PC[3:2]; a 64-bit data word is selected using address bit 3. A read miss requests a full aligned 128-bit block and refills the selected way. A write hit updates the cached word and issues a backing-memory write; a write miss sends the write without allocating a cache line.

### Shared backing memory and write buffer

`top_cache.v` connects both caches to `cache_memory.v`. The memory comprises 512 × 128-bit blocks (8 KiB) at the default settings. Instruction data occupies the lower 4 KiB; data-cache addresses are translated by adding 4096 bytes so instruction and data regions do not overlap.

The arbiter serializes memory transactions. In its idle state it prioritizes a pending buffered write, then a D-cache read, then an I-cache read. A single-entry write buffer can accept a D-cache store before the backing-memory write finishes, provided the buffer is empty and the arbiter is not servicing a data read or buffered write. This lets some store traffic proceed without waiting for the entire memory transaction.

### Controller state machines

| Controller       | States                                           | Responsibility                                                                                                          |
| ---------------- | ------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------- |
| Cache            | IDLE → MISS → REFILL → IDLE; IDLE → WRITE → IDLE | Lookup, miss request, line refill and store acceptance/completion                                                       |
| Memory arbiter   | ARB_IDLE, ARB_I_BUSY, ARB_D_BUSY, ARB_WB_BUSY    | Chooses one active memory transaction and waits for completion                                                          |
| Backing memory   | IDLE, BUSY, DONE                                 | Latches the request, counts the configured latency, returns data or commits a write, then waits for request deassertion |
| Arithmetic units | Start / busy / done                              | Capture operands, iterate, signal completion and release the pipeline                                                   |

[Top system schematic](docs/schematics/top_cache.pdf) · [I-cache schematic](docs/schematics/Icache.pdf) · [D-cache schematic](docs/schematics/Dcache.pdf) · [Backing memory schematic](docs/schematics/main_mem.pdf)

## RTL Module Reference

The Vivado elaborated schematics are provided as PDFs so the individual blocks and wires can be inspected at full resolution.

| RTL module / file           | Responsibility                                                                                 | Schematic                                                                    |
| --------------------------- | ---------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------- |
| `top_fpga.v`                | FPGA implementation wrapper, clock/reset and 8-bit selectable debug output                     | Adding Soon                                                                  |
| `top_cache.v`               | System integration, two caches, memory arbitration, write buffer and debug interfaces          | [PDF](docs/schematics/top_cache.pdf)                                         |
| `core_pipeline.v`           | Five-stage datapath, forwarding, hazard and branch control, arithmetic handshakes and counters | [PDF](docs/schematics/core_pipeline.pdf)                                     |
| `IF_ID.v`                   | All four pipeline register modules                                                             | Adding Soon                                                                  |
| `control.v`                 | Instruction decode and control generation                                                      | Adding Soon                                                                  |
| `signext.v`                 | Immediate expansion and branch/load-store offset scaling                                       | Adding Soon                                                                  |
| `regfile.v`                 | X0–X30 and zero-register behavior                                                              | Adding Soon                                                                  |
| `alu.v`                     | 64-bit arithmetic/logical operations and flags                                                 | [PDF](docs/schematics/alu.pdf)                                               |
| `setflags.v`, `condcheck.v` | NZCV storage and condition evaluation                                                          | Adding Soon                                                                  |
| `mul_unit.v`                | Iterative multiply                                                                             | [PDF](docs/schematics/mul.pdf)                                               |
| `div_unit.v`                | Iterative signed/unsigned division                                                             | [PDF](docs/schematics/div.pdf)                                               |
| `cache.v`                   | Set-associative cache, LRU, hit/miss and refill control                                        | [I-cache](docs/schematics/Icache.pdf), [D-cache](docs/schematics/Dcache.pdf) |
| `cache_memory.v`            | Shared memory model and request/ready interface                                                | [PDF](docs/schematics/main_mem.pdf)                                          |

Earlier design variants (`core.v`, `top.v`, `top_pipeline.v`, `Imem.v`, `dmem.v` and `NextPC.v`) are not the final cache-integrated FPGA implementation.

## Functional Verification

### Directed and system-level tests

The development process used directed tests for pipeline registers, cache behavior, arithmetic and CPU integration. Individual testbenches include `tb_IF_ID`, `tb_cache`, `tb_cache_counter`, `tb_div_unit`, `tb_mul_unit`, `tb_top_cache` and earlier CPU/pipeline tests. The standalone multiplier regression passed all seven test cases, including zero, one, large operands and 64-bit overflow.

The main regression is **`top_tb.v`**. It creates ten independent instances of `top_cache`, one per program, and runs them in parallel in simulation. Each runner compares final state against expected results generated from an independent Python reference model and embedded directly in the Verilog testbench. The Python scripts are not needed to execute these existing tests.

For a workload to pass:

- All 31 physical registers (X0–X30) must equal their expected golden values.
- The retired-instruction count must match the expected count.
- Both the accepted CPU store count and completed memory-write count must match the expected count.
- A watchdog detects a program that does not reach its configured completion point.

The program's self-branch sentinel (`14000000`) and configured halt address identify the end of the workload. Measurements are captured at the defined completion condition; the write buffer and arbiter are allowed to drain before final store-count checks. This is directed regression verification, not exhaustive instruction or formal equivalence testing; the checker does not compare every memory location.

### Pipeline activity

![Vivado simulation waveform for the dependencies benchmark](docs/images/core_pipeline_wave.png)

_The simulation waveform shows the instruction fetch/valid signals, cache readiness, stalling, write-back and changes in ForwardA. The value 2 selects the EX/MEM result for operand A. The waveform is an overview of the dependency test, not a cycle-by-cycle architectural trace._

## Benchmark Results

All ten workloads passed in XSim at a simulated 12 ns clock period (83.33 MHz).

![Ten-workload benchmark suite output](docs/images/benchmark.png)

[Download the raw benchmark CSV](docs/reports/benchmark_summary.csv)

### Performance summary

| Workload          | Instructions |    Cycles |    CPI ↓ |    IPC ↑ |   MIPS ↑ |  Check   |
| ----------------- | -----------: | --------: | -------: | -------: | -------: | :------: |
| Mixed             |           21 |       243 |    11.57 |     0.09 |      7.2 |   PASS   |
| ALU               |           21 |        91 |     4.33 |     0.23 |     19.2 |   PASS   |
| Dependencies      |           21 |        91 |     4.33 |     0.23 |     19.2 |   PASS   |
| Memory cache      |           21 |       133 |     6.33 |     0.16 |     13.2 |   PASS   |
| Load dependencies |           21 |       128 |     6.10 |     0.16 |     13.7 |   PASS   |
| Branches          |           19 |        93 |     4.89 |     0.20 |     17.0 |   PASS   |
| Multiply/divide   |           21 |       571 |    27.19 |     0.04 |      3.1 |   PASS   |
| Loop ALU          |        4,003 |     6,027 |     1.51 |     0.66 |     55.3 |   PASS   |
| **Loop unrolled** |    **5,503** | **6,549** | **1.19** | **0.84** | **70.0** | **PASS** |
| Loop memory       |        5,005 |     8,053 |     1.61 |     0.62 |     51.8 |   PASS   |

**Measurement methodology:**

- CPI = measured cycles / retired instructions.
- IPC = retired instructions / measured cycles.
- MIPS = IPC × 83.333… MHz (computed using unrounded IPC).
- CPU counters start after reset; the testbench captures them at the configured completion condition. These totals include cold-start effects, pipeline fill and the testbench's sentinel convention.
- The workloads are custom directed microbenchmarks, not standardized CPU benchmark suites.

### Cache hit rates and stall cycles

| Workload          | I-cache hits | D-cache hits | Load-use stalls | DIV stalls | MUL stalls | D-cache stalls |
| ----------------- | -----------: | -----------: | --------------: | ---------: | ---------: | -------------: |
| Mixed             |       96.45% |       50.00% |               0 |        100 |         65 |             15 |
| ALU               |       76.00% |          N/A |               0 |          0 |          0 |              0 |
| Dependencies      |       76.00% |          N/A |               0 |          0 |          0 |              0 |
| Memory cache      |       87.23% |       55.56% |              21 |          0 |          0 |             50 |
| Load dependencies |       90.16% |       33.33% |               3 |          0 |          0 |             46 |
| Branches          |       77.78% |          N/A |               0 |          0 |          0 |              0 |
| Multiply/divide   |       98.81% |          N/A |               0 |        264 |        260 |              0 |
| Loop ALU          |       99.95% |          N/A |               0 |          0 |          0 |              0 |
| Loop unrolled     |       99.94% |          N/A |               0 |          0 |          0 |              0 |
| Loop memory       |       99.96% |       99.80% |           1,000 |          0 |          0 |             15 |

The hit rate is hits / cache accesses, based on the implemented cache's counters. Instruction-cache requests are continuously asserted in this design, so the counter measures the RTL's lookup activity, not a one-to-one count of retired instructions. The terminal output displays 100% when no data-cache accesses occur; the table instead marks those cases N/A. Stall indicators can overlap; the columns should not be added as mutually exclusive cycle categories.

### Interpreting performance

- **Cold-start workloads:** The 19–21 instruction programs are useful for targeted correctness tests but are heavily affected by initial cache refills and pipeline overhead.
- **Sustained throughput:** The three longer loops provide a better view of repeated execution. The unrolled loop has the highest IPC (0.8403), reaching about 70 MIPS at 83.33 MHz. Its CPI is approximately 21% lower than the ALU loop based on the saved CSV; the workloads have different instruction mixes/counts, so this is not a claim of equivalent-work speedup.
- **Memory behavior:** The memory loop records 999 D-cache hits out of 1,001 accesses and 1,000 load-use stall cycles. High hit rate does not eliminate register dependencies.
- **Arithmetic bottleneck:** The multiply/divide workload records 264 divider and 260 multiplier stall cycles within 571 measured cycles, showing the opportunity for lower-latency multi-cycle execution units.

## FPGA Implementation

### Target and toolchain

| Property              | Value                                          |
| --------------------- | ---------------------------------------------- |
| FPGA                  | AMD/Xilinx Artix-7 `xc7a35tcpg236-1`           |
| Design top            | `top_fpga`                                     |
| Tool                  | Vivado 2023.1                                  |
| Clock constraint      | 12.000 ns (83.33 MHz)                          |
| Implementation status | Fully routed, specified timing constraints met |

### Resource utilization

The table distinguishes original synthesis results from the implementation's **post-placement** utilization report; the timing report is post-route.

| Resource              | Available | Synthesized | Placed | Placed utilization |
| --------------------- | --------: | ----------: | -----: | -----------------: |
| Slice LUTs            |    20,800 |       4,870 |  4,864 |             23.38% |
| Slice registers       |    41,600 |       7,791 |  7,791 |             18.73% |
| BRAM tiles (RAMB36E1) |        50 |           2 |      2 |              4.00% |
| DSP48E1               |        90 |           0 |      0 |              0.00% |
| Bonded I/O            |       106 |          16 |     16 |             15.09% |

The design uses LUT/carry-chain arithmetic rather than DSP multipliers. Block RAM provides backing storage. These results are for one implemented CPU, not the ten CPU instances used concurrently in the simulation testbench.

[ Synthesis utilization report ](docs/reports/synthesis_utilization.rpt) · [ Placed utilization report ](docs/reports/placed_utilization.rpt)

### Timing closure

![Vivado routed timing summary](docs/images/timing.png)

| Metric                                       | Final routed result |
| -------------------------------------------- | ------------------: |
| Worst setup slack (WNS)                      |           +0.430 ns |
| Total negative setup slack (TNS)             |            0.000 ns |
| Worst hold slack (WHS)                       |           +0.046 ns |
| Total negative hold slack (THS)              |            0.000 ns |
| Worst pulse-width slack (WPWS)               |           +4.750 ns |
| Failing setup / hold / pulse-width endpoints |           0 / 0 / 0 |

The worst setup path runs from the MEM/WB `MemtoReg_out_reg` clock pin to the NZCV `Flags_reg[2]` data input. It has an 11.549 ns data-path delay: 3.125 ns logic and 8.424 ns routing. This suggests that forwarding, result selection, ALU/flag generation and physical routing deserve attention in future timing optimization. Positive slack establishes closure at the **specified 12 ns constraint**, not operation at an independently verified higher clock frequency.

[Full routed timing report](docs/reports/routed_timing.rpt)

### Physical placement

![Implemented Artix-7 FPGA device view](docs/images/device.png)

_Vivado device view of the placed and routed design. This is an FPGA implementation analysis, not a photograph of running hardware._

The current XDC establishes the clock constraint only. The [routed DRC report](docs/reports/routed_drc.rpt) identifies missing board-specific pin assignments, I/O standards and configuration-voltage settings. These must be resolved for the actual board before bitstream generation and hardware validation.

## Repository Structure

The following is the intended source/documentation layout for the final repository. The Vivado project also keeps imported source copies beneath `ARMv8_CPU.srcs/`; keep the project references consistent with the source files used to build the release.

```text
ARMv8_CPU/
├── README.md
├── .gitignore
├── ARMv8_CPU.xpr
├── ARMv8_CPU.srcs/
├── rtl/
│   ├── alu.v
│   ├── cache.v
│   ├── cache_memory.v
│   ├── condcheck.v
│   ├── control.v
│   ├── core.v
│   ├── core_pipeline.v
│   ├── div_unit.v
│   ├── dmem.v
│   ├── IF_ID.v
│   ├── Imem.v
│   ├── mul_unit.v
│   ├── NextPC.v
│   ├── regfile.v
│   ├── setflags.v
│   ├── signext.v
│   ├── top.v
│   ├── top_cache.v
│   └── top_pipeline.v
├── fpga/
│   ├── constraints.xdc
│   └── top_fpga.v
├── tests/
│   ├── programs/
│   └── testbenches/
├── docs/
│   ├── images/
│   ├── schematics/
│   └── reports/
└── results/
```

## Getting Started

### Prerequisites

- AMD/Xilinx Vivado 2023.1 with Artix-7 device support and XSim.
- The Verilog design sources, FPGA wrapper, XDC constraints, testbenches and hexadecimal program images.
- A local copy of the repository. VS Code is useful for editing Verilog, Markdown and the program files; Vivado is used for simulation and implementation.

### Run the ten-workload benchmark suite

1. Clone or download the repository and open `ARMv8_CPU.xpr` in Vivado.
2. Ensure all ten files are present in `tests/programs/benchmarks/`: `mixed.hex`, `alu.hex`, `dependencies.hex`, `memory_cache.hex`, `load_dependencies.hex`, `branches.hex`, `mul_div.hex`, `loop_alu.hex`, `loop_unrolled.hex`, `loop_mem.hex`.
3. In the **active project copy** of `top_tb.v`, change the `BENCH_DIR` macro to the absolute path of that folder (forward slashes, including a trailing slash). For example:

   ```verilog
   `ifndef BENCH_DIR
     `define BENCH_DIR "C:/projects/ARMv8-CPU/tests/programs/benchmarks/"
   `endif
   ```

   The testbench concatenates each filename onto this directory. Do not leave a machine-specific path from a different computer. If Vivado uses imported files, ensure the edited file is the one listed under Simulation Sources.

4. Set `top_tb` as the simulation top. Run **Behavioral Simulation**, then enter in the simulator Tcl console:

   ```tcl
   run -all
   ```

5. The console should print the ten-workload summary and `RESULT: ALL 10 BENCHMARKS PASSED` for the reference revision. The testbench also writes `benchmark_summary.csv` to XSim's working directory.

Neither the old Python benchmark automation nor the old benchmark runner is required for these ten workloads because their expected results are embedded in `top_tb.v`. The corresponding hex programs **are** required. They must match the version of the golden values in the testbench.

To run individual tests, select the required simulation top (for example `tb_mul_unit`, `tb_div_unit`, or `tb_cache`) and run the simulation to completion. Some legacy testbenches use their own absolute program paths and will need those paths updated.

### Reproduce FPGA synthesis and implementation

1. Select `top_fpga` as the **design** top, not the benchmark testbench.
2. Target `xc7a35tcpg236-1`. Include the cache/core/FPGA sources and make sure the default program-file parameter in `top_cache.v` points to an available program image. The FPGA wrapper uses that default to initialize the memory.
3. Use the `fpga/constraints.xdc` clock constraint (or its imported project copy):

   ```tcl
   create_clock -period 12.000 -name Clk [get_ports Clk]
   ```

4. Run Synthesis and Implementation. Open the implemented design and generate reports:

   ```tcl
   report_utilization
   report_timing_summary
   report_drc
   ```

5. Confirm nonnegative setup and hold slack and no failing timing endpoints. Exact placement and timing can vary with Vivado version, implementation settings, initial memory contents and RTL changes.

Before attempting physical FPGA programming, supply board-specific pin and electrical constraints, resolve DRC findings, generate the bitstream and validate the design on the actual hardware. Do not assume timing closure alone makes the board-ready design complete.

## Running Custom Programs

The memory model loads a text file of 32-bit hexadecimal instructions using `$readmemh`. Each line is one 8-hex-digit instruction word, in program order. Four instructions are packed into each 128-bit memory line.

For example, the following simple supported program creates two constants, adds them and enters the self-branch sentinel:

```text
D28000A1
D28000E2
8B020023
14000000
```

| Address | Instruction    | Effect               |
| ------: | -------------- | -------------------- |
|    0x00 | MOVZ X1, #5    | X1 = 5               |
|    0x04 | MOVZ X2, #7    | X2 = 7               |
|    0x08 | ADD X3, X1, X2 | X3 = 12              |
|    0x0C | B .            | Self-branch sentinel |

Save the file as a new `.hex` image. To add a formal regression for it, instantiate another `bench_runner` or adapt an existing instance in `top_tb.v`:

- Set `PROGRAM_FILE` and the correct `HALT_PC` (0x0C in this example).
- Choose a new `BENCH_ID` and add expected values to its golden-register case; unspecified registers default to zero.
- Calculate the expected retired count using the same sentinel convention and expected stores using an independent reference or manual instruction trace.
- Update the parent testbench's completion wait, PASS/FAIL counting, displayed rows and CSV output to include the new runner if adding a workload.

Do not simply replace a reference hex file without updating the corresponding golden checks; the testbench would no longer test the same program.

## Limitations and Future Work

This release intentionally prioritizes verified functionality, reproducible measurements and a timing-clean FPGA implementation.

### Current limitations

- Selected 64-bit AArch64 encodings only; no full ISA compliance, exception/interrupt handling, privilege levels, MMU, stack-pointer behavior, or general unaligned/subword memory access support.
- Single-issue in-order pipeline, no dynamic branch prediction, and multi-cycle arithmetic stalls.
- Current cache geometry is fixed in the underlying RTL; no general cache-coherence protocol or external DDR controller.
- Reference tests are directed and not an exhaustive coverage or formal verification suite. Golden checks cover final registers, retired count and store count, not all architectural state.
- The register file and flags use initial values rather than an explicit runtime reset port. A system reset after execution should not be assumed to clear all architectural state.
- Board-specific pin/voltage constraints, bitstream validation and physical FPGA measurements are still pending.
- Custom benchmarks report simulated performance, not standardized scores or measured silicon throughput.

### Future improvements

- Investigate pipelined DSP-based multiplication or higher-radix arithmetic to reduce stalls without sacrificing timing closure.
- Reduce the critical-path delay and target a 10 ns / 100 MHz clock constraint.
- Explore cache capacity, associativity, replacement policy and memory-arbitration trade-offs.
- Expand instruction coverage and add stronger randomized/golden-model verification.
- Add a portable benchmark invocation and retain the original reference-model generation workflow as optional developer tooling.
- Complete board-specific constraints and validate operation on physical FPGA hardware.

The next optimization phase will be evaluated against this ten-workload, 12 ns baseline rather than trading correctness or timing closure for a better isolated metric.
