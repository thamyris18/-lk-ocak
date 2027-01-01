extends Translation
## Oyunun yazıları kodda Türkçedir; ekrana çıkarken burada seçilen dile çevrilir.
## Gelen yazı bitmiş cümledir ("3 gün kaldı"): önce aynısı, sonra kalıbı ("%d gün kaldı") aranır,
## bulunmazsa parçalara bölünür (satır, " · ", cümle, ": ", virgül). Kurallar ve kayıtlar hep Türkçe kalır.
## Sözlükler: tools/dil/<dil>/*.txt -> tools/dil/paketle.py -> assets/dil/<dil>.br

const Kisi := preload("res://scripts/kisi.gd")
const DILLER := [
	["tr", "Türkçe"], ["en", "English"], ["de", "Deutsch"], ["fr", "Français"], ["es", "Español"],
	["pt", "Português"], ["it", "Italiano"], ["pl", "Polski"], ["ru", "Русский"], ["id", "Indonesia"],
	["ja", "日本語"], ["ko", "한국어"], ["zh", "中文"], ["ar", "العربية"],
]
const BITISIK := ["ja", "zh"]   # sözcükler arasında boşluk olmayan diller
const BUTCE := 250         # uzun ve bilinmeyen yazıda takılmasın
const EN_COK := 5000       # önbellek sınırı
const BUYUK_AD := ["de"]   # adların büyük harfle yazıldığı dil

static var o = null        # kurulu çevirici (Türkçede null)
static var sec := "tr"

var K := PackedStringArray()   # kaynak (kalıp)
var V := PackedStringArray()   # karşılığı
var tam := {}      # birebir yazı -> karşılık
var kal := {}      # katlanmış yazı -> sıra (küçük/büyük harf ayrımsız)
var soz := {}      # sözcük -> [kalıp sırası…]
var genel := []    # ayırt edici sözcüğü olmayan kalıplar
var rx := {}       # sıra -> derlenmiş kalıp
var yuva := {}     # sıra -> yuva numaraları (soldan sağa)
var sozl := {}     # sıra -> kalıbın bütün sözcükleri
var but := 0       # bir yazıya ayrılan deneme sayısı
var agir := {}     # sıra -> sabit harf sayısı
var bellek := {}
var adlar := {}
var eksik := {}    # çevrilemeyen parçalar (sınama için)
var izle := false

static func diller() -> Array:
	return DILLER.filter(func(d): return d[0] == "tr" or FileAccess.file_exists("res://assets/dil/%s.br" % d[0]))

## "" = telefonun dili
static func bul(ayar: String) -> String:
	var L := diller().map(func(d): return d[0])
	if ayar in L:
		return ayar
	var t := OS.get_locale_language()
	if t == "in":      # Android 14 ve öncesi Endonezceyi eski koduyla bildirir
		t = "id"
	return t if t in L else "en"

static func kur(dil: String) -> void:
	if o != null:
		TranslationServer.remove_translation(o)
		o = null
	sec = dil
	yazi_kur(dil)
	if dil != "tr":
		o = load("res://scripts/ceviri.gd").new()
		o.yukle(dil)
		o.locale = dil
		TranslationServer.add_translation(o)
	TranslationServer.set_locale(dil)

## dilin yazı tipi (yalnız o dilin harfleri; Latin harfleri motorun kendi yazısından)
static func yazi(dil: String) -> Font:
	var yol := "res://assets/yazi/%s.woff2" % dil
	return load(yol) if ResourceLoader.exists(yol) else null

static func yazi_kur(dil: String) -> void:
	var y := yazi(dil)
	var bas: Font = load("res://assets/yazi/baslik.ttf")
	var kalin := []
	if y != null:
		var k := FontVariation.new()   # başlıklar daha kalın
		k.base_font = y
		k.variation_embolden = 0.5
		kalin.append(k)
	bas.fallbacks = Array(kalin, TYPE_OBJECT, "Font", null)
	ThemeDB.fallback_font.fallbacks = Array([] if y == null or dil == "ru" else [y], TYPE_OBJECT, "Font", null)

