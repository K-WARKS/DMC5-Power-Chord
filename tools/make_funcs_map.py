"""Build an address -> Type::Method map from REFramework's il2cpp_dump.json (streamed; ~400 MB is fine).

usage: python make_funcs_map.py il2cpp_dump.json funcs.tsv
"""
import re, sys
src, dst = sys.argv[1], sys.argv[2]
rt = re.compile(r'^    "([^"]+)": \{$')
rm = re.compile(r'^            "([^"]+)": \{$')
rf = re.compile(r'^                "function": "([0-9a-f]+)"')
t = m = None
inmethods = False
rows = set()
with open(src, encoding="utf8", errors="ignore") as f:
    for line in f:
        line = line.rstrip("\n")
        a = rt.match(line)
        if a:
            t = a.group(1); continue
        if line.startswith('        "methods": {'):
            inmethods = True; continue
        if line.startswith('        "'):
            inmethods = False
        if inmethods:
            b = rm.match(line)
            if b:
                m = b.group(1); continue
            c = rf.match(line)
            if c:
                rows.add(f"{c.group(1)}\t{t}::{m}")
with open(dst, "w", encoding="utf8") as out:
    for r in sorted(rows):
        out.write(r + "\n")
print(len(rows), "methods")
