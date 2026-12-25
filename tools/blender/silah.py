"""Savaşçı ve avcı donanımı: mızrak, yay, ok, topuz, sapan, kalkan, zırh ve simgeleri (kılıç bilerek yok).
Çalıştır: python silah.py <klasör> [ad…]   sonra: python tools/silah_paketle.py <klasör>
1 birim = köylü ölçüsünde 40 oyun birimi (U). Önden kamera; tutma noktası (0, 0), aletin ucu yukarıda. Dosya adı: ad~ax~ay~K.png"""
import sys, os, math, random
OUT_, ONLY = sys.argv[1], sys.argv[2:]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.argv = [sys.argv[0], OUT_, 'bos', '64']
from yapilar import *
import bpy
U = 1 / 40
V = lambda x, z, y=0: Vector((x * U, y * U, z * U))
M = {}
def mats():
    M.update(wd=mat('wd', [(.1, .055, .025), (.25, .15, .075), (.4, .26, .14)], 14, (3, 3, .5), .4, rand=.05), hd=mat('hd', [(.16, .075, .03), (.3, .16, .07), (.44, .27, .14)], 9, bump=.4, rand=.08), rp=mat('rp', [(.42, .29, .14), (.68, .52, .3)], 40, rand=.1),
        bn=mat('bn', [(.42, .35, .24), (.62, .54, .4), (.78, .71, .57)], 14, bump=.15, rough=.5, rand=.06), st=mat('st', [(.17, .165, .15), (.33, .32, .29), (.5, .48, .44)], 13, bump=.5, rand=.05), ob=mat('ob', [(.03, .035, .045), (.1, .11, .14), (.34, .37, .43)], 11, bump=.7, rough=.3, rand=.05),
        cu=mat('cu', [(.38, .11, .035), (.74, .29, .1), (.92, .46, .22)], 10, bump=.25, rough=.32, rand=.1), tu=mat('tu', [(.36, .2, .04), (.68, .43, .12), (.93, .7, .3)], 10, bump=.18, rough=.27, rand=.1), kr=mat('kr', [(.012, .01, .008), (.04, .03, .022), (.1, .07, .045)], 14, bump=.4),
        red=mat('red', [(.3, .035, .02), (.5, .09, .04)], 18, bump=.25), cr=mat('cr', [(.6, .47, .28), (.82, .7, .5)], 18, bump=.25), fur=mat('fur', [(.1, .05, .02), (.26, .15, .07), (.42, .27, .13)], 34, bump=.9))
def tube(m, pts, r, taper=0.0):
    c = bpy.data.curves.new('c', 'CURVE'); c.dimensions = '3D'; c.bevel_depth = r * U; c.bevel_resolution = 4; s = c.splines.new('POLY'); s.points.add(len(pts) - 1)
    for i, p in enumerate(pts): s.points[i].co = (*p, 1); s.points[i].radius = 1 - taper * abs(i / (len(pts) - 1) * 2 - 1)
    o = bpy.data.objects.new('t', c); bpy.context.scene.collection.objects.link(o); c.materials.append(m); c.use_fill_caps = True; return o
def uc(m, pts, sirt=.5, y=0.0):
    """yaprak biçimli uç: pts sağ kenar (x, z) aşağıdan yukarı; ortasında sırt (yontuk yüzlü)"""
    vs, fs = [], []; n = len(pts)
    for s in (-1, 1):                                   # ön ve arka yüz
        for x, z in pts: vs += [V(-x, z, y), V(0, z, y + s * sirt * min(1, x / .6)), V(x, z, y)]
    for q in (0, 1):
        for i in range(n - 1):
            a = q * n * 3 + i * 3
            for k in (0, 1): f = (a + k, a + k + 1, a + k + 4, a + k + 3); fs.append(f if q == 0 else f[::-1])
    me = bpy.data.meshes.new('u'); me.from_pydata(vs, [], fs); me.update(); return link(me, m, 'uc', False)
def ball(m, x, z, r, y=0, sc=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=14, radius=r * U, location=V(x, z, y)); o = bpy.context.object; o.scale = sc; o.data.materials.append(m); [setattr(f, 'use_smooth', True) for f in o.data.polygons]; return o
def sar(z, r, n=5, m='rp', x=0): rope(M[m], V(x, z), (0, 0, 1), r * U, n, .3 * U)
def tuy(x, z, m='red', n=4):                            # sarkan püskül
    for i in range(n): a = -.8 + 1.6 * i / (n - 1); tube(M[m], [V(x + a * .3, z, -.5), V(x + a * .9, z - 1.2, -.7), V(x + a * 1.2, z - 2.5, -.6)], .2, .4)

