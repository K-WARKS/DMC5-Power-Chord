#!/usr/bin/env python3
"""How far from the middle of a lying demon (between chest and stomach) the boot of the stomp meets its body, by the direction Dante comes from: the table OUT in src/moves.lua.
    KIT=<research kit> BLAKE=<blake-warks> boot_distance.py
Every 30 degrees, 0 from the head, 90 from the side of (z, -x) of the axis hip to chest. The boot (0.28 m high, toes to the middle) goes to the nearest place where it is on average not more than 0.08 m in the body, and the shin behind it is free."""
import os, sys
KIT, BLAKE = os.environ['KIT'], os.environ['BLAKE']; sys.path[:0] = [BLAKE + '/tools', BLAKE + '/tools/model']
from mot import motlist, local, world
from body import mesh, skin
import numpy as np
BOOT = 0.28; N = 'natives/x64/'
def lying(e, m, i):
    ids = {k: x for k, x in motlist(f'{KIT}/sh/outem/{N}animation/enemy/em{m}/motlist/em{m}_damage.motlist.85')[2].items() if x}
    if i not in ids: return None
    big = max(ids.values(), key=lambda x: len(x.bones)); L = local(big, np.zeros(1)); L.update(local(ids[i], np.zeros(1))); W = world(big.bones, L)
    v = skin(mesh(f'{KIT}/sh/outemm/{N}character/enemy/em{e}/em{e}.mesh.1808282334'), W, 0); c, s, h = (W[n][0][0] for n in ('Chest', 'Stomach', 'Hip')); p = (c + s) / 2; d = (c - h)[[0, 2]]; d /= np.linalg.norm(d); q = v[:, [0, 2]] - p[[0, 2]]
    return q @ d, q @ np.array([d[1], -d[0]]), v[:, 1]
def distances(body):
    a, b, y = body; out = []
    for w in range(0, 360, 30):
        u = np.array([np.cos(np.radians(w)), np.sin(np.radians(w))]); r, s = a * u[0] + b * u[1], -a * u[1] + b * u[0]; near = np.abs(s) < 0.06
        def top(t): k = near & (np.abs(r - t) < 0.035); return np.percentile(y[k], 95) if k.sum() > 2 else 0.0
        T = {k: top(k * 0.035) for k in range(-6, 48)}; best = None
        for k in range(0, 33):
            sink = np.mean([max(0, T[k + j] - BOOT) for j in (-4, -2, 0, 2, 4)]); shin = max(T[k + j] for j in (4, 5, 6)) - 0.45; cost = max(0, sink - 0.08) + max(0, shin)
            if best is None or cost < best[0] - 0.02: best = (cost, k * 0.035, sink)
            if cost <= 0: break
        out.append(best)
    for k, x in enumerate(list(out)):      # a hollow in one direction (between the legs) isn't a place to step into
        m = float(np.median([out[(k + j) % 12][1] for j in range(-2, 3)])); out[k] = (x[0], m, x[2]) if x[1] < 0.4 * m else x
    return out
if __name__ == '__main__':
    for name, e, m in (('Antenora', '0001', '0001'), ('Riot', '0200', '0200'), ('Chaos', '0201', '0200'), ('Fury', '0202', '0202'), ('Baphomet', '0300', '0300'), ('Nobody', '0500', '0500')):
        for i, side in ((501, 'front'), (601, 'back')):
            b = lying(e, m, i)
            if b is None: continue
            o = distances(b); print(f'em{e} {name:9}{side:6}', '{', ', '.join('%.2f' % x[1] for x in o), '}  still in:', ' '.join('%d:%.2f' % (k * 30, x[0]) for k, x in enumerate(o) if x[0] > 0.02))
