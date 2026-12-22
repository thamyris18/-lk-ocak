"""Açılış ekranının manzarası (1800x780): Blender ormanına akşam göğü. Çalıştır: python3 tools/manzara_acilis.py <blender klasörü>  (önce yapilar.py manzara_acilis)"""
import os, sys, numpy as np
from PIL import Image
from scipy import ndimage as nd
im = Image.open(f'{sys.argv[1]}/manzara_acilis.png').convert('RGBA'); W, H = im.size
yy, xx = np.mgrid[0:H, 0:W].astype(float); al = np.asarray(im).astype(float)[..., 3:] / 255
uf = np.argmax(al[:, W // 2, 0] > .5)            # ufuk (dağların üstü)
def fbm(sd, sx, sy):
    r = np.random.default_rng(sd); t = np.zeros((H, W)); a = 1.0
    for _ in range(7):
        n = nd.zoom(r.random((max(4, int(H / sy) + 4), max(4, int(W / sx) + 4))), (sy, sx), order=3)[:H, :W]; t += (n - .5) * a; a *= .52; sx = max(2, sx / 2); sy = max(2, sy / 2)
    return t
t = np.clip(yy / (uf * 1.08), 0, 1)
dur = [(0, (38, 34, 70)), (.38, (92, 62, 98)), (.68, (196, 98, 78)), (.88, (246, 160, 86)), (1, (255, 206, 128))]
c = np.stack([np.interp(t, [d[0] for d in dur], [d[1][q] for d in dur]) for q in range(3)], -1)
gx, gy = W * .715, uf * .93; d = np.hypot(xx - gx, (yy - gy) * 1.3)
r = np.random.default_rng(9)                     # ilk yıldızlar
for _ in range(260):
    x, y, b = r.integers(2, W - 2), int(r.random() ** 1.6 * uf * .5), r.random() ** 3; c[y, x] += (150 * b + 25) * (1 - y / (uf * .55))
c += np.exp(-d / 300)[..., None] * np.array([80, 58, 18])
n = fbm(18, 420, 74); den = np.clip((n - .03) * 3.2, 0, 1) * np.clip(1.2 - np.abs(yy / uf - .55) * 1.5, 0, 1)
li = np.clip(.5 + (n - nd.shift(n, (-12, -7), mode='nearest')) * 3.4 + .35 * np.exp(-d / 420), 0, 1)[..., None]
c = c * (1 - den[..., None] * .82) + (np.array([255, 170, 112]) * li + np.array([98, 62, 92]) * (1 - li)) * den[..., None] * .82
m = np.clip((25 - np.hypot(xx - gx, yy - gy)) / 2, 0, 1)[..., None]; c = c * (1 - m) + np.array([255, 240, 196]) * m
a = np.asarray(im).astype(float); o = a[..., :3] * al + np.clip(c, 0, 255) * (1 - al)
o += np.exp(-d / 330)[..., None] * np.array([52, 28, 6]) * al
o *= (1 - .3 * np.clip((yy - H * .8) / (H * .2), 0, 1) ** 1.5)[..., None]
Image.fromarray(np.clip(o, 0, 255).astype(np.uint8)).save(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'godot', 'assets', 'manzara', 'acilis.png'), optimize=True); print(W, H, uf)
