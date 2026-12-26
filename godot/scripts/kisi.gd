extends RefCounted
## Köylünün adı, görünüşü ve yaşı: kim doğar, kim gelir, nasıl yaşlanır. Bütün işlevler durağan, `g` = Game.

const COCUKLUK := 1.0     # çocukluk kaç oyun yılı sürer (14 yaşına dek; 30 dakika); büyüdükçe boyu uzar, yarısından sonra yardım eder
const AK := {"m": [2, 11], "f": [2, 6, 7, 12]}   # ak saçlı görünüşler: yalnız yaşlılar
const AK_YAS := 50.0
const AGARMA := 46.0      # saç bu yaşta ağarmaya başlar, 58'de bembeyazdır

static func ak(v: Dictionary) -> float:
	return clampf((float(v.age) - AGARMA) / 12.0, 0.0, 1.0)

# Doğadan ve eski Türkçeden adlar. İlk otuzun sırası değişmesin: eski kayıtlar cinsiyeti buradan bulur.
const M := ["Arka", "Tuna", "Ulu", "Kayhan", "Bora", "Sungur", "Altay", "Toygar", "Börü", "Aras", "Tolun", "Oruç", "Batu", "Kartal", "Alp",
	"Yener", "Atlas", "Kopuz", "Tarkan", "Oğuz", "Tekin", "Ertuğ", "Bilgin", "Ozan", "Tamay", "Erk", "Yalın", "Kür", "Tuncay", "Aybars",
	"Akay", "Alkan", "Altan", "Arık", "Aslan", "Atay", "Ayaz", "Barlas", "Bars", "Bayır", "Berk", "Boran", "Bozkır", "Buğra", "Çağan",
	"Çağrı", "Çakır", "Çetin", "Çınar", "Coşkun", "Dağhan", "Doğan", "Doruk", "Duman", "Ediz", "Ege", "Eren", "Ergin", "Ersin", "Evren",
	"Fırat", "Gökalp", "Gökay", "Göktuğ", "Günhan", "Ilgaz", "İlbey", "İlker", "İlter", "Kağan", "Kayra", "Koray", "Korkut", "Köksal", "Kutay",
	"Kutlu", "Meriç", "Mete", "Okan", "Onat", "Orhun", "Önder", "Pamir", "Poyraz", "Rüzgar", "Sarp", "Soner", "Şahin", "Şimşek", "Taner",
	"Taşkın", "Taylan", "Tayfun", "Toprak", "Tümer", "Turan", "Turgay", "Türker", "Uçar", "Ufuk", "Uğur", "Uluç", "Ural", "Utku", "Ülgen",
	"Vural", "Yağız", "Yaman", "Yavuz", "Yıldırım", "Yiğit", "Yücel"]
const F := ["Ayla", "Yaren", "Ilgın", "Gökçe", "Elçin", "Suna", "Ece", "Nehir", "Umay", "Dolun", "Çağa", "Asena", "Tomris", "Alara", "Aysu",
	"Bengisu", "Çiçek", "Duru", "Işıl", "Sera", "Tansu", "Yeşim", "Yıldız", "Ilkın", "Börte", "Ülker", "Aybike", "Defne", "Eda", "Gülay",
	"Ada", "Akça", "Alev", "Alçin", "Almıla", "Ayça", "Aycan", "Aydan", "Aylin", "Aysel", "Bahar", "Başak", "Bengi", "Beste", "Burçak",
	"Burçin", "Cansu", "Ceren", "Ceylan", "Çağla", "Çiğdem", "Çise", "Damla", "Deniz", "Derya", "Dilek", "Doğa", "Duygu", "Ebru", "Ekin",
	"Ela", "Elvan", "Esin", "Eylül", "Filiz", "Fulya", "Gelincik", "Gonca", "Göksu", "Gözde", "Gülin", "Günay", "Güneş", "Hazan", "Irmak",
	"İdil", "İlay", "İnci", "Kardelen", "Kumru", "Kumsal", "Lale", "Mavi", "Menekşe", "Mercan", "Nergis", "Nilgün", "Nilüfer", "Olca", "Oya",
	"Öykü", "Özge", "Pervin", "Pelin", "Pınar", "Selen", "Selin", "Serap", "Sezen", "Sıla", "Simay", "Sonay", "Sümbül", "Şelale", "Tülin",
	"Turna", "Yaprak", "Yasemin", "Yonca", "Zambak"]