def sopa(): log(M['wd'], V(0, -9), V(0, 15), .62 * U, .5 * U); log(M['kr'], V(0, 14.6), V(0, 18.6), .54 * U, .06 * U, wob=.03); sar(0, .72, 6, 'hd')
def mizrak(t):
    log(M['wd'], V(0, -9), V(0, 14.4), .6 * U, .52 * U); sar(13.1, .72, 6); sar(0, .72, 6, 'hd')
    if t == 0:
        log(M['bn'], V(0, 13.6), V(.1, 20), .62 * U, .08 * U, wob=.05); [uc(M['bn'], [(.1, z), (1.25, z + .2), (.3, z + 1.5)], .3) for z in (14.8, 16.4)]
    elif t == 1: uc(M['ob'], [(.35, 13.4), (1.0, 14.3), (1.62, 15.6), (1.45, 17), (.95, 18.6), (.05, 20.4)], .62)
    else:
        m = M['cu' if t == 2 else 'tu']; log(m, V(0, 12.6), V(0, 15), .8 * U, .62 * U, wob=.02)
        uc(m, [(.4, 14.2), (1.25, 15), (1.7, 16), (1.4, 17.7), (.85, 19.3), (.04, 21)] if t == 2 else [(.4, 14), (1.5, 14.7), (2.0, 15.9), (1.5, 18), (.95, 20), (.04, 22)], .6); tuy(0, 12.4)
def topuz(t):
    log(M['wd'], V(0, -3), V(0, 10.4), .62 * U, .7 * U); sar(0, .82, 7, 'hd')
    if t < 2:
        random.seed(5 + t); rock(M['st' if t == 0 else 'ob'], (2.7 * U, 1.9 * U, 2.0 * U), tuple(V(0, 7.6)), .3, .16, 4, boxy=.35 if t == 0 else .1); [log(M['rp'], V(-s * 1.5, 7.3, -1.7), V(s * 1.5, 11.2, -1.7), .26 * U) for s in (-1, 1)]; sar(7.2, .9, 4)
    else:
        m = M['cu' if t == 2 else 'tu']; lathe(m, [(0, 0), (.9 * U, 0), (1.0 * U, .8 * U), (2.0 * U, 1.7 * U), (2.3 * U, 2.8 * U), (2.0 * U, 3.9 * U), (1.0 * U, 4.7 * U), (0, 4.9 * U)], tuple(V(0, 7)))
        for r, z in ((2.2, 9.8), (1.9, 8.5), (1.9, 11.0)):
            for i in range(7): a = math.tau * (i + (z > 9.5) * .5) / 7; ball(m, math.cos(a) * r, z, .62 if t == 2 else .72, math.sin(a) * r)
        tuy(0, 7)
YAY = [(-3.3, -9.8), (-2.7, -9.2), (-1.4, -7.2), (-.3, -4.6), (.2, -2.2), (0, 0), (.2, 2.2), (-.3, 4.6), (-1.4, 7.2), (-2.7, 9.2), (-3.3, 9.8)]
def yay():
    from mathutils.geometry import interpolate_bezier as ib
    p = [V(*q) for q in YAY]; o = []
    for i in range(len(p) - 1): a = p[max(0, i - 1)]; b = p[min(len(p) - 1, i + 2)]; o += ib(p[i], p[i] + (p[i + 1] - a) / 6, p[i + 1] - (b - p[i]) / 6, p[i + 1], 8)[:-1]
    tube(M['wd'], o + [p[-1]], .72, .45); sar(0, .85, 9, 'hd'); [rope(M['rp'], V(-.25, z), (.1, 0, 1), .75 * U, 4, .24 * U) for z in (-4.6, 4.6)]
def ok(t):
    log(M['wd'], V(0, -6), V(0, 5.4), .27 * U, .25 * U, wob=.03); m = M[('bn', 'ob', 'cu', 'tu')[t]]; uc(m, [(.2, 5), (.95, 5.3), (.6, 6.6), (.04, 8)], .35); sar(4.9, .36, 3)
    for s in (-1, 1): uc(M['cr' if s < 0 else 'red'], [(.05, -6), (.8, -5.6), (.8, -4), (.05, -3)], .05, s * .1)
def sapan():
    [tube(M['hd'], [V(0, 0), V(s * .5, 3), V(s * .9, 6), V(s * .5, 7.6)], .24) for s in (-1, 1)]; lathe(M['hd'], [(0, 0), (1.0 * U, .15 * U), (1.45 * U, 1.0 * U), (1.2 * U, 1.7 * U), (.9 * U, 1.0 * U), (0, .5 * U)], tuple(V(0, 7.2))); ball(M['st'], 0, 8.9, 1.15)
