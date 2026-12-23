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
UP = {'b_dokum': 25, 's_dokum': 25, 'b_tezgah': 25, 's_tezgah': 25, 'b_tutsu': 25, 'yg_': 9, 'sb_': 8, 'ar_': 10, 'sl_sal': 20, 'sm_yigin': 9, 'b_ogut': 25, 's_ogut': 25, 'b_firin': 25, 's_firin': 25, 'b_gergi': 25, 's_gergi': 25, 'degirmen': 6, 'hamur': 6, 'gerpost': 6, 'b_odunluk': 25, 's_odunluk': 25, 'odl': 25, 'kutuk': 6, 'b_otcu': 25, 's_otcu': 25, 'sot': 8, 'havan': 5, 'c_ot': 6, 'ik_': 13, 'hk_halka': 62, 'hk_buz': 30, 'hk_sal': 22, 'hk_kazik': 26, 'tc_tente': 16, 'tc_sergi': 15, 'tc_semer': 20, 'olu': 9, 'tabure': 5, 'yuk': 10, 'b_market': 24, 's_market': 24, 'b_anit': 24, 'b_tower': 24, 's_tower': 24, 'ot': 4, 'cicek': 7, 'ic_cekic': 21}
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
        if n.endswith('_market'): im = tone(im, 1.18, 1.05)
        if n.startswith('b_anit'): im = tone(im, 1.0 if 'snow' in n else 1.22)
    im, ax, ay = trim(im, ax, ay); out[n] = (im, ax, ay, 4)
    if n.startswith('hk_'):                  # hikâye yerleri büyük: %65 boyda saklanır
        im = im.resize((round(im.width * .65), round(im.height * .65)), Image.LANCZOS); ax *= .65; ay *= .65; out[n] = (im, ax, ay, 2.6)
        if n in ('hk_sal', 'hk_kazik'): out[n + '_snow'] = (kar.snow(im, 81, foot=0.0, cap=5.0, dust=0.6), ax, ay, 2.6)
    if n == 'tc_tente': out[n + '_snow'] = (kar.snow(im, 77, foot=0.0, cap=8.0, dust=0.6), ax, ay, 4)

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
# ---- yakacak simgesi: kütük yığınının üstünde alev ----
if 'ik_yak' in out:
    im, ax, ay, K = out['ik_yak']; q = Image.new('RGBA', (max(im.width, im.height) + 8,) * 2); al = out['alev1'][0]; h = round(q.height * .66); al = al.resize((round(al.width * h / al.height), h), Image.LANCZOS)
    q.alpha_composite(im, ((q.width - im.width) // 2, q.height - im.height)); q.alpha_composite(al, ((q.width - al.width) // 2, 0)); out['ik_yak'] = (q, q.width / 2, q.height / 2, K)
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
def kanat(cx, cy, rx, ry, ac):
    """yumuşak, köke doğru koyulan kanat: ince koyu kenar, kenarda açık benekler"""
    yy, xx = np.mgrid[0:32 * S, 0:28 * S] / S; c, s = np.cos(ac), np.sin(ac)
    u = ((xx - cx) * c + (yy - cy) * s) / rx; v = (-(xx - cx) * s + (yy - cy) * c) / ry
    v = v * (1.25 - .3 * u); r = np.hypot(u, v)                         # köke doğru sivrilir
    a = np.clip((1 - r) * 9, 0, 1); k = np.clip((.86 - r) * 9, 0, 1); kok = np.clip((np.hypot(xx, yy - 16) - 2) / 13, .35, 1)
    dm = (np.abs(np.sin(np.arctan2(v, u) * 7)) < .16) * (r > .3) * .22   # damarlar
    f = (1 - dm) * (.72 + .28 * kok); L = [92, 62, 44]
    rgb = np.stack([L[q] * (1 - k) + 255 * f * k for q in range(3)], -1)
    bn = (np.abs(r - .9) < .045) & (np.abs(np.sin(np.arctan2(v, u) * 6 + .5)) < .35) & (u > 0); rgb[bn] = 238
    return Image.fromarray(np.dstack([rgb, a * 255]).clip(0, 255).astype(np.uint8), 'RGBA')
im.alpha_composite(kanat(10.5, 22.5, 11, 7.2, .62)); im.alpha_composite(kanat(13.2, 9.6, 14.5, 8.0, -.52))
out['kelebek'] = (im.filter(ImageFilter.GaussianBlur(S * .25)).resize((28, 32), Image.LANCZOS), 0, 16, 4)
im = Image.new('RGBA', (36 * S, 20 * S)); d = ImageDraw.Draw(im)
blob([(2, 10), (9, 3), (18, 1), (27, 4), (34, 10), (27, 16), (18, 19), (9, 17)], (225, 225, 225, 255)); blob([(2, 10), (9, 3), (18, 1), (27, 4), (34, 10)], (255, 255, 255, 255))
d.line([(0, 10 * S), (33 * S, 10 * S)], fill=(150, 140, 130, 255), width=S)
out['yaprak'] = (im.filter(ImageFilter.GaussianBlur(S * .6)).resize((36, 20), Image.LANCZOS), 18, 10, 4)

# ---- küçük durum simgeleri (iş rozeti, taç, uyarı, kara bulut, ilham, üşüme, hastalık): kenarı koyu, yumuşak ----
def simge(n, w, h, ciz, K=8, rim=1.0):
    S = 32; im = Image.new('RGBA', (w * S, h * S)); ciz(ImageDraw.Draw(im), S)
    a = im.getchannel('A'); m = a.filter(ImageFilter.MaxFilter(int(rim * S) // 2 * 2 + 1)).filter(ImageFilter.GaussianBlur(S * .12))
    g = Image.new('RGBA', im.size, (26, 16, 9, 255)); g.putalpha(m.point(lambda v: int(v * .92))); g.alpha_composite(im)
    out[n] = (g.resize((w * K, h * K), Image.LANCZOS), w * K / 2, h * K / 2, K)
def P_(*q): return lambda S: [(x * S, y * S) for x, y in q]
def rozet(d, S):
    d.ellipse([2 * S, 2 * S, 10 * S, 10 * S], fill=(205, 205, 205, 255)); d.ellipse([2.5 * S, 2.3 * S, 9.5 * S, 8.9 * S], fill=(255, 255, 255, 255))
def tac(d, S):
    d.polygon(P_((2, 9.5), (1.6, 3.6), (4.6, 6.2), (7, 1.8), (9.4, 6.2), (12.4, 3.6), (12, 9.5))(S), fill=(242, 190, 70, 255)); d.rectangle([2 * S, 8.2 * S, 12 * S, 9.6 * S], fill=(188, 122, 32, 255))
    for x, y in ((1.7, 3.4), (7, 1.8), (12.3, 3.4)): d.ellipse([(x - .8) * S, (y - .8) * S, (x + .8) * S, (y + .8) * S], fill=(255, 224, 130, 255))
def unlem(d, S):
    d.polygon(P_((7, 1.8), (12.4, 11.4), (1.6, 11.4))(S), fill=(255, 162, 31, 255)); d.line([(7 * S, 5 * S), (7 * S, 8.2 * S)], fill=(38, 20, 6, 255), width=int(1.5 * S)); d.ellipse([6.2 * S, 9 * S, 7.8 * S, 10.6 * S], fill=(38, 20, 6, 255))
def bulut(d, S):
    for x, y, r in ((5, 6, 3), (9, 4.8, 3.6), (12.6, 6.4, 2.7)): d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=(92, 98, 116, 255))
    d.rounded_rectangle([2.6 * S, 6 * S, 14.6 * S, 9 * S], 1.5 * S, fill=(76, 81, 98, 255)); d.polygon(P_((9.6, 8), (6.4, 12.4), (8.5, 12.4), (7.2, 16), (11.6, 11), (9.4, 11), (11, 8))(S), fill=(255, 211, 77, 255))
def ilham(d, S):
    q = [(7 + np.sin(k * np.pi / 5) * (5.4 if k % 2 == 0 else 2.5), 7.2 - np.cos(k * np.pi / 5) * (5.4 if k % 2 == 0 else 2.5)) for k in range(10)]; d.polygon(P_(*q)(S), fill=(255, 214, 84, 255)); q = [(7 + (x - 7) * .6, 7 + (y - 7.2) * .6) for x, y in q]; d.polygon(P_(*q)(S), fill=(255, 243, 176, 255))
def usume(d, S):
    for k in range(3):
        a = k * np.pi / 3 + np.pi / 6; u = np.array([np.cos(a), np.sin(a)]); n = np.array([-u[1], u[0]])
        for s in (-1, 1):
            e = np.array([6, 6]) + u * 4.6 * s; d.line([(6 * S, 6 * S), tuple(e * S)], fill=(214, 238, 255, 255), width=int(1.05 * S))
            for t_ in (-1, 1): b = np.array([6, 6]) + u * 2.7 * s; d.line([tuple(b * S), tuple((b + u * 1.2 * s + n * 1.2 * t_) * S)], fill=(214, 238, 255, 255), width=int(.8 * S))
def hasta(d, S):
    for x, y, r in ((4.4, 7.4, 2.6), (8.6, 4.6, 2.0), (9.2, 9.2, 1.4)): d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=(126, 190, 62, 255)); d.ellipse([(x - r * .55) * S, (y - r * .6) * S, (x - r * .05) * S, (y - r * .1) * S], fill=(214, 246, 160, 255))
for q in (('im_rozet', 12, 12, rozet), ('im_tac', 14, 12, tac), ('im_unlem', 14, 14, unlem), ('im_bulut', 17, 18, bulut), ('im_ilham', 14, 14, ilham), ('im_usume', 12, 12, usume), ('im_hasta', 12, 12, hasta)): simge(*q)

# ---- klasörde olmayan eski Blender resimleri mevcut sayfadan aynen alınır (hepsini yeniden üretmek gerekmesin) ----
if os.path.exists(f'{A}/atlas3.json'):
    im3, j3 = load('atlas3'); n = 0
    for k, v in j3.items():
        if k not in out: x, y, w, h = map(int, v[:4]); out[k] = (im3.crop((x, y, x + w, y + h)), v[4], v[5], v[6]); n += 1
    print('eski sayfadan alınan:', n)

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
