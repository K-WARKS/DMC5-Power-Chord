"""Free Ride's spin with the other guns: their upper body on the spin's legs. Used by build_moves.py; as pictures: python3 tools/gun_pose.py <out.png> [shape]   (needs what tools/dante.py needs, and the kit's outgn, outgs)
Coyote-A, Fireworks (310/5000), nothing of it cut: Capcom's three blasts at 9, 21, 35 and two more on its own beat where the twirl brings the barrel level, 47 over the shoulder and 61 ahead."""
import sys
from dante import *
GUNS = KIT + '/sh/outgn/natives/x64/animation/player/pl0100/motlist/pl0100_%s.motlist.85'
SPINS, PUSH, WHOLE = 60, (0, 11, 91), 84                  # frames he shoots in; then the ride's push from its beginning; the spin's end (src/free_ride.lua: SHOOTS, WHOLE)
START, AWAY, HIDDEN = 3, 75, 79                          # the spin begins in this frame of Fireworks (so the five blasts lie to either side of his way); from this one on the gun goes under the coat, where he drew it from; the spin's frame from which it isn't seen
SHOWN, HANDS = 3, ((18, 1), (32, 0))                     # the spin's frame from which the gun is seen; which hand from which frame of Fireworks on (1 = left), Capcom's
SHOTS = (9, 21, 35, 47, 61)
UPPER = ['Chest', 'Neck', 'Neck_Middle', 'Head']
def arc(u, v): u, v = unit(u), unit(v); return rm(unit(np.r_[np.cross(u, v), 1 + u @ v]))
def part(A, B, w): return rm(slerp(quat(A), quat(B), np.array(float(w))))
def arms(): return [n for n in NAMES if n[:2] in ('L_', 'R_') and not any(x in n for x in ('Thigh', 'Shin', 'Foot', 'Toe', 'Knee', 'Hip', 'Coat', 'Butt'))]

def over(S, T, w=None, bend=.5):
    """S: his poses in the spin, T: the gun's motion, both n frames of local poses. The hips and legs are S's; chest, arms and head stand in the room as in T, leaning half as far as he does there (bend); w: by frame, how much of T"""
    WS, WT = world(BONES, S), world(BONES, T); n = len(S['root'][0]); P = {k: (v[0].copy(), v[1].copy()) for k, v in S.items()}; w = np.ones(n) if w is None else w; ar = arms()
    lean = lambda W, k: W['Neck'][0][k] - W['Hip'][0][k]
    for k in range(n):
        B = part(np.eye(3), arc(lean(WT, k), lean(WS, k)), bend); want = {}
        for x in UPPER + ar:
            if x in WT and x in WS: want[x] = part(rm(WS[x][1][k]), B @ rm(WT[x][1][k]), w[k])
        dc = want['Chest'] @ rm(WS['Chest'][1][k]).T      # what the chest turns against the spin's: the joints between it and the hips take their share
        for x, a in (('Waist', .33), ('Stomach', .67)): want[x] = part(np.eye(3), dc, a) @ rm(WS[x][1][k])
        G = {}
        for j, nm in enumerate(NAMES):
            pr = G[NAMES[PAR[j]]] if PAR[j] >= 0 else np.eye(3)
            G[nm] = want[nm] if nm in want else pr @ rm(P[nm][1][k])
            if nm in want: P[nm][1][k] = quat(pr.T @ G[nm])
    return P

def legs3(hold):
    """DMC3's frames of the whole spin: 8-55 (a loop of 28, his toes at floor height there, 26 cm up in the ride), then the push (0-11) blended in over 5"""
    m = d3.motion(d3.pack(D3, 8)[55]); F = [[(r, p + [0, 26., 0]) for r, p in d3.world(par3, off3, m, k % 28)] for k in range(SPINS)]; g, i, a = PUSH; p3 = d3.motion(d3.pack(D3, g)[i]); o = F[-1]
    for k in range(WHOLE - SPINS + hold):
        f = d3.world(par3, off3, p3, a + k); w = min(1., (k + 1) / 6); F.append([(rm(slerp(quat(x[0]), quat(y[0]), np.array(w))), x[1] * (1 - w) + y[1] * w) for x, y in zip(o, f)])
    return F

def coyote(n):
    """Fireworks as n frames of the spin: from START on at its own speed; from AWAY on back into its first pose, the gun under the coat"""
    m = motlist(GUNS % 'coyote')[2][5000]; F = np.minimum(np.arange(n) + START, AWAY + 8.); A = local(m, F); Z = local(m, np.zeros(1)); rest = local(ids[0], np.zeros(1)); T = {}
    for x in NAMES:
        t, q = A.get(x, tuple(np.repeat(v, n, 0) for v in rest[x])); t, q = np.array(t), np.array(q); zt, zq = Z.get(x, rest[x])
        for k in range(n): a = np.clip((k + START - AWAY) / 5., 0, 1); a = a * a * (3 - 2 * a); q[k] = slerp(q[k], zq[0], np.array(a)); t[k] = t[k] * (1 - a) + zt[0] * a
        T[x] = t, q
    w = np.clip(1 - (np.arange(n) - (HIDDEN + 1)) / 8., 0, 1); w = w * w * (3 - 2 * w); return T, w      # once it is hidden the arms go back to the ride's

def fireworks(P):
    n = len(P['root'][0]); T, w = coyote(n); return over(P, T, w)

if __name__ == '__main__':
    from ride_fit import SHAPES, fitted, body, KIND, path; from PIL import ImageDraw
    F = legs3(0); shape = SHAPES[int(sys.argv[2])] if len(sys.argv) > 2 else None
    P = fitted(F, shape)[0] if shape else retarget(F, lambda k, s, g: g + [0, -.08 * np.clip((F[k][22][1][1] - 5) / 20, 0, 1) if s == 'L_' else 0, 0])[0]
    P = {n: tuple(np.array(x) for x in v) for n, v in P.items()}; P = fireworks(P); np.save('/tmp/fire_pose.npy', P, allow_pickle=True)
