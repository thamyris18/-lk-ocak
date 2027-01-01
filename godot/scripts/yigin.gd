extends RefCounted
## Yerdeki yığınlar ve depo sınırları. Av, ganimet gibi mallar yerinde kalır; avcı ve boştakiler taşıyana dek depoya girmez.
## Yığın: Game.yig içinde {x, y, r: {mal: sayı}, d: bozulacağı gün}. Bütün işlevler `g` (Game) üstünde çalışır.

const EL := {"et": 10, "f": 10, "w": 6, "hd": 3, "b": 5}   # bir köylünün bir seferde taşıdığı (90 saniyelik günde; yuk() böler)
const DAYAN := 4       # yerde kaç gün kalır (et 2 gün)
## depoda duran mallar: ocağın çevresinde 40, her depo +40, her ambar +100. Giysi, alet ve zırh köylünün üstündedir, sayılmaz.
const MAL := {"bl": 1, "h": 1, "hd": 1, "b": 1, "fl": 1, "li": 1, "yu": 1, "km": 1, "cu": 1, "sn": 1, "bk": 1, "tn": 1, "tz": 1}
const SOFRA := {"f": 1, "et": 1, "ke": 1}   # yiyecek yeri ortaktır

static func mal_yer(g) -> int:
	var n := 40
	for b in g.bld:
		if b.k == "store" and b.done:
			n += 100 if b.lv >= 2 else 40
	return n

## r malından kaç tane daha sığar
static func bos(g, r: String) -> int:
	if SOFRA.has(r):
		return maxi(0, g.scap() - int(g.st.f) - int(g.st.et) - int(g.st.ke))
	if r == "w" or r == "s" or r == "ta" or r == "fi":
		return maxi(0, g.scap() - int(g.st[r]))
	if MAL.has(r):
		return maxi(0, mal_yer(g) - int(g.st[r]))
	if r == "sm":
		return maxi(0, g.Agil.saman_yer(g) - int(g.st.sm))
	return 9999

## depoya n tane koyar, sığanı döner; sığmayan için arada bir uyarır
static func koy(g, r: String, n: int, x: float, y: float) -> int:
	var a := mini(n, bos(g, r))
	g.st[r] = int(g.st.get(r, 0)) + a
	if a < n and r != "sm" and g.warned.get("full" + r, -1) <= g.day:
		g.warned["full" + r] = g.day + g.gs(4)
		g.say("Depolar dolu: %s sığmıyor. Yeni depo kur%s." % [g.RESN[r], " ya da ambara yükselt" if g.tech.has("ambar") else ""], true, x, y)
	return a

## dolu mallar (danışman ve panel): en çok 3 ad
static func dolu(g) -> Array:
	var a := []
	for r in ["w", "s", "f", "ta"] + MAL.keys():
		if bos(g, r) <= 0:
			a.append("yiyecek" if r == "f" else g.RESN[r])
	return a

# ---------------- yığınlar ----------------
## gun: yerde kaç gün kalır; yakin: birleşeceği yığının en çok uzaklığı (karesi). Uzun ömürlü (yıkıntı) ile çürüyen mal karışmaz
static func birak(g, x: float, y: float, r: Dictionary, gun := DAYAN, yakin := 1.2) -> Variant:
	var m := {}
	for k in r:
		if int(r[k]) > 0:
			m[k] = int(r[k])
	if m.is_empty():
		return null
	for y0 in g.yig:
		if g.d2(y0.x, y0.y, x, y) < yakin and y0.get("uz", false) == (gun > DAYAN):
			for k in m:
				y0.r[k] = int(y0.r.get(k, 0)) + m[k]
			y0.d = maxi(y0.d, g.day + gun)
			return y0
	if not g.walk(floori(x), floori(y)):   # suya ya da binanın içine düşmesin
		var p: Vector2 = g.land_near(x, y, 1.5, func() -> float: return randf())
		x = p.x
		y = p.y
	g.yig.append({"x": x, "y": y, "r": m, "d": g.day + gun})
	if gun > DAYAN:
		g.yig[-1].uz = true
	return g.yig[-1]

## Av düştü: malı yerde yığın olur; avcı yüzer, taşıyabildiğini alır, kalanı için döner (ötekiler de taşır).
## Yüzme, avın bütün işini (iz sürme, yüzme, taşıma) uzun günde de eskisi kadar pay tutacak süreye tamamlar
const YUZ := [6.0, 120.0]
static func av(g, v: Dictionary, x: float, y: float, r: Dictionary) -> void:
	var m = birak(g, x, y, r)
	v.path = []
	if m == null:
		v.job = null
		return
	var top := 0.0
	for k in m.r:
		top += int(m.r[k])
	var sefer := 0.5 + 0.5 * ceilf(top / (yuk(g, "et") + 1.0))   # kalanın yarısını başkaları taşır
	var sn := clampf((g.SF - sefer) * 2.0 * float(v.job.get("yl", 0.0)), YUZ[0], YUZ[1]) if g.SF > 1.0 else 0.0
	m.bad = g.t + sn + 0.5   # yüzülürken başkası gelmesin
	v.job = {"type": "tasi", "yg": m, "ph": "yuz"}
	v.timer = sn

