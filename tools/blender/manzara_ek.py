"""Kart manzaralarının dereli, selli ve yanardağlı halleri: yapilar.manzara ile aynı orman, aynı kamera.
Çalıştır: python3 manzara_ek.py <çıktı klasörü> <gun_su|aksam_su|gece_su|aksam_sel|gece_dag|aksam_dag> [örnek] [en]
Ardından tools/manzara.py gökyüzünü (yanardağda dumanı) ekler."""
import sys
IS = sys.argv[2]; sys.argv[2] = 'bos'
EN = int(sys.argv[4]) if len(sys.argv) > 4 else 1800
from yapilar import *
TUR = IS.split('_')[0]
yum = lambda t: (lambda q: q * q * (3 - 2 * q))(min(1.0, max(0.0, t)))
n1 = lambda *a: noise.noise(Vector((*a, 0, 0)[:3]))

def gok(tur, parlak=1.0):
    """suya yansıyan gök: ufka yakın açık, tepede koyu, güneşin/ayın yanı parlak (yalnız yansıma ışınlarında; aydınlatma aynı kalır)"""
    nt = bpy.context.scene.world.node_tree; N = nt.nodes.new; L = nt.links.new; b0 = nt.nodes['Background']; out = nt.nodes.get('World Output') or N('ShaderNodeOutputWorld')
    al, us = {'gun': ((.74, .84, .95), (.22, .40, .72)), 'aksam': ((1.25, .66, .30), (.42, .28, .40)), 'gece': ((.20, .29, .48), (.03, .05, .12))}[tur]
    tc = N('ShaderNodeTexCoord'); sx = N('ShaderNodeSeparateXYZ'); L(tc.outputs['Generated'], sx.inputs[0]); mr = N('ShaderNodeMapRange'); mr.inputs['From Min'].default_value = 0; mr.inputs['From Max'].default_value = .75; L(sx.outputs['Z'], mr.inputs[0])
    mx = N('ShaderNodeMixRGB'); L(mr.outputs[0], mx.inputs[0]); mx.inputs[1].default_value = (*al, 1); mx.inputs[2].default_value = (*us, 1)
    if tur != 'gun':                 # tools/manzara.py güneşi 660, ayı 905. sütuna koyar (1200'de)
        gx = (660 if tur == 'aksam' else 905) - 600; yon = Vector((gx / 833, 1, .20 if tur == 'aksam' else .26)).normalized(); bpy.data.objects['sun'].visible_glossy = False
        bpy.data.objects['sun'].rotation_euler = (-Vector((gx / 833 * .8 - .12, .8, .22))).to_track_quat('-Z', 'Y').to_euler()
        do = N('ShaderNodeVectorMath'); do.operation = 'DOT_PRODUCT'; L(tc.outputs['Generated'], do.inputs[0]); do.inputs[1].default_value = yon
        us_ = N('ShaderNodeMath'); us_.operation = 'POWER'; L(do.outputs['Value'], us_.inputs[0]); us_.inputs[1].default_value = 60 if tur == 'aksam' else 420
        ek = N('ShaderNodeMixRGB'); ek.blend_type = 'ADD'; L(us_.outputs[0], ek.inputs[0]); L(mx.outputs[0], ek.inputs[1]); ek.inputs[2].default_value = (4.2, 2.4, .95, 1) if tur == 'aksam' else (1.9, 2.2, 2.6, 1); mx = ek
    b1 = N('ShaderNodeBackground'); L(mx.outputs[0], b1.inputs[0]); b1.inputs[1].default_value = parlak; lp = N('ShaderNodeLightPath'); ms = N('ShaderNodeMixShader')
    L(lp.outputs['Is Glossy Ray'], ms.inputs[0]); L(b0.outputs[0], ms.inputs[1]); L(b1.outputs[0], ms.inputs[2]); L(ms.outputs[0], out.inputs[0])

