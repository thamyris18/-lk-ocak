"""23 Aralık eklemeleri: süsler, kardan adam, kızak, kayık, duvar kapısı, arı kovanı, meyve ağacı, set.
Çalıştır: python yeni.py <çıktı klasörü> <iş> [örnek]   (parçalar yapilar.py'den; aynı ölçek ve ışık)"""
import sys, math, random
IS = sys.argv[2]; sys.argv[2] = 'bos'
from yapilar import *
from mathutils import Vector
import bpy
UP = Vector((0, 0, 1)); D = Vector((1, 1, 0)).normalized(); U = Vector((1, -1, 0)).normalized()   # D ekranda sağ, U bakana doğru
KAR = [(.62, .68, .78), (.80, .86, .94), (.93, .96, 1.0)]; KEMIK = [(.48, .40, .28), (.72, .64, .49), (.86, .80, .67)]
AST = [(.30, .045, .02), (.50, .10, .045), (.62, .17, .08)]

def ball(m, p, r, sc=(1, 1, 1), seg=16):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=max(6, seg * 2 // 3), radius=r, location=p); o = bpy.context.object; o.scale = sc; o.data.materials.append(m)
    for f in o.data.polygons: f.use_smooth = True
    return o

def tube(m, pts, r, taper=0.0):
    c = bpy.data.curves.new('c', 'CURVE'); c.dimensions = '3D'; c.bevel_depth = r; c.bevel_resolution = 4; s = c.splines.new('POLY'); s.points.add(len(pts) - 1)
    for i, p in enumerate(pts): s.points[i].co = (*p, 1); s.points[i].radius = 1 - taper * i / (len(pts) - 1)
    o = bpy.data.objects.new('t', c); bpy.context.scene.collection.objects.link(o); c.materials.append(m); c.use_fill_caps = True

def mesh(vs, fs, m, kalin=0.0, smooth=True):
    me = bpy.data.meshes.new('m'); me.from_pydata(vs, [], fs); me.update(); o = link(me, m, 'm', smooth)
    if kalin: md = o.modifiers.new('s', 'SOLIDIFY'); md.thickness = kalin; md.offset = 0
    return o

def cicekler(n, R, z=(.09, .17)):
    cs = [(.92, .9, .8), (.95, .62, .06), (.42, .2, .75), (.85, .16, .18)]; ms = [mat('p%d' % i, [tuple(c * .8 for c in q), q], 3, bump=0, rand=.08) for i, q in enumerate(cs)]; ym = mat('ym', [(.7, .42, .02), (.9, .6, .05)], 3, bump=0)
    for q in range(n):
        a = random.random() * math.tau; d = R * math.sqrt(random.random()); x, y, h = math.cos(a) * d, math.sin(a) * d, random.uniform(*z); r = random.uniform(.020, .029); m = ms[int((a / math.tau * 4 + random.uniform(-.3, .3))) % 4]
        for k in range(6):
            b = math.tau * k / 6; o = ball(m, (x + math.cos(b) * r, y + math.sin(b) * r, h), 1, (r * .9, r * .62, r * .25), 8); o.rotation_euler = (0, -.35, b)
        ball(ym, (x, y, h + r * .2), r * .55, seg=8)

# ---------------- süsler ----------------
def mesale(snow=0):
    reset(301); wd = mat('wd', WOOD, 5, (3, 3, .7), .6, snow=snow, rand=.15); rp = mat('rp', ROPE, 30, rand=.1); st = mat('st', STONE, 8, snow=snow, moss=.2); ko = mat('ko', [(.012, .010, .009), (.05, .035, .025), (.35, .09, .02)], 9, bump=.9)
    base(.24, snow, 160, 0, 5)
    for i in range(6): a = math.tau * i / 6 + .3; rock(st, (.065, .055, .045), (math.cos(a) * .115, math.sin(a) * .115, 0), a, .12, 3, bury=.2)
    log(wd, (0, 0, -.02), (0, 0, .60), .034, .029)
    for i in range(3): a = math.tau * i / 3 + .5; q = Vector((math.cos(a), math.sin(a), 0)); log(wd, q * .02 + UP * .46, q * .085 + UP * .67, .013, bk=.1)
    rope(rp, (0, 0, .47), UP, .042, 6, .009); lathe(mat('cl', [(.10, .05, .03), (.22, .11, .06), (.33, .18, .10)], 8, snow=False), [(0, .60), (.055, .60), (.095, .65), (.110, .70), (.098, .70), (.08, .66), (0, .655)], (0, 0, 0), 28, .06)
    for i in range(7): a = i * 2.4; rock(ko, (.030, .024, .020), (math.cos(a) * .045, math.sin(a) * .045, .665), a, .2, 3)
    render('b_mesale' + ('_snow' if snow else ''), 32, 52, 11)

def ciceklik(snow=0):
    reset(302); st = mat('st', STONE, 8, snow=snow, moss=.3)
    rock(mat('dr', DIRT, 12, bump=.6, snow=snow, rand=0), (.33, .33, .05), (0, 0, -.02), 0, .06, 4)
    for i in range(15): a = math.tau * (i + random.uniform(-.2, .2)) / 15; z = random.uniform(.05, .075); rock(st, (z * 1.15, z, z * .85), (math.cos(a) * .35, math.sin(a) * .35, 0), random.random() * 6, .13, 3, bury=.25)
    gc = [(.035, .07, .008), (.12, .2, .02), (.24, .32, .06)] if not snow else [(.28, .22, .13), (.5, .42, .3)]
    pts = []
    for _ in range(420 if not snow else 150): a = random.random() * math.tau; d = .29 * math.sqrt(random.random()); pts.append((math.cos(a) * d, math.sin(a) * d, random.uniform(.5, 1)))
    blades(mat('gr', gc, 16, bump=0, rand=0), pts, (.08, .17), .008)
    if not snow: cicekler(46, .27, (.10, .18))
    render('b_ciceklik' + ('_snow' if snow else ''), 60, 40, 18)

def oturma(snow=0):
    """yarma kütükten sıra (ekranda yatay)"""
    reset(303); wd = mat('wd', WOOD, 5, (3, 3, .7), .6, snow=False, rand=.12); ic = mat('ic', [(.40, .26, .13), (.60, .42, .24), (.74, .56, .35)], 7, (1, 1, 1), .35, rand=.08, snow=snow)
    base(.30, snow, 220, 4, 8)
    for s in (-1, 1): log(wd, D * s * .24 - U * .07 + UP * .05, D * s * .24 + U * .07 + UP * .05, .058, bk=.1)
    n = 13; vs, fs = [], []; L = .40; r = .105                                       # yarım kütük: üstü düz, altı kabuk
    for i in range(9):
        t = -L + 2 * L * i / 8
        for k in range(n): a = math.pi + math.pi * k / (n - 1); vs.append(D * t + U * math.cos(a) * r + UP * (.19 + math.sin(a) * r * .8 + .004 * noise.noise(Vector((t * 9, k, 0)))))
    for i in range(8):
        for k in range(n - 1): q = i * n + k; fs.append((q, q + 1, q + n + 1, q + n))
    mesh(vs, fs, wd)
    for s, i in ((-1, 0), (1, 8)): mesh([vs[i * n + k] for k in range(n)], [tuple(range(n))[::s]], ic, smooth=False)
    o = rock(ic, (L * 1.0, r * 1.0, .012), (0, 0, .178), math.radians(45), .03, boxy=.9)
    render('b_kutuk' + ('_snow' if snow else ''), 56, 36, 14)

def flama(snow=0):
    reset(304); wd = mat('wd', WOOD, 5, (3, 3, .7), .6, snow=snow, rand=.12); rp = mat('rp', ROPE, 30, rand=.1); st = mat('st', STONE, 8, snow=snow, moss=.2); po = mat('po', [(.40, .26, .14), (.58, .41, .25), (.70, .53, .35)], 5, bump=.4, rand=.03); ky = mat('ky', AST, 12, bump=.3, rand=.03); bn = mat('bn', KEMIK, 9, bump=.3, rand=.06)
    base(.24, snow, 150, 0, 6)
    for i in range(6): a = math.tau * i / 6; rock(st, (.075, .06, .05), (math.cos(a) * .10, math.sin(a) * .10, 0), a, .13, 3, bury=.2)
    log(wd, (0, 0, -.02), (0, 0, 1.22), .034, .024); a, b = D * -.25 + UP * 1.10, D * .25 + UP * 1.12; log(wd, a, b, .019, .016); rope(rp, (0, 0, 1.11), UP, .036, 5, .009)
    n, m = 16, 20; W, H = .205, .50; P = lambda u, v: D * ((u - .5) * 2 * W * (1 - .10 * v)) + U * (.030 + .022 * math.sin(u * 9 + v * 3) * v) + UP * (1.085 - H * v - (.10 * (1 - abs(u - .5) * 2) if v > .97 else 0))
    vs = [P(i / n, j / m) for j in range(m + 1) for i in range(n + 1)]; fs = [(j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i) for j in range(m) for i in range(n)]; mesh(vs, fs, po, .010)
    X = lambda u, v: P(u, v) + U * .010
    for v in (.10, .88): tube(ky, [X(.02 + .96 * i / 20, v) for i in range(21)], .012)                                     # aşı boyası: güneş ve çizgiler
    tube(ky, [X(.5 + math.cos(math.tau * i / 28) * .24, .46 + math.sin(math.tau * i / 28) * .19) for i in range(29)], .012)
    for i in range(8): q = math.tau * i / 8; tube(ky, [X(.5 + math.cos(q) * .30, .46 + math.sin(q) * .24), X(.5 + math.cos(q) * .40, .46 + math.sin(q) * .32)], .010)
    ball(ky, X(.5, .46), .030, (1, 1, 1))
    for i in range(5): u = .06 + .88 * i / 4; rope(rp, P(u, 0) + UP * .015, D, .022, 2, .005); tube(rp, [P(u, 1), P(u, 1) - UP * .07], .005); ball(bn, P(u, 1) - UP * .085, .014)
    for s in (-1, 1): tube(bn, [UP * 1.20 + D * s * .01, UP * 1.27 + D * s * .06, UP * 1.36 + D * s * .055], .013, .7)
    render('b_flama' + ('_snow' if snow else ''), 44, 76, 11)

def kafa(snow=0):
    """boynuzlu bizon kafatası, tüyler ve boncuklar"""
    reset(305); wd = mat('wd', WOOD, 5, (3, 3, .7), .6, snow=snow, rand=.12); rp = mat('rp', ROPE, 30, rand=.1); st = mat('st', STONE, 8, snow=snow, moss=.2); bn = mat('bn', KEMIK, 7, bump=.4, rand=.03, snow=False); ko = mat('ko', [(.015, .012, .010), (.05, .04, .03)], 6); by = mat('by', [(.07, .05, .035), (.20, .15, .10), (.34, .27, .19)], 7, bump=.4); ty = mat('ty', [(.55, .50, .42), (.80, .76, .68)], 9, bump=.2); ky = mat('ky', AST, 12, bump=.3)
    base(.24, snow, 150, 0, 7)
    for i in range(6): a = math.tau * i / 6 + .4; rock(st, (.075, .06, .05), (math.cos(a) * .10, math.sin(a) * .10, 0), a, .13, 3, bury=.2)
    log(wd, (0, 0, -.02), (0, 0, .92), .038, .030); C = UP * .82 + U * .055
    P = [(0, .115, .100, .060), (.05, .105, .098, .066), (.10, .080, .082, .060), (.17, .058, .066, .050), (.24, .046, .058, .044), (.29, .030, .046, .036)]   # aşağı doğru daralan yüz
    vs, fs, sg = [], [], 20
    for q, (dz, _, w, t) in enumerate(P):
        for k in range(sg): a = math.tau * k / sg; vs.append(C + UP * (.09 - dz) + D * math.cos(a) * w + U * (math.sin(a) * t + dz * .10))
    for q in range(len(P) - 1):
        for k in range(sg): fs.append((q * sg + k, q * sg + (k + 1) % sg, (q + 1) * sg + (k + 1) % sg, (q + 1) * sg + k))
    fs += [tuple(range(sg)), tuple(reversed(range((len(P) - 1) * sg, len(P) * sg)))]; o = mesh(vs, fs, bn); sb = o.modifiers.new('ss', 'SUBSURF'); sb.levels = sb.render_levels = 2
    for s in (-1, 1):
        ball(ko, C + D * s * .062 + U * .058 + UP * .010, .025, (1, 1, 1.1)); ball(ko, C + D * s * .018 + U * .070 - UP * .165, .012, (.8, 1, 1.8))
        tube(by, [C + D * s * x + UP * z for x, z in ((.085, .070), (.15, .080), (.215, .11), (.255, .17), (.262, .24), (.245, .30))], .034, .85)
        for k in range(2): z = .60 - k * .015; b = D * s * (.055 + .03 * k) + U * .045 + UP * z; tube(rp, [b + UP * .06, b], .005); ball(ky, b, .014); o = ball(ty, b - UP * .065, .06, (.20, .10, 1)); o.rotation_euler = (0, 0, .7)
    tube(ky, [C + U * .066 + D * .028 * math.sin(i) + UP * (.065 - i * .014) for i in range(7)], .008); rope(rp, (0, 0, .66), UP, .044, 6, .009)
    render('b_kafatasi' + ('_snow' if snow else ''), 46, 62, 11)

# ---------------- kış ----------------
def kardan(k):
    reset(310); kr = mat('kr', KAR, 9, tur='kar', bump=.35, rand=.02, rough=.7); wd = mat('wd', WOOD, 5, (3, 3, .7), .6); ko = mat('ko', [(.015, .012, .010), (.06, .05, .04)], 6); hd = mat('hd', HIDE, 7, bump=.5); hv = mat('hv', [(.45, .13, .02), (.72, .28, .05)], 8)
    rock(kr, (.24, .22, .03), (0, 0, -.015), 0, .10, 4); rock(kr, (.165, .165, .150), (0, 0, -.02), 0, .035, 4)
    if k > 0: rock(kr, (.120, .120, .110), (0, 0, .22), 1, .035, 4)
    if k > 1:
        rock(kr, (.085, .085, .080), (0, 0, .41), 2, .03, 4); h = Vector((0, 0, .49))
        for s in (-1, 1):
            ball(ko, h + D * s * .030 + U * .072 + UP * .022, .0115); a = D * s * .105 + UP * .36; b = D * s * .235 + UP * .46; log(wd, a, b, .010, .006, seg=8); log(wd, a.lerp(b, .7), a.lerp(b, .7) + UP * .06 + D * s * .01, .006, .004, seg=6)
        tube(hv, [h + U * .075, h + U * .15 - UP * .012], .015, .9)
        for i in range(3): ball(ko, U * (.108 - abs(i - 1) * .006) + UP * (.27 + i * .045), .011)
        lathe(hd, [(.092, 0), (.094, .022), (.072, .050), (.045, .085), (0, .100)], (0, 0, .525), 26, .08); lathe(mat('kd', [(.30, .20, .11), (.52, .38, .24)], 24, bump=.9), [(.080, -.004), (.103, .004), (.100, .026), (.080, .028)], (0, 0, .522), 26, .15)
        tube(mat('at', AST, 12), [Vector((math.cos(q * .33) * .098, math.sin(q * .33) * .098, .405 + .008 * math.sin(q))) for q in range(20)], .018)
    render(f'kardan{k}', 34, 44, 9)

def kizak():
    """çocuk kızağı (ekranda sağa bakar, kaydırağı kemik)"""
    reset(311); wd = mat('wd', [(.16, .08, .03), (.36, .2, .09), (.52, .32, .16)], 6, (3, 3, .8), .4); bn = mat('bn', KEMIK, 9, bump=.3); rp = mat('rp', ROPE, 30); hd = mat('hd', [(.10, .05, .02), (.26, .15, .07), (.42, .27, .13)], 26, bump=.9)
    for s in (-1, 1):
        tube(bn, [D * x + U * s * .075 + UP * z for x, z in ((-.23, .012), (.15, .012), (.22, .03), (.262, .075), (.258, .115))], .013)
        for x in (-.15, .0, .13): log(wd, D * x + U * s * .075 + UP * .015, D * x + U * s * .070 + UP * .072, .010, seg=8)
    for y in (-.06, -.02, .02, .06): log(wd, D * -.215 + U * y + UP * .078, D * .175 + U * y + UP * .078, .017, seg=10, bk=.1)
    rock(hd, (.15, .075, .012), D * -.04 + UP * .088, math.radians(45), .08, 3, boxy=.5); tube(rp, [D * .255 + U * s * .075 + UP * .115 for s in (-1, 0, 1)], .007)
    render('kizak', 28, 18, 7)

# ---------------- kayık ----------------
def kayik(yon, on=0):
    """oyma kütük kayık; on: yalnız bakana yakın yanı (oturanın önüne çizilir)"""
    reset(320); wd = mat('wd', [(.10, .055, .025), (.24, .14, .065), (.38, .245, .125)], 5, (3, 3, .8), .55, rand=.05); ic = mat('ic', [(.24, .15, .075), (.42, .28, .15), (.55, .39, .22)], 6, (3, 3, .8), .5, rand=.05); rp = mat('rp', ROPE, 30)
    A, B = (Vector((1, 0, 0)), Vector((0, -1, 0))) if yon == 'x' else (Vector((0, -1, 0)), Vector((1, 0, 0)))
    n, k = 34, 14; L = .62
    def yuz(ofs, m, z0):
        vs, fs = [], []
        for i in range(n + 1):
            t = -1 + 2 * i / n; g = (1 - abs(t) ** 3.2); w = max(.004, .150 * g ** .75 - ofs); h = .125 + .075 * abs(t) ** 3; bz = z0 + .09 * abs(t) ** 4
            for q in range(k + 1): a = math.pi * q / k; vs.append(A * t * (L - ofs) + B * math.cos(a) * w + UP * (bz + (h - bz) * (1 - math.sin(a) ** .7)))
        for i in range(n):
            for q in range(k):
                if on and q >= k // 2 - 2: continue
                b = i * (k + 1) + q; fs.append((b, b + 1, b + k + 2, b + k + 1))
        mesh(vs, fs, m); return vs
    d = yuz(0, wd, -.055); yuz(.022, ic, -.025)
    for q in ((0,) if on else (0, k)): tube(ic, [d[i * (k + 1) + q] for i in range(n + 1)], .013)
    if not on:
        for t in (-.30, .28): log(ic, A * t - B * .13 + UP * .085, A * t + B * .13 + UP * .085, .020, bk=.1)
        for s in (-1, 1): rope(rp, A * s * (L - .06) + UP * .15, A, .036, 3, .008)
    render(f'kayik_{yon}' + ('f' if on else ''), 72, 48, 22)

# ---------------- duvar kapısı ----------------
def kapi(yon, ac, snow=0):
    reset(330); wd = mat('wd', WOOD, 5, (3, 3, .7), .6, snow=snow, rand=.2); rp = mat('rp', ROPE, 30, rand=.1); st = mat('st', STONE, 8, snow=snow, moss=.25); bn = mat('bn', KEMIK, 9, bump=.3)
    A, B = (Vector((1, 0, 0)), Vector((0, -1, 0))) if yon == 'x' else (Vector((0, -1, 0)), Vector((1, 0, 0)))
    for s in (-1, 1):
        log(wd, A * s * .43 - UP * .03, A * s * .43 + UP * 1.02, .066, .056)
        for z in (.30, .84): rope(rp, A * s * .43 + UP * z, UP, .068, 4, .010)
        for i in range(4): a = random.random() * 6; rock(st, (.06, .05, .045), A * s * .43 + Vector((math.cos(a), math.sin(a), 0)) * .09, a, .13, 3, bury=.25)
    log(wd, A * -.56 + UP * .94, A * .56 + UP * .94, .046, .042); log(wd, A * -.50 + B * .02 + UP * 1.02, A * .50 + B * .02 + UP * 1.02, .034)
    for s in (-1, 1): tube(bn, [A * s * .05 + UP * 1.05, A * s * .15 + UP * 1.11, A * s * .19 + UP * 1.20], .020, .8)
    for s in (-1, 1):                                                                      # iki kanat: kazık demeti
        M = A * s * .37; g = (A * -s) if not ac else (-B * .96 + A * s * .10).normalized()
        for i in range(5): p = M + g * (.035 + i * .072); h = .74 + .05 * math.sin(i * 2.1 + s); log(wd, p + UP * .03, p + UP * h, .034, .022, seg=12)
        y = g.cross(UP).normalized() * (.036 if g.cross(UP).normalized().dot(U) > 0 else -.036)
        for z in (.20, .58): log(wd, M + y + UP * z, M + g * .345 + y + UP * z, .017, seg=10); [rope(rp, M + g * (.035 + i * .072) + y * .5 + UP * z, UP, .038, 2, .006) for i in (0, 2, 4)]
    render(f'kapi_{yon}{ac}' + ('_snow' if snow else ''), 84, 84, 22)

# ---------------- arı kovanı ----------------
def ari(snow=0, part='b'):
    reset(340); wd = mat('wd', WOOD, 5, (3, 3, .7), .6, snow=snow, rand=.15); ic = mat('ic', [(.40, .26, .13), (.62, .44, .25)], 9); ko = mat('ko', [(.012, .009, .006), (.03, .02, .012)], 6); sz = mat('sz', STRAW, 22, (1, 1, 5), .8, snow=snow, rand=.12); rp = mat('rp', ROPE, 30); hd = mat('hd', HIDE, 7, bump=.5, snow=snow); cl = mat('cl', [(.25, .1, .04), (.46, .21, .1), (.6, .32, .16)], 7, snow=snow); bl = mat('bl', [(.60, .28, .02), (.85, .48, .05), (.95, .66, .14)], 6, bump=.1, rough=.25)
    base(.62, snow, 900, 8, 19)
    if part == 's':
        for i in range(4): log(wd, (-.3 + i * .05, -.2 + i * .08, .04), (.3 + i * .05, -.1 + i * .08, .04), .038)
        render('s_ari', 80, 64, 24); return
    if not snow:                                                                           # çevrede çiçek
        for q in range(26):
            a = random.random() * math.tau
            m = mat('c%d' % (q % 3), [(.9, .85, .7)] * 2 if q % 3 == 0 else ([(.42, .2, .72)] * 2 if q % 3 == 1 else [(.95, .64, .08)] * 2), 3, bump=0); ball(m, (math.cos(a) * .55, math.sin(a) * .52, random.uniform(.05, .10)), .019, (1, 1, .6), 8)
    O = Vector((-.02, .16, 0))                                                             # sehpa üstünde iki oyma kütük kovan
    for s in (-1, 1):
        for y in (-.13, .13): log(wd, O + Vector((s * .33, y, -.02)), O + Vector((s * .33, y * .7, .20)), .024)
        log(wd, O + Vector((s * .33, -.17, .19)), O + Vector((s * .33, .17, .19)), .026)
    for y in (-.085, .085):
        a, b = O + Vector((-.40, y, .285)), O + Vector((.40, y, .285)); log(wd, a, b, .092, .088, wob=.2, bk=.2); lathe_ = ball(ic, b + Vector((.001, 0, 0)), .076, (.10, 1, 1)); ball(ko, b + Vector((.010, 0, -.02)), .017, (.4, 1, .8), 10)
        for x in (-.26, .26): rope(rp, O + Vector((x, y, .285)), (1, 0, 0), .097, 3, .009)
        o = ball(ko, O + Vector((.05, y - .088, .285)), .016, (1, .4, .8), 10)
    n = 14; vs = [O + Vector((-.36 + .72 * i / n, -.175 + .35 * j / 8, .39 + .045 * math.cos((j / 8 - .5) * 2.6) + .008 * math.sin(i * 1.7 + j))) for j in range(9) for i in range(n + 1)]; mesh(vs, [(j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i) for j in range(8) for i in range(n)], hd, .012)
    S = Vector((-.20, -.30, 0)); log(wd, S + UP * .0, S + UP * .10, .15, .15, wob=.1)        # saz sepet kovan
    pr = [(.150, 0), (.162, .04), (.160, .10), (.142, .17), (.105, .23), (.055, .27), (0, .28)]; lathe(sz, pr, S + UP * .10, 30, .02)
    for i in range(9): z = i / 9; r = .162 * math.sqrt(max(.02, 1 - (z * .98) ** 2.4)); bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=.016, major_segments=30, minor_segments=8, location=S + UP * (.115 + z * .26)); o = bpy.context.object; o.data.materials.append(sz); [setattr(f, 'use_smooth', True) for f in o.data.polygons]
    ball(ko, S + Vector((.09, -.125, .13)), .026, (1, 1, .8), 10); pot(cl, (.27, -.26, 0), .085); lathe(bl, [(.044, .150), (.040, .172), (.0, .176)], (.27, -.26, 0), 18)
    render('b_ari' + ('_snow' if snow else ''), 80, 64, 24)

