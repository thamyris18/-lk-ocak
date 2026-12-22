extends RefCounted
## Savaşçı donanımı: her avcı ve bekçi kendi silahını, kalkanını ve zırhını taşır. Bütün işlevler `g` (Game) üstünde çalışır.
## Köylüde: wp silah ("" = ucu yakılmış sopa), wl uç kademesi (0 kemik, 1 çakmaktaşı, 2 bakır, 3 tunç), sh kalkan, ar zırh, wc oyuncunun seçtiği silah ("" = kendisi seçsin).
## Game.gear: ocaktaki yedekler [[ad, kademe], …] ("kalkan" da buraya konur); yedek zırhlar Game.st.ar. Kılıç bilerek yok: demir yok, uçlar mızrak ve oktadır.
const S := {
	"mizrak": {"n": ["Kemik uçlu mızrak", "Çakmaktaşı uçlu mızrak", "Bakır uçlu mızrak", "Tunç uçlu mızrak"], "k": "Mızrak", "tech": "kemik", "v": 2, "r": 1.7, "c": {"w": 1}, "uc": true, "im": "ik_miz", "d": "Yakından savaşır; mamut, gergedan, bizon ve ayıya vuruşu +1. Kalkanla taşınır."},
	"yay": {"n": ["Yay, kemik uçlu ok", "Yay, çakmaktaşı uçlu ok", "Yay, bakır uçlu ok", "Yay, tunç uçlu ok"], "k": "Yay", "tech": "yay", "v": 2, "r": 4.0, "c": {"w": 2, "h": 1}, "uc": true, "im": "ik_yay", "d": "Uzaktan vurur; av ve kule için en iyisi. İki el ister, kalkan taşınmaz."},
	"topuz": {"n": ["Taş topuz", "Çakmaktaşı topuz", "Bakır topuz", "Tunç topuz"], "k": "Topuz", "tech": "cakmak", "v": 2, "r": 0.95, "c": {"w": 1, "s": 1}, "uc": true, "im": "ik_topuz", "d": "Akıncılara vuruşu +1; dibine girmek gerekir. Kalkanla taşınır."},
	"sapan": {"n": ["Sapan", "Sapan", "Sapan", "Sapan"], "k": "Sapan", "tech": "deri", "v": 1, "r": 3.0, "c": {"h": 1}, "uc": false, "im": "ik_sapan", "d": "Uzaktan taş atar; vuruşu zayıf ama ucuz: yalnız 1 deri."},
}
const SOPA := "Ucu yakılmış sopa"
const KALKAN := {"w": 2, "h": 2}
const RN := {"w": "odun", "h": "deri", "s": "taş", "b": "kemik"}

static func savasci(v: Dictionary) -> bool:
	return v.role == "hunt" or v.role == "guard"

static func kademe(g) -> int:
	return 3 if g.tech.has("tunc_silah") else (2 if g.tech.has("bakir_silah") else (1 if g.tech.has("okucu") else 0))

static func ad(v: Dictionary) -> String:
	return SOPA if v.wp == "" else S[v.wp].n[v.wl]

## çizimde eldeki eşyanın adı (assets/silah.json)
static func esya(v: Dictionary) -> String:
	return {"": "sl_sopa", "yay": "sl_yay", "sapan": "sl_sapan", "mizrak": "sl_miz%d" % v.wl, "topuz": "sl_topuz%d" % v.wl}[v.wp]

static func simge(k: String, l: int) -> String:
	return "ik_sopa" if k == "" else (S[k].im + str(l) if k in ["mizrak", "topuz"] else S[k].im)

static func kalkanli(k: String) -> bool:
	return k == "mizrak" or k == "topuz"

## köylünün taşıması gereken silah: oyuncunun seçimi, yoksa işine ve kimliğine göre karışık (yaylı, mızraklı, topuzlu)
static func ister(g, v: Dictionary) -> String:
	if v.wc != "" and g.tech.has(S[v.wc].tech):
		return v.wc
	var n: int = int(v.id) % 4   # kimliğe bağlı: avcı gelip gittikçe silahlar değişmesin
	if n == 3 and g.fighters() < 4:
		n = 0   # az savaşçı: önce avda iyi olan silahlar
	var l: Array = ["yay", "sapan", "mizrak"] if v.role == "guard" else [["yay", "mizrak"], ["mizrak", "sapan"], ["yay", "sapan", "mizrak"], ["topuz", "mizrak"]][n]
	for k in l:
		if g.tech.has(S[k].tech):
			return k
	return ""

# ---------------- savaş ----------------
## vuruş gücü; hedef: "insan" (akıncı), "buyuk" (iri hayvan, ayı) ya da ""
static func vurus(g, v: Dictionary, hedef := "") -> int:
	var n := 1 + (1 if g.age >= 2 else 0)
	if v.wp != "":
		n = int(S[v.wp].v) + (int(v.wl) if S[v.wp].uc else (1 if g.age >= 2 else 0))
		if (v.wp == "mizrak" and hedef == "buyuk") or (v.wp == "topuz" and hedef == "insan"):
			n += 1
	return maxi(1, n + g.wdmg_ek())