static func gun(g) -> void:
	for y in g.yig:
		if y.d - g.day <= DAYAN - 2 and y.r.has("et"):
			y.r.erase("et")   # et iki günde kokar
	g.yig = g.yig.filter(func(y): return y.d > g.day and not y.r.is_empty())

## yığından alınacak mal ("" = taşınacak bir şey yok): önce et
static func _al(g, y: Dictionary) -> String:
	for k in ["et", "f", "hd", "b", "w"]:
		if int(y.r.get(k, 0)) > 0 and bos(g, k) > 0:
			return k
	for k in y.r:
		if not EL.has(k) and bos(g, k) > 0:
			return k
	return ""

static func yolda(g, y: Dictionary) -> int:
	var n := 0
	for o in g.vil:
		if o.job != null and o.job.type == "tasi" and is_same(o.job.yg, y):
			n += 1
	return n

static func dene(g, v: Dictionary, uzak := 1600.0) -> bool:
	if g.yig.is_empty():
		return false
	var best = null
	var bd := uzak
	for y in g.yig:
		var top := 0
		for k in y.r:
			top += int(y.r[k])
		if yolda(g, y) * maxi(1, roundi(10.0 / g.SF)) >= top or _al(g, y) == "" or float(y.get("bad", -1.0)) > g.t:
			continue
		var d: float = g.d2(y.x, y.y, v.x, v.y)
		if d < bd:
			bd = d
			best = y
	if best == null:
		return false
	if not g.go_to(v, floori(best.x), floori(best.y)):
		best.bad = g.t + 20.0
		return false
	v.job = {"type": "tasi", "yg": best, "ph": "go"}
	return true

static func yuk(g, k: String) -> int:
	return ceili(int(EL.get(k, 5)) * (1.5 if g.pack else 1.0) / g.SF)

static func isle(g, v: Dictionary, dt: float) -> void:
	var y: Dictionary = v.job.yg
	if v.job.ph == "go":
		if g.move(v, dt):
			v.job.ph = "al"
			v.timer = 0.8
		return
	if v.job.ph == "yuz" and v.role == "hunt" and g.hostile_active():
		y.bad = -1.0
		v.job = null   # av bekler, savunma beklemez
		return
	v.timer -= dt
	v.an += dt * g.an_k
	if v.timer > 0:
		return
	var k := _al(g, y) if g.yig.any(func(o): return is_same(o, y)) else ""
	v.job = null
	if k == "":
		return
	var n := mini(int(y.r[k]), yuk(g, k))
	y.r[k] -= n
	if y.r[k] <= 0:
		y.r.erase(k)
	v.carry = {"r": k, "n": n, "k": {"et": "meat", "f": "berry", "hd": "deri", "b": "kemik"}.get(k, ""), "yig": true}
	# küçük parçalar aynı yükle gider: son kırıntı için ayrıca yola çıkılmaz
	if k == "et" and int(y.r.get("hd", 0)) == 1:
		v.carry.ek = {"hd": 1}
		y.r.erase("hd")
	var kal := 0
	for q in y.r:
		kal += int(y.r[q])
	if kal <= 3 and not y.get("uz", false):
		for q in y.r.keys():
			if q == k:
				v.carry.n += int(y.r[q])
			else:
				if not v.carry.has("ek"):
					v.carry.ek = {}
				v.carry.ek[q] = int(v.carry.ek.get(q, 0)) + int(y.r[q])
		y.r.clear()
	if y.r.is_empty():
		g.yig.erase(y)
	g.to_drop(v)

## yığının içindekiler (bilgi balonu)
static func ozet(g, y: Dictionary) -> String:
	return ", ".join(y.r.keys().map(func(k): return "%d %s" % [y.r[k], g.RESN[k]]))

static func yaz(g) -> Array:
	return g.yig.map(func(y): return [snappedf(y.x, 0.01), snappedf(y.y, 0.01), y.r, y.d] + ([1] if y.get("uz", false) else []))

static func oku(g, d) -> void:
	g.yig = []
	if d is Array:
		for q in d:
			if q is Array and q.size() >= 4 and q[2] is Dictionary:
				var r := {}
				for k in q[2]:
					if g.st.has(str(k)):
						r[str(k)] = int(q[2][k])
				g.yig.append({"x": float(q[0]), "y": float(q[1]), "r": r, "d": int(q[3])})
				if q.size() > 4:
					g.yig[-1].uz = true
