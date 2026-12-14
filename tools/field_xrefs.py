"""List every instruction that uses a given displacement (e.g. a field offset), grouped by function.

usage: python field_xrefs.py 0x1888 [0x1890 ...] [--filter Dante]
Displacements are matched as disp32 and confirmed by disassembly (capstone).
"""
import struct, sys
from collections import defaultdict
import capstone
from common import text, traw, fo2va, owner

args = [a for a in sys.argv[1:] if not a.startswith("--")]
flt = None
if "--filter" in sys.argv:
    flt = sys.argv[sys.argv.index("--filter") + 1]
    args = [a for a in args if a != flt]
md = capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_64)

def hits(disp):
    pat = struct.pack("<I", disp); res = []; s = 0
    while True:
        i = text.find(pat, s)
        if i < 0: break
        s = i + 1
        for back in range(2, 9):
            st = i - back
            if st < 0: continue
            ins = next(md.disasm(text[st:st + 16], fo2va(traw + st)), None)
            if ins and ins.size > back + 3 and f"0x{disp:x}]" in ins.op_str:
                res.append((ins.address, f"{ins.mnemonic} {ins.op_str}")); break
    return res

for a in args:
    d = int(a, 16)
    by = defaultdict(list)
    for va, t in hits(d):
        by[owner(va)].append((va, t))
    print(f"== disp 0x{d:x}: {sum(len(v) for v in by.values())} hits")
    for (fa, nm), lst in sorted(by.items()):
        if flt and flt.lower() not in nm.lower(): continue
        print(f"{fa:x} {nm}: " + "; ".join(f"+{va - fa:x} {t}" for va, t in lst[:4]) + (" ..." if len(lst) > 4 else ""))
