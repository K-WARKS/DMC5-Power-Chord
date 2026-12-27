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

# --- Kalina Ann, Multiple: on the shoulder while he lands (320/7000), held there on the ride, six missiles in the spin (7200, its own speed)
UP, UPS, UPON = (3, 45), 27, 8                            # the frames of 7000 that bring it up, and in how many frames of the landing; the first missile of the spin and the next ones by 8 (7200: 1, 9, ... 41)
FIRES = 4                                                # the spin's frame in which 7200 begins
def yaw(a): a = np.radians(a); c, s = np.cos(a), np.sin(a); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])      # to his left
def ang(R): return np.degrees(np.arctan2(R[0, 2], R[2, 2]))

def rot(R): q = quat(R); q = q if q[3] >= 0 else -q; a = 2 * np.arccos(min(1, q[3])); s = np.linalg.norm(q[:3]); return q[:3] / s * a if s > 1e-9 else np.zeros(3)      # a turn as axis times angle
def turned(v): a = np.linalg.norm(v); return rm(np.r_[v / a * np.sin(a / 2), np.cos(a / 2)]) if a > 1e-9 else np.eye(3)
def more(q, w): return turned(rot(rm(q)) * w)
def even(x, w):
    from scipy.ndimage import gaussian_filter1d; return gaussian_filter1d(np.asarray(x, float), w, mode='nearest')
