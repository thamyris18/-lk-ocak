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
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 8)
	safe.add_child(col)

	# kaynaklar
	var rp := _panel()
	rp.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(rp)
	var rh := HBoxContainer.new()
	rh.add_theme_constant_override("separation", 10)
	rp.add_child(rh)
	for e in [["w", "ic_wood"], ["s", "ic_stone"], ["f", "ic_berry"], ["pot", "ic_pot"], ["p", "ic_people"], ["h", "ic_happy"]]:
		var box := HBoxContainer.new()
		box.add_theme_constant_override("separation", 3)
		box.add_child(_icon(e[1]))
		var l := Label.new()
		l.add_theme_font_size_override("font_size", 17)
		box.add_child(l)
		lbl[e[0]] = l
		rh.add_child(box)

	# zaman, hız, menü
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(row)
	var tp := _panel()
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 0)
	tp.add_child(tv)
	tday = Label.new()
	tday.add_theme_font_size_override("font_size", 16)
	tday.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tsea = Label.new()
	tsea.add_theme_font_size_override("font_size", 13)
	tsea.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tv.add_child(tday)
	tv.add_child(tsea)
	row.add_child(tp)
	var seg := HBoxContainer.new()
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
	row.add_child(seg)
	var mb := _button("Yeni")
	mb.custom_minimum_size = Vector2(56, 44)
	var confirm := [0]
	mb.pressed.connect(func():
		if Time.get_ticks_msec() - confirm[0] < 3000:
			confirm[0] = 0
			mb.text = "Yeni"
			new_game.emit()
		else:
			confirm[0] = Time.get_ticks_msec()
			mb.text = "Emin?")
	row.add_child(mb)

	# bildirimler
	toasts = VBoxContainer.new()
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toasts.add_theme_constant_override("separation", 6)
	toasts.alignment = BoxContainer.ALIGNMENT_BEGIN
	col.add_child(toasts)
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
	toasts.add_sibling(hint)
	col.move_child(hint, toasts.get_index())

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(spacer)

	# bilgi kartı
	card = _panel()
	card.visible = false
	var ch := HBoxContainer.new()
	card.add_child(ch)
	var cv := VBoxContainer.new()
	cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch.add_child(cv)
	card_t = Label.new()
	card_t.add_theme_font_size_override("font_size", 17)
	card_t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_d = Label.new()
	card_d.add_theme_font_size_override("font_size", 14)
	card_d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_d.modulate = Color(1, 1, 1, 0.85)
	cv.add_child(card_t)
	cv.add_child(card_d)
	var cx := _button("×")
	cx.custom_minimum_size = Vector2(40, 40)
	cx.pressed.connect(func(): main.view.sel = null)
	ch.add_child(cx)
	col.add_child(card)

	# inşa paneli
	build_sheet = _sheet("İnşa et")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	build_sheet.get_child(0).add_child(grid)
	for k in Game.BORDER:
		var b := _button("")
		b.custom_minimum_size = Vector2(0, 64)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var c: Dictionary = Game.BD[k].cost
		b.text = "%s\n%d odun%s" % [Game.BD[k].name, c.w, (", %d taş" % c.s) if c.s > 0 else ""]
		b.tooltip_text = Game.BD[k].desc
		var kk: String = k
		b.pressed.connect(func():
			if not g.afford(kk):
				show_toast("%s: %d odun%s gerekli." % [Game.BD[kk].name, c.w, (", %d taş" % c.s) if c.s > 0 else ""], false)
				return
			open_sheet(null)
			build_chosen.emit(kk))
		grid.add_child(b)
		build_btns[k] = b
	col.add_child(build_sheet)

	# işçi paneli
	jobs_sheet = _sheet("İşçiler")
	free_lbl = Label.new()
	jobs_sheet.get_child(0).get_child(0).add_child(free_lbl)
	jobs_sheet.get_child(0).get_child(0).move_child(free_lbl, 1)
	for R in Game.ROLES:
		var r := HBoxContainer.new()
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 0)
		var n := Label.new()
		n.text = R.name
		var note := Label.new()
		note.add_theme_font_size_override("font_size", 13)
		note.modulate = Color(1, 1, 1, 0.7)
		v.add_child(n)
		v.add_child(note)
		r.add_child(v)
		var minus := _button("−")
		minus.custom_minimum_size = Vector2(44, 44)
		var cnt := Label.new()
		cnt.custom_minimum_size = Vector2(28, 0)
		cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var plus := _button("+")
		plus.custom_minimum_size = Vector2(44, 44)
		var rk: String = R.k
		minus.pressed.connect(func(): _change_job(rk, -1))
		plus.pressed.connect(func(): _change_job(rk, 1))
		r.add_child(minus)
		r.add_child(cnt)
		r.add_child(plus)
		jobs_sheet.get_child(0).add_child(r)
		job_rows[rk] = {"note": note, "cnt": cnt, "minus": minus, "plus": plus, "row": r}
	col.add_child(jobs_sheet)

	# ana düğmeler
	var mainrow := HBoxContainer.new()
	mainrow.add_theme_constant_override("separation", 8)
	var bb := _button("İnşa et")
	bb.custom_minimum_size = Vector2(0, 52)
	bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bb.pressed.connect(func(): main.set_mode(""); open_sheet(build_sheet))
	var jb := _button("İşçiler")
	jb.custom_minimum_size = Vector2(0, 52)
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
	free_badge.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	free_badge.position = Vector2(-34, -12)
	jb.add_child(free_badge)
	mainrow.add_child(bb)
	mainrow.add_child(jb)
	col.add_child(mainrow)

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
	return build_sheet.visible or jobs_sheet.visible

func open_sheet(s) -> void:
	var show: bool = s != null and not s.visible
	build_sheet.visible = false
	jobs_sheet.visible = false
	if show:
		s.visible = true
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

func show_toast(msg: String, warn: bool) -> void:
	var p := _panel(Color(0.27, 0.08, 0.04, 0.92) if warn else PANEL)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.text = msg
	l.add_theme_font_size_override("font_size", 14)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(min(340, 9 * msg.length()), 0)
	p.add_child(l)
	toasts.add_child(p)
	while toasts.get_child_count() > 3:
		var o := toasts.get_child(0)
		toasts.remove_child(o)
		o.queue_free()
	var tw := create_tween()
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
	tday.text = "Gün %d%s%s" % [g.day + 1, " · gece" if g.is_night() else "", " · kurtlar!" if g.wolves_active() else ""]
	tsea.text = "%s, yıl %d%s" % [Game.SEASONS[g.season()], g.day / (Game.SDAYS * 4) + 1, " · " + Game.WEATHER[g.weather.k] if g.weather != null else ""]
	for k in build_btns:
		build_btns[k].modulate = Color(1, 1, 1, 1.0 if g.afford(k) else 0.45)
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
				"hunt": task = "Geyik avlıyor"
				"fight": task = "Kurtla savaşıyor"
				"flee": task = "Kurtlardan kaçıyor"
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
	return {"": "serbest", "wood": "oduncu", "stone": "taşçı", "gather": "toplayıcı", "farm": "çiftçi", "hunt": "avcı", "fish": "balıkçı", "potter": "çömlekçi"}.get(r, r)
