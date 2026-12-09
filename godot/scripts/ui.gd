extends CanvasLayer
## Arayüz: kaynaklar, zaman, hız, inşa ve işçi panelleri, bilgi kartı, bildirimler.

signal build_chosen(k: String)
signal new_game

var g: Game
var main: Node
const INK := Color("f3e6cf")
const FIRE := Color("f0a63a")
const PANEL := Color(0.16, 0.11, 0.07, 0.9)
const EDGE := Color(1, 0.86, 0.63, 0.25)

var lbl := {}
var tday: Label
var tsea: Label
var speed_btns := []
var build_sheet: PanelContainer
var jobs_sheet: PanelContainer
var job_rows := {}
var free_lbl: Label
var free_badge: Label
var card: PanelContainer
var card_t: Label
var card_d: Label
var toasts: VBoxContainer
var hint: PanelContainer
var hint_lbl: Label
var over_box: PanelContainer
var over_lbl: Label
var build_btns := {}
var side: VBoxContainer
var side_gap: Control
var turn: ColorRect
var tech_sheet: PanelContainer
var tech_rows := {}
var kp_lbl: Label
var kp_badge: Label
var mats: Label
var atlas: Texture2D
var SP := {}

func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _make_theme()
	add_child(root)
	var safe := MarginContainer.new()
	safe.set_anchors_preset(Control.PRESET_FULL_RECT)
	safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		safe.add_theme_constant_override("margin_" + side, 10)
	root.add_child(safe)
	var lay := Control.new()
	lay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe.add_child(lay)

	# üst şerit: kaynaklar solda, zaman/hız/menü sağda
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 8)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	lay.add_child(top)
	var rp := _panel()
	rp.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(rp)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 0)
	rp.add_child(rv)
	var rh := HBoxContainer.new()
	rh.add_theme_constant_override("separation", 12)
	rv.add_child(rh)
	mats = Label.new()
	mats.add_theme_font_size_override("font_size", 12)
	mats.modulate = Color(1, 1, 1, 0.8)
	mats.visible = false
	rv.add_child(mats)
	for e in [["w", "ic_wood"], ["s", "ic_stone"], ["f", "ic_berry"], ["pot", "ic_pot"], ["p", "ic_people"], ["h", "ic_happy"]]:
		var box := HBoxContainer.new()
		box.add_theme_constant_override("separation", 3)
		box.add_child(_icon(e[1]))
		var l := Label.new()
		l.add_theme_font_size_override("font_size", 17)
		box.add_child(l)
		lbl[e[0]] = l
		rh.add_child(box)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(gap)
	var tp := _panel()
	tp.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 0)
	tp.add_child(tv)
	tday = Label.new()
	tday.add_theme_font_size_override("font_size", 15)
	tday.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tsea = Label.new()
	tsea.add_theme_font_size_override("font_size", 12)
	tsea.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tv.add_child(tday)
	tv.add_child(tsea)
	top.add_child(tp)
	var seg := HBoxContainer.new()
	seg.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	seg.add_theme_constant_override("separation", 2)
	for s in [[0, "II"], [1, "1×"], [2, "2×"], [4, "4×"]]:
		var b := _button(s[1])
		b.custom_minimum_size = Vector2(44, 44)
		b.toggle_mode = true
		var sv: int = s[0]
		b.pressed.connect(func(): g.speed = sv; _sync_speed())
		b.set_meta("s", sv)
		seg.add_child(b)
		speed_btns.append(b)
	top.add_child(seg)
	var mb := _button("Yeni")
	mb.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	mb.custom_minimum_size = Vector2(60, 44)
	var confirm := [0]
	mb.pressed.connect(func():
		if Time.get_ticks_msec() - confirm[0] < 3000:
			confirm[0] = 0
			mb.text = "Yeni"
			new_game.emit()
		else:
			confirm[0] = Time.get_ticks_msec()
			mb.text = "Emin?")
	top.add_child(mb)

	# üst orta: ipucu ve bildirimler
	var mid := VBoxContainer.new()
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_theme_constant_override("separation", 6)
	mid.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	mid.offset_top = 58
	mid.offset_left = 120
	mid.offset_right = -120
	lay.add_child(mid)
	hint = _panel(FIRE)
	hint.visible = false
	hint.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var hh := HBoxContainer.new()
	hint.add_child(hh)
	hint_lbl = Label.new()
	hint_lbl.add_theme_color_override("font_color", Color("2a1a0a"))
	hh.add_child(hint_lbl)
	var hx := _button("İptal")
	hx.pressed.connect(func(): main.set_mode(""))
	hh.add_child(hx)
	mid.add_child(hint)
	toasts = VBoxContainer.new()
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toasts.add_theme_constant_override("separation", 6)
	mid.add_child(toasts)

	# sol alt: bilgi kartı
	card = _panel()
	card.visible = false
	card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	card.custom_minimum_size = Vector2(380, 0)
	var ch := HBoxContainer.new()
	card.add_child(ch)
	var cv := VBoxContainer.new()
	cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch.add_child(cv)
	card_t = Label.new()
	card_t.add_theme_font_size_override("font_size", 16)
	card_t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_d = Label.new()
	card_d.add_theme_font_size_override("font_size", 13)
	card_d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_d.modulate = Color(1, 1, 1, 0.85)
	cv.add_child(card_t)
	cv.add_child(card_d)
	var cx := _button("×")
	cx.custom_minimum_size = Vector2(40, 40)
	cx.pressed.connect(func(): main.view.sel = null)
	ch.add_child(cx)
	lay.add_child(card)

	# sağ sütun: açılır paneller ve ana düğmeler
	side = VBoxContainer.new()
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_theme_constant_override("separation", 8)
	side.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	side.offset_left = -330
	side.offset_top = 58
	lay.add_child(side)
	side_gap = Control.new()
	side_gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(side_gap)

	# inşa paneli
	build_sheet = _sheet("İnşa et")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	build_sheet.get_meta("body").add_child(grid)
	for k in Game.BORDER:
		var b := _button("")
		b.custom_minimum_size = Vector2(0, 54)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 14)
		var c: Dictionary = Game.BD[k].cost
		b.text = "%s\n%d odun%s" % [Game.BD[k].name, c.w, (", %d taş" % c.s) if c.s > 0 else ""]
		b.tooltip_text = Game.BD[k].desc
		var kk: String = k
		b.pressed.connect(func():
			var tk: String = Game.BD[kk].get("tech", "")
			if tk != "" and not g.tech.has(tk):
				show_toast("%s için Gelişim panelinden “%s” öğren." % [Game.BD[kk].name, g.tech_def(tk).name], false)
				return
			if not g.afford(kk):
				show_toast("%s: %d odun%s gerekli." % [Game.BD[kk].name, c.w, (", %d taş" % c.s) if c.s > 0 else ""], false)
				return
			open_sheet(null)
			build_chosen.emit(kk))
		grid.add_child(b)
		build_btns[k] = b
	side.add_child(build_sheet)

	# işçi paneli
	jobs_sheet = _sheet("İşçiler")
	free_lbl = Label.new()
	var jh: HBoxContainer = jobs_sheet.get_meta("head")
	jh.add_child(free_lbl)
	jh.move_child(free_lbl, 1)
	for R in Game.ROLES:
		var r := HBoxContainer.new()
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 0)
		var n := Label.new()
		n.text = R.name
		n.add_theme_font_size_override("font_size", 15)
		var note := Label.new()
		note.add_theme_font_size_override("font_size", 12)
		note.modulate = Color(1, 1, 1, 0.7)
		v.add_child(n)
		v.add_child(note)
		r.add_child(v)
		var minus := _button("−")
		minus.custom_minimum_size = Vector2(42, 42)
		var cnt := Label.new()
		cnt.custom_minimum_size = Vector2(26, 0)
		cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var plus := _button("+")
		plus.custom_minimum_size = Vector2(42, 42)
		var rk: String = R.k
		minus.pressed.connect(func(): _change_job(rk, -1))
		plus.pressed.connect(func(): _change_job(rk, 1))
		r.add_child(minus)
		r.add_child(cnt)
		r.add_child(plus)
		jobs_sheet.get_meta("body").add_child(r)
		job_rows[rk] = {"note": note, "cnt": cnt, "minus": minus, "plus": plus, "row": r}
	side.add_child(jobs_sheet)

	# gelişim paneli
	tech_sheet = _sheet("Gelişim")
	kp_lbl = Label.new()
	kp_lbl.add_theme_font_size_override("font_size", 13)
	var th: HBoxContainer = tech_sheet.get_meta("head")
	th.add_child(kp_lbl)
	th.move_child(kp_lbl, 1)
	var tb: VBoxContainer = tech_sheet.get_meta("body")
	var note := Label.new()
	note.text = "Bilgi puanı; ilk kez yapılan işler, nüfus artışı, her yeni yıl ve totemlerle kazanılır."
	note.add_theme_font_size_override("font_size", 12)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.modulate = Color(1, 1, 1, 0.7)
	tb.add_child(note)
	for a in 3:
		var ah := Label.new()
		ah.add_theme_font_size_override("font_size", 15)
		ah.add_theme_color_override("font_color", FIRE)
		ah.set_meta("age", a)
		tb.add_child(ah)
		tech_rows["age%d" % a] = ah
		for x in Game.TECH:
			if x.age != a:
				continue
			var r := HBoxContainer.new()
			var v := VBoxContainer.new()
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.add_theme_constant_override("separation", 0)
			var n := Label.new()
			n.text = x.name
			n.add_theme_font_size_override("font_size", 14)
			var d := Label.new()
			d.add_theme_font_size_override("font_size", 11)
			d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			d.modulate = Color(1, 1, 1, 0.7)
			v.add_child(n)
			v.add_child(d)
			r.add_child(v)
			var bt := _button("")
			bt.custom_minimum_size = Vector2(84, 40)
			bt.add_theme_font_size_override("font_size", 13)
			var xk: String = x.k
			bt.pressed.connect(func():
				if g.research(xk):
					render_tech()
					render_jobs())
			r.add_child(bt)
			tb.add_child(r)
			tech_rows[x.k] = {"row": r, "d": d, "b": bt}
	side.add_child(tech_sheet)

	# ana düğmeler
	var mainrow := HBoxContainer.new()
	mainrow.add_theme_constant_override("separation", 8)
	var bb := _button("İnşa et")
	bb.custom_minimum_size = Vector2(0, 50)
	bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bb.pressed.connect(func(): main.set_mode(""); open_sheet(build_sheet))
	var jb := _button("İşçiler")
	jb.custom_minimum_size = Vector2(0, 50)
	jb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jb.pressed.connect(func(): main.set_mode(""); open_sheet(jobs_sheet))
	free_badge = Label.new()
	free_badge.add_theme_color_override("font_color", Color("2a1a0a"))
	var bs := StyleBoxFlat.new()
	bs.bg_color = FIRE
	bs.set_corner_radius_all(10)
	bs.content_margin_left = 7
	bs.content_margin_right = 7
	free_badge.add_theme_stylebox_override("normal", bs)
	free_badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	free_badge.position = Vector2(-16, -8)
	jb.add_child(free_badge)
	var tbn := _button("Gelişim")
	tbn.custom_minimum_size = Vector2(0, 50)
	tbn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tbn.pressed.connect(func(): main.set_mode(""); open_sheet(tech_sheet); render_tech())
	kp_badge = Label.new()
	kp_badge.add_theme_color_override("font_color", Color("2a1a0a"))
	var ks := StyleBoxFlat.new()
	ks.bg_color = Color("8fd14f")
	ks.set_corner_radius_all(10)
	ks.content_margin_left = 6
	ks.content_margin_right = 6
	kp_badge.add_theme_stylebox_override("normal", ks)
	kp_badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	kp_badge.position = Vector2(-16, -8)
	tbn.add_child(kp_badge)
	bb.text = "İnşa"
	mainrow.add_child(bb)
	mainrow.add_child(jb)
	mainrow.add_child(tbn)
	side.add_child(mainrow)

	# oyun bitti
	over_box = _panel()
	over_box.visible = false
	over_box.set_anchors_preset(Control.PRESET_CENTER)
	var ov := VBoxContainer.new()
	over_box.add_child(ov)
	var oh := Label.new()
	oh.text = "Kabile dağıldı"
	oh.add_theme_font_size_override("font_size", 26)
	ov.add_child(oh)
	over_lbl = Label.new()
	ov.add_child(over_lbl)
	var ob := _button("Yeni kabile kur")
	ob.pressed.connect(func(): new_game.emit())
	ov.add_child(ob)
	root.add_child(over_box)

	# telefon dik tutulursa: yan çevir uyarısı
	turn = ColorRect.new()
	turn.color = Color(0.08, 0.06, 0.04, 0.97)
	turn.set_anchors_preset(Control.PRESET_FULL_RECT)
	turn.mouse_filter = Control.MOUSE_FILTER_STOP
	var tl := Label.new()
	tl.text = "Telefonu yan çevir\nİlk Ocak yatay oynanır."
	tl.add_theme_font_size_override("font_size", 24)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tl.set_anchors_preset(Control.PRESET_FULL_RECT)
	turn.add_child(tl)
	root.add_child(turn)
	get_viewport().size_changed.connect(_check_turn)
	_check_turn()

