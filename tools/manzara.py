"""Tören ve olay kartlarının arka planı: Blender manzarasına (tools/blender/yapilar.py manzara_*, manzara_ek.py) gökyüzü ekler.
Çalıştır: python3 tools/manzara.py <blender çıktı klasörü> [ad…]  → godot/assets/manzara/<ad>.png
Adlar: gun aksam gece kis (hepsi, 1200×380; sonra buyut.py --manzara) · gun_su aksam_su gece_su aksam_sel gece_dag aksam_dag (1800×570, büyütülmez)"""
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
def duman(c, x0, y0, gece):
    """yanardağın dumanı: ağızdan sağa yatarak yükselir, dibi kızıl"""
    u = np.clip((y0 + 4 - yy) / 128, 0, 1.4); n1, n2 = fbm(41, 64, 30), fbm(57, 26, 18); mx = x0 + 150 * u ** 1.35 + 26 * n1 * u; en = 7 + 104 * u ** .9
    yo = np.clip(1.25 - np.abs(xx - mx) / en + (n1 * 1.1 + n2 * .7) * (.35 + u), 0, 1); yo = yo * yo * (3 - 2 * yo) * (yy < y0 + 4) * np.clip(1.25 - u * .55, 0, 1)
    li = np.clip(.5 + (n1 - nd.shift(n1, (-7, 6), mode='nearest')) * 3.4 + (n2 - nd.shift(n2, (-4, 4), mode='nearest')) * 2.2, 0, 1)[..., None]
    a, b = ((66, 60, 74), (22, 20, 30)) if gece else ((142, 104, 98), (62, 44, 48)); r = np.array(a) * li + np.array(b) * (1 - li); d = np.hypot(xx - x0, (yy - y0) * .8)
    r = r + np.exp(-d / 34)[..., None] * np.array([235, 96, 26]) + np.exp(-d / 95)[..., None] * np.array([92, 30, 8]) * (1 - li)
    c = c + np.exp(-d / 88)[..., None] * np.array([120, 44, 12]); return c * (1 - yo[..., None] * .94) + r * yo[..., None] * .94
for ad in sys.argv[2:] or SKY:
    k = ad.split('_')[0]
    im = Image.open(f'{R}/manzara_{ad}.png').convert('RGBA'); t = np.clip(yy / 150, 0, 1)[..., None] ** 1.15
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
    if ad.endswith('dag'): c = duman(c, 322, 127, k == 'gece')
    if im.size != (W, H):                    # manzara_ek.py büyük çizer: gök ona büyütülür
        bu = lambda q: np.stack([np.asarray(Image.fromarray(q[..., z].astype(np.float32)).resize(im.size, Image.BICUBIC)) for z in range(q.shape[2])], -1)
        c = bu(np.clip(c, 0, 255)); d = bu(d[..., None])[..., 0]; X = np.linspace(0, W, im.width, endpoint=False)[None, :]
    else: X = xx
    a = np.asarray(im).astype(float); al = a[..., 3:] / 255; o = a[..., :3] * al + np.clip(c, 0, 255) * (1 - al)
    if k == 'aksam': o += np.exp(-d / 210)[..., None] * np.array([46, 26, 6]) * al
    if k == 'gece': o *= 1.45
    o *= (1 - .28 * np.clip((np.abs(X / W - .5) * 2) ** 2.4, 0, 1))[..., None]
    Image.fromarray(np.clip(o, 0, 255).astype(np.uint8)).save(f'{os.environ.get("CIKTI", A)}/{ad}.png', optimize=True)
