"""24 Aralık genel tarama resimleri → üçüncü sayfa (atlas3): post altında uyuyanlar (tools/blender/ara.py çıktısı), karlı kütük,
su birikintileri, bütün kelebek, çiçek tacı ve tek çiçek, koyulaştırılmış oturma kütüğü.
Çalıştır (depo kökünden): python3 tools/ara_paketle.py <blender çıktı klasörü> [önizleme.png]"""
import json, math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kar
from atlas_ekle import A, ekle, kirp

def al(sayfa, ad):
    q = json.load(open(f'{A}/{sayfa}.json'))[ad]; x, y, w, h = (int(v) for v in q[:4])
    return Image.open(f'{A}/{sayfa}.png').convert('RGBA').crop((x, y, x + w, y + h)), q[4], q[5], q[6]
def cikar(a): return Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8), 'RGBA')
def gurultu(h, w, s, sd): return kar._noise(h, w, s, sd)

def kutuk_kar():
    """kesik ağaç kışın: kökler kar yığınında, yosun sönük, kesiğin üstünde kalın kar yastığı"""
    im, ax, ay, k = al('atlas', 'r_stump'); a = np.asarray(im, np.float32) / 255; h, w = a.shape[:2]
    lu = a[..., :3] @ np.array([.3, .59, .11], np.float32); ye = np.clip((a[..., 1] - np.maximum(a[..., 0] * .94, a[..., 2])) * 16, 0, 1)
    c = a[..., :3] * (1 - ye[..., None]) + (lu[..., None] * np.array([.98, .80, .62])) * ye[..., None]; c *= np.array([.92, .94, 1.0])                  # yosun solar
    b = np.asarray(kar.snow(cikar(np.dstack([c, a[..., 3]])), 5, cap=13, dust=.45, foot=1.0), np.float32) / 255
    Y, X = np.mgrid[0:h, 0:w].astype(np.float32); n = gurultu(h, w, 16, 3) * .65 + gurultu(h, w, 6, 4) * .35; al_ = b[..., 3]
    def ort(b, m, isik):
        r = np.stack([isik * .955, isik * .98, isik * 1.03], -1); o = b.copy(); o[..., :3] = b[..., :3] * (1 - m[..., None]) + np.clip(r, 0, 1) * m[..., None]; o[..., 3] = np.maximum(al_, m); return o
    d = np.sqrt(((X - 111) / 47) ** 2 + ((Y - 93) / 24) ** 2) + (n - .5) * .22; t = np.clip((Y - 69) / 48, 0, 1)
    b = ort(b, np.clip((1 - d) * 9, 0, 1), .99 - .20 * t ** 2.2 - .10 * np.clip((X - 111) / 47, 0, 1) + (n - .5) * .05)
    ks = 205 - ((X - 111) / 111) ** 2 * 62 - 40 * n; z = Y - ks                                                                                    # dibe yığılan kar: kökleri örter
    uz = nd.distance_transform_edt(np.pad(al_ > .5, 1))[1:-1, 1:-1] + (gurultu(h, w, 11, 12) - .5) * 14; ic = np.clip(uz / 34, 0, 1); m = np.clip(z / 7, 0, 1) * (al_ > .25)
    b = ort(b, m, np.clip(.80 + .10 * ic - .10 * np.exp(-z / 5) + (gurultu(h, w, 9, 8) - .5) * .06, 0, 1))
    b[..., 3] = al_ * (1 - np.clip((Y - 118) / 50, 0, 1) * (1 - ic ** 1.2))                                                                                                # yığının kenarı zemindeki kara karışır
    return cikar(b), ax, ay, k

