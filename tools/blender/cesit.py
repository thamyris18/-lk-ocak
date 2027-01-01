"""2 Ocak 2027 eklemeleri: yeni ağaç türleri (huş, ıhlamur, köknar, sarıçam), kaya öbekleri, buz deliği, karlı kamış, yere dökülen ayrıntılar.
Çalıştır: CZ=8 python cesit.py <çıktı klasörü> <iş> [örnek]   (işler en altta) → sonra tools/cesit_paketle.py
Ağaçlar ve kayalar oyunda 0,78 ve 0,55 boyda çizilir (r_oak, r_rock gibi); ötekiler birebir."""
import sys, math, random
IS2 = sys.argv[2]
from yeni import *   # parçalar yeni.py ve yapilar.py'den; aynı ölçek ve ışık

def _q(a): return Vector((math.cos(a), math.sin(a), 0))
def _kure(): return Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 1))).normalized()
BUZ = [(.30, .52, .64), (.50, .72, .82), (.74, .88, .94), (.90, .96, .99)]
IGNE = [(.040, .068, .020), (.115, .170, .042), (.225, .280, .075)]

KT_ = [(.060, .054, .040), (.165, .150, .112), (.30, .275, .21), (.47, .44, .35)]
class Yaprak:
    """tek örgüde binlerce yaprak: öbeğin dışına bakar, hafif dağınık"""
    def __init__(s): s.v, s.f = [], []
    def ekle(s, p, r, nz):
        x = nz.orthogonal().normalized(); t = random.random() * 6.28; x = x * math.cos(t) + nz.cross(x) * math.sin(t); y = nz.cross(x); k = len(s.v); c = nz * r * .22
        s.v += [p - x * r - c, p - x * r * .2 + y * r * .62, p + x * r * .5 + y * r * .45, p + x * r - c, p + x * r * .5 - y * r * .45, p - x * r * .2 - y * r * .62]; s.f.append(tuple(range(k, k + 6)))
    def obek(s, c, r, n, boy, sark=0.0):
        for _ in range(n):
            d = _kure(); q = d * (.55 + .45 * random.random() ** .5); p = c + Vector((q.x * r[0], q.y * r[1], q.z * r[2])); p.z -= sark * (q.x ** 2 + q.y ** 2)
            s.ekle(p, random.uniform(*boy), (d * 1.1 + _kure() * .75 + UP * .25).normalized())
    def yap(s, m): return mesh(s.v, s.f, m, smooth=False)

def _dip(R, kr, seed, yap=None):
    """ağacın dibi: otlu toprak ya da kar öbeği, güzün dökülmüş yapraklar"""
    vs, fs, n = [(0, 0, .014)], [], 60
    for i in range(n): a = math.tau * i / n; r = R * (1 + .22 * noise.noise(Vector((math.cos(a) * 2.2, math.sin(a) * 2.2, seed)))); vs.append((math.cos(a) * r, math.sin(a) * r, 0))
    for i in range(n): fs.append((0, 1 + i, 1 + (i + 1) % n))
    mesh(vs, fs, mat('dp', [(.045, .050, .016), (.10, .105, .034), (.17, .155, .06)], 9, bump=.6, snow=kr, rand=0, tur='toprak'))
    blades(mat('gr', [(.055, .080, .013), (.14, .18, .032), (.26, .27, .07)] if not kr else [(.28, .23, .15), (.50, .44, .32)], 14, bump=0, rand=0), [(math.cos(a) * r, math.sin(a) * r, random.uniform(.5, 1)) for a, r in ((random.random() * math.tau, R * 1.03 * math.sqrt(random.random())) for _ in range(int((1300 if not kr else 90) * (R / .3) ** 2)))], (.04, .085), .0060)
    st = mat('pb', KT_, 8, bump=.6, snow=kr, moss=0 if kr else .35, rand=.15, tur='yok')
    for i in range(4): a = math.tau * (i + random.uniform(-.3, .3)) / 4; z = random.uniform(.022, .042); rock(st, (z * 1.3, z, z * .75), _q(a) * R * random.uniform(.6, .9), random.random() * 6, .14, 3, bury=.35)
    if yap:
        y = Yaprak()
        for _ in range(130): a = random.random() * math.tau; r = R * 1.12 * math.sqrt(random.random()); y.ekle(_q(a) * r + UP * random.uniform(.012, .03), random.uniform(.020, .030), (UP + _kure() * .35).normalized())
        y.yap(yap)

