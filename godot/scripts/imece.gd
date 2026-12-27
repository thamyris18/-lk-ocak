## İmece (geç oyun): büyük köyde boşta kalan ellerin ve ambarda biriken malın gideceği üç iş.
##  1. Ata tapınağı: haritada duran dört aşamalı ortak yapı; boştakiler kalabalıkça çalışır, imece aşı ambardan çıkar.
##  2. Kervan: fazla tahıl, odun ya da taş komşuya (ya da kendi yavru köyümüze) gider; mal, dostluk ya da bilgi getirir.
##  3. Yavru köy: boştaki aileler göçüp ikinci bir köy kurar; köy büyür, mal yollar, arada yardım ister.
## Durum g.imece (kayda girer). Bütün işlevler `g` (Game) üstünde çalışır. Pencere: imece_pen.gd (Kabile › İmece).

const AGE := 2                # Cilalı Taş Çağı
const KISI := 16              # tapınakta aynı anda en çok bu kadar kişi
const AS := 8                 # imece aşı: bir günlük işe kişi başı tahıl
## aşamalar: ad, iş (kişi-emek), bedel, en erken çağ, bitince gelen kültür, kalıcı kazanç, anlatı
const TAP := [
	{"n": "Kazı ve temel", "is": 6000.0, "c": {"w": 80, "s": 150}, "age": 2, "k": 200, "p": "Herkesin keyfi +2", "d": "Yaşlılar yeri seçti. Önce toprak kazılacak, sonra ilk taş sırası dizilecek.",
		"b": "Temel taşları yerine oturdu. Artık herkes akşamları burada toplanıyor; yer daha bitmeden adını aldı: Ata tapınağı."},
	{"n": "Taş halka", "is": 10000.0, "c": {"w": 80, "s": 400}, "age": 2, "k": 350, "p": "Günde +6 kültür", "d": "Duvar üç sıra yükselecek, içine herkesin oturacağı bir seki dönecek.",
		"b": "Halka kapandı. İçeride konuşan birinin sesi, en arkadaki çocuğa kadar gidiyor."},
	{"n": "Dikilitaşlar", "is": 15000.0, "c": {"w": 200, "s": 600}, "age": 3, "k": 550, "p": "Bütün işler %3 hızlı, günde +8 kültür", "d": "On büyük taş kızakla çekilip duvarın içine dikilecek: her soy için bir taş.",
		"b": "On taşın onu da ayakta. Her soy kendi taşını biliyor, geçerken elini sürüyor."},
	{"n": "Ata taşları ve sunak", "is": 21000.0, "c": {"w": 150, "s": 500, "tn": 12}, "age": 4, "k": 900, "p": "Her yaz Yıldız töreni, günde +10 kültür", "d": "Ortaya iki ulu taş dikilecek. Tunç uçlu kalemlerle üstlerine güneş ve geyik işlenecek.",
		"b": "İki ulu taş göğe bakıyor, arasında sunağın ateşi yanıyor. Komşular uzaktan dumanı görüp yola çıktı bile."},
]
const KULTUR := [0, 0, 6, 14, 24]     # biten aşamaya göre günde

## kervan
const KERV_EN := 3
const BEK := 10                   # yola çıkamayan yinelenen kervan bu kadar gün daha dener
const EKIP := [5, 8, 12]
const PAY := [0.05, 0.12, 0.25]       # yük: elimizdekinin payı
const ALT := [60, 120, 200]           # en az
const BOYN := ["Az", "Orta", "Çok"]
const DEG := {"ta": 1.0, "w": 1.0, "s": 1.3}
const GETIR := {"tuccar": {"cu": 1.2, "sn": 1.0, "tz": 0.6}, "baris": {"km": 1.2, "h": 1.0, "bl": 0.5}, "savas": {"fl": 1.5, "b": 2.0, "t": 0.5}}
const NIYET := {"mal": "Mal", "dost": "Dostluk", "bilgi": "Bilgi"}

## yavru köy
const KOY_EN := 3
const GOC := 14
const KOY_C := {"ta": 300, "w": 120, "s": 40, "t": 6}
const NUF := 60                       # köy bu kadar kalabalıkken göç olur
const SVN := ["Ocak", "Oba", "Köy"]
const SVK := [0, 20, 32]              # düzey için nüfus
const TIP := {
	"irmak": {"n": "Su kıyısı", "i": "ic_fish", "d": "Balık ve tuz yollar.", "v": {"ke": 20, "tz": 6}, "ad": ["Sazlık", "Akpınar", "Derebaşı"]},
	"dag": {"n": "Dağ eteği", "i": "ik_cu", "d": "Taş ve bakır, sonraları kalay yollar.", "v": {"s": 40, "cu": 3, "sn": 2}, "ad": ["Akkaya", "Yamaçlı", "Bakırtepe"]},
	"orman": {"n": "Orman içi", "i": "ic_wood", "d": "Odun, deri ve bal yollar.", "v": {"w": 60, "h": 6, "bl": 4}, "ad": ["Çamlı", "Meşelik", "Karaorman"]},
	"ova": {"n": "Açık ova", "i": "ic_wheat", "d": "Yün ve kumaş yollar.", "v": {"yu": 8, "km": 4}, "ad": ["Yenice", "Genişova", "Çayırlı"]},
}
## yavru köyün istekleri: başlık, anlatı, mal (düzeyle çarpılır), sahne
const IST := {
	"aclik": {"t": "{k}: ambar boş", "d": "Fareler {k} ambarını bitirmiş. {a} iki gün yürüyüp geldi, yüzü solgun: \"Hasada kadar dayanacak tahıl yeter.\"", "m": {"ta": 120}, "sc": "h_yarali", "n": -3},
	"hasta": {"t": "{k}: hastalık", "d": "{k} kulübelerinde öksürük başlamış, şifalı otları tükenmiş. {a} otçularımızın kapısında bekliyor.", "m": {"ot": 10}, "sc": "salgin", "n": -2},
	"cati": {"t": "{k}: fırtına", "d": "Gece kopan fırtına {k} damlarını almış. {a}: \"Çocuklar açıkta yatıyor. Direk ve taş lazım.\"", "m": {"w": 70, "s": 30}, "sc": "gocmen", "n": -1},
	"alet": {"t": "{k}: kör baltalar", "d": "{a} kırık bir baltayla geldi. {k} yakınında iyi taş yokmuş, işler yavaşlamış.", "m": {"t": 4}, "sc": "elci", "n": 0},
	"dugun": {"t": "{k}: düğün var", "d": "{a} neşeyle geldi: {k} ilk düğününü yapıyor, eski ocağından da sofraya bir şey bekliyor.", "m": {"f": 40}, "sc": "senlik", "n": 0},
	"giysi": {"t": "{k}: soğuk geceler", "d": "{a} titreyerek ocağın başına oturdu. {k} avı bu yıl az, postlar yetmiyor.", "m": {"h": 10}, "sc": "gocmen", "n": -1},
}