def golcuk(i):
    """yağmur birikintisi: girintili kıyı, çamurlu ıslak kenar, gökyüzünü donuk yansıtan su"""
    W, H = 144, 72; r = np.random.default_rng(90 + i); Y, X = np.mgrid[0:H, 0:W].astype(np.float32); f = np.zeros((H, W), np.float32)
    for q in range(6 + i % 2):
        cx, cy = W / 2 + r.uniform(-38, 38), H / 2 + r.uniform(-13, 13); rx = r.uniform(12, 25); f += np.exp(-(((X - cx) / rx) ** 2 + ((Y - cy) / (rx * .5)) ** 2))
    f += (gurultu(H, W, 12, 20 + i) - .5) * .55 + (gurultu(H, W, 5, 40 + i) - .5) * .22
    kn = np.minimum(np.minimum(X, W - X) / 16, np.minimum(Y, H - Y) / 9); f *= np.clip(kn, 0, 1)
    su = np.clip((f - .66) * 6, 0, 1); ka = np.clip((f - .30) / .36, 0, 1)                                                                          # su ve ıslak çamur
    t = Y / H; bu = gurultu(H, W, 18, 60 + i); der = np.clip((f - .7) * 1.2, 0, 1)
    ay = np.stack([.40 - .12 * t, .455 - .13 * t, .48 - .14 * t], -1) * (1 - .22 * der[..., None]) + ((bu - .45) * .22)[..., None] * np.array([1, 1.03, 1.08])
    ust = np.clip(su - nd.shift(su, (3.0, 0), order=1), 0, 1); alt = np.clip(su - nd.shift(su, (-1.6, 0), order=1), 0, 1); ay = ay * (1 - .40 * ust[..., None]) + np.array([.62, .68, .70]) * (.13 * alt[..., None])
    ca = np.array([.150, .120, .080]) * (1 + (gurultu(H, W, 4, 80 + i) - .5) * .5)[..., None]; c = ca * (1 - su[..., None]) + ay * su[..., None]
    return cikar(np.dstack([c, nd.gaussian_filter(np.maximum(ka ** 1.4 * .50, su * .86), .8)])), W / 2, H / 2, 4

def bez(P, n=24):
    P = np.array(P, float); t = np.linspace(0, 1, n)[:, None]; return (1 - t) ** 3 * P[0] + 3 * (1 - t) ** 2 * t * P[1] + 3 * (1 - t) * t ** 2 * P[2] + t ** 3 * P[3]
def kelebek():
    """yukarıdan bakılan bütün kelebek: beyaz kanat (oyunda renklenir), koyu kenar ve damar, tüylü gövde, duyarga"""
    S = 10; W, H = 72, 56; im = Image.new('RGBA', (W * S, H * S)); d = ImageDraw.Draw(im)
    def kanat(P, ic, kn, y):
        for s in (1, -1):
            N = [(W / 2 * S + s * x * S, H / 2 * S + yy * S) for q in P for x, yy in bez(q)]; d.polygon(N, fill=kn)
            M = np.array(N); o = M.mean(0) * .72 + np.array([W / 2 * S, H / 2 * S]) * .28; d.polygon([tuple(o + (m - o) * ic) for m in M], fill=(255, 255, 255, 255))
            for a in y: d.line([(W / 2 * S, H / 2 * S + a[1] * 2), (W / 2 * S + s * a[2] * S, H / 2 * S + a[3] * S)], fill=(90, 76, 70, 150), width=5)
            for x, yy, r in [(a[4], a[5], a[6]) for a in y if len(a) > 4]: d.ellipse([W / 2 * S + s * x * S - r * S, H / 2 * S + yy * S - r * S, W / 2 * S + s * x * S + r * S, H / 2 * S + yy * S + r * S], fill=(62, 48, 44, 230))
    kn = (52, 38, 34, 255)
    kanat([[(1, 2), (10, 2), (24, 8), (21, 17)], [(21, 17), (19, 26), (8, 24), (1, 6)]], .80, kn, [(0, 3, 17, 13, 15.5, 17, 1.6), (0, 3, 12, 20)])
    kanat([[(1, 1), (4, -12), (20, -27), (31, -23)], [(31, -23), (36, -12), (20, 4), (1, 4)]], .82, kn, [(0, -2, 28, -18, 26, -14, 1.9), (0, -2, 25, -9), (0, -2, 18, -2)])
    im = im.filter(ImageFilter.GaussianBlur(S * .35)); d = ImageDraw.Draw(im); m = (W / 2 * S, H / 2 * S); g = (46, 34, 30, 255)
    d.ellipse([m[0] - 1.9 * S, m[1] - 4 * S, m[0] + 1.9 * S, m[1] + 15 * S], fill=g); d.ellipse([m[0] - 2.4 * S, m[1] - 8 * S, m[0] + 2.4 * S, m[1] + 1 * S], fill=(66, 50, 42, 255)); d.ellipse([m[0] - 1.9 * S, m[1] - 11 * S, m[0] + 1.9 * S, m[1] - 7 * S], fill=g)
    for s in (1, -1):
        L = [(m[0] + s * x * S, m[1] + y * S) for x, y in bez([(.8, -10), (2, -15), (5, -18), (8, -21)])]; d.line(L, fill=g, width=6); d.ellipse([L[-1][0] - 8, L[-1][1] - 8, L[-1][0] + 8, L[-1][1] + 8], fill=g)
    return im.resize((W, H), Image.LANCZOS), W / 2, H / 2, 4

