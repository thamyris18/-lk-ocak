"""Kodla çizilen yapıların yerine Blender'da modellenip ışıklandırılan resimler.
Çalıştır: python yapilar.py <çıktı klasörü> <iş> [örnek]   (pip install bpy; işler JOBS sözlüğünde)
Ölçek: 1 birim = 1 kare; izometrik kamera (yükseklik 30°, dönüş 45°) 64×32'lik kareye birebir oturur. K=4 piksel/oyun birimi."""
import bpy, os, sys, math, random
from mathutils import Vector, Matrix, noise
OUT, JOB = sys.argv[1], sys.argv[2]
SAMP = int(sys.argv[3]) if len(sys.argv) > 3 else 96
K = int(os.environ.get('CZ', 4))      # piksel/birim; oyun sayfaları için CZ=8 (tools/yeniden.py yerine koyar)
UPB = 64 / math.sqrt(2)      # 1 karelik kenar → oyun birimi

def reset(seed=1):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    random.seed(seed)
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    s.cycles.samples = SAMP
    s.cycles.use_denoising = True
    s.render.film_transparent = True
    s.view_settings.view_transform = 'Standard'
    s.render.image_settings.file_format = 'PNG'
    s.render.image_settings.color_mode = 'RGBA'
    w = bpy.data.worlds.new('w'); s.world = w; w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (0.62, 0.72, 0.9, 1)
    w.node_tree.nodes['Background'].inputs[1].default_value = 0.62
    d = bpy.data.lights.new('sun', 'SUN'); d.energy = 3.6; d.angle = 0.06; d.color = (1, 0.93, 0.8)
    o = bpy.data.objects.new('sun', d); s.collection.objects.link(o)
    # güneş ekranın sol üstünden, bakanın arkasından gelir (öbür resimlerle aynı)
    o.rotation_euler = Vector((-0.15, 1.0, -1.25)).to_track_quat('-Z', 'Y').to_euler()

def render(name, w, h, up):
    """w,h: oyun birimi; up: ayak noktasının altta kalan payı"""
    s = bpy.context.scene
    c = bpy.data.cameras.new('c'); c.type = 'ORTHO'; c.clip_end = 100
    o = bpy.data.objects.new('c', c); s.collection.objects.link(o); s.camera = o
    el = math.radians(30)
    dr = Vector((math.cos(el) * math.sqrt(.5), -math.cos(el) * math.sqrt(.5), math.sin(el)))
    o.rotation_euler = dr.to_track_quat('Z', 'Y').to_euler()
    upv = o.rotation_euler.to_matrix() @ Vector((0, 1, 0))
    o.location = dr * 20 + upv * ((h / 2 - up) / UPB)
    c.ortho_scale = max(w, h) / UPB
    s.render.resolution_x = int(w * K); s.render.resolution_y = int(h * K); s.render.resolution_percentage = 100
    s.render.filepath = f'{OUT}/{name}.png'
    bpy.ops.render.render(write_still=True)
    if K != 4: open(f'{OUT}/{name}.txt', 'w').write(f'{w} {h} {up} {K}')      # tools/yeniden.py yerini bundan bulur
    bpy.data.objects.remove(o)

# ---------------- malzemeler ----------------
def ramp(nt, fac, stops):
    r = nt.nodes.new('ShaderNodeValToRGB'); e = r.color_ramp.elements
    while len(e) < len(stops): e.new(0.5)
    for q, (p, c) in zip(e, stops): q.position = p; q.color = (*c, 1)
    nt.links.new(fac, r.inputs[0]); return r.outputs[0]

# malzemenin türü (ince ayrıntısını belirler); adı başka anlamda kullanılan yerde tur= ile verilir
TUR = {'st': 'tas', 'st2': 'tas', 'peb': 'tas', 's2': 'tas', 'wd': 'ahsap', 'dl': 'ahsap', 'kp': 'kerpic', 'dirt': 'toprak', 'to': 'toprak',
       'h1': 'deri', 'h2': 'deri', 'hd': 'deri', 'fur': 'kurk', 'fr': 'kurk', 'bk': 'kabuk', 'cl': 'comlek', 'dr': 'toprak', 'kl': 'kerpic',
       'red': 'kumas', 'cr': 'kumas', 'km': 'kumas', 'k2': 'kumas', 'tb': 'tahta', 'kt': 'kar'}

def ayrinti(nt, tur, co, uv, col, snow, uz=(1, 1, 1)):
    """ince ayrıntı: (renk, yükseklik) — düz ve plastik görünmesin diye türe göre çatlak, damar, leke, dokuma"""
    L = nt.links.new; N = nt.nodes.new
    def olc(v, s):
        m = N('ShaderNodeVectorMath'); m.operation = 'MULTIPLY'; L(v, m.inputs[0]); m.inputs[1].default_value = s; return m.outputs[0]
    def gur(v, sc=1.0, de=4, ro=.6, di=0.0):
        q = N('ShaderNodeTexNoise'); q.inputs['Scale'].default_value = sc; q.inputs['Detail'].default_value = de; q.inputs['Roughness'].default_value = ro; q.inputs['Distortion'].default_value = di; L(v, q.inputs['Vector']); return q.outputs['Fac']
    def ara(f, a, b, c, d):
        q = N('ShaderNodeMapRange'); L(f, q.inputs[0]); q.inputs['From Min'].default_value = a; q.inputs['From Max'].default_value = b; q.inputs['To Min'].default_value = c; q.inputs['To Max'].default_value = d; return q.outputs[0]
    def mt(op, a, b):
        q = N('ShaderNodeMath'); q.operation = op
        for i, x in enumerate((a, b)):
            if isinstance(x, (int, float)): q.inputs[i].default_value = x
            else: L(x, q.inputs[i])
        return q.outputs[0]
    def carp(c, f):
        q = N('ShaderNodeMixRGB'); q.blend_type = 'MULTIPLY'; q.inputs[0].default_value = 1; L(c, q.inputs[1]); g = N('ShaderNodeCombineColor')
        for i in range(3): L(f, g.inputs[i])
        L(g.outputs[0], q.inputs[2]); return q.outputs[0]
    def kat(c, f, renk):
        q = N('ShaderNodeMixRGB'); L(f, q.inputs[0]); L(c, q.inputs[1]); q.inputs[2].default_value = (*renk, 1); return q.outputs[0]
    def catlak(sc, en, lo, hi):
        """gürültüyle eğrilmiş ince çatlaklar: 0 çatlağın içi, 1 düz yer"""
        dn = N('ShaderNodeTexNoise'); dn.inputs['Scale'].default_value = sc * 1.7; dn.inputs['Detail'].default_value = 4; L(co, dn.inputs['Vector'])
        q = N('ShaderNodeVectorMath'); q.operation = 'MULTIPLY_ADD'; L(dn.outputs['Color'], q.inputs[0]); q.inputs[1].default_value = (.9 / sc,) * 3; L(co, q.inputs[2])
        vo = N('ShaderNodeTexVoronoi'); vo.feature = 'DISTANCE_TO_EDGE'; vo.inputs['Scale'].default_value = sc; L(q.outputs[0], vo.inputs['Vector'])
        return mt('MAXIMUM', ara(vo.outputs['Distance'], 0, en, 0, 1), ara(gur(co, sc * .55, 3), lo, hi, 1, 0))
    ince = gur(co, 62, 3, .65); h = ince; c = col
    if tur == 'tas':
        k = catlak(5.5, .030, .47, .56); c = carp(c, ara(k, 0, 1, .40, 1)); c = carp(c, ara(ince, .30, .70, .74, 1.24)); c = carp(c, ara(gur(co, 17, 4, .7), .34, .66, .80, 1.18))
        if not snow: c = kat(c, ara(gur(co, 13, 6, .75), .60, .68, 0, .50), (.36, .37, .28)); c = kat(c, ara(gur(olc(co, (1, 1.1, .9)), 9.3, 6, .75), .63, .70, 0, .42), (.34, .23, .08))
        h = mt('ADD', mt('MULTIPLY', k, 1.6), ince)
    elif tur == 'kerpic':
        k = catlak(5.2, .026, .44, .55); c = carp(c, ara(k, 0, 1, .46, 1)); c = carp(c, ara(ince, .30, .70, .80, 1.18)); ya = gur(olc(co, (13, 13, 1.3)), 1, 4, .6, .4); c = carp(c, ara(ya, .32, .68, .74, 1.16))
        sa = ara(gur(olc(co, (11, 11, 74)), 1, 2, .5, 1.2), .635, .70, 0, .62); c = kat(c, sa, (.74, .55, .28)); el = gur(olc(co, (3, 3, 10)), 1, 3, .5, .8)
        h = mt('ADD', mt('ADD', mt('MULTIPLY', k, 1.3), mt('MULTIPLY', el, 2.6)), mt('ADD', ince, mt('MULTIPLY', sa, .8)))
    elif tur in ('ahsap', 'kabuk', 'tahta'):
        v1, v2 = (olc(uv, (74, 5.5, 1)), olc(uv, (30, 2.2, 1))) if tur != 'tahta' else (olc(co, tuple(66 if q > 1 else 5 for q in uz)), olc(co, tuple(27 if q > 1 else 2 for q in uz)))
        d = gur(v1, 1, 4, .62, .35); c = carp(c, ara(d, .33, .67, .52 if tur == 'kabuk' else .64, 1.44)); y = ara(gur(v2, 1, 3, .55, .5), .40, .455, 0, 1); c = carp(c, ara(y, 0, 1, .54, 1.04)); c = carp(c, ara(ince, .3, .7, .90, 1.12))
        h = mt('ADD', mt('MULTIPLY', d, 1.6), mt('MULTIPLY', y, 1.0))
    elif tur == 'deri':
        ke = N('ShaderNodeAttribute'); ke.attribute_name = 'kenar'; c = carp(c, ara(mt('ADD', ke.outputs['Fac'], mt('MULTIPLY', gur(co, 26, 4, .7), .5)), 1.0, 1.36, 1, .42))   # postun tüylü, koyu kenarı
        c = carp(c, ara(ince, .30, .70, .84, 1.14)); le = gur(co, 5.2, 5, .62, .6); c = carp(c, ara(le, .55, .66, 1, .60)); ki = gur(co, 15, 4, .55, 1.6); c = carp(c, ara(ki, .36, .62, .84, 1.08)); h = mt('ADD', ince, mt('MULTIPLY', ki, 2.4))
    elif tur == 'kurk':
        d = gur(olc(co, (95, 95, 17)), 1, 4, .65, .8); c = carp(c, ara(d, .32, .68, .52, 1.38)); c = carp(c, ara(gur(co, 7, 4, .6), .4, .64, .78, 1.12)); h = mt('MULTIPLY', d, 3.0)
    elif tur == 'kar':
        k = gur(co, 24, 4, .6); c = carp(c, ara(k, .3, .7, .92, 1.04)); h = mt('MULTIPLY', k, 1.6)
    elif tur == 'kumas':
        w = []
        for yon in 'XYZ':
            q = N('ShaderNodeTexWave'); q.bands_direction = yon; q.inputs['Scale'].default_value = 34; q.inputs['Distortion'].default_value = 1.3; q.inputs['Detail'].default_value = 1; L(co, q.inputs['Vector']); w.append(q.outputs['Fac'])
        d = mt('ADD', mt('ADD', w[0], w[1]), w[2]); c = carp(c, ara(d, .6, 2.4, .89, 1.08)); ki = gur(olc(co, (10, 10, 2.1)), 1, 4, .55, .7); c = carp(c, ara(ki, .34, .64, .72, 1.12)); c = carp(c, ara(gur(co, 6, 5, .7), .56, .70, 1, .66))
        h = mt('ADD', mt('MULTIPLY', d, .22), mt('MULTIPLY', ki, 4.0))
    elif tur == 'toprak':
        c = carp(c, ara(ince, .30, .70, .66, 1.32)); t_ = ara(gur(co, 31, 3, .7), .62, .66, 0, .70); c = kat(c, t_, (.30, .25, .18)); h = mt('ADD', ince, mt('MULTIPLY', t_, 1.4))
    elif tur == 'comlek':
        hl = gur(olc(co, (2, 2, 52)), 1, 2, .5); c = carp(c, ara(hl, .35, .65, .84, 1.12)); c = carp(c, ara(gur(co, 5, 4, .6), .52, .68, 1, .62)); c = carp(c, ara(ince, .3, .7, .92, 1.08)); h = mt('MULTIPLY', hl, 1.2)
    else: c = carp(c, ara(ince, .30, .70, .90, 1.10))
    return c, h

def mat(name, cols, scale=6, stretch=(1, 1, 1), bump=0.35, moss=0.0, snow=False, rand=0.25, rough=0.9, pit=0.0, tur=None, kurum=None):
    """tur: ince ayrıntı türü (yoksa ada göre); kurum: [(x, y, z, yarıçap)] isle kararan yerler"""
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; L = nt.links.new; N = nt.nodes.new; tur = tur or TUR.get(name)
    b = nt.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = rough
    b.inputs['Specular IOR Level'].default_value = 0.2
    tc = N('ShaderNodeTexCoord'); mp = N('ShaderNodeMapping'); mp.inputs['Scale'].default_value = stretch
    oi = N('ShaderNodeObjectInfo')
    ad = N('ShaderNodeVectorMath'); L(tc.outputs['Object'], ad.inputs[0])
    sc = N('ShaderNodeVectorMath'); sc.operation = 'SCALE'; sc.inputs[0].default_value = (17, 31, 7); L(oi.outputs['Random'], sc.inputs['Scale'])
    L(sc.outputs[0], ad.inputs[1]); L(ad.outputs[0], mp.inputs[0])
    n = N('ShaderNodeTexNoise'); n.inputs['Scale'].default_value = scale; n.inputs['Detail'].default_value = 9; n.inputs['Roughness'].default_value = 0.68
    L(mp.outputs[0], n.inputs['Vector'])
    col = ramp(nt, n.outputs['Fac'], [(0.3 + 0.4 * i / max(1, len(cols) - 1), c) for i, c in enumerate(cols)])
    if pit:
        vo = N('ShaderNodeTexNoise'); vo.inputs['Scale'].default_value = scale * 7; vo.inputs['Detail'].default_value = 8; vo.inputs['Roughness'].default_value = 0.8; L(mp.outputs[0], vo.inputs['Vector'])
        pc = ramp(nt, vo.outputs['Fac'], [(0.36, (0.35, 0.34, 0.3)), (0.5, (0.95, 0.95, 0.93)), (0.68, (1.35, 1.33, 1.25))])
        pm = N('ShaderNodeMixRGB'); pm.blend_type = 'MULTIPLY'; pm.inputs[0].default_value = pit; L(col, pm.inputs[1]); L(pc, pm.inputs[2]); col = pm.outputs[0]
    kaba = None
    if bump and tur != 'yok': col, kaba = ayrinti(nt, tur, ad.outputs[0], tc.outputs['UV'], col, snow, stretch)
    for x0, y0, z0, r0 in kurum or ():
        q = N('ShaderNodeVectorMath'); q.operation = 'DISTANCE'; L(tc.outputs['Object'], q.inputs[0]); q.inputs[1].default_value = (x0, y0, z0)
        z = N('ShaderNodeMath'); z.operation = 'MULTIPLY_ADD'; L(n.outputs['Fac'], z.inputs[0]); z.inputs[1].default_value = r0 * 1.1; L(q.outputs['Value'], z.inputs[2])
        r = N('ShaderNodeMapRange'); L(z.outputs[0], r.inputs[0]); r.inputs['From Min'].default_value = r0 * .8; r.inputs['From Max'].default_value = r0 * 1.9; r.inputs['To Min'].default_value = .84; r.inputs['To Max'].default_value = 0
        x = N('ShaderNodeMixRGB'); L(r.outputs[0], x.inputs[0]); L(col, x.inputs[1]); x.inputs[2].default_value = (.030, .021, .015, 1); col = x.outputs[0]
    # parça parça açık/koyu
    hs = N('ShaderNodeHueSaturation'); mr = N('ShaderNodeMapRange'); L(oi.outputs['Random'], mr.inputs[0])
    mr.inputs['To Min'].default_value = 1 - rand; mr.inputs['To Max'].default_value = 1 + rand
    L(mr.outputs[0], hs.inputs['Value']); L(col, hs.inputs['Color']); col = hs.outputs[0]
    # çukurlar koyu
    ao = N('ShaderNodeAmbientOcclusion'); ao.inputs['Distance'].default_value = 0.12; ao.samples = 6
    ar = ramp(nt, ao.outputs['AO'], [(0.25, (0.28, 0.24, 0.22)), (0.95, (1, 1, 1))])
    mx = N('ShaderNodeMixRGB'); mx.blend_type = 'MULTIPLY'; mx.inputs[0].default_value = 0.9; L(col, mx.inputs[1]); L(ar, mx.inputs[2]); col = mx.outputs[0]
    kr = snow if isinstance(snow, dict) else {}                  # kar örtüsünün ayarı: olcek leke boyu, lo-hi eşik, amt dalgalanma
    ge = N('ShaderNodeNewGeometry'); sx = N('ShaderNodeSeparateXYZ'); L(ge.outputs['Normal'], sx.inputs[0])
    n2 = N('ShaderNodeTexNoise'); n2.inputs['Scale'].default_value = kr.get('olcek', 5); n2.inputs['Detail'].default_value = 6; L(ge.outputs['Position'], n2.inputs['Vector'])
    def cover(col, color, lo, hi, amt):
        s_ = N('ShaderNodeMath'); s_.operation = 'ADD'; L(sx.outputs['Z'], s_.inputs[0])
        t = N('ShaderNodeMath'); t.operation = 'MULTIPLY_ADD'; L(n2.outputs['Fac'], t.inputs[0]); t.inputs[1].default_value = amt; t.inputs[2].default_value = -amt / 2
        L(t.outputs[0], s_.inputs[1])
        f = N('ShaderNodeMapRange'); f.inputs['From Min'].default_value = lo; f.inputs['From Max'].default_value = hi; L(s_.outputs[0], f.inputs[0])
        q = N('ShaderNodeMixRGB'); L(f.outputs[0], q.inputs[0]); L(col, q.inputs[1]); q.inputs[2].default_value = (*color, 1)
        if amt > 2:                                              # yosun: ince, açıklı koyulu doku
            n3 = N('ShaderNodeTexNoise'); n3.inputs['Scale'].default_value = 58; n3.inputs['Detail'].default_value = 4; n3.inputs['Roughness'].default_value = .75; L(ge.outputs['Position'], n3.inputs['Vector'])
            L(ramp(nt, n3.outputs['Fac'], [(.30, tuple(c * .38 for c in color)), (.52, tuple(c * .95 for c in color)), (.72, (color[0] * 1.9, color[1] * 1.55, color[2] * 1.7))]), q.inputs[2])
        return q.outputs[0]
    if moss: col = cover(col, (0.075, 0.105, 0.018), 1.0 - moss * .5, 1.25 - moss * .5, 2.6)
    if snow: col = cover(col, (0.6, 0.66, 0.76), kr.get('lo', .42), kr.get('hi', .6), kr.get('amt', .9))
    L(col, b.inputs['Base Color'])
    bp = N('ShaderNodeBump'); bp.inputs['Strength'].default_value = bump; bp.inputs['Distance'].default_value = 0.03
    L(n.outputs['Fac'], bp.inputs['Height'])
    if kaba:
        b2 = N('ShaderNodeBump'); b2.inputs['Strength'].default_value = min(1, .35 + bump * .6); b2.inputs['Distance'].default_value = .007; L(kaba, b2.inputs['Height']); L(bp.outputs[0], b2.inputs['Normal']); bp = b2
    L(bp.outputs[0], b.inputs['Normal'])
    return m

STONE = [(0.045, 0.043, 0.036), (0.13, 0.125, 0.105), (0.25, 0.24, 0.205), (0.37, 0.355, 0.31)]
WOOD = [(0.045, 0.028, 0.014), (0.16, 0.1, 0.05), (0.29, 0.195, 0.105), (0.42, 0.3, 0.175)]
STRAW = [(0.22, 0.13, 0.045), (0.46, 0.31, 0.12), (0.62, 0.45, 0.2)]
SAZ_KAR = {'olcek': 16, 'lo': .05, 'hi': .32, 'amt': 1.5}      # dik saz çatının karı: alacalı değil, eşit
DIRT = [(0.07, 0.045, 0.025), (0.15, 0.1, 0.058), (0.22, 0.155, 0.092)]
ROPE = [(0.28, 0.18, 0.08), (0.5, 0.36, 0.18)]
SAND = [(0.13, 0.1, 0.07), (0.27, 0.215, 0.155), (0.42, 0.345, 0.25), (0.5, 0.42, 0.32)]

# ---------------- parçalar ----------------
def link(me, m, name='o', smooth=True):
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    if m: me.materials.append(m)
    if smooth:
        for p in me.polygons: p.use_smooth = True
    return o

def rock(m, size, loc, rot=0.0, rough=0.12, sub=4, boxy=0.0, taper=0.0, tilt=(0, 0), seed=None, bury=0.0):
    """gürültüyle kabartılmış taş; boxy 1'e yaklaştıkça yontulmuş blok"""
    import bmesh
    bm = bmesh.new()
    if boxy > 0: bmesh.ops.create_cube(bm, size=2); bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=14, use_grid_fill=True)
    else: bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
    sd = Vector((random.random() * 90, random.random() * 90, random.random() * 90)) if seed is None else Vector((seed, 1, 2))
    for v in bm.verts:
        p = v.co.copy()
        if boxy > 0:
            sp = p.normalized() * 1.18; c = max(abs(p.x), abs(p.y), abs(p.z))
            p = p.lerp(sp, 1 - boxy)
        k = noise.fractal(p * 1.3 + sd, 0.9, 2.1, 5) * rough + noise.noise(p * 0.7 + sd) * rough * 1.3
        p += p.normalized() * k
        z01 = (p.z + 1) / 2
        t = 1 - taper * max(0, z01)
        v.co = Vector((p.x * size[0] * t, p.y * size[1] * t, p.z * size[2]))
    me = bpy.data.meshes.new('r'); bm.to_mesh(me); bm.free()
    o = link(me, m, 'rock')
    o.rotation_euler = (tilt[0], tilt[1], rot); o.location = Vector(loc) + Vector((0, 0, size[2] * (1 - bury)))
    return o

