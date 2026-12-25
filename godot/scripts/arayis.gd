extends RefCounted
## Arayışlar: çağ beklerken biriken bilginin gideceği yer. Ustalar üç yol önerir, oyuncu birini seçer; o işin en iyisi
## birkaç gün üstünde çalışır (kendi işini bırakmaz) ve sonunda küçük ama kalıcı bir kazanç gelir. Orta Taş Çağı'nda açılır, bitmez.
## Durum g.arayis: {n: biten, sec: önerilen yollar, k: süren, v: köylü, bas / bit: günler, kad: {yol: kademe}, son: [[gün, yazı]]}.
## Bütün işlevler `g` (Game) üstünde çalışır.

const EN := 5          # bir yolun en çok kademesi
const EN_KP := 40      # bir arayışın en çok bilgisi
const T := {
	"kum": {"n": "Kile kum katmak", "i": "ic_pot", "b": "pottery", "e": "çömlek işi %%%d hızlı", "p": 6, "r": "w", "yapi": "pottery",
		"s": "Kaplar ateşte çatlamasın diye kile ince kum katılacak."},
	"olta": {"n": "Kemik olta", "i": "ic_fish", "b": "fish", "e": "balıkçılar %%%d hızlı", "p": 6, "r": "w", "yapi": "fish",
		"s": "İnce kemik iki ucundan yontulup oltaya bağlanacak."},
	"iz": {"n": "İz okumak", "i": "ik_yay", "b": "hunt", "e": "avcılar %%%d hızlı", "p": 5, "r": "f", "yapi": "lodge",
		"s": "Hangi iz taze, hangi hayvan yaralı: gençlere ormanda gösterilecek."},
	"sepet": {"n": "Sırt sepeti", "i": "ic_berry", "b": "gather", "e": "toplayıcılar %%%d hızlı", "p": 6, "r": "w", "yapi": "",
		"s": "Söğüt dalından, iki eli boş bırakan bir sepet örülecek."},
	"sap": {"n": "Baltaya sap yuvası", "i": "ic_wood", "b": "wood", "e": "oduncular %%%d hızlı", "p": 5, "r": "w", "yapi": "",
		"s": "Balta başı deriyle bağlanmayıp sapın içine oturtulacak."},
	"kama": {"n": "Taşı kamayla yarmak", "i": "ic_stone", "b": "stone", "e": "taşçılar %%%d hızlı", "p": 6, "r": "w", "yapi": "",
		"s": "Çatlağa kuru kama çakılıp ıslatılacak: şişen odun taşı yarar."},
	"tohum": {"n": "İri tohumu ayırmak", "i": "ic_wheat", "b": "farm", "e": "tarla işi %%%d hızlı", "p": 5, "r": "f", "yapi": "field",
		"s": "Her hasatta en iri başaklar ayrılıp yalnız onlar ekilecek."},
	"harc": {"n": "Çamura saman katmak", "i": "ic_cekic", "b": "build", "e": "inşaat %%%d hızlı", "p": 6, "r": "s", "yapi": "",
		"s": "Duvar çamuru samanla yoğrulursa kuruyunca çatlamaz."},
	"islik": {"n": "Çoban ıslığı", "i": "goat_graze", "b": "herd", "e": "çobanlar %%%d hızlı", "p": 6, "r": "f", "yapi": "pen",
		"s": "Sürü her ıslığın anlamını öğrenecek: dön, dur, gel."},
	"perdah": {"n": "Taşı perdahlamak", "i": "ik_t", "b": "craft", "e": "zanaat işleri %%%d hızlı", "p": 6, "r": "s", "yapi": "workshop",
		"s": "Yontulan alet ıslak kumla ovulup pürüzsüz edilecek."},
	"merhem": {"n": "Reçineli merhem", "i": "ik_ot", "b": "heal", "e": "hastalanma %%%d az", "p": 4, "r": "w", "yapi": "healer",
		"s": "Çam reçinesi, kül ve ot birlikte kaynatılacak."},
	"is": {"n": "Et isi", "i": "ik_ke", "b": "gather", "e": "bozulma %%%d az", "p": 6, "r": "w", "yapi": "store",
		"s": "Yiyecek ocağın dumanında bekletilirse daha geç bozulur."},
	"kul": {"n": "Közü külle örtmek", "i": "b_fire_a1", "b": "wood", "e": "kış yakacağı %%%d az", "p": 4, "r": "s", "yapi": "odunluk",
		"s": "Gece köz külle örtülürse sabaha kadar sönmez."},
	"raf": {"n": "Asma raflar", "i": "b_granary_a2", "b": "build", "e": "depo yeri %%%d çok", "p": 4, "r": "w", "yapi": "store",
		"s": "Depoların tavanına asma raf bağlanacak."},
	"patika": {"n": "Kestirme yollar", "i": "ic_people", "b": "gather", "e": "herkes %%%d hızlı yürür", "p": 2, "r": "s", "yapi": "",
		"s": "Ağaçlara işaret kazınacak, herkes en kısa yolu bilecek."},
	"ezgi": {"n": "Yeni ezgiler", "i": "ic_happy", "b": "", "e": "herkesin keyfi +%d", "p": 1, "r": "f", "yapi": "",
		"s": "Akşamları ocak başında yeni bir ezgi denenecek."},
	"boya": {"n": "Kök boyası", "i": "ik_dokuma", "b": "craft", "e": "5 günde +%d kültür", "p": 6, "r": "w", "yapi": "",
		"s": "Köklerden kırmızı, kabuklardan sarı boya çıkarılacak."},
}
## iş anahtarı → yol (Game.mult bunu sorar)
const IS := {"pottery": "kum", "fish": "olta", "hunt": "iz", "gather": "sepet", "wood": "sap", "stone": "kama", "farm": "tohum",
	"build": "harc", "herd": "islik", "craft": "perdah"}

