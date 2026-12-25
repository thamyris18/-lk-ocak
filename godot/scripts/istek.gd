extends RefCounted
## Köyün istekleri: bir köylü başında balonla bir şey ister (mal ya da küçük bir yapı). Dokunup "Ver" denir; köy sevinir.
## Unutulan istek köyü küstürür. Köy büyüdükçe istek sıklaşır, sayısı ve miktarı artar.
## Durum g.istek: {l: [{k, v: isteyen, r: mal, n: miktar, b: yapı, h: olması gereken yapı sayısı, bit: son gün}], next: sıradaki istek günü,
## n: karşılanan, red: geri çevrilen ve unutulan, son: son istekler (art arda aynısı gelmesin)}.
## Bütün işlevler `g` (Game) üstünde çalışır.

const NUFUS := 8
const MAL := {
	"sofra": {"r": "f", "c": 1.2, "s": "Uzun bir gündü, herkes aç. Bu akşam büyük bir sofra kuralım.", "o": "Akşam ocak başında büyük sofra kuruldu."},
	"zemin": {"r": "w", "c": 0.9, "s": "Kulübelerin içi çamur oluyor. Yere kütük döşeyelim.", "o": "Kulübelerin zemini kütükle döşendi."},
	"cati": {"r": "w", "c": 0.7, "s": "Rüzgâr çatıları söktü. Yeni dal gerek.", "o": "Çatılar yenilendi, artık damlamıyor."},
	"temel": {"r": "s", "c": 0.6, "s": "Yağmur duvar diplerini oyuyor. Çevresine taş dizelim.", "o": "Duvar dipleri taşla örüldü."},
	"ates": {"r": "yk", "c": 0.45, "s": "Geceler çok karanlık. Kapıların önünde de ateş yakalım.", "o": "O gece her kapının önünde ateş yandı."},
	"post": {"r": "h", "c": 0.2, "kim": "c", "s": "Kuru otun üstünde üşüyoruz. Altımıza post serin.", "o": "Çocuklar artık post üstünde uyuyor."},
	"kup": {"r": "p", "c": 0.12, "s": "Su taşımaktan yorulduk. Her eve bir küp düşsün.", "o": "Evlere birer su küpü dağıtıldı."},
	"ot": {"r": "ot", "c": 0.15, "kim": "y", "s": "Dizlerim soğukta sızlıyor. Biraz ot kaynatalım.", "o": "Yaşlılar için ot kaynatıldı."},
	"azik": {"r": "ke", "c": 0.35, "s": "Uzağa gidenler aç dönüyor. Yanlarına kuru et verelim.", "o": "Yola çıkanların heybesine kuru et kondu."},
	"kolye": {"r": "b", "c": 0.2, "s": "Gençler kemikten kolye dizmek istiyor.", "o": "Herkesin boynunda yeni bir kolye var."},
	"ekmek": {"r": "un", "c": 0.3, "kim": "c", "s": "Ekmek kokusu geldi mi uyuyamıyoruz. Bize de çörek yapın.", "o": "Çocuklar sıcak çöreği elden ele dolaştırdı."},
	"bal": {"r": "bl", "c": 0.08, "kim": "c", "s": "Kovanda bal var, tadına bakmadık daha.", "o": "Çocukların eli yüzü bal oldu."},
	"yatak": {"r": "yu", "c": 0.15, "s": "Kışın yer çok soğuk. Yataklara yün dolduralım.", "o": "Yataklar yünle dolduruldu."},
	"ortu": {"r": "km", "c": 0.12, "s": "Kapı aralığından rüzgâr giriyor. Kumaş örtü asalım.", "o": "Kapılara kumaş örtü asıldı."},
	"can": {"r": "bk", "c": 0.05, "s": "Kapıya bakır çan asalım, gelen giden belli olsun.", "o": "Kapılardan çan sesi geliyor."},
}
const YAPI := {
	"oyun": {"kim": "c", "s": "Koşacak yerimiz yok, hep ayak altındayız. Bize bir oyun yeri yapın."},
	"mesale": {"s": "Gece yolumuzu göremiyoruz. Köye bir meşale dikelim."},
	"ciceklik": {"s": "Köy hep toz toprak. Bir çiçeklik yapalım, içimiz açılsın."},
	"kutuk": {"kim": "y", "s": "Yolda soluklanacak yer yok. Bir oturma kütüğü koyalım."},
	"flama": {"s": "Uzaktan gelen buranın kimin köyü olduğunu bilsin. Bir bayrak dikelim."},
	"kafatasi": {"s": "Avcılığımızı herkes görsün. Köyün girişine boynuzlu direk dikelim."},
	"totem": {"kim": "y", "s": "Atalarımızı unuttuk. Onlara bir totem dikelim."},
	"well": {"s": "Kuyunun başında sıra bitmiyor. Bir kuyu daha kazalım."},
	"hut": {"s": "Üst üste yatıyoruz. Yeni bir kulübe kuralım."},
}