def log(m, a, b, r, r2=None, wob=0.12, seg=18, rings=14, bk=0.9):
    a, b = Vector(a), Vector(b); r2 = r if r2 is None else r2
    d = b - a; q = d.to_track_quat('Z', 'Y').to_matrix(); sd = Vector((random.random() * 50,) * 3)
    vs, fs = [], []
    for i in range(rings + 1):
        t = i / rings; rr = r + (r2 - r) * t
        bend = Vector((noise.noise(Vector((t * 2, 0, 0)) + sd), noise.noise(Vector((0, t * 2, 5)) + sd), 0)) * r * bk * math.sin(t * math.pi)
        for s in range(seg):
            an = math.tau * s / seg
            c = Vector((math.cos(an), math.sin(an), 0))
            k = 1 + wob * noise.noise(Vector((c.x * 1.6, c.y * 1.6, t * d.length * 5)) + sd)
            vs.append(a + d * t + q @ (c * rr * k + bend))
    for i in range(rings):
        for s in range(seg):
            fs.append((i * seg + s, i * seg + (s + 1) % seg, (i + 1) * seg + (s + 1) % seg, (i + 1) * seg + s))
    me = bpy.data.meshes.new('l'); me.from_pydata(vs, [], fs + [tuple(range(seg))[::-1], tuple(range(rings * seg, (rings + 1) * seg))]); me.update()
    uv = me.uv_layers.new(name='uv').data; k0 = (abs(a.x) * 137 + abs(a.y) * 73 + abs(b.z) * 31) % 40; ce = math.tau * (r + r2) / 2; le = d.length      # damar kütüğün boyunca uzar
    for p in me.polygons:
        for li in p.loop_indices:
            v = me.loops[li].vertex_index; s = v % seg; s = seg if len(p.vertices) == 4 and s == 0 and p.index % seg == seg - 1 else s; uv[li].uv = (k0 + s / seg * ce, k0 + v // seg / rings * le) if len(p.vertices) == 4 else (k0 + .3 * s / seg * ce, k0)
    return link(me, m, 'log')

def rope(m, p, axis, r, n=4, th=0.011):
    ax = Vector(axis).normalized()
    for i in range(n):
        bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=th, major_segments=24, minor_segments=6, location=Vector(p) + ax * (i - (n - 1) / 2) * th * 1.9,
            rotation=(ax + Vector((random.uniform(-.12, .12), random.uniform(-.12, .12), 0))).to_track_quat('Z', 'Y').to_euler())
        o = bpy.context.object; o.data.materials.append(m)
        for f in o.data.polygons: f.use_smooth = True

def blades(m, pts, h=(0.05, 0.11), w=0.0055, n=1):
    vs, fs = [], []
    for (x, y, k) in pts:
        for _ in range(n):
            an = random.random() * math.tau; le = random.uniform(*h) * k; lean = random.uniform(0.15, 0.75) * le
            dx, dy = math.cos(an), math.sin(an); sx, sy = -math.sin(an + random.uniform(-1, 1)) * w, math.cos(an) * w
            b = len(vs)
            for t in (0, 0.5, 1):
                cx, cy, cz = x + dx * lean * t * t, y + dy * lean * t * t, le * (t - 0.22 * t * t)
                ww = (1, 0.8, 0.12)[int(t * 2)]
                vs += [(cx - sx * ww, cy - sy * ww, cz), (cx + sx * ww, cy + sy * ww, cz)]
            fs += [(b, b + 1, b + 3, b + 2), (b + 2, b + 3, b + 5, b + 4)]
    me = bpy.data.meshes.new('g'); me.from_pydata(vs, [], fs); me.update(); return link(me, m, 'grass', False)

def base(R, snow, grass=900, peb=9, seed=3):
    """dibinde dağınık kenarlı toprak, ot ve çakıl (öbür binaların tabanı gibi)"""
    vs, fs, n = [(0, 0, 0.012)], [], 72
    for i in range(n):
        a = math.tau * i / n; r = R * (1 + 0.13 * noise.noise(Vector((math.cos(a) * 2.2, math.sin(a) * 2.2, seed))) + 0.04 * noise.noise(Vector((math.cos(a) * 9, math.sin(a) * 9, seed))))
        vs.append((math.cos(a) * r, math.sin(a) * r, 0))
    for i in range(n): fs.append((0, 1 + i, 1 + (i + 1) % n))
    me = bpy.data.meshes.new('b'); me.from_pydata(vs, [], fs); me.update()
    link(me, mat('dirt', DIRT, 9, bump=0.6, snow=snow, rand=0), 'base')
    pts = []
    for _ in range(grass):
        a = random.random() * math.tau; r = R * (random.uniform(0.72, 1.06)); pts.append((math.cos(a) * r, math.sin(a) * r, random.uniform(.5, 1)))
    gc = [(0.05, 0.075, 0.012), (0.13, 0.17, 0.03), (0.25, 0.25, 0.07)] if not snow else [(0.3, 0.3, 0.25), (0.55, 0.57, 0.55)]
    blades(mat('gr', gc, 14, bump=0, rand=0), pts)
    st = mat('peb', STONE, 9, snow=snow, moss=0.25)
    for i in range(peb):
        a = math.tau * (i + random.uniform(-.3, .3)) / peb; r = R * random.uniform(0.86, 1.0); z = random.uniform(.028, .06)
        rock(st, (z * 1.25, z, z * .8), (math.cos(a) * r, math.sin(a) * r, 0), random.random() * 6, 0.12, 3, bury=0.25)

def thatch(m, quad_fn, rows, per, le, w=0.007, lift=0.03):
    """saz örtü: eğimden aşağı yatan binlerce sap"""
    vs, fs = [], []
    for r in range(rows):
        t0 = 1 - r / rows           # alttan başla
        for q in range(per):
            u = random.random(); t = t0 + random.uniform(-0.05, 0.03)
            p, dn, nr = quad_fn(u, max(0, min(1, t)))
            s = dn.cross(nr).normalized(); dv = (dn + s * random.uniform(-.13, .13)).normalized()
            l = le * random.uniform(.75, 1.15); ww = w * random.uniform(.7, 1.3)
            up = nr * (lift * random.uniform(.5, 1.3))
            b = len(vs); a0 = p - dv * l * .5 + nr * 0.008; a1 = p + dv * l * .5 + up
            vs += [a0 - s * ww, a0 + s * ww, a1 + s * ww * .8, a1 - s * ww * .8, a1 + nr * ww, a0 + nr * ww]
            fs += [(b, b + 5, b + 4, b + 3), (b + 5, b + 1, b + 2, b + 4)]
    me = bpy.data.meshes.new('t'); me.from_pydata(vs, [], fs); me.update(); return link(me, m, 'thatch', False)

# ---------------- işler ----------------
def anit(snow, part=3):
    reset(11)
    st = mat('st', STONE, 3.6, bump=1.0, moss=0.36, snow=snow, rand=0.16, pit=0.85)
    base(0.88, snow, 1500, 13)
    n = 10; R = 0.66
    ups = []
    for i in range(n):
        a = math.tau * (i + .5) / n + 0.05; h = 0.30 + 0.05 * random.uniform(-1, 1)
        if i in (6,): h *= .55
        x, y = math.cos(a) * R, math.sin(a) * R; ups.append((a, x, y, h))
        t = (random.uniform(-.05, .05), random.uniform(-.05, .05))
        if part == 1 and i % 3 == 1: continue
        rock(st, (0.062, 0.115, h), (x, y, -0.02), a, 0.075, boxy=0.72, taper=0.12, tilt=t)
    if part >= 2:
        # halkanın üst taşları (arka yarıda)
        for i in (1, 2, 3, 8, 9) if part == 3 else (2, 3):
            a = (ups[i][0] + ups[(i + 1) % n][0]) / 2 + (math.pi if (i + 1) % n < i else 0)
            r = R * math.cos(math.pi / n); hh = 2 * min(ups[i][3], ups[(i + 1) % n][3])
            rock(st, (0.075, 0.235, 0.05), (math.cos(a) * r, math.sin(a) * r, hh - 0.045), a, 0.07, boxy=0.78)
        # ortadaki büyük üçlü kapı (kameraya dönük)
        dv = Vector((math.sqrt(.5), math.sqrt(.5), 0)); f = math.pi / 4
        for s in (-1, 1):
            p = dv * 0.225 * s
            rock(st, (0.115, 0.085, 0.53 + s * .01), (p.x, p.y, -0.03), f, 0.07, boxy=0.72, taper=0.14)
        if part == 3: rock(st, (0.40, 0.105, 0.075), (0, 0, 1.0), f, 0.06, boxy=0.8)
    else:
        rock(st, (0.3, 0.09, 0.07), (0.1, -0.1, 0), 0.4, 0.06, boxy=0.8)
    if part == 3: rock(st, (0.15, 0.1, 0.045), (0.24, -0.24, 0), math.pi / 4, 0.08, boxy=0.7)
    render(f'b_anit{"" if part == 3 else "_p%d" % part}' + ('_snow' if snow else ''), 96, 84, 24)

def kule(snow, part):
    reset(5)
    wd = mat('wd', WOOD, 5, (3.2, 3.2, .7), 0.6, snow=snow, rand=0.2); rp = mat('rp', ROPE, 30, snow=False, rand=.1)
    H, a, t = 1.02, 0.36, 0.25
    front = part == 'f'
    C = [(-1, -1), (1, -1), (1, 1), (-1, 1)]     # (1,-1) kameraya en yakın köşe
    L = lambda c, z: Vector((c[0] * (a + (t - a) * z / H), c[1] * (a + (t - a) * z / H), z))
    hd = 0.33                                      # tabliye yarı kenarı
    if not front:
        base(0.62, snow, 900, 8, 8)
        for c in C: log(wd, L(c, -.03), L(c, H), 0.042, 0.034)
        for z0 in (0.12, 0.56):
            for i in range(4):
                c, d = C[i], C[(i + 1) % 4]
                log(wd, L(c, z0), L(d, z0 + .36), 0.02); log(wd, L(d, z0), L(c, z0 + .36), 0.02)
                if z0 > .5:
                    log(wd, L(c, 0.52) + (L(c, .52) - L(d, .52)) * .08, L(d, .52) + (L(d, .52) - L(c, .52)) * .08, 0.026)
        for c in C:
            rope(rp, L(c, .52), (0, 0, 1), 0.052, 5); rope(rp, L(c, H - .06), (0, 0, 1), 0.048, 5)
        if part != 's':
            # döşeme
            for i in range(11):
                x = -hd + 2 * hd * i / 10
                log(wd, (x, -hd - random.uniform(0, .03), H), (x, hd + random.uniform(0, .03), H), 0.034, wob=.08)
            for s in (-1, 1): log(wd, (-hd - .05, s * .26, H - .045), (hd + .05, s * .26, H - .045), 0.03)
            # merdiven: sol ön yüzde
            for s in (-1, 1): log(wd, (-.02 + s * .085, -hd - .25, 0), (-.02 + s * .075, -hd - .02, H + .12), 0.02)
            for i in range(8):
                z = .1 + i * .125; y = -hd - .25 + .23 * z / (H + .12)
                log(wd, (-.13, y, z), (.09, y, z), 0.0135)
            # arka direkler ve korkuluk
            for c in ((-1, 1), (-1, -1), (1, 1)): log(wd, (c[0] * hd * .93, c[1] * hd * .93, H - .05), (c[0] * hd * .93, c[1] * hd * .93, H + .60), 0.026)
            for z in (.13, .25):
                log(wd, (-hd, hd * .95, H + z), (hd, hd * .95, H + z), 0.019); log(wd, (-hd * .95, -hd, H + z), (-hd * .95, hd, H + z), 0.019)
    else:
        log(wd, (hd * .93, -hd * .93, H - .05), (hd * .93, -hd * .93, H + .60), 0.028)
        for z in (.13, .25):
            log(wd, (hd * .95, -hd - .04, H + z), (hd * .95, hd + .04, H + z), 0.02)
            log(wd, (-hd - .04, -hd * .95, H + z), (hd + .04, -hd * .95, H + z), 0.02)
        for c in ((1, -1),): rope(rp, (c[0] * hd * .93, c[1] * hd * .93, H + .25), (0, 0, 1), 0.036, 4)
        # saz çatı (dört yüzlü)
        st = mat('sz', STRAW, 9, (1, 1, 1), 0.2, snow=snow and SAZ_KAR, rand=0)
        A = Vector((0, 0, H + .98)); e = .47; zb = H + .52
        P = [Vector((c[0] * e, c[1] * e, zb)) for c in C]
        me = bpy.data.meshes.new('rf'); me.from_pydata([*P, A], [], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)]); link(me, st, 'rf', False)
        for i in range(4):
            p, q = P[i], P[(i + 1) % 4]; nr = (q - p).cross(A - p).normalized()
            def fn(u, t, p=p, q=q, nr=nr): e0 = p.lerp(q, u); return A.lerp(e0, t), (e0 - A).normalized(), nr
            thatch(st, fn, 9, 420, .17)
        for c, p in zip(C, P): log(wd, A + Vector((0, 0, -.01)) - (p - A) * .10, A.lerp(p, 1.03) + Vector((0, 0, .02)), 0.016)
        rope(rp, A + Vector((0, 0, .0)), (0, 0, 1), 0.04, 5)
    render({'b': 'b_tower', 'f': 'b_tower_f', 's': 's_tower'}[part] + ('_snow' if snow else ''), 72, 112, 24)

def yol(i, snow):
    """yassı taş döşeli yol karesi; dikişsiz olsun diye taşlar kareden biraz taşar, kenarı paketleyici yumuşatır"""
    reset(100 + i)
    st = mat('ys', SAND, 5, bump=0.6, snow=False, rand=.2, pit=.6)
    d = mat('yd', DIRT if not snow else [(.2, .18, .17), (.42, .43, .46), (.52, .56, .64)], 7, bump=.7, rand=0)
    bpy.ops.mesh.primitive_plane_add(size=2.6); bpy.context.object.data.materials.append(d)
    pts = []
    for _ in range(4000):
        r = random.uniform(.09, .17) if _ < 1500 else (random.uniform(.05, .09) if _ < 3000 else random.uniform(.025, .045))
        x, y = random.uniform(-.95, .95), random.uniform(-.95, .95)
        if all((x - a) ** 2 + (y - b) ** 2 > ((r + c) * .93) ** 2 for a, b, c in pts): pts.append((x, y, r))
    for x, y, r in pts:
        rock(st, (r * random.uniform(.95, 1.2), r * random.uniform(.85, 1.05), .03), (x, y, -.018), random.random() * 6, .13, 3, boxy=0)
    render(f'yol{i}' + ('_snow' if snow else ''), 116, 60, 30)

def ot(i, s):
    reset(200 + i)
    cs = [[(0.035, .07, .008), (.11, .19, .02), (.26, .33, .06)], [(0.035, .06, .008), (.12, .17, .02), (.3, .31, .07)], [(.12, .08, .015), (.3, .2, .05), (.5, .36, .12)]][s]
    pts = []
    for _ in range(3 + i % 3):
        cx, cy = random.gauss(0, .055), random.gauss(0, .055)
        pts += [(cx + random.gauss(0, .02), cy + random.gauss(0, .02), random.uniform(.55, 1)) for _ in range(13)]
    blades(mat('o', cs, 18, bump=0, rand=0), pts, (.10, .19), .0062)
    render(f'ot{i}_{s}', 20, 16, 4)

def cicek(i):
    reset(300 + i)
    col = [(.92, .9, .8), (.95, .68, .08), (.42, .2, .75), (.85, .2, .22)][i]
    pts = [(max(-.17, min(.17, random.gauss(0, .08))), max(-.17, min(.17, random.gauss(0, .08))), random.uniform(.5, 1)) for _ in range(75)]
    blades(mat('o', [(0.035, .07, .008), (.12, .2, .02), (.24, .32, .06)], 18, bump=0, rand=0), pts, (.06, .13), .006)
    pm = mat('p', [tuple(c * .8 for c in col), col], 3, bump=0, rand=.08); ym = mat('y', [(.7, .42, .02), (.9, .6, .05)], 3, bump=0)
    for _ in range(9):
        x, y, z = random.uniform(-.15, .15), random.uniform(-.15, .15), random.uniform(.08, .14); r = random.uniform(.017, .024)
        for k in range(6):
            a = math.tau * k / 6
            bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=5, radius=1, location=(x + math.cos(a) * r, y + math.sin(a) * r, z)); o = bpy.context.object
            o.scale = (r * .9, r * .62, r * .25); o.rotation_euler = (0, -.35, a); o.data.materials.append(pm)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=6, radius=r * .55, location=(x, y, z + r * .2)); bpy.context.object.data.materials.append(ym)
    render(f'cicek{i}', 26, 20, 7)

def cekic():
    reset(7)
    # ekrana dönük: kamera yönüne dik düzlemde kurulur
    dv = Vector((math.sqrt(.5), math.sqrt(.5), 0)); el = math.radians(30)
    up = Vector((-math.sin(el) * math.sqrt(.5), math.sin(el) * math.sqrt(.5), math.cos(el)))
    P = lambda x, y: dv * x + up * y
    wd = mat('wd', WOOD, 4, (2, 2, 2), .4); st = mat('st', STONE, 3, bump=.6, rand=0); rp = mat('rp', ROPE, 30)
    log(wd, P(-.27, -.25), P(.17, .27), .042, .05)
    o = rock(st, (.235, .115, .115), (0, 0, 0), 0, .06, boxy=.45); o.location = P(.12, .2)
    ax = P(1, -.85).normalized(); o.rotation_euler = ax.to_track_quat('X', 'Z').to_euler()
    for s in (-1, 1): rope(rp, P(.12, .2) + ax * .05 * s, ax, .15, 3, .015)
    render('ic_cekic', 44, 44, 21)

def cayir():
    """dikişsiz çayır: ekranda 256×256 birim; kenara gelen saplar karşı kenarda da çizilir"""
    reset(900)
    X = Vector((1, 1, 0)) * (256 / 64)            # ekranda sağa 256 birim
    Y = Vector((-1, 1, 0)) * (256 / 32)           # ekranda yukarı 256 birim
    bpy.ops.mesh.primitive_plane_add(size=60); bpy.context.object.data.materials.append(mat('z', [(.10, .11, .03), (.16, .17, .05)], 3, bump=0, rand=0))
    tuft = []
    for _ in range(9500):
        u, v = random.random() - .5, random.random() - .5
        k = random.uniform(.35, 1) * (1.0 if random.random() > .12 else 1.5)
        for _ in range(11): tuft.append((u, v, random.gauss(0, .05), random.gauss(0, .05), k * random.uniform(.6, 1)))
    pts = []
    for u, v, dx, dy, k in tuft:
        for a in ((-1, 0, 1) if abs(u) > .44 else (0,)):
            for b in ((-1, 0, 1) if abs(v) > .44 else (0,)):
                uu, vv = u + a, v + b
                if abs(uu) < .56 and abs(vv) < .56:
                    p = X * uu + Y * vv; pts.append((p.x + dx, p.y + dy, k, hash((u, dx)) & 0xffffffff))
    # aynı sap her kopyada aynı biçimde çıksın diye tohum saptan gelir
    vs, fs, w = [], [], .0075
    for x, y, k, sd in pts:
        r = random.Random(sd); an = r.random() * math.tau; le = r.uniform(.05, .1) * k; lean = r.uniform(.4, 1.1) * le
        dx, dy = math.cos(an), math.sin(an); sx, sy = -dy * w, dx * w; b = len(vs)
        for t in (0, .5, 1):
            cx, cy, cz = x + dx * lean * t * t, y + dy * lean * t * t, le * (t - .25 * t * t); ww = (1, .8, .1)[int(t * 2)]
            vs += [(cx - sx * ww, cy - sy * ww, cz), (cx + sx * ww, cy + sy * ww, cz)]
        fs += [(b, b + 1, b + 3, b + 2), (b + 2, b + 3, b + 5, b + 4)]
    me = bpy.data.meshes.new('g'); me.from_pydata(vs, [], fs); me.update()
    link(me, mat('c', [(.12, .17, .04), (.2, .25, .07), (.3, .33, .12)], 1.2, bump=0, rand=0), 'g', False)
    bpy.context.scene.render.film_transparent = False
    render('cayir', 256, 256, 128)

def lathe(m, prof, loc, seg=28, sq=0.0):
    """çömlek/sepet: (yarıçap, yükseklik) çizgisini döndürür"""
    vs, fs = [], []; sd = Vector((random.random() * 40,) * 3)
    for r, z in prof:
        for s in range(seg):
            a = math.tau * s / seg; k = 1 + sq * noise.noise(Vector((math.cos(a), math.sin(a), z * 6)) + sd)
            vs.append((loc[0] + math.cos(a) * r * k, loc[1] + math.sin(a) * r * k, loc[2] + z))
    for i in range(len(prof) - 1):
        for s in range(seg): fs.append((i * seg + s, i * seg + (s + 1) % seg, (i + 1) * seg + (s + 1) % seg, (i + 1) * seg + s))
    me = bpy.data.meshes.new('v'); me.from_pydata(vs, [], fs); me.update(); return link(me, m, 'lathe')

def pot(m, loc, r, band=None):
    lathe(m, [(0, 0), (r * .55, 0), (r * .85, r * .45), (r, r * .95), (r * .85, r * 1.4), (r * .52, r * 1.7), (r * .5, r * 1.85), (r * .64, r * 2.02), (r * .54, r * 2.0), (r * .4, r * 1.7), (0, r * 1.5)], loc, sq=.06)
    if band: lathe(band, [(r * .99, r * .8), (r * 1.025, r * .95), (r * .985, r * 1.1)], loc)

def basket(wk, fill, loc, r, n=26, fr=.02):
    lathe(wk, [(0, 0), (r * .72, 0), (r * .8, r * .2), (r * .88, r * .4), (r * .95, r * .6), (r, r * .8), (r * .9, r * .8), (r * .8, r * .55), (0, r * .55)], loc, sq=.05)
    for i in range(5):
        bpy.ops.mesh.primitive_torus_add(major_radius=r * (.75 + .055 * i), minor_radius=r * .075, major_segments=30, minor_segments=6, location=(loc[0], loc[1], loc[2] + r * (.08 + .18 * i)))
        o = bpy.context.object; o.data.materials.append(wk)
        for f in o.data.polygons: f.use_smooth = True
    for _ in range(n):
        a = random.random() * math.tau; q = r * .75 * math.sqrt(random.random()); z = r * .72 + (r * .75 - q) * .45  # tepeleme
        bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=7, radius=fr * random.uniform(.8, 1.15), location=(loc[0] + math.cos(a) * q, loc[1] + math.sin(a) * q, loc[2] + z))
        o = bpy.context.object; o.data.materials.append(fill)
        for f in o.data.polygons: f.use_smooth = True