## boşluksuz dilde satır her harften sonra bölünebilsin: araya görünmez bölme imi (motorun kendi kuralları 4 MB)
const BOLME := "\u200b"
const BASTA_OLMAZ := "、。，．！？：；」』）”’…・ーゃゅょっャュョッぁぃぅぇぉァィゥェォ々"
const SONDA_OLMAZ := "「『（“‘"
static func bol(s: String) -> String:
	var r := ""
	var o0 := 0
	for i in s.length():
		var c := s[i]
		var u := s.unicode_at(i)
		if c == " " and o0 > 0x2E7F and i + 1 < s.length() and s.unicode_at(i + 1) > 0x2E7F:
			continue   # iki parçadan kurulan yazıda sözcük arası boşluk kalmasın
		if o0 > 0x2E7F and (u > 0x2E7F or u < 0x80 and c != " " and c != "\n") and not c in BASTA_OLMAZ and not char(o0) in SONDA_OLMAZ:
			r += BOLME
		elif u > 0x2E7F and o0 > 0x20 and o0 < 0x2E80 and not c in BASTA_OLMAZ and not char(o0) in SONDA_OLMAZ + "(+-−%":
			r += BOLME
		r += c
		o0 = u
	return r

static func _ac(ad: String) -> PackedStringArray:
	var b := FileAccess.get_file_as_bytes("res://assets/dil/%s.br" % ad)
	return b.decompress_dynamic(-1, FileAccess.COMPRESSION_BROTLI).get_string_from_utf8().split("\n")

static func katla(s: String) -> String:
	return s.replace("İ", "i").to_lower().replace("ı", "i").replace(char(0x307), "")

func yukle(dil: String) -> void:
	K = _ac("tr")
	V = _ac(dil)
	izle = OS.has_environment("DIL_EKSIK")
	for a in Kisi.M + Kisi.F:
		adlar[katla(a)] = true
	var say := {}
	var L := {}
	for i in K.size():
		var k := K[i].replace("\\n", "\n")
		K[i] = k
		if V[i] == "":
			continue
		V[i] = V[i].replace("\\n", "\n")
		var y := _yuvalar(k)
		if y.is_empty():
			tam[k] = V[i]
			var f := katla(k)
			if not kal.has(f) or k.left(1) != k.left(1).to_lower():   # başı büyük yazılan yeğlenir
				kal[f] = i
			continue
		yuva[i] = y
		var w := _sozler(katla(k))
		L[i] = w
		sozl[i] = w
		var a := 0
		for c in k:
			if c.unicode_at(0) < 0xE000 and c != " ":
				a += 1
		agir[i] = a + 0.1 * y.filter(func(q): return q[1]).size()   # eşitse sayı isteyen kalıp önce
		for s in w:
			say[s] = int(say.get(s, 0)) + 1
	for i in L:
		var en := ""
		for s in L[i]:
			if en == "" or say[s] < say[en]:
				en = s
		if en == "":
			if _harf(K[i]):
				genel.append(i)
		else:
			if not soz.has(en):
				soz[en] = []
			soz[en].append(i)
	genel.sort_custom(func(a, b): return agir[a] > agir[b])

## kalıptaki yuvalar: [numara, sayı mı]
static func _yuvalar(k: String) -> Array:
	var r := []
	for c in k:
		var u := c.unicode_at(0)
		if u >= 0xE000 and u < 0xE200:
			r.append([u & 0xFF, u < 0xE100])
	return r

static func _sozler(k: String) -> Array:
	var r := []
	for s in k.replace("\n", " \n ").split(" ", false):
		var ok := _harf(s)
		for c in s:
			if c.unicode_at(0) >= 0xE000 and c.unicode_at(0) < 0xE200:
				ok = false
		if ok and not s in r:
			r.append(s)
	return r

