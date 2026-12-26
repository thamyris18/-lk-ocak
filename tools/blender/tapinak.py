"""Ata tapınağı (geç oyunun ortak işi, scripts/buyuk.gd): beş hâl, yaz ve kış. tp0 kazı başı, tp1 temel, tp2 taş halka, tp3 dikilitaşlar, tp4 bitmiş.
Çalıştır: CZ=8 python3 tapinak.py <çıktı klasörü> <hepsi|0..4|0k..4k> [örnek]   sonra tools/tapinak_paketle.py"""
import sys
IS3 = sys.argv[2]; sys.argv[2] = 'bos'
from yapilar import *
D = Vector((math.sqrt(.5), math.sqrt(.5), 0)); U = Vector((math.sqrt(.5), -math.sqrt(.5), 0)); UP = Vector((0, 0, 1))   # ekranda sağ, bakana doğru, yukarı
LIME = [(.10, .080, .053), (.25, .208, .145), (.43, .372, .272), (.58, .515, .395)]
R = 1.34; ON = -math.pi / 4      # halkanın yarıçapı; bakana dönük yön (kapı)
fark = lambda a, b: abs((a - b + math.pi) % math.tau - math.pi)

def disk(m, r, z, sd, ob=.07, n=80):
    vs = [(0, 0, z)] + [(math.cos(math.tau * i / n) * r * (1 + ob * noise.noise(Vector((math.cos(math.tau * i / n) * 2, math.sin(math.tau * i / n) * 2, sd)))),
                         math.sin(math.tau * i / n) * r * (1 + ob * noise.noise(Vector((math.cos(math.tau * i / n) * 2, math.sin(math.tau * i / n) * 2, sd)))), z) for i in range(n)]
    me = bpy.data.meshes.new('d'); me.from_pydata(vs, [], [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)]); me.update(); link(me, m, 'disk')

def dikili(st, p, h, rot, k=1.0):
    """T başlı dikilitaş: ince gövde, geniş baş; rot geniş yüzünün baktığı yön"""
    rock(st, (.052 * k, .108 * k, h / 2), (p.x, p.y, -.02), rot, .05, boxy=.86, taper=-.04, tilt=(random.uniform(-.02, .02), random.uniform(-.02, .02)))
    rock(st, (.062 * k, .188 * k, .062 * k), (p.x, p.y, h - .055), rot, .05, boxy=.86)

def yigin(st, p, n, z0=.07):
    for i in range(n):
        q = p + D * random.uniform(-.16, .16) + U * random.uniform(-.1, .1)
        rock(st, (z0 * random.uniform(.9, 1.4), z0, z0 * .7), (q.x, q.y, 0 if i < n * .65 else z0 * 1.2), random.random() * 3, .09, boxy=.6)

def kizak(wd, rp, st, p, rot):
    """ağaç kızak üstünde bağlı büyük taş"""
    a = Vector((math.cos(rot), math.sin(rot), 0)); b = Vector((-a.y, a.x, 0))
    for s in (-1, 1): log(wd, p + b * .11 * s - a * .36 + UP * .035, p + b * .11 * s + a * .36 + UP * .05, .028, wob=.1)
    for s in (-.2, .05, .28): log(wd, p + a * s - b * .17 + UP * .075, p + a * s + b * .17 + UP * .075, .02, wob=.1)
    rock(st, (.27, .095, .06), tuple(p + UP * .09), rot, .05, boxy=.85)
    for s in (-.12, .12): rope(rp, p + a * s + UP * .15, a, .105, 3, .008)

