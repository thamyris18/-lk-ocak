"""Kodla çizilen yapıların yerine Blender'da modellenip ışıklandırılan resimler.
Çalıştır: python yapilar.py <çıktı klasörü> <iş> [örnek]   (pip install bpy; işler JOBS sözlüğünde)
Ölçek: 1 birim = 1 kare; izometrik kamera (yükseklik 30°, dönüş 45°) 64×32'lik kareye birebir oturur. K=4 piksel/oyun birimi."""
import bpy, sys, math, random
from mathutils import Vector, Matrix, noise
OUT, JOB = sys.argv[1], sys.argv[2]
SAMP = int(sys.argv[3]) if len(sys.argv) > 3 else 96
K = 4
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
    bpy.data.objects.remove(o)

# ---------------- malzemeler ----------------
def ramp(nt, fac, stops):
    r = nt.nodes.new('ShaderNodeValToRGB'); e = r.color_ramp.elements
    while len(e) < len(stops): e.new(0.5)
    for q, (p, c) in zip(e, stops): q.position = p; q.color = (*c, 1)
    nt.links.new(fac, r.inputs[0]); return r.outputs[0]

def mat(name, cols, scale=6, stretch=(1, 1, 1), bump=0.35, moss=0.0, snow=False, rand=0.25, rough=0.9, pit=0.0):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; L = nt.links.new; N = nt.nodes.new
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
    # parça parça açık/koyu
    hs = N('ShaderNodeHueSaturation'); mr = N('ShaderNodeMapRange'); L(oi.outputs['Random'], mr.inputs[0])
    mr.inputs['To Min'].default_value = 1 - rand; mr.inputs['To Max'].default_value = 1 + rand
    L(mr.outputs[0], hs.inputs['Value']); L(col, hs.inputs['Color']); col = hs.outputs[0]
    # çukurlar koyu
    ao = N('ShaderNodeAmbientOcclusion'); ao.inputs['Distance'].default_value = 0.12; ao.samples = 6
    ar = ramp(nt, ao.outputs['AO'], [(0.25, (0.28, 0.24, 0.22)), (0.95, (1, 1, 1))])
    mx = N('ShaderNodeMixRGB'); mx.blend_type = 'MULTIPLY'; mx.inputs[0].default_value = 0.9; L(col, mx.inputs[1]); L(ar, mx.inputs[2]); col = mx.outputs[0]
    ge = N('ShaderNodeNewGeometry'); sx = N('ShaderNodeSeparateXYZ'); L(ge.outputs['Normal'], sx.inputs[0])
    n2 = N('ShaderNodeTexNoise'); n2.inputs['Scale'].default_value = 5; n2.inputs['Detail'].default_value = 6; L(ge.outputs['Position'], n2.inputs['Vector'])
    def cover(col, color, lo, hi, amt):
        s_ = N('ShaderNodeMath'); s_.operation = 'ADD'; L(sx.outputs['Z'], s_.inputs[0])
        t = N('ShaderNodeMath'); t.operation = 'MULTIPLY_ADD'; L(n2.outputs['Fac'], t.inputs[0]); t.inputs[1].default_value = amt; t.inputs[2].default_value = -amt / 2
        L(t.outputs[0], s_.inputs[1])
        f = N('ShaderNodeMapRange'); f.inputs['From Min'].default_value = lo; f.inputs['From Max'].default_value = hi; L(s_.outputs[0], f.inputs[0])
        q = N('ShaderNodeMixRGB'); L(f.outputs[0], q.inputs[0]); L(col, q.inputs[1]); q.inputs[2].default_value = (*color, 1)
        return q.outputs[0]
    if moss: col = cover(col, (0.075, 0.105, 0.018), 1.0 - moss * .5, 1.25 - moss * .5, 2.6)
    if snow: col = cover(col, (0.6, 0.66, 0.76), 0.42, 0.6, 0.9)
    L(col, b.inputs['Base Color'])
    bp = N('ShaderNodeBump'); bp.inputs['Strength'].default_value = bump; bp.inputs['Distance'].default_value = 0.03
    L(n.outputs['Fac'], bp.inputs['Height']); L(bp.outputs[0], b.inputs['Normal'])
    return m

STONE = [(0.045, 0.043, 0.036), (0.13, 0.125, 0.105), (0.25, 0.24, 0.205), (0.37, 0.355, 0.31)]
WOOD = [(0.045, 0.028, 0.014), (0.16, 0.1, 0.05), (0.29, 0.195, 0.105), (0.42, 0.3, 0.175)]
STRAW = [(0.22, 0.13, 0.045), (0.46, 0.31, 0.12), (0.62, 0.45, 0.2)]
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

def log(m, a, b, r, r2=None, wob=0.12, seg=18, rings=14):
    a, b = Vector(a), Vector(b); r2 = r if r2 is None else r2
    d = b - a; q = d.to_track_quat('Z', 'Y').to_matrix(); sd = Vector((random.random() * 50,) * 3)
    vs, fs = [], []
    for i in range(rings + 1):
        t = i / rings; rr = r + (r2 - r) * t
        bend = Vector((noise.noise(Vector((t * 2, 0, 0)) + sd), noise.noise(Vector((0, t * 2, 5)) + sd), 0)) * r * 0.9 * math.sin(t * math.pi)
        for s in range(seg):
            an = math.tau * s / seg
            c = Vector((math.cos(an), math.sin(an), 0))
            k = 1 + wob * noise.noise(Vector((c.x * 1.6, c.y * 1.6, t * d.length * 5)) + sd)
            vs.append(a + d * t + q @ (c * rr * k + bend))
    for i in range(rings):
        for s in range(seg):
            fs.append((i * seg + s, i * seg + (s + 1) % seg, (i + 1) * seg + (s + 1) % seg, (i + 1) * seg + s))
    me = bpy.data.meshes.new('l'); me.from_pydata(vs, [], fs + [tuple(range(seg))[::-1], tuple(range(rings * seg, (rings + 1) * seg))]); me.update()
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
        st = mat('sz', STRAW, 9, (1, 1, 1), 0.2, snow=snow, rand=0)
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

JOBS = {'cayir': cayir, 'anit': lambda: [anit(s, p) for s in (0, 1) for p in (3,)] + [anit(0, 1), anit(0, 2)],
        'kule': lambda: [kule(s, p) for s in (0, 1) for p in 'bf'] + [kule(0, 's')],
        'yol': lambda: [yol(i, s) for i in range(4) for s in (0, 1)],
        'ot': lambda: [ot(i, s) for i in range(4) for s in range(3)] + [cicek(i) for i in range(4)] + [cekic()]}
JOBS[JOB]()
