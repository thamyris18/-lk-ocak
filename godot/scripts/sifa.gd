extends RefCounted
## Şifalı otlar: haritada yetişen ot öbekleri (Game.otlar), otçu kulübesi, ot stoku (st.ot) ve şifacının tedavisi.
## Bütün işlevler `g` (Game) üstünde çalışır.

const AD := ["Papatya", "Adaçayı", "Sarı kantaron"]
const YER := 40        # otçu kulübesi başına ot (×GU: kış uzadı)
const YER_SIFA := 10   # şifacı kulübesi başına ot
const YATAK := 4       # şifacı kulübesinde yatan hasta
const UZAK := 30.0     # kulübeden en çok bu kadar uzağa gidilir (kare)
const YARALI := 65     # canı bunun altındaki köylünün yarası sarılır
const BAGISIK := 8     # otla iyileşen gs(bu) kadar gün hastalanmaz

static func yer(g) -> int:
	return roundi((YER * g.count("otcu") + YER_SIFA * g.count("healer")) * g.GU)

# ---------------- otlar ----------------
static func _uygun(g, i: int, j: int) -> bool:
	return g.inb(i, j) and g.walk(i, j) and g.res_at[j * g.N + i] == null and g.bld_at[j * g.N + i] == null and g.T(i, j).t == "g"

## haritaya ot öbekleri serper (kendi sayacıyla: haritanın geri kalanı değişmez)
static func ser(g) -> void:
	g.otlar = []
	var r := RandomNumberGenerator.new()
	r.seed = g.seed + 7717
	var c: int = g.N / 2
	var dolu := {}
	for n in 14:   # köyün çevresinde her zaman birkaç öbek
		for q in 30:
			var a := r.randf() * TAU
			var d := r.randf_range(7.0, 22.0)
			if _ek(g, r, dolu, c + int(cos(a) * d), c + int(sin(a) * d)):
				break
	for n in g.N * g.N / 190:
		for q in 6:
			if _ek(g, r, dolu, r.randi() % g.N, r.randi() % g.N):
				break

static func _ek(g, r: RandomNumberGenerator, dolu: Dictionary, i: int, j: int) -> bool:
	if not _uygun(g, i, j) or dolu.has(j * g.N + i):
		return false
	dolu[j * g.N + i] = true
	g.otlar.append({"i": i, "j": j, "k": r.randi() % 3, "r": 0})
	return true

## üstüne yapı kurulan öbek başka yerde yeniden çıkar
static func gun(g) -> void:
	for o in g.otlar:
		if not _uygun(g, o.i, o.j):
			for q in 12:
				var i: int = o.i + randi() % 25 - 12
				var j: int = o.j + randi() % 25 - 12
				if _uygun(g, i, j) and not g.otlar.any(func(w): return w.i == i and w.j == j):
					o.i = i
					o.j = j
					o.r = g.day + g.gs(4)
					break

static func hazir(g, o: Dictionary) -> bool:
	return g.season() != 3 and int(o.r) <= g.day

static func topla(g, v: Dictionary) -> bool:
	if g.season() == 3 or int(g.st.ot) >= yer(g):
		return false
	var ev = g.nearest_b(v, "otcu")
	if ev == null:
		ev = g.nearest_b(v, "healer")
	if ev == null:
		return false
	var alindi := []
	for o in g.vil:
		if o.job != null and o.job.type == "ot":
			alindi.append(o.job.o)
	var c := []
	for o in g.otlar:
		if int(o.r) > g.day or not g.is_seen(o.i, o.j) or g.bld_at[o.j * g.N + o.i] != null:
			continue
		var d: float = g.d2(o.i, o.j, ev.i, ev.j)
		if d > UZAK * UZAK or alindi.any(func(w): return is_same(w, o)):
			continue
		c.append([d + g.d2(o.i, o.j, v.x, v.y) * 0.5, o])
	c.sort_custom(func(a, b): return a[0] < b[0])
	for q in mini(3, c.size()):
		var o: Dictionary = c[q][1]
		if g.go_to(v, o.i, o.j):
			v.job = {"type": "ot", "o": o, "ph": "go"}
			return true
	return false

