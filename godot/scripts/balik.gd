extends RefCounted
## Sudaki balık ve balık sepeti.
## Balık: harita 8×8 karelik sulara bölünür; Game.balik[su] = eksilen pay (0 bol … 1 tükenmek üzere; kayda girer). Tutulan her balık
## payı büyütür, her gün bir kısmı geri gelir. Azalan suda balık daha geç gelir; balıkçılar dolu kıyıyı yeğler. Balık hiç bitmez.
## Sepet (yapı "sepet"): kıyıya bitişik tek su karesi; kendi kendine dolar (b.bk), balıkçı ya da boştaki biri boşaltır. Buzda çalışmaz.
## b.wa/b.wb: kıyıdan suya yön. Bütün işlevler `g` (Game) üstünde çalışır.

const KOV := 8
const KARE := 3.4        # bir su karesinin beslediği balık: suyun büyüklüğü = kare sayısı × bu
const SU := [75.0, 150.0]    # en küçük ve en büyük su
const DOLUS := [0.30, 0.22, 0.20, 0.12]   # günde geri gelen pay (bahar, yaz, güz, kış)
const RAHAT := 0.35      # bu kadar eksilene dek fark edilmez
const AZ := 0.7          # bundan çoğu "azaldı"
const YER := 8.0         # sepetin aldığı
const GUNLUK := 3.0      # sepetin günlük balığı (bol suda)
const AL := 3.0          # bu kadar olunca boşaltılır

static func su(i: int, j: int) -> int:
	return (j / KOV) * 1000 + i / KOV

static func pay(g, i: int, j: int) -> float:
	return float(g.balik.get(su(i, j), 0.0))

static func _buyuk(g, k: int) -> float:
	if not g.balik_su.has(k):
		var n := 0
		for dj in KOV:
			for di in KOV:
				var i: int = (k % 1000) * KOV + di
				var j: int = (k / 1000) * KOV + dj
				if g.inb(i, j) and g.T(i, j).t == "w":
					n += 1
		g.balik_su[k] = clampf(n * KARE, SU[0], SU[1])
	return g.balik_su[k]

static func tut(g, i: int, j: int, n: float) -> void:
	var k := su(i, j)
	g.balik[k] = minf(1.0, float(g.balik.get(k, 0.0)) + n / _buyuk(g, k))

## balığın gelme hızı: bol suda 1, tükenmek üzereyken 0,4
static func hiz(g, i: int, j: int) -> float:
	return 1.0 - 0.6 * clampf((pay(g, i, j) - RAHAT) / (1.0 - RAHAT), 0.0, 1.0)

static func gun(g) -> void:
	for k in g.balik.keys():
		g.balik[k] = float(g.balik[k]) - DOLUS[g.season()]
		if g.balik[k] <= 0.01:
			g.balik.erase(k)
	var don: bool = g.Buz.dondu(g)
	for b in g.bld:
		if b.k == "sepet" and b.done and not don:
			var a := minf(YER - float(b.get("bk", 0.0)), GUNLUK * hiz(g, b.i, b.j) * (1.3 if g.season() == 0 else 1.0))
			if a > 0.0:
				b.bk = float(b.get("bk", 0.0)) + a
				tut(g, b.i, b.j, a * 0.5)   # sepete giren çoğu küçük balık
	var d := ortalama(g)
	if d >= AZ and g.warned.get("balik", -1) <= g.day:
		g.warned["balik"] = g.day + 12
		g.toast.emit("Kulübenin suyunda balık azaldı, tutmak uzun sürüyor. Birkaç gün az avlanırsa çoğalır.", false)

## kulübelerin önündeki suların ortalama eksilmesi (kulübe ya da kıyı yoksa -1)
static func ortalama(g) -> float:
	var s := {}
	for b in g.bld:
		if b.k == "fish" and b.done:
			for dj in range(-7, 8):
				for di in range(-7, 8):
					var i: int = b.i + di
					var j: int = b.j + dj
					if di * di + dj * dj <= 49 and g.inb(i, j) and g.T(i, j).t == "w":
						s[su(i, j)] = int(s.get(su(i, j), 0)) + 1
	var t := 0.0
	var n := 0
	for k in s:
		if s[k] >= 3:
			t += float(g.balik.get(k, 0.0)) * s[k]
			n += s[k]
	return t / n if n > 0 else -1.0

static func soz(p: float) -> String:
	return "balık çok azaldı, dinlenmeli" if p >= 0.9 else ("balık azaldı" if p >= AZ else ("balık biraz azaldı" if p > RAHAT else "balık bol"))

