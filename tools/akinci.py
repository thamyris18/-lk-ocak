"""Akıncılar ve reisleri köylüler gibi eklemli çizilir (scripts/rig.gd): bu araç parçalarını hazırlar.
Üç akıncı (pr00–02): köylü parçalarının kömür rengi, kızıl boyalı hâli; pr00'ın başı eski akıncı çiziminden kesilir.
Reis (pr03): tek parça çizimi (rd_chief) baş, gövde ve pelerin, kol, bacak diye ayrılır; altında kalan yerler kendi kürküyle
doldurulur, arkadan görünüşü pelerin kürkünden kurulur. pp_reis_balta: baltası, pp_b_ganimet: yağma çuvalı.
Çalıştır: python3 tools/akinci.py <4 katlık resimler> <çıktı> [--model <realesrgan klasörü>] [--ekle]
  çıktı/<ad>.png + <ad>.a.png (4 kat) → ayrinti_paketle.py --kat4 <çıktı>;  çıktı/dene.png + dene.json: oyuna koymadan bakmak için
  --ekle: 1 katlık hâllerini assets/sayfa/atlas4'e yazar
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
from yon import ACI, gorunus

R = {}          # ad → (4 kat RGBA 0..1 [renk ön çarpımsız], kayıt sonu [ax, ay, boy, …] 1 kat ölçüsüyle)
KOK = ""


def oku(n):
    rgb = np.asarray(Image.open(os.path.join(KOK, n + ".png")).convert("RGB")).astype(np.float32) / 255
    al = np.asarray(Image.open(os.path.join(KOK, n + ".a.png")).convert("L")).astype(np.float32) / 255
    return np.dstack([rgb, al])


def maske(boy, cokgen, yum=1.5):
    m = np.zeros(boy[:2], np.uint8)
    cv2.fillPoly(m, [np.round(np.array(cokgen, np.float32) * 8).astype(np.int32)], 255, cv2.LINE_AA, 3)
    return ndimage.gaussian_filter(m.astype(np.float32) / 255, yum) if yum else m.astype(np.float32) / 255


def adim(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def isik(rgb):
    return rgb @ np.array([0.30, 0.55, 0.15], np.float32)


def gurultu(boy, olcek, toh):
    r = np.random.default_rng(toh).random((boy[0] // olcek + 3, boy[1] // olcek + 3)).astype(np.float32)
    return cv2.resize(r, (boy[1], boy[0]), interpolation=cv2.INTER_CUBIC)


def ten_m(a):
    """ten (0–1): kumaş ve kürkten daha doygun, turuncuya çalan yerler"""
    rgb = a[..., :3]
    mx, mn = rgb.max(-1), rgb.min(-1)
    doy = (mx - mn) / np.maximum(mx, 1e-3)
    h = 60 * (rgb[..., 1] - rgb[..., 2]) / np.maximum(mx - mn, 1e-3)      # kırmızı baskın renklerde ton açısı
    m = adim(0.34, 0.44, doy) * adim(4, 10, h) * (1 - adim(30, 34, h)) * adim(0.16, 0.26, isik(rgb)) * (rgb[..., 0] >= mx - 1e-3)
    return ndimage.gaussian_filter(m.astype(np.float32), 1.6)


def komur(a, renk, guc=1.0, ten=None, disli=True):
    """giysi ve kürk: gölgesi kalır, rengi koyu; diş ve boncuk açık kalır; ten biraz soluk ve kirli"""
    rgb, al = a[..., :3], a[..., 3]
    t = ten_m(a) if ten is None else ten
    L = isik(rgb)
    ic = (al > 0.6) & (t < 0.3)
    hi = np.percentile(L[ic], 88) if ic.sum() > 50 else 0.6
    g = np.clip(L / hi, 0, 1.6) ** 1.12
    yeni = np.clip(g[..., None] * np.array(renk, np.float32) * guc, 0, 1)
    doy = (rgb.max(-1) - rgb.min(-1)) / np.maximum(rgb.max(-1), 1e-3)
    dis = adim(0.66, 0.78, L) * (1 - adim(0.30, 0.45, doy)) * (1.0 if disli else 0.0)
    yeni = yeni * (1 - dis[..., None]) + rgb * np.array([0.93, 0.89, 0.80], np.float32) * dis[..., None]
    soluk = (rgb * 0.80 + L[..., None] * 0.20) * np.array([0.93, 0.89, 0.85], np.float32)
    o = a.copy()
    o[..., :3] = yeni * (1 - t[..., None]) + soluk * t[..., None]
    return o


def kizil(a, cokgen, koru=(), renk=(0.66, 0.11, 0.08), ort=0.88, yum=1.8, toh=3):
    """elle sürülmüş kızıl boya: altındaki gölge sezilir, kenarı ve içi yer yer seyrek"""
    rgb = a[..., :3]
    m = maske(a.shape, cokgen, yum)
    for (x, y, r) in koru:
        yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
        m = m * adim(r - 2, r + 2, np.hypot(xx - x, (yy - y) * 1.25))
    L = isik(rgb)
    hi = np.percentile(L[(m > 0.5) & (a[..., 3] > 0.5)], 75)
    s = 0.45 + 0.62 * np.clip(L / hi, 0, 1.3)
    q = gurultu(a.shape, 7, toh) * 0.6 + gurultu(a.shape, 3, toh + 9) * 0.4
    m = m * ort * (0.72 + 0.28 * adim(0.25, 0.55, q)) * adim(0.05, 0.16, L)
    o = a.copy()
    o[..., :3] = rgb * (1 - m[..., None]) + s[..., None] * np.array(renk, np.float32) * m[..., None]
    return o


def buyult(a, k):
    p = a.copy()
    p[..., :3] *= p[..., 3:]
    b = cv2.resize(p, None, fx=k, fy=k, interpolation=cv2.INTER_LANCZOS4 if k > 1 else cv2.INTER_AREA)
    al = np.clip(b[..., 3], 0, 1)
    rgb = np.clip(b[..., :3] / np.maximum(al, 1e-3)[..., None], 0, 1)
    if k > 1:
        rgb = np.clip(rgb + 0.55 * (rgb - ndimage.gaussian_filter(rgb, (1.6, 1.6, 0))), 0, 1)
    return np.dstack([rgb, al])


def modelle(m, a):
    """tools/buyut.py'deki büyütme: renk ve saydamlık ayrı ayrı 4 kat"""
    rgb = buyut.parcali(m, buyut.doldur(a))
    al = buyut.parcali(m, np.repeat(np.pad(a[..., 3], 6)[..., None], 3, 2)).mean(2)[24:-24, 24:-24]
    return np.dstack([rgb, al]).astype(np.float32)