def carry(S, T, hips=.45, short=12., bend=.5, both=False, push=None):
    """a gun on the shoulder over the ride's legs. In the ride he stands sideways, his hips up to 86 degrees to the left, while the chest under the gun looks 27 to the right: the hips turn less far (hips: that part of it; the boots stay where they are),
    the chest stops short of the gun's pose by so many degrees at most (short); the right arm holds the gun as the game has it, the left hand goes to its place on the gun; both: a gun on each shoulder, the left arm as the right one.
    Standing he takes half of the ride's own lean and holds the gun nearly level. push = (chest, gun, frames): as far as the ride's chest dips for the push (K: without that the push has no power), his does, up to that much of its lean, and the gun goes along with so much of that, as many frames behind him: it is heavy"""
    WS, WT = world(BONES, S), world(BONES, T); n = len(S['root'][0]); P = {k: (v[0].copy(), v[1].copy()) for k, v in S.items()}; ar = arms(); left = [x for x in ar if x[0] == 'L']
    lean = lambda W, k: W['Neck'][0][k] - W['Hip'][0][k]; miss = []; turn = [ang(rm(WS['Hip'][1][k]) @ br('Hip').T) for k in range(n)]
    up = [(rm(WS['Chest'][1][k]) @ br('Chest').T)[:, 1] for k in range(n)]; down = np.degrees([np.arctan2(u[2], u[1]) for u in up]); w = np.clip((down - 27) / 20, 0, 1) if push else np.zeros(n); w = even(w * w * (3 - 2 * w), 3.) if push else w      # 27 degrees: how he stands on the ride
    chest, gun, late = push or (bend, .3, 0); full = [quat(arc(lean(WT, k), yaw(-turn[k] * (1 - hips)) @ lean(WS, k))) for k in range(n)]
    dips = [quat(more(full[k], bend + (chest - bend) * w[k])) for k in range(n)]; goal = [more(full[k], (bend + (chest - bend) * w[k]) * (.3 + (gun - .3) * w[k])) for k in range(n)]
    heavy = [rot(g) for g in goal]
    if late:                                             # a mass on a spring that is damped just enough
        x, v, s = heavy[0].copy(), np.zeros(3), 2 / late
        for k in range(n):
            for _ in range(4): v += ((rot(goal[k]) - x) * s * s - 2 * s * v) / 4; x = x + v / 4
            heavy[k] = x.copy()
    for k in range(n):
        h = turn[k]; H = yaw(-h * (1 - hips)); B = rm(dips[k]); want = {'Hip': H @ rm(WS['Hip'][1][k])}
        tw = ang(rm(WT['Chest'][1][k]) @ br('Chest').T) - h * hips; C = yaw(np.clip(-(tw + 50), 0, short)) if tw < -50 else np.eye(3)      # a twist of 50 degrees between hips and chest is free
        for x in UPPER[:1] + ['L_Shoulder', 'R_Shoulder']: want[x] = C @ B @ rm(WT[x][1][k])
        for x, a in zip(UPPER[1:], (.9, .8, .7)): want[x] = part(B, np.eye(3), (1 - a) * w[k]) @ rm(WT[x][1][k])      # he looks ahead, not at his boots
        for x in ar:
            if x[2:] != 'Shoulder' and x in WT: want[x] = turned(heavy[k]) @ rm(WT[x][1][k])
        a0, a1 = want['Hip'] @ rm(WS['Hip'][1][k]).T, want['Chest'] @ rm(WS['Chest'][1][k]).T; rel = a0.T @ a1
        for x, a in (('Waist', .33), ('Stomach', .67)): want[x] = a0 @ part(np.eye(3), rel, a) @ rm(WS[x][1][k])
        if both:
            for x in ('L_WeaponHand', 'R_WeaponHand'): P[x][0][k] = T[x][0][k]      # they leave his hands for a moment
        def run():
            G, Y = {}, {}
            for j, nm in enumerate(NAMES):
                q = NAMES[PAR[j]] if PAR[j] >= 0 else None; pr = G[q] if q else np.eye(3); G[nm] = want[nm] if nm in want else pr @ rm(P[nm][1][k]); Y[nm] = (Y[q] if q else 0) + pr @ P[nm][0][k]
            return G, Y
        G, Y = run()
        for s in ('L_', 'R_'):                           # the boots where they were
            a, b = ik(Y[s + 'Thigh'], Y[s + 'Shin'], Y[s + 'Foot'], WS[s + 'Foot'][0][k]); want[s + 'Thigh'], want[s + 'Shin'] = a @ G[s + 'Thigh'], b @ G[s + 'Shin']; want[s + 'Foot'], want[s + 'Toe'] = rm(WS[s + 'Foot'][1][k]), rm(WS[s + 'Toe'][1][k])
        G, Y = run()
        if not both:
            R = rm(WT['R_WeaponHand'][1][k]); at = R.T @ (WT['L_Hand'][0][k] - WT['R_WeaponHand'][0][k]); goal = Y['R_WeaponHand'] + G['R_WeaponHand'] @ at; X = G['R_WeaponHand'] @ R.T
            a, b = ik(Y['L_UpperArm'], Y['L_Forearm'], Y['L_Hand'], goal); want['L_UpperArm'], want['L_Forearm'] = a @ G['L_UpperArm'], b @ G['L_Forearm']
            for x in left:
                if x[2:] not in ('Shoulder', 'UpperArm', 'Forearm') and x in WT: want[x] = X @ rm(WT[x][1][k]) if any(y in x for y in FINGERS) else (a @ G[x] if 'UpperArm' in x or 'Triceps' in x else b @ G[x])
            G, Y = run(); miss.append(np.linalg.norm(Y['L_Hand'] - goal))
        for j, nm in enumerate(NAMES):
            if nm in want: P[nm][1][k] = quat((G[NAMES[PAR[j]]] if PAR[j] >= 0 else np.eye(3)).T @ G[nm])
    return P, max(miss + [0])
FINGERS = ('Hand', 'Palm', 'F1', 'F2', 'F3', 'Thumb')
def frames(file, i, F):
    A = local(motlist(GUNS_OF[file])[2][i], np.asarray(F, float)); rest = local(ids[0], np.zeros(1)); return {x: tuple(np.array(v) for v in A.get(x, tuple(np.repeat(v, len(F), 0) for v in rest[x]))) for x in NAMES}
GUNS_OF = {'kalina': KIT + '/sh/outdu/natives/x64/animation/player/pl0100/motlist/pl0100_kalina.motlist.85', 'double': GUNS % 'kalina_double'}
def shoulders(n): return frames('kalina', 7000, UP[0] + (UP[1] - UP[0]) * np.clip(np.arange(n) / UPS, 0, 1))      # the landing
def holds(n): return frames('kalina', 7200, np.full(n, 61.))
def multiple(n): return frames('kalina', 7200, np.clip(np.arange(n) - FIRES, 0, 61))
# Double Kalina Ann, Multiple Twins (321/4000): both swung up from below, over his head, down onto his shoulders; there he stands still for a while, that is left out. Nine missiles, Capcom's at 88 to 136, every 6: in the spin from 4 on
WAY, TWINS = ((0, 12, 16, 27), (26, 44, 57, 75)), 84
def twins_up(n): return frames('double', 4000, np.interp(np.arange(n), *WAY))
def twins_hold(n): return frames('double', 4000, np.full(n, 84.))
def twins(n): return frames('double', 4000, np.minimum(np.arange(n) + TWINS, 137))

