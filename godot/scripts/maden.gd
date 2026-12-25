extends RefCounted
## Maden yatakları: bulunan bakır damarı, obsidyen yatağı ve tuz kaynağından taşçı gidip kazar, sırtında getirir.
## Yataklar tükenmez; her yatak günde bir sefer verir; az taşçılı köyde bütün yataklara günde iki sefer yapılır. Çakmaktaşı ayrıca kaya kırarken de çıkar (CAKMAK).
## Cevherin külçeye dökülmesi zincir.gd'de ("dokum"). Bütün işlevler `g` (Game) üstünde çalışır.

const Y := {
	"copper": {"r": "cu", "n": 2, "ist": 14, "age": 2, "is": "Bakır cevheri kazıyor"},
	"obsidian": {"r": "fl", "n": 5, "ist": 25, "age": 1, "is": "Obsidyen koparıyor"},
	"salt": {"r": "tz", "n": 6, "ist": 18, "age": 0, "is": "Tuz topluyor"},
}
const ARA := 2         # aynı yatağa gs(bu) günde bir gidilir
const CAKMAK := 0.25   # kırılan her kayadan çakmaktaşı çıkma olasılığı (Orta Taş'tan sonra)

static func gerek(g, sp: Dictionary) -> bool:
	if not sp.found or not Y.has(sp.spk):
		return false
	var y: Dictionary = Y[sp.spk]
	return g.age >= y.age and int(g.st[y.r]) < y.ist and g.Yig.bos(g, y.r) > 0 and int(sp.get("kd", -9)) + g.gs(ARA) <= g.day

static func dene(g, v: Dictionary) -> bool:
	if g.day_frac() > 0.6 or g.hostile_active():
		return false   # yol uzun: akşama kalmasın
	var ts: int = g.vil.filter(func(o): return o.role == "stone").size()
	if int(g.st.s) < (20 if ts < 3 else 8) or (ts < 3 and g.specs.filter(func(q): return int(q.get("kd", -9)) == g.day).size() >= roundi(g.GU)):
		return false   # tek taşçı bütün gününü yolda geçirmesin: önce taş, günde GU sefer
	for sp in g.specs:
		if not gerek(g, sp) or g.vil.any(func(o): return o.job != null and o.job.type == "kaz" and is_same(o.job.sp, sp)):
			continue
		if g.go_to(v, sp.i, sp.j):
			v.job = {"type": "kaz", "sp": sp, "ph": "go"}
			return true
		sp.kd = g.day
	return false

## bugün gidilecek yatak var mı (yönetici bir taşçı fazla verir)
static func var_mi(g) -> bool:
	return g.specs.any(func(q): return gerek(g, q))

static func isle(g, v: Dictionary, dt: float) -> void:
	var j: Dictionary = v.job
	if j.ph == "go":
		if g.move(v, dt):
			j.ph = "work"
			v.timer = g.emek(v, 7.0 / g.mult(v, "stone"), g.SF, 2.0)
		return
	v.an += dt * g.an_k
	v.timer -= dt
	if v.timer > 0:
		return
	var y: Dictionary = Y[j.sp.spk]
	j.sp.kd = g.day
	g.xp_add(v, "stone")
	v.carry = {"r": y.r, "n": y.n + (y.n / 2 if g.pack else 0), "k": "cevher"}
	if not g.first.has("kaz_" + y.r):
		g.first["kaz_" + y.r] = 1
		g.say("%s yataktan ilk yükü getiriyor: %s." % [v.name, g.RESN[y.r]], false, v.x, v.y)
		if y.r == "cu":
			g.first.cu_mine = 1
	g.to_drop(v)

## bozulmayı azaltan günlük tuz: her 15 kişiye 1 (×GU); varsa true
static func tuzla(g) -> bool:
	var n := ceili(g.vil.size() * g.GU / 15.0)
	if int(g.st.tz) < n:
		return false
	if g.season() != 3:
		g.st.tz -= n
	return true
