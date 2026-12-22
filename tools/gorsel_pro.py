"""Üçüncü resim sayfası: godot/assets/atlas3.png + atlas3.json
 - tools/blender/yapilar.py çıktıları (kule, taş anıt, taş yol, ot, çiçek, çekiç)
 - mevcut bina/çalı/kaya resimlerinin karlı hâlleri (tools/kar.py)
 - yumuşak duman, alev, kelebek kanadı, yaprak, kar tanesi
Ayrıca atlas.png'deki kesim kırıntılarını (komşu resimden kalan parçalar) siler.
Çalıştır: python tools/gorsel_pro.py <blender çıktı klasörü>   (agac_taban.py ve godot_yeni_sprite.py'den SONRA)"""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kar
R = sys.argv[1]; A = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'godot', 'assets')
KS = 0.8                                     # karlı hâller %80 boyda (bellek)

def load(n): return Image.open(f'{A}/{n}.png').convert('RGBA'), json.load(open(f'{A}/{n}.json'))

# ---- kırıntı temizliği ----
im1, j1 = load('atlas')
px = np.array(im1); n_clean = 0
for k, v in j1.items():
    if not k.startswith(('ic_', 'r_', 'b_', 's_')) or k.startswith(('ic_rain', 'ic_snow', 'ic_dust')): continue
    x, y, w, h = map(int, v[:4]); sub = px[y:y + h, x:x + w]
    lab, n = nd.label(sub[..., 3] > 8, np.ones((3, 3)))
    if n < 2: continue
    ar = nd.sum(np.ones_like(lab), lab, range(1, n + 1)); big = ar.max(); ob = nd.find_objects(lab)
    for q in range(n):
        s = ob[q]; edge = s[0].start <= 1 or s[1].start <= 1 or s[0].stop >= h - 1 or s[1].stop >= w - 1
        if ar[q] < big * .06 and edge:
            sub[lab == q + 1] = 0; n_clean += 1
im1 = Image.fromarray(px, 'RGBA')
if n_clean: im1.save(f'{A}/atlas.png', optimize=True)
print('temizlenen kırıntı:', n_clean)
im2, j2 = load('atlas2')

out = {}                                     # ad -> (resim, ax, ay, K)
def trim(im, ax, ay, pad=2):
    b = im.getchannel('A').point(lambda a: 255 if a > 4 else 0).getbbox()
    b = (max(0, b[0] - pad), max(0, b[1] - pad), min(im.width, b[2] + pad), min(im.height, b[3] + pad))
    return im.crop(b), ax - b[0], ay - b[1]
def tone(im, k=1.0, sat=1.0):
    a = np.asarray(im).astype(np.float32); l = a[..., :3].mean(-1, keepdims=True)
    a[..., :3] = np.clip((l + (a[..., :3] - l) * sat) * k, 0, 255); return Image.fromarray(a.astype(np.uint8), 'RGBA')

# ---- Blender resimleri: (ayak noktasının alttan payı) ----
UP = {'b_anit': 24, 'b_tower': 24, 's_tower': 24, 'ot': 4, 'cicek': 7, 'ic_cekic': 21}
for f in sorted(os.listdir(R)):
    if not f.endswith('.png'): continue
    n = f[:-4]; im = Image.open(f'{R}/{f}').convert('RGBA')
    if n.startswith('yol'):
        # kenar: elmas biçiminde, gürültüyle dağılan yumuşak geçiş (komşu kareyle kaynaşır)
        h, w = im.height, im.width; yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
        d = np.abs(xx - w / 2) / (32 * 4) + np.abs(yy - h / 2) / (16 * 4)
        d += (kar._noise(h, w, 22, 5 + int(n[3])) - .5) * .42 + (kar._noise(h, w, 7, 9 + int(n[3])) - .5) * .16
        a = np.array(tone(im, 1.12, .45) if 'snow' in n else im); a[..., 3] = (a[..., 3] * np.clip((1.34 - d) / .26, 0, 1)).astype(np.uint8)
        im = Image.fromarray(a, 'RGBA'); ax, ay = w / 2, h / 2
    else:
        u = next(v for k, v in UP.items() if n.startswith(k)); ax, ay = im.width / 2, im.height - u * 4
        if n.startswith('b_anit'): im = tone(im, 1.0 if 'snow' in n else 1.22)
    im, ax, ay = trim(im, ax, ay); out[n] = (im, ax, ay, 4)

