## Boştaki köylüler: işi olmayan dolaşıp durmaz; ikili üçlü sohbet eder, aşık kemiği oynar, ağaç yontar, oturur, yaşlılar çocuklara masal anlatır.
## Her küme bir kareye bağlıdır (i, j); üyeler o karedeki yerlerine (n) geçer. İş aramayı bırakmazlar: birkaç saniyede bir
## normal karar yolundan geçerler (g.decide), iş çıkarsa hemen kalkarlar, çıkmazsa kaldıkları yerden sürdürürler (surdur).
const SOHBET := [Vector2(-0.21, 0.21), Vector2(0.21, -0.21), Vector2(-0.36, -0.36)]
const ASIK := [Vector2(-0.19, 0.19), Vector2(0.19, -0.19)]
const MASAL := [Vector2(-0.24, 0.24), Vector2(-0.04, -0.40), Vector2(0.40, 0.04), Vector2(0.27, -0.57), Vector2(0.70, -0.15)]
const TEK := [Vector2.ZERO]
const COK := {"sohbet": 3, "asik": 2, "masal": 5, "yont": 1, "otur": 1}
const EN_AZ := {"sohbet": 2, "asik": 2, "masal": 2, "yont": 1, "otur": 1}
const KUME := 10        # aynı anda en çok bu kadar küme
const UZAK := 18.0      # kümeye en çok bu kadar kareden gelinir
const BEKLE := 9.0      # yalnız kalan bu kadar bekler
const AD := {"sohbet": "Sohbet ediyor", "asik": "Aşık kemiği oynuyor", "yont": "Ağaç yontuyor", "otur": "Oturup dinleniyor", "masal": "Çocuklara masal anlatıyor"}

static func yerler(k: String) -> Array:
	match k:
		"sohbet": return SOHBET
		"asik": return ASIK
		"masal": return MASAL
	return TEK

static func olmaz(g) -> bool:
	return g.is_night() or g.hearth_time() or g.wk() == "rain" or g.wk() == "harsh" or g.hostile_active()

static func bos_mu(g, v: Dictionary) -> bool:
	return not v.hidden and not v.sick and v.carry == null and v.role != "guard" and v.get("cr", "") == "" and (v.job == null or v.job.type == "wander")

## işi olan küme: i*1000+j -> {k, i, j, dolu: {n: köylü}}
static func kumeler(g) -> Dictionary:
	var K := {}
	for v in g.vil:
		var o = v.job
		if o != null and o.type == "bos":
			var a: int = int(o.i) * 1000 + int(o.j)
			if not K.has(a):
				K[a] = {"k": o.k, "i": int(o.i), "j": int(o.j), "dolu": {}}
			K[a].dolu[int(o.n)] = v
	return K

static func _kare(g, i: int, j: int) -> bool:
	return g.inb(i, j) and g.walk(i, j) and g.bld_at[j * g.N + i] == null and g.res_at[j * g.N + i] == null

## ocağa yakın, önünde yapı olmayan (görünen) boş kare
static func _yer(g, v: Dictionary, k: String, K: Dictionary) -> Vector2i:
	var f: Dictionary = g.fire()
	var gen := 1.8 if g.season() == 3 else 5.5    # kışın ateşin dibinden ayrılmazlar
	for d in 30:
		var a := randf() * TAU
		var r := 2.0 + randf() * gen
		var o := Vector2(f.i + 0.5, f.j + 0.5)
		if d >= 16:   # ocağın çevresi dolu (sık köy): olduğu yerin yakını
			if gen < 5.0:
				break
			o = Vector2(v.x, v.y)
			r = randf() * 5.0
		var i := floori(o.x + cos(a) * r)
		var j := floori(o.y + sin(a) * r)
		if not _kare(g, i, j) or g.d2(i, j, v.x, v.y) > UZAK * UZAK:
			continue
		if k == "masal" and not (_kare(g, i, j - 1) and _kare(g, i + 1, j)):
			continue
		var acik := true
		for q in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			var b = g.bld_at[(j + q.y) * g.N + i + q.x] if g.inb(i + q.x, j + q.y) else null
			if b != null and b.k != "road" and b.k != "field":
				acik = false
		for q in K.values():
			if absi(q.i - i) <= 1 and absi(q.j - j) <= 1:
				acik = false
		if acik:
			return Vector2i(i, j)
	return Vector2i(-1, -1)

static func _otur(g, v: Dictionary, k: String, i: int, j: int, n: int) -> bool:
	if not g.go_to(v, i, j):
		return false
	v.job = {"type": "bos", "k": k, "i": i, "j": j, "n": n, "ph": "go", "pt": (16.0 + randf() * 14.0) * g.SF, "bk": 1.5 + randf() * 2.0, "tek": 0.0, "say": 1, "sira": 0}
	return true