def cicek_ciz(d, x, y, r, renk, S, n=6, don=0.0):
    for q in range(n):
        a = math.tau * q / n + don; cx, cy = x + math.cos(a) * r * .56, y + math.sin(a) * r * .56; k = r * .50
        d.ellipse([(cx - k) * S, (cy - k) * S, (cx + k) * S, (cy + k) * S], fill=tuple(int(c * (.80 if math.sin(a) > .3 else 1)) for c in renk) + (255,))
    k = r * .34; d.ellipse([(x - k) * S, (y - k) * S, (x + k) * S, (y + k) * S], fill=(232, 176, 44, 255)); k = r * .17; d.ellipse([(x - k * 1.4) * S, (y - k * 1.5) * S, (x + k * .5) * S, (y + k * .4) * S], fill=(255, 226, 130, 255))
def cic():
    """tek çiçek: beyaz taç yaprak oyunda renklenir"""
    S = 8; im = Image.new('RGBA', (28 * S, 28 * S)); cicek_ciz(ImageDraw.Draw(im), 14, 14, 12, (255, 255, 255), S); return im.resize((28, 28), Image.LANCZOS), 14, 14, 8
RENK = [(244, 240, 228), (240, 178, 52), (166, 116, 214), (222, 92, 92), (244, 168, 190)]
def tac(i):
    """başa takılan çiçek tacı: yapraklı sürgün üstünde çiçekler"""
    S = 8; W, H = 88, 40; im = Image.new('RGBA', (W * S, H * S)); d = ImageDraw.Draw(im); r = np.random.default_rng(7 + i)
    yer = lambda x: (W / 2 + x, 17 + .010 * x * x)
    d.line([tuple(v * S for v in yer(x)) for x in np.linspace(-32, 32, 40)], fill=(58, 84, 34, 255), width=5 * S)
    for q in range(26):
        x, y = yer(r.uniform(-33, 33)); a = r.uniform(0, math.tau); l = r.uniform(5, 8); u = (math.cos(a), math.sin(a)); s = (-u[1] * 1.9, u[0] * 1.9)
        d.polygon([(x * S, y * S), ((x + u[0] * l * .5 + s[0]) * S, (y + u[1] * l * .5 + s[1]) * S), ((x + u[0] * l) * S, (y + u[1] * l) * S), ((x + u[0] * l * .5 - s[0]) * S, (y + u[1] * l * .5 - s[1]) * S)], fill=[(74, 108, 40, 255), (96, 134, 52, 255), (52, 80, 30, 255)][q % 3])
    for q, x in enumerate((-27, -14.5, 0, 14.5, 27)): cicek_ciz(d, *yer(x), 6.6 if q % 2 else 7.6, RENK[(q * 2 + i) % 5], S, 6 if q % 2 else 7, q * .7)
    return im.resize((W, H), Image.LANCZOS), W / 2, 17, 8

def sira():
    """oturma kütüğünün üstü göz alıyordu: kullanılmış ahşap rengi"""
    im, ax, ay, k = al('atlas3', 'b_kutuk'); a = np.asarray(im, np.float32) / 255; c = a[..., :3]; lu = c @ np.array([.3, .59, .11], np.float32); h, w = lu.shape
    if np.percentile(lu[a[..., 3] > .5], 90) < .6: return im, ax, ay, k                                                                      # zaten koyultulmuş
    m = np.clip((lu - .42) * 6, 0, 1) * np.clip((30 - np.arange(h, dtype=np.float32)[:, None]) / 4, 0, 1); da = gurultu(h, w, 40, 2); lif = nd.gaussian_filter1d(np.random.default_rng(3).random((h, w)), 14, axis=1); lif = (lif - lif.mean()) / lif.std()
    r = c * np.array([.62, .54, .45]) * (1 + .10 * lif[..., None] + .18 * (da[..., None] - .5)); return cikar(np.dstack([c * (1 - m[..., None]) + r * m[..., None], a[..., 3]])), ax, ay, k

