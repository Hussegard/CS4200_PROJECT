import random, sys, subprocess, re, os
SRC = "/home/claude/CS4200_fresh/src"
Q = "/home/claude/qtrvsim/build/target/qtrvsim_cli"
HEAD = """.text
.globl _start
_start:
    la a0, matrix
    li a1, %d
    li a2, %d
    la a3, sum
    jal ra, sum_columns
    or s11, a0, zero      # keep overflow flag for inspection
    li a7, 93
    ecall
"""
def gen(part, nrow, ncol, vals, hw=False):
    path = f"/home/claude/work/hw/part{part}_hw.s" if hw else f"{SRC}/part{part}.s"
    code = open(path).read()
    data = ".data\n.org 0x10000\nmatrix:\n"
    for r in range(nrow):
        data += "  .word " + ",".join(str(v) for v in vals[r]) + "\n"
    data += "sum:\n  .space %d\n" % (4*ncol)
    return HEAD % (nrow, ncol) + code + "\n" + data
def run(asm, extra="", dcache="lru,64,4,1,wt", icache="lru,64,4,1", ncol=0, fname="t"):
    open(fname+".s","w").write(asm)
    base = f"--asm --pipelined --hazard-unit forward --branch-predictor always_not_taken,ignored,0,0,0 {extra}"
    if icache: base += f" --i-cache {icache}"
    if dcache: base += f" --d-cache {dcache}"
    sy = subprocess.run(f"{Q} --asm --only-dump --dump-symbol-table {fname}.s", shell=True, capture_output=True, text=True)
    out = sy.stdout + sy.stderr
    m = re.search(r"SYM\[sum\]\s*:\s*(0x[0-9a-fA-F]+)", out); mm = re.search(r"SYM\[matrix\]\s*:\s*(0x[0-9a-fA-F]+)", out)
    assert mm and int(mm.group(1),16) == 0x10000, "matrix not at 0x10000: "+str(mm and mm.group(1))
    if not m: return None, out
    addr = m.group(1)
    cmd = f"{Q} {base} --dump-cycles --dump-cache-stats --dump-registers --dump-range {addr},{4*ncol},{fname}.out {fname}.s"
    r = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=280)
    txt = r.stdout + r.stderr
    sums = [int(x,16) for x in open(fname+".out").read().split()] if os.path.exists(fname+".out") else []
    cyc = re.search(r"^cycles:\s*(\d+)", txt, re.M)
    s11 = re.search(r"R27:0x([0-9a-fA-F]+)", txt)
    return dict(sums=sums, cycles=int(cyc.group(1)) if cyc else None, s11=int(s11.group(1),16) if s11 else None, txt=txt), None