static func bos() -> Dictionary:
	return {"tap": {}, "bek": {}, "kerv": [], "koy": [], "aday": {}, "kid": 0, "kn": 0, "goc": -99, "ist": 0, "tan": false, "toren": -99}

static func yukle(d) -> Dictionary:
	var s := bos()
	if d is Dictionary:
		s.merge(d, true)
	for k in ["kid", "kn", "goc", "ist", "toren"]:
		s[k] = int(s[k])
	s.aday = {}
	var yer := func(m: Dictionary) -> void:
		m.i = int(m.i)
		m.j = int(m.j)
	if not s.tap.is_empty():
		yer.call(s.tap)
		s.tap.ev = int(s.tap.ev)
	for q in s.koy:
		yer.call(q)
		for k in ["kur", "sv", "mal"]:
			q[k] = int(q[k])
	for q in s.kerv:
		for k in ["id", "don", "n", "rs", "b"]:
			q[k] = int(q[k])
		q.gel = false
	return s

static func acik(g) -> bool:
	return g.age >= AGE and not g.scen in ["kosu", "gunluk"]

## köyde olmayan ama kabileden sayılanlar (kervandakiler)
static func uzakta(g) -> Array:
	var o := []
	for q in g.imece.kerv:
		o.append_array(q.m)
	return o

static func bosta(g) -> Array:
	return g.adults().filter(func(v): return v.role == "" and not v.sick and not v.hidden and v.age < 60 and int(v.id) != g.chief and str(v.get("cr", "")) == "" and v.hp >= 50 and not (v.job != null and v.job.type in ["saga", "scout", "fight", "flee"]))

# ---------------- yer seçimi ----------------
## haritadaki yerler: Saga.yerler bunları da verir (çizim, dokunma, küçük harita, yapı yasağı ortak)
static func yerler(g) -> Array:
	var o := []
	if not g.imece.tap.is_empty():
		o.append(g.imece.tap)
	o.append_array(g.imece.koy)
	if not g.imece.aday.is_empty():
		o.append(g.imece.aday)
	return o

static func _say(g, i: int, j: int, r: int, f: Callable) -> int:
	var n := 0
	for b in range(j - r, j + r + 1):
		for a in range(i - r, i + r + 1):
			if g.inb(a, b) and f.call(a, b):
				n += 1
	return n

static func _tipte(g, tip: String, i: int, j: int) -> bool:
	var su := func(a, b): return g.T(a, b).t == "w"
	var tp := func(a, b): return g.T(a, b).get("hl", false)
	var ag := func(a, b): return g.res_at[b * g.N + a] != null and g.res_at[b * g.N + a].k == "tree"
	match tip:
		"irmak": return _say(g, i, j, 5, su) >= 6
		"dag": return _say(g, i, j, 6, tp) >= 5
		"orman": return _say(g, i, j, 5, ag) >= 12
		"ova": return _say(g, i, j, 5, su) == 0 and _say(g, i, j, 5, tp) == 0
	return true

## uygun bir yer: 5×5 boş ve düz. tur "tapinak" (köyün yakını) ya da TIP anahtarı (uzak). gec: önce gösterilenler
static func yer_bul(g, tur: String, gec := []) -> Dictionary:
	var f: Dictionary = g.fire()
	var tapi := tur == "tapinak"
	var a := 7.0 if tapi else 24.0
	var u := 22.0 if tapi else 58.0
	var L := []
	for j in range(3, g.N - 3):
		for i in range(3, g.N - 3):
			var d := Vector2(i - f.i, j - f.j).length()
			if d < a or d > u or g.res_at[j * g.N + i] != null or g.bld_at[j * g.N + i] != null:
				continue
			L.append([d + randf() * (6.0 if tapi else 20.0), i, j])
	L.sort_custom(func(x, y): return x[0] < y[0])
	for dar in ([true] if tapi else [true, false]):
		for e in L:
			var i: int = e[1]
			var j: int = e[2]
			if not g.Saga._bos_mu(g, i, j, 2) or g.Saga.iz_yakin(g, i, j, 5) or g.tribe_near(i, j, 10 if not tapi else 6):
				continue
			if tapi and not g.is_seen(i, j):
				continue
			if gec.any(func(q): return Vector2(q.x - i, q.y - j).length() < (5.0 if tapi else 12.0)):
				continue
			if g.camp != null and Vector2(g.camp.x - i, g.camp.y - j).length() < 9:
				continue
			if not tapi and dar and not _tipte(g, tur, i, j):
				continue
			if g.comp_link(f.i, f.j, i, j):
				return {"i": i, "j": j, "hk": "tapinak" if tapi else "yavru", "tip": tur}
	return {}