static func _harf(s: String) -> bool:
	for c in s:
		var u := c.unicode_at(0)
		if (u >= 65 and u <= 90) or (u >= 97 and u <= 122) or (u >= 0xC0 and u < 0x2000 and u != 0xD7):
			return true
	return false

## kalıbın parçaları: [ilk sabit, yuva, sabit, yuva, …, son sabit]; yuva [numara, sayı mı]
func _kalip(i: int) -> Array:
	if rx.has(i):
		return rx[i]
	var r := []
	var l := ""
	for c in katla(K[i]):
		var u := c.unicode_at(0)
		if u >= 0xE000 and u < 0xE200:
			r.append(l)
			r.append([u & 0xFF, u < 0xE100])
			l = ""
		else:
			l += c
	r.append(l)
	rx[i] = r
	return r

## kalıbı yazıya oturtur: yuva numarası -> [baş, son]; oturmazsa boş (düzenli ifade çok yuvalı kalıpta saniyelerce arıyordu)
func _esle(f: String, i: int) -> Dictionary:
	var P := _kalip(i)
	if not f.begins_with(P[0]) or not f.ends_with(P[-1]) or f.length() < P[0].length() + P[-1].length():
		return {}
	var yer := {}
	for k in [true, false]:   # önce yuvada cümle sınırı olmayan yerleşim
		tek_c = k
		geri = 40
		yer.clear()
		if _esle2(f, P, 1, P[0].length(), yer):
			return yer
		if not k or not _sinir(f):
			break
	return {}

var tek_c := false
static func _sinir(h: String) -> bool:
	return ". " in h or "! " in h or " · " in h

func yuva_n(i: int) -> int:
	var t := {}
	for y in yuva[i]:
		t[y[0]] = 1
	return t.size()

var geri := 0
var sayi := RegEx.create_from_string("^[-−]?[0-9]+(?:[.,][0-9]+)?(?: › %?[0-9]+)?$")

func _esle2(f: String, P: Array, k: int, bas: int, yer: Dictionary) -> bool:
	var y: Array = P[k]
	var l: String = P[k + 1]
	var son: bool = k + 2 >= P.size()
	var p := f.length() - l.length() if son else (f.find(l, bas) if l != "" else bas)
	if l == "" and y[1] and not son:   # bitişik sayı: bütün rakamlar
		while p < f.length() and f[p] in "0123456789-−":
			p += 1
	while p >= bas and geri > 0:
		geri -= 1
		var h := f.substr(bas, p - bas)
		if y[1] and (p == bas or h.length() > 24 or sayi.search(h) == null):
			if l != "" and not son and p - bas > 24:
				return false
		elif tek_c and not y[1] and _sinir(h):
			pass
		elif not yer.has(y[0]) or f.substr(yer[y[0]][0], yer[y[0]][1] - yer[y[0]][0]) == h:
			var ilk: bool = not yer.has(y[0])
			if ilk:
				yer[y[0]] = [bas, p]
			if son or _esle2(f, P, k + 2, p + l.length(), yer):
				return true
			if ilk:
				yer.erase(y[0])
		if son:
			return false
		if l == "":
			p += 1
			if p > f.length():
				return false
		else:
			p = f.find(l, p + 1)
	return false

func _get_message(src: StringName, _ctx: StringName) -> StringName:
	var s := str(src)
	if s == "" or not _harf(s):
		return &""
	but = BUTCE
	var r := _cev(s, 0)
	if izle and r[1] > 0:
		eksik[s] = r[0]
	if locale == "ar" and r[1] == 0:
		return StringName(_sagdan(r[0]))
	return StringName(bol(r[0]) if locale in BITISIK else r[0])

## Latin harfli adla başlayan Arapça satır da sağdan sola dizilsin (yoksa nokta ve ad yanlış uca gider)
static func _sagdan(s: String) -> String:
	var L := s.split("\n")
	for i in L.size():
		for c in L[i]:
			var u := c.unicode_at(0)
			if u >= 0x0600 and u < 0x0700:
				break
			if u >= 0x41 and u != 0xD7 and u < 0x0250:
				if _arap(L[i]):
					L[i] = "\u200F" + L[i]
				break
	return "\n".join(L)

