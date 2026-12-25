extends RefCounted
## Odunluk: odunun yarılıp istiflendiği yer. Odun (Game.st.w) yapıda ve zanaatta, yakacak (st.yk) yalnız ocakta kullanılır.
## 1 odundan 2 yakacak çıkar. Düz odun YANMAZ (kullanıcı kararı): ocak, çömlek fırını ve ölü ateşi yakacak ister, bu yüzden ilk kıştan önce Odunluk gerekir. Bütün işlevler `g` (Game) üstünde çalışır.

const KAT := 2      # 1 odun → 2 yakacak
const PARTI := 3    # bir seferde yarılan odun
const YER := 200    # odunluk başına istif (×GU: kış uzadı)
const KISI := 3     # odunluk başına aynı anda çalışan (2 baltacı, sıkışınca 1 yardımcı)

static func yer(g) -> int:
	return roundi(YER * g.GU) * g.count("odunluk")

## ocağın kış sonuna kadar yakacağı (1 yakacak = 1 odunun ısısı)
static func gunluk(g, kis := true) -> int:
	return ceili(g.vil.size() * 0.5 * g.DK * (2.0 if kis and g.wk() == "harsh" else 1.0) * (1.25 if g.faith == "kartal" else 1.0) * (0.6 if kis and g.buffs.get("ocak", -1) >= g.day else 1.0) * (1.0 - 0.08 * g.trad_lv("ocak")) * g.Ara.eksi(g, "kul") * g.Zor.yakacak(g))

## yemek pişirmek: ocak her mevsim biraz yakacak ister (kışın ısınma ateşinde pişer)
static func pisir(g) -> int:
	return ceili(g.vil.size() * 0.08 * g.DK)

static func bugun(g) -> int:
	return gunluk(g) if g.season() == 3 else pisir(g)

static func ihtiyac(g) -> int:
	if g.season() < 3:
		return gunluk(g, false) * g.SDAYS + pisir(g) * mini(g.gs(10), (3 - g.season()) * g.SDAYS - g.day % g.SDAYS)
	return gunluk(g) * (g.SDAYS - g.day % g.SDAYS)

## istifte olması istenen: kışlık ve yarısı kadar pay (sert kış), en çok odunluğun aldığı
static func hedef(g) -> int:
	return mini(yer(g), ceili(ihtiyac(g) * 1.5) + 15 * g.count("firin"))

## eksik yakacak için daha ne kadar odun yarılmalı
static func odun_gerek(g, isi: int) -> int:
	return ceili(maxi(0, isi - int(g.st.yk)) / float(KAT))

## kış sonuna kadar yetecek mi: istif yeterli ya da odunluk var ve depoda yarılacak odun yeter
static func yeter(g, isi: int) -> bool:
	return int(g.st.yk) >= isi or (g.count("odunluk") > 0 and int(g.st.w) >= odun_gerek(g, isi))

## gs(2) günlük yakacak kalmadı (soğuk mevsimde ısınmaya, ötekilerde yemeğe göre): oduncu ve boştakiler de yarmaya koşar
static func acil(g) -> bool:
	return int(g.st.yk) < (gunluk(g) if g.season() >= 2 else pisir(g)) * g.gs(2)

## yapılara ayrılan odun: bahar ve yazda daha çok, kışın yakacak azsa hiç
static func ayrilan(g) -> int:
	if acil(g):
		return 0
	return 25 if g.season() < 2 else 8

static func gerek(g) -> bool:
	return int(g.st.yk) < hedef(g) and yer(g) - int(g.st.yk) >= KAT and int(g.st.w) - ayrilan(g) >= (1 if acil(g) else PARTI)

static func calisan(g, b) -> int:
	var n := 0
	for o in g.vil:
		if o.job != null and o.job.type == "yar" and is_same(o.job.b, b):
			n += 1
	return n

const YON := [Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(0, -1)]

