"""Twosome Time to the left with the left gun (pl0100_ebo_ivo, motion 5070): Capcom's right arm holds the gun ahead upside down, in all sister poses it is upright. It gets the arm of 5050 (the left gun to the right), as that one stands in the world.
The motions are one still pose each, the recoil is a layer of its own: so the numbers are changed in place, nothing in the file moves.   usage: python3 tools/build_front_arm.py <private folder with natives/>   (needs what tools/dante.py needs)"""
import os, struct, sys
import numpy as np
from dante import R, BONES, PAR, NAMES, rm, quat, ids as had, local, world, motlist
FILE, TO, FROM, FIRST = 'animation/player/pl0100/motlist/pl0100_ebo_ivo.motlist.85', 5070, 5050, 'R_UpperArm'
def under(n):
    k = NAMES.index(n); return [n] + [x for j, p in enumerate(PAR) if p == k for x in under(NAMES[j])]
SIZE = {0x112: {0x21000: 2, 0x22000: 2, 0x23000: 2, 0x31000: 4, 0x32000: 4, 0x33000: 4, 0x24000: 2, 0x34000: 4, 0x30000: 4, 0x40000: 4, 0x70000: 8, 0x80000: 8, 0xB0000: 12, 0: 16}, 0xF2: {0: 12}}
def place(m, t): fd = struct.unpack_from('<Q', m.d, t.off + 24)[0]; return m.o + fd, SIZE[t.type][t.comp]      # where the only key lies, and its length
if __name__ == '__main__':
    d = bytearray(had[TO].d); to, src = had[TO], had[FROM]; hashes = {b['name']: b['hash'] for b in BONES}; arm = under(FIRST); one = np.array([0.0]); owners = {}
    for m in {id(x): x for x in had.values() if x}.values():
        for h, e in m.tr.items():
            for k, t in e.items(): owners.setdefault(m.o + struct.unpack_from('<Q', m.d, t.off + 24)[0], []).append((m.id, h, k))
    P, Q = local(to, one), local(src, one); turn = quat(rm(world(BONES, P)['R_Shoulder'][1][0]).T @ rm(world(BONES, Q)[FIRST][1][0])); turn = turn if turn[3] >= 0 else -turn
    for n in arm:
        a, b = to.tr.get(hashes[n], {}), src.tr.get(hashes[n], {}); assert a.keys() == b.keys(), n
        for k in a:
            t, s = a[k], b[k]; assert t.n == s.n == 1 and t.flags == s.flags, (n, k, hex(t.flags), hex(s.flags)); at, size = place(to, t); assert len(owners[at]) == 1, (n, owners[at])
            if n == FIRST: assert k == 'r' and t.comp == 0xB0000; d[at:at + 12] = struct.pack('<3f', *turn[:3]); continue
            of, _ = place(src, s); d[at:at + size] = had[FROM].d[of:of + size]
            if t.comp in (0x21000, 0x22000, 0x23000, 0x24000, 0x30000, 0x40000, 0x70000, 0x80000): ua, ub = (struct.unpack_from('<Q', x.d, y.off + 32)[0] for x, y in ((to, t), (src, s))); d[to.o + ua:to.o + ua + 32] = src.d[src.o + ub:src.o + ub + 32]
    f = os.path.join(sys.argv[1], 'natives/x64', FILE); os.makedirs(os.path.dirname(f), exist_ok=True); open(f, 'wb').write(d); now = motlist(f)[2]; assert len(d) == len(had[TO].d) and now.keys() == had.keys()
    # as wanted, and nothing else is touched
    for i, m in had.items():
        if not m: continue
        for h, e in m.tr.items():
            for k, t in e.items():
                if i != TO or h not in [hashes[n] for n in arm]: assert np.array_equal(t.v, now[i].tr[h][k].v, equal_nan=True), (i, h, k)
    A, B, C = (world(BONES, local(x, one)) for x in (now[TO], src, to))
    for n in arm: assert np.abs(rm(A[n][1][0]) - rm(B[n][1][0])).max() < 1e-3, n
    up = lambda W: rm(W['R_WeaponHand'][1][0])[1, 1]; print('the gun ahead upright: %.2f, was %.2f; bytes changed: %d of %d' % (up(A), up(C), sum(x != y for x, y in zip(d, had[TO].d)), len(d)))