static func _arap(s: String) -> bool:
	for c in s:
		if c.unicode_at(0) >= 0x0620 and c.unicode_at(0) < 0x0650:
			return true
	return false

## çeviri: [yazı, çevrilemeyen harf sayısı]
func _cev(s: String, d: int) -> Array:
	var b = bellek.get(s)
	if b != null:
		return b
	var r := _cev2(s, d)
	if bellek.size() > EN_COK:
		bellek.clear()
	bellek[s] = r
	return r

## oyuncunun koyduğu adlar: sözlükte olsalar da çevrilmez ("Can" İngilizcede "health" oluyordu)
static var ozel := {}
static func adlari_tani(g) -> void:
	ozel.clear()
	for v in g.vil + g.uzaktakiler():
		var a := str(v.get("name", ""))
		if not (a in g.Kisi.M or a in g.Kisi.F):
			ozel[a] = true
	for a in [g.ad] + g.imece.koy.map(func(q): return q.ad):
		if not str(a) in g.Oyku.ADLAR:
			ozel[str(a)] = true
	for d in g.dogs:
		if not str(d.get("nm", "")) in ["", "Duman", "Toprak"]:
			ozel[str(d.nm)] = true
	if o != null:
		o.bellek.clear()

func _cev2(s: String, d: int) -> Array:
	if ozel.has(s):
		return [s, 0]
	if tam.has(s):
		return [tam[s], 0]
	if not _harf(s):
		return [s, 0]
	# baştaki ve sondaki boşluk
	var t := s.strip_edges()
	if t != s:
		var a := s.find(t)
		var q := _cev(t, d)
		var ard := s.substr(a + t.length())
		return [s.left(a) + (q[0].strip_edges(false) if ard.begins_with(" ") else q[0]) + ard, q[1]]
	# çok satırlı yazı satır satır, her satırın deneme payı ayrı (baştaki "Gün 12" ya da madde imi bütün yazıyı bölmesin)
	var satirli := []
	if d == 0 and "\n" in s:
		var r := PackedStringArray()
		var top := 0
		for l in s.split("\n"):
			but = BUTCE
			var q := _cev(l, 1)
			r.append(q[0])
			top += q[1]
		satirli = ["\n".join(r), top]
		if top == 0:
			return satirli
		but = BUTCE
	for on in ["• ", "· ", "— "] if satirli.is_empty() else []:   # madde imi
		if s.begins_with(on) and s.length() > on.length() + 1:
			var q := _cev(s.substr(on.length()), d)
			return [on + q[0], q[1]]
	if s.begins_with("(") and s.ends_with(")") and s.length() > 3:
		var q := _cev(s.substr(1, s.length() - 2), d)
		return ["(" + q[0] + ")", q[1]]
	if satirli.is_empty() and s.begins_with("Gün "):   # "Gün 12: …", "Gün 12 · …": gün ayrı çevrilir, kalıba karışmasın
		for ay in [": ", " · "]:
			var p := s.find(ay)
			if p > 4 and s.substr(4, p - 4).is_valid_int() and p + ay.length() < s.length():
				var a := _cev(s.left(p), d + 1)
				var b := _cev(s.substr(p + ay.length()), d + 1)
				if a[1] == 0:
					return [a[0] + _ara(ay) + b[0], b[1]]
	var f := katla(s)
	if kal.has(f):
		var i: int = kal[f]
		return [_harfle(V[i], s, K[i]), 0]
	if adlar.has(f):
		return [s, 0]
	var ham := _say(s)
	var en := [s, maxi(ham, 1)]   # içinde yalnız ad görünse de kalıplar denenir ("toprak %91": Toprak ad da olur)
	if not satirli.is_empty() and satirli[1] < en[1]:
		en = satirli
	but -= 1
	if d > 6 or but < 0:
		return [s, 0] if ham == 0 else _sozcuk(s, d)
	var en_a := 0
	# kalıplar: sabit harfi çok olan önce
	var A := []
	var W := {}
	for w in f.replace("\n", " \n ").split(" ", false):
		W[w] = true
	for w in W:
		for i: int in soz.get(w, []):
			var uyar := true
			for x in sozl[i]:   # kalıbın bütün sözcükleri yazıda olmalı
				if not W.has(x):
					uyar = false
					break
			if uyar:
				A.append(i)
	if A.size() > 1:
		A.sort_custom(func(a, b): return agir[a] > agir[b])
	for liste in [A, genel]:
		for i: int in liste:
			var m := _esle(f, i)
			if m.is_empty():
				continue
			var par := {}
			var top := 0
			var asti := 0
			for y in yuva[i]:
				var h := s.substr(m[y[0]][0], m[y[0]][1] - m[y[0]][0])
				if y[1] or h == "":
					par[y[0]] = h
				else:
					var q := _yuva(h, d + 1)
					par[y[0]] = q[0]
					top += q[1]
					if _sinir(h):   # cümle sınırını aşan yuva: önce cümle cümle denensin
						asti = 1
				if top > en[1]:
					break
			if top + asti < en[1] + en_a and top <= en[1] and par.size() == yuva_n(i):
				en = [_harfle(_doldur(V[i], par), s, K[i]), top]
				en_a = asti
				if top + asti == 0:
					return en
	# tırnak içi ayrı cümledir
	var tb := s.find("“")
	var ts := s.find("”", tb)
	if tb >= 0 and ts > tb and (tb > 0 or ts < s.length() - 1):
		var a := _cev(s.left(tb), d + 1)
		var b := _cev(s.substr(tb + 1, ts - tb - 1), d + 1)
		var c := _cev(s.substr(ts + 1), d + 1)
		if a[1] + b[1] + c[1] < en[1]:
			en = [a[0] + "“" + b[0] + "”" + c[0], a[1] + b[1] + c[1]]
		if en[1] == 0:
			return en
	# sondaki nokta sözlükte olmayabilir
	if s.right(1) in ".!?…:" and s.length() > 2:
		var q := _cev(s.left(-1), d + 1)
		if q[1] < en[1]:
			en = [q[0] + (NOKTA.get(s.right(1), s.right(1)) if locale in BITISIK else s.right(1)), q[1]]
			if q[1] == 0:
				return en
	# parçalara böl
	for ay in ["\n", " · ", ". ", "! ", "? ", ": ", "; ", ", ", " (", " + ", " ve ", " › "]:
		var p := s.find(ay)
		if p <= 0 or p + ay.length() >= s.length():
			continue
		var kes: int = p + (1 if ay in [". ", "! ", "? "] else 0)
		var sol := _cev(s.left(kes), d + 1)
		var sag: Array
		if ay == " (" and s.ends_with(")"):
			sag = _cev(s.substr(p + 2, s.length() - p - 3), d + 1)
			sag = [sag[0] + ")", sag[1]]
		else:
			sag = _cev(s.substr(p + ay.length()), d + 1)
		if sol[1] + sag[1] < en[1] + en_a:
			en_a = 0
			en = [sol[0] + _ara(ay) + sag[0], sol[1] + sag[1]]
			if en[1] == 0:
				return en
	if en[1] > 0:
		var q := _sozcuk(s, d)
		if q[1] < en[1]:
			return q
	if ham == 0 and en[1] == 1:
		en[1] = 0
	return en