def su_mat(ad, renk, puruz=.05, dalga=.10, camur=False):
    m = bpy.data.materials.new(ad); m.use_nodes = True; nt = m.node_tree; N = nt.nodes.new; L = nt.links.new; b = nt.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*renk, 1); b.inputs['Roughness'].default_value = puruz; b.inputs['IOR'].default_value = 1.33
    tc = N('ShaderNodeTexCoord'); no = None
    for olc, det, g in (((.55, 1.5, 1), 3, 1.0), ((2.6, 7.5, 1), 4, .42)) if not camur else (((.34, .62, 1), 5, 1.0), ((1.5, 3.1, 1), 6, .5)):
        mp = N('ShaderNodeMapping'); mp.inputs['Scale'].default_value = olc; L(tc.outputs['Object'], mp.inputs[0])
        t = N('ShaderNodeTexNoise'); t.inputs['Scale'].default_value = 1; t.inputs['Detail'].default_value = det; t.inputs['Distortion'].default_value = .5 if camur else .25; L(mp.outputs[0], t.inputs['Vector'])
        bp = N('ShaderNodeBump'); bp.inputs['Strength'].default_value = g; bp.inputs['Distance'].default_value = dalga * (1 if g == 1 else .35); L(t.outputs['Fac'], bp.inputs['Height'])
        if no: L(no.outputs[0], bp.inputs['Normal'])
        no = bp
    L(no.outputs[0], b.inputs['Normal']); return m, nt, b, tc

def duz(x0, x1, y0, y1, z, m, nx=2, ny=2, f=None, ad='duz'):
    vs = [(x0 + (x1 - x0) * i / nx, y0 + (y1 - y0) * j / ny) for j in range(ny + 1) for i in range(nx + 1)]
    fs = [(j * (nx + 1) + i, j * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i) for j in range(ny) for i in range(nx)]
    me = bpy.data.meshes.new(ad); me.from_pydata([(x, y, f(x, y) if f else z) for x, y in vs], [], fs); me.update(); return link(me, m, ad)

def agaclar(): return [o for o in bpy.context.scene.collection.objects if o.type == 'MESH' and o.data.name.startswith('cam')]
def otsuz(f):
    """f(x, y) doğruysa oradaki ot yere batar"""
    v = bpy.data.objects['grass'].data.vertices
    for i in range(0, len(v), 6):
        if f(v[i].co.x, v[i].co.y):
            for k in range(6): v[i + k].co.z -= 9

def dere(H, fog, tur):
    ky = lambda x: 7.9 + .30 * math.sin(x * .62 + .6) + .55 * n1(x * .33, 2.2)                # yakın kıyı
    uz = lambda x: 18.6 + 1.0 * math.sin(x * .16 + 2) + 1.3 * n1(x * .17, 5.1)                # uzak kıyı
    ic = lambda x, y: min(y - ky(x), (uz(x) - y) * .8)                                        # kıyıdan suya uzaklık
    SU = -.11
    def yer(x, y, z):
        t = ic(x, y)
        if t < -.75: return max(z, SU + .06) if t > -4 else z
        k = yum((t + .75) / 1.5); return max(z, SU + .06) * (1 - k) + (SU - .35) * k
    for v in bpy.data.objects['arazi'].data.vertices: v.co.z = yer(v.co.x, v.co.y, v.co.z)
    for o in agaclar():
        if ic(o.location.x, o.location.y) > -.7: bpy.data.objects.remove(o)
    otsuz(lambda x, y: ic(x, y) > -.42 + .3 * n1(x * 2.1, y * 2.1, 3))
    m, *_ = su_mat('su', {'gun': (.010, .040, .045), 'aksam': (.020, .026, .030), 'gece': (.004, .010, .020)}[tur]); fog(m, 160); gok(tur, {'gun': 1.3, 'aksam': 1.1, 'gece': 1.1}[tur])
    duz(-60, 60, 5, 26, SU, m)
    # kum ve çakıl şeridi
    km = fog(mat('kum', [(.10, .075, .045), (.21, .165, .105), (.34, .28, .19)], 5, bump=.4, rand=0)); st = fog(mat('st', STONE, 5, bump=.6, rand=.35))
    ilk = lambda x, y: H(x, y)
    for a, b_, x0, nx in ((6.6, 9.4, 14, 1100), (16.4, 21.5, 24, 900)):
        def kz(x, y):
            t = ic(x, y); ka = -.55 + .42 * n1(x * 1.3, y * 1.9, 8) + .2 * n1(x * 5, y * 6, 2)
            return yer(x, y, ilk(x, y)) + (.014 if t > ka else -.05 - (ka - t) * .3)
        duz(-x0, x0, a, b_, 0, km, nx, 60, kz, 'kum')
    r = random.Random(4)
    for i in range(420):
        yk = r.random() < .72; x = r.uniform(-13, 13) if yk else r.uniform(-20, 20); t = r.gauss(-.05, .22); y = ky(x) + t if yk else uz(x) - t
        b = r.uniform(.022, .075) * (1 if yk else 1.7) * (2.1 if r.random() < .07 else 1)
        rock(st, (b * r.uniform(1, 1.5), b, b * .6), (x, y, max(SU, yer(x, y, ilk(x, y))) + b * .1), r.random() * 3, .2, 2)
    # saz öbekleri
    sz = fog(mat('g2', [(.045, .07, .014), (.12, .16, .035), (.27, .27, .09)] if tur != 'gece' else [(.04, .06, .02), (.10, .13, .04), (.2, .2, .08)], 9, bump=0, rand=0)); pts = []
    for yk, x, n in ((1, -10.4, 70), (1, -9.6, 40), (1, 2.9, 46), (1, 10.6, 80), (0, -15, 90), (0, -11, 60), (0, -3.5, 80), (0, 1.5, 50), (0, 7.5, 90), (0, 13, 80), (0, 17, 70)):
        for _ in range(n): q = x + r.gauss(0, .26 if yk else .7); pts.append((q, (ky(q) + r.uniform(-.12, .30)) if yk else (uz(q) - r.uniform(-.25, .35)), r.uniform(.55, 1)))
    o = blades(sz, pts, (.55, .95), .016)
    for v in o.data.vertices: v.co.z += SU - .03

