"""Tarla ekinleri (24 Aralık): her hücre 96×72 oyun birimi, karenin ortası (48, 52). Satır sırası tools/ekin.py'de.
Çalıştır: python ekin3b.py <çıktı klasörü> <evreler: 0,3,8 gibi> [örnek]   → ek<evre>_<çeşit>.png"""
import sys, math, random
EV = [int(x) for x in sys.argv[2].split(',')]; sys.argv[2] = 'bos'
from yapilar import *
UPZ = Vector((0, 0, 1)); PX = 1 / 45.25; HZ = 1 / 39.2      # oyun birimi → dünya (yatay, dikey)
def L(c): return tuple((v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4) for v in (q / 255 for q in c))
def mx(a, b, t): return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))
def ton(c, k=.16): f = 1 + random.uniform(-k, k); return tuple(min(1, v * f) for v in c)

class Orgu:
    def __init__(s): s.v, s.f, s.c = [], [], []
    def sap(s, p, h, lean, w, c0, c1, n=5, uc=.15, kiv=.18):
        """kökten uca incelen kıvrık yaprak/sap; ucunu ve yönünü döndürür"""
        a = random.random() * math.tau; yan = Vector((math.cos(a), math.sin(a), 0)) * w * .5; b = len(s.v); son = None; on = Vector(p)
        for q in range(n + 1):
            t = q / n; c = Vector(p) + lean * t * t + UPZ * h * (t - kiv * t * t); k = 1 - (1 - uc) * t ** 1.6; s.v += [c - yan * k, c + yan * k]; s.c += [mx(c0, c1, t ** .7)] * 2
            if q: s.f.append((b + 2 * q - 2, b + 2 * q - 1, b + 2 * q + 1, b + 2 * q)); son = (c - on)
            on = c
        return on, son.normalized()
    def tane(s, p, yon, r, uz, c, seg=6):
        y = Vector(yon).normalized(); u = y.orthogonal().normalized(); w = y.cross(u); b = len(s.v); s.v.append(p - y * r * uz); s.c.append(mx(c, (0, 0, 0), .45))
        for z, k in ((-.45, .85), (.35, .92)):
            for i in range(seg): a = math.tau * i / seg; s.v.append(p + y * z * r * uz + (u * math.cos(a) + w * math.sin(a)) * r * k); s.c.append(c)
        s.v.append(p + y * r * uz); s.c.append(mx(c, (1, 1, 1), .18)); n = len(s.v) - 1
        for i in range(seg):
            j = (i + 1) % seg; s.f += [(b, b + 1 + j, b + 1 + i), (b + 1 + i, b + 1 + j, b + 1 + seg + j, b + 1 + seg + i), (b + 1 + seg + i, b + 1 + seg + j, n)]
    def kil(s, p, yon, l, c, w=.0032):
        y = Vector(yon).normalized(); u = y.orthogonal().normalized() * w; b = len(s.v); s.v += [p - u, p + u, p + y * l]; s.c += [c, c, mx(c, (1, 1, 1), .25)]; s.f.append((b, b + 1, b + 2))
    def yaprak(s, p, nz, x, r, c, en=.55):
        y = nz.cross(x).normalized(); b = len(s.v); s.v += [p - x * r, p + y * r * en - nz * r * .15, p + x * r, p - y * r * en - nz * r * .15, p + nz * r * .05]; s.c += [ton(c, .08)] * 4 + [mx(c, (1, 1, 1), .08)]
        s.f += [(b, b + 4, b + 1), (b + 1, b + 4, b + 2), (b + 2, b + 4, b + 3), (b + 3, b + 4, b)]
    def bitir(s):
        me = bpy.data.meshes.new('e'); me.from_pydata(s.v, [], s.f); me.update(); at = me.color_attributes.new('r', 'FLOAT_COLOR', 'POINT')
        at.data.foreach_set('color', [x for c in s.c for x in (*c, 1)])
        m = bpy.data.materials.new('e'); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = .75; b.inputs['Specular IOR Level'].default_value = .25
        a = nt.nodes.new('ShaderNodeVertexColor'); a.layer_name = 'r'; nt.links.new(a.outputs[0], b.inputs['Base Color']); tr = nt.nodes.new('ShaderNodeBsdfTranslucent'); nt.links.new(a.outputs[0], tr.inputs[0])
        ms = nt.nodes.new('ShaderNodeMixShader'); ms.inputs[0].default_value = .28; nt.links.new(b.outputs[0], ms.inputs[1]); nt.links.new(tr.outputs[0], ms.inputs[2]); nt.links.new(ms.outputs[0], nt.nodes['Material Output'].inputs[0]); link(me, m, 'ekin', False)

