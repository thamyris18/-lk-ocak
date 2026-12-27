## Köyün öyküsü penceresi (oyku.gd) ve ad sorma kutusu.
const Stil := preload("res://scripts/stil.gd")
const AD_COK := 16     # en uzun ad

const Ceviri := preload("res://scripts/ceviri.gd")
var ui
var kutu: PanelContainer
var bas: Label
var alt: Label
var govde: VBoxContainer
var sc: ScrollContainer
var hepsi := false
var hb: Button

func _init(u) -> void:
	ui = u
	var m: Array = ui._modal(560)
	kutu = m[0]
	sc = ui.modals[-1][1]
	bas = m[2]
	alt = m[3]
	alt.add_theme_font_size_override("font_size", 14)
	ui._modal_kapat(bas, func(): kutu.visible = false)
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	m[1].add_child(r)
	hb = ui._mbtn(r, "", func(): hepsi = not hepsi; doldur())
	ui._mbtn(r, "Öyküyü kopyala", func():
		DisplayServer.clipboard_set("\n".join(Array(ui.g.Oyku.metin(ui.g, hepsi).split("\n")).map(func(s): return ui.tr(s))))
		ui.show_toast("Köyün öyküsü panoya kopyalandı.", false))
	govde = VBoxContainer.new()
	govde.add_theme_constant_override("separation", 3)
	m[1].add_child(govde)

func ac() -> void:
	doldur()
	kutu.visible = true
	ui.ustte(kutu)

func doldur() -> void:
	var g = ui.g
	for c in govde.get_children():
		govde.remove_child(c)
		c.queue_free()
	bas.text = "%s: köyün öyküsü" % g.kabile() if g.ad != "" else "Köyün öyküsü"
	hb.text = "Yalnız büyük anlar" if hepsi else "Küçük anları da göster"
	var yil := -1
	var n := 0
	for k in range(g.oyku.size() - 1, -1, -1):   # yeniden eskiye
		var e: Array = g.oyku[k]
		if not hepsi and e[1] in g.Oyku.KUCUK:
			continue
		n += 1
		var y: int = int(e[0]) / (g.SDAYS * 4)
		if y != yil:
			yil = y
			govde.add_child(Stil.yazi("%d. yıl" % (y + 1), 16, ui.FIRE))
		var kt := Stil.kutu([9, 4, 9, 5], ui.FIRE if e[1] in ["cag", "zafer", "kurulus"] else null, not e[1] in g.Oyku.KUCUK)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 9)
		kt.add_child(h)
		h.add_child(Stil.resim(ui, g.Oyku.SIMGE.get(e[1], "im_rozet"), 24))
		var t := Stil.yazi(e[2], 15, null, true)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(t)
		h.add_child(Stil.yazi(str(g.SEASONS[(int(e[0]) / g.SDAYS) % 4]), 13, Color(ui.INK, 0.65)))
		govde.add_child(kt)
	alt.text = "Kuruluştan bugüne %d an." % n
	sc.scroll_vertical = 0
	ui.fit_modals.call_deferred()

# ---------------- ad sorma ----------------
static func temiz(s: String) -> String:
	var o := ""
	for c in s:
		if c.unicode_at(0) >= 32 and not c in "\"\\<>{}[]|%":
			o += c
	while "  " in o:
		o = o.replace("  ", " ")
	return o.strip_edges().substr(0, AD_COK).strip_edges()

var ad_kutu: PanelContainer
var ad_bas: Label
var ad_yaz: LineEdit
var ad_on: Button
var ad_f: Callable

## f(yeni ad): boş bırakılırsa ya da vazgeçilirse çağrılmaz. Telefon tarayıcısında klavye için sayfanın kendi kutusu kullanılır
func sor(baslik: String, simdi: String, oneri: bool, f: Callable) -> void:
	if OS.has_feature("web") and DisplayServer.is_touchscreen_available():
		var s = JavaScriptBridge.eval("prompt(%s,%s)" % [JSON.stringify(ui.tr(baslik)), JSON.stringify(simdi if simdi != "" or not oneri else ui.tr(Game.Oyku.ADLAR.pick_random()))], true)
		_bitti(str(s) if s != null else "", f)
		return
	if ad_kutu == null:
		var m: Array = ui._modal(380)
		ad_kutu = m[0]
		ad_kutu.set_meta("ust", true)   # telefon klavyesi alt yarıyı kapatır: pencere yukarıda durur (fit_modals)
		ad_bas = m[2]
		m[3].visible = false
		ui._modal_kapat(ad_bas, func(): ad_kutu.visible = false)
		ad_yaz = LineEdit.new()
		ad_yaz.max_length = AD_COK
		ad_yaz.custom_minimum_size = Vector2(0, 46)
		ad_yaz.add_theme_font_size_override("font_size", 18)
		ad_yaz.select_all_on_focus = true
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.07, 0.045, 0.03, 0.9)
		sb.border_color = Color(ui.FIRE, 0.75)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(7)
		sb.set_content_margin_all(10)
		ad_yaz.add_theme_stylebox_override("normal", sb)
		ad_yaz.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		ad_yaz.add_theme_color_override("selection_color", Color(ui.FIRE, 0.35))
		ad_yaz.text_submitted.connect(func(_t): _tamam())
		m[1].add_child(ad_yaz)
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 6)
		m[1].add_child(r)
		ad_on = ui._mbtn(r, "Öner", func(): ad_yaz.text = ui.tr(Game.Oyku.ADLAR.pick_random()))
		ui._mbtn(r, "Tamam", _tamam, "", "ana")
		ui.root_ref().add_child(ad_kutu)
	ad_f = f
	ad_bas.text = baslik
	ad_yaz.text = simdi if Ceviri.ozel.has(simdi) else ui.tr(simdi)   # hazır adlar dile göre yazılır
	ad_yaz.placeholder_text = "Bir ad yaz"
	ad_on.visible = oneri
	ad_kutu.visible = true
	ui.ustte(ad_kutu)
	ad_yaz.grab_focus.call_deferred()

func _tamam() -> void:
	ad_kutu.visible = false
	ad_yaz.release_focus()
	_bitti(ad_yaz.text, ad_f)

func _bitti(s: String, f: Callable) -> void:
	s = temiz(s)
	if s != "":
		f.call(s)
		Ceviri.adlari_tani(ui.g)