def sel(H, fog, tur):
    """çamurlu sel: çayırı ve ormanın dibini kaplar; sürüklenen kütük, dal, köpük"""
    Z = lambda x, y: .42 + .10 * n1(x * .28, y * .5, 1) + .05 * n1(x * .8, y * 1.5, 4)
    m, nt, b, tc = su_mat('sel', (.115, .070, .036), .16, .30, True); N = nt.nodes.new; L = nt.links.new
    # köpük: akış yönünde uzayan damarlar
    mp = N('ShaderNodeMapping'); mp.inputs['Scale'].default_value = (.30, 1.5, 1); L(tc.outputs['Object'], mp.inputs[0]); t = N('ShaderNodeTexNoise'); t.inputs['Scale'].default_value = 1; t.inputs['Detail'].default_value = 9; t.inputs['Roughness'].default_value = .68; t.inputs['Distortion'].default_value = 1.3; L(mp.outputs[0], t.inputs['Vector'])
    c = ramp(nt, t.outputs['Fac'], [(.30, (.060, .036, .018)), (.46, (.120, .074, .038)), (.565, (.165, .108, .060)), (.60, (.46, .37, .26)), (.66, (.60, .52, .40))]); L(c, b.inputs['Base Color'])
    fog(m, 150); gok(tur, .8); duz(-60, 60, -3, 30, 0, m, 600, 400, Z, 'sel')
    otsuz(lambda x, y: True)
    r = random.Random(9); wd = fog(mat('wd', WOOD, 5, (3, 3, .7), .6, rand=.25)); st = fog(mat('g3', STRAW, 9, bump=0, rand=.2)); yp = fog(mat('g4', [(.03, .05, .012), (.07, .10, .03), (.12, .15, .05)], 9, bump=0, rand=.2))
    for i in range(26):
        y = 3.2 + 11 * r.random() ** 1.3; x = r.uniform(-1, 1) * (5.5 + y * .72); a = r.gauss(.1, .35); u = r.uniform(.35, 1.0) * (1 + y * .03); z = Z(x, y)
        log(wd, (x - math.cos(a) * u, y - math.sin(a) * u, z + r.uniform(-.03, .05)), (x + math.cos(a) * u, y + math.sin(a) * u, z + r.uniform(-.03, .07)), r.uniform(.035, .10), seg=10, rings=6)
    for q, n in ((st, 26), (yp, 30)):
        pts = []
        for i in range(n):
            y = 3 + 12 * r.random() ** 1.3; x = r.uniform(-1, 1) * (5.5 + y * .72)
            for _ in range(26): pts.append((x + r.gauss(0, .20), y + r.gauss(0, .09), r.uniform(.5, 1)))
        o = blades(q, pts, (.10, .26), .012)
        for v in o.data.vertices: v.co.z = v.co.z * .45 + Z(v.co.x, v.co.y) - .01

