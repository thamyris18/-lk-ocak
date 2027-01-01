"""Fındık çalısı, mantar, balık sepeti ve simgeleri (tools/blender/doga.py çıktıları) -> godot/assets/cizim/doga.webp + cizim.json kaydı.
ayrinti_paketle.py sayfaları baştan dizerse bu kayıtları tanımaz: ondan sonra yeniden çalıştır.
Çalıştır: python3 tools/doga_paketle.py <çizim klasörü> ; sonra: cd godot; godot --headless --path . --import"""
import json, os, sys
from PIL import Image
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot", "assets", "cizim")
KL, EN = sys.argv[1], 1024
AD = {"bs_bos": "b_sepet"}
L = []
for f in sorted(os.listdir(KL)):
    if not f.endswith(".png"): continue
    n = f[:-4]
    w, h, up, k0 = (float(x) for x in open("%s/%s.txt" % (KL, n)).read().split())
    im = Image.open("%s/%s" % (KL, f)).convert("RGBA")
    k = 8.0 if n.startswith("ik_") else (4.6 if n.endswith("kis") else 5.5)
    ax, ay = im.width / 2.0, im.height - up * k0
    b = im.getchannel("A").point(lambda v: 255 if v > 5 else 0).getbbox()
    x0, y0, x1, y1 = max(0, b[0] - 6), max(0, b[1] - 6), min(im.width, b[2] + 6), min(im.height, b[3] + 6)
    im = im.crop((x0, y0, x1, y1)); o = k / k0
    im = im.convert("RGBa").resize((round(im.width * o), round(im.height * o)), Image.LANCZOS).convert("RGBA")
    L.append((AD.get(n, n), im, (ax - x0) * o, (ay - y0) * o, k))
L.sort(key=lambda e: -e[1].height)
x = y = 4; sat = 0; K = []
for n, im, ax, ay, k in L:
    if x + im.width + 4 > EN: x = 4; y += sat + 6; y += -y % 4; sat = 0
    K.append((n, im, x, y, ax, ay, k)); sat = max(sat, im.height); x += im.width + 6; x += -x % 4
boy = y + sat + 4; boy += -boy % 4
s = Image.new("RGBA", (EN, boy)); yol = D + "/cizim.json"; d = json.load(open(yol, encoding="utf-8"))
if "doga" not in d["sayfa"]: d["sayfa"].append("doga")
i = d["sayfa"].index("doga")
for n, im, x, y, ax, ay, k in K:
    s.paste(im, (x, y)); d["resim"][n] = [i, x, y, im.width, im.height, round(ax, 2), round(ay, 2), k]
s.save(D + "/doga.webp", lossless=True, method=6, exact=True, quality=80)
json.dump(d, open(yol, "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"))
print(len(K), "resim", s.size)