func _check_turn() -> void:
	var sz := get_viewport().get_visible_rect().size
	turn.visible = sz.y > sz.x * 1.05

func _make_theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = 16
	th.set_color("font_color", "Label", INK)
	for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.2, 0.14, 0.09, 0.94) if st != "pressed" and st != "hover_pressed" else FIRE
		if st == "focus":
			sb.bg_color = Color(0, 0, 0, 0)
		sb.border_color = EDGE
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(12)
		sb.content_margin_left = 10
		sb.content_margin_right = 10
		sb.content_margin_top = 6
		sb.content_margin_bottom = 6
		th.set_stylebox(st, "Button", sb)
	th.set_color("font_color", "Button", INK)
	th.set_color("font_hover_color", "Button", INK)
	th.set_color("font_pressed_color", "Button", Color("2a1a0a"))
	th.set_color("font_hover_pressed_color", "Button", Color("2a1a0a"))
	th.set_color("font_focus_color", "Button", INK)
	th.set_color("font_disabled_color", "Button", Color(INK, 0.35))
	return th

func _panel(bg := PANEL) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = EDGE
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	p.add_theme_stylebox_override("panel", sb)
	return p

func _button(t: String) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	return b

func _sheet(title: String) -> PanelContainer:
	var p := _panel()
	p.visible = false
	var v := VBoxContainer.new()
	p.add_child(v)
	var h := HBoxContainer.new()
	var l := Label.new()
	l.text = title
	l.add_theme_font_size_override("font_size", 18)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var x := _button("×")
	x.custom_minimum_size = Vector2(40, 40)
	x.pressed.connect(func(): open_sheet(null))
	h.add_child(x)
	v.add_child(h)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 4)
	sc.add_child(body)
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.set_meta("head", h)
	p.set_meta("body", body)
	return p

