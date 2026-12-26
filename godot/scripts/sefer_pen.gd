## Sefer penceresi: nereye, kimler, ne kadar azık. Kural sefer.gd'de (Game.Sef); burası yalnız seçim.
const Stil := preload("res://scripts/stil.gd")

const KOYU := Color("2a1b12")      # seçili (turuncu) düğmedeki yazı

var ui
var kutu: PanelContainer
var yer := "yaban"
var sec := {}             # {kimlik: true}
var _yb := {}             # yer düğmeleri
var _d: Label
var _kisi: HFlowContainer
var _oz: Label
var _git: Button

func _init(u) -> void:
	ui = u
	var m: Array = ui._modal(680)
	kutu = m[0]
	m[2].text = "Uzak sefer"
	m[3].visible = false
	ui._modal_kapat(m[2], func(): kutu.visible = false)
	var v: VBoxContainer = m[1]
	v.add_theme_constant_override("separation", 6)
	var yr := HBoxContainer.new()
	yr.add_theme_constant_override("separation", 5)
	v.add_child(yr)
	for k in Game.Sef.YER:
		var b: Button = ui._button("")
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(0, 62)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ic := VBoxContainer.new()
		ic.set_anchors_preset(Control.PRESET_FULL_RECT)
		ic.alignment = BoxContainer.ALIGNMENT_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.add_theme_constant_override("separation", 1)
		var r := Stil.resim(ui, Game.Sef.YER[k].i, 28)
		r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ic.add_child(r)
		var l := Stil.yazi(Game.Sef.YER[k].n, 13, ui.INK)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.add_child(Stil.sigdir(l, 13))
		b.add_child(ic)
		ic.minimum_size_changed.connect(func():   # büyük yazıda yerin adı düğmeden taşmasın
			b.custom_minimum_size.y = maxf(62.0, ic.get_combined_minimum_size().y + 12.0))
		b.pressed.connect(func():
			yer = k
			yaz())
		yr.add_child(b)
		_yb[k] = b
	_d = Stil.yazi("", 15, Color(ui.INK, 0.92), true)
	v.add_child(_d)
	v.add_child(Stil.baslik("Kimler gitsin (2–%d kişi)" % Game.Sef.EN_COK))
	_kisi = HFlowContainer.new()
	_kisi.add_theme_constant_override("h_separation", 5)
	_kisi.add_theme_constant_override("v_separation", 5)
	v.add_child(_kisi)
	var alt := HBoxContainer.new()
	alt.add_theme_constant_override("separation", 10)
	v.add_child(alt)
	_oz = Stil.yazi("", 15, null, true)
	_oz.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_oz.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	alt.add_child(_oz)
	_git = ui._button("Yola çıkar")
	Stil.giydir(_git, "ana")
	_git.custom_minimum_size = Vector2(150, 50)
	_git.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_git.pressed.connect(_yolla)
	alt.add_child(_git)

func ac() -> void:
	var g = ui.g
	sec = {}
	for v in Game.Sef.adaylar(g).slice(0, 3 if g.adults().size() >= 8 else 2):
		sec[int(v.id)] = true
	if not Game.Sef.acik(g, yer):
		yer = "yaban"
	yaz()
	kutu.visible = true
	ui.ustte(kutu)

func _secili() -> Array:
	return ui.g.vil.filter(func(v): return sec.has(int(v.id)))

func yaz() -> void:
	var g = ui.g
	var Y: Dictionary = Game.Sef.YER[yer]
	for k in _yb:
		var a: bool = Game.Sef.acik(g, k)
		_yb[k].set_pressed_no_signal(k == yer)
		_yb[k].disabled = not a
		_yb[k].get_child(0).modulate = Color.WHITE if a else Color(1, 1, 1, 0.45)
		_yb[k].get_child(0).get_child(1).add_theme_color_override("font_color", KOYU if k == yer else ui.INK)
	_d.text = "%s %d gün sürer." % [Y.d, Game.Sef.gunu(g, yer)]
	for c in _kisi.get_children():
		_kisi.remove_child(c)
		c.queue_free()
	for v in Game.Sef.adaylar(g).slice(0, 18):
		_kisi.add_child(_kart(v))
	_ozet()
	ui.fit_modals.call_deferred()

func _kart(v: Dictionary) -> Button:
	var g = ui.g
	var b: Button = ui._button("")
	b.toggle_mode = true
	b.button_pressed = sec.has(int(v.id))
	b.custom_minimum_size = Vector2(108, 46)
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 5
	h.offset_right = -3
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 5)
	h.add_child(Stil.yuz(ui, v, 34.0))
	var t := VBoxContainer.new()
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.add_theme_constant_override("separation", -3)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var a := Stil.yazi(v.name, 14, ui.INK)
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.add_child(Stil.sigdir(a, 14))
	var lv: int = g.lvl(v, "hunt")
	var r := Stil.yazi(("av %d" % lv) if lv > 0 else (g.role_name(v.role).to_lower() if v.role != "" else "boşta"), 12, Color(ui.INK, 0.75))
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if TranslationServer.get_locale() != "tr":
		r.set_meta("en_az", 9)
	t.add_child(Stil.sigdir(r, 12))
	h.add_child(t)
	b.add_child(h)
	var renk := func():
		var on: bool = sec.has(int(v.id))
		a.add_theme_color_override("font_color", KOYU if on else ui.INK)
		r.add_theme_color_override("font_color", KOYU if on else Color(ui.INK, 0.75))
	renk.call()
	b.toggled.connect(func(on: bool):
		if on and sec.size() >= Game.Sef.EN_COK:
			b.set_pressed_no_signal(false)
			ui.show_toast("En çok %d kişi gidebilir." % Game.Sef.EN_COK, false)
			return
		if on:
			sec[int(v.id)] = true
		else:
			sec.erase(int(v.id))
		renk.call()
		_ozet())
	return b

func _ozet() -> void:
	var g = ui.g
	var m := _secili()
	var w: String = "en az 2 kişi seç" if m.size() < 2 else Game.Sef.neden(g, m.size(), yer)
	if m.size() < 2:
		_oz.text = "Yola çıkacakları seç."
	else:
		_oz.text = "%d kişi · %d yiyecek · tehlike %s%s" % [m.size(), Game.Sef.azik(yer, m.size()), Game.Sef.tehlike_ad(Game.Sef.tehlike(g, yer, m)), "" if w == "ok" else "\nÇıkamaz: %s." % w]
	_git.disabled = w != "ok"

func _yolla() -> void:
	var r: String = Game.Sef.basla(ui.g, yer, sec.keys())
	if r != "ok":
		ui.show_toast("Sefer çıkamaz: " + r, false)
		_ozet()
		return
	kutu.visible = false
	ui.render_kab()
	ui.render_jobs()
