"""DMC3's moves for Dante as a motion list and motion bank of our own (private build only; the result is game data and stays out of the repo).
usage: python3 tools/build_moves.py <out folder>       needs what tools/dante.py needs, and scipy
Bank 390, motions: 1 foot on (8-33), 2 one shot (8-34), 3 the kick (8-39), 10 to 17 Twosome Stomp: the shot with the right gun at another demon, from ahead on every 45 degrees to the left (twosome_pose.py), 20 and 21 Free Ride: he lands on the body (0-10), pushes off and rides (0-11), 25 the spin of the ride (8-55), 22 and 23 the same as 20, 21 without Ebony & Ivory in his hands, 26 the spin with Coyote-A, 27 to 29 landing, ride and spin with Kalina Ann on his shoulder (gun_pose.py), 227 to 229 the same with both, 24 the leap off (0-9), 30 to 35 and 40 to 45 the same as 20 to 25 (without 24) for other bodies (ride_fit.py), the boot higher by what a lying Hell Caina is thicker than DMC3's demons (as in the film; K, 2026-12-23).
The base is the game's own motion of Honeycomb Fire (300/5210): its joints and its sequence tracks, with our times in them. Key places are lent within the motion, the tables keep their size."""
import os, sys, struct
from dante import *
sys.path.insert(0, BL + '/build'); import build_motions as bm
BASIC = motlist(R + 'animation/player/pl0100/motlist/pl0100_basic.motlist.85')[2]
from ride_fit import SHAPES, fitted
from twosome_pose import twosome, FIRE, SHOTS
import gun_pose as gp
BANK, BASE, KICK_SET = 390, 5210, 470                    # 470: the right leg's round kick out of Balrog's combo B (pl0100_dante.rcol): shapes on the right shin and foot, and before him from the floor up
FOOT, SHOT, KICK = (8, 33, 0, 20), (8, 34, 21, 36), (8, 39, 45, 105)
HOLD = 14                                                # frames the last pose goes on in 1 and 2: the script goes over before that, the state would end with the motion
ON, OFF = (8, 16), (0, 8)                                # frames in which the boot goes up to the thicker body and back
RIDE = {20: (0, 10, 0, 30), 21: (0, 11, 91, 232)}; LEFT = -.08; LIFT55, SPINS = 26.0, 60      # Free Ride on Hell Caina (tools/ride_film.py): his right boot is right as DMC3 has it, the left one stands so much too high, except where it is on the floor for the push
HIT = (17, 21)                                           # the boot goes through the body at 62 of 8-39
LEAD = 4                                                 # frames before the shot of 10 to 17 in which the arm gets to a new direction; without a new one the script begins after them
RUMBLE = {2: ((3, 10), (5, -1)), 3: ((17, 5), (21, -1))} # a shot of Twosome Time's, a heavy kick of Balrog's
# DMC3's times in 8-39: guard, style, dash from 80, melee, jump, gun from 81, walking from 100; a press is remembered for 10 frames before, as in the game's own moves
FREE = dict(Style=35, Jump=36, Attack=36, Command=36, Gun=36, All=55)

def lift():
    """how much higher the boot has to stand on a Hell Caina, and where its sole is (x, z)"""
    P, _ = retarget(frames3([SHOT], 0)[5:6]); W = world(BONES, P); own = BODY['bi'][np.arange(len(BODY['bi'])), BODY['bw'].argmax(1)]
    boot = np.array([x in ('R_Foot', 'R_Toe', 'R_Foot_twist') for x in BODY['names']])[own]; sole = skin(BODY, W, 0)[boot]; ctr = sole[sole[:, 1] < sole[:, 1].min() + .03].mean(0)
    EM = mesh(R + 'character/enemy/em0000/em0000.mesh.1808282334'); eids = motlist(R + 'animation/enemy/em0000/motlist/em0000_damage.motlist.85')[2]; tops = []
    for i in (601, 501):                                 # face up, face down
        W = world(eids[601].bones, local(eids[i], np.zeros(1))); v = skin(EM, W, 0); c = (W['Chest'][0][0] + W['Stomach'][0][0]) / 2; tops.append(np.percentile(v[np.hypot(v[:, 0] - c[0], v[:, 2] - c[2]) < .07, 1], 85))
    return tops[0] - .015 - ctr[1], ctr, tops