def kalkan():
    pr = [(0, 1.15), (.35, 1.1), (.7, .85), (.92, .5), (1, 0)]; vs, fs = [], []; n = 48; R = lambda a: (4.3 * (1 + .04 * math.sin(3 * a + 1)), 6.2 * (1 + .03 * math.cos(2 * a)))
    for r, h in pr:
        for i in range(n): a = math.tau * i / n; rx, rz = R(a); vs.append(V(math.cos(a) * rx * r, math.sin(a) * rz * r, -h * 1.3))
    for j in range(len(pr) - 1): fs += [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for i in range(n)]
    me = bpy.data.meshes.new('k'); me.from_pydata(vs, [], fs); me.update(); link(me, M['hd'], 'kalkan')
    ed = lambda k, y: [V(math.cos(a) * R(a)[0] * k, math.sin(a) * R(a)[1] * k, y) for a in [math.tau * i / n for i in range(n + 1)]]
    tube(M['wd'], ed(1.0, 0), .5); tube(M['red'], ed(.68, -1.25), .22); tube(M['cr'], ed(.55, -1.42), .16); ball(M['bn'], 0, 0, 1.0, -1.5, (1, .6, 1))
    for i in range(18): a = math.tau * i / 18; rx, rz = R(a); p = V(math.cos(a) * rx * 1.05, math.sin(a) * rz * 1.05, -.2); q = V(math.cos(a) * rx * .88, math.sin(a) * rz * .88, -.85); tube(M['rp'], [p, (p + q) / 2 + V(0, 0, -.35), q], .16)
    for i in range(6): a = math.tau * (i + .5) / 6; uc(M['cr'], [(.05, 1.8), (.5, 2.4), (.05, 3.1)], .15, -1.75).rotation_euler = (0, a, 0)
def zirh(t):
    # gövdeye oturan yelek: kalça (0,0), omuz ~10; kemik levhalı ya da bakır pullu
    E = lambda z: (4.0 + .55 * math.sin(max(0, z) / 9.3 * math.pi), 2.8); cx = -.35; vs, fs = [], []; Z = [-.6, .8, 2.5, 4.5, 6.5, 8.2, 9.3]; n = 40
    for j, z in enumerate(Z):
        rx, ry = E(z); k = 1 - max(0, z - 7) * .1
        for i in range(n): a = math.tau * i / n; vs.append(V(cx + math.cos(a) * rx * k, z, math.sin(a) * ry * k))
    for j in range(len(Z) - 1): fs += [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for i in range(n)]
    me = bpy.data.meshes.new('z'); me.from_pydata(vs, [], fs); me.update(); link(me, M['hd'], 'zirh')
    m = mat('lv', [(.3, .22, .13), (.5, .41, .27), (.66, .57, .41)], 14, bump=.3, rand=.22) if t == 0 else mat('pul', [(.26, .08, .03), (.55, .22, .08), (.8, .4, .19)], 10, bump=.25, rough=.35, rand=.22); rows = 4 if t == 0 else 5; w = 1.5 if t == 0 else 1.25; h = 2.1 if t == 0 else 1.75
    for r in range(rows):
        z = 7.9 - r * (1.85 if t == 0 else 1.5); rx, ry = E(z); k = 1 - max(0, z - 7) * .1; N = 11 if t == 0 else 14
        for c in range(N):
            a = math.pi + math.pi * (c + (.5 if r % 2 else 0) + .25) / N; x = math.cos(a) * rx * k * 1.03; y = math.sin(a) * ry * k * 1.05
            pl = [(-w / 2, h * .5), (w / 2, h * .5), (w / 2 * .95, -h * .2), (0, -h * .55), (-w / 2 * .95, -h * .2)]; me = bpy.data.meshes.new('p'); g = math.atan2(math.cos(a) * ry, -math.sin(a) * rx); co, si = math.cos(g), math.sin(g); T = .3
            pv = [V(cx + x + px * co - q * si * -1 * 0, z + pz, y + px * si + q - .12 * (1 - pz)) for q in (-T, T) for px, pz in pl]
            me.from_pydata(pv, [], [(0, 1, 2, 3, 4)[::-1], (5, 6, 7, 8, 9)] + [(i, (i + 1) % 5, (i + 1) % 5 + 5, i + 5) for i in range(5)]); me.update(); o = link(me, m, 'pul', False); b = o.modifiers.new('b', 'BEVEL'); b.width = .1 * U; b.segments = 2
    tube(M['rp'], [V(cx + math.cos(a) * 4.25, .9, math.sin(a) * 3.1) for a in [math.tau * i / 40 for i in range(41)]], .34); tube(M['fur'], [V(cx + math.cos(a) * 3.3, 9.2 - .5 * math.sin(-a) * (a > math.pi), math.sin(a) * 2.4) for a in [math.tau * i / 40 for i in range(41)]], .5)

