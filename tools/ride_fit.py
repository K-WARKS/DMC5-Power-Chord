"""Free Ride on a body of another shape than Hell Caina's: his boots follow what lies under them, frame by frame. Used by build_moves.py; as pictures: python3 tools/ride_fit.py <out.png> [shape ...]
A shape: demon, how it lies (601 on its back, 501 on its front), feet (its feet ahead?), ahead (its hip so many metres before the middle of him; src/free_ride.lua has the same numbers), most (the boots tilt with the ground up to so many degrees)"""
import sys, os
from dante import *
from PIL import ImageDraw
ANIM = KIT + '/sh/outem/natives/x64/animation/enemy/'; SOLES, SQUAT, LEG = .26, .36, .995 * ll('L_')      # DMC3's soles in the ride are that high over the floor
KIND = {'caina': ('0000', '0000_damage', '0000'), 'antenora': ('0001', '0001_damage', '0001'), 'judecca': ('0002', '0002_damage2', '0002'), 'empusa': ('0100', '0100_damage', '0100'), 'red': ('0102', '0100_damage', '0100'), 'scudo': ('0600', '0600_damage', '0600'), 'proto': ('0601', '0600_damage', '0600'), 'baphomet': ('0300', '0300_damage', '0300')}
SHAPES = {30: dict(name='Antenora_Back', demon='antenora', lies=601, ahead=.12, most=0),
          40: dict(name='Antenora_Front', demon='antenora', lies=501, ahead=-.05, most=25),
          50: dict(name='Angelo_Front', demon='scudo', lies=501, ahead=-.10, most=0),      # Proto Angelo, too: his back is as high there within 2 cm
          60: dict(name='Empusa_Back', demon='empusa', lies=601, ahead=-.50, most=0), 70: dict(name='Empusa_Front', demon='empusa', lies=501, ahead=-.40, most=0),
          80: dict(name='RedEmpusa_Back', demon='red', lies=601, ahead=-.35, most=0), 90: dict(name='RedEmpusa_Front', demon='red', lies=501, ahead=-.40, most=0),
          100: dict(name='Judecca_Front', demon='judecca', lies=501, ahead=-.15, most=0),
          110: dict(name='Baphomet_Back', demon='baphomet', lies=601, ahead=-.45, most=0), 120: dict(name='Baphomet_Front', demon='baphomet', lies=501, ahead=-.35, most=25),
          130: dict(name='Baphomet_Front_A', demon='baphomet', lies=501, ahead=-.20, most=25), 140: dict(name='Baphomet_Front_C', demon='baphomet', lies=501, ahead=-.50, most=25)}      # CHECK: 130 and 140 are for K to pick from
own = BODY['bi'][np.arange(len(BODY['bi'])), BODY['bw'].argmax(1)]; SOLE = {s: np.array([x in (s + 'Foot', s + 'Toe', s + 'Foot_twist') for x in BODY['names']])[own] for s in ('R_', 'L_')}
JOINTS = {'R_': (17, 18), 'L_': (21, 22)}                 # DMC3's ankle and toe

def path(e): return next(p for p in (r + f'character/enemy/em{e}/em{e}.mesh.1808282334' for r in (KIT + '/sh/outemm/natives/x64/', R)) if os.path.exists(p))
def body(demon, lies, feet=False):
    """its vertices as it lies: hip over the middle, its length along z"""
    e, f, m = KIND[demon]; me = mesh(path(e)); ids_ = motlist(ANIM + f'em{m}/motlist/em{f}.motlist.85')[2]; W = world(ids_[lies].bones or ids_[[k for k in ids_ if ids_[k]][0]].bones, local(ids_[lies], np.zeros(1))); v = skin(me, W, 0)
    c, h = (next(W[x][0][0] for x in a if x in W) for a in (('Chest', 'Chest1'), ('Hip',))); a = np.arctan2((c - h)[0], (c - h)[2]) + (np.pi if feet else 0); C, s = np.cos(-a), np.sin(-a)
    return (v - [h[0], 0, h[2]]) @ np.array([[C, 0, s], [0, 1, 0], [-s, 0, C]]).T, me
class Ground:
    """how high the body is over every place, without its spikes, a boot's width evened out"""
    N, D = 81, .025
    def __init__(s, v):
        g = np.arange(s.N) * s.D - 1.0; X, Z = np.meshgrid(g, g, indexing='ij'); H = np.zeros_like(X)
        for i in range(s.N):
            for j in range(s.N): d = np.hypot(v[:, 0] - X[i, j], v[:, 2] - Z[i, j]) < .05; H[i, j] = np.percentile(v[d, 1], 92) if d.any() else 0
        from scipy.ndimage import gaussian_filter, median_filter; s.H = gaussian_filter(median_filter(H, 7), 1.6); s.Gz = np.gradient(s.H, s.D, axis=1)
    def at(s, x, z, G=None):
        G = s.H if G is None else G; a, b = np.clip((x + 1) / s.D, 0, s.N - 1.001), np.clip((z + 1) / s.D, 0, s.N - 1.001); i, j = int(a), int(b); u, w = a - i, b - j
        return G[i, j] * (1 - u) * (1 - w) + G[i + 1, j] * u * (1 - w) + G[i, j + 1] * (1 - u) * w + G[i + 1, j + 1] * u * w
    def slope(s, x, z): return np.degrees(np.arctan(s.at(x, z, s.Gz)))
def soles(P):
    W = world(BONES, P); n = len(W['root'][0]); out = {s: np.zeros((n, 3)) for s in SOLE}
    for k in range(n):
        v = skin(BODY, W, k)
        for s, m in SOLE.items(): q = v[m]; y = q[:, 1].min(); c = q[q[:, 1] < y + .03].mean(0); out[s][k] = c[0], y, c[2]
    return out
