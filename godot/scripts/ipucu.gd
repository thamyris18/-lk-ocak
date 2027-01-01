extends RefCounted
## Kısa ipuçları ve "Nasıl yapılır" penceresi. Üretim zincirlerini simgelerle anlatır: mal › bina › mal.
## Her ipucu bir kez, sırası gelince (buluş öğrenilince ya da konu ilk kez ortaya çıkınca) üst ortada görünür; okunan
## meta.ipucu içinde tutulur (oyunlar arası). Öğreticinin son adımında ve sonrasında çalışır. Ayarlar › İpuçları kapatır.
## Yeni zincir: L'ye satır. h: adımlar ("bina:ogut" yapı, "is:hunt" iş simgesi, öbürleri Stil.KAYNAK malı; ek ad için [adım, ad]).
## tech: gereken buluş; kat: İnşa sekmesi; hz: `hazir` içinde özel koşul.

const Stil := preload("res://scripts/stil.gd")
const L := {
	"odun": {"n": "Yakacak", "h": ["w", "bina:odunluk", "yk", ["bina:fire", "Ocak"]], "kat": "koy", "hz": true,
		"d": "Ocakta düz odun yanmaz. Odunlukta baltacı odunu yarar: 1 odun 2 yakacak olur. Yemek ve kış ısısı yakacak ister."},
	"deri": {"n": "Deri ve giysi", "h": ["hd", "bina:gergi", "h", "bina:tailor", "c"], "kat": "zan", "tech": "deri",
		"d": "Avdan ham deri gelir. Önce Deri germe yerinde işlenir, sonra Dikimevinde giysi olur. Giysisiz köylü kışın üşür."},
	"et": {"n": "Kuru et", "h": ["et", "bina:rack", "ke"], "kat": "yiy", "tech": "kurutma",
		"d": "Çiğ et ve balık çabuk kokar. Çardakta kurutulursa hiç bozulmaz, kışa saklanır."},
	"ot": {"n": "Şifa", "h": [["ot", "Yabani ot"], "bina:otcu", ["ot", "Kuru ot"], "bina:healer"], "kat": "zan", "tech": "otlar",
		"d": "Otçu otları toplayıp kurutur, şifacı hastayı otla kesin iyileştirir. Kışın ot yetişmez: önceden topla."},
	"sepet": {"n": "Balık", "h": [["bina:fish", "Balıkçı kulübesi"], ["bina:sepet", "Sepet"], ["et", "Balık"]], "kat": "yiy", "hz": true,
		"d": "Çok tutulan suda balık azalır, birkaç gün dinlenince çoğalır. Kıyıya konan sepet kendi dolar, boştaki biri boşaltır."},
	"yemis": {"n": "Fındık ve mantar", "h": [["=fn_dolu", "Sonbahar"], ["is:gather", "Toplayıcı"], ["fi", "Fındık"], ["bina:fire", "Kış sofrası"]], "kat": "yiy", "hz": true,
		"d": "Sonbaharda toplayıcılar fındık ve mantar getirir. Mantar hemen yenir; fındık hiç bozulmaz, kışın sofraya gelir."},
	"alet": {"n": "Alet ve silah", "h": [["b", "Kemik, odun"], "bina:workshop", ["t", "Alet"]], "kat": "zan", "tech": "kemik",
		"d": "Aletler bütün işleri hızlandırır, eskidikçe yenisi yapılır. Avcı ve bekçiler silahını da atölyeden alır."},
	"ekmek": {"n": "Ekmek", "h": ["ta", "bina:ogut", "un", "bina:firin", ["=ik_ekmek", "Ekmek"]], "kat": "yiy", "tech": "ekmek",
		"d": "Tarladan tahıl gelir, Öğütme taşında un, Fırında ekmek olur. 4 tahıldan 6 yiyecek çıkar. İki bina da gerekir."},
	"agil": {"n": "Ağıl", "h": [["sm", "Saman"], "bina:pen", ["f", "Süt, et"], "yu"], "kat": "yiy", "tech": "evcil",
		"d": "Çoban keçi ve koyunu ağıla getirir, her gün sağar ve kırkar. Kışın saman yerler, saman tahıl hasadından kalır. Çevresine çit çek."},
	"ok": {"n": "Kule oku", "h": [["w", "Odun, kemik"], "bina:workshop", "ok", "bina:tower"], "kat": "sav", "tech": "yay",
		"d": "Kuledeki bekçinin oku sayılıdır. Ok atölyede yapılır, kuleye taşınır. Oku biten kulede \"!\" çıkar."},
	"kislik": {"n": "Kışlık", "h": [["yu", "Yün ya da deri"], "bina:tailor", "kc"], "kat": "zan", "tech": "kislik",
		"d": "Dikişçi 2 yünden ya da 3 deriden kışlık diker. Giyen sert kışta da üşümez, karda yavaşlamaz."},
	"kumas": {"n": "Kumaş", "h": [["@to_keten", "Keten, pamuk"], "li", "bina:tezgah", "km", "bina:tailor", "c"], "kat": "zan", "tech": "dokuma",
		"d": "Keten ya da pamuk ek (tohumu tüccarda). Lifi Dokuma tezgâhında kumaş, Dikimevinde giysi olur; deri savaşçılara kalır."},
	"okuz": {"n": "Öküzlü saban", "h": [["=bison_graze", "Bizon"], "bina:pen", ["=ik_saban", "Saban"], ["ta", "Bol tahıl"]], "kat": "yiy", "tech": "saban",
		"d": "Saban hasadı artırır. Ağılda yer varsa çoban bir bizon alıştırır; saban öküzle çekilince artış iki katına çıkar."},
	"bakir": {"n": "Bakır", "h": ["cu", "bina:dokum", "bk", "bina:workshop", ["=ik_miz2", "Bakır uç"]], "kat": "zan", "tech": "bakir",
		"d": "Cevheri taşçılar bulunan yataktan kazar, tüccar da satar. Döküm ocağı 1 cevher ve 2 yakacaktan 3 külçe çıkarır; uçlar ve zırh külçe ister."},
	"pazar": {"n": "Ticaret", "h": ["bina:market", ["is:", "Komşular"], ["=horse_graze", "Kervan"]], "kat": "zan", "tech": "ticaret",
		"d": "Önce Pazar yeri kur. Sonra Kabile › Komşular'dan dost bir köyle ticaret yolu aç: kervanlar düzenli mal getirir."},
	"tunc": {"n": "Tunç", "h": [["cu", "Bakır cevheri"], "sn", "bina:dokum", "tn", "bina:workshop", ["=ik_miz3", "Tunç uç"]], "kat": "zan", "tech": "tunc",
		"d": "Döküm ocağı bakırla kalayı birlikte eritir. Kalay tüccardan, tüccar komşudan ve seferden gelir."},
	"yigin": {"n": "Yerdeki mallar", "h": [["is:hunt", "Av, yıkıntı"], ["=yg_mal", "Yığın"], "bina:store"], "kat": "koy", "hz": true,
		"d": "Mallar yerde yığın kalır, boştaki köylüler ve avcılar depoya taşır. Depo doluysa yerde bekler, et iki günde kokar: yeni depo kur."},
}
const SURE := 25.0     # okunmazsa kendi kapanır (saniye)
const ARA := 40.0      # iki ipucu arası (saniye)