R_ = random.uniform
def egim(a): t = random.random() * math.tau; r = a * math.sqrt(random.random()) * PX; return Vector((math.cos(t) * r, math.sin(t) * r, 0))
def basak(o, p, y, boy, r, c, kilcik=0.0, sira=6, ac=.35):
    """üç sıralı başak: üst üste binen taneler, kılçık"""
    y = (y + Vector((0, 0, -.12))).normalized(); u = y.orthogonal().normalized(); w = y.cross(u); f = random.random() * 6
    for q in range(sira):
        t = q / (sira - 1); k = 1 - .45 * abs(t - .35) ** 1.3 * 1.6
        for s in range(3):
            a = f + math.tau * s / 3 + q * 1.05; d = u * math.cos(a) + w * math.sin(a); c_ = ton(c, .15); g = p + y * boy * t + d * r * .75 * k; o.tane(g, y + d * ac, r * k, 1.75, c_, 5)
            if kilcik: o.kil(g + y * r, y + d * (.22 if kilcik > .1 else .45), kilcik * R_(.75, 1.1), mx(c_, (1, 1, .85), .25))

YK, YU, YA = L((34, 58, 18)), L((104, 146, 46)), L((168, 192, 82))
AK, AU = L((116, 78, 30)), L((222, 176, 84))
def bitki(o, x, y, st):
    p = lambda k=1.2: Vector((x + R_(-k, k) * PX, y + R_(-k, k) * PX, 0))
    if st == 0:
        for _ in range(random.randint(2, 4)): o.sap(p(.8), R_(3, 5.4) * HZ, egim(3), .014, L((58, 92, 28)), ton(L((142, 186, 66))), 3)
    elif st == 1:
        for _ in range(6): o.sap(p(1.4), R_(7, 12) * HZ, egim(5.5), .016, YK, ton(mx(YU, YA, random.random() * .5)), 5)
    elif st == 2:
        for _ in range(7): o.sap(p(1.6), R_(12, 18) * HZ, egim(6), .016, YK, ton(mx(YU, YA, random.random() * .5)))
        for _ in range(random.randint(1, 2)): e, d = o.sap(p(1.6), R_(18, 22) * HZ, egim(2.5), .010, L((56, 88, 28)), L((150, 178, 74))); basak(o, e, d, .115, .0125, L((150, 172, 82)), .06)
    elif st == 3:
        for _ in range(5): o.sap(p(1.8), R_(9, 16) * HZ, egim(7), .013, AK, ton(mx(AU, L((232, 200, 120)), random.random())))
        for _ in range(3): e, d = o.sap(p(1.9), R_(17, 22.5) * HZ, egim(4), .009, L((120, 84, 32)), L((216, 172, 84))); basak(o, e, d, .125, .0145, ton(mx(L((232, 186, 84)), L((210, 156, 58)), random.random()), .1), .05)
    elif st == 5:
        for _ in range(6): o.sap(p(1.6), R_(9, 14) * HZ, egim(6), .015, L((40, 70, 24)), ton(L((142, 178, 74))))
        for _ in range(random.randint(1, 2)): e, d = o.sap(p(1.6), R_(14, 18) * HZ, egim(6), .009, L((66, 100, 36)), L((164, 190, 92))); basak(o, e, d + egim(20), .085, .011, L((172, 194, 104)), .17, 5)
    elif st == 6:
        for _ in range(5): o.sap(p(1.8), R_(8, 14) * HZ, egim(7), .012, L((132, 104, 50)), ton(L((224, 202, 136))))
        for _ in range(3): e, d = o.sap(p(1.8), R_(14, 18.5) * HZ, egim(8), .008, L((144, 116, 56)), L((226, 204, 134))); basak(o, e, d + egim(28), .095, .012, ton(L((228, 200, 128)), .1), .18, 5)
    elif st in (7, 8):
        g = st == 8; c0, c1 = (L((98, 72, 40)), L((190, 160, 108))) if g else (L((40, 66, 32)), L((132, 162, 104)))
        for _ in range(6): o.sap(p(1.7), R_(13, 21) * HZ, egim(5), .012, c0, ton(c1))
        for _ in range(3 if g else 2): e, d = o.sap(p(1.8), R_(22, 27.5) * HZ, egim(4.5), .008, c0, c1); basak(o, e, d + egim(14), .150, .0095, ton(L((200, 156, 92)) if g else L((160, 180, 122)), .1), .055, 8)
    elif st in (9, 10):
        g = st == 10
        for _ in range(8):
            e, d = o.sap(p(1.9), R_(11, 18) * HZ, egim(4.5), .007, L((120, 90, 44)) if g else L((40, 78, 44)), L((206, 172, 100)) if g else L((112, 158, 100)))
            if g: o.tane(e, UPZ, .017, 1.1, ton(L((158, 108, 56))), 7)
            else:
                for k in range(4): q = R_(.2, .85); a = random.random() * 6.28; o.sap(Vector((x, y, 0)).lerp(e, q), .05, Vector((math.cos(a), math.sin(a), 0)) * .035, .008, L((44, 84, 48)), L((110, 156, 98)), 2)
                if random.random() < .75:
                    c = mx(L((78, 112, 214)), L((150, 176, 246)), random.random()); nz = (d + Vector((.35, -.35, .3)) + egim(20)).normalized(); u = nz.orthogonal().normalized(); w = nz.cross(u)
                    for k in range(5): a = k * math.tau / 5; q = u * math.cos(a) + w * math.sin(a); o.yaprak(e + q * .020 + nz * .004, (nz - q * .4).normalized(), q, .023, c, .75)
                    o.tane(e + nz * .008, nz, .008, 1, L((244, 226, 150)), 5)
    elif st in (11, 12, 13):
        g = st == 13; h = (5, 9, 8.5)[st - 11]; c0, c1 = (L((104, 76, 36)), L((190, 152, 82))) if g else (L((42, 76, 30)), L((116, 164, 72)))
        for _ in range((4, 8, 8)[st - 11]):
            b = p(1.6); ln = egim(7); hh = h * R_(.7, 1.2) * HZ; o.sap(b, hh, ln, .007, c0, c1, 4)
            for k in range(6):
                t = (k + 1) / 6; q = b + ln * t * t + UPZ * hh * (t - .18 * t * t)
                for s in (-1, 1): x_ = Vector((math.cos(k * 1.3 + s), math.sin(k * 1.3 + s) * s, R_(-.1, .3))).normalized(); o.yaprak(q + x_ * .022, Vector((R_(-.4, .4), R_(-.4, .4), 1)).normalized(), x_, R_(.018, .025), ton(mx(c0, c1, .45 + .55 * t)), .42)
            if st != 11 and random.random() < .6:
                q = b + ln * .4 + UPZ * hh * .55; o.tane(q + egim(2), Vector((R_(-1, 1), R_(-1, 1), -.3)), .015, 1.5, ton(L((216, 166, 88)) if g else L((178, 206, 122))), 6)
    elif st in (14, 15):
        if random.random() < .35: return
        g = st == 15; c0, c1 = (L((84, 56, 32)), L((150, 112, 68))) if g else (L((50, 70, 28)), L((104, 146, 56))); b0 = Vector((x, y, 0)); uc = []
        o.sap(b0, 13 * HZ, egim(1), .016, c0, c1, 4)
        for _ in range(7):
            ln = egim(9); hh = R_(8, 15) * HZ; o.sap(b0, hh, ln, .009, c0, c1, 4); uc += [b0 + ln * t * t + UPZ * hh * (t - .18 * t * t) for t in (.5, .75, 1)]
        for q in uc:
            for _ in range(1 if g else 2):
                if random.random() < (.4 if g else .95): a = random.random() * 6.28; x_ = Vector((math.cos(a), math.sin(a), R_(-.35, .1))).normalized(); o.yaprak(q + x_ * .035, Vector((R_(-.3, .3), R_(-.3, .3), 1)).normalized(), x_, R_(.032, .048), ton(mx(L((146, 100, 50)), L((116, 118, 54)), random.random()) if g else mx(L((44, 88, 32)), L((112, 158, 60)), random.random())), .8)
        for q in uc[1:]:
            if g and random.random() < .6:
                o.tane(q, UPZ, .020, .8, L((112, 76, 44)), 6)
                for d in ((.6, 0, .5), (-.4, .5, .5), (-.3, -.55, .5), (0, 0, 1.0)): o.tane(q + Vector(d) * .022, Vector(d), .020, 1.0, ton(L((250, 247, 238)), .03), 7)
            elif not g and random.random() < .14:
                for k in range(5): a = k * 1.257; v = Vector((math.cos(a), math.sin(a), .5)).normalized(); o.yaprak(q + v * .018 + UPZ * .01, UPZ, v, .024, L((248, 230, 150)), .8)
    else:
        for _ in range(7): o.sap(p(1.6), R_(2, 4.4) * HZ, egim(1.2), .010, L((112, 84, 42)), ton(L((216, 186, 116))), 1, .9, 0)
        if random.random() < .5: b = p(4) + UPZ * .01; o.kil(b, Vector((R_(-1, 1), R_(-1, 1), .05)), R_(.06, .14), L((206, 176, 106)), .005)

N_ = [9, 11, 12, 13, 12, 12, 13, 12, 13, 12, 12, 9, 10, 10, 9, 9]
for st in EV:
    for v in range(4):
        reset(st * 31 + v * 7 + 1); o = Orgu()
        for r in range(3):
            for q in range(N_[st]): bitki(o, (q + .5 + R_(-.35, .35)) / N_[st] - .5, .5 - (r + .5) / 3 + R_(-.022, .022), st)
        o.bitir(); render(f'ek{st}_{v}', 96, 72, 20)
