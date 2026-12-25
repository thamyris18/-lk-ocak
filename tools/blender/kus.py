"""Göçen yaban kazı (5 yön × 8 kanat vuruşu), sıçrayan balık ve kaval.
Çalıştır: python kus.py <klasör> [ad…]   sonra: python tools/silah_paketle.py <klasör> kus
Ölçü silah.py ile aynı (1 birim = 1 oyun birimi). Kaz: başı +x; kz_<yön>_<kare>, yön 0 doğu (ekranın sağı), 1 kuzeydoğu, 2 kuzey, 3 güneydoğu, 4 güney; batı yönleri oyunda ayna."""
import sys, os
B_OUT, B_ONLY = sys.argv[1], sys.argv[2:]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.argv = [sys.argv[0], B_OUT]
from silah import *
import bpy

def kmats():
    M.update(sirt=mat('ks', [(.10, .07, .045), (.23, .165, .11), (.36, .28, .20)], 26, (1, 3, 1), .3, rand=.04), karin=mat('kn', [(.42, .37, .30), (.66, .60, .51), (.82, .78, .70)], 20, bump=.2, rand=.04),
        kara=mat('kr2', [(.018, .015, .013), (.05, .042, .036), (.09, .075, .062)], 22, (1, 4, 1), .25, rand=.04), ak=mat('ak', [(.72, .70, .64), (.9, .88, .83)], 18, bump=.1, rand=.03), gaga=mat('gg', [(.10, .06, .03), (.24, .13, .05)], 14, bump=.1),
        kv=mat('kv', [(.20, .095, .04), (.38, .20, .09), (.55, .33, .16)], 12, (.4, 3, 3), .25, rough=.45, rand=.04))
def levha(m, ust, kal=.16):
    """ust: üstten görünen çokgenin köşeleri (x, y, z); alttan kalınlık"""
    n = len(ust); vs = [V(x, z, y) for x, y, z in ust] + [V(x, z - kal, y) for x, y, z in ust]
    fs = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
    me = bpy.data.meshes.new('l'); me.from_pydata(vs, [], fs); me.update(); return link(me, m, 'levha', False)
