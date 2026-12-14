"""Shared helpers: load DevilMayCry5.exe and a function map built from the REFramework IL2CPP dump.

Set paths with environment variables (no paths are hard-coded):
  DMC5_EXE    path to DevilMayCry5.exe
  DMC5_FUNCS  path to the function map TSV made by make_funcs_map.py
"""
import bisect, os, struct, sys

EXE_PATH = os.environ.get("DMC5_EXE")
FUNCS_PATH = os.environ.get("DMC5_FUNCS")
if not EXE_PATH or not FUNCS_PATH:
    sys.exit("Set DMC5_EXE and DMC5_FUNCS (see tools/README.md)")

exe = open(EXE_PATH, "rb").read()
_pe = struct.unpack_from("<I", exe, 0x3C)[0]
_nsec = struct.unpack_from("<H", exe, _pe + 6)[0]
_optsz = struct.unpack_from("<H", exe, _pe + 20)[0]
base = struct.unpack_from("<Q", exe, _pe + 24 + 24)[0]
sections = {}
for i in range(_nsec):
    o = _pe + 24 + _optsz + i * 40
    name = exe[o:o + 8].rstrip(b"\0").decode()
    vsize, va, rsize, raw = struct.unpack_from("<IIII", exe, o + 8)
    sections[name] = (va, raw, rsize, vsize)
tva, traw, tsize, _ = sections[".text"]
text = exe[traw:traw + tsize]

def fo2va(fo): return base + tva + (fo - traw)
def va2fo(va): return va - base - tva + traw

funcs = []
for line in open(FUNCS_PATH, encoding="utf8"):
    addr, name = line.rstrip("\n").split("\t", 1)
    funcs.append((int(addr, 16), name))
funcs.sort()
func_addrs = [f[0] for f in funcs]
func_names = {a: n for a, n in funcs}

def owner(va):
    """Function (address, name) containing va, by nearest lower function start."""
    i = bisect.bisect_right(func_addrs, va) - 1
    return funcs[i] if i >= 0 else (0, "?")

def find_func(substr):
    return [(a, n) for a, n in funcs if substr in n]
