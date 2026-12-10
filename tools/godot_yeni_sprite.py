"""3. aşama görsellerini (assets/kaynak/8..12) keser ve Godot için ikinci sprite sayfasını üretir:
godot/assets/atlas2.png + atlas2.json. Kayıt biçimi atlas.json ile aynı: [sx, sy, w, h, ax, ay, K].
Her hücredeki parçalar ızgaraya göre toplanır; bir hayvanın tüm kareleri aynı ölçekle küçültülür.
Çalıştır: python3 tools/godot_yeni_sprite.py"""
import json, os
import numpy as np
from PIL import Image
from scipy import ndimage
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

# raf paketleme
items = sorted(out.items(), key=lambda kv: -kv[1][0].height)
W = 2048
x = y = rowh = 0
pos = {}
for n, (img, ax, ay) in items:
    if x + img.width + 2 > W:
        x = 0; y += rowh + 2; rowh = 0
    pos[n] = (x, y)
    x += img.width + 2
    rowh = max(rowh, img.height)
sheet = Image.new("RGBA", (W, y + rowh + 2))
meta = {}
for n, (img, ax, ay) in items:
    px, py = pos[n]
    sheet.paste(img, (px, py))
    meta[n] = [px, py, img.width, img.height, round(ax, 1), round(ay, 1), K]
sheet.save(os.path.join(ROOT, "godot/assets/atlas2.png"))
json.dump(meta, open(os.path.join(ROOT, "godot/assets/atlas2.json"), "w"))
print("ok", len(meta), sheet.size)