def cevir(a, derece, ox, oy):
    """(ox, oy) çevresinde döndürür; dönen: resim, yeni eksen"""
    h, w = a.shape[:2]
    d = int(np.hypot(h, w)) + 4
    M = cv2.getRotationMatrix2D((ox, oy), derece, 1.0)
    M[0, 2] += d / 2 - ox + 0
    M[1, 2] += d / 2 - oy + 0
    p = a.copy()
    p[..., :3] *= p[..., 3:]
    b = cv2.warpAffine(p, M, (d, d), flags=cv2.INTER_CUBIC)
    al = np.clip(b[..., 3], 0, 1)
    return np.dstack([np.clip(b[..., :3] / np.maximum(al, 1e-3)[..., None], 0, 1), al]), d / 2, d / 2


def koy(n, a, ek):
    """boş kenarı kırpar, boyu 4'ün katına getirir ve kaydeder. ek: [ax, ay, boy, (omuz x, y …)] 4 kat pikselle"""
    al = a[..., 3]
    ys, xs = np.where(al > 0.02)
    x0, y0 = max(0, xs.min() - 2), max(0, ys.min() - 2)
    x1, y1 = min(a.shape[1], xs.max() + 3), min(a.shape[0], ys.max() + 3)
    c = a[y0:y1, x0:x1]
    c = np.pad(c, ((0, -c.shape[0] % 4), (0, -c.shape[1] % 4), (0, 0)))
    e = [(ek[0] - x0) / 4, (ek[1] - y0) / 4] + ([ek[2] / 4] if len(ek) > 2 else [])
    for q in range(3, len(ek), 2):
        e += [(ek[q] - x0) / 4, (ek[q + 1] - y0) / 4] if q + 1 < len(ek) else [(ek[q] - x0) / 4]
    R[n] = (c, e)


J2 = json.load(open(os.path.join(buyut.KOK, "atlas2.json")))