## yer önerisi haritada görünür, oyuncu onaylar ya da başka yer ister. "" = tamam
static func oner(g, tur: String) -> String:
	var eski: Array = g.imece.aday.get("gec", []) if g.imece.aday.get("tip", "") == tur else []
	g.imece.aday = {}
	var s := yer_bul(g, tur, eski)
	if s.is_empty() and not eski.is_empty():
		eski = []
		s = yer_bul(g, tur)
	if s.is_empty():
		return "5×5 boş ve düz bir yer yok: biraz ağaç kes ya da yer aç"
	s.gec = eski + [Vector2(s.i, s.j)]
	g.imece.aday = s
	return ""

# ---------------- 1. Ata tapınağı ----------------
static func tap_ev(g) -> int:
	return int(g.imece.tap.get("ev", 0))

static func _bedel_eksik(g, c: Dictionary) -> String:
	var l := []
	for r in c:
		var v: int = g.sofra() if r == "f" else int(g.st.get(r, 0))
		if v < int(c[r]):
			l.append("%d %s" % [int(c[r]) - v, g.RESN[r]])
	return "" if l.is_empty() else "%s eksik" % ", ".join(l)

static func _ode(g, c: Dictionary, k := 1.0) -> void:
	for r in c:
		if r == "f":
			g.sofra_al(roundi(int(c[r]) * k))
		else:
			g.st[r] = maxi(0, int(g.st.get(r, 0)) - roundi(int(c[r]) * k))

## sıradaki aşama başlatılabilir mi ("" = evet)
static func tap_neden(g) -> String:
	var ev := tap_ev(g)
	if ev >= TAP.size():
		return "tapınak bitti"
	if g.imece.tap.get("on", false):
		return "iş sürüyor"
	if g.age < int(TAP[ev].age):
		return "%s'nda başlar" % g.AGES[int(TAP[ev].age)]
	return _bedel_eksik(g, TAP[ev].c)

static func tap_basla(g) -> String:
	var w := tap_neden(g)
	if w != "":
		return w
	var ilk: bool = g.imece.tap.is_empty()
	if ilk:
		var s: Dictionary = g.imece.aday
		if s.get("tip", "") != "tapinak":
			return "önce yer seç"
		if not g.Saga._bos_mu(g, s.i, s.j, 2):
			return "orası artık boş değil"
		g.imece.tap = {"i": s.i, "j": s.j, "hk": "tapinak", "ev": 0, "p": 0.0, "em": 0.0, "on": false, "dur": false}
		g.imece.aday = {}
		engel_kur(g)
		bosalt(g)
	var t: Dictionary = g.imece.tap
	_ode(g, TAP[t.ev].c)
	t.on = true
	t.dur = false
	t.p = 0.0
	g.toast.emit("İmece başladı: %s. Boştaki köylüler tapınağa gidiyor." % TAP[t.ev].n, false)
	if ilk:
		g.Oyku.yaz(g, "olay", "Köy imeceyle bir ata tapınağı kurmaya başladı.")
	return ""

## neden kimse çalışmıyor ("" = iş yürüyor)
static func tap_durum(g) -> String:
	var t: Dictionary = g.imece.tap
	if t.is_empty() or not t.on:
		return ""
	if t.dur:
		return "sen durdurdun"
	if g.hostile_active():
		return "önce tehlike geçsin"
	if as_yok(g):
		return "yiyecek az, imece aşı çıkmıyor"
	return ""

static func as_yok(g) -> bool:
	return g.yiyecek() < g.vil.size() * 4 * g.GU

static func calisan(g) -> int:
	var n := 0
	for v in g.vil:
		if v.job != null and v.job.type == "imece":
			n += 1
	return n

static func kapasite(g) -> int:
	return mini(KISI, maxi(2, ceili(g.free_count() * 0.6)))

## boştaki köylü tapınağa gider (Game: iş seçimi). Günün işleri öndedir; boştakilerin bir bölümü köyde kalır
static func dene(g, v: Dictionary) -> bool:
	var t: Dictionary = g.imece.tap
	if t.is_empty() or not t.on or v.age >= 60 or v.hp < 50 or tap_durum(g) != "" or calisan(g) >= kapasite(g):
		return false
	return _yerine(g, v, t)

const HALKA := [[-2, -2], [-2, -1], [-2, 0], [-2, 1], [-2, 2], [2, -2], [2, -1], [2, 0], [2, 1], [2, 2], [-1, -2], [0, -2], [1, -2], [-1, 2], [0, 2], [1, 2]]
static func _yerine(g, v: Dictionary, t: Dictionary) -> bool:
	var dolu := {}
	for o in g.vil:
		if o.job != null and o.job.type == "imece":
			dolu[int(o.job.y)] = true
	var L := range(HALKA.size()).filter(func(q): return not dolu.has(q))
	L.shuffle()
	for q in L.slice(0, 4):
		var i: int = t.i + HALKA[q][0]
		var j: int = t.j + HALKA[q][1]
		if g.walk(i, j) and g.go_to(v, i, j):
			v.job = {"type": "imece", "ph": "go", "y": q, "pz": randi() % 3}
			return true
	return false

## Game.run_job
static func is_yap(g, v: Dictionary, j: Dictionary, dt: float) -> void:
	var t: Dictionary = g.imece.tap
	if t.is_empty() or not t.on or tap_durum(g) != "" or v.role != "" or g.is_night():
		v.job = null
		v.cool = 0.5
		return
	if j.ph == "go":
		if g.move(v, dt):
			j.ph = "work"
			v.timer = 24.0 + randf() * 20.0
			v.face = 1 if (t.i - t.j) + 0.0 - (v.x - v.y) > 0 else -1
		return
	v.timer -= dt
	v.an += dt * g.an_k
	t.em = float(t.em) + dt
	t.p = float(t.p) + dt / g.SF * g.mult(v, "build")
	if t.p >= float(TAP[t.ev].is):
		_asama(g)
		return
	if v.timer <= 0.0:
		if randf() < 0.3:
			g.xp_add(v, "build")
		v.job = null
		if not _yerine(g, v, t):
			v.cool = 0.5

