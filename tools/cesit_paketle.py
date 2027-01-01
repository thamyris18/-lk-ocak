"""Yeni ağaç, kaya, buz deliği, karlı kamış ve yere dökülenler (tools/blender/cesit.py çıktıları) -> godot/assets/cizim/cesit.webp (yaz) ve cesitk.webp (kış) + cizim.json.
Çatlak resimleri (bz_cat0-2) burada çizilir; aşı ocağı ve tuz kaynağının karlı hâli (sp_*_snow) eldeki resimden üretilir.
ayrinti_paketle.py sayfaları baştan dizerse bu kayıtları tanımaz: ondan sonra yeniden çalıştır.
.import dosyaları öbür sayfalarla aynı ayarda olmalı (mipmap açık, mode 4): yoksa uzaktan benek yapar, belleği doldurur.
Çalıştır: python3 tools/cesit_paketle.py <çizim klasörü> ; sonra: cd godot; godot --headless --path . --import"""
import json, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
B = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, B)
import kar
D = os.path.join(B, "..", "godot", "assets", "cizim")
KL = sys.argv[1]
OLCEK = {"r_hus": .78, "r_ihl": .78, "r_kok": .78, "r_sca": .78, "r_kay": .55}   # oyunda bu boyda çizilir: fazla piksel saklanmaz
yol = D + "/cizim.json"; d = json.load(open(yol, encoding="utf-8"))

def puruz(h, w, s, t): return kar._noise(h, w, max(2, int(s)), t)
def yumusat(n, a, ax, ay, k0):
    """dipteki toprak/kar tablasının ve ezik buzun kıyısı zemine karışır"""
    h, w = a.shape[:2]; yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); x = (xx - ax) / k0; y = (yy - ay) / k0
    N = puruz(h, w, k0 * 2.2, sum(map(ord, n))) - .5
    def solma(R, ic, dis, us): r = np.hypot(x, y * 2) / R + N * us; return np.clip((dis - r) / (dis - ic), 0, 1)
    if n.startswith("bz_"): a[..., 3] *= solma(21.5, .74, .98, .22) ** 1.2
    elif n.startswith("r_"):
        R = {"r_hus": .24, "r_ihl": .30, "r_kok": .23, "r_sca": .25, "r_kay": .50}[n[:5]] * 45.25 * 1.05
        f = solma(R, .80, 1.10, .30); alt = np.clip((y + R * (.50 if n[:5] != "r_kay" else .16)) / 1.5, 0, 1)   # yalnız tablanın hizası
        if n.startswith("r_kok"): alt *= .0
        a[..., 3] *= 1 - alt * (1 - f)
    elif n.startswith(("dc_kamis", "yd_karot", "yd_kdal")):   # kar öbeğinin sert dış çizgisi
        ak = np.clip((a[..., :3].min(-1) - .62) * 6, 0, 1); u = nd.distance_transform_edt(a[..., 3] > .5) / k0; a[..., 3] *= 1 - ak * (1 - np.clip(u / 1.5, 0, 1))
    return a

def catlak(t):
    """vurulan buzda dallanan çatlaklar: koyu ince yarık, çevresinde ak kırağı"""
    K = 32; W, H = 44 * K, 24 * K; rg = np.random.default_rng(70 + t); cz = np.zeros((H, W), np.float32); L = (7, 12, 17)[t]
    from PIL import ImageDraw
    im = Image.new("L", (W, H)); dr = ImageDraw.Draw(im)
    def dal(p, a, l, w, n):
        m = max(3, int(l / 1.3))
        for _ in range(m):
            a += rg.normal(0, .22); q = (p[0] + np.cos(a) * l / m, p[1] + np.sin(a) * l / m); dr.line([(W / 2 + p[0] * K, H / 2 + p[1] * K * .5), (W / 2 + q[0] * K, H / 2 + q[1] * K * .5)], fill=255, width=max(2, int(w * K))); p = q; w *= .90
            if n < 2 and rg.random() < .30: dal(p, a + rg.choice((-1, 1)) * rg.uniform(.5, 1.0), l * .42, w * .7, n + 1)
    for q in range(8): dal((0, 0), np.pi * 2 * (q + rg.uniform(-.25, .25)) / 8, L * rg.uniform(.7, 1.1), .30, 0)
    c = np.asarray(im, np.float32) / 255; kir = nd.gaussian_filter(c, K * .55) * 3.2; koyu = nd.gaussian_filter(c, K * .04)
    yy, xx = np.mgrid[0:H, 0:W]; r = np.hypot((xx - W / 2) / K, (yy - H / 2) / K * 2) / L; ez = np.clip(1 - r * 1.7, 0, 1) * (.4 + .6 * puruz(H, W, K * .5, 9 + t))
    ak = np.clip(kir + ez * .9, 0, .88); al = np.clip(ak + koyu, 0, 1); g = np.array([.95, .98, 1.0]); u = np.array([.24, .44, .56]); m = (koyu / np.maximum(al, 1e-4))[..., None]
    return Image.fromarray((np.dstack([g * (1 - m) + u * m, al]) * 255).clip(0, 255).astype(np.uint8), "RGBA").resize((44 * 6, 24 * 6), Image.LANCZOS), 132.0, 72.0, 6.0

