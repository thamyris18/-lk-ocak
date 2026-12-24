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
		iz.columns = 3 if agac.size.x > 640 else 2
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
	var p := Stil.kutu([12, 10, 12, 11], null, true)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 9)
	v.add_child(bh)
	bh.add_child(Stil.resim(ui, y.i, 36))
	var ad := Stil.yazi(y.n, 16, FIRE, true)
	ad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ad.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bh.add_child(ad)
	var d := Stil.yazi(y.s, 14, Color(ui.INK, 0.9), true)
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(d)
	v.add_child(Stil.yazi(Game.buyuk(Game.Ara.etki_yazi(g, k, kd + 1)) + (" (şimdi %s%d)" % ["%" if "%" in Game.Ara.etki_yazi(g, k, 1) else "", Game.Ara.etki(g, k)] if kd > 0 else ""), 14, IYI, true))
	var u = Game.Ara.usta(g, k)
	var c: Array = Game.Ara.bedel(g, k)
	var ah := HBoxContainer.new()
	ah.add_theme_constant_override("separation", 6)
	v.add_child(ah)
	if u != null:
		ah.add_child(Stil.yuz(ui, u, 24))
		var ul := Stil.yazi("%s · %d gün" % [u.name, Game.Ara.sure(g, k)], 14, Color(ui.INK, 0.85))
		ul.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ah.add_child(Stil.sigdir(ul, 14))
	var bd := HBoxContainer.new()
	bd.add_theme_constant_override("separation", 6)
	ah.add_child(bd)
	Stil.bedel(ui, bd, [["kp", c[0], g.kp >= c[0]], [c[1], c[2], (g.sofra() if c[1] == "f" else int(g.st[c[1]])) >= c[2]]], 14, 18.0)
	var b: Button = ui._button("Başlat" if why == "" else Game.buyuk(why))
	Stil.giydir(b, "ana")
	b.custom_minimum_size = Vector2(0, 44)
	b.add_theme_font_size_override("font_size", 14)
	b.disabled = why != ""
	b.clip_text = true   # uzun neden kartı genişletmesin
	b.pressed.connect(func():
		Game.Ara.basla(g, k)
		agac.key = ""
		agac.refresh.call_deferred())
	v.add_child(b)
	return p

func _bilinen(a: Dictionary) -> void:
	if a.kad.is_empty():
		return
	kap.add_child(Stil.baslik("Öğrenilen yollar"))
	var iz := GridContainer.new()
	iz.columns = 3 if agac.size.x > 700 else 2
	iz.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	iz.add_theme_constant_override("h_separation", 8)
	iz.add_theme_constant_override("v_separation", 6)
	kap.add_child(iz)
	for k in Game.Ara.T:
		if Game.Ara.kademe(g, k) < 1:
			continue
		var p := Stil.kutu([8, 6, 8, 6])
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 7)
		p.add_child(h)
		h.add_child(Stil.resim(ui, Game.Ara.T[k].i, 26))
		var o := VBoxContainer.new()
		o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		o.add_theme_constant_override("separation", 0)
		h.add_child(o)
		o.add_child(Stil.sigdir(Stil.yazi(Game.Ara.T[k].n, 14, ui.INK), 14))
		var e := Stil.yazi(Game.buyuk(Game.Ara.etki_yazi(g, k)) + (" · tamam" if Game.Ara.kademe(g, k) >= Game.Ara.EN else ""), 13, IYI)
		o.add_child(Stil.sigdir(e, 13))
		iz.add_child(p)