func _icon(n: String) -> TextureRect:
	if atlas == null:
		atlas = load("res://assets/atlas.png")
		SP = JSON.parse_string(FileAccess.open("res://assets/atlas.json", FileAccess.READ).get_as_text())
	var s: Array = SP[n]
	var at := AtlasTexture.new()
	at.atlas = atlas
	at.region = Rect2(s[0], s[1], s[2], s[3])
	var tr := TextureRect.new()
	tr.texture = at
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(22, 22)
	return tr

func any_sheet() -> bool:
	return build_sheet.visible or jobs_sheet.visible or tech_sheet.visible

func open_sheet(s) -> void:
	var show: bool = s != null and not s.visible
	build_sheet.visible = false
	jobs_sheet.visible = false
	tech_sheet.visible = false
	if show:
		s.visible = true
	side_gap.visible = not show
	render_jobs()

func _sync_speed() -> void:
	for b in speed_btns:
		b.button_pressed = b.get_meta("s") == g.speed

func _change_job(r: String, d: int) -> void:
	if d > 0:
		if g.free_count() == 0:
			show_toast("Serbest köylü yok. Önce başka bir işten al.", false)
			return
		if g.want.get(r, 0) >= g.slots(r):
			var R := g.role_def(r)
			show_toast("Daha fazla %s için %s kur." % [R.name.to_lower(), Game.BD[R.need].name.to_lower()], false)
			return
		g.want[r] = g.want.get(r, 0) + 1
	else:
		if g.want.get(r, 0) == 0:
			return
		g.want[r] -= 1
		var c := g.vil.filter(func(x): return x.role == r)
		var sk: String = Game.SKILL[r]
		c.sort_custom(func(a, b): return g.lvl(a, sk) < g.lvl(b, sk))
		var pick = null
		for x in c:
			if x.carry == null:
				pick = x
				break
		if pick == null and not c.is_empty():
			pick = c[0]
		if pick != null:
			pick.role = ""
			if pick.job != null and pick.job.type != "carry" and pick.job.type != "sleep":
				g.release(pick)
				pick.job = null
				pick.path = []
	g.assign_roles()
	render_jobs()