def kirp(im, ax, ay):
    b = im.getchannel("A").point(lambda v: 255 if v > 5 else 0).getbbox(); x0, y0, x1, y1 = max(0, b[0] - 6), max(0, b[1] - 6), min(im.width, b[2] + 6), min(im.height, b[3] + 6)
    return im.crop((x0, y0, x1, y1)), ax - x0, ay - y0
L = {"cesit": [], "cesitk": []}
for f in sorted(os.listdir(KL)):
    if not f.endswith(".png") or f.startswith("yd_obek"): continue
    n = f[:-4]; w, h, up, k0 = (float(x) for x in open("%s/%s.txt" % (KL, n)).read().split())
    a = np.asarray(Image.open("%s/%s" % (KL, f)).convert("RGBA")).astype(np.float32) / 255
    ks = n.endswith(("_kis", "_snow")) or n.startswith(("bz_", "dc_kamis", "yd_k", "yd_obek"))
    ax, ay = a.shape[1] / 2.0, a.shape[0] - up * k0
    a[..., :3] *= {"r_sca_yaz": 1.45, "r_ihl_yaz": 1.30, "r_kok_yaz": 1.42, "r_kok_kis": 1.10, "r_hus_kis": .94}.get(n, 1)   # eski ağaçlarla aynı aydınlık
    im = Image.fromarray((yumusat(n, a.copy(), ax, ay, k0) * 255 + .5).clip(0, 255).astype(np.uint8), "RGBA"); im, ax, ay = kirp(im, ax, ay)
    k = (6.0 if n.startswith("bz_") else 5.0 if ks else 5.5) * (OLCEK.get(n[:5], 1) + (.14 if n[:5] in OLCEK else 0)); o = k / k0
    im = im.convert("RGBa").resize((round(im.width * o), round(im.height * o)), Image.LANCZOS).convert("RGBA")
    L["cesitk" if ks else "cesit"].append((n, im, ax * o, ay * o, k))
for t in range(3): im, ax, ay, k = catlak(t); im, ax, ay = kirp(im, ax, ay); L["cesitk"].append(("bz_cat%d" % t, im, ax, ay, k))
def obek(t):
    """rüzgârın yığdığı alçak kar öbeği: yükselti haritası, soldan gelen ışık, zemine karışan kıyı, arkasında hafif gölge"""
    K = 10; W, H = 56 * K, 26 * K; yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); x = (xx - W / 2) / K; y = (yy - H / 2) / K * 2
    z = np.zeros((H, W), np.float32)
    for cx, cy, rx, ry, h in (((-5, 1, 15, 9, 3.0), (8, -2, 12, 8, 2.2), (2, 7, 10, 5, 1.3)), ((0, 0, 12, 10, 3.4), (9, 5, 8, 6, 1.5)), ((-10, 2, 13, 7, 2.3), (3, -2, 14, 7, 2.8), (15, 3, 9, 6, 1.5)))[t]:
        r = np.hypot((x - cx) / rx, (y - cy) / ry); z = np.maximum(z, h * np.clip(1 - r * r, 0, 1) ** 1.4)
    z = nd.gaussian_filter(z, K * .5) * (.86 + .28 * puruz(H, W, K * 3, 30 + t)); gy, gx = np.gradient(z * K); isik = np.clip(-gx * 1.5 - gy * .9, -.9, .9) * .25
    g = np.stack([.83 + isik, .865 + isik * .95, .875 + isik * .80], -1); al = np.clip(z / .55, 0, 1) ** 1.3 * .92
    return Image.fromarray((np.dstack([g, al]) * 255).clip(0, 255).astype(np.uint8), "RGBA").resize((56 * 5, 26 * 5), Image.LANCZOS), 140.0, 65.0, 5.0
for t in range(3): im, ax, ay, k = obek(t); im, ax, ay = kirp(im, ax, ay); L["cesitk"].append(("yd_obek%d" % t, im, ax, ay, k))

