open_project {C:/Users/praha/OneDrive/Desktop/ARMv8_CPU/ARMv8_CPU.xpr}
add_files -fileset sim_1 {C:/Users/praha/OneDrive/Desktop/ARMv8_CPU/tests/testbenches/tb_benchmark_suite.v}
set_property top tb_benchmark_suite [get_filesets sim_1]
update_compile_order -fileset sim_1
set project_name [get_property NAME [current_project]]
set project_dir [get_property DIRECTORY [current_project]]
set sim_log [file join $project_dir "$project_name.sim" sim_1 behav xsim xsim.log]
puts "\n========== RUNNING MIXED =========="
set_property generic [format {PROGRAM_FILE="%s" EXPECTED_RETIRED=21 HALT_PC=80} {C:/Users/praha/Downloads/armv8_benchmark_automation/armv8_benchmark_suite/benchmarks/mixed.hex}] [get_filesets sim_1]
launch_simulation -simset sim_1 -mode behavioral
run all
close_sim
if {[file exists $sim_log]} {file copy -force $sim_log {C:/Users/praha/Downloads/armv8_benchmark_automation/armv8_benchmark_suite/results/mixed.log}}
puts "\n========== RUNNING ALU =========="
set_property generic [format {PROGRAM_FILE="%s" EXPECTED_RETIRED=21 HALT_PC=80} {C:/Users/praha/Downloads/armv8_benchmark_automation/armv8_benchmark_suite/benchmarks/alu.hex}] [get_filesets sim_1]
launch_simulation -simset sim_1 -mode behavioral
run all
close_sim
if {[file exists $sim_log]} {file copy -force $sim_log {C:/Users/praha/Downloads/armv8_benchmark_automation/armv8_benchmark_suite/results/alu.log}}
puts "\n========== RUNNING DEPENDENCIES =========="
set_property generic [format {PROGRAM_FILE="%s" EXPECTED_RETIRED=21 HALT_PC=80} {C:/Users/praha/Downloads/armv8_benchmark_automation/armv8_benchmark_suite/benchmarks/dependencies.hex}] [get_filesets sim_1]
launch_simulation -simset sim_1 -mode behavioral
run all
close_sim
if {[file exists $sim_log]} {file copy -force $sim_log {C:/Users/praha/Downloads/armv8_benchmark_automation/armv8_benchmark_suite/results/dependencies.log}}
puts "\n========== RUNNING MEMORY_CACHE =========="
set_property generic [format {PROGRAM_FILE="%s" EXPECTED_RETIRED=21 HALT_PC=80} {C:/Users/praha/Downloads/armv8_benchmark_automation/armv8_benchmark_suite/benchmarks/memory_cache.hex}] [get_filesets sim_1]
launch_simulation -simset sim_1 -mode behavioral
run all
close_sim
if {[file exists $sim_log]} {file copy -force $sim_log {C:/Users/praha/Downloads/armv8_benchmark_automation/armv8_benchmark_suite/results/memory_cache.log}}
puts "\n========== RUNNING LOAD_DEPENDENCIES =========="
set_property generic [format {PROGRAM_FILE="%s" EXPECTED_RETIRED=21 HALT_PC=80} {C:/Users/praha/Downloads/armv8_benchmark_automation/armv8_benchmark_suite/benchmarks/load_dependencies.hex}] [get_filesets sim_1]
launch_simulation -simset sim_1 -mode behavioral
run all
close_sim
if {[file exists $sim_log]} {file copy -force $sim_log {C:/Users/praha/Downloads/armv8_benchmark_automation/armv8_benchmark_suite/results/load_dependencies.log}}
puts "\n========== RUNNING BRANCHES =========="
set_property generic [format {PROGRAM_FILE="%s" EXPECTED_RETIRED=19 HALT_PC=80} {C:/Users/praha/Downloads/armv8_benchmark_automation/armv8_benchmark_suite/benchmarks/branches.hex}] [get_filesets sim_1]
launch_simulation -simset sim_1 -mode behavioral
run all
close_sim
if {[file exists $sim_log]} {file copy -force $sim_log {C:/Users/praha/Downloads/armv8_benchmark_automation/armv8_benchmark_suite/results/branches.log}}
puts "\n========== RUNNING MUL_DIV =========="
set_property generic [format {PROGRAM_FILE="%s" EXPECTED_RETIRED=21 HALT_PC=80} {C:/Users/praha/Downloads/armv8_benchmark_automation/armv8_benchmark_suite/benchmarks/mul_div.hex}] [get_filesets sim_1]
launch_simulation -simset sim_1 -mode behavioral
run all
close_sim
if {[file exists $sim_log]} {file copy -force $sim_log {C:/Users/praha/Downloads/armv8_benchmark_automation/armv8_benchmark_suite/results/mul_div.log}}
close_project
puts "BENCHMARK_SUITE_FINISHED"
