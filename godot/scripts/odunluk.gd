extends RefCounted
## Odunluk: odunun yarılıp istiflendiği yer. Odun (Game.st.w) yapıda ve zanaatta, yakacak (st.yk) yalnız ocakta kullanılır.
## 1 odundan 2 yakacak çıkar. Odunluk yoksa ya da yakacak bittiyse ocak eskisi gibi düz odun yakar. Bütün işlevler `g` (Game) üstünde çalışır.

const KAT := 2      # 1 odun → 2 yakacak
const PARTI := 3    # bir seferde yarılan odun
const YER := 200    # odunluk başına istif
const KISI := 2     # odunluk başına aynı anda çalışan

static func yer(g) -> int:
	return YER * g.count("odunluk")

## ocağın kış sonuna kadar yakacağı (1 yakacak = 1 odunun ısısı)
static func gunluk(g, kis := true) -> int:
	return ceili(g.vil.size() * 0.5 * g.DK * (2.0 if kis and g.wk() == "harsh" else 1.0) * (1.25 if g.faith == "kartal" else 1.0) * (0.6 if kis and g.buffs.get("ocak", -1) >= g.day else 1.0) * (1.0 - 0.08 * g.trad_lv("ocak")))

static func ihtiyac(g) -> int:
	if g.season() < 3:
		return gunluk(g, false) * g.SDAYS
	return gunluk(g) * (g.SDAYS - g.day % g.SDAYS)

## istifte olması istenen: kışlık ve yarısı kadar pay (sert kış), en çok odunluğun aldığı
static func hedef(g) -> int:
	return mini(yer(g), ceili(ihtiyac(g) * 1.5))

## kış için depoda daha ne kadar odun olmalı (yarılacak kısım yarı yarıya az)
static func odun_gerek(g, isi: int) -> int:
	var d := maxi(0, isi - int(g.st.yk))
	var yar := mini(d, maxi(0, yer(g) - int(g.st.yk)))
	return ceili(yar / float(KAT)) + d - yar

## yapılara ayrılan odun: bahar ve yazda daha çok, kışın yakacak azsa hiç
static func ayrilan(g) -> int:
	if g.season() < 2:
		return 25
	return 0 if int(g.st.yk) < gunluk(g) * 2 else 8

static func gerek(g) -> bool:
	return int(g.st.yk) < hedef(g) and int(g.st.w) >= PARTI + ayrilan(g)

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
	if not g.bld.has(j.b):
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
	if int(g.st.w) < PARTI:
		v.job = null
		return
	g.st.w -= PARTI
	var n := mini(PARTI * KAT, maxi(0, yer(g) - int(g.st.yk)))
	g.st.yk = int(g.st.yk) + n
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

## kış günü: önce yakacak, yetmezse odun yanar. Yettiyse true
static func yak(g, n: int) -> bool:
	var a := mini(n, int(g.st.yk))
	g.st.yk = int(g.st.yk) - a
	n -= a
	if int(g.st.w) >= n:
		g.st.w -= n
		return true
	g.st.w = 0
	return false

## istifin görünüşü: 0 boş … 4 dolu
static func kat(g) -> int:
	var y := yer(g)
	return 0 if y == 0 or int(g.st.yk) <= 0 else clampi(ceili(int(g.st.yk) * 4.0 / y), 1, 4)