def _govde(wd, pts, r0, r1, seg=14):
    for i in range(len(pts) - 1): t = i / (len(pts) - 1); u = (i + 1) / (len(pts) - 1); log(wd, pts[i], pts[i + 1], r0 + (r1 - r0) * t, r0 + (r1 - r0) * u, seg=seg, rings=6, bk=.25)

def hus(hal):
    """huş: üç ince ak gövde, seyrek sarkan taç"""
    reset(510); kr = hal == 'kis'; ak = mat('ak', [(.10, .085, .07), (.55, .53, .47), (.80, .78, .71), (.88, .86, .80)], 5, (2.5, 2.5, 9), .45, rand=.05, snow=kr and {'lo': .85, 'hi': 1.0}, tur='kabuk'); ko = mat('ko', [(.03, .024, .02), (.09, .075, .06)], 12, bump=.4)
    in_ = mat('in', [(.07, .05, .04), (.20, .15, .12)], 9, bump=.3, snow=kr and {'lo': .72, 'hi': .9})
    gz = mat('yp', [(.30, .17, .012), (.66, .40, .035), (.90, .62, .09)], 7, bump=0, rand=.0) if hal == 'guz' else None
    _dip(.24, kr, 11, gz); uc = []
    for i, (a, eg, h) in enumerate(((.4, .10, 1.32), (2.6, .17, 1.12), (4.6, .15, 1.00))):
        q = _q(a); P = [q * .035 + q * eg * t * t + UP * h * t for t in (0, .25, .5, .75, 1)]; _govde(ak, P, .034 - .005 * i, .008)
        for k in range(22): t = random.uniform(.03, .7); c = P[0].lerp(P[4], t); c = q * .035 + q * eg * t * t + UP * h * t; b = random.uniform(-2.4, .9); r = (.034 - .005 * i) * (1 - .78 * t); o = ball(ko, c + _q(b) * r * .93, r * .55, (1, 1, .22), 8)
        for k in range(13):
            t = .34 + .64 * k / 12; c = q * .035 + q * eg * t * t + UP * h * t; b = k * 2.4 + i; l = .30 * (1.12 - t) + .06; e = c + _q(b) * l + UP * l * .55; f = e + _q(b) * l * .30 - UP * l * .18; log(in_, c, e, .0085 * (1.3 - t), .005 * (1.3 - t), seg=7, rings=5, bk=.3); log(in_, e, f, .005 * (1.3 - t), .0025, seg=6, rings=4, bk=.3); uc += [(e, l), (f, l), (c.lerp(e, .6), l)]
            if kr:
                for z in range(5): g = c.lerp(e, .35 + .15 * z); log(in_, g, g + _q(b + random.uniform(-1.2, 1.2)) * .09 + UP * random.uniform(-.05, .06), .0035, .0015, seg=5, rings=3, bk=.3)
        uc.append((P[4], .12))
    if not kr:
        y = Yaprak(); m = gz or mat('ye', [(.055, .10, .014), (.17, .255, .035), (.34, .42, .085)], 7, bump=0, rand=0)
        for e, l in uc: y.obek(e, (.095, .095, .085), 34 if hal != 'guz' else 27, (.016, .025), .03)
        y.yap(m)
    render('r_hus_' + hal, 58, 72, 11)