def kalin(a, tohum, kep, ust):
    """kalın kar: üste yığılan kar, yosunun ve eğreltinin kırağısı (eski karlı hâller uzaktan yemyeşil görünüyordu)"""
    e = np.asarray(a).astype(np.float32) / 255; h, w = e.shape[:2]; q = np.asarray(kar.snow(a, tohum, cap=kep, foot=1.0)).astype(np.float32) / 255; rgb = q[..., :3]; al = e[..., 3]
    lum = rgb @ np.array([.3, .59, .11], np.float32); ys = np.clip((np.minimum(rgb[..., 0], rgb[..., 1]) - rgb[..., 2] - .05) * 9, 0, 1) * (1 - np.clip((e[..., 0] - e[..., 1] - .14) * 9, 0, 1))
    rgb = rgb * (1 - .80 * ys[..., None]) + (lum[..., None] * np.array([1.06, 1.10, 1.16]) + .05) * .80 * ys[..., None]
    dol = al > .5; d = np.zeros((h, w), np.float32); s_ = np.zeros(w, np.float32)
    for y in range(h): s_ = np.where(dol[y], s_ + 1, 0); d[y] = s_
    boy = np.maximum(d.max(0), 1); N = puruz(h, w, 16, tohum + 3) * .6 + puruz(h, w, 6, tohum + 4) * .4; lo = lum - nd.gaussian_filter(lum, 6)
    m = np.clip((ust - d / h + (N - .5) * .34 + lo * 1.6) * 7, 0, 1); di = np.clip((np.arange(h)[:, None] / h - .80) * 6 + (N - .5) * 1.6 + lo * 2, 0, 1); m = np.maximum(m, di * .85) * np.clip((al - .5) * 4, 0, 1); m = nd.gaussian_filter(m, .8)[..., None]
    k_ = (.90 + lo[..., None] * .9) * np.array([.955, .98, 1.02]); rgb = rgb * (1 - m) + k_ * m
    return np.dstack([rgb, al]).clip(0, 1)
SY = {}
for n, kep, ust in (("r_rock", 26, .30), ("r_rock2", 24, .28), ("r_bush0", 14, .24), ("r_bush1", 14, .17), ("dc_stone0", 9, .45), ("dc_stone1", 9, .45), ("sp_ochre", 15, .12), ("sp_salt", 13, .10)):
    v = d["resim"][n]; s = d["sayfa"][v[0]]; SY.setdefault(s, Image.open(D + "/" + s + ".webp").convert("RGBA")); a = SY[s].crop((v[1], v[2], v[1] + v[3], v[2] + v[4]))
    q = kalin(a, sum(map(ord, n)), kep, ust); c = np.asarray(a).astype(np.float32) / 255
    if n.startswith("sp_"):   # çukurun kızılı ve kaynağın suyu kar altında kalmaz; üstlerine yalnız tül gibi kırağı düşer
        m = np.clip((c[..., 0] - c[..., 2] - .22) * 7, 0, 1) * np.clip((c[..., 0] - c[..., 1] - .12) * 9, 0, 1) if n == "sp_ochre" else np.clip((c[..., 2] - c[..., 0] - .03) * 12, 0, 1)
        m = nd.gaussian_filter(nd.grey_closing(m, 7), 1.6)[..., None]; t = (.42 * puruz(*c.shape[:2], 14, 5)[..., None] ** 1.5) if n == "sp_ochre" else .05
        q[..., :3] = q[..., :3] * (1 - m) + (c[..., :3] * np.array([.94, .96, 1.0]) * (1 - t) + .90 * t) * m
    if n == "r_bush1": m = nd.gaussian_filter(np.clip((c[..., 0] - c[..., 1] - .18) * 8, 0, 1), .8)[..., None]; q[..., :3] = q[..., :3] * (1 - m) + c[..., :3] * m   # kızıl meyveler seçilsin
    im = Image.fromarray((q * 255).astype(np.uint8), "RGBA").convert("RGBa").resize((round(v[3] / 1.1), round(v[4] / 1.1)), Image.LANCZOS).convert("RGBA")
    L["cesitk"].append((n + "_snow", im, v[5] / 1.1, v[6] / 1.1, v[7] / 1.1))
for sy, LL in L.items():
    EN = 2048; LL.sort(key=lambda e: -e[1].height); x = y = 4; sat = 0; K = []
    for n, im, ax, ay, k in LL:
        if x + im.width + 4 > EN: x = 4; y += sat + 6; y += -y % 4; sat = 0
        K.append((n, im, x, y, ax, ay, k)); sat = max(sat, im.height); x += im.width + 6; x += -x % 4
    boy = y + sat + 4; boy += -boy % 4; s = Image.new("RGBA", (EN, boy))
    if sy not in d["sayfa"]: d["sayfa"].append(sy)
    i = d["sayfa"].index(sy)
    for n in [n for n, v in d["resim"].items() if v[0] == i]: del d["resim"][n]
    for n, im, x, y, ax, ay, k in K: s.paste(im, (x, y)); d["resim"][n] = [i, x, y, im.width, im.height, round(ax, 2), round(ay, 2), round(k, 3)]
    s.save(D + "/" + sy + ".webp", lossless=True, method=6, exact=True, quality=80); print(sy, len(K), "resim", s.size, os.path.getsize(D + "/" + sy + ".webp") // 1024, "KB")
json.dump(d, open(yol, "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"))
