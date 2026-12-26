"""Hikâyenin haritadaki küçük izleri (world_view.gd draw_mark): python3 tools/izler.py -> godot/assets/manzara/izler.png
Üst sıra: ayı pençesi (toprak sol, toprak sağ, kar sol, kar sağ), 128x96, 8 piksel = 1 birim; iz yukarı-sağa gider.
Alt sıra: üç el izi (64x64) ve kayaya çizilmiş filiz (64x96)."""
import os, sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, shift, affine_transform
K = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, os.path.join(K, "tools"))
import el_magara as E

S = np.zeros((192, 512, 4), np.float32)


def gur(r, h, w, s):
    g = gaussian_filter(r.random((h, w)).astype(np.float32), s); return (g - g.mean()) / g.std()


def pence(sag, kar, r):
    H, W = 192, 256                                   # iki kat büyük çizilir
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    ex, ey = (x - W / 2) / 16, (y - H / 2) / 16 * 2.0       # yer düzlemi (ekranın y'si iki kat)
    a = np.radians(43); u = ex * np.cos(a) - ey * np.sin(a); v = ex * np.sin(a) + ey * np.cos(a)   # u: gidiş yönü, v: sağ
    if sag: v = -v
    f = np.full((H, W), 9.0, np.float32)
    def yas(cu, cv, ru, rv, d=0.0):
        c, s = np.cos(d), np.sin(d); p, q = (u - cu) * c + (v - cv) * s, -(u - cu) * s + (v - cv) * c
        return (np.hypot(p / ru, q / rv) - 1) * min(ru, rv)
    f = E._yum(yas(-1.6, 0.3, 2.3, 2.9), yas(-3.9, 0.5, 2.3, 1.9), 0.9)                      # taban ve topuk
    for cv, cu, b in ((-2.9, 1.0, 0.86), (-1.5, 2.2, 0.98), (0.1, 2.6, 1.0), (1.7, 2.2, 0.98), (3.1, 1.1, 0.88)):
        f = np.minimum(f, yas(cu, cv, 0.95 * b, 0.72 * b, cv * 0.10))
        t = np.clip((u - (cu + 1.35)) / 1.35, 0, 1); f = np.minimum(f, np.hypot(u - cu - 1.35 - t * 1.35, v - cv * (1 + 0.06 * t)) - 0.27 * (1 - 0.75 * t))   # tırnak
    f += 0.09 * gur(r, H, W, 4) + 0.05 * gur(r, H, W, 1.6)
    ic = np.clip(0.5 - f / 0.26, 0, 1); cev = np.clip(1 - f / 1.1, 0, 1) ** 2 * (1 - ic)
    golge = np.clip(ic - shift(ic, (5, 3), order=1), 0, 1); isik = np.clip(shift(ic, (4, 2), order=1) - ic, 0, 1)      # ışık üst soldan
    koyu, acik, kc = ((0.37, 0.46, 0.56), (0.95, 0.98, 1.0), (0.80, 0.86, 0.91)) if kar else ((0.17, 0.12, 0.065), (0.52, 0.43, 0.25), (0.30, 0.24, 0.12))
    c = np.array(koyu)[None, None] * (1 - 0.40 * golge[..., None]) * (1 + 0.07 * gur(r, H, W, 2)[..., None])
    al = ic * ((0.62 if kar else 0.70) + 0.25 * golge)
    ka = np.clip(cev * 0.34, 0, 1); c = (c * al[..., None] + np.array(kc)[None, None] * (ka * (1 - al))[..., None]) / np.maximum(al + ka * (1 - al), 1e-4)[..., None]; al = al + ka * (1 - al)
    ii = isik * 0.55; c = (c * (al * (1 - ii))[..., None] + np.array(acik)[None, None] * ii[..., None]) / np.maximum(al * (1 - ii) + ii, 1e-4)[..., None]; al = al * (1 - ii) + ii
    q = np.dstack([np.clip(c, 0, 1) * al[..., None], al]).reshape(H // 2, 2, W // 2, 2, 4).mean((1, 3)); q[..., :3] /= np.maximum(q[..., 3:], 1e-4)
    return q


for i in range(4):
    S[0:96, i * 128:i * 128 + 128] = pence(i % 2 == 1, i > 1, np.random.default_rng(60 + i))
KIZIL = np.array([0.56, 0.15, 0.085])
for i in range(3):
    r = np.random.default_rng(12 + i); m = E.bas(r, E.el(r), i == 2)[: E.N, : E.N]
    m = m.reshape(64, 4, 64, 4).mean((1, 3)); S[96:160, i * 64:i * 64 + 64, :3] = KIZIL; S[96:160, i * 64:i * 64 + 64, 3] = m * 0.86
H, W = 384, 256; y, x = np.mgrid[0:H, 0:W].astype(np.float32); r = np.random.default_rng(5); f = np.full((H, W), 99.0, np.float32)
def fircan(P, k0, k1):
    global f
    P = np.array(P, float); t = np.linspace(0, 1, 40)
    B = (1 - t)[:, None] ** 2 * P[0] + 2 * ((1 - t) * t)[:, None] * P[1] + t[:, None] ** 2 * P[2]
    for q, k in zip(B, np.interp(t, [0, 1], [k0, k1])): f = np.minimum(f, np.hypot(x - q[0], y - q[1]) - k)
fircan([(122, 360), (112, 240), (130, 60)], 11, 6)
for a, b, c in (((119, 270), (70, 250), (42, 190)), ((120, 235), (170, 225), (208, 165)), ((123, 170), (90, 150), (74, 104)), ((126, 140), (160, 120), (176, 78))):
    fircan([a, b, c], 6, 5)
    d = np.array(c, float) - np.array(b, float); d /= np.hypot(*d); u = (x - c[0]) * d[0] + (y - c[1]) * d[1]; v = -(x - c[0]) * d[1] + (y - c[1]) * d[0]
    f = np.minimum(f, (np.hypot((u - 8) / 30, v / 13) - 1) * 13)            # yaprak
f += 2.2 * gur(r, H, W, 5) + 1.4 * gur(r, H, W, 1.8)
m = np.clip(0.5 - f / 4, 0, 1) * np.clip(0.80 + 0.16 * gur(r, H, W, 9) + 0.12 * gur(r, H, W, 2), 0, 1); m = m.reshape(96, 4, 64, 4).mean((1, 3))
S[96:192, 192:256, :3] = KIZIL; S[96:192, 192:256, 3] = m * 0.86
Image.fromarray((np.clip(S, 0, 1) * 255 + .5).astype(np.uint8), "RGBA").save(os.path.join(K, "godot/assets/manzara/izler.png"), optimize=True)
