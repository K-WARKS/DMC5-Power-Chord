"""The still picture of a clip in the list of skills, as the game's own are (read 2026-12-27): .tex.11, BC1 (sRGB), 256 x 256 with 6 sizes down to 8 x 8, the 16:9 picture (256 x 144) in the middle between black bars.
Called by tools/build_clip.py (picture=<second>); by itself: python3 tools/build_picture.py <video> <name> <private folder with natives/> <second> [crop=w:h:x:y,].   Needs ffmpeg, numpy, pillow."""
import io, os, struct, subprocess, sys, numpy as np
from PIL import Image
FOLDER = 'ui/gui/ui2000/tex/shop_dante/pc/'
def bc1(a):
    """every block of 4 x 4 by itself: the line through its colours, both ends as 565, then the ends once more by least squares, as long as that helps"""
    h, w = a.shape[:2]; b = a.reshape(h // 4, 4, w // 4, 4, 3).swapaxes(1, 2).reshape(-1, 16, 3).astype(np.float64); n = len(b); scale = np.array([31, 63, 31]) / 255.0
    pack = lambda c: np.clip(np.rint(c * scale), 0, [31, 63, 31]).astype(np.int64); word = lambda q: q[:, 0] << 11 | q[:, 1] << 5 | q[:, 2]
    wide = lambda q: np.stack([q[:, 0] << 3 | q[:, 0] >> 2, q[:, 1] << 2 | q[:, 1] >> 4, q[:, 2] << 3 | q[:, 2] >> 2], 1).astype(np.float64)
    def fit(p, q):                                       # the ends in the order that means four colours; which of them each pixel takes, and how far off that is
        swap = word(p) < word(q); p, q = np.where(swap[:, None], q, p), np.where(swap[:, None], p, q); c, d = wide(p), wide(q)
        table = np.stack([c, d, (2 * c + d) / 3, (c + 2 * d) / 3], 1); e = ((b[:, :, None] - table[:, None]) ** 2).sum(3); i = e.argmin(2); i[word(p) == word(q)] = 0
        return p, q, i, np.take_along_axis(e, i[..., None], 2).sum((1, 2))
    mid = b.mean(1, keepdims=True); x = b - mid; v = np.linalg.eigh(x.swapaxes(1, 2) @ x)[1][:, :, 2]; t = (x @ v[..., None])[..., 0]
    best = fit(pack(mid[:, 0] + v * t.max(1)[:, None]), pack(mid[:, 0] + v * t.min(1)[:, None]))
    for _ in range(8):
        k = np.array([1.0, 0.0, 2 / 3, 1 / 3])[best[2]]; m = np.stack([k, 1 - k], 2); g = m.swapaxes(1, 2) @ m; ok = np.abs(np.linalg.det(g)) > 1e-6; g[~ok] = np.eye(2)
        ends = np.linalg.solve(g, m.swapaxes(1, 2) @ b); new = fit(np.where(ok[:, None], pack(ends[:, 0]), best[0]), np.where(ok[:, None], pack(ends[:, 1]), best[1])); better = new[3] < best[3]
        if not better.any(): break
        best = tuple(np.where(better.reshape(-1, *[1] * (o.ndim - 1)), y, o) for o, y in zip(best, new))
    out = np.zeros(n, [('c', '<u2', 2), ('i', '<u4')]); out['c'][:, 0], out['c'][:, 1] = word(best[0]), word(best[1]); out['i'] = (best[2] << np.arange(0, 32, 2)).sum(1); return out.tobytes()
def tex(im):
    sizes, data = [], b''; at = 32 + 16 * 6
    for k in range(6): n = 256 >> k; d = bc1(np.asarray(im if k == 0 else im.resize((n, n), Image.BOX))); sizes.append(struct.pack('<QII', at + len(data), n * 2, len(d))); data += d      # DXGI format 72: BC1_UNORM_SRGB
    return struct.pack('<4sI3H2BI', b'TEX\0', 11, 256, 256, 1, 6, 1, 72) + struct.pack('<iII', -1, 0, 0) + b''.join(sizes) + data
def picture(video, name, out, at, first=''):
    png = subprocess.run(['ffmpeg', '-v', 'error', '-ss', str(at), '-i', video, '-frames:v', '1', '-vf', first + 'crop=min(iw\\,ih*16/9):min(ih\\,iw*9/16),scale=256:144:flags=lanczos', '-f', 'image2pipe', '-c:v', 'png', '-'], check=True, capture_output=True).stdout
    im = Image.new('RGB', (256, 256)); im.paste(Image.open(io.BytesIO(png)).convert('RGB'), (0, 56)); folder = os.path.join(out, 'natives/x64', FOLDER); os.makedirs(folder, exist_ok=True)
    f = folder + name.lower() + '.tex.11'; open(f, 'wb').write(tex(im)); return f
if __name__ == '__main__': f = picture(*sys.argv[1:6]); print(os.path.getsize(f), f)