static func _asama(g) -> void:
	var t: Dictionary = g.imece.tap
	var a: Dictionary = TAP[t.ev]
	t.ev = int(t.ev) + 1
	t.on = false
	t.p = 0.0
	t.bit = g.t     # bittiği an: haritada toz ve ışık
	for v in g.vil:
		if v.job != null and v.job.type == "imece":
			v.job = null
			v.cool = randf() * 2.0
	g.cult += float(a.k)
	g.add_mood(8, 8)
	g.at_hint = Vector2(t.i + 0.5, t.j + 0.5)
	g.Oyku.yaz(g, "zafer" if t.ev == TAP.size() else "olay", "Ata tapınağı: %s bitti." % a.n)
	if g.event == null:
		g.event = {"id": "imece_a", "sc": "imece%d" % t.ev, "alt": "Ata tapınağı · %d/%d" % [t.ev, TAP.size()], "t": a.n + " bitti", "d": "%s\n+%d kültür. %s." % [a.b, a.k, a.p], "o": ["Ne güzel oldu!"]}
		if t.ev < TAP.size() and tap_neden(g) == "":      # sıradaki aşama hemen başlatılabilir
			g.event.d += "\nSırada: %s (%s)." % [TAP[t.ev].n.to_lower(), mal_yazi(g, TAP[t.ev].c)]
			g.event.o = ["Sıradaki aşamaya başla", "Biraz dinlenelim"]
	else:
		g.toast.emit("Ata tapınağı: %s bitti! +%d kültür. %s." % [a.n, a.k, a.p], false)

## tapınağın içi yürünmez (3×3 kare)
static func engel_kur(g) -> void:
	g.engel = {}
	var t: Dictionary = g.imece.tap
	if not t.is_empty():
		for b in range(-1, 2):
			for a in range(-1, 2):
				g.engel[(int(t.j) + b) * g.N + int(t.i) + a] = true
	g._wdirty = true

static func bosalt(g) -> void:
	var t: Dictionary = g.imece.tap
	for L in [g.vil, g.raiders, g.wolves, g.bears, g.deer, g.wild, g.dogs, g.bodies, g.yig, g.caravans]:
		for o in L:
			if not (o is Dictionary) or not o.has("x") or absf(o.x - t.i - 0.5) > 1.6 or absf(o.y - t.j - 0.5) > 1.6:
				continue
			o.x = t.i + 0.5 + (2.0 if o.x >= t.i + 0.5 else -2.0)
			if o.has("path"):
				o.path = []
			if o.has("hunger") and o.job != null:
				g.release(o)
				o.job = null

# ---------------- 2. Kervan ----------------
## gidilebilecek yerler: [{h, n, r (ilişki ya da bağ), tb | ky}]
static func hedefler(g) -> Array:
	var o := []
	for tb in g.tribes:
		if tb.found:
			o.append({"h": "t%d" % int(tb.id), "n": tb.n, "r": int(tb.rel), "col": tb.col, "tb": tb})
	for i in g.imece.koy.size():
		var q: Dictionary = g.imece.koy[i]
		o.append({"h": "k%d" % i, "n": q.ad, "r": roundi(q.bag), "col": "e8a33c", "ky": q})
	return o

static func hedef(g, h: String):
	for q in hedefler(g):
		if q.h == h:
			return q
	return null

static func yuk(g, r: String, b: int) -> int:
	return maxi(ALT[b], roundi(int(g.st.get(r, 0)) * PAY[b] / 10.0) * 10)

static func _uzak(g, q: Dictionary) -> float:
	var f: Dictionary = g.fire()
	var s: Dictionary = q.tb if q.has("tb") else q.ky
	return Vector2(s.i - f.i, s.j - f.j).length()

static func gunu(g, q: Dictionary) -> int:
	return clampi(roundi(_uzak(g, q) / 22.0) + 1, 2, 5)

static func tehlike(g, q: Dictionary, b: int) -> int:
	if g.diff == 0:
		return 0
	var p := 12.0 + 3.0 * b + (6.0 if q.has("tb") and q.tb.rel < 10 else 0.0) - (6.0 if q.has("ky") or q.tb.get("al", false) else 0.0)
	return clampi(roundi(p * (1.4 if g.diff == 2 else 1.0)), 3, 35)

## yükün karşılığı: {mal: {r: n}, rel, kp, cult, bag}
static func karsilik(g, q: Dictionary, r: String, n: int, ni: String) -> Dictionary:
	var k := pow(n * float(DEG[r]) / 35.0, 0.7)
	var o := {"mal": {}, "rel": 0, "kp": 0, "bag": 0, "cult": roundi(2.0 * k)}
	if q.has("ky"):
		o.bag = mini(30, roundi(4 + 3 * k))
		o.cult = roundi(3.0 * k)
	elif ni == "dost":
		o.rel = mini(25, roundi(4 + 2 * k))
		o.cult = roundi(6.0 * k)
	elif ni == "bilgi":
		o.kp = mini(16, roundi(1 + 1.2 * k))
		o.rel = 1
	else:
		o.rel = 2
		for m in GETIR[q.tb.att]:
			if m == "sn" and g.age < 3:
				continue
			var c := roundi(float(GETIR[q.tb.att][m]) * k)
			if c > 0:
				o.mal[m] = c
	return o

static func karsilik_yazi(g, o: Dictionary) -> String:
	var l := []
	for m in o.mal:
		l.append("%d %s" % [o.mal[m], g.RESN[m]])
	if o.kp > 0:
		l.append("%d bilgi" % o.kp)
	if o.bag > 0:
		l.append("bağ +%d" % o.bag)
	if o.rel > 0:
		l.append("ilişki +%d" % o.rel)
	if o.cult > 0:
		l.append("%d kültür" % o.cult)
	return ", ".join(l)