def kaz(faz):
    f = math.tau * faz / 8; a1 = math.radians(7 + 27 * math.cos(f)); a2 = math.radians(2 + 36 * math.cos(f - .8)); KOL = 4.8
    def yer(y):                                          # kanat boyunca uzaklık → (yana, yukarı)
        if y <= KOL: return y * math.cos(a1), y * math.sin(a1)
        return KOL * math.cos(a1) + (y - KOL) * math.cos(a2), KOL * math.sin(a1) + (y - KOL) * math.sin(a2)
    # gövde: sırt koyu, karın açık
    vs, fs = [], []; P = [(-5.0, .12, .15), (-4.0, .55, .12), (-2.6, 1.05, 0), (-.8, 1.42, -.08), (1.0, 1.42, -.05), (2.6, 1.0, .1), (3.8, .62, .3), (4.6, .5, .45)]; n = 18
    for x, r, z in P: vs += [V(x, z + math.sin(math.tau * i / n) * r * .92, math.cos(math.tau * i / n) * r) for i in range(n)]
    for j in range(len(P) - 1): fs += [(j * n + i, (j + 1) * n + i, (j + 1) * n + (i + 1) % n, j * n + (i + 1) % n) for i in range(n)]
    me = bpy.data.meshes.new('g'); me.from_pydata(vs, [], fs); me.materials.append(M['sirt']); me.materials.append(M['karin'])
    for q in me.polygons: q.material_index = 1 if q.center.z < (.0 - .15) * U else 0
    me.update(); o = bpy.data.objects.new('g', me); bpy.context.scene.collection.objects.link(o); [setattr(q, 'use_smooth', True) for q in me.polygons]
    tube(M['kara'], [V(4.2, .42), V(5.6, .62), V(7.0, .78), V(8.0, .92)], .46); ball(M['kara'], 8.4, 1.0, .68, 0, (1.25, .95, .95)); ball(M['ak'], 8.15, .72, .5, 0, (.8, 1.25, .6))
    levha(M['gaga'], [(8.9, -.3, 1.0), (10.0, -.1, .78), (10.0, .1, .78), (8.9, .3, 1.0)], .3)
    levha(M['ak'], [(-3.6, -.95, .5), (-4.6, -1.0, .42), (-4.6, 1.0, .42), (-3.6, .95, .5)], .3)
    levha(M['kara'], [(-4.4, -.95, .42), (-6.2, -1.5, .34), (-6.5, 0, .34), (-6.2, 1.5, .34), (-4.4, .95, .42)], .14)
    for s in (-1, 1):
        def p(x, y, dz=0.0): a, z = yer(y); return (x, s * (.75 + a), .55 + z + dz)
        kes = [(0, 1.9, -2.0), (1.6, 2.05, -2.3), (3.2, 2.3, -2.2), (KOL, 2.5, -1.9), (6.4, 1.95, -1.7), (8.0, 1.05, -1.6), (9.2, .2, -1.4)]
        for (y0, o0, r0), (y1, o1, r1) in zip(kes, kes[1:]):   # örtü tüyleri: önü kahve, arkası koyu şerit
            m0, m1 = o0 * .35 + r0 * .65, o1 * .35 + r1 * .65; q = [p(o0, y0), p(o1, y1), p(m1, y1, .16), p(m0, y0, .16)]; levha(M['sirt'], q if s < 0 else q[::-1], .3)
            q = [p(m0, y0, .16), p(m1, y1, .16), p(r1, y1), p(r0, y0)]; levha(M['kara'], q if s < 0 else q[::-1], .12)
        for i in range(8):                                # yan yana kısa arka tüyler, uçta parmak gibi uzun tüyler
            y = .4 + i * .62; q = [p(-1.7, y, .02), p(-1.7, y + .56, .02), p(-2.95, y + .42, -.04), p(-2.95, y + .12, -.04)]; levha(M['kara' if i % 3 else 'sirt'], q if s < 0 else q[::-1], .08)
        for i in range(7):
            t = i / 6; y = 5.6 + 3.5 * t; x = -1.5 + 1.0 * t; a = math.radians(-82 + 74 * t); L_ = 2.3 + 1.9 * t; dx, dy = math.sin(a) * L_, math.cos(a) * L_; w = .36
            q = [p(x - w * math.cos(a), y + w * math.sin(a), .06), p(x + w * math.cos(a), y - w * math.sin(a), .06), p(x + dx * .85 + w * .7 * math.cos(a), y + dy * .85 - w * .7 * math.sin(a), .1), p(x + dx, y + dy, .12), p(x + dx * .85 - w * .7 * math.cos(a), y + dy * .85 + w * .7 * math.sin(a), .1)]
            levha(M['kara'], q if s > 0 else q[::-1], .08)
