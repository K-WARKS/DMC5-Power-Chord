"""The fire on the kick while Balrog burns (private build only; the result is game data and stays out of the repo).
usage: python3 tools/build_fire.py <game's effect> <out folder>      kit outbf.tar: efd_03_pl0100_005_122.efx.1769672
Capcom's fire for his burning straight kicks (Dante's effect 4-153) hangs on the left foot; ours is the right one. The names are of one length, so only their first letter changes."""
import os, sys
d = open(sys.argv[1], 'rb').read(); assert d[:4] == b'efxr'; out = os.path.join(sys.argv[2], 'natives/x64/vfx/effectediter/efd_player/efd_pl0100/efd_03_pl0100_pc_fire.efx.1769672'); n = 0
for name in ('_Toe\0', '_Foot\0'):
    a, b = ('L' + name).encode('utf-16le'), ('R' + name).encode('utf-16le'); n += d.count(a); d = d.replace(a, b)
assert n == 6 and 'L_'.encode('utf-16le') not in d, n
os.makedirs(os.path.dirname(out), exist_ok=True); open(out, 'wb').write(d); print(n, 'layers on the right foot', out)