def pose(part, up, hold):
    F = frames3([part], 0); F += [F[-1]] * hold
    def feet(k, s, g):
        if s != 'R_' or not up: return g
        w = np.clip((k - ON[0]) / (ON[1] - ON[0]), 0, 1) if part is FOOT else 1.0 if part is SHOT else np.clip((OFF[1] - k) / (OFF[1] - OFF[0]), 0, 1); return g + [0, up * w, 0]
    P, err = retarget(F, feet); return P

def edit(buf, m, hit, frames):
    C, = clips(m); end = float(frames); co, = U(buf, U(buf, m.clip, 'Q')[0] + 8, 'Q'); H = U(buf, co + 40, '3Q'); struct.pack_into('<f', buf, co + 8, end); kind = hit['id']
    place = {}                                           # the free key places by type
    want = {}
    def ask(track, name, ks): want[track, name] = ks
    hat = kind > 200 and kind % 10 == 6
    if kind >= 30: kind = 23 if hat else 20 + kind % 10      # the same ride on another body
    if hat: ask('app.PlayerDanteTrack', 'ConstLongWeapon', gp.HAT)
    if kind < 22 or kind in (25, 27, 28, 29): ask('app.PlayerDanteTrack', 'ConstLongWeapon', [(0, 0), (end, 0)])
    if kind == 26: ask('app.PlayerDanteTrack', 'ConstLongWeapon', [(gp.SHOWN, 0)] + [(f - gp.START, v) for f, v in gp.HANDS] + [(gp.HIDDEN, -1)])      # the rumble of the blasts is the script's: the base has no more keys to lend
    for r, v in zip('1234', (5, 6, 11, 12)): ask('app.SequenceTracks.ColliderReqTracks', 'reqId' + r, [(0, v), (end, v)]); ask('app.player.dante.Em6100ColliderReqTrack', 'reqId' + r, [(0, v), (end, v)])
    if kind in RUMBLE: ask('app.PlayerDanteTrack', 'PadShake', list(RUMBLE[kind]))
    if 10 <= kind < 20: ask('app.PlayerDanteTrack', 'PadShake', [(LEAD + t + d, v) for t in (FIRE, SHOTS[-1]) for d, v in ((0, 10), (2, -1))])
    if kind == 3:
        ask('app.SequenceTracks.ColliderReqTracks', 'reqId5', [(HIT[0], KICK_SET), (HIT[1], -1)])
        for what, f in FREE.items():
            if what != 'All': ask('app.PlayerDanteTrack', what + 'Reserve' + '00' * (what == 'Attack'), [(f - 10, 1), (f, 0)])
            ask('app.PlayerDanteTrack', what + 'Start' + '00' * (what == 'Attack'), [(f, 1), (end, 1)])
    elif kind < 20:                                      # dash, guard, jump get him out at any time
        for what in ('Style', 'Jump'): ask('app.PlayerDanteTrack', what + 'Start', [(0, 1), (end, 1)])
    P = C['P']
    for p in P:
        if p['cm'] and p['ty'] not in (19, 22): place.setdefault(p['ty'], []).extend(range(p['cs'], p['cs'] + p['cm']))
    for ti, t in enumerate(C['T']):
        last = -1.0
        for i in range(t['pi'], t['pi'] + t['pc']):
            p = P[i]; q = H[1] + 112 * i; ks = want.pop((t['name'], p['name']), [])
            if p['ty'] in (19, 22):                      # a property with parts of its own (ActionData): its parts stay, empty
                struct.pack_into('<ff', buf, q + 4, -1, -1); todo = list(range(p['cs'], p['cs'] + p['cm']))
                for j in todo: z = H[1] + 112 * j; struct.pack_into('<ff', buf, z + 4, -1, -1); struct.pack_into('<H', buf, z + 80, 0)
                continue
            if not ks: struct.pack_into('<ff', buf, q + 4, -1, -1); struct.pack_into('<H', buf, q + 80, 0); continue
            free = place[p['ty']]; at = next(a for a in free if all(a + k in free for k in range(len(ks))))      # keys that lie side by side
            for k, (f, v) in enumerate(ks): free.remove(at + k); o = H[2] + 40 * (at + k); struct.pack_into('<f', buf, o, f); struct.pack_into('<q', buf, o + 16, v)
            struct.pack_into('<ff', buf, q + 4, ks[0][0], ks[-1][0]); struct.pack_into('<QH', buf, q + 72, at, len(ks)); last = end
        if ti: struct.pack_into('<ff', buf, H[0] + 96 * ti + 8, -1.0, last)
        else: struct.pack_into('<f', buf, H[0] + 12, end)
    assert not want, want