def ihlamur(hal):
    """ıhlamur: kalın tek gövde, yüksek yumurta biçimli dolgun taç"""
    reset(521); kr = hal == 'kis'; wd = mat('wd', [(.045, .034, .025), (.15, .115, .08), (.28, .225, .165)], 7, (3, 3, .8), .9, moss=0 if kr else .2, rand=.05, snow=kr and {'lo': .62, 'hi': .82})
    gz = mat('yp', [(.22, .075, .014), (.52, .215, .035), (.80, .42, .085)], 5, bump=0, rand=0) if hal == 'guz' else None
    _dip(.30, kr, 12, gz); _govde(wd, [Vector((0, 0, -.03)), Vector((.005, 0, .22)), Vector((-.01, .01, .46)), Vector((.005, 0, .74)), Vector((0, 0, 1.0))], .074, .022, 18)
    for i in range(6): a = i * 1.05 + .2; log(wd, _q(a) * .03 + UP * .12, _q(a) * .165 - UP * .01, .034, .012, seg=10, bk=.4)
    M = UP * .84; uc = []
    def dal(p, d, l, r, n):
        e = p + d * l; m = p.lerp(e, .5) + _kure() * l * .07; log(wd, p, m, r, r * .82, seg=max(5, 10 - 2 * n), rings=4, bk=.2); log(wd, m, e, r * .82, r * .6, seg=max(5, 10 - 2 * n), rings=4, bk=.2); uc.append((e, n))
        if n >= (4 if kr else 2): return
        for k in range(3): dal(p.lerp(e, (.55, .78, 1)[k]), (d * 1.0 + _kure() * .72 + UP * .20).normalized(), l * random.uniform(.54, .70), r * .56, n + 1)
    for k in range(13): t = k / 12; b = k * 2.4; eg = .20 + .95 * t; dal(UP * (.42 + .54 * t), (_q(b) * (1.15 - .75 * t) + UP * eg).normalized(), .27 - .07 * abs(t - .4), .024 * (1.15 - .5 * t), 1)
    dal(UP * .98, UP, .20 if kr else .08, .018, 1)
    if not kr:
        y = Yaprak(); m = gz or mat('ye', [(.020, .055, .012), (.070, .145, .026), (.18, .285, .058)], 5, bump=0, rand=0)
        for i in range(64):    # yumurta yüzeyinde eşit aralıklı öbekler: taç dolu, kenarı kabarık
            z = 1 - 2 * (i + .5) / 64; q = _q(i * 2.39996) * math.sqrt(1 - z * z) + UP * z; k_ = .96 + .52 * noise.noise(q * 1.7 + Vector((4.1, 0, 2))) + random.uniform(-.06, .06); c = M + Vector((q.x * .36 * k_, q.y * .36 * k_, q.z * .43 * k_)) * (1 - .10 * max(0, z))
            if q.z < -.62 and i % 2 or i % 9 == 4: continue
            y.obek(c, (.118, .118, .085), 92 if hal == 'yaz' else 70, (.020, .030), .02)
        y.yap(m)
    render('r_ihl_' + hal, 60, 76, 12)

def _kar_top(km, c, r, yas=.45):
    rock(km, (r, r, r * yas), c, random.random() * 6, .22, 3, bury=.5)

def koknar(kr):
    """köknar: ince uzun külah, kat kat aşağı eğilen dallar"""
    reset(530); wd = mat('wd', [(.04, .027, .018), (.13, .085, .055), (.23, .16, .11)], 8, (3, 3, .8), .8, rand=.06); ig = mat('ig', IGNE, 6, bump=0, rand=0); uc = mat('uc', [(.08, .135, .035), (.19, .265, .07), (.31, .38, .12)], 6, bump=0, rand=0); km = mat('kt', KAR, 7, bump=.3, rand=.03)
    _dip(.23, kr, 13); _govde(wd, [Vector((0, 0, -.03)), UP * .35, UP * .8, UP * 1.42], .045, .006); A, B, W_ = [], [], []
    KT = 15
    for k in range(KT):
        t = k / (KT - 1); z = .20 + 1.14 * t ** .93; R = (.345 * (1 - t) ** .86 + .030) * (1.0 + .10 * math.sin(k * 2.3)); n = max(5, int(13 * (1 - t) + 5)); w0 = random.random() * 6
        for i in range(n):
            a = w0 + math.tau * (i + random.uniform(-.25, .25)) / n; l = R * random.uniform(.82, 1.10); q = _q(a); yan = Vector((-q.y, q.x, 0)); P = lambda s: q * l * s + UP * (z + .05 * (1 - t) * math.sin(s * 2.4) - .30 * l * s * s)
            log(wd, P(0), P(.9), .0065, .002, seg=5, rings=4)
            for s_ in range(int(13 + 12 * (1 - t))):
                s = .16 + .84 * (s_ + random.random()) / (13 + 12 * (1 - t)); c = P(min(1, s)); ge = l * .40 * (1.12 - s) + .018
                for yo in (-1, 1):
                    for e in range(3):
                        u = random.uniform(.25, 1); d = (yan * yo * u * 1.0 + q * .55 + UP * random.uniform(-.30, .10)).normalized(); (W_ if kr and random.random() < .46 else B if s > .80 and random.random() < .7 else A).append((c + d * ge * u * .25, d, ge * u))
            if kr and random.random() < .42:
                o = rock(km, (l * .25, l * .085 + .006, .012 + l * .018), P(.66) + UP * .004, a, .26, 3, bury=.5); o.rotation_euler = (0, .30, a)
    for L, m in ((A, ig), (B, uc), (W_, km)):
        if not L: continue
        vs, fs = [], []
        for c, d, l in L:
            for _ in range(5):
                e = (d + _kure() * .42).normalized(); p = c + d * l * random.random() * .8; w = e.cross(UP if abs(e.z) < .9 else D).normalized() * .0052; le = random.uniform(.030, .052); b = len(vs); vs += [p - w, p + w, p + e * le]; fs.append((b, b + 1, b + 2))
        mesh(vs, fs, m, smooth=False)
    if kr: _kar_top(km, UP * 1.37, .022, 1.2)
    render('r_kok_' + ('kis' if kr else 'yaz'), 46, 80, 10)

