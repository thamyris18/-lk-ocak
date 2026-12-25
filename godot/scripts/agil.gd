extends RefCounted
## Ağıl: çoban her gün hayvanlara bakar (keçiyi sağar, koyunu kırkar, fazlayı keser), kışın saman yedirir.
## Saman (st.sm) tahıl hasadından kalır, ağılda durur. Kurtlar açıkta kalan ağıla girer: çit, duvar ya da ocak korur.
## Öküz: Saban buluşundan sonra çoban bir bizonu öküz yapar; saban öküzle daha derin sürer (hasat artar). Bütün işlevler `g` (Game) üstünde çalışır.

const YER := 60        # ağıl başına saman (×GU: kış uzadı)
const TARLA := 6.0     # bir öküzün sürdüğü tarla (4 karelik birim)
const DOLU := 4        # öküz dışında; beşinci hayvan kesilir

## ağılın içindeki dört yer (kare köşesine göre): sol, sağ, arka, ön. Hepsi çitin arka yarısında durur ki ön çitin
## üstünden sırtları değil gövdeleri ve başları görünsün; baktıkları yön YUZ (başları çite karşı, birbirini örtmez)
const KOSE := [Vector2(-0.375, 0.1125), Vector2(0.003, -0.291), Vector2(-0.377, -0.255), Vector2(-0.0125, 0.075)]
const YUZ := [-1, 1, 1, -1]
const BOY := 0.8       # ağıldaki keçi ve koyunun çizim boyu: dördü birden sığsın
static func yer(g, a: Dictionary) -> Vector2:
	var k := 0
	for o in g.wild:
		if is_same(o, a):
			break
		if o.pen != null and o.t != "ox" and is_same(o.pen, a.pen):
			k += 1
	a.ky = k % 4
	return Vector2(a.pen.i, a.pen.j) + KOSE[k % 4] + Vector2(randf() - 0.5, randf() - 0.5) * 0.08

static func hayvan(g, b) -> Array:
	return g.wild.filter(func(a): return a.pen != null and is_same(a.pen, b))

static func say(an: Array, t: String) -> int:
	return an.filter(func(a): return a.t == t).size()

## saman yeri
static func saman_yer(g) -> int:
	return roundi(YER * g.GU) * g.count("pen")

static func okuz(g) -> int:
	return g.wild.filter(func(a): return a.t == "ox" and a.pen != null).size()

static func okuz_gerek(g) -> bool:
	return g.tech.has("saban") and okuz(g) < mini(g.count("pen"), ceili(g.count("field") / TARLA))

## sabanın kazancı: el sabanı +3, öküzün yettiği tarlada +4 daha
static func saban(g) -> float:
	return 3.0 + 4.0 * minf(1.0, okuz(g) * TARLA / maxf(1.0, g.count("field")))

## çobanın bugünkü bakımı bekleyen ağıl
static func dene(g, v: Dictionary) -> bool:
	for b in g.bld:
		if b.k != "pen" or not b.done or int(b.get("bak", -1)) == g.day or hayvan(g, b).is_empty():
			continue
		if g.vil.any(func(o): return o.job != null and o.job.type == "bakim" and is_same(o.job.b, b)):
			continue
		if g.go_to(v, b.i, b.j):
			v.job = {"type": "bakim", "b": b, "ph": "go"}
			return true
	return false

static func isle(g, v: Dictionary, dt: float) -> void:
	var j: Dictionary = v.job
	if not g.bld.has(j.b):
		v.job = null
		return
	if j.ph == "go":
		if g.move(v, dt):
			j.ph = "work"
			v.timer = g.emek(v, 4.0 / g.mult(v, "herd"))
		return
	v.an += dt * g.an_k
	v.timer -= dt
	if v.timer > 0:
		return
	v.job = null
	var b: Dictionary = j.b
	b.bak = g.day
	g.xp_add(v, "herd")
	var an := hayvan(g, b)
	var ac := int(b.get("ac", 0)) > 0   # aç hayvan süt vermez
	var sut := 0 if ac else roundi(say(an, "goat") * 3 * g.GU)
	var yun := 0 if ac or g.day % g.gs(2) != 0 else say(an, "sheep")
	var kes = null
	if say(an, "goat") + say(an, "sheep") > DOLU:
		kes = "goat" if say(an, "goat") >= say(an, "sheep") else "sheep"
	if kes != null:
		for a in an:
			if a.t == kes:
				g.wild.erase(a)
				break
		g.stats.kes = int(g.stats.get("kes", 0)) + 1
		v.carry = {"r": "et", "n": 10, "k": "meat", "ek": {"hd": 1, "b": 1}}
		if sut > 0:
			v.carry.ek["f"] = sut
		if not g.first.has("kes"):
			g.first.kes = 1
			g.toast.emit("Ağıl doldu: çoban fazla %s kesti. Et ve deri depoya gidiyor." % g.WILDP[kes].name, false)
	elif sut > 0:
		v.carry = {"r": "f", "n": sut, "k": "milk"}
	if yun > 0:
		if v.carry == null:
			v.carry = {"r": "yu", "n": yun, "k": "lif"}
		else:
			if not v.carry.has("ek"):
				v.carry.ek = {}
			v.carry.ek["yu"] = yun
	if v.carry != null:
		g.to_drop(v)

