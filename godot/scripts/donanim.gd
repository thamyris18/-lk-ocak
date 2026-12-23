extends RefCounted
## Savaşçı donanımı: her avcı ve bekçi kendi silahını, kalkanını ve zırhını taşır. Bütün işlevler `g` (Game) üstünde çalışır.
## Köylüde: wp silah ("" = ucu yakılmış sopa), wl uç kademesi (0 kemik, 1 çakmaktaşı, 2 bakır, 3 tunç), sh kalkan, ar zırh, wc oyuncunun seçtiği silah ("" = kendisi seçsin).
## Ömür 0–1: wo silah, so kalkan, ao zırh. Her vuruşta silah, her yenen darbede kalkan ve zırh eskir; %40'ın altında tamire girer (ucuz), 0'da kırılır.
## Uç için külçe gerekir: bakır uç st.bk, tunç uç st.tn (döküm ocağından), çakmaktaşı st.fl; yoksa bir alt kademe yapılır. Bakır pullu zırh st.ab, giyende v.az 1.
## Game.gear: ocaktaki yedekler [[ad, kademe, ömür], …] ("kalkan" ve kullanılmış "zirh" de buraya konur); yeni zırhlar Game.st.ar. Kılıç bilerek yok: demir yok, uçlar mızrak ve oktadır.
const S := {
	"mizrak": {"n": ["Kemik uçlu mızrak", "Çakmaktaşı uçlu mızrak", "Bakır uçlu mızrak", "Tunç uçlu mızrak"], "k": "Mızrak", "tech": "kemik", "v": 2, "r": 1.7, "c": {"w": 1}, "uc": true, "im": "ik_miz", "d": "Yakından savaşır; mamut, gergedan, bizon ve ayıya vuruşu +1. Kalkanla taşınır."},
	"yay": {"n": ["Yay, kemik uçlu ok", "Yay, çakmaktaşı uçlu ok", "Yay, bakır uçlu ok", "Yay, tunç uçlu ok"], "k": "Yay", "tech": "yay", "v": 2, "r": 4.0, "c": {"w": 2, "h": 1}, "uc": true, "im": "ik_yay", "d": "Uzaktan vurur; av ve kule için en iyisi. İki el ister, kalkan taşınmaz."},
	"topuz": {"n": ["Taş topuz", "Çakmaktaşı topuz", "Bakır topuz", "Tunç topuz"], "k": "Topuz", "tech": "cakmak", "v": 2, "r": 0.95, "c": {"w": 1, "s": 1}, "uc": true, "im": "ik_topuz", "d": "Akıncılara vuruşu +1; dibine girmek gerekir. Kalkanla taşınır."},
	"sapan": {"n": ["Sapan", "Sapan", "Sapan", "Sapan"], "k": "Sapan", "tech": "deri", "v": 1, "r": 3.0, "c": {"h": 1}, "uc": false, "im": "ik_sapan", "d": "Uzaktan taş atar; vuruşu zayıf ama ucuz: yalnız 1 deri."},
}
const SOPA := "Ucu yakılmış sopa"
const KALKAN := {"w": 2, "h": 2}
const OMUR := [12, 18, 27, 40]       # uç kademesine göre kaç vuruş dayanır (ölçüm: avcı iki günde bir vuruş yapar; kemik ~1 yıl)
const OMUR_K := {"mizrak": 1.0, "yay": 1.0, "topuz": 1.4, "sapan": 0.9}
const KALKAN_OM := 10.0               # kaç darbe
const ZIRH_OM := [10.0, 16.0]         # deri, bakır pullu
const TAMIR := 0.4
const RN := {"w": "odun", "h": "deri", "s": "taş", "b": "kemik", "fl": "çakmaktaşı", "bk": "bakır külçe", "tn": "tunç külçe"}
const UC := ["b", "fl", "bk", "tn"]   # uç kademesinin malzemesi

static func savasci(v: Dictionary) -> bool:
	return v.role == "hunt" or v.role == "guard"

static func kademe(g) -> int:
	return 3 if g.tech.has("tunc_silah") else (2 if g.tech.has("bakir_silah") else (1 if g.tech.has("okucu") else 0))

## eldeki malzemeyle yapılabilecek en iyi uç
static func yapilir(g, k: String) -> int:
	if k == "kalkan" or not S[k].uc:
		return 0
	for l in range(kademe(g), 0, -1):
		if int(g.st.get(UC[l], 0)) >= 1:
			return l
	return 0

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

static func omur(v: Dictionary) -> float:
	return OMUR[v.wl] * OMUR_K[v.wp]

