"""Kart resmi: duvarı kırmızı el izleriyle dolu mağara (sahne.gd s_el, s_el2).
python3 tools/el_magara.py <sp_cave'in büyütülmüş resmi>   -> godot/assets/manzara/elmagara.png, elmagara2.png (yeni eller de basılmış)
El izi çizim değil boya gibi durur: kayanın gölgesiyle çarpılır, pürüzde kopar; bir kısmı ağızdan püskürtme (elin çevresi boyalı).
Hikâyeye uyar: eski ellerin hepsi aynı yöne bakar, en alttaki küçük elin serçe parmağı yoktur."""
import os, sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, affine_transform

N = 256
Y, X = np.mgrid[0:N, 0:N].astype(np.float32)
X = (X - N / 2) / (N * 0.42); Y = -(Y - N * 0.60) / (N * 0.42)


def _kapsul(x0, y0, x1, y1, r0, r1):
    px, py, dx, dy = X - x0, Y - y0, x1 - x0, y1 - y0
    t = np.clip((px * dx + py * dy) / (dx * dx + dy * dy), 0, 1)
    return np.hypot(px - dx * t, py - dy * t) - (r0 + (r1 - r0) * t)


def _yum(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def el(r, serce=True):
    """elin kenarına uzaklık (içeride eksi); boyu ~1.25 birim. r: elden ele değişsin"""
    s = lambda k: 1 + r.uniform(-k, k)
    ac = r.uniform(0.85, 1.2)
    d = _yum(_kapsul(-0.10, -0.16, -0.12, 0.13, 0.19, 0.17), _kapsul(0.09, -0.18, 0.11, 0.11, 0.19, 0.16), 0.10)
    for x, aci, uz, en in ((-0.205, -13, 0.41, 0.072), (-0.07, -4, 0.47, 0.076), (0.07, 5, 0.43, 0.073), (0.20, 16, 0.33, 0.062)):
        if aci == 16 and not serce:
            uz = 0.07
        a = np.radians(aci * ac)
        uz *= s(0.06)
        d = _yum(d, _kapsul(x * 0.92, 0.12, x + np.sin(a) * (uz + 0.1), 0.17 + np.cos(a) * (uz + 0.02), en, en * 0.90), 0.045)
    a = np.radians(-58 * s(0.12))
    return _yum(d, _kapsul(-0.17, -0.12, -0.17 + np.sin(a) * 0.40, -0.10 + np.cos(a) * 0.42, 0.088, 0.070), 0.07)


def bas(r, d, puskur):
    """bir el izinin örtmesi (0-1)"""
    gur = gaussian_filter(r.random((N, N)).astype(np.float32), 5.0); gur = (gur - gur.mean()) / gur.std()
    ince = gaussian_filter(r.random((N, N)).astype(np.float32), 1.3); ince = (ince - ince.mean()) / ince.std()
    if puskur:                                       # el duvara konur, boya ağızdan püskürtülür: çevresi kırmızı, içi kaya
        en = np.clip(0.20 + 0.04 * gur, 0.11, 0.30)
        q = np.clip(1.25 - np.clip(d, 0, 9) / en, 0, 1) ** 1.2 * np.clip(d / 0.03 + 0.5 + 0.3 * ince, 0, 1)
        return np.clip(q * (0.95 + 0.20 * ince), 0, 1)
    ic = np.clip((-d + 0.012 * gur) / 0.028 + 0.5, 0, 1)
    avuc = np.exp(-((X + 0.02) ** 2 + (Y + 0.03) ** 2) / 0.018)     # avucun çukuru az değer
    return ic * np.clip(0.94 + 0.20 * gur + 0.16 * ince - 0.42 * avuc, 0.10, 1)


def boya(im, L, tohum):
    """L: (x, y, boy, dönme°, püskürtme mi, serçe parmak var mı, renk) — x, y, boy resmin enine oranla"""
    a = np.asarray(im).astype(np.float32) / 255
    h, w = a.shape[:2]
    c = a[..., :3].copy()
    isik = gaussian_filter(c.mean(2), 1.0)
    for i, (x, y, boy, don, pus, ser, renk) in enumerate(L):
        r = np.random.default_rng(tohum + i)
        m = bas(r, el(r, ser), pus)
        k = boy * w / (N * 0.55)                       # resim pikseli / çizim pikseli
        t = np.radians(don)
        M = np.array([[np.cos(t), -np.sin(t)], [np.sin(t), np.cos(t)]]) / k
        o = np.array([N * 0.52, N / 2]) - M @ np.array([y * h, x * w])
        m = affine_transform(m, M, o, output_shape=(h, w), order=1)
        m = m * np.clip((isik - 0.10) / 0.16, 0, 1)            # yarığın karanlığına boya girmez
        renk = np.array(renk, np.float32)
        kat = c * renk * 1.75 + renk * 0.10                     # kayanın dokusu boyanın altından görünür
        c = c * (1 - m[..., None] * 0.93) + kat * m[..., None] * 0.93
    a[..., :3] = c
    return Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8))


if __name__ == "__main__":
    im = Image.open(sys.argv[1]).convert("RGBA")
    b = os.path.splitext(sys.argv[1])[0] + ".a.png"
    if os.path.exists(b):
        im.putalpha(Image.open(b).convert("L").resize(im.size, Image.LANCZOS))
    im = im.crop(im.getbbox())
    im = im.resize((760, round(760 * im.height / im.width)), Image.LANCZOS)
    K, S = (0.74, 0.17, 0.10), (0.66, 0.25, 0.12)
    ESKI = [(0.500, 0.125, 0.115, 24, 0, 1, K), (0.600, 0.215, 0.134, 21, 1, 1, K), (0.440, 0.245, 0.123, 26, 1, 1, S), (0.330, 0.250, 0.105, 23, 0, 1, K),
            (0.545, 0.400, 0.105, 24, 0, 1, K), (0.430, 0.425, 0.100, 21, 0, 1, S), (0.225, 0.385, 0.125, 25, 1, 1, K), (0.325, 0.420, 0.090, 27, 0, 1, K),
            (0.720, 0.225, 0.100, 22, 0, 1, S), (0.735, 0.370, 0.129, 24, 1, 1, K), (0.845, 0.420, 0.095, 23, 0, 1, K), (0.655, 0.480, 0.085, 26, 0, 1, S),
            (0.150, 0.535, 0.098, 22, 0, 1, K), (0.275, 0.600, 0.105, 24, 0, 1, S), (0.815, 0.560, 0.101, 25, 1, 1, S), (0.245, 0.730, 0.066, 24, 0, 0, K)]
    Y1, Y2 = (1.0, 0.42, 0.14), (1.0, 0.34, 0.17)
    YENI = [(0.395, 0.330, 0.100, -4, 0, 1, Y1), (0.640, 0.330, 0.104, 3, 0, 1, Y2), (0.225, 0.500, 0.092, -8, 0, 1, Y2), (0.765, 0.480, 0.095, 6, 0, 1, Y1), (0.560, 0.290, 0.060, 0, 0, 1, Y1)]
    D = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "godot/assets/manzara")
    boya(im, ESKI, 40).save(f"{D}/elmagara.png", optimize=True)
    boya(im, ESKI + YENI, 40).save(f"{D}/elmagara2.png", optimize=True)
    print("tamam", im.size)