## boşta kalan yetişkin: yakındaki kümeye katılır ya da yenisini kurar
static func dene(g, v: Dictionary) -> bool:
	if olmaz(g) or v.child or not bos_mu(g, v):
		return false
	var K := kumeler(g)
	var iyi = null
	var u := UZAK * UZAK
	for q in K.values():
		if q.k != "masal" and q.dolu.size() < COK[q.k] and q.dolu.size() < (2 if randf() < 0.5 else 3):
			var d: float = g.d2(q.i, q.j, v.x, v.y)
			if d < u:
				u = d
				iyi = q
	if iyi != null and randf() < 0.8:
		for n in COK[iyi.k]:
			if not iyi.dolu.has(n):
				return _otur(g, v, iyi.k, iyi.i, iyi.j, n)
	if K.size() >= KUME:
		return false
	var k := "otur"
	var es = null
	if v.age >= g.OLD_AGE and randf() < 0.7 and g.vil.filter(func(c): return c.child and bos_mu(g, c)).size() >= 2 and not K.values().any(func(q): return q.k == "masal"):
		k = "masal"
	else:
		u = UZAK * UZAK
		for o in g.vil:
			if not is_same(o, v) and not o.child and bos_mu(g, o):
				var d: float = g.d2(o.x, o.y, v.x, v.y)
				if d < u:
					u = d
					es = o
		var r := randf()
		if es != null and r < 0.8:
			k = "sohbet" if r < 0.5 else "asik"
		else:
			k = "yont" if randf() < 0.5 else "otur"
	var y := _yer(g, v, k, K)
	if y.x < 0 or not _otur(g, v, k, y.x, y.y, 0):
		return false
	if es != null and EN_AZ[k] > 1:
		es.path = []
		es.job = null
		if _otur(g, es, k, y.x, y.y, 1):
			es.job.pt = v.job.pt
	return true

## masal başladıysa boştaki çocuk gider dinler
static func dinle(g, v: Dictionary) -> bool:
	if olmaz(g):
		return false
	for q in kumeler(g).values():
		if q.k == "masal" and q.dolu.has(0) and q.dolu.size() < COK.masal and g.d2(q.i, q.j, v.x, v.y) < UZAK * UZAK:
			for n in range(1, COK.masal):
				if not q.dolu.has(n):
					return _otur(g, v, "masal", q.i, q.j, n)
	return false

## iş arandı, bulunamadı: kaldığı yerden sürer (decide sonundan çağrılır)
static func surdur(g, v: Dictionary) -> bool:
	if g.bos_e == null:
		return false
	v.job = g.bos_e
	return true

static func adim(g, v: Dictionary, j: Dictionary, dt: float) -> void:
	if olmaz(g) or v.sick or not _kare(g, int(j.i), int(j.j)):
		_kalk(v)
		return
	if j.ph == "go":
		if g.move(v, dt):
			j.ph = "work"
		return
	var o: Vector2 = yerler(j.k)[int(j.n)] + Vector2(int(j.i) + 0.5, int(j.j) + 0.5)
	var kk := minf(1.0, dt * 4.0)
	v.x += (o.x - v.x) * kk
	v.y += (o.y - v.y) * kk
	v.face = 1 if int(j.n) == 0 else -1
	v.an += dt * g.an_k
	j.pt -= dt
	j.bk -= dt
	if j.say < EN_AZ[j.k]:
		j.tek += dt
	if j.pt <= 0.0 or j.tek > BEKLE:
		_kalk(v)
		return
	if j.bk > 0.0:
		return
	j.bk = 1.8 + randf() * 1.4
	var ben := 0
	var say := 0
	var bas := false
	for q in g.vil:
		var s = q.job
		if s != null and s.type == "bos" and s.ph == "work" and int(s.i) == int(j.i) and int(s.j) == int(j.j):
			if int(s.n) < int(j.n):
				ben += 1
			if int(s.n) == 0:
				bas = true
			say += 1
	j.say = say
	j.sira = ben
	_keyif(g, v, j)
	if j.k == "masal" and int(j.n) > 0 and not bas:
		_kalk(v)   # anlatan gitti
		return
	if v.child:
		return
	if g.kar_n >= g.KAR_EN:
		j.bk = 0.3
		return
	g.kar_n += 1
	g.bos_e = j      # iş var mı? yoksa surdur() bu işi geri koyar
	v.job = null
	g.decide(v)
	g.bos_e = null

static func _kalk(v: Dictionary) -> void:
	v.job = null
	v.path = []
	v.cool = randf() * 0.8

## buluşunca, oturuşta bir kez: eski ziyaretlerle aynı keyif ve yakınlık
static func _keyif(g, v: Dictionary, j: Dictionary) -> void:
	if j.has("kf") or j.say < 2:
		return
	j.kf = 1
	if j.k == "masal":
		g.think(v, "masal", 2, 1, "Yaşlılardan masal dinledi" if v.child else "Çocuklara masal anlattı")
		return
	for q in g.vil:
		if not is_same(q, v) and q.job != null and q.job.type == "bos" and int(q.job.i) == int(j.i) and int(q.job.j) == int(j.j):
			g._visit_done(v, q, g.SF)
			return

## şu an konuşan mı (kümede sırayla); t: görüntü saati
static func konusan(j: Dictionary, t: float) -> bool:
	if j.ph != "work" or j.say < 2:
		return false
	if j.k == "masal":
		return int(j.n) == 0
	return j.k == "sohbet" and int(t / 3.4 + int(j.i) * 0.37 + int(j.j) * 0.61) % int(j.say) == int(j.sira)

static func poz(j: Dictionary, t: float) -> String:
	match j.k:
		"sohbet": return "anlat" if konusan(j, t) else "idle"
		"masal": return "masal" if int(j.n) == 0 else "otur"
	return j.k

## 1 önden, -1 arkadan, 0 yandan
static func yon(j: Dictionary) -> int:
	if j.k == "sohbet" and int(j.n) == 2:
		return 1
	return 0

static func ad(v: Dictionary) -> String:
	var j: Dictionary = v.job
	if j.k == "masal" and int(j.n) > 0:
		return "Masal dinliyor"
	return AD[j.k]
