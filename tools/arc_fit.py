"""How an arc-shaped effect lies against the foot in Capcom's kicks, and how it has to be turned for the stomp's kick (ARC, TILT, FLAMES in src/moves.lua).
usage: KIT=... BLAKE=... python3 tools/arc_fit.py <folder of build_moves.py's result>      needs what tools/dante.py needs, and kit outws (Balrog's kicks)
Capcom's fires lie flat in their own x-z plane, the foot goes round +y from -x over +z (0 degrees) to +x: seen in seven of nine kicks. Rotation in degrees, about z, then x, then y (via.math.RotationOrder 2)."""
import sys
from dante import *
from scipy.spatial.transform import Rotation
from scipy.optimize import least_squares
K, OURS = KIT + '/sh/outws/natives/x64/animation/player/pl0100/motlist/pl0100_balrog_kick.motlist.85', sys.argv[1] + '/natives/x64/animation/player/pl0100/motlist/pl0100_pc_moves.motlist.85'
def path(file, motion, foot, frames):                    # middle of foot and toe, seen from Null_Offset
    F = np.array(frames, float); L = local(motlist(K)[2][5010], np.zeros(len(F))); L.update(local(motlist(file)[2][motion], F)); W = world(BONES, L); n = W['Null_Offset']
    return np.array([((W[foot][0][i] + W[foot.replace('Foot', 'Toe')][0][i]) / 2 - n[0][i]) @ n[1][i][:3, :3].T if np.ndim(n[1][i]) == 2 else ((W[foot][0][i] + W[foot.replace('Foot', 'Toe')][0][i]) / 2 - n[0][i]) @ rm(n[1][i]) for i in range(len(F))])
def show(q, frames): print('  frame ', *('%5d' % f for f in frames)); print('  angle ', *('%5.0f' % a for a in np.degrees(np.unwrap(np.arctan2(q[:, 0], q[:, 2]))))); print('  radius', *('%5.2f' % r for r in np.hypot(q[:, 0], q[:, 2]))); print('  off   ', *('%5.2f' % y for y in q[:, 1]))
# effect: motion, the frame that starts it, foot, offset, rotation, scale (epvs_pl0100_balrog_mot_00.pfb, motions' tracks)
for e, (m, t, foot, off, turn, size) in {82: (500, 8, 'R_Foot', (-.2, .79, .27), (0, 0, 60), .9), 45: (110, 20, 'R_Foot', (0, 1.2, 0), (-40, 0, 0), 1), 88: (5050, 17, 'L_Foot', (.1, 1.3, .6), (10, 100, 160), .7), 85: (5020, 8, 'L_Foot', (0, 1.1, .8), (0, 60, 160), .7)}.items():
    f = range(t, t + 13); print('effect 4-%d, motion %d' % (e, m)); show((path(K, m, foot, f) - off) @ Rotation.from_euler('zxy', (turn[2], turn[0], turn[1]), degrees=True).as_matrix() / size, f)
f = list(range(14, 24)); p = path(OURS, 3, 'R_Foot', f); q = p[1:8]; c = q.mean(0); a, b, n = np.linalg.svd(q - c)[2]; xy = (q - c) @ np.c_[a, b]
v = least_squares(lambda v: np.hypot(*(xy - v[:2]).T) - v[2], (0, 0, .7)).x; C = c + v[0] * a + v[1] * b; mid = f.index(18); z = p[mid] - C; z -= n * (z @ n); z /= np.linalg.norm(z)
y = n if np.cross(n, z) @ (p[mid + 1] - p[mid - 1]) > 0 else -n; M = np.stack([np.cross(y, z), y, z], 1); e = Rotation.from_matrix(M).as_euler('zxy', degrees=True)
print('ours: offset', np.round(C, 2), 'rotation x y z', np.round((e[1], e[2], e[0]), 1), 'radius', round(v[2], 2)); show((p - C) @ M, f)
