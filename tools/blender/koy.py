"""24 Aralık: korkuluk (iki çeşit), avlu çiti ve avlu eşyası.
Çalıştır: python koy.py <çıktı klasörü> <iş> [örnek]   (parçalar yapilar.py ve yeni.py'den; aynı ölçek ve ışık)"""
import sys
IS2 = sys.argv[2]
from yeni import *
Q = lambda x, y=0, z=0: D * x + U * y + UP * z          # x ekranda sağ, y bakana doğru, z yukarı

def kumas(m, pr, sq, n=40, yirtik=.05, sd=0.0):
    """içi dolu giysi: pr = [(yükseklik, yarı en, yarı derinlik)], alt etek yırtık"""
    vs, fs = [], []
    for i, (z, a, b) in enumerate(pr):
        for k in range(n):
            t = math.tau * k / n; w = 1 + sq * noise.noise(Vector((math.cos(t) * 2.4, math.sin(t) * 2.4, z * 5 + sd)))
            kv = 1 + .05 * math.sin(t * 7 + sd) * (1 - i / len(pr))
            zz = z + (yirtik * (noise.noise(Vector((k * .9, sd, 0))) - .35 * (k % 3 == 0)) if i == 0 else 0)
            vs.append(Q(math.cos(t) * a * w * kv, math.sin(t) * b * w * kv, zz))
    for i in range(len(pr) - 1):
        for k in range(n): q = i * n + k; r = i * n + (k + 1) % n; fs.append((q, r, r + n, q + n))
    return mesh(vs, fs, m, .010)

def saman(m, p, yon, le, r, n=60, ac=.55):
    """bir noktadan yona doğru fışkıran saman"""
    vs, fs = [], []; p = Vector(p); yon = Vector(yon).normalized()
    for _ in range(n):
        v = (yon + Vector((random.uniform(-ac, ac), random.uniform(-ac, ac), random.uniform(-ac, ac)))).normalized(); l = le * random.uniform(.55, 1.1)
        o = p + Vector((random.uniform(-r, r), random.uniform(-r, r), random.uniform(-r, r))); s = v.cross(UP + D * .3).normalized() * .0065; b = len(vs)
        vs += [o - s, o + s, o + v * l + s * .5 - UP * l * .12, o + v * l - s * .5 - UP * l * .12]; fs += [(b, b + 1, b + 2, b + 3)]
    return mesh(vs, fs, m, smooth=False)

def tuy(m, p, yon, le=.13, w=.018):
    p = Vector(p); yon = Vector(yon).normalized(); s = yon.cross(U).normalized() * w
    mesh([p, p + yon * le * .35 + s, p + yon * le * .8 + s * .8, p + yon * le, p + yon * le * .8 - s * .8, p + yon * le * .35 - s], [(0, 1, 2, 3, 4, 5)], m, .004, False)

def karga(m, gm, p, k=1.0):
    p = Vector(p); o = ball(m, p + UP * .062 * k, .050 * k, (1.45, .85, .92), 18); o.rotation_euler = (0, .45, math.radians(45))
    ball(m, p + Q(.062 * k, .008, .112 * k), .032 * k, seg=16)
    mesh([p + Q(.086 * k, .008, .120 * k), p + Q(.086 * k, .020, .106 * k), p + Q(.138 * k, .012, .100 * k), p + Q(.086 * k, -.004, .106 * k)], [(0, 1, 2), (0, 2, 3), (1, 3, 2)], gm)
    mesh([p + Q(-.05 * k, .02, .055 * k), p + Q(-.05 * k, -.02, .055 * k), p + Q(-.155 * k, -.016, .012 * k), p + Q(-.155 * k, .016, .012 * k)], [(0, 1, 2, 3)], m, .008)
    for x in (.0, .018): log(gm, p + Q(x, .01, .03 * k), p + Q(x, .01, -.005), .004, seg=6, bk=0)

