#!/usr/bin/env python3
"""Tarla ekinleri: godot/assets/ekin.png üretir (dışarıdan resim yok).

Hücre 96×72 dünya birimi, 3 piksel/birim. Satır = evre (0 filiz, 1 genç, 2 boylu yeşil, 3 altın başak, 4 anız),
sütun = 4 çeşit. Hücrede bir karenin (64×32 eşkenar dörtgen) ekini var: i yönünde uzanan 3 sıra; sıra yerleri
tarla.gdshader'daki saban izlerinin sırtıyla aynı ((k+0.5)/3). Karenin ortası hücrede (48, 52).
Sonraki satırda inşa kartı simgesi (3×2 karelik küçük tarla) ve korkuluk. Onun altında (y = 1428'den) öteki ekinler:
5-6 arpa (boylu, olgun), 7-8 çavdar, 9-10 keten, 11-13 mercimek (genç, boylu, olgun), 14-15 pamuk. 2-3 buğdaydır.
"""
import math, random, os
from PIL import Image, ImageDraw
CW, CH, K, SS = 96, 72, 3, 3
AX, AY = 48, 52
R = K * SS

def mix(a, b, t):
    return tuple(int(round(a[q] + (b[q] - a[q]) * t)) for q in range(3))

def blade(d, x, y, h, lean, w, c0, c1, n=7):
    """tabandan uca incelen, kıvrılan sap"""
    p = []
    for q in range(n + 1):
        t = q / n
        p.append((x + lean * t * t, y - h * (t - 0.12 * t * t * abs(lean) / max(h, 1))))
    for q in range(n):
        t = q / n
        ww = max(1, int(round(w * R * (1 - 0.65 * t))))
        d.line([(p[q][0] * R, p[q][1] * R), (p[q + 1][0] * R, p[q + 1][1] * R)], fill=mix(c0, c1, t) + (255,), width=ww)
    return p[-1]