def aniz(v):
    """karlı tarlada anız: dibi karda, ucu soluk (assets/sayfa/ekin.png'nin 4. satırından; eski 3 piksel/birimlik sayfa yalnız bunun için duruyor)"""
    c = Image.open(f'{A}/ekin.png').convert('RGBA').crop((v * 288, 864, v * 288 + 288, 1080)); b = c.getbbox(); a = np.asarray(c.crop(b), np.float32) / 255; h, w = a.shape[:2]; al_ = a[..., 3]
    ust = np.zeros((h, w), np.float32); d = np.zeros(w, np.float32)
    for y in range(h): d = np.where(al_[y] > .35, d + 1, 0); ust[y] = d                                                                       # sapın ucundan aşağı uzaklık
    kr = np.clip((ust - 4.5) / 4.5, 0, 1); c2 = a[..., :3] * np.array([.92, .90, .92]) * .72 + .28 * np.array([.80, .84, .86])
    c2 = c2 * (1 - kr[..., None] * .85) + np.array([.84, .875, .89]) * kr[..., None] * .85
    return cikar(np.dstack([c2, al_ * (1 - .85 * kr) * .80])), 144 - b[0], 156 - b[1], 3

def taban(sayfa, ad):
    """korkuluk ve kardan adamın dibindeki ak tabak: rengi yerdeki kara yaklaşır, kenarı erir (yerinde değişir)"""
    j = json.load(open(f'{A}/{sayfa}.json')); q = [int(v) for v in j[ad][:4]]; S = Image.open(f'{A}/{sayfa}.png').convert('RGBA'); im = S.crop((q[0], q[1], q[0] + q[2], q[1] + q[3]))
    a = np.asarray(im, np.float32) / 255; h, w = a.shape[:2]; c = a[..., :3]; al_ = a[..., 3]; lu = c @ np.array([.3, .59, .11], np.float32); Y = np.arange(h, dtype=np.float32)[:, None]
    sat = c.max(-1) - c.min(-1); alt = np.clip((Y - (j[ad][5] - 14)) / 8, 0, 1); k = np.clip((lu - .55) * 5, 0, 1) * np.clip((.16 - sat) * 12, 0, 1) * alt
    if (al_[-3:] > .5).sum() == 0 and al_[-6:].max() < .5: return                                                                              # zaten eritilmiş
    uz = nd.distance_transform_edt(np.pad(al_ > .5, 1))[1:-1, 1:-1] + (gurultu(h, w, 7, 12) - .5) * 5; ic = np.clip(uz / 13, 0, 1)
    c = c * (1 - k[..., None]) + np.clip(lu[..., None] * np.array([.90, .93, .93]) * (.84 + .10 * ic[..., None]), 0, 1) * k[..., None]
    b = cikar(np.dstack([c, al_ * (1 - alt * (1 - ic ** 1.1) * np.clip(k * 2 + .5, 0, 1))])); S.paste(b, (q[0], q[1])); S.save(f'{A}/{sayfa}.png', optimize=True)

L = [('r_stump_snow', *kutuk_kar()), ('kelebek_b', *kelebek()), ('cic', *cic()), ('b_kutuk', *sira())]
L += [(f'golcuk{i}', *golcuk(i)) for i in range(4)] + [(f'tac{i}', *tac(i)) for i in range(3)] + [(f'aniz_kar{i}', *aniz(i)) for i in range(4)]
for i in range(3):
    im = Image.open(f'{sys.argv[1]}/uyku{i}.png').convert('RGBA'); L.append((f'uyku{i}', *kirp(im, im.width / 2, im.height - 40), 4))
if len(sys.argv) > 2:
    S = Image.new('RGB', (1500, 760), (104, 112, 74)); x = y = 8; h = 0
    for n, im, ax, ay, k in L:
        z = 2; im = im.resize((im.width * z, im.height * z), Image.LANCZOS)
        if x + im.width > 1490: x = 8; y += h + 8; h = 0
        S.paste(im, (x, y), im); x += im.width + 10; h = max(h, im.height)
    S.save(sys.argv[2])
else:
    ekle(L)
    for s, n in (('atlas4', 'korkuluk0_snow'), ('atlas4', 'korkuluk1_snow'), ('atlas3', 'kardan0'), ('atlas3', 'kardan1'), ('atlas3', 'kardan2')): taban(s, n)