static func kerv_neden(g, h: String, r: String, b: int) -> String:
	var q = hedef(g, h)
	if q == null:
		return "gidecek yer yok"
	if g.imece.kerv.any(func(k): return k.h == h):
		return "oraya giden kervan var"
	if g.imece.kerv.size() >= KERV_EN:
		return "aynı anda en çok %d kervan" % KERV_EN
	if q.has("tb") and q.tb.rel < -20:
		return "önce barış yap"
	var n := yuk(g, r, b)
	if int(g.st.get(r, 0)) < n:
		return "%d %s gerek" % [n, g.RESN[r]]
	if r == "ta" and g.yiyecek() - n < g.vil.size() * 6 * g.GU:
		return "köye tahıl kalmaz"
	if bosta(g).size() < EKIP[b]:
		return "%d kişi boşta olmalı" % EKIP[b]
	if g.hostile_active():
		return "önce tehlike geçsin"
	return ""

static func kerv_basla(g, h: String, r: String, b: int, ni: String, oto := false) -> String:
	var w := kerv_neden(g, h, r, b)
	if w != "":
		return w
	var q = hedef(g, h)
	var n := yuk(g, r, b)
	var kim := bosta(g)
	kim.shuffle()
	kim.sort_custom(func(x, y): return x.age < 45 and y.age >= 45)
	kim = kim.slice(0, EKIP[b])
	var kay := []
	for v in kim:
		_ayir(g, v)
		g.vlog(v, "%s yoluna kervanla çıktı." % q.n)
		kay.append(g.vser(v))
		g.vil.erase(v)
	g.st[r] -= n
	var d := gunu(g, q)
	g.imece.kid = int(g.imece.kid) + 1
	g.imece.kerv.append({"id": g.imece.kid, "h": h, "ad": q.n, "m": kay, "don": g.day + d, "r": r, "n": n, "b": b, "ni": ni, "rs": tehlike(g, q, b), "oto": oto, "gel": false})
	var s: Dictionary = q.tb if q.has("tb") else q.ky
	var f: Dictionary = g.fire()
	_yuru(g, f.i + 1, f.j + 1, s.i, s.j)
	g.assign_roles()
	g.jobs_changed.emit()
	g.toast.emit("Kervan %s yoluna çıktı: %d kişi, %d %s. %d gün sonra döner." % [q.n, kay.size(), n, g.RESN[r], d], false)
	return ""

static func _ayir(g, v: Dictionary) -> void:
	g.release(v)
	v.job = null
	v.carry = null
	v.path = []
	if v.role != "":
		g.want[v.role] = maxi(0, int(g.want.get(v.role, 0)) - 1)
	v.role = ""

## (i,j) yakınında, (hi,hj) yerine dışarıdan gidilebilen en yakın boş kare: kalabalık köyde ocağın çevresi
## evlerle kapalıdır, kervan oradan yola çıkamıyor ve haritada hiç görünmüyordu
static func kapi(g, i: int, j: int, hi: int, hj: int, atla := 0) -> Vector2i:
	for r in range(0, 22):
		var hal: Array[Vector2i] = []
		for dj in range(-r, r + 1):
			for di in range(-r, r + 1):
				if maxi(absi(di), absi(dj)) == r and g.inb(i + di, j + dj) and g.bld_at[(j + dj) * g.N + i + di] == null and g._ok(0, i + di, j + dj):
					hal.append(Vector2i(i + di, j + dj))
		hal.sort_custom(func(a, b): return Vector2(a.x - hi, a.y - hj).length_squared() < Vector2(b.x - hi, b.y - hj).length_squared())
		for c in hal:
			if g.astar(c.x, c.y, hi, hj, 0, false, false) != null:
				if atla <= 0:
					return c
				atla -= 1
				break   # ikinci kervan bir halka dışarıdan çıkar
	return Vector2i(-1, -1)

static func _yuru(g, i0: int, j0: int, i1: int, j1: int, kid := -1, atla := 0) -> bool:
	if g.caravans.size() >= 6:
		return false
	var f: Dictionary = g.fire()      # hangi uç bizim köyde?
	if absi(i0 - f.i) + absi(j0 - f.j) < absi(i1 - f.i) + absi(j1 - f.j):
		var k := kapi(g, i0, j0, i1, j1, atla)
		if k.x >= 0:
			i0 = k.x
			j0 = k.y
	else:
		var k := kapi(g, i1, j1, i0, j0, atla)
		if k.x >= 0:
			i1 = k.x
			j1 = k.y
	var p = g.astar(i0, j0, i1, j1, 0, false, false)
	if p == null or p.is_empty() or p.size() > 400:
		return false
	var c := {"x": i0 + 0.5, "y": j0 + 0.5, "path": p, "face": 1, "an": 0.0, "wait": 0.0, "col": "e8a33c"}
	if kid >= 0:
		c.kid = kid
	g.caravans.append(c)
	return true

## kervan köye vardı (Game.update_caravans ya da gün başı)
static func kerv_don(g, id: int) -> void:
	var x = null
	for q in g.imece.kerv:
		if int(q.id) == id:
			x = q
	if x == null:
		return
	g.imece.kerv.erase(x)
	var f: Dictionary = g.fire()
	var geri := []
	for m in x.m:
		var v: Dictionary = g.vload(m)
		v.x = f.i + 0.5 + (randf() - 0.5) * 3
		v.y = f.j + 1.5 + randf()
		v.path = []
		v.job = null
		g.xp_add(v, "gather", 1)
		geri.append(v)
	var q = hedef(g, x.h)
	var msg := ""
	var kotu: bool = randi() % 100 < int(x.rs)
	if q == null:
		msg = "Kervan döndü: %s artık yerinde değil." % x.ad
		g.st[x.r] = int(g.st.get(x.r, 0)) + int(x.n) / 2
	else:
		var o := karsilik(g, q, x.r, int(x.n) / (2 if kotu else 1), x.ni)
		for m in o.mal:
			g.st[m] = int(g.st.get(m, 0)) + int(o.mal[m])
		if o.kp > 0:
			g.gain_kp(o.kp, "kervanın anlattıkları")
		g.cult += float(o.cult)
		if q.has("tb"):
			g.tribe_rel(q.tb, o.rel)
		else:
			_bag(g, q.ky, o.bag)
			q.ky.n = minf(48.0, float(q.ky.n) + o.bag * 0.08)
		msg = "%s kervanı döndü: %s." % [x.ad, karsilik_yazi(g, o)]
		if kotu:
			for v in geri:
				if randf() < 0.4:
					v.hp = mini(v.hp, 55)
			msg += " Haydutlar yolda yükün yarısını aldı."
	g.imece.kn = int(g.imece.kn) + 1
	g.assign_roles()
	g.jobs_changed.emit()
	g.toast.emit(msg, kotu)
	if x.oto and q != null:
		var w := kerv_basla(g, x.h, x.r, int(x.b), x.ni, true)
		if w != "":
			g.toast.emit("%s kervanı bu kez beklemede: %s." % [x.ad, w], false)
			g.imece.bek = {"h": x.h, "r": x.r, "b": int(x.b), "ni": x.ni, "son": g.day + BEK}