# ---------------- meyve ağacı ----------------
def agac(ad):
    """bh_fidan, bh_genc, bh_cicek (bahar), bh_yaz, bh_elma (güz), bh_kis"""
    reset(350); kr = ad == 'kis'; wd = mat('wd', [(.055, .035, .02), (.17, .11, .06), (.30, .21, .13)], 8, (3, 3, .8), .8, snow=kr, rand=.08)
    b = {'fidan': .34, 'genc': .66}.get(ad, 1.0); base(.36 if b == 1 else .22, kr, 260 if b == 1 else 120, 5 if b == 1 else 4, 9)
    if b < 1:
        for s in (-1, 1): log(wd, D * s * .08 * (1 + b), D * s * .08 * (1 + b) + UP * (.18 + .3 * b), .012, seg=8)
        rope(mat('rp', ROPE, 30), UP * (.12 + .25 * b), UP, .02 + .03 * b, 2, .006)
    uc = []; T = UP * .42 * b + D * .02; log(wd, (0, 0, -.03), T, .072 * b, .052 * b, wob=.25, bk=.5)
    if b == 1:
        for i in range(5): a = math.tau * i / 5 + .3; q = Vector((math.cos(a), math.sin(a), 0)); log(wd, q * .12 - UP * .03, q * .02 + UP * .10, .022, .03, seg=8)
    for i in range(6 if b > .5 else 3):
        a = math.tau * i / (6 if b > .5 else 3) + .4; q = Vector((math.cos(a), math.sin(a), 0)); e = T + q * random.uniform(.24, .32) * b + UP * random.uniform(.16, .34) * b; log(wd, T - UP * .03 * b, e, .030 * b, .014 * b, seg=10, bk=1.4); uc.append(e)
        for k in range(3 if b == 1 else 1): a2 = a + random.uniform(-.9, .9); q2 = Vector((math.cos(a2), math.sin(a2), 0)); e2 = e + q2 * random.uniform(.08, .15) * b + UP * random.uniform(.04, .16) * b; log(wd, T.lerp(e, .75), e2, .013 * b, .005 * b, seg=7, bk=1.4); uc.append(e2)
    uc.append(T + UP * .42 * b)
    if b == 1: log(wd, T, T + UP * .38, .028, .010, seg=10)
    if not kr:
        ye = {'cicek': [(.10, .17, .03), (.22, .32, .06), (.36, .44, .11)], 'elma': [(.09, .12, .02), (.22, .25, .04), (.42, .36, .07)]}.get(ad, [(.035, .075, .012), (.10, .18, .03), (.22, .31, .06)])
        vs, fs = [], []; M = T + UP * .20 * b
        def yaprak_(p, r):
            nz = ((p - M).normalized() + Vector((random.uniform(-.8, .8), random.uniform(-.8, .8), random.uniform(-.2, .9)))).normalized(); x = nz.orthogonal().normalized(); x = (x * math.cos(q_ := random.random() * 6.28) + nz.cross(x) * math.sin(q_)); y = nz.cross(x); k = len(vs)
            vs.extend([p - x * r, p - x * r * .2 + y * r * .52, p + x * r, p - x * r * .2 - y * r * .52]); fs.append((k, k + 1, k + 2, k + 3))
        for e in uc:
            c = e.lerp(M, .12)
            for _ in range(int(170 * (1 if b == 1 else .8))):
                v = Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, .8))).normalized() * random.uniform(.55, 1.0); yaprak_(c + v * .150 * (b ** .7), random.uniform(.020, .032) * (1 if b == 1 else .85))
        mesh(vs, fs, mat('yp', ye, 7, bump=0, rand=0), smooth=False)
        def dis(n, fn):
            for _ in range(n):
                e = random.choice(uc).lerp(M, .10); v = Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, .9))).normalized()
                if v.dot(U + UP * .5) < -.1: v = -v
                fn(e + v * .150)
        if ad == 'cicek':
            pk = [mat('pk%d' % i, [c, tuple(min(1, x * 1.1) for x in c)], 3, bump=0, rand=.05) for i, c in enumerate(((.95, .82, .86), (.97, .92, .92), (.88, .58, .68)))]
            dis(330, lambda p: [ball(random.choice(pk), p + Vector((random.uniform(-.014, .014),) * 3) , random.uniform(.015, .023), (1, 1, .7), 6)])
        if ad == 'elma':
            el = [mat('el%d' % i, c, 5, bump=.05, rand=.05, rough=.35) for i, c in enumerate(([(.45, .03, .02), (.72, .07, .04)], [(.62, .10, .04), (.85, .30, .08)]))]; dis(52, lambda p: ball(random.choice(el), p, random.uniform(.025, .031), seg=12))
            for _ in range(5): a = random.random() * 6.28; ball(el[0], (math.cos(a) * .28, math.sin(a) * .28, .022), .026, seg=12)
    render('bh_' + ad, 64, 70, 14)

