"""24 Aralık, genel tarama: ateşin başında post altında uyuyan köylü (evi olmayan), yanmış çam.
Çalıştır: python ara.py <çıktı klasörü> <iş> [örnek]   (parçalar yapilar.py, yeni.py ve koy.py ile aynı ölçek ve ışıkta)"""
import sys
IS3 = sys.argv[2]
from yeni import *
Q = lambda x, y=0, z=0: D * x + U * y + UP * z          # x ekranda sağ, y bakana doğru, z yukarı

def uyku(i):
    """0 koyu saçlı, boz post; 1 kumral, kızıl boyalı deri; 2 ak saçlı, gri post"""
    reset(811 + i)
    KU = [[(.050, .030, .017), (.150, .095, .052), (.300, .205, .115)], [(.120, .042, .022), (.270, .105, .052), (.420, .200, .110)], [(.120, .110, .100), (.260, .240, .215), (.420, .395, .355)]][i]
    SA = [[(.012, .009, .008), (.040, .028, .020)], [(.060, .026, .010), (.170, .080, .032)], [(.330, .315, .300), (.560, .540, .510)]][i]
    ku = mat('ku', KU, 26, (1, 1, 1), 1.1, rand=.04, tur='deri' if i == 1 else 'kurk'); alt = mat('alt', [(.090, .058, .034), (.200, .135, .080), (.320, .230, .145)], 11, bump=.6, rand=.05, tur='deri')
    ten = mat('ten', [(.36, .185, .105), (.47, .25, .145), (.54, .30, .18)], 9, bump=.12, rand=.03, rough=.65); sac = mat('sac', SA, 34, (1, 1, .3), .9, rand=.04); rp = mat('rp', ROPE, 30, rand=.1)
    # yere serili post: yayvan, kenarı girintili
    vs, fs, n = [Q(0, 0, .016)], [], 60
    for k in range(n):
        t = math.tau * k / n; w = 1 + .10 * noise.noise(Vector((math.cos(t) * 2.2, math.sin(t) * 2.2, i * 5.0))) + .05 * math.sin(t * 9 + i)
        vs.append(Q(math.cos(t) * .435 * w, math.sin(t) * .185 * w, .006))
    fs = [(0, k + 1, (k + 1) % n + 1) for k in range(n)]; mesh(vs, fs, alt, .012, False)
    # örtü: omuz, kalça, diz ve ayak kabarır (kesitler x boyunca), etek yere iner
    KS = [(-.235, .085, .080), (-.195, .142, .138), (-.110, .168, .172), (-.030, .160, .150), (.050, .162, .158), (.130, .150, .132), (.210, .132, .120), (.285, .112, .108), (.345, .098, .118), (.385, .070, .070)]
    if i == 1: KS = [(x, w * (1.05 if x > .0 else 1), h * (1.12 if .1 < x < .25 else .97)) for x, w, h in KS]     # yan yatmış, dizleri kıvrık
    vs, fs, m = [], [], 26
    for a, (x, w, h) in enumerate(KS):
        for k in range(m + 1):
            t = math.pi * k / m; f = noise.noise(Vector((x * 9, t * 2.4, i * 3.0))) * .016 + .008 * math.sin(t * 6 + x * 30 + i)
            y = -math.cos(t) * w * (1 + .06 * noise.noise(Vector((x * 7, t, 4 + i)))); z = max(.004, max(0.0, math.sin(t)) ** .62 * h + f * math.sin(t))
            vs.append(Q(x + .012 * noise.noise(Vector((t * 3, x * 5, i))), y, z))
    M = m + 1
    for a in range(len(KS) - 1):
        for k in range(m): q = a * M + k; fs.append((q, q + 1, q + M + 1, q + M))
    b0 = len(vs); vs.append(Q(KS[0][0] - .02, 0, .03)); vs.append(Q(KS[-1][0] + .02, 0, .02))
    for k in range(m): fs.append((b0, k + 1, k)); e = (len(KS) - 1) * M; fs.append((b0 + 1, e + k, e + k + 1))
    o = mesh(vs, fs, ku, .010)
    # tüy: örtünün üstünde kısa kıllar (ışıkta kürk gibi görünsün)
    if i != 1:
        tv, tf = [], []
        for _ in range(2600):
            a = random.uniform(0, len(KS) - 1.001); q = int(a); f = a - q; t = random.uniform(.12, math.pi - .05); (x0, w0, h0), (x1, w1, h1) = KS[q], KS[q + 1]
            x = x0 + (x1 - x0) * f; w = w0 + (w1 - w0) * f; h = h0 + (h1 - h0) * f; p = Q(x, -math.cos(t) * w, max(0.0, math.sin(t)) ** .62 * h + .002)
            yo = (Q(.020, -math.cos(t) * .010, .010 * math.sin(t)) + Q(random.uniform(-.008, .008), random.uniform(-.006, .006), random.uniform(0, .008))); s = yo.cross(UP + U * .3).normalized() * .0032; b = len(tv)
            tv += [p - s, p + s, p + yo]; tf.append((b, b + 1, b + 2))
        mesh(tv, tf, mat('ty', [tuple(min(1, c * 1.15 + .01) for c in z) for z in KU], 40, bump=0, rand=0), smooth=False)
    else:                                                                             # aşı boyalı çizgiler
        bo = mat('bo', [(.30, .20, .11), (.46, .33, .20)], 12, bump=.3, rand=.04)
        def yuz(x, t):                                                                 # örtünün o noktadaki yüzeyi (boya deriye yapışık dursun)
            q = max(0, max(a for a in range(len(KS) - 1) if KS[a][0] <= x)); (x0, w0, h0), (x1, w1, h1) = KS[q], KS[q + 1]; f = (x - x0) / (x1 - x0)
            return Q(x, -math.cos(t) * (w0 + (w1 - w0) * f), max(0.0, math.sin(t)) ** .62 * (h0 + (h1 - h0) * f) + .004)
        for x in (-.085, .045, .175, .285): tube(bo, [yuz(x + .010 * math.sin(k * 1.1), math.pi * (k + 3) / 26) for k in range(21)], .0052)
        for x in (-.02, .11, .23):
            for k in (7, 10, 13, 16): ball(bo, yuz(x, math.pi * k / 26) - UP * .003, .013, (1, 1, .5), 10)
    # yastık: dürülmüş deri
    log(alt, Q(-.325, -.115, .038), Q(-.335, .115, .040), .044, .042, bk=.25, rings=10); rope(rp, Q(-.327, -.07, .038), U, .046, 2, .006); rope(rp, Q(-.333, .07, .040), U, .045, 2, .006)
    # baş: yüzü bakana dönük, saçı arkada
    H = Q(-.300, .012, .118); ball(ten, H, .062, (1.10, .96, .98), 26); ball(ten, H + Q(.004, .060, -.004), .0135, (1.0, 1.1, 1.0), 12)              # burun
    sc = ball(sac, H + Q(-.013, -.018, .012), .070, (1.12, 1.0, .98), 26)
    for q in range(9):                                                                # omza dökülen saç
        a = q / 8; p = H + Q(-.050 + .055 * a, -.030 + .014 * math.sin(q * 2), .046 - .02 * abs(a - .4)); tube(sac, [p, p + Q(-.030, .012, -.030), p + Q(-.052 + .02 * a, .034, -.078)], .012, .5)
    tube(ten, [H + Q(.020, -.010, -.020), Q(-.200, .0, .095)], .040)                      # boyun
    gz = mat('gz', [(.05, .028, .018), (.09, .05, .03)], 9, bump=0, rand=0)
    for q in (0, 1):                                                                  # kapalı gözler ve kaşlar
        x = .006 + q * .036; tube(gz, [H + Q(x - .013, .0605 - .012 * q, .014), H + Q(x, .0640 - .012 * q, .008), H + Q(x + .013, .0605 - .014 * q, .013)], .0036)
        tube(sac, [H + Q(x - .015, .058 - .012 * q, .026), H + Q(x, .062 - .012 * q, .031), H + Q(x + .014, .057 - .014 * q, .026)], .0042)
    tube(gz, [H + Q(.012, .060, -.030), H + Q(.034, .052, -.030)], .0032)                  # ağız
    if i == 2: ball(sac, H + Q(.040, .030, -.034), .034, (1.2, 1.0, .85), 16)            # sakal
    # örtünün üstündeki el
    el = Q(-.150, .125, .112); tube(ten, [el + Q(-.03, .012, -.028), el, el + Q(.052, .000, .004)], .0165, .1); ball(ten, el + Q(.060, .0, .004), .021, (1.25, .9, .7), 12)
    render('uyku%d' % i, 52, 34, 10)

JOBS = {'uyku0': lambda: uyku(0), 'uyku1': lambda: uyku(1), 'uyku2': lambda: uyku(2)}
if __name__ == '__main__': JOBS[IS3]()
