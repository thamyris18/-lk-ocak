extends VBoxContainer
## Kabile › İmece sekmesi: ata tapınağı, kervan, yavru köy. Kurallar imece.gd'de (Game.Ime).

const Stil := preload("res://scripts/stil.gd")
const FIRE := Color("f0a63a")
const IYI := Color("a9dd7c")
const UYARI := Color("ffc98a")
const MAL_I := {"ta": "ic_wheat", "w": "ic_wood", "s": "ic_stone"}
const NI_I := {"mal": "ik_cu", "dost": "ic_people", "bilgi": "ik_hikaye"}

var ui
var g: Game
var key := "-"
# kervan seçimi (kurallar seçimi saklamaz; pencere açık kaldıkça durur)
var kh := ""
var kr := "ta"
var kb := 1
var ki := "mal"
var oto := false

func setup(u) -> void:
	ui = u
	add_theme_constant_override("separation", 8)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

func yaz() -> void:
	g = ui.g
	if not Game.Ime.acik(g):
		return
	var H: Array = Game.Ime.hedefler(g)
	if not H.any(func(q): return q.h == kh):
		kh = "" if H.is_empty() else H[0].h
	var B: Dictionary = g.imece
	var k := "%s|%s|%s|%s%s%d%s%s|%d" % [str(B.tap.get("ev", -1)) + str(B.tap.get("on", "")) + str(B.tap.get("dur", "")), Game.Ime.tap_neden(g), Game.Ime.tap_durum(g), kh, kr, kb, ki, oto, g.day]
	k += "|" + ",".join(B.kerv.map(func(x): return "%s%s%s" % [x.id, x.gel, x.oto])) + "|" + ",".join(B.koy.map(func(q): return "%s%d%s%d" % [q.ad, int(q.n), q.kopuk, roundi(q.bag / 5.0)]))
	k += "|" + (Game.Ime.kerv_neden(g, kh, kr, kb) if kh != "" else "") + "|" + Game.Ime.goc_neden(g) + "|" + str(H.size())
	if k == key:
		_canli()
		return
	if key != "-" and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return      # parmak basılıyken düğmeler yeniden kurulmasın
	key = k
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_tapinak()
	_kervan(H)
	_koyler()
	_canli()

func yenile() -> void:
	key = "-"
	yaz.call_deferred()

# ---------------- tapınak ----------------
var _cub: Control
var _tl: Label
func _canli() -> void:
	if _cub != null and is_instance_valid(_cub):
		_cub.o = Game.Ime.yuzde(g) / 100.0
		_tl.text = _tap_yazi()

func _tap_yazi() -> String:
	var w: String = Game.Ime.tap_durum(g)
	return "%%%d · %s" % [Game.Ime.yuzde(g), "%d kişi çalışıyor" % Game.Ime.calisan(g) if w == "" else "duruyor: " + w]

func _baslik(p: PanelContainer, ikon: String, ad: String, sag := "") -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	v.add_child(h)
	h.add_child(Stil.resim(ui, ikon, 28))
	var l := Stil.yazi(ad, 17, FIRE)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(Stil.sigdir(l, 17))
	if sag != "":
		var s := Stil.yazi(sag, 14, Color(ui.INK, 0.8))
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(s)
	return v

func _dugme(t: String, f: Callable, ana := false, en := 0.0) -> Button:
	var b: Button = ui._button(t)
	if ana:
		Stil.giydir(b, "ana")
	b.custom_minimum_size = Vector2(en, 44)
	b.add_theme_font_size_override("font_size", 14)
	b.pressed.connect(f)
	return b

