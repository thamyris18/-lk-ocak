#!/usr/bin/env python3
"""Köylü parçalarını eklemlere uydurur; godot_yeni_sprite.py çağırır (tek başına çalışmaz).
- kesim kenarlarındaki açık renkli hale silinir,
- kol ve bacakların ten rengi ön kolunkine eşitlenir,
- üst kol dirseğe doğru incelir, dirsekte ön kolla aynı kalınlıkta olur,
- ön kolun ve baldırın üst ucu, uyluğun alt ucu yumuşak biter (ek yeri görünmez),
- gövdeye omuz noktası yazılır (giysideki kol deliği; rig.gd kolu oraya takar)."""
import numpy as np
from scipy import ndimage

# rig.gd ile aynı kemik boyları (oyun pikseli)
SHIN, THIGH, TORSO, UARM, FARM = 8.6, 7.4, 10.0, 5.3, 6.4

# giysideki kol deliğinin ortası, küçültülmüş gövde resminde piksel
KOL = {
    "m": [(13, 20), (14, 20), (19, 21), (14, 20), (18, 24), (11, 18), (8, 14), (11, 21), (13, 24), (9, 21),
          (19, 22), (12, 20), (15, 20), (15, 20), (15, 22), (17, 24), (15, 20), (14, 19), (15, 21), (16, 19)],
    "f": [(7, 11), (8, 17), (18, 20), (6, 12), (17, 18), (11, 17), (11, 15), (7, 14), (11, 21), (16, 22),
          (12, 22), (20, 26), (14, 22), (15, 22), (15, 22), (15, 23), (15, 24), (15, 21), (15, 23), (15, 23)],
    "c": [(11, 21), (10, 21), (10, 21), (11, 21), (11, 22), (11, 15), (10, 15), (13, 17), (14, 17), (15, 17)],
}

PELERIN = ("pf02", "pf04")   # kol deliği yok: kol kürkün altından yumuşakça çıkar

def kenar(c, n=5):
    """Kenara yakın piksellerin rengini içerideki en yakın pikselden alır, kenarı 1 piksel içeri çeker."""
    al = c[..., 3]
    ic = ndimage.distance_transform_edt(np.pad(al > 200, 1))[1:-1, 1:-1] > n
    if ic.sum() < 50:
        return c
    ix = ndimage.distance_transform_edt(~ic, return_distances=False, return_indices=True)
    o = c.copy()
    d = ndimage.distance_transform_edt(np.pad(al > 128, 1))[1:-1, 1:-1]
    k = np.clip((n - d) / 2.0, 0, 1)[..., None]
    o[..., :3] = c[..., :3] * (1 - k) + c[..., :3][ix[0], ix[1]] * k
    o[..., 3] = al * np.clip(d - 1.0, 0, 1)
    return o

def ten(c, y0, y1):
    """y0..y1 (0-1) şeridindeki ten renginin ortası ve bütün parçada ten maskesi (0-1)."""
    H = c.shape[0]
    b = c[int(H * y0):int(H * y1)]
    r, g, bl, a = [b[..., i] for i in range(4)]
    m = (a > 220) & (r > 95) & (r - bl > 28) & (r > g) & (g > bl)
    if m.sum() < 60:
        return None, None
    ref = np.median(b[m][:, :3], axis=0)
    v = c[..., :3] + 1
    # parlaklıktan bağımsız renk farkı
    e = np.abs(np.log(v / v.sum(2, keepdims=True)) - np.log((ref + 1) / (ref + 1).sum())).max(2)
    lum = v.sum(2) / ref.sum()
    k = np.clip((0.26 - e) / 0.12, 0, 1) * np.clip((lum - 0.4) / 0.2, 0, 1)
    return ref, ndimage.gaussian_filter(k, 2.0)

def boya(c, y0, y1, hedef, guc=1.0):
    ref, k = ten(c, y0, y1)
    if ref is None:
        return c
    kat = np.clip(hedef / ref, 0.6, 1.6) ** guc
    o = c.copy()
    o[..., :3] = np.clip(c[..., :3] * (1 + (kat - 1) * k[..., None]), 0, 255)
    return o

