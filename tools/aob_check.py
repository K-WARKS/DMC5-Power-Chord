"""Check a trainer's AOB cache (pattern=rva lines, e.g. Collab Trainer AOBList.ini) against the current exe.

usage: python aob_check.py AOBList.ini [missing.txt]
Reports patterns that still match once (and whether the address moved), match several times, or are gone.
"""
import re, sys
from collections import Counter
from common import exe, sections

def rva(fo):
    for va, raw, rsize, _ in sections.values():
        if raw <= fo < raw + rsize: return fo - raw + va
def tok(t):
    try:
        v = int(t, 16)
        if 0 <= v < 256 and len(t) <= 2: return re.escape(bytes([v]))
    except ValueError: pass
    return b"."
lines = [l.strip() for l in open(sys.argv[1], encoding="utf8", errors="ignore") if "=" in l]
same = moved = multi = missing = 0; miss = []; shifts = Counter()
for l in lines:
    pat, off = l.rsplit("=", 1)
    rx = b"".join(tok(t) for t in pat.split())
    ms = [m.start() for m in re.finditer(rx, exe, re.S)][:3]
    if not ms: missing += 1; miss.append(pat)
    elif len(ms) > 1: multi += 1
    elif rva(ms[0]) == int(off, 16): same += 1
    else: moved += 1; shifts[rva(ms[0]) - int(off, 16)] += 1
print(f"total={len(lines)} same_addr={same} moved={moved} ambiguous={multi} missing={missing}")
if len(sys.argv) > 2: open(sys.argv[2], "w").write("\n".join(miss))