def flip():
    """DMC3's leap off the ride (0-9, a backflip) on the way of DMC5's own jump backwards (0/1200): height, distance, tracks and sounds are the game's. Both leave the ground at frame 6 and are upright again by 44; DMC5's comes down a little later, there DMC3's goes on slower and stops before its landing"""
    m = BASIC[1200]; n = int(m.frames) + 1; t3 = [t if t <= 40 else 40 + (t - 40) * 8 / (n - 1 - 40) for t in range(n)]; mo = d3.motion(d3.pack(D3, 0)[9])
    def at(t):
        a = int(t); w = t - a; p, q = d3.world(par3, off3, mo, a), d3.world(par3, off3, mo, a + 1); o = p[0][1] * (1 - w) + q[0][1] * w
        return [(rm(slerp(quat(x[0]), quat(y[0]), np.array(w))), x[1] * (1 - w) + y[1] * w - o) for x, y in zip(p, q)]
    P, _ = retarget([at(t) for t in t3]); own = local(m, np.arange(0., n)); P = {k: tuple(np.array(x) for x in v) for k, v in P.items()}; P['root'] = own['root']; return P

def turning(): m = d3.motion(d3.pack(D3, 8)[55]); return [[(r, p + [0, LIFT55, 0]) for r, p in d3.world(par3, off3, m, k % 28)] for k in range(SPINS + HOLD)]

def spin():
    """the spin of the ride (8-55, 28 frames, a loop) for as long as he shoots in it. His toes are at floor height there and 26 cm up in the ride: raised by that. The turning is the script's"""
    P, _ = retarget(turning(), lambda k, s, g: g + [0, LEFT if s == 'L_' else 0, 0]); return P

