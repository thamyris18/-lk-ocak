## Açılış ekranı: tam ekran manzara, taş logo (i'nin noktası yanan alev), menü. ui.show_acilis() açar.
extends Control

const Stil := preload("res://scripts/stil.gd")
const LOGO := preload("res://assets/logo.png")
const SOL_W := 336.0          # sol sütunun eni
const LOGO_W := 288.0
const NOKTA := Vector2(394, 312)   # logoda i'nin noktası: orada alev yanar (kart.gd de kullanır)
const NOKTA_BOY := 114.0          # alevin boyu, logo pikseli
var ui
var sahne
var ust: Control        # logo + alev (kendi çizer)
var alt_l: Label
var dugme: VBoxContainer
var bilgi: PanelContainer
var bilgi_v: VBoxContainer
var kapaniyor := false
var perde: ColorRect    # üstte pencere açıkken menüyü karartır ve dokunuşu tutar

class Ust extends Control:
	var ui
	var t := 0.0
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(dt: float) -> void:
		if is_visible_in_tree():
			t += dt
			queue_redraw()
	func _draw() -> void:
		var k: float = LOGO_W / LOGO.get_width()
		var vw = ui.main.view
		draw_texture_rect(LOGO, Rect2(Vector2(0, 8), LOGO.get_size() * k), false)
		if vw == null or not vw.SP.has("alev0"):
			return
		# i'nin noktası: harfin üstünde yanan ateş
		var p := Vector2(0, 8) + NOKTA * k
		for r in 5:
			draw_circle(p - Vector2(0, 9), 6.0 + r * 4.0, Color(1.0, 0.55, 0.16, 0.07 + 0.012 * sin(t * 8.0 + r)), true, -1.0, true)
		var ad := "alev%d" % (int(t * 9.0) % 4)
		var s: Array = vw.SP[ad]
		var f: float = NOKTA_BOY * k / s[3]
		draw_texture_rect_region(vw.sheet_of(ad), Rect2(p.x - s[4] * f, p.y - s[5] * f, s[2] * f, s[3] * f), Rect2(s[0], s[1], s[2], s[3]))

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

func kur(u) -> void:
	ui = u
	sahne = ui.Sahne.new()
	sahne.ui = ui
	sahne.tam = true
	sahne.set_anchors_preset(Control.PRESET_FULL_RECT)
	sahne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sahne)
	# sol kenar koyulaşır: menü ve yazı her sahnede okunur
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(0.07, 0.035, 0.02, 0.8), Color(0.07, 0.035, 0.02, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = gr
	gt.width = 128
	gt.height = 4
	var golge := TextureRect.new()
	golge.texture = gt
	golge.set_anchors_preset(Control.PRESET_FULL_RECT)
	golge.anchor_right = 0.62
	golge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	golge.stretch_mode = TextureRect.STRETCH_SCALE
	golge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(golge)
	var sol := VBoxContainer.new()
	sol.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	sol.grow_vertical = Control.GROW_DIRECTION_BOTH
	sol.offset_left = 38
	sol.custom_minimum_size = Vector2(SOL_W, 0)
	sol.add_theme_constant_override("separation", 6)
	sol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sol)
	ust = Ust.new()
	ust.ui = ui
	ust.custom_minimum_size = Vector2(LOGO_W, 8 + LOGO_W * LOGO.get_height() / LOGO.get_width())
	sol.add_child(ust)
	alt_l = Stil.yazi("", 14, Color("f6e3c4"), true)
	alt_l.custom_minimum_size = Vector2(SOL_W - 20, 0)
	alt_l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	sol.add_child(alt_l)
	dugme = VBoxContainer.new()
	dugme.add_theme_constant_override("separation", 7)
	dugme.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	dugme.custom_minimum_size = Vector2(290, 0)
	sol.add_child(dugme)
	# sağ altta köyün durumu
	bilgi = PanelContainer.new()
	bilgi.add_theme_stylebox_override("panel", Stil.Deri.yap([14, 9, 14, 10], {"pah": 9, "bg": Color(0.13, 0.085, 0.055, 0.86)}))
	bilgi.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	bilgi.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bilgi.offset_right = -16
	bilgi.offset_top = 14
	bilgi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bilgi)
	bilgi_v = VBoxContainer.new()
	bilgi_v.add_theme_constant_override("separation", 3)
	bilgi_v.custom_minimum_size = Vector2(270, 0)
	bilgi.add_child(bilgi_v)
	perde = ColorRect.new()
	perde.color = Color(0.03, 0.02, 0.01, 0.62)
	perde.set_anchors_preset(Control.PRESET_FULL_RECT)
	perde.visible = false
	add_child(perde)

func _process(_d: float) -> void:
	if visible and perde != null:
		perde.visible = ui.newg.visible or (ui.tamp != null and ui.tamp.kutu.visible) or ui.slot_box.visible or ui.cfg_box.visible or ui.bak_box.visible

