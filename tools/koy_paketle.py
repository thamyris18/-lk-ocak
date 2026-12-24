"""Dördüncü resim sayfası: godot/assets/atlas4.png + atlas4.json
 - evlerin çeşitleri: <ad>_v0.._v3 (çatı rengi, yönü ve koyu dış gölgesi ayrı; v1 ve v3 aynalı) + "_snow"
 - korkuluk, avlu çiti, avlu eşyası (tools/blender/koy.py çıktıları)
Çalıştır (depo kökünden): python3 tools/koy_paketle.py <blender çıktı klasörü>
Ev resimleri değişirse (gorsel_pro.py, godot_yeni_sprite.py) yeniden koş."""
import glob, json, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kar
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'godot', 'assets')
KS = 0.8
def yukle(n): return Image.open(f'{A}/{n}.png').convert('RGBA'), json.load(open(f'{A}/{n}.json'))
S = [yukle('atlas'), yukle('atlas2')]
def al(ad):
    for im, j in S:
        if ad in j: x, y, w, h, ax, ay, k = j[ad][:7]; return im.crop((int(x), int(y), int(x + w), int(y + h))), ax, ay, k
    raise KeyError(ad)

# çatının alanı: resmin oranıyla çokgen (yalnız içindeki sıcak renkli yüzey boyanır)
CATI = {
    'b_hut': [(.44, .10), (.58, .10), (.84, .28), (1, .62), (.99, .84), (.70, .82), (.60, .56), (.50, .50), (.33, .55), (.20, .84), (0, .84), (.02, .60), (.18, .28)],
    'b_hut_a1': [(.42, .06), (.62, .06), (.84, .24), (1, .62), (.97, .72), (.76, .72), (.64, .44), (.52, .34), (.40, .40), (.28, .72), (.02, .70), (.04, .58), (.20, .26)],
    'b_hut_a2': [(.44, .08), (.60, .08), (.82, .20), (.99, .42), (.96, .56), (.66, .56), (.60, .45), (.46, .38), (.34, .50), (.30, .60), (.02, .54), (.02, .42), (.20, .20)],
    'b_hut_a3': [(.10, .22), (.42, 0), (.98, .10), (.98, .26), (.74, .32), (.62, .42), (.08, .36)],
    'b_hut_a4': [(.05, .22), (.38, 0), (.92, .12), (.96, .32), (.62, .36), (.06, .32)],
    'b_longhouse_a2': [(0, .46), (.20, .24), (.78, .06), (.84, .14), (1, .50), (.98, .58), (.42, .74), (.26, .34), (.05, .60)],
    'b_longhouse_a3': [(0, .16), (.70, 0), (1, .06), (1, .18), (.45, .44), (.02, .30)],
    'b_longhouse_a4': [(0, .30), (.24, .12), (.98, .20), (1, .38), (.98, .52), (0, .44)],
    'b_store': [], 'b_store_a1': [(.02, .38), (.30, .18), (.72, 0), (.96, .30), (.96, .40), (.62, .46), (.44, .16), (.05, .48)], 'b_store_a2': [(.50, 0), (.90, .20), (.98, .36), (.10, .40), (.14, .24)],
    'b_store_a3': [(.02, .06), (.20, 0), (.98, .10), (.96, .24), (.05, .30)], 'b_store_a4': [(.36, .06), (.98, 0), (.96, .16), (.46, .24), (.48, .42), (.02, .48), (.10, .26)],
    'b_granary_a2': [(.28, .10), (.70, 0), (.96, .28), (.50, .42), (.36, .16), (.06, .38), (.08, .28)], 'b_granary_a3': [(.02, .22), (.26, 0), (.98, .10), (.96, .26), (.02, .32)], 'b_granary_a4': [(.02, .26), (.14, .02), (.80, .02), (.98, .24), (.80, .30), (.04, .34)],
}
# (renk çarpanı, hedef doygunluk, parlaklık eğrisi): eski gri saz, yeni altın saz, yosunlu, koyu kızıl
TON = [None, ((.80, .84, .86), .55, .92), ((1.10, 1.05, .86), .98, 1.08), ((.88, .92, .74), .74, .86)]
DERI = [None, ((.84, .78, .74), .75, .80), ((1.22, 1.14, 1.0), .72, 1.18), ((1.02, .84, .70), 1.10, .92)]     # deri örtü: is karası, açık yeni deri, aşı boyalı
def maske(ad, w, h):
    from PIL import ImageDraw
    m = Image.new('L', (w, h), 0); ImageDraw.Draw(m).polygon([(x * w, y * h) for x, y in CATI[ad]], fill=255)
    return nd.gaussian_filter(np.asarray(m, np.float32) / 255, 2.2)
