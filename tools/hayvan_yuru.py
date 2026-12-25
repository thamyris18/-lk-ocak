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
# --- kalın postlular: "alt" bacak gövdenin tüylerinin altından çıkar (üstü saçakla örtülür)
BIZON = {
    "dur": True, "alt": ("on",),
    "govde": "bison_walk0", "kes2": {"on": 470, "arka": 380}, "bas": [(560, 200), 1.2, (680, 280)], "kuyruk": [(88, 150), 3.0, 40],
    "sil": [(82, 335), (88, 372), (62, 392), (45, 412), (-9, 420), (-9, 730), (900, 730), (900, 610), (690, 610), (655, 520), (640, 488), (600, 498), (575, 505), (548, 545), (520, 566), (490, 560), (462, 540), (440, 512), (410, 498), (378, 452), (332, 428), (280, 418), (235, 392), (210, 386), (180, 395), (150, 405), (120, 400)],
    "on": ["bison_graze", [(400, 400), (495, 400), (484, 490), (467, 560), (470, 600), (507, 640), (507, 674), (403, 674), (399, 600), (408, 540), (395, 480)],
           [(450, 330), (445, 455), (433, 540), (430, 610), (462, 662)], 6],
    "arka": ["bison_graze", [(60, 200), (205, 200), (192, 350), (166, 402), (131, 450), (113, 510), (109, 570), (119, 605), (142, 660), (46, 660), (41, 585), (57, 520), (57, 460), (45, 412), (62, 380), (58, 300)],
             [(120, 215), (150, 330), (62, 425), (75, 585), (100, 645)], 10],
    "olc": {"on": 1.08, "arka": 1.0},
    "yer": {"on": (505, 345), "arka": (150, 246)}, "zemin": {"on": 690, "arka": 662}, "ofs": {"on": 0, "arka": -14}, "uzak": (34, -24), "koyu": 0.70, "r": [16, 12, 9],
    "E": 20.0, "beta": 0.60, "kaldir": (1.9, 1.5), "bob": 0.3,
}
AT = {
    "dur": True,
    "govde": "horse_walk0", "kes2": {"on": 330, "arka": 300}, "bas": [(560, 170), 2.0, (680, 210)], "kuyruk": [(112, 110), 5.0, 40],
    "sil": [(108, 300), (90, 330), (72, 352), (55, 402), (-9, 420), (-9, 690), (830, 690), (830, 470), (650, 470), (610, 380), (572, 352), (545, 344), (500, 346), (445, 342), (400, 337), (350, 331), (300, 319), (262, 300), (232, 284), (205, 300), (170, 318), (135, 318)],
    "on": ["horse_graze", [(330, 190), (440, 190), (436, 300), (421, 345), (413, 400), (406, 450), (399, 520), (406, 570), (422, 627), (324, 627), (320, 530), (343, 470), (343, 400), (350, 360), (338, 310), (325, 250)],
           [(395, 200), (385, 325), (380, 435), (362, 545), (388, 614)], 12],
    "arka": ["horse_graze", [(72, 130), (222, 150), (208, 262), (186, 320), (156, 370), (141, 430), (133, 500), (141, 545), (160, 594), (77, 594), (69, 510), (79, 440), (81, 390), (71, 348), (86, 322), (94, 290), (91, 220)],
             [(135, 150), (176, 262), (98, 365), (108, 505), (122, 580)], 12],
    "olc": {"on": 1.08, "arka": 1.05},
    "yer": {"on": (505, 218), "arka": (180, 170)}, "zemin": {"on": 640, "arka": 612}, "ofs": {"on": -8, "arka": -20}, "uzak": (20, -22), "koyu": 0.74, "r": [15, 12, 9],
    "E": 19.0, "beta": 0.58, "kaldir": (2.2, 1.7), "bob": 0.35,
}
REN = {
    "dur": True,
    "govde": "rein_walk0", "kes2": {"on": 285, "arka": 250}, "bas": [(500, 270), 1.8, (570, 260)], "kuyruk": [(70, 240), 0.0, 20],
    "sil": [(-9, 300), (60, 300), (86, 312), (104, 345), (135, 365), (170, 372), (214, 368), (230, 366), (280, 384), (340, 392), (365, 396), (395, 402), (430, 404), (455, 398), (480, 396), (505, 400), (560, 420), (720, 420), (720, 640), (-9, 640)],
    "on": ["rein_graze", [(225, 150), (340, 150), (337, 260), (323, 310), (326, 360), (323, 410), (313, 450), (327, 490), (350, 532), (270, 532), (266, 470), (279, 430), (271, 370), (259, 320), (240, 270), (222, 210)],
           [(290, 165), (285, 270), (300, 370), (290, 468), (314, 518)], 11],
    "arka": ["rein_graze", [(30, 130), (155, 130), (142, 230), (114, 262), (77, 320), (64, 380), (58, 430), (66, 470), (86, 512), (9, 512), (5, 445), (14, 390), (9, 320), (27, 270), (28, 200)],
             [(80, 140), (106, 225), (30, 325), (38, 452), (54, 498)], 11],
    "olc": {"on": 1.05, "arka": 1.05},
    "yer": {"on": (405, 248), "arka": (138, 225)}, "zemin": {"on": 606, "arka": 592}, "ofs": {"on": 6, "arka": -22}, "uzak": (16, -18), "koyu": 0.74, "r": [14, 11, 8],
    "E": 15.5, "beta": 0.57, "kaldir": (1.9, 1.5), "bob": 0.3,
}
DEV_GEYIK = {
    "dur": True,
    "govde": "mega_walk0", "kes2": {"on": 480, "arka": 440}, "bas": [(640, 390), 1.6, (730, 360)], "kuyruk": [(120, 345), 1.6, 34],
    "sil": [(-9, 479), (74, 476), (98, 522), (126, 547), (168, 547), (210, 535), (237, 539), (310, 558), (368, 574), (432, 585), (463, 598), (498, 592), (526, 572), (554, 553), (580, 545), (620, 560), (980, 575), (980, 890), (-9, 890)],
    "on": ["mega_graze", [(300, 300), (455, 300), (443, 440), (427, 520), (422, 580), (414, 640), (414, 690), (442, 725), (474, 770), (378, 770), (368, 705), (375, 640), (361, 580), (344, 520), (317, 450), (298, 390)],
           [(375, 320), (372, 470), (392, 590), (388, 700), (424, 752)], 13],
    "arka": ["mega_graze", [(52, 270), (205, 270), (187, 420), (162, 470), (122, 505), (87, 545), (74, 600), (64, 660), (68, 705), (97, 764), (1, 764), (0, 690), (17, 630), (27, 570), (19, 515), (47, 480), (59, 420), (49, 350)],
             [(115, 280), (142, 420), (38, 520), (38, 690), (60, 748)], 13],
    "olc": {"on": 1.0, "arka": 1.05},
    "yer": {"on": (498, 412), "arka": (166, 343)}, "zemin": {"on": 852, "arka": 834}, "ofs": {"on": 4, "arka": -24}, "uzak": (20, -24), "koyu": 0.74, "r": [16, 13, 10],
    "E": 20.0, "beta": 0.57, "kaldir": (2.3, 1.8), "bob": 0.35,
}
DOMUZ = {
    "dur": True,
    "govde": "boar_walk1", "kes2": {"on": 215, "arka": 190}, "bas": [(230, 150), 2.0, (290, 180)], "kuyruk": [(46, 100), 6.0, 30],
    "sil": [(-9, 150), (46, 150), (62, 172), (76, 190), (100, 196), (128, 188), (150, 199), (190, 217), (226, 221), (246, 222), (259, 238), (278, 259), (297, 281), (315, 296), (331, 308), (352, 310), (390, 312), (390, 420), (-9, 420)],
    "on": ["boar_graze", [(140, 100), (228, 100), (217, 190), (208, 235), (204, 270), (207, 295), (221, 332), (177, 332), (172, 290), (177, 262), (171, 235), (157, 205), (143, 165)],
           [(185, 130), (185, 205), (190, 248), (188, 290), (202, 320)], 8],
    "arka": ["boar_graze", [(33, 60), (112, 60), (106, 120), (99, 178), (81, 205), (63, 222), (57, 245), (55, 275), (63, 310), (18, 310), (16, 270), (25, 240), (23, 216), (35, 180), (34, 120)],
             [(68, 88), (80, 155), (36, 222), (32, 272), (46, 300)], 8],
    "olc": {"on": 1.05, "arka": 1.05},
    "yer": {"on": (186, 124), "arka": (88, 92)}, "zemin": {"on": 320, "arka": 302}, "ofs": {"on": 0, "arka": -14}, "uzak": (20, -14), "koyu": 0.72, "r": [9, 7, 6],
    "E": 10.5, "beta": 0.57, "kaldir": (1.5, 1.2), "bob": 0.3,
}
DAG_KECISI = {
    "dur": True,
    "govde": "ibex_walk0", "kes2": {"on": 440, "arka": 415}, "bas": [(370, 280), 1.4, (420, 260)], "kuyruk": [(56, 290), 4.0, 20],
    "sil": [(-9, 365), (40, 365), (52, 388), (80, 398), (110, 400), (131, 392), (150, 398), (175, 405), (228, 408), (260, 412), (299, 408), (335, 404), (358, 396), (378, 380), (392, 388), (420, 398), (520, 398), (520, 620), (-9, 620)],
    "on": ["ibex_graze", [(196, 290), (302, 290), (291, 400), (267, 450), (257, 500), (259, 535), (271, 560), (288, 594), (225, 594), (217, 550), (227, 520), (223, 480), (211, 440), (200, 380)],
           [(250, 310), (240, 430), (240, 496), (239, 548), (262, 580)], 10],
    "arka": ["ibex_graze", [(20, 260), (138, 260), (129, 360), (119, 420), (97, 455), (85, 490), (85, 530), (97, 552), (117, 586), (59, 586), (49, 545), (55, 505), (47, 475), (35, 455), (45, 420), (28, 350)],
             [(80, 290), (92, 400), (56, 464), (66, 535), (92, 572)], 10],
    "olc": {"on": 1.06, "arka": 1.0},
    "yer": {"on": (272, 284), "arka": (106, 274)}, "zemin": {"on": 566, "arka": 550}, "ofs": {"on": -6, "arka": -14}, "uzak": (18, -16), "koyu": 0.74, "r": [12, 10, 8],
    "E": 13.0, "beta": 0.58, "kaldir": (1.7, 1.4), "bob": 0.3,
}
TILKI = {
    "dur": True,
    "govde": "fox_walk0", "kes2": {"on": 236, "arka": 205}, "bas": [(400, 130), 1.6, (450, 130)], "kuyruk": [(170, 110), 5.0, 50],
    "sil": [(168, 184), (150, 205), (138, 222), (118, 240), (95, 262), (70, 278), (-9, 284), (-9, 420), (620, 420), (620, 245), (480, 245), (440, 230), (415, 240), (395, 244), (360, 236), (344, 226), (320, 214), (294, 207), (262, 196), (248, 197), (225, 212), (200, 215), (180, 205)],
    "on": ["fox_walk0", [(338, 130), (432, 130), (426, 215), (419, 245), (419, 280), (441, 330), (468, 349), (487, 374), (472, 386), (436, 386), (423, 366), (404, 325), (384, 290), (361, 262), (344, 232)],
           [(394, 165), (370, 238), (424, 322), (437, 360), (472, 377)], 9],
    "arka": ["fox_graze", [(166, 90), (258, 90), (251, 170), (236, 205), (213, 235), (207, 275), (213, 305), (251, 328), (250, 352), (191, 352), (183, 320), (175, 270), (163, 242), (176, 205), (172, 170)],
             [(200, 110), (222, 180), (178, 245), (196, 318), (234, 340)], 9],
    "olc": {"on": 1.0, "arka": 1.06},
    "yer": {"on": (394, 165), "arka": (208, 100)}, "zemin": {"on": 368, "arka": 348}, "ofs": {"on": -8, "arka": -10}, "uzak": (16, -13), "koyu": 0.74, "r": [11, 9, 7],
    "taban": {"on": 18, "arka": 24},
    "E": 10.0, "beta": 0.46, "kaldir": (1.6, 1.3), "bob": 0.4, "faz": (0.0, 0.5, 0.5, 0.0),
}
KUTUP_TILKISI = {
    "dur": True,
    "govde": "afox_walk0", "kes2": {"on": 318, "arka": 300}, "bas": [(420, 130), 1.6, (470, 120)], "kuyruk": [(150, 130), 5.0, 50],
    "sil": [(146, 194), (134, 218), (119, 239), (101, 259), (84, 282), (40, 302), (-9, 302), (-9, 420), (640, 420), (640, 230), (520, 230), (480, 232), (446, 246), (420, 252), (390, 252), (355, 246), (325, 236), (297, 232), (262, 226), (238, 226), (226, 240), (200, 250), (172, 240)],
    "on": ["afox_graze", [(286, 215), (398, 215), (386, 300), (379, 345), (377, 400), (399, 425), (399, 456), (337, 456), (333, 410), (329, 360), (317, 330), (300, 290)],
           [(350, 240), (342, 318), (352, 382), (352, 424), (386, 444)], 10],
    "arka": ["afox_graze", [(118, 180), (214, 180), (207, 280), (197, 320), (179, 355), (177, 400), (201, 418), (201, 448), (135, 448), (133, 390), (133, 350), (139, 330), (134, 296), (122, 240)],
             [(160, 205), (182, 290), (146, 350), (152, 412), (186, 434)], 10],
    "yer": {"on": (396, 170), "arka": (186, 137)}, "zemin": {"on": 372, "arka": 362}, "ofs": {"on": 0, "arka": -8}, "uzak": (16, -13), "koyu": 0.80, "r": [11, 9, 7],
    "E": 10.0, "beta": 0.46, "kaldir": (1.6, 1.3), "bob": 0.4, "faz": (0.0, 0.5, 0.5, 0.0),
}
AYI = {
    "dur": True,
    "govde": "bear_walk2", "kes2": {"on": 400, "arka": 370}, "bas": [(520, 200), 1.6, (610, 230)], "kuyruk": [(60, 200), 0.0, 20],
    "sil": [(-9, 320), (46, 320), (70, 345), (105, 365), (150, 362), (190, 345), (230, 328), (280, 340), (330, 348), (380, 352), (410, 365), (450, 385), (500, 395), (600, 395), (642, 394), (690, 420), (735, 438), (820, 442), (820, 700), (-9, 700)],
    "on": ["bear_walk1", [(322, 110), (475, 110), (472, 300), (452, 380), (427, 430), (420, 480), (420, 525), (457, 560), (457, 607), (328, 607), (316, 560), (322, 500), (318, 420), (320, 330), (318, 220)],
           [(405, 180), (375, 330), (370, 470), (372, 545), (432, 592)], 16],
    "arka": ["bear_walk2", [(56, 160), (240, 160), (238, 300), (226, 342), (190, 367), (130, 387), (105, 410), (102, 450), (110, 500), (100, 514), (30, 514), (-2, 470), (-7, 420), (13, 380), (38, 350), (53, 300), (48, 230)],
             [(150, 190), (172, 310), (52, 385), (36, 445), (86, 492)], 16],
    "yer": {"on": (430, 185), "arka": (150, 190)}, "zemin": {"on": 598, "arka": 512}, "ofs": {"on": -20, "arka": -50}, "uzak": (38, -26), "koyu": 0.72, "bilek": 0.6, "r": [22, 16, 12],
    "taban": {"on": 24, "arka": 30},
    "E": 16.0, "beta": 0.61, "kaldir": (1.7, 1.4), "bob": 0.35,
}
MAMUT = {
    "dur": True,
    "govde": "mam_walk0", "kes2": {"on": 660, "arka": 660}, "bas": [(640, 300), 1.0, (760, 320)], "kuyruk": [(60, 400), 0.0, 20],
    "sil": [(q[0] / 0.85, q[1] / 0.85) for q in ((-9, 470), (38, 470), (60, 505), (85, 530), (120, 545), (160, 560), (195, 548), (230, 570), (270, 575), (310, 572), (350, 585), (385, 578), (420, 575), (460, 590), (500, 600), (540, 590), (570, 560), (600, 525), (650, 497), (684, 476), (690, 520), (703, 560), (722, 592), (736, 620), (752, 660), (758, 690), (735, 690), (726, 715), (732, 745), (765, 757), (1000, 757), (1000, 900), (-9, 900))],
    "on": ["mam_graze0", [(335, 300), (605, 300), (592, 520), (562, 640), (554, 760), (562, 840), (582, 900), (580, 957), (400, 957), (398, 880), (406, 800), (393, 700), (358, 640), (328, 540), (318, 430)],
           [(470, 400), (465, 600), (480, 760), (478, 870), (540, 938)], 22],
    "arka": ["mam_graze0", [(16, 340), (245, 340), (232, 540), (202, 650), (162, 700), (154, 760), (162, 800), (188, 850), (184, 874), (28, 874), (16, 830), (28, 760), (36, 690), (28, 600), (8, 500)],
             [(125, 440), (138, 590), (92, 720), (90, 800), (152, 858)], 20],
    "yer": {"on": (536, 400), "arka": (166, 436)}, "zemin": {"on": 934, "arka": 850}, "ofs": {"on": 10, "arka": -30}, "uzak": (92, -50), "koyu": 0.70, "r": [30, 22, 16], "bilek": 0.3,
    "E": 23.0, "beta": 0.62, "kaldir": (1.7, 1.5), "bob": 0.45,
}
GERGEDAN = {
    "dur": True,
    "govde": "rhino_walk0", "kes2": {"on": 430, "arka": 380}, "bas": [(520, 220), 1.2, (600, 280)], "kuyruk": [(60, 200), 0.0, 20],
    "sil": [(-9, 285), (30, 285), (52, 300), (80, 330), (120, 352), (165, 338), (180, 334), (200, 372), (240, 395), (290, 408), (330, 412), (375, 432), (420, 430), (470, 428), (490, 420), (525, 445), (560, 470), (600, 480), (625, 510), (660, 528), (700, 536), (760, 542), (850, 542), (850, 700), (-9, 700)],
    "on": ["rhino_walk0", [(335, 160), (505, 160), (497, 300), (482, 400), (470, 440), (472, 500), (492, 560), (507, 610), (379, 610), (378, 560), (390, 500), (378, 440), (353, 380), (328, 300)],
           [(420, 220), (420, 380), (430, 480), (436, 555), (480, 597)], 18],
    "arka": ["rhino_walk0", [(58, 160), (220, 160), (212, 280), (196, 340), (160, 372), (116, 382), (96, 400), (86, 440), (83, 482), (40, 488), (-2, 467), (-7, 430), (13, 380), (23, 330), (43, 300), (48, 230)],
             [(140, 200), (160, 310), (52, 375), (40, 432), (68, 474)], 16],
    "yer": {"on": (424, 220), "arka": (150, 200)}, "zemin": {"on": 602, "arka": 488}, "ofs": {"on": 4, "arka": -44}, "uzak": (44, -22), "koyu": 0.72, "r": [22, 16, 12], "bilek": 0.4,
    "taban": {"arka": 40, "on": 43},
    "E": 14.5, "beta": 0.60, "kaldir": (1.4, 1.2), "bob": 0.35,
}
H = {
    "bison_walk": BIZON, "horse_walk": AT, "rein_walk": REN, "mega_walk": DEV_GEYIK, "boar_walk": DOMUZ, "ibex_walk": DAG_KECISI,
    "fox_walk": TILKI, "afox_walk": KUTUP_TILKISI, "bear_walk": AYI, "mam_walk": MAMUT, "rhino_walk": GERGEDAN,
    "deer_walk": GEYIK, "goat_walk": KECI, "sheep_walk": KOYUN, "wolf_walk": KURT, "wolf_eye": dict(KURT, govde="wolf_eye1"),
    "wolf_run": dict(KURT, **KURT_KOS), "dog_run": KOPEK_KOS,
}