# ---------------- set (sel duvarı) ----------------
def seti(snow=0):
    reset(360); to = mat('to', DIRT, 8, bump=.7, snow=snow, rand=0); st = mat('st', STONE, 8, snow=snow, moss=.35); wd = mat('wd', WOOD, 5, (3, 3, .7), .6, snow=snow, rand=.2)
    rock(to, (.53, .53, .11), (0, 0, -.10), .4, .07, 5)
    for i in range(26): a = math.tau * i / 13 + random.uniform(-.1, .1); r = .52 if i < 13 else .38; z = random.uniform(.07, .10); rock(st, (z * 1.2, z, z * .85), (math.cos(a) * r, math.sin(a) * r, -.02 if i < 13 else .05), a, .14, 3, bury=.2)
    for i in range(7): a = math.tau * i / 7; log(wd, (math.cos(a) * .27, math.sin(a) * .27, .05), (math.cos(a) * .25, math.sin(a) * .25, .30 + .03 * math.sin(i * 2)), .026, .018, seg=10)
    for z in (.17, .22, .27): tube(wd, [Vector((math.cos(math.tau * i / 42) * (.262 + .028 * (1 if (i // 3 + int(z * 100)) % 2 else -1)), math.sin(math.tau * i / 42) * (.262 + .028 * (1 if (i // 3 + int(z * 100)) % 2 else -1)), z)) for i in range(43)], .014)
    rock(to, (.245, .245, .065), (0, 0, .12), 0, .10, 4); gc = [(.05, .075, .012), (.13, .17, .03), (.25, .25, .07)] if not snow else [(.3, .3, .25), (.55, .57, .55)]
    blades(mat('gr', gc, 14, bump=0, rand=0), [(math.cos(a) * r, math.sin(a) * r, random.uniform(.5, 1)) for a, r in ((random.random() * 6.28, random.uniform(.5, .64)) for _ in range(260))])
    render('b_set' + ('_snow' if snow else ''), 84, 58, 25)

# ---------------- simgeler ----------------
def simgeler():
    Q = lambda x, y=0, z=0: D * x + U * y + UP * z
    reset(61); cl = mat('cl', [(.25, .1, .04), (.46, .21, .1), (.6, .32, .16)], 7); bl = mat('bl', [(.72, .34, .02), (.92, .55, .06), (1, .75, .2)], 5, bump=.08, rough=.2); rp = mat('rp', ROPE, 30); wd = mat('wd', WOOD, 5, (3, 3, .7))
    lathe(cl, [(0, -.20), (.11, -.20), (.16, -.12), (.175, -.02), (.15, .08), (.12, .115), (.135, .15), (.115, .15), (.10, .10), (0, .09)], (0, 0, 0), 34, .04); lathe(bl, [(.128, .150), (.115, .170), (.06, .178), (0, .18)], (0, 0, 0), 30)
    for x, z in ((-.07, -.03), (.02, -.09), (.085, .02)): tube(bl, [Q(x, .125, .15), Q(x * 1.12, .168, .07), Q(x * 1.15, .176, z)], .022); ball(bl, Q(x * 1.15, .172, z), .028)
    log(wd, Q(.02, 0, .12), Q(.17, 0, .27), .013); render('ik_bal', 26, 26, 13)
    reset(62); el = mat('el', [(.42, .02, .015), (.70, .06, .035), (.86, .26, .07)], 3, bump=.05, rand=0, rough=.3); wd = mat('wd', WOOD, 5); yp = mat('yp', [(.06, .13, .02), (.18, .30, .05)], 7, bump=.2)
    for (x, y, z, r) in ((-.06, .02, -.03, .165), (.13, -.06, -.07, .115)):
        lathe(el, [(0, r * .74), (r * .16, r * .80), (r * .45, r * .92), (r * .82, r * .66), (r, r * .15), (r * .92, -r * .38), (r * .62, -r * .82), (r * .25, -r * .94), (0, -r * .86)], Q(x, y, z), 32, .03); log(wd, Q(x, y, z + r * .75), Q(x + .02, y, z + r * 1.35), .010, seg=8)
        o = ball(yp, Q(x + .07, y, z + r * 1.22), .06, (1, .55, .18)); o.rotation_euler = (.5, -.3, .8)
    render('ik_elma', 26, 26, 13)
    reset(63); hd = mat('hd', HIDE, 6, bump=.5); wd = mat('wd', WOOD, 5, (3, 3, .7)); rp = mat('rp', ROPE, 30); fr = mat('fr', [(.1, .05, .02), (.26, .15, .07), (.42, .27, .13)], 26, bump=.9)
    log(wd, Q(-.20, 0, -.22), Q(.16, 0, .25), .018, .014); rock(hd, (.135, .11, .125), Q(.06, .06, -.20), .8, .08, 4); log(fr, Q(-.08, .08, .07), Q(.19, .08, .07), .055, wob=.1, bk=.2); [rope(rp, Q(x, .08, .07), D, .058, 3, .008) for x in (-.02, .13)]; tube(rp, [Q(.02, .18, .05), Q(.04, .19, -.06), Q(.06, .17, -.18)], .010)
    render('ik_sefer', 26, 26, 13)

JOBS = {'sus1': lambda: [f(k) for f in (mesale, ciceklik, oturma) for k in (0, 1)], 'sus2': lambda: [f(k) for f in (flama, kafa) for k in (0, 1)] + [kardan(0), kardan(1), kardan(2), kizak()],
        'kayik': lambda: [kayik(y, o) for y in 'xy' for o in (0, 1)] + [simgeler()], 'kapi': lambda: [kapi(y, a, s) for y in 'xy' for a in (0, 1) for s in (0, 1)],
        'ari': lambda: [ari(), ari(1), ari(0, 's'), seti(), seti(1)], 'set': lambda: [seti(), seti(1)], 'agac': lambda: [agac(a) for a in ('fidan', 'genc', 'cicek', 'yaz', 'elma', 'kis')]}
if __name__ == '__main__': JOBS[IS]()
