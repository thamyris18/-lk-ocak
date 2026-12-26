"""Ata tapınağının aşamaları (tools/blender/tapinak.py çıktıları) -> godot/assets/cizim/tapinak.webp + cizim.json kaydı.
ayrinti_paketle.py sayfaları baştan dizerse bu kayıtları tanımaz: ondan sonra yeniden çalıştır.
Çalıştır: python3 tools/tapinak_paketle.py <çizim klasörü> ; sonra: cd godot; godot --headless --path . --import"""
import json
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot", "assets", "cizim")
KL = sys.argv[1]
U_EN, U_AYAK = 164.0, 48.0      # çizimin eni ve ayak çizgisinin alttan yüksekliği (oyun birimi)
KY, KK, EN = 4.6, 4.0, 2048     # birim başına nokta: yaz, kar
isler = []
for q in range(5):
    for kar in ("", "_snow"):
        n = "tp%d%s" % (q, kar)
        im = Image.open("%s/%s.png" % (KL, n)).convert("RGBA")
        k0 = im.width / U_EN
        ax, ay = im.width / 2.0, im.height - U_AYAK * k0
        # toprağın alt kenarı çimene yumuşak karışsın (üst yarıda taşlar yükselir, ona dokunma)
        m = Image.new("L", im.size, 0)
        c = ImageDraw.Draw(m)
        c.ellipse((ax - 74 * k0, ay - 37.5 * k0, ax + 74 * k0, ay + 37.5 * k0), fill=255)
        m = m.filter(ImageFilter.GaussianBlur(1.6 * k0))
        c = ImageDraw.Draw(m)
        c.rectangle((0, 0, im.width, ay - 4 * k0), fill=255)
        im.putalpha(ImageChops.multiply(im.getchannel("A"), m))
        al = im.getchannel("A").point(lambda v: 255 if v > 6 else 0).getbbox()
        x0, y0, x1, y1 = max(0, al[0] - 8), max(0, al[1] - 8), min(im.width, al[2] + 8), min(im.height, al[3] + 8)
        im = im.crop((x0, y0, x1, y1))
        k = KK if kar else KY
        o = k / k0
        bo = (round(im.width * o), round(im.height * o))
        isler.append((n, im.convert("RGBa").resize(bo, Image.LANCZOS).convert("RGBA"), (ax - x0) * o, (ay - y0) * o, k))
isler.sort(key=lambda e: -e[1].height)
raf = []      # [y, boy, x]
kayit = []
for n, im, ax, ay, k in isler:
    for r in raf:
        if r[2] + im.width + 4 <= EN and im.height <= r[1]:
            break
    else:
        r = [4 if not raf else raf[-1][0] + raf[-1][1] + 4, im.height + -im.height % 4, 4]
        raf.append(r)
    kayit.append((n, im, r[2], r[0], ax, ay, k))
    r[2] += im.width + 4
    r[2] += -r[2] % 4
s = Image.new("RGBA", (EN, raf[-1][0] + raf[-1][1] + 4))
yol = D + "/cizim.json"
d = json.load(open(yol, encoding="utf-8"))
if "tapinak" not in d["sayfa"]:
    d["sayfa"].append("tapinak")
i = d["sayfa"].index("tapinak")
for n, im, x, y, ax, ay, k in kayit:
    s.paste(im, (x, y))
    d["resim"][n] = [i, x, y, im.width, im.height, round(ax, 2), round(ay, 2), k]
s.save(D + "/tapinak.webp", lossless=True, method=6, exact=True, quality=80)
json.dump(d, open(yol, "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"))
print(len(kayit), "resim", s.size)
