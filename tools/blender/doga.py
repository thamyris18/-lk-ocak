"""1 Ocak 2027 eklemeleri: fındık çalısı (fn_yaz, fn_dolu, fn_guz, fn_kis), mantar öbekleri (mn0, mn1), balık sepeti (bs_bos, bs_dolu, bs_kis), simgeler (ik_fi, ik_mn).
Çalıştır: CZ=8 python doga.py <çıktı klasörü> <iş> [örnek]   → sonra tools/doga_paketle.py"""
import sys, math, random
IS_ = sys.argv[2]
from yeni import *   # parçalar yeni.py ve yapilar.py'den; aynı ölçek ve ışık

def _q(a): return Vector((math.cos(a), math.sin(a), 0))

def findik(ad):
    """çok gövdeli alçak fındık çalısı"""
    reset(410); kr = ad == 'kis'; wd = mat('wd', [(.07, .045, .028), (.20, .135, .08), (.34, .25, .165)], 8, (3, 3, .8), .7, snow=kr, rand=.10); base(.27, kr, 190, 3, 7)
    uc = []
    for i in range(15):
        a = math.tau * i * .382; q = _q(a); r = .05 + .235 * math.sqrt((i + .5) / 15); h = random.uniform(.58, .68) * (1.06 - 1.5 * max(0, r - .12))
        p0 = q * .045; p1 = q * r * .55 + UP * h * .55; p2 = q * r + UP * h
        log(wd, p0 - UP * .03, p1, .0115, .009, seg=8, bk=.3); log(wd, p1, p2, .009, .004, seg=8, bk=.3); uc += [p0.lerp(p1, .62), p1, p1.lerp(p2, .5), p2]
        for k in range(3 if kr else 1):
            b = a + random.uniform(-1, 1); e = p1.lerp(p2, .3 + .4 * k) + _q(b) * random.uniform(.07, .13) + UP * random.uniform(.03, .12); log(wd, p1.lerp(p2, .3 + .35 * k), e, .006, .002, seg=6, bk=.3)
    if kr: return render('fn_kis', 56, 58, 12)
    ye = {'yaz': [(.035, .075, .012), (.10, .18, .03), (.22, .31, .06)], 'dolu': [(.10, .10, .015), (.30, .25, .035), (.58, .42, .07)], 'guz': [(.14, .09, .015), (.38, .24, .035), (.66, .40, .07)]}[ad]
    vs, fs = [], []; M = UP * .30
    def yaprak_(p, r):
        nz = ((p - M).normalized() + Vector((random.uniform(-.8, .8), random.uniform(-.8, .8), random.uniform(-.1, .9)))).normalized(); x = nz.orthogonal().normalized(); t = random.random() * 6.28; x = x * math.cos(t) + nz.cross(x) * math.sin(t); y = nz.cross(x); k = len(vs)
        vs.extend([p - x * r, p - x * r * .25 + y * r * .72, p + x * r * .5 + y * r * .55, p + x * r, p + x * r * .5 - y * r * .55, p - x * r * .25 - y * r * .72]); fs.append(tuple(range(k, k + 6)))
    for e in uc:
        c = e.lerp(M, .10)
        for _ in range(46 if ad != 'guz' else 27):
            d = Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 1))).normalized() * random.random() ** .5; yaprak_(c + Vector((d.x * .115, d.y * .115, d.z * .095)), random.uniform(.017, .029))
    ym = mat('ye', ye, 9, bump=0, rand=.1); mesh(vs, fs, ym, smooth=False)
    if ad == 'dolu':   # yeşil çanağında ikili üçlü fındıklar
        nm = mat('nm', [(.15, .060, .016), (.32, .145, .042), (.50, .27, .095)], 5, bump=.1, rand=.08, rough=.45); cm = mat('cm', [(.16, .20, .04), (.34, .38, .09), (.52, .52, .18)], 9, bump=.3)
        on = Vector((math.sqrt(.5), -math.sqrt(.5), .35)).normalized()
        ad_ = sorted(uc, key=lambda e: -(e - M).dot(on))[:17]
        for e in ad_:
            c = e.lerp(M, .10) + on * .105 + Vector((random.uniform(-.05, .05), random.uniform(-.05, .05), random.uniform(-.05, .03)))
            for k in range(random.choice((2, 3, 3))):
                p = c + D * (k - 1) * .034 + UP * random.uniform(-.014, .014); ball(nm, p, .026, (1, 1, 1.15), 12); ball(cm, p + UP * .021 - on * .006, .023, (1.05, 1.05, .55), 10)
    render('fn_' + ad, 56, 58, 12)