def cloth(ms, a, b, c, d, sag=.05, n=26, stripes=7):
    """a-b arka kenar, d-c ön kenar; hafif sarkan, dişli etekli örtü (şerit şerit iki renk)"""
    a, b, c, d = map(Vector, (a, b, c, d)); vs, fs, mi = [], [], []; sd = Vector((random.random() * 30,) * 3); N = n * 2; M = n
    for j in range(M + 1):
        v = j / M
        for i in range(N + 1):
            u = i / N; p = a.lerp(b, u).lerp(d.lerp(c, u), v)
            p.z += -sag * 4 * u * (1 - u) * (.35 + .65 * v) - sag * .8 * math.sin(math.pi * v) + .012 * noise.noise(Vector((u * 7, v * 4, 0)) + sd)
            if v > .86: p.z -= (v - .86) * .30; p = p - (d - a).normalized() * (v - .86) * .10
            vs.append(p)
    for j in range(M):
        for i in range(N): fs.append((j * (N + 1) + i, j * (N + 1) + i + 1, (j + 1) * (N + 1) + i + 1, (j + 1) * (N + 1) + i)); mi.append(int(i / N * stripes) % 2)
    me = bpy.data.meshes.new('c'); me.from_pydata(vs, [], fs); me.update(); o = link(me, None, 'cloth')
    for m in ms: me.materials.append(m)
    for f, k in zip(me.polygons, mi): f.material_index = k; f.use_smooth = True
    md = o.modifiers.new('s', 'SOLIDIFY'); md.thickness = .012

