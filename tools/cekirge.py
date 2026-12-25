"""Çekirge sürüsü kartındaki çekirge (iki kare: kanat yukarıda, kanat aşağıda) -> godot/assets/manzara/cekirge.png (sahne.gd *cekirge)
python3 tools/cekirge.py"""
import math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

S = 6
W, H = 128, 96


def kanat(yon):
    """saydam, damarlı kanat çifti; yon: 1 yukarı, 0 aşağı-geri"""
    im = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
    for arka in (1, 0):
        q = Image.new("RGBA", im.size, (0, 0, 0, 0)); d = ImageDraw.Draw(q)
        k = (74 - 5 * arka, 45)
        ac = math.radians((118 if yon else 197) + (17 if arka else 0) * (1 if yon else -1))
        uz, en = (46, 13.5) if not arka else (40, 15)
        P = []
        for i in range(41):
            t = i / 40; g = en * math.sin(math.pi * min(1, t * 0.98 + 0.02)) ** 0.62 * (0.55 + 0.55 * t)
            P.append((t * uz, -g * 0.42))
        for i in range(40, -1, -1):
            t = i / 40; g = en * math.sin(math.pi * min(1, t * 0.98 + 0.02)) ** 0.62 * (0.55 + 0.55 * t)
            P.append((t * uz, g * 0.72))
        dn = lambda x, y: ((k[0] + x * math.cos(ac) + y * math.sin(ac)) * S, (k[1] - x * math.sin(ac) + y * math.cos(ac)) * S)
        d.polygon([dn(*p) for p in P], fill=(214, 200, 150, 128 if not arka else 96), outline=(96, 80, 36, 205), width=int(0.8 * S))
        for v in range(-2, 5):
            L = [dn(t / 12 * uz * 0.94, v / 6 * en * math.sin(math.pi * t / 12.5) ** 0.7) for t in range(13)]
            d.line(L, fill=(120, 100, 48, 120), width=int(0.5 * S))
        for t in range(3, 12):
            x = t / 12 * uz
            d.line([dn(x, -en * 0.35), dn(x + 1.5, en * 0.6)], fill=(120, 100, 48, 60), width=int(0.4 * S))
        im.alpha_composite(q)
    return im


def govde():
    im = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    e = lambda x, y, rx, ry, c: d.ellipse([(x - rx) * S, (y - ry) * S, (x + rx) * S, (y + ry) * S], fill=c)
    L = lambda P, c, w: d.line([(x * S, y * S) for x, y in P], fill=c, width=int(w * S), joint="curve")
    koyu, orta, acik = (70, 66, 22, 255), (128, 120, 40, 255), (186, 172, 74, 255)
    L([(66, 52), (45, 40), (30, 62), (24, 65)], koyu, 1.8)                       # uzaktaki arka bacak
    for x in (76, 86): L([(x, 54), (x + 3, 62), (x + 9, 66)], koyu, 1.6)          # ön bacaklar
    n = 60                                                                         # karın: arkaya incelir, boğumlu
    for i in range(n):
        t = i / (n - 1); x = 28 + 46 * t; y = 57 - 8.5 * t; r = 2.3 + 4.4 * t ** 0.8
        b = 0.86 + 0.14 * math.cos(t * 44)
        e(x, y, 1.8, r, tuple(int(c * b) for c in orta[:3]) + (255,))
        e(x, y + r * 0.42, 1.8, r * 0.46, tuple(int(c * b) for c in acik[:3]) + (255,))
        e(x, y - r * 0.62, 1.8, r * 0.34, tuple(int(c * b) for c in koyu[:3]) + (255,))
    e(80, 47.5, 10.5, 7.4, orta); e(80, 50.5, 9.4, 4.2, acik); e(78, 43.2, 9.0, 2.9, koyu)
    e(92, 46.5, 6.6, 6.9, orta); e(93, 49.5, 5.0, 3.8, acik); e(94.2, 43.8, 2.1, 2.7, (24, 18, 10, 255)); e(94.9, 42.9, 0.7, 0.8, (240, 235, 210, 255))
    L([(96, 40.5), (104, 34), (113, 32)], koyu, 0.9); L([(97, 41.5), (107, 37), (116, 38)], koyu, 0.9)
    for i in range(24):                                                            # yakın arka bacağın kalın budu
        t = i / 23; e(70 - 26 * t, 53 - 19 * t, 4.3 - 2.5 * t, 4.3 - 2.5 * t, orta)
        e(70 - 26 * t, 54.3 - 19 * t, 3.0 - 1.9 * t, 2.4 - 1.5 * t, acik)
    L([(44, 34), (27, 68), (20, 71)], koyu, 2.0)
    for i in range(6): L([(41 - i * 2.4, 40 + i * 4.8), (38.6 - i * 2.4, 39.2 + i * 4.8)], koyu, 0.8)
    return im


if __name__ == "__main__":
    R = Image.new("RGBA", (W * 2, H), (0, 0, 0, 0))
    for i, y in enumerate((1, 0)):
        q = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0)); k = kanat(y)
        a = govde(); q.alpha_composite(a); q.alpha_composite(k)
        # koyu ince kenar: uzaktan da seçilsin
        al = a.getchannel("A").filter(ImageFilter.GaussianBlur(1.0 * S)).point(lambda v: min(150, v * 2))
        z = Image.new("RGBA", q.size, (34, 28, 10, 0)); z.putalpha(al); z.alpha_composite(q)
        R.paste(z.resize((W, H), Image.LANCZOS), (i * W, 0))
    R.save(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "godot/assets/manzara/cekirge.png"), optimize=True)