def boya(im, ad, ton):
    if ton is None or not CATI[ad]: return im
    a = np.asarray(im, np.float32) / 255; c = a[..., :3]; m = maske(ad, im.width, im.height)
    g = np.clip((c[..., 1] - np.maximum(c[..., 0], c[..., 2])) * 12, 0, 1); m = m * (1 - g)
    l = (c @ np.array([.3, .59, .11], np.float32))[..., None]; r = (l + (c - l) * ton[1]) * np.array(ton[0], np.float32) * ton[2]
    c = c * (1 - m[..., None]) + np.clip(r, 0, 1) * m[..., None]
    return Image.fromarray((np.dstack([np.clip(c, 0, 1), a[..., 3]]) * 255 + .5).astype(np.uint8), 'RGBA')
def ayna(im):
    """aynala, sonra ışığı düzelt: güneş yine soldan gelsin"""
    a = np.asarray(im.transpose(Image.FLIP_LEFT_RIGHT), np.float32) / 255; h, w = a.shape[:2]
    lu = nd.gaussian_filter((a[..., :3] @ np.array([.3, .59, .11], np.float32)) * a[..., 3], w * .10) / (nd.gaussian_filter(a[..., 3], w * .10) + .02)
    k = 1.10 - .22 * np.linspace(0, 1, w, dtype=np.float32)[None, :]; k = k * (1 + .35 * (np.median(lu[a[..., 3] > .5]) - lu))
    return Image.fromarray((np.dstack([np.clip(a[..., :3] * k[..., None], 0, 1), a[..., 3]]) * 255 + .5).astype(np.uint8), 'RGBA')
def golge(im, ax, ay, k, guc=.62):
    """koyu yumuşak dış gölge: ev arkasındaki evden ayrılır (üstte belirgin, dipte yok)"""
    p = int(5 * k); c = Image.new('RGBA', (im.width + 2 * p, im.height + 2 * p)); c.paste(im, (p, p)); a = np.asarray(c, np.float32) / 255
    g = nd.gaussian_filter(nd.grey_dilation((a[..., 3] > .6).astype(np.float32), size=(int(1.4 * k),) * 2), 1.5 * k)
    y = np.linspace(0, 1, c.height, dtype=np.float32)[:, None]; g = np.clip(g * 1.35, 0, 1) * guc * np.clip((.86 - y) / .25, 0, 1)
    al_ = a[..., 3]; o = al_ + g * (1 - al_); rgb = (a[..., :3] * al_[..., None] + np.array([.055, .035, .02], np.float32) * (g * (1 - al_))[..., None]) / np.maximum(o, 1e-4)[..., None]
    return Image.fromarray((np.dstack([rgb, o]) * 255 + .5).astype(np.uint8), 'RGBA'), ax + p, ay + p, k
def kirp(im, ax, ay, k, pad=2):
    b = im.getchannel('A').point(lambda v: 255 if v > 4 else 0).getbbox(); b = (max(0, b[0] - pad), max(0, b[1] - pad), min(im.width, b[2] + pad), min(im.height, b[3] + pad))
    return im.crop(b), ax - b[0], ay - b[1], k
def kucult(im, ax, ay, k, f): return im.resize((round(im.width * f), round(im.height * f)), Image.LANCZOS), ax * f, ay * f, k * f

out = {}
for ad in CATI:
    im, ax, ay, k = al(ad); ton = DERI if ad in ('b_hut', 'b_hut_a1', 'b_store_a1') else TON
    for v in range(4 if 'hut' in ad or 'house' in ad else 2):   # depo ve ambar iki çeşit
        q = boya(im, ad, ton[v]); x = ax
        if v % 2: q = ayna(q); x = im.width - ax
        out[f'{ad}_v{v}'] = kirp(*golge(q, x, ay, k))
        s, sx, sy, sk = kucult(q, x, ay, k, KS if k > 3.5 else .9); s = kar.snow(s, v * 7 + 3)
        out[f'{ad}_v{v}_snow'] = kirp(*golge(s, sx, sy, sk, .5))
UP_ = {'korkuluk': (56, 66, 9), 'cit_': (44, 44, 16), 'av_': (56, 46, 14)}
for f in sorted(glob.glob(sys.argv[1] + '/*.png')):
    n = os.path.basename(f)[:-4]
    for p, (w, h, up) in UP_.items():
        if n.startswith(p): im = Image.open(f).convert('RGBA'); out[n] = kirp(im, im.width / 2, im.height - up * 4, 4)
W = 2048; x = y = h = 0; J = {}; yer = []
for n in sorted(out, key=lambda q: (-out[q][0].height, q)):
    im, ax, ay, k = out[n]
    if x + im.width > W: x = 0; y += h; h = 0
    J[n] = [x, y, im.width, im.height, round(ax, 2), round(ay, 2), round(k, 4)]; yer.append((im, x, y)); x += im.width; h = max(h, im.height)
T = Image.new('RGBA', (W, (y + h + 3) // 4 * 4))
for im, x, y in yer: T.paste(im, (x, y))
T.save(f'{A}/atlas4.png', optimize=True); json.dump(J, open(f'{A}/atlas4.json', 'w'), separators=(',', ':')); print(T.size, len(J), os.path.getsize(f'{A}/atlas4.png'))
