extends SceneTree
## Deneme / tam sürüm (satin.gd, tam_pen.gd): sahte bir Google Play ile bütün ödeme durumları.
## XDG_DATA_HOME=$(mktemp -d) godot --headless --path . -s tests/tam_test.gd [-- foto <klasör>]
const Kayit := preload("res://scripts/kayit.gd")
const Game := preload("res://scripts/game.gd")
const Satin := preload("res://scripts/satin.gd")
const KOD_OZET := "9bd53fa0241d4d064c2d292fdcb673bfba9c2ae0b036104e405cd76624ef987b"   # SINAMAKOD2
var ok := []
var son := ""

class Sahte extends Node:
	signal connected
	signal disconnected
	signal connect_error(k: int, m: String)
	signal query_product_details_response(r: Dictionary)
	signal query_purchases_response(r: Dictionary)
	signal on_purchase_updated(r: Dictionary)
	var ag := true            # internet var mı
	var alinan := []          # Play'deki satın alımlar
	var onay := []
	var acildi := 0           # ödeme ekranı kaç kez açıldı
	func start_connection() -> void:
		if ag:
			connected.emit()
		else:
			connect_error.emit(2, "yok")
	func query_product_details(_l, _t) -> void:
		query_product_details_response.emit({"response_code": 0, "product_details": [{"product_id": "tam_surum", "one_time_purchase_offer_details_list": [{"formatted_price": "₺149,99", "price_currency_code": "TRY"}]}]})
	func query_purchases(_t) -> void:
		query_purchases_response.emit({"response_code": 0, "purchases": alinan})
	func purchase(_u) -> Dictionary:
		acildi += 1
		return {"response_code": 0}
	func acknowledge_purchase(t) -> void:
		onay.append(t)

func p(durum: int, onayli := false) -> Dictionary:
	return {"product_ids": ["tam_surum"], "purchase_state": durum, "purchase_token": "jeton", "is_acknowledged": onayli}

func bekle(n := 3) -> void:
	for i in n:
		await process_frame

## yeni açılış: dosyayı okur, sahte Play'e bağlanır
func acilis(c: Sahte, ozet := "") -> Node:
	var s = Satin.new()
	if ozet != "":
		s.ozet = ozet
	root.add_child(s)
	s.haber.connect(func(t, _u): son = t)
	s.kur(true)
	s.dinle(c)
	c.start_connection()
	return s

func _init() -> void:
	if not OS.has_environment("DIL"):
		OS.set_environment("DIL", "tr")
	calis()

