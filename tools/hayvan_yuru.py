"""Hayvan yürüyüşü: tek çizimden ayrılan bacaklar eklemlerinden oynatılır, akıcı kareler üretilir.
Gövde (bacaksız) + dört bacak (uzak olanlar koyu ve arkada). Her bacak: omuz/kalça A → dirsek/diz B → bilek/topuk C → ayak D → uç T.
Ayak yerdeyken gövdeyle aynı hızda geri gider (oyunda kare yürünen yola göre seçilir: ayak kaymaz).
Koordinatlar 4 katlık çizimde (tools/buyut.py çıktısı, 16 piksel = 1 birim). Çıktı: <çıktı>/<ad><kare>.png + <çıktı>/<ad>.json (kare sayısı, tutunma, bir döngüde alınan yol)
Çalıştır: python3 tools/hayvan_yuru.py <4kat klasörü> <çıktı> [ad ...] [--hizli]
"""
import json
import os
import sys

import cv2
import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import buyut

KAT = 16.0          # 4 katlık çizimde bir oyun birimi
CIKIS = 16.0        # çıktının piksel/birimi (küçültmeyi ayrinti_paketle.py yapar)
PAY = 110           # kenar payı (4 kat piksel)


def P(*a):
    return np.array(a, dtype=np.float64)


def oku(kok, ad):
    """4 kat RGB + sayfadaki saydamlık; ön çarpımlı RGBA (0..1)"""
    R = buyut.resimler()
    f, v = R[ad]
    x, y, w, h = [int(q) for q in v[:4]]
    al = np.asarray(Image.open(os.path.join(kok, ad + ".a.png")).convert("L")).astype(np.float64) / 255
    rgb = np.asarray(Image.open(os.path.join(kok, ad + ".png")).convert("RGB")).astype(np.float64) / 255
    return np.dstack([rgb * al[..., None], al]), v


def maske(boy, cokgen, yum):
    m = np.zeros(boy, np.uint8)
    cv2.fillPoly(m, [np.round(np.array(cokgen) * 8).astype(np.int32)], 255, cv2.LINE_AA, 3)
    return ndimage.gaussian_filter(m.astype(np.float64) / 255, yum)