def en(c, y):
    """y satırındaki sol ve sağ kenar"""
    xx = np.nonzero(c[int(np.clip(y, 0, c.shape[0] - 1)), :, 3] > 128)[0]
    return (float(xx.min()), float(xx.max())) if len(xx) else (0.0, float(c.shape[1]))

def incelt(c, ax, ay, ln, ust, alt):
    """Üst kolu satır satır daraltır: omuzda en çok 'ust', dirsekte 'alt' piksel."""
    H, W = c.shape[:2]
    pm = c.copy(); pm[..., :3] *= pm[..., 3:] / 255
    o = np.zeros_like(pm)
    l0, r0 = en(c, ay); l1, r1 = en(c, ay + ln * 0.9)
    k0 = min(1.0, ust / max(1, r0 - l0)); k1 = min(1.15, alt / max(1, r1 - l1))
    xs = np.arange(W, dtype=float)
    for y in range(H):
        t = np.clip((y - ay * 0.4) / (ln * 0.95 + ay * 0.6), 0, 1)
        t = t * t * (3 - 2 * t)
        k = k0 + (k1 - k0) * t
        m = (l0 + r0) / 2 * (1 - t) + (l1 + r1) / 2 * t      # parçanın orta çizgisi
        for i in range(4):
            o[y, :, i] = np.interp((xs - ax) / k + m, xs, pm[y, :, i], left=0, right=0)
    a = np.maximum(o[..., 3:], 1)
    o[..., :3] = np.clip(o[..., :3] * 255 / a, 0, 255)
    return o

def uc(c, y, r, yon, bas=0.0):
    """Yumuşak yuvarlak uç. yon -1: üst uç (y'nin üstü), 1: alt uç. r: yarıçap (piksel)."""
    H, W = c.shape[:2]
    l, rr = en(c, y)
    cx, hw = (l + rr) / 2, (rr - l) / 2
    yy, xx = np.mgrid[0:H, 0:W].astype(float)
    dy = np.maximum(0, (yy - y) * yon) / r
    dx = (xx - cx) / (hw + 1)
    d = np.sqrt(dy * dy + (dx * dx) * (dy > 0))
    # uca doğru erir
    f = np.where(dy > 0, np.clip((1.0 - dy) / (1.0 - bas), 0, 1) * np.clip((1.06 - d) / 0.12, 0, 1), 1.0)
    o = c.copy(); o[..., 3] = c[..., 3] * f
    return o

def duzelt(P, kucult):
    """P: ad -> [resim (RGBA float), ax, ay, ln] (kaynak pikseli). Yerinde değiştirir."""
    for pre in sorted({n[:4] for n in P}):
        g = lambda q: P[pre + "_" + q]
        for q in ("uarm", "farm", "thigh", "shin", "body", "head"):
            g(q)[0] = kenar(g(q)[0])
        F, U, T, B = g("farm"), g("uarm"), g("thigh"), g("shin")
        hedef, _ = ten(F[0], 0.05, 0.45)
        if hedef is not None:
            U[0] = boya(U[0], 0.45, 0.95, hedef)
            T[0] = boya(T[0], 0.7, 1.0, hedef * 0.97)
            B[0] = boya(B[0], 0.0, 0.3, hedef * 0.97)
        # dirsek: ön kolun oyundaki eni neyse üst kolun alt ucu da o
        l, r = en(F[0], F[2] + 4)
        we = (r - l) * FARM / F[3]
        ku = U[3] / UARM
        U[0] = incelt(U[0], U[1], U[2], U[3], max(we * 1.42, 5.2 if pre[1] != "c" else 5.0) * ku, we * 1.03 * ku)
        U[0] = uc(U[0], U[2] + U[3], we * 0.5 * ku, 1, 0.55)
        if pre in PELERIN:
            U[0] = uc(U[0], U[2] * 1.5, U[2] * 1.5, -1)
        kf = F[3] / FARM
        F[0] = uc(F[0], F[2] + we * 0.1 * kf, we * 0.62 * kf, -1)
        # diz
        l, r = en(B[0], B[2] + 2)
        wk = (r - l)
        B[0] = uc(B[0], B[2] + wk * 0.12, wk * 0.46, -1)
        G = g("body")
        x, y = KOL[pre[1]][int(pre[2:4])]
        G[4:] = [x, y - 1.5]
