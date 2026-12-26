## Dil seçme penceresi (Ayarlar › Dil). Dil adları her dilde kendi dilinde yazılır.
const Ceviri := preload("res://scripts/ceviri.gd")
const Stil := preload("res://scripts/stil.gd")
var ui
var kutu: PanelContainer
var izgara: GridContainer

func _init(u) -> void:
	ui = u
	var m: Array = ui._modal(560)
	kutu = m[0]
	m[2].text = "Dil"
	m[3].visible = false
	ui._modal_kapat(m[2], func(): kutu.visible = false)
	izgara = GridContainer.new()
	izgara.columns = 4
	izgara.add_theme_constant_override("h_separation", 7)
	izgara.add_theme_constant_override("v_separation", 7)
	m[1].add_child(izgara)

func ac() -> void:
	for c in izgara.get_children():
		izgara.remove_child(c)
		c.queue_free()
	for d in Ceviri.diller():
		var b: Button = ui._button(d[1])
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.toggle_mode = true
		b.button_pressed = d[0] == Ceviri.sec
		b.custom_minimum_size = Vector2(0, 46)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 16)
		var y = Ceviri.yazi(d[0]) if d[0] in ["ja", "ko", "zh", "ar"] else null
		if y != null:
			b.add_theme_font_override("font", y)
		Stil.giydir(b, "sekme", [7, 4, 7, 6])
		b.pressed.connect(func():
			kutu.visible = false
			ui.main.cfg_set("dil", d[0]))
		izgara.add_child(b)
	kutu.visible = true
	ui.ustte(kutu)

static func adi(k: String) -> String:
	for d in Ceviri.DILLER:
		if d[0] == k:
			return d[1]
	return k