func render_jobs() -> void:
	if g == null:
		return
	var cnt := {}
	for R in Game.ROLES:
		cnt[R.k] = 0
	for v in g.vil:
		if v.role != "":
			cnt[v.role] += 1
	var fc := g.free_count()
	for R in Game.ROLES:
		var row: Dictionary = job_rows[R.k]
		var sl := g.slots(R.k)
		var lock: bool = R.has("need") and sl == 0
		row.cnt.text = str(cnt[R.k])
		row.row.modulate = Color(1, 1, 1, 0.55 if lock else 1.0)
		if R.has("need"):
			row.note.text = "%s gerekli" % Game.BD[R.need].name if lock else "%d/%d yer · %s" % [cnt[R.k], sl, R.note]
		else:
			row.note.text = R.note
		row.minus.disabled = cnt[R.k] == 0
		row.plus.disabled = fc == 0 or cnt[R.k] >= sl
	free_lbl.text = "Serbest: %d" % fc
	free_badge.text = str(fc)

func render_tech() -> void:
	if g == null:
		return
	kp_lbl.text = "Bilgi: %d · %s" % [g.kp, Game.AGES[g.age]]
	for a in 3:
		tech_rows["age%d" % a].text = Game.AGES[a] + (" · şimdiki çağ" if a == g.age else (" · geçildi" if a < g.age else ""))
	for x in Game.TECH:
		var r: Dictionary = tech_rows[x.k]
		var done: bool = g.tech.has(x.k)
		var why := g.tech_why(x)
		r.d.text = x.d + ("" if done or why == "" else "\n" + why)
		r.b.text = "Öğrenildi" if done else "Öğren · %d" % x.cost
		r.b.disabled = done or why != "" or g.kp < x.cost
		r.row.modulate = Color(1, 1, 1, 0.5 if (why != "" and not done) else 1.0)