if __name__ == '__main__':
    from ride_fit import SHAPES, fitted, body, KIND, path; from PIL import ImageDraw
    F = legs3(0); shape = SHAPES[int(sys.argv[2])] if len(sys.argv) > 2 else None
    P = fitted(F, shape)[0] if shape else retarget(F, lambda k, s, g: g + [0, -.08 * np.clip((F[k][22][1][1] - 5) / 20, 0, 1) if s == 'L_' else 0, 0])[0]
    P = {n: tuple(np.array(x) for x in v) for n, v in P.items()}; P = fireworks(P); np.save('/tmp/fire_pose.npy', P, allow_pickle=True)

# --- Dr Faust, Mad Hatter (330/6000): a leap with a kick, the right hand takes the hat off (6) and throws it (35) while he is in the air. The ride's spin turns the demon under him as fast as he turns there, so against the demon he hardly turns:
# he goes up from the left boot, the one behind, and comes down on the right one, the one ahead. Capcom's 45 frames of the hat's way, then the end of their catch (5020, 54 to 76; the play with the hat in his hand before that is left out): the hand sets it on his head and holds it there
TAKES, THROWS, OFF = 2, 35, -61.                         # the spin begins in this frame of 6000; the hat leaves the hand; how the motion stands to the demon
BACK = 78                                                # the spin's frame in which the hat is on his head again: 5020's frame 68
def between(x, a, b): x = np.clip((x - a) / (b - a), 0, 1); return x * x * (3 - 2 * x)
def hatter(S, leap=True):
    """S: the ride's spin with this shape's boots. leap: he leaves the demon as in 6000; else only chest, arms and head do it and the boots stay"""
    n = len(S['root'][0]); s = np.arange(n); a = np.minimum(s + TAKES, 66.); T, R = frames('hat', 6000, a), frames('hat', 5020, np.clip(s - BACK + 68., 52, 76)); WS, WT, WR = (world(BONES, X) for X in (S, T, R)); P = {k: (v[0].copy(), v[1].copy()) for k, v in S.items()}; ar = arms(); legs = ('Thigh', 'Shin', 'Foot', 'Toe')
    body = between(a, 2, 7) * (1 - between(a, 43, 57))   # how much of 6000 the hips and the chest take
    hold = {'L_': 1 - between(a, 24, 28) + between(a, 46, 56), 'R_': 1 - between(a, 13, 22) + between(a, 37, 41)} if leap else {'L_': np.ones(n), 'R_': np.ones(n)}      # how firmly a boot stands
    arm = 1 - between(s, 54, 64); lift = between(s, 62, 72); h0 = WS['Hip'][0]
    # where the hips are: over the boot behind when he goes up, over the one ahead when he comes down
    foot = lambda W, x: W[x + 'Foot'][0]
    turn = [yaw(360 / 28. * k + OFF) for k in s]; rel = lambda x, k: turn[k] @ (foot(WT, x)[k] - WT['Hip'][0][k])
    up, down = [int(np.argmin(abs(a - f))) for f in (25, 41)]; A0 = foot(WS, 'L_')[up] - rel('L_', up); A1 = foot(WS, 'R_')[down] - rel('R_', down)
    way = np.zeros((n, 3))
    for k in range(n):
        u = np.clip((k - up) / (down - up), 0, 1); base = A0 * (1 - u) + A1 * u; y = WT['Hip'][0][k][1] + (A0[1] - WT['Hip'][0][up][1]) * (1 - u) + (A1[1] - WT['Hip'][0][down][1]) * u; way[k] = [base[0], y, base[2]]
    near = between(a, 12, 25) * (1 - between(a, 41, 55)); fit = []
    for k in range(n):
        Q = turn[k]; w = body[k]; want = {}
        if leap: want['Hip'] = part(rm(WS['Hip'][1][k]), Q @ rm(WT['Hip'][1][k]), w)
        else: want['Hip'] = rm(WS['Hip'][1][k])
        lean = 1. if leap else .6
        B = np.eye(3) if leap else part(np.eye(3), arc(Q @ (WT['Neck'][0][k] - WT['Hip'][0][k]), WS['Neck'][0][k] - WS['Hip'][0][k]), 1 - lean)
        for x in UPPER: want[x] = part(rm(WS[x][1][k]), B @ Q @ rm(WT[x][1][k]), w)
        rc = (want['Hip'] @ rm(WS['Hip'][1][k]).T).T @ want['Chest'] @ rm(WS['Chest'][1][k]).T
        for x, f in (('Waist', .33), ('Stomach', .67)): want[x] = part(want['Hip'] @ rm(WS['Hip'][1][k]).T @ part(np.eye(3), rc, f) @ rm(WS[x][1][k]), B @ Q @ rm(WT[x][1][k]), w if leap else 0)
        C = want['Chest']; CT, CS, CR = (rm(W['Chest'][1][k]).T for W in (WT, WS, WR))
        for x in ar:                                     # the arms go with the chest
            if x in WT and x in WS: want[x] = part(C @ CS @ rm(WS[x][1][k]), C @ CT @ rm(WT[x][1][k]), min(1, arm[k]) * between(a[k], 1, 5) if k < 6 else arm[k]); want[x] = part(want[x], C @ CR @ rm(WR[x][1][k]), lift[k]) if x[:2] == 'R_' else want[x]
        pos = h0[k] * (1 - near[k]) + way[k] * near[k] if leap else h0[k]
        if leap:
            for x in ('L_', 'R_'):
                for y in legs[:2]: want[x + y] = part(want['Hip'] @ rm(WS['Hip'][1][k]).T @ rm(WS[x + y][1][k]), Q @ rm(WT[x + y][1][k]), 1 - min(1, hold[x][k]))
        def run():
            G, Y = {}, {}
            for j, nm in enumerate(NAMES):
                q = NAMES[PAR[j]] if PAR[j] >= 0 else None; pr = G[q] if q else np.eye(3); G[nm] = want[nm] if nm in want else pr @ rm(P[nm][1][k]); Y[nm] = pos if nm == 'Hip' else (Y[q] if q else 0) + pr @ P[nm][0][k]
            return G, Y
        G, Y = run()
        for x in ('L_', 'R_'):
            w = min(1, hold[x][k]); goal = foot(WS, x)[k] * w + Y[x + 'Foot'] * (1 - w); u, v = ik(Y[x + 'Thigh'], Y[x + 'Shin'], Y[x + 'Foot'], goal); want[x + 'Thigh'], want[x + 'Shin'] = u @ G[x + 'Thigh'], v @ G[x + 'Shin']
            for y in legs[2:]: want[x + y] = part(Q @ rm(WT[x + y][1][k]), rm(WS[x + y][1][k]), w)
        G, Y = run(); fit.append(max(np.linalg.norm(Y[x + 'Foot'] - foot(WS, x)[k]) * (hold[x][k] >= 1) for x in ('L_', 'R_')))
        if lift[k] > 0:                                  # the hand on the hat: where 5020 has it, seen from the head
            z = rm(WR['Head'][1][k]).T; at = Y['Head'] + G['Head'] @ z @ (WR['R_Hand'][0][k] - WR['Head'][0][k]); goal = Y['R_Hand'] * (1 - lift[k]) + at * lift[k]; u, v = ik(Y['R_UpperArm'], Y['R_Forearm'], Y['R_Hand'], goal); hd = part(G['R_Hand'], G['Head'] @ z @ rm(WR['R_Hand'][1][k]), lift[k]) @ G['R_Hand'].T
            for x in ar:
                if x[:2] == 'R_' and x != 'R_Shoulder': want[x] = (u if 'UpperArm' in x or 'Triceps' in x else hd if any(y in x for y in FINGERS) else v) @ G[x]
            G, Y = run()
        for j, nm in enumerate(NAMES):
            q = G[NAMES[PAR[j]]] if PAR[j] >= 0 else np.eye(3)
            if nm in want: P[nm][1][k] = quat(q.T @ G[nm])
            if nm == 'Hip': P[nm][0][k] = q.T @ (pos - (Y[NAMES[PAR[j]]] if PAR[j] >= 0 else 0))
    return P, max(fit)
GUNS_OF['hat'] = GUNS % 'hat'