def mantar(n):
    reset(420 + n); sm = mat('sm', [(.48, .40, .28), (.72, .64, .50), (.88, .82, .70)], 9, (2, 2, .6), bump=.25, rand=.05)
    cm = mat('cm', [(.15, .062, .022), (.36, .165, .058), (.55, .29, .11)] if n == 0 else [(.52, .22, .03), (.78, .42, .07), (.92, .62, .16)], 6, bump=.25, rand=.10, rough=.5)
    gm = mat('gm', [(.05, .075, .012), (.15, .19, .03), (.30, .29, .08)], 14, bump=0, rand=0); lm = mat('lm', [(.16, .07, .02), (.40, .20, .05), (.62, .36, .09)], 8, bump=.2, rand=.2)
    L = [(0, 0, .17, .085), (.13, -.06, .115, .062), (-.12, -.045, .13, .066), (.05, -.16, .075, .046), (-.05, -.15, .06, .038), (.02, .13, .10, .055)] if n == 0 else [(-.05, .03, .12, .060), (.07, .05, .14, .066), (.02, -.07, .10, .054), (-.13, -.05, .08, .045), (.14, -.06, .075, .044), (-.04, -.15, .055, .034), (.09, -.15, .05, .032), (-.14, .09, .09, .048)]
    for x, y, h, r in L:
        e = Vector((x + random.uniform(-.02, .02), y + random.uniform(-.02, .02), h)); log(sm, (x, y, -.02), e, r * .44, r * .30, bk=.2)
        pr = [(0, r * .62), (r * .45, r * .56), (r * .82, r * .32), (r, .02), (r * .97, -r * .10), (r * .78, -r * .05), (r * .30, r * .06), (0, r * .06)] if n == 0 else [(0, r * .18), (r * .40, r * .22), (r * .80, r * .36), (r * 1.02, r * .30), (r * .98, r * .16), (r * .60, -r * .12), (r * .28, -r * .45), (0, -r * .5)]
        lathe(cm, pr, e, 26, .05)
    pts = [(_a := random.random() * math.tau, _r := .27 * math.sqrt(random.random())) for _ in range(150)]; blades(gm, [(math.cos(a) * r, math.sin(a) * r, random.uniform(.5, 1)) for a, r in pts], (.05, .11), .007)
    for _ in range(11):   # düşmüş yapraklar
        a = random.random() * math.tau; r = random.uniform(.10, .29); o = ball(lm, (math.cos(a) * r, math.sin(a) * r, .012), .038, (1, .6, .10), 8); o.rotation_euler = (random.uniform(-.4, .4), random.uniform(-.4, .4), random.random() * 6)
    render('mn%d' % n, 40, 32, 11)