func show_toast(msg: String, warn: bool) -> void:
	var p := _panel(Color(0.27, 0.08, 0.04, 0.92) if warn else PANEL)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.custom_minimum_size = Vector2(0, 0)
	var l := Label.new()
	l.text = msg
	l.add_theme_font_size_override("font_size", 14)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(min(440, 9 * msg.length()), 0)
	p.add_child(l)
	toasts.add_child(p)
	while toasts.get_child_count() > 3:
		var o := toasts.get_child(0)
		toasts.remove_child(o)
		o.queue_free()
	var tw := p.create_tween()
	tw.tween_interval(3.6)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)

func set_hint(t: String) -> void:
	hint.visible = t != ""
	hint_lbl.text = t
	hint.get_child(0).get_child(1).text = "Bitti" if t.begins_with("Çit") else "İptal"

func refresh() -> void:
	var st := g.st
	var pop := g.vil.size()
	var ah := roundi(g.avg_hap())
	lbl.w.text = str(int(st.w))
	lbl.s.text = str(int(st.s))
	lbl.f.text = str(int(st.f))
	lbl.p.text = "%d/%d" % [pop, g.cap()]
	lbl.h.text = str(ah)
	lbl.pot.text = str(int(st.p))
	lbl.f.add_theme_color_override("font_color", Color("ff9b7a") if st.f < pop * 2 else INK)
	lbl.w.add_theme_color_override("font_color", Color("ff9b7a") if g.season() >= 2 and st.w < pop * 3 else INK)
	var danger := ""
	if not g.raiders.is_empty():
		danger = " · akın!"
	elif g.bears.any(func(w): return not w.leave):
		danger = " · ayı!"
	elif g.wolves_active():
		danger = " · kurtlar!"
	tday.text = "Gün %d%s%s" % [g.day + 1, " · gece" if g.is_night() else "", danger]
	tsea.text = "%s, yıl %d%s" % [Game.SEASONS[g.season()], g.day / (Game.SDAYS * 4) + 1, " · " + Game.WEATHER[g.weather.k] if g.weather != null else ""]
	for k in build_btns:
		var tk: String = Game.BD[k].get("tech", "")
		var lock: bool = tk != "" and not g.tech.has(tk)
		var c: Dictionary = Game.BD[k].cost
		build_btns[k].text = "%s\n%s" % [Game.BD[k].name, ("Kilitli · " + g.tech_def(tk).name) if lock else "%d odun%s" % [c.w, (", %d taş" % c.s) if c.s > 0 else ""]]
		build_btns[k].modulate = Color(1, 1, 1, 0.4 if lock else (1.0 if g.afford(k) else 0.45))
	var any_tech: bool = not g.tech.is_empty() or st.h + st.b + st.t + st.c > 0
	mats.visible = any_tech
	if any_tech:
		mats.text = "Deri %d · Kemik %d · Çakmaktaşı %d · Alet %d (%s) · Giysi %d" % [st.h, st.b, st.fl, st.t, Game.TOOLN[g.tool_tier], st.c]
	var can := Game.TECH.any(func(x): return g.tech_avail(x) and g.kp >= x.cost)
	kp_badge.text = str(g.kp)
	kp_badge.get_theme_stylebox("normal").bg_color = Color("8fd14f") if can else Color("c9b89a")
	if tech_sheet.visible:
		render_tech()
	if jobs_sheet.visible:
		render_jobs()
	else:
		free_badge.text = str(g.free_count())
	over_box.visible = g.over
	if g.over:
		over_lbl.text = "Kabile %d gün yaşadı." % g.day
	_card()

