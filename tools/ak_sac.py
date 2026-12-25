"""Yaşlanan köylünün ak saçı: her yetişkin başının saç, sakal ve bıyığından gri bir katman çıkarır.
Oyun bunu başın üstüne yaşa göre artan saydamlıkla çizer (rig.gd, ek.ak): köylü kendi yüzüyle yaşlanır.
Kayıtlar: atlas2 pm00_ak (yandan), pm00_akf (önden), pm00_akb (arkadan); dönme noktası başınkiyle aynı.

python3 tools/ak_sac.py [bakış.png]     -> yon.py ve boya.py'den SONRA; sonra godot --import
"""
import json, os, re, sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, label, binary_opening, binary_closing, binary_dilation
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from yon import _yerlestir

AK = {"m02", "m11", "f02", "f06", "f07", "f12"}     # zaten ak saçlı
KIZIL = {"m03", "m06", "m09", "m15", "f03", "f10", "f16"}


def otsu(v):
    h, e = np.histogram(v, 64, (0, 1))
    c = (e[:-1] + e[1:]) / 2
    w = np.cumsum(h)
    m = np.cumsum(h * c)
    b = (m[-1] * w - m * w[-1]) ** 2 / np.maximum(w * (w[-1] - w), 1e-9)
    return c[np.argmax(b[:-1])]


def ak(im, ad, yan):
    A = np.asarray(im.convert("RGBA")).astype(np.float32) / 255
    h, w = A.shape[:2]
    rgb, al = A[..., :3], A[..., 3]
    lum = rgb @ np.array([0.30, 0.55, 0.15], np.float32)
    mx, mn = rgb.max(-1), rgb.min(-1)
    doy = (mx - mn) / np.maximum(mx, 1e-3)
    ic = al > 0.6
    if ad in KIZIL:      # kızıl ve kestane: saç tenden daha doygun ve koyu
        p = doy - 0.75 * lum
        t = otsu(np.clip(p[ic], 0, 1))
        m = np.clip((p - t) / 0.08 + 0.5, 0, 1)
    else:
        t = min(otsu(lum[ic]), 0.36)
        m = np.clip((t - lum) / 0.06 + 0.5, 0, 1)
        # çene altı gölgesi de koyudur ama ten gibi doygundur: saçın renginden (tepedeki koyu yer) uzaksa saç değildir
        tepe = ic & (lum < t)
        tepe[int(h * 0.42):] = False
        if tepe.sum() > 20:
            s0, l0 = np.median(doy[tepe]), np.median(lum[tepe])
            yer = np.linspace(0, 1, h)[:, None]
            kati = np.where((yer > 0.5) & (ad[0] == "m"), 1.0, 0.35)          # erkekte alt yarıda sıkı bak
            fark = np.maximum(0, doy - s0 - 0.03) * 2.2 + np.maximum(0, lum - l0 - 0.05) * 2.6
            m *= np.clip(1.6 - kati * fark / 0.16, 0, 1)
    if ad[0] == "f" and yan != "b":      # kadında çene ve boyun gölgesi sakal gibi görünmesin
        gy, gx = np.mgrid[0:h, 0:w]
        gx, gy = gx / w, gy / h
        m[(gx > (0.27 if yan == "f" else 0.44)) & (gy > (0.55 if yan == "f" else 0.53))] = 0
    m *= al
    # tüy, bant, boncuk gibi renkli parçalar dışarıda; göz ve kaş gibi küçük kopuk parçalar da
    s = binary_closing(m > 0.5, iterations=1)
    s = binary_opening(s, iterations=1)
    L, n = label(s)
    top = ic.sum()
    tut = np.zeros_like(s)
    for k in range(1, n + 1):
        q = L == k
        if q.sum() > top * 0.045:
            tut |= q
    tut = binary_dilation(tut, iterations=1)
    m = gaussian_filter(m * tut, 0.55)
    ic2 = m > 0.5
    if ic2.sum() < 10:
        return None
    lo, hi = np.percentile(lum[ic2], [8, 94])
    g = np.clip((lum - lo) / max(hi - lo, 0.05), 0, 1)
    g = 0.50 + 0.40 * g ** 0.8
    c = np.dstack([g * 1.0, g * 0.985, g * 0.955, np.clip(m, 0, 1) * al])
    return Image.fromarray((np.clip(c, 0, 1) * 255 + 0.5).astype(np.uint8))


def main(bak=None):
    A = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets/sayfa")
    j = json.load(open(f"{A}/atlas2.json"))
    at = Image.open(f"{A}/atlas2.png").convert("RGBA")
    for k in [k for k in j if re.match(r"p[mf]\d\d_ak[fb]?$", k)]:
        del j[k]
    L, B = [], []
    for k in sorted(j):
        q = re.match(r"p([mf]\d\d)_head([fb]?)$", k)
        if not q or q[1] in AK:
            continue
        r = j[k]
        bas = at.crop((r[0], r[1], r[0] + r[2], r[1] + r[3]))
        g = ak(bas, q[1], q[2])
        if g is None:
            print("saç bulunamadı", k)
            continue
        L.append((k.replace("_head", "_ak"), g, r[4:8]))
        B.append((k, bas, g))
    if bak:
        n = 14
        W = Image.new("RGBA", (n * 150, (len(B) + n - 1) // n * 92), (96, 116, 66, 255))
        for i, (k, b, g) in enumerate(B):
            x, y = i % n * 150, i // n * 92
            W.alpha_composite(b, (x + 2, y + 2))
            c = b.copy()
            c.alpha_composite(g)
            W.alpha_composite(c, (x + 76, y + 2))
        W.resize((W.width * int(os.environ.get("KAT", 1)), W.height * int(os.environ.get("KAT", 1)))).save(bak)
        return
    y0 = max(v[1] + v[3] for v in j.values()) + 8
    yeni = _yerlestir(at, j, L, (y0 + 7) // 8 * 8, 8)
    yeni.save(f"{A}/atlas2.png", optimize=True)
    json.dump(j, open(f"{A}/atlas2.json", "w"), separators=(",", ":"))
    print(len(L), "ak saç katmanı,", yeni.size)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else None)
