#!/usr/bin/env python3
"""From which frame of its landing the boot can take a demon, and from which on it is flat: the table FLAT in src/moves.lua.
    KIT=<research kit> BLAKE=<blake-warks> landing_frames.py 0000:0000_damage 0002:0002_damage2 ...
take: hip, stomach and chest under 0.7 m over the ground and slower than 4.5 m/s from there on; flat: under what they have lying, and 0.1 m, for good.
Heights are as seen from the root at the end: some motions carry an offset in their root (Judecca's 202 lies 3.2 m down), the game only uses its movement."""
import os, sys
KIT, BLAKE = os.environ['KIT'], os.environ['BLAKE']; sys.path[:0] = [BLAKE + '/tools']
from mot import motlist, local, world
import numpy as np
LAND = [202, 205, 212, 215, 232, 251, 252, 303, 402, 403, 500, 600]
def table(e, f, take=0.7, speed=4.5):
    ids = {i: m for i, m in motlist(f'{KIT}/sh/outem/natives/x64/animation/enemy/em{e}/motlist/em{f}.motlist.85')[2].items() if m}
    most = max(ids.values(), key=lambda m: len(m.bones)); rest = local(most, np.zeros(1)); names = [b['name'] for b in most.bones]
    J = [n for n in ('Hip', 'Stomach', 'Chest') if n in names]; J += ['Neck'] if 'Chest' not in names and 'Neck' in names else []
    def heights(m):
        fr = np.arange(0, int(m.frames) + 1.0); loc = local(m, fr)
        for n, (t, q) in rest.items():
            if n not in loc: loc[n] = (np.repeat(t[:1], len(fr), 0), np.repeat(q[:1], len(fr), 0))
        W = world(most.bones, loc); P = np.stack([W[n][0] for n in J], 1); P[:, :, 1] -= W['root'][0][-1, 1]; return P
    low = {i: heights(ids[i])[0, :, 1].round(2).tolist() for i in (601, 501) if i in ids}; top = max([max(v) for v in low.values()] or [0.2]); out = {}
    for i in LAND:
        if i not in ids: continue
        P = heights(ids[i]); hi = P[:, :, 1].max(1); v = np.r_[np.linalg.norm(np.diff(P.mean(1), axis=0), axis=1) * 60, 0]
        good = lambda ok: next((k for k in range(len(ok)) if ok[k:].all()), None)
        a, z = good((hi < take) & (v < speed)), good(hi < max(0.3, top + 0.1)); out[i] = (a, z, int(ids[i].frames), round(float(hi[-1]), 2))
    return J, low, out
if __name__ == '__main__':
    for x in sys.argv[1:]:
        J, low, out = table(*x.split(':')); print(x, J, 'lying', low); print('   ', '  '.join(f'[{i}] {a}/{z} of {n}, ends {h}' for i, (a, z, n, h) in out.items()))