static func bos() -> Dictionary:
	return {"l": [], "next": Game.gs(12), "n": 0, "red": 0, "son": []}

static func yukle(d, gun_: int) -> Dictionary:
	var a := bos()
	a.next = gun_ + Game.gs(3)   # eski kayıt: ilk istek birkaç gün sonra
	if d is Dictionary:
		for q in ["next", "n", "red"]:
			a[q] = int(d.get(q, a[q]))
		a.son = Array(d.get("son", [])).map(func(x): return str(x))
		for q in d.get("l", []):
			var k := str(q.get("k", ""))
			if MAL.has(k) or YAPI.has(k):
				a.l.append({"k": k, "v": int(q.v), "r": str(q.get("r", "")), "n": int(q.get("n", 0)), "b": str(q.get("b", "")), "h": int(q.get("h", 0)), "bit": int(q.bit)})
	return a

static func acik(g) -> bool:
	return g.tut < 0 and g.vil.size() >= NUFUS and not (g.scen in ["kosu", "gunluk"])

## aynı anda bekleyen en çok istek
static func en_cok(g) -> int:
	var p: int = g.vil.size()
	return 1 if p < 25 else (2 if p < 60 else 3)

## iki istek arası gün: küçük köyde ~5, 60 kişide ~3, 100 kişide ~2
static func ara(g) -> int:
	return g.gs(clampi(9 - g.vil.size() / 15, 3, 9) + randi() % 3)

static func miktar(g, k: String) -> int:
	var n := maxi(3, ceili(g.vil.size() * float(MAL[k].c) * (1.0 + 0.12 * int(g.age)) * [0.8, 1.0, 1.2][g.diff]))
	return n if n < 20 else ceili(n / 5.0) * 5

static func elde(g, q: Dictionary) -> int:
	if q.b != "":
		return g.count(q.b)
	return g.sofra() if q.r == "f" else int(g.st.get(q.r, 0))

static func gerek(q: Dictionary) -> int:
	return int(q.h) if q.b != "" else int(q.n)

static func yeter(g, q: Dictionary) -> bool:
	return elde(g, q) >= gerek(q)

## "30 odun" ya da "Meşale"
static func ne(g, q: Dictionary) -> String:
	return g.BD[q.b].name if q.b != "" else "%d %s" % [int(q.n), g.RESN[q.r]]

static func soz(q: Dictionary) -> String:
	return (MAL[q.k] if MAL.has(q.k) else YAPI[q.k]).s

static func kalan(g, q: Dictionary) -> int:
	return maxi(1, int(q.bit) - int(g.day))

## bu köylünün bekleyen isteği (yoksa null)
static func onun(g, v: Dictionary):
	for q in g.istek.l:
		if int(q.v) == int(v.get("id", -1)):
			return q
	return null

# ---------------- yeni istek ----------------
## isteyen: "c" önce çocuk, "y" önce yaşlı, yoksa herhangi bir yetişkin
static func kimden(g, tur: String):
	var h: Array = g.vil.filter(func(v): return not v.sick and onun(g, v) == null)
	var o := h.filter(func(v): return v.child and v.grow >= 0.4) if tur == "c" else (h.filter(func(v): return v.age >= 45) if tur == "y" else [])
	if o.is_empty():
		o = h.filter(func(v): return not v.child)
	return null if o.is_empty() else o[randi() % o.size()]

static func _aday(g) -> Array:
	var a: Dictionary = g.istek
	var var_ := {}
	for q in a.l:
		var_[q.k] = 1
		var_[q.r + "|" + q.b] = 1
	var out := []
	var tok: bool = g.forecast().ok_food
	for k in MAL:
		if var_.has(k) or a.son.has(k) or var_.has(MAL[k].r + "|"):
			continue
		var r: String = MAL[k].r
		var n := miktar(g, k)
		var e: int = g.sofra() if r == "f" else int(g.st.get(r, 0))
		if r == "f" and (not tok or e < n * 2):
			continue
		if r == "yk" and (g.season() >= 2 or e < n):   # kış yakacağına dokunulmasın
			continue
		if r in ["w", "s"] or e * 3 >= n * 2:   # öteki mallar ancak köyde biraz varsa istenir
			out.append([k, 2])
	for k in YAPI:
		if var_.has(k) or a.son.has(k):
			continue
		var bd: Dictionary = g.BD[k]
		if bd.has("tech") and not g.tech.has(bd.tech):
			continue
		if g.bld.any(func(b): return b.k == k and not b.done):   # zaten kuruluyor
			continue
		var p: int = g.vil.size()
		var ol := false
		match k:
			"oyun": ol = g.count(k) == 0 and g.vil.filter(func(v): return v.child).size() >= 2
			"totem": ol = g.age >= 1 and g.count(k) == 0
			"well": ol = g.count(k) >= 1 and g.count(k) < 1 + p / 18
			"hut": ol = p >= g.cap()
			_: ol = p >= 10 and g.count(k) < 1 + p / 30
		if ol:
			out.append([k, 5 if k == "hut" else 2])
	return out