static func hedef(w: Dictionary) -> String:
	if w.get("kind", "") in ["raider", "camper"]:
		return "insan"
	return "buyuk" if w.get("kind", "") == "bear" or w.get("t", "") in ["mammoth", "rhino", "bison", "mega"] else ""

## erişim (uzaklığın karesi); en: silahsızken o işin eski erişimi
static func erisim(v: Dictionary, w: Dictionary, en := 0.9) -> float:
	if v.wp == "":
		return en
	return 2.5 if v.wp == "yay" and w.get("kind", "") == "raider" else maxf(en, S[v.wp].r)

static func atar(v: Dictionary) -> bool:
	return v.wp == "yay" or v.wp == "sapan"

## uzaktan atılan ok ya da taş (yalnız görüntü)
static func at(g, v: Dictionary, x: float, y: float) -> void:
	if atar(v):
		g.arrows.append({"a": Vector2(v.x, v.y), "b": Vector2(x, y), "t": 0.3, "h": 21.0, "k": "tas" if v.wp == "sapan" else "sl_ok%d" % v.wl})

## alınan hasarın çarpanı; donanım zamanla yıpranır
static func korun(g, v: Dictionary) -> float:
	if not savasci(v):
		return 1.0
	var m := 1.0
	if not v.ar and g.st.get("ar", 0) > 0:
		g.st.ar -= 1
		v.ar = true
	if v.ar:
		m *= 0.34 if g.tech.has("bakir_zirh") else 0.5
		if randf() < 0.08:
			v.ar = false
			g.vlog(v, "Zırhı parçalandı.")
	if v.sh:
		m *= 0.75
		if randf() < 0.06:
			v.sh = false
			g.vlog(v, "Kalkanı kırıldı.")
	return m

static func zirh_n(g) -> int:
	return int(g.st.get("ar", 0)) + g.vil.filter(func(v): return v.ar).size()

# ---------------- yapım ----------------
## eksikler, önem sırasıyla: [[köylü, ne, ad], …]; ne: "wp" silah, "sh" kalkan. Başka ustanın yaptığı sayılmaz.
static func eksik(g) -> Array:
	var yap := {}
	for o in g.vil:
		if o.job != null and o.job.type == "craft" and o.job.has("gr"):
			yap[str(o.job.gr.v) + o.job.gr.s] = true
	var tk := kademe(g)
	var a := []
	var b := []
	var c := []
	for v in g.vil:
		if not savasci(v):
			continue
		var k := ister(g, v)
		if k != "" and not yap.has(str(v.id) + "wp"):
			if v.wp == "" or (v.wc == k and v.wp != k):   # silahsızlar ve oyuncunun istedikleri önce
				a.append([v, "wp", k])
			elif v.wp != k or (S[k].uc and v.wl < tk):
				c.append([v, "wp", k])
		if g.tech.has("kalkan") and not v.sh and kalkanli(k) and not yap.has(str(v.id) + "sh"):
			b.append([v, "sh", "kalkan"])
	return a + b + c

static func bedel(g, k: String) -> Dictionary:
	var c: Dictionary = (KALKAN if k == "kalkan" else S[k].c).duplicate()
	if k != "kalkan" and S[k].uc and k != "topuz":
		c["fl" if kademe(g) >= 1 and g.st.get("fl", 0) >= 1 else "b"] = 1
	return c

static func bedel_yazi(g, k: String) -> String:
	var c := bedel(g, k)
	return ", ".join(c.keys().map(func(r): return "%d %s" % [c[r], RN.get(r, "çakmaktaşı")]))

## bedelin eksik malzemesi ("" = tamam)
static func yok(g, k: String) -> String:
	var c := bedel(g, k)
	for r in c:
		if g.st.get(r, 0) < c[r]:
			return RN.get(r, "çakmaktaşı")
	return ""

## atölyede sıradaki parça: {v, s, k} ya da null
static func sirada(g) -> Variant:
	for e in eksik(g):
		if yok(g, e[2]) == "":
			return {"v": int(e[0].id), "s": e[1], "k": e[2]}
	return null

## usta işe başlarken: alet mi, silah mı? Aletler yarıdan azsa sırayla, tehlikede hep silah
static func sec(g, j: Dictionary, alet_olur: bool) -> void:
	var s = sirada(g)
	if s != null and (not alet_olur or g.st.t * 2 >= g.adults().size() or g.hostile_active() or randf() < 0.5):
		j.gr = s

