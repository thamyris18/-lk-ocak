extends PanelContainer
## Tam ekran gelişim ağacı: çağlar sütun, buluşlar kart, ön koşullar çizgi.
## Sağda seçili buluşun ayrıntısı ve "Öğren" düğmesi; üstte Buluşlar / Gelenekler sekmeleri.

const INK := Color("f3e6cf")
const FIRE := Color("f0a63a")
const GOOD := Color("7fc46a")
const CW := 214.0       # kart genişliği
const COLW := 262.0     # sütun aralığı
const Stil := preload("res://scripts/stil.gd")
const NH := 46.0        # kart yüksekliği
const NG := 8.0         # kartlar arası
const TOP := 58.0       # sütun başlığı yüksekliği

var g: Game
var ui
var tab := "tech"
var sel := ""            # seçili buluş
var key := ""            # değişince yeniden çizilir

var kp_lbl: Label
var tabs := {}
var nokta := {}           # sekmede yapılacak bir şey varsa turuncu nokta
var ara                   # Arayışlar sekmesi (arayis_pen.gd)
var tree_wrap: HBoxContainer
var sc: ScrollContainer
var canvas: TreeCanvas
var d_title: Label
var d_im: Control
var d_state: Label
var d_body: Label
var d_btn: Button
var trad_wrap: ScrollContainer
var trad_grid: GridContainer
var trad_cards := {}
var trad_ust: GridContainer
var masal := {}    # biriken bilgi masallarla kültüre döner (Stil.is_karti)
var prep := {}     # çağ hazırlığı