## her vuruşta silah biraz eskir, ömrü bitince kırılır
static func yipran(g, v: Dictionary, k := 1.0) -> void:
	if v.wp == "":
		return
	v.wo -= k / omur(v)
	if v.wo > 0.0001:
		return
	var eski: String = S[v.wp].k.to_lower()
	g.stats.kirik = int(g.stats.get("kirik", 0)) + 1
	v.wp = ""
	v.wl = 0
	v.wo = 1.0
	g.vlog(v, "Silahı kırıldı: %s." % eski)
	dagit(g)   # yedek varsa hemen alır
	if v.wp == "":
		if g.first.has("kirik"):
			g.toast.emit("%s silahsız kaldı: %s kırıldı." % [v.name, eski], true)
		else:
			g.first.kirik = 1
			g.toast.emit("%s silahsız kaldı: %s kırıldı. Silahların ömrü var; atölyede alet ustası olursa eskiyenleri kırılmadan tamir eder." % [v.name, eski], true)

## alınan hasarın çarpanı; kalkan ve zırh her darbede eskir
static func korun(g, v: Dictionary) -> float:
	if not savasci(v):
		return 1.0
	var m := 1.0
	if not v.ar:
		_giy(g, v)
	if v.ar:
		m *= 0.34 if v.az == 1 else 0.5
		v.ao -= 1.0 / ZIRH_OM[v.az]
		if v.ao <= 0.0001:
			v.ar = false
			g.vlog(v, "Zırhı parçalandı.")
	if v.sh:
		m *= 0.75
		v.so -= 1.0 / KALKAN_OM
		if v.so <= 0.0001:
			v.sh = false
			g.vlog(v, "Kalkanı kırıldı.")
	return m

## önce bakır pullu, sonra kullanılmış yedek, yoksa yeni deri zırh
static func _giy(g, v: Dictionary) -> void:
	if int(g.st.get("ab", 0)) > 0:
		g.st.ab -= 1
		v.ar = true
		v.az = 1
		v.ao = 1.0
		return
	for i in g.gear.size():
		if g.gear[i][0] == "zirh":
			v.ao = g.gear[i][2]
			v.az = clampi(int(g.gear[i][1]), 0, 1)
			v.ar = true
			g.gear.remove_at(i)
			return
	if g.st.get("ar", 0) > 0:
		g.st.ar -= 1
		v.ar = true
		v.az = 0
		v.ao = 1.0

static func bakir_zirh(g) -> bool:
	return g.tech.has("bakir_zirh") and int(g.st.bk) >= 1

static func zirh_n(g) -> int:
	if bakir_zirh(g):   # pul dikilebiliyor: yalnız bakır pullular sayılır, deri zırhlar yenilenir
		return int(g.st.get("ab", 0)) + g.vil.filter(func(v): return v.ar and v.az == 1).size()
	return int(g.st.get("ar", 0)) + g.gear.filter(func(q): return q[0] == "zirh").size() + g.vil.filter(func(v): return v.ar).size()

## dikişçinin tamir edeceği zırhın sahibi (yoksa null); bedeli 1 deri
static func zirh_tamir(g) -> Variant:
	for v in g.vil:
		if v.ar and v.ao < TAMIR and savasci(v):
			return v
	return null

## dikişçi şimdi zırh mı diksin: zırhsız savaşçı varsa giysiyle sırayla (soğuk mevsimde giysi ağır basar)
static func zirh_sirasi(g) -> bool:
	if not g.tech.has("deri_zirh") or g.st.h < 2 or zirh_n(g) >= g.fighters():
		return false
	return g.hostile_active() or randf() < (0.5 if g.season() < 2 else 0.25)

static func zirh_onar(g) -> void:
	var v = zirh_tamir(g)
	if v != null:
		g.st.h -= 1
		v.ao = 1.0
		g.vlog(v, "Zırhı onarıldı.")

# ---------------- yapım ----------------
## eksikler, önem sırasıyla: [[köylü, ne, ad, tamir mi], …]; ne: "wp" silah, "sh" kalkan. Başka ustanın yaptığı sayılmaz.
static func eksik(g) -> Array:
	var yap := {}
	for o in g.vil:
		if o.job != null and o.job.type == "craft" and o.job.has("gr"):
			yap[str(o.job.gr.v) + o.job.gr.s] = true
	var a := []
	var t := []
	var b := []
	var c := []
	for v in g.vil:
		if not savasci(v):
			continue
		var k := ister(g, v)
		if k != "" and not yap.has(str(v.id) + "wp"):
			if v.wp == "" or (v.wc == k and v.wp != k):   # silahsızlar ve oyuncunun istedikleri önce
				a.append([v, "wp", k, false])
			elif v.wp != k or v.wl < yapilir(g, k):
				c.append([v, "wp", k, false])
			elif v.wo < TAMIR:
				t.append([v, "wp", k, true, int(v.wl)])
		if g.tech.has("kalkan") and kalkanli(k) and kalkanli(v.wp) and not yap.has(str(v.id) + "sh"):   # yaylıya kalkan yapılmaz: taşıyamaz, yedekte birikirdi
			if not v.sh:
				b.append([v, "sh", "kalkan", false])
			elif v.so < TAMIR:
				t.append([v, "sh", "kalkan", true])
	return a + t + b + c

