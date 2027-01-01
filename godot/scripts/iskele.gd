## İskele: kıyıdan suya uzanan iki karelik döşeme (köprüyle aynı yapı: w/h/yon; ky: kıyı alçak uçta mı yüksek uçta mı).
## Ucunda balık tutulur (+1). "Sal" bilinince iskeleye bir kayık bağlanır: balıkçı kürek çekip açılır, tek seferde çok balık getirir.
## Kayıktaki köylünün iskeledeki yeri v.kyk'de durur: işi yarıda kesilirse oraya döner, kayıtta da orası yazılır.
const BOY := 2
const HIZ := 1.15

## uzun günde kayık bir kat değil yarım kat uzun kalır; günlük balık aynı
static func _uzun(g) -> float:
	return (g.SF + 3.0) / 4.0 if g.SF > 1.0 else 1.0

static func _su(g, i: int, j: int) -> bool:
	return g.inb(i, j) and g.is_water(i, j) and g.is_seen(i, j) and g.bld_at[j * g.N + i] == null and not g.spec_at.has(j * g.N + i)

## dokunulan kareye en uygun iskele: {i, j, w, h, yon, ky} ya da {}
static func bul(g, i: int, j: int) -> Dictionary:
	if not g.inb(i, j):
		return {}
	var iyi := {}
	var u := 1e9
	for dj in range(-2, 3):
		for di in range(-2, 3):
			var a := Vector2i(i + di, j + dj)
			if not g.inb(a.x, a.y) or not g.Kop._kiyi(g, a.x, a.y) or g.bld_at[a.y * g.N + a.x] != null:
				continue
			for d: Vector2i in g.DIRS4:
				var c := a + d
				var e := a + d * 2
				if not _su(g, c.x, c.y) or not _su(g, e.x, e.y) or not _su(g, e.x + d.x, e.y + d.y):
					continue
				if not g.tribes.is_empty() and g.tribe_near(c.x, c.y):
					continue
				if g.Saga.iz_yakin(g, c.x, c.y):
					continue
				# dokunulan kareye yakın, ucu en açık olan
				var m := (Vector2(c) + Vector2(e)) * 0.5
				var acik := 0
				for q: Vector2i in g.DIRS4:
					if _su(g, e.x + q.x, e.y + q.y):
						acik += 1
				var p: float = m.distance_squared_to(Vector2(i, j)) - acik * 0.3
				if p < u:
					u = p
					iyi = {"i": mini(c.x, e.x), "j": mini(c.y, e.y), "w": 2 if d.x != 0 else 1, "h": 2 if d.y != 0 else 1, "yon": 1 if d.y != 0 else 0, "ky": 0 if d.x + d.y > 0 else 1}
	return iyi

static func neden(g, i: int, j: int) -> String:
	if g.inb(i, j) and not g.is_seen(i, j):
		return "Burası henüz keşfedilmedi."
	return "İskele kıyıdan suya uzanır: kayasız bir kıyıya, önü açık suya dokun."

static func ekle(g, i: int, j: int, w: int, h: int, yon: int, ky: int, done: bool) -> Dictionary:
	var b: Dictionary = g.add_bld("iskele", i, j, done)
	b.w = w
	b.h = h
	b.yon = yon
	b.ky = ky
	for c in g.bld_cells(b):
		g.bld_at[c.y * g.N + c.x] = b
	g.Kop.acildi(g, b)
	return b

static func yonu(b: Dictionary) -> Vector2i:   # kıyıdan suya
	return (Vector2i(0, 1) if int(b.yon) == 1 else Vector2i(1, 0)) * (1 if int(b.ky) == 0 else -1)

static func kiyi(b: Dictionary) -> Vector2i:
	var d := yonu(b)
	return Vector2i(b.i, b.j) - d if int(b.ky) == 0 else Vector2i(b.i + b.w - 1, b.j + b.h - 1) - d

static func uc(b: Dictionary) -> Vector2i:
	return kiyi(b) + yonu(b) * BOY

static func bos(g, b: Dictionary, v: Dictionary) -> bool:
	return b.k == "iskele" and b.done and not b.get("yk", false) and not g.vil.any(func(o): return not is_same(o, v) and o.job != null and o.job.has("isk") and is_same(o.job.isk, b))