func setup(game: Game, u) -> void:
	g = game
	ui = u
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_theme_stylebox_override("panel", Stil.Deri.yap([12, 8, 12, 10], {"bg": Color(0.105, 0.072, 0.048, 0.99), "r": 0, "dikis": false}))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	# başlık: ad, sekmeler, bilgi, kapat
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	v.add_child(h)
	h.add_child(Stil.resim(ui, "ik_kp", 30))
	var t := Label.new()
	t.text = "Gelişim"
	t.add_theme_font_size_override("font_size", 20)
	t.add_theme_color_override("font_color", FIRE)
	h.add_child(t)
	var sp0 := Control.new()
	sp0.custom_minimum_size = Vector2(8, 0)
	h.add_child(sp0)
	for e in [["tech", "Buluşlar"], ["ara", "Arayışlar"], ["trad", "Gelenekler"]]:
		var b: Button = ui._button(e[1])
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(100, 44)
		b.add_theme_font_size_override("font_size", 14)
		Stil.giydir(b, "sekme")
		var k: String = e[0]
		b.pressed.connect(func(): set_tab(k))
		h.add_child(b)
		tabs[k] = b
		var nk := Nokta.new()
		b.add_child(nk)
		nokta[k] = nk
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(gap)
	kp_lbl = Label.new()
	kp_lbl.add_theme_font_size_override("font_size", 15)
	kp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(kp_lbl)
	var x: Button = ui._button("")
	Stil.kapat(x)
	x.pressed.connect(close)
	h.add_child(x)
	# buluşlar: solda ağaç, sağda ayrıntı
	tree_wrap = HBoxContainer.new()
	tree_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tree_wrap.add_theme_constant_override("separation", 8)
	v.add_child(tree_wrap)
	sc = ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tree_wrap.add_child(sc)
	ui._wheel_boost(sc)
	canvas = TreeCanvas.new()
	canvas.tt = self
	sc.add_child(canvas)
	var dp := PanelContainer.new()
	var dsb := Stil.Deri.yap([14, 11, 14, 12], {"bg": Color(0.175, 0.12, 0.078, 0.97)})
	dp.add_theme_stylebox_override("panel", dsb)
	dp.custom_minimum_size = Vector2(286, 0)
	tree_wrap.add_child(dp)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 6)
	dp.add_child(dv)
	d_title = Label.new()
	d_title.add_theme_font_size_override("font_size", 18)
	d_title.add_theme_color_override("font_color", FIRE)
	d_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 10)
	dv.add_child(dh)
	d_im = Stil.resim(ui, "", 46)
	dh.add_child(d_im)
	d_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dh.add_child(d_title)
	d_state = Label.new()
	d_state.add_theme_font_size_override("font_size", 14)
	dv.add_child(d_state)
	var dsc := ScrollContainer.new()
	dsc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dv.add_child(dsc)
	ui._wheel_boost(dsc)
	d_body = Label.new()
	d_body.add_theme_font_size_override("font_size", 14)
	d_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dsc.add_child(d_body)
	d_btn = ui._button("Öğren")
	Stil.giydir(d_btn, "ana")
	d_btn.custom_minimum_size = Vector2(0, 46)
	d_btn.pressed.connect(_learn)
	dv.add_child(d_btn)
	ara = preload("res://scripts/arayis_pen.gd").new()
	ara.setup(ui, self)
	v.add_child(ara)
	# gelenekler
	trad_wrap = ScrollContainer.new()
	trad_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	trad_wrap.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(trad_wrap)
	ui._wheel_boost(trad_wrap)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 8)
	trad_wrap.add_child(tv)
	var tn := Label.new()
	tn.name = "note"
	tn.add_theme_font_size_override("font_size", 14)
	tn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tn.modulate = Color(1, 1, 1, 0.8)
	tv.add_child(tn)
	var ust := GridContainer.new()   # çağ hazırlığı ile masallar yan yana
	ust.columns = 2
	ust.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ust.add_theme_constant_override("h_separation", 8)
	ust.add_theme_constant_override("v_separation", 8)
	tv.add_child(ust)
	trad_ust = ust
	trad_grid = GridContainer.new()
	trad_grid.columns = 3
	trad_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trad_grid.add_theme_constant_override("h_separation", 8)
	trad_grid.add_theme_constant_override("v_separation", 8)
	tv.add_child(trad_grid)
	for tk in Game.TRAD:
		var c := Stil.is_karti(ui, Stil.GELENEK.get(tk, "ik_kp"), Game.TRAD[tk].n, "Geliştir")
		c.pip = Stil.Pips.new()
		c.alt.add_child(c.pip)
		var k2: String = tk
		c.b.pressed.connect(func():
			var why: String = g.trad_why(k2)
			if not g.trad_up(k2) and why != "":
				ui.show_toast(why, false)
			ui.render_jobs()
			key = ""
			refresh.call_deferred())
		trad_grid.add_child(c.p)
		trad_cards[tk] = c
	# masallar: geç oyunda bilgi boşta birikmesin
	masal = Stil.is_karti(ui, "b_shaman", "Masallar", "Anlat")
	var ma := Stil.sar(Stil.yazi("Bilgi kültüre döner", 13, Color(ui.INK, 0.75)), 13)
	ma.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	masal.alt.add_child(ma)
	masal.b.pressed.connect(func():
		var why: String = g.order_ritual("masal")
		ui.show_toast(("Şaman masallara hazırlanıyor: %d bilgiyle +%d kültür." % [g.rit_kp, 5 * g.rit_kp]) if why == "ok" else "Masallar: " + why, false)
		key = ""
		refresh.call_deferred())
	ust.add_child(masal.p)
	# çağ hazırlığı: yalnız kış kalınca PREP_W kış kazandıran büyük iş
	prep = Stil.is_karti(ui, "ic_cekic", "Çağ hazırlığı", "Yap")
	prep.a = Stil.sar(Stil.yazi("", 13, Color(ui.INK, 0.75)), 13)
	prep.a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prep.alt.add_child(prep.a)
	prep.b.pressed.connect(func():
		var why: String = g.prep_why()
		if not g.prep_do():
			ui.show_toast("Çağ hazırlığı: " + why, false)
		key = ""
		refresh.call_deferred())
	ust.add_child(prep.p)
	ust.move_child(prep.p, 0)

func open() -> void:
	g = ui.g
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = true
	if sel == "" or g.tech.has(sel):
		sel = _suggest()
	# son bakılan sekme; orada iş yoksa ve başka sekmede varsa o açılır
	var yap: Dictionary = ui.gelisim_is()
	if not yap[tab]:
		for t in ["tech", "ara", "trad"]:
			if yap[t]:
				tab = t
				break
	if tab == "ara" and not Game.Ara.acik(g):
		tab = "tech"
	set_tab(tab if g.age >= 1 else "tech")
	key = ""
	refresh()
	# şimdiki çağın sütunu görünsün
	await get_tree().process_frame
	sc.scroll_horizontal = int(maxf(0.0, 20.0 + g.age * COLW - 40.0))
	var p := canvas.node_rect(sel)
	sc.scroll_vertical = 0
	if p.size.x > 0 and p.end.y > sc.size.y - 10:
		# seçili kart görünmüyorsa yalnız gerektiği kadar kaydır (sütun başlıkları mümkün olduğunca görünsün)
		sc.scroll_vertical = int(p.end.y - sc.size.y + 16)