HIDE = [(.16, .085, .04), (.33, .2, .1), (.5, .34, .19)]
def pazar(snow, part='b'):
    """iki tezgâhlı pazar: post tenteler, sepet, çömlek, deri, kuru balık"""
    reset(21)
    wd = mat('wd', WOOD, 5, (3.2, 3.2, .7), .6, snow=snow, rand=.2); rp = mat('rp', ROPE, 30, rand=.1)
    red = mat('red', [(.13, .035, .016), (.25, .075, .035), (.35, .13, .065)], 11, bump=.5, snow=snow, rand=.05); cr = mat('cr', [(.25, .16, .08), (.43, .31, .17), (.56, .43, .26)], 11, bump=.5, snow=snow, rand=.05)
    clay = mat('cl', [(.2, .08, .035), (.38, .17, .08), (.5, .26, .13)], 7, bump=.3, rand=.25); dk = mat('dk', [(.05, .025, .015), (.13, .06, .035)], 9, bump=.2)
    wk = mat('wk', [(.2, .12, .045), (.42, .28, .12), (.58, .42, .2)], 34, bump=.8, rand=.15); hd = mat('hd', HIDE, 6, bump=.5, rand=.3)
    ber = mat('ber', [(.3, .015, .02), (.55, .04, .04)], 4, bump=0, rand=.35, rough=.4); gr = mat('gr2', [(.5, .32, .08), (.72, .52, .18)], 12, bump=.2, rand=.2); nut = mat('nut', [(.16, .08, .03), (.34, .19, .08)], 8, bump=.2, rand=.3)
    fsh = mat('fsh', [(.2, .22, .24), (.42, .44, .45), (.6, .6, .56)], 9, bump=.2, rand=.15, rough=.5)
    base(.80, snow, 1200, 11, 4)
    # tezgâh yerleri: (arka orta nokta, boy ekseni, öne bakan yön)
    for idx, (o, ux, fr) in enumerate(((Vector((.12, .36, 0)), Vector((1, 0, 0)), Vector((0, -1, 0))), (Vector((-.36, -.14, 0)), Vector((0, 1, 0)), Vector((1, 0, 0))))):
        W = .30; D = .30; hb, hf = .50, .62
        q = lambda u, v, z: o + ux * u + fr * v + Vector((0, 0, z))
        for u in (-W, W):
            log(wd, q(u, 0, -.03), q(u, 0, hb + .05), .021, .017); log(wd, q(u, D, -.03), q(u, D, hf + .05), .021, .017)
            if part == 's': continue
            rope(rp, q(u, D, hf), (0, 0, 1), .025, 4); rope(rp, q(u, 0, hb), (0, 0, 1), .025, 4)
        if part == 's' and idx: 
            log(wd, q(-W - .04, D, .2), q(W + .02, 0, .22), .018); continue
        log(wd, q(-W - .05, 0, hb), q(W + .05, 0, hb), .017); log(wd, q(-W - .05, D, hf), q(W + .05, D, hf), .017)
        T = .23                                   # tezgâh yüksekliği
        for u in (-W + .05, W - .05):
            for v in (.12, .40): log(wd, q(u, v, -.02), q(u, v, T), .02)
        for i in range(7): log(wd, q(-W - .02, .10 + i * .053, T + .012), q(W + .02, .10 + i * .053, T + .012), .026, wob=.08)
        if part == 's': continue
        cloth((red, cr), q(-W - .06, -.03, hb + .025), q(W + .06, -.03, hb + .025), q(W + .06, D + .07, hf + .045), q(-W - .06, D + .07, hf + .045))
        z = T + .036
        if idx == 0:
            basket(wk, ber, q(-.2, .33, z), .075, 50, .013); basket(wk, gr, q(-.02, .35, z), .07, 40, .012); basket(wk, nut, q(.15, .33, z), .068, 26, .017)
            pot(clay, q(.255, .24, z), .045, dk)
            for i in range(5):                    # arka direkte asılı balıklar
                p = q(-.2 + i * .1, .03, .46); b = rock(fsh, (.016, .03, .075), (p.x, p.y, p.z - .15), 0, .04, 3); log(rp, p + Vector((0, 0, .05)), p, .004, seg=6, rings=3)
        else:
            pot(clay, q(.2, .3, z), .062, dk); pot(dk, q(.07, .36, z), .046, cr); pot(clay, q(-.04, .27, z), .052, cr)
            for i in range(3): log(hd, q(-.26, .26 + i * .06, z + .03), q(-.12, .26 + i * .06, z + .03), .032, wob=.25)
            log(hd, q(-.255, .29, z + .085), q(-.125, .29, z + .085), .03, wob=.25)
    if part == 'b':
        # ön avlu: hasır, post, büyük çömlek ve sepet
        me = bpy.data.meshes.new('m'); me.from_pydata([(.16, -.44, .022), (.50, -.40, .022), (.47, -.13, .022), (.13, -.17, .022)], [], [(0, 1, 2, 3)]); link(me, cr, 'mat', False)
        for y in (0, .33, .66, 1): log(red, Vector((.16, -.44, .025)).lerp(Vector((.13, -.17, .025)), y), Vector((.50, -.40, .025)).lerp(Vector((.47, -.13, .025)), y), .006, seg=6, rings=4)
        st = mat('ob', [(.012, .012, .016), (.05, .05, .06), (.16, .16, .18)], 4, bump=.2, rough=.25)
        for i in range(6): rock(st, (.034, .017, .012), (.21 + (i % 3) * .1, -.35 + (i // 3) * .12, .022), random.random() * 3, .15, 2, boxy=.35)
        pot(clay, (.50, .10, 0), .078, cr); basket(wk, gr, (.36, .02, 0), .085, 60, .013); basket(wk, ber, (-.06, -.52, 0), .08, 60, .013)
        log(wd, (-.42, .42, 0), (-.42, .42, .98), .02, .014)
        cloth((red, cr), (-.42, .42, .95), (-.42, .42, .76), (-.18, .42, .78), (-.18, .42, .92), .01, 12, 3)
    else:
        for i in range(4): log(wd, (.05 + i * .05, -.5, .025 + (i % 2) * .03), (.2 + i * .05, -.1, .025 + (i % 2) * .03), .024)
    render({'b': 'b_market', 's': 's_market'}[part] + ('_snow' if snow else ''), 88, 92, 24)

def manzara(tur, ad=None, boy=(1200, 380), kay=.015, ek=None):
    """tören ve olay kartlarının arkası: sisli dağlar, orman, önde açık çayır (gökyüzünü tools/manzara.py koyar); ek(H, fog, tur): manzara_ek.py'nin deresi, seli, yanardağı"""
    reset(31)
    s = bpy.context.scene; kis = tur == 'kis'; ak = tur in ('aksam', 'gece')
    sis = {'gun': (.55, .68, .8), 'aksam': (.78, .42, .22), 'gece': (.05, .08, .16), 'kis': (.62, .68, .76)}[tur]
    bg = s.world.node_tree.nodes['Background']; bg.inputs[0].default_value = (*{'gun': (.5, .66, .95), 'aksam': (.6, .42, .45), 'gece': (.12, .2, .45), 'kis': (.7, .78, .9)}[tur], 1); bg.inputs[1].default_value = {'gun': .8, 'aksam': .5, 'gece': .35, 'kis': .8}[tur]
    su = bpy.data.objects['sun']; su.data.energy = {'gun': 3.4, 'aksam': 3.6, 'gece': .5, 'kis': 2.2}[tur]; su.data.color = {'gun': (1, .94, .82), 'aksam': (1, .55, .25), 'gece': (.6, .75, 1), 'kis': (1, .95, .88)}[tur]
    su.rotation_euler = Vector((.75, .45, -.42) if not ak else (.35, -.8, -.22)).to_track_quat('-Z', 'Y').to_euler()
    def fog(m, dist=95.0):
        nt = m.node_tree; L = nt.links.new; N = nt.nodes.new; out = nt.nodes['Material Output']; b = nt.nodes['Principled BSDF']
        cd = N('ShaderNodeCameraData'); mr = N('ShaderNodeMapRange'); mr.inputs['From Min'].default_value = 24; mr.inputs['From Max'].default_value = dist * 1.45; mr.inputs['To Max'].default_value = .9
        L(cd.outputs['View Distance'], mr.inputs[0]); e = N('ShaderNodeEmission'); e.inputs[0].default_value = (*sis, 1); mx = N('ShaderNodeMixShader')
        L(mr.outputs[0], mx.inputs[0]); L(b.outputs[0], mx.inputs[1]); L(e.outputs[0], mx.inputs[2]); L(mx.outputs[0], out.inputs[0]); return m
    def H(x, y):
        v = Vector((x * .035, y * .035, 3.3)); d = max(0, (y - 26) / 70)
        h = (noise.fractal(Vector((x * .11, y * .11, 1)), 1, 2, 4) * .35) * min(1, max(0, (y - 5) / 10))
        rd = 1 - abs(noise.noise(v * 1.15)); return h + d ** 1.25 * (4 + 15 * rd ** 2.2 + 3 * noise.fractal(v * 4, .9, 2.1, 5)) * (.55 + .45 * min(1, abs(x) / 34))
    nx, ny = 420, 300; vs = [((i / nx - .5) * (24 + 190 * (j / ny) ** 1.6), -2 + 118 * (j / ny) ** 1.8) for j in range(ny + 1) for i in range(nx + 1)]
    fs = [(j * (nx + 1) + i, j * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i) for j in range(ny) for i in range(nx)]
    me = bpy.data.meshes.new('t'); me.from_pydata([(x, y, H(x, y)) for x, y in vs], [], fs); me.update()
    zm = [(.10, .12, .03), (.17, .20, .055), (.27, .27, .10)] if not kis else [(.5, .54, .6), (.66, .7, .77), (.8, .83, .88)]
    link(me, fog(mat('z', zm, 1.3, bump=.5, rand=0, snow=kis)), 'arazi')
    # ot (ön taraf)
    gc = [(.05, .08, .012), (.14, .19, .035), (.28, .29, .08)] if not kis else [(.35, .33, .25), (.6, .6, .56)]
    pts = []
    for _ in range(26000 if not kis else 3500):
        y = -1 + 17 * random.random() ** 1.7; x = random.uniform(-1, 1) * (7 + y * .95); pts.append((x, y, random.uniform(.5, 1)))
    g = blades(fog(mat('g', gc, 14, bump=0, rand=0)), pts, (.12, .3), .011)
    for v in g.data.vertices: v.co.z += H(v.co.x, v.co.y) - .01
    # çam ormanı: üç örnek ağaç, yüzlerce kopya
    pm = fog(mat('cam', [(.018, .035, .012), (.045, .075, .025), (.09, .12, .045)], 3, bump=.6, rand=.25, snow=kis)); tm = fog(mat('gov', WOOD, 5)); trees = []
    for q in range(3):
        tv, tf = [], []
        for k in range(9):
            z0 = .28 + k * .19; r = .52 * (1 - k / 9.6); n = 22; b = len(tv); tv.append((0, 0, z0 + .42))
            for i in range(n): a = math.tau * i / n; rr = r * (1.12 if i % 2 else .66) * random.uniform(.85, 1.15); tv.append((math.cos(a) * rr, math.sin(a) * rr, z0 - .06 * (i % 2) + random.uniform(-.03, .03)))
            tf += [(b, b + 1 + i, b + 1 + (i + 1) % n) for i in range(n)]
        m_ = bpy.data.meshes.new('cam'); m_.from_pydata(tv, [], tf); m_.update(); m_.materials.append(pm); trees.append(m_)
    c = 0
    for _ in range(60000):
        y = random.uniform(15, 78); x = random.uniform(-1, 1) * (9 + y * .85)
        if noise.noise(Vector((x * .07, y * .09, 7))) < .02 + max(0, (y - 45) / 90) - (.28 if abs(x) > y * .42 else 0): continue
        o = bpy.data.objects.new('a', random.choice(trees)); s.collection.objects.link(o); k = random.uniform(1.1, 2.0); o.scale = (k, k, k * random.uniform(1, 1.25)); o.location = (x, y, H(x, y) - .1); o.rotation_euler.z = random.random() * 6; c += 1
        if c > 2600: break
    cd = bpy.data.cameras.new('c'); cam = bpy.data.objects.new('c', cd); s.collection.objects.link(cam); s.camera = cam; cd.sensor_width = 36; cd.lens = 25; cd.clip_end = 400
    cam.location = (0, -7.5, 2.5); cam.rotation_euler = (math.radians(87), 0, 0); cd.shift_y = kay
    if ek: ek(H, fog, tur)
    s.render.resolution_x, s.render.resolution_y = boy; s.render.resolution_percentage = 100; s.render.filepath = f'{OUT}/manzara_{ad or tur}.png'; bpy.ops.render.render(write_still=True)

def esya():
    """küçük eşya: deriye sarılı ölü, kütük tabure, kervanın sürükleme kızağı"""
    for snow in (0,):
        reset(41); hd = mat('hd', HIDE, 5, bump=.7, rand=.05); rp = mat('rp', ROPE, 30, rand=.1); wd = mat('wd', WOOD, 5, (3, 3, .7), .5); d = Vector((1, 1, 0)).normalized()
        for s in (-1, 1): log(wd, d * -.30 + Vector((.05 * s, -.05 * s, .025)), d * .32 + Vector((.05 * s, -.05 * s, .025)), .013)
        prof = [(-.25, .035), (-.21, .05), (-.1, .06), (.0, .075), (.1, .085), (.16, .06), (.2, .058), (.235, .06), (.265, .03)]
        vs, fs, n = [], [], 26
        for i, (x, r) in enumerate(prof):
            for q in range(n):
                a = math.tau * q / n; k = 1 + .10 * noise.noise(Vector((math.cos(a) * 2, math.sin(a) * 2, x * 14)))
                o = d * x + Vector((1, -1, 0)).normalized() * math.cos(a) * r * 1.15 * k + Vector((0, 0, .04 + r * .8 + math.sin(a) * r * .85 * k)); vs.append(o)
        for i in range(len(prof) - 1):
            for q in range(n): fs.append((i * n + q, i * n + (q + 1) % n, (i + 1) * n + (q + 1) % n, (i + 1) * n + q))
        fs += [tuple(range(n)), tuple(range((len(prof) - 1) * n, len(prof) * n))]
        me = bpy.data.meshes.new('o'); me.from_pydata(vs, [], fs); me.update(); o = link(me, hd, 'olu'); o.modifiers.new('s', 'SUBSURF').render_levels = 2
        for x, r in ((-.17, .058), (-.05, .071), (.07, .085), (.185, .062)): rope(rp, d * x + Vector((0, 0, .04 + r * .8)), d, r * 1.1, 2, .008)
        fl = [mat('f%d' % i, [c, c], 3, bump=0) for i, c in enumerate(((.8, .55, .06), (.8, .78, .7), (.5, .16, .5)))]; gr = mat('g', [(.05, .09, .012), (.14, .2, .04)], 9, bump=0)
        for i in range(9):
            p = d * random.uniform(-.02, .12) + Vector((random.uniform(-.03, .03), random.uniform(-.03, .03), .185)); bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=6, radius=.016, location=p); bpy.context.object.data.materials.append(random.choice(fl))
        render('olu', 44, 26, 9)
        reset(42); wd = mat('wd', WOOD, 6, (3, 3, 1), .7); ic = mat('ic', [(.3, .19, .09), (.5, .35, .19), (.6, .44, .26)], 16, bump=.3)
        log(wd, (0, 0, -.01), (0, 0, .165), .092, .085, wob=.12, seg=30); lathe(ic, [(0, .003), (.03, .002), (.074, 0)], (0, 0, .167)); lathe(wd, [(.046, .0035), (.05, .005), (.054, .0035)], (0, 0, .167)); render('tabure', 16, 16, 5)
        reset(43); wd = mat('wd', WOOD, 5, (3, 3, .7), .5); hd = mat('hd', HIDE, 5, bump=.6, rand=.35); rp = mat('rp', ROPE, 30); clay = mat('cl', [(.2, .08, .035), (.38, .17, .08), (.5, .26, .13)], 7, rand=.2); dk = mat('dk', [(.05, .025, .015), (.13, .06, .035)], 9); wk = mat('wk', [(.2, .12, .045), (.42, .28, .12), (.58, .42, .2)], 34, bump=.8); gr = mat('gr', [(.5, .32, .08), (.72, .52, .18)], 12)
        u = Vector((1, -1, 0)).normalized()
        for s in (-1, 1): log(wd, d * -.30 + u * .11 * s + Vector((0, 0, .02)), d * .36 + u * .05 * s + Vector((0, 0, .26)), .014)
        for i in range(6): x = -.22 + i * .075; z = .03 + (x + .3) * .36; log(wd, d * x - u * .13 + Vector((0, 0, z)), d * x + u * .13 + Vector((0, 0, z)), .010)
        for i, (x, k, z) in enumerate(((-.16, -.05, .13), (-.16, .05, .13), (-.06, 0, .15), (-.13, 0, .20))): log(hd, d * x + u * (k - .11) + Vector((0, 0, z)), d * x + u * (k + .11) + Vector((0, 0, z)), .05, wob=.3)
        basket(wk, gr, tuple(d * .06 + u * .04 + Vector((0, 0, .15))), .065, 30, .012); pot(clay, tuple(d * .0 - u * .085 + Vector((0, 0, .13))), .045, dk); rope(rp, d * -.13 + Vector((0, 0, .165)), d, .105, 2, .008); render('yuk', 48, 36, 10)

def tuccar(part, snow=0):
    """gezgin tüccar: tente (arka katman), post üstünde mal sergisi (ön katman), yük atının semeri"""
    reset(51); d = Vector((1, 1, 0)).normalized(); u = Vector((1, -1, 0)).normalized()
    kz = snow and {'olcek': 5, 'lo': .92, 'hi': 1.24, 'amt': 1.3}   # bezin karı ince: çizgileri seçilsin
    wd = mat('wd', WOOD, 5, (3, 3, .7), .5, snow=snow); rp = mat('rp', ROPE, 30, rand=.1); hd = mat('hd', HIDE, 5, bump=.6, rand=.35); dk = mat('dk', [(.05, .025, .015), (.13, .06, .035)], 9)
    fur = mat('fur', [(.07, .035, .015), (.2, .11, .05), (.34, .21, .1)], 26, bump=.9, rand=.3); clay = mat('cl', [(.2, .08, .035), (.38, .17, .08), (.5, .26, .13)], 7, rand=.2)
    red = mat('red', [(.26, .035, .02), (.42, .08, .035)], 14, bump=.25, snow=kz); cr = mat('cr', [(.62, .48, .28), (.8, .67, .45)], 14, bump=.25, snow=kz); wk = mat('wk', [(.2, .12, .045), (.42, .28, .12), (.58, .42, .2)], 34, bump=.8, rand=.15)
    ber = mat('ber', [(.3, .015, .02), (.55, .04, .04)], 4, bump=0, rand=.35, rough=.4); gr = mat('gr', [(.5, .32, .08), (.72, .52, .18)], 12, bump=.2, rand=.2)
    ob = mat('ob', [(.012, .012, .016), (.05, .05, .06), (.16, .16, .18)], 4, bump=.2, rough=.25); cu = mat('cu', [(.42, .12, .04), (.72, .28, .1), (.12, .38, .28)], 8, bump=.4, rand=.2, rough=.4)
    am = mat('am', [(.7, .28, .02), (.95, .5, .06)], 4, bump=0, rand=.3, rough=.25); sh = mat('sh', [(.7, .62, .52), (.9, .85, .76)], 9, bump=.2, rand=.2, rough=.5)
    def ball(m, p, r, sc=(1, 1, 1)):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=r, location=p); o = bpy.context.object; o.scale = sc; o.data.materials.append(m)
        for f in o.data.polygons: f.use_smooth = True
    if part == 'tente':
        X = .40; q = lambda x, y, z: Vector((x, y, z))
        for x in (-X, X):
            log(wd, q(x, .36, -.03), q(x, .36, .82), .02, .015); log(wd, q(x, -.06, -.03), q(x, -.06, 1.04), .02, .015)
            rope(rp, q(x, .36, .76), (0, 0, 1), .024, 4); rope(rp, q(x, -.06, .98), (0, 0, 1), .024, 4)
        log(wd, q(-X - .07, .36, .77), q(X + .07, .36, .77), .016); log(wd, q(-X - .07, -.06, .99), q(X + .07, -.06, .99), .016)
        cloth((red, cr), q(-X - .06, .40, .79), q(X + .06, .40, .79), q(X + .06, -.13, 1.025), q(-X - .06, -.13, 1.025), .05, 28, 8)
        for i, m in enumerate((fur, hd, fur)):              # arka direkte asılı postlar
            x = -.24 + i * .22; vs, fs = [], []; n = 14
            for a in range(n + 1):
                for b in range(n + 1):
                    s = a / n; v = b / n; w = (.085 + .012 * math.sin(v * 9 + i)) * (1 - .25 * v * v)
                    vs.append((x + (s - .5) * 2 * w, .345 - .02 * math.sin(s * math.pi), .765 - v * .40 - .03 * math.cos((s - .5) * 9) * v))
            for a in range(n):
                for b in range(n): k = a * (n + 1) + b; fs.append((k, k + 1, k + n + 2, k + n + 1))
            me = bpy.data.meshes.new('h'); me.from_pydata(vs, [], fs); me.update(); link(me, m, 'post')
        for x0, m in ((-X + .05, sh), (X - .06, am)):       # ön direkte boncuk dizileri
            for i in range(9): ball(m, (x0 + .012 * math.sin(i), -.07, .95 - i * .03), .013)
        render('tc_tente' + ('_snow' if snow else ''), 72, 76, 16)
    if part == 'sergi':
        vs, fs = [(0, 0, .02)], []; n = 48                   # yere serili post: düzensiz kenarlı
        for i in range(n):
            a = math.tau * i / n; r = 1 + .10 * math.sin(a * 4 + .6) + .05 * math.sin(a * 9); vs.append((math.cos(a) * .47 * r, math.sin(a) * .27 * r, .012))
        fs = [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)]; me = bpy.data.meshes.new('p'); me.from_pydata(vs, [], fs); me.update(); link(me, hd, 'post')
        pot(clay, (-.31, .10, .02), .072, cr); pot(dk, (-.17, .14, .02), .055, cr); pot(clay, (-.36, -.05, .02), .05, dk)
        basket(wk, ber, (-.02, .11, .02), .078, 50, .014); basket(wk, gr, (.15, .12, .02), .07, 40, .012)
        for i in range(3): log((hd, fur, hd)[i], (.27, -.08 + i * .075, .06), (.42, -.08 + i * .075, .06), .036, wob=.25)
        log(fur, (.275, -.04, .12), (.415, -.04, .12), .034, wob=.25)
        for i in range(7): rock(ob, (.036, .015, .011), (-.23 + (i % 4) * .075, -.06 - (i // 4) * .075, .03), .5 + random.random() * .6, .15, 2, boxy=.35)
        for i in range(8): rock(cu, (.026, .022, .02), (.12 + random.uniform(-.055, .055), -.08 + random.uniform(-.04, .04), .035 + .02 * (i > 5)), random.random() * 3, .3, 2)
        for i in range(14): a = math.tau * i / 14; ball(am, (-.02 + math.cos(a) * .058, -.17 + math.sin(a) * .042, .03), .0125)
        for i in range(5): ball(sh, (.20 + i * .032, -.17 + .012 * (i % 2), .032), .017, (1, .7, .6))
        render('tc_sergi', 60, 38, 15)
    if part == 'semer':
        # eksen d (ekranda yatay); merkez sırt çizgisi
        R = .185; L = .27; vs, fs, mi = [], [], []; N = 28; M = 26
        for i in range(N + 1):
            x = -L + 2 * L * i / N
            for j in range(M + 1):
                a = math.radians(-95 + 175 * j / M); r = R * (1.02 + .015 * noise.noise(Vector((x * 9, a * 3, 2)))); vs.append(d * x + u * math.sin(a) * r + Vector((0, 0, math.cos(a) * r - R)))
        for i in range(N):
            for j in range(M): k = i * (M + 1) + j; fs.append((k, k + 1, k + M + 2, k + M + 1)); mi.append(1 if i % 7 in (2, 3) else 0)
        me = bpy.data.meshes.new('b'); me.from_pydata(vs, [], fs); me.update(); o = link(me, red, 'ortu'); o.data.materials.append(cr)
        for f, m in zip(o.data.polygons, mi): f.material_index = m
        for x, r in ((-.125, .088), (.075, .08)):            # yandaki heybeler
            c = d * x + u * (R + .035) + Vector((0, 0, -.17)); rock(hd, (.105, r, .115), tuple(c), math.radians(45), .10, 4, boxy=.25)
            log(rp, c + u * .085 + Vector((0, 0, .10)), c + u * .085 + Vector((0, 0, -.045)), .007, seg=6, rings=4); log(rp, c + u * .06 + Vector((0, 0, .10)), Vector(d * x), .008, seg=6, rings=4)
        for k, (m, z, y) in enumerate(((fur, .04, .055), (hd, .04, -.055), (cr, .115, .0))): log(m, d * -.21 + u * y + Vector((0, 0, z)), d * .17 + u * y + Vector((0, 0, z)), .05, wob=.2)
        for x in (-.13, .08): rope(rp, d * x + Vector((0, 0, .06)), d, .108, 2, .008)
        pot(clay, tuple(d * .215 + u * (R + .03) + Vector((0, 0, -.19))), .042, dk)
        render('tc_semer', 40, 36, 20)

def logo():
    """açılış yazısı: yontma taş harfler, alttan ocak ışığı. i'nin noktası yok (ı yazılır): oyunda orada alev yanar (acilis.gd).
    Başka yazı: LOGO='Taş Devrı|Köyü' (| yeni satır)"""
    import os
    reset(77); s = bpy.context.scene
    f = bpy.data.fonts.load(os.environ.get('LOGO_YAZI') or os.path.join(os.path.dirname(os.path.abspath(__file__)), 'baslik_kalin.ttf'))   # LOGO_YAZI: tools/magaza/tas_yazi.py
    c = bpy.data.curves.new('l', 'FONT'); c.font = f; c.body = os.environ.get('LOGO', 'Stone Age|Vıllage').replace('|', chr(10)); c.align_x = 'CENTER'; c.space_line = .92; c.size = 2; c.extrude = .12; kb = float(os.environ.get('LOGO_KABART', '1')); c.offset = -.045 * kb - float(os.environ.get('LOGO_INCE', '0')); c.bevel_depth = .085 * kb; c.bevel_resolution = 1; c.space_character = 1.13; c.space_word = .8
    o = bpy.data.objects.new('l', c); s.collection.objects.link(o); bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o)
    o = bpy.data.objects.new('logo', me); s.collection.objects.link(o)
    r = o.modifiers.new('r', 'REMESH'); r.mode = 'VOXEL'; r.voxel_size = .014
    for ad, tip, bo, gu in (('a', 'VORONOI', .3, .06), ('b', 'CLOUDS', .16, .02)):
        x = bpy.data.textures.new(ad, tip); x.noise_scale = bo; d = o.modifiers.new(ad, 'DISPLACE'); d.texture = x; d.strength = gu; d.mid_level = .5
    o.data.materials.clear(); o.data.materials.append(mat('ts', [(.26, .2, .15), (.5, .42, .33), (.72, .63, .5)], 3.2, bump=.55, rand=0, pit=.45))
    bb = [Vector(q) for q in o.bound_box]; x0, x1 = min(q.x for q in bb), max(q.x for q in bb); y0, y1 = min(q.y for q in bb), max(q.y for q in bb); cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    su = bpy.data.objects['sun']; su.rotation_euler = Vector((.62, -.95, -.5)).to_track_quat('-Z', 'Y').to_euler(); su.data.energy = 4.6; su.data.color = (1, .87, .7)
    bg = s.world.node_tree.nodes['Background']; bg.inputs[1].default_value = .3
    for x, e in ((x0 + .3, 45), (cx, 60), (x1 - .4, 45)):
        l = bpy.data.lights.new('p', 'POINT'); l.energy = e; l.color = (1, .38, .08); l.shadow_soft_size = .4; q = bpy.data.objects.new('p', l); q.location = (x, y0 - .75, .75); s.collection.objects.link(q)
    cd = bpy.data.cameras.new('c'); cd.type = 'ORTHO'; cam = bpy.data.objects.new('c', cd); s.collection.objects.link(cam); s.camera = cam
    W, H = x1 - x0 + .3, y1 - y0 + .3; cd.ortho_scale = W; cam.location = (cx, cy, 10)
    ge = int(os.environ.get('LOGO_EN', '1100')); s.render.resolution_x = ge; s.render.resolution_y = round(ge * H / W); s.render.resolution_percentage = 100; s.render.filepath = f'{OUT}/logo.png'; bpy.ops.render.render(write_still=True)

def cerceve():
    """panel çerçevesi: köşeleri iple bağlı dört dal (dokuz parçalı esner; 320x214 css, 3 piksel/css). stil.gd Cerceve kullanır"""
    reset(23); q = .75 / UPB; W, H = 320, 214
    dv = Vector((math.sqrt(.5), math.sqrt(.5), 0)); el = math.radians(30)
    up = Vector((-math.sin(el) * math.sqrt(.5), math.sin(el) * math.sqrt(.5), math.cos(el))); dr = Vector((math.cos(el) * math.sqrt(.5), -math.cos(el) * math.sqrt(.5), math.sin(el)))
    P = lambda x, y, z=0: (dv * x + up * y + dr * z) * q
    BARK = [(.045, .02, .008), (.12, .06, .025), (.22, .115, .05), (.34, .195, .095)]
    hw = mat('hw', BARK, 5, (.9, .9, 7), .55, rand=.08); rp = mat('rp', [(.3, .185, .08), (.56, .39, .2)], 30, bump=.5, rand=.08)
    x0, y0 = W / 2 - 20, H / 2 - 20; r = 4.7 * q
    for s in (-1, 1):
        log(hw, P(-W / 2 + 5.5, s * y0 + s * .8), P(W / 2 - 5.5, s * y0 - s * .8), r * 1.06, r * .94, .16, 22, 60)
        v = log(hw, P(-H / 2 + 5.5, .8), P(H / 2 - 5.5, -.8), r * .95, r * 1.05, .16, 22, 50)   # yatay kurulup çevrilir: damar boyuna aksın
        v.matrix_world = Matrix.Translation(P(s * x0, 0, -6)) @ Matrix.Rotation(math.radians(90), 4, dr)
    for sx in (-1, 1):
        for sy in (-1, 1):
            c = P(sx * x0, sy * y0, -3)
            for a in (1, -1): rope(rp, c, dv + up * a, 8.6 * q, 4, 1.15 * q)
    render('cerceve', W * .75, H * .75, H * .375)

def simge(only=None):
    """arayüz simgeleri: malzeme ve buluşlar. Q(x, y, z): x ekranda sağ, y bakana doğru, z yukarı"""
    d = Vector((1, 1, 0)).normalized(); nn = Vector((1, -1, 0)).normalized()
    Q = lambda x, y=0, z=0: d * x + nn * y + Vector((0, 0, z))
    M = {}
    def mats():
        M.update(wd=mat('wd', [(.16, .08, .03), (.36, .2, .09), (.52, .32, .16)], 6, (3, 3, .8), .4), hd=mat('hd', [(.3, .16, .07), (.5, .3, .14), (.64, .42, .22)], 6, bump=.4, rand=.1), rp=mat('rp', [(.5, .36, .18), (.75, .58, .34)], 30, rand=.1),
            fur=mat('fur', [(.1, .05, .02), (.26, .15, .07), (.42, .27, .13)], 26, bump=.9), bn=mat('bn', [(.62, .54, .4), (.85, .78, .64), (.95, .9, .8)], 8, bump=.15, rough=.5), clay=mat('cl', [(.25, .1, .04), (.46, .21, .1), (.6, .32, .16)], 7), cr=mat('cr', [(.62, .48, .28), (.84, .72, .5)], 14, bump=.25),
            red=mat('red', [(.36, .05, .03), (.56, .11, .05)], 14, bump=.25), st=mat('st', [(.24, .23, .21), (.42, .4, .37), (.58, .56, .52)], 7, bump=.5), ob=mat('ob', [(.02, .025, .035), (.08, .09, .12), (.3, .33, .4)], 4, bump=.2, rough=.2),
            cu=mat('cu', [(.45, .13, .04), (.85, .34, .12), (.95, .5, .25)], 6, bump=.35, rough=.3), gn=mat('gn', [(.06, .28, .2), (.15, .5, .38)], 9, bump=.4), sn=mat('sn', [(.34, .37, .42), (.62, .66, .72), (.86, .9, .95)], 6, bump=.35, rough=.25), tu=mat('tu', [(.42, .24, .05), (.75, .48, .14), (.95, .72, .3)], 6, bump=.2, rough=.25), dk=mat('dk', [(.05, .03, .02), (.1, .06, .04)], 9), gr=mat('gr', [(.1, .25, .05), (.24, .45, .1)], 9))
    def tube(m, pts, r, taper=0.0):
        c = bpy.data.curves.new('c', 'CURVE'); c.dimensions = '3D'; c.bevel_depth = r; c.bevel_resolution = 4; s = c.splines.new('POLY'); s.points.add(len(pts) - 1)
        for i, p in enumerate(pts): s.points[i].co = (*p, 1); s.points[i].radius = 1 - taper * abs(i / (len(pts) - 1) * 2 - 1)
        o = bpy.data.objects.new('t', c); bpy.context.scene.collection.objects.link(o); c.materials.append(m); c.use_fill_caps = True
    def slab(m, pts, th, y=0.0, bev=.008):
        """ekrana bakan düz parça: pts (x, z) dış çizgi, th kalınlık"""
        n = len(pts); vs = [Q(x, y + th / 2, z) for x, z in pts] + [Q(x, y - th / 2, z) for x, z in pts]
        me = bpy.data.meshes.new('s'); me.from_pydata(vs, [], [tuple(range(n)), tuple(reversed(range(n, 2 * n)))] + [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]); me.update(); o = link(me, m, 'slab', False)
        b = o.modifiers.new('b', 'BEVEL'); b.width = bev; b.segments = 3; b.limit_method = 'ANGLE'; return o
    def ball(m, p, r, sc=(1, 1, 1)):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=18, ring_count=12, radius=r, location=p); o = bpy.context.object; o.scale = sc; o.data.materials.append(m)
        for f in o.data.polygons: f.use_smooth = True
    TUN = [(-.085, .2), (-.15, .185), (-.235, .06), (-.165, .015), (-.125, .07), (-.135, -.2), (-.07, -.225), (0, -.205), (.07, -.23), (.135, -.2), (.125, .07), (.165, .015), (.235, .06), (.15, .185), (.085, .2), (.045, .145), (0, .125), (-.045, .145)]
    ring = lambda r, n=40, y=0.0, cx=0.0, cz=0.0: [Q(cx + math.cos(math.tau * i / n) * r, y, cz + math.sin(math.tau * i / n) * r) for i in range(n + 1)]
    def rocks(a, b):
        for x, y, z, r, m in ((-.1, 0, -.09, .115, a), (.1, .02, -.1, .105, a), (0, .1, -.13, .085, b), (0, -.02, .05, .11, a), (-.17, .08, -.15, .05, b), (.17, .09, -.15, .055, a)): rock(m, (r, r * .85, r * .85), tuple(Q(x, y, z)), random.random() * 3, .3, 3, boxy=.3)
    def tablet(): slab(M['st'], [(-.12, .215), (.05, .23), (.13, .2), (.175, .1), (.165, -.12), (.13, -.215), (-.03, -.23), (-.15, -.2), (-.18, -.05), (-.17, .12)], .08, bev=.03)
    def spear(m, h=.23):
        log(M['wd'], Q(-.17, 0, -.22), Q(.09, 0, .1), .013); o = slab(m, [(-.0, .22), (-.045, .09), (-.015, .0), (.015, .0), (.045, .09)], .03); o.rotation_euler = Vector((nn)).to_track_quat('Z', 'Y').to_euler() if 0 else (0, 0, 0)
        return o
    def blade(m, long):
        # çapraz duran kılıç / hançer
        a = math.radians(-38); R = lambda x, z: (x * math.cos(a) - z * math.sin(a) - .02, x * math.sin(a) + z * math.cos(a) - .02)
        slab(m, [R(*p) for p in ((0, .27), (-.042, .19), (-.03, -.03 if long else .02), (.03, -.03 if long else .02), (.042, .19))], .026); slab(M['wd'], [R(*p) for p in ((-.075, -.03), (.075, -.03), (.075, -.065), (-.075, -.065))], .05); p0, p1 = R(0, -.06), R(0, -.2); log(M['hd'], Q(p0[0], 0, p0[1]), Q(p1[0], 0, p1[1]), .02); ball(m, Q(*[p1[0], 0, p1[1]]), .03)
    def axe(m):
        log(M['wd'], Q(.13, 0, -.23), Q(-.1, 0, .17), .02, .017); a = math.radians(30); R = lambda x, z: (x * math.cos(a) - z * math.sin(a) - .06, x * math.sin(a) + z * math.cos(a) + .1)
        slab(m, [R(*p) for p in ((-.19, .1), (-.215, 0), (-.19, -.1), (-.06, -.04), (.08, -.035), (.08, .035), (-.06, .04))], .05, .0); rope(M['rp'], Q(-.065, 0, .11), Q(-.23, 0, .4), .032, 4)
    def ic_cu(): rocks(M['cu'], M['gn'])
    def ic_sn(): rocks(M['sn'], M['st'])
    def ic_fl(): blade_ = [(.03, .24), (-.09, .14), (-.14, -.03), (-.09, -.19), (.0, -.235), (.1, -.16), (.135, .0), (.11, .15)]; slab(M['ob'], blade_, .06, bev=.026)
    def ic_h():
        vs = [(-.1, .2), (-.19, .235), (-.2, .15), (-.13, .1), (-.14, -.08), (-.22, -.16), (-.17, -.225), (-.08, -.17), (0, -.235), (.08, -.17), (.17, -.225), (.22, -.16), (.14, -.08), (.13, .1), (.2, .15), (.19, .235), (.1, .2), (0, .23)]; slab(M['hd'], vs, .02); slab(M['fur'], [(x * .62, z * .62) for x, z in vs], .02, .012)
    def ic_b(): log(M['bn'], Q(-.13, 0, -.13), Q(.13, 0, .13), .032, wob=.05); [ball(M['bn'], Q(*p), .052) for p in ((.165, 0, .115), (.115, 0, .17), (-.165, 0, -.115), (-.115, 0, -.17))]
    def ic_c():
        slab(M['hd'], TUN, .07, bev=.025); tube(M['rp'], [Q(-.13, .045, -.03), Q(0, .055, -.045), Q(.13, .045, -.03)], .014); tube(M['fur'], [Q(-.09, .03, .19), Q(-.045, .045, .14), Q(0, .05, .12), Q(.045, .045, .14), Q(.09, .03, .19)], .032)
    def ic_ar(m='bn'):
        slab(M['hd'], [p for p in TUN if abs(p[0]) < .2], .07, bev=.02)
        for r in range(4):
            for c in range(4 if r % 2 else 3): x = (c - (1.5 if r % 2 else 1)) * .068; z = .085 - r * .075; slab(M[m], [(x - .031, z + .035), (x + .031, z + .035), (x + .03, z - .02), (x, z - .045), (x - .03, z - .02)], .018, .045 + r * .004, .006)
    def ic_zirh(): ic_ar('cu')
    def ic_kp():
        tablet(); n = 60; tube(M['tu'], [Q(math.cos(i * .24) * (.018 + i * .0018), .052, .0 + math.sin(i * .24) * (.018 + i * .0018)) for i in range(n)], .0105)
    def ic_takvim():
        tablet(); tube(M['tu'], ring(.06, 30, .052, 0, 0), .011)
        for i in range(8): a = math.tau * i / 8; tube(M['tu'], [Q(math.cos(a) * .085, .05, math.sin(a) * .085), Q(math.cos(a) * .125, .05, math.sin(a) * .125)], .01)
    def ic_muhur(): lathe(M['clay'], [(0, -.2), (.13, -.2), (.14, -.15), (.13, -.1), (.06, -.05), (.05, .06), (.075, .12), (.06, .18), (0, .2)], (0, 0, 0)); tube(M['cr'], ring(.0, 2), .001); rope(M['rp'], Q(0, 0, .03), (0, 0, 1), .06, 3)
    def ic_yay():
        pts = [Q(-.02 - .15 * math.cos(a), 0, .235 * math.sin(a) / math.sin(1.25)) for a in [(-1.25 + 2.5 * i / 24) for i in range(25)]]; tube(M['wd'], pts, .02, .45); tube(M['cr'], [pts[0], pts[-1]], .005)
        log(M['wd'], Q(-.17, .02, 0), Q(.17, .02, 0), .009); slab(M['ob'], [(-.245, 0), (-.175, .035), (-.185, 0), (-.175, -.035)], .02, .02); [slab(M['red'], [(.1, 0), (.17, s * .04), (.21, s * .04), (.16, 0)], .008, .02) for s in (-1, 1)]
    def ic_tekerlek():
        tube(M['wd'], ring(.19), .034); [log(M['wd'], Q(math.cos(a) * -.18, 0, math.sin(a) * -.18), Q(math.cos(a) * .18, 0, math.sin(a) * .18), .018) for a in (0.3, 0.3 + math.pi / 3, .3 + 2 * math.pi / 3)]; ball(M['hd'], Q(0, .01, 0), .052)
    def ic_saban(): tube(M['wd'], [Q(-.2, 0, .2), Q(-.12, 0, 0), Q(-.03, 0, -.13), Q(.1, 0, -.17)], .024); log(M['wd'], Q(-.08, 0, -.06), Q(.24, 0, .1), .02); slab(M['st'], [(.06, -.13), (.22, -.21), (.05, -.215), (-.02, -.17)], .05); rope(M['rp'], Q(-.06, 0, -.055), Q(.3, 0, .15), .032, 3)
    def ic_sal(): [log(M['wd'], Q(-.13 + i * .065, .0, -.2 + (i % 2) * .02) if 0 else Q(-.2, -.14 + i * .07, -.08), Q(.2, -.14 + i * .07, -.08), .036) for i in range(5)]; [log(M['wd'], Q(x, -.17, -.04), Q(x, .17, -.04), .014) for x in (-.12, .12)]; log(M['wd'], Q(0, 0, -.08), Q(0, 0, .24), .014); slab(M['cr'], [(.01, .22), (.17, .02), (.01, .0)], .008)
    def ic_dokuma():
        for i, m in enumerate(('red', 'cr', 'red', 'cr', 'red')): log(M[m], Q(-.2 + i * .08, 0, .08), Q(-.12 + i * .08, 0, .08), .075, wob=.02)
        for i, m in enumerate(('red', 'cr', 'red', 'cr', 'red')): slab(M[m], [(-.2 + i * .08, .08), (-.12 + i * .08, .08), (-.12 + i * .08, -.2 - .02 * (i % 2)), (-.2 + i * .08, -.2)], .012, .06, .003)
    def ic_bsilah(): blade(M['cu'], False)
    def ic_tsilah(): blade(M['tu'], True)
    def ic_talet(): axe(M['tu'])
    def ic_t(): axe(M['st'])
    def ic_ot():
        for i, (x, z) in enumerate(((-.12, .13), (0, .21), (.12, .12), (-.06, .17), (.07, .18))): tube(M['gr'], [Q(0, 0, -.12), Q(x * .5, 0, z * .3), Q(x, 0, z)], .01); [ball(M['gr'], Q(x * q + s * .035, .01, z * q), .034, (.8, .8, .6)) for q in (.55, .8, 1) for s in (-1, 1)]
        rope(M['rp'], Q(0, 0, -.08), (0, 0, 1), .028, 5); tube(M['gr'], [Q(0, 0, -.1), Q(-.02, 0, -.22)], .014); tube(M['gr'], [Q(0, 0, -.1), Q(.03, 0, -.22)], .012)
    for k, f in list(locals().items()):
        if k.startswith('ic_') and (only is None or k[3:] in only): reset(61); mats(); f(); render('ik_' + k[3:], 26, 26, 13)

def hikaye(part, snow=0):
    """hikâye yerleri: taş halka (arka ve ön yarı ayrı), buz duvarı, sal, yer kazıkları, bakır damarı"""
    reset(71); d = Vector((1, 1, 0)).normalized(); u = Vector((1, -1, 0)).normalized()   # d: ekranda sağ, u: bakana doğru
    if part in ('halka_a', 'halka_o'):
        st = mat('st', [(.10, .11, .13), (.22, .24, .27), (.38, .40, .43), (.52, .54, .56)], 3.2, bump=1.0, moss=.3, snow=snow, rand=.18, pit=.8)
        n = 13; R = 1.62; arka = part == 'halka_a'; P = []
        for i in range(n):
            a = math.tau * (i + .25) / n; v = d * math.cos(a) * R - u * math.sin(a) * R; P.append((a, v, .40 + .05 * random.uniform(-1, 1)))
            t = (random.uniform(-.05, .05), random.uniform(-.05, .05)); fz = math.atan2(v.y, v.x)
            if (math.sin(a) > 0) == arka: rock(st, (.09, .17, P[-1][2]), (v.x, v.y, -.03), fz, .075, boxy=.74, taper=.13, tilt=t)
            else: rock(st, (.09, .17, P[-1][2]), (90, 90, 0), fz, .075, boxy=.74, taper=.13, tilt=t)   # rastgele sıra iki yarıda aynı kalsın
        if arka:
            for i in (0, 1, 3, 4, 5):          # üst taşları
                a = (P[i][0] + P[i + 1][0]) / 2; r = R * math.cos(math.pi / n); v = d * math.cos(a) * r - u * math.sin(a) * r
                rock(st, (.10, .40, .062), (v.x, v.y, P[i][2] + P[i + 1][2] - .05), math.atan2(v.y, v.x), .07, boxy=.8)
            rock(st, (.30, .16, .085), (0, 0, -.01), math.pi / 4 + math.pi / 2, .07, boxy=.72)            # ortadaki sunak
            for q in range(8): a = q * .8; rock(st, (.05, .045, .035), (math.cos(a) * .52, math.sin(a) * .52, 0), a, .14, 3, bury=.3)
        render('hk_' + part + ('_snow' if snow else ''), 260, 170, 62)
    elif part == 'buz':
        ic = mat('ic', [(.18, .42, .58), (.42, .68, .8), (.72, .88, .94), (.93, .98, 1)], 2.4, (1, 1, 2.2), .8, rand=.12, rough=.22); kr = mat('kr', [(.6, .74, .82), (.86, .93, .97), (.97, .99, 1)], 7, bump=.5, rand=.1, rough=.7); st = mat('st', STONE, 5, bump=.8, rand=.3)
        for i in range(9):
            x = -1.0 + i * .25; h = .34 + .30 * math.sin((i + 1) / 10 * math.pi) + random.uniform(-.08, .1); v = d * x - u * (.22 + random.uniform(-.08, .08))
            rock(ic, (.19, .21, h), (v.x, v.y, -.03), random.uniform(-.5, .5), .17, boxy=.62, taper=.3, tilt=(random.uniform(-.1, .1), random.uniform(-.1, .1)))
            rock(kr, (.17, .18, .06), (v.x, v.y, 2 * h - .14), random.random() * 3, .2)
        for i in range(15): v = d * random.uniform(-1.05, 1.05) + u * random.uniform(.0, .38); z = random.uniform(.03, .1); rock(ic if i % 3 else st, (z * 1.2, z, z * .9), (v.x, v.y, 0), random.random() * 6, .2, 3, boxy=.4, bury=.25)
        me = bpy.data.meshes.new('su'); me.from_pydata([d * math.cos(a) * .72 + u * (.30 + math.sin(a) * .26) + Vector((0, 0, .012)) for a in (math.tau * q / 40 for q in range(40))], [], [tuple(range(40))]); me.update(); link(me, mat('su', [(.10, .30, .38), (.2, .46, .54)], 5, bump=.1, rough=.05), 'su')
        render('hk_buz', 170, 120, 30)
    elif part == 'sal':
        wd = mat('wd', WOOD, 5, (3, 3, .7), .5, snow=snow); rp = mat('rp', ROPE, 30, rand=.1); hd = mat('hd', HIDE, 5, bump=.6, rand=.35, snow=snow); red = mat('red', [(.26, .035, .02), (.42, .08, .035)], 14, bump=.25); cr = mat('cr', [(.62, .48, .28), (.8, .67, .45)], 14, bump=.25)
        for i in range(8): y = -.31 + i * .09; log(wd, d * (-.62 + random.uniform(-.04, .04)) + u * y + Vector((0, 0, .06)), d * (.62 + random.uniform(-.04, .04)) + u * y + Vector((0, 0, .06)), .05, .044)
        for x in (-.42, .42): log(wd, d * x - u * .40 + Vector((0, 0, .125)), d * x + u * .40 + Vector((0, 0, .125)), .026); [rope(rp, d * x + u * y + Vector((0, 0, .10)), d, .055, 3, .009) for y in (-.27, 0, .27)]
        log(wd, Vector((0, 0, .08)), Vector((0, 0, 1.28)), .028, .02); log(wd, d * -.36 + Vector((0, 0, 1.16)), d * .36 + Vector((0, 0, 1.16)), .018)
        cloth((cr, red), d * -.34 + Vector((0, 0, 1.14)), d * .34 + Vector((0, 0, 1.14)), d * .30 + u * .06 + Vector((0, 0, .42)), d * -.30 + u * .06 + Vector((0, 0, .42)), .09, 26, 5)
        for s in (-1, 1): log(rp, Vector((0, 0, 1.24)), d * .56 * s + Vector((0, 0, .12)), .007)
        rock(hd, (.10, .08, .085), d * -.30 + u * .16 + Vector((0, 0, .10)), .4, .12); rock(hd, (.08, .07, .065), d * -.14 + u * .2 + Vector((0, 0, .10)), 1.2, .12); log(wd, d * .1 + u * .36 + Vector((0, 0, .13)), d * .6 + u * .22 + Vector((0, 0, .2)), .012)
        render('hk_sal' + ('_snow' if snow else ''), 110, 104, 22)
    elif part == 'kazik':
        wd = mat('wd', WOOD, 5, (3, 3, .7), .5, snow=snow); rp = mat('rp', ROPE, 30, rand=.1); red = mat('red', [(.26, .035, .02), (.42, .08, .035)], 14, bump=.25); st = mat('st', STONE, 6, bump=.8, rand=.3, snow=snow); base(.62, snow, 700, 0); K_ = []
        for i in range(6):
            a = math.tau * (i + .3) / 6; v = Vector((math.cos(a) * .5, math.sin(a) * .5, 0)); h = .42 + random.uniform(-.05, .05); K_.append(v + Vector((0, 0, h - .06)))
            log(wd, v - Vector((0, 0, .03)), v + Vector((random.uniform(-.03, .03), random.uniform(-.03, .03), h)), .022, .014); rope(rp, K_[-1], (0, 0, 1), .024, 3)
        for i in range(6): a, b = K_[i], K_[(i + 1) % 6]; m = (a + b) / 2 - Vector((0, 0, .05)); log(rp, a, m, .006); log(rp, m, b, .006); cloth((red, red), m - d * .03, m + d * .03, m + d * .02 - Vector((0, 0, .11)), m - d * .02 - Vector((0, 0, .11)), .01, 6, 1)
        rock(st, (.13, .11, .10), (0, 0, 0), .5, .14); log(wd, Vector((.03, .02, 0)), Vector((.05, .04, .7)), .02, .014)
        render('hk_kazik' + ('_snow' if snow else ''), 90, 70, 26)
    elif part == 'ikon':
        cr = mat('cr', [(.7, .55, .32), (.9, .8, .6)], 9, bump=.2, rand=.2, rough=.5); tq = mat('tq', [(.05, .3, .32), (.16, .55, .52)], 7, bump=.2, rand=.2, rough=.4); rd = mat('rd', [(.45, .08, .03), (.7, .2, .08)], 7, bump=.2, rand=.2, rough=.4)
        n = 17                                 # boncuk gerdanlık, ucunda pençe
        for i in range(n):
            a = math.pi * (1.0 + .0) + math.pi * i / (n - 1); r = .032 + .012 * math.sin(math.pi * i / (n - 1)); p = d * math.cos(a) * .185 + Vector((0, 0, .11 + math.sin(a) * .22))
            bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=r, location=p); o = bpy.context.object; o.data.materials.append((cr, tq, rd)[i % 3 if i % 4 else 0]); [setattr(f, 'use_smooth', True) for f in o.data.polygons]
        log(cr, u * .02 + Vector((0, 0, -.12)), d * .05 + u * .02 + Vector((0, 0, -.29)), .046, .006, wob=.02); rope(rd, u * .02 + Vector((0, 0, -.125)), (0, 0, 1), .046, 2, .012)
        render('ik_hikaye', 26, 26, 13)

