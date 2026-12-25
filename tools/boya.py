"""Köylünün üstündeki işe göre boyanan kumaş (gri; renk oyunda çarpılır).
Her yetişkin görünüşünün gövde resminden desen ve kıvrım gölgesi gri olarak çıkarılır; boncuk, diş, deniz kabuğu ve
kol deliği dışarıda kalır. Önden ve arkadan hâli gövdeyle aynı yoldan (yon.gorunus) döndürülür: birebir üstüne oturur.
Kayıtlar: atlas2 pm00_yen (üst koldaki kumaş; çıplak kolda yok), pm00_kum, pm00_kumf, pm00_kumb (gövdeyle aynı dönme noktası); silah sl_kurk_k, sl_kurk_f_k … (kürkte atkı ve kuşak, zırhta kuşak).

python3 tools/boya.py      -> yon.py'den SONRA çalıştırılır; sonra godot --import
"""
import json, os, re, sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from yon import ACI, _yerlestir, gorunus

AK = 0.90     # boyanın örtmesi: altındaki asıl doku biraz sezilsin


def kodla(im, omuz):
    """gövde -> (parlaklık, maske, sabit 1, alfa) resmi; maske: boyanan yer"""
    A = np.asarray(im.convert("RGBA")).astype(np.float32) / 255
    h, w = A.shape[:2]
    rgb, al = A[..., :3], A[..., 3]
    lum = rgb @ np.array([0.30, 0.55, 0.15], np.float32)
    doy = (rgb.max(-1) - rgb.min(-1)) / np.maximum(rgb.max(-1), 1e-3)
    ic = al > 0.6
    hi = np.percentile(lum[ic], 80)
    L = np.clip(lum / hi, 0, 1.25) ** 0.85 * 0.86
    m = np.ones((h, w), np.float32)
    parlak = np.clip((lum - 0.62) / 0.08, 0, 1) * np.clip((0.42 - doy) / 0.08, 0, 1)      # kabuk, diş, boncuk
    m *= 1 - parlak
    y, x = np.mgrid[0:h, 0:w]
    r = np.hypot(x + 0.5 - omuz[0], (y + 0.5 - omuz[1] - 1) * 0.9)
    m *= np.clip((r - w * 0.17) / 1.5, 0, 1)                                                # kol deliği
    m = gaussian_filter(m, 0.45)
    return Image.fromarray((np.clip(np.dstack([L, m, np.ones_like(m), al]), 0, 1) * 255 + 0.5).astype(np.uint8))


def coz(im):
    A = np.asarray(im).astype(np.float32) / 255
    b = np.maximum(A[..., 2], 0.05)     # döndürmenin gölgesi (sabit kanaldan okunur)
    m = np.clip(A[..., 1] / b, 0, 1) * A[..., 3] * AK
    L = np.clip(A[..., 0], 0, 1)
    return Image.fromarray((np.dstack([L, L, L, m]) * 255 + 0.5).astype(np.uint8))


# üst koldaki kumaşın alt kenarı (parça pikseli): çizginin üstü kumaş, altı ten. Burada olmayan kol çıplaktır ya da
# kenarı boyanmayan açık renk kürktür (m12, f13 ve sonrası).
YEN = {
    "m00": [(0, 31), (6, 29), (8, 22), (13, 14), (18, 11), (23, 13), (27, 19), (28, 27), (40, 27)],
    "m01": [(0, 28), (8, 27), (10, 19), (13, 14), (18, 12), (23, 14), (27, 20), (29, 26), (40, 26)],
    "m02": [(0, 36), (6, 35), (10, 25), (15, 19), (20, 15), (24, 14), (27, 17), (28, 29), (40, 29)],
    "m03": [(0, 32), (6, 31), (9, 25), (14, 17), (19, 16), (25, 16), (28, 20), (29, 28), (40, 28)],
    "m04": [(0, 33), (8, 32), (10, 25), (16, 18), (21, 15), (25, 15), (28, 20), (29, 27), (40, 27)],
    "m05": [(0, 27), (4, 26), (6, 17), (10, 11), (14, 9.5), (18, 11), (22, 16), (25, 23), (25.5, 34), (40, 34)],
    "m06": [(0, 29), (6, 28), (8, 21), (13, 19), (18, 20), (23, 22), (25, 30), (40, 30)],
    "f05": [(0, 9), (6, 7), (11, 5), (16, 6), (20, 12), (23, 20), (24, 28), (40, 28)],
    "f06": [(0, 28), (4, 27), (6, 16), (9, 10), (13, 8.5), (18, 10), (22, 15), (24, 21), (25, 28), (40, 28)],
    "f07": [(0, 27), (5, 26), (6, 18), (9, 13), (13, 11), (18, 13), (22, 17), (25, 22), (25.5, 25), (40, 25)],
}