def kay4(n):
    """köylü parçasının kaydı 4 kat pikselle: [ax, ay, boy, (omuz…)]"""
    v = J2[n]
    e = [v[4] * 4, v[5] * 4, v[7] * 4]
    if "_body" in n:
        e += [q * 4 for q in v[8:]]
    return e


# ---------------------------------------------------------------- akıncılar
ETEK = {"pm04": 96, "pm08": 112, "pm10": 116}        # uylukta eteğin, baldırda çizmenin başladığı satır
CIZME = {"pm04": 118, "pm08": 74, "pm10": 62}


def akinci(no, kay, renk, renk2, bas):
    pre = "pr%02d" % no
    for q in ("body", "uarm", "farm", "thigh", "shin", "bodyf", "bodyb", "thighf", "thighb", "shinf", "shinb"):
        a = oku("%s_%s" % (kay, q))
        h, w = a.shape[:2]
        # ten yalnız çıplak olduğu yerde aranır: kol deliğinde, eteğin altında, çizmenin üstünde (sarı ve kızıl kürk ten sanılmasın)
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
        t = ten_m(a)
        if q == "body":
            e = kay4(kay + "_body")
            t = t * (1 - adim(34, 44, np.hypot(xx - e[3], yy - e[4])))
        elif q[:4] == "body":
            t = np.zeros((h, w), np.float32)
        elif q[:5] == "thigh":
            t = ndimage.gaussian_filter(ndimage.grey_closing(t, 25), 2.0) * adim(ETEK[kay], ETEK[kay] + 14, yy)
            t = adim(0.25, 0.6, t)
        elif q[:4] == "shin":
            t = t * (1 - adim(CIZME[kay] - 6, CIZME[kay] + 4, yy))
        a = komur(a, renk2 if q[:4] in ("shin", "farm") else renk, ten=t, disli=q == "body")      # önden ve arkadan görünüşte diş kolye bozuk çıkıyor
        if q == "uarm":        # pazıda iki kızıl çizgi
            for y in ((0.60, 0.68), (0.74, 0.80)):
                a = kizil(a, [(-5, h * (y[0] + 0.03)), (w * 0.5, h * y[0]), (w + 5, h * (y[0] + 0.03)), (w + 5, h * (y[1] + 0.03)), (w * 0.5, h * y[1]), (-5, h * (y[1] + 0.03))], toh=no * 7 + 1)
        if q == "farm" and no != 0:
            a = kizil(a, [(-5, h * 0.40), (w + 5, h * 0.36), (w + 5, h * 0.44), (-5, h * 0.48)], toh=no * 7 + 2)
        koy(pre + "_" + q, a, kay4("%s_%s" % (kay, q)))
    a, ek = bas()
    koy(pre + "_head", a, ek)


def bas0():
    """eski akıncının başı: yanları kazınmış saç, kızıl bant"""
    a = oku("rd_walk2")
    m = maske(a.shape, [(160, 48), (164, 20), (190, -2), (225, -2), (262, 20), (262, 60), (264, 84), (256, 96), (253, 112), (247, 121), (236, 120), (224, 113), (212, 118), (207, 138), (176, 138), (178, 118), (180, 96), (170, 76)], 1.0)
    a[..., 3] *= m
    a = a[0:142, 150:270]
    k = 1.86
    a = buyult(a, k)
    a[..., 3] *= 1 - adim(128 * k, 136 * k, np.arange(a.shape[0], dtype=np.float32))[:, None]
    return a, [44 * k, 127 * k, 125 * k]


def bas1():
    """pm19'un başı: saçı kara, gözünün üstü kızıl"""
    a = oku("pm19_head")
    a[..., :3] = (a[..., :3] * 0.82 + isik(a[..., :3])[..., None] * 0.18) * np.array([0.92, 0.88, 0.84], np.float32)
    a = kizil(a, [(146, 66), (172, 58), (207, 54), (219, 74), (222, 92), (214, 104), (196, 108), (170, 112), (140, 100), (136, 80)], [(192, 94, 7)], toh=5)
    a = kizil(a, [(178, 112), (204, 112), (196, 150), (184, 158)], toh=6, ort=0.7)
    return a, kay4("pm19_head")