static func hazir(g, k: String) -> bool:
	match k:
		"odun": return g.day >= g.gs(2) and g.count("odunluk") == 0
		"sepet": return g.count("fish") > 0 and g.count("sepet") == 0 and g.Bal.ortalama(g) >= g.Bal.RAHAT
		"yemis": return g.season() == 2
		"yigin": return g.yig.size() >= 2 and (g.day >= g.gs(8) or not g.Yig.dolu(g).is_empty())
	return g.tech.has(L[k].get("tech", ""))

## zincirdeki binalardan kurulmamış olanlar
static func eksik(g, k: String) -> Array:
	var o := []
	for a in L[k].h:
		var ad: String = a[0] if a is Array else a
		if ad.begins_with("bina:") and g.count(ad.substr(5)) == 0:
			o.append(ad.substr(5))
	return o

## sıradaki ipucu ("" = yok). Bütün binaları kurulu zincir zaten biliniyordur: sessizce geçilir (gecilen'e yazılır)
static func sirada(g, okunan: Array, gecilen: Array) -> String:
	for k in L:
		if okunan.has(k) or not hazir(g, k):
			continue
		var kalaba: bool = g.vil.size() >= 40   # büyük köyün sahibi ağılı, pazarı çoktan öğrenmiştir
		if k != "yigin" and (kalaba or not k in ["agil", "okuz", "pazar"]) and eksik(g, k).is_empty():
			gecilen.append(k)
			continue
		return k
	return ""

static func bilir(g, k: String) -> bool:
	return not L[k].has("tech") or g.tech.has(L[k].tech)

# ---------------- çizim ----------------
static func _resim_ad(ui, ad: String) -> String:
	if ad.begins_with("bina:"):
		return ui.main.view.age_sp(ad.substr(5))
	if ad.begins_with("is:"):
		return Stil.IS[ad.substr(3)]
	if ad.begins_with("=") :
		return ad.substr(1)
	if ad.begins_with("@"):
		return ad
	return Stil.KAYNAK[ad]

## küçük kutunun tek satırı: mallar yalnız resim, kurulmamış binaların adı yanında yazar
static func zincir_kisa(ui, k: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for a in L[k].h:
		var ad: String = a[0] if a is Array else a
		if h.get_child_count() > 0:
			h.add_child(Stil.yazi("›", 15, ui.FIRE))
		h.add_child(Stil.resim(ui, _resim_ad(ui, ad), 24.0))
		if ad.begins_with("bina:") and ui.g.count(ad.substr(5)) == 0:
			h.add_child(Stil.yazi(ui.g.BD[ad.substr(5)].name, 13, Color("ff9a80")))
	return h

## mal › bina › mal satırı. Kurulmamış binanın adı kırmızı yazılır
static func zincir(ui, k: String, boy := 28.0) -> HBoxContainer:
	var g = ui.g
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 1)
	var ilk := true
	for a in L[k].h:
		var ad: String = a[0] if a is Array else a
		if not ilk:
			var ok: Label = Stil.yazi("›", 17, ui.FIRE)
			ok.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			h.add_child(ok)
		ilk = false
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var r := Stil.resim(ui, _resim_ad(ui, ad), boy)
		r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(r)
		var bina := ad.begins_with("bina:")
		var isim: String = a[1] if a is Array else (g.BD[ad.substr(5)].name if bina else Game.buyuk(g.RESN.get(ad, ad)))
		var yok: bool = bina and g.count(ad.substr(5)) == 0
		r.soluk = yok
		var y: Label = Stil.yazi(isim, 13 if L[k].h.size() < 6 else 12, Color("ff9a80") if yok else (ui.FIRE if bina else ui.INK), true)
		y.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		y.custom_minimum_size = Vector2(40, 0)
		v.add_child(y)
		h.add_child(v)
	return h