func _tapinak() -> void:
	_cub = null
	var t: Dictionary = g.imece.tap
	var ev: int = Game.Ime.tap_ev(g)
	var T: Array = Game.Ime.TAP
	var p := Stil.kutu([12, 9, 11, 10], FIRE if t.get("on", false) else null, true)
	add_child(p)
	var v := _baslik(p, "tp%d" % ev, "Ata tapınağı", "%d/%d aşama" % [ev, T.size()])
	if ev >= T.size():
		v.add_child(Stil.yazi("Köyün ortak eseri bitti. Her yaz Yıldız töreni yapılır; istersen komşular da gelir.", 14, null, true))
	else:
		v.add_child(Stil.yazi("%s: %s" % [T[ev].n, T[ev].d], 14, null, true))
		v.add_child(Stil.yazi("Bitince: %s, +%d kültür." % [T[ev].p, T[ev].k], 14, IYI, true))
	var al := HFlowContainer.new()
	al.add_theme_constant_override("h_separation", 8)
	al.add_theme_constant_override("v_separation", 6)
	if t.get("on", false):
		_cub = Stil.cubuk(0.0, FIRE, 200, 8)
		_cub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(_cub)
		_tl = Stil.yazi("", 14, Color(ui.INK, 0.9), true)
		v.add_child(_tl)
		v.add_child(al)
		al.add_child(_dugme("Sürdür" if t.dur else "Ara ver", func():
			t.dur = not t.dur
			yenile(), t.dur))
	elif ev < T.size():
		var w: String = Game.Ime.tap_neden(g)
		var bd := HBoxContainer.new()
		bd.add_theme_constant_override("separation", 7)
		Stil.bedel(ui, bd, T[ev].c.keys().map(func(r): return [r, T[ev].c[r], int(g.st.get(r, 0)) >= int(T[ev].c[r])]), 14, 18.0)
		v.add_child(bd)
		if w != "":
			v.add_child(Stil.yazi(Game.buyuk(w) + ".", 14, UYARI, true))
		v.add_child(al)
		var b := _dugme("Yer göster" if t.is_empty() else "Aşamayı başlat", func():
			if t.is_empty():
				ui.imece_yer("tapinak")
				return
			var r: String = Game.Ime.tap_basla(g)
			if r != "":
				ui.show_toast(Game.buyuk(r) + ".", false)
			yenile(), true)
		b.disabled = w != ""
		al.add_child(b)
	else:
		v.add_child(al)
	if not t.is_empty():
		al.add_child(_dugme("Haritada göster", func(): ui.imece_goster(t)))

# ---------------- kervan ----------------
func _secim(ad: String, L: Array, su: String, f: Callable) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var a := Stil.yazi(ad, 14, Color(ui.INK, 0.8))
	a.custom_minimum_size = Vector2(62, 0)
	a.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(a)
	var fl := HFlowContainer.new()
	fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fl.add_theme_constant_override("h_separation", 5)
	fl.add_theme_constant_override("v_separation", 5)
	h.add_child(fl)
	for q in L:
		var b: Button = ui._button(q[1])
		b.toggle_mode = true
		b.button_pressed = q[0] == su
		b.custom_minimum_size = Vector2(0, 44)
		b.add_theme_font_size_override("font_size", 14)
		if q.size() > 2 and q[2] != "":
			b.icon = Stil.doku(ui.main.view, q[2])
			b.add_theme_constant_override("icon_max_width", 20)
		var x: String = q[0]
		b.pressed.connect(func():
			f.call(x)
			yenile())
		fl.add_child(b)
	return h

func _kervan(H: Array) -> void:
	var p := Stil.kutu([12, 9, 11, 10], null, true)
	add_child(p)
	var v := _baslik(p, "yuk", "Kervan", "%d kervan döndü" % int(g.imece.kn) if int(g.imece.kn) > 0 else "")
	for x in g.imece.kerv:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		v.add_child(h)
		var l := Stil.yazi("%s yolunda: %d kişi, %d %s · %s" % [x.ad, x.m.size(), x.n, g.RESN[x.r], "dönüyor" if x.gel else "%d gün sonra döner" % maxi(1, int(x.don) - g.day)], 14, IYI, true)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(l)
		if x.oto:
			h.add_child(_dugme("Son sefer olsun", func():
				x.oto = false
				yenile()))
	if H.is_empty():
		v.add_child(Stil.yazi("Fazla malı komşuya götürüp karşılığını getirir. Henüz komşu bulunmadı: haritanın köşelerine izci yolla.", 14, null, true))
		return
	if g.imece.kerv.size() >= Game.Ime.KERV_EN:
		return
	v.add_child(_secim("Kime", H.map(func(q): return [q.h, "%s %d" % [q.n, q.r]]), kh, func(x): kh = x))
	v.add_child(_secim("Yük", [["ta", "Tahıl", MAL_I.ta], ["w", "Odun", MAL_I.w], ["s", "Taş", MAL_I.s]], kr, func(x): kr = x))
	v.add_child(_secim("Ne kadar", range(3).map(func(q): return [str(q), "%s · %d" % [Game.Ime.BOYN[q], Game.Ime.yuk(g, kr, q)]]), str(kb), func(x): kb = int(x)))
	var q = Game.Ime.hedef(g, kh)
	if q.has("tb"):
		v.add_child(_secim("İstenen", Game.Ime.NIYET.keys().map(func(n): return [n, Game.Ime.NIYET[n]]), ki, func(x): ki = x))
	var n: int = Game.Ime.yuk(g, kr, kb)
	v.add_child(Stil.yazi("Getirir: %s." % Game.Ime.karsilik_yazi(g, Game.Ime.karsilik(g, q, kr, n, ki)), 14, IYI, true))
	var th: int = Game.Ime.tehlike(g, q, kb)
	v.add_child(Stil.yazi("%d boştaki köylü gider, %d gün sürer. Yolda soygun olasılığı %%%d." % [Game.Ime.EKIP[kb], Game.Ime.gunu(g, q), th], 14, Color(ui.INK, 0.85), true))
	var w: String = Game.Ime.kerv_neden(g, kh, kr, kb)
	if w != "":
		v.add_child(Stil.yazi(Game.buyuk(w) + ".", 14, UYARI, true))
	var al := HBoxContainer.new()
	al.add_theme_constant_override("separation", 10)
	v.add_child(al)
	var b := _dugme("Yola çıkar", func():
		var r: String = Game.Ime.kerv_basla(g, kh, kr, kb, ki, oto)
		if r != "":
			ui.show_toast(Game.buyuk(r) + ".", false)
		yenile(), true, 110)
	b.disabled = w != ""
	al.add_child(b)
	var tg := Stil.Anahtar.new()
	tg.button_pressed = oto
	tg.toggled.connect(func(on): oto = on)
	al.add_child(tg)
	var ol := Stil.yazi("Dönünce yine gitsin", 14, null, true)
	ol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ol.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	al.add_child(ol)