def build(out):
    up, ctr, tops = lift(); print('boot up by %.3f m; sole at x %.3f z %.3f; body face up %.3f, face down %.3f' % (up, ctr[0], ctr[2], *tops))
    bm.edit_clips = edit; hits, motions = [], []
    for i, part, hold in ((1, FOOT, HOLD), (2, SHOT, HOLD), (3, KICK, 0)):
        hit = dict(id=i, base=BASE, name='PC_Stomp_%d' % i); P = pose(part, up, hold); hits.append(hit); motions.append(bm.motion(hit, ids, P))
    for k, (P, off) in enumerate(twosome({n: tuple(x[1:] for x in v) for n, v in pose(SHOT, up, HOLD + 1).items()})):
        P = {n: tuple(np.concatenate([np.repeat(x[:1], LEAD, 0), x]) for x in v) for n, v in P.items()}; hit = dict(id=10 + k, base=BASE, name='PC_Stomp_Twosome_%d' % k); hits.append(hit); motions.append(bm.motion(hit, ids, P))
    more, plain = {}, []
    for i, part in RIDE.items():
        F = frames3([part], 0); F += [F[-1]] * HOLD
        P, _ = retarget(F, lambda k, s, g: g + [0, LEFT * np.clip((F[k][22][1][1] - 5) / 20, 0, 1) if s == 'L_' else 0, 0]); plain.append({n: tuple(np.array(x) for x in v) for n, v in P.items()})
        for j, name in ((i, 'PC_Ride_%d'), (i + 2, 'PC_Ride_Bare_%d')): hit = dict(id=j, base=BASE, name=name % (i - 19)); hits.append(hit); motions.append(bm.motion(hit, ids, {n: tuple(np.array(x) for x in v) for n, v in P.items()}))
    def hatter(spins, name): P, miss = gp.hatter(spins); assert miss < .02, (name, miss); return P, 'PC_Ride_%s_206' % name
    def kalina(first, name, lands, rides, spins):
        for j, S, T in ((7, lands, gp.shoulders), (8, rides, gp.holds), (9, spins, gp.multiple), (207, lands, gp.twins_up), (208, rides, gp.twins_hold), (209, spins, gp.twins)):
            P, miss = gp.carry(S, T(len(S['root'][0])), both=j > 200, push=None if j % 10 == 7 else (1.35, .5, 3.)); assert miss < .02, (name, j, miss); more[first + j] = P, 'PC_Ride_%s_%d' % (name, j)
    for first, shape in SHAPES.items():
        arrays = lambda P: {n: tuple(np.array(x) for x in v) for n, v in P.items()}
        for i, part in RIDE.items():
            F = frames3([part], 0); P = arrays(fitted(F + [F[-1]] * HOLD, shape)[0])
            for j in (0, 2): more[first + i - 20 + j] = (P, 'PC_Ride_%s_%d' % (shape['name'], i - 20 + j))
        more[first + 5] = arrays(fitted(turning(), shape)[0]), 'PC_Ride_%s_5' % shape['name']
        whole = arrays(fitted(gp.legs3(HOLD), shape)[0]); more[first + 6] = arrays(gp.fireworks(whole)), 'PC_Ride_%s_6' % shape['name']; more[first + 206] = hatter(whole, shape['name']); kalina(first, shape['name'], more[first][0], more[first + 1][0], whole)
    F = gp.legs3(HOLD); P, _ = retarget(F, lambda k, s, g: g + [0, LEFT * np.clip((F[k][22][1][1] - 5) / 20, 0, 1) if s == 'L_' else 0, 0]); whole = {n: tuple(np.array(x) for x in v) for n, v in P.items()}; more[26] = gp.fireworks(whole), 'PC_Ride_Fireworks'; more[226] = hatter(whole, 'Caina'); kalina(20, 'Caina', *plain, whole)
    hit = dict(id=25, base=BASE, name='PC_Ride_Spin'); hits.append(hit); motions.append(bm.motion(hit, ids, {n: tuple(np.array(x) for x in v) for n, v in spin().items()}))
    keep = bm.edit_clips; bm.edit_clips = lambda *a: None; hit = dict(id=24, base=1200, name='PC_Ride_Flip'); hits.append(hit); motions.append(bm.motion(hit, BASIC, flip())); bm.edit_clips = keep
    for j, (P, name) in sorted(more.items()): hit = dict(id=j, base=BASE, name=name); hits.append(hit); motions.append(bm.motion(hit, ids, P))
    files = {'natives/x64/animation/player/pl0100/motlist/pl0100_pc_moves.motlist.85': bm.motion_list('pl0100_PC_Moves', hits, motions, ids[BASE].col[3]),
             'natives/x64/animation/player/pl0100/pl0100_pc_moves.motbank.1': bm.motion_bank([('Animation/Player/pl0100/motlist/pl0100_PC_Moves.motlist', BANK)])}
    for rel, data in files.items(): p = os.path.join(out, rel); os.makedirs(os.path.dirname(p), exist_ok=True); open(p, 'wb').write(data); print(len(data), rel)

if __name__ == '__main__': build(sys.argv[1])
