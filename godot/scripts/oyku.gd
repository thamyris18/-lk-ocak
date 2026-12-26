## Köyün öyküsü: kuruluştan bugüne önemli anlar. g.oyku = [[gün, tür, metin], …] (kayda girer).
## Yeni an: Game.Oyku.yaz(g, tür, metin). "ilk …" bilgileri gain_kp'den kendiliğinden gelir.
## Olay günlüğü (elog) son 160 bildirimi tutar; bu ise bütün oyunu, yalnız büyük anlarla.

const COK := 260     # en çok satır: dolunca önce küçük anlar (ilk, yıl) düşer
const SIMGE := {"kurulus": "b_fire", "cag": "b_menhir", "reis": "ic_people", "olum": "b_grave", "yil": "ik_takvim", "ilk": "ik_kp", "savas": "ik_yay", "zor": "im_unlem", "olay": "im_rozet", "saga": "ik_hikaye", "zafer": "b_anit", "gok": "ic_happy", "nufus": "ic_people", "dugun": "ic_happy"}
const ADLAR := ["Kızıl Kaya", "Boz Kartal", "Gökırmak", "Kara Meşe", "Taş Ocak", "Ulu Çınar", "Sarı Vadi", "Yaban Kazı", "Kuzey Işığı", "Alaca Dağ", "Göçmen Turna", "Eski Pınar", "Yedi Kamış", "Akça Tepe"]   # köy adı önerileri (komşu kabile adlarıyla çakışmaz)
const KUCUK := ["ilk", "yil"]

static func yaz(g, tur: String, metin: String) -> void:
	g.oyku.append([g.day, tur, metin])
	if g.oyku.size() > COK:
		for k in range(1, g.oyku.size() - 20):
			if g.oyku[k][1] in KUCUK:
				g.oyku.remove_at(k)
				return
		g.oyku.remove_at(1)   # ilk satır (kuruluş) kalır

## yeni kabile
static func basla(g) -> void:
	g.oyku = []
	g.oyku_o = 0
	yaz(g, "kurulus", "%d kişi ilk ateşi yaktı." % g.vil.size())

static func bilgi(g, why: String) -> void:
	if why.begins_with("ilk "):
		yaz(g, "ilk", why.substr(0, 1).to_upper().replace("I", "İ") + why.substr(1) + ".")
	elif why.begins_with("nüfus "):
		yaz(g, "nufus", "Köy %s kişi oldu." % why.get_slice(" ", 1))

static func yil(g) -> void:
	var o: int = int(g.stats.get("deaths", 0))
	var k: int = o - int(g.oyku_o)
	g.oyku_o = o
	yaz(g, "yil", "%d. kış geride kaldı: %d kişi%s." % [g.day / (g.SDAYS * 4), g.vil.size(), ", %d kayıp" % k if k > 0 else ", kayıp yok"])

## öyküsü tutulmamış eski kayıt: bilinenlerden kurulur
static func eski_kayit(g) -> void:
	g.oyku = [[0, "kurulus", "Kabile ilk ateşini yaktı."]]
	g.oyku_o = int(g.stats.get("deaths", 0))
	for c in g.chiefs:
		g.oyku.append([int(c.d0), "reis", "%s reis oldu." % c.n])
		if int(c.d1) >= 0:
			g.oyku.append([int(c.d1), "olum", "Reis %s öldü." % c.n])
	for b in g.saga.get("book", []):
		g.oyku.append([int(b[0]), "saga", "%s: %s" % [b[1], b[2]]])
	g.oyku.sort_custom(func(a, b): return a[0] < b[0])
	if g.day > 0:
		yaz(g, "cag", "%s, %d kişi. Öykü bundan sonra gün gün yazılıyor." % [g.AGES[g.age], g.vil.size()])

static func yukle(g, a) -> void:
	g.oyku = []
	if a is Array:
		for e in a:
			if e is Array and e.size() == 3:
				g.oyku.append([int(e[0]), str(e[1]), str(e[2])])
	if g.oyku.is_empty():
		eski_kayit(g)

static func zaman(g, gun: int) -> String:
	return "%d. yıl, %s" % [gun / (g.SDAYS * 4) + 1, str(g.SEASONS[(gun / g.SDAYS) % 4]).to_lower()]

## panoya kopyalanan düz metin
static func metin(g, hepsi: bool) -> String:
	var s := "%s · %d gün\n" % [g.kabile(), g.day + 1]
	for e in g.oyku:
		if hepsi or not e[1] in KUCUK:
			s += "\n%s: %s" % [zaman(g, e[0]), e[2]]
	return s + "\n\nStone Age Village"