func close() -> void:
	visible = false

func set_tab(k: String) -> void:
	tab = k
	for t in tabs:
		tabs[t].button_pressed = t == k
	tree_wrap.visible = k == "tech"
	trad_wrap.visible = k == "trad"
	ara.visible = k == "ara"
	key = ""
	refresh()

## önerilen buluş: alınabilenlerden ucuz olan; yoksa sıradaki çağ geçidi
func _suggest() -> String:
	var best := ""
	var bc := 999
	for x in Game.TECH:
		if not g.tech.has(x.k) and g.tech_why(x) == "":
			# şimdiki çağın buluşları önce (sütun ekranda), sonra ucuz olan
			var sc2: int = int(x.cost) + (0 if int(x.age) == g.age else 100)
			if sc2 < bc:
				bc = sc2
				best = x.k
	if best != "":
		return best
	for x in Game.TECH:
		if x.has("up") and int(x.up) == g.age + 1:
			return x.k
	return ""

func state(x: Dictionary) -> int:
	# 0 öğrenildi, 1 alınabilir (bilgi yetiyor), 2 alınabilir ama bilgi az, 3 koşul eksik, 4 gelecek çağ
	if g.tech.has(x.k):
		return 0
	if int(x.age) > g.age:
		return 4
	if g.tech_why(x) != "":
		return 3
	return 1 if g.kp >= int(x.cost) else 2

func refresh() -> void:
	g = ui.g
	if not visible or g == null:
		return
	var k := "%d|%d|%s|%d|%d|%d|%d|%d|%d|%s|%s|%s" % [size.x, ui.yazi_boy.kat, tab, g.kp, g.tech.size(), g.age, int(g.st.get("cu", 0)), int(g.st.get("sn", 0)), g.day, sel, str(g.trad), (g.ritual_why("masal") + g.prep_why()) if tab == "trad" else (ara.anahtar(g) if tab == "ara" else "")] + str(g.cag_sinir)
	if k == key:
		return
	key = k
	kp_lbl.text = "Bilgi: %d · %s" % [g.kp, Game.AGES[g.age]]
	tabs.trad.disabled = g.age < 1
	tabs.ara.disabled = not Game.Ara.acik(g)
	var yap: Dictionary = ui.gelisim_is()
	for t in nokta:
		nokta[t].visible = yap[t] and t != tab
	if tab == "tech":
		canvas.relayout()
		_detail()
	elif tab == "ara":
		ara.yaz()
	else:
		_trads()

func _detail() -> void:
	var x: Dictionary = g.tech_def(sel) if sel != "" else {}
	if x.is_empty():
		d_im.visible = false
		d_title.text = "Bir buluş seç"
		d_state.text = ""
		d_body.text = "Soldaki kartlara dokun. Yeşil kartlar öğrenildi, parlak kenarlılar şimdi alınabilir. Çizgiler ön koşulları gösterir; her çağın sonundaki büyük kart yeni çağa geçiştir."
		d_btn.visible = false
		return
	d_btn.visible = true
	d_title.text = x.name
	d_im.visible = true
	d_im.ad = Stil.BULUS.get(x.k, "ik_kp")
	var s := state(x)
	var col: Color = [GOOD, FIRE, INK, Color(1, 0.6, 0.5), Color(1, 1, 1, 0.55)][s]
	d_state.add_theme_color_override("font_color", col)
	d_state.text = ["Öğrenildi", "Şimdi alınabilir", "Bilgi yetmiyor (%d/%d)" % [g.kp, int(x.cost)], "Koşul eksik", "Sonraki çağlarda"][s] + " · " + Game.AGES[int(x.age)]
	var txt: String = x.d
	if x.has("req"):
		txt += "\n\nÖn koşul: %s%s" % [g.tech_def(x.req).name, " (öğrenildi)" if g.tech.has(x.req) else ""]
	if x.has("need") and s != 0 and (not x.has("up") or g.age_reqs(x).is_empty()):   # köy şartları listesinde zaten yazar
		txt += "\nBu çağdan en az %d buluş (%d/%d)" % [int(x.need), g._age_done(int(x.age)), int(x.need)]
	if s != 0 and x.has("up"):
		var rq: Array = g.age_reqs(x)
		if not rq.is_empty():
			var olan := []
			txt += "\n\nÇağa geçmek için:"
			for q in rq:
				if q[1]:
					olan.append(q[0])
				else:
					txt += "\n• %s: %d/%d" % [q[0], q[2], q[3]]
			if not olan.is_empty():
				txt += "\nKöy hazır, bütün şartlar tamam." if olan.size() == rq.size() else "\nHazır olanlar: " + ", ".join(olan)
	var sinirda: bool = s != 0 and x.has("up") and int(x.up) >= g.cag_sinir
	if sinirda:
		txt += "\n\nDeneme bu çağda biter. Yeni çağ tam sürümde açılır."
	if s == 3:
		var why: String = g.tech_why(x)
		if why != "" and not why.begins_with("Köy henüz"):
			txt += "\n\n" + why
	d_body.text = txt
	var extra := ""
	if int(x.get("cu", 0)) > 0:
		extra += " · %d bakır" % int(x.cu)
	if int(x.get("sn", 0)) > 0:
		extra += " · %d kalay" % int(x.sn)
	d_btn.text = "Öğrenildi" if s == 0 else "Öğren · %d bilgi%s" % [int(x.cost), extra]
	d_btn.disabled = s != 1
	if sinirda and s == 1:
		d_btn.text = "Yeni çağa geç · tam sürüm"