## köyde kimse kalmadı: yoldakiler hemen döner
static func hepsi_don(g) -> void:
	for q in g.imece.kerv.duplicate():
		q.oto = false
		kerv_don(g, int(q.id))

# ---------------- 3. Yavru köy ----------------
static func goc_neden(g) -> String:
	if g.imece.koy.size() >= KOY_EN:
		return "en çok %d yavru köy olur" % KOY_EN
	if g.vil.size() < NUF:
		return "köy %d kişi olmalı (şimdi %d)" % [NUF, g.vil.size()]
	if g.imece.koy.any(func(q): return int(q.sv) < 2):
		return "önce son kurulan köy Oba olsun"
	if g.season() == 3:
		return "kışın göç edilmez"
	var n := gocecek(g).size()
	if n < GOC:
		return "%d genç yetişkin boşta olmalı (şimdi %d)" % [GOC, n]
	return _bedel_eksik(g, KOY_C)

## eşler birlikte gider (biri çalışıyorsa işini bırakır); reis ve eşi, yaşlılar ve küçük çocuğu olanlar kalır; unvanlılar en son seçilir
static func gocecek(g) -> Array:
	var ana := {}
	for v in g.vil:
		if v.child and v.age < 12:
			for p in v.get("pa", []):
				ana[int(p)] = true
	var olur := func(v): return v.age < 48 and not v.sick and int(v.id) != g.chief and not ana.has(int(v.id)) and not v.hidden
	var L := []
	for v in bosta(g):
		var m := int(v.get("mate", -1))
		var e = g.vil_by_id(m) if m >= 0 else null
		if m >= 0 and e == null:
			continue      # eşi yolda: o dönmeden göç etmez
		if olur.call(v) and (e == null or olur.call(e)):
			L.append([(2 if str(v.get("ti", "")) != "" else 0) + (0 if e != null else 1), v, e])
	L.sort_custom(func(a, b): return a[0] < b[0])
	var o := []
	var al := {}
	for q in L:
		if o.size() >= GOC:
			break
		for v in [q[1], q[2]]:
			if v != null and not al.has(int(v.id)):
				o.append(v)
				al[int(v.id)] = true
	return o

static func goc(g) -> String:
	var s: Dictionary = g.imece.aday
	if not TIP.has(str(s.get("tip", ""))):
		return "önce yer seç"
	var w := goc_neden(g)
	if w != "":
		return w
	if not g.Saga._bos_mu(g, s.i, s.j, 1):
		return "orası artık boş değil"
	var kim := gocecek(g)
	for v in kim:
		_ayir(g, v)
		g.vil.erase(v)
		g.Don.birak(g, v)
	for v in kim:      # birlikte gidenler birbirini özlemez; kalanlar özler
		g.forget(str(v.id))
		g._family_loss(v, true)
	_ode(g, KOY_C)
	var ad: String = TIP[s.tip].ad[0]
	for q in TIP[s.tip].ad:
		if not g.imece.koy.any(func(k): return k.ad == q):
			ad = q
			break
	g.imece.koy.append({"i": s.i, "j": s.j, "hk": "yavru", "tip": s.tip, "ad": ad, "n": float(kim.size()), "bag": 60.0, "sv": 1, "kur": g.day, "mal": g.day + 6, "kopuk": false, "bas": kim[0].name})
	g.imece.aday = {}
	g.imece.goc = g.day
	g.imece.ist = g.day + 9 + randi() % 4
	g.reveal(s.i + 0.5, s.j + 0.5, 8)
	var f: Dictionary = g.fire()
	_yuru(g, f.i + 1, f.j + 1, s.i, s.j)
	_yuru(g, f.i + 1, f.j + 1, s.i, s.j, -1, 1)
	g.cult += 150.0
	g.add_mood(4, 4)
	g.assign_roles()
	g.jobs_changed.emit()
	g.Oyku.yaz(g, "olay", "%d kişi göçüp %s ocağını yaktı. Başlarında %s var." % [kim.size(), ad, kim[0].name])
	g.toast.emit("%d kişi yola çıktı: %s kuruluyor! +150 kültür." % [kim.size(), ad], false)
	return ""

static func _bag(g, q: Dictionary, n: float) -> void:
	q.bag = clampf(float(q.bag) + n, 0.0, 100.0)
	if q.bag <= 0.0 and not q.kopuk:
		q.kopuk = true
		g.toast.emit("%s bize küstü: artık mal yollamıyor. Bir kervan yollarsan gönlü olur." % q.ad, true)
		g.Oyku.yaz(g, "olay", "%s eski ocağına küstü." % q.ad)
	elif q.kopuk and q.bag >= 20.0:
		q.kopuk = false
		q.mal = g.day + 6
		g.toast.emit("%s ile barıştık, yeniden mal yollayacak." % q.ad, false)