## bir öbekten çıkan ot
static func _kucak(g) -> int:
	return 3 if g.tech.has("bitki") else 2

static func isle(g, v: Dictionary, dt: float) -> void:
	var j: Dictionary = v.job
	if j.ph == "go":
		if g.move(v, dt):
			if not hazir(g, j.o):
				v.job = null
				return
			j.ph = "work"
			j.r = g.uzun(_kucak(g))
			v.timer = g.emek(v, 3.0 / g.mult(v, "gather"), j.r, 2.0)
		return
	v.an += dt * g.an_k
	v.timer -= dt
	if v.timer > 0:
		return
	var n: int = g.yuk(_kucak(g))
	j.o.al = int(j.o.get("al", 0)) + n
	if j.o.al >= _kucak(g):   # öbek tükendi: günler sonra yeniden çıkar
		j.o.al = 0
		j.o.r = g.day + g.gs(5 + randi() % 4)
	v.carry = {"r": "ot", "n": n, "k": "ot"}
	g.xp_sefer(v, "gather", float(j.get("r", 1.0)))
	g.to_drop(v)

# ---------------- hastalar ----------------
static func yatan(g, b) -> int:
	var n := 0
	for o in g.vil:
		if o.job != null and o.job.type == "sleep" and is_same(o.job.b, b):
			n += 1
	return n

## hasta köylü yer varsa şifacı kulübesine gidip yatar
static func yat(g, v: Dictionary) -> bool:
	var best = null
	var bd := 1e9
	for b in g.bld:
		if b.k == "healer" and b.done:
			var d: float = g.d2(b.i, b.j, v.x, v.y)
			if d < bd and yatan(g, b) < YATAK:
				bd = d
				best = b
	if best == null or not g.go_to(v, best.i, best.j):
		return false
	v.job = {"type": "sleep", "b": best, "ph": "go"}
	return true

static func yarali(g, o: Dictionary) -> bool:
	return o.hp < YARALI and int(g.st.ot) + int(g.st.bl) > 0 and not g.hostile_active()

## şifacının bakacağı kişiler: hastalar (otsuz bakılan o gün bir daha denenmez), ot varsa yaralılar
static func bakilacak(g, v: Dictionary) -> Array:
	return g.vil.filter(func(o): return not is_same(o, v) and ((o.sick and (int(g.st.ot) + int(g.st.bl) > 0 or int(o.get("mz", -1)) != g.day)) or yarali(g, o)))

## tedavi biter: ot varsa kesin iyileşir ve bir süre hastalanmaz; ot yoksa yarı yarıya
static func tedavi(g, v: Dictionary, pt: Dictionary) -> void:
	var balla := int(g.st.ot) <= 0 and int(g.st.bl) > 0   # ot kalmadıysa balla
	var otlu := int(g.st.ot) > 0 or balla
	if balla:
		g.st.bl = int(g.st.bl) - 1
	elif otlu:
		g.st.ot = int(g.st.ot) - 1
	if not pt.sick:
		if otlu:
			pt.hp = mini(100, pt.hp + 45)
			g.xp_add(v, "heal")
			g.vlog(pt, "%s yarasını %s sardı." % [v.name, "balla" if balla else "otlarla"])
			g.rel_add(pt, v, 6)
		return
	if not otlu:
		pt.mz = g.day
		if randf() < 0.5:
			if g.warned.get("ot", -1) <= g.day:
				g.warned["ot"] = g.day + g.gs(4)
				g.toast.emit("Şifalı ot yok: %s bu sefer iyileşmedi. %s" % [pt.name, "Otçu ata." if g.count("otcu") > 0 else "Otçu kulübesi kur."], true)
			return
	else:
		pt.bag = g.day + g.gs(BAGISIK)
	pt.sick = 0
	pt.sick_d = 0
	g.xp_add(v, "heal")
	g.toast.emit("%s, %s adlı köylüyü %s iyileştirdi." % [v.name, pt.name, "balla" if balla else "otlarla" if otlu else "otsuz"], false)
	g.vlog(pt, "%s onu iyileştirdi." % v.name)
	g.rel_add(pt, v, 12)

static func ozet(g) -> String:
	return "%d / %d ot" % [int(g.st.ot), yer(g)]