func _learn() -> void:
	if sel == "":
		return
	if g.research(sel):
		ui.render_tech()
		var nx := _suggest()
		if nx != "":
			sel = nx
		key = ""
		refresh()
		if g.age_new >= 0:
			close()   # çağ töreni penceresi açılacak

func _trads() -> void:
	var note: Label = trad_wrap.get_child(0).get_node("note")
	var ac: bool = g.age >= 1
	trad_grid.visible = ac
	trad_ust.visible = ac
	if not ac:
		note.text = "Gelenekler Orta Taş Çağı'nda açılır."
		return
	note.text = "Her kademe o işi kalıcı güçlendirir. Kademe sınırı şimdi %d, çağ ilerledikçe artar." % g.trad_max()
	var pa: int = g.prep_age()
	prep.p.visible = pa >= 0
	trad_ust.columns = Stil.sutun(ui, size.x, 255.0, 2 if pa >= 0 else 1)
	if pa >= 0:
		var pw: String = g.prep_why()
		var pc: Dictionary = g.prep_cost(pa)
		prep.n.text = Game.PREP[pa].n
		Stil.sig_ayar(prep.n)
		prep.a.text = "Çağ hazırlığı · kazanılan %d/%d kış" % [g.prep_got(pa), g.prep_cap(pa)]
		Stil.sig_ayar(prep.a)
		var eksik: bool = pw == "" or pw.ends_with(" gerek")   # bedel zaten simgelerde: neden yazılmaz
		_kazanc(prep.e, "%s %d kış yakın" % [Game.AGES[pa], Game.PREP_W] if eksik else Game.buyuk(pw), eksik)
		Stil.bedel(ui, prep.bd, [["w", pc.w, int(g.st.w) >= pc.w], ["s", pc.s, int(g.st.s) >= pc.s], ["f", pc.f, g.sofra() >= pc.f], ["kp", pc.kp, g.kp >= pc.kp]] if eksik else [], 14, 18.0)
		prep.b.disabled = pw != ""
	var mw: String = g.ritual_why("masal")
	var mk: int = g.masal_kp()
	var me: bool = mw == "ok" or mw.ends_with(" gerek")
	_kazanc(masal.e, "+%d kültür · %d günde bir" % [5 * mk, g.rit_gap("masal")] if me else Game.buyuk(mw), me)
	Stil.bedel(ui, masal.bd, [["kp", mk, g.kp >= mk]] if me else [], 14, 18.0)
	masal.b.disabled = mw != "ok"
	trad_grid.columns = Stil.sutun(ui, size.x, 255.0, 3)
	for tk in Game.TRAD:
		var c: Dictionary = trad_cards[tk]
		var lv: int = g.trad_lv(tk)
		var cost: Array = g.trad_cost(tk)
		c.pip.lv = lv
		c.pip.mx = g.trad_max()
		c.pip.queue_redraw()
		# "toplama %24 › %32 hızlı": şimdiki ve sonraki kademe
		var bir: int = g.trad_pct(tk) / maxi(1, lv) if lv > 0 else (10 if tk in ["sifa", "ocak"] else 8)
		var dur: bool = lv >= g.trad_max()
		var yuz: String = "%" + str(lv * bir) if dur else (("%" + str(lv * bir) + " › ") if lv > 0 else "") + "%" + str((lv + 1) * bir)
		_kazanc(c.e, Game.buyuk(Game.TRAD[tk].d.replace("%%%d", yuz)), not dur)
		Stil.bedel(ui, c.bd, [] if dur else [["kp", cost[0], g.kp >= cost[0]], [cost[1], cost[2], int(g.st[cost[1]]) >= cost[2]]], 14, 18.0)
		c.b.text = "Tamam" if lv >= 5 else ("Sonraki çağ" if dur else "Geliştir")
		c.b.disabled = g.trad_why(tk) != ""