def yarma(bk, wd, a, b, r, rot=0.0, ac=1.7):
    """yarılmış odun: dışı kabuk, içi ve uçları açık renk dilim"""
    a, b = Vector(a), Vector(b); q = (b - a).to_track_quat('Z', 'Y').to_matrix(); n = 6
    sec = [Vector((-r * .45, 0, 0))] + [Vector((math.cos(-ac / 2 + ac * i / n) * r - r * .45, math.sin(-ac / 2 + ac * i / n) * r, 0)) for i in range(n + 1)]
    M = Matrix.Rotation(rot, 3, 'Z'); vs = []; m = len(sec)
    for t in (0, .35, .7, 1): vs += [a + (b - a) * t + q @ (M @ (c * random.uniform(.94, 1.06))) for c in sec]
    fs = [tuple(range(m))[::-1], tuple(range(3 * m, 4 * m))]; mi = [1, 1]
    for k in range(3):
        for i in range(m): j = (i + 1) % m; fs.append((k * m + i, k * m + j, (k + 1) * m + j, (k + 1) * m + i)); mi.append(1 if i in (0, m - 1) else 0)
    me = bpy.data.meshes.new('y'); me.from_pydata(vs, [], fs); me.update(); o = link(me, bk, 'yarma', False); me.materials.append(wd)
    for f, k in zip(me.polygons, mi): f.material_index = k
    return o

def odunluk(kat, snow=0, ad=None):
    """odunluk: sundurma altında yarılmış odun istifi (kat 0..4), önünde kesme kütüğü ve taş balta; kat -1: inşaat"""
    reset(61); wd = mat('wd', WOOD, 5, (3, 3, .7), .6, snow=snow, rand=.2); rp = mat('rp', ROPE, 30, rand=.1); bk = mat('bk', [(.05, .03, .018), (.13, .085, .05), (.23, .16, .1)], 14, (1, 1, 1), .9, rand=.3)
    ic = mat('ic', [(.42, .27, .13), (.62, .44, .24), (.76, .58, .35)], 12, (1, 1, 1), .35, rand=.22); sz = mat('sz', STRAW, 9, bump=.2, snow=snow, rand=.1); st = mat('st', STONE, 6, bump=.7, rand=.2); kes = mat('kes', [(.38, .25, .12), (.55, .39, .21), (.66, .5, .29)], 15, bump=.4, snow=0)
    base(.70, snow, 1000, 9, 6)
    X = .46; Y0, Y1 = .02, .38; H0, H1 = .80, .74
    for x in (-X, X):
        for y, h in ((Y0, H0), (Y1, H1)): log(wd, (x, y, -.03), (x, y, h), .026, .021); kat >= 0 and rope(rp, (x, y, h - .03), (0, 0, 1), .028, 4)
    for y in (Y0 + .06, Y1 - .06): log(wd, (-X - .04, y, .045), (X + .04, y, .045), .024)
    if kat >= 0:
        for y, h in ((Y0, H0), (Y1, H1)): log(wd, (-X - .08, y, h), (X + .08, y, h), .020)
        dn = Vector((0, Y1 - Y0, H1 - H0)).normalized(); nr = Vector((0, -dn.z, dn.y)); T0 = Vector((0, Y0 - .10, H0 + .035)); L = .60
        for i in range(9): x = -X - .06 + i * (2 * X + .12) / 8; log(wd, T0 + Vector((x, 0, 0)), T0 + Vector((x, 0, 0)) + dn * L, .012, wob=.1, seg=8, rings=5)
        thatch(sz, lambda u, t: (T0 + Vector(((u - .5) * 2 * (X + .10), 0, .012)) + dn * (t * L), dn, nr), 9, 300, .15, .0065, .022)
        for t in (.12, .55): p = T0 + dn * (L * t) + nr * .045; log(wd, p + Vector((-X - .10, 0, 0)), p + Vector((X + .10, 0, 0)), .011, seg=8, rings=8)
        random.seed(7); n = 11; dz = .0655                    # istif
        for r in range(kat * 9 // 4 if kat < 4 else 9):
            for i in range(n):
                x = -X + .065 + (i + (.5 if r % 2 else 0) * .8) * (2 * X - .13) / (n - .6); z = .095 + r * dz
                if x > X - .045: continue
                yarma(bk, ic, (x + random.uniform(-.008, .008), Y0 + .005 + random.uniform(-.025, .02), z), (x + random.uniform(-.008, .008), Y1 + .02, z), random.uniform(.040, .047), random.random() * 6.3)
    random.seed(11)                                           # ön avlu: yarılmamış kütükler, kesme kütüğü, balta, yongalar
    def tomruk(a, b, r): log(bk, a, b, r, r * .94, wob=.14, bk=.25); a, b = Vector(a), Vector(b); k = (b - a).normalized(); log(kes, a - k * .004, a, r * .88, seg=18, rings=2); log(kes, b, b + k * .004, r * .84, seg=18, rings=2)
    for y, z in ((-.42, .05), (-.31, .052), (-.365, .135)): tomruk((.12, y, z), (.50, y + .02, z), .052)
    if kat >= 0:
        tomruk((-.24, -.26, -.01), (-.24, -.26, .15), .098)
        log(wd, (-.235, -.255, .185), (-.05, -.30, .335), .0125, .015, seg=10); rock(st, (.052, .022, .034), (-.245, -.252, .145), -.25, .10, 3, boxy=.25, tilt=(0, .55))
        for i in range(26): a = random.random() * 6.3; r = random.uniform(.12, .27); o = rock(ic, (random.uniform(.012, .026), .009, .004), (-.24 + math.cos(a) * r, -.27 + math.sin(a) * r * .8, .012), random.random() * 6, .1, 2, boxy=.5)
        for i, (x, y, w) in enumerate(((-.42, -.20, .3), (-.38, -.40, 1.2), (-.10, -.44, 2.6), (-.45, -.31, 2.0))): v = Vector((math.cos(w), math.sin(w), 0)) * .10; yarma(bk, ic, Vector((x, y, .035)) - v, Vector((x, y, .035)) + v, .042, random.random() * 6)
    render((ad or 's_odunluk') + ('_snow' if snow else ''), 84, 84, 25)

def kutuk(yar):
    """odun yaran köylünün önündeki kütük: üstünde dik tomruk (0) ya da iki yana düşen yarımlar (1)"""
    reset(62); u = Vector((1, -1, 0)).normalized(); d = Vector((1, 1, 0)).normalized(); up = Vector((0, 0, 1)); bk = mat('bk', [(.05, .03, .018), (.13, .085, .05), (.23, .16, .1)], 14, bump=.9, rand=.2); kes = mat('kes', [(.38, .25, .12), (.55, .39, .21), (.66, .5, .29)], 15, bump=.4); ic = mat('ic', [(.42, .27, .13), (.62, .44, .24), (.76, .58, .35)], 12, bump=.35, rand=.15)
    log(bk, (0, 0, -.01), (0, 0, .125), .108, .098, wob=.12, seg=26, bk=0); log(kes, (0, 0, .125), (0, 0, .129), .09, seg=26, rings=2)
    for i in range(9): a = i * .7; r = .13 + .04 * (i % 3); rock(ic, (.018, .008, .004), (math.cos(a) * r, math.sin(a) * r, .004), a * 3, .1, 2, boxy=.5)
    if not yar: log(bk, (0, 0, .13), (0, 0, .30), .050, .047, wob=.1, bk=.1); log(kes, (0, 0, .30), (0, 0, .303), .043, rings=2)
    else:
        for s in (-1, 1): yarma(bk, ic, d * .045 * s + up * .135, d * .115 * s + up * .285, .055, math.pi / 4 * (1 if s > 0 else 5), 3.0)
    render('kutuk%d' % yar, 24, 28, 6)

def yakacak():
    """yakacak simgesi: kütük yığını (alevi gorsel_pro.py ekler)"""
    reset(63); d = Vector((1, 1, 0)).normalized(); u = Vector((1, -1, 0)).normalized(); bk = mat('bk', [(.07, .04, .022), (.18, .11, .06), (.3, .2, .12)], 14, bump=.9, rand=.25); ic = mat('ic', [(.55, .36, .16), (.8, .57, .3), (.95, .76, .46)], 12, bump=.35, rand=.15); rp = mat('rp', ROPE, 30)
    ax = (u + d * -.75).normalized(); yn = Vector((ax.y, -ax.x, 0)) * -1; k = 0
    for r, n in enumerate((3, 2)):
        for i in range(n):
            c = yn * ((i - (n - 1) / 2) * .142) + Vector((0, 0, -.19 + r * .118)); o = log(bk, c - ax * .20, c + ax * .20, .068, .066, wob=.1, bk=.1); log(ic, c + ax * .20, c + ax * .206, .060, rings=2); log(ic, c - ax * .206, c - ax * .20, .060, rings=2); k += 1
    render('ik_yak', 26, 26, 13)

def demet(m, cm, p, le=.16, r=.05, n=46, asagi=True):
    """bağlanmış ot demeti: p bağ yeri; saplar aşağı (ya da yukarı) açılır, uçlarında çiçek"""
    vs, fs = [], []; p = Vector(p); s = -1 if asagi else 1
    for _ in range(n):
        a = random.random() * math.tau; q = r * math.sqrt(random.random()); l = le * random.uniform(.7, 1.05); o = Vector((math.cos(a), math.sin(a), 0)); t = Vector((-o.y, o.x, 0)) * .0055; e = p + o * q + Vector((0, 0, s * l)); c = p + o * q * .35 + Vector((0, 0, s * l * .5)); b = len(vs)
        vs += [p - t * .5, p + t * .5, c - t * 1.3, c + t * 1.3, e]; fs += [(b, b + 1, b + 3, b + 2), (b + 2, b + 3, b + 4)]
        if cm and random.random() < .45:
            bpy.ops.mesh.primitive_uv_sphere_add(segments=7, ring_count=5, radius=random.uniform(.009, .014), location=e); bpy.context.object.data.materials.append(cm)
    me = bpy.data.meshes.new('d'); me.from_pydata(vs, [], fs); me.update(); return link(me, m, 'demet', False)

OTR = [((.92, .9, .82), 'ak'), ((.45, .16, .72), 'mor'), ((.95, .66, .05), 'sari')]     # papatya, adaçayı, kantaron
def otmat():
    g = mat('og', [(.04, .09, .012), (.13, .24, .03), (.28, .4, .09)], 14, bump=0, rand=.2)
    return g, [mat('oc' + n, [tuple(q * .75 for q in c), c], 5, bump=0, rand=.12) for c, n in OTR]

def otcu(snow=0, part='b'):
    """otçu kulübesi: yuvarlak saz kulübe, önünde ot demetlerinin asıldığı kurutma sırığı, sepetler ve taş havan"""
    reset(81); wd = mat('wd', WOOD, 5, (3, 3, .7), .6, snow=snow, rand=.2); rp = mat('rp', ROPE, 30, rand=.1); sz = mat('sz', STRAW, 9, bump=.2, snow=snow and SAZ_KAR, rand=.1); kl = mat('kl', [(.2, .12, .06), (.36, .24, .13), (.48, .34, .2)], 9, bump=.7, rand=.08); dk = mat('dk', [(.012, .008, .005), (.03, .02, .012)], 9)
    wk = mat('wk', [(.2, .12, .045), (.42, .28, .12), (.58, .42, .2)], 34, bump=.8, rand=.15); st = mat('st', STONE, 6, bump=.7, rand=.15); og, oc = otmat(); base(.70, snow, 1100, 10, 8)
    O = Vector((.13, .17, 0)); R = .29; H = .36
    n = 15
    for i in range(n): a = math.tau * i / n; v = O + Vector((math.cos(a), math.sin(a), 0)) * R; log(wd, v - Vector((0, 0, .03)), v + Vector((0, 0, H if part == 'b' else H * (.7 + .3 * random.random()))), .020, .016, bk=.3)
    if part == 'b':
        lathe(kl, [(R - .005, 0), (R + .008, H * .5), (R - .005, H + .02)], O, 60, .12)
        k = Vector((.42, -.91, 0)); y = Vector((.91, .42, 0))                                    # kapı bakana dönük
        me = bpy.data.meshes.new('k'); me.from_pydata([O + k * (R + .016) + y * (.085 * math.cos(t)) * (1 if z_ < .5 else 1) + Vector((0, 0, .0 if z_ < .5 else .185 + .075 * math.sin(t))) for t, z_ in [(0, 0), *((math.pi * q / 10, 1) for q in range(11)), (math.pi, 0)]], [], [tuple(range(13))]); link(me, dk, 'kapi', False)
        for s in (-1, 1): log(wd, O + k * (R + .03) + y * .10 * s, O + k * (R + .02) + y * .085 * s + Vector((0, 0, .28)), .016, bk=.2)
        log(wd, O + k * (R + .035) - y * .13 + Vector((0, 0, .275)), O + k * (R + .035) + y * .13 + Vector((0, 0, .275)), .015, bk=.2)
        A = O + Vector((0, 0, .86)); RB = .385; ZB = .315
        def cat(u, t):
            a = u * math.tau; o = Vector((math.cos(a), math.sin(a), 0)); e = O + o * RB + Vector((0, 0, ZB)); dn = (e - A).normalized(); nr = (o - dn * o.dot(dn)).normalized(); return A.lerp(e, t) + nr * (.03 * math.sin(t * math.pi)), dn, nr
        lathe(sz, [(0, .86), (.19, .59), (RB - .01, ZB)], O, 40)
        thatch(sz, cat, 13, 330, .15, .0065, .02)
        rope(rp, A - Vector((0, 0, .06)), (0, 0, 1), .045, 4, .012); demet(sz, None, A - Vector((0, 0, .06)), .11, .05, 40, False)
        for q in range(2): demet(og, oc[q], O + k * (R + .05) + y * (.16 if q else -.16) + Vector((0, 0, .29)), .13, .035, 34)
    P0, P1, h = Vector((-.50, -.44, 0)), Vector((-.12, -.10, 0)), .43                             # kurutma sırığı
    for v in (P0, P1): log(wd, v - Vector((0, 0, .03)), v + Vector((0, 0, h + .04)), .019, .015); rope(rp, v + Vector((0, 0, h)), (0, 0, 1), .021, 4)
    ek = (P1 - P0).normalized(); log(wd, P0 - ek * .06 + Vector((0, 0, h)), P1 + ek * .06 + Vector((0, 0, h)), .014, bk=.2)
    if part == 'b':
        for i in range(5): v = P0.lerp(P1, .12 + i * .19) + Vector((0, 0, h - .012)); rope(rp, v - Vector((0, 0, .02)), (0, 0, 1), .012, 3, .006); demet(og, oc[(0, 1, 2, 1, 0)[i]], v - Vector((0, 0, .02)), .185, .055, 60)
        for (x, y_, r), c in zip(((.40, -.30, .085), (.55, -.12, .07)), (oc[1], oc[2])): basket(wk, og, (x, y_, 0), r, 6, .02); demet(og, c, (x, y_, r * .5), r * 1.6, r * .9, 90, False)
        havan_m(st, wd, og, (.17, -.45, 0), 1.0)
    else:
        for i in range(3): log(wd, (.25 + i * .05, -.42, .025), (.45 + i * .05, -.2, .025), .022)
    render({'b': 'b_otcu', 's': 's_otcu'}[part] + ('_snow' if snow else ''), 84, 84, 25)

def havan_m(st, wd, og, p, k):
    lathe(st, [(0, 0), (.06 * k, 0), (.05 * k, .03 * k), (.075 * k, .075 * k), (.08 * k, .10 * k), (.064 * k, .10 * k), (.045 * k, .06 * k), (0, .06 * k)], p, 26, .12); p = Vector(p)
    lathe(og, [(.058 * k, .078 * k), (.03 * k, .088 * k), (0, .09 * k)], p, 14, .5); log(wd, p + Vector((.0, .0, .07 * k)), p + Vector((.05 * k, .05 * k, .20 * k)), .012 * k, .017 * k, seg=10, bk=.2)

def sifali(i):
    """haritadaki şifalı ot öbeği: 0 papatya, 1 adaçayı, 2 sarı kantaron"""
    reset(320 + i); og, oc = otmat(); pts = [(random.gauss(0, .075), random.gauss(0, .075), random.uniform(.6, 1)) for _ in range(130)]; blades(og, pts, (.08, .16), .0075); ym = mat('ym', [(.7, .42, .02), (.95, .65, .06)], 3, bump=0)
    for k in range((15, 17, 18)[i]):
        a = random.random() * math.tau; r = .16 * math.sqrt(random.random()); x, y = math.cos(a) * r, math.sin(a) * r; z = random.uniform(.13, .21)
        log(og, (x * .7, y * .7, 0), (x, y, z), .004, seg=5, rings=4)
        if i == 1:
            for q in range(6): bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=5, radius=.0155 - q * .0016, location=(x + random.uniform(-.004, .004), y, z - .015 + q * .017)); bpy.context.object.data.materials.append(oc[1])
        else:
            f = random.uniform(.017, .022)
            for q in range(7 if i == 0 else 5):
                b = math.tau * q / (7 if i == 0 else 5); bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=5, radius=1, location=(x + math.cos(b) * f, y + math.sin(b) * f, z)); o = bpy.context.object; o.scale = (f * .95, f * .55, f * .3); o.rotation_euler = (0, -.3, b); o.data.materials.append(oc[i])
            bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=6, radius=f * .55, location=(x, y, z + f * .2)); bpy.context.object.data.materials.append(ym)
    render(f'sot{i}', 30, 28, 8)