def tuylu(m, vs, fs, kal=.5, boy=.9, n=5200, seed=4):
    """yüzeye dik kısa tüyler: kürk ve yün"""
    me = bpy.data.meshes.new('t'); me.from_pydata(vs, [], fs); me.update(); o = link(me, m, 'tuylu'); random.seed(seed); T = []; F = []; A = [p.area for p in me.polygons]
    for p in random.choices(list(me.polygons), A, k=n):
        a, b = random.random(), random.random(); q = [me.vertices[i].co for i in p.vertices]; c = (q[0] * (1 - a) + q[1] * a) * (1 - b) + (q[3 % len(q)] * (1 - a) + q[2] * a) * b
        d = (p.normal + Vector((random.uniform(-.5, .5), random.uniform(-.3, .3), random.uniform(-1.1, -.2)))).normalized() * boy * U * random.uniform(.6, 1.2); s = Vector((random.uniform(-1, 1), 0, random.uniform(-.3, .3))).normalized() * .16 * U
        i = len(T); T += [c - s, c + s, c + d]; F.append((i, i + 1, i + 2))
    me = bpy.data.meshes.new('tt'); me.from_pydata(T, [], F); me.update(); link(me, m, 'tuy', False); return o
def tup(E, Z, cx, n=40):
    vs = []; fs = []
    for z in Z: rx, ry = E(z); vs += [V(cx + math.cos(math.tau * i / n) * rx, z, math.sin(math.tau * i / n) * ry) for i in range(n)]
    for j in range(len(Z) - 1): fs += [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for i in range(n)]
    return vs, fs
def kurk():
    # gövdeye oturan kalın kürk: kalçanın altına iner, yakası kabarık
    m = mat('kk', [(.13, .07, .035), (.3, .18, .09), (.5, .33, .18)], 16, bump=.6, rand=.05); y = mat('yk', [(.42, .34, .24), (.66, .57, .43), (.85, .78, .65)], 16, bump=.6, rand=.05)
    tuylu(m, *tup(lambda z: (4.35 + .5 * math.sin(max(0, z) / 9.3 * math.pi) + (.5 if z < 0 else 0), 3.1), [-2.6, -1, .8, 2.5, 4.5, 6.5, 8.2, 9.4], -.4))
    tuylu(y, *tup(lambda z: (3.7 - .25 * (z - 8.6), 2.9), [8.5, 9.1, 9.8, 10.3], -.3), n=2600, boy=1.15); tuylu(y, *tup(lambda z: (5.0, 3.4), [-3.1, -2.7, -2.2], -.4), n=1500, boy=.8)
    tube(M['rp'], [V(-.4 + math.cos(a) * 4.75, 1.3, math.sin(a) * 3.55) for a in [math.tau * i / 40 for i in range(41)]], .36)
def kislik():
    kurk(); m = mat('kk', [(.13, .07, .035), (.3, .18, .09), (.5, .33, .18)], 16, bump=.6, rand=.05); y = mat('yk', [(.42, .34, .24), (.66, .57, .43), (.85, .78, .65)], 16, bump=.6, rand=.05)
    for s in (-1, 1):
        a, b = V(-.4 + s * 3.6, 8.3), V(-.4 + s * 7.6, 1.2); d = b - a; k = Vector((d.z, 0, -d.x)).normalized(); vs = []; fs = []; n = 24
        for t, r in ((0, 1.9), (.35, 1.9), (.7, 1.75), (1, 1.65)): vs += [a + d * t + (k * math.cos(math.tau * i / n) + Vector((0, 1, 0)) * math.sin(math.tau * i / n)) * r * U for i in range(n)]
        for j in range(3): fs += [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for i in range(n)]
        tuylu(m, vs, fs, n=1700, seed=6 + s); ball(y, -.4 + s * 7.6, 1.1, 1.75)
def kol(r0, r1, alt, manset):
    # eklemden aşağı sarkan kürk kol / paça
    m = mat('kk', [(.13, .07, .035), (.3, .18, .09), (.5, .33, .18)], 16, bump=.6, rand=.05); y = mat('yk', [(.42, .34, .24), (.66, .57, .43), (.85, .78, .65)], 16, bump=.6, rand=.05)
    R = lambda z: ((r0 + (r1 - r0) * min(1, max(0, (.9 - z) / (.9 - alt))),) * 2); tuylu(m, *tup(R, [alt, alt * .6, alt * .25, .5, .95], 0, 24), n=1100, boy=.65)
    if manset: tuylu(y, *tup(lambda z: (r1 + .25, r1 + .25), [alt - .3, alt + .2, alt + .8], 0, 24), n=600, boy=.55)
