extends RefCounted
## Sonbahar yemişleri: haritada fındık çalıları ve mantar öbekleri (Game.yemis [{i, j, k: 0 fındık, 1–2 mantar, r: yeniden vereceği gün, al}]; kayda girer).
## Toplayıcılar ve boştakiler toplar. Fındık (st.fi) hiç bozulmaz: kışın sofraya azar azar konur, akşam ocakta kavrulur. Mantar hemen yenir (çeşit).
## Bütün işlevler `g` (Game) üstünde çalışır.

const AD := ["Fındık çalısı", "Mantar", "Sarı mantar"]
const COK := [6, 4, 4]      # bir öbekten çıkan (×GU)
const UZAK := 26.0          # ocaktan en çok bu kadar uzağa gidilir (kare)
const SOFRA := 0.3          # kışın günlük yiyeceğin en çok bu kadarı fındıktan

## haritaya serper (kendi sayacıyla: haritanın geri kalanı değişmez). Ağaçların dibini sever
static func ser(g) -> void:
	g.yemis = []
	var r := RandomNumberGenerator.new()
	r.seed = g.seed + 9341
	var c: int = g.N / 2
	var dolu := {}
	for o in g.otlar:
		dolu[int(o.j) * g.N + int(o.i)] = true
	for n in 20:
		for q in 40:
			var a := r.randf() * TAU
			var d := r.randf_range(6.0, 22.0)
			if _ek(g, r, dolu, c + int(cos(a) * d), c + int(sin(a) * d), n % 2, q < 30):
				break
	for n in g.N * g.N / 260:
		for q in 8:
			if _ek(g, r, dolu, r.randi() % g.N, r.randi() % g.N, n % 2, true):
				break

static func _agacli(g, i: int, j: int) -> bool:
	for dj in range(-2, 3):
		for di in range(-2, 3):
			if g.inb(i + di, j + dj):
				var o = g.res_at[(j + dj) * g.N + i + di]
				if o != null and o.k == "tree":
					return true
	return false

static func _ek(g, r: RandomNumberGenerator, dolu: Dictionary, i: int, j: int, tur: int, orman: bool) -> bool:
	if not g.Sifa._uygun(g, i, j) or dolu.has(j * g.N + i) or (orman and not _agacli(g, i, j)):
		return false
	dolu[j * g.N + i] = true
	g.yemis.append({"i": i, "j": j, "k": 0 if tur == 0 else 1 + r.randi() % 2, "r": 0})
	return true

## üstüne yapı kurulan öbek başka yerde yeniden çıkar; kışın akşam ocağında fındık kavrulur
static func gun(g) -> void:
	for o in g.yemis:
		if not g.Sifa._uygun(g, o.i, o.j):
			for q in 12:
				var i: int = o.i + randi() % 25 - 12
				var j: int = o.j + randi() % 25 - 12
				if g.Sifa._uygun(g, i, j) and not g.yemis.any(func(w): return w.i == i and w.j == j) and not g.otlar.any(func(w): return w.i == i and w.j == j):
					o.i = i
					o.j = j
					break
	if g.season() == 2 and g.day % g.SDAYS == 0 and g.first.has("yemis") == false:
		g.first.yemis = 1
		g.toast.emit("Sonbahar geldi: fındıklar olgunlaştı, ağaç diplerinde mantar çıktı. Toplayıcılar toplar, fındık kışa saklanır.", false)

static func hazir(g, o: Dictionary) -> bool:
	return g.season() == 2 and int(o.r) <= g.day

static func dene(g, v: Dictionary) -> bool:
	if g.season() != 2:
		return false
	var fy: bool = g.Yig.bos(g, "fi") > 0
	var my: bool = g.Yig.bos(g, "f") > 0
	var alindi := []
	for q in g.vil:
		if q.job != null and q.job.type == "yemis":
			alindi.append(q.job.o)
	var f: Dictionary = g.fire()
	var c := []
	for o in g.yemis:
		if int(o.r) > g.day or not (fy if o.k == 0 else my) or not g.is_seen(o.i, o.j) or g.bld_at[o.j * g.N + o.i] != null:
			continue
		var d: float = g.d2(o.i, o.j, f.i, f.j)
		if d > UZAK * UZAK or alindi.any(func(w): return is_same(w, o)):
			continue
		c.append([d * 0.4 + g.d2(o.i, o.j, v.x, v.y), o])
	c.sort_custom(func(a, b): return a[0] < b[0])
	for q in mini(3, c.size()):
		var o: Dictionary = c[q][1]
		if g.go_to(v, o.i, o.j):
			v.job = {"type": "yemis", "o": o, "ph": "go"}
			return true
	return false

static func isle(g, v: Dictionary, dt: float) -> void:
	var j: Dictionary = v.job
	if j.ph == "go":
		if g.move(v, dt):
			if not hazir(g, j.o):
				v.job = null
				return
			j.ph = "work"
			var b := 0.28 if j.o.k == 0 else 0.2     # çalının yanında durur
			v.x = j.o.i + 0.5 - b
			v.y = j.o.j + 0.5 + b
			v.face = 1
			v.timer = g.emek(v, 3.2 / g.mult(v, "gather"), g.uzun(3.0), 2.0)
		return
	v.an += dt * g.an_k
	v.timer -= dt
	if v.timer > 0.0:
		return
	var n: int = mini(g.yuk(4.0), COK[j.o.k] * g.GU - int(j.o.get("al", 0)))
	j.o.al = int(j.o.get("al", 0)) + n
	if j.o.al >= COK[j.o.k] * g.GU:
		j.o.al = 0
		j.o.r = g.day + (g.SDAYS * 2 if j.o.k == 0 else 3)   # fındık seneye, mantar birkaç gün sonra
	v.carry = {"r": "fi", "n": n, "k": "findik"} if j.o.k == 0 else {"r": "f", "n": n, "k": "mantar"}
	g.xp_sefer(v, "gather", g.uzun(3.0))
	if not g.first.has("yemis%d" % mini(1, j.o.k)):
		g.first["yemis%d" % mini(1, j.o.k)] = 1
		g.toast.emit(("%s ilk fındıkları topladı: bozulmaz, kışın sofraya gelir." if j.o.k == 0 else "%s ağaçların dibinden mantar topladı.") % v.name, false)
	g.to_drop(v)

## sofraya: kışın günlük yiyeceğin bir kısmı fındıktan; zincir.ye başında çağırır, kalan ihtiyacı verir
static func ye(g, n: int) -> int:
	if g.season() != 3 or int(g.st.fi) <= 0 or n <= 0:
		return n
	var a := mini(int(g.st.fi), ceili(n * SOFRA))
	g.st.fi = int(g.st.fi) - a
	g.food_today["findik"] = 1
	return n - a

## akşam ocakta kavrulan fındık (görüntü ve küçük sevinç)
static func kavruluyor(g) -> bool:
	return g.hearth_time() and g.season() >= 2 and int(g.st.fi) >= 5 and not g.sonuk() and g.wk() != "rain" and not g.hostile_active()

static func resim(g, o: Dictionary, s: int) -> String:
	if o.k > 0:
		return "mn%d" % (o.k - 1) if s == 2 and int(o.r) <= g.day and g.season() == 2 else ""
	if s == 3:
		return "fn_kis"
	if s == 2:
		return "fn_dolu" if hazir(g, o) else "fn_guz"
	return "fn_yaz"