def sepet(ad):
    """söğüt dalından huni ağızlı balık sepeti: suda yan yatar, iki kazığa bağlı; kızakta buza gömülü"""
    reset(430); kr = ad == 'kis'; so = [mat('so%d' % i, c, 12, (1, 1, 1), .4, rand=.18, snow=kr) for i, c in enumerate(([(.14, .085, .04), (.33, .21, .10), (.52, .36, .19)], [(.20, .13, .06), (.42, .29, .15), (.60, .45, .26)]))]; wd = mat('wd', WOOD, 5, (3, 3, .7), .6, snow=kr, rand=.15); rp = mat('rp', ROPE, 30, rand=.1)
    O = UP * .10; W = lambda s, a, r: O + D * s + (U * math.cos(a) + UP * math.sin(a)) * r
    R = lambda s: .155 * (1 - max(0, s + .05) ** 2 * 2.3) if s > -.05 else .155 + .02 * max(0, (-s - .24)) * 6   # s: -.34 ağız … .36 dip
    N = 20
    for i in range(N):   # boyuna çubuklar
        a = math.tau * i / N; tube(so[i % 2], [W(-.34 + .70 * k / 12, a, max(.03, R(-.34 + .70 * k / 12))) for k in range(13)], .0072)
    for k in range(15):  # sarım
        s = -.33 + .66 * k / 14; tube(so[(k + 1) % 2], [W(s, math.tau * i / 40, max(.03, R(s)) + .006 * (1 if (i // 2 + k) % 2 else -1)) for i in range(41)], .0078)
    tube(rp, [W(-.34, math.tau * i / 30, R(-.34) + .004) for i in range(31)], .016)
    for i in range(12):   # içe dönen huni
        a = math.tau * i / 12; tube(so[i % 2], [W(-.33, a, .15), W(-.20, a, .07), W(-.13, a, .045)], .006)
    for s, t in ((-.27, 1), (.20, 1), (-.02, -1)):
        p = O + D * s + U * (-.20 * t); log(wd, p - UP * .25, p + UP * (.30 if t > 0 else .22) + D * .02, .021, .016, seg=10, bk=.3); rope(rp, p + UP * (.10), UP, .024, 4, .008)
        tube(rp, [p + UP * .10, O + D * s + U * (-.06 * t) + UP * .15], .008)
    if ad == 'dolu':
        gu = mat('gu', [(.10, .14, .15), (.26, .33, .35), (.52, .57, .56)], 7, (1, 1, 1), .15, rough=.25, rand=.1)
        for x, y, z, b in ((.02, .09, .18, .3), (.12, .06, .19, -.5), (-.10, .08, .185, .9)):
            o = ball(gu, O + D * x + U * y + UP * (z - .08), .062, (1.5, .42, .62), 14); o.rotation_euler = (.3, b * .4, math.radians(45) + b)
            q = O + D * (x - .10 * math.cos(b)) + U * y + UP * (z - .08); mesh([q, q - D * .05 + UP * .035, q - D * .05 - UP * .03], [(0, 1, 2)], gu, .006)
    render('bs_' + ad, 62, 46, 18)

def simge():
    Q = lambda x, y=0, z=0: D * x + U * y + UP * z
    reset(440); nm = mat('nm', [(.17, .065, .016), (.37, .165, .046), (.58, .31, .105)], 5, (1, 1, .5), .15, rand=.05, rough=.4); cm = mat('cm', [(.14, .18, .03), (.32, .38, .08), (.52, .54, .18)], 9, bump=.35); tm = mat('tm', [(.55, .38, .20), (.74, .56, .34)], 8, bump=.2)
    for x, y, z, r, eg in ((-.095, 0, -.045, .125, .5), (.10, .05, -.06, .12, -.45), (.005, -.06, .115, .115, .1)):   # gagalı fındık, dibi soluk
        pr = [(0, r * 1.22), (r * .10, r * 1.14), (r * .34, r * .98), (r * .70, r * .66), (r * .95, r * .22), (r, -r * .14), (r * .88, -r * .52), (r * .62, -r * .78), (r * .58, -r * .80)]
        pt = [(r * .60, -r * .79), (r * .48, -r * .90), (r * .24, -r * .95), (0, -r * .96)]; c = Q(x, y, z); R_ = Matrix.Rotation(eg, 4, U)
        for m_, q_ in ((nm, pr), (tm, pt)):
            n0 = set(bpy.data.objects); lathe(m_, q_, (0, 0, 0), 34, .03)
            for o in set(bpy.data.objects) - n0: o.matrix_world = Matrix.Translation(c) @ R_ @ o.matrix_world
    for k in range(9): a = math.radians(200 + 17 * k); o = ball(cm, Q(-.005 + .02 * (k % 2), -.10, .06) + D * math.cos(a) * .12 + UP * math.sin(a) * .06, .05, (.7, .35, 1.1), 10); o.rotation_euler = (0, .25 * (k - 4), 0)
    render('ik_fi', 26, 26, 13)
    reset(441); sm = mat('sm', [(.52, .44, .32), (.78, .70, .56), (.92, .87, .76)], 9, (2, 2, .6), bump=.2); cm = mat('cm', [(.15, .062, .022), (.38, .17, .058), (.58, .31, .12)], 6, bump=.2, rough=.45)
    for x, y, z, r, h in ((-.055, 0, -.22, .175, .25), (.135, .05, -.22, .105, .16)):
        log(sm, Q(x, y, z), Q(x, y, z + h), r * .44, r * .34, bk=.15); lathe(cm, [(0, r * .78), (r * .45, r * .70), (r * .82, r * .42), (r, .02), (r * .97, -r * .10), (r * .78, -r * .05), (r * .30, r * .06), (0, r * .06)], Q(x, y, z + h), 34, .04)
    render('ik_mn', 26, 26, 13)

def kavurma():
    """ocağın kenarında yassı taşta kavrulan fındıklar (fn_tas)"""
    reset(445); st = mat('st', STONE, 8, moss=0, kurum=[(0, 0, .05, .10)]); nm = mat('nm', [(.10, .040, .012), (.25, .11, .034), (.42, .22, .08)], 5, bump=.1, rand=.15, rough=.5); ko = mat('ko', [(.05, .012, .006), (.50, .10, .012), (.98, .36, .05)], 11, bump=.5, rand=.2)
    for k in range(5): a = math.tau * k / 5; rock(st, (.05, .042, .04), _q(a) * .15, a, .14, 3, bury=.2)
    for k in range(9): a = k * 2.4; rock(ko, (.026, .020, .016), _q(a) * (.03 + .010 * k) + UP * .004, a, .2, 3)
    rock(st, (.20, .165, .022), (0, 0, .075), .5, .07, 4, boxy=.3)
    for k in range(26): a = k * 2.4; ball(nm, _q(a) * .028 * math.sqrt(k) * 1.02 + UP * (.104 + (.014 if k % 5 == 0 else 0)), .0165, (1, 1, 1.1), 10)
    render('fn_tas', 26, 20, 8)

ISLER = {'f1': lambda: [findik('yaz'), findik('dolu')], 'f2': lambda: [findik('guz'), findik('kis'), simge()], 'm': lambda: [mantar(0), mantar(1), sepet('bos')], 's': lambda: [sepet('dolu'), sepet('kis'), kavurma()]}
if __name__ == '__main__': ISLER[IS_]()