def saricam(kr):
    """sarıçam: kızıl, uzun çıplak gövde; üstte ayrı ayrı yassı iğne bulutları"""
    reset(540); wd = mat('wd', [(.07, .032, .017), (.27, .125, .055), (.47, .25, .12)], 6, (3, 3, .9), .9, rand=.05); ig = mat('ig', [(.055, .085, .024), (.145, .210, .055), (.27, .345, .10)], 6, bump=0, rand=0); km = mat('kt', KAR, 7, bump=.3, rand=.03)
    _dip(.25, kr, 14); G = [Vector((0, 0, -.03)), D * .02 + UP * .34, D * -.015 + UP * .70, D * .03 + UP * 1.02, D * .01 + UP * 1.24]; _govde(wd, G, .052, .016, 16)
    O = [(1.26, .0, .03, .20), (1.10, .9, .24, .17), (1.06, 3.3, .25, .18), (.96, 5.0, .22, .17), (.90, 2.0, .27, .16), (.80, .1, .30, .155), (.76, 3.9, .28, .16), (1.15, 5.9, .17, .16), (.66, 5.3, .24, .14), (1.20, 2.4, .15, .15), (.70, 1.4, .25, .13)]
    vs, fs, v2, f2 = [], [], [], []
    for z, a, l, r in O:
        q = _q(a); e = q * l + UP * z; gz = max(.3, z - .17 - l * .3); c = D * .01 + UP * gz; log(wd, c, c.lerp(e, .55) + UP * .02, .018, .012, seg=8, bk=.6); log(wd, c.lerp(e, .55) + UP * .02, e - UP * .02, .012, .006, seg=7, bk=.6)
        for _ in range(int(230 * (r / .16) ** 2)):
            d = _kure(); d.z = abs(d.z) * .9 - .22; s = random.random() ** .42; p = e + Vector((d.x * r * s, d.y * r * s, d.z * r * .52 * s))
            for _k in range(9): u = (d * .6 + UP * .65 + _kure() * .85).normalized(); w = u.cross(D).normalized() * .0050; le = random.uniform(.036, .060); V, F = (v2, f2) if kr and d.z * s > .12 and random.random() < .80 else (vs, fs); b = len(V); V += [p - w, p + w, p + u * le]; F.append((b, b + 1, b + 2))
        if kr:
            for _ in range(6): b = random.random() * math.tau; s = math.sqrt(random.random()) * .75; _kar_top(km, e + _q(b) * r * s + UP * (r * .44 * (1 - s * s * .75) + .012), random.uniform(.030, .062), .24)
    mesh(vs, fs, ig, smooth=False)
    if kr: mesh(v2, f2, km, smooth=False)
    render('r_sca_' + ('kis' if kr else 'yaz'), 56, 76, 10)

