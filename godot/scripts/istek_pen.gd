extends VBoxContainer
## Kabile › Durum'un başındaki "Köyün istekleri" kutusu. Kurallar istek.gd'de (Game.Ist); haritada aynı istek köylünün başında balondur.

const Stil := preload("res://scripts/stil.gd")

var ui
var key := "-"

func setup(u) -> void:
	ui = u
	add_theme_constant_override("separation", 5)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	visible = false

func yaz() -> void:
	var g: Game = ui.g
	visible = not g.istek.l.is_empty()
	var k := ""
	for q in g.istek.l:
		k += "%s|%d|%d|%d|%s;" % [q.k, int(q.v), int(q.n), Game.Ist.kalan(g, q), Game.Ist.neden(g, q)]
	if k == key:
		return
	key = k
	for c in get_children():
		remove_child(c)
		c.queue_free()
	if not visible:
		return
	add_child(Stil.baslik("Köyün istekleri"))
	for q in g.istek.l:
		add_child(_satir(g, q))

func _satir(g: Game, q: Dictionary) -> Control:
	var v = g.vil_by_id(int(q.v))
	var var_: bool = Game.Ist.yeter(g, q)
	var p := Stil.kutu([9, 7, 9, 8], Color("8fd14f") if var_ else Color("d9a04a"), true)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 9)
	p.add_child(h)
	if v != null:
		var y := Stil.yuz(ui, v, 40)
		y.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(y)
	var o := VBoxContainer.new()
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o.add_theme_constant_override("separation", 5)
	h.add_child(o)
	o.add_child(Stil.yazi("%s: “%s”" % ["Köylü" if v == null else v.name, Game.Ist.soz(q)], 14, null, true))
	var a := HFlowContainer.new()
	a.add_theme_constant_override("h_separation", 8)
	a.add_theme_constant_override("v_separation", 6)
	o.add_child(a)
	for b in dugmeler(ui, q):
		a.add_child(b)
	var w: String = Game.Ist.neden(g, q)
	o.add_child(Stil.yazi("%s%d gün bekler." % ["" if w == "" or q.b != "" else Game.buyuk(w) + ". ", Game.Ist.kalan(g, q)], 13, Color(ui.INK, 0.8), true))
	return p

## "Ver · 30 odun" ya da "İnşa'yı aç", yanında "Olmaz": köylü kartı ve bu kutu aynı düğmeleri kullanır
static func dugmeler(u, q: Dictionary) -> Array:
	var g: Game = u.g
	var e: Button
	if q.b != "" and not Game.Ist.yeter(g, q):
		e = u._button("%s kur" % Game.BD[q.b].name)
		e.pressed.connect(func(): u.insa_ac(q.b))
	else:
		e = u._button("Ver · " + Game.Ist.ne(g, q).to_lower())
		e.disabled = not Game.Ist.yeter(g, q)
		e.pressed.connect(func(): u.istek_cevap.call_deferred(q, true))
	Stil.giydir(e, "ana")
	var r: Button = u._button("Olmaz")
	r.pressed.connect(func(): u.istek_cevap.call_deferred(q, false))
	for b in [e, r]:
		b.custom_minimum_size = Vector2(52, 44)
		b.add_theme_font_size_override("font_size", 14)
	return [e, r]
