extends RefCounted
## "Kazanmanın üç yolu": ilk çağ geçişinde (serbest oyun) bir kez kart olarak açılır (ui.show_yollar), sonra Kabile › Durum'dan.
## g.stats.yol: 0 gösterilecek, 1 görüldü (kayda girer; eski kayıtlarda yoktur, kart kendiliğinden çıkmaz)

static func cag(g) -> void:
	if g.age == 1 and g.scen == "" and not g.won and not g.stats.has("yol"):
		g.stats.yol = 0

static func bekliyor(g) -> bool:
	return int(g.stats.get("yol", 1)) == 0

static func var_mi(g) -> bool:
	return g.scen == "" and g.age >= 1

static func bin(n: int) -> String:
	return "%d %03d" % [n / 1000, n % 1000] if n >= 1000 else str(n)

## üç yol: {b: resmi çizilen bina, ad, d: tek cümle, o: 0–1 ilerleme, s: ilerleme yazısı}
static func yollar(g) -> Array:
	var c: Dictionary = g.BD.anit.cost
	var dikildi: bool = g.count("anit") > 0
	var kk: int = g.kultur_kalan()
	var up: Array = g.union_prog()
	var bk: int = g.birlik_kalan()
	var kult: bool = int(g.stats.get("cwin", 0)) == 1
	var birl: bool = int(g.stats.get("uwin", 0)) == 1
	return [
		{"b": "anit", "ad": "Miras", "d": "Taş anıtı dik: %d odun, %d taş, %d tunç külçe." % [c.w, c.s, c.tn],
			"o": 1.0 if dikildi else 0.0, "s": "Dikildi" if dikildi else ("Şimdi dikebilirsin" if g.age >= 4 else "Tunç Çağı'nda açılır")},
		{"b": "totem", "ad": "Kültür", "d": "%s kültür biriktir: tören yap, totem ve dikili taş kur." % bin(g.CULT_WIN),
			"o": 1.0 if kult else clampf(g.cult / g.CULT_WIN, 0.0, 1.0), "s": "Tamamlandı" if kult else "%s / %s%s" % [bin(int(g.cult)), bin(g.CULT_WIN), ("\nbu hızla %s gün" % bin(kk)) if kk > 0 else ""]},
		{"b": "market", "ad": "Birlik", "d": "Bütün komşularla müttefik ol, bir yıl koru.",
			"o": 1.0 if birl else clampf(float(up[0]) / up[1], 0.0, 1.0), "s": "Tamamlandı" if birl else (("%d gün kaldı" % bk) if bk >= 0 else "%d / %d müttefik" % [mini(up[0], up[1]), up[1]])}]

static func not_yazi(g) -> String:
	return "Biri yeter. " + ("Üçü de Tunç Çağı'nda tamamlanır; kültüre ve komşularına şimdiden başlayabilirsin." if g.age < 4 else "Hangisi köyüne uygunsa ona yüklen.")