def kaya(n, kr):
    """kaya öbekleri: 0 iç içe üç kaya, 1 yatık katmanlı plaka, 2 yarık dikme, 3 yosunlu alçak öbek"""
    reset(550 + n); k_ = {'olcek': 7, 'lo': .30, 'hi': .52, 'amt': .8}; st = mat('st', KT_, 3.2, bump=1.0, moss=0 if kr else (.62, .52, .50, .85)[n], snow=kr and k_, rand=.10, pit=.9, tur='yok'); _dip(.50, kr, 15 + n)
    if n == 0: L = [((.27, .24, .30), (-.10, .08), .4, .55, .30, (.06, -.10)), ((.21, .19, .19), (.19, -.06), 1.3, .5, .25, (-.1, .12)), ((.13, .12, .11), (-.12, -.25), 2.2, .45, .2, (.1, .1)), ((.08, .07, .06), (.16, -.30), .8, .4, .2, (0, 0)), ((.06, .05, .045), (.36, -.16), .2, .4, .2, (0, 0))]
    elif n == 1: L = [((.38, .27, .10), (0, 0), .75, .52, .22, (.06, .05)), ((.31, .21, .085), (-.06, .07), 1.15, .50, .25, (.03, .13)), ((.19, .15, .075), (-.10, .09), .30, .48, .30, (.12, .05)), ((.11, .09, .05), (.30, -.24), 1.6, .7, .1, (.1, .1)), ((.08, .07, .045), (-.27, -.25), .3, .6, .1, (0, .1))]
    elif n == 2: L = [((.19, .21, .38), (-.11, .05), .5, .52, .52, (.10, -.22)), ((.17, .18, .27), (.14, .00), 1.1, .50, .48, (-.06, .26)), ((.14, .12, .10), (-.05, -.26), 1.9, .5, .2, (.1, 0)), ((.09, .08, .07), (.25, -.24), .5, .5, .2, (0, .1)), ((.055, .05, .04), (-.28, -.18), .9, .4, .2, (0, 0))]
    else: L = [((.24, .21, .17), (-.14, .05), .2, .25, .22, (0, -.08)), ((.19, .17, .145), (.16, .09), 1.2, .25, .22, (.05, .1)), ((.17, .15, .12), (.09, -.17), 2.5, .2, .2, (.08, 0)), ((.10, .09, .07), (-.21, -.22), .8, .2, .2, (0, 0)), ((.06, .055, .045), (.31, -.16), .8, .2, .2, (0, 0))]
    z = 0
    for i, (s, p, ro, bo, ta, ti) in enumerate(L):
        rock(st, s, (p[0], p[1], z if n == 1 and i < 3 else -.03), ro, .17 if n != 1 else .16, 5, boxy=bo, taper=ta, tilt=ti, bury=.10 if n != 1 else 0)
        if n == 1: z += s[2] * 1.45
    if not kr:   # dibinde eğrelti
        ot = mat('ot', [(.035, .07, .012), (.11, .17, .028), (.22, .28, .06)], 12, bump=0, rand=0)
        for c in ((D * .40 + U * .10), (D * -.42 - U * .02), (D * -.10 + U * .42))[:3 if n != 1 else 2]: egrelti(ot, c, .17)
    render('r_kaya%d%s' % (n, '_snow' if kr else ''), 62, 62, 20)

def egrelti(m, c, R, n=8):
    """yere yayılan eğrelti: iki yanı dişli yaylanan yapraklar"""
    vs, fs = [], []
    for i in range(n):
        a = math.tau * (i + random.uniform(-.25, .25)) / n; q = _q(a); yan = Vector((-q.y, q.x, 0)); l = R * random.uniform(.8, 1.15); P = lambda s: c + q * l * s + UP * (l * (.95 * s - .80 * s * s) + .005)
        for k in range(12):
            s = .12 + .88 * k / 12; p = P(s); ge = l * .30 * math.sin(math.pi * min(1, .22 + s * .80)) + .004
            for y in (-1, 1): b = len(vs); u = P(s + .07); e = p + yan * y * ge + q * ge * .45 - UP * ge * .15; vs += [p, u, e + (u - p) * .35, e]; fs.append((b, b + 1, b + 2, b + 3))
    mesh(vs, fs, m, smooth=False)