def bas2():
    """pm10'un başı: kazınmış baş, sakal, alından enseye kızıl boya"""
    a = oku("pm10_head")
    a[..., :3] = (a[..., :3] * 0.80 + isik(a[..., :3])[..., None] * 0.20) * np.array([0.90, 0.87, 0.84], np.float32)
    a = kizil(a, [(74, 44), (96, 40), (126, 36), (131, 52), (133, 70), (124, 80), (104, 84), (82, 82), (66, 64)], [(117, 64, 6)], toh=8)
    a = kizil(a, [(46, 2), (62, 0), (78, 26), (84, 44), (72, 48), (58, 24)], toh=9, ort=0.75)
    return a, kay4("pm10_head")


# ---------------------------------------------------------------- reis
def kes(a, cokgen, yum=1.2):
    o = a.copy()
    o[..., 3] = a[..., 3] * maske(a.shape, cokgen, yum)
    return o


def ustune(alt, us):
    al = us[..., 3:]
    A = al + alt[..., 3:] * (1 - al)
    return np.dstack([(us[..., :3] * al + alt[..., :3] * alt[..., 3:] * (1 - al)) / np.maximum(A, 1e-3), A])


KOL = [(112, 268), (118, 262), (140, 262), (165, 268), (185, 262), (207, 262), (203, 300), (192, 325), (185, 350), (187, 400), (200, 425), (201, 455), (191, 471), (150, 474), (121, 456), (121, 425), (115, 400), (105, 370), (97, 335), (103, 310), (107, 285)]


def reis_govde(a):
    """kolsuz, başsız, bacaksız gövde: pelerin, göğüs, kuşak, etek. Kolun altı pelerin kürküyle dolar."""
    h, w = a.shape[:2]
    o = a.copy()
    # yakın kolun yeri: soldaki pelerinden aynalanarak
    x = np.arange(w, dtype=np.float32)
    t = (x - 95) % 104
    kay = 100 - np.where(t < 52, t, 104 - t)
    yama = o[:, np.clip(kay, 0, w - 1).astype(int)].copy()
    yama[..., :3] *= 0.70
    m = maske(a.shape, KOL, 2.5)[..., None]
    o[..., :3] = o[..., :3] * (1 - m) + yama[..., :3] * m
    # çene altı: baş oynayınca altında ikinci sakal görünmesin
    m = maske(a.shape, [(236, 150), (262, 140), (300, 150), (330, 160), (349, 158), (350, 190), (346, 236), (320, 246), (272, 236), (258, 200)], 3)[..., None]
    o[..., :3] = o[..., :3] * (1 - m) + np.array([0.13, 0.10, 0.08], np.float32) * m
    sil = [
        [(-9, -9), (613, -9), (613, 118), (374, 118), (362, 130), (347, 148), (336, 170), (320, 194), (300, 200), (278, 192), (262, 178), (246, 156), (212, 132), (190, 118), (-9, 118)],      # baş
        [(367, 268), (396, 262), (428, 292), (613, 300), (613, 520), (430, 520), (416, 470), (402, 464), (398, 440), (394, 412), (380, 394), (368, 380), (364, 320)],            # uzak kol ve balta
        [(126, 526), (150, 517), (175, 521), (200, 528), (234, 537), (240, 566), (229, 592), (229, 713), (-9, 713), (-9, 612), (74, 604), (118, 580), (134, 560)],                 # yakın bacak
        [(229, 596), (248, 588), (262, 574), (300, 572), (308, 560), (316, 578), (330, 556), (344, 522), (352, 500), (384, 498), (400, 520), (402, 552), (613, 560), (613, 713), (229, 713)],
    ]
    for s in sil:
        o[..., 3] *= 1 - maske(a.shape, s, 1.2)
    # etek ile sağ diz arasında kalan ten
    return o