# ---------------- sepet ----------------
static func _olur(g, i: int, j: int) -> bool:
	if not g.inb(i, j) or g.T(i, j).t != "w" or g.bld_at[j * g.N + i] != null or g.spec_at.has(j * g.N + i) or not g.is_seen(i, j):
		return false
	if g.Saga.iz_yakin(g, i, j) or (not g.tribes.is_empty() and g.tribe_near(i, j)):
		return false
	for dj in range(-1, 2):
		for di in range(-1, 2):
			var b = g.bld_at[(j + dj) * g.N + i + di] if g.inb(i + di, j + dj) else null
			if b != null and b.k == "sepet":
				return false
	return true

## dokunulan yere en yakın uygun su karesi: {i, j, wa, wb} ya da {}
static func bul(g, i: int, j: int) -> Dictionary:
	var iyi := {}
	var u := 1e9
	for dj in range(-2, 3):
		for di in range(-2, 3):
			var a := i + di
			var b := j + dj
			var d := float(di * di + dj * dj)
			if d >= u or not _olur(g, a, b):
				continue
			for q: Vector2i in g.DIRS4:
				if g.Kop._kiyi(g, a - q.x, b - q.y) and g.bld_at[(b - q.y) * g.N + a - q.x] == null:
					u = d
					iyi = {"i": a, "j": b, "wa": q.x, "wb": q.y}
					break
	return iyi

static func neden(g, i: int, j: int) -> String:
	if g.inb(i, j) and not g.is_seen(i, j):
		return "Burası henüz keşfedilmedi."
	return "Sepet kıyının dibindeki suya konur, iki sepet yan yana olmaz."

static func ekle(g, e: Dictionary, done: bool) -> Dictionary:
	var b: Dictionary = g.add_bld("sepet", int(e.i), int(e.j), done)
	b.wa = int(e.wa)
	b.wb = int(e.wb)
	b.bk = float(e.get("bk", 0.0))
	return b

static func kiyi(b: Dictionary) -> Vector2i:
	return Vector2i(b.i - int(b.wa), b.j - int(b.wb))

static func git(g, v: Dictionary, b: Dictionary) -> bool:
	var k := kiyi(b)
	return g.go_to(v, k.x, k.y)

static func dene(g, v: Dictionary) -> bool:
	if g.Yig.bos(g, "et") <= 0:
		return false
	var iyi = null
	var u := 1600.0
	for b in g.bld:
		if b.k == "sepet" and b.done and not b.get("yk", false) and float(b.get("bk", 0.0)) >= AL:
			var d: float = g.d2(b.i, b.j, v.x, v.y)
			if d < u and not g.vil.any(func(o): return not is_same(o, v) and o.job != null and o.job.type == "sepet" and is_same(o.job.b, b)):
				u = d
				iyi = b
	if iyi == null or not git(g, v, iyi):
		return false
	v.job = {"type": "sepet", "b": iyi, "ph": "go"}
	return true

static func adim(g, v: Dictionary, j: Dictionary, dt: float) -> void:
	var b: Dictionary = j.b
	if not g.bld.has(b) or float(b.get("bk", 0.0)) < 1.0:
		v.job = null
		return
	if j.ph == "go":
		if g.move(v, dt):
			j.ph = "work"
			v.face = 1 if int(b.wa) - int(b.wb) >= 0 else -1
			v.timer = 3.0 * g.SF / g.mult(v, "fish")
		return
	v.x = move_toward(v.x, b.i - b.wa + 0.5 + b.wa * 0.4, dt * 0.9)   # suyun dibine yanaşır
	v.y = move_toward(v.y, b.j - b.wb + 0.5 + b.wb * 0.4, dt * 0.9)
	v.an += dt * g.an_k
	v.timer -= dt
	if v.timer > 0.0:
		return
	var n := floori(float(b.bk))
	b.bk = float(b.bk) - n
	g.xp_sefer(v, "fish", g.SF)
	v.carry = {"r": "et", "n": n, "k": "fish"}
	g.qc_add("fish")
	if not g.first.has("sepet"):
		g.first.sepet = 1
		g.toast.emit("%s balık sepetini boşalttı: içinden %d balık çıktı." % [v.name, n], false)
	g.to_drop(v)

static func ozet(g, b: Dictionary) -> String:
	if g.Buz.dondu(g):
		return "Su buz tuttu: sepet baharı bekliyor."
	return "Sepette %d balık · günde %s · %s" % [floori(float(b.get("bk", 0.0))), str(snappedf(GUNLUK * hiz(g, b.i, b.j), 0.1)).trim_suffix(".0").replace(".", ","), soz(pay(g, b.i, b.j))]