static func bos() -> Dictionary:
	return {"n": 0, "sec": [], "k": "", "v": -1, "bas": 0, "bit": 0, "kad": {}, "son": []}

static func yukle(d) -> Dictionary:
	var a := bos()
	if d is Dictionary:
		for q in ["n", "v", "bas", "bit"]:
			a[q] = int(d.get(q, a[q]))
		a.k = str(d.get("k", ""))
		if a.k != "" and not T.has(a.k):
			a.k = ""
		a.sec = Array(d.get("sec", [])).map(func(x): return str(x)).filter(func(x): return T.has(x))
		var kd = d.get("kad", {})
		for q in kd:
			if T.has(str(q)):
				a.kad[str(q)] = clampi(int(kd[q]), 0, EN)
		a.son = Array(d.get("son", [])).map(func(x): return [int(x[0]), str(x[1])])
	return a

static func acik(g) -> bool:
	return g.age >= 1 and not (g.scen in ["kosu", "gunluk"])

static func kademe(g, k: String) -> int:
	return int(g.arayis.kad.get(k, 0))

## yolun şimdiki toplam etkisi (yüzde ya da sayı)
static func etki(g, k: String) -> int:
	return kademe(g, k) * int(T[k].p)

## işin hız katı (Game.mult)
static func kat(g, is_: String) -> float:
	var y: String = IS.get(is_, "")
	return 1.0 if y == "" else 1.0 + 0.01 * etki(g, y)

## azaltan etkiler için kat: 1 − yüzde
static func eksi(g, k: String) -> float:
	return 1.0 - 0.01 * etki(g, k)

static func arti(g, k: String) -> float:
	return 1.0 + 0.01 * etki(g, k)

static func etki_yazi(g, k: String, kd := -1) -> String:
	return T[k].e % ((kademe(g, k) if kd < 0 else kd) * int(T[k].p))

# ---------------- seçim ----------------
static func uygun(g, k: String) -> bool:
	return kademe(g, k) < EN and (T[k].yapi == "" or g.count(T[k].yapi) > 0)

## önerilen üç yol: hiç denenmemiş ve az denenmişler önce gelir, sıra yine de rastgele
static func oner(g) -> void:
	var a: Dictionary = g.arayis
	a.sec = Array(a.sec).filter(func(k): return uygun(g, k))
	var h := T.keys().filter(func(k): return uygun(g, k) and not a.sec.has(k))
	h.shuffle()
	h.sort_custom(func(x, y): return kademe(g, x) / 2 < kademe(g, y) / 2)
	while a.sec.size() < 3 and not h.is_empty():
		a.sec.append(h.pop_front())

## [bilgi, mal, miktar]: bilgi her arayışta biraz artar, mal köyün boyuyla
static func bedel(g, k: String) -> Array:
	return [mini(EN_KP, 5 + 2 * int(g.age) + int(g.arayis.n)), T[k].r, 20 + ceili(g.vil.size() * 0.6)]

static func sure(g, k: String) -> int:
	return g.gs(5 + 2 * kademe(g, k))