func _card() -> void:
	var sel = main.view.sel
	if sel == null or main.view.mode != "" or any_sheet():
		card.visible = false
		return
	var t := ""
	var d := ""
	if sel.has("hunger"):
		var v: Dictionary = sel
		if not g.vil.has(v):
			main.view.sel = null
			card.visible = false
			return
		t = "%s · çocuk" % v.name if v.child else "%s · %s · %d yaşında" % [v.name, _rn(v.role), int(v.age)]
		var j = v.job
		var task := "Bekliyor"
		if j != null:
			match j.type:
				"gather": task = {"tree": "Odun kesiyor", "rock": "Taş kırıyor", "bush": "Meyve topluyor"}[j.node.k]
				"farm": task = "Hasat ediyor" if j.get("what", "") == "harvest" else ("Tohum ekiyor" if j.ph == "work" else "Tarlaya gidiyor")
				"carry": task = "Kaynak taşıyor"
				"build": task = "İnşa ediyor"
				"sleep": task = "Dinleniyor"
				"wander": task = "Dolaşıyor"
				"hunt": task = "Geyik avlıyor" if j.pt == "deer" else "%s avlıyor" % Game.WILDP[j.pt].name.capitalize()
				"fight": task = {"bear": "Ayıyla savaşıyor", "raider": "Akıncılarla savaşıyor"}.get(j.wolf.kind, "Kurtla savaşıyor")
				"flee": task = "Tehlikeden kaçıyor"
				"craft": task = "Alet yapıyor" if j.kind == "tool" else "Giysi dikiyor"
				"heal": task = "Hasta iyileştiriyor"
				"tame": task = "Hayvan evcilleştiriyor"
				"hide": task = "Saklanıyor"
				"fish": task = "Balık tutuyor"
				"clay": task = "Çömlek yapıyor"
		if v.child:
			d = "%s · büyümesine %d gün · %s (%d)" % [task, ceili((1 - v.grow) * Game.SDAYS * 4), Game.mood_word(v.hap), roundi(v.hap)]
		else:
			d = "%s · %s (%d) · en iyi: %s" % [task, Game.mood_word(v.hap), roundi(v.hap), g.best_skill(v)]
		if v.hp < 100:
			d += " · can %d" % v.hp
		if v.hunger > 0:
			d += " · aç (%d/3)" % v.hunger
		if v.sick:
			d += " · hasta"
		if v.cold:
			d += " · giysisi yok, üşüyor"
	elif sel.has("amt"):
		var o: Dictionary = sel
		t = {"tree": "Ağaç", "rock": "Kaya", "bush": "Meyve çalısı"}[o.k]
		if o.k == "tree":
			d = "%d odun kaldı" % o.amt if o.amt > 0 else "Kesildi, %d gün sonra yeniden büyür" % maxi(0, 10 - o.rg)
		elif o.k == "rock":
			d = "%d taş kaldı" % o.amt
		else:
			d = "%d meyve · kış dışında her gün yenilenir" % o.amt
	else:
		var b: Dictionary = sel
		if not g.bld.has(b):
			main.view.sel = null
			card.visible = false
			return
		t = Game.BD[b.k].name
		if not b.done:
			d = "İnşa ediliyor: %%%d" % int(b.prog / Game.BD[b.k].work * 100)
		elif b.k == "pottery":
			d = "%d çömlek · %d yiyecek korunuyor" % [g.st.p, g.st.p * 10]
		elif b.k == "workshop":
			d = "%d alet · %s aletler · iş hızı +%%%d" % [g.st.t, Game.TOOLN[g.tool_tier], roundi((g.tool_mult() - 1) * 100)]
		elif b.k == "tailor":
			d = "%d giysi · %d köylü · her giysi %d deri" % [g.st.c, g.vil.size(), 1 if g.tech.has("dokuma") else 2]
		elif b.k == "healer":
			d = "%d hasta · %d şifacı" % [g.vil.filter(func(v): return v.sick).size(), g.vil.filter(func(v): return v.role == "heal").size()]
		elif b.k == "pen":
			var an := g.wild.filter(func(a): return a.pen == b)
			d = "%d keçi · %d koyun (en çok 4) · keçi süt, koyun yün verir" % [an.filter(func(a): return a.t == "goat").size(), an.filter(func(a): return a.t == "sheep").size()]
		elif b.k == "rack":
			d = "%d çardak · %d yiyecek korunuyor" % [g.count("rack"), g.count("rack") * 15]
		elif b.k == "totem":
			d = "Mutluluk +%d · 8 günde bir bilgi verir" % g.faith_bonus()
		elif b.k == "field":
			if b.stage == "ripe": d = "Hasada hazır: 12 yiyecek"
			elif b.stage == "growing": d = "Büyüyor: %%%d" % int(b.g / Game.GROW * 100)
			elif g.season() == 3: d = "Kış: ekim baharda"
			else: d = "Ekim bekliyor" if g.vil.any(func(v): return v.role == "farm") else "Ekim için İşçiler panelinden çiftçi ata"
		else:
			d = Game.BD[b.k].desc
	card_t.text = t
	card_d.text = d
	card.visible = true

func _rn(r: String) -> String:
	return {"": "serbest", "wood": "oduncu", "stone": "taşçı", "gather": "toplayıcı", "farm": "çiftçi", "hunt": "avcı", "fish": "balıkçı", "potter": "çömlekçi", "tool": "alet ustası", "tailor": "dikişçi", "heal": "şifacı", "herd": "çoban"}.get(r, r)