def korkuluk(cs, snow=0):
    reset(701 + cs); wd = mat('wd', WOOD, 5, (3, 3, .7), .6, snow=snow, rand=.12); rp = mat('rp', ROPE, 30, rand=.1); sm = mat('sm', STRAW, 12, bump=0, rand=.05, snow=snow)
    dr = mat('dr', [(.12, .055, .028), (.27, .135, .065), (.40, .22, .11)] if cs == 0 else [(.20, .15, .10), (.38, .30, .21), (.52, .43, .31)], 7, bump=.6, rand=.05, snow=snow, tur='kumas')
    kr = mat('kr', [(.055, .032, .018), (.16, .10, .055), (.30, .21, .12)], 24, bump=1.0, rand=.05, snow=snow, tur='kurk'); bn = mat('bn', KEMIK, 9, bump=.3, rand=.06); si = mat('si', [(.012, .010, .010), (.03, .026, .03)], 9, bump=.2, rough=.5)
    st = mat('st', STONE, 8, snow=snow, moss=.25); kz = mat('kz', [(.13, .025, .012), (.24, .05, .022), (.33, .09, .04)], 10, bump=.3, rand=.05)
    for i in range(6): a = math.tau * i / 6 + .4; rock(st, (.055, .047, .038), (math.cos(a) * .085, math.sin(a) * .085, 0), a, .13, 3, bury=.25)
    if snow: rock(mat('kt', KAR, 6, bump=.2, rand=0), (.19, .19, .028), (0, 0, -.012), 0, .08, 4)
    log(wd, Q(0, 0, -.02), Q(.012, 0, 1.02), .030, .024, bk=.7)
    e = .055 if cs == 0 else -.045                                                    # kollar hafif eğri
    log(wd, Q(-.40, 0, .74 - e), Q(.40, 0, .74 + e), .021, .017, bk=1.6); rope(rp, Q(0, .012, .74), Q(.3, 0, 1), .036, 5, .008)
    # gövde: içi saman dolu deri gömlek, belinde ip
    kumas(dr, [(.30, .168, .115), (.38, .150, .105), (.47, .118, .088), (.54, .122, .092), (.64, .142, .100), (.73, .140, .092), (.785, .085, .070), (.80, .050, .050)], .16, sd=cs * 7.0)
    for z in (.462, .478): tube(rp, [Q(math.cos(math.tau * i / 30) * .124, math.sin(math.tau * i / 30) * .096, z + .004 * math.sin(i)) for i in range(31)], .008)
    tube(rp, [Q(.03, .098, .47), Q(.045, .125, .40), Q(.05, .118, .34)], .007); tube(rp, [Q(.022, .098, .47), Q(.012, .124, .41), Q(.014, .118, .37)], .007)
    for s in (-1, 1):                                                                # kollar ve ucundaki saman
        a, b = Q(s * .10, 0, .745 + s * e * .3), Q(s * .315, 0, .735 + s * e * .8); vs, fs, n, N = [], [], 18, 6
        for i in range(N + 1):
            t = i / N; c = a.lerp(b, t) - UP * .012 * math.sin(t * 3.14); r = .058 + .014 * t
            for k in range(n):
                q = math.tau * k / n; w = 1 + .16 * noise.noise(Vector((q, t * 4, s * 3 + cs))); sark = .035 * t * max(0, -math.sin(q))
                vs.append(c + U * math.cos(q) * r * w + UP * (math.sin(q) * r * w - sark))
        for i in range(N):
            for k in range(n): q = i * n + k; g = i * n + (k + 1) % n; fs.append((q, g, g + n, q + n))
        mesh(vs, fs, dr, .009); saman(sm, b - D * s * .02, D * s - UP * .25, .125, .030, 90, .45)
    saman(sm, Q(0, .0, .31), -UP, .13, .085, 170, .35); saman(sm, Q(0, .02, .80), UP * .2 + U * .3, .07, .035, 90, 1.0)
    for x, z in ((-.05, .66), (.055, .58)): kumas_yama(kz if cs == 0 else kr, x, z)
    H = Vector(Q(.012, .012, .905))
    if cs == 0:                                                                       # saman şapkalı çuval baş, kolunda karga
        cu = mat('cu', [(.36, .25, .12), (.56, .42, .23), (.70, .56, .34)], 22, bump=.6, rand=.03, tur='kumas')
        o = ball(cu, H, .098, (.95, .92, 1.12), 28); rope(rp, H - UP * .098, UP, .052, 3, .009)
        for s in (-1, 1): ball(si, H + Q(s * .036, .086, -.006), .0165, (1, .7, 1.15), 12)
        tube(si, [H + Q(x, .090 - abs(x) * .28, -.040 - .012 * math.cos(x * 40)) for x in (-.036, -.018, 0, .018, .036)], .0045)
        for x in (-.027, -.009, .009, .027): tube(si, [H + Q(x, .092, -.036), H + Q(x, .090, -.058)], .0032)
        sp = H + UP * .068 - U * .022
        def quad(u, t):
            a = u * math.tau; r = .018 + .150 * t; q = Vector((math.cos(a), math.sin(a), 0)); dn = (q * .185 - UP * .125).normalized(); return sp + q * r + UP * (.140 - .125 * t + .20 * r * -q.dot(U) * -1), dn, dn.cross(Vector((-q.y, q.x, 0))) * -1
        lathe(sm, [(.0, .135), (.05, .10), (.09, .07), (.08, .05), (0, .09)], sp, 30, .05); thatch(sm, quad, 7, 150, .07, .0065, .010); rope(rp, sp + UP * .080, UP, .080, 3, .008)
        tuy(mat('ty', [(.75, .72, .66), (.9, .88, .82)], 9, bump=0), sp + Q(.07, .05, .078), Q(.5, 0, 1), .15); tuy(kz, sp + Q(.055, .055, .080), Q(.15, 0, 1), .13)
        karga(si, mat('gg', [(.10, .08, .06), (.2, .16, .1)], 9), Q(-.325, 0, .705))
    else:                                                                             # geyik kafatası, omuzda post, kemik çıngırak
        rock(bn, (.060, .070, .062), H + Q(0, .0, -.02), math.radians(45), .06, 4); mesh_burun(bn, H)
        for s in (-1, 1):
            ball(si, H + Q(s * .036, .055, .022), .018, (1, .8, 1), 12)
            g = [H + Q(s * .035, 0, .075), H + Q(s * .095, -.01, .150), H + Q(s * .150, -.01, .245), H + Q(s * .135, .0, .335)]; tube(bn, g, .013, .6)
            tube(bn, [g[1], H + Q(s * .165, .02, .170)], .009, .6); tube(bn, [g[2], H + Q(s * .215, .01, .300)], .009, .6)
        kumas(kr, [(.610, .168, .124), (.660, .176, .122), (.715, .172, .114), (.765, .135, .096), (.805, .07, .065)], .10, yirtik=.045, sd=3.0)
        for s, L in ((-1, (.20, .27, .34)), (1, (.22, .30))):
            for x in L:
                z0 = .735 + s * e * x / .4; tube(rp, [Q(s * x, .02, z0 + .02), Q(s * x, .026, z0 - .13)], .004); tube(bn, [Q(s * x, .026, z0 - .12), Q(s * x + .008, .026, z0 - .20)], .010, .35)
        for i in range(7): a = math.pi * (i + .5) / 7; ball(bn if i % 2 else kz, Q(math.cos(a) * .092, .100 + math.sin(a) * .034, .755 - math.sin(a) * .072), .0135, seg=10)
    render('korkuluk%d%s' % (cs, '_snow' if snow else ''), 56, 66, 9)

