"""Yarım yapıların (s_*, b_anit_p*) ve kıyı taşlarının karlı hâlleri: godot/assets/cizim/kis2.webp + cizim.json kaydı.
Kışın kurulan yapının dibi yemyeşil kalmasın diye tools/kar.py ile şimdiki yaz resminden üretilir.
ayrinti_paketle.py sayfaları baştan dizerse bu kayıtları tanımaz: ondan sonra yeniden çalıştır.
Çalıştır: python3 tools/iskele_kar.py ; sonra: cd godot; godot --headless --path . --import"""
import json
import os

from PIL import Image

import kar

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot", "assets", "cizim")
K, EN = 4.0, 2048
d = json.load(open(D + "/cizim.json", encoding="utf-8"))
R = d["resim"]
sf = {}
isler = []
for n in sorted(R):
    if not (n.startswith(("s_", "b_anit_p", "dc_stone"))) or "_snow" in n or n == "s_fire":
        continue
    v = R[n]
    if v[0] not in sf:
        sf[v[0]] = Image.open("%s/%s.webp" % (D, d["sayfa"][v[0]])).convert("RGBA")
    im = sf[v[0]].crop((v[1], v[2], v[1] + v[3], v[2] + v[4]))
    q = kar.snow(im, sum(map(ord, n)), cap=9.0, foot=0.95)
    o = K / v[7]
    en, boy = round(v[3] * o), round(v[4] * o)
    isler.append((n + "_snow", q.convert("RGBa").resize((en, boy), Image.LANCZOS).convert("RGBA"), v[5] * o, v[6] * o))
isler.sort(key=lambda e: -e[1].height)
x = y = sat = 4
kayit = []
for n, im, ax, ay in isler:
    if x + im.width + 4 > EN:
        x, y = 4, y + sat + 4
        y += -y % 4
        sat = 0
    kayit.append((n, im, x, y, ax, ay))
    sat = max(sat, im.height)
    x += im.width + 4
    x += -x % 4
boy = y + sat + 4
boy += -boy % 4
s = Image.new("RGBA", (EN, boy))
if "kis2" not in d["sayfa"]:
    d["sayfa"].append("kis2")
i = d["sayfa"].index("kis2")
for n, im, x, y, ax, ay in kayit:
    s.paste(im, (x, y))
    R[n] = [i, x, y, im.width, im.height, round(ax, 2), round(ay, 2), K]
s.save(D + "/kis2.webp", lossless=True, method=4, exact=True, quality=60)
yol = D + "/cizim.json"
json.dump(d, open(yol, "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"))
print(len(kayit), "resim", s.size)
