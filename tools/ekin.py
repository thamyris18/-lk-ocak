#!/usr/bin/env python3
"""Tarla ekinleri: Blender hücreleri → oyun sayfalarına girecek kırpılmış resimler (tools/ayrinti_paketle.py --ekin çağırır).
Çizim: CZ=8 python3 tools/blender/ekin3b.py <klasör> 0,2,4,6,8,10,12,14 40   (öbür yarısı ikinci süreçte)  → ek<evre>_<çeşit>.png

Hücre 96×72 dünya birimi; karenin (64×32 eşkenar dörtgen) ortası hücrede (48, 52). İçinde i yönünde uzanan 3 sıra ekin var:
sıra yerleri tarla.gdshader'daki saban izlerinin sırtıyla aynı ((k+0.5)/3). 4 çeşit.
Evreler: 0 filiz, 1 genç, 2 buğday boylu, 3 buğday olgun, 4 anız, 5-6 arpa (boylu, olgun), 7-8 çavdar, 9-10 keten,
11-13 mercimek (genç, boylu, olgun), 14-15 pamuk. ek_simge: inşa kartındaki 3×2 karelik küçük tarla.
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

CW, CH, OX, OY = 96, 72, 48, 52


def hucre(kok, st, v, k):
    return Image.open(os.path.join(kok, f"ek{st}_{v}.png")).convert("RGBA").resize((round(CW * k), round(CH * k)), Image.LANCZOS)


def simge(kok, k):
    """190×116 birimlik küçük tarla: önde genç, arkada olgun buğday"""
    ic = Image.new("RGBA", (round(190 * k), round(116 * k)))
    d = ImageDraw.Draw(ic)
    g = .10
    P = lambda i, j: ((78 + (i - j) * 32) * k, (32 + (i + j) * 16) * k)
    d.polygon([P(-g, -g), P(3 + g, -g), P(3 + g, 2 + g), P(-g, 2 + g)], fill=(104, 74, 46, 255))
    for r in range(6):
        d.polygon([P(0, r / 3 + .05), P(3, r / 3 + .05), P(3, r / 3 + .24), P(0, r / 3 + .24)], fill=(146, 108, 70, 255))
    ic = ic.filter(ImageFilter.GaussianBlur(.4 * k))
    a = np.asarray(ic).astype(np.float32)
    a[..., :3] += np.random.default_rng(3).normal(0, 9, a.shape[:2])[..., None]
    ic = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")
    for _, i, j in sorted((i + j, i, j) for i in range(3) for j in range(2)):
        x, y = P(i + .5, j + .5)
        ic.alpha_composite(hucre(kok, 3 if i < 2 else 1, (i + j) % 4, k), (int(x - OX * k), max(0, int(y - OY * k))), (0, max(0, int(OY * k - y))))
    return ic


def kirp(im, ax, ay):
    b = im.getchannel("A").point(lambda q: 255 if q > 4 else 0).getbbox()
    b = (max(0, b[0] - 2), max(0, b[1] - 2), min(im.width, b[2] + 2), min(im.height, b[3] + 2))
    return im.crop(b), ax - b[0], ay - b[1]


def resimler(kok, k):
    """(ad, resim, tutunma x, tutunma y) … k piksel/birimde"""
    for st in range(16):
        for v in range(4):
            yield (f"ek{st}_{v}", *kirp(hucre(kok, st, v, k), OX * k, OY * k))
    yield ("ek_simge", *kirp(simge(kok, k), 95 * k, 100 * k))
