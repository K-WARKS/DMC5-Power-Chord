"""Disassemble functions by address or name substring, with call targets resolved to method names.

usage: python disasm.py 0x141860be0
       python disasm.py PlayerDante::checkSpecial0
"""
import sys
import capstone
from common import exe, va2fo, funcs, func_addrs, func_names, find_func

md = capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_64)
def dis(va, max_bytes=0x6000, max_ins=4000):
    i = func_addrs.index(va)
    end = funcs[i + 1][0] if i + 1 < len(funcs) else va + 0x400
    end = min(end, va + max_bytes)
    fo = va2fo(va)
    for n, ins in enumerate(md.disasm(exe[fo:fo + (end - va)], va)):
        t = ins.op_str
        if ins.mnemonic in ("call", "jmp") and t.startswith("0x") and int(t, 16) in func_names:
            t += " <" + func_names[int(t, 16)] + ">"
        print(f"  +{ins.address - va:04x} {ins.mnemonic} {t}")
        if n >= max_ins: break

for a in sys.argv[1:]:
    targets = [(int(a, 16), func_names.get(int(a, 16), "?"))] if a.startswith("0x") else find_func(a)
    for va, nm in targets:
        print("==", nm, hex(va)); dis(va)
