## Tam sürüm penceresi (satin.gd): deneme biterken, menüden ve açılıştan açılır. Kilitliyken (tam sürüm köyü, satın alım yok) kapatılamaz.
const Stil := preload("res://scripts/stil.gd")

var ui
var kutu: PanelContainer
var bas: Label
var metin: Label
var al: Button
var sonra: Button
var kilit_h: HBoxContainer
var resim
var satirlar := []
var x_b: Button         # sağ üstteki kapatma
var hazir := false      # köy yeni çağın eşiğinde
var dokun := 0          # resme art arda dokunuş: KOD_DOKUN olunca inceleme kodu sorulur

const KOD_DOKUN := 7

const ICINDE := [
	["cag2", "Dört yeni çağ: Orta Taş, Cilalı Taş, Bakır ve Tunç"],
	["bina:pen", "Sürü, ekmek, dokuma, bakır ve tunç işçiliği"],
	["bina:market", "Ticaret yolları, ittifaklar, hikâyeler ve Ata tapınağı"],
	["ik_kp", "Çağ koşusu ve her gün değişen meydan okuma"],
]

func _init(u) -> void:
	ui = u
	var m: Array = ui._modal(500)
	kutu = m[0]
	bas = m[2]
	bas.text = "Tam sürüm"
	metin = m[3]
	ui._modal_kapat(m[2], kapat)
	x_b = bas.get_parent().get_child(-1)
	resim = ui._sahne(84)
	resim.ad = "cag1"
	resim.mouse_filter = Control.MOUSE_FILTER_PASS
	resim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			dokun += 1
			if dokun >= KOD_DOKUN:
				dokun = 0
				kod_sor())
	m[1].add_child(resim)
	m[1].move_child(resim, 0)
	for e in ICINDE:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		var r: Control
		if e[0].begins_with("bina:"):
			r = ui.BIcon.new()
			r.kind = e[0].substr(5)
			r.view = ui.main.view
			r.custom_minimum_size = Vector2(34, 26)
		else:
			r = Stil.resim(ui, "ik_hikaye" if e[0] == "cag2" else e[0], 26)
			r.custom_minimum_size = Vector2(34, 26)
		r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(r)
		var y := Stil.yazi(e[1], 14, ui.INK, true)
		y.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		y.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(y)
		m[1].add_child(h)
		satirlar.append(h)
	al = ui._mbtn(m[1], "Tam sürümü al", func(): ui.main.satin.al(), "", "ana")
	var alt := HBoxContainer.new()
	alt.add_theme_constant_override("separation", 6)
	m[1].add_child(alt)
	ui._mbtn(alt, "Satın alımı geri yükle", func(): ui.main.satin.geri_yukle())
	sonra = ui._mbtn(alt, "Şimdi değil", kapat)
	kilit_h = HBoxContainer.new()
	kilit_h.add_theme_constant_override("separation", 6)
	m[1].add_child(kilit_h)
	ui._mbtn(kilit_h, "Kayıtlar", func(): kutu.visible = false; ui.render_slots(); ui.ustte(ui.slot_box); ui.slot_box.visible = true, "kayit")
	ui._mbtn(kilit_h, "Yeni kabile", func(): kutu.visible = false; ui.ustte(ui.newg); ui.open_newg(), "yeni")

func kapat() -> void:
	if not ui.main.kilitli():
		kutu.visible = false

## Google'ın inceleme ekibi için (Play Console › Oturum açma bilgileri). Yanlış kodda kutu boş olarak yeniden açılır; yazılar bilerek İngilizce
func kod_sor() -> void:
	ui._oyk().sor("Code", "", false, func(s: String):
		if not ui.main.satin.kod(s):
			kod_sor.call_deferred())
	if ui.oyk.ad_yaz != null:
		ui.oyk.ad_yaz.placeholder_text = "Code"

func ac(esik := false) -> void:
	hazir = esik
	dokun = 0
	yaz()
	kutu.visible = true
	ui.ustte(kutu)

func yaz() -> void:
	var s = ui.main.satin
	var kl: bool = ui.main.kilitli()
	if kl:
		metin.text = "Bu köy tam sürümde kuruldu. Sürmesi için tam sürüm gerekiyor; köyün silinmez, burada bekler."
	elif hazir:
		metin.text = "Köyün Orta Taş Çağı'na hazır! Deneme burada bitiyor. Tam sürümle aynı köy kaldığı yerden sürer."
	else:
		metin.text = "Bu bir deneme: ilk çağ ücretsiz. Tam sürümle aynı köy Tunç Çağı'na kadar sürer."
	metin.text += "\nTek ödeme. Abonelik yok, reklam yok."
	al.text = "Tam sürümü al · %s" % s.fiyat if s.fiyat != "" else "Tam sürümü al"
	sonra.visible = not kl
	x_b.visible = not kl
	for h in satirlar:
		h.visible = not kl
	kilit_h.visible = kl