def yum(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def birim(v):
    return v / (np.linalg.norm(v) + 1e-9)


def don(v, a):
    c, s = np.cos(a), np.sin(a)
    return P(v[0] * c - v[1] * s, v[0] * s + v[1] * c)


def aci(v):
    return np.arctan2(v[1], v[0])


def iki_kemik(b, d, l1, l2, yon):
    """b'den d'ye iki kemik: orta eklemin yeri (yon +1: dirsek öne, −1: arkaya kırılır)"""
    v = d - b
    u = np.linalg.norm(v)
    u2 = min(u, (l1 + l2) * 0.9995)
    ca = np.clip((l1 * l1 + u2 * u2 - l2 * l2) / (2 * l1 * u2), -1, 1)
    a = np.arccos(ca)
    e = birim(v)
    c = b + don(e, -yon * a) * l1
    return c, c + birim(d - c) * l2


class Bacak:
    """bacak çizimi + eklemler; bükme: her nokta kendi ekleminin çevresinde, iki kemiğin arasındaki açıyla döner (incelmez, yırtılmaz)"""
    SIK = 3                                      # kaynak bu kadar sık örneklenir (dışa bükülen yerde delik kalmasın)

    def __init__(self, im, cokgen, J, ustyum, r, kes):
        h, w = im.shape[:2]
        # üstte gövdeye karışan yumuşak kenar, altta (karın çizgisinden sonra) keskin kesim: komşu bacaktan parça kalmaz
        yy = np.arange(h, dtype=np.float64)[:, None]
        t = yum(kes - 22, kes + 6, yy)
        sert = maske((h, w), cokgen, 1.3)
        yumsak = maske((h, w), cokgen, ustyum)
        self.J = J = [P(*j) for j in J]          # A B C D T
        self.L = [np.linalg.norm(J[i + 1] - J[i]) for i in range(4)]
        al = im[..., 3]
        # 5. kanal: üst kısmın gövdeye karışmayan özü (yalnız karışan kenar gövdenin dışında kırpılır)
        oz = yum(0.7, 1.0, yumsak) * (1 - t) + sert * t
        yak = np.dstack([im * (yumsak * (1 - t) + sert * t)[..., None], al * oz])
        ust_ = yum(J[0][1] - 6, J[0][1] + 12, yy)     # uzak bacağın üstü gövdenin içinde biter (sırttan taşmaz)
        uzk = np.dstack([im * (sert * ust_)[..., None], al * sert * ust_])
        ys, xs = np.where(sert > 0.01)
        self.k0 = (max(0, xs.min() - 14), max(0, ys.min() - 14), min(w, xs.max() + 15), min(h, ys.max() + 15))
        x0, y0, x1, y1 = self.k0
        n = self.SIK
        qy, qx = np.mgrid[0:(y1 - y0) * n, 0:(x1 - x0) * n].astype(np.float64)
        self.px = ((qx + 0.5) / n - 0.5 + x0).ravel()
        self.py = ((qy + 0.5) / n - 0.5 + y0).ravel()
        self.ren = []
        for kay in (yak, uzk):
            b = cv2.resize(kay[y0:y1, x0:x1].astype(np.float32), None, fx=n, fy=n, interpolation=cv2.INTER_CUBIC)
            b = np.clip(b, 0, 1).reshape(-1, 5)
            b[:, :3] = np.minimum(b[:, :3], b[:, 3:4])
            self.ren.append(b)
        self.t = []
        for k in range(3):
            o, e, u = J[k], J[k + 1], J[k + 2]
            v = birim(birim(e - o) + birim(u - e))
            self.t.append(yum(-r[k], r[k], (self.px - e[0]) * v[0] + (self.py - e[1]) * v[1]))
        self.t[1] = self.t[1] * (self.t[0] >= 0.999)
        self.t[2] = self.t[2] * (self.t[1] >= 0.999)

    def ciz(self, boy, E, uzak=False, carp=1.0):
        """E: yeni eklem yerleri (A B C D T); çıktı boyunda ön çarpımlı RGBA + öz kanalı"""
        J = self.J
        ac = [aci(E[k + 1] - E[k]) - aci(J[k + 1] - J[k]) for k in range(4)]
        ac = [(a + np.pi) % (2 * np.pi) - np.pi for a in ac]
        for k in range(1, 4):                    # komşu kemikler arasında kısa yoldan dön
            ac[k] = ac[k - 1] + ((ac[k] - ac[k - 1] + np.pi) % (2 * np.pi) - np.pi)
        aa = np.full(self.px.shape, ac[0])
        ex, ey = np.full(self.px.shape, J[0][0]), np.full(self.px.shape, J[0][1])
        fx, fy = np.full(self.px.shape, E[0][0]), np.full(self.px.shape, E[0][1])
        for k in range(3):
            m = self.t[k] > 0
            aa = np.where(m, ac[k] + self.t[k] * (ac[k + 1] - ac[k]), aa)
            ex, ey = np.where(m, J[k + 1][0], ex), np.where(m, J[k + 1][1], ey)
            fx, fy = np.where(m, E[k + 1][0], fx), np.where(m, E[k + 1][1], fy)
        c, s = np.cos(aa), np.sin(aa)
        dx, dy = self.px - ex, self.py - ey
        X = fx + dx * c - dy * s
        Y = fy + dx * s + dy * c
        ren = self.ren[1 if uzak else 0]
        ic = (X > 1) & (Y > 1) & (X < boy[1] - 2) & (Y < boy[0] - 2) & (ren[:, 3] > 0.004)
        N = boy[0] * boy[1]
        kat = np.zeros((N, 5))
        # alt parça (bilekten aşağısı) üst parçanın önüne ayrı serilir: kıvrılınca birbirine karışmaz
        for m in (ic & (self.t[1] <= 0.6), ic & (self.t[1] >= 0.4)):
            x, y, r = X[m], Y[m], ren[m]
            ix, iy = np.floor(x).astype(np.int64), np.floor(y).astype(np.int64)
            gx, gy = x - ix, y - iy
            W = np.zeros(N)
            T = np.zeros((N, 5))
            for ox, oy, w in ((0, 0, (1 - gx) * (1 - gy)), (1, 0, gx * (1 - gy)), (0, 1, (1 - gx) * gy), (1, 1, gx * gy)):
                q = (iy + oy) * boy[1] + ix + ox
                W += np.bincount(q, w, N)
                for c in range(5):
                    T[:, c] += np.bincount(q, w * r[:, c], N)
            # seyrek düşen yer (dışa bükülen) doldurulur, çizimin kendi kenarı ise yumuşak kalır
            o = T / np.maximum(W, self.SIK * self.SIK * 0.45)[:, None]
            kat = o + kat * (1 - o[:, 3:4])
        kat[:, :3] *= carp
        return kat.reshape(boy + (5,))


def ust(alt, us):
    return us + alt * (1 - us[..., 3:])


# ---------------------------------------------------------------- hayvanlar
# govde: çizim; sil: gövdeden silinen bölge (eski bacaklar); on/arka: yakın bacağın kaynağı, çokgeni, eklemleri (A B C D T), yumuşaklığı
# yer: A noktasının gövdedeki yeri; zemin: ayak ucunun bastığı y; ofs: ayağın A'ya göre orta yeri; uzak: uzak bacağın kayması
# E: yerdeki adım (birim), beta: ayağın yerde kaldığı süre payı, faz: ayağın yere değdiği an (arka yakın 0)
GEYIK = {
    "govde": "deer_walk0", "kes": 300, "kes2": {"on": 316, "arka": 330}, "bas": [(285, 235), 1.6, (300, 170)], "kuyruk": [(40, 205), 3.0, 30],
    "sil": [(-9, 286), (36, 292), (52, 306), (70, 312), (100, 306), (112, 302), (130, 312), (200, 316), (225, 318), (250, 312), (272, 300), (290, 288), (440, 288), (440, 500), (-9, 500)],
    "on": ["deer_walk0", [(196, 214), (266, 214), (262, 285), (243, 314), (243, 392), (237, 420), (237, 452), (250, 468), (254, 486), (203, 486), (205, 400), (190, 322), (184, 270)],
           [(246, 206), (226, 300), (229, 372), (227, 441), (235, 475)], 9],
    "arka": ["deer_walk2", [(66, 214), (152, 214), (154, 300), (112, 345), (100, 385), (101, 430), (128, 494), (76, 494), (77, 450), (68, 398), (63, 368), (85, 322), (74, 290), (60, 250)],
             [(97, 222), (126, 305), (73, 368), (90, 446), (106, 486)], 10],
    "yer": {"on": (246, 206), "arka": (68, 211)}, "zemin": {"on": 474, "arka": 474}, "ofs": {"on": 6, "arka": -6}, "uzak": (12, -17), "koyu": 0.74, "r": [14, 12, 8],
    "E": 14.0, "beta": 0.57, "kaldir": (1.75, 1.35), "bob": 0.3,
}
KECI = {
    "dur": True,
    "govde": "goat_walk1", "kes": 262, "kes2": {"on": 222, "arka": 200}, "bas": [(235, 200), 1.8, (270, 160)], "kuyruk": [(14, 150), 0.0, 20],
    "sil": [(-9, 240), (10, 256), (28, 272), (48, 282), (68, 270), (84, 258), (110, 262), (138, 272), (160, 282), (190, 280), (215, 280), (238, 282), (254, 262), (300, 285), (300, 430), (-9, 430)],
    "on": ["goat_graze", [(150, 110), (245, 110), (245, 170), (206, 208), (199, 240), (181, 285), (181, 322), (190, 358), (141, 358), (141, 318), (146, 296), (155, 268), (155, 216), (146, 180)],
           [(200, 118), (180, 206), (170, 268), (163, 316), (172, 351)], 10],
    "arka": ["goat_graze", [(24, 58), (125, 58), (128, 160), (97, 182), (76, 216), (68, 240), (80, 290), (98, 322), (102, 346), (57, 346), (56, 306), (51, 284), (45, 250), (41, 226), (36, 204), (28, 160)],
             [(78, 80), (98, 160), (50, 212), (69, 300), (88, 339)], 9],
    "olc": {"on": 0.95, "arka": 0.92},
    "yer": {"on": (212, 180), "arka": (62, 152)}, "zemin": {"on": 402, "arka": 392}, "ofs": {"on": -14, "arka": 0}, "uzak": (12, -15), "koyu": 0.74, "r": [13, 11, 8],
    "E": 11.5, "beta": 0.58, "kaldir": (1.5, 1.2), "bob": 0.28,
}
KOYUN = {
    "dur": True,
    "govde": "sheep_walk1", "kes": 172, "kes2": {"on": 212, "arka": 192}, "bas": [(235, 110), 2.0, (285, 120)], "kuyruk": [(14, 150), 0.0, 20],
    "sil": [(-9, 166), (26, 166), (42, 177), (66, 181), (82, 176), (104, 168), (130, 163), (160, 164), (176, 182), (196, 191), (214, 187), (238, 182), (254, 168), (262, 202), (300, 212), (300, 300), (-9, 300)],
    "on": ["sheep_graze", [(136, 120), (200, 120), (198, 205), (180, 224), (171, 255), (166, 285), (178, 320), (139, 320), (136, 292), (146, 255), (143, 225), (133, 200)],
           [(166, 126), (166, 205), (159, 252), (151, 284), (163, 317)], 9],
    "arka": ["sheep_graze", [(18, 100), (92, 100), (92, 168), (62, 197), (55, 215), (47, 250), (50, 268), (60, 299), (24, 301), (22, 275), (26, 240), (24, 205), (16, 180)],
             [(50, 104), (60, 164), (39, 206), (35, 262), (48, 297)], 9],
    "yer": {"on": (216, 98), "arka": (56, 82)}, "zemin": {"on": 288, "arka": 276}, "ofs": {"on": -4, "arka": 0}, "uzak": (12, -14), "koyu": 0.76, "r": [11, 9, 7],
    "E": 9.6, "beta": 0.58, "kaldir": (1.3, 1.1), "bob": 0.25,
}
KURT = {
    "dur": True,
    "govde": "wolf_walk1", "kes": 150, "kes2": {"on": 136, "arka": 134}, "bas": [(300, 90), 1.6, (350, 110)], "kuyruk": [(86, 100), 5.0, 40],
    "sil": [(87, 128), (98, 140), (112, 152), (130, 158), (148, 140), (161, 122), (178, 130), (200, 140), (216, 153), (240, 158), (276, 159), (312, 159), (322, 178), (340, 202), (376, 215), (376, 290), (50, 290), (50, 205), (60, 178), (74, 156)],
    "on": ["wolf_run0", [(222, 90), (300, 62), (318, 128), (286, 156), (254, 166), (239, 186), (227, 215), (226, 240), (249, 260), (249, 280), (201, 280), (202, 230), (209, 190), (213, 148)],
           [(262, 78), (232, 150), (216, 206), (213, 246), (236, 268)], 10],
    "arka": ["wolf_run0", [(98, 74), (188, 62), (192, 138), (166, 160), (132, 184), (109, 206), (113, 219), (153, 245), (155, 268), (108, 268), (84, 236), (67, 212), (94, 182), (100, 160), (88, 118)],
             [(140, 74), (166, 146), (88, 212), (114, 250), (142, 263)], 10],
    "yer": {"on": (246, 72), "arka": (120, 72)}, "zemin": {"on": 272, "arka": 266}, "ofs": {"on": -10, "arka": -12}, "uzak": (13, -13), "koyu": 0.74, "r": [12, 10, 7],
    "E": 10.0, "beta": 0.44, "kaldir": (1.5, 1.2), "bob": 0.4, "faz": (0.0, 0.5, 0.5, 0.0),
}
KURT_KOS = {
    "govde": "wolf_run3", "dur": False, "kes": 146, "bas": [(340, 90), 0.0, (380, 100)], "kuyruk": [(108, 85), 7.0, 50],
    "sil": [(97, 140), (120, 158), (150, 163), (176, 150), (202, 134), (240, 150), (284, 158), (312, 164), (340, 158), (364, 146), (380, 134), (396, 152), (420, 162), (480, 178), (480, 290), (-9, 290), (-9, 190), (56, 140)],
    "yer": {"on": (322, 84), "arka": (140, 88)}, "zemin": {"on": 274, "arka": 274}, "ofs": {"on": -6, "arka": -4}, "uzak": (12, -11),
    "E": 14.0, "beta": 0.30, "kaldir": (3.0, 2.6), "bob": 0.55, "faz": (0.0, 0.10, 0.56, 0.45), "kos": (3.5, 20, 10), "kare": 10,
}
KOPEK_KOS = {
    "govde": "dog_run3", "kes": 142, "kes2": {"on": 158, "arka": 150}, "bas": [(320, 80), 0.0, (360, 90)], "kuyruk": [(104, 62), 8.0, 50],
    "sil": [(90, 106), (99, 132), (120, 148), (150, 147), (176, 129), (215, 142), (262, 152), (286, 162), (310, 156), (334, 134), (350, 152), (430, 172), (430, 280), (-9, 280), (-9, 150), (50, 100)],
    "on": ["dog_run3", [(258, 92), (322, 72), (326, 126), (316, 152), (330, 172), (352, 198), (374, 222), (402, 238), (406, 264), (366, 264), (338, 236), (308, 206), (274, 172), (260, 140)],
           [(290, 86), (284, 152), (340, 204), (362, 230), (390, 253)], 9],
    "arka": ["dog_run3", [(96, 62), (176, 62), (184, 118), (160, 146), (114, 160), (98, 180), (88, 206), (84, 236), (44, 236), (45, 210), (60, 190), (69, 160), (75, 143), (94, 130)],
             [(128, 76), (146, 130), (82, 152), (66, 204), (62, 230)], 9],
    "yer": {"on": (290, 86), "arka": (128, 76)}, "zemin": {"on": 264, "arka": 260}, "ofs": {"on": -8, "arka": -4}, "uzak": (12, -11), "koyu": 0.74, "r": [11, 9, 7],
    "taban": {"on": 24, "arka": 24},
    "E": 12.5, "beta": 0.30, "kaldir": (2.6, 2.3), "bob": 0.5, "faz": (0.0, 0.10, 0.56, 0.45), "kos": (3.5, 18, 9), "kare": 10,
}
H = {
    "deer_walk": GEYIK, "goat_walk": KECI, "sheep_walk": KOYUN, "wolf_walk": KURT, "wolf_eye": dict(KURT, govde="wolf_eye1"),
    "wolf_run": dict(KURT, **KURT_KOS), "dog_run": KOPEK_KOS,
}


def bacak_poz(b, A, t, h, w, zemin, S):
    """bir bacağın t anındaki (0 = yere değdiği an) eklem yerleri. S: yerdeki adım (4 kat piksel)"""
    on = w == "on"
    be = h["beta"]
    kal = h["kaldir"][0 if on else 1] * KAT
    J, L = b.J, b.L
    kos = "kos" in h
    if t < be:                                   # yerde: gövdeyle aynı hızda geri kayar
        s = t / be
        x = S / 2 - S * s
        y = 0.0
        el = yum(0.8, 1.0, s) * 0.42             # son anda topuk kalkar
    else:                                        # havada: öne savrulur (hız uçlarda yerdekiyle aynı)
        s = (t - be) / (1 - be)
        m = -S * (1 - be) / be
        x = (2 * s ** 3 - 3 * s ** 2 + 1) * -S / 2 + (s ** 3 - 2 * s ** 2 + s) * m + (-2 * s ** 3 + 3 * s ** 2) * S / 2 + (s ** 3 - s ** 2) * m
        y = -kal * np.sin(np.pi * s ** 0.85) ** 1.25
        el = 0.42 * (1 - yum(0, 0.3, s)) + (1.05 if on else 0.6) * (1.25 if kos else 1.0) * np.sin(np.pi * min(1, s * 1.12)) ** 1.5 * (1 - yum(0.75, 1, s))
    ofs = h["ofs"][w]
    yer = P(A[0] + ofs + x, zemin + y)           # ayak ucu
    uc0 = J[4] - J[3]
    if "taban" in h:
        g = np.radians(h["taban"][w])
        uc0 = P(np.cos(g), np.sin(g)) * L[3]
    uc = don(uc0, el)
    D = yer - uc
    # üst kemik ayağın yönünü bir ölçüde izler, savrulurken biraz öne çekilir
    ayak = aci(D - A) - aci(P(ofs, zemin - A[1]) - uc0)
    a1 = aci(J[1] - J[0]) + ayak * (0.62 if on else 0.7) - (0.1 if on else 0.06) * (np.sin(np.pi * (t - be) / (1 - be)) if t >= be else 0)
    B = A + P(np.cos(a1), np.sin(a1)) * L[0]
    C, D2 = iki_kemik(B, D, L[1], L[2], 1 if on else -1)
    return [A, B, C, D2, D2 + uc]


def uret(kok, ad, h, kareler=None):
    g, v = oku(kok, h["govde"])
    gh, gw = g.shape[:2]
    boy = (gh + PAY * 2, gw + PAY * 2)
    k = P(PAY, PAY)
    G = np.zeros(boy + (4,))
    G[PAY:PAY + gh, PAY:PAY + gw] = g * (1 - maske((gh, gw), h["sil"], 2.0))[..., None]
    kay = {}
    for w in ("on", "arka"):
        ad2, cok, J, y = h[w]
        im = g if ad2 == h["govde"] else oku(kok, ad2)[0]
        o = h.get("olc", {}).get(w, 1.0)
        if o != 1.0:
            im = cv2.resize(im, None, fx=o, fy=o, interpolation=cv2.INTER_AREA)
        kay[w] = Bacak(im, np.array(cok, dtype=np.float64) * o, np.array(J, dtype=np.float64) * o, y, h["r"], h["kes2"][w] * o)
    S = h["E"] * KAT
    yy, xx = np.mgrid[0:boy[0], 0:boy[1]].astype(np.float64)
    bp, ba, bq = h["bas"]
    bp = P(*bp) + k
    bq = P(*bq) + k
    n = birim(bq - bp)
    bw = yum(0, np.linalg.norm(bq - bp), (xx - bp[0]) * n[0] + (yy - bp[1]) * n[1])
    kp, ka, kr = h["kuyruk"]
    kp = P(*kp) + k
    kw = yum(0, kr, kp[0] - xx)
    kos = h.get("kos")
    hx, ox = h["yer"]["arka"][0] + k[0], h["yer"]["on"][0] + k[0]
    mer = P((hx + ox) / 2, (h["yer"]["on"][1] + h["yer"]["arka"][1]) / 2 + k[1])
    faz = h.get("faz", (0.0, 0.5, 0.25, 0.75))          # arka yakın, arka uzak, ön yakın, ön uzak
    out = []
    N = h.get("kare", 12)
    for q in (list(range(N)) + ([-1] if h.get("dur") else []) if kareler is None else kareler):
        dur = q < 0
        f = 0.31 if dur else q / N
        egim, top = 0.0, 0.0
        if kos:                                  # koşu: iki uçuş (gerilme ve toplanma), burun bir kalkıp bir iner, bel yaylanır
            dy = -h["bob"] * KAT * np.cos(4 * np.pi * (f - 0.40))
            egim = -np.radians(kos[0]) * np.cos(2 * np.pi * (f - 0.20))
            top = 0.5 + 0.5 * np.cos(2 * np.pi * (f - 0.90))
        else:
            dy = 0.0 if dur else h["bob"] * KAT * np.cos(4 * np.pi * (f - 0.06))

        def govde_nokta(p):
            """dinlenik gövdedeki nokta bu karede nerede"""
            if kos:
                u = np.clip((p[0] - hx) / (ox - hx), 0, 1)
                p = P(p[0] + kos[1] * top * (1 - u), p[1] - kos[2] * top * np.sin(np.pi * u) + kos[2] * 0.35 * top * (1 - u))
            return mer + don(p - mer, egim) + P(0, dy)
        # gövdenin ters eşlemesi (ekrandaki nokta → çizimdeki nokta)
        c, s = np.cos(-egim), np.sin(-egim)
        rx, ry = xx - mer[0], yy - dy - mer[1]
        x2, y2 = mer[0] + rx * c - ry * s, mer[1] + rx * s + ry * c
        if kos:
            for _ in range(2):
                if _ == 0:
                    x3 = x2
                u = np.clip((x3 - hx) / (ox - hx), 0, 1)
                x3 = x2 - kos[1] * top * (1 - u)
            u = np.clip((x3 - hx) / (ox - hx), 0, 1)
            y2 = y2 + kos[2] * top * np.sin(np.pi * u) - kos[2] * 0.35 * top * (1 - u)
            x2 = x3
        th = np.radians(ba) * np.sin(4 * np.pi * (f + 0.05)) * bw - egim * 0.7 * bw
        tk = np.radians(ka) * np.sin(2 * np.pi * f) * kw
        for (mp, a) in ((bp, th), (kp, tk)):
            c, s = np.cos(-a), np.sin(-a)
            rx, ry = x2 - mp[0], y2 - mp[1]
            x2, y2 = mp[0] + rx * c - ry * s, mp[1] + rx * s + ry * c
        gg = np.clip(cv2.remap(G, x2.astype(np.float32), y2.astype(np.float32), cv2.INTER_CUBIC), 0, 1)
        gg[..., :3] = np.minimum(gg[..., :3], gg[..., 3:])
        sira = []
        for w, uz, fz in (("arka", 0, faz[0]), ("arka", 1, faz[1]), ("on", 0, faz[2]), ("on", 1, faz[3])):
            t = (f - fz) % 1.0
            A = govde_nokta(P(*h["yer"][w]) + k) + (P(*h["uzak"]) if uz else 0)
            zem = h["zemin"][w] + k[1] + (h["uzak"][1] if uz else 0)
            if dur:                              # ayaklar birbirinin yanında ama üst üste değil
                poz = bacak_poz(kay[w], A, h["beta"] / 2, dict(h, ofs={w: h["ofs"][w] + (14 if uz else -6)}), w, zem, 0.0)
            else:
                poz = bacak_poz(kay[w], A, t, h, w, zem, S)
            c = kay[w].ciz(boy, poz, uz, h["koyu"] if uz else 1.0)
            a5, oz = c[..., 3], np.minimum(c[..., 4], c[..., 3])
            if not uz:                           # gövdeye karışan yumuşak kenar gövdenin dışına taşmaz
                hed = oz + (a5 - oz) * gg[..., 3]
                c = c * (hed / np.maximum(a5, 1e-6))[..., None]
            sira.append((uz, c[..., :4]))
        kat = np.zeros(boy + (4,))
        for uz, c in sira:
            if uz:
                kat = ust(kat, c)
        kat = ust(kat, gg)
        for uz, c in sira:
            if not uz:
                kat = ust(kat, c)
        out.append(kat)
    return out, v, k


def main():
    kok, cik = sys.argv[1:3]
    hizli = "--hizli" in sys.argv                 # yalnız dört kare: ayar denemesi
    sec = [a for a in sys.argv[3:] if a[0] != "-"] or list(H)
    os.makedirs(cik, exist_ok=True)
    for ad in sec:
        h = H[ad]
        N = h.get("kare", 12)
        kareler, v, k = uret(kok, ad, h, [round(N * q / 4) for q in range(4)] if hizli else None)
        # ortak kutu: bütün kareler aynı boyda, tutunma noktası aynı yerde (titremesin)
        a = np.max([c[..., 3] for c in kareler], 0) > 0.02
        ys = np.where(a.any(1))[0]
        xs = np.where(a.any(0))[0]
        x0, x1, y0, y1 = max(0, xs[0] - 4), xs[-1] + 5, max(0, ys[0] - 4), ys[-1] + 5
        ol = CIKIS / KAT
        tw, th = int(np.ceil((x1 - x0) * ol)), int(np.ceil((y1 - y0) * ol))
        # tutunma: x iki ayağın ortası, y yakın ayakların bastığı yer
        ax = ((h["yer"]["on"][0] + h["ofs"]["on"] + h["yer"]["arka"][0] + h["ofs"]["arka"]) / 2 + k[0] - x0) * ol
        ay = ((h["zemin"]["on"] + h["zemin"]["arka"]) / 2 + k[1] - y0) * ol - 0.47 * CIKIS
        for i, c in enumerate(kareler):
            c = cv2.resize(c[y0:y1, x0:x1], (tw, th), interpolation=cv2.INTER_AREA)
            al = c[..., 3:]
            rgb = np.where(al > 0.004, c[..., :3] / np.maximum(al, 0.004), 0)
            o = (np.clip(np.dstack([rgb, al]), 0, 1) * 255 + 0.5).astype(np.uint8)
            Image.fromarray(o, "RGBA").save(os.path.join(cik, ad + (str(i) if hizli or i < N else "_dur") + ".png"))
        bil = {"kare": N, "ax": round(float(ax), 1), "ay": round(float(ay), 1), "k": CIKIS, "yol": round(h["E"] / h["beta"], 1)}
        json.dump(bil, open(os.path.join(cik, ad + ".json"), "w"))
        print(ad, bil, (tw, th), flush=True)


if __name__ == "__main__":
    main()