def reis():
    a = oku("rd_chief")
    h, w = a.shape[:2]
    kalca, boyun, omuz_y, omuz_u = (280, 406), (300, 222), (165, 236), (388, 240)
    G = reis_govde(a)
    koy("pr03_bodyf", G, [*kalca, 184, omuz_y[0] + 36, omuz_y[1], omuz_u[0] + 36])
    # baş: boynuzlar, kurt postu, yüz, sakal
    B = kes(a, [(146, -9), (208, -9), (216, 46), (224, 42), (262, 30), (300, 32), (330, 42), (336, 18), (344, -9), (392, -9), (392, 62), (368, 88), (356, 88), (362, 106), (370, 116), (368, 134), (354, 142), (356, 154), (347, 160), (348, 204), (341, 232), (324, 247), (300, 246), (274, 234), (258, 214), (258, 186), (244, 164), (214, 142), (192, 122), (204, 96), (190, 90), (160, 88), (146, 60)], 1.6)
    koy("pr03_headf", B, [*boyun, 155])
    # kol: omuz kürkü, pazı; sargılı ön kol ve yumruk
    U = kes(a, [(112, 236), (128, 214), (160, 200), (190, 206), (208, 232), (205, 262), (197, 292), (180, 318), (176, 338), (108, 338), (106, 312), (110, 285), (113, 262)], 2.2)
    U[..., 3] *= 1 - adim(318, 336, np.arange(h, dtype=np.float32))[:, None]
    koy("pr03_uarm", U, [162, 232, 96])
    F = kes(a, [(101, 326), (112, 320), (140, 322), (166, 326), (178, 334), (179, 360), (180, 398), (190, 410), (199, 425), (199, 455), (190, 470), (150, 472), (125, 455), (123, 425), (117, 400), (107, 370), (100, 340)], 1.2)
    koy("pr03_farm", F, [143, 330, 126])
    # baldır ve çizme
    S = kes(a, [(128, 524), (150, 515), (175, 520), (200, 527), (232, 536), (238, 566), (228, 590), (217, 600), (212, 612), (211, 636), (217, 664), (211, 685), (190, 696), (160, 697), (137, 687), (129, 665), (132, 640), (136, 604), (130, 580), (118, 560)], 1.2)
    koy("pr03_shinf", S, [180, 540, 157])
    koy("pr03_shinb", S, [180, 540, 157])
    # uyluk: eteğin altında, diz üstünde görünür
    T = komur(oku("pm04_thighf"), (0.46, 0.36, 0.28))
    T[..., :3] *= 0.85
    for y in "fb":
        koy("pr03_thigh" + y, T, kay4("pm04_thighf"))
    # arkadan: pelerin iki yana aynalanır, başta post ve boynuz
    sol = G[100:613, 0:206].copy()
    sol[..., 3] *= 1 - maske(sol.shape, [(140, -9), (220, -9), (220, 62), (196, 44), (168, 34), (146, 34)], 3)
    sag = sol[:, ::-1].copy()
    kk = 14                                                  # iki yan birbirinin aynası gibi durmasın
    sag = np.roll(sag, kk, 0)
    sag[:kk] = 0
    C = np.zeros((560, 420, 4), np.float32)
    C[:sol.shape[0], :206] = sol
    D = np.zeros_like(C)
    D[:sag.shape[0], 186:186 + 206] = sag
    gec = adim(186, 206, np.arange(420, dtype=np.float32))[None, :]
    al = C[..., 3] * (1 - gec) + D[..., 3] * gec
    C = np.dstack([(C[..., :3] * (C[..., 3] * (1 - gec))[..., None] + D[..., :3] * (D[..., 3] * gec)[..., None]) / np.maximum(al, 1e-3)[..., None], al])
    # ense: mantonun üstü yuvarlak kapanır
    ust = oku("rd_chief")[152:262, 66:206]
    ust = cv2.resize(ust, (250, 150))
    y, x = np.mgrid[0:150, 0:250]
    ust[..., 3] = np.clip(1.25 - np.hypot((x - 125) / 118, (y - 80) / 66) ** 2, 0, 1) * ust[..., 3]
    E = np.zeros_like(C)
    E[6:156, 71:321] = ust
    C = ustune(C, E)
    dik = np.linspace(1.0, 0.72, C.shape[0], dtype=np.float32)[:, None, None]
    C[..., :3] *= dik
    koy("pr03_bodyb", C, [196, 306, 184, 80 + 36, 136, 312 + 36])
    P_ = cv2.resize(oku("rd_chief")[140:262, 70:240], (200, 176))
    y, x = np.mgrid[0:176, 0:200]
    P_[..., 3] = np.clip((1.0 - np.hypot((x - 100) / 86, (y - 84) / 84)) * 9, 0, 1) * P_[..., 3]
    H = kes(a, [(146, -9), (208, -9), (216, 46), (262, 58), (262, 96), (204, 96), (190, 90), (160, 88), (146, 60)], 1.4)
    Hb = np.zeros((260, 420, 4), np.float32)
    Hb[0:120, 20:20 + 330] = H[0:120, 60:390]
    bz = kes(a, [(330, 60), (336, 18), (344, -9), (392, -9), (392, 62), (368, 90), (344, 92)], 1.4)
    Hs = np.zeros_like(Hb)
    Hs[0:120, 20:20 + 330] = bz[0:120, 60:390]
    Hb = ustune(Hb, Hs)
    K_ = np.zeros_like(Hb)
    K_[34:210, 150:350] = P_
    Hb = ustune(Hb, K_)
    koy("pr03_headb", Hb, [252, 206, 155])