# ---------------- buz deliği ----------------
def delik(v, hal):
    """acik: su görünür; kir: kırıklarla dolu; don: üstü yeniden buz tutmuş. Üçü aynı biçimde: oyunda üst üste erir"""
    reset(560 + v); bz = mat('bz', BUZ, 5, bump=.6, rand=.05, rough=.25, tur='yok'); pr = mat('pr', BUZ[1:], 4, bump=.5, rand=.10, rough=.3, tur='yok'); kz = mat('kt', [(.70, .78, .86), (.84, .90, .95), (.94, .97, 1)], 16, bump=.9, rand=.04)
    N = 64; sd = v * 9.7 + 3; ke = lambda a: .205 * (1 + .30 * noise.noise(Vector((math.cos(a) * 1.5, math.sin(a) * 1.5, sd))) + .16 * noise.noise(Vector((math.cos(a) * 5, math.sin(a) * 5, sd))))
    A = [math.tau * i / N for i in range(N)]; vs, fs = [], []          # buzun kalın kenarı
    for r, z in ((1.16, .004), (1.05, .018), (1.0, .010), (.965, -.03), (.985, -.13)): vs += [_q(a) * ke(a) * r + UP * z for a in A]
    for s in range(4):
        for i in range(N): j = (i + 1) % N; fs.append((s * N + i, s * N + j, (s + 1) * N + j, (s + 1) * N + i))
    mesh(vs, fs, bz)
    vs, fs = [], []                                                    # çevreye saçılan ezik buz ve kar: alçak, pütürlü halka (kıyısını paketleyici yumuşatır)
    for s in range(15):
        t = s / 14
        for a in A: r = ke(a) * 1.05 * (1 - t) + .47 * t; p = _q(a) * r; h = .030 * math.exp(-((t - .16) / .20) ** 2) + .020 * max(0, noise.noise(p * 13 + Vector((sd, 0, 0)))) * (1 - t); vs.append(p + UP * (.004 + h))
    for s in range(14):
        for i in range(N): j = (i + 1) % N; fs.append((s * N + i, (s + 1) * N + i, (s + 1) * N + j, s * N + j))
    mesh(vs, fs, kz)
    su = mat('su', [(.006, .030, .050), (.014, .060, .088), (.03, .10, .135)], 4, bump=.12, rough=.06, rand=0, tur='yok'); mesh([_q(a) * ke(a) * .99 - UP * .058 for a in A], [tuple(range(N))], su, smooth=False)
    st = random.getstate()
    if hal == 'don': mesh([_q(a) * ke(a) * 1.0 - UP * .004 for a in A], [tuple(range(N))], mat('dn', [(.38, .60, .70), (.56, .75, .83), (.76, .88, .93)], 7, bump=.5, rough=.2, rand=0, tur='yok'), smooth=False)
    if hal == 'kir':
        for i in range(16): a = i * 2.4; r = .175 * math.sqrt((i + .4) / 16); z = random.uniform(.030, .055); rock(pr, (z, z * .75, .016), _q(a) * r + UP * -.060, random.random() * 6, .10, 2, boxy=.86, tilt=(random.uniform(-.35, .35), random.uniform(-.35, .35)))
    random.setstate(st)
    for i in range(13):                                                # kenara yığılan parçalar
        a = math.tau * (i + random.uniform(-.35, .35)) / 13; z = random.choice((.018, .026, .034, .048, .056)); rock(pr, (z, z * random.uniform(.6, .85), z * .38), _q(a) * (ke(a) + random.uniform(.045, .115)) + UP * .012, random.random() * 6, .08, 2, boxy=.90, tilt=(random.uniform(-.4, .4), random.uniform(-.4, .4)))
    for i in range(34): a = random.random() * math.tau; z = random.uniform(.005, .010); rock(pr, (z * 1.3, z, z * .7), _q(a) * (ke(a) + random.uniform(.03, .17)) + UP * .008, random.random() * 6, .1, 1, boxy=.8)
    render('bz_%s%d' % (hal, v), 46, 30, 15)

