extends RefCounted
## Ormancı kulübesi: ormancı, kulübenin çevresindeki kare alanda (R) fidan diker ve büyüyen ağacı keser.
## Dikilen ağaç 3 günde büyür (kendi hâline kalan kütük 10 günde). Alandaki ağaçları oduncular kesmez.
## Boş kareye dikilenler Game.res'in sonuna eklenir ("yeni"), kayıtta ayrı durur ("fid"). Bütün işlevler `g` (Game) üstünde çalışır.

const R := 4          # alan: 9×9 kare
const AGAC := 26      # kulübe başına en çok ağaç (kütük ve fidan dahil)
const BOY := 4        # dikilen fidan kütüğün kaç katı hızlı büyür (20'de ağaç olur)

static func icinde(b: Dictionary, i: int, j: int) -> bool:
	return absi(b.i - i) <= R and absi(b.j - j) <= R

## alan tablosu: kare -> kulübe (bina kurulunca, yıkılınca, taşınınca)
static func kur(g) -> void:
	g.ormk = {}
	for b in g.bld:
		if b.k == "forester" and b.done:
			for j in range(b.j - R, b.j + R + 1):
				for i in range(b.i - R, b.i + R + 1):
					if g.inb(i, j):
						g.ormk[j * g.N + i] = b

## bu ağacı yalnız ormancı keser mi (ormancısı olmayan kulübenin alanı serbesttir)
static func bizim(g, q: int) -> bool:
	return g.want.get("orman", 0) > 0 and g.ormk.has(q)

static func _agaclar(g, b: Dictionary) -> Array:
	var a := []
	for j in range(maxi(0, b.j - R), mini(g.N, b.j + R + 1)):
		for i in range(maxi(0, b.i - R), mini(g.N, b.i + R + 1)):
			var o = g.res_at[j * g.N + i]
			if o != null and o.k == "tree":
				a.append(o)
	return a

## fidan dikilecek boş kare: seyrek (dama), yapıların ve yolların dibine değil
static func _bos_kare(g, b: Dictionary, v: Dictionary) -> Variant:
	var best = null
	var bd := 1e9
	for j in range(b.j - R, b.j + R + 1):
		for i in range(b.i - R, b.i + R + 1):
			if (i + j) % 2 != 0 or not g.can_place(i, j):
				continue
			var yakin := false
			for dj in range(-1, 2):
				for di in range(-1, 2):
					if g.inb(i + di, j + dj) and g.bld_at[(j + dj) * g.N + i + di] != null:
						yakin = true
			if yakin or _dikiliyor(g, i, j):
				continue
			var d: float = g.d2(i + 0.5, j + 0.5, v.x, v.y)
			if d < bd:
				bd = d
				best = Vector2i(i, j)
	return best

static func _dikiliyor(g, i: int, j: int) -> bool:
	return g.vil.any(func(o): return o.job != null and o.job.type == "dik" and o.job.i == i and o.job.j == j)

static func dene(g, v: Dictionary) -> bool:
	var ks: Array = g.bld.filter(func(b): return b.k == "forester" and b.done)
	ks.sort_custom(func(a, b): return g.d2(a.i, a.j, v.x, v.y) < g.d2(b.i, b.j, v.x, v.y))
	for b in ks:
		var ag := _agaclar(g, b)
		var kut := ag.filter(func(o): return o.amt <= 0 and not o.has("fd") and o.cl == 0 and not o.has("fld") and not _dikiliyor(g, o.i, o.j))
		var buyuk := ag.filter(func(o): return o.amt > 0 and o.cl == 0 and float(o.bad) < g.t and o.get("burn", 0.0) <= 0.0)
		var kis: bool = g.season() == 3
		var yer: bool = g.Yig.bos(g, "w") > 0
		# önce kütükleri yenile, sonra ağaç sayısını tamamla; aralarda büyüyeni kes
		if not kis and (kut.size() >= 2 or buyuk.is_empty() or not yer or randf() < 0.35):
			var p = null
			if not kut.is_empty():
				kut.sort_custom(func(a, c): return g.d2(a.i, a.j, v.x, v.y) < g.d2(c.i, c.j, v.x, v.y))
				p = Vector2i(kut[0].i, kut[0].j)
			elif ag.size() < AGAC:
				p = _bos_kare(g, b, v)
			if p != null and g.go_to(v, p.x, p.y):
				v.job = {"type": "dik", "b": b, "i": p.x, "j": p.y, "ph": "go"}
				return true
		if yer and not buyuk.is_empty():
			buyuk.sort_custom(func(a, c): return g.d2(a.i, a.j, v.x, v.y) < g.d2(c.i, c.j, v.x, v.y))
			for n in mini(2, buyuk.size()):
				var o: Dictionary = buyuk[n]
				if g.go_to(v, o.i, o.j):
					o.cl += 1
					v.job = {"type": "gather", "node": o, "ph": "go"}
					return true
				o.bad = g.t + 20.0
	return false