def yen(im, ad):
    """üst koldaki kumaş (gri) ya da None"""
    if ad not in YEN:
        return None
    c = np.asarray(im.convert("RGBA")).astype(np.float32) / 255
    h, w = c.shape[:2]
    kx, ky = zip(*YEN[ad])
    kenar = np.interp(np.arange(w) + 0.5, kx, ky)
    m = np.clip(kenar[None] - np.arange(h)[:, None] + 0.5, 0, 1) * c[..., 3]
    lum = c[..., :3] @ np.array([0.30, 0.55, 0.15], np.float32)
    L = np.clip(lum / np.percentile(lum[m > 0.6], 80), 0, 1.25) ** 0.85 * 0.86
    return Image.fromarray((np.clip(np.dstack([L, L, L, gaussian_filter(m, 0.4) * AK]), 0, 1) * 255 + 0.5).astype(np.uint8))


def koyluler(A):
    j = json.load(open(f"{A}/atlas2.json"))
    at = Image.open(f"{A}/atlas2.png").convert("RGBA")
    for k in [k for k in j if re.match(r"p[mf]\d\d_(kum[fb]?|yen)$", k)]:
        del j[k]
    L = []
    for k in sorted(j):
        if not re.match(r"p[mf]\d\d_body$", k):
            continue
        r = j[k]
        ad = k.replace("body", "kum")
        u = j[k.replace("body", "uarm")]
        y = yen(at.crop((u[0], u[1], u[0] + u[2], u[1] + u[3])), k[1:4])
        if y is not None:
            L.append((k.replace("body", "yen"), y, u[4:8]))
        c = kodla(at.crop((r[0], r[1], r[0] + r[2], r[1] + r[3])), r[8:10])
        L.append((ad, coz(c), r[4:8]))
        for y, q in ACI.items():
            I, nax, _ = gorunus(c, "body", q, r[4])
            L.append((ad + y, coz(I), [round(nax, 1)] + r[5:8]))
    y0 = max(v[1] + v[3] for v in j.values()) + 8
    yeni = _yerlestir(at, j, L, (y0 + 7) // 8 * 8, 8)
    yeni.save(f"{A}/atlas2.png", optimize=True)
    json.dump(j, open(f"{A}/atlas2.json", "w"), separators=(",", ":"))
    print(len(L), "boyalı kumaş,", yeni.size)


def kusak(c, bel, yan, atki):
    """kürkün ya da zırhın üstüne işin renginde dokuma (gri; renk oyunda çarpılır): belde düğümlü kuşak, kürkte bir de boyna dolanan,
    ucu püsküllü atkı. bel: kuşağın yeri (0–1); yan: 0 yandan, 1 önden, -1 arkadan"""
    S = 8                                                                                   # 8 kat büyük çizilir, sonra küçülür
    a = np.asarray(c.getchannel("A")).astype(np.float32) / 255
    h, w = a.shape
    ys = np.where(a.max(1) > 0.5)[0]
    xs = np.where(a[int(h * 0.55)] > 0.5)[0]
    Y, X = np.mgrid[0:h * S, 0:w * S].astype(np.float32) / S
    v = (Y - ys[0]) / (ys[-1] - ys[0])
    u = (X - xs[0]) / (xs[-1] - xs[0])
    r = np.random.default_rng(7)
    lif = gaussian_filter(r.random(u.shape).astype(np.float32), (0.7 * S, 0.22 * S))
    lif = (lif - lif.mean()) / lif.std()
    g = np.zeros(u.shape, np.float32)
    m = np.zeros(u.shape, np.float32)

    def koy(ic, renk, golge=0.55):
        """ic: kenardan içeri uzaklık (piksel, içeride artı); renk: gri tonu. Altına yumuşak gölge düşer"""
        nonlocal g, m
        gl = np.clip(gaussian_filter((ic > 0).astype(np.float32), 0.9 * S), 0, 1)
        gl = np.roll(gl, int(0.9 * S), 0) * golge
        g = g * (1 - gl)
        m = m + gl * (1 - m)
        q = np.clip(ic * S + 0.5, 0, 1)
        kenar = 0.62 + 0.38 * np.clip(ic / 1.6, 0, 1)
        g = g * (1 - q) + np.clip(renk * kenar * (1 + 0.055 * lif), 0, 1) * q
        m = m * (1 - q) + q

    en = xs[-1] - xs[0]
    boy = ys[-1] - ys[0]

    def uc(u0, v0, uz, gen, eg, cizgi):
        """sarkan uç: aşağı doğru hafif genişler, sonu püsküllü"""
        t = (v - v0) / uz
        x = (u - u0 - eg * t - 0.018 * np.sin(t * 5.0)) * en
        hw = gen * (0.82 + 0.24 * t)
        pus = np.clip((t - 0.80) / 0.03, 0, 1)
        tel = np.abs(((x / hw * 2.5) % 1.0) - 0.5) * hw / 2.5 * 2 - 0.42                       # püskülün telleri
        ic = np.minimum(np.minimum(hw - np.abs(x), t * uz * boy), (1.0 + 0.05 * np.sin(x * 2.1) - t) * uz * boy)
        ic = np.where(pus > 0, np.minimum(ic, tel), ic)
        ton = 0.90 + 0.10 * np.cos(x / hw * 2.6 + 0.6)
        for q in cizgi:
            ton = ton * (1 - 0.42 * np.exp(-(((t - q) * uz * boy) / 0.75) ** 2))
        koy(np.where(t < 0, -1, ic), ton * (0.96 + 0.04 * np.sin(v * boy * 4.2)))

    # bel kuşağı: gövdeyi sarar, kenarı koyulan, ortasında dokuma zikzağı
    vb = bel + 0.022 * (1 - (2 * u - 1) ** 2)
    yb = (v - vb) * boy
    hb = 4.3
    zig = np.abs((u * 9.5) % 1.0 - 0.5) * 2 * 3.6 - 1.8
    ton = 0.72 + 0.26 * np.sqrt(np.clip(1 - (yb / hb) ** 2 * 0.9, 0, 1))
    ton = ton * (1 - 0.38 * np.exp(-((yb - zig) / 0.62) ** 2)) * (0.97 + 0.03 * np.sin((u * en + yb) * 3.0))
    ton = ton * (0.72 + 0.28 * np.clip(np.sin(np.pi * np.clip(u, 0, 1)), 0, 1) ** 0.5)
    if yan >= 0:
        ku = 0.70 if yan == 0 else 0.40
        uc(ku + 0.055, bel + 0.03, 0.30, 3.6, 0.07, (0.62, 0.70))
        uc(ku - 0.035, bel + 0.03, 0.25, 3.4, -0.05, (0.60, 0.69))
    koy(hb - np.abs(yb), ton)
    if yan >= 0:
        dx, dy = (u - ku) * en, (v - bel - 0.024) * boy
        d = np.hypot(dx / 5.6, dy / 5.0)
        koy((1 - d) * 5.2, 0.98 - 0.20 * np.clip(d, 0, 1) ** 2 - 0.16 * np.exp(-((dx + dy * 0.5) / 0.9) ** 2))
    if atki:
        if yan == 0:
            uc(0.66, 0.10, 0.42, 6.0, 0.03, (0.60, 0.66, 0.72))
            vo = 0.055 + 0.085 * np.clip(u, 0, 1) ** 1.3
            kal = 8.2 + 2.4 * np.clip(u, 0, 1)
        elif yan == 1:
            uc(0.62, 0.15, 0.40, 6.2, 0.02, (0.60, 0.66, 0.72))
            vo = 0.045 + 0.135 * (1 - (2 * u - 1) ** 2)
            kal = 8.6
        else:
            uc(0.34, 0.12, 0.36, 6.0, -0.02, (0.60, 0.66, 0.72))
            vo = 0.055 + 0.055 * (1 - (2 * u - 1) ** 2)
            kal = 8.8
        ya = (v - vo) * boy
        kat = ya / kal
        ton = 0.80 + 0.20 * np.cos(kat * 7.2 + np.sin(u * 6.0) * 0.8 + 0.4)                       # üst üste binen katlar
        ton = ton * (0.70 + 0.30 * np.clip(np.sin(np.pi * np.clip(u, 0, 1)), 0, 1) ** 0.5) * (0.96 + 0.04 * np.sin((u * en * 0.8 + ya) * 3.4))
        koy(kal - np.abs(ya), ton)
    a8 = np.asarray(c.getchannel("A").resize((w * S, h * S), Image.BICUBIC)).astype(np.float32) / 255
    m = m * np.clip(a8 * 1.15, 0, 1)
    R = lambda q: q.reshape(h, S, w, S).mean((1, 3))
    al = R(m)
    gg = R(g * m) / np.maximum(al, 1e-4)
    return Image.fromarray((np.clip(np.dstack([gg, gg, gg, al]), 0, 1) * 255 + 0.5).astype(np.uint8))


def _dal():
    """yontulan dal: kabuklu sap, yontulmuş açık renk uç. Tutma yeri sapta, uç +y yönünde (props.gd aletleri gibi)"""
    from PIL import ImageDraw
    S = 4
    w, h = 26, 104
    im = Image.new("RGBA", (w * S, h * S))
    d = ImageDraw.Draw(im)
    ox = lambda y: w / 2 + 1.6 * np.sin(y / 23.0)
    en = lambda y: 5.6 if y < 62 else 5.6 - 4.6 * ((y - 62) / 38.0) ** 1.3
    for y in np.arange(4, 100, 0.2):
        e, o = en(y), ox(y)
        for x in np.arange(-e, e, 0.25):
            u = (x + e) / (2 * e)
            g = 0.55 + 0.6 * np.sin(np.pi * min(1, u * 0.9 + 0.08))
            if y < 60 + 3 * np.sin(x * 1.3):
                r = np.array([118, 80, 50]) * g * (0.86 + 0.14 * np.sin(x * 3 + np.sin(y * 0.33) * 2))
            else:
                r = np.array([232, 196, 140]) * (0.62 + 0.42 * g) * (0.95 + 0.05 * np.sin(y * 0.9 + x))
            if e - abs(x) < 0.9:
                r = r * 0.55
            d.rectangle([(o + x) * S, y * S, (o + x + 0.3) * S, (y + 0.25) * S], fill=tuple(int(v) for v in np.clip(r, 0, 255)) + (255,))
    d.polygon([((ox(30) + 4) * S, 26 * S), ((ox(30) + 11) * S, 22 * S), ((ox(30) + 11) * S, 26 * S), ((ox(30) + 4) * S, 33 * S)], fill=(96, 64, 40, 255))
    return im.resize((w, h), Image.LANCZOS), [w / 2, 24.0, 8]


def _kemik():
    """beş aşık kemiği (yerde): ayrı ayrı, boğumlu"""
    from PIL import ImageDraw
    S = 4
    w, h = 104, 56
    im = Image.new("RGBA", (w * S, h * S))
    d = ImageDraw.Draw(im)
    for cx, cy, a in ((20, 30, 0.3), (42, 16, -0.5), (54, 38, 0.1), (74, 22, 0.8), (88, 40, -0.3)):
        dx, dy = np.cos(a) * 5.4, np.sin(a) * 3.4
        for e, col in ((2.0, (58, 40, 26, 255)), (0.6, (196, 174, 136, 255)), (-0.4, (240, 226, 196, 255))):
            k = 1.0 if e < 0 else 0
            for s in (-1, 1):
                x, y = cx + s * dx - k, cy + s * dy - k
                r = 5.0 + e
                d.ellipse([(x - r) * S, (y - r * 0.82) * S, (x + r) * S, (y + r * 0.82) * S], fill=col)
            r = 3.4 + e
            d.line([(cx - dx - k) * S, (cy - dy - k) * S, (cx + dx - k) * S, (cy + dy - k) * S], fill=col, width=int(2 * r * S * 0.85))
    return im.resize((w, h), Image.LANCZOS), [w / 2, h / 2, 8]


def donanim(A):
    j = json.load(open(f"{A}/silah.json"))
    at = Image.open(f"{A}/silah.png").convert("RGBA")
    for k in [k for k in j if re.match(r"sl_(kurk|zirh\d)(_[fb])?_k$", k)]:
        del j[k]
    for k in ("sl_dal", "sl_kemik"):
        j.pop(k, None)
    L = [("sl_dal",) + _dal(), ("sl_kemik",) + _kemik()]
    for k, bel in (("sl_kurk", 0.62), ("sl_zirh0", 0.86), ("sl_zirh1", 0.86)):
        for y, yan in (("", 0), ("_f", 1), ("_b", -1)):
            r = j[k + y]
            L.append((k + y + "_k", kusak(at.crop((r[0], r[1], r[0] + r[2], r[1] + r[3])), bel, yan, k == "sl_kurk"), r[4:7]))
    y0 = max(v[1] + v[3] for v in j.values()) + 8
    yeni = _yerlestir(at, j, L, (y0 + 7) // 8 * 8, 8)
    yeni.save(f"{A}/silah.png", optimize=True)
    json.dump(j, open(f"{A}/silah.json", "w"))
    print(len(L), "kuşak,", yeni.size)


if __name__ == "__main__":
    K = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    koyluler(os.path.join(K, "assets/sayfa"))
    donanim(os.path.join(K, "godot/assets"))   # silah sayfası paketlenmez, doğrudan oyundadır
