extends RefCounted
## Kulenin okları. Yalnız kulelerde ok sayılıdır (b.ok); avcıların ve bekçilerin kendi silahı bundan etkilenmez.
## Alet ustası atölyede demet yapar (st.ok, atölyede durur); bekçi, usta ya da boştaki biri oradan kuleye taşır.
## Oku biten kulenin üstünde "!" görünür. Bütün işlevler `g` (Game) üstünde çalışır.

const DEMET := 8     # 1 odun + 1 uç → 8 ok
const YER := 30      # kulenin aldığı ok
const ILK := 10      # yeni kuleyle gelen
const YUK := 15      # bir seferde taşınan
const YEDEK := 15    # kuleler doluyken atölyede duran

static func kuleler(g) -> Array:
	return g.bld.filter(func(b): return b.k == "tower" and b.done)

static func yolda(g, b) -> int:
	var n := 0
	for v in g.vil:
		if v.job != null and v.job.type == "okt" and is_same(v.job.b, b):
			n += YUK if v.job.ph == "go" or v.job.ph == "al" else int(v.job.n)
	return n

## usta ok yapsın mı: kulelerin eksiği ve biraz yedek
static func gerek(g) -> bool:
	var ks := kuleler(g)
	if ks.is_empty():
		return false
	var ek := YEDEK - int(g.st.ok)
	for b in ks:
		ek += YER - int(b.ok)
	return ek >= DEMET

static func uc(g) -> String:
	return "fl" if g.tech.has("okucu") and int(g.st.fl) >= 1 else "b"

static func yok(g) -> String:
	if int(g.st.w) < 1:
		return "odun"
	return "" if int(g.st[uc(g)]) >= 1 else "kemik"

## usta için öncelik: kulelerden biri yarının altında ve atölyede hazır ok az
static func acil(g) -> bool:
	return int(g.st.ok) < YUK and kuleler(g).any(func(b): return int(b.ok) < YER / 2)

static func bitir(g) -> bool:
	if yok(g) != "":
		return false
	g.st[uc(g)] -= 1
	g.st.w -= 1
	g.st.ok = int(g.st.ok) + DEMET
	g.stats.okn = int(g.stats.get("okn", 0)) + DEMET
	if not g.first.has("okdemet"):
		g.first.okdemet = 1
		g.toast.emit("Atölyede kule için ilk ok demeti bağlandı. Bekçi ya da boştaki bir köylü kuleye taşır.", false)
	return true

## atölyeden kuleye ok taşır; b: bekçinin kendi kulesi (yoksa oku en az olan)
static func dene(g, v: Dictionary, kendi = null) -> bool:
	if int(g.st.ok) <= 0:
		return false
	var best = kendi
	if best == null:
		var en := YER - DEMET + 1
		for b in kuleler(g):
			var n := int(b.ok) + yolda(g, b)
			if n < en:
				en = n
				best = b
	if best == null:
		return false
	var a = g.nearest_b(v, "workshop")
	if a == null or not g.go_to(v, a.i, a.j):
		return false
	v.job = {"type": "okt", "b": best, "a": a, "ph": "go", "n": 0}
	return true

static func isle(g, v: Dictionary, dt: float) -> void:
	var j: Dictionary = v.job
	if not g.bld.has(j.b):
		g.st.ok = int(g.st.ok) + int(j.n)
		v.job = null
		v.carry = null
		return
	match j.ph:
		"go":
			if g.move(v, dt):
				j.ph = "al"
				v.timer = 0.8
		"al":
			v.timer -= dt
			if v.timer > 0:
				return
			j.n = mini(mini(YUK, int(g.st.ok)), maxi(0, YER - int(j.b.ok)))
			if j.n <= 0 or not g.go_to(v, j.b.i, j.b.j):
				j.n = 0
				v.job = null
				return
			g.st.ok -= j.n
			v.carry = {"r": "okd", "n": j.n, "k": "ok"}   # okd stok değildir: iş yarıda kalırsa birak() geri koyar
			j.ph = "don"
		"don":
			if g.move(v, dt):
				j.b.ok = int(j.b.ok) + int(j.n)
				v.carry = null
				if g.fx.size() < 40:
					g.fx.append({"k": "pop", "x": v.x, "y": v.y, "r": "ok", "n": j.n, "t": -1.0})
				v.job = null

## işi yarıda kalan taşıyıcının okları atölyeye sayılır
static func birak(g, v: Dictionary) -> void:
	if v.carry != null and v.carry.r == "okd":
		g.st.ok = int(g.st.ok) + int(v.carry.n)
		v.carry = null

static func biten(g) -> int:
	return kuleler(g).filter(func(b): return int(b.ok) <= 0).size()

static func uyari(g) -> String:
	var n := biten(g)
	if n == 0:
		return ""
	var bas := "%d kulede ok bitti: " % n if n > 1 else "Kulenin oku bitti: "
	if g.count("workshop") == 0:
		return bas + "Alet atölyesi kur, oklar orada yapılır."
	if int(g.st.ok) > 0:
		return bas + "atölyede %d ok var, taşıyacak boş biri gerek." % int(g.st.ok)
	if g.want.get("tool", 0) == 0:
		return bas + "İşçiler'den alet ustası ver, ok yapsın."
	var y := yok(g)
	return bas + ("ok için %s gerekli." % y if y != "" else "alet ustası yeni ok yapacak.")

static func ozet(g, b: Dictionary) -> String:
	return "%d / %d ok%s" % [int(b.ok), YER, " · atölyede %d ok" % int(g.st.ok) if int(g.st.ok) > 0 else ""]