const NOKTA := {".": "。", "!": "！", "?": "？", ":": ": "}

## son çare: soldan sağa, bilinen en uzun söz öbeği
func _sozcuk(s: String, d: int) -> Array:
	var P := s.split(" ")
	var r := []
	var top := 0
	var i := 0
	while i < P.size():
		var n := mini(5, P.size() - i)
		while n > 0:
			var t := " ".join(P.slice(i, i + n))
			var c := t.rstrip(".,!?:;")
			if c == "" or not _harf(c) or adlar.has(katla(c)):
				r.append(t)
				break
			if (n < P.size() or d > 0) and (tam.has(c) or kal.has(katla(c))):
				r.append(_cev(c, d + 1)[0] + t.substr(c.length()))
				break
			n -= 1
		if n == 0:
			r.append(P[i])
			top += _say(P[i])
			n = 1
		i += n
	return [" ".join(r), top]

func _ara(ay: String) -> String:
	if locale in BITISIK and ay in [". ", "! ", "? "]:
		return ""
	if ay == " ve ":
		return " " + str(tam.get("ve", "ve")) + " "
	return ay.right(1) if ay in [". ", "! ", "? "] else ay

## yuvadaki söz: özel adın Türkçe eki atılır
func _yuva(h: String, d: int) -> Array:
	var p := h.rfind("'")
	if p > 0 and h.length() - p <= 6 and not " " in h.substr(p):
		var q := _cev(h.left(p), d)
		if q[1] == 0:
			return q
	return _cev(h, d)