def otesya():
    """şifacının havanı ve ot sepeti (elde taşınan)"""
    reset(330); st = mat('st', STONE, 6, bump=.7, rand=0); wd = mat('wd', WOOD, 6); og, oc = otmat(); havan_m(st, wd, og, (0, 0, 0), 1.0); render('havan', 16, 18, 5)
    reset(331); og, oc = otmat(); wk = mat('wk', [(.2, .12, .045), (.42, .28, .12), (.58, .42, .2)], 34, bump=.8, rand=.15); basket(wk, og, (0, 0, 0), .082, 6, .02)
    for q in range(3): demet(og, oc[q], ((q - 1) * .035, (q - 1) * .02, .04), .15, .06, 46, False)
    render('c_ot', 20, 22, 6)

UN = [(.72, .66, .55), (.88, .84, .75), (.97, .95, .9)]; EKMEK = [(.30, .14, .045), (.55, .31, .11), (.74, .50, .23)]; TANE = [(.5, .32, .08), (.72, .52, .18), (.85, .66, .3)]
def tas_degirmen(st, st2, tn, un, p, k, d, u):
    """eyer biçimli öğütme taşı: çukur alt taş, üstünde el taşı, bir yanda tane bir yanda un"""
    p = Vector(p); n = 22; vs, fs = [], []; W, L, H = .11 * k, .20 * k, .085 * k
    for i in range(n + 1):
        for j in range(n + 1):
            a = i / n * 2 - 1; b = j / n * 2 - 1; r = (abs(a) ** 3.2 + abs(b) ** 3.2) ** (1 / 3.2); q = min(1, 1 / max(r, 1e-6)) if r > 1 else 1
            z = H * (1 - .42 * (1 - a * a) * (1 - .35 * b * b)) * (1 - .55 * max(0, r - .86) / .5); vs.append(p + u * (a * W * q) + d * (b * L * q) + Vector((0, 0, z + .006 * k * noise.noise(Vector((a * 3, b * 3, 1))))))
    m = n + 1
    for i in range(n):
        for j in range(n): fs.append((i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j))
    kn = [i * m for i in range(m)] + [n * m + j for j in range(1, m)] + [i * m + n for i in range(n - 1, -1, -1)] + [j for j in range(n - 1, 0, -1)]; t0 = len(vs)
    for q in kn: v = vs[q]; vs.append(Vector((p.x + (v.x - p.x) * .9, p.y + (v.y - p.y) * .9, 0)))
    for i in range(len(kn)): j = (i + 1) % len(kn); fs.append((kn[i], t0 + i, t0 + j, kn[j]))
    me = bpy.data.meshes.new('q'); me.from_pydata(vs, [], fs); me.update(); link(me, st, 'q')
    rock(st2, (.045 * k, .085 * k, .026 * k), p + d * -.02 * k + Vector((0, 0, H * .62)), math.atan2(u.y, u.x), .07, 3, boxy=.25)
    for i in range(46): t = random.uniform(.05, .17) * k; w = random.uniform(-.055, .055) * k; bpy.ops.mesh.primitive_uv_sphere_add(segments=6, ring_count=4, radius=.0065 * k, location=p + d * t + u * w + Vector((0, 0, H * .66 + .006 * k))); bpy.context.object.data.materials.append(tn)
    rock(un, (.05 * k, .035 * k, .012 * k), p - d * .15 * k + Vector((0, 0, H * .62)), math.atan2(d.y, d.x), .12, 3)

def kase(cl, dolu, p, r, tep=.35):
    lathe(cl, [(0, 0), (r * .5, 0), (r * .85, r * .3), (r, r * .62), (r * .93, r * .64), (r * .8, r * .45), (0, r * .42)], p, 26, .05); lathe(dolu, [(r * .9, r * .56), (r * .6, r * (.56 + tep * .55)), (r * .25, r * (.56 + tep * .95)), (0, r * (.56 + tep))], p, 26, .12)

def somun(m, p, r, rot=0.0):
    p = Vector(p); o = rock(m, (r * 1.3, r, r * .55), p, rot, .06, 3); a = Vector((math.cos(rot), math.sin(rot), 0)); b = Vector((-a.y, a.x, 0)); um = bpy.data.materials.get('unm') or mat('unm', UN, 6, bump=0)
    for t in (-.45, 0, .45): log(um, p + a * r * t - b * r * .45 + Vector((0, 0, r * .92)), p + a * r * (t + .15) + b * r * .45 + Vector((0, 0, r * .92)), r * .07, seg=5, rings=3, bk=0)
    return o

def ogutme(snow=0, part='b'):
    """öğütme taşı: post gölgelik altında büyük eyer taşı, tahıl sepetleri ve un kasesi"""
    reset(91); d = Vector((1, 1, 0)).normalized(); u = Vector((1, -1, 0)).normalized(); wd = mat('wd', WOOD, 5, (3, 3, .7), .6, snow=snow, rand=.2); rp = mat('rp', ROPE, 30, rand=.1); st = mat('st', [(.18, .17, .15), (.33, .315, .28), (.47, .45, .4)], 7, bump=.6, rand=.05, pit=.5); st2 = mat('st2', [(.1, .095, .09), (.2, .19, .18), (.3, .29, .27)], 7, bump=.5, rand=.1)
    tn = mat('tn', TANE, 12, bump=.2, rand=.2); un = mat('un', UN, 9, bump=.2, rand=.05); cl = mat('cl', [(.2, .08, .035), (.38, .17, .08), (.5, .26, .13)], 7, rand=.2); wk = mat('wk', [(.2, .12, .045), (.42, .28, .12), (.58, .42, .2)], 34, bump=.8, rand=.15); hd = mat('hd', [(.30, .19, .10), (.46, .32, .19), (.60, .45, .29)], 5, bump=.5, snow=snow, rand=.1); h2 = mat('h2', [(.24, .15, .08), (.38, .26, .15), (.50, .37, .23)], 5, bump=.5, snow=snow, rand=.1)
    base(.68, snow, 1000, 9, 9); X = .42; q = lambda x, y, z: Vector((x, y, z))
    for x in (-X, X):
        log(wd, q(x, .40, -.03), q(x, .40, .56), .021, .016, bk=.4); log(wd, q(x, -.10, -.03), q(x, -.10, .78), .021, .016, bk=.4)
        if part == 'b': rope(rp, q(x, .40, .53), (0, 0, 1), .025, 4); rope(rp, q(x, -.10, .74), (0, 0, 1), .025, 4)
    if part == 'b':
        log(wd, q(-X - .06, .40, .53), q(X + .06, .40, .53), .016, bk=.3); log(wd, q(-X - .06, -.10, .745), q(X + .06, -.10, .745), .016, bk=.3)
        cloth((hd, h2), q(-X - .07, .46, .52), q(X + .07, .46, .52), q(X + .07, -.17, .785), q(-X - .07, -.17, .785), .055, 28, 5)
        rock(st2, (.27, .20, .022), (.02, .03, 0), .1, .05, 4, boxy=.55); tas_degirmen(st, st2, tn, un, (.02, .02, .036), 1.45, Vector((1, 0, 0)), Vector((0, -1, 0)))
        basket(wk, tn, (-.36, .20, 0), .115, 90, .014); basket(wk, tn, (-.40, -.24, 0), .095, 80, .013); kase(cl, un, (.36, -.20, 0), .10); kase(cl, un, (.38, .16, 0), .085, .5)
        for i in range(5): a = -.2 + i * .1; log(tn, q(.02 + a * .5, .33, .02 + (i % 2) * .03), q(.24 + a * .5, .36, .03 + (i % 2) * .03), .018, .03, seg=8, rings=5)
        for i in range(50): a = random.random() * 6.3; r = random.uniform(.2, .4); bpy.ops.mesh.primitive_uv_sphere_add(segments=6, ring_count=4, radius=.007, location=(math.cos(a) * r, -.08 + math.sin(a) * r * .8, .012)); bpy.context.object.data.materials.append(tn)
    else: rock(st2, (.15, .10, .05), (0, -.05, 0), .3, .1, 4, boxy=.5); [log(wd, q(-.1 + i * .06, -.45, .025), q(.15 + i * .06, -.25, .025), .02) for i in range(3)]
    render({'b': 'b_ogut', 's': 's_ogut'}[part] + ('_snow' if snow else ''), 84, 84, 25)