def lif():
    p = mat('pm', [(.62, .6, .55), (.86, .84, .79), (.97, .96, .93)], 9, bump=.7, rand=.05); random.seed(9)
    basket(M['rp'], p, tuple(V(0, -3)), 3.6 * U, 46, .95 * U)
def yun():
    y = mat('yn', [(.5, .44, .35), (.74, .68, .57), (.9, .86, .77)], 12, bump=.5, rand=.05); ball(y, 0, 0, 4.4)
    for q in range(26): a = q * .73; e = math.sin(q * 1.9) * .9; X = Vector((math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e))); r = X.orthogonal().normalized(); s = X.cross(r); tube(y, [(r * math.cos(t) + s * math.sin(t)) * 4.55 * U for t in [math.tau * i / 40 for i in range(41)]], .85)
    tube(y, [V(3.2, -3, -1), V(5, -4.6, -1), V(6.6, -4.2, -1)], .6)
def cek(ad, x0, z0, x1, z1, K, don=0.0):
    """x0..x1, z0..z1 (birim) alanını çizer; don: kamera dönüşü (simgelerde çapraz)"""
    s = bpy.context.scene; c = bpy.data.cameras.new('c'); c.type = 'ORTHO'; o = bpy.data.objects.new('c', c); s.collection.objects.link(o); s.camera = o; w, h = x1 - x0, z1 - z0
    o.location = V((x0 + x1) / 2, (z0 + z1) / 2, -80); o.rotation_euler = (math.pi / 2, don, 0); c.ortho_scale = max(w, h) * U; s.render.resolution_x = round(w * K); s.render.resolution_y = round(h * K)
    s.render.filepath = f'{OUT_}/{ad}~{-x0:g}~{z1:g}~{K}.png'; bpy.ops.render.render(write_still=True)

IS = {'sl_sopa': (sopa, -2, -10, 2, 19.5, 8)}
for t in range(4):
    IS[f'sl_miz{t}'] = (lambda t=t: mizrak(t), -3, -10, 3, 23, 8); IS[f'sl_topuz{t}'] = (lambda t=t: topuz(t), -4, -4, 4, 13, 8); IS[f'sl_ok{t}'] = (lambda t=t: ok(t), -1.5, -7, 1.5, 9, 8)
    IS[f'ik_miz{t}'] = (lambda t=t: mizrak(t), -5.5, 10.3, 5.5, 21.3, 11, .62); IS[f'ik_topuz{t}'] = (lambda t=t: topuz(t), -7.4, -2.6, 7.4, 12.2, 8, .62)
IS.update({'sl_yay': (yay, -5, -11, 2, 11, 8), 'sl_sapan': (sapan, -2.5, -1, 2.5, 11, 8), 'sl_kalkan': (kalkan, -6, -8, 6, 8, 8), 'sl_zirh0': (lambda: zirh(0), -7, -2, 6, 11, 8), 'sl_zirh1': (lambda: zirh(1), -7, -2, 6, 11, 8),
    'sl_kol': (lambda: kol(1.75, 1.6, -5.3, 0), -3, -7, 3, 2, 8), 'sl_kol2': (lambda: kol(1.6, 1.45, -3.9, 1), -3, -6, 3, 2, 8), 'sl_paca': (lambda: kol(2.2, 1.85, -7.6, 0), -3.5, -9.5, 3.5, 2, 8),
    'sl_kurk': (kurk, -7, -5, 6, 12, 8), 'sl_lif': (lif, -4.5, -4, 4.5, 4.5, 8), 'ik_kislik': (kislik, -10, -5, 9.2, 12.5, 6), 'ik_lif': (lif, -4.8, -4, 4.8, 4.5, 12), 'ik_yun': (yun, -5.4, -5.6, 7.4, 5.4, 9),
    'ik_sopa': (sopa, -5.5, 9.3, 5.5, 20.3, 11, .62), 'ik_sapan': (sapan, -6, -1, 6, 11, 9, .5), 'ik_kalkan': (kalkan, -7, -7, 7, 7, 8, .15)})
if __name__ == '__main__':
    for ad, q in IS.items():
        if ONLY and not any(ad.startswith(o) for o in ONLY): continue
        reset(61); mats(); q[0](); cek(ad, *q[1:])