def dag(H, fog, tur):
    """uzakta yanan dağ: kartın solunda (x 0,27), ormanın üstünden yükselir"""
    YON, UZ = -.331, 62.0; cx, cy = YON * (UZ + 7.5), UZ; R, T = 17.0, 7.1
    # önünü aç: o yöndeki yüksek tepeler ve uzun ağaçlar
    ac = lambda x, y: yum(1.55 - abs(x / (y + 7.5) - YON) / .16)
    for v in bpy.data.objects['arazi'].data.vertices:
        k = ac(v.co.x, v.co.y) * yum((v.co.y - 24) / 14); v.co.z = v.co.z * (1 - k) + min(v.co.z, .6) * k
    for o in agaclar():
        x, y = o.location.x, o.location.y; k = ac(x, y)
        if k > .02:
            tepe = o.location.z + 2.3 * o.scale.z; sinir = 2.5 + (y + 7.5) * (.012 + .11 * (1 - k))
            if tepe > sinir and y > 30: bpy.data.objects.remove(o); continue
            if tepe > sinir: o.scale = [q * max(.45, (sinir - o.location.z) / (2.3 * o.scale.z)) for q in o.scale]
            if y > 24 and k > .3: o.location.z = min(o.location.z, .5)
    nr, na = 220, 520; vs, lv = [], []; kol = [(-1.62, .85, .055), (-1.30, .52, .035), (-1.98, .62, .040), (-.95, .40, .030), (-2.45, .36, .028), (-1.50, .30, .05)]
    for i in range(nr + 1):
        r = R * (i / nr) ** 1.15
        for k in range(na):
            a = math.tau * k / na - math.pi; ca, sa = math.cos(a), math.sin(a); u = r / R
            yar = noise.fractal(Vector((ca * 3.2, sa * 3.2, u * 1.6)), .8, 2.1, 6); ince = noise.fractal(Vector((ca * 9, sa * 9, u * 7)), .8, 2, 5)
            z = T * (1 - u) ** 1.55 + (yar * .9 + ince * .28) * yum(u * 6) * (1 - u) ** .5
            if r < 1.25: z = min(z, T * .86 - (1.25 - r) * .8 + yar * .15)
            isi = 0.0
            for ka, boy, gen in kol:
                sap = ka + .16 * n1(u * 9, ka * 7) + .07 * n1(u * 26, ka * 3, 5); df = abs((a - sap + math.pi) % math.tau - math.pi) * max(.10, u) / .10
                if u < boy: isi = max(isi, yum(1.25 - df / (gen * 6 * (.6 + 1.1 * u))) * yum((boy - u) * 5))
            if r < 1.25: isi = 1.0
            vs.append((cx + ca * r, cy + sa * r, z - .8)); lv.append(isi)
    fs = [(i * na + k, i * na + (k + 1) % na, (i + 1) * na + (k + 1) % na, (i + 1) * na + k) for i in range(nr) for k in range(na)]
    m = mat('kaya', [(.030, .026, .026), (.075, .062, .060), (.14, .115, .11)], 1.1, bump=.5, rand=0); nt = m.node_tree; N = nt.nodes.new; L = nt.links.new; b = nt.nodes['Principled BSDF']
    at = N('ShaderNodeAttribute'); at.attribute_name = 'lav'; L(ramp(nt, at.outputs['Fac'], [(.18, (0, 0, 0)), (.42, (.55, .045, .004)), (.72, (1, .20, .02)), (1, (1, .52, .12))]), b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = 3.6
    me = bpy.data.meshes.new('dag'); me.from_pydata(vs, [], fs); me.update(); q = me.attributes.new('lav', 'FLOAT', 'POINT'); q.data.foreach_set('value', lv); link(me, fog(m, 175), 'dag')
    e = bpy.data.lights.new('kor', 'POINT'); e.energy = 3600; e.color = (1, .33, .08); e.shadow_soft_size = 2; o = bpy.data.objects.new('kor', e); o.location = (cx, cy - 5, T + 1.0); bpy.context.scene.collection.objects.link(o)

EK = {'gun_su': [dere], 'aksam_su': [dere], 'gece_su': [dere], 'aksam_sel': [sel], 'gece_dag': [dag, dere], 'aksam_dag': [dag]}[IS]
manzara(TUR, IS, (EN, round(EN * 380 / 1200)), ek=lambda H, fog, tur: [f(H, fog, tur) for f in EK])