def tapinak(ev, snow=0):
    reset(70)
    st = mat('st', LIME, 3.4, bump=.9, moss=0, snow=snow, rand=.16, pit=.7)
    duv = mat('st2', LIME, 5, bump=.9, moss=.05, snow=snow, rand=.24, pit=.6)
    wd = mat('wd', WOOD, 5, (3.2, 3.2, .7), .6, snow=snow, rand=.2); rp = mat('rp', ROPE, 30, rand=.1)
    base(1.62, snow, 2600, 20, 7)
    disk(mat('to', [(.10, .068, .04), (.19, .132, .08), (.28, .20, .125)] if ev == 0 else [(.26, .215, .15), (.38, .325, .235), (.47, .41, .31)], 7, bump=.5, snow=dict(olcek=3, lo=.55, hi=.9, amt=1.3) if snow else False, rand=0), 1.24, .02, 3)
    random.seed(71)
    if ev == 0:
        for i in range(16):
            a = math.tau * i / 16; p = Vector((math.cos(a) * R, math.sin(a) * R, 0)); log(wd, p - UP * .02, p + UP * random.uniform(.2, .27), .018, .014, wob=.1)
            a2 = math.tau * (i + 1) / 16; log(rp, p + UP * .16, Vector((math.cos(a2) * R, math.sin(a2) * R, .16)), .006, seg=6, rings=5, bk=2.5)
        disk(mat('dirt', [(.05, .032, .019), (.105, .07, .042), (.16, .11, .068)], 9, bump=.8, snow=dict(olcek=3, lo=.6, hi=.95, amt=1.2) if snow else False, rand=0), .72, .026, 9, .3)
        yb = mat('to2', DIRT, 8, bump=.9, snow=snow, rand=.1, tur='toprak')
        for x, y, r in ((-.62, -.42, .22), (.5, -.62, .18), (.72, .1, .15)): q = D * x + U * y; rock(yb, (r * 1.25, r, r * .42), (q.x, q.y, 0), x * 3, .34, 4, bury=.4)
        yigin(st, D * -.72 + U * .42, 9); kizak(wd, rp, st, D * .42 + U * .62, math.pi / 4 + .25)
    # duvar: sıra sıra taş; kapı bakana doğru açık
    kat = {0: 0, 1: 1, 2: 3, 3: 3, 4: 3}[ev]
    for k in range(kat):
        n = 40; r = R - k * .018
        for i in range(n):
            a = math.tau * (i + (k % 2) * .5) / n + random.uniform(-.02, .02)
            if fark(a, ON) < .24: continue
            rock(duv, (.088, .112 * random.uniform(.88, 1.12), .062 * random.uniform(.9, 1.12)), (math.cos(a) * r, math.sin(a) * r, k * .112 - .01), a, .10, 3, boxy=.66)
    if kat:                                                    # iç seki
        for i in range(30):
            a = math.tau * i / 30
            if fark(a, ON) < .36: continue
            rock(duv, (.075, .118, .035), (math.cos(a) * (R - .2), math.sin(a) * (R - .2), 0), a, .07, 3, boxy=.76)
    if ev == 1: yigin(duv, D * -.3 + U * .3, 12, .06); yigin(duv, D * .45 + U * -.1, 9, .06); kizak(wd, rp, st, D * .1 + U * .72, math.pi / 4 - .2)
    if ev == 2: kizak(wd, rp, st, D * -.12 + U * .2, math.pi / 4 + .15); dikili_yatik(st, D * .36 + U * -.32)
    if ev >= 2:                                                # kapı taşları
        for s in (-1, 1): a = ON + s * .27; rock(st, (.085, .075, .29 if ev < 4 else .36), (math.cos(a) * R, math.sin(a) * R, -.02), a, .06, boxy=.8)
    if ev >= 3:
        for i in range(10):
            a = ON + math.tau * (i + .5) / 10 + (.06 if i == 0 else -.06 if i == 9 else 0)
            dikili(st, Vector((math.cos(a), math.sin(a), 0)) * (R - .05), .66 + random.uniform(-.04, .05), a + math.pi / 2)
    if ev == 3:
        kizak(wd, rp, st, D * -.3 + U * .1, math.pi / 4 + .1); yigin(st, D * .45 + U * .05, 6, .05)
    if ev == 4:
        rock(st, (.075, .33, .062), tuple(U * R + UP * .67), ON, .05, boxy=.84)      # kapının üst taşı
        for s in (-1, 1): dikili(st, D * .30 * s + U * -.10, 1.12, ON, 1.42)
        kz = mat('kz', [(.26, .045, .022), (.40, .085, .042)], 20, bump=.2, rand=.05, tur='yok'); ko = mat('ko', [(.03, .022, .017), (.06, .045, .034)], 14, bump=.2, rand=0, tur='yok')
        for s in (-1, 1):                                      # aşı boyası: kuşak, güneş, geyik ve kuş
            c = D * .30 * s + U * (-.10 + .083)
            sr = lambda x, z, m, r=.013: ellip(m, c + D * x + UP * z, (r, r * .5, r))
            for z in (.36, .40):
                for x in range(-6, 7): sr(x * .021, z + (.012 if x % 2 else -.012), kz, .015)
            if s < 0:
                for i in range(12): a = math.tau * i / 12; sr(math.cos(a) * .055, .74 + math.sin(a) * .055, kz, .014); sr(math.cos(a) * .095, .74 + math.sin(a) * .095, kz, .012)
                ellip(kz, c + UP * .74, (.034, .012, .034))
            else:
                for x, z in [(i * .012 - .06, .66 + .006 * math.sin(i)) for i in range(11)] + [(-.055, .64 - i * .012) for i in range(6)] + [(.05, .64 - i * .012) for i in range(6)] + [(.07 + i * .007, .675 + i * .013) for i in range(5)] + [(.10 + i * .009, .745 + i * .013) for i in range(5)] + [(.095 - i * .008, .745 + i * .013) for i in range(5)]: sr(x, z, ko, .0145)
        # sunak: yassı taş, üstünde ateş çanağı; iki yanda sancak
        rock(st, (.15, .13, .085), tuple(U * .02), math.pi / 4, .06, boxy=.82)
        cl = mat('cl', [(.20, .10, .055), (.36, .20, .115)], 9, rand=0); p = U * .02 + UP * .17
        for i in range(18): a = math.tau * i / 18; rock(cl, (.022, .028, .03), (p.x + math.cos(a) * .082, p.y + math.sin(a) * .082, p.z), a, .05, 2)
        ellip(ko, p + UP * .02, (.075, .075, .02))
        rd = mat('red', [(.30, .055, .028), (.46, .10, .05)], 9, snow=False, rand=.03)
        for s in (-1, 1):
            q = D * (.52 * s) + U * (R + .12); log(wd, q - UP * .02, q + UP * .92, .022, .016, wob=.1)
            log(wd, q + UP * .84 - D * .10, q + UP * .84 + D * .10, .010, wob=.1)
            vs, fs = [], []
            for i in range(9):
                for x in range(7): vs.append(q + U * (.022 + .014 * math.sin(i * .9 + x * .8)) + D * ((x - 3) * .028 * (1 - .03 * i)) + UP * (.835 - i * .042 - (.03 if i == 8 and x % 2 else 0)))
            for i in range(8):
                for x in range(6): fs.append((i * 7 + x, i * 7 + x + 1, i * 7 + x + 8, i * 7 + x + 7))
            me = bpy.data.meshes.new('b'); me.from_pydata([tuple(v) for v in vs], [], fs); me.update(); link(me, rd, 'bayrak')
    render(f'tp{ev}' + ('_snow' if snow else ''), 164, 140, 48)

def ellip(m, p, r):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=8, location=tuple(p)); o = bpy.context.object
    o.rotation_euler = (0, 0, math.pi / 4); o.scale = r; o.data.materials.append(m)
    for f in o.data.polygons: f.use_smooth = True

def dikili_yatik(st, p):
    rock(st, (.36, .10, .055), tuple(p), math.pi / 4 - .3, .05, boxy=.86)

for ev in range(5):
    for k in (0, 1):
        if IS3 in ('hepsi', f'{ev}' + 'k' * k): tapinak(ev, k)