## her gün: yem ve doğum
static func gun(g) -> void:
	for b in g.bld:
		if b.k != "pen" or not b.done:
			continue
		var an := hayvan(g, b)
		if an.is_empty():
			b.ac = 0
			continue
		if g.season() == 3:
			var n := roundi(an.size() * g.GU)
			var s := mini(n, int(g.st.sm))
			g.st.sm -= s
			n -= s
			if n > 0 and int(g.st.ta) >= g.vil.size() + n:   # saman yoksa tahıl; köyün lokmasına dokunmadan
				g.st.ta -= n
				n = 0
			if n > 0:
				b.ac = int(b.get("ac", 0)) + 1
				if g.warned.get("yem", -1) <= g.day:
					g.warned["yem"] = g.day + g.gs(3)
					g.say("Ağılda yem bitti: hayvanlar aç, süt yok. Saman tahıl hasadından kalır.", true, b.i + 0.5, b.j + 0.5)
				if b.ac >= g.gs(3):
					b.ac = 1
					olsun(g, b, an[0], "%s açlıktan öldü." )
				continue
		b.ac = 0
		var kk := say(an, "goat") + say(an, "sheep")
		if g.season() != 3 and kk <= DOLU and randf() < g.gp(0.25):   # kışın yavru olmaz
			for tp in ["goat", "sheep"]:
				if say(an, tp) >= 2:
					g.wild.append(g._wild(tp, b.i + 0.5, b.j + 0.5, b))
					g.toast.emit("Ağılda yeni bir %s doğdu." % ("oğlak" if tp == "goat" else "kuzu"), false)
					break

static func olsun(g, b: Dictionary, a: Dictionary, yazi: String) -> void:
	g.wild.erase(a)
	g.Yig.birak(g, b.i + 0.5, b.j + 0.5, {"et": 6, "hd": 1})
	g.say(yazi % ("Ağıldaki bir " + g.WILDP[a.t].name), true, b.i + 0.5, b.j + 0.5)

## kurdun hedefi: çevresi açık, ocaktan uzak, hayvanlı en yakın ağılın yanındaki kare (yoksa null). Bir gecede tek hayvan gider.
static func kurt_hedef(g, w: Dictionary) -> Variant:
	if g.agil_gun == g.day:
		return null
	for b in g.bld:
		if b.k != "pen" or not b.done or g.d2(b.i + 0.5, b.j + 0.5, w.x, w.y) > 400.0 or g.fire_safe(b.i + 0.5, b.j + 0.5) or hayvan(g, b).is_empty():
			continue
		for y in g.Odun.YON:
			if g.inb(b.i + y.x, b.j + y.y) and g.walk_w(b.i + y.x, b.j + y.y):
				return {"b": b, "i": b.i + y.x, "j": b.j + y.y}
	return null

static func kurt_kap(g, b: Dictionary) -> bool:
	var an := hayvan(g, b).filter(func(a): return a.t != "ox")   # öküze diş geçiremez
	if an.is_empty() or g.agil_gun == g.day:
		return false
	g.agil_gun = g.day
	g.wild.erase(an[0])
	g.stats.agil_kurt = int(g.stats.get("agil_kurt", 0)) + 1
	g.say("Kurt ağıla girdi, bir %s kaptı! Ağılın çevresini çitle çevir ya da kule kur." % g.WILDP[an[0].t].name, true, b.i + 0.5, b.j + 0.5)
	return true

static func ozet(g, b: Dictionary) -> String:
	var an := hayvan(g, b)
	var t := "%d keçi, %d koyun%s" % [say(an, "goat"), say(an, "sheep"), ", öküz" if say(an, "ox") > 0 else ""]
	return "%s · %d saman · %s" % [t, int(g.st.sm), "hayvanlar aç!" if int(b.get("ac", 0)) > 0 else ("bugünkü bakım bitti" if int(b.get("bak", -1)) == g.day else "çobanı bekliyor")]

## Saban bilinen eski kayıt: tarlaları sürecek öküz ağıllarda sayılır
static func eski_kayit(g) -> void:
	if not g.tech.has("saban"):
		return
	for b in g.bld:
		if b.k == "pen" and b.done and okuz_gerek(g):
			g.wild.append(g._wild("ox", b.i + 0.5, b.j + 0.5, b))