## kayığın gideceği su yolu: bağlandığı yerden açığa, kare kare
static func yol(g, b: Dictionary) -> Array:
	var a := uc(b) + yonu(b)
	if not _su(g, a.x, a.y):
		return []
	var on := {a: null}
	var s := [a]
	var uz := {a: 0}
	var aday := []
	var q := 0
	while q < s.size():
		var c: Vector2i = s[q]
		q += 1
		if uz[c] >= 3 and g.DIRS4.filter(func(d): return _su(g, c.x + d.x, c.y + d.y)).size() >= 3:
			aday.append(c)
		if uz[c] >= 7:
			continue
		for d: Vector2i in g.DIRS4:
			var e := c + d
			if not on.has(e) and _su(g, e.x, e.y):
				on[e] = c
				uz[e] = uz[c] + 1
				s.append(e)
	var h: Vector2i = aday[randi() % aday.size()] if not aday.is_empty() else s[-1]
	var L := []
	var k = h
	while k != null:
		L.push_front(Vector2(k) + Vector2(0.5, 0.5))
		k = on[k]
	return L

static func dene(g, v: Dictionary) -> bool:
	if not g.bld.any(func(b): return b.k == "iskele" and b.done):
		return false
	var kis: bool = g.season() == 3 or g.snow > 0.4
	for b in g.bld:
		if not bos(g, b, v) or g.d2(b.i, b.j, v.x, v.y) > 2500.0:
			continue
		var u := uc(b)
		var y := yol(g, b) if g.tech.has("sal") and not kis and g.day_frac() < 0.72 and g.day_frac() > 0.12 and not g.hostile_active() else []
		if not g.go_to(v, u.x, u.y):
			continue
		if y.size() >= 2:
			v.job = {"type": "kayik", "ph": "go", "isk": b, "b": b, "yol": y, "k": 0, "yn": int(b.yon)}
		else:
			var d := yonu(b)
			v.job = {"type": "fish", "ph": "go", "isk": b, "b": b, "spot": {"i": u.x, "j": u.y, "wa": d.x, "wb": d.y}}
		return true
	return false

static func adim(g, v: Dictionary, j: Dictionary, dt: float) -> void:
	match j.ph:
		"go":
			if g.move(v, dt):
				if g.hostile_active() or g.season() == 3:
					v.job = null
					return
				j.ph = "work"
				v.kyk = [v.x, v.y]
				v.x = j.yol[0].x
				v.y = j.yol[0].y
				j.a = "git"
			return
		"work":
			v.an += dt * g.an_k
	if j.a == "tut":
		v.timer -= dt
		if v.timer <= 0.0 or g.hostile_active():
			j.ok = v.timer <= 0.0
			j.a = "don"
			j.k = j.yol.size() - 1
		return
	if j.a == "git":
		j.yl = j.get("yl", 0.0) + dt
	if j.a == "git" and g.hostile_active():
		j.a = "don"
	var son: int = j.yol.size() - 1 if j.a == "git" else 0
	var h: Vector2 = j.yol[int(j.k)]
	var p := Vector2(v.x, v.y)
	var y := h - p
	if y.length() > 0.02:
		j.yn = 0 if absf(y.x) > absf(y.y) else 1
		v.face = 1 if y.x - y.y > 0 else -1
	p = p.move_toward(h, HIZ * dt)
	v.x = p.x
	v.y = p.y
	if p.distance_to(h) > 0.02:
		return
	if int(j.k) != son:
		j.k = int(j.k) + (1 if j.a == "git" else -1)
		return
	if j.a == "git":
		j.a = "tut"
		v.timer = g.emek(v, 6.0 / g.mult(v, "fish"), _uzun(g), 2.0)
		return
	karaya(v)
	if j.get("ok", false):
		g.xp_sefer(v, "fish", _uzun(g))
		v.carry = {"r": "et", "n": g.yuk((8 + (2 if g.age >= 2 else 0)) * _uzun(g)), "k": "fish"}
		g.Bal.tut(g, floori(j.yol[-1].x), floori(j.yol[-1].y), v.carry.n)
		g.qc_add("fish")
		if not g.first.has("kayik"):
			g.first.kayik = 1
			g.toast.emit("%s kayıkla açıldı, dolu dolu döndü." % v.name, false)
		g.to_drop(v)
	else:
		v.job = null

static func karaya(v: Dictionary) -> void:
	if v.has("kyk"):
		v.x = v.kyk[0]
		v.y = v.kyk[1]
		v.erase("kyk")
		v.path = []

## iskele kalkıyor: kayıktaki kıyıya döner
static func kalkti(g, b: Dictionary) -> void:
	var k := kiyi(b)
	for v in g.vil:
		if v.has("kyk") and is_same(g.bld_at[floori(v.kyk[1]) * g.N + floori(v.kyk[0])], null) and Rect2(b.i, b.j, b.w, b.h).has_point(Vector2(v.kyk[0], v.kyk[1])):
			v.x = k.x + 0.5
			v.y = k.y + 0.5
			v.erase("kyk")
