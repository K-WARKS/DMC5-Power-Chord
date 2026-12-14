"""Find direct (E8 rel32) call sites of functions. No hits usually means virtual/delegate calls.

usage: python callers.py 0x141a4bba0 [...]
"""
import re, struct, sys
from common import text, traw, fo2va, owner, func_names

for a in sys.argv[1:]:
    tgt = int(a, 16); res = []
    for m in re.finditer(rb"\xe8", text):
        i = m.start()
        if i + 5 > len(text): break
        rel = struct.unpack_from("<i", text, i + 1)[0]
        va = fo2va(traw + i)
        if va + 5 + rel == tgt: res.append(va)
    print("==", func_names.get(tgt, "?"), len(res))
    for va in res[:40]:
        f = owner(va); print(f"   {f[1]} +{va - f[0]:x}")