func calis() -> void:
	await process_frame
	if Kayit.var_mi("user://ilk-ocak.json") or FileAccess.file_exists(Satin.DOSYA):
		print("gerçek kayıt var, test çalışmadı")
		quit(1)
		return
	# --- ödeme ---
	var s = Satin.new()
	s.kur(false)
	ok.append(["satılmayan pakette (web, deneme APK'sı) her şey açık", s.tam and s.sinir() == 99])
	s.free()
	var c := Sahte.new()
	root.add_child(c)
	s = acilis(c)
	ok.append(["satın alınmamış: deneme, fiyat Play'den gelir (%s)" % s.fiyat, not s.tam and s.sinir() == 1 and s.fiyat == "149,99 TL"])
	for f in [["$4.99", "USD", "$4.99"], ["4,99\u00a0€", "EUR", "4,99 €"], ["₹ 449.00", "INR", "449.00 INR"], ["R$ 24,90", "BRL", "R$ 24,90"], ["د.إ 17.99", "AED", "17.99 AED"], ["399,00\u00a0₽", "RUB", "399,00 RUB"], ["￥680", "JPY", "680 JPY"]]:
		ok.append(["fiyat yazılabilir: %s" % Satin.yazilir(f[0], f[1]), Satin.yazilir(f[0], f[1]) == f[2]])
	s.al()
	c.on_purchase_updated.emit({"response_code": 1})
	ok.append(["vazgeçince deneme sürer, haber çıkmaz", c.acildi == 1 and not s.tam and son == ""])
	c.on_purchase_updated.emit({"response_code": 6})
	ok.append(["ödeme hatası söylenir", not s.tam and son.begins_with("Ödeme tamamlanamadı")])
	c.alinan = [p(2)]
	c.on_purchase_updated.emit({"response_code": 0, "purchases": c.alinan})
	ok.append(["onay bekleyen ödeme oyunu açmaz, söyler", not s.tam and son.begins_with("Ödemen onay bekliyor") and c.onay.is_empty()])
	c.alinan = [p(1)]
	s.bak()
	ok.append(["onaylanınca dönüşte açılır, Google'a bildirilir", s.tam and s.sinir() == 99 and c.onay == ["jeton"] and son.begins_with("Tam sürüm açıldı")])
	s.free()
	c.ag = false
	s = acilis(c)
	ok.append(["internetsiz açılışta satın alan tam oynar", s.tam])
	s.free()
	c.ag = true
	c.alinan = [p(1, true)]
	son = ""
	s = acilis(c)
	ok.append(["sonraki açılış sessiz, yeniden onaylamaz", s.tam and son == "" and c.onay.size() == 1])
	s.free()
	c.alinan = []
	var l := []
	for i in 3:
		s = acilis(c)
		s.bak()
		s.bak()
		l.append(s.tam)
		s.free()
	ok.append(["tek boş yanıt kilitlemez, üç açılış üst üste boşsa (iade) kilitler %s" % [l], l == [true, true, false]])
	s = acilis(c)
	s.geri_yukle()
	ok.append(["geri yükle: alım yoksa söyler", son.begins_with("Bu Google hesabında")])
	c.alinan = [p(1, true)]
	s.geri_yukle()
	ok.append(["geri yükle: alım varsa açar", s.tam])
	s.free()
	DirAccess.remove_absolute(Satin.DOSYA)
	c.ag = false
	s = acilis(c)
	son = ""
	s.al()
	ok.append(["internet yokken satın al: söyler", son.begins_with("Google Play'e ulaşılamadı") and not s.ist])
	c.ag = true
	c.alinan = []
	var a0 := c.acildi
	s.al()
	ok.append(["internet gelince ödeme ekranı açılır", c.acildi == a0 + 1])
	c.on_purchase_updated.emit({"response_code": 7})
	ok.append(["\"zaten sende\" yanıtı satın alımı yeniden sorar", son.begins_with("Bu Google hesabında")])
	s.free()
	if FileAccess.file_exists(Satin.DOSYA):
		DirAccess.remove_absolute(Satin.DOSYA)
	# --- inceleme kodu (Google'ın ekibi satın alamaz) ---
	c.alinan = []
	s = acilis(c)
	ok.append(["inceleme kodu: yanlış ve boş kod açmaz", not s.kod("YANLISKOD2345678") and not s.kod("") and not s.tam and s.sinir() == 1])
	s.ozet = KOD_OZET
	son = ""
	ok.append(["inceleme kodu: doğrusu açar (küçük harf, boşluk, tire fark etmez)", s.kod(" sinama-kod2 ") and s.tam and s.sinir() == 99 and son.begins_with("Tam sürüm açıldı")])
	s.free()
	l = []
	for i in 5:
		s = acilis(c, KOD_OZET)
		l.append(s.tam)
		s.free()
	ok.append(["inceleme kodu: satın alım olmasa da açık kalır %s" % [l], not false in l])
	s = acilis(c, "baska")
	ok.append(["inceleme kodu değişince eski kodla açılan kapanır", not s.tam])
	s.free()
	s = acilis(c, KOD_OZET)
	c.alinan = [p(1, true)]
	s.bak()
	s.free()
	c.alinan = []
	l = []
	for i in 3:
		s = acilis(c, KOD_OZET)
		l.append(s.tam)
		s.free()
	ok.append(["kodla açıkken satın alınırsa satın alım geçerli olur, iadede kilitler %s" % [l], l == [true, true, false]])
	DirAccess.remove_absolute(Satin.DOSYA)
	if OS.has_environment("INCELEME_KODU"):   # gerçek kod depoda yok: elde varsa özetle uyuştuğu denenir
		s = acilis(c)
		ok.append(["elimizdeki gerçek kod oyundaki özetle uyuşuyor", s.kod(OS.get_environment("INCELEME_KODU"))])
		s.free()
		DirAccess.remove_absolute(Satin.DOSYA)
	# --- oyunda ---
	root.size = Vector2i(844, 390)
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await bekle()
	var ui = m.ui
	var g = m.g
	ok.append(["satılmayan pakette menüde düğme yok", not ui.tam_b.visible and g.cag_sinir == 99])
	m.satin.kur(true)
	m._satin_degisti()
	ui.show_acilis(true)
	await bekle(6)
	ok.append(["açılışta ilk çağın ücretsiz olduğu yazar", "ücretsiz" in ui.acilis.alt_l.text])
	await foto("acilis")
	ui.acilis.visible = false
	g.tut = -1
	g.speed = 1
	g.age_free = true
	for k in ["kemik", "deri", "kurutma", "otlar", "ruhlar"]:
		g.tech[k] = 1
	g.kp = 40
	ui.tree.open()
	ui.tree.sel = "age1"
	ui.tree.key = ""
	ui.tree.refresh()
	await bekle(6)
	ok.append(["ağaçta düğme tam sürümü söyler (%s)" % ui.tree.d_btn.text, "tam sürüm" in ui.tree.d_btn.text and not ui.tree.d_btn.disabled])
	await foto("agac")
	ui.tree.d_btn.pressed.emit()
	await bekle(6)
	ok.append(["sınırda pencere açılır, çağ ve bilgi değişmez", ui.tamp.kutu.visible and g.age == 0 and g.kp == 40 and not g.tech.has("age1") and ui.modal_open()])
	await foto("sinir")
	ok.append(["geri tuşu denemede pencereyi kapatır", ui.geri() and not ui.tamp.kutu.visible])
	ok.append(["öteki buluşlar açık", g.research(g.TECH.filter(func(x): return g.tech_avail(x) and not x.has("up"))[0].k)])
	ui.open_newg()
	ui.scen_btns["gunluk"].pressed.emit()
	await bekle()
	ok.append(["günlük meydan okuma tam sürüm ister", ui.newg_scen == "" and ui.tamp.kutu.visible])
	ui.tamp.kapat()
	await foto("yeni")
	ui.newg.visible = false
	ui.open_menu()
	await bekle(6)
	ok.append(["menüde Tam sürüm düğmesi", ui.tam_b.visible])
	await foto("menu")
	ui.menu_box.visible = false
	# inceleme kodu: pencerenin resmine 7 dokunuş
	ui.show_tam()
	await bekle(6)
	for i in 6:
		await dokun(ui.tamp.resim)
	ok.append(["6 dokunuş kod sormaz", ui.oyk == null or ui.oyk.ad_kutu == null or not ui.oyk.ad_kutu.visible])
	await dokun(ui.tamp.resim)
	await bekle(6)
	ok.append(["7. dokunuşta kod sorulur", ui.oyk != null and ui.oyk.ad_kutu != null and ui.oyk.ad_kutu.visible])
	await foto("kod")
	ui.oyk.ad_yaz.text = "YANLIS"
	ui.oyk._tamam()
	await bekle(4)
	ok.append(["yanlış kodda kutu boş olarak yeniden açılır", ui.oyk.ad_kutu.visible and ui.oyk.ad_yaz.text == "" and not m.satin.tam])
	m.satin.ozet = KOD_OZET
	ui.oyk.ad_yaz.text = "SINAMAKOD2"
	ui.oyk._tamam()
	await bekle(4)
	ok.append(["doğru kodda pencereler kapanır, tam sürüm açılır", m.satin.tam and not ui.oyk.ad_kutu.visible and not ui.tamp.kutu.visible and not ui.tam_b.visible and g.cag_sinir == 99])
	await foto("kod-acildi")
	m.satin.tam = false
	m.satin.inceleme = false
	m._satin_degisti()
	# tam sürüm köyü, satın alım yok
	g.age = 2
	ui.refresh()
	await bekle(6)
	ok.append(["tam sürüm köyü kilitli: pencere açık, kapanmaz", ui.tamp.kutu.visible and ui.tamp.kilit_h.visible and not ui.geri() and ui.tamp.kutu.visible])
	var t0: float = g.t
	await bekle(20)
	ok.append(["kilitliyken zaman durur", g.t == t0])
	await foto("kilit")
	m.satin._ver()
	await bekle(4)
	ok.append(["satın alınca pencere kapanır, menüdeki düğme gider", not ui.tamp.kutu.visible and not ui.tam_b.visible and g.cag_sinir == 99 and not m.kilitli()])
	g.age = 0
	g.kp = 40
	ok.append(["tam sürümde çağ geçilir", g.research("age1") and g.age == 1])
	var h := 0
	for o in ok:
		if not o[1]:
			h += 1
		print("OK   " if o[1] else "HATA ", o[0])
	print("sonuç: %d/%d" % [ok.size() - h, ok.size()])
	quit(1 if h > 0 else 0)

## gerçek dokunuş: fare olayı ekrandan geçer
func dokun(n: Control) -> void:
	for b in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = b
		e.position = n.get_global_rect().get_center()
		e.global_position = e.position
		root.push_input(e)
		await process_frame

func foto(ad: String) -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() < 2:
		return
	await bekle(6)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(a[1] + "/" + ad + ".jpg", 0.92)
