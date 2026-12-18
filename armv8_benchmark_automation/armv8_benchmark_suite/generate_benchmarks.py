#!/usr/bin/env python3
"""Generate six benchmark images for the user's ARMv8-based CPU subset."""
from pathlib import Path
import json

OUT = Path(__file__).resolve().parent / "benchmarks"
OUT.mkdir(exist_ok=True)

def movz(rd, imm16, hw=0):
    return 0xD2800000 | ((hw & 3) << 21) | ((imm16 & 0xFFFF) << 5) | rd

def addi(rd, rn, imm):
    return 0x91000000 | ((imm & 0xFFF) << 10) | (rn << 5) | rd

def subi(rd, rn, imm):
    return 0xD1000000 | ((imm & 0xFFF) << 10) | (rn << 5) | rd

def rtype(base, rd, rn, rm):
    return base | (rm << 16) | (rn << 5) | rd

def add(rd, rn, rm): return rtype(0x8B000000, rd, rn, rm)
def sub(rd, rn, rm): return rtype(0xCB000000, rd, rn, rm)
def and_(rd, rn, rm): return rtype(0x8A000000, rd, rn, rm)
def orr(rd, rn, rm): return rtype(0xAA000000, rd, rn, rm)
def eor(rd, rn, rm): return rtype(0xCA000000, rd, rn, rm)
def adds(rd, rn, rm): return rtype(0xAB000000, rd, rn, rm)
def subs(rd, rn, rm): return rtype(0xEB000000, rd, rn, rm)
def ands(rd, rn, rm): return rtype(0xEA000000, rd, rn, rm)
def mul(rd, rn, rm): return rtype(0x9B007C00, rd, rn, rm)
def udiv(rd, rn, rm): return rtype(0x9AC00800, rd, rn, rm)
def sdiv(rd, rn, rm): return rtype(0x9AC00C00, rd, rn, rm)
def lslv(rd, rn, rm): return rtype(0x9AC02000, rd, rn, rm)
def lsrv(rd, rn, rm): return rtype(0x9AC02400, rd, rn, rm)
def asrv(rd, rn, rm): return rtype(0x9AC02800, rd, rn, rm)

def ldur(rt, rn, imm9=0):
    return 0xF8400000 | ((imm9 & 0x1FF) << 12) | (rn << 5) | rt

def stur(rt, rn, imm9=0):
    return 0xF8000000 | ((imm9 & 0x1FF) << 12) | (rn << 5) | rt

