"""3. aşama ve sonraki görselleri (assets/kaynak/8..20) keser ve Godot için ikinci sprite sayfasını üretir:
assets/sayfa/atlas2.png + atlas2.json. Kayıt biçimi atlas.json ile aynı: [sx, sy, w, h, ax, ay, K].
Her hücredeki parçalar ızgaraya göre toplanır; bir hayvanın tüm kareleri aynı ölçekle küçültülür.
Çalıştır: python3 tools/godot_yeni_sprite.py"""
import json, os
import numpy as np
from PIL import Image
from scipy import ndimage
import insan
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "assets/kaynak/")
K = 4  # sayfadaki çözünürlük, oyun pikselinin 4 katı

def load(name):
    im = np.array(Image.open(SRC + name).convert("RGBA")).astype(float)
    im[..., 3] = np.clip((im[..., 3] - 40) / 150, 0, 1) * 255
    im[..., :3] *= im[..., 3:] > 0
    return im

def cells(im, cols, rows):
    """Izgaradaki her hücrenin parçalarını (maske, kutu) döndürür."""
    a = im[..., 3] > 30
    lab, n = ndimage.label(a)
    objs = ndimage.find_objects(lab)
    H, W = a.shape
    out = {}
    for k, sl in enumerate(objs):
        m = lab[sl] == k + 1
        if m.sum() < 40:
            continue
        ys, xs = np.nonzero(m)
        cy, cx = ys.mean() + sl[0].start, xs.mean() + sl[1].start
        key = (int(cy // (H / rows)), int(cx // (W / cols)))
        out.setdefault(key, []).append((k + 1, sl))
    res = {}
    for key, parts in out.items():
        y0 = min(s[0].start for _, s in parts); y1 = max(s[0].stop for _, s in parts)
        x0 = min(s[1].start for _, s in parts); x1 = max(s[1].stop for _, s in parts)
        mask = np.isin(lab[y0:y1, x0:x1], [p for p, _ in parts])
        c = im[y0:y1, x0:x1].copy()
        c[..., 3] *= mask
        res[key] = c
    return res

out = {}
def put(name, c, scale):
    h, w = c.shape[:2]
    tw, th = max(1, round(w * scale * K)), max(1, round(h * scale * K))
    a = c[..., 3] > 30
    band = a[int(h * 0.9):]
    cols = np.where(band.any(0))[0]
    ax = (cols[0] + cols[-1]) / 2 if len(cols) else w / 2
    img = Image.fromarray(c.astype(np.uint8), "RGBA").convert("RGBa").resize((tw, th), Image.LANCZOS).convert("RGBA")
    out[name] = (img, ax * tw / w, th - K * 0.5)

def group(cs, names, target, ref, dim=0):
    """names: {(satır, sütun): ad}. ref hücresinin yüksekliği (dim=0) ya da genişliği (dim=1) target oyun pikseli olur."""
    scale = target / cs[ref].shape[dim]
    for key, n in names.items():
        put(n, cs[key], scale)

# 8: yeni binalar (4×3)
cs = cells(load("8-yeni-binalar.webp"), 4, 3)
group(cs, {(0, 0): "b_workshop", (0, 1): "s_workshop"}, 66, (0, 0), 1)
group(cs, {(0, 2): "b_tailor", (0, 3): "s_tailor"}, 60, (0, 2), 1)
group(cs, {(1, 0): "b_rack", (1, 1): "s_rack"}, 46, (1, 0), 1)
group(cs, {(1, 2): "b_healer", (1, 3): "s_healer"}, 60, (1, 2), 1)
group(cs, {(2, 0): "b_totem", (2, 1): "s_totem"}, 62, (2, 0), 0)
group(cs, {(2, 2): "b_pen", (2, 3): "s_pen"}, 64, (2, 2), 1)
# 9: mamut (4×2)
cs = cells(load("9-mamut.webp"), 4, 2)
group(cs, {(0, c): f"mam_walk{c}" for c in range(4)} | {(1, 0): "mam_graze0", (1, 1): "mam_graze1", (1, 2): "mam_atk0", (1, 3): "mam_atk1"}, 62, (0, 0), 0)
# 10: gergedan ve ayı (4×3)
cs = cells(load("10-gergedan-ayi.webp"), 4, 3)
group(cs, {(0, c): f"rhino_walk{c}" for c in range(4)} | {(2, 0): "rhino_atk0", (2, 1): "rhino_atk1"}, 38, (0, 0), 0)
group(cs, {(1, c): f"bear_walk{c}" for c in range(4)} | {(2, 2): "bear_atk0", (2, 3): "bear_atk1"}, 40, (1, 0), 0)
# 11: küçük hayvanlar ve köpek (4×5)
cs = cells(load("11-kucuk-hayvanlar.webp"), 4, 5)
group(cs, {(0, c): f"boar_walk{c}" for c in range(4)} | {(4, 0): "boar_graze"}, 21, (0, 0), 0)
group(cs, {(1, c): f"goat_walk{c}" for c in range(4)} | {(4, 1): "goat_graze"}, 27, (1, 0), 0)
group(cs, {(2, c): f"sheep_walk{c}" for c in range(4)} | {(4, 2): "sheep_graze"}, 20, (2, 0), 0)
group(cs, {(3, c): f"dog_run{c}" for c in range(4)} | {(4, 3): "dog_sit"}, 16, (3, 0), 0)
# 12: akıncı (4×2)
cs = cells(load("12-akinci.webp"), 4, 2)
group(cs, {(0, c): f"rd_walk{c}" for c in range(4)} | {(1, 0): "rd_atk0", (1, 1): "rd_atk1", (1, 2): "rd_break", (1, 3): "rd_flee"}, 35, (0, 0), 0)

# 16: mevsim ağaçları (4×2). ChatGPT kenarlara saf kırmızı/sarı lekeler bırakıyor: silinir,
# her hücrede yalnız büyük parçalar kalır.
def load_clean(name):
    im = load(name)
    r, g, b = im[..., 0], im[..., 1], im[..., 2]
    bad = ((r > 200) & (g < 60) & (b < 60)) | ((r > 200) & (g > 200) & (b < 70)) | ((g > 200) & (r < 80) & (b < 80))
    im[bad, 3] = 0
    a = im[..., 3] > 30
    lab, n = ndimage.label(a)
    sizes = ndimage.sum(a, lab, range(1, n + 1))
    big = np.isin(lab, np.nonzero(sizes >= 1500)[0] + 1)
    im[..., 3] *= big
    return im

cs = cells(load_clean("16-mevsim-agaclari.png"), 4, 2)
group(cs, {(0, 0): "r_pine_snow", (0, 1): "r_pine_snow1", (0, 2): "r_pine_spring", (0, 3): "r_pine_dry"}, 62, (0, 2), 0)
group(cs, {(1, 0): "r_oak_red", (1, 1): "r_oak_yellow", (1, 2): "r_oak_fall", (1, 3): "r_oak_bloom"}, 61, (1, 1), 0)
for n in ["r_pine_snow", "r_pine_snow1", "r_pine_spring", "r_pine_dry", "r_oak_red", "r_oak_yellow", "r_oak_fall", "r_oak_bloom"]:
    img, ax, ay = out[n]
    out[n] = (img, ax, img.height * 0.875)   # eski ağaçlar gibi: dipteki çimen yuvarlağının ortası karenin ortasında

# 17: inanç yapıları (4×2): mezarlık, şaman çadırı, dikili taş, fidanlık (bitmiş + inşaat)
cs = cells(load_clean("17-inanc-yapilari.png"), 4, 2)
group(cs, {(0, 0): "b_grave", (0, 1): "s_grave"}, 62, (0, 0), 1)
group(cs, {(0, 2): "b_shaman", (0, 3): "s_shaman"}, 58, (0, 2), 1)
group(cs, {(1, 0): "b_menhir"}, 54, (1, 0), 0)
group(cs, {(1, 1): "s_menhir"}, 50, (1, 1), 1)
group(cs, {(1, 2): "b_forester", (1, 3): "s_forester"}, 60, (1, 2), 1)
for n in ["b_grave", "s_grave"]:
    img, ax, ay = out[n]
    out[n] = (img, img.width / 2, img.height - img.width * 0.25)   # eşkenar dörtgen: ortası karenin ortası
for n in ["b_shaman", "s_shaman", "b_menhir", "s_menhir", "b_forester", "s_forester"]:
    img, ax, ay = out[n]
    out[n] = (img, ax, img.height - img.width * 0.14)   # dipteki çimen yuvarlağının ortası

# 18: savaş (4×2): kurt çukuru (kurulu, tetiklenmiş), akıncı çadırları, kamp ateşi, kafatası direği, dağıtılmış kamp, reis
cs = cells(load_clean("18-savas.png"), 4, 2)
group(cs, {(0, 0): "b_trap", (0, 1): "s_trap"}, 40, (0, 0), 1)
group(cs, {(0, 2): "camp_tent", (0, 3): "camp_tent2"}, 44, (0, 2), 1)
group(cs, {(1, 0): "camp_fire"}, 34, (1, 0), 1)
group(cs, {(1, 1): "camp_pole"}, 48, (1, 1), 0)
group(cs, {(1, 2): "camp_ruin"}, 60, (1, 2), 1)
group(cs, {(1, 3): "rd_chief"}, 44, (1, 3), 0)
# 19: özel yerler (4×2)
cs = cells(load_clean("19-ozel-yerler.png"), 4, 2)
group(cs, {(0, 0): "sp_cave", (0, 1): "sp_cave_done"}, 66, (0, 0), 1)
group(cs, {(0, 2): "sp_ruin", (0, 3): "sp_ochre", (1, 0): "sp_salt", (1, 1): "sp_obsidian", (1, 2): "sp_copper", (1, 3): "sp_copper_done"}, 56, (0, 2), 1)
for n in ["b_trap", "s_trap", "camp_tent", "camp_tent2", "camp_fire", "camp_pole", "camp_ruin",
          "sp_cave", "sp_cave_done", "sp_ruin", "sp_ochre", "sp_salt", "sp_obsidian", "sp_copper", "sp_copper_done"]:
    img, ax, ay = out[n]
    out[n] = (img, ax, img.height - img.width * 0.14)   # dipteki toprak yuvarlağının ortası


# 20: kuyu (4×2): bitmiş, inşaat, karlı, kuraklık; su taşıyan köylüler (omuzda testi, başta kap, dereden doldurma, ip çekme).
# Bu resmin kenarlarında yarı saydam beyaz hale var: düşük saydamlıklar atılır.
def load_hard(name):
    im = np.array(Image.open(SRC + name).convert("RGBA")).astype(float)
    im[..., 3] = np.clip((im[..., 3] - 120) / 110, 0, 1) * 255
    im[..., :3] *= im[..., 3:] > 0
    return im

im20 = load_hard("20-kuyu.webp")
a20 = im20[..., 3] > 30
lab20, n20 = ndimage.label(a20)
sz20 = ndimage.sum(a20, lab20, range(1, n20 + 1))
im20[..., 3] *= np.isin(lab20, np.nonzero(sz20 >= 1500)[0] + 1)
cs = cells(im20, 4, 2)
group(cs, {(0, 0): "b_well", (0, 1): "s_well", (0, 2): "b_well_snow", (0, 3): "b_well_dry"}, 38, (0, 0), 1)
for n in ["b_well", "s_well", "b_well_snow", "b_well_dry"]:
    img, ax, ay = out[n]
    out[n] = (img, img.width * 0.47, img.height - img.width * 0.24)   # taş bileziğin ortası karenin ortası
group(cs, {(1, 0): "v_c_water", (1, 1): "v_c_water2", (1, 2): "v_fill", (1, 3): "v_pull"}, 40, (1, 1), 0)
# Eklemli köylü için geçici parçalar (px_m, px_f, px_c): ChatGPT parçaları gelene kadar #demorig'de hareketi denemek için.
from PIL import ImageDraw
def capsule(d, box, col):
    x0, y0, x1, y1 = box
    r = (x1 - x0) / 2
    d.rounded_rectangle(box, radius=r, fill=col)

def placeholder(pre, skin, tunic, hair, boot, female):
    dk = tuple(int(c * 0.8) for c in tunic[:3]) + (255,)
    # baş (boyun altta)
    im = Image.new("RGBA", (26, 34)); d = ImageDraw.Draw(im)
    d.rectangle((9, 24, 16, 34), fill=skin)
    d.ellipse((2, 4, 24, 28), fill=skin)
    d.pieslice((1, 1, 25, 25), 160, 360, fill=hair)
    d.ellipse((0, 6, 9, 22), fill=hair)
    if female:
        d.rounded_rectangle((0, 14, 7, 34), radius=3, fill=hair)
    d.ellipse((17, 13, 20, 16), fill=(30, 20, 15, 255))
    d.polygon([(23, 15), (26, 19), (22, 20)], fill=skin)
    out[pre + "_head"] = (im, 12, 34)
    # gövde (kalça altta)
    im = Image.new("RGBA", (28, 46)); d = ImageDraw.Draw(im)
    d.rounded_rectangle((3, 0, 25, 46), radius=9, fill=tunic)
    d.rectangle((3, 30, 25, 33), fill=dk)
    if female:
        d.polygon([(2, 33), (26, 33), (28, 46), (0, 46)], fill=tunic)
    d.polygon([(10, 0), (18, 0), (14, 7)], fill=skin)
    out[pre + "_body"] = (im, 14, 40)
    # üst kol, alt kol + el, üst bacak, alt bacak + ayak
    im = Image.new("RGBA", (10, 28)); d = ImageDraw.Draw(im)
    capsule(d, (0, 0, 10, 28), skin); d.rounded_rectangle((0, 0, 10, 13), radius=5, fill=tunic)
    out[pre + "_uarm"] = (im, 5, 4)
    im = Image.new("RGBA", (9, 30)); d = ImageDraw.Draw(im)
    capsule(d, (0, 0, 9, 26), skin); d.ellipse((0, 21, 9, 30), fill=tuple(int(c * 0.93) for c in skin[:3]) + (255,))
    out[pre + "_farm"] = (im, 4, 4)
    im = Image.new("RGBA", (13, 34)); d = ImageDraw.Draw(im)
    capsule(d, (0, 0, 13, 34), dk if not female else skin); d.rounded_rectangle((0, 0, 13, 16), radius=6, fill=tunic)
    out[pre + "_thigh"] = (im, 6, 5)
    im = Image.new("RGBA", (11, 38)); d = ImageDraw.Draw(im)
    capsule(d, (0, 0, 11, 30), skin); d.rounded_rectangle((0, 18, 11, 38), radius=4, fill=boot)
    out[pre + "_shin"] = (im, 5, 5)

placeholder("px_m", (198, 142, 102, 255), (128, 86, 50, 255), (52, 34, 22, 255), (88, 66, 44, 255), False)
placeholder("px_f", (214, 160, 120, 255), (150, 104, 66, 255), (40, 26, 18, 255), (96, 72, 48, 255), True)
placeholder("px_c", (220, 166, 126, 255), (160, 120, 72, 255), (70, 46, 28, 255), (100, 76, 50, 255), False)

# 21+: eklemli köylü parçaları. Her satır bir kişi: baş, gövde, üst kol, ön kol, uyluk, baldır.
# Beyaz arka plan kenardan taşma doldurmayla silinir. Kayda 8. alan eklenir: eklemler arası uzunluk (sayfa pikseli);
# ax, ay dönme noktasıdır (baş: boyun dibi, gövde: kalça, kol/bacak: üst eklem).
RIG_S = 0.3   # kaynak → sayfa küçültmesi
def unwhite(name):
    im = np.array(Image.open(SRC + name).convert("RGBA")).astype(float)
    if (im[..., 3] < 10).mean() > 0.2:   # zaten şeffaf
        im[..., 3] = np.clip((im[..., 3] - 30) / 160, 0, 1) * 255
        # ChatGPT'nin kırmızı/sarı kenar lekeleri ve küçük kırıntılar silinir
        r, g, b = im[..., 0], im[..., 1], im[..., 2]
        bad = ((r > 190) & (g < 80) & (b < 80)) | ((r > 200) & (g > 190) & (b < 80))
        im[bad, 3] = 0
        a = im[..., 3] > 60
        lab, n = ndimage.label(a)
        if n:
            sizes = ndimage.sum(a, lab, range(1, n + 1))
            im[..., 3] *= np.isin(lab, np.nonzero(sizes >= 1200)[0] + 1)
        return im
    rgb = im[..., :3]
    mn = rgb.min(2); sat = rgb.max(2) - mn
    nearw = (mn > 226) & (sat < 22)
    lab, _ = ndimage.label(nearw)
    border = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    bg = np.isin(lab, list(border))
    a = (~bg).astype(float)
    # kenar yumuşatma: arka plana komşu açık pikseller yarı saydam
    edge = ndimage.binary_dilation(bg, iterations=2) & ~bg
    soft = np.clip((255 - mn) / 40, 0, 1)
    a[edge] = np.minimum(a[edge], soft[edge])
    im[..., 3] = a * 255
    return im

def rig_name(cls, start, ri):
    """cls tek harf ise bütün satırlar o sınıf; liste ise satır başına sınıf, numaralar start sözlüğünden sırayla."""
    if isinstance(cls, str):
        return "p%s%02d" % (cls, start + ri)
    c = cls[ri]
    k = start[c] + cls[:ri].count(c)
    return "p%s%02d" % (c, k)

RP = {}   # köylü parçaları, kaynak boyunda

def rig_sheet(name, cls, start, rows=5, body_h=None):
    """body_h verilirse her satır, gövde yüksekliği bu kadar (kaynak pikseli) olacak şekilde ölçeklenir."""
    im = unwhite(name)
    cs = cells(im, 6, rows)
    names = ["head", "body", "uarm", "farm", "thigh", "shin"]
    for ri in range(rows):
        rs = 1.0
        if body_h:
            bys = np.nonzero(cs[(ri, 1)][..., 3] > 60)[0]
            rs = body_h / (bys.max() - bys.min() + 1)
        for ci in range(6):
            c = cs[(ri, ci)]
            if rs != 1.0:
                h0, w0 = c.shape[:2]
                c = np.array(Image.fromarray(c.astype(np.uint8), "RGBA").resize((max(1, round(w0 * rs)), max(1, round(h0 * rs))), Image.LANCZOS)).astype(float)
            ys, xs = np.nonzero(c[..., 3] > 60)
            c = c[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
            al = c[..., 3] > 60
            H, W = al.shape
            def cx_at(y):
                xx = np.nonzero(al[int(np.clip(y, 0, H - 1))])[0]
                return (xx.min() + xx.max()) / 2 if len(xx) else W / 2
            nm = names[ci]
            if nm == "head":
                # boyun: sağ-orta şeritte en alttaki ten rengi satır (örgü ve saç hariç)
                rgb = c[..., :3]
                skin = al & (rgb[..., 0] > 110) & (rgb[..., 0] - rgb[..., 2] > 30) & (rgb[..., 1] > 70)
                band = skin[:, int(W * 0.42):int(W * 0.72)]
                rows_ = np.nonzero(band.sum(1) > band.shape[1] * 0.3)[0]
                ay = float(rows_.max()) if len(rows_) else H * 0.88
                xx = np.nonzero(skin[int(ay) - 2])[0]
                xx = xx[(xx > W * 0.35) & (xx < W * 0.8)]
                ax = float(xx.mean()) if len(xx) else W * 0.55
                ln = ay - np.nonzero(al.any(1))[0].min()
            elif nm == "body":
                ax, ay = cx_at(H * 0.8), H * 0.8; ln = H * 0.74
            elif nm in ("uarm", "farm"):
                ax = cx_at(W * 0.4); ay = W * 0.4
                ln = (H - W * 0.45 - ay) if nm == "uarm" else (H * 0.8 - ay)
            elif nm == "thigh":
                # bacak alt uçta: oradaki genişliğin ortası, dönme ekseni ona göre dik
                xx = np.nonzero(al[H - 3])[0]
                ax = (xx.min() + xx.max()) / 2; ay = H * 0.1
                lw = xx.max() - xx.min()
                ln = H - lw * 0.35 - ay
            else:
                xx = np.nonzero(al[3])[0]
                ax = (xx.min() + xx.max()) / 2; ay = (xx.max() - xx.min()) * 0.35
                ln = H - ay
            RP[rig_name(cls, start, ri) + "_" + nm] = [c, ax, ay, ln]

def rig_bitir():
    """Parçaları eklemlere uydurur (insan.py) ve sayfa boyuna küçültür."""
    insan.duzelt(RP, RIG_S)
    for n, it in RP.items():
        c, ax, ay, ln = it[:4]
        H, W = c.shape[:2]
        # premultiplied küçültme (kenarda beyaz hale kalmasın)
        pm = c.copy(); pm[..., :3] *= pm[..., 3:] / 255
        w2, h2 = max(1, round(W * RIG_S)), max(1, round(H * RIG_S))
        r = np.array(Image.fromarray(pm.astype(np.uint8), "RGBA").resize((w2, h2), Image.LANCZOS)).astype(float)
        aa = np.maximum(r[..., 3:], 1)
        r[..., :3] = np.clip(r[..., :3] * 255 / aa, 0, 255)
        # yarı saydam kenarın rengi yuvarlamadan bozulur (açık çizgi): en yakın dolu pikselden al
        ix = ndimage.distance_transform_edt(r[..., 3] < 170, return_distances=False, return_indices=True)
        r[..., :3] = r[..., :3][ix[0], ix[1]]
        img = Image.fromarray(r.astype(np.uint8), "RGBA")
        out[n] = (img, ax * RIG_S, ay * RIG_S, ln * RIG_S) + tuple(it[4:])

rig_sheet("21-kadinlar-1.webp", "f", 0)
rig_sheet("21-erkekler-1.webp", "m", 0)
rig_sheet("21-karisik-1.webp", ["f", "m", "f", "m", "f"], {"f": 5, "m": 5})
for fn, cl, st0 in [("21-kadinlar-2.webp", "f", 8), ("21-erkekler-2.webp", "m", 7), ("22-cocuklar-1.webp", "c", 0)]:
    if os.path.exists(SRC + fn):
        rig_sheet(fn, cl, st0)
# tek satırlık çocuk resimleri (öncekilerden büyük çizilmiş): gövde boyu ilk çocuk sayfasınınkine eşitlenir
for k, fn in enumerate(["22-cocuk-tek-1.webp", "22-cocuk-tek-2.webp"]):
    if os.path.exists(SRC + fn):
        rig_sheet(fn, "c", 5 + k, rows=1, body_h=RP["pc00_body"][0].shape[0])

# son köylü sayfaları (belgede 20–22 "Kalan köylüler"): kadın 13–17, erkek 12–16, karışık (kadın 18–19, erkek 17–19), çocuk 7–9
for base, cl, st0, rows in [("21-kadinlar-3", "f", 13, 5), ("21-erkekler-3", "m", 12, 5),
                            ("21-karisik-2", ["f", "m", "f", "m", "m"], {"f": 18, "m": 17}, 5), ("22-cocuklar-2", "c", 7, 3)]:
    for ext in [".webp", ".png"]:
        if os.path.exists(SRC + base + ext):
            if cl == "c":
                rig_sheet(base + ext, cl, st0, rows=rows, body_h=RP["pc00_body"][0].shape[0])
            else:
                rig_sheet(base + ext, cl, st0, rows=rows)
            break

rig_bitir()

# 23: eldeki eşyalar (5×3). Aletler 180° çevrilir (baş +y ucunda, bıçak +x yönünde), tutma noktası sap ucu.
def put_prop(name, c, size, dim, grip=None, rot=0):
    al = c[..., 3] > 60
    ys, xs = np.nonzero(al); c = c[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    img = Image.fromarray(c.astype(np.uint8), "RGBA")
    if rot:
        img = img.rotate(rot, expand=True)
    sc = size * K / (img.height if dim == 0 else img.width)
    img = img.convert("RGBa").resize((max(1, round(img.width * sc)), max(1, round(img.height * sc))), Image.LANCZOS).convert("RGBA")
    a = np.array(img)[..., 3] > 60
    if grip is None:
        ax, ay = img.width / 2, img.height * 0.45
    else:
        ay = img.height * grip
        xx = np.nonzero(a[int(ay)])[0]
        ax = (xx.min() + xx.max()) / 2 if len(xx) else img.width / 2
    out["pp_" + name] = (img, ax, ay)

cs = cells(load("23-esyalar.webp"), 5, 3)
put_prop("axe", cs[(0, 0)], 11.5, 0, 0.1, 180)
put_prop("hammer", cs[(0, 1)], 10, 0, 0.1, 180)
put_prop("spear", cs[(0, 2)], 25, 0, 0.3, 180)
put_prop("staff", cs[(0, 4)], 19, 0, 0.05)
put_prop("b_wood", cs[(1, 0)], 13, 1, None, 90)
put_prop("c_stone", cs[(1, 1)], 7, 1)
put_prop("c_berry", cs[(1, 2)], 7, 1)
put_prop("c_meat", cs[(1, 3)], 7, 0)
put_prop("c_fish", cs[(1, 4)], 8, 0)
put_prop("c_grain", cs[(2, 0)], 9, 0)
put_prop("c_pot", cs[(2, 1)], 6.5, 1)
put_prop("c_water", cs[(2, 2)], 6.5, 1)
put_prop("c_hide", cs[(2, 3)], 7, 1)
put_prop("c_clay", cs[(2, 4)], 7, 1)

# 24: çağlara göre binalar (4×3). Sütunlar: kulübe, depo, av kulübesi, çömlekçi; satırlar: Orta Taş, Cilalı Taş, Bakır.
# 25: uzun ev ve ambar (Cilalı, Bakır) + balıkçı kulübesi (Orta, Cilalı, Bakır).
# Dosya yoksa atlanır; oyun o zaman eski resimleri kullanır.
def base_anchor(names, k=0.2):
    for n in names:
        img, ax, ay = out[n]
        out[n] = (img, ax, img.height - img.width * k)   # tabandaki toprak yuvarlağının ortası karenin ortası

for f24 in ["24-cag-binalar.png", "24-cag-binalar.webp"]:
    if os.path.exists(SRC + f24):
        cs = cells(load_clean(f24), 4, 3)
        nm = []
        for r in range(3):
            for c, (k, w) in enumerate([("hut", 62), ("store", 60), ("lodge", 63), ("pottery", 61)]):
                if (r, c) in cs:
                    n = f"b_{k}_a{r + 1}"
                    group(cs, {(r, c): n}, w, (r, c), 1)
                    nm.append(n)
        base_anchor(nm)
for f25 in ["25-uzun-ev-ambar.png", "25-uzun-ev-ambar.webp"]:
    if os.path.exists(SRC + f25):
        cs = cells(load_clean(f25), 4, 2)
        sp = {(0, 0): ("b_longhouse_a2", 92), (0, 1): ("b_longhouse_a3", 92), (0, 2): ("b_granary_a2", 74), (0, 3): ("b_granary_a3", 74),
              (1, 0): ("b_fish_a1", 61), (1, 1): ("b_fish_a2", 61), (1, 2): ("b_fish_a3", 61)}
        nm = []
        for key, (n, w) in sp.items():
            if key in cs:
                group(cs, {key: n}, w, key, 1)
                nm.append(n)
        base_anchor(nm)

# 26: Tunç Çağı binaları (4×2): kulübe, depo, av kulübesi, çömlekçi / uzun ev, ambar, balıkçı.
if os.path.exists(SRC + "26-tunc-binalar.webp"):
    cs = cells(load_clean("26-tunc-binalar.webp"), 4, 2)
    sp = {(0, 0): ("b_hut_a4", 62), (0, 1): ("b_store_a4", 60), (0, 2): ("b_lodge_a4", 63), (0, 3): ("b_pottery_a4", 61),
          (1, 0): ("b_longhouse_a4", 92), (1, 1): ("b_granary_a4", 74), (1, 2): ("b_fish_a4", 61)}
    nm = []
    for key, (n, w) in sp.items():
        if key in cs:
            group(cs, {key: n}, w, key, 1)
            nm.append(n)
    base_anchor(nm)
# 27: zanaat binaları (4×3: atölye, dikimevi, şifacı, kurutma çardağı × Orta/Cilalı/Bakır),
# 28: inanç ve köy yapıları (4×3: şaman, mezarlık, ocak, totem × Orta/Cilalı/Bakır),
# 29: hepsinin Tunç Çağı hâli (4×2). Genişlik (totemde yükseklik) eski resimle aynı.
CW = {"workshop": 66, "tailor": 60, "healer": 60, "rack": 50, "shaman": 58, "grave": 62, "fire": 58}
def age_put(cs, key, k, a):
    if key not in cs:
        return
    n = f"b_{k}_a{a}"
    if k == "totem":
        group(cs, {key: n}, 64, key, 0)
    else:
        group(cs, {key: n}, CW[k], key, 1)
    base_anchor([n], 0.2 if k != "totem" else 0.25)
for f, ks in [("27-zanaat-cag.webp", ["workshop", "tailor", "healer", "rack"]), ("28-inanc-cag.webp", ["shaman", "grave", "fire", "totem"])]:
    if os.path.exists(SRC + f):
        cs = cells(load_clean(f), 4, 3)
        for r in range(3):
            for c, k in enumerate(ks):
                age_put(cs, (r, c), k, r + 1)
if os.path.exists(SRC + "29-tunc-yapilar.webp"):
    cs = cells(load_clean("29-tunc-yapilar.webp"), 4, 2)
    for key, k in {(0, 0): "workshop", (0, 1): "tailor", (0, 2): "healer", (0, 3): "rack",
                   (1, 0): "shaman", (1, 1): "grave", (1, 2): "fire", (1, 3): "totem"}.items():
        age_put(cs, key, k, 4)
# 30: kayalık tepeler (4×2): üst satır zemin karoları (godot/assets/ground/h0..h3.png, yumuşak kenarlı,
# eski zemin dokularının saydamlığıyla), alt satır kaya çıkıntıları (hl_rock0..3).
if os.path.exists(SRC + "30-tepeler.webp"):
    cs = cells(load_clean("30-tepeler.webp"), 4, 2)
    gdir = os.path.join(ROOT, "godot/assets/ground/")
    mask = np.array(Image.open(gdir + "d1.png").convert("RGBA"))[..., 3].astype(float) / 255
    for c in range(4):
        if (0, c) not in cs:
            continue
        t = cs[(0, c)]
        h, w = t.shape[:2]
        inner = t[int(h * 0.27):int(h * 0.73), int(w * 0.27):int(w * 0.73)]
        img = Image.fromarray(inner.astype(np.uint8), "RGBA").resize((272, 140), Image.LANCZOS)
        arr = np.array(img).astype(float)
        arr[..., 3] = 255 * mask
        Image.fromarray(arr.astype(np.uint8), "RGBA").save(gdir + f"h{c}.png")
    nm = []
    for c in range(4):
        if (1, c) in cs:
            group(cs, {(1, c): f"hl_rock{c}"}, 60, (1, c), 1)
            nm.append(f"hl_rock{c}")
    base_anchor(nm, 0.2)

# 31: kıyı süsleri (4×2): üst satır kamış öbekleri dc_reed0..2 + kışın kuru kamış dc_reed_w,
# alt satır kıyı taşları dc_stone0..1 ve nilüferler dc_lily0..1 (nilüfer ortasından tutturulur).
for f31 in ["31-kiyi.png", "31-kiyi.webp"]:
    if os.path.exists(SRC + f31):
        cs = cells(load(f31), 4, 2)   # load_clean nilüferin sarı göbeğini silerdi
        sp = {(0, 0): ("dc_reed0", 36), (0, 1): ("dc_reed1", 36), (0, 2): ("dc_reed2", 36), (0, 3): ("dc_reed_w", 36),
              (1, 0): ("dc_stone0", 20), (1, 1): ("dc_stone1", 20), (1, 2): ("dc_lily0", 24), (1, 3): ("dc_lily1", 24)}
        for key, (n, w) in sp.items():
            if key in cs:
                group(cs, {key: n}, w, key, 1)
                if n.startswith("dc_lily"):
                    img, ax, ay = out[n]
                    out[n] = (img, ax, img.height / 2)

# 32: duvarlar (3×3): satırlar çit, kazık duvar, taş duvar; sütunlar parça, köşe direği, inşaat hâli.
# Parça sol üstten sağ alta gider; iki ucunun taban noktası bulunur, eğim tam 1/2 olacak biçimde kaydırılır,
# uçlar arası 32 oyun pikseli (bir kare) olur, tutma noktası sol uçtur. Oyunda sağ-yukarı yön aynalanarak çizilir.
def seg_ends(c):
    a = c[..., 3] > 60
    h, w = a.shape
    res = []
    for x0, x1 in [(0, int(w * 0.14)), (int(w * 0.86), w)]:
        sub = a[:, x0:x1]
        ys = np.nonzero(sub.any(1))[0]
        yb = ys[-1]
        band = sub[max(0, yb - int(h * 0.03)):yb + 1]
        xs = np.nonzero(band.any(0))[0]
        res.append((x0 + xs.mean(), float(yb)))
    return res

def shear(c, k, x_ref):
    """y' = y + k (x - x_ref): eğimi düzeltir (k > 0 sağ taraf aşağı iner)."""
    h, w = c.shape[:2]
    pad = int(abs(k) * w) + 2
    img = Image.fromarray(c.astype(np.uint8), "RGBA").convert("RGBa")
    off = pad if k < 0 else 0
    # çıkış (x, y) → giriş (x, y - k (x - x_ref) - off)
    img = img.transform((w, h + pad), Image.AFFINE, (1, 0, 0, -k, 1, k * x_ref - off), Image.BICUBIC)
    return np.array(img.convert("RGBA")).astype(float), off

for f32 in ["32-duvarlar.png", "32-duvarlar.webp"]:
    if os.path.exists(SRC + f32):
        cs = cells(load(f32), 3, 3)
        for r, k in enumerate(["fence", "wall", "swall"]):
            if (r, 0) not in cs:
                continue
            (xl, yl), (xr, yr) = seg_ends(cs[(r, 0)])
            sc = 32.0 / (xr - xl)
            for col, nm in [(0, f"wl_{k}_seg"), (2, f"wl_{k}_s")]:
                if (r, col) not in cs:
                    continue
                c = cs[(r, col)]
                (al, bl), (ar, br) = seg_ends(c)
                kk = 0.5 - (br - bl) / max(1.0, ar - al) if col == 0 else 0.5 - (yr - yl) / (xr - xl)
                c2, off = shear(c, kk, al)
                hh, ww = c2.shape[:2]
                tw, th = max(1, round(ww * sc * K)), max(1, round(hh * sc * K))
                img = Image.fromarray(c2.astype(np.uint8), "RGBA").convert("RGBa").resize((tw, th), Image.LANCZOS).convert("RGBA")
                out[nm] = (img, al * tw / ww, (bl + off) * th / hh)
                print(nm, "eğim", round((br - bl) / max(1.0, ar - al), 3), "boy", round(hh * sc, 1))
            if (r, 1) in cs:
                put(f"wl_{k}_post", cs[(r, 1)], sc)

# 33: dikili taşlar (4×2): üst satır çağlara göre b_menhir_a1..a4, alt satır karlı hâlleri (_snow).
for f33 in ["33-dikili-taslar.png", "33-dikili-taslar.webp"]:
    if os.path.exists(SRC + f33):
        cs = cells(load(f33), 4, 2)
        for c, hgt in enumerate([54, 58, 56, 60]):
            for r, suf in [(0, ""), (1, "_snow")]:
                if (r, c) in cs and (0, c) in cs:
                    sc = hgt / cs[(0, c)].shape[0]
                    put(f"b_menhir_a{c + 1}{suf}", cs[(r, c)], sc)

# 36: pazar yeri (Bakır b_market, Tunç b_market_a4, yapım s_market, kış b_market_snow) ve kervan (cv_walk0..3)
for f36 in ["36-pazar-kervan.png", "36-pazar-kervan.webp"]:
    if os.path.exists(SRC + f36):
        cs = cells(load_clean(f36), 4, 2)
        if (0, 0) in cs:
            sc = 46 / cs[(0, 0)].shape[0]
            for c, nm in enumerate(["b_market", "b_market_a4", "s_market", "b_market_snow"]):
                if (0, c) in cs:
                    put(nm, cs[(0, c)], sc)
        if (1, 0) in cs:
            sc = 30 / cs[(1, 0)].shape[0]
            for c in range(4):
                if (1, c) in cs:
                    put(f"cv_walk{c}", cs[(1, c)], sc)

def load_animals(name):
    """Hayvan sayfaları: ChatGPT'nin kırmızı/sarı lekeleri ve saf beyaz kırıntıları silinir, her hayvanın
    yalnız büyük gövdesi kalır (ince köprüler aşındırılıp koparılır, sonra gövde geri büyütülür)."""
    im = np.array(Image.open(SRC + name).convert("RGBA")).astype(float)
    r, g, b = im[..., 0], im[..., 1], im[..., 2]
    bad = ((r > 170) & (g < 110) & (b < 110) & (r - g > 90)) | ((r > 190) & (g > 170) & (b < 120) & (r - b > 100))
    im[bad | ((r > 248) & (g > 248) & (b > 248)), 3] = 0
    a = im[..., 3] > 60
    core = ndimage.binary_erosion(a, iterations=3)
    lab, n = ndimage.label(core)
    sizes = ndimage.sum(core, lab, range(1, n + 1))
    keep = np.isin(lab, np.nonzero(sizes >= 2500)[0] + 1)
    keep = ndimage.binary_dilation(keep, iterations=4) & (im[..., 3] > 0)
    im[..., 3] = np.clip((im[..., 3] * keep - 40) / 150, 0, 1) * 255
    im[..., :3] *= im[..., 3:] > 0
    return im

# 34: Buz Çağı otlayanları (5 sütun × 4 satır): satırlar yaban atı, bozkır bizonu, ren geyiği, dev geyik;
# her satırda 4 yürüme karesi + 1 otlama. Boy: her satırın ilk karesine göre.
for f34 in ["34-buzul-hayvanlari.png", "34-buzul-hayvanlari.webp"]:
    if os.path.exists(SRC + f34):
        cs = cells(load_animals(f34), 5, 4)
        for r, (pre, hgt) in enumerate([("horse", 42), ("bison", 45), ("rein", 39), ("mega", 54)]):
            if (r, 0) in cs:
                group(cs, {(r, c): f"{pre}_walk{c}" for c in range(4) if (r, c) in cs} | ({(r, 4): f"{pre}_graze"} if (r, 4) in cs else {}), hgt, (r, 0), 0)
# 35: küçük hayvanlar (5 sütun × 6 satır): tavşan, tilki, kutup tilkisi (kış), dağ keçisi, kunduz
# (4 yürüme + 1 duruş); son satır ördek/kaz: kaz yüzme ×2, ördek yüzme ×2.
for f35 in ["35-kucuk-hayvanlar.png", "35-kucuk-hayvanlar.webp"]:
    if os.path.exists(SRC + f35):
        cs = cells(load_animals(f35), 5, 6)
        for r, (pre, hgt) in enumerate([("hare", 21), ("fox", 24), ("afox", 24), ("ibex", 36), ("beaver", 19)]):
            if (r, 0) in cs:
                group(cs, {(r, c): f"{pre}_walk{c}" for c in range(4) if (r, c) in cs} | ({(r, 4): f"{pre}_graze"} if (r, 4) in cs else {}), hgt, (r, 0), 0)
        if (5, 0) in cs:
            group(cs, {(5, 0): "goose_swim0", (5, 1): "goose_swim1"}, 13, (5, 0), 0)
        if (5, 2) in cs:
            group(cs, {(5, 2): "duck_swim0", (5, 3): "duck_swim1"}, 10, (5, 2), 0)

# ağaçların altındaki çimen yuvarlağı zemine karışsın (tools/agac_taban.py)
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from agac_taban import fade_base
for n in list(out):
    if n.startswith(("r_pine", "r_oak")):
        img, ax, ay = out[n][:3]
        out[n] = (fade_base(img, ax, ay),) + tuple(out[n][1:])

# kamp ateşi: atlas.png'deki fire0..3 ayrı çizimler, taş halka her karede farklı (oyunda zıplıyordu).
# Sabit halka (fire0'dan, üstteki alevler silinmiş) + her kareden yalnız alev katmanı.
def fire_split():
    GOD = os.path.join(ROOT, "assets/sayfa/")
    aj = json.load(open(GOD + "atlas.json"))
    A = np.asarray(Image.open(GOD + "atlas.png").convert("RGBA")).astype(float)
    FW, FH, FX, FY = 150, 150, 75, 110
    def frame(k):
        x, y, w, h, ax, ay = aj["fire%d" % k][:6]
        c = np.zeros((FH, FW, 4))
        ox, oy = int(round(FX - ax)), int(round(FY - ay))
        c[oy:oy + h, ox:ox + w] = A[y:y + h, x:x + w]
        return c
    def fmask(im, cut):
        r, g, b, al = im[..., 0], im[..., 1], im[..., 2], im[..., 3]
        m = (r > 150) & (r - b > 70) & (r >= g) & (al > 8)
        m = ndimage.binary_closing(m, iterations=2)
        m = ndimage.binary_fill_holes(m) & (al > 8)
        return m & (np.arange(FH)[:, None] < cut)
    f0 = frame(0)
    r, g, b, al = [f0[..., i] for i in range(4)]
    grey = (al > 200) & (np.abs(r - g) < 25) & (np.abs(g - b) < 25)
    rows = np.nonzero(grey.sum(1) > 8)[0]
    top, mid = rows.min(), (rows.min() + rows.max()) // 2
    ring = f0.copy()
    ring[fmask(f0, top + 12), 3] = 0
    out["fire_ring"] = (Image.fromarray(ring.astype(np.uint8), "RGBA"), FX, FY)
    for k in range(4):
        f = frame(k)
        m = fmask(f, mid)
        fl = np.zeros_like(f)
        fl[m] = f[m]
        out["fire_fl%d" % k] = (Image.fromarray(fl.astype(np.uint8), "RGBA"), FX, FY)
fire_split()

# raf paketleme
items = sorted(out.items(), key=lambda kv: -kv[1][0].height)
W = 4096
x = y = rowh = 0
pos = {}
# resimler arası 16 px boşluk, köşeler 8'in katında: küçültülmüş kopyalarda (mipmap) komşu resim sızmasın
GAP = 16
def up8(v):
    return (v + 7) // 8 * 8
for n, it in items:
    img = it[0]
    if x + img.width > W:
        x = 0; y = up8(y + rowh + GAP); rowh = 0
    pos[n] = (x, y)
    x = up8(x + img.width + GAP)
    rowh = max(rowh, img.height)
sheet = Image.new("RGBA", (W, up8(y + rowh + GAP)))
meta = {}
for n, it in items:
    img, ax, ay = it[0], it[1], it[2]
    px, py = pos[n]
    sheet.paste(img, (px, py))
    meta[n] = [px, py, img.width, img.height, round(ax, 1), round(ay, 1), K] + [round(float(q), 1) for q in it[3:]]
sheet.save(os.path.join(ROOT, "assets/sayfa/atlas2.png"))
json.dump(meta, open(os.path.join(ROOT, "assets/sayfa/atlas2.json"), "w"))
print("ok", len(meta), sheet.size)