## köylü odunluğun yanındaki boş bir karede yarar (önce öndeki kareler)
static func dene(g, v: Dictionary) -> bool:
	if not gerek(g):
		return false
	var best = null
	var bd := 1e9
	for b in g.bld:
		if b.k == "odunluk" and b.done and calisan(g, b) < KISI:
			var d: float = g.d2(b.i + 0.5, b.j + 0.5, v.x, v.y)
			if d < bd:
				bd = d
				best = b
	if best == null:
		return false
	for y in YON:
		var i: int = best.i + y.x
		var j: int = best.j + y.y
		if not g.inb(i, j) or not g.walk(i, j) or g.bld_at[j * g.N + i] != null:
			continue
		if g.vil.any(func(o): return o.job != null and o.job.type == "yar" and o.job.i == i and o.job.j == j):
			continue
		if g.go_to(v, i, j):
			v.job = {"type": "yar", "b": best, "i": i, "j": j, "ph": "go"}
			return true
	if g.go_to(v, best.i, best.j):   # çevresi kapalı: içeride
		v.job = {"type": "yar", "b": best, "i": best.i, "j": best.j, "ph": "go"}
		return true
	return false

static func isle(g, v: Dictionary, dt: float) -> void:
	var j: Dictionary = v.job
	if not g.bld.has(j.b) or not j.b.done:   # yıkıldı ya da depremde çöktü
		v.job = null
		return
	if j.ph == "go":
		if g.move(v, dt):
			j.ph = "work"
			v.timer = 5.0 / g.mult(v, "wood")
			var dx: float = (j.b.i - j.b.j) - (j.i - j.j)
			v.face = 1 if dx >= 0 else -1
		return
	v.an += dt
	v.timer -= dt
	if v.timer > 0:
		return
	var od := mini(mini(PARTI, int(g.st.w)), (yer(g) - int(g.st.yk)) / KAT)   # yalnız sığacak kadar: fazlası kayboluyordu
	if od <= 0:
		v.job = null
		return
	g.st.w -= od
	var n := od * KAT
	g.st.yk = int(g.st.yk) + n
	g.Ilk.say(g, v, "yk", n)
	if g.fx.size() < 40:
		g.fx.append({"k": "pop", "x": v.x, "y": v.y, "r": "yk", "n": n, "t": -1.0})
	g.xp_add(v, "wood")
	if not g.first.has("yak"):
		g.first.yak = 1
		g.gain_kp(1, "ilk yakacak yarıldı")
	if gerek(g) and not g.hearth_time() and not g.is_night():
		v.timer = 5.0 / g.mult(v, "wood")
	else:
		v.job = null

## kış günü ocak yalnız yakacak yakar; yettiyse true
static func yak(g, n: int) -> bool:
	var a := mini(n, int(g.st.yk))
	g.st.yk = int(g.st.yk) - a
	return a == n

## tek odunluk henüz kuruluyor ya da depremde yıkıldı, onarılıyor: "yok, kur" denmesin
static func bekliyor(g) -> bool:
	return g.count("odunluk") == 0 and g.bld.any(func(b): return b.k == "odunluk")

## yakacak bitince uyarının sonuna eklenen öğüt
static func ogut(g) -> String:
	if g.count("odunluk") > 0:
		return "Baltacı ata, odun yarsın."
	return "Odunluğun yapımı bitince odun yarılır: inşaatçı bırak." if bekliyor(g) else "Düz odun yanmaz: hemen Odunluk kur."

## kıştan önce söylenecek eksik ("" = sorun yok)
static func uyari(g) -> String:
	var isi := ihtiyac(g)
	if yeter(g, isi):
		return ""
	if bekliyor(g):
		return "Odunluk hazır değil: yapımı bitince odun yarılır. Boşta inşaatçı bırak."
	if g.count("odunluk") == 0:
		return "Odunluk yok: düz odun yanmaz. İnşa › Köy'den Odunluk kur, baltacı odunu yakacağa çevirsin."
	return "Yakacak az: %d gerek, %d var. %d odun daha topla." % [isi, int(g.st.yk), maxi(1, odun_gerek(g, isi) - int(g.st.w))]

## odunluğu olmayan eski kayıt: depodaki odunun bir kışlığı yarılmış sayılır
static func eski_kayit(g) -> void:
	var od := mini(int(g.st.w), odun_gerek(g, ihtiyac(g)))
	g.st.w -= od
	g.st.yk = int(g.st.yk) + od * KAT

## istifin görünüşü: 0 boş … 4 dolu
static func kat(g) -> int:
	var y := yer(g)
	return 0 if y == 0 or int(g.st.yk) <= 0 else clampi(ceili(int(g.st.yk) * 4.0 / y), 1, 4)
