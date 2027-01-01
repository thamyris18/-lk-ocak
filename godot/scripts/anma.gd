extends RefCounted
## Mezar ziyareti: ölenin ailesi ve dostları bir yıl boyunca arada bir mezarına gider, çiçek (kışın çam dalı) bırakır, biraz başında durur.
## Game.anma = {"l": [{v: giden köylünün kimliği, ad: ölen, d: gidebileceği gün, son}], "c": [[i, j, gün, kaç, kış mı]]} (kayda girer).

const COK := 24          # en çok bu kadar söz
const ARA := 5           # iki ziyaret arası (gün)
const YIL := 20
const KAL := 6           # bırakılan çiçek kaç gün durur

static func bos() -> Dictionary:
	return {"l": [], "c": []}

## v öldü (ilişkiler silinmeden çağrılır)
static func oldu(g, v: Dictionary) -> void:
	g.anma.l = g.anma.l.filter(func(q): return int(q.v) != int(v.get("id", -1)))
	if g.tore.has("yak"):
		return   # külü savrulur, mezarı olmaz
	var id := int(v.get("id", -1))
	for o in g.vil:
		if o.child and float(o.grow) < 0.5:
			continue
		if int(o.get("mate", -1)) == id or o.get("pa", []).has(id) or v.get("pa", []).has(int(o.id)) or int(o.rel.get(str(id), 0)) >= g.FRIEND:
			g.anma.l.append({"v": int(o.id), "ad": v.name, "d": g.day + 2, "son": g.day + YIL})
	while g.anma.l.size() > COK:
		g.anma.l.pop_front()

static func gun(g) -> void:
	g.anma.l = g.anma.l.filter(func(q): return int(q.son) >= g.day)
	g.anma.c = g.anma.c.filter(func(q): return g.day - int(q[2]) < KAL)

static func dene(g, v: Dictionary) -> bool:
	var f: float = g.day_frac()
	if f < 0.12 or f > 0.7 or g.wk() == "rain" or g.wk() == "harsh" or g.hostile_active():
		return false
	for q in g.anma.l:
		if int(q.v) != int(v.id) or int(q.d) > g.day:
			continue
		if g.bodies.any(func(b): return b.name == q.ad):
			return false   # henüz gömülmedi
		var iyi = null
		var u := 1e9
		for b in g.bld:
			if b.k == "grave" and b.done and not b.get("yk", false):
				var d: float = g.d2(b.i, b.j, v.x, v.y)
				if d < u:
					u = d
					iyi = b
		q.d = g.day + ARA
		if iyi == null or not g.go_to(v, iyi.i, iyi.j):
			return false
		v.job = {"type": "anma", "b": iyi, "ad": q.ad, "ph": "go"}
		return true
	return false

static func adim(g, v: Dictionary, j: Dictionary, dt: float) -> void:
	if not g.bld.has(j.b) or g.hostile_active():
		v.job = null
		return
	if j.ph == "go":
		if g.move(v, dt):
			j.ph = "birak"
			v.x = j.b.i + 0.30
			v.y = j.b.j + 0.98
			v.face = 1
			v.an = 0.0
			v.timer = 2.2
		return
	v.an += dt * g.an_k
	v.timer -= dt
	if v.timer > 0.0:
		return
	if j.ph == "birak":
		j.ph = "dur"
		v.timer = 9.0
		var c = null
		for q in g.anma.c:
			if int(q[0]) == int(j.b.i) and int(q[1]) == int(j.b.j):
				c = q
		if c == null:
			g.anma.c.append([int(j.b.i), int(j.b.j), g.day, 1, 1 if g.season() == 3 else 0])
		else:
			c[2] = g.day
			c[3] = mini(4, int(c[3]) + 1)
			c[4] = 1 if g.season() == 3 else 0
		return
	g.think(v, "anma", 4, 3, "%s anısına mezara çiçek bıraktı" % j.ad)
	v.str = maxf(0.0, float(v.get("str", 0.0)) - 10.0)
	g.vlog(v, "%s anısına mezara çiçek bıraktı." % j.ad)
	if not g.first.has("anma"):
		g.first.anma = 1
		g.say("%s, %s anısına mezara çiçek bıraktı." % [v.name, j.ad], false, v.x, v.y)
	v.job = null
	v.cool = 1.0
