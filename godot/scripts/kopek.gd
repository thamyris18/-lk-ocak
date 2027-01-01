extends RefCounted
## Köpeklerin adı, yaşı ve yavruları. Her köpekte: nm ad, ds cinsiyet (0 erkek, 1 dişi), dg doğduğu gün; kayda "kopek" olarak girer.
## Yavru (YAVRU günden küçük) küçük çizilir, çocukların ardından koşar, dövüşmez. Yavruların yeri stats.yav ile sayılır (Game.dog_target).

const AD := ["Karabaş", "Akbaş", "Çomar", "Alaca", "Boz", "Duman", "Benek", "Kınalı", "Tarçın", "Zeytin", "Poyraz", "Ayaz", "Yumak", "Pati", "Gölge", "Şimşek", "Tüylü", "Kömür", "Çakıl", "Sarıkız", "Paşa", "Cesur", "Minik", "Toprak"]
const YAVRU := 10        # gün
const YAS := 20          # bir köpek yılı (gün) = oyunun yılı
const OMUR := 11         # bundan sonra her yıl ölme payı

static func yeni_ad(g) -> String:
	var dolu: Array = g.dogs.map(func(d): return d.get("nm", ""))
	var s := AD.filter(func(a): return not dolu.has(a))
	return s[randi() % s.size()] if not s.is_empty() else "%s %d" % [AD[randi() % AD.size()], g.dogs.size()]

static func kur(g, d: Dictionary, yavru := false) -> Dictionary:
	if not d.has("nm"):
		d.nm = yeni_ad(g)
		d.ds = randi() % 2
		d.dg = g.day if yavru else g.day - YAS * (1 + randi() % 4)
	return d

static func kucuk(g, d: Dictionary) -> bool:
	return g.day - int(d.get("dg", -999)) < YAVRU

static func yas(g, d: Dictionary) -> int:
	return maxi(0, (g.day - int(d.get("dg", g.day))) / YAS)

static func boy(g, d: Dictionary) -> float:
	return clampf(0.52 + 0.48 * (g.t / g.DAY - float(d.get("dg", -999))) / YAVRU, 0.52, 1.0)

static func yaz(g) -> Array:
	return g.dogs.map(func(d): return [d.get("nm", ""), int(d.get("ds", 0)), int(d.get("dg", 0))])

static func oku(g, l: Array) -> void:
	for n in mini(l.size(), g.dogs.size()):
		if str(l[n][0]) != "":
			g.dogs[n].nm = str(l[n][0])
			g.dogs[n].ds = int(l[n][1])
			g.dogs[n].dg = int(l[n][2])

static func gun(g) -> void:
	for d in g.dogs.duplicate():
		var y := yas(g, d)
		if y >= OMUR and randf() < 0.012 * (y - OMUR + 1):
			g.dogs.erase(d)
			if int(g.stats.get("yav", 0)) > 0:
				g.stats.yav = int(g.stats.yav) - 1
			g.toast.emit("Yaşlı köpek %s öldü, %d yaşındaydı." % [d.nm, y], false)
			g.Oyku.yaz(g, "kopek", "Köyün köpeği %s %d yaşında öldü." % [d.nm, y])
			for v in g.vil:
				if v.child or v.role == "hunt":
					g.think(v, "kopek", -4, 3, "Köpek %s öldü" % d.nm)
	# yılda bir, bahar ya da yazda: iki erişkin köpek varsa bir ya da iki yavru
	if g.season() > 1 or int(g.stats.get("yav_y", -1)) == g.day / YAS or g.kopek_ac or g.struggling():
		return
	var er: Array = g.dogs.filter(func(d): return not kucuk(g, d) and yas(g, d) < OMUR)
	var yer: int = 1 + g.vil.size() / 40 - int(g.stats.get("yav", 0))
	if er.size() < 2 or yer <= 0 or randf() > 0.3:
		return
	if er.all(func(d): return int(d.ds) == int(er[0].ds)):
		er[0].ds = 1 - int(er[0].ds)
	g.stats.yav_y = g.day / YAS
	dogur(g, mini(yer, 1 + randi() % 2), er)

static func dogur(g, n: int, er: Array) -> void:
	var ana: Dictionary = er.filter(func(d): return int(d.ds) == 1)[0]
	var a := []
	for q in n:
		g.stats.yav = int(g.stats.get("yav", 0)) + 1
		var d: Dictionary = g.kopek_yap(ana.x, ana.y)
		kur(g, d, true)
		g.dogs.append(d)
		a.append(d.nm)
	g.toast.emit("%s yavruladı: %s." % [ana.nm, a[0]] if n == 1 else "%s yavruladı: %s ve %s." % [ana.nm, a[0], a[1]], false)
	g.Oyku.yaz(g, "kopek", "%s yavruladı: köyde yavru köpek sesi var." % ana.nm)
	for v in g.vil:
		if v.child:
			g.think(v, "kopek", 6, 4, "Köyde yavru köpek var")

## yavrunun peşinden koştuğu kişi: yakındaki çocuk, yoksa anası
static func pes(g, d: Dictionary) -> Variant:
	var iyi = null
	var u := 400.0
	for v in g.vil:
		if v.child and not v.hidden:
			var q: float = g.d2(v.x, v.y, d.x, d.y)
			if q < u:
				u = q
				iyi = v
	if iyi == null:
		for o in g.dogs:
			if not is_same(o, d) and not kucuk(g, o):
				return o
	return iyi

static func ad_ver(g, d: Dictionary, yeni: String) -> bool:
	if yeni == "" or g.dogs.any(func(o): return not is_same(o, d) and o.nm == yeni):
		return false
	d.nm = yeni
	return true

static func sahip(g, d: Dictionary) -> Variant:
	var h: Array = g.vil.filter(func(v): return v.role == "hunt")
	return h[g.dogs.find(d) % h.size()] if not h.is_empty() and g.dogs.has(d) else null

static func ozet(g, d: Dictionary) -> String:
	if kucuk(g, d):
		return "Yavru, büyümesine %d gün · çocukların peşinden koşar" % maxi(1, YAVRU - (g.day - int(d.dg)))
	var s = sahip(g, d)
	return "%d yaşında · %s" % [maxi(1, yas(g, d)), "köyü bekler" if s == null else "%s ile ava çıkar" % s.name]
