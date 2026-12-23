#!/usr/bin/env python3
"""From which frame of its landing the boot can take a demon, and from which on it is flat: the table FLAT in src/moves.lua.
    KIT=<research kit> BLAKE=<blake-warks> landing_frames.py 0000:0000_damage 0002:0002_damage2 ...
take: hip, stomach and chest under what they have lying, and 0.5 m, and slower than 4.5 m/s from there on; flat: under the same and 0.1 m, for good. up: it ends on its back (its chest is turned as in 601, not as in 501).
Heights are as seen from the root at the end: some motions carry an offset in their root (Judecca's 202 lies 3.2 m down), the game only uses its movement."""
import os, sys
KIT, BLAKE = os.environ['KIT'], os.environ['BLAKE']; sys.path[:0] = [BLAKE + '/tools']
from mot import motlist, local, world
import numpy as np
LAND = [202, 205, 212, 215, 232, 251, 252, 303, 402, 403, 500, 600]
def table(e, f, speed=4.5):
    ids = {i: m for i, m in motlist(f'{KIT}/sh/outem/natives/x64/animation/enemy/em{e}/motlist/em{f}.motlist.85')[2].items() if m}
    most = max(ids.values(), key=lambda m: len(m.bones)); rest = local(most, np.zeros(1)); names = [b['name'] for b in most.bones]
    J = [n for n in ('Hip', 'Stomach', 'Chest', 'Chest1') if n in names]
    def heights(m):
        fr = np.arange(0, int(m.frames) + 1.0); loc = local(m, fr)
        for n, (t, q) in rest.items():
            if n not in loc: loc[n] = (np.repeat(t[:1], len(fr), 0), np.repeat(q[:1], len(fr), 0))
        W = world(most.bones, loc); P = np.stack([W[n][0] for n in J], 1); P[:, :, 1] -= W['root'][0][-1, 1]; return P, W[J[-1]][1][-1]
    low = {i: heights(ids[i]) for i in (601, 501) if i in ids}; turned = {i: x[1] for i, x in low.items()}; low = {i: x[0][0, :, 1].round(2).tolist() for i, x in low.items()}; out = {}
    tilt = lambda q, axis: (lambda v: 2 * (v[1] * (np.dot(q[:3], v)) + q[3] * np.cross(q[:3], v)[1]) + (q[3] ** 2 - np.dot(q[:3], q[:3])) * v[1])(np.eye(3)[axis])
    top = max([max(v) for v in low.values()] or [0.2])
    for i in LAND:
        if i not in ids: continue
        P, q = heights(ids[i]); near = min(turned, key=lambda k: sum((tilt(q, a) - tilt(turned[k], a)) ** 2 for a in range(3))) if turned else 0; hi = P[:, :, 1].max(1); v = np.r_[np.linalg.norm(np.diff(P.mean(1), axis=0), axis=1) * 60, 0]
        good = lambda ok: next((k for k in range(len(ok)) if ok[k:].all()), None)
        a, z = good((hi < max(0.7, top + 0.5)) & (v < speed)), good(hi < max(0.3, top + 0.1)); out[i] = (a, z, int(ids[i].frames), round(float(hi[-1]), 2), near == 601)
    return J, low, out
if __name__ == '__main__':
    for x in sys.argv[1:]:
        J, low, out = table(*x.split(':')); print(x, J, 'lying', low); print('   ', '  '.join(f'[{i}] {a}/{z} of {n}, ends {h}{" up" if up else ""}' for i, (a, z, n, h, up) in out.items()))
        print('    {', ', '.join('[%d] = { %d, %d%s }' % (i, a, max(a, z), ', up = true' if up else '') for i, (a, z, n, h, up) in out.items() if a is not None and z is not None), '}')