func _say(s: String) -> int:
	var n := 0
	for w in s.split(" ", false):
		var t: String = w.lstrip("(“\"‘«").rstrip(".,!?:;)”\"’»")
		var p := t.find("'")
		if not _harf(t) or adlar.has(katla(t)) or (p > 0 and adlar.has(katla(t.left(p)))):
			continue
		n += t.length()
	return n

## kaynağın küçük/büyük harfi değişmişse karşılığınki de değişir
func _harfle(v: String, s: String, k: String) -> String:
	var a := s.left(1)
	var b := k.left(1)
	if v == "" or a == b or b.unicode_at(0) >= 0xE000 and b.unicode_at(0) < 0xE200:
		return v
	if a == a.to_upper() and b != b.to_upper():
		return v.left(1).to_upper() + v.substr(1)
	if a == a.to_lower() and b != b.to_lower() and not locale in BUYUK_AD:
		var bas := false   # "Middle Stone Age" gibi adlar olduğu gibi kalır
		var L := v.split(" ", false)
		for i in range(1, L.size()):
			var c := L[i].left(1)
			if c != c.to_lower():
				bas = true
		if not bas:
			return v.left(1).to_lower() + v.substr(1)
	return v

## {1} yuvaları ve {1:gün|günler} sayı biçimleri
func _doldur(v: String, par: Dictionary) -> String:
	var r := ""
	var i := 0
	while true:
		var p := v.find("{", i)
		if p < 0:
			return r + v.substr(i)
		var q := v.find("}", p)
		r += v.substr(i, p - i)
		var ic := v.substr(p + 1, q - p - 1)
		var c := ic.find(":")
		if c < 0:
			var x := str(par.get(int(ic), ""))
			if " › %" in x:   # "24 › %32": yüzde işaretinin yeri dile göre
				x = x.replace(" › %", "% › " if v.substr(q + 1, 1) == "%" else (" % › " if v.substr(q + 1).strip_edges().begins_with("%") else " › %"))
			r += x
		else:
			var B := ic.substr(c + 1).split("|")
			r += B[mini(_cogul(str(par.get(int(ic.left(c)), ""))), B.size() - 1)]
		i = q + 1
	return r

func _cogul(x: String) -> int:
	var t := x.replace(" ", "")
	if not t.is_valid_int():
		return 9
	var n := absi(int(t))
	match locale:
		"ru":
			if n % 10 == 1 and n % 100 != 11:
				return 0
			return 1 if n % 10 in [2, 3, 4] and not n % 100 in [12, 13, 14] else 2
		"pl":
			if n == 1:
				return 0
			return 1 if n % 10 in [2, 3, 4] and not n % 100 in [12, 13, 14] else 2
		"fr", "pt":
			return 0 if n < 2 else 1
		"ar":
			if n < 3:
				return mini(n, 2)   # 0, 1, 2 için ayrı biçim
			return 3 if n % 100 >= 3 and n % 100 <= 10 else 4
	return 0 if n == 1 else 1