static func bedel(g, k: String, tamir := false, wl := 0) -> Dictionary:
	if tamir:   # yalnız uç, kiriş ya da deri yenilenir
		if k == "kalkan" or k == "sapan" or k == "yay":
			return {"h": 1}
		if k == "topuz":
			return {"s": 1}
		return {UC[wl]: 1}
	var c: Dictionary = (KALKAN if k == "kalkan" else S[k].c).duplicate()
	if k != "kalkan" and S[k].uc:
		var l := yapilir(g, k)
		if k != "topuz" or l > 0:   # taş topuzun başı zaten taş
			c[UC[l]] = 1
	return c

static func bedel_yazi(g, k: String, tamir := false, wl := 0) -> String:
	var c := bedel(g, k, tamir, wl)
	return ", ".join(c.keys().map(func(r): return "%d %s" % [c[r], RN.get(r, r)]))

## bedelin eksik malzemesi ("" = tamam)
static func yok(g, k: String, tamir := false, wl := 0) -> String:
	var c := bedel(g, k, tamir, wl)
	for r in c:
		if g.st.get(r, 0) < c[r]:
			return RN.get(r, r)
	return ""

## atölyede sıradaki parça: {v, s, k, t} ya da null
static func sirada(g) -> Variant:
	for e in eksik(g):
		if yok(g, e[2], e[3], e[4] if e.size() > 4 else 0) == "":
			return {"v": int(e[0].id), "s": e[1], "k": e[2], "t": e[3]}
	return null

## usta işe başlarken: alet mi, silah mı? Aletler yarıdan azsa sırayla, tehlikede hep silah
static func sec(g, j: Dictionary, alet_olur: bool) -> void:
	var s = sirada(g)
	if s != null and (not alet_olur or g.st.t * 2 >= g.adults().size() or g.hostile_active() or randf() < 0.5):
		j.gr = s

## parça bitti: malzeme harcanır, sahibine (savaşçı değilse yedeğe) verilir. Malzeme kalmadıysa false.
static func bitir(g, j: Dictionary) -> bool:
	var k: String = j.gr.k
	var tamir: bool = j.gr.t
	if tamir:   # sahibi ölmüş, ayrılmış ya da silahı bu arada kırılmış olabilir: iş boşa gitmiş sayılmaz, malzeme harcanmaz
		var v = g.vil_by_id(int(j.gr.v))
		if v == null or (v.wp != k if j.gr.s == "wp" else not v.sh):
			return true
	var wl := 0
	if tamir and j.gr.s == "wp":
		wl = int(g.vil_by_id(int(j.gr.v)).wl)
	if yok(g, k, tamir, wl) != "":
		return false
	var uc := yapilir(g, k)
	var c := bedel(g, k, tamir, wl)
	for r in c:
		g.st[r] -= c[r]
	if tamir:
		g.stats.tamir = int(g.stats.get("tamir", 0)) + 1
		var o: Dictionary = g.vil_by_id(int(j.gr.v))
		if j.gr.s == "wp":
			o.wo = 1.0
			g.vlog(o, "Silahı onarıldı: %s." % ad(o).to_lower())
		else:
			o.so = 1.0
			g.vlog(o, "Kalkanı onarıldı.")
		return true
	g.gear.append([k, uc, 1.0])
	if not g.first.has("gear"):
		g.first.gear = 1
		g.toast.emit("Atölyeden ilk silah çıktı: %s. Her avcı ve bekçi kendi silahını taşır; köylü kartında \"Silah\"tan seçebilirsin." % ("Deri kalkan" if k == "kalkan" else S[k].n[uc].to_lower()), false)
	dagit(g)
	return true

## yedekleri dağıtır; işini bırakanınkini yedeğe koyar (2 sn'de bir)
static func dagit(g) -> void:
	for v in g.vil:
		if savasci(v):
			if v.ar and v.az == 0 and int(g.st.get("ab", 0)) > 0:
				g.gear.append(["zirh", 0, v.ao])
				v.ar = false
			if not v.ar:
				_giy(g, v)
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
			if q[0] == "kalkan" or q[0] == "zirh":
				continue
			var iyi: bool = q[0] == k and (v.wp != k or q[1] > v.wl or (q[1] == v.wl and v.wo < TAMIR and q[2] > v.wo + 0.2))
			if (iyi and (bi < 0 or g.gear[bi][0] != k or q[1] + q[2] > g.gear[bi][1] + g.gear[bi][2])) or (v.wp == "" and bi < 0):
				bi = i
		if bi >= 0:
			var e: Array = g.gear[bi]
			g.gear.remove_at(bi)
			if v.wp != "" and (v.wp != e[0] or v.wl == e[1]):
				g.gear.append([v.wp, v.wl, v.wo])   # alt kademesi söküldü; öbürleri yedeğe
			v.wp = e[0]
			v.wl = e[1]
			v.wo = e[2]
			g.vlog(v, "Yeni silahını aldı: %s." % ad(v).to_lower())
		if v.sh and not kalkanli(v.wp):
			v.sh = false
			g.gear.append(["kalkan", 0, v.so])
		elif not v.sh and kalkanli(v.wp):
			for i in g.gear.size():
				if g.gear[i][0] == "kalkan":
					v.so = g.gear[i][2]
					g.gear.remove_at(i)
					v.sh = true
					break
	while g.gear.size() > 40:
		g.gear.pop_front()