## bir sevkiyatta gelen
static func sevk(g, q: Dictionary) -> Dictionary:
	var o := {}
	var V: Dictionary = TIP[q.tip].v
	for r in V:
		if r == "sn" and g.age < 3:
			continue
		o[r] = int(V[r]) * int(q.sv)
	return o

static func mal_yazi(g, m: Dictionary) -> String:
	return ", ".join(m.keys().map(func(r): return "%d %s" % [int(m[r]), g.RESN[r]]))

## akında yardıma gelen yavru köyler
static func yardimci(g) -> int:
	return mini(2, g.imece.koy.filter(func(q): return int(q.sv) >= 2 and not q.kopuk).size())

# ---------------- gün ----------------
static func kultur(g) -> float:
	var n := float(KULTUR[tap_ev(g)])
	for q in g.imece.koy:
		if not q.kopuk:
			n += 2.0 * int(q.sv)
	return n

static func gun(g) -> void:
	var B: Dictionary = g.imece
	g.cult += kultur(g)
	if not B.tap.is_empty() and float(B.tap.em) > 0.0:      # imece aşı: dünkü emeğe göre
		var n := ceili(float(B.tap.em) / (g.DAY * 0.55) * AS)
		B.tap.em = 0.0
		var a := mini(n, int(g.st.ta))
		g.st.ta -= a
		g.sofra_al(n - a)
	if B.get("bek", {}) != {}:      # yinelenen kervan: engel kalkınca yola çıkar
		var k: Dictionary = B.bek
		if g.day > int(k.son) or B.kerv.any(func(q): return q.h == k.h) or kerv_basla(g, k.h, k.r, int(k.b), k.ni, true) == "":
			B.bek = {}
	for x in B.kerv.duplicate():
		if g.day < int(x.don) or x.gel:
			if x.gel and g.day > int(x.don) + 1:      # görseli yolda kaybolduysa (kayıt, kapanan yol) içeri al
				kerv_don(g, int(x.id))
			continue
		var q = hedef(g, x.h)
		x.gel = true
		var f: Dictionary = g.fire()
		var s: Dictionary = {} if q == null else (q.tb if q.has("tb") else q.ky)
		if q == null or not _yuru(g, int(s.i), int(s.j), f.i + 1, f.j + 1, int(x.id)):
			kerv_don(g, int(x.id))
	for q in B.koy:
		if q.kopuk:
			continue
		q.n = minf(48.0, float(q.n) + 0.10 + 0.002 * float(q.bag))
		if float(q.bag) > 50.0:
			q.bag = maxf(50.0, float(q.bag) - 0.4)
		var sv := 1 + (1 if q.n >= SVK[1] else 0) + (1 if q.n >= SVK[2] else 0)
		if sv > int(q.sv):
			q.sv = sv
			g.cult += 100.0 * sv
			g.at_hint = Vector2(q.i + 0.5, q.j + 0.5)
			g.toast.emit("%s büyüdü, artık bir %s! +%d kültür.%s" % [q.ad, SVN[sv - 1].to_lower(), 100 * sv, " Akınlarda yardıma gelecekler." if sv == 2 else ""], false)
			g.Oyku.yaz(g, "olay", "%s büyüdü: %s oldu." % [q.ad, SVN[sv - 1].to_lower()])
		if g.day >= int(q.mal):
			q.mal = g.day + 6
			var m := sevk(g, q)
			for r in m:
				g.st[r] = int(g.st.get(r, 0)) + int(m[r])
			var f: Dictionary = g.fire()
			_yuru(g, int(q.i), int(q.j), f.i + 1, f.j + 1)
			g.toast.emit("%s kervanı geldi: %s." % [q.ad, mal_yazi(g, m)], false)

# ---------------- kartlar ----------------
static func sira(g) -> bool:
	var B: Dictionary = g.imece
	if not acik(g) or g.hostile_active():
		return false
	if not B.tan:
		return g.vil.size() >= 45 and g.free_count() >= 10
	if tap_ev(g) >= 4 and g.day % (g.SDAYS * 4) == g.SDAYS + 2 and int(B.toren) != g.day:
		return true
	return g.day >= int(B.ist) and B.koy.any(func(q): return not q.kopuk)

static func kart(g) -> Dictionary:
	var B: Dictionary = g.imece
	if not B.tan:
		B.tan = true
		return {"id": "imece_ilk", "sc": "imece0", "alt": "İmece", "t": "Boşta duran eller",
			"d": "Ambar dolu, köy kalabalık. Akşam ocağın başında yaşlılar aynı şeyi konuştu: bu kadar el bir araya gelirse ne yapamaz? Atalara bir tapınak, komşulara kervan, uzakta yeni bir ocak…\nKabile › İmece'den bir iş seç.", "o": ["Bakalım neler var", "Sonra bakarım"]}
	if tap_ev(g) >= 4 and g.day % (g.SDAYS * 4) == g.SDAYS + 2 and int(B.toren) != g.day:
		B.toren = g.day
		return {"id": "imece_t", "sc": "imece4", "alt": "Ata tapınağı", "t": "Yıldız töreni",
			"d": "Yılın en kısa gecesi. Güneş iki ulu taşın tam arasından doğacak. Bütün köy hazır, komşuların yolu da buraya düşebilir.",
			"o": ["Komşuları da çağıralım (120 yiyecek)", "Kendi aramızda (30 yiyecek)"]}
	var L: Array = B.koy.filter(func(q): return not q.kopuk)
	var q: Dictionary = L.pick_random()
	var c := IST.keys().filter(func(k): return k != str(q.get("sonk", "")) and not (k == "giysi" and g.season() < 2) and not (k == "dugun" and g.season() == 3))
	return istek(g, q, c.pick_random())

