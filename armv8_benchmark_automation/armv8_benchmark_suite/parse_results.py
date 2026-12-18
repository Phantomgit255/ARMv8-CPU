
#!/usr/bin/env python3
"""Parse all benchmark result blocks from Vivado logs into CSV."""

from pathlib import Path
import csv
import re

ROOT = Path(__file__).resolve().parent
LOG_DIR = ROOT / "results"
OUT = LOG_DIR / "benchmark_results.csv"

KEYS = [
    "CYCLES", "RETIRED", "CPI", "IPC",
    "LOAD_USE_STALLS", "DIVIDER_STALLS",
    "MULTIPLIER_STALLS", "DATA_CACHE_STALLS",
    "BRANCHES_TAKEN", "CPU_STORES", "MEMORY_WRITES",
    "ICACHE_ACCESS", "ICACHE_HITS", "ICACHE_MISSES",
    "DCACHE_ACCESS", "DCACHE_HITS", "DCACHE_MISSES"
]

rows = []
seen = set()

for log in sorted(LOG_DIR.glob("*.log")):

    if log.name == "run_benchmark_suite.log":
        continue

    text = log.read_text(errors="ignore")

    blocks = re.findall(
        r"BENCHMARK_RESULT_BEGIN(.*?)BENCHMARK_RESULT_END",
        text,
        re.DOTALL
    )

    for block in blocks:

        vals = dict(
            re.findall(r"^([A-Z0-9_]+)=(.*)$", block, re.M)
        )

        program = vals.get("PROGRAM_FILE", "")
        benchmark = Path(program.replace("\\", "/")).stem

        if not benchmark:
            benchmark = log.stem

        # Avoid duplicate blocks copied from multiple logs.
        identity = (benchmark, vals.get("CYCLES"), vals.get("RETIRED"))

        if identity in seen:
            continue

        seen.add(identity)

        row = {"benchmark": benchmark}

        for key in KEYS:
            row[key.lower()] = vals.get(key, "")

        row["status"] = (
            "PASS"
            if vals.get("WB_VALID") == "0"
            and vals.get("ARB_STATE") == "00"
            else "CHECK"
        )

        rows.append(row)

if not rows:
    print("No completed benchmark result blocks found.")
else:

    fields = ["benchmark"] + [
        key.lower() for key in KEYS
    ] + ["status"]

    with OUT.open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=fields)
        writer.writeheader()
        writer.writerows(rows)

    print(f"\nWrote {len(rows)} benchmark rows to {OUT}\n")

    for row in rows:
        print(
            f"{row['benchmark']:20}"
            f" cycles={row['cycles']:>5}"
            f" retired={row['retired']:>3}"
            f" CPI={row['cpi']:>8}"
            f" {row['status']}"
        )
