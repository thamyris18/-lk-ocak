extends RefCounted
## Giyecekler: giysi (Game.st.c) ve soğuğa dayanıklı kışlık (st.kc). Bütün işlevler `g` (Game) üstünde çalışır.
## Malzeme: deri (st.h), lif (st.li: keten ve pamuk tarlası), yün (st.yu: ağıldaki koyun).
## Giysi: 1 kumaş (tezgâhta 2 lif, zincir.gd "doku"), yoksa deri (2, Dokuma ile 1). Zırh: 2 deri, bakır külçe varsa +1 ile bakır pullu. Kışlık (buluş `kislik`): 2 yün, yoksa 3 deri.
## Kışın giysisiz üşür. Kışlıklı (v.kg) sert kışta da üşümez ve karda yavaşlamaz; önce dışarıda çalışanlara verilir.
const DIS := {"hunt": 1, "guard": 1, "wood": 1, "stone": 1, "water": 1, "gather": 1, "fish": 1, "herd": 1}   # dışarıda çalışanlar
const YIP := 0.05      # kışın günde eskiyen giysi payı (gp ile)
const YIP_K := 0.03    # kışlık daha dayanıklı

static func bedel(g, k: String) -> Dictionary:
	if k == "kc":
		return {"yu": 2} if g.st.get("yu", 0) >= 2 else {"h": 3}
	if k == "ar":
		return {"h": 2, "bk": 1} if g.Don.bakir_zirh(g) else {"h": 2}
	if k == "tamir":
		return {"h": 1}
	if g.st.get("km", 0) >= 1:
		return {"km": 1}
	return {"h": 1 if g.tech.has("dokuma") else 2}

static func yeter(g, k: String) -> bool:
	var c := bedel(g, k)
	for r in c:
		if g.st.get(r, 0) < c[r]:
			return false
	return true

static func eksik_giysi(g) -> bool:
	return g.st.c + g.st.get("kc", 0) < g.vil.size() + 2

static func eksik_kislik(g) -> bool:
	return g.tech.has("kislik") and g.st.get("kc", 0) < g.vil.size()

## dikişçinin sıradaki işi: "tamir" (zırh), "ar" (zırh), "c" (giysi), "kc" (kışlık); malzeme yoksa "?", iş yoksa ""
static func sirada(g, zar := true) -> String:
	if g.Don.zirh_tamir(g) != null and g.st.h >= 1:
		return "tamir"
	if zar and g.Don.zirh_sirasi(g):
		return "ar"
	var is_var := false
	if eksik_giysi(g):
		is_var = true
		# yün varsa giysi yerine doğrudan kışlık: ikisinin de işini görür
		if eksik_kislik(g) and g.st.get("yu", 0) >= 2:
			return "kc"
		if yeter(g, "c"):
			return "c"
	if eksik_kislik(g):
		is_var = true
		if g.st.get("yu", 0) >= 2 or g.st.h >= 5:   # deriden kışlık silaha da pay bırakır
			return "kc"
	if g.tech.has("deri_zirh") and g.Don.zirh_n(g) < g.fighters() + 2:
		is_var = true
		if g.st.h >= 2:
			return "ar"
	return "?" if is_var else ""

## dikilen parçanın malzemesini harcar; bu arada tükenmişse false
static func harca(g, k: String) -> bool:
	if not yeter(g, k):
		return false
	var c := bedel(g, k)
	for r in c:
		g.st[r] -= c[r]
	return true

static func eskit(g) -> void:
	for e in [["c", YIP], ["kc", YIP_K]]:
		var br := 0
		for k in int(g.st.get(e[0], 0)):
			if randf() < g.gp(e[1]):
				br += 1
		g.st[e[0]] = int(g.st.get(e[0], 0)) - br

## kışın kimin üstünde ne var: v.kg kışlık, v.cold giysisiz. Üşüyen sayısını döner.
static func dagit(g) -> int:
	var kis: bool = g.season() == 3
	var kc: int = g.st.get("kc", 0) if kis else 0
	for v in g.vil:
		v.cold = false
		v.kg = false
	if not kis:
		return 0
	for tur in 3:   # önce dışarıda çalışan, sonra öbür yetişkinler, en son çocuklar
		for v in g.vil:
			if kc > 0 and not v.kg and (tur == 2 or (not v.child and (tur == 1 or DIS.has(v.role)))):
				v.kg = true
				kc -= 1
	var c: int = g.st.c
	var n := 0
	for tur in 2:   # giysi önce çocuklara
		for v in g.vil:
			if v.kg or v.child != (tur == 0):
				continue
			if c > 0:
				c -= 1
			else:
				v.cold = true
				n += 1
	return n

static func ozet(g) -> String:
	return "%d giysi, %d kışlık · %d köylü" % [g.st.c, g.st.get("kc", 0), g.vil.size()]
