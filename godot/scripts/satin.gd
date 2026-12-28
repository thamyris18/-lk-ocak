## Tam sürüm: oyun ücretsiz iner, ilk çağ denemedir; devamı Google Play'den TEK ödemeyle açılır.
## Yalnız satış paketinde çalışır ("Android Play" dışa aktarımındaki `satis` özelliği); web sürümü ve deneme APK'sı hep tamdır.
## Eklenti: addons/GodotGooglePlayBilling (Godot ekibinin, MIT). Ürün Play Console'da URUN kimliğiyle, tüketilmeyen tek seferlik ürün.
extends Node

const URUN := "tam_surum"
const SINIR := 1              # deneme bu çağa geçerken biter (1 = Orta Taş Çağı)
const DOSYA := "user://tam_surum.cfg"
const GERI := 3               # Play art arda bu kadar açılışta "satın alım yok" derse (iade) kilitlenir; tek boş yanıt müşteriyi kilitlemesin
## Google'ın inceleme ekibi satın alamaz: tam sürümü açan kodun özeti (kodun kendisi depoda YOK, yalnız Play Console'da). Değişirse eski kodla açılanlar kapanır
const INCELEME := "4afeeb24d1eb47a5f8c0e2c2e178feb45ba4742068239fec4bc5fa4c729c2d62"
# Play yanıt kodları
const TAMAM := 0
const VAZGECTI := 1
const ZATEN := 7

signal degisti                # tam sürüm açıldı/kapandı ya da fiyat geldi
signal haber(yazi: String, uyari: bool)

var satis := false            # bu paket satılıyor mu
var tam := true
var fiyat := ""               # Play'in verdiği, oyuncunun parasıyla yazılmış fiyat
var bekliyor := false         # ödeme onay bekliyor (nakit, aile onayı)
var sinama := false           # tarayıcıdaki deneme: gerçek ödeme yok
var yok := 0
var inceleme := false         # satın alımla değil inceleme koduyla açık
var ozet := INCELEME
var bakildi := false          # `yok` açılışta en çok bir kez artar
var soruldu := false          # sonucu oyuncu istedi (Geri yükle)
var ist := false              # bağlanınca satın alma ekranı açılsın
var bagli := false
var cl                        # BillingClient

func kur(satilik: bool, deneme := false) -> void:
	satis = satilik or deneme
	sinama = deneme
	tam = not satis
	if not satis or deneme:
		return
	var c := ConfigFile.new()
	if c.load(DOSYA) == OK:
		inceleme = str(c.get_value("s", "inceleme", "")) == ozet
		tam = inceleme or bool(c.get_value("s", "tam", false))
		yok = int(c.get_value("s", "yok", 0))
	if not Engine.has_singleton("GodotGooglePlayBilling"):
		return
	cl = load("res://addons/GodotGooglePlayBilling/BillingClient.gd").new()
	add_child(cl)
	dinle(cl)
	cl.start_connection()

func dinle(c) -> void:
	cl = c
	c.connected.connect(_baglandi)
	c.disconnected.connect(func(): bagli = false)
	c.connect_error.connect(func(_k, _m): bagli = false; _ulasilamadi())
	c.query_product_details_response.connect(_urun)
	c.query_purchases_response.connect(_sahip)
	c.on_purchase_updated.connect(_alindi)

func sinir() -> int:
	return SINIR if satis and not tam else 99

## uygulamaya dönünce: bekleyen ödeme onaylanmış olabilir
func bak() -> void:
	if cl != null and bagli:
		cl.query_purchases(0)
	elif cl != null:
		cl.start_connection()

func _baglandi() -> void:
	bagli = true
	cl.query_product_details(PackedStringArray([URUN]), 0)
	cl.query_purchases(0)

func _ulasilamadi() -> void:
	if ist or soruldu:
		ist = false
		soruldu = false
		haber.emit("Google Play'e ulaşılamadı. İnternetini açıp yeniden dene.", true)

func _urun(r: Dictionary) -> void:
	if int(r.get("response_code", -1)) == TAMAM:
		for u in r.get("product_details", []):
			if str(u.get("product_id", "")) == URUN:
				var o = u.get("one_time_purchase_offer_details_list")
				if o != null and not o.is_empty():
					fiyat = yazilir(str(o[0].get("formatted_price", "")), str(o[0].get("price_currency_code", "")))
	if fiyat != "":
		degisti.emit()
		if ist:
			ist = false
			_ac()
	elif ist:
		_ulasilamadi()