static func yeni(g, k := "") -> bool:
	if k == "":
		var h := _aday(g)
		if h.is_empty():
			return false
		var top := 0
		for e in h:
			top += e[1]
		var r := randi() % top
		for e in h:
			r -= e[1]
			if r < 0:
				k = e[0]
				break
	var yapi := YAPI.has(k)
	var v = kimden(g, str((YAPI if yapi else MAL)[k].get("kim", "")))
	if v == null:
		return false
	var a: Dictionary = g.istek
	var q := {"k": k, "v": int(v.id), "r": "" if yapi else MAL[k].r, "n": 0 if yapi else miktar(g, k), "b": k if yapi else "", "h": g.count(k) + 1 if yapi else 0,
		"bit": g.day + g.gs([16, 14, 11][g.diff] if yapi else [11, 9, 7][g.diff])}
	a.l.append(q)
	a.son.append(k)
	if a.son.size() > 4:
		a.son.pop_front()
	g.say("%s bir şey istiyor: %s. Başındaki balona dokun." % [v.name, ne(g, q)], false, v.x, v.y)
	return true

# ---------------- gün ----------------
static func gun(g) -> void:
	var a: Dictionary = g.istek
	if not acik(g):
		return
	var zor: bool = g.struggling()
	for q in a.l.duplicate():
		if g.vil_by_id(int(q.v)) == null:   # isteyen öldü ya da gitti: isteği bir başkası sürdürür
			var y = kimden(g, "")
			if y == null:
				a.l.erase(q)
				continue
			q.v = int(y.id)
		if zor:
			q.bit = int(q.bit) + 1   # köy dardayken istek beklemeyi bilir
		if q.b != "" and yeter(g, q):
			karsila(g, q)
		elif g.day >= int(q.bit):
			unut(g, q)
	if zor:
		a.next = maxi(int(a.next), g.day + g.gs(2))
	elif g.day >= int(a.next) and a.l.size() < en_cok(g):
		a.next = g.day + (ara(g) if yeni(g) else g.gs(2))

## "" ya da neden verilemez
static func neden(g, q: Dictionary) -> String:
	if yeter(g, q):
		return ""
	return "önce kurulmalı" if q.b != "" else "%d %s daha gerek" % [gerek(q) - elde(g, q), g.RESN[q.r]]

static func karsila(g, q: Dictionary) -> bool:
	if not g.istek.l.has(q) or not yeter(g, q):
		return false
	if q.b == "":
		if q.r == "f":
			g.sofra_al(int(q.n))
		else:
			g.st[q.r] = int(g.st[q.r]) - int(q.n)
	g.istek.l.erase(q)
	g.istek.n = int(g.istek.n) + 1
	var yapi: bool = q.b != ""
	g.add_mood(5 if yapi else 4, 6)
	g.cult += 3.0 + 2.0 * int(g.age)
	var v = g.vil_by_id(int(q.v))
	var ad: String = "köylü" if v == null else v.name
	if v != null:
		g.think(v, "istek", 10, 14, "İsteğim karşılandı")
		g.vlog(v, "İsteği karşılandı: %s." % ne(g, q).to_lower())
		g.fx.append({"k": "sevinc", "x": v.x, "y": v.y, "t": -1.0})
	g.kp += 1
	g.toast.emit("%s %s isteği yerine geldi, köy sevindi. +1 bilgi." % [MAL[q.k].o if not yapi else "%s hazır." % ne(g, q), g.ek(ad, "in")], false)
	g.jobs_changed.emit()
	return true

static func _kus(g, q: Dictionary, koy: int, kendi: int) -> void:
	g.istek.l.erase(q)
	g.istek.red = int(g.istek.red) + 1
	var v = g.vil_by_id(int(q.v))
	if v != null:
		g.think(v, "istek", -kendi, 10, "İsteğime kulak asılmadı")
		g.vlog(v, "İsteği karşılanmadı: %s." % ne(g, q).to_lower())
	if g.diff > 0:
		g.add_mood(-koy, 5)

## oyuncu "Olmaz" dedi: açık söz, bekletmekten az üzer
static func geri(g, q: Dictionary) -> void:
	if not g.istek.l.has(q):
		return
	var v = g.vil_by_id(int(q.v))
	_kus(g, q, 2, 6)
	if v != null:
		g.toast.emit("%s boynunu büktü: bu kez olmadı." % v.name, false)

static func unut(g, q: Dictionary) -> void:
	var v = g.vil_by_id(int(q.v))
	_kus(g, q, 4 if g.diff == 1 else 6, 10)
	if v != null:
		g.say("%s boşuna bekledi: %s verilmedi. Köy buna içerledi." % [v.name, ne(g, q).to_lower()], true, v.x, v.y)
