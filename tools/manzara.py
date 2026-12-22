"""Tören ve olay kartlarının arka planı: Blender manzarasına (tools/blender/yapilar.py manzara_*) gökyüzü ekler.
Çalıştır: python3 tools/manzara.py <blender çıktı klasörü>  → godot/assets/manzara/{gun,aksam,gece,kis}.png"""
import os, sys, numpy as np
from PIL import Image
from scipy import ndimage as nd
R = sys.argv[1]; A = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'godot', 'assets', 'manzara'); os.makedirs(A, exist_ok=True)
W, H = 1200, 380
def fbm(sd, sx, sy):
    r = np.random.default_rng(sd); t = np.zeros((H, W)); a = 1.0
    for _ in range(6):
        n = nd.zoom(r.random((max(4, int(H / sy) + 4), max(4, int(W / sx) + 4))), (sy, sx), order=3)[:H, :W]; t += (n - .5) * a; a *= .52; sx = max(2, sx / 2); sy = max(2, sy / 2)
    return t
SKY = {'gun': [(92, 146, 200), (176, 208, 226)], 'aksam': [(72, 66, 104), (244, 158, 88)], 'gece': [(8, 13, 32), (44, 62, 96)], 'kis': [(128, 148, 172), (204, 212, 222)]}
BUL = {'gun': (250, 250, 250), 'aksam': (255, 176, 120), 'gece': (52, 66, 98), 'kis': (226, 230, 236)}
GOLGE = {'gun': (168, 188, 208), 'aksam': (128, 84, 104), 'gece': (18, 26, 50), 'kis': (150, 162, 180)}
yy, xx = np.mgrid[0:H, 0:W].astype(float)
for k in SKY:
    im = Image.open(f'{R}/manzara_{k}.png').convert('RGBA'); t = np.clip(yy / 150, 0, 1)[..., None] ** 1.15
    c = np.array(SKY[k][0]) * (1 - t) + np.array(SKY[k][1]) * t
    gx, gy = (660, 118) if k != 'gece' else (905, 40); d = np.hypot(xx - gx, (yy - gy) * 1.25)
    if k == 'gece':
        r = np.random.default_rng(5)
        for _ in range(420):
            x, y, b = r.integers(1, W - 1), int(r.random() ** 1.2 * 150), r.random() ** 3; c[y, x] += 190 * b + 25
            if b > .5: c[y, x - 1:x + 2] += 50 * b; c[y - 1:y + 2, x] += 50 * b
        c += np.exp(-d / 70)[..., None] * np.array([70, 80, 100])
    else: c += np.exp(-d / (190 if k == 'aksam' else 150))[..., None] * np.array({'gun': [40, 34, 14], 'aksam': [90, 66, 24], 'kis': [22, 20, 14]}[k])
    n = fbm(11 + len(k), 210, 60); den = np.clip((n - {'gun': .06, 'aksam': .02, 'gece': .1, 'kis': -.12}[k]) * 3.4, 0, 1) * np.clip(1.15 - yy / 190, 0, 1)
    li = np.clip(.55 + (n - nd.shift(n, (-9, 5), mode='nearest')) * -3.2, 0, 1)[..., None]
    c = c * (1 - den[..., None] * .85) + (np.array(BUL[k]) * li + np.array(GOLGE[k]) * (1 - li)) * den[..., None] * .85
    if k == 'gece':
        m = np.clip(21 - np.hypot(xx - gx, yy - gy), 0, 1)[..., None]; s = nd.gaussian_filter(np.random.default_rng(2).random((H, W)), 4); s = (s - s.mean()) / s.std()
        c = c * (1 - m) + (np.array([232, 230, 214]) + s[..., None] * 9) * m
    if k == 'aksam':
        m = np.clip((15 - np.hypot(xx - gx, yy - (gy - 8))) / 2, 0, 1)[..., None]; c = c * (1 - m) + np.array([255, 236, 186]) * m
    a = np.asarray(im).astype(float); al = a[..., 3:] / 255; o = a[..., :3] * al + np.clip(c, 0, 255) * (1 - al)
    if k == 'aksam': o += np.exp(-d / 210)[..., None] * np.array([46, 26, 6]) * al
    if k == 'gece': o *= 1.45
    o *= (1 - .28 * np.clip((np.abs(xx / W - .5) * 2) ** 2.4, 0, 1))[..., None]
    Image.fromarray(np.clip(o, 0, 255).astype(np.uint8)).save(f'{A}/{k}.png', optimize=True)
