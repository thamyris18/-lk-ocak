## Arı kovanı ve elma ağacı: yıl içinde yavaş yavaş veren, toplayıcı ile otçunun hasat ettiği yapılar.
## Kovan (b.bal): ilkbahar ve yazın bal biriktirir; çiçeklik, tarla ve elma ağacı yakınsa daha hızlı. Bal şifa olur (ot
## yoksa), her gün sofraya biraz konur (yiyecek çeşidi), şölende dağıtılır.
## Elma ağacı (b.dk: dikildiği gün, b.el: dalındaki elma): yarım yıl fidan, yarım yıl genç, sonra her sonbahar elma verir.
const BAL_YER := 8.0
const BAL_AL := 3.0       # bu kadar birikince alınır
const YAKIN := 36.0       # çiçek ve kovan etkisi (kare uzaklığın karesi)
const KOVAN := 3         # yakınında kovan olan ağacın fazlası (×GU)
const ELMA := 9          # ×GU (yıl uzadı)
const YUK := 4

static func evre(g, b: Dictionary) -> int:   # 0 fidan, 1 genç, 2 büyük
	var y: int = g.day - int(b.get("dk", g.day))
	return 0 if y < g.SDAYS * 2 else (1 if y < g.SDAYS * 4 else 2)

static func bal_hizi(g, b: Dictionary) -> float:
	if g.season() > 1:
		return 0.0
	var h := 0.55
	var c := 0
	for o in g.bld:
		if o.done and (o.k == "ciceklik" or o.k == "bahce" or (o.k == "field" and o.stage == "growing")) and g.d2(o.i, o.j, b.i, b.j) <= YAKIN:
			c += 1
	return (h + 0.15 * mini(c, 4)) * g.GU

static func gun(g) -> void:
	for b in g.bld:
		if not b.done:
			continue
		if b.k == "ari":
			b.bal = minf(BAL_YER, float(b.get("bal", 0.0)) + bal_hizi(g, b))
		elif b.k == "bahce":
			if not b.has("dk"):
				b.dk = g.day
			if g.season() == 2 and evre(g, b) == 2:
				if int(b.get("ey", -1)) != g.day / (g.SDAYS * 4):
					b.ey = g.day / (g.SDAYS * 4)
					b.el = verim(g, b)
					if not g.first.has("elma"):
						g.first.elma = 1
						g.toast.emit("Elma ağacı ilk meyvesini verdi: toplayıcılar toplar.", false)
			elif int(b.get("el", 0)) > 0:
				b.el = 0   # toplanmayan elma düştü
	# sofrada bal: 12 kişiye 1 (×GU)
	if g.day > 0 and g.vil.size() > 0:
		var n := ceili(g.vil.size() / 12.0 * g.GU)
		if int(g.st.bl) >= n + 2:
			g.st.bl = int(g.st.bl) - n
			g.food_today["bal"] = 1

static func hazir(g, b: Dictionary) -> bool:
	if not b.done or b.get("yk", false):
		return false
	return (b.k == "ari" and float(b.get("bal", 0.0)) >= BAL_AL and g.Yig.bos(g, "bl") > 0) or (b.k == "bahce" and int(b.get("el", 0)) > 0 and g.Yig.bos(g, "f") > 0)

static func dene(g, v: Dictionary) -> bool:
	var iyi = null
	var u := 1600.0
	for b in g.bld:
		if (b.k == "ari" or b.k == "bahce") and hazir(g, b):
			var d: float = g.d2(b.i, b.j, v.x, v.y)
			if d < u and not g.vil.any(func(o): return not is_same(o, v) and o.job != null and o.job.type == "devsir" and is_same(o.job.b, b)):
				u = d
				iyi = b
	if iyi == null or not g.go_to(v, iyi.i, iyi.j):
		return false
	v.job = {"type": "devsir", "b": iyi, "ph": "go"}
	return true

static func adim(g, v: Dictionary, j: Dictionary, dt: float) -> void:
	if not hazir(g, j.b):
		v.job = null
		return
	if j.ph == "go":
		if g.move(v, dt):
			j.ph = "work"
			v.x = j.b.i + (0.98 if j.b.k == "ari" else 0.62)   # önünde durur
			v.y = j.b.j + 0.98
			v.timer = 3.5 * (g.SF if j.b.k == "ari" else 1.0) / g.mult(v, "gather")
		return
	v.an += dt * g.an_k
	v.timer -= dt
	if v.timer > 0.0:
		return
	g.xp_sefer(v, "gather", g.SF if j.b.k == "ari" else 1.0)
	if j.b.k == "ari":
		var n := floori(float(j.b.bal))
		j.b.bal = float(j.b.bal) - n
		v.carry = {"r": "bl", "n": n, "k": "bal"}
		if not g.first.has("bal"):
			g.first.bal = 1
			g.toast.emit("%s ilk balı aldı. Bal hem sofraya hem şifaya gider." % v.name, false)
	else:
		var n := mini(g.yuk(YUK), int(j.b.el))
		j.b.el = int(j.b.el) - n
		v.carry = {"r": "f", "n": n, "k": "elma"}
	g.to_drop(v)

static func resim(g, b: Dictionary, s: int) -> String:
	var e := evre(g, b)
	if s == 3:
		return "bh_kis" if e == 2 else ("bh_genc" if e == 1 else "bh_fidan")
	return ["bh_fidan", "bh_genc", "bh_cicek" if s == 0 else ("bh_elma" if int(b.get("el", 0)) > 0 else "bh_yaz")][e]

static func kovanli(g, b: Dictionary) -> bool:
	return g.bld.any(func(o): return o.k == "ari" and o.done and g.d2(o.i, o.j, b.i, b.j) <= YAKIN)

## bir sonbaharda verdiği elma
static func verim(g, b: Dictionary) -> int:
	return roundi((ELMA + (KOVAN if kovanli(g, b) else 0)) * g.GU)

static func ozet(g, b: Dictionary) -> String:
	if b.k == "ari":
		var s: int = g.season()
		return "Kovanda %d bal · depoda %d%s" % [floori(float(b.get("bal", 0.0))), int(g.st.bl), " · günde %s" % str(snappedf(bal_hizi(g, b), 0.1)).trim_suffix(".0").replace(".", ",") if s < 2 else " · arılar ilkbahar ve yazın çalışır"]
	var e := evre(g, b)
	if e < 2:
		return "%s: %d gün sonra meyve verecek yaşa gelir." % [["Fidan", "Genç ağaç"][e], g.SDAYS * 4 - (g.day - int(b.get("dk", g.day)))]
	return "Dalında %d elma" % int(b.el) if int(b.get("el", 0)) > 0 else "Her sonbahar %d elma verir%s" % [verim(g, b), "" if kovanli(g, b) else "; yakınında kovan olursa %d fazla" % (KOVAN * g.GU)]