const LAKAP := ["Küçük", "Uzun", "Sarı", "Kara", "Ak", "Genç"]

## yeni ad: önce bu köyde hiç duyulmamış, sonra yaşayanlardan kimsenin taşımadığı; o da yoksa lakaplı
static func ad(g, liste: Array, bas: int) -> String:
	var yas := {}
	for o in g.vil:
		yas[o.name] = 1
	if g.exped != null:
		for o in g.exped.get("m", []):
			yas[str(o.get("name", ""))] = 1
	var iki := ""
	for k in liste.size():
		var n: String = liste[(bas + k) % liste.size()]
		if yas.has(n):
			continue
		if not g.ad_k.has(n):
			g.ad_k[n] = 1
			return n
		if iki == "":
			iki = n
	if iki != "":
		return iki
	for l in LAKAP:
		for k in liste.size():
			var n2: String = l + " " + liste[(bas + k) % liste.size()]
			if not yas.has(n2):
				return n2
	return liste[bas % liste.size()]

## eski kayıtta adaşlar: köye önce gelen adını korur, sonrakiler yeni ad alır (günlüğüne yazılır)
static func adas(g) -> void:
	var alinan := {}
	if g.exped != null:
		for o in g.exped.get("m", []):
			alinan[str(o.get("name", ""))] = 1
	var l: Array = g.vil.duplicate()
	l.sort_custom(func(a, b): return int(a.id) < int(b.id))
	for v in l:
		if alinan.has(v.name):
			g.ad_ver(v, ad(g, F if v.sx == "f" else M, randi() % 90))
		alinan[v.name] = 1

## görünüş: ak saçlılar yalnız yaşlılara, ötekiler gençlere
static func gorunus(sx: String, yas: float, n: int) -> int:
	if yas >= AK_YAS:
		return AK[sx][randi() % AK[sx].size()]
	var k := randi() % n
	while k in AK[sx]:
		k = (k + 1) % n
	return k

## kartlarda yazan yaş: çocuğunki büyümesinden
static func yas(v: Dictionary) -> int:
	return int(float(v.grow) * 14.0) if v.child else int(v.age)

## büyümesine kaç gün var
static func buyume(g, v: Dictionary) -> int:
	return ceili((1.0 - float(v.grow)) * g.SDAYS * 4 * COCUKLUK)

## dışarıdan gelen: çoğu genç, arada orta yaşlı ve yaşlı da olur. cocuk: ailenin büyük çocuğu
static func gelen(g, x: float, y: float, cocuk := false) -> Dictionary:
	var v: Dictionary = g.add_vil(x, y, cocuk)
	if cocuk:
		v.grow = 0.3 + randf() * 0.5
		return v
	var r := randf()
	if r < 0.1:
		yaslandir(g, v, 55.0 + randf() * 6.0)
	elif r < 0.38:
		v.age = 34.0 + randf() * 14.0
	return v

## yaşlı biri: ak saçlı, bir işin ustası (gençlere öğretir), ağır işe gitmez
static func yaslandir(g, v: Dictionary, y: float) -> void:
	v.age = y
	v.ol = true
	v.lk = gorunus(v.sx, y, g.LOOKS)
	for k in ["gather", "pottery"] if randf() < 0.5 else ["heal", "craft"]:
		v.xp[k] = maxi(int(v.xp.get(k, 0)), 40)