## parça bitti: malzeme harcanır, sahibine (savaşçı değilse yedeğe) verilir. Malzeme kalmadıysa false.
static func bitir(g, j: Dictionary) -> bool:
	var k: String = j.gr.k
	if yok(g, k) != "":
		return false
	var c := bedel(g, k)
	for r in c:
		g.st[r] -= c[r]
	g.gear.append([k, 0 if k == "kalkan" else kademe(g)])
	if not g.first.has("gear"):
		g.first.gear = 1
		g.toast.emit("Atölyeden ilk silah çıktı: %s. Her avcı ve bekçi kendi silahını taşır; köylü kartında \"Silah\"tan seçebilirsin." % ("Deri kalkan" if k == "kalkan" else S[k].n[kademe(g)].to_lower()), false)
	dagit(g)
	return true

## yedekleri dağıtır; işini bırakanınkini yedeğe koyar (2 sn'de bir)
static func dagit(g) -> void:
	for v in g.vil:
		if savasci(v):
			if v.ar or g.st.get("ar", 0) <= 0:
				continue
			g.st.ar -= 1
			v.ar = true
		else:
			birak(g, v)
	if g.gear.is_empty():
		return
	for v in g.vil:
		if not savasci(v):
			continue
		var k := ister(g, v)
		var bi := -1
		for i in g.gear.size():   # istediği türün en iyisi; hiç silahı yoksa ne varsa
			var q: Array = g.gear[i]
			if q[0] == "kalkan":
				continue
			var iyi: bool = q[0] == k and (v.wp != k or q[1] > v.wl)
			if (iyi and (bi < 0 or g.gear[bi][0] != k or q[1] > g.gear[bi][1])) or (v.wp == "" and bi < 0):
				bi = i
		if bi >= 0:
			var e: Array = g.gear[bi]
			g.gear.remove_at(bi)
			if v.wp != "" and v.wp != e[0]:
				g.gear.append([v.wp, v.wl])   # aynı türün eskisi söküldü; başka türse yedeğe
			v.wp = e[0]
			v.wl = e[1]
			g.vlog(v, "Yeni silahını aldı: %s." % ad(v).to_lower())
		if v.sh and not kalkanli(v.wp):
			v.sh = false
			g.gear.append(["kalkan", 0])
		elif not v.sh and kalkanli(v.wp):
			for i in g.gear.size():
				if g.gear[i][0] == "kalkan":
					g.gear.remove_at(i)
					v.sh = true
					break
	while g.gear.size() > 40:
		g.gear.pop_front()

## işi bırakan, ölen ya da ayrılan köylünün donanımı yedeğe döner
static func birak(g, v: Dictionary) -> void:
	if v.wp != "":
		g.gear.append([v.wp, v.wl])
	if v.sh:
		g.gear.append(["kalkan", 0])
	if v.ar:
		g.st.ar = g.st.get("ar", 0) + 1
	v.wp = ""
	v.wl = 0
	v.sh = false
	v.ar = false

# ---------------- yazılar ----------------
static func ozet(g, v: Dictionary) -> String:
	return ad(v) + (", kalkan" if v.sh else "") + (", %s" % ("bakır pullu zırh" if g.tech.has("bakir_zirh") else "deri zırh") if v.ar else "") + " · vuruş %d" % vurus(g, v)

static func kabile(g) -> String:
	var f: Array = g.vil.filter(savasci)
	return "%d savaşçı · %d silahlı · %d zırhlı · %d kalkanlı" % [f.size(), f.filter(func(v): return v.wp != "").size(), f.filter(func(v): return v.ar).size(), f.filter(func(v): return v.sh).size()]

static func ogut(g) -> String:
	var n: int = eksik(g).filter(func(e): return e[1] == "wp" and e[0].wp == "").size()
	if n == 0:
		return ""
	if g.count("workshop") == 0:
		return "%d savaşçı yalnız sopayla dövüşüyor: Alet atölyesi kur, silahlar orada yapılır." % n
	if g.want.get("tool", 0) == 0:
		return "%d savaşçının silahı yok: İşçiler'den alet ustası ver." % n
	return ""

# ---------------- kayıt ----------------
static func yaz(v: Dictionary) -> Array:
	return [v.wp, v.wl, v.sh, v.ar, v.wc]

static func oku(v: Dictionary, a) -> void:
	if a is Array and a.size() >= 5:
		v.wp = str(a[0]) if S.has(str(a[0])) else ""
		v.wl = clampi(int(a[1]), 0, 3)
		v.sh = bool(a[2])
		v.ar = bool(a[3])
		v.wc = str(a[4]) if S.has(str(a[4])) else ""

static func yukle(g, d) -> void:
	g.gear = []
	if d is Array:
		for q in d:
			if q is Array and q.size() == 2 and (S.has(str(q[0])) or str(q[0]) == "kalkan"):
				g.gear.append([str(q[0]), clampi(int(q[1]), 0, 3)])
		return
	# eski kayıt: silahlar buluşla herkese geliyordu; savaşçılar silahsız kalmasın
	for v in g.vil:
		if savasci(v):
			v.wp = ister(g, v)
			v.wl = kademe(g) if v.wp != "" and S[v.wp].uc else 0
