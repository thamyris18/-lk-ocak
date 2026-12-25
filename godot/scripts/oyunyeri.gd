## Çocuk oyun yeri: gündüz boş çocuklar gelir. Yer 0 salıncak, 1–2 tahterevalli, 3 kütük üstünde sıçrama, 4–5 çevrede kovalamaca.
## Çizimi world_view.draw_oyun; konumlar kare biriminde, yapının ortasına göre.
const YER := [Vector2(-0.34, -0.06), Vector2(0.64, -0.47), Vector2(0.08, 0.09), Vector2(-0.06, 0.52)]
const KUTUK := [Vector2(-0.06, 0.52), Vector2(0.12, 0.50), Vector2(0.28, 0.42)]
const R := 1.25      # kovalamaca halkası

static func olmaz(g) -> bool:
	return g.is_night() or g.hearth_time() or g.wk() == "rain" or g.hostile_active()

static func _halka_bos(g, b: Dictionary) -> bool:
	for k in 8:
		var p: Vector2 = Vector2(b.i + 0.5, b.j + 0.5) + Vector2.from_angle(TAU * k / 8.0) * R
		var i := floori(p.x)
		var j := floori(p.y)
		if not g.walk(i, j) or (g.bld_at[j * g.N + i] != null and g.bld_at[j * g.N + i].k != "road"):
			return false
	return true

## boştaki çocuk oyun yerine gider mi
static func dene(g, v: Dictionary) -> bool:
	if g.count("oyun") == 0 or olmaz(g):
		return false
	for b in g.bld:
		if b.k != "oyun" or not b.done or b.get("yk", false):
			continue
		var dolu := {}
		for o in g.vil:
			if o.job != null and o.job.type == "oyun" and is_same(o.job.b, b):
				dolu[int(o.job.n)] = 1
		var bos := range(4 + (2 if _halka_bos(g, b) else 0)).filter(func(n): return not dolu.has(n))
		if bos.is_empty():
			continue
		var n: int = bos[randi() % bos.size()]
		if dolu.has(1) != dolu.has(2):   # tahterevallide bekleyen varsa karşısına oturulur
			n = 2 if dolu.has(1) else 1
		if g.go_to(v, b.i, b.j):
			v.job = {"type": "oyun", "b": b, "n": n, "ph": "go", "pt": (7.0 + randf() * 9.0) * g.SF, "a": randf() * TAU}
			return true
	return false

static func adim(g, v: Dictionary, j: Dictionary, dt: float) -> void:
	if olmaz(g) or v.sick or not g.bld.any(func(q): return is_same(q, j.b)) or j.b.get("yk", false):
		v.job = null
		v.cool = randf() * 0.8
		return
	if j.ph == "go":
		if g.move(v, dt):
			j.ph = "work"
		return
	v.oyd = g.day   # bugün oynadı: gün başında keyfine eklenir
	v.an += dt * g.an_k
	j.pt -= dt
	if j.pt <= 0.0:
		v.job = null
		v.cool = 0.5 + randf() * 2.0
		return
	var o := Vector2(j.b.i + 0.5, j.b.j + 0.5)
	var h: Vector2
	match int(j.n):
		3:
			h = KUTUK[[0, 1, 2, 1][int(v.an / 0.8) % 4]]
		4, 5:
			j.a += dt * 1.5
			h = Vector2.from_angle(j.a) * R
		_:
			h = YER[int(j.n)]
	var e := Vector2(v.x, v.y)
	var y := e.lerp(o + h, minf(1.0, dt * (4.0 if j.n < 3 else 7.0)))
	v.x = y.x
	v.y = y.y
	if int(j.n) in [1, 2]:
		v.face = -1 if j.n == 1 else 1   # yüz yüze
	elif j.n > 0:
		var s := (y.x - y.y) - (e.x - e.y)
		if absf(s) > 0.0008:
			v.face = 1 if s > 0 else -1
	else:
		v.face = 1

## salıncakta ya da tahterevallide oturan: yapıyla birlikte çizilir
static func binik(v: Dictionary) -> bool:
	return v.job != null and v.job.type == "oyun" and v.job.ph == "work" and int(v.job.n) < 3