# ---------------- karlı kamış ----------------
def kamis(n):
    """kışın kuru kamış: boz saplar, kar tutmuş uçlar, dipte kar öbeği"""
    reset(570 + n); sp = mat('sp', [(.12, .085, .045), (.29, .225, .135), (.47, .39, .26)], 9, bump=0, rand=.0, snow={'lo': .55, 'hi': .85}); ba = mat('ba', [(.05, .024, .012), (.13, .065, .032), (.22, .12, .06)], 20, bump=.6, rand=.1, tur='kurk'); km = mat('kt', KAR, 7, bump=.35, rand=.02)
    vs, fs = [], []; yk = (.58, .74, .50)[n]; eg = (.0, .05, .34)[n]; R = (.24, .31, .28)[n]
    def sap(x, y, h, a, e, w, kir=None):
        b = len(vs); d = D * math.cos(a) + U * math.sin(a) * .5; yan = (D * .9 + U * random.uniform(-.5, .5)).normalized(); T = 7
        for t in range(T + 1):
            s = t / T; p = D * x + U * y + d * e * h * s * s + UP * h * (s - .25 * e * s * s)
            if kir and s > kir: p = p + d * (s - kir) * h * .5 - UP * (s - kir) * h * 1.35
            ww = w * (1 - s) ** .55 + .0008; vs.extend([p - yan * ww, p + yan * ww])
        for t in range(T): fs.append((b + 2 * t, b + 2 * t + 1, b + 2 * t + 3, b + 2 * t + 2))
        return D * x + U * y + d * e * h + UP * h * (1 - .25 * e)
    for i in range((84, 130, 105)[n]):
        a = random.random() * math.tau; r = R * math.sqrt(random.random()); x, y = math.cos(a) * r * 1.15, math.sin(a) * r * .55; sap(x, y, yk * random.uniform(.45, .95), (0 if n == 2 or random.random() < .5 else math.pi) + random.uniform(-.7, .7), random.uniform(.10, .45) + eg, random.uniform(.0045, .0078), random.uniform(.5, .8) if random.random() < .30 else None)
    for i in range((3, 5, 3)[n]):
        x = R * (-.8 + 1.6 * (i + .5) / (3, 5, 3)[n]); h = yk * random.uniform(.88, 1.08); e = .08 + eg * .7; u = sap(x, random.uniform(-.06, .06), h, 0 if n == 2 or i % 2 else math.pi, e, .0042); o = UP * .078; c = u - UP * .030
        log(ba, c - o * .5, c + o * .5, .0125, .0110, seg=12, rings=5, wob=.03); ball(km, c + o * .54, .0125, (1.1, 1.1, .75), 10); log(sp, c - o * 2.6, c, .0045, .0035, seg=6, rings=3)
    mesh(vs, fs, sp, smooth=False)
    for i in range(9): a = math.tau * i / 9; rr = R * random.uniform(.45, .95); rock(km, (random.uniform(.09, .15), random.uniform(.05, .08), random.uniform(.016, .030)), D * math.cos(a) * rr * 1.1 + U * math.sin(a) * rr * .6 - UP * .01, .78, .18, 3, bury=.3)
    render('dc_kamis%d' % n, 44, 44, 9)

# ---------------- yere dökülenler ----------------
YR = [[(.34, .105, .014), (.62, .24, .03), (.82, .40, .07)], [(.40, .22, .018), (.70, .44, .05), (.90, .65, .13)], [(.20, .030, .016), (.42, .075, .035), (.60, .15, .07)], [(.11, .055, .022), (.24, .135, .055), (.38, .23, .10)]]
def yer_yaprak(n):
    reset(580 + n)
    for c in range(4):   # bir renk çok, ötekiler az
        y = Yaprak()
        for _ in range(17 if c == n else 4): a = random.random() * math.tau; r = math.sqrt(random.random()); y.ekle(D * math.cos(a) * r * .27 + U * math.sin(a) * r * .24 + UP * random.uniform(.008, .022), random.uniform(.018, .027), (UP + _kure() * .45).normalized())
        y.yap(mat('y%d' % c, YR[c], 9, bump=0, rand=0))
    render('yd_yaprak%d' % n, 34, 22, 11)