## işi yapacak kişi: o becerinin en iyisi
static func usta(g, k: String):
	var b: String = T[k].b
	var iyi = null
	var u := -1.0
	for v in g.vil:
		if v.child:
			continue
		var s := (float(g.lvl(v, b)) if b != "" else 0.0) + (0.6 if b != "" and v.get("ti", "") == b else 0.0) + (0.0 if v.sick else 0.3) + (0.2 if v.age >= 45 else 0.0)
		if s > u:
			u = s
			iyi = v
	return iyi

## "" = başlatılabilir
static func neden(g, k: String) -> String:
	if not acik(g):
		return "Orta Taş Çağı'nda açılır"
	if g.arayis.k != "":
		return "önce süren arayış bitsin"
	var c := bedel(g, k)
	if g.kp < c[0]:
		return "%d bilgi gerek" % c[0]
	if (g.sofra() if c[1] == "f" else int(g.st.get(c[1], 0))) < c[2]:
		return "%d %s gerek" % [c[2], g.RESN[c[1]]]
	if usta(g, k) == null:
		return "köyde yetişkin yok"
	return ""

static func basla(g, k: String) -> bool:
	if not g.arayis.sec.has(k) or neden(g, k) != "":
		return false
	var c := bedel(g, k)
	g.kp -= c[0]
	if c[1] == "f":
		g.sofra_al(c[2])
	else:
		g.st[c[1]] -= c[2]
	var v = usta(g, k)
	var a: Dictionary = g.arayis
	a.k = k
	a.v = int(v.id)
	a.bas = g.day
	a.bit = g.day + sure(g, k)
	g.vlog(v, "%s üstünde çalışmaya başladı." % T[k].n)
	g.toast.emit("%s kolları sıvadı: %s. %d gün sürer." % [v.name, T[k].n.to_lower(), sure(g, k)], false)
	return true

static func kalan(g) -> int:
	return maxi(1, int(g.arayis.bit) - int(g.day))

## seçim bekliyor ve bilgi yetiyor (rozet, danışman)
static func hazir(g) -> bool:
	return acik(g) and g.arayis.k == "" and g.arayis.sec.any(func(k): return neden(g, k) == "")

# ---------------- gün ----------------
static func gun(g) -> void:
	if not acik(g):
		return
	var a: Dictionary = g.arayis
	if a.k == "":
		if a.sec.size() < 3 or a.sec.any(func(k): return not uygun(g, k)):
			oner(g)
		return
	if g.vil_by_id(int(a.v)) == null:   # usta öldü ya da gitti: iş yarım kalmaz
		var y = usta(g, a.k)
		if y == null:
			return
		a.v = int(y.id)
		g.toast.emit("Yarım kalan işi %s sürdürüyor: %s." % [y.name, T[a.k].n.to_lower()], false)
	if g.day >= int(a.bit):
		bitir(g)

static func bitir(g) -> void:
	var a: Dictionary = g.arayis
	var k: String = a.k
	var v: Dictionary = g.vil_by_id(int(a.v))
	var lv: int = g.lvl(v, T[k].b) if T[k].b != "" else 1
	var r := randf()
	var ek := 1
	var yan := ""
	if r < 0.08 + 0.04 * lv and kademe(g, k) + 2 <= EN:
		ek = 2
	elif r > 0.88:   # ararken başka bir şey daha görüldü
		var h := T.keys().filter(func(q): return q != k and uygun(g, q))
		if not h.is_empty():
			yan = h[randi() % h.size()]
	a.kad[k] = mini(EN, kademe(g, k) + ek)
	a.n = int(a.n) + 1
	a.k = ""
	a.v = -1
	var m := "%s: %s" % [T[k].n, etki_yazi(g, k)]
	if ek == 2:
		m += ". %s umduğumuzdan iyi iş çıkardı" % v.name
	if yan != "":
		a.kad[yan] = kademe(g, yan) + 1
		m += ". Uğraşırken bir şey daha gördü: %s, %s" % [T[yan].n.to_lower(), etki_yazi(g, yan)]
	a.son.append([g.day, "%s · %s" % [v.name, m]])
	if a.son.size() > 12:
		a.son.pop_front()
	g.cult += 2.0 + int(g.age)
	if T[k].b != "":
		g.xp_add(v, T[k].b, 2)
	g.think(v, "arayis", 8, 12, "Yeni bir yol buldu")
	g.vlog(v, "%s: köye yeni bir şey öğretti." % T[k].n)
	g.toast.emit("Arayış bitti. %s." % m, false)
	if int(a.n) == 1 or int(a.n) % 5 == 0:
		g.Oyku.yaz(g, "bulus", "%s köye yeni bir yol gösterdi: %s." % [v.name, T[k].n.to_lower()])
	a.sec.erase(k)
	oner(g)