# ---------------- yavru köyler ----------------
func _koyler() -> void:
	var K: Array = g.imece.koy
	var p := Stil.kutu([12, 9, 11, 10], null, true)
	add_child(p)
	var v := _baslik(p, "b_hut", "Yavru köyler", "%d/%d" % [K.size(), Game.Ime.KOY_EN])
	for q in K:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		v.add_child(h)
		var o := VBoxContainer.new()
		o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		o.add_theme_constant_override("separation", 2)
		h.add_child(o)
		o.add_child(Stil.sigdir(Stil.yazi("%s · %s · %d kişi" % [q.ad, Game.Ime.SVN[int(q.sv) - 1], int(q.n)], 15, FIRE), 15))
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 6)
		o.add_child(r)
		r.add_child(Stil.yazi("Bağ", 14, Color(ui.INK, 0.75)))
		r.add_child(Stil.cubuk(float(q.bag) / 100.0, Color("e5664a") if q.bag < 25 else (FIRE if q.bag < 50 else Color("8fc653")), 80, 8))
		o.add_child(Stil.yazi("Bize küs: kervan yolla, gönlünü al." if q.kopuk else "%d gün sonra: %s." % [maxi(1, int(q.mal) - g.day), Game.Ime.mal_yazi(g, Game.Ime.sevk(g, q))], 14, UYARI if q.kopuk else IYI, true))
		var gb := _dugme("Göster", func(): ui.imece_goster(q))
		gb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(gb)
	if K.size() >= Game.Ime.KOY_EN:
		return
	v.add_child(Stil.yazi("%d genç yetişkin göçüp yeni bir ocak yakar. Köy büyüdükçe mal yollar, akınlarda yardıma gelir, arada senden destek ister." % Game.Ime.GOC, 14, null, true))
	var bd := HBoxContainer.new()
	bd.add_theme_constant_override("separation", 7)
	Stil.bedel(ui, bd, Game.Ime.KOY_C.keys().map(func(r): return [r, Game.Ime.KOY_C[r], int(g.st.get(r, 0)) >= int(Game.Ime.KOY_C[r])]), 14, 18.0)
	v.add_child(bd)
	var w: String = Game.Ime.goc_neden(g)
	if w != "":
		v.add_child(Stil.yazi(Game.buyuk(w) + ".", 14, UYARI, true))
	v.add_child(Stil.yazi("Nereye? Seçince yer haritada görünür.", 14, Color(ui.INK, 0.85), true))
	var iz := GridContainer.new()
	iz.columns = 2
	iz.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	iz.add_theme_constant_override("h_separation", 6)
	iz.add_theme_constant_override("v_separation", 6)
	v.add_child(iz)
	for k in Game.Ime.TIP:
		var T: Dictionary = Game.Ime.TIP[k]
		var b := _dugme("", func(): ui.imece_yer(k))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = w != ""
		var ic := HBoxContainer.new()
		ic.set_anchors_preset(Control.PRESET_FULL_RECT)
		ic.offset_left = 8
		ic.offset_right = -6
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.add_theme_constant_override("separation", 7)
		b.add_child(ic)
		ic.add_child(Stil.resim(ui, T.i, 24))
		var y := VBoxContainer.new()
		y.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		y.alignment = BoxContainer.ALIGNMENT_CENTER
		y.mouse_filter = Control.MOUSE_FILTER_IGNORE
		y.add_theme_constant_override("separation", -1)
		ic.add_child(y)
		for e in [Stil.yazi(T.n, 14, ui.INK), Stil.yazi(T.d, 12, Color(ui.INK, 0.8), true)]:
			e.mouse_filter = Control.MOUSE_FILTER_IGNORE
			y.add_child(e)
		if w != "":
			ic.modulate.a = 0.55
		ic.minimum_size_changed.connect(func(): b.custom_minimum_size.y = maxf(48.0, ic.get_combined_minimum_size().y + 10.0))
		iz.add_child(b)