ORTA = ("bison_walk", "horse_walk", "rein_walk", "mega_walk", "boar_walk", "ibex_walk", "fox_walk", "afox_walk", "bear_walk", "mam_walk", "rhino_walk")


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
    el *= h.get("bilek", 1.0)                    # ağır hayvanın bileği az kıvrılır (mamut, gergedan, ayı)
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
            alt = w in h.get("alt", ())          # yakın bacak da gövdenin altından çıkar
            c = kay[w].ciz(boy, poz, uz or alt, h["koyu"] if uz else 1.0)
            a5, oz = c[..., 3], np.minimum(c[..., 4], c[..., 3])
            if not uz and not alt:               # gövdeye karışan yumuşak kenar gövdenin dışına taşmaz
                hed = oz + (a5 - oz) * gg[..., 3]
                c = c * (hed / np.maximum(a5, 1e-6))[..., None]
            sira.append((0 if uz else 1 if alt else 2, c[..., :4]))
        kat = np.zeros(boy + (4,))
        for n in range(3):
            if n == 2:
                kat = ust(kat, gg)
            for q, c in sira:
                if q == n:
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
        if ad in ORTA:                           # iri gövdede uzak bacaklar epeyce yanda: dört ayağın ortası
            ax += h["uzak"][0] / 2 * ol
            ay += h["uzak"][1] / 2 * ol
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