# ---- karlı hâller ----
SEL = ('b_', 'r_bush', 'r_rock', 'hl_rock', 'wl_', 'camp_tent', 'camp_ruin', 'sp_')
SKIP = ('b_well', 'b_menhir', 'b_wattle', 'sp_salt', 'sp_ochre', 'wl_wall_s', 'wl_swall_s', 'wl_fence_s')
for im, j in ((im1, j1), (im2, j2)):
    for k, v in j.items():
        if not k.startswith(SEL) or k.endswith('_snow') or (k.startswith(SKIP) and not k.endswith('_seg')) or k + '_snow' in out: continue
        x, y, w, h = map(int, v[:4]); a = im.crop((x, y, x + w, y + h)).convert('RGBA')
        q = kar.snow(a, sum(map(ord, k)), foot=0.0 if k.startswith('wl_') or 'totem' in k else 0.86, cap=20.0 if 'rock' in k else (4.0 if 'fire' in k else 9.0), dust=0.35 if 'fire' in k else 0.95)
        q = q.resize((round(w * KS), round(h * KS)), Image.LANCZOS)
        out[k + '_snow'] = (q, v[4] * KS, v[5] * KS, v[6] * KS)

# ---- alev: ocak alevinin yalnız ışıyan kısmı (yanan ağaç/bina ve çağ ocakları) ----
for i in range(4):
    v = j2[f'fire_fl{i}']; x, y, w, h = map(int, v[:4]); a = np.array(im2.crop((x, y, x + w, y + h))).astype(np.float32)
    t = np.clip((a[..., 0] - 150) / 70, 0, 1) * np.clip((a[..., 0] - a[..., 2] - 40) / 50, 0, 1)
    a[..., 3] *= nd.gaussian_filter(t, .8); im = Image.fromarray(a.astype(np.uint8), 'RGBA')
    im, ax, ay = trim(im, v[4], v[5] + 1); out[f'alev{i}'] = (im, ax, ay, 4)
# ---- duman topağı (beyaz, oyunda boyanır) ----
for i in range(3):
    s = 96; yy, xx = np.mgrid[0:s, 0:s].astype(np.float32); d = np.hypot(xx - s / 2, yy - s / 2) / (s / 2)
    n = kar._noise(s, s, 24, 40 + i) * .6 + kar._noise(s, s, 9, 50 + i) * .4
    al = np.clip((1 - d) * 2.1 - (1 - n) * .75, 0, 1) * np.clip((1 - d) * 5, 0, 1)
    li = np.clip(.84 + .22 * (n - .5) + .16 * (.5 - yy / s), 0, 1)
    out[f'duman{i}'] = (Image.fromarray((np.dstack([li, li, li, al]) * 255).astype(np.uint8), 'RGBA'), 48, 48, 4)
# ---- kelebek kanadı (sağ; beyaz zemin, koyu kenar), yaprak ----
S = 8; im = Image.new('RGBA', (28 * S, 32 * S)); d = ImageDraw.Draw(im)
def blob(pts, c): d.polygon([(x * S, y * S) for x, y in pts], fill=c)
up = [(1, 15), (6, 6), (14, 1), (23, 1), (27, 5), (25, 12), (17, 17), (5, 18)]; lo = [(2, 16), (12, 17), (20, 20), (21, 26), (15, 31), (8, 28), (3, 21)]
for p in (up, lo):
    blob(p, (40, 28, 22, 255)); cx = sum(x for x, _ in p) / len(p); cy = sum(y for _, y in p) / len(p)
    blob([(cx + (x - cx) * .74 - .6, cy + (y - cy) * .74) for x, y in p], (255, 255, 255, 255))
    d.ellipse([(cx + 2.4) * S, (cy - 2.6) * S, (cx + 5.4) * S, (cy + .4) * S], fill=(70, 48, 36, 255))
out['kelebek'] = (im.filter(ImageFilter.GaussianBlur(S * .7)).resize((28, 32), Image.LANCZOS), 0, 16, 4)
im = Image.new('RGBA', (36 * S, 20 * S)); d = ImageDraw.Draw(im)
blob([(2, 10), (9, 3), (18, 1), (27, 4), (34, 10), (27, 16), (18, 19), (9, 17)], (225, 225, 225, 255)); blob([(2, 10), (9, 3), (18, 1), (27, 4), (34, 10)], (255, 255, 255, 255))
d.line([(0, 10 * S), (33 * S, 10 * S)], fill=(150, 140, 130, 255), width=S)
out['yaprak'] = (im.filter(ImageFilter.GaussianBlur(S * .6)).resize((36, 20), Image.LANCZOS), 18, 10, 4)

# ---- paketle ----
W = 4096; P = 4; x = y = P; rh = 0; pos = {}
for k in sorted(out, key=lambda k: -out[k][0].height):
    w, h = out[k][0].size
    if x + w + P > W: x = P; y += rh + P; rh = 0
    pos[k] = (x, y); x += w + P; rh = max(rh, h)
H = (y + rh + P + 3) // 4 * 4; sheet = Image.new('RGBA', (W, H)); js = {}
for k, (im, ax, ay, K) in out.items():
    sheet.paste(im, pos[k]); js[k] = [*pos[k], *im.size, round(ax, 1), round(ay, 1), K]
sheet.save(f'{A}/atlas3.png', optimize=True); json.dump(js, open(f'{A}/atlas3.json', 'w'))
print('atlas3', W, H, len(js), 'resim')
