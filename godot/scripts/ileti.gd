extends CanvasLayer
## Pencere üstü ileti: pencere, buluş ağacı ya da fotoğraf kipi açıkken bildirim kutusu görünmez; oyuncunun az önce
## bastığı düğmenin cevabı ("Yedek indirildi", "Bilgi yetmiyor" gibi) burada, ekranın üst ortasında çıkar.
## Dokunmayı tutmaz: altındaki düğmeler çalışır.
const EN := 470.0
var ui
var kutu: PanelContainer
var yazi: Label
var tw: Tween

func _init(u) -> void:
	ui = u
	layer = 9   # fotoğraf kipinin (5) ve köy kartının (6) da üstünde
	kutu = PanelContainer.new()
	kutu.theme = ui.root_theme()
	kutu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kutu.anchor_left = 0.5
	kutu.anchor_right = 0.5
	kutu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	kutu.offset_top = 7
	kutu.visible = false
	yazi = Label.new()
	yazi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	yazi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kutu.add_child(yazi)
	add_child(kutu)

func yaz(msg: String, uyari: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.3, 0.085, 0.045, 0.97) if uyari else Color(0.15, 0.1, 0.065, 0.97)
	sb.set_corner_radius_all(9)
	sb.border_color = Color(0.95, 0.42, 0.3) if uyari else Color(0.91, 0.6, 0.22, 0.9)
	sb.set_border_width_all(1)
	sb.border_width_bottom = 3
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 7
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 6
	sb.content_margin_bottom = 7
	kutu.add_theme_stylebox_override("panel", sb)
	var b: int = ui.yazi_boy.boy(15)
	yazi.add_theme_font_size_override("font_size", b)
	yazi.text = msg
	msg = tr(msg)
	yazi.custom_minimum_size.x = minf(yazi.get_theme_font("font").get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, b).x + 4.0, EN)
	kutu.visible = true
	kutu.size = Vector2.ZERO   # önceki uzun iletinin boyunda kalmasın
	kutu.offset_left = 0
	kutu.offset_right = 0
	if tw != null:
		tw.kill()
	kutu.modulate.a = 0.0
	tw = kutu.create_tween()
	tw.tween_property(kutu, "modulate:a", 1.0, 0.14)
	tw.tween_interval(2.2 + 0.032 * msg.length() + (1.0 if uyari else 0.0))
	tw.tween_property(kutu, "modulate:a", 0.0, 0.35)
	tw.tween_callback(kutu.hide)