def even(x, w=1.5):
    from scipy.ndimage import gaussian_filter1d; return gaussian_filter1d(np.asarray(x, float), w, mode='nearest')

def fitted(F, shape, loop=False):
    """DMC3's frames -> poses with the boots on this body. The left one is on it as long as it isn't on the floor for the push; he stands lower then, so far as that leg reaches"""
    v, _ = body(shape['demon'], shape['lies'], shape.get('feet', False)); G = Ground(v + [0, 0, shape['ahead']]); P, _e = retarget(F, lambda k, s, g: g); S = soles(P); n = len(F)
    on = {'R_': np.ones(n), 'L_': np.array([np.clip((f[22][1][1] - 5) / 20, 0, 1) for f in F])}
    rise = {s: on[s] * even([G.at(x, z) - SOLES for x, _y, z in S[s]]) for s in S}; tilt = {s: on[s] * even(np.clip([G.slope(x, z) for x, _y, z in S[s]], -shape['most'], shape['most'])) for s in S}
    # his hips: as much higher as the lower boot and a quarter of what the other one is above that, and never less than SQUAT over the right sole; while the left one pushes on the floor, no higher than that leg reaches
    W = world(BONES, P); hip, thigh, ankle = W['Hip'][0], W['L_Thigh'][0], W['L_Foot'][0]; l, r = rise['L_'], rise['R_']; want = np.maximum(np.minimum(l, r) + .25 * np.abs(r - l) * on['L_'], r + S['R_'][:, 1] + SQUAT - hip[:, 1])
    flat = (ankle - thigh)[:, [0, 2]]; most = np.sqrt(LEG ** 2 - (flat ** 2).sum(1)) - (thigh - ankle)[:, 1] + l; most[S['L_'][:, 1] > .06] = 9; up = even(np.minimum(want, np.maximum(most, 0)), 2.5); up = np.minimum(up, np.maximum(most, 0)); F2 = []
    for k, f in enumerate(F):
        f = [(r, p + [0, up[k] * 100 / SC / 100 * 1.0, 0]) for r, p in f]
        for s, js in JOINTS.items():
            t = np.radians(-tilt[s][k]); X = np.array([[1, 0, 0], [0, np.cos(t), -np.sin(t)], [0, np.sin(t), np.cos(t)]]); c = (S[s][k] - [0, UP - up[k], 0]) / SC      # turned round the sole, toes up where it goes up
            for j in js: r, p = f[j]; f[j] = (X @ r, c + X @ (p - c))
        F2.append(f)
    goal = {s: np.zeros((n, 3)) for s in S}
    def feet(k, s, g): goal[s][k] = g + [0, rise[s][k] - up[k], 0]; return goal[s][k]
    P, _e = retarget(F2, feet); W = world(BONES, P); return P, dict(rise=rise, tilt=tilt, up=up, err=np.stack([np.linalg.norm(W[s + 'Foot'][0] - goal[s], axis=1) for s in S], 1), body=v + [0, 0, shape['ahead']])

if __name__ == '__main__':
    VIEW['side'] = (-90, 5); VIEW['near'] = (38, 14); VIEW['back'] = (142, 14); S_ = 420; cells = []
    def cell(label, D, w, tri):
        im = Image.new('RGB', (S_ * 3, S_)); fl = (np.array([[-4, 0, -4], [4, 0, -4], [4, 0, 4], [-4, 0, 4]]) - [0, .004, 0], np.array([[0, 2, 1], [0, 3, 2]]), np.tile([150., 150, 155], (4, 1)), np.zeros(4, int))
        for q, vw in enumerate(('side', 'near', 'back')): im.paste(Image.fromarray(draw(D + [(w, tri, np.tile([112., 100, 92], (len(w), 1)), np.zeros(len(w), int)), fl], vw, S_, span=2.6, mid=.8)[0]), (q * S_, 0))
        ImageDraw.Draw(im).text((6, 4), label, fill=(150, 0, 0)); cells.append(im)
    m = d3.motion(d3.pack(D3, 8)[55]); parts = {'lands': (frames3([(0, 10, 0, 30)], 0), (3, 15, 28)), 'rides': (frames3([(0, 11, 91, 170)], 0), (12, 25, 60)), 'spins': ([[(r, p + [0, 26., 0]) for r, p in d3.world(par3, off3, m, k)] for k in range(28)], (10,))}
    for i in [int(x) for x in sys.argv[2:]] or SHAPES:
        sh = SHAPES[i]; me = mesh(path(KIND[sh['demon']][0]))
        for what, (F, show) in parts.items():
            P, x = fitted(F, sh); print(i, sh['name'], what, 'right %+.2f..%+.2f left %+.2f..%+.2f tilt %.0f..%.0f / %.0f..%.0f, a boot off its place by %.3f at most' % (x['rise']['R_'].min(), x['rise']['R_'].max(), x['rise']['L_'].min(), x['rise']['L_'].max(), x['tilt']['R_'].min(), x['tilt']['R_'].max(), x['tilt']['L_'].min(), x['tilt']['L_'].max(), x['err'].max()))
            B = bodies({k: (a[list(show)], b[list(show)]) for k, (a, b) in P.items()})
            for q, k in enumerate(show): cell('%s %s %d' % (sh['name'], what, k), B[q], x['body'], me['tri'])
    N = 2; o = Image.new('RGB', (S_ * 3 * N, S_ * ((len(cells) + N - 1) // N)))
    for k, im in enumerate(cells): o.paste(im, ((k % N) * S_ * 3, (k // N) * S_))
    o.save(sys.argv[1]); print(o.size)