def kumas_yama(m, x, z):
    y = .108; mesh([Q(x - .028, y, z - .024), Q(x + .026, y + .002, z - .028), Q(x + .030, y + .002, z + .026), Q(x - .025, y, z + .022)], [(0, 1, 2, 3)], m, .012, False)
def mesh_burun(m, H):
    lathe_ = [(.052, 0, .010), (.044, .05, -.035), (.030, .095, -.075), (.022, .115, -.098)]; vs, fs, n = [], [], 16
    for r, y, z in lathe_:
        for k in range(n): a = math.tau * k / n; vs.append(H + Q(math.cos(a) * r, y, z + math.sin(a) * r * .9))
    for i in range(3):
        for k in range(n): q = i * n + k; g = i * n + (k + 1) % n; fs.append((q, g, g + n, q + n))
    mesh(vs, fs + [tuple(range(3 * n, 4 * n))], m)

def cit(yon, i, snow=0):
    """örme dal çit: karenin bir kenarı boyunca; i 0 bütün, 1 yarım (ağız)"""
    reset(740 + i); wd = mat('wd', WOOD, 5, (3, 3, .7), .6, snow=snow, rand=.3); dl = mat('dl', [(.10, .062, .03), (.25, .165, .085), (.40, .29, .16)], 6, bump=.5, snow=snow, rand=.35)
    A = Vector((1, 0, 0)) if yon == 'x' else Vector((0, -1, 0)); B = Vector((0, 1, 0)) if yon == 'x' else Vector((1, 0, 0)); L = 1.0 if i == 0 else .46; n = 7 if i == 0 else 4; h = .27
    P = [-.5 + L * k / (n - 1) for k in range(n)]
    for k, t in enumerate(P): log(wd, A * t - UP * .03, A * (t + random.uniform(-.015, .015)) + B * random.uniform(-.01, .01) + UP * (h + random.uniform(.0, .055)), .019, .014, seg=10, bk=.6)
    for r in range(9):
        z = .035 + r * .026; f = 1 if r % 2 else -1
        tube(dl, [A * (-.52 + (L + .04) * q / 48) + B * .022 * f * math.cos((-.02 + (L + .04) * q / 48) / L * (n - 1) * math.pi) + UP * (z + .007 * noise.noise(Vector((q * .2, r * 3, i)))) for q in range(49)], random.uniform(.0115, .015))
    gc = [(.05, .075, .012), (.13, .17, .03), (.25, .25, .07)] if not snow else [(.45, .47, .47), (.62, .66, .70)]
    blades(mat('gr', gc, 14, bump=0, rand=0), [(*(A * random.uniform(-.5, -.5 + L) + B * random.uniform(-.06, .06)).xy, random.uniform(.4, .9)) for _ in range(90 if i == 0 else 45)])
    render('cit_%s%d%s' % (yon, i, '_snow' if snow else ''), 44, 44, 16)