static func istek(g, q: Dictionary, k: String) -> Dictionary:
	q.sonk = k
	g.imece.ist = g.day + 10 + randi() % 6
	var m := {}
	for r in IST[k].m:
		m[r] = int(IST[k].m[r]) * int(q.sv)
	var yr := {}
	for r in m:
		yr[r] = ceili(m[r] / 2.0)
	var f := {"k": q.ad, "a": str(q.bas)}
	return {"id": "imece_k", "sc": IST[k].sc, "alt": "%s · yavru köyümüz" % q.ad, "t": IST[k].t.format(f), "d": IST[k].d.format(f), "ky": g.imece.koy.find(q), "k": k, "m": m,
		"o": ["Yolla (%s)" % mal_yazi(g, m), "Yarısını yolla (%s)" % mal_yazi(g, yr), "Bu kez olmaz"]}

## seçeneğe mal yetiyor mu
static func yeter(g, e: Dictionary, n: int) -> bool:
	if e.id == "imece_t":
		return g.sofra() >= [120, 30][mini(n, 1)]
	if e.id != "imece_k" or n >= 2:
		return true
	for r in e.m:
		if (g.sofra() if r == "f" else int(g.st.get(r, 0))) < ceili(int(e.m[r]) / (n + 1.0)):
			return false
	return true

static func sec(g, e: Dictionary, n: int) -> void:
	match str(e.id):
		"imece_a":
			if n == 0 and e.o.size() > 1:
				var w := tap_basla(g)
				if w != "":
					g.toast.emit(g.buyuk(w) + ".", false)
		"imece_t":
			if not yeter(g, e, n):
				g.toast.emit("Sofraya koyacak yiyecek yok; tören sessiz geçti.", true)
				g.cult += 40.0
				return
			g.sofra_al([120, 30][mini(n, 1)])
			g.cult += 250.0 if n == 0 else 100.0
			g.add_mood(10 if n == 0 else 6, 6)
			if n == 0:
				for tb in g.tribes:
					if tb.found and tb.rel > -40:
						g.tribe_rel(tb, 12)
				for q in g.imece.koy:
					_bag(g, q, 10)
			g.toast.emit("Güneş iki taşın arasından doğdu. +%d kültür%s." % [250 if n == 0 else 100, ", bütün komşularla ilişki +12" if n == 0 else ""], false)
			g.Oyku.yaz(g, "olay", "Ata tapınağında Yıldız töreni yapıldı.")
		"imece_k":
			if int(e.ky) < 0 or int(e.ky) >= g.imece.koy.size():
				return
			var q: Dictionary = g.imece.koy[int(e.ky)]
			while n < 2 and not yeter(g, e, n):
				n += 1
			if n < 2:
				_ode(g, e.m, 1.0 if n == 0 else 0.5)
				_bag(g, q, 14 if n == 0 else 4)
				q.n = float(q.n) + (1.0 if n == 0 else 0.0)
				g.cult += 20.0 if n == 0 else 6.0
				var f: Dictionary = g.fire()
				_yuru(g, f.i + 1, f.j + 1, int(q.i), int(q.j))
				g.toast.emit("%s %s." % [q.ad, "bunu unutmayacak (bağ +14)" if n == 0 else "teşekkür etti (bağ +4)"], false)
			else:
				q.n = maxf(8.0, float(q.n) + int(IST[e.k].n))
				_bag(g, q, -14)
				g.toast.emit("%s kendi başının çaresine bakacak (bağ −14)." % q.ad, true)

# ---------------- arayüz için ----------------
static func kart_yazi(g, m: Dictionary) -> String:
	if is_same(m, g.imece.aday):
		if m.tip == "tapinak":
			return "Yaşlılar burayı beğendi. İlk aşama: %s (%s). Boştaki köylüler çalışır." % [TAP[0].n.to_lower(), mal_yazi(g, TAP[0].c)]
		return "%s. %s %d kişi ve %s gider." % [TIP[m.tip].n, TIP[m.tip].d, GOC, mal_yazi(g, KOY_C)]
	if m.hk == "tapinak":
		var ev := int(m.ev)
		if m.on:
			var w := tap_durum(g)
			return "%s: %%%d. %s" % [TAP[ev].n, yuzde(g), "%d kişi çalışıyor." % calisan(g) if w == "" else "Duruyor: %s." % w]
		if ev >= TAP.size():
			return "Köyün ortak eseri. Her yaz burada Yıldız töreni yapılır."
		var w2 := tap_neden(g)
		return "%d/%d aşama bitti. Sırada: %s (%s).%s" % [ev, TAP.size(), TAP[ev].n.to_lower(), mal_yazi(g, TAP[ev].c), "" if w2 == "" else " %s." % g.buyuk(w2)]
	return "%s · %d kişi · bağ %d.%s" % [SVN[int(m.sv) - 1], int(m.n), roundi(m.bag), " Bize küs: kervan yolla." if m.kopuk else " %d gün sonra %s yollar." % [maxi(1, int(m.mal) - g.day), mal_yazi(g, sevk(g, m))]]

static func yuzde(g) -> int:
	var t: Dictionary = g.imece.tap
	return 0 if t.is_empty() or int(t.ev) >= TAP.size() else mini(99, int(100.0 * float(t.p) / float(TAP[t.ev].is)))

## danışman ve rozet: boşta çok kişi var, başlatılabilecek bir iş duruyor
static func oneri(g) -> String:
	var bs: int = g.free_count() - calisan(g)
	if not acik(g) or bs < 10 or g.hostile_active():
		return ""
	if tap_neden(g) == "":
		return "%d kişi boşta: Kabile › İmece'den %s." % [bs, "ata tapınağına başla" if g.imece.tap.is_empty() else "tapınağın sıradaki aşamasını başlat"]
	if goc_neden(g) == "":
		return "Köy kalabalık: Kabile › İmece'den yeni bir köy kurmaya aile yolla."
	if g.imece.kerv.is_empty() and g.st.ta > g.vil.size() * 20 and hedefler(g).any(func(q): return kerv_neden(g, q.h, "ta", 0) == ""):
		return "Ambarda %d tahıl birikti: Kabile › İmece'den komşuya kervan yolla." % int(g.st.ta)
	return ""
