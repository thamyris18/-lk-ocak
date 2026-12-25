## Düğün: iki köylü eş olunca o akşam ateş başında karşılıklı durur, köylüler çevrelerinde oturur, kaval ve davul çalar.
## g.dugun = {} ya da {a, b (kimlikler), d (gün), ok (ikisi de yerinde), n (ertelenme)}; kayda girer.
const BEKLE := 3       # yağmur ya da tehlike yüzünden en çok bu kadar gün ertelenir

static func basla(g, a: Dictionary, b: Dictionary) -> void:
	g.dugun = {"a": int(a.id), "b": int(b.id), "d": g.day, "ok": false, "n": 0}
	g.say("%s ile %s evleniyor: düğün bu akşam ateş başında!" % [a.name, b.name], false, a.x, a.y)

static func bugun(g) -> bool:
	return not g.dugun.is_empty() and int(g.dugun.d) == g.day

## tören sürüyor
static func suruyor(g) -> bool:
	return bugun(g) and g.hearth_time() and not g.hostile_active() and g.wk() != "rain"

static func gelin_mi(g, v: Dictionary) -> bool:
	return not g.dugun.is_empty() and (int(v.id) == int(g.dugun.a) or int(v.id) == int(g.dugun.b))

## ikisinin ortası: ateşin bakana yakın yanında, boş bir yerde
static func orta(g) -> Vector2:
	var f: Dictionary = g.fire()
	for r in [1.9, 2.4, 2.9]:
		for q in [0, 1, -1, 2, -2, 3, -3, 4]:
			var c: Vector2 = Vector2(f.i + 0.5, f.j + 0.5) + Vector2.from_angle(PI * 0.25 + q * PI * 0.25) * r
			if g.walk(floori(c.x), floori(c.y)) and g.bld_at[floori(c.y) * g.N + floori(c.x)] == null:
				return c
	return Vector2(f.i + 1.8, f.j + 1.8)

## oturacaklar gelinle damadın yerini boş bırakır
static func yakin(g, x: float, y: float) -> bool:
	return suruyor(g) and orta(g).distance_to(Vector2(x, y)) < 0.95

static func dene(g, v: Dictionary) -> bool:
	if not suruyor(g) or not gelin_mi(g, v):
		return false
	var c := orta(g)
	var n := 0 if int(v.id) == int(g.dugun.a) else 1
	if not g.go_to(v, floori(c.x), floori(c.y)):
		return false
	var s := -0.21 if n == 0 else 0.21
	v.job = {"type": "dugun", "ph": "go", "n": n, "sx": c.x + s, "sy": c.y - s}
	return true

static func adim(g, v: Dictionary, j: Dictionary, dt: float) -> void:
	if not suruyor(g) or v.sick:
		v.job = null
		v.cool = randf() * 0.8
		return
	if j.ph == "go":
		if g.move(v, dt):
			j.ph = "sit"
		return
	v.x += (j.sx - v.x) * minf(1.0, dt * 3.0)
	v.y += (j.sy - v.y) * minf(1.0, dt * 3.0)
	v.face = 1 if j.n == 0 else -1
	v.an += dt * g.an_k
	if g.dugun.ok:
		return
	var o = g.vil_by_id(int(g.dugun.b if j.n == 0 else g.dugun.a))
	if o != null and o.job != null and o.job.type == "dugun" and o.job.ph == "sit":
		g.dugun.ok = true
		var a = g.vil_by_id(int(g.dugun.a))
		var b = g.vil_by_id(int(g.dugun.b))
		g.add_mood(2, 2)
		g.Oyku.yaz(g, "dugun", "%s ile %s ateş başında evlendi." % [a.name, b.name])
		g.toast.emit("Düğün başladı: %s ile %s el ele, köy ateşin çevresinde." % [a.name, b.name], false)

## gün başı: biten düğün kapanır, yapılamayan ertelenir
static func gun(g) -> void:
	if g.dugun.is_empty() or int(g.dugun.d) >= g.day:
		return
	if g.dugun.ok or int(g.dugun.n) >= BEKLE or g.vil_by_id(int(g.dugun.a)) == null or g.vil_by_id(int(g.dugun.b)) == null:
		g.dugun = {}
		return
	g.dugun.d = g.day
	g.dugun.n = int(g.dugun.n) + 1

static func oku(d) -> Dictionary:
	if not d is Dictionary or d.is_empty():
		return {}
	return {"a": int(d.a), "b": int(d.b), "d": int(d.d), "ok": bool(d.get("ok", false)), "n": int(d.get("n", 0))}