static func isle(g, v: Dictionary, dt: float) -> void:
	var j: Dictionary = v.job
	if not g.bld.has(j.b):
		v.job = null
		return
	if j.ph == "go":
		if g.move(v, dt):
			j.ph = "work"
			v.timer = g.emek(v, 3.5 / g.mult(v, "wood"))
		return
	v.an += dt * g.an_k
	v.timer -= dt
	if v.timer > 0:
		return
	v.job = null
	var o = g.res_at[j.j * g.N + j.i]
	if o == null:
		if not g.can_place(j.i, j.j):
			return
		o = ekle(g, j.i, j.j, 0, 0, randi() % 2)
	elif o.k != "tree" or o.amt > 0:
		return
	o.fd = true
	o.burnt = false
	o.rg = maxi(1, int(o.rg))
	g.stats.fidan = int(g.stats.get("fidan", 0)) + 1
	g.xp_add(v, "wood")
	if not g.first.has("fidan"):
		g.first.fidan = 1
		g.gain_kp(1, "ilk fidan dikildi")

## haritaya sonradan eklenen ağaç
static func ekle(g, i: int, j: int, amt: int, rg: int, tur: int) -> Dictionary:
	var o := {"k": "tree", "i": i, "j": j, "amt": amt, "max": 12, "pri": false, "sz": 0.88 + float((i * 7 + j * 13) % 10) * 0.03, "v": tur, "cl": 0, "rg": rg, "bad": 0.0, "yeni": true}
	g.res.append(o)
	g.res_k.tree.append(o)
	g.res_at[j * g.N + i] = o
	return o

static func sil(g, o: Dictionary) -> void:
	g.res.erase(o)
	g.res_k.tree.erase(o)
	if is_same(g.res_at[o.j * g.N + o.i], o):
		g.res_at[o.j * g.N + o.i] = null

## günde kaç birim büyür
static func buyume(g, o: Dictionary) -> int:
	return roundi((BOY if o.has("fd") else 1) * g.GU)

## bütün ağaçların günlük büyümesi; alan dışında kalan dikme kütük yok olur (yer yeniden boş kalsın)
static func gun(g) -> void:
	var at := []
	for o in g.res_k.tree:
		if o.amt > 0 or o.has("fld"):
			continue
		if o.has("yeni") and not g.ormk.has(o.j * g.N + o.i):
			at.append(o)
			continue
		o.rg += buyume(g, o)
		if o.rg >= 20 and g.season() != 3:
			o.amt = o.max
			o.burnt = false
			o.erase("fd")
	for o in at:
		if o.cl == 0:
			sil(g, o)

static func ozet(g, b: Dictionary) -> String:
	var ag := _agaclar(g, b)
	var b1 := ag.filter(func(o): return o.amt > 0).size()
	var f1 := ag.filter(func(o): return o.amt <= 0 and o.has("fd")).size()
	return "%d büyük ağaç · %d fidan · %d kütük. İşaretli alanda ormancı diker ve keser; fidan %d günde ağaç olur" % [b1, f1, ag.size() - b1 - f1, ceili(20.0 / (BOY * g.GU))]

static func yaz(g) -> Array:
	return g.res.filter(func(o): return o.has("yeni")).map(func(o): return [o.i, o.j, o.amt, o.rg, o.v, 1 if o.has("fd") else 0])

static func oku(g, d) -> void:
	if not d is Array:
		return
	for q in d:
		if q is Array and q.size() >= 6 and g.inb(int(q[0]), int(q[1])) and g.res_at[int(q[1]) * g.N + int(q[0])] == null:
			var o := ekle(g, int(q[0]), int(q[1]), int(q[2]), int(q[3]), int(q[4]))
			if int(q[5]) == 1:
				o.fd = true