def avlu(ad, snow=0):
    """kulübenin yanında duran küçük eşya öbekleri"""
    reset({'odun': 761, 'comlek': 762, 'bostan': 763, 'kurut': 764}[ad]); wd = mat('wd', WOOD, 5, (3, 3, .7), .6, snow=snow, rand=.2); rp = mat('rp', ROPE, 30, rand=.1)
    if ad == 'odun':
        ic = mat('ic', [(.42, .27, .13), (.62, .43, .24), (.76, .58, .36)], 7, bump=.3, rand=.12)
        for r, k in ((0, 5), (1, 4), (2, 3)):
            for q in range(k):
                c = Q((q - (k - 1) / 2) * .100, 0, .055 + r * .086); a, b = c - U * .15, c + U * (.15 + random.uniform(-.015, .015)); log(wd, a, b, .050, bk=.1, rings=6)
                o = ball(ic, b + U * .001, .040, (1, 1, .1), 14); o.rotation_euler = U.to_track_quat('Z', 'Y').to_euler()
        for s in (-1, 1): log(wd, Q(s * .275, 0, -.02), Q(s * .285, 0, .30), .018, .014, seg=10)
        kt = Q(.42, .05, 0); log(wd, kt, kt + UP * .11, .085, .080, bk=0); o = ball(ic, kt + UP * .111, .076, (1, 1, .06), 18)
        log(wd, kt + UP * .12, kt + Q(.10, -.02, .30), .012, seg=8); rock(mat('st', STONE, 8), (.055, .022, .030), kt + Q(.0, 0, .105), .8, .1, 3)
    elif ad == 'comlek':
        cl = mat('cl', [(.24, .10, .05), (.44, .21, .11), (.58, .32, .18)], 7, bump=.2, rand=.18, snow=snow); bd = mat('bd', [(.75, .66, .50), (.85, .77, .62)], 9); wk = mat('wk', STRAW, 16, bump=.8, rand=.15); mv = mat('mv', [(.30, .03, .03), (.55, .08, .06)] if not snow else [(.36, .26, .13), (.5, .38, .2)], 5, bump=0, rough=.4, rand=.2)
        pot(cl, Q(-.17, -.06), .105, bd); pot(cl, Q(.04, -.11), .085); pot(cl, Q(-.03, .10), .066, bd); basket(wk, mv, Q(.21, .03), .10, 40, .017)
        lathe(cl, [(0, 0), (.05, 0), (.085, .035), (.095, .06), (.085, .06), (.06, .03), (0, .02)], Q(.10, .16), 24, .05)
    elif ad == 'bostan':
        rock(mat('dr', DIRT, 12, bump=.7, snow=snow, rand=0), (.36, .25, .035), (0, 0, -.012), 0, .06, 4); st = mat('st', STONE, 8, snow=snow, moss=.3)
        for i in range(18): a = math.tau * i / 18; z = random.uniform(.03, .042); rock(st, (z * 1.2, z, z * .85), (math.cos(a) * .37, math.sin(a) * .26, 0), a, .13, 3, bury=.25)
        gc = [(.03, .08, .012), (.09, .20, .03), (.2, .34, .07)] if not snow else [(.28, .22, .13), (.5, .42, .3)]
        for y in (-.12, 0, .12):
            for i in range(6): blades(mat('g%d%d' % (i, int(y * 100)), gc, 9, bump=0, rand=.3), [(-.25 + i * .1 + random.uniform(-.03, .03), y + random.uniform(-.03, .03), random.uniform(.6, 1.1)) for _ in range(26 if not snow else 8)], (.06, .13), .010)
        if not snow: cicekler(9, .2, (.08, .13))
    else:
        lf = mat('lf', [(.10, .13, .03), (.22, .26, .08), (.36, .38, .15)], 8, bump=0, rand=.2, snow=snow); et = mat('et', [(.20, .05, .03), (.38, .12, .07), (.5, .2, .12)], 8, bump=.5, rand=.15, snow=snow)
        for s in (-1, 1):
            for y in (-.09, .09): log(wd, Q(s * .30, y, -.02), Q(s * .29, -y * .2, .52), .018, .013, seg=10)
        log(wd, Q(-.36, 0, .47), Q(.36, 0, .48), .016, bk=1.0)
        for i in range(6):
            x = -.24 + i * .096
            if i % 2: demet(lf, None, Q(x, .02, .45), .19, .045, 40)
            else: tube(rp, [Q(x, 0, .485), Q(x, .015, .43)], .005); mesh([Q(x - .030, .018, .43), Q(x + .028, .018, .43), Q(x + .036, .024, .30), Q(x + .008, .022, .225), Q(x - .034, .022, .28)], [(0, 1, 2, 3, 4)], et, .016, False)
    render('av_%s%s' % (ad, '_snow' if snow else ''), 56, 46, 14)

JOBS2 = {'korkuluk': lambda: [korkuluk(c, k) for c in (0, 1) for k in (0, 1)], 'cit': lambda: [cit(y, i, k) for y in 'xy' for i in (0, 1) for k in (0, 1)],
         'avlu': lambda: [avlu(a, k) for a in ('odun', 'comlek', 'bostan', 'kurut') for k in (0, 1)]}
if __name__ == '__main__': JOBS2[IS2]()
