extends ScrollContainer
## Gelişim › Arayışlar sekmesi: süren arayış ya da ustaların önerdiği üç yol, altında öğrenilenler. Kurallar arayis.gd'de (Game.Ara).

const Stil := preload("res://scripts/stil.gd")
const FIRE := Color("f0a63a")
const IYI := Color("a9dd7c")

var ui
var agac                  # tech_tree.gd: başlat düğmesinden sonra ekran yenilensin
var g: Game
var kap: VBoxContainer
var cub: Control          # süren arayışın çubuğu
var kalan_l: Label

func setup(u, t) -> void:
	ui = u
	agac = t
	visible = false
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	kap = VBoxContainer.new()
	kap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kap.add_theme_constant_override("separation", 8)
	add_child(kap)
	ui._wheel_boost(self)

## değişince sekme yeniden kurulur
func anahtar(game: Game) -> String:
	var a: Dictionary = game.arayis
	return "%s|%s|%d|%s|%s" % [a.k, a.sec, a.n, a.sec.map(func(k): return Game.Ara.neden(game, k)), "" if a.k == "" else str(a.v)]

func yaz() -> void:
	g = ui.g
	for c in kap.get_children():
		kap.remove_child(c)
		c.queue_free()
	var a: Dictionary = g.arayis
	if a.k != "":
		_suren(a)
	else:
		kap.add_child(Stil.yazi("Ustalar üç yol öneriyor, birini seç. Kendi işini bırakmadan uğraşır; kazanç küçük ama kalıcıdır.", 14, Color(ui.INK, 0.85), true))
		var iz := GridContainer.new()
		iz.columns = Stil.sutun(ui, agac.size.x, 255.0, 3)
		iz.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		iz.add_theme_constant_override("h_separation", 8)
		iz.add_theme_constant_override("v_separation", 8)
		kap.add_child(iz)
		if a.sec.is_empty():
			Game.Ara.oner(g)
		for k in a.sec:
			iz.add_child(_yol(k))
	_bilinen(a)

func _suren(a: Dictionary) -> void:
	var v = g.vil_by_id(int(a.v))
	var k: String = a.k
	var p := Stil.kutu([14, 12, 14, 13], FIRE, true)
	kap.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	p.add_child(h)
	h.add_child(Stil.resim(ui, Game.Ara.T[k].i, 56))
	var o := VBoxContainer.new()
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o.add_theme_constant_override("separation", 5)
	h.add_child(o)
	o.add_child(Stil.yazi(Game.Ara.T[k].n, 17, FIRE))
	o.add_child(Stil.yazi(Game.Ara.T[k].s, 14, null, true))
	cub = Stil.cubuk(0.0, FIRE, 200, 8)
	cub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o.add_child(cub)
	kalan_l = Stil.yazi("", 14, IYI, true)
	o.add_child(kalan_l)
	if v != null:
		var u := VBoxContainer.new()
		u.add_theme_constant_override("separation", 6)
		u.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(u)
		var y := Stil.yuz(ui, v, 48)
		y.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		u.add_child(y)
		var ad := Stil.yazi(v.name, 14, ui.INK)
		ad.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		u.add_child(ad)
	gun_yaz()

## yalnız ilerleme: her gün değişir, kartı baştan kurmaya değmez
func gun_yaz() -> void:
	if g == null or g.arayis.k == "" or cub == null or not is_instance_valid(cub):
		return
	var a: Dictionary = g.arayis
	cub.o = clampf((g.day + g.day_frac() - int(a.bas)) / maxf(1.0, int(a.bit) - int(a.bas)), 0.03, 1.0)
	kalan_l.text = "%d gün kaldı. Sonunda: %s." % [Game.Ara.kalan(g), Game.Ara.etki_yazi(g, a.k, Game.Ara.kademe(g, a.k) + 1)]

func _yol(k: String) -> Control:
	var y: Dictionary = Game.Ara.T[k]
	var kd: int = Game.Ara.kademe(g, k)
	var why: String = Game.Ara.neden(g, k)
	var c := Stil.is_karti(ui, y.i, y.n, "Başlat")
	var u = Game.Ara.usta(g, k)
	if u != null:
		c.alt.add_child(Stil.yuz(ui, u, 22))
		var ul := Stil.yazi("%s · %d gün" % [u.name, Game.Ara.sure(g, k)], 13, Color(ui.INK, 0.8))
		ul.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ul.set_meta("en_az", 9)
		c.alt.add_child(Stil.sigdir(ul, 13))
	c.d.visible = true
	c.d.text = y.s
	c.e.text = Game.buyuk(Game.Ara.etki_yazi(g, k, kd + 1))
	var b: Array = Game.Ara.bedel(g, k)
	Stil.bedel(ui, c.bd, [["kp", b[0], g.kp >= b[0]], [b[1], b[2], (g.sofra() if b[1] == "f" else int(g.st[b[1]])) >= b[2]]], 14, 18.0)
	c.b.disabled = why != ""
	c.b.pressed.connect(func():
		Game.Ara.basla(g, k)
		agac.key = ""
		agac.refresh.call_deferred())
	return c.p

## bütün yollar: öğrenilenler parlak ve başta, ötekiler soluk (nereye varılacağı görünsün)
func _bilinen(a: Dictionary) -> void:
	var top := 0
	var L := Game.Ara.T.keys()
	for k in L:
		top += Game.Ara.kademe(g, k)
	L.sort_custom(func(x, y): return Game.Ara.kademe(g, x) > Game.Ara.kademe(g, y))
	var bh := Stil.baslik("Bütün yollar")
	bh.add_child(Stil.yazi("%d/%d kademe  " % [top, L.size() * Game.Ara.EN], 13, Color(ui.INK, 0.8)))   # kaydırma çubuğuna yapışmasın
	kap.add_child(bh)
	var iz := GridContainer.new()
	iz.columns = Stil.sutun(ui, agac.size.x, 205.0, 4)
	iz.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	iz.add_theme_constant_override("h_separation", 6)
	iz.add_theme_constant_override("v_separation", 6)
	kap.add_child(iz)
	for k in L:
		var kd: int = Game.Ara.kademe(g, k)
		var p := Stil.kutu([8, 5, 8, 5])
		if kd == 0:
			p.modulate.a = 0.72
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 7)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(h)
		h.add_child(Stil.resim(ui, Game.Ara.T[k].i, 26))
		var o := VBoxContainer.new()
		o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		o.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		o.add_theme_constant_override("separation", 1)
		o.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(o)
		o.add_child(Stil.sigdir(Stil.yazi(Game.Ara.T[k].n, 13, ui.INK), 13))
		if kd > 0:
			var e := HBoxContainer.new()
			e.add_theme_constant_override("separation", 5)
			e.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var pip := Stil.Pips.new(3.0)
			pip.lv = kd
			e.add_child(pip)
			var el := Stil.yazi(Game.buyuk(Game.Ara.etki_yazi(g, k)), 12, IYI)
			el.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			e.add_child(Stil.sigdir(el, 12) if TranslationServer.get_locale() == "tr" else Stil.sar(el, 12))
			o.add_child(e)
		else:
			o.add_child(Stil.Pips.new(3.0))
		iz.add_child(p)