def ear(d, x, y, lean, c, rnd):
    """başak: çift sıra tane ve kılçık"""
    a = math.atan2(-1.0, lean * 0.16)
    ux, uy = math.cos(a), math.sin(a)
    L = rnd.uniform(5.2, 6.8)
    for s in (-1, 1):
        for q in range(4):
            t = q / 3
            bx, by = x + ux * L * t * 0.8, y + uy * L * t * 0.8
            d.line([(bx * R, by * R), ((bx + ux * 4.2 + s * 1.5 * -uy) * R, (by + uy * 4.2 + s * 1.5 * ux) * R)], fill=mix(c, (255, 240, 180), 0.35) + (190,), width=max(1, R // 6))
    for q in range(6):
        t = q / 5
        for s in (-1, 1):
            bx = x + ux * L * t + s * -uy * 0.75
            by = y + uy * L * t + s * ux * 0.75
            r = 0.95 * (1 - 0.35 * t)
            cc = mix(mix(c, (120, 72, 20), 0.35), mix(c, (255, 232, 150), 0.45), 0.5 + 0.5 * s * 0.8)
            d.ellipse([(bx - r) * R, (by - r * 1.3) * R, (bx + r) * R, (by + r * 1.3) * R], fill=cc + (255,))

def plant(d, x, y, st, rnd):
    if st == 0:
        for q in range(rnd.randint(2, 3)):
            blade(d, x + rnd.uniform(-.5, .5), y, rnd.uniform(2.6, 4.6), rnd.uniform(-2.2, 2.2), 0.75, (62, 98, 28), (142, 186, 62), 4)
    elif st == 1:
        for q in range(4):
            g = rnd.uniform(-.12, .12)
            blade(d, x + rnd.uniform(-1, 1), y, rnd.uniform(7, 11), rnd.uniform(-4, 4), 0.95, mix((40, 72, 20), (0, 0, 0), max(0, -g)), mix((120, 168, 48), (190, 210, 90), rnd.random() * .4), 5)
    elif st == 2:
        for q in range(5):
            blade(d, x + rnd.uniform(-1.3, 1.3), y, rnd.uniform(13, 19), rnd.uniform(-5, 5), 1.0, (36, 66, 20), mix((108, 152, 44), (176, 196, 84), rnd.random() * .5))
        if rnd.random() < .5:
            l = rnd.uniform(-2, 2)
            e = blade(d, x, y, rnd.uniform(18, 21), l, .7, (60, 92, 28), (150, 178, 70))
            ear(d, e[0], e[1], l, (150, 172, 74), rnd)
    elif st == 3:
        for q in range(3):
            blade(d, x + rnd.uniform(-1.4, 1.4), y, rnd.uniform(10, 16), rnd.uniform(-5, 5), .95, (112, 78, 26), mix((206, 160, 62), (226, 190, 92), rnd.random()))
        for q in range(2):
            l = rnd.uniform(-3.4, 3.4)
            e = blade(d, x + rnd.uniform(-1.4, 1.4), y, rnd.uniform(17, 22), l, .75, (128, 90, 30), (214, 172, 74))
            ear(d, e[0], e[1], l, mix((222, 170, 58), (206, 146, 42), rnd.random()), rnd)
    elif st in (5, 6):   # arpa: kısa, soluk; uzun kılçıklı, eğik başak
        o = st == 6
        for q in range(4):
            blade(d, x + rnd.uniform(-1.4, 1.4), y, rnd.uniform(9, 14), rnd.uniform(-5, 5), .95, (140, 112, 52) if o else (46, 78, 26), (222, 200, 128) if o else mix((130, 170, 62), (186, 204, 100), rnd.random()))
        for q in range(2 if o else rnd.randint(0, 1)):
            l = rnd.choice((-1, 1)) * rnd.uniform(3, 6)
            e = blade(d, x + rnd.uniform(-1.2, 1.2), y, rnd.uniform(14, 18), l, .7, (150, 122, 58) if o else (70, 104, 36), (226, 204, 130) if o else (160, 188, 84))
            c = (232, 208, 132) if o else (168, 192, 92)
            for k in range(7):   # kılçıklar
                t = k / 6
                d.line([((e[0] + l * .12 * t * 4) * R, (e[1] - 4 * t) * R), ((e[0] + l * .9 + (t - .5) * 5) * R, (e[1] - 10 - 3 * t) * R)], fill=mix(c, (255, 250, 215), .3) + (170,), width=max(1, R // 7))
            for k in range(5):
                t = k / 4; bx = e[0] + l * .3 * t; by = e[1] - 5.2 * t
                for sg in (-1, 1):
                    r = .85 * (1 - .3 * t)
                    d.ellipse([(bx + sg * .7 - r) * R, (by - r * 1.4) * R, (bx + sg * .7 + r) * R, (by + r * 1.4) * R], fill=mix(c, (150, 116, 56), .3 - .3 * sg) + (255,))
    elif st in (7, 8):   # çavdar: en boylu, ince, gri yeşil -> koyu saman
        o = st == 8
        for q in range(4):
            blade(d, x + rnd.uniform(-1.4, 1.4), y, rnd.uniform(14, 21), rnd.uniform(-4, 4), .8, (104, 78, 44) if o else (44, 74, 50), (188, 158, 104) if o else (124, 158, 118))
        for q in range(2 if o else 1):
            l = rnd.uniform(-2.6, 2.6)
            e = blade(d, x + rnd.uniform(-1.4, 1.4), y, rnd.uniform(22, 27), l, .65, (118, 90, 52) if o else (62, 96, 66), (202, 172, 116) if o else (142, 172, 130))
            ear(d, e[0], e[1], l * 2, (186, 146, 88) if o else (150, 176, 130), rnd)
    elif st in (9, 10):  # keten: incecik sap, mavi çiçek -> kahverengi kozalak
        o = st == 10
        for q in range(6):
            l = rnd.uniform(-3.5, 3.5)
            e = blade(d, x + rnd.uniform(-1.6, 1.6), y, rnd.uniform(11, 18), l, .55, (128, 98, 48) if o else (48, 88, 50), (206, 172, 98) if o else (118, 164, 104))
            if o:
                d.ellipse([(e[0] - 1.1) * R, (e[1] - 1.3) * R, (e[0] + 1.1) * R, (e[1] + 1.1) * R], fill=(150, 104, 52, 255)); d.ellipse([(e[0] - .7) * R, (e[1] - 1.1) * R, (e[0] + .3) * R, e[1] * R], fill=(204, 160, 92, 255))
            elif rnd.random() < .62:
                for k in range(5):
                    an = k * 1.257 + q
                    fx, fy = e[0] + math.cos(an) * 1.15, e[1] + math.sin(an) * .8
                    d.ellipse([(fx - .95) * R, (fy - .75) * R, (fx + .95) * R, (fy + .75) * R], fill=mix((92, 128, 220), (150, 180, 246), rnd.random()) + (255,))
                d.ellipse([(e[0] - .5) * R, (e[1] - .4) * R, (e[0] + .5) * R, (e[1] + .4) * R], fill=(244, 232, 170, 255))
    elif st in (11, 12, 13):   # mercimek: alçak, çalımsı, yaprakçıklı
        h = (4.5, 8, 7.5)[st - 11]; o = st == 13
        for q in range((3, 6, 6)[st - 11]):
            l = rnd.uniform(-5, 5); hh = h * rnd.uniform(.7, 1.15)
            c0, c1 = ((112, 84, 40), (186, 150, 80)) if o else ((48, 84, 34), (120, 166, 74))
            bx = x + rnd.uniform(-1.6, 1.6)
            blade(d, bx, y, hh, l, .5, c0, c1, 4)
            for k in range(5):
                t = (k + 1) / 5; px = bx + l * t * t; py = y - hh * t
                for sg in (-1, 1):
                    r = rnd.uniform(.8, 1.2)
                    d.ellipse([(px + sg * 1.2 - r) * R, (py - r * .6) * R, (px + sg * 1.2 + r) * R, (py + r * .6) * R], fill=mix(c0, c1, .35 + .6 * t) + (255,))
            if st != 11 and rnd.random() < .7:
                px, py = bx + l * .6, y - hh * .6
                d.ellipse([(px - 1.5) * R, (py - .8) * R, (px + 1.5) * R, (py + 1.0) * R], fill=((214, 164, 84) if o else (176, 204, 120)) + (255,))
    elif st in (14, 15):   # pamuk: dallı çalı, geniş yaprak, sarı çiçek -> patlamış beyaz kozalar
        o = st == 15
        if rnd.random() < .45: return
        c0, c1 = ((92, 62, 36), (150, 112, 66)) if o else ((58, 80, 32), (104, 150, 56))
        uc = []
        for q in range(5):
            l = rnd.uniform(-6, 6); hh = rnd.uniform(9, 15)
            blade(d, x, y, hh, l, .7, c0, c1, 5)
            uc += [(x + l * t * t, y - hh * t) for t in (.55, .8, 1)]
        for px, py in uc:
            if rnd.random() < (.35 if o else .85):
                r = rnd.uniform(1.6, 2.5); cy = mix((150, 104, 52), (120, 128, 58), rnd.random()) if o else mix((52, 98, 36), (124, 172, 66), rnd.random())
                for k in (-1, 0, 1): d.ellipse([(px + k * r * .6 - r * .62) * R, (py - r * .5 - (k == 0) * r * .3) * R, (px + k * r * .6 + r * .62) * R, (py + r * .45) * R], fill=mix(cy, (0, 0, 0), .12 * (k + 1)) + (255,))
        for px, py in uc[1:]:
            if o and rnd.random() < .62:
                r = rnd.uniform(1.25, 1.8)
                d.ellipse([(px - r * 1.2) * R, (py + .1) * R, (px + r * 1.2) * R, (py + r * 1.1) * R], fill=(118, 82, 48, 255))
                for ax, ay, t in ((-.7, .1, .16), (.75, .1, .22), (0, -.65, 0), (0, .25, .06)): d.ellipse([(px + ax * r - r * .8) * R, (py + ay * r - r * .75) * R, (px + ax * r + r * .8) * R, (py + ay * r + r * .75) * R], fill=mix((252, 250, 242), (168, 160, 150), t) + (255,))
            elif not o and rnd.random() < .16:
                d.ellipse([(px - 1.2) * R, (py - 1) * R, (px + 1.2) * R, (py + 1) * R], fill=(246, 226, 142, 255)); d.ellipse([(px - .4) * R, (py - .3) * R, (px + .4) * R, (py + .5) * R], fill=(196, 96, 70, 255))
    else:
        for q in range(4):
            blade(d, x + rnd.uniform(-1.1, 1.1), y, rnd.uniform(2, 3.6), rnd.uniform(-.7, .7), .75, (120, 92, 46), (212, 182, 110), 2)

def kare(d, cx, cy, st, rnd):
    n = [9, 11, 12, 13, 12, 12, 13, 12, 13, 12, 12, 9, 10, 10, 11, 11][st]
    ps = []
    for r in range(3):
        v = (r + .5) / 3
        for q in range(n):
            u = (q + .5 + rnd.uniform(-.35, .35)) / n
            ps.append((u + v, u, v + rnd.uniform(-.022, .022)))
    ps.sort()
    for _, u, v in ps:
        plant(d, cx + (u - v) * 32, cy - 16 + (u + v) * 16, st, rnd)

def korkuluk():
    im = Image.new("RGBA", (40 * R, 60 * R), (0, 0, 0, 0)); d = ImageDraw.Draw(im); rnd = random.Random(5)
    def cz(x0, y0, x1, y1, w, c):
        d.line([(x0 * R, y0 * R), (x1 * R, y1 * R)], fill=mix(c, (0, 0, 0), .35) + (255,), width=int(w * R))
        d.line([((x0 - .3 * w * .5) * R, (y0 - .25) * R), ((x1 - .3 * w * .5) * R, (y1 - .25) * R)], fill=c + (255,), width=int(w * R * .55))
    cz(20, 56, 20, 14, 2.2, (128, 92, 56)); cz(5, 25.5, 35, 23, 1.8, (134, 98, 60))
    # deri giysi
    pts = [(9, 23), (31, 21.5), (29, 27), (26, 28), (27, 42), (24, 45), (22.5, 41.5), (20, 46), (17.5, 42), (15, 45), (14, 41), (15, 28.5), (11, 28.5)]
    d.polygon([(x * R, y * R) for x, y in pts], fill=(112, 74, 42, 255))
    d.polygon([(x * R, y * R) for x, y in [(9, 23), (20, 22), (19, 44), (17.5, 42), (15, 45), (14, 41), (15, 28.5), (11, 28.5)]], fill=(140, 96, 56, 255))
    d.line([(14.4 * R, 33 * R), (26.5 * R, 32.4 * R)], fill=(196, 160, 96, 255), width=R)
    for x0, y0, s in [(6, 25, -1), (34, 23, 1)]:
        for q in range(9):
            blade(d, x0, y0 + 0, -rnd.uniform(3, 6), s * rnd.uniform(0, 4), .6, (188, 150, 72), (228, 196, 116), 3)
    d.ellipse([14.4 * R, 8 * R, 25.6 * R, 20.5 * R], fill=(168, 128, 64, 255)); d.ellipse([14.6 * R, 7.6 * R, 23.6 * R, 18.6 * R], fill=(214, 176, 100, 255))
    for x in (17.2, 21.6):
        d.ellipse([(x - .8) * R, 12 * R, (x + .8) * R, 13.8 * R], fill=(60, 38, 22, 255))
    d.line([(17.4 * R, 16.4 * R), (21.4 * R, 16.1 * R)], fill=(60, 38, 22, 255), width=R // 2)
    for q in range(16):
        blade(d, 20 + rnd.uniform(-5, 5), 9.5, rnd.uniform(2, 5), rnd.uniform(-3.5, 3.5), .7, (178, 138, 62), (232, 200, 118), 3)
    return im.resize((40 * K, 60 * K), Image.LANCZOS)

def main():
    W, H = CW * 4 * K, (CH * 16 + 116) * K
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for st in range(16):
        for v in range(4):
            im = Image.new("RGBA", (CW * R, CH * R), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
            kare(d, AX, AY, st, random.Random(st * 31 + v * 7 + 1))
            out.paste(im.resize((CW * K, CH * K), Image.LANCZOS), (v * CW * K, (st * CH + (116 if st > 4 else 0)) * K))
    # simge: 3×2 kare; toprak + yarısı altın yarısı yeşil
    y0 = CH * 5
    ic = Image.new("RGBA", (190 * R, 116 * R), (0, 0, 0, 0)); d = ImageDraw.Draw(ic)
    ox, oy = 78, 32
    P = lambda i, j: ((ox + (i - j) * 32) * R, (oy + (i + j) * 16) * R)
    g = .08
    d.polygon([P(-g, -g), P(3 + g, -g), P(3 + g, 2 + g), P(-g, 2 + g)], fill=(70, 46, 26, 255))
    for r in range(6):
        a, b = r / 3 + .05, r / 3 + .22
        d.polygon([P(0, a), P(3, a), P(3, b), P(0, b)], fill=(122, 84, 48, 255))
    rnd = random.Random(3)
    for s, i, j in sorted((i + j, i, j) for i in range(3) for j in range(2)):
        x, y = P(i + .5, j + .5); kare(d, x / R, y / R, 3 if i < 2 else 1, rnd)
    out.paste(ic.resize((190 * K, 116 * K), Image.LANCZOS), (0, y0 * K))
    out.paste(korkuluk(), (200 * K, y0 * K))
    p = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../godot/assets/ekin.png")
    out.save(p); print(out.size, os.path.getsize(p))

if __name__ == "__main__":
    main()