## işi bırakan, ölen ya da ayrılan köylünün donanımı yedeğe döner
static func birak(g, v: Dictionary) -> void:
	if v.wp != "":
		g.gear.append([v.wp, v.wl, v.wo])
	if v.sh:
		g.gear.append(["kalkan", 0, v.so])
	if v.ar:
		g.gear.append(["zirh", v.az, v.ao])
	v.wp = ""
	v.wl = 0
	v.wo = 1.0
	v.sh = false
	v.ar = false
	v.az = 0

# ---------------- yazılar ----------------
static func ozet(g, v: Dictionary) -> String:
	return ad(v) + ("" if v.wp == "" else " (ömrü %s)" % yuzde(v.wo)) + (", kalkan (%s)" % yuzde(v.so) if v.sh else "") + (", %s (%s)" % ["bakır pullu zırh" if v.az == 1 else "deri zırh", yuzde(v.ao)] if v.ar else "") + " · vuruş %d" % vurus(g, v)

static func yuzde(o: float) -> String:
	return "%%%d" % maxi(1, roundi(o * 100.0))

static func kabile(g) -> String:
	var f: Array = g.vil.filter(savasci)
	return "%d savaşçı · %d silahlı · %d zırhlı · %d kalkanlı" % [f.size(), f.filter(func(v): return v.wp != "").size(), f.filter(func(v): return v.ar).size(), f.filter(func(v): return v.sh).size()]

static func ogut(g) -> String:
	var l := eksik(g)
	var n: int = l.filter(func(e): return e[1] == "wp" and e[0].wp == "").size()
	if n == 0:
		n = l.filter(func(e): return e[3]).size()
		if n > 0 and g.want.get("tool", 0) == 0:
			return "%d silah ya da kalkan kırılmak üzere: İşçiler'den alet ustası ver, tamir etsin." % n
		return ""
	if g.count("workshop") == 0:
		return "%d savaşçı yalnız sopayla dövüşüyor: Alet atölyesi kur, silahlar orada yapılır." % n
	if g.want.get("tool", 0) == 0:
		return "%d savaşçının silahı yok: İşçiler'den alet ustası ver." % n
	return ""

# ---------------- kayıt ----------------
static func yaz(v: Dictionary) -> Array:
	return [v.wp, v.wl, v.sh, v.ar, v.wc, snappedf(v.wo, 0.0001), snappedf(v.so, 0.0001), snappedf(v.ao, 0.0001), v.az]

static func oku(v: Dictionary, a, bakir := false) -> void:
	if a is Array and a.size() >= 5:
		v.wp = str(a[0]) if S.has(str(a[0])) else ""
		v.wl = clampi(int(a[1]), 0, 3)
		v.sh = bool(a[2])
		v.ar = bool(a[3])
		v.wc = str(a[4]) if S.has(str(a[4])) else ""
		if a.size() >= 8:
			v.wo = clampf(float(a[5]), 0.01, 1.0)
			v.so = clampf(float(a[6]), 0.01, 1.0)
			v.ao = clampf(float(a[7]), 0.01, 1.0)
		v.az = clampi(int(a[8]), 0, 1) if a.size() >= 9 else (1 if v.ar and bakir else 0)   # eskiden buluş herkesin zırhını bakır sayıyordu

static func yukle(g, d) -> void:
	g.gear = []
	if d is Array:
		for q in d:
			if q is Array and q.size() >= 2 and (S.has(str(q[0])) or str(q[0]) in ["kalkan", "zirh"]):
				g.gear.append([str(q[0]), clampi(int(q[1]), 0, 3), clampf(float(q[2]), 0.01, 1.0) if q.size() > 2 else 1.0])
		return
	# eski kayıt: silahlar buluşla herkese geliyordu; savaşçılar silahsız kalmasın
	for v in g.vil:
		if savasci(v):
			v.wp = ister(g, v)
			v.wl = kademe(g) if v.wp != "" and S[v.wp].uc else 0