def yer_dal(n, kr=0):
    reset(590 + n); wd = mat('wd', [(.06, .042, .027), (.18, .13, .085), (.33, .25, .17)], 8, (3, 3, .8), .7, rand=.15, snow=kr and {'lo': .45, 'hi': .6}); a = .3 + n * 1.1; d = D * math.cos(a) + U * math.sin(a)
    log(wd, d * -.25 + UP * .015, d * .03 + UP * .028 + U * .02, .0150, .0115, seg=9, bk=.8); log(wd, d * .03 + UP * .028 + U * .02, d * .27 + UP * .02, .0115, .004, seg=8, bk=.8)
    for s, t, l in ((-.10, 1, .13), (.06, -1, .15), (.15, 1, .09), (-.02, -1, .07)): p = d * s + UP * .026; e = p + (d * .8 + d.cross(UP) * t).normalized() * l + UP * .012; log(wd, p, e, .007, .002, seg=6, bk=.8)
    if n == 0: log(wd, d.cross(UP) * .10 - d * .15 + UP * .012, d.cross(UP) * .07 + d * .12 + UP * .014, .009, .003, seg=7, bk=.8)
    if kr:
        km = mat('kt', KAR, 7, bump=.3, rand=.02); [rock(km, (.06, .045, .020), d * s + U * .03 - UP * .01, .5 + s * 9, .2, 3, bury=.3) for s in (-.22, .0, .20)]
    render('yd_%sdal%d' % ('k' if kr else '', n), 32, 24, 12)

def yer_egrelti(n):
    reset(600 + n); egrelti(mat('ot', [(.030, .062, .010), (.095, .155, .026), (.20, .27, .055)], 12, bump=0, rand=0), Vector((0, 0, 0)), (.20, .15)[n], (9, 7)[n])
    if n: egrelti(bpy.data.materials['ot'], D * .18 + U * .06, .10, 6)
    render('yd_eg%d' % n, 32, 24, 11)

def yer_cakil(n, kr=0):
    reset(610 + n); st = mat('st', KT_, 6, bump=.8, moss=0 if kr else .3, rand=.3, snow=kr and {'lo': .35, 'hi': .55}, pit=.5)
    for i in range(7 + n * 3): a = i * 2.4 + n; r = .055 * i ** .62; z = random.choice((.016, .024, .034, .046)); rock(st, (z * 1.25, z, z * .7), D * math.cos(a) * r + U * math.sin(a) * r, random.random() * 6, .14, 3, boxy=.25, bury=.3)
    blades(mat('gr', [(.05, .075, .012), (.13, .17, .03), (.25, .25, .07)] if not kr else [(.28, .23, .15), (.46, .40, .28)], 14, bump=0, rand=0), [(math.cos(a) * r, math.sin(a) * r, 1) for a, r in ((random.random() * 6.28, random.uniform(.05, .22)) for _ in range(34))], (.03, .07), .0055)
    render('yd_%scakil%d' % ('k' if kr else '', n), 32, 22, 10)

def kar_ot(n):
    """kardan uç veren kuru otlar, dibinde küçük kar öbeği"""
    reset(620 + n); ot = mat('ot', [(.15, .10, .045), (.36, .27, .14), (.58, .46, .27)], 10, bump=0, rand=0); km = mat('kt', KAR, 7, bump=.3, rand=.02)
    for i in range(3 + n): a = i * 2.1 + n; rock(km, (random.uniform(.10, .15), random.uniform(.05, .08), random.uniform(.012, .020)), D * math.cos(a) * .10 + U * math.sin(a) * .07 - UP * .01, .78, .16, 3, bury=.35)
    for c in range(2 + n % 2): blades(ot, [(x_ := c * .13 - .07 + random.uniform(-.04, .04), -x_ * .5 + random.uniform(-.03, .03), random.uniform(.6, 1)) for _ in range(20)], (.11, .21), .0060)
    render('yd_karot%d' % n, 32, 24, 9)

ISLER = {'hus': lambda: [hus(h) for h in ('yaz', 'guz', 'kis')], 'ihlamur': lambda: [ihlamur(h) for h in ('yaz', 'guz', 'kis')], 'koknar': lambda: [koknar(k) for k in (0, 1)], 'saricam': lambda: [saricam(k) for k in (0, 1)],
         'kaya': lambda: [kaya(n, k) for n in range(4) for k in (0, 1)], 'delik': lambda: [delik(v, h) for v in (0, 1) for h in ('acik', 'kir', 'don')], 'kamis': lambda: [kamis(n) for n in range(3)],
         'yer': lambda: [yer_yaprak(n) for n in range(4)] + [yer_dal(n, k) for n in range(2) for k in (0, 1)] + [yer_egrelti(n) for n in range(2)] + [yer_cakil(n, k) for n in range(2) for k in (0, 1)] + [kar_ot(n) for n in range(3)]}
if __name__ == '__main__': ISLER[IS2]()