def balta():
    """reisin baltası: sapı aşağı, ağzı öne; tutma yeri sapın ucunda"""
    a = oku("rd_chief")
    m = kes(a, [(452, 428), (470, 392), (482, 364), (474, 346), (500, 318), (535, 308), (560, 320), (572, 340), (562, 372), (604, 420), (604, 440), (560, 480), (478, 504), (470, 492), (490, 440), (488, 400), (470, 420), (458, 432)], 1.0)
    b, ox, oy = cevir(m, -(90 + 41.7), 460, 424)
    # sapın elin altında kalan ucu
    ox, oy = int(ox), int(oy)
    sap = b[oy + 26:oy + 56, ox - 22:ox + 22].copy()
    uc = np.concatenate([sap[::-1], sap, sap[::-1]], 0)
    b[oy - 60:oy + 30, ox - 22:ox + 22] = uc
    b[oy - 60:oy - 50, ox - 22:ox + 22, 3] *= np.linspace(0, 1, 10, dtype=np.float32)[:, None]
    koy("pp_reis_balta", b[:, ::-1], [b.shape[1] - 1 - ox, oy])      # omzunda: ağzı arkaya bakar
    koy("pp_reis_baltav", b, [ox, oy])                               # vururken: ağzı öne


def ganimet():
    """sırttaki yağma çuvalı: çizimde yarısı görünen çuval aynalanıp tamamlanır, bağı üstüne konur"""
    a = oku("rd_flee")
    c = kes(a, [(60, 118), (70, 94), (94, 60), (130, 38), (156, 30), (166, 60), (152, 76), (140, 92), (122, 112), (108, 130), (100, 140), (78, 147), (64, 140)], 1.2)
    y, x = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    ren = ndimage.distance_transform_edt(c[..., 3] < 0.6, return_distances=False, return_indices=True)
    dolu = a[..., :3][ren[0], ren[1]]
    m = np.clip((1 - np.hypot((x - 122) / 62, (y - 92) / 56)) * 12, 0, 1).astype(np.float32)
    g = np.dstack([dolu, m])
    sol = g[:, :122]
    g[:, 122:244] = sol[:, ::-1]
    gol = 1.0 - 0.38 * adim(0.2, 1.0, np.hypot((x - 104) / 80, (y - 74) / 80))
    g[..., :3] *= gol[..., None]
    b = kes(a, [(150, 40), (154, 20), (176, 16), (202, 28), (216, 40), (206, 56), (182, 56), (160, 60)], 1.0)
    b = np.roll(b, (-2, -58), (0, 1))
    koy("pp_b_ganimet", ustune(g, b), [122, 96])


