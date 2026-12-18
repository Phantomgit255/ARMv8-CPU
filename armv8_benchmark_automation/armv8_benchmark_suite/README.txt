# ARMv8 CPU benchmark automation

## Files
- `generate_benchmarks.py`: creates seven `.hex` workloads and a manifest.
- `tb_benchmark_suite.v`: one reusable testbench. It receives `PROGRAM_FILE`, `EXPECTED_RETIRED`, and `HALT_PC` as simulation generics.
- `run_suite.py`: generates images, adds the testbench to the Vivado project, and launches one simulation per workload.
- `parse_results.py`: extracts completed result blocks from the copied xsim logs into `results/benchmark_results.csv`.
- `benchmarks/`: generated program images.
- `results/`: Vivado logs and generated Tcl.

## Workloads
1. `mixed`: preserves the 21-word mixed program from the known 243-cycle run.
2. `alu`: arithmetic, logic, immediate arithmetic, shifts, and flag-setting.
3. `dependencies`: register forwarding-heavy arithmetic chain.
4. `memory_cache`: repeated loads/stores at offsets 0, 8, 16, and 24.
5. `load_dependencies`: explicit load-use dependency cases.
6. `branches`: CBZ and unconditional branch, with two skipped words.
7. `mul_div`: multiply, signed divide, and unsigned divide.

All images place `B .` at byte PC `0x50`. The branch benchmark retires 19 instructions because two words are skipped; the others expect 21 including the sentinel.

## Run
Open a Windows Command Prompt and run:

```bat
python generate_benchmarks.py
python run_suite.py --vivado "C:\Xilinx\Vivado\2023.1\bin\vivado.bat" --project "C:\Users\YOUR_USER\OneDrive\Desktop\ARMv8_CPU\ARMv8_CPU.xpr" --tb-destination "C:\Users\YOUR_USER\OneDrive\Desktop\ARMv8_CPU\tests\testbenches\tb_benchmark_suite.v"
```

Change the Vivado path, project path, and testbench destination to your actual locations.

## Important notes
- Run this on a copy of your Vivado project first.
- The runner adds the generated testbench to `sim_1` and sets it as simulation top.
- It uses the uploaded project's `top_cache` parameter path mechanism; the program file is selected per simulation through the testbench generic.
- Check the `mixed` result first. It should be close to the known 243-cycle result, but exact equality is not guaranteed if the local testbench/RTL differs from the uploaded archive. After the Vivado run, execute `python parse_results.py` to make the CSV.
- The benchmark suite is a functional/performance simulation suite, not physical FPGA board validation.
- ALU flags and branch-condition behavior are not exhaustively verified by this suite.
- Review each log for `BENCHMARK_RESULT_BEGIN` and `BENCHMARK_RESULT_END`. A `BENCHMARK_TIMEOUT` means that workload did not complete.
- The generated images use only encodings present in the supplied `control.v` and ALU datapath, but actual execution must be validated in Vivado.
