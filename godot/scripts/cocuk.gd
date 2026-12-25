## Büyük çocuklar oyun aralarında yardım eder: kuyudan bir kap su, çalıdan bir avuç yemiş ya da bir ustanın yanında çıraklık.
## Katkı küçük başlar, on yaşından sonra kendi yediği kadar getirir; büyüyünce o işte biraz bilgilidirler.
const YAS := 0.45      # büyümenin bu kadarını geçen çocuk (6 yaş)
const GENC := 0.72     # on yaş ve üstü
const COK := 2        # günde kaç yardım (×GU)
const COK_GENC := 5
const IS := {"build": "build", "farm": "farm", "craft": "craft", "clay": "pottery", "zin": "craft", "yar": "wood", "heal": "heal", "fish": "fish"}

static func dene(g, v: Dictionary) -> bool:
	if v.grow < YAS or g.is_night() or g.hearth_time() or g.hostile_active() or g.wk() == "rain" or g.wk() == "harsh":
		return false
	var genc: bool = v.grow >= GENC
	if int(v.get("cyd", -1)) == g.day and int(v.get("cyn", 0)) >= roundi((COK_GENC if genc else COK) * g.GU):
		return false
	var s := ["su", "yemis", "yemis", "cirak"] if genc else ["su", "yemis", "cirak", "cirak"]
	s.shuffle()
	for k in s:
		if _su(g, v) if k == "su" else (_yemis(g, v) if k == "yemis" else _cirak(g, v)):
			v.cyn = (int(v.get("cyn", 0)) if int(v.get("cyd", -1)) == g.day else 0) + 1
			v.cyd = g.day
			return true
	return false

static func _su(g, v: Dictionary) -> bool:
	if g.st.wa >= g.wcap() - 1:
		return false
	for b in g.bld:
		if b.k == "well" and b.done and int(b.wy) > 3 and g.d2(b.i, b.j, v.x, v.y) < 300.0 and g.go_to(v, b.i, b.j):
			v.job = {"type": "yardim", "k": "su", "b": b, "ph": "go", "pt": 2.5 * g.SF}
			return true
	return false

static func _yemis(g, v: Dictionary) -> bool:
	if g.season() == 3 or g.sofra() > g.vil.size() * 12 * g.GU:
		return false
	var iyi = null
	var u := 100.0
	var i0 := floori(v.x)
	var j0 := floori(v.y)
	for j in range(j0 - 9, j0 + 10):
		for i in range(i0 - 9, i0 + 10):
			var n = g.res_at[j * g.N + i] if g.inb(i, j) else null
			if n != null and n.k == "bush" and n.amt > 1 and not n.has("to") and g.d2(i, j, v.x, v.y) < u:
				u = g.d2(i, j, v.x, v.y)
				iyi = n
	if iyi == null or not g.go_to(v, iyi.i, iyi.j):
		return false
	v.job = {"type": "yardim", "k": "yemis", "nd": iyi, "ph": "go", "pt": 3.0 * g.SF}
	return true

static func _cirak(g, v: Dictionary) -> bool:
	var L: Array = g.vil.filter(func(o): return not o.child and o.job != null and IS.has(o.job.type) and o.job.get("ph", "") in ["work", "shape"] and g.d2(o.x, o.y, v.x, v.y) < 200.0 and not g.vil.any(func(c): return c.job != null and c.job.type == "yardim" and int(c.job.get("o", -1)) == int(o.id)))
	if L.is_empty():
		return false
	var o: Dictionary = L[randi() % L.size()]
	for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
		var i: int = floori(o.x) + d.x
		var j: int = floori(o.y) + d.y
		if g.walk(i, j) and g.bld_at[j * g.N + i] == null and g.go_to(v, i, j):
			v.job = {"type": "yardim", "k": "cirak", "o": int(o.id), "is": IS[o.job.type], "ph": "go", "pt": 8.0 * g.SF}
			return true
	return false

static func adim(g, v: Dictionary, j: Dictionary, dt: float) -> void:
	if g.is_night() or g.hostile_active() or v.sick:
		v.job = null
		return
	if j.ph == "go":
		if g.move(v, dt):
			j.ph = "work"
		return
	v.an += dt * g.an_k
	j.pt -= dt
	var o = g.vil_by_id(int(j.o)) if j.k == "cirak" else null
	if j.k == "cirak":
		if o == null or o.job == null or g.d2(o.x, o.y, v.x, v.y) > 6.0:
			v.job = null   # usta gitti
			return
		v.face = 1 if (o.x - o.y) > (v.x - v.y) else -1
	if j.pt > 0.0:
		return
	v.job = null
	match j.k:
		"su":
			j.b.wy = maxi(0, int(j.b.wy) - 1)
			v.carry = {"r": "wa", "n": 1, "k": "well"}   # taşıması ve teslimi büyüklerinkiyle aynı
			g.think(v, "yardim", 2, 1, "Su taşıyıp yardım etti")
		"yemis":
			var n := mini(2 + g.Bas.cali(g), int(j.nd.amt))
			if n > 0:
				j.nd.amt -= n
				if j.nd.amt <= 0:
					j.nd.rg = 0
				v.carry = {"r": "f", "n": n, "k": "berry"}
				g.think(v, "yardim", 2, 1, "Yemiş toplayıp yardım etti")
		"cirak":
			v.xp[j.is] = int(v.xp.get(j.is, 0)) + 1
			g.think(v, "cirak", 2, 1, "%s yanında iş öğrendi" % g.ek(o.name, "in"))
			g.rel_add(v, o, 1)
			if not v.get("crk", false):
				v.crk = true
				g.vlog(v, "%s yanında çıraklığa başladı." % g.ek(o.name, "in"))
