#!/usr/bin/env python3
"""Tarla ekinleri: godot/assets/ekin.png. Hücreler Blender'da modellenir (tools/blender/ekin3b.py), burada paketlenir.
Çalıştır: for q in 0,1,2,3 4,5,6,7 8,9,10,11 12,13,14,15: python3 tools/blender/ekin3b.py <klasör> $q ; python3 tools/ekin.py <klasör>

Hücre 96×72 dünya birimi, 3 piksel/birim. Satır = evre, sütun = 4 çeşit. Hücrede bir karenin (64×32 eşkenar dörtgen)
ekini var: i yönünde uzanan 3 sıra; sıra yerleri tarla.gdshader'daki saban izlerinin sırtıyla aynı ((k+0.5)/3).
Karenin ortası hücrede (48, 52). 0 filiz, 1 genç, 2 buğday boylu, 3 buğday olgun, 4 anız; sonraki satırda inşa kartı
simgesi (3×2 karelik küçük tarla); onun altında (y = 1428'den) 5-6 arpa (boylu, olgun), 7-8 çavdar, 9-10 keten,
11-13 mercimek (genç, boylu, olgun), 14-15 pamuk. Korkuluk atlas4'te (koy_paketle.py).
"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
CW, CH, K = 96, 72, 3
def hucre(st, v): return Image.open(f"{sys.argv[1]}/ek{st}_{v}.png").convert("RGBA").resize((CW * K, CH * K), Image.LANCZOS)
def simge():
    ic = Image.new("RGBA", (190 * K, 116 * K)); d = ImageDraw.Draw(ic); g = .10
    P = lambda i, j: ((78 + (i - j) * 32) * K, (32 + (i + j) * 16) * K)
    d.polygon([P(-g, -g), P(3 + g, -g), P(3 + g, 2 + g), P(-g, 2 + g)], fill=(104, 74, 46, 255))
    for r in range(6): d.polygon([P(0, r / 3 + .05), P(3, r / 3 + .05), P(3, r / 3 + .24), P(0, r / 3 + .24)], fill=(146, 108, 70, 255))
    ic = ic.filter(ImageFilter.GaussianBlur(1.2)); a = np.asarray(ic).astype(np.float32); n = np.random.default_rng(3).normal(0, 9, a.shape[:2]); a[..., :3] += n[..., None]
    ic = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")
    for _, i, j in sorted((i + j, i, j) for i in range(3) for j in range(2)):
        x, y = P(i + .5, j + .5); ic.alpha_composite(hucre(3 if i < 2 else 1, (i + j) % 4), (int(x - 48 * K), max(0, int(y - 52 * K))), (0, max(0, int(52 * K - y))))
    return ic
out = Image.new("RGBA", (CW * 4 * K, (CH * 16 + 116) * K))
for st in range(16):
    for v in range(4): out.paste(hucre(st, v), (v * CW * K, (st * CH + (116 if st > 4 else 0)) * K))
out.paste(simge(), (0, CH * 5 * K))
p = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../godot/assets/ekin.png"); out.save(p, optimize=True); print(out.size, os.path.getsize(p))
