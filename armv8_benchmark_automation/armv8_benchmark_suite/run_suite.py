#!/usr/bin/env python3
"""Generate images and run them sequentially in Vivado batch mode."""
from pathlib import Path
import argparse, subprocess, json, shutil, re, sys

ROOT = Path(__file__).resolve().parent
PROGRAMS = ROOT / "benchmarks"
RESULTS = ROOT / "results"
RESULTS.mkdir(exist_ok=True)

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--vivado", required=True, help="Path to vivado.bat, e.g. C:/Xilinx/Vivado/2023.1/bin/vivado.bat")
    ap.add_argument("--project", required=True, help="Full path to ARMv8_CPU.xpr")
    ap.add_argument("--tb-destination", required=True, help="Destination path for tb_benchmark_suite.v inside your project")
    args = ap.parse_args()

    subprocess.run([sys.executable, str(ROOT / "generate_benchmarks.py")], check=True)
    project = Path(args.project).resolve()
    tb_dest = Path(args.tb_destination).resolve()
    tb_dest.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(ROOT / "tb_benchmark_suite.v", tb_dest)

    manifest = json.loads((PROGRAMS / "benchmark_manifest.json").read_text())
    tcl = RESULTS / "run_benchmark_suite.tcl"
    lines = [
        f'open_project {{{project.as_posix()}}}',
        f'add_files -fileset sim_1 {{{tb_dest.as_posix()}}}',
        'set_property top tb_benchmark_suite [get_filesets sim_1]',
        'update_compile_order -fileset sim_1',
        'set project_name [get_property NAME [current_project]]',
        'set project_dir [get_property DIRECTORY [current_project]]',
        'set sim_log [file join $project_dir "$project_name.sim" sim_1 behav xsim xsim.log]',
    ]
    for name, info in manifest["programs"].items():
        image = (PROGRAMS / info["file"]).resolve().as_posix()
        outlog = (RESULTS / f"{name}.log").resolve().as_posix()
        lines += [
            f'puts "\\n========== RUNNING {name.upper()} =========="',
            f'set_property generic [format {{PROGRAM_FILE="%s" EXPECTED_RETIRED={info["expected_retired"]} HALT_PC=80}} {{{image}}}] [get_filesets sim_1]',
            'launch_simulation -simset sim_1 -mode behavioral',
            'run all',
            'close_sim',
            f'if {{[file exists $sim_log]}} {{file copy -force $sim_log {{{outlog}}}}}',
        ]
    lines += ['close_project', 'puts "BENCHMARK_SUITE_FINISHED"']
    tcl.write_text("\n".join(lines) + "\n", encoding="utf-8")

    vivado = str(Path(args.vivado))
    if vivado.lower().endswith((".bat", ".cmd")):
        cmd = ["cmd.exe", "/c", vivado, "-mode", "batch", "-source", str(tcl)]
    else:
        cmd = [vivado, "-mode", "batch", "-source", str(tcl)]
    print("Launching:", " ".join(f'"{x}"' if " " in x else x for x in cmd))
    completed = subprocess.run(cmd, cwd=str(project.parent))
    if completed.returncode != 0:
        raise SystemExit(f"Vivado exited with code {completed.returncode}. Inspect {tcl} and Vivado logs.")
    print("Vivado batch run completed. Logs are in", RESULTS)

if __name__ == "__main__":
    main()
