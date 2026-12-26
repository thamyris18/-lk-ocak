extends ColorRect
## Telefon dik tutulunca: dönen telefon çizimi ve "yan çevir" yazısı. Dik ekranda arayüz çok küçüldüğü için
## (genişlik 844 birim) çizim ve yazı ekranın enine göre boylanır.
const Stil := preload("res://scripts/stil.gd")
const SURE := 3.2         # bir dönüş (saniye)
var t := 0.0
var bas: Label
var alt: Label

func _init() -> void:
	color = Color(0.08, 0.06, 0.04, 0.985)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	bas = Label.new()
	bas.text = "Telefonu yan çevir"
	Stil.tac(bas)
	bas.add_theme_color_override("font_color", Color("f0a63c"))
	alt = Label.new()
	alt.text = "Stone Age Village yatay oynanır."
	for l in [bas, alt]:
		l.set_meta("yz_sabit", true)   # yazı boyu ayarı buna karışmaz
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
	resized.connect(_yerles)
	visibility_changed.connect(_yerles)

func _yerles() -> void:
	var k := size.x / 390.0   # dik telefonun kendi ölçüsü
	bas.add_theme_font_size_override("font_size", roundi(30 * k))
	alt.add_theme_font_size_override("font_size", roundi(17 * k))
	for q in [[bas, 0.56, 44.0], [alt, 0.56, 92.0]]:
		q[0].position = Vector2(0, size.y * q[1] + q[2] * k)
		q[0].size = Vector2(size.x, 40 * k)

func _process(d: float) -> void:
	if visible:
		t += d
		queue_redraw()

func _draw() -> void:
	var k := size.x / 390.0
	var u := fposmod(t / SURE, 1.0)
	var aci := -PI / 2.0 * smoothstep(0.18, 0.5, u) * (1.0 - smoothstep(0.9, 1.0, u))
	var m := Vector2(size.x * 0.5, size.y * 0.45)
	draw_set_transform(m, aci, Vector2(k, k))
	var g := StyleBoxFlat.new()
	g.bg_color = Color("2b1c11")
	g.border_color = Color("e7c48d")
	g.set_border_width_all(4)
	g.set_corner_radius_all(15)
	draw_style_box(g, Rect2(-41, -78, 82, 156))
	var e := StyleBoxFlat.new()
	e.bg_color = Color("f0a63c", 0.2)
	e.set_corner_radius_all(5)
	draw_style_box(e, Rect2(-32, -62, 64, 124))
	draw_line(Vector2(-9, 70), Vector2(9, 70), Color("e7c48d"), 3.0, true)
	draw_set_transform(m, 0.0, Vector2(k, k))   # dönüş yönünü gösteren ok
	draw_arc(Vector2.ZERO, 104.0, -PI * 0.42, -PI * 0.88, 28, Color("e7c48d", 0.75), 4.0, true)
	var uc := Vector2.from_angle(-PI * 0.88) * 104.0
	var y := Vector2.from_angle(-PI * 0.88 - PI / 2.0)
	var n := Vector2(-y.y, y.x)
	draw_colored_polygon(PackedVector2Array([uc + y * 15.0, uc - y * 3.0 + n * 9.0, uc - y * 3.0 - n * 9.0]), Color("e7c48d", 0.75))
	draw_set_transform_matrix(Transform2D.IDENTITY)