## fiyattaki para işareti yazı tipinde yoksa (₺, ₹, ₽, ₩…) para birimi harfle yazılır: ₺149,99 → 149,99 TL
static func yazilir(f: String, birim: String, tip: Font = ThemeDB.fallback_font) -> String:
	var s := ""
	var yok_mu := false
	for c in f:
		var k := c.unicode_at(0)
		if k == 0xA0 or k == 0x202F or k == 0x2009:
			s += " "
		elif k == 0x200E or k == 0x200F:
			continue
		elif tip.has_char(k) or (k >= 0x660 and k <= 0x669) or k == 0x66B or k == 0x66C:   # Arapça sayıların yazı tipi ayrı
			s += c
		else:
			yok_mu = true
	if not yok_mu or birim == "":
		return s.strip_edges()
	var sayi := ""   # işaretten arta kalan harf ve nokta da gitsin (د.إ gibi)
	for c in s:
		if not (c.to_lower() != c.to_upper() or c == "+"):
			sayi += c
	return sayi.lstrip(" .,").rstrip(" .,") + " " + ("TL" if birim == "TRY" else birim)

## Satın al düğmesi
func al() -> void:
	if tam:
		return
	if sinama:
		_ver()
		return
	if cl == null:
		haber.emit("Google Play'e ulaşılamadı. İnternetini açıp yeniden dene.", true)
	elif fiyat != "" and bagli:
		_ac()
	else:   # açılışta internet yoktu: şimdi bağlan, gelince ödeme ekranı açılır
		ist = true
		if bagli:
			_baglandi()
		else:
			cl.start_connection()

func _ac() -> void:
	var r: Dictionary = cl.purchase(URUN)
	var k := int(r.get("response_code", -1))
	if k == ZATEN:
		soruldu = true
		bak()
	elif k != TAMAM:
		haber.emit("Google Play'e ulaşılamadı. İnternetini açıp yeniden dene.", true)

func geri_yukle() -> void:
	if sinama:
		haber.emit("Bu Google hesabında satın alım bulunamadı.", false)
		return
	soruldu = true
	if cl == null:
		_ulasilamadi()
	else:
		bak()

## ödeme ekranının sonucu
func _alindi(r: Dictionary) -> void:
	match int(r.get("response_code", -1)):
		TAMAM:
			if not _isle(r.get("purchases", [])) and bekliyor:
				haber.emit("Ödemen onay bekliyor. Onaylanınca tam sürüm kendiliğinden açılır.", false)
		VAZGECTI:
			pass
		ZATEN:
			soruldu = true
			bak()
		_:
			haber.emit("Ödeme tamamlanamadı. Biraz sonra yeniden deneyebilirsin.", true)

## Play'deki satın alımlar (açılışta, dönüşte, Geri yükle'de)
func _sahip(r: Dictionary) -> void:
	if int(r.get("response_code", -1)) != TAMAM:
		if soruldu:
			_ulasilamadi()
		return
	var var_mi := _isle(r.get("purchases", []))
	if not var_mi:
		if tam and not inceleme and not bakildi:
			bakildi = true
			yok += 1
			if yok >= GERI:
				tam = false
				degisti.emit()
			_yaz()
		if soruldu:
			haber.emit("Ödemen onay bekliyor. Onaylanınca tam sürüm kendiliğinden açılır." if bekliyor else "Bu Google hesabında satın alım bulunamadı.", false)
	soruldu = false

## listede ödenmiş tam sürüm varsa açar. Ödeme onaylanmazsa (acknowledge) Google üç günde parayı geri verir
func _isle(l) -> bool:
	bekliyor = false
	for p in l:
		if not URUN in Array(p.get("product_ids", [])):
			continue
		match int(p.get("purchase_state", 0)):
			1:
				if not p.get("is_acknowledged", false):
					cl.acknowledge_purchase(str(p.get("purchase_token", "")))
				_ver()
				return true
			2:
				bekliyor = true
	return false

## inceleme kodu: doğruysa tam sürüm açılır, bir daha sorulmaz
func kod(s: String) -> bool:
	if tam:
		return true
	if ("stone-age-village:" + s.replace(" ", "").replace("-", "").to_upper()).sha256_text() != ozet:
		return false
	_ver(true)
	return true

func _ver(kodla := false) -> void:
	bekliyor = false
	var yeni := not tam
	if yeni or yok > 0 or inceleme != kodla:
		tam = true
		yok = 0
		inceleme = kodla
		_yaz()
	if yeni:
		haber.emit("Tam sürüm açıldı. Teşekkürler, iyi oyunlar!", false)
		degisti.emit()

func _yaz() -> void:
	if sinama:
		return
	var c := ConfigFile.new()
	c.set_value("s", "tam", tam and not inceleme)
	c.set_value("s", "inceleme", ozet if inceleme else "")
	c.set_value("s", "yok", yok)
	c.save(DOSYA)