def firin(snow=0, part='b'):
    """kerpiç kubbeli ekmek fırını: ağzında köz, yanında odun, önünde ekmek tahtası"""
    reset(92); d = Vector((1, 1, 0)).normalized(); u = Vector((1, -1, 0)).normalized(); kp = mat('kp', [(.20, .11, .055), (.36, .215, .115), (.50, .33, .19), (.60, .42, .26)], 6, bump=.7, snow=snow, rand=.04, kurum=[(.255, -.18, .375, .125), (.02, .12, .56, .085)]); st = mat('st', STONE, 6, bump=.8, snow=snow, rand=.25); dk = mat('dk', [(.010, .006, .004), (.03, .018, .01)], 9, rand=0); wd = mat('wd', WOOD, 5, (3, 3, .7), .6, rand=.2); ek = mat('ek', EKMEK, 7, bump=.4, rand=.18); un = mat('un', UN, 9, bump=.2); cl = mat('cl', [(.2, .08, .035), (.38, .17, .08), (.5, .26, .13)], 7, rand=.2); bk = mat('bk', [(.05, .03, .018), (.13, .085, .05), (.23, .16, .1)], 14, bump=.9, rand=.3); ic = mat('ic', [(.42, .27, .13), (.62, .44, .24), (.76, .58, .35)], 12, bump=.35, rand=.2); kz = bpy.data.materials.new('kz'); kz.use_nodes = True; b = kz.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (.6, .1, .01, 1); b.inputs['Emission Color'].default_value = (1, .30, .04, 1); b.inputs['Emission Strength'].default_value = 3.2
    base(.68, snow, 1000, 9, 12); O = Vector((.02, .12, 0)); k = Vector((.62, -.785, 0)).normalized(); y = Vector((-k.y, k.x, 0)); R = .37; T = .15
    n = 17
    for h in range(2):
        for i in range(n): a = math.tau * (i + h * .5) / n; v = O + Vector((math.cos(a), math.sin(a), 0)) * (R + .01); rock(st, (.055, .07, .045), (v.x, v.y, h * .072 - .01), a, .12, 3, boxy=.35)
    lathe(kp, [(R - .01, T - .02), (R - .02, T + .008), (0, T + .01)], O, 40, .05)
    if part == 'b':
        prof = [(math.cos(t) * (R - .035) , T + math.sin(t) * .36) for t in (math.pi / 2 * i / 12 for i in range(12))] + [(.06, T + .362), (.055, T + .40), (.035, T + .40), (.03, T + .34)]; lathe(kp, prof, O, 60, .06)
        def kemer(r, w, z0, m, em=0.0):
            P = [O + k * r + y * w + Vector((0, 0, z0))] + [O + k * (r - .35 * w * math.sin(math.pi * i / 14)) + y * (w * math.cos(math.pi * i / 14)) + Vector((0, 0, z0 + .055 + w * 1.05 * math.sin(math.pi * i / 14))) for i in range(15)] + [O + k * r - y * w + Vector((0, 0, z0))]; me = bpy.data.meshes.new('k'); me.from_pydata(P, [], [tuple(range(len(P)))]); link(me, m, 'agiz', False); return P
        P = kemer(R + .012, .115, T + .015, dk)
        for i in range(len(P) - 1): v = (P[i] + P[i + 1]) / 2 + k * .004; rock(st, (.030, .030, .026), v - Vector((0, 0, .02)), i, .12, 3, boxy=.3)
        for i in range(16): v = O + k * (R + .014) + y * random.uniform(-.085, .085) + Vector((0, 0, T + .014)); rock(kz if i % 3 else dk, (.018, .016, .012), v, i, .2, 2)
        rock(st, (.10, .14, .025), O + k * (R + .06) + Vector((0, 0, T - .05)), math.atan2(k.y, k.x), .07, 4, boxy=.6)
        C = Vector((-.30, -.36, 0)); ax = Vector((.80, -.6, 0)).normalized(); sy = Vector((-ax.y, ax.x, 0))                       # ekmek tahtası
        for s in (-1, 1): log(wd, C + ax * .13 * s - sy * .09 + Vector((0, 0, -.01)), C + ax * .13 * s - sy * .09 + Vector((0, 0, .10)), .018, bk=0); log(wd, C + ax * .13 * s + sy * .09 + Vector((0, 0, -.01)), C + ax * .13 * s + sy * .09 + Vector((0, 0, .10)), .018, bk=0)
        for i in range(5): v = sy * (-.10 + i * .05); log(wd, C - ax * .21 + v + Vector((0, 0, .115)), C + ax * .21 + v + Vector((0, 0, .115)), .026, wob=.06, bk=.1)
        for x, w, r in ((-.13, -.045, .058), (-.02, .05, .055), (.10, -.04, .060), (.13, .065, .045)): somun(ek, C + ax * x + sy * w + Vector((0, 0, .137)), r, random.random() * 3)
        for i in range(7): z = .035 + (i // 4) * .06; yarma(bk, ic, Vector((.40 + (i % 4) * .062 - (i // 4) * -.03, -.16 - (i % 4) * .01, z)), Vector((.47 + (i % 4) * .062 - (i // 4) * -.03, .08 - (i % 4) * .01, z)), .042, random.random() * 6)
        kase(cl, un, (.20, -.47, 0), .085); a, b = Vector((-.44, .06, 0)), Vector((-.20, .02, .60)); log(wd, a, b, .012, .013, bk=.1)
    else: [log(wd, (-.45 + i * .06, -.45, .025), (-.2 + i * .06, -.25, .025), .02) for i in range(3)]
    render({'b': 'b_firin', 's': 's_firin'}[part] + ('_snow' if snow else ''), 84, 84, 25)

def post(m, o, ex, ez, w, h, sar=.02, ic=None):
    """gerilmiş hayvan postu: dört bacaklı, kenarı girintili düz yüzey (ex: en ekseni, ez: boy ekseni)"""
    n = 64; nr = ex.cross(ez).normalized(); P = []; K = []
    for i in range(n):
        a = math.tau * i / n; c, s = math.cos(a), math.sin(a); r = .72 + .34 * abs(math.sin(2 * a)) ** 3.2 + .05 * (s < -.96) + .035 * noise.noise(Vector((c * 3, s * 3, w * 9))); P.append(Vector((c * w * r * 1.12, s * h * r * 1.12, 0)))
    vs = [o + nr * -sar]; fs = []
    for g in (.5, .8, 1):
        for p in P: vs.append(o + ex * p.x * g + ez * p.y * g + nr * (-sar * (1 - g * g)))
    for i in range(n):
        j = (i + 1) % n; fs.append((0, 1 + i, 1 + j))
        for g in range(2): fs.append((1 + g * n + i, 1 + (g + 1) * n + i, 1 + (g + 1) * n + j, 1 + g * n + j))
    me = bpy.data.meshes.new('po'); me.from_pydata(vs, [], fs); me.update(); link(me, m, 'post')
    kn = me.attributes.new('kenar', 'FLOAT', 'POINT')
    for i in range(len(vs)): kn.data[i].value = 0 if i == 0 else (.5, .8, 1)[(i - 1) // n]
    rs = random.getstate(); hv, hf = [], []                   # kenarda kısa tüyler (rastgele dizi bozulmasın)
    for i in range(n * 5):
        t = i / 5; p = P[int(t) % n].lerp(P[(int(t) + 1) % n], t % 1); y = (p.normalized() + Vector((random.uniform(-.5, .5), random.uniform(-.8, .2), 0))).normalized(); l = random.uniform(.010, .024); s = Vector((-y.y, y.x, 0)) * .0032
        q = [p * .97 - s, p * .97 + s, p + y * l]; k = len(hv); hv += [o + ex * v.x + ez * v.y + nr * .003 for v in q]; hf.append((k, k + 1, k + 2))
    random.setstate(rs); mh = bpy.data.meshes.new('tuy'); mh.from_pydata(hv, [], hf); mh.update(); link(mh, m, 'tuy', False)
    return [o + ex * P[i].x * .97 + ez * P[i].y * .97 for i in (8, 16, 24, 32, 40, 48, 56, 0)]

def gergef(wd, rp, m, o, ex, ez, w, h, e=.04):
    c = [o - ex * (w + e) - ez * (h + e), o + ex * (w + e) - ez * (h + e), o + ex * (w + e) + ez * (h + e), o - ex * (w + e) + ez * (h + e)]
    for i in range(4): a, b = c[i], c[(i + 1) % 4]; k = (b - a).normalized() * .05; log(wd, a - k, b + k, .017, .015, bk=.25); rope(rp, a, (b - a), .021, 3, .008)
    for p in post(m, o, ex, ez, w, h):
        v = p - o; x, z = v.dot(ex), v.dot(ez); t = min((w + e) / max(abs(x), 1e-4), (h + e) / max(abs(z), 1e-4)); log(rp, p, o + v * t, .0065, seg=6, rings=3, bk=0)

def gergi(snow=0, part='b'):
    """deri germe yeri: iki gergef, üstünde kazınan kütük, ham postlar"""
    reset(93); d = Vector((1, 1, 0)).normalized(); u = Vector((1, -1, 0)).normalized(); up = Vector((0, 0, 1)); wd = mat('wd', WOOD, 5, (3, 3, .7), .6, snow=snow, rand=.2); rp = mat('rp', ROPE, 30, rand=.1); h1 = mat('h1', [(.42, .27, .15), (.60, .42, .26), (.72, .55, .37)], 5, bump=.4, rand=.03); h2 = mat('h2', [(.26, .13, .06), (.42, .24, .12), (.55, .35, .19)], 5, bump=.4, rand=.03); fr = mat('fr', [(.10, .055, .028), (.22, .13, .07), (.36, .23, .13)], 24, bump=1, rand=.25); st = mat('st', STONE, 6, bump=.7, rand=.2); cl = mat('cl', [(.2, .08, .035), (.38, .17, .08), (.5, .26, .13)], 7, rand=.2); su = mat('su', [(.10, .055, .03), (.18, .10, .05)], 5, bump=.05, rough=.15)
    base(.70, snow, 1000, 9, 14)
    for o, ex, w, h, m in ((Vector((.20, .30, .37)), Vector((1, .22, 0)).normalized(), .235, .25, h1), (Vector((-.36, .10, .335)), Vector((.72, .70, 0)).normalized(), .185, .215, h2)):
        ez = (up + Vector((-ex.y, ex.x, 0)) * .22).normalized()
        if part == 'b': gergef(wd, rp, m, o, ex, ez, w, h)
        for s in (-1, 1):
            a = o + ex * (w + .04) * s; log(wd, a - ez * (h + .04) - up * .05, a + ez * (h + .10), .021, .017, bk=.2)
            if part == 'b': log(wd, a + ez * h * .6, a + Vector((-ex.y, ex.x, 0)) * .22 - up * (a.z), .014, bk=.2)
    if part == 'b':
        a, b = Vector((.02, -.42, .05)), Vector((.40, -.20, .235)); log(wd, a, b, .062, .068, bk=.1); log(wd, b - up * .02, Vector((.50, -.28, -.01)), .018, bk=.1); log(wd, b - up * .02, Vector((.36, -.05, -.01)), .018, bk=.1)   # kazıma kütüğü
        ax = (b - a).normalized(); y = ax.cross(up).normalized(); nz = y.cross(ax) * -1 if y.cross(ax).z < 0 else y.cross(ax); vs, fs = [], []
        for i in range(13):
            for j in range(15): t = math.pi * (j / 14 * 1.5 - .25); r = .074; k = i / 12; w = 1 + .12 * math.sin(k * 7); vs.append(a + ax * (.10 + k * .27) + y * math.cos(t) * r * w + nz * (math.sin(t) * r + .002))
        for i in range(12):
            for j in range(14): q = i * 15 + j; fs.append((q, q + 1, q + 16, q + 15))
        me = bpy.data.meshes.new('kd'); me.from_pydata(vs, [], fs); me.update(); link(me, h1, 'kd'); rock(st, (.05, .022, .012), a + ax * .30 + nz * .085, .6, .1, 3, boxy=.3)
        for i in range(3): log(fr, Vector((-.46 + i * .03, -.30 + i * .07, .045)), Vector((-.24 + i * .03, -.36 + i * .07, .045)), .045, wob=.35, bk=.2)
        log(fr, Vector((-.42, -.24, .115)), Vector((-.21, -.30, .115)), .042, wob=.35, bk=.2); kase(cl, su, (-.10, -.24, 0), .085, .02)
    render({'b': 'b_gergi', 's': 's_gergi'}[part] + ('_snow' if snow else ''), 84, 84, 25)

def zincir_esya():
    """işçilerin önündeki eşyalar ve simgeler"""
    d = Vector((1, 1, 0)).normalized(); u = Vector((1, -1, 0)).normalized(); up = Vector((0, 0, 1))
    def M(sd):
        reset(sd); return dict(st=mat('st', [(.18, .17, .15), (.33, .315, .28), (.47, .45, .4)], 7, bump=.6, pit=.5), s2=mat('s2', [(.1, .095, .09), (.2, .19, .18), (.3, .29, .27)], 7, bump=.5), tn=mat('tn', TANE, 12, bump=.2, rand=.2), un=mat('un', UN, 9, bump=.2), ek=mat('ek', EKMEK, 7, bump=.4, rand=.15), wd=mat('wd', WOOD, 5, (3, 3, .7), .6), rp=mat('rp', ROPE, 30), cl=mat('cl', [(.26, .10, .045), (.45, .21, .10), (.58, .32, .17)], 7), h1=mat('h1', [(.42, .27, .15), (.60, .42, .26), (.72, .55, .37)], 5, bump=.4), fr=mat('fr', [(.12, .065, .03), (.26, .15, .08), (.42, .27, .15)], 24, bump=1), wk=mat('wk', [(.2, .12, .045), (.42, .28, .12), (.58, .42, .2)], 34, bump=.8))
    m = M(94); tas_degirmen(m['st'], m['s2'], m['tn'], m['un'], (0, 0, 0), 1.0, d, u); render('degirmen', 28, 18, 6)
    m = M(95)
    for i in range(4): log(m['wd'], d * -.17 + u * (-.075 + i * .05) + up * .028, d * .17 + u * (-.075 + i * .05) + up * .028, .026, wob=.05, bk=.05)
    somun(m['ek'], d * -.10 - u * .02 + up * .052, .048, .5); rock(m['un'], (.062, .05, .034), d * .06 + up * .052, 0, .12, 3); rock(m['un'], (.045, .03, .005), d * .02 + u * .05 + up * .052, 0, .2, 3); render('hamur', 28, 18, 6)
    m = M(96); ex = d; ez = (up * .75 + (-u) * .66).normalized(); gergef(m['wd'], m['rp'], m['h1'], ez * .15 + up * .02, ex, ez, .125, .125, .028); render('gerpost', 30, 26, 6)
    m = M(97); kase(m['cl'], m['un'], (0, 0, -.13), .17, .62); render('ik_un', 26, 26, 13)
    m = M(98); somun(m['ek'], (0, 0, -.12), .155, .9); render('ik_ekmek', 26, 26, 13)
    m = M(99); post(m['fr'], Vector((0, 0, 0)), d, (up * .8 - u * .6).normalized(), .185, .20, .01); render('ik_hd', 26, 26, 13)
    m = M(100); basket(m['wk'], m['tn'], (0, 0, -.15), .185, 150, .022); render('ik_ta', 26, 26, 13)

# ---------------- maden, dokuma, tütsü, taşıma (23 Aralık) ----------------
BAKIR = [(.30, .10, .04), (.62, .25, .11), (.86, .44, .24)]; TUNC = [(.30, .17, .04), (.62, .40, .12), (.86, .64, .28)]
CEVHER = [(.05, .16, .11), (.12, .34, .24), (.26, .52, .38)]; ET = [(.22, .03, .02), (.42, .08, .05), (.60, .20, .14)]
def _y3(): return Vector((1, 1, 0)).normalized(), Vector((1, -1, 0)).normalized(), Vector((0, 0, 1))
def _koz(ad='kz', g=3.2):
    kz = bpy.data.materials.new(ad); kz.use_nodes = True; b = kz.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (.6, .1, .01, 1); b.inputs['Emission Color'].default_value = (1, .30, .04, 1); b.inputs['Emission Strength'].default_value = g; return kz
def kulce(m, p, rot=0.0, k=1.0): return rock(m, (.062 * k, .032 * k, .022 * k), p, rot, .05, 3, boxy=.55, taper=.2)

def dokum(snow=0, part='b'):
    """döküm ocağı: kil gövdeli dik fırın, tepesinde köz, yanında körük, önünde kalıp ve külçeler, cevher sepeti"""
    reset(111); d, u, up = _y3(); kp = mat('kp', [(.16, .085, .05), (.30, .17, .10), (.44, .27, .17), (.54, .36, .24)], 6, bump=.8, snow=snow, rand=.04, kurum=[(.10, .18, .73, .185), (.265, -.03, .27, .09)]); st = mat('st', STONE, 6, bump=.8, snow=snow, rand=.25); dk = mat('dk', [(.010, .006, .004), (.03, .018, .01)], 9, rand=0); wd = mat('wd', WOOD, 5, (3, 3, .7), .6, rand=.2); cl = mat('cl', [(.2, .08, .035), (.38, .17, .08), (.5, .26, .13)], 7, rand=.2); hd = mat('hd', [(.30, .17, .08), (.46, .29, .15), (.58, .40, .24)], 6, bump=.5, rand=.1); rp = mat('rp', ROPE, 30); ba = mat('ba', BAKIR, 8, bump=.15, rough=.35, rand=.1); cv = mat('cv', CEVHER, 7, bump=.7, rand=.25); wk = mat('wk', [(.2, .12, .045), (.42, .28, .12), (.58, .42, .2)], 34, bump=.8, rand=.15); kr = mat('kr', [(.008, .008, .008), (.03, .028, .026)], 9, bump=.7, rand=.2); kz = _koz()
    base(.68, snow, 1000, 9, 21); O = Vector((.10, .18, 0)); k = Vector((.62, -.785, 0)).normalized(); y = Vector((-k.y, k.x, 0))
    for h in range(2):
        for i in range(12): a = math.tau * (i + h * .5) / 12; v = O + Vector((math.cos(a), math.sin(a), 0)) * .27; rock(st, (.06, .075, .05), (v.x, v.y, h * .08 - .01), a, .12, 3, boxy=.35)
    if part == 'b':
        lathe(kp, [(.26, .10), (.25, .22), (.205, .42), (.165, .60), (.155, .70), (.115, .70), (.105, .64), (0, .62)], O, 56, .07)
        for i in range(26): a = random.random() * 6.3; r = .095 * math.sqrt(random.random()); rock(kz if i % 4 else kr, (.022, .02, .015), O + Vector((math.cos(a) * r, math.sin(a) * r, .635)), i, .2, 2)
        P = [O + k * .262 + y * .075 * math.cos(math.pi * i / 12) + up * (.125 + .10 * math.sin(math.pi * i / 12)) for i in range(13)]; me = bpy.data.meshes.new('a'); me.from_pydata(P, [], [tuple(range(13))]); link(me, dk, 'agiz', False)
        for i in range(12): rock(st, (.026, .026, .022), (P[i] + P[i + 1]) / 2 + k * .004 - up * .015, i, .12, 3, boxy=.3)
        for i in range(10): rock(kz, (.016, .014, .011), O + k * .268 + y * random.uniform(-.06, .06) + up * .125, i, .2, 2)
        # körük: iki deri tulum, borusu ocağa girer
        B = Vector((-.34, -.02, 0)); bx = (O - B); bx.z = 0; bx.normalize(); by = Vector((-bx.y, bx.x, 0))
        for s_ in (-1, 1): o = rock(hd, (.115, .075, .07), B + by * .085 * s_ + up * .01, math.atan2(bx.y, bx.x), .10, 4); log(wd, B + by * .085 * s_ - bx * .10 + up * .10, B + by * .085 * s_ - bx * .16 + up * .27, .012, seg=10); log(cl, B + by * .06 * s_ + bx * .10 + up * .05, B + bx * .24 + up * .07, .018, .015, seg=10, bk=0); rope(rp, B + by * .07 * s_ + bx * .095 + up * .05, bx, .026, 3, .007)
        # kalıp taşı, külçeler, cevher sepeti, pota
        K = Vector((.30, -.40, 0)); rock(st, (.13, .10, .045), K, .5, .06, 4, boxy=.6)
        for i in (-1, 0, 1): kulce(ba, K + Vector((.045 * i, .055 * i, .078)), -.6, .78)
        for (x, yy, r) in ((.02, -.50, .3), (.10, -.53, 1.2), (.055, -.505, .8)): kulce(ba, Vector((x, yy, .035 if r == .8 else 0)), r)
        basket(wk, cv, (-.24, -.36, 0), .095, 8, .02)
        for i in range(13): a = random.random() * 6.3; r = .07 * math.sqrt(random.random()); rock(cv, (.03, .025, .022), (-.24 + math.cos(a) * r, -.36 + math.sin(a) * r, .085), i, .25, 2)
        for i in range(12): rock(kr, (.032, .026, .02), (.46 + random.uniform(-.07, .07), -.10 + random.uniform(-.09, .09), random.choice((0, .02))), i, .25, 2)
    else:
        for i in range(3): log(wd, (-.45 + i * .06, -.45, .025), (-.2 + i * .06, -.25, .025), .02)
    render({'b': 'b_dokum', 's': 's_dokum'}[part] + ('_snow' if snow else ''), 84, 84, 25)

def tezgah(snow=0, part='b'):
    """ağırlıklı dik dokuma tezgâhı: sundurma altında çözgü ipleri, yarı dokunmuş kumaş, alt uçta kil ağırlıklar, iplik sepetleri"""
    reset(112); wd = mat('wd', WOOD, 5, (3, 3, .7), .6, snow=snow, rand=.2); rp = mat('rp', ROPE, 30, rand=.1); sz = mat('sz', STRAW, 9, bump=.2, snow=snow, rand=.1); ip = mat('ip', [(.62, .55, .42), (.80, .74, .60)], 20, bump=.1, rand=.05); km = mat('km', [(.70, .62, .46), (.86, .80, .64)], 40, (1, 6, 1), .5, rand=0); k2 = mat('k2', [(.40, .10, .05), (.62, .20, .10)], 40, (1, 6, 1), .5, rand=0); cl = mat('cl', [(.2, .08, .035), (.38, .17, .08), (.5, .26, .13)], 7, rand=.2); wk = mat('wk', [(.2, .12, .045), (.42, .28, .12), (.58, .42, .2)], 34, bump=.8, rand=.15); st = mat('st', STONE, 6, bump=.7, rand=.2)
    base(.70, snow, 1000, 9, 22); X = .44; Y0, Y1 = -.02, .40; H0, H1 = .84, .70
    for x in (-X, X):
        for y, h in ((Y0, H0), (Y1, H1)): log(wd, (x, y, -.03), (x, y, h), .025, .02); rope(rp, (x, y, h - .03), (0, 0, 1), .027, 4)
    if part == 'b':
        for y, h in ((Y0, H0), (Y1, H1)): log(wd, (-X - .08, y, h), (X + .08, y, h), .02)
        dn = Vector((0, Y1 - Y0, H1 - H0)).normalized(); nr = Vector((0, -dn.z, dn.y)); T0 = Vector((0, Y0 - .10, H0 + .055)); L = .62
        for i in range(9): x = -X - .06 + i * (2 * X + .12) / 8; log(wd, T0 + Vector((x, 0, 0)), T0 + Vector((x, 0, 0)) + dn * L, .012, wob=.1, seg=8, rings=5)
        thatch(sz, lambda q, t: (T0 + Vector(((q - .5) * 2 * (X + .10), 0, .012)) + dn * (t * L), dn, nr), 9, 300, .15, .0065, .022)
        # tezgâh
        W = .30; Yt = .02
        for s_ in (-1, 1): log(wd, (W * s_, Yt, -.02), (W * s_, Yt + .09, .70), .02, .017)
        log(wd, (-W - .06, Yt + .085, .67), (W + .06, Yt + .085, .67), .022, bk=.1); log(wd, (-W - .04, Yt - .015, .27), (W + .04, Yt - .015, .27), .012, bk=.1)
        n = 30
        for i in range(n): x = -W + .045 + i * (2 * W - .09) / (n - 1); log(ip, (x, Yt + .07, .66), (x, Yt - .02 + (.03 if i % 2 else 0), .12), .0042, seg=5, rings=3, bk=0)
        def bez(m, z0, z1): vs = [(x, Yt + .055 - (.66 - z) * .145 - .012, z) for z in (z0, z1) for x in (-W + .035, W - .035)]; me = bpy.data.meshes.new('b'); me.from_pydata([Vector(v) for v in vs], [], [(0, 1, 3, 2)]); link(me, m, 'bez', False); bpy.context.view_layer.objects.active = bpy.data.objects[-1]
        for z0, z1, m in ((.60, .66, km), (.575, .60, k2), (.50, .575, km), (.475, .50, k2), (.40, .475, km)): bez(m, z0, z1)
        for i in range(9): x = -W + .06 + i * (2 * W - .12) / 8; lathe(cl, [(0, 0), (.026, .004), (.03, .03), (.02, .055), (0, .058)], (x, Yt - .025, .075), 14, .05)
        for (x, y, r) in ((-.33, -.38, .085), (-.12, -.47, .075)): basket(wk, ip, (x, y, 0), r, 5, .02); [rock(ip, (.036, .036, .034), (x + math.cos(a) * r * .45, y + math.sin(a) * r * .45, r * .75), a, .06, 3) for a in (0, 2.1, 4.2)]
        for i in range(3): log(km if i % 2 == 0 else k2, (.20, -.42 + i * .02, .035 + i * .045), (.46, -.30 + i * .02, .035 + i * .045), .036, wob=.05, bk=0)     # sarılı kumaş topları
        rock(st, (.10, .08, .05), (.10, -.27, 0), .3, .1, 3, boxy=.4)
    else:
        for i in range(3): log(wd, (-.2 + i * .06, -.42, .025), (.1 + i * .06, -.26, .025), .02)
    render({'b': 'b_tezgah', 's': 's_tezgah'}[part] + ('_snow' if snow else ''), 84, 84, 25)

def tutsuhane(snow=0):
    """tütsühane: sivri sazlı dar kulübe; açık önünde asılı et ve balık, altında tüten köz çukuru"""
    reset(113); wd = mat('wd', WOOD, 5, (3, 3, .7), .6, snow=snow, rand=.2); rp = mat('rp', ROPE, 30, rand=.1); sz = mat('sz', STRAW, 9, bump=.2, snow=snow and SAZ_KAR, rand=.1); et = mat('et', ET, 9, bump=.5, rand=.2); bl = mat('bl', [(.30, .20, .11), (.52, .38, .22), (.70, .55, .36)], 12, bump=.3, rand=.15); st = mat('st', STONE, 6, bump=.8, snow=snow, rand=.25); kr = mat('kr', [(.008, .008, .008), (.03, .028, .026)], 9, bump=.7, rand=.2); dk = mat('dk', [(.012, .008, .005), (.035, .024, .014)], 9, rand=0); bk = mat('bk', [(.05, .03, .018), (.13, .085, .05), (.23, .16, .1)], 14, bump=.9, rand=.3); ic = mat('ic', [(.42, .27, .13), (.62, .44, .24), (.76, .58, .35)], 12, bump=.35, rand=.2); kz = _koz()
    base(.68, snow, 1000, 9, 23); X = .30; Y0, Y1 = -.10, .38; H = .44; T = .95
    for x in (-X, X):
        for y in (Y0, Y1): log(wd, (x, y, -.03), (x, y, H), .027, .022); rope(rp, (x, y, H - .03), (0, 0, 1), .029, 4)
    for i in range(12): y = Y0 + (Y1 - Y0) * i / 11; [log(wd, (s_ * X, y, 0), (s_ * X, y, H), .021, wob=.1, seg=9, rings=6) for s_ in (-1, 1)]     # yan duvarlar: dizili kazık
    for i in range(14): log(wd, (-X + i * 2 * X / 13, Y1, 0), (-X + i * 2 * X / 13, Y1, H + .1), .021, wob=.1, seg=9, rings=6)
    me = bpy.data.meshes.new('i'); me.from_pydata([(-X, Y1 - .02, 0), (X, Y1 - .02, 0), (X, Y1 - .02, .8), (-X, Y1 - .02, .8)], [], [(0, 1, 2, 3)]); link(me, dk, 'ic', False)
    for s_ in (-1, 1):
        A = Vector((0, 0, T)); E = Vector((s_ * (X + .13), 0, H - .06)); dn = (E - A).normalized(); nr = Vector((-dn.z * s_, 0, abs(dn.x))).normalized(); L = (E - A).length; ym = (Y0 + Y1) / 2; hy = (Y1 - Y0) / 2 + .09
        for y in (Y0 - .07, Y1 + .07): log(wd, A + Vector((0, y, 0)), E + Vector((0, y, 0)), .018)
        me = bpy.data.meshes.new('r'); me.from_pydata([A + Vector((0, ym - hy + .02, -.004)), A + Vector((0, ym + hy - .02, -.004)), E + Vector((0, ym + hy - .02, -.004)), E + Vector((0, ym - hy + .02, -.004))], [], [(0, 1, 2, 3)]); link(me, sz, 'altkat', False)
        thatch(sz, lambda q, t: (A + Vector((0, ym + (q - .5) * 2 * hy, .01)) + dn * (t * L), dn, nr), 13, 230, .15, .0068, .022)
    log(wd, (0, Y0 - .13, T + .01), (0, Y1 + .13, T + .01), .022); lathe(dk, [(0, 0), (.001, 0)], (0, 0, -1), 4)
    for z, yy in ((.47, Y0 + .02), (.64, Y0 + .10)): log(wd, (-X * (1 if z < .5 else .55), yy, z), (X * (1 if z < .5 else .55), yy, z), .012, bk=.1)
    for i in range(7):
        x = -.235 + i * .078
        rope(rp, (x, Y0 + .02, .455), (0, 0, 1), .006, 5, .004)
        if i % 2: o = rock(bl, (.017, .026, .072), (x, Y0 + .015, .285), 1.57, .10, 3); rock(bl, (.004, .024, .016), (x, Y0 + .015, .262), 1.57, .1, 2)
        else: rock(et, (.026, .020, .075), (x, Y0 + .015, .27), random.random(), .25, 3)
    for i in range(5): rock(et, (.024, .02, .055), (-.12 + i * .06, Y0 + .10, .50), i, .25, 3)
    C = Vector((0, -.05, 0))
    for i in range(10): a = math.tau * i / 10; rock(st, (.036, .032, .03), C + Vector((math.cos(a) * .13, math.sin(a) * .10, 0)), a, .14, 3)
    for i in range(22): a = random.random() * 6.3; r = math.sqrt(random.random()); rock(kz if i % 3 == 0 else kr, (.022, .018, .014), C + Vector((math.cos(a) * r * .10, math.sin(a) * r * .075, .012)), i, .2, 2)
    for i in range(6): z = .035 + (i // 3) * .06; yarma(bk, ic, Vector((.40 + (i % 3) * .06, -.32, z)), Vector((.46 + (i % 3) * .06, -.10, z)), .04, random.random() * 6)
    render('b_tutsu' + ('_snow' if snow else ''), 84, 92, 25)

def saman(snow=0):
    """saman yığını"""
    reset(127); wd = mat('wd', WOOD, 5, (3, 3, .7), .6, rand=.2, snow=snow); sz = mat('sz', STRAW, 9, bump=.2, rand=.1, snow=snow and SAZ_KAR); up = Vector((0, 0, 1))
    def yarim(q, t): a = q * math.tau; o = Vector((math.cos(a), math.sin(a), 0)); e = Vector((0, 0, .30)).lerp(o * .19, t) + up * .05 * math.sin(t * math.pi); dn = (o * .19 - Vector((0, 0, .30))).normalized(); return e, dn, (o - dn * o.dot(dn)).normalized()
    lathe(sz, [(.18, 0), (.16, .10), (.09, .22), (0, .30)], (0, 0, 0), 30, .1); thatch(sz, yarim, 9, 130, .12, .0065, .03); log(wd, (0, 0, 0), (0, 0, .38), .011, seg=8); render('sm_yigin' + ('_snow' if snow else ''), 32, 34, 9)

def tasima():
    """yerdeki yığınlar, saban, el arabası, sal, saman, ok sepeti, külçe kalıbı ve simgeler"""
    d, u, up = _y3()
    def M(sd): reset(sd); return dict(wd=mat('wd', WOOD, 5, (3, 3, .7), .6, rand=.2), rp=mat('rp', ROPE, 30), et=mat('et', ET, 7, bump=.4, rand=.15), yg=mat('yg', [(.62, .48, .36), (.80, .68, .54)], 9, bump=.3), km=mat('km', [(.55, .50, .40), (.76, .71, .60), (.88, .84, .74)], 9, bump=.3, rand=.05), fr=mat('fr', [(.12, .065, .03), (.26, .15, .08), (.42, .27, .15)], 24, bump=1, rand=.2), sz=mat('sz', STRAW, 9, bump=.2, rand=.1), wk=mat('wk', [(.2, .12, .045), (.42, .28, .12), (.58, .42, .2)], 34, bump=.8), st=mat('st', STONE, 6, bump=.6, rand=.15), ba=mat('ba', BAKIR, 8, bump=.15, rough=.3, rand=.08), tu=mat('tu', TUNC, 8, bump=.15, rough=.3, rand=.08), tz=mat('tz', [(.62, .62, .64), (.84, .84, .86), (.96, .96, .97)], 9, bump=.3, rand=.05), bl=mat('bl', [(.16, .20, .22), (.36, .42, .44), (.62, .66, .66)], 10, bump=.2), ku=mat('ku', [(.14, .035, .015), (.28, .09, .04), (.42, .17, .08)], 14, bump=.8, rand=.2), cu=mat('cu', [(.34, .24, .13), (.52, .40, .24), (.64, .52, .34)], 24, bump=.5, rand=.1), ip=mat('ip', [(.70, .62, .46), (.86, .80, .64)], 20, bump=.2), ky=mat('ky', [(.34, .08, .04), (.55, .17, .08)], 20, bump=.2), fl=mat('fl', [(.05, .055, .06), (.15, .16, .17), (.32, .33, .34)], 5, bump=.4))
    def kemik(m, a, b, r=.014):
        log(m['km'], a, b, r, seg=10, bk=.1); a, b = Vector(a), Vector(b); k = (b - a).normalized(); y = k.cross(up).normalized() if abs(k.z) < .9 else u
        for e in (a, b):
            for q in (-1, 1): rock(m['km'], (r * 1.35,) * 3, e + y * r * q - up * r * .6, 0, .05, 2)
    m = M(121)                                                   # av yığını: post üstünde etler, kemikler
    post(m['fr'], Vector((0, 0, .012)), d, u, .30, .20, 0)
    for i, (x, y, s_) in enumerate(((-.10, 0, 1.1), (.05, .03, 1.2), (-.02, -.09, .9), (.15, -.04, .8))): p = d * x + u * y; rock(m['et'], (.075 * s_, .05 * s_, .045 * s_), p + up * .02, i * 1.7, .18, 4); rock(m['yg'], (.055 * s_, .016, .008), p + up * (.088 * s_ + .012), i * 1.7 + .3, .2, 3)
    kemik(m, d * -.26 - u * .08 + up * .03, d * -.10 - u * .17 + up * .03, .016); kemik(m, d * .10 + u * .13 + up * .03, d * .27 + u * .05 + up * .035, .016); render('yg_av', 40, 28, 9)
    m = M(122)                                                   # mal yığını: rulo post, kemik, çakmak, sepet
    for i, (y, z) in enumerate(((-.06, .05), (.05, .05), (-.005, .135))): log(m['fr'], d * -.15 + u * y + up * z, d * .13 + u * y + up * z, .052, wob=.2, bk=.1); rope(m['rp'], d * -.02 + u * y + up * z, d, .056, 3, .007)
    kemik(m, d * .16 - u * .12 + up * .02, d * .26 + u * .05 + up * .03, .015); kemik(m, d * .14 + u * .02 + up * .02, d * .27 - u * .06 + up * .05, .015); [rock(m['fl'], (.03, .022, .016), d * -.22 + u * q * .06, q, .2, 2, boxy=.3) for q in (-1, 0, 1)]; render('yg_mal', 36, 26, 9)
    # saban: ağaç gövde, boyunduruğa giden ok, tutamak (sağa sürer)
    m = M(123); r = (d + u * -.0).normalized(); A = d * -.05; log(m['wd'], A - d * .02 + up * .02, A - d * .20 + up * .42, .017, .013, bk=.2); log(m['wd'], A - d * .16 + up * .33, A - d * .21 + up * .34 + u * .07, .012, seg=8); log(m['wd'], A - d * .16 + up * .33, A - d * .21 + up * .34 - u * .07, .012, seg=8); log(m['wd'], A - d * .06 + up * .06, A + d * .13 - up * .035, .026, .010, bk=0); log(m['wd'], A - d * .055 + up * .12, A + d * .55 + up * .36, .016, .012, bk=.5); rock(m['st'], (.05, .025, .016), A + d * .11 - up * .03, math.pi / 4, .1, 3, boxy=.3, tilt=(0, .3)); rope(m['rp'], A + d * .005 + up * .145, d, .025, 4, .008); render('sb_saban', 60, 44, 8)
    # iki tekerli araba: köylünün arkasında çekilir (sağa gider)
    m = M(124)
    def teker(c):
        lathe_ = []; n = 26
        for i in range(n): a0, a1 = math.tau * i / n, math.tau * (i + 1) / n; log(m['wd'], c + (d * math.cos(a0) + up * math.sin(a0)) * .125, c + (d * math.cos(a1) + up * math.sin(a1)) * .125, .017, seg=8, rings=2, bk=0)
        for i in range(3): a = math.pi * i / 3 + .3; v = d * math.cos(a) + up * math.sin(a); log(m['wd'], c - v * .12, c + v * .12, .013, seg=8, rings=3, bk=0)
        log(m['wd'], c - u * .025, c + u * .025, .032, seg=12, rings=2, bk=0)
    teker(-u * -.17 + up * .14); teker(u * .19 + up * .14); log(m['wd'], u * -.20 + up * .14, u * .22 + up * .14, .016)
    for i in range(6): y = -.13 + i * .052; log(m['wd'], d * -.21 + u * y + up * .20, d * .19 + u * y + up * .20, .025, wob=.06, bk=.05)
    for y in (-.15, .15): log(m['wd'], d * -.22 + u * y + up * .30, d * .20 + u * y + up * .30, .014); [log(m['wd'], d * x + u * y + up * .2, d * x + u * y + up * .31, .012, seg=8) for x in (-.2, 0, .18)]; log(m['wd'], d * .15 + u * y * .8 + up * .20, d * .50 + u * y * .55 + up * .27, .014, bk=.2)
    render('ar_bos', 56, 40, 10)
    for i in range(5): log(m['wd'], d * -.23 + u * (-.10 + (i % 3) * .10 + (i // 3) * .05) + up * (.265 + (i // 3) * .085), d * .20 + u * (-.10 + (i % 3) * .10 + (i // 3) * .05) + up * (.265 + (i // 3) * .085), .046, wob=.12, bk=.1)
    render('ar_odun', 56, 44, 10)
    m = M(125); teker(u * .17 + up * .14); teker(u * -.17 + up * .14); log(m['wd'], u * -.20 + up * .14, u * .22 + up * .14, .016)
    for i in range(6): y = -.13 + i * .052; log(m['wd'], d * -.21 + u * y + up * .20, d * .19 + u * y + up * .20, .025, wob=.06, bk=.05)
    for y in (-.15, .15): log(m['wd'], d * .15 + u * y * .8 + up * .20, d * .50 + u * y * .55 + up * .27, .014, bk=.2)
    for i, (x, y, z) in enumerate(((-.12, -.07, .22), (-.11, .08, .22), (.05, -.06, .22), (.07, .08, .22), (-.03, .01, .33))): rock(m['cu'], (.085, .07, .062), d * x + u * y + up * z, i, .10, 3); rope(m['rp'], d * x + u * y + up * (z + .115), up, .022, 2, .007)
    render('ar_cuval', 56, 46, 10)
    m = M(126)                                                   # sal
    for i in range(7): y = -.21 + i * .07; log(m['wd'], d * -.40 + d * random.uniform(-.03, .03) + u * y + up * .02, d * .40 + d * random.uniform(-.03, .03) + u * y + up * .02, .036, wob=.12, bk=.1)
    for x in (-.26, .26): log(m['wd'], d * x - u * .25 + up * .062, d * x + u * .25 + up * .062, .016); [rope(m['rp'], d * x + u * (-.21 + i * .07) + up * .025, d, .041, 2, .007) for i in range(7)]
    basket(m['wk'], m['bl'], d * -.30 + u * .10 + up * .05, .06, 7, .02); render('sl_sal', 72, 40, 20)
    saman()
    # simgeler
    m = M(128); [log(m['wd'], d * (-.12 + i * .035) - up * .17, d * (-.03 + i * .035) + up * .10, .009, seg=8, bk=0) for i in range(5)]; [rock(m['fl'], (.018, .010, .03), d * (-.027 + i * .035) + up * .10, .8, .1, 2, boxy=.2) for i in range(5)]; rope(m['rp'], d * -.02 - up * .06, (d * .3 + up), .085, 4, .011); render('ik_okd', 26, 26, 13)
    m = M(129); [kulce(m['ba'], d * x + u * y + up * z, -.78 + r, 1.75) for x, y, z, r in ((-.09, .03, -.13, .2), (.09, -.03, -.13, -.1), (.0, 0, -.05, .9))]; render('ik_bk', 26, 26, 13)
    m = M(130); [kulce(m['tu'], d * x + u * y + up * z, -.78 + r, 1.75) for x, y, z, r in ((-.09, .03, -.13, .2), (.09, -.03, -.13, -.1), (.0, 0, -.05, .9))]; render('ik_tn', 26, 26, 13)
    m = M(131); kase(m['wk'], m['tz'], (0, 0, -.14), .17, .75); [rock(m['tz'], (.022, .02, .018), d * (.05 * i) + up * .03 - u * .08, i, .2, 2, boxy=.6) for i in (-1, 0, 1)]; render('ik_tz', 26, 26, 13)
    m = M(132); o = rock(m['et'], (.15, .11, .085), d * -.02 - up * .07, .4, .12, 4); rock(m['yg'], (.11, .03, .016), d * -.03 + up * .055 - u * .05, .8, .15, 3); kemik(m, d * .09 + up * .02, d * .21 + up * .11, .022); render('ik_et', 26, 26, 13)
    m = M(133); [rock(m['ku'], (.034, .022, .125), d * x - up * .15, .5 + x, .22, 4) for x in (-.11, -.01, .09)]; log(m['wd'], d * -.19 + up * .11, d * .19 + up * .12, .013, seg=10); [rope(m['rp'], d * x + up * .10, up, .010, 3, .006) for x in (-.11, -.01, .09)]; render('ik_ke', 26, 26, 13)
    m = M(134); [log(m['ip' if i != 1 else 'ky'], d * -.16 + u * y + up * z, d * .16 + u * y + up * z, .062, wob=.05, bk=0) for i, (y, z) in enumerate(((-.065, -.09), (.065, -.09), (0, .02)))]; render('ik_km', 26, 26, 13)
    m = M(135)
    for i in range(150): a = random.random() * 6.3; q = math.sqrt(random.random()) * .045; o = d * math.cos(a) * q + u * math.sin(a) * q; k = 1 + 2.6 * abs(random.uniform(-1, 1)); log(m['sz'], o * 2.6 - up * .19, o * 2.4 + up * .15, .0055, seg=4, rings=2, bk=0)
    rope(m['rp'], -up * .02, up, .098, 5, .011); render('ik_sm', 26, 26, 13)

def kopru(yon, parca, snow=0):
    """tek karelik köprü parçası. yon: 'x' (oyunda i ekseni) ya da 'y' (j ekseni; Blender'da -y).
    parca: 0/1 döşeme (iki çeşit), 'f' ön korkuluk (köylünün önünde çizilir), 'a'/'b' kıyıya basan baş ve son"""
    reset({0: 201, 1: 202, 'f': 203, 'a': 204, 'b': 205}[parca] + (10 if yon == 'y' else 0))
    wd = mat('wd', WOOD, 5, (3, 3, .7), .6, snow=snow, rand=.22); tb = mat('tb', WOOD, 5, (.7, 3, 3) if yon == 'y' else (3, .7, 3), .6, snow=snow, rand=.3); rp = mat('rp', ROPE, 30, rand=.1)
    A, B = (Vector((1, 0, 0)), Vector((0, -1, 0))) if yon == 'x' else (Vector((0, -1, 0)), Vector((1, 0, 0)))   # A: boyunca, B: bakana doğru yan
    up = Vector((0, 0, 1)); W = .34
    def direk(t, b, h, r=.036): log(wd, A * t + B * b - up * .16, A * t + B * b + up * h, r, r * .85, seg=14); rope(rp, A * t + B * b + up * (h - .05), up, r + .004, 3)
    def halat(b):                                               # direkten kare kenarına sarkan halat (komşu karede sürer)
        n = 14
        for i in range(n):
            t0, t1 = -.5 + i / n, -.5 + (i + 1) / n; z = lambda t: .20 - .075 * (1 - (1 - 2 * abs(t)) ** 2)
            log(rp, A * t0 + B * b + up * z(t0), A * t1 + B * b + up * z(t1), .013, seg=8, rings=2, wob=.05, bk=0)
    if parca == 'f':
        direk(0, W, .26); halat(W)
    elif parca in (0, 1):
        for b in (-.24, .24): log(wd, A * -.52 + B * b - up * .055, A * .52 + B * b - up * .055, .045)
        n = 9
        for i in range(n):
            t = -.5 + (i + .5) / n; k = random.uniform(.33, .38); o = rock(tb, (.052, k, .020) if yon == 'x' else (k, .052, .020), A * t + B * random.uniform(-.015, .015) - up * .018, random.uniform(-.035, .035), .06, boxy=.86); o.rotation_euler.x += random.uniform(-.02, .02)
        direk(0, -W, .26); halat(-W); log(wd, A * 0 + B * W - up * .16, A * 0 + B * W + up * .02, .036)
    else:
        s_ = -1 if parca == 'a' else 1
        for b in (-.24, .24): log(wd, A * s_ * .46 + B * b - up * .05, A * s_ * .80 + B * b - up * .045, .045)
        for i in range(3):
            t = s_ * (.555 + i * .105); k = .37 - i * .015; rock(tb, (.050, k, .020) if yon == 'x' else (k, .050, .020), A * t - up * (.018 + i * .008), random.uniform(-.05, .05), .06, boxy=.86)
        for b in (-W, W): direk(s_ * .5, b, .34, .043)
        st = mat('st', STONE, 8, snow=snow, moss=.25)
        for i in range(6): b = random.uniform(.36, .52) * (1 if i % 2 else -1); z = random.uniform(.03, .06); rock(st, (z * 1.3, z, z * .8), A * s_ * random.uniform(.5, .8) + B * b, random.random() * 6, .13, 3, bury=.25)
    render(f'kp_{yon}{parca}' + ('_snow' if snow else ''), 104, 76, 34)

def oyunyeri(snow=0, part='b'):
    """çocuk oyun yeri: salıncak çatkısı (halat ve oturak kodla sallanır), tahterevalli kütüğü, denge kütükleri, oyuncaklar"""
    reset(221); wd = mat('wd', WOOD, 5, (3, 3, .7), .6, snow=snow, rand=.2); rp = mat('rp', ROPE, 30, rand=.1); sz = mat('sz', STRAW, 9, bump=.2, snow=snow, rand=.1); ic = mat('ic', [(.62, .44, .26), (.80, .62, .40)], 12, rand=.1)
    base(.74, snow, 1100, 11, 27)
    km = mat('km', SAND, 14, bump=.4, snow=snow, rand=0, tur='toprak'); rock(km, (.50, .44, .030), (.05, -.05, -.012), .3, .10, 4)
    up = Vector((0, 0, 1)); C = Vector((-.34, .06, 0)); H = .80; X = .33
    for s_ in (-1, 1):
        t = C + Vector((s_ * X, 0, H))
        for y in (-.20, .20): log(wd, C + Vector((s_ * (X + .03), y, -.03)), t + Vector((0, -y * .14, .05)), .026, .020)
        rope(rp, t, (1, 0, 0), .040, 5, .010)
    if part == 'b':
        log(wd, C + Vector((-X - .10, 0, H + .02)), C + Vector((X + .10, 0, H + .02)), .026)
        for s_ in (-1, 1): rope(rp, C + Vector((s_ * .11, 0, H + .02)), (1, 0, 0), .030, 4, .008)
        F = Vector((.36, .19, 0)); log(wd, F + Vector((-.10, .10, .055)), F + Vector((.10, -.10, .055)), .062)                 # tahterevalli kütüğü (ekrana dik)
        for x, y, h in ((-.06, -.52, .10), (.12, -.50, .16), (.28, -.42, .08)): log(wd, (x, y, -.02), (x, y, h), .058, .054); lathe(ic, [(.050, 0), (0, .002)], (x, y, h), 18)
        # tahta mamut ve saz bebek
        M = Vector((.44, -.17, 0)); d, u, _ = _y3(); rock(wd, (.062, .036, .040), M + up * .035, .78, .08, 3); rock(wd, (.032, .030, .034), M + d * .070 + up * .060, .78, .08, 3); [log(wd, M + d * x + u * y, M + d * x + u * y + up * .05, .011, seg=8) for x in (-.036, .036) for y in (-.018, .018)]; log(ic, M + d * .095 + up * .06, M + d * .125 + up * .035, .007, seg=8, bk=.4)
        B = Vector((-.30, -.36, 0)); log(sz, B, B + up * .11, .022, .016, seg=10); rock(sz, (.022, .022, .024), B + up * .105, 0, .06, 3); log(sz, B - d * .055 + up * .085, B + d * .055 + up * .085, .010, seg=8); rope(rp, B + up * .10, up, .017, 2, .004)
    else:
        for i in range(4): log(wd, (.05 + i * .02, -.45 + i * .07, .03), (.55 + i * .02, -.25 + i * .07, .03), .028)
    render(('b_oyun' if part == 'b' else 's_oyun') + ('_snow' if snow else ''), 96, 76, 26)

def oyun_esya():
    """tahterevalli tahtası (yatay), davul"""
    d, u, up = _y3()
    reset(231); wd = mat('wd', WOOD, 5, (3, 3, .7), .6, rand=.1); rp = mat('rp', ROPE, 30)
    for y in (-.032, .032): log(wd, d * -.44 + u * y, d * .44 + u * y, .034, wob=.08, bk=.1)
    for x in (-.30, 0, .30): rope(rp, d * x, d, .062, 3, .008)
    render('oy_tahta', 52, 12, 6)
    reset(232); wd = mat('wd', WOOD, 5, (3, 3, .7), .6, rand=.1); rp = mat('rp', ROPE, 30); dr = mat('dr', [(.66, .52, .38), (.86, .74, .58)], 10, bump=.2, rand=0); ky = mat('ky', [(.45, .10, .06), (.62, .18, .10)], 12, rand=0)
    lathe(wd, [(.085, 0), (.115, .05), (.130, .16), (.135, .20)], (0, 0, 0), 30, 0); lathe(dr, [(.139, .175), (.140, .205), (.12, .212), (0, .214)], (0, 0, 0), 30)
    for i in range(9): a0, a1 = math.tau * i / 9, math.tau * (i + .5) / 9; P = lambda a, r, z: Vector((math.cos(a) * r, math.sin(a) * r, z)); log(rp, P(a0, .139, .175), P(a1, .108, .045), .006, seg=6, rings=2, bk=0); log(rp, P(a1, .108, .045), P(a0 + math.tau / 9, .139, .175), .006, seg=6, rings=2, bk=0)
    lathe(ky, [(.142, .168), (.143, .182)], (0, 0, 0), 30); render('davul', 20, 20, 6)

JOBS = {'kopru': lambda: [kopru(y, p, k) for y in 'xy' for p in (0, 1, 'f', 'a', 'b') for k in (0, 1)], 'oyunyeri': lambda: [oyunyeri(), oyunyeri(1), oyunyeri(0, 's'), oyun_esya()],
        'maden':  lambda: [f(*a) for f in (dokum, tezgah) for a in ((0,), (1,), (0, 's'))] + [tutsuhane(0), tutsuhane(1), tasima()], 'maden1': lambda: [dokum(), dokum(1), dokum(0, 's')], 'maden2': lambda: [tezgah(), tezgah(1), tezgah(0, 's')], 'maden3': lambda: [tutsuhane(), tutsuhane(1)], 'tasima': tasima, 'zincir': lambda: [f(*a) for f in (ogutme, firin, gergi) for a in ((0,), (1,), (0, 's'))] + [zincir_esya()], 'otcu': lambda: [otcu(0), otcu(1), otcu(0, 's')] + [sifali(i) for i in range(3)] + [otesya()], 'odunluk': lambda: [odunluk(k, s, 'odl%d' % k if k < 4 else 'b_odunluk') for k in range(5) for s in (0, 1)] + [odunluk(-1), kutuk(0), kutuk(1), yakacak()], 'odunluk1': lambda: [odunluk(4, 0, 'b_odunluk'), kutuk(0), kutuk(1), yakacak()],
        'bos': lambda: None, 'hikaye': lambda: [hikaye('halka_a'), hikaye('halka_o'), hikaye('halka_a', 1), hikaye('halka_o', 1), hikaye('buz'), hikaye('sal'), hikaye('kazik'), hikaye('ikon')], 'cerceve': cerceve, 'logo': logo, 'manzara_acilis': lambda: manzara('aksam', 'acilis', (1800, 780), .045), 'simge': simge, 'tuccar': lambda: [tuccar(q) for q in ('tente', 'sergi', 'semer')], 'esya': esya, 'cayir': cayir, 'anit': lambda: [anit(s, p) for s in (0, 1) for p in (3,)] + [anit(0, 1), anit(0, 2)],
        'kule': lambda: [kule(s, p) for s in (0, 1) for p in 'bf'] + [kule(0, 's')],
        'kulekar': lambda: kule(1, 'f'), 'sazkar': lambda: [otcu(1), tutsuhane(1), saman(1), saman()], 'tentekar': lambda: tuccar('tente', 1), 'hikayekar': lambda: [hikaye('sal', 1), hikaye('kazik', 1)],
        'pazar': lambda: [pazar(0), pazar(1), pazar(0, 's')], 'pazar1': lambda: pazar(0),
        **{'manzara_' + q: (lambda q=q: manzara(q)) for q in ('gun', 'aksam', 'gece', 'kis')},
        'yol': lambda: [yol(i, s) for i in range(4) for s in (0, 1)],
        'ot': lambda: [ot(i, s) for i in range(4) for s in range(3)] + [cicek(i) for i in range(4)] + [cekic()]}
JOBS[JOB]()