def cbz(rt, byte_offset):
    assert byte_offset % 4 == 0
    imm19 = (byte_offset // 4) & 0x7FFFF
    return 0xB4000000 | (imm19 << 5) | rt

def branch(byte_offset):
    assert byte_offset % 4 == 0
    imm26 = (byte_offset // 4) & 0x3FFFFFF
    return 0x14000000 | imm26

NOP = movz(31, 0)
HALT = 0x14000000  # B . at PC 0x50

# The known mixed benchmark image from the user's verified 243-cycle run.
mixed = [
    0xD2800C81, 0xD28000E2, 0x9B027C23, 0xF8000003, 0x9AC20864,
    0x9AC20C25, 0xCB0103E6, 0x9AC20CC7, 0xD2800C68, 0x9ADF0828,
    0xD2800029, 0xD280018A, 0x9ACA212B, 0x9AC2256C, 0xCB0B03ED,
    0x9AC229AE, 0x9AC225AF, 0xF8400010, 0xF800800E, 0xF8408011,
    HALT
]

alu = [
    movz(1,100), movz(2,7), add(3,1,2), sub(4,3,2),
    and_(5,1,2), orr(6,1,2), eor(7,1,2),
    addi(8,7,5), subi(9,8,4), movz(10,0x00F0),
    lslv(11,10,2), lsrv(12,11,2), movz(13,0x8000,3),
    asrv(14,13,2), adds(15,1,2), subs(16,1,2), ands(17,1,2)
]
alu += [NOP] * (20-len(alu)) + [HALT]

dependencies = [
    movz(1,3), movz(2,4), add(3,1,2), add(4,3,2),
    sub(5,4,1), eor(6,5,3), add(7,6,5), sub(8,7,4),
    orr(9,8,1), and_(10,9,2), addi(11,10,9), subi(12,11,5),
    add(13,12,11), sub(14,13,12), add(15,14,1), sub(16,15,2),
    add(17,16,3), eor(18,17,1), add(19,18,2)
]
dependencies += [NOP] * (20-len(dependencies)) + [HALT]

# Stores/loads use byte offsets. X1 is the base address.
memory_cache = [
    movz(1,0x100), movz(2,0x1234), stur(2,1,0), ldur(3,1,0),
    addi(4,3,1), stur(4,1,8), ldur(5,1,8), add(6,5,3),
    stur(6,1,16), ldur(7,1,16), ldur(8,1,0), add(9,7,8),
    stur(9,1,24), ldur(10,1,24)
]
memory_cache += [NOP] * (20-len(memory_cache)) + [HALT]

# Explicit load-use cases immediately following each load.
load_dependencies = [
    movz(1,0x180), movz(2,15), stur(2,1,0), ldur(3,1,0),
    add(4,3,2), add(5,4,3), stur(5,1,8), ldur(6,1,8),
    sub(7,6,4), add(8,7,5), eor(9,8,6), add(10,9,7),
    stur(10,1,16), ldur(11,1,16), add(12,11,10),
    sub(13,12,11), add(14,13,12)
]
load_dependencies += [NOP] * (20-len(load_dependencies)) + [HALT]

# CBZ skips word 2; B skips word 5. Both targets are forward and word-aligned.
branches = [
    movz(1,0),                 # PC 0x00
    cbz(1,8),                  # PC 0x04 -> PC 0x0C
    movz(2,99),                # PC 0x08 skipped
    movz(2,7),                 # PC 0x0C
    branch(8),                 # PC 0x10 -> PC 0x18
    movz(3,88),                # PC 0x14 skipped
    movz(3,11),                # PC 0x18
    add(4,2,3),                # PC 0x1C
]
branches += [NOP] * (20-len(branches)) + [HALT]

mul_div = [
    movz(1,100), movz(2,7), mul(3,1,2), udiv(4,3,2), sdiv(5,3,2),
    sub(6,31,1), sdiv(7,6,2), udiv(8,6,2), mul(9,3,2),
    udiv(10,9,2), mul(11,7,2), sdiv(12,11,2), add(13,3,9),
    sub(14,13,3), mul(15,14,2), udiv(16,15,2), sdiv(17,6,1)
]
mul_div += [NOP] * (20-len(mul_div)) + [HALT]

programs = {
    "mixed": (mixed, 21, "Known mixed benchmark; expected baseline from prior run: 243 cycles, 21 retired."),
    "alu": (alu, 21, "ALU arithmetic, logic, immediate operations, shifts and flag-setting instructions."),
    "dependencies": (dependencies, 21, "Register dependency and forwarding-heavy arithmetic chain."),
    "memory_cache": (memory_cache, 21, "Repeated stores/loads across cache blocks and offsets."),
    "load_dependencies": (load_dependencies, 21, "Load-use hazard and dependent memory operations."),
    "branches": (branches, 19, "CBZ and unconditional branch taken; two instructions are skipped."),
    "mul_div": (mul_div, 21, "Multiply, signed divide and unsigned divide operations.")
}

manifest = {"halt_pc": 0x50, "halt_instruction": "14000000", "programs": {}}
for name, (words, retired, description) in programs.items():
    if len(words) != 21:
        raise ValueError(f"{name}: expected exactly 21 words including sentinel, got {len(words)}")
    path = OUT / f"{name}.hex"
    path.write_text("".join(f"{w:08X}\n" for w in words), encoding="ascii")
    manifest["programs"][name] = {
        "file": path.name,
        "words": len(words),
        "expected_retired": retired,
        "description": description
    }

(OUT / "benchmark_manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
print(f"Generated {len(programs)} benchmark images in: {OUT}")
for name, data in manifest["programs"].items():
    print(f"{name:18s} words={data['words']:2d} expected_retired={data['expected_retired']}")