def ekle():
    """1 katlık hâller kaynak sayfasına (atlas4): eskileri yerinden çıkar, yenileri alta dizilir"""
    yol = os.path.join(buyut.KOK, "atlas4")
    j = json.load(open(yol + ".json", encoding="utf-8"))
    for n in [n for n in j if n in R]:
        del j[n]
    at = Image.open(yol + ".png").convert("RGBA")
    y0 = (max(int(v[1] + v[3]) for v in j.values() if isinstance(v, list)) + 11) // 8 * 8
    x, y, sh, yer = 4, y0, 0, {}
    for n in sorted(R, key=lambda n: (-R[n][0].shape[0], n)):
        h, w = R[n][0].shape[0] // 4, R[n][0].shape[1] // 4
        if x + w + 4 > at.width:
            x, y, sh = 4, y + sh + 6, 0
        yer[n] = (x, y, w, h)
        x, sh = x + w + 6, max(sh, h)
    T = Image.new("RGBA", (at.width, (y + sh + 7) // 4 * 4))
    assert T.height <= 4096, "sayfa doldu"
    T.paste(at.crop((0, 0, at.width, min(at.height, y0))), (0, 0))
    for n, (x, y, w, h) in yer.items():
        c, e = R[n]
        p = np.clip(c, 0, 1).copy()
        p[..., :3] *= p[..., 3:]
        s = cv2.resize(p, (w, h), interpolation=cv2.INTER_AREA)
        s[..., :3] /= np.maximum(s[..., 3:], 1e-3)
        T.paste(Image.fromarray((np.clip(s, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA"), (x, y))
        j[n] = [x, y, w, h, round(e[0], 2), round(e[1], 2), 4] + [round(q, 2) for q in e[2:]]
        if "_thigh" in n:
            j[n].append(1)                                  # yon.py: inceltilmiş uyluk
    T.save(yol + ".png", optimize=True)
    json.dump(j, open(yol + ".json", "w"), separators=(",", ":"))
    print("atlas4:", T.size)


def main():
    global KOK
    KOK, cik = sys.argv[1], sys.argv[2]
    os.makedirs(cik, exist_ok=True)
    akinci(0, "pm04", (0.42, 0.37, 0.35), (0.40, 0.34, 0.31), bas0)
    akinci(1, "pm08", (0.50, 0.33, 0.27), (0.40, 0.32, 0.28), bas1)
    akinci(2, "pm10", (0.36, 0.34, 0.34), (0.36, 0.32, 0.30), bas2)
    reis()
    balta()
    ganimet()
    # akıncı başlarının önden ve arkadan hâli: 1 katta döndürülür (araç ona göre ayarlı), modelle büyütülür
    model = buyut.Model(sys.argv[sys.argv.index("--model") + 1]) if "--model" in sys.argv else None
    for no in range(3):
        c, e = R["pr%02d_head" % no]
        q = c.copy()
        q[..., :3] *= q[..., 3:]
        s = cv2.resize(q, None, fx=0.25, fy=0.25, interpolation=cv2.INTER_AREA)
        s[..., :3] /= np.maximum(s[..., 3:], 1e-3)
        im = Image.fromarray((np.clip(s, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")
        for y, aci in ACI.items():
            I, nax, _ = gorunus(im, "head", aci, e[0])
            A = np.asarray(I).astype(np.float32) / 255
            R["pr%02d_head%s" % (no, y)] = (modelle(model, A) if model is not None else buyult(A, 4), [nax, e[1], e[2]])
    # yazım
    D, X = {}, 0
    for n, (c, e) in sorted(R.items()):
        o = (np.clip(c, 0, 1) * 255 + 0.5).astype(np.uint8)
        dol = buyut.doldur(np.clip(c, 0, 1))
        Image.fromarray((dol * 255 + 0.5).astype(np.uint8), "RGB").save(os.path.join(cik, n + ".png"))
        Image.fromarray(o[..., 3], "L").save(os.path.join(cik, n + ".a.png"))
        D[n] = [X, 0, c.shape[1], c.shape[0], round(e[0] * 4, 1), round(e[1] * 4, 1), 16] + ([round(e[2] * 4, 1)] if len(e) > 2 else []) + [round(q * 4, 1) for q in e[3:]]
        X += c.shape[1] + 8
    T = np.zeros((max(v[3] for v in D.values()) + 2, X, 4), np.uint8)
    for n, v in D.items():
        T[:v[3], v[0]:v[0] + v[2]] = (np.clip(R[n][0], 0, 1) * 255 + 0.5).astype(np.uint8)
    # deneme sayfası satırlara bölünür (doku en çok 16384)
    en, L, x, y, sh = 4096, {}, 0, 0, 0
    for n, v in sorted(D.items(), key=lambda q: -q[1][3]):
        if x + v[2] > en:
            x, y, sh = 0, y + sh + 6, 0
        L[n] = (x, y)
        x, sh = x + v[2] + 6, max(sh, v[3])
    if "--ekle" in sys.argv:
        ekle()
    S = Image.new("RGBA", (en, y + sh + 4))
    for n, (x, y) in L.items():
        v = D[n]
        S.paste(Image.fromarray(T[:v[3], v[0]:v[0] + v[2]]), (x, y))
        D[n] = [x, y] + v[2:]
    S.save(os.path.join(cik, "dene.png"))
    json.dump(D, open(os.path.join(cik, "dene.json"), "w"))
    print(len(D), "parça,", S.size)


if __name__ == "__main__":
    main()