func _bosalt(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()

## ilk: kayıt yok, öğretici önerilir. not_: altta küçük açıklama
func ac(ilk: bool, not_ := "") -> void:
	var g: Game = ui.g
	kapaniyor = false
	modulate.a = 1.0
	var a: int = clampi(g.age, 0, 4)
	var ev := "camp_tent" if a == 0 else ("b_hut_a%d" % a)
	var ev2 := "b_hut" if a == 0 else ("b_longhouse_a%d" % a if a >= 2 else "b_hut_a1")
	sahne.ozel = ["acilis", [[ev2, 0.905, 0.8, 0.37], [ev, 0.55, 0.78, 0.29], ["@m4", 0.615, 0.885, 0.2, false, "idle", "spear"], ["@f2", 0.665, 0.89, 0.19, false, "sit", ""], ["*ates", 0.71, 0.9, 0.17], ["@m7", 0.775, 0.89, 0.19, true, "sit", ""], ["@c1", 0.815, 0.915, 0.14, true, "dance", ""], ["@f5", 0.86, 0.9, 0.195, true, "carry", "c_berry"], ["dog_sit", 0.765, 0.975, 0.085, true]]]
	sahne.ad = "ozel"
	_bosalt(dugme)
	_bosalt(bilgi_v)
	if ilk:
		alt_l.text = not_ if not_ != "" else ("Buz Çağı'nın sonunda altı kişi ilk ateşini yakıyor. Onları Tunç Çağı'na taşı." if g.cag_sinir > 4 else "Buz Çağı'nın sonunda altı kişi ilk ateşini yakıyor. İlk çağ ücretsiz; devamı tek ödemeyle açılır.")
		ui._mbtn(dugme, "Öğreticiyle başla", func(): kapat(Game.BASLA_HIZ), "", "ana")
		ui._mbtn(dugme, "Kendim seçeyim", func(): ui.ustte(ui.newg); ui.open_newg(), "yeni")
		bilgi.visible = false
	else:
		alt_l.text = not_ if not_ != "" else "Ocak hâlâ yanıyor. Kabilen seni bekliyor."
		ui._mbtn(dugme, "Devam et", func(): kapat(ui.back_speed), "", "ana")
		ui._mbtn(dugme, "Yeni kabile", func(): ui.ustte(ui.newg); ui.open_newg(), "yeni")
		bilgi.visible = true
		_durum(g)
	var iki := HBoxContainer.new()
	iki.add_theme_constant_override("separation", 7)
	dugme.add_child(iki)
	if not ilk or not_ != "" or ui.main.kayit_kaldi():
		ui._mbtn(iki, "Kayıtlar", func(): ui.render_slots(); ui.ustte(ui.slot_box); ui.slot_box.visible = true, "kayit")
	if not ilk or not_ == "":   # kayıt açılamadıysa yerini Kayıtlar alır
		ui._mbtn(iki, "Ayarlar", func(): ui.render_cfg(); ui.ustte(ui.cfg_box); ui.cfg_box.visible = true, "ayar")
	if ilk:
		ui._mbtn(iki, "Yedek", func(): ui.ustte(ui.bak_box); ui.bak_box.visible = true, "yedek")
	visible = true

func _durum(g: Game) -> void:
	var fc := g.forecast()
	var ad := Stil.baslik("%sGün %d · %s" % [(g.ad + " · ") if g.ad != "" else "", g.day + 1, Game.SEASONS[g.season()]])
	bilgi_v.add_child(ad)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	for e in [["ic_people", str(g.vil.size())], ["ic_berry", "%d gün" % fc.food_days], ["ic_snow", ("%d gün" % fc.to_winter) if fc.s < 3 else "kış"], ["im_unlem", g.threat_word()]]:
		var q := HBoxContainer.new()
		q.add_theme_constant_override("separation", 4)
		q.add_child(Stil.resim(ui, e[0], 19))
		q.add_child(Stil.yazi(e[1], 14))
		h.add_child(q)
	bilgi_v.add_child(h)
	var n := 0
	for r in ui.hedefler():
		if n >= 2:
			break
		n += 1
		var hs: Control = ui.hedef_satiri(r)
		if TranslationServer.get_locale() != "tr":
			hs.get_child(2).visible = false   # uzun dillerde çubuk yerine görev adı sığsın (sayısı yanında yazar)
		bilgi_v.add_child(hs)
	# son önemli olay
	var imp := g.elog.filter(func(e): return e.get("w", false) or not ui.MINOR.any(func(m): return m in str(e.m)))
	if not imp.is_empty():
		var l := Stil.yazi("Gün %d: %s" % [imp[-1].d + 1, imp[-1].m], 12, Color("d9c3a0"), true)
		l.custom_minimum_size = Vector2(270, 0)
		bilgi_v.add_child(l)

func kapat(hiz: int) -> void:
	if kapaniyor or not visible:
		return
	kapaniyor = true
	if ui.g.speed == 0:
		ui.g.speed = hiz
	ui._sync_speed()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.45)
	tw.tween_callback(func():
		visible = false
		sahne._tex.clear()   # büyük manzara oyun sırasında bellekte durmasın
		mouse_filter = Control.MOUSE_FILTER_STOP)