## kartın alt satırı: kazanç yeşil, engel soluk yazılır
func _kazanc(l: Label, t: String, iyi: bool) -> void:
	l.text = t
	l.add_theme_color_override("font_color", Stil.IYI if iyi else Color(ui.INK, 0.72))
	Stil.sig_ayar(l)

func _unhandled_key_input(e: InputEvent) -> void:
	if visible and e.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()

## sekmenin köşesinde "burada yapılacak bir şey var" noktası
class Nokta extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false
		set_anchors_preset(Control.PRESET_TOP_RIGHT)
		offset_left = -13
		offset_right = -3
		offset_top = 3
		offset_bottom = 13
	func _draw() -> void:
		draw_circle(Vector2(5, 5), 5.0, Color("2a1a0a"), true, -1.0, true)
		draw_circle(Vector2(5, 5), 3.8, Color("8fd14f"), true, -1.0, true)

## ağacın çizildiği tuval: kartlar, çizgiler, sütun başlıkları; dokununca seçer
class TreeCanvas extends Control:
	var tt
	var pos := {}          # buluş -> Rect2
	var press := Vector2(-1, -1)
	var press_g := Vector2.ZERO
	var s0 := Vector2.ZERO
	var axis := 0          # 0 karar yok, 1 yatay, 2 dikey: sürükleme tek yöne kilitlenir
	var sb := {}

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		for s in 5:
			var b := StyleBoxFlat.new()
			b.set_corner_radius_all(10)
			b.set_border_width_all(1)
			match s:
				0:
					b.bg_color = Color(0.16, 0.27, 0.14, 0.95)
					b.border_color = Color(0.5, 0.78, 0.42, 0.7)
				1:
					b.bg_color = Color(0.3, 0.2, 0.1, 0.98)
					b.border_color = Color("f0a63a")
					b.set_border_width_all(2)
				2:
					b.bg_color = Color(0.22, 0.16, 0.1, 0.96)
					b.border_color = Color(1, 0.86, 0.63, 0.35)
				3:
					b.bg_color = Color(0.15, 0.11, 0.08, 0.95)
					b.border_color = Color(1, 1, 1, 0.12)
				4:
					b.bg_color = Color(0.11, 0.09, 0.07, 0.9)
					b.border_color = Color(1, 1, 1, 0.07)
			sb[s] = b

	func node_rect(k: String) -> Rect2:
		return pos.get(k, Rect2())

	func relayout() -> void:
		pos = {}
		var hmax := 0.0
		for a in Game.AGES.size():
			var x0 := 16.0 + a * COLW
			var y := TOP + 8.0
			var gate = null
			for x in Game.TECH:
				if int(x.age) != a:
					continue
				if x.has("up"):
					gate = x
					continue
				pos[x.k] = Rect2(x0, y, CW, NH)
				y += NH + NG
			if gate != null:
				y += 10.0
				pos[gate.k] = Rect2(x0, y, CW, NH + 12)
				y += NH + 12 + NG
			hmax = maxf(hmax, y)
		custom_minimum_size = Vector2(16.0 + Game.AGES.size() * COLW, hmax + 12)
		queue_redraw()

	func _gui_input(e: InputEvent) -> void:
		# dokunmatik olaylar kaydırma kutusuna gitmesin (savrulma ve çapraz kayma); kaydırmayı burada yaparız
		if e is InputEventScreenTouch or e is InputEventScreenDrag:
			accept_event()
			return
		var sc: ScrollContainer = tt.sc
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				press = e.position
				press_g = e.global_position
				s0 = Vector2(sc.scroll_horizontal, sc.scroll_vertical)
				axis = 0
			else:
				if press.x >= 0 and axis == 0:
					for k in pos:
						if pos[k].grow(3).has_point(e.position):
							tt.sel = k
							tt.key = ""
							tt.refresh()
							break
				press = Vector2(-1, -1)
				axis = 0
			accept_event()
		elif e is InputEventMouseMotion and press.x >= 0 and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			var d: Vector2 = e.global_position - press_g
			if axis == 0 and d.length() > 10.0:
				axis = 1 if absf(d.x) > absf(d.y) else 2
			if axis == 1:
				sc.scroll_horizontal = int(s0.x - d.x)
			elif axis == 2:
				sc.scroll_vertical = int(s0.y - d.y)
			accept_event()

	func _draw() -> void:
		var g: Game = tt.g
		var f := get_theme_font("font", "Label")
		# sütun başlıkları
		for a in Game.AGES.size():
			var x0 := 16.0 + a * COLW
			var r := Rect2(x0 - 6, 4, CW + 12, TOP - 8)
			var cur: bool = a == g.age
			var bg := Color(0.32, 0.2, 0.08, 0.9) if cur else (Color(0.14, 0.2, 0.12, 0.8) if a < g.age else Color(0.12, 0.1, 0.08, 0.8))
			var hb := StyleBoxFlat.new()
			hb.bg_color = bg
			hb.set_corner_radius_all(10)
			hb.border_color = Color("f0a63a") if cur else Color(1, 1, 1, 0.08)
			hb.set_border_width_all(2 if cur else 1)
			draw_style_box(hb, r)
			_yaz(f, Vector2(x0 + 4, 24), tr(Game.AGES[a]), CW, 16, Color("f0a63a") if cur else INK)
			var sub: String = Game.ERA[a].n   # şimdiki çağ turuncu, geçilen yeşil
			_yaz(f, Vector2(x0 + 4, 42), tr(sub), CW, 14, Color(1, 1, 1, 0.7))
			# sütun ayıracı
			if a > 0:
				draw_line(Vector2(x0 - 24, TOP), Vector2(x0 - 24, size.y - 6), Color(1, 1, 1, 0.05), 1.0)
		# ön koşul çizgileri (kartların altında)
		for x in Game.TECH:
			if x.has("req") and pos.has(x.req) and pos.has(x.k):
				_edge(pos[x.req], pos[x.k], g.tech.has(x.req), x.k == tt.sel or x.req == tt.sel)
			if x.has("up") and pos.has(x.k):
				# çağ geçidinden sonraki sütun başlığına ok
				# kısa ok: geçit kartından sonraki sütuna doğru (uzun eğri çizgiler kalabalık ediyordu)
				var nx := int(x.up)
				if nx < Game.AGES.size():
					var a: Rect2 = pos[x.k]
					var p0 := Vector2(a.end.x + 4, a.get_center().y)
					var p1 := p0 + Vector2(COLW - CW - 16, 0)
					var c := Color("f0a63a", 0.85) if g.tech.has(x.k) else Color(1, 1, 1, 0.6 if x.k == tt.sel else 0.25)
					draw_line(p0, p1 - Vector2(6, 0), c, 3.0)
					draw_colored_polygon(PackedVector2Array([p1, p1 + Vector2(-10, -7), p1 + Vector2(-10, 7)]), c)
		# kartlar
		for x in Game.TECH:
			if not pos.has(x.k):
				continue
			var r: Rect2 = pos[x.k]
			var s: int = tt.state(x)
			var gate: bool = x.has("up")
			var st: StyleBoxFlat = sb[s]
			if gate and s != 0:
				st = st.duplicate()
				st.border_color = Color("f0a63a", 0.9 if s <= 2 else 0.4)
				st.set_border_width_all(2)
			draw_style_box(st, r)
			if x.k == tt.sel:
				var o := StyleBoxFlat.new()
				o.draw_center = false
				o.set_corner_radius_all(12)
				o.border_color = Color(1, 0.92, 0.7)
				o.set_border_width_all(2)
				draw_style_box(o, r.grow(3))
			var ink := INK if s <= 2 else Color(1, 1, 1, 0.78 if s == 3 else 0.62)   # kilitli kart da okunmalı
			var name_x := r.position.x + 46
			var im_r := Rect2(r.position + Vector2(7, 5), Vector2(33, r.size.y - 10))
			Stil.ciz(self, tt.ui.main.view, Stil.BULUS.get(x.k, "ik_kp"), im_r, Color(1, 1, 1, [1.0, 1.0, 0.95, 0.7, 0.5][s]), s < 3)
			# durum simgesi
			var ic := Vector2(r.end.x - 14, r.end.y - 14)
			match s:
				0:
					draw_circle(ic, 8.0, Color(0.42, 0.72, 0.36))
					draw_polyline(PackedVector2Array([ic + Vector2(-4, 0), ic + Vector2(-1, 3), ic + Vector2(4, -3)]), Color(0.08, 0.15, 0.06), 2.0)
				1:
					draw_circle(ic, 7.0, Color("f0a63a"))
				2:
					draw_arc(ic, 6.5, 0, TAU, 20, Color("f0a63a", 0.8), 1.5)
				_:
					draw_rect(Rect2(ic + Vector2(-5, -1), Vector2(10, 7)), Color(1, 1, 1, 0.35))
					draw_arc(ic + Vector2(0, -2), 3.5, PI, TAU, 10, Color(1, 1, 1, 0.35), 1.5)
			var fs := 16 if gate else 15
			_yaz(f, Vector2(name_x, r.position.y + (21 if not gate else 26)), tr(x.name), r.end.x - 5.0 - name_x, fs, Color("f0a63a") if gate and s != 4 else ink)
			var sub := "Öğrenildi" if s == 0 else "%d bilgi" % int(x.cost)
			if s != 0 and int(x.get("cu", 0)) > 0:
				sub += " · %d bakır" % int(x.cu)
			if s != 0 and int(x.get("sn", 0)) > 0:
				sub += " · %d kalay" % int(x.sn)
			if gate:
				sub = ("Çağ atlandı" if s == 0 else sub)
			_yaz(f, Vector2(name_x, r.position.y + (39 if not gate else 46)), tr(sub), r.size.x - 66, 13, Color(1, 1, 1, 0.68) if s != 1 else Color("f0a63a"))

	## kutusuna sığmayan yazı küçülür (çeviride uzun ad kesiliyordu)
	func _yaz(f: Font, p: Vector2, t: String, en: float, boy: int, renk: Color) -> void:
		while boy > 9 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x > en:
			boy -= 1
		draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, en, boy, renk)

	func _edge(a: Rect2, b: Rect2, on: bool, hl: bool) -> void:
		# seçili buluşa bağlı çizgiler parlak, ötekiler soluk (sütunları kesen çizgiler kalabalık etmesin)
		var c := Color("7fc46a", 0.95 if hl else 0.3) if on else Color(1, 1, 1, 0.65 if hl else 0.1)
		if absf(a.position.x - b.position.x) < 1.0:
			# aynı sütun: solda kıvrılan çizgi
			var p0 := Vector2(a.position.x, a.get_center().y)
			var p1 := Vector2(b.position.x, b.get_center().y)
			var m := minf(p0.x, p1.x) - 10
			draw_polyline(PackedVector2Array([p0, Vector2(m, p0.y), Vector2(m, p1.y), p1]), c, 2.0)
			draw_colored_polygon(PackedVector2Array([p1, p1 + Vector2(-6, -4), p1 + Vector2(-6, 4)]), c)
		else:
			var p0 := Vector2(a.end.x, a.get_center().y)
			var p1 := Vector2(b.position.x, b.get_center().y)
			_curve(p0, p1, c, 2.0)
			draw_colored_polygon(PackedVector2Array([p1, p1 + Vector2(-7, -4), p1 + Vector2(-7, 4)]), c)

	func _curve(p0: Vector2, p1: Vector2, c: Color, w: float) -> void:
		var pts := PackedVector2Array()
		var dx := (p1.x - p0.x) * 0.5
		for i in 17:
			var t := i / 16.0
			var q0 := p0.lerp(p0 + Vector2(dx, 0), t)
			var q1 := (p0 + Vector2(dx, 0)).lerp(p1 - Vector2(dx, 0), t)
			var q2 := (p1 - Vector2(dx, 0)).lerp(p1, t)
			pts.append(q0.lerp(q1, t).lerp(q1.lerp(q2, t), t))
		draw_polyline(pts, c, w, true)
