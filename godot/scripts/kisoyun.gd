## Çocukların kış oyunları: kardan adam, kartopu, kızak. Yalnız kışın gündüz; çalışan köylüyü ve benzetimi etkilemez.
## g.kardan = [{i, j, p}] (p 0–3: yapılan top); bahar gelince erir. Çizim: world_view.draw_kardan / _kis_ciz.
const COK := 3
const TOP_T := 1.7     # bir atış süresi

static func olmaz(g) -> bool:
	return g.season() != 3 or g.snow < 0.5 or g.is_night() or g.hearth_time() or g.hostile_active()

static func _bos(g, i: int, j: int) -> bool:
	return g.inb(i, j) and g.walk(i, j) and g.bld_at[j * g.N + i] == null and g.res_at[j * g.N + i] == null and g.is_seen(i, j)

static func _yer(g, r0: float, r1: float) -> Vector2i:
	var f: Dictionary = g.fire()
	for q in 14:
		var c := Vector2(f.i + 0.5, f.j + 0.5) + Vector2.from_angle(randf() * TAU) * randf_range(r0, r1)
		var k := Vector2i(floori(c.x), floori(c.y))
		if _bos(g, k.x, k.y):
			return k
	return Vector2i(-1, -1)

static func dene(g, v: Dictionary) -> bool:
	if olmaz(g):
		return false
	var s := ["kar", "top", "kiz"]
	s.shuffle()
	for k in s:
		if _kar(g, v) if k == "kar" else (_top(g, v) if k == "top" else _kiz(g, v)):
			return true
	return false

static func _kar(g, v: Dictionary) -> bool:
	var o = null
	for q in g.kardan:
		if q.p < 3.0 and g.vil.filter(func(x): return x.job != null and x.job.type == "kis" and x.job.k == "kar" and is_same(x.job.o, q)).size() < 2:
			o = q
	if o == null:
		if g.kardan.size() >= COK:
			return false
		var c := _yer(g, 4.0, 8.0)
		if c.x < 0 or g.kardan.any(func(q): return absi(q.i - c.x) + absi(q.j - c.y) < 3):
			return false
		o = {"i": c.x, "j": c.y, "p": 0.0}
		g.kardan.append(o)
	if not g.go_to(v, o.i, o.j):
		return false
	var n := 0 if not g.vil.any(func(x): return not is_same(x, v) and x.job != null and x.job.type == "kis" and x.job.k == "kar" and is_same(x.job.o, o)) else 1
	v.job = {"type": "kis", "k": "kar", "o": o, "n": n, "ph": "go", "pt": 14.0 * g.SF}
	return true

static func _top(g, v: Dictionary) -> bool:
	for x in g.vil:
		if x.child and not is_same(x, v) and x.job != null and x.job.type == "kis" and x.job.k == "top" and es(g, x) == null:
			var c: Array = x.job.c
			if g.go_to(v, floori(c[0] + 1.3), floori(c[1] - 1.3)):
				v.job = {"type": "kis", "k": "top", "c": c, "n": 1 - int(x.job.n), "ph": "go", "pt": 16.0 * g.SF}
				x.job.pt = 16.0 * g.SF
				return true
	var y := _yer(g, 3.5, 7.0)
	if y.x < 0 or not _bos(g, y.x + 1, y.y - 1) or not _bos(g, y.x - 1, y.y + 1) or not g.go_to(v, y.x, y.y):
		return false
	v.job = {"type": "kis", "k": "top", "c": [y.x + 0.5, y.y + 0.5], "n": 0, "ph": "go", "pt": 9.0 * g.SF}
	return true

static func _kiz(g, v: Dictionary) -> bool:
	if g.vil.any(func(x): return x.job != null and x.job.type == "kis" and x.job.k == "kiz"):
		return false
	var a := _yer(g, 4.0, 9.0)
	if a.x < 0:
		return false
	var D := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
	D.shuffle()
	for d in D:
		if range(1, 6).all(func(q): return _bos(g, a.x + d.x * q, a.y + d.y * q)) and g.go_to(v, a.x, a.y):
			v.job = {"type": "kis", "k": "kiz", "a": [a.x + 0.5, a.y + 0.5], "d": [d.x, d.y], "u": 0.0, "ph": "go", "pt": 20.0 * g.SF}
			return true
	return false

## kartopunda karşıdaki çocuk
static func es(g, v: Dictionary):
	for x in g.vil:
		if x.child and not is_same(x, v) and x.job != null and x.job.type == "kis" and x.job.k == "top" and x.job.c == v.job.c and int(x.job.n) != int(v.job.n):
			return x
	return null

static func adim(g, v: Dictionary, j: Dictionary, dt: float) -> void:
	if olmaz(g) or v.sick:
		v.job = null
		v.cool = randf() * 0.8
		return
	if j.ph == "go":
		if g.move(v, dt):
			j.ph = "work"
		return
	v.oyd = g.day   # oyun yerindeki gibi: bugün oynadı
	v.an += dt * g.an_k
	j.pt -= dt
	var h: Vector2
	match j.k:
		"kar":
			var s := -0.42 if j.n == 0 else 0.42
			h = Vector2(j.o.i + 0.5 + s, j.o.j + 0.5 - s)
			v.face = 1 if j.n == 0 else -1
			j.o.p = minf(3.0, j.o.p + dt / (7.0 * g.SF))
			if j.o.p >= 3.0:
				g.think(v, "kardan", 3, 2, "Kardan adam yaptı")
				if not g.first.has("kardan"):
					g.first.kardan = 1
					g.toast.emit("Çocuklar kardan adam yaptı.", false)
				j.pt = 0.0
		"top":
			var s := -0.85 if j.n == 0 else 0.85
			h = Vector2(j.c[0] + s, j.c[1] - s)
			v.face = 1 if j.n == 0 else -1
		"kiz":
			# 0–1 kayar, 1–3.4 kızağı çekerek geri yürür
			j.u = fmod(j.u + dt * g.an_k * 0.62, 3.4)
			var w: float = 1.0 - pow(1.0 - j.u, 1.6) if j.u < 1.0 else 1.0 - (j.u - 1.0) / 2.4
			h = Vector2(j.a[0] + j.d[0] * 4.6 * w, j.a[1] + j.d[1] * 4.6 * w)
			var yon: int = 1 if j.d[0] - j.d[1] > 0 else -1
			v.face = yon if j.u < 1.0 else -yon
			v.x = h.x
			v.y = h.y
	if j.pt <= 0.0:
		v.job = null
		v.cool = 0.5 + randf() * 2.0
		return
	v.x = lerpf(v.x, h.x, minf(1.0, dt * 6.0))
	v.y = lerpf(v.y, h.y, minf(1.0, dt * 6.0))

static func gun(g) -> void:
	if g.season() != 3:
		g.kardan = []

static func oku(d) -> Array:
	var L := []
	if d is Array:
		for e in d:
			L.append({"i": int(e[0]), "j": int(e[1]), "p": float(e[2])})
	return L