def balik():
    m = bpy.data.materials.new('blk'); m.use_nodes = True; nt = m.node_tree; L = nt.links.new; N = nt.nodes.new; b = nt.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = .28; b.inputs['Metallic'].default_value = .15
    tc = N('ShaderNodeTexCoord'); sx = N('ShaderNodeSeparateXYZ'); L(tc.outputs['Object'], sx.inputs[0]); nz = N('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value = 60; L(tc.outputs['Object'], nz.inputs['Vector'])
    ma = N('ShaderNodeMath'); ma.operation = 'MULTIPLY_ADD'; L(sx.outputs['Z'], ma.inputs[0]); ma.inputs[1].default_value = 1 / (3.2 * U); ad = N('ShaderNodeMath'); ad.operation = 'MULTIPLY_ADD'; L(nz.outputs['Fac'], ad.inputs[0]); ad.inputs[1].default_value = .16; ad.inputs[2].default_value = .42; L(ad.outputs[0], ma.inputs[2])
    r = ramp(nt, ma.outputs[0], [(.12, (.86, .85, .80)), (.42, (.62, .68, .70)), (.58, (.24, .33, .33)), (.78, (.04, .09, .085))]); L(r, b.inputs['Base Color'])
    vs, fs = [], []; P = [(-3.9, .3, 0), (-3.1, .5, 0), (-1.8, .98, .02), (-.2, 1.38, .02), (1.3, 1.38, 0), (2.7, 1.02, -.04), (3.7, .55, -.1), (4.25, .12, -.14)]; n = 22
    for x, h, z in P: vs += [V(x, z + math.sin(math.tau * i / n) * h, math.cos(math.tau * i / n) * h * .55) for i in range(n)]
    for j in range(len(P) - 1): fs += [(j * n + i, (j + 1) * n + i, (j + 1) * n + (i + 1) % n, j * n + (i + 1) % n) for i in range(n)]
    fs += [tuple(range(n - 1, -1, -1)), tuple(range((len(P) - 1) * n, len(P) * n))]; me = bpy.data.meshes.new('b'); me.from_pydata(vs, [], fs); me.update(); link(me, m, 'balik')
    y = mat('yz', [(.10, .13, .11), (.26, .30, .26), (.42, .45, .38)], 30, (1, 1, 5), .3, rand=.03)
    def yuz(pts, d=0.0):
        me = bpy.data.meshes.new('y'); k = len(pts); me.from_pydata([V(a, c, d - .06) for a, c in pts] + [V(a, c, d + .06) for a, c in pts], [], [tuple(range(k)), tuple(range(2 * k - 1, k - 1, -1))] + [(i, i + k, (i + 1) % k + k, (i + 1) % k) for i in range(k)]); me.update(); link(me, y, 'yuzgec', False)
    yuz([(-3.6, .3), (-5.7, 1.75), (-5.1, .1), (-5.5, -1.6), (-3.6, -.3)]); yuz([(-.9, 1.2), (.7, 1.35), (.1, 2.25), (-.9, 2.0)]); yuz([(-1.6, -1.0), (-.6, -1.2), (-1.5, -1.95)]); yuz([(1.6, -.35), (2.0, -.9), (.5, -1.25)], -.8)
    ball(M['ak'], 3.0, .3, .3, -.42); ball(M['kr'], 3.06, .3, .18, -.62)
def kaval():
    log(M['kv'], V(0, 0), V(10.4, 0), .50 * U, .60 * U, wob=.015); log(M['kr'], V(10.35, 0), V(10.5, 0), .42 * U, .42 * U, wob=.01); log(M['bn'], V(-.35, 0), V(.55, 0), .56 * U, .58 * U, wob=.01)
    for x in (1.3, 9.2): rope(M['rp'], V(x, 0), (1, 0, 0), .58 * U, 4, .2 * U)
    for i in range(5): ball(M['kr'], 3.6 + i * 1.15, .2, .25, -.5, (1, .5, 1))
def cekiz(ad, yon, w, h, K):
    """eğik oyun kamerası (30°): yon ekranda baş yönü (0 sağ, 90 uzağa); gövde ortası resmin ortasında"""
    s = bpy.context.scene; bos = bpy.data.objects.new('kok', None); s.collection.objects.link(bos)
    for o in list(s.collection.objects):
        if o.type in ('MESH', 'CURVE'): o.parent = bos
    bos.rotation_euler = (0, 0, math.radians(45 + yon)); c = bpy.data.cameras.new('c'); c.type = 'ORTHO'; c.clip_end = 100; o = bpy.data.objects.new('c', c); s.collection.objects.link(o); s.camera = o; e = math.radians(30)
    d = Vector((math.cos(e) * math.sqrt(.5), -math.cos(e) * math.sqrt(.5), math.sin(e))); o.rotation_euler = d.to_track_quat('Z', 'Y').to_euler(); o.location = d * 20; c.ortho_scale = max(w, h) * U; s.render.resolution_x = round(w * K); s.render.resolution_y = round(h * K)
    s.render.filepath = f'{B_OUT}/{ad}~{w / 2:g}~{h / 2:g}~{K}.png'; bpy.ops.render.render(write_still=True)

if __name__ == '__main__':
    for y, a in enumerate((0, 45, 90, -45, -90)):
        for q in range(8):
            ad = f'kz_{y}_{q}'
            if B_ONLY and not any(ad.startswith(o) for o in B_ONLY): continue
            reset(7); mats(); kmats(); kaz(q); cekiz(ad, a, 32, 26, 4)
    for ad, f, a in (('balik', balik, (-7, -3, 5.5, 3.5, 8)), ('kaval', kaval, (-1.5, -2, 12, 2, 8))):
        if B_ONLY and not any(ad.startswith(o) for o in B_ONLY): continue
        reset(7); mats(); kmats(); f(); cek(ad, *a)
