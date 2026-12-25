"""Taş halkanın kart resmi: haritadaki halkanın (yapilar.hikaye 'halka_a/o') göz hizasından, içinden bakılan hâli.
Çalıştır: python3 halka_on.py <çıktı klasörü> [örnek]   -> halka.png (saydam); godot/assets/manzara/halka.png (sahne.gd *halka)"""
import sys
if len(sys.argv) < 3: sys.argv.append('96')
sys.argv.insert(2, 'bos')
from yapilar import *

reset(71)
st = mat('st', [(.10, .10, .11), (.22, .22, .23), (.38, .38, .38), (.54, .53, .51)], 3.2, bump=1.0, moss=.3, rand=.18, pit=.8)
gr = mat('gr', [(.05, .075, .012), (.13, .17, .03), (.25, .25, .07)], 14, bump=0, rand=0)
n = 14; R = 1.62; P = []; ot = []
# kamera -y'den bakar; uzaktaki iki taşın arasından güneş görünür (a = 90° boşluğa gelir)
for i in range(n):
    a = math.tau * (i + .5) / n; h = .40 + .04 * random.uniform(-1, 1); v = Vector((math.cos(a) * R, math.sin(a) * R, 0)); P.append((a, v, h))
    on = math.sin(a) < -.35                                                  # yakındaki taşlar: ortası açık, yanlarda iki yıkık
    if on and abs(math.cos(a)) < .62: continue
    if on: h *= .62
    rock(st, (.09, .17, h), (v.x, v.y, -.03), a, .075, boxy=.74, taper=.13, tilt=(random.uniform(-.05, .05), random.uniform(-.05, .05)))
    for _ in range(46):
        q = random.random() * math.tau; r = random.uniform(.10, .30); ot.append((v.x + math.cos(q) * r, v.y + math.sin(q) * r * .7, random.uniform(.45, 1)))
for i in range(n):
    a0, a1 = P[i], P[(i + 1) % n]; a = math.tau * (i + 1) / n
    if math.sin(a) < .10 or i == 3: continue                                 # uzak yarının üst taşları; güneşin geçtiği boşluk da kapalı kalsın
    r = R * math.cos(math.pi / n); rock(st, (.10, .385, .062), (math.cos(a) * r, math.sin(a) * r, a0[2] + a1[2] - .05), a, .07, boxy=.8)
a = math.tau * 4 / n
r = R * math.cos(math.pi / n); rock(st, (.105, .40, .075), (math.cos(a) * r, math.sin(a) * r, P[3][2] + P[4][2] - .04), a, .07, boxy=.8)
rock(st, (.34, .17, .085), (0, -.15, -.01), .06, .07, boxy=.72)               # ortadaki sunak
for q in range(9):
    a = q * .7 + .3; x, y = math.cos(a) * .62, math.sin(a) * .62 - .15; rock(st, (.05, .045, .035), (x, y, 0), a, .14, 3, bury=.3)
    ot += [(x + random.uniform(-.1, .1), y + random.uniform(-.06, .06), random.uniform(.3, .7)) for _ in range(9)]
ot += [(random.uniform(-.4, .4), -.15 + random.uniform(-.26, .2), random.uniform(.3, .7)) for _ in range(60)]
blades(gr, ot, (.06, .13), .0065)
s = bpy.context.scene
c = bpy.data.cameras.new('c'); c.lens_unit = 'FOV'; c.angle = math.radians(38); o = bpy.data.objects.new('c', c); s.collection.objects.link(o); s.camera = o
o.location = (0, -6.4, 1.02); o.rotation_euler = (Vector((0, 0, .33)) - o.location).to_track_quat('-Z', 'Y').to_euler()
# güneş arkadan, alçaktan: taşların kenarı ışır, yüzü gökten aydınlanır
g = bpy.data.objects['sun']; g.rotation_euler = Vector((-.25, -1.0, -.42)).to_track_quat('-Z', 'Y').to_euler(); g.data.energy = 3.0; g.data.color = (1, .82, .6)
d = bpy.data.lights.new('on', 'SUN'); d.energy = 1.5; d.angle = .6; d.color = (.95, .93, 1.0); q = bpy.data.objects.new('on', d); s.collection.objects.link(q); q.rotation_euler = Vector((.35, 1.0, -.6)).to_track_quat('-Z', 'Y').to_euler()
s.render.resolution_x, s.render.resolution_y = 1200, 420; s.render.resolution_percentage = 100; s.render.filepath = f'{OUT}/halka.png'
bpy.ops.render.render(write_still=True)
