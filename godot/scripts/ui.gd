extends CanvasLayer
## Arayüz: kaynaklar, zaman, hız, inşa ve işçi panelleri, bilgi kartı, bildirimler.

signal build_chosen(k: String)
signal new_game(diff: int, tut: bool, scen: String)

var g: Game
var main: Node
const INK := Color("f3e6cf")
const FIRE := Color("f0a63a")
const PANEL := Color(0.16, 0.11, 0.07, 0.9)
const EDGE := Color(1, 0.86, 0.63, 0.25)
const Stil := preload("res://scripts/stil.gd")
const Ipu := preload("res://scripts/ipucu.gd")
const Hakkinda := preload("res://scripts/hakkinda.gd")

var lbl := {}
var tday: Label
var tsea: Label
var dur_b: Button        # duraklat / sürdür
var hiz_b: Button        # 1× ile 3× arasında geçer; kendiliğinden yavaşlayınca turuncu 1× yazar
var yav_im: Control      # hız düğmesindeki "yavaşladı" işareti
var son_hiz := Game.HIZLI   # duraklatmadan önceki hız
var ust_rh: HBoxContainer
const Yazi := preload("res://scripts/yazi.gd")
var yazi_boy: RefCounted   # yazı boyu ayarı
var kok: Control
func root_theme() -> Theme:
	return kok.theme
var ust_bar: HBoxContainer
const PW := 466.0        # sağdaki panelin genişliği
const UST := 54.0        # üst şeridin altı: harita, görev, panel buradan başlar
var build_sheet: PanelContainer
var jobs_sheet: PanelContainer
var job_rows := {}
var free_lbl: Label
var free_badge: Label
var card: PanelContainer
var card_t: Label
var card_yuz: Control
var card_v: VBoxContainer
var card_im: Control
var card_d: Label
var toasts: VBoxContainer
var ev_art: Control
var win_art: Control
var dim: ColorRect
var hint: PanelContainer
var hint_lbl: Label
var over_box: PanelContainer
var over_don: Button
var over_lbl: Label
var build_btns := {}
var build_grid: GridContainer
var build_note: Label
var bcat := "koy"
var bcat_btns := {}
var bicon_age := -1
var bsira := ""
## inşa kategorileri (Game.BORDER sırası korunur)
const BCAT := {
	"koy": {"n": "Köy", "i": "b_hut", "k": ["hut", "store", "odunluk", "forester", "well", "road", "kopru", "field", "yik"], "d": "Barınak, depo, orman, yakacak, su ve yollar."},
	"yiy": {"n": "Yiyecek", "i": "ic_berry", "k": ["lodge", "fish", "sepet", "iskele", "ogut", "firin", "rack", "pen", "bahce", "ari"], "d": "Av, balık, ekmek, ağıl, meyve ve bal."},
	"zan": {"n": "Zanaat", "i": "ic_pot", "k": ["pottery", "workshop", "gergi", "tezgah", "tailor", "dokum", "healer", "otcu", "market"], "d": "Çömlek, alet, deri, kumaş, maden, şifa ve ticaret."},
	"inan": {"n": "İnanç", "i": "b_totem", "k": ["grave", "totem", "shaman", "menhir", "anit"], "d": "Kültür, mutluluk ve kabilenin mirası."},
	"sav": {"n": "Savunma", "i": "ik_yay", "k": ["fence", "wall", "swall", "kapi", "trap", "tower", "set", "yik"], "d": "Kurtlara, akıncılara ve taşkına karşı."},
	"sus": {"n": "Süs", "i": "b_flama", "k": ["oyun", "mesale", "ciceklik", "kutuk", "flama", "kafatasi"], "d": "Köyü güzelleştirir, köylülerin keyfine biraz katar."},
	"bol": {"n": "Bölge", "i": "r_oak0", "k": ["zone_nocut", "zone_gather", "zone_del", "yik"], "d": "Haritada alan çiz: köylüler buna göre çalışır."},
}
const BCAT_ORDER := ["koy", "yiy", "zan", "inan", "sav", "sus", "bol"]
var side: VBoxContainer
var hint_ok: Button
var mid_box: VBoxContainer
const MINOR := ["becerisinde", "büyüdü, artık", "Otomatik kural", "dinlenmeye bırakıldı", "silahsız kaldı", "yeniden ekime hazır"]
var side_gap: Control
var mainrow: HBoxContainer   # sağ alttaki dört ana düğme
var turn: ColorRect
var safe: MarginContainer
var tech_sheet: PanelContainer
var tree   # tam ekran gelişim ağacı (tech_tree.gd)
var tech_rows := {}
var kp_lbl: Label
var kp_badge: Label
var ust_c := {}   # üst şeritteki doluluk çubukları
var gok: Control   # günün saati
var acilis

func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _make_theme()
	kok = root
	yazi_boy = Yazi.new(self, int(main.cfg.get("yazi", -1)))
	add_child(root)
	_boost_wheels.call_deferred()
	safe = MarginContainer.new()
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
	top.add_theme_constant_override("separation", 4)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	lay.add_child(top)
	var rp := _panel(PANEL, true)
	rp.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(rp)
	var rh := HBoxContainer.new()
	rh.add_theme_constant_override("separation", 8)
	rp.add_child(rh)
	ust_rh = rh
	ust_bar = top
	ust_rp = rp
	# yalnız her an bakılan yedi değer; öteki mallar bir dokunuşla Depo penceresinde
	for e in [["f", "ic_berry"], ["wa", "ic_drop"], ["w", "ic_wood"], ["yk", "ik_yak"], ["s", "ic_stone"], ["p", "ic_people"], ["h", "ic_happy"]]:
		var box := HBoxContainer.new()
		box.add_theme_constant_override("separation", 3)
		box.add_child(Stil.resim(self, e[1], 24) if e[0] == "yk" else _icon(e[1]))
		var l := Label.new()
		l.add_theme_font_size_override("font_size", 18)
		var bv := VBoxContainer.new()
		bv.add_theme_constant_override("separation", -1)
		bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.add_child(l)
		var dc := Stil.cubuk(0.0, FIRE, 26, 4)   # doluluk: depo, su yeri, kulübe yeri, keyif
		bv.add_child(dc)
		ust_c[e[0]] = dc
		box.add_child(bv)
		lbl[e[0]] = l
		rh.add_child(box)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.set_meta("k", e[0])
	# dokununca kısa açıklama: şeridin her yeri sayılır, parmağa en yakın değer açılır
	rp.mouse_filter = Control.MOUSE_FILTER_STOP
	rp.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			var x: float = rp.global_position.x + ev.position.x
			var en: Control = rh.get_child(0)
			for q: Control in rh.get_children():
				if absf(q.get_global_rect().get_center().x - x) < absf(en.get_global_rect().get_center().x - x):
					en = q
			acikla(en.get_meta("k"), en))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(gap)
	var tp := _panel(PANEL, true)
	tp.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", -5)
	var tkap := HBoxContainer.new()
	tkap.add_theme_constant_override("separation", 7)
	gok = Stil.Gokyuzu.new()
	gok.custom_minimum_size = Vector2(36, 36)
	gok.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tkap.add_child(gok)
	tkap.add_child(tv)
	tp.add_child(tkap)
	ust_tp = tp
	ust_tv = tv
	tp.mouse_filter = Control.MOUSE_FILTER_STOP
	tp.gui_input.connect(func(ev):   # ayrıntı: yıl, hava, kışa hazırlık
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			acikla("gun", tp))
	tday = Label.new()
	tday.add_theme_font_size_override("font_size", 16)
	tday.clip_text = true
	tday.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tday.custom_minimum_size = Vector2(150, 0)
	tsea = Label.new()
	tsea.add_theme_font_size_override("font_size", 14)
	tv.add_child(tday)
	tv.add_child(tsea)
	top.add_child(tp)
	var seg := HBoxContainer.new()
	seg.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	seg.add_theme_constant_override("separation", 4)
	dur_b = _button("")
	dur_b.tooltip_text = "Duraklat / sürdür"
	dur_b.toggle_mode = true
	var dd := Dur.new()
	dd.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dur_b.add_child(dd)
	dur_b.pressed.connect(func():
		if tut_bekle():   # öğreticinin ilk adımında zaman zaten durur: düğme başlatır
			_tut_next()
			return
		g.speed = son_hiz if g.speed == 0 else 0
		_sync_speed())
	hiz_b = _button("3×")
	hiz_b.tooltip_text = "Hız"
	hiz_b.add_theme_font_size_override("font_size", 18)
	yav_im = Yavas.new()
	yav_im.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	yav_im.visible = false
	hiz_b.add_child(yav_im)
	hiz_b.pressed.connect(func():
		if tut_bekle():
			_tut_next()
			return
		main.hiz_bas(son_hiz)
		_sync_speed())
	for b in [dur_b, hiz_b]:
		b.custom_minimum_size = Vector2(50, 48)
		seg.add_child(b)
	top.add_child(seg)
	var mb := _button("")
	mb.tooltip_text = "Menü"
	mb.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	mb.custom_minimum_size = Vector2(50, 48)
	var ms := Stil.simge("menu", 22)
	ms.set_anchors_preset(Control.PRESET_CENTER)
	ms.offset_left = -11
	ms.offset_right = 11
	ms.offset_top = -12
	ms.offset_bottom = 10
	mb.add_child(ms)
	mb.pressed.connect(func(): open_menu())
	top.add_child(mb)

	# üst orta: ipucu ve bildirimler
	var mid := VBoxContainer.new()
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_theme_constant_override("separation", 6)
	mid.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	mid.offset_top = UST
	mid.offset_left = 120
	mid.offset_right = -120
	mid_box = mid
	lay.add_child(mid)
	hint = _panel(Color(0.2, 0.13, 0.06, 0.95))   # ipucu kutusuyla aynı: koyu deri, ateş rengi kenar
	hint.get_theme_stylebox("panel").border_color = FIRE
	hint.visible = false
	hint.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var hh := HBoxContainer.new()
	hint.add_child(hh)
	hint_lbl = Label.new()
	hint_lbl.add_theme_color_override("font_color", INK)
	hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_lbl.custom_minimum_size = Vector2(350, 0)
	hint_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hint_lbl.add_theme_font_size_override("font_size", 14)
	hh.add_child(hint_lbl)
	ekin_row = HBoxContainer.new()   # tarla çizerken sol altta: ne ekilecek
	ekin_row.add_theme_constant_override("separation", 4)
	ekin_row.visible = false
	lay.add_child(ekin_row)
	ekin_row.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	ekin_row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ekin_row.offset_left = 8
	ekin_row.offset_bottom = -10
	ekin_row.offset_top = -56
	for ek in Game.EKIN:
		var eb := _ekin_btn(ek)
		eb.pressed.connect(func():
			main.fekin = ek
			main._field_sync())
		ekin_row.add_child(eb)
		ekin_b[ek] = eb
	yik_row = HBoxContainer.new()   # yıkma alanı çizerken sol altta: hangi yapılar
	yik_row.add_theme_constant_override("separation", 4)
	yik_row.visible = false
	lay.add_child(yik_row)
	yik_row.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	yik_row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	yik_row.offset_left = 8
	yik_row.offset_bottom = -10
	yik_row.offset_top = -56
	for sz in Game.Yik.SUZ:
		var yb := _sec_btn(Vector2(78, 46))
		yb.text = Game.Yik.SUZ[sz]
		yb.pressed.connect(func():
			main.yik_suz = sz
			main._field_sync())
		yik_row.add_child(yb)
		yik_b[sz] = yb
	hint_ok = _button("Kur")
	Stil.giydir(hint_ok, "ana")
	hint_ok.visible = false
	hint_ok.custom_minimum_size = Vector2(62, 50)
	hint_ok.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hint_ok.pressed.connect(func(): main.confirm_place())
	hh.add_child(hint_ok)
	var hx := _button("İptal")
	hx.custom_minimum_size = Vector2(62, 50)
	hx.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hx.pressed.connect(func(): main.set_mode(""))
	hh.add_child(hx)
	mid.add_child(hint)
	toasts = VBoxContainer.new()
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toasts.position = Vector2(0, UST + 88.0)
	toasts.custom_minimum_size = Vector2(300, 0)
	toasts.size = Vector2(300, 10)
	lay.add_child(toasts)
	_haber_kur()

	# sol alt: bilgi kartı
	card = _panel()
	card.visible = false
	card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	card.custom_minimum_size = Vector2(380, 0)
	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 9)
	card_v = VBoxContainer.new()   # üstte resim + yazı, altta boydan boya komut düğmeleri
	card_v.add_theme_constant_override("separation", 5)
	card.add_child(card_v)
	card_v.add_child(ch)
	card_yuz = Stil.yuz(self, {}, 50)
	card_yuz.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	ch.add_child(card_yuz)
	card_im = Stil.resim(self, "", 54)
	card_im.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	ch.add_child(card_im)
	var cv := VBoxContainer.new()
	cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ch.add_child(cv)
	card_t = Label.new()
	card_t.add_theme_font_size_override("font_size", 16)
	card_t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_d = Label.new()
	card_d.add_theme_font_size_override("font_size", 14)
	card_d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_d.modulate = Color(1, 1, 1, 0.85)
	cv.add_theme_constant_override("separation", 0)
	var bas := HBoxContainer.new()   # kapatma düğmesi yalnız başlık satırında: açıklama kartın bütün enini kullansın
	card_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bas.add_child(card_t)
	cv.add_child(bas)
	cv.add_child(card_d)
	var cx := _button("")
	Stil.kapat(cx)
	cx.pressed.connect(func(): main.view.sel = null)
	cx.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	bas.add_child(cx)
	lay.add_child(card)

	# sağ sütun: açılır paneller ve ana düğmeler
	side = VBoxContainer.new()
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_theme_constant_override("separation", 8)
	side.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	side.offset_left = -330
	side.offset_top = UST + 2
	lay.add_child(side)
	side_gap = Control.new()
	side_gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(side_gap)

	# inşa paneli: kategori sekmeleri + resimli kartlar
	build_sheet = _sheet("İnşa et", "ic_cekic")
	var bbody: VBoxContainer = build_sheet.get_meta("body")
	var btabs := HBoxContainer.new()
	btabs.add_theme_constant_override("separation", 3)
	var bsc: ScrollContainer = bbody.get_parent()
	bsc.get_parent().add_child(btabs)
	_sekme_basa(build_sheet, btabs)   # sekmeler kaydırılmaz, başlığın altında durur
	for ck in BCAT_ORDER:
		var cb := _button("")
		Stil.sekme_ic(self, cb, BCAT[ck].i, BCAT[ck].n)
		var ck2: String = ck
		cb.pressed.connect(func(): _set_bcat(ck2))
		btabs.add_child(cb)
		bcat_btns[ck] = cb
	build_grid = GridContainer.new()
	build_grid.columns = 3
	build_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	build_grid.add_theme_constant_override("h_separation", 6)
	build_grid.add_theme_constant_override("v_separation", 5)
	bbody.add_child(build_grid)
	for k in Game.BORDER:
		var kk: String = k
		var c: Dictionary = Game.BD[k].cost
		var card := _bcard(k, Game.BD[k].name, func():
			var tk: String = Game.BD[kk].get("tech", "")
			if tk != "" and not g.tech.has(tk):
				show_toast("%s için Gelişim'den “%s” öğren." % [Game.BD[kk].name, g.tech_def(tk).name], false)
				return
			if not g.afford(kk):
				show_toast("%s: %s gerekli." % [Game.BD[kk].name, _cost_s(c)], false)
				return
			open_sheet(null)
			build_chosen.emit(kk))
		card.tooltip_text = Game.BD[k].desc
		build_grid.add_child(card)
		build_btns[k] = card
	for zk in [["zone_nocut", "Kesme yasağı", "ağaç kesilmez"], ["zone_gather", "Toplama alanı", "önce burası"], ["zone_del", "Bölge sil", "içine dokun"], ["yik", "Yık", "alan çiz"]]:
		var zm: String = zk[0]
		var zc := _bcard(zm, zk[1], func():
			open_sheet(null)
			main.set_mode(zm))
		zc.get_meta("cost").text = zk[2]
		build_grid.add_child(zc)
		build_btns[zm] = zc
	build_note = Label.new()
	build_note.add_theme_font_size_override("font_size", 14)
	build_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	build_note.modulate = Color(1, 1, 1, 0.75)
	bbody.add_child(build_note)
	_set_bcat("koy")
	side.add_child(build_sheet)

	# işçi paneli
	jobs_sheet = _sheet("İşçiler", "ic_people")
	free_lbl = Label.new()
	var jh: HBoxContainer = jobs_sheet.get_meta("head")
	jh.add_child(free_lbl)
	jh.move_child(free_lbl, jh.get_child_count() - 2)
	free_lbl.add_theme_font_size_override("font_size", 15)
	free_lbl.add_theme_color_override("font_color", Color("2a1a0a"))
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = FIRE
	fsb.set_corner_radius_all(9)
	fsb.content_margin_left = 9
	fsb.content_margin_right = 9
	fsb.content_margin_top = 2
	fsb.content_margin_bottom = 2
	free_lbl.add_theme_stylebox_override("normal", fsb)
	free_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# kendi kendine yönetim
	jh.get_child(1).get_child(1).visible = false   # süs çizgisi: yer anahtara kalsın
	var ml := Stil.yazi("Kendisi dağıtsın", 14, INK)
	ml.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ml.size_flags_stretch_ratio = 3.0
	ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ml.set_meta("en_az", 9)
	Stil.sigdir(ml, 14)
	ml.set_meta("yz_sabit", true)   # başlık satırı dar: büyük yazıda panel taşmasın
	free_lbl.set_meta("yz_sabit", true)
	jh.add_child(ml)
	jh.move_child(ml, jh.get_child_count() - 2)
	mgr_btn = Stil.Anahtar.new()
	mgr_btn.pressed.connect(func():
		g.mgr.on = not g.mgr.on
		g.mgr_t = 0.0
		show_toast("Köy artık işleri kendisi dağıtıyor. Sen yalnızca odağı seç." if g.mgr.on else "İşleri yine sen dağıtıyorsun.", false)
		render_jobs())
	mgr_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	jh.add_child(mgr_btn)
	jh.move_child(mgr_btn, jh.get_child_count() - 2)
	var mf := HBoxContainer.new()
	mf.add_theme_constant_override("separation", 4)
	for fk in Game.MGR_F:
		var fb := _button(Game.MGR_F[fk])
		fb.custom_minimum_size = Vector2(0, 44)
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.add_theme_font_size_override("font_size", 14)
		Stil.giydir(fb, "sekme", [4, 5, 4, 7])
		fb.toggle_mode = true
		var fk2: String = fk
		fb.pressed.connect(func():
			g.mgr.f = fk2
			g.mgr.on = true
			g.mgr_t = 0.0
			render_jobs())
		Stil.dugme_sig(fb, 14)
		mf.add_child(fb)
		mgr_focus[fk] = fb
	jobs_sheet.get_meta("body").add_child(mf)
	mgr_note = Label.new()
	mgr_note.add_theme_font_size_override("font_size", 14)
	mgr_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mgr_note.modulate = Color(1, 1, 1, 0.7)
	jobs_sheet.get_meta("body").add_child(mgr_note)
	var jgrid := GridContainer.new()
	jgrid.columns = 2
	jgrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jgrid.add_theme_constant_override("h_separation", 5)
	jgrid.add_theme_constant_override("v_separation", 5)
	jobs_sheet.get_meta("body").add_child(jgrid)
	for R in Game.ROLES:
		var rk: String = R.k
		# satırın sol yanı düğme: dokununca işin ne yaptığı yazar
		var r := Stil.kutu([5, 2, 4, 2], Color(Game.ROLE_COL[rk], 0.9))
		var rh2 := HBoxContainer.new()
		rh2.add_theme_constant_override("separation", 2)
		r.add_child(rh2)
		var info := _button("")
		for stn in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			info.add_theme_stylebox_override(stn, StyleBoxEmpty.new())
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.custom_minimum_size = Vector2(60, 48)
		info.clip_contents = true
		var need: String = R.get("need", "")
		var acik: String = "%s: %s.%s" % [R.name, R.note, (" %s gerekir." % Game.BD[need].name) if need != "" else ""]
		info.pressed.connect(func(): show_toast(acik, false))
		rh2.add_child(info)
		var ih := HBoxContainer.new()
		ih.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ih.offset_right = -1
		ih.add_theme_constant_override("separation", 4)
		ih.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_child(ih)
		ih.add_child(Stil.resim(self, Stil.IS[rk], 25))
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		v.add_theme_constant_override("separation", -3)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ih.add_child(v)
		var n := Stil.yazi(R.name, 15)
		n.clip_text = true
		var note := Stil.sigdir(Stil.yazi("", 13, Color(INK, 0.66)), 13)
		v.add_child(n)
		v.add_child(note)
		var minus := _button("−")
		var plus := _button("+")
		for q in [minus, plus]:
			q.custom_minimum_size = Vector2(42, 44)
			q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			q.add_theme_font_size_override("font_size", 20)
			Stil.dar(q, [3, 1, 3, 4])
		var cnt := Stil.yazi("0", 17)
		cnt.custom_minimum_size = Vector2(20, 0)
		cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cnt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		minus.pressed.connect(func(): _change_job(rk, -1))
		plus.pressed.connect(func(): _change_job(rk, 1))
		rh2.add_child(minus)
		rh2.add_child(cnt)
		rh2.add_child(plus)
		jgrid.add_child(r)
		job_rows[rk] = {"n": n, "note": note, "cnt": cnt, "minus": minus, "plus": plus, "row": r}
		if job_rows.size() == 1:
			n.resized.connect(_is_adlari)
	var jb2: VBoxContainer = jobs_sheet.get_meta("body")
	kilit_b = _button("")
	kilit_b.custom_minimum_size = Vector2(0, 44)
	kilit_b.add_theme_font_size_override("font_size", 14)
	kilit_b.pressed.connect(func():
		kilit_ac = not kilit_ac
		render_jobs())
	jb2.add_child(kilit_b)
	jb2.add_child(Stil.baslik("Boştakilerin önceliği"))
	jb2.add_child(Stil.yazi("İşi olmayan köylüler hangi işe önce koşsun?", 14, Color(INK, 0.7), true))
	for pk in Game.PRIOK:
		var pk_box := Stil.kutu([8, 2, 3, 2])
		var pr := HBoxContainer.new()
		pr.add_theme_constant_override("separation", 3)
		pk_box.add_child(pr)
		pr.add_child(Stil.resim(self, {"build": "ic_cekic", "water": "ic_drop", "food": "ic_berry", "wood": "ic_wood", "stone": "ic_stone"}[pk], 22))
		var pl := Stil.yazi(" " + Game.PRION[pk], 14)
		pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pr.add_child(pl)
		prio_btns[pk] = []
		for lv in 3:
			var pb := _button(Game.PRIOW[lv])
			pb.toggle_mode = true
			pb.custom_minimum_size = Vector2(66, 44)
			pb.add_theme_font_size_override("font_size", 14)
			Stil.giydir(pb, "sekme", [4, 4, 4, 6])
			Stil.dugme_sig(pb, 14)
			var pk2: String = pk
			var lv2: int = lv
			pb.pressed.connect(func():
				g.prio[pk2] = lv2
				_sync_prio())
			pr.add_child(pb)
			prio_btns[pk].append(pb)
		jb2.add_child(pk_box)
	side.add_child(jobs_sheet)

	# gelişim paneli
	tech_sheet = _sheet("Gelişim")
	kp_lbl = Label.new()
	kp_lbl.add_theme_font_size_override("font_size", 14)
	var th: HBoxContainer = tech_sheet.get_meta("head")
	th.add_child(kp_lbl)
	th.move_child(kp_lbl, th.get_child_count() - 2)
	var tb: VBoxContainer = tech_sheet.get_meta("body")
	var note := Label.new()
	note.text = "Bilgi puanı; ilk kez yapılan işler, nüfus artışı, her yeni yıl ve totemlerle kazanılır."
	note.add_theme_font_size_override("font_size", 14)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.modulate = Color(1, 1, 1, 0.7)
	tb.add_child(note)
	# gelenekler (Orta Taş'tan): biriken bilgi ve odun/taş için kademeli kalıcı gelişimler
	trad_hdr = Label.new()
	trad_hdr.add_theme_font_size_override("font_size", 15)
	trad_hdr.add_theme_color_override("font_color", FIRE)
	trad_hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tb.add_child(trad_hdr)
	for tk in Game.TRAD:
		var r := HBoxContainer.new()
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 0)
		var n := Label.new()
		n.add_theme_font_size_override("font_size", 15)
		var d := Label.new()
		d.add_theme_font_size_override("font_size", 13)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.modulate = Color(1, 1, 1, 0.7)
		v.add_child(n)
		v.add_child(d)
		r.add_child(v)
		var bt := _button("")
		bt.custom_minimum_size = Vector2(84, 44)
		bt.add_theme_font_size_override("font_size", 14)
		var tk2: String = tk
		bt.pressed.connect(func():
			if g.trad_up(tk2):
				render_tech()
				render_jobs())
		r.add_child(bt)
		tb.add_child(r)
		trad_rows[tk] = {"row": r, "n": n, "d": d, "b": bt}
	for a in Game.AGES.size():
		var ah := Label.new()
		ah.add_theme_font_size_override("font_size", 15)
		ah.add_theme_color_override("font_color", FIRE)
		ah.set_meta("age", a)
		ah.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tb.add_child(ah)
		tech_rows["_hdr%d" % a] = ah
		for x in Game.TECH:
			if x.age != a:
				continue
			var r := HBoxContainer.new()
			var v := VBoxContainer.new()
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.add_theme_constant_override("separation", 0)
			var n := Label.new()
			n.text = x.name
			n.add_theme_font_size_override("font_size", 15)
			var d := Label.new()
			d.add_theme_font_size_override("font_size", 13)
			d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			d.modulate = Color(1, 1, 1, 0.7)
			v.add_child(n)
			v.add_child(d)
			r.add_child(v)
			var bt := _button("")
			bt.custom_minimum_size = Vector2(84, 44)
			bt.add_theme_font_size_override("font_size", 14)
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
	mainrow = HBoxContainer.new()
	mainrow.add_theme_constant_override("separation", 8)
	# panel genişleyince ana düğmeler yerinde kalsın (sağa yaslı, sabit genişlik)
	mainrow.size_flags_horizontal = Control.SIZE_SHRINK_END
	mainrow.custom_minimum_size = Vector2(340, 0)
	var bb := _button("İnşa et")
	bb.custom_minimum_size = Vector2(0, 56)
	bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bb.pressed.connect(func(): main.set_mode(""); open_sheet(build_sheet))
	var jb := _button("İşçiler")
	jb.custom_minimum_size = Vector2(0, 56)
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
	free_badge.offset_left = 3
	free_badge.offset_right = 3
	free_badge.offset_top = -8
	free_badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN   # sola büyür: yandaki düğmenin altında kalmaz
	jb.add_child(free_badge)
	var tbn := _button("Gelişim")
	tbn.custom_minimum_size = Vector2(0, 56)
	tbn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tbn.pressed.connect(func(): main.set_mode(""); open_sheet(null); tree.open())
	kp_badge = Label.new()
	kp_badge.add_theme_color_override("font_color", Color("2a1a0a"))
	var ks := StyleBoxFlat.new()
	ks.bg_color = Color("8fd14f")
	ks.set_corner_radius_all(10)
	ks.content_margin_left = 6
	ks.content_margin_right = 6
	kp_badge.add_theme_stylebox_override("normal", ks)
	kp_badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	kp_badge.offset_left = 3
	kp_badge.offset_right = 3
	kp_badge.offset_top = -8
	kp_badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tbn.add_child(kp_badge)
	bb.text = "İnşa"
	mainrow.add_child(bb)
	mainrow.add_child(jb)
	mainrow.add_child(tbn)
	side.add_child(mainrow)
	_ready_p4(lay, cv)
	mid.offset_left = 172
	side.offset_left = -350

	# oyun bitti
	over_box = _cerceveli([24, 16, 24, 18])
	over_box.visible = false
	over_box.set_anchors_preset(Control.PRESET_CENTER)
	var ov := VBoxContainer.new()
	over_box.add_child(ov)
	var oh := Label.new()
	oh.text = "Kabile dağıldı"
	oh.add_theme_font_size_override("font_size", 26)
	Stil.tac(oh)
	ov.add_child(oh)
	over_lbl = Label.new()
	ov.add_child(over_lbl)
	var ob := _button("Yeni kabile kur")
	Stil.giydir(ob, "ana")
	ob.pressed.connect(func(): open_newg())
	ov.add_child(ob)
	over_don = _button("Önceki mevsime dön")
	over_don.pressed.connect(func(): render_slots(); slot_box.visible = true)
	ov.add_child(over_don)
	var oy := _button("Köyün öyküsü")
	oy.pressed.connect(func(): oyku_ac())
	ov.add_child(oy)
	root.add_child(over_box)

	# telefon dik tutulursa: yan çevir uyarısı
	turn = preload("res://scripts/yancevir.gd").new()
	root.add_child(turn)
	# uzun basınca çıkan bilgi balonu (dokunulan şeyin adı ve durumu)
	peek = _panel(Color(0.12, 0.08, 0.05, 0.94))
	peek.mouse_filter = Control.MOUSE_FILTER_IGNORE
	peek.visible = false
	peek_l = Label.new()
	peek_l.add_theme_font_size_override("font_size", 15)
	peek.add_child(peek_l)
	root.add_child(peek)
	get_viewport().size_changed.connect(_check_turn)
	_check_turn()
	_ready_p5(mid, kab_sheet.get_meta("body"))
	serit_uygula(true)

func _check_turn() -> void:
	var sz := get_viewport().get_visible_rect().size
	turn.visible = sz.y > sz.x * 1.05

func _make_theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = 16
	th.set_color("font_color", "Label", INK)
	var pay := [10, 5, 10, 7]
	th.set_stylebox("normal", "Button", Stil.Kabart.yap(pay))
	th.set_stylebox("hover", "Button", Stil.Kabart.yap(pay, {"bg": Color(0.31, 0.215, 0.135, 0.98)}))
	th.set_stylebox("pressed", "Button", Stil.Kabart.yap(pay, {"bg": FIRE, "kenar": Color(1, 0.9, 0.62, 0.85), "basili": true}))
	th.set_stylebox("hover_pressed", "Button", Stil.Kabart.yap(pay, {"bg": FIRE, "kenar": Color(1, 0.9, 0.62, 0.85), "basili": true}))
	th.set_stylebox("disabled", "Button", Stil.Kabart.yap(pay, {"bg": Color(0.17, 0.12, 0.082, 0.85), "kenar": Color(0.6, 0.45, 0.28, 0.22)}))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	# kaydırma çubuğu: gri kutu yerine ince, yuvarlak, sıcak tonlu
	for bar in ["VScrollBar", "HScrollBar"]:
		for st in ["scroll", "scroll_focus", "grabber", "grabber_highlight", "grabber_pressed"]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0, 0, 0, 0.22) if st.begins_with("scroll") else Color(0.72, 0.52, 0.3, 0.6 if st == "grabber" else 0.85)
			sb.set_corner_radius_all(3)
			sb.content_margin_left = 3
			sb.content_margin_right = 3
			sb.content_margin_top = 3
			sb.content_margin_bottom = 3
			if bar == "VScrollBar":   # yanındaki düğmeye değmesin: solunda görünmez 4 birimlik boşluk
				sb.border_width_left = 4
				sb.border_color = Color(0, 0, 0, 0)
				sb.content_margin_left = 7
			th.set_stylebox(st, bar, sb)
	th.set_color("font_color", "Button", INK)
	th.set_color("font_hover_color", "Button", INK)
	th.set_color("font_pressed_color", "Button", Color("2a1a0a"))
	th.set_color("font_hover_pressed_color", "Button", Color("2a1a0a"))
	th.set_color("font_focus_color", "Button", INK)
	th.set_color("font_disabled_color", "Button", Color(INK, 0.35))
	return th

const Sahne := preload("res://scripts/sahne.gd")
## kartların üstündeki resim şeridi (tören, olay, açılış, zafer)
## deneme (#demoolay_hepsi1..4): bütün kart resimleri tek ekranda
func sahne_galeri(n: int) -> void:
	var ks: Array = Sahne.S.keys().slice(n * 12, n * 12 + 12)
	var bgc := ColorRect.new()
	bgc.color = PANEL
	bgc.size = Vector2(844, 390)
	root_ref().add_child(bgc)
	for q in ks.size():
		var s := _sahne(94)
		s.position = Vector2(2 + (q % 3) * 281, 1 + (q / 3) * 97)
		s.size = Vector2(278, 84 if n > 0 else 94)
		s.ad = ks[q]
		bgc.add_child(s)

func root_ref() -> Node:
	return newg.get_parent()

func _sahne(h: float) -> Control:
	var s := Sahne.new()
	s.ui = self
	s.koseler = Color(PANEL.r, PANEL.g, PANEL.b)
	s.custom_minimum_size = Vector2(0, h)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s

## ince şerit: dokunma alanı görünenden büyük (parmak altından da tutar)
class Serit extends PanelContainer:
	func _has_point(p: Vector2) -> bool:
		return Rect2(Vector2(-10, -10), size + Vector2(12, 10 + maxf(6.0, 42.0 - size.y))).has_point(p)

func _panel(bg := PANEL, serit := false) -> PanelContainer:
	var p := Serit.new() if serit else PanelContainer.new()
	if bg == PANEL:
		p.add_theme_stylebox_override("panel", Stil.Deri.yap([13, 8, 13, 8], {"pah": 9}))
		return p
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = EDGE
	sb.set_border_width_all(1)
	sb.corner_detail = 1   # kesik köşe: üst şeritlerle aynı biçim
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	p.add_theme_stylebox_override("panel", sb)
	return p

## büyük panel: dal çerçeveye gerilmiş deri
func _cerceveli(m: Array) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Stil.Deri.yap(m, {"bg": Color(0.155, 0.105, 0.068, 0.985), "cerceve": true, "dikis": false, "r": 3}))
	return p

## bölüm başlığı (Kabile sekmelerine dağıtılırken "hdr" etiketiyle tanınır)
func _hdr(s: String) -> HBoxContainer:
	var h := Stil.baslik(s)
	h.set_meta("hdr", s)
	return h

func _button(t: String) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	return b

func _sheet(title: String, simge := "") -> PanelContainer:
	var p := _cerceveli([13, 9, 13, 9])
	p.visible = false
	var v := VBoxContainer.new()
	p.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	if simge != "":
		h.add_child(Stil.resim(self, simge, 28))
	var l := Stil.baslik(title)
	(l.get_child(0) as Label).add_theme_font_size_override("font_size", 20)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var x := _button("")
	Stil.kapat(x)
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

## simgeli sekmeler panelin başlık satırına geçer: içeriğe bir satır daha yer kalır
func _sekme_basa(s: PanelContainer, row: Control) -> void:
	var h: HBoxContainer = s.get_meta("head")
	for c in h.get_children():
		if not c is Button:
			c.visible = false
	if row.get_parent() != null:
		row.get_parent().remove_child(row)
	h.add_child(row)
	h.move_child(row, 0)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _icon(n: String) -> TextureRect:
	Cizim.yukle()
	var s: Array = Cizim.SP[n]
	var at := AtlasTexture.new()
	at.atlas = Cizim.SAYFA[n]
	at.region = Rect2(s[0], s[1], s[2], s[3])
	var tr := TextureRect.new()
	tr.texture = at
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(22, 22)
	return tr

func any_sheet() -> bool:
	return build_sheet.visible or jobs_sheet.visible or tech_sheet.visible or kab_sheet.visible or (trade_sheet != null and trade_sheet.visible)

## inşa kartı: üstte resim, altında ad ve bedel
func _bcard(k: String, title: String, f: Callable) -> Button:
	var b := _button("")
	b.custom_minimum_size = Vector2(0, 92)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_contents = true
	b.pressed.connect(f)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 3
	v.offset_bottom = -5
	v.add_theme_constant_override("separation", -2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var ic := BIcon.new()
	ic.kind = k
	ic.view = main.view
	ic.custom_minimum_size = Vector2(0, 34)
	ic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(ic)
	var n := Label.new()
	n.text = title
	n.add_theme_font_size_override("font_size", 14)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.clip_text = true
	n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(n)
	var c := Label.new()
	c.add_theme_font_size_override("font_size", 13)
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.clip_text = true
	c.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(c)
	var bd := HBoxContainer.new()   # bedel: simge + sayı
	bd.alignment = BoxContainer.ALIGNMENT_CENTER
	bd.add_theme_constant_override("separation", 8)
	bd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bd.visible = false
	v.add_child(bd)
	b.set_meta("icon", ic)
	b.set_meta("cost", c)
	b.set_meta("bedel", bd)
	return b

func _set_bcat(k: String) -> void:
	bcat = k
	for ck in bcat_btns:
		bcat_btns[ck].button_pressed = ck == k
	_render_build()

func _render_build() -> void:
	if build_grid == null or g == null or not g.st.has("w"):
		return
	var ks: Array = BCAT[bcat].k
	var re_icon := bicon_age != g.age
	bicon_age = g.age
	# kurulabilenler önde, buluş isteyenler sonda
	var acik := ks.filter(func(k): return not Game.BD.has(k) or Game.BD[k].get("tech", "") == "" or g.tech.has(Game.BD[k].tech))
	var sira := bcat + str(acik)
	if sira != bsira:
		bsira = sira
		var y := 0
		for k in acik + ks.filter(func(q): return not acik.has(q)):
			build_grid.move_child(build_btns[k], y)
			y += 1
	for k in build_btns:
		var b: Button = build_btns[k]
		b.visible = ks.has(k)
		if not b.visible:
			continue
		if re_icon:
			b.get_meta("icon").queue_redraw()
		if not Game.BD.has(k):
			continue
		var tk: String = Game.BD[k].get("tech", "")
		var lock: bool = tk != "" and not g.tech.has(tk)
		var cl: Label = b.get_meta("cost")
		var ok: bool = g.afford(k)
		cl.text = g.tech_def(tk).name if lock else "bedava"
		cl.add_theme_color_override("font_color", Color("e9c48c") if lock else Color(INK, 0.8))
		var bd: HBoxContainer = b.get_meta("bedel")
		var cst: Dictionary = Game.BD[k].cost
		var ucretli: bool = int(cst.w) > 0 or int(cst.s) > 0
		cl.visible = lock or not ucretli
		bd.visible = not cl.visible
		var wok: bool = g.st.w >= cst.w
		var sok: bool = g.st.s >= cst.s
		var tok: bool = int(g.st.get("tn", 0)) >= int(cst.get("tn", 0))
		var bkey := "%d%s%d%s%s" % [cst.w, wok, cst.s, sok, tok]
		if bd.visible and str(b.get_meta("bkey", "")) != bkey:
			b.set_meta("bkey", bkey)
			var e := []
			if int(cst.w) > 0:
				e.append(["w", int(cst.w) if k != "field" else "%d+" % cst.w, wok])   # tarla büyüdükçe artar
			if int(cst.s) > 0:
				e.append(["s", int(cst.s), sok])
			if int(cst.get("tn", 0)) > 0:
				e.append(["tn", int(cst.tn), tok])
			Stil.bedel(self, bd, e, 14 if e.size() < 3 else 13, 17.0 if e.size() < 3 else 14.0)   # üç bedel karta sığsın
		b.modulate = Color(1, 1, 1, 0.62 if lock else 1.0)
		b.get_meta("icon").dim = lock or not ok
	build_note.text = BCAT[bcat].d + (" Soluk yapının altında gereken buluş yazar." if acik.size() < ks.size() else "")
	# sığmıyorsa hiç görünmez: panelin dibinde yarım satır kalıyordu (kartlar kendini anlatıyor)
	var bs: ScrollContainer = build_grid.get_parent().get_parent()
	build_note.visible = bs.size.y < 50.0 or build_grid.get_combined_minimum_size().y + 48.0 <= bs.size.y

## inşa kartının resmi: oyundaki çizim, yoksa sade kodla çizim
class BIcon extends Control:
	var kind := ""
	var view
	var dim := false:
		set(v):
			if v != dim:
				dim = v
				queue_redraw()
	const ALT := {"yik": "camp_ruin", "kapi": "kapi_x0", "iskele": "kayik_x", "bahce": "bh_elma", "field": "ek_simge", "anit": "b_anit", "tower": "b_tower", "market": "b_market", "road": "yol0", "kopru": "kp_x0", "fence": "wl_fence_seg", "wall": "wl_wall_seg", "swall": "wl_swall_seg"}
	func _draw() -> void:
		var name := ""
		if ALT.has(kind):
			name = ALT[kind]
		elif not kind.begins_with("zone"):
			name = view.age_sp(kind)
		var col := Color(1, 1, 1, 0.55 if dim else 1.0)
		if name != "" and view.SP.has(name):
			var s: Array = view.SP[name]
			var tx: Texture2D = view.sheet_of(name)
			var src := Rect2(s[0], s[1], s[2], s[3])
			var sc := minf((size.x - 8) / s[2], (size.y - 2) / s[3])
			var w: float = s[2] * sc
			var h: float = s[3] * sc
			var o := Vector2((size.x - w) * 0.5, size.y - h - 1)
			if kind == "tower":
				# kule iki katman: gövde + ön korkuluk/çatı, ortak ayak noktasıyla
				var t: Array = view.SP["b_tower_f"]
				var top: float = t[5] - s[5]
				sc = (size.y - 2) / (s[3] + maxf(0.0, top))
				var ft := Vector2(size.x * 0.5, size.y - 1 - (s[3] - s[5]) * sc)
				draw_texture_rect_region(tx, Rect2(ft - Vector2(s[4], s[5]) * sc, Vector2(s[2], s[3]) * sc), src, col)
				draw_texture_rect_region(tx, Rect2(ft - Vector2(t[4], t[5]) * sc, Vector2(t[2], t[3]) * sc), Rect2(t[0], t[1], t[2], t[3]), col)
				return
			draw_texture_rect_region(tx, Rect2(o, Vector2(w, h)), src, col)
			return
		var c := Vector2(size.x * 0.5, size.y - 8)
		var wd := Color(0.55, 0.38, 0.22, col.a)
		var dk := Color(0.35, 0.24, 0.14, col.a)
		var st := Color(0.68, 0.66, 0.62, col.a)
		match kind:
			"road":
				for q in [-1, 0, 1]:
					var o := c + Vector2(q * 16, -q * 8 - 8)
					draw_colored_polygon(PackedVector2Array([o + Vector2(0, -8), o + Vector2(16, 0), o + Vector2(0, 8), o + Vector2(-16, 0)]), Color(0.66, 0.52, 0.36, col.a))
			"tower":
				for x in [-10.0, 10.0]:
					draw_line(c + Vector2(x, 0), c + Vector2(x * 0.6, -34), wd, 3.0)
				draw_line(c + Vector2(-9, -12), c + Vector2(8, -22), dk, 2.0)
				draw_rect(Rect2(c + Vector2(-13, -40), Vector2(26, 8)), wd)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-15, -40), c + Vector2(0, -50), c + Vector2(15, -40)]), Color(0.72, 0.58, 0.3, col.a))
			"market":
				draw_rect(Rect2(c + Vector2(-22, -14), Vector2(44, 12)), wd)
				for x in [-20.0, 18.0]:
					draw_line(c + Vector2(x, -2), c + Vector2(x, -32), dk, 2.0)
				for t in 4:
					draw_colored_polygon(PackedVector2Array([c + Vector2(-24 + t * 12, -40), c + Vector2(-12 + t * 12, -40), c + Vector2(-11 + t * 12, -32), c + Vector2(-23 + t * 12, -32)]), Color(0.78, 0.3, 0.18, col.a) if t % 2 == 0 else Color(0.93, 0.83, 0.6, col.a))
				draw_circle(c + Vector2(-8, -18), 4.0, Color(0.82, 0.25, 0.2, col.a))
				draw_circle(c + Vector2(6, -18), 4.0, Color(0.7, 0.52, 0.26, col.a))
			"anit":
				draw_rect(Rect2(c + Vector2(-20, -8), Vector2(40, 8)), st.darkened(0.2))
				draw_colored_polygon(PackedVector2Array([c + Vector2(-9, -8), c + Vector2(-6, -44), c + Vector2(0, -50), c + Vector2(6, -44), c + Vector2(9, -8)]), st)
				draw_line(c + Vector2(-3, -36), c + Vector2(3, -24), st.darkened(0.35), 1.5)
			"zone_nocut":
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -36), c + Vector2(12, -12), c + Vector2(-12, -12)]), Color(0.3, 0.55, 0.28, col.a))
				draw_line(c + Vector2(0, -12), c + Vector2(0, -4), dk, 3.0)
				draw_line(c + Vector2(-16, -38), c + Vector2(16, -2), Color(0.9, 0.3, 0.25, col.a), 3.0)
			"zone_gather":
				draw_circle(c + Vector2(0, -20), 15.0, Color(0.32, 0.55, 0.28, col.a))
				for q in [Vector2(-6, -24), Vector2(5, -18), Vector2(-2, -12), Vector2(7, -28)]:
					draw_circle(c + q, 3.0, Color(0.82, 0.2, 0.3, col.a))
			"zone_del":
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -34), c + Vector2(22, -22), c + Vector2(0, -10), c + Vector2(-22, -22)]), Color(0.5, 0.7, 0.9, 0.35 * col.a))
				draw_line(c + Vector2(-9, -31), c + Vector2(9, -13), Color(0.95, 0.4, 0.35, col.a), 3.0)
				draw_line(c + Vector2(9, -31), c + Vector2(-9, -13), Color(0.95, 0.4, 0.35, col.a), 3.0)

func open_sheet(s) -> void:
	var show: bool = s != null and not s.visible
	tribe_arm = -1    # "Saldır!" onayı panel açılıp kapanınca düşer (günler sonra tek dokunuşla savaş olmasın)
	tribe_key = ""    # komşu düğmeleri yeniden kurulsun (yüklemeden sonra eski kabile sözlüklerine bağlı kalmasın)
	build_sheet.visible = false
	jobs_sheet.visible = false
	tech_sheet.visible = false
	kab_sheet.visible = false
	if trade_sheet != null:
		trade_sheet.visible = false
	if show:
		s.visible = true
		s.modulate.a = 0.0
		s.create_tween().tween_property(s, "modulate:a", 1.0, 0.14)
	side_gap.visible = not show
	mainrow.visible = not show   # panel açıkken alt düğmelerin yeri de panelin: kapatınca geri gelir
	var wide: bool = show and (s == build_sheet or s == jobs_sheet or s == kab_sheet or s == trade_sheet)
	side.offset_left = -PW if wide else -350.0
	mid_box.offset_right = (-(PW + 42.0) if wide else -372.0) if show else -110.0
	main.set_side_shift(((PW if wide else 330.0) / 2.0) if show else 0.0)   # köy panelin altında kalmasın
	if wide:
		_render_build()
	# panel açıkken küçük harita gizlenir (Kabile hariç): öğretici kutusu o boşluğa yayılsın, dar sütuna sıkışmasın
	var kab_open: bool = show and s == kab_sheet and g.tut < 0
	mid_box.offset_left = 8 if (show and not kab_open) else 172
	if guide_lbl != null:
		_tut_en()
	if mini != null:
		_mini_gor()
	render_jobs()

## küçük harita: panel açıkken gizli (Kabile hariç); uzun kart da üstüne binmesin
func _mini_gor() -> void:
	mini.visible = (not any_sheet() or (kab_sheet.visible and g.tut < 0)) and not (card.visible and card.position.y < mini.position.y + mini.size.y)

func _sync_speed() -> void:
	if g.speed > 0:
		son_hiz = g.speed
	var dur: bool = g.speed == 0 or tut_bekle()
	dur_b.set_pressed_no_signal(dur)
	dur_b.get_child(0).queue_redraw()
	var yv: bool = not dur and main.yav != ""
	hiz_b.text = "1×" if yv else "%d×" % son_hiz
	hiz_b.modulate.a = 0.6 if dur else 1.0
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		if yv:
			hiz_b.add_theme_color_override(c, FIRE)
		else:
			hiz_b.remove_theme_color_override(c)
	yav_im.visible = yv

## oyun kendiliğinden yavaşladı ya da eski hızına döndü (main._hiz_tick)
func hiz_degisti() -> void:
	_sync_speed()
	if main.yav == "is" and g.tut < 0 and main.cfg.get("ipucu", true) and main.ipucu_ac and not main.meta.ipucu.has("yavas"):
		_ipu_okundu("yavas")
		show_toast("Panel açıkken ve tehlike anında oyun yavaşlar, sonra kendiliğinden hızlanır.", false)

## hız düğmesinin altında aşağı bakan iki küçük ok: oyun kendiliğinden yavaşladı
class Yavas extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := Vector2(size.x * 0.5, size.y - 11.0)
		for y in [0.0, 4.0]:
			draw_polyline(PackedVector2Array([c + Vector2(-5, y - 3.0), c + Vector2(0, y), c + Vector2(5, y - 3.0)]), FIRE, 1.6, true)

## duraklat düğmesinin resmi: çalışırken iki çubuk, dururken sürdür üçgeni
class Dur extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := size * 0.5 - Vector2(0, 1)
		if (get_parent() as Button).button_pressed:
			draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -9), c + Vector2(9, 0), c + Vector2(-6, 9)]), Color("2a1a0a"))
		else:
			for x in [-7.5, 2.5]:
				draw_rect(Rect2(c + Vector2(x, -8), Vector2(5, 16)), INK)

func _change_job(r: String, d: int) -> void:
	if g.mgr.on:
		g.mgr.on = false
		show_toast("Kendi kendine yönetim kapandı: işleri yine sen dağıtıyorsun.", false)
	if d > 0:
		var neden: String = g.ise_al(r)
		if neden != "":
			show_toast(neden, false)
			return
	else:
		var c := g.vil.filter(func(x): return x.role == r)
		if c.is_empty() and g.want.get(r, 0) == 0:
			return
		g.want[r] = maxi(0, c.size() - 1)
		var sk: String = Game.SKILL[r]
		# en az ustalaşmış olan ayrılır; hafif işte önce genç (yaşlı başka işe gidemez)
		var pu := func(x) -> float: return g.lvl(x, sk) + (9.0 if x.get("ol", false) and not Game.HEAVY.has(r) else 0.0)
		c.sort_custom(func(a, b): return pu.call(a) < pu.call(b))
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

var prio_btns := {}
var mgr_btn: Button
var mgr_focus := {}
var mgr_note: Label
var kilit_b: Button     # yapısı olmayan işler: varsayılan gizli
var kilit_ac := false
const MGR_D := {"denge": "Her işe ihtiyaca göre kişi verir, biraz boşta bırakır (inşaat için).",
	"yiyecek": "Yiyeceğe daha çok kişi: tarla, balık, av, toplama.",
	"yapi": "Daha çok boşta köylü (inşaat) ve odun, taş.",
	"savunma": "Daha çok avcı, kulelere bekçi."}

func _sync_prio() -> void:
	for pk in prio_btns:
		for lv in 3:
			prio_btns[pk][lv].button_pressed = lv == int(g.prio.get(pk, 1))

## bütün iş adları aynı boyda yazılır: en uzunu sığacak kadar
func _is_adlari() -> void:
	var L := job_rows.values().map(func(q): return q.n)
	var w: float = L[0].size.x - 2.0
	if w < 20.0:
		return
	var f: Font = L[0].get_theme_font("font")
	var b := 15
	while b > 12 and L.any(func(l): return f.get_string_size(tr(l.text), HORIZONTAL_ALIGNMENT_LEFT, -1, b).x > w):
		b -= 1
	for l: Label in L:
		var bl := b
		while bl > 8 and f.get_string_size(tr(l.text), HORIZONTAL_ALIGNMENT_LEFT, -1, bl).x > w:   # çok uzun ad yalnız kendisi küçülür
			bl -= 1
		if l.get_theme_font_size("font_size") != bl:
			l.add_theme_font_size_override("font_size", bl)
	for q in job_rows.values():   # alttaki bilgi, küçülen iş adından büyük kalmasın
		q.note.set_meta("sig", mini(13, b))
		Stil.sig_ayar(q.note)

const JOBN := {"wood": "odun", "stone": "taş", "gather": "meyve", "water": "su"}

func render_jobs() -> void:
	if g == null:
		return
	_sync_prio()
	var cnt := {}
	for R in Game.ROLES:
		cnt[R.k] = 0
	for v in g.vil:
		if v.role != "":
			cnt[v.role] += 1
	var fc := g.free_count()
	var genc := not g.bos_uygun("wood").is_empty()   # ağır işe gidebilecek boşta biri var mı
	var kilitli := 0
	for R in Game.ROLES:
		var row: Dictionary = job_rows[R.k]
		var sl := g.slots(R.k)
		var lock: bool = R.has("need") and sl == 0
		var yolda: bool = lock and g.bld.any(func(b): return b.k == R.need and not b.done)   # yapısı kuruluyor: satır görünür, işi bitince açılır
		row.cnt.text = str(cnt[R.k])
		row.row.modulate = Color(1, 1, 1, 0.6 if lock else 1.0)
		var gizli: bool = lock and cnt[R.k] == 0
		kilitli += 1 if gizli and not yolda else 0
		row.row.visible = kilit_ac or not gizli or yolda
		if R.has("need"):
			row.note.text = Game.BD[R.need].name + (" kuruluyor" if yolda else "") if lock else "%d/%d yer" % [cnt[R.k], sl]
		else:
			row.note.text = JOBN.get(R.k, "")
		Stil.sig_ayar(row.note)
		for q: Control in [row.minus, row.cnt, row.plus]:   # kilitli işte düğme yok: yapının adı sığsın
			q.visible = not gizli
		row.minus.disabled = cnt[R.k] == 0
		row.plus.modulate.a = 1.0 if cnt[R.k] < sl and (genc if Game.HEAVY.has(R.k) else fc > 0) else 0.42   # soluk düğmeye dokununca nedeni yazar
	kilit_b.visible = kilitli > 0
	kilit_b.text = "Kilitli işleri gizle" if kilit_ac else "Yapısı kurulunca açılacak %d iş" % kilitli
	free_lbl.text = "Serbest: %d" % fc
	mgr_btn.button_pressed = g.mgr.on
	for fk in mgr_focus:
		mgr_focus[fk].button_pressed = g.mgr.on and g.mgr.f == fk
	mgr_note.text = MGR_D[g.mgr.f] + " Elle değiştirirsen kapanır."
	mgr_note.visible = g.mgr.on
	# kapalıyken odak düğmeleri gizli: iş satırları (öğreticinin istediği Taşçı dahil) kaydırmadan görünsün
	(mgr_focus.values()[0] as Control).get_parent().visible = g.mgr.on
	_bos_rozet()

## İşçiler düğmesindeki sayı: boşta biri ve ona verilecek iş varken görünür (kendi kendine yönetimde hiç)
func _bos_rozet() -> void:
	var n: int = 0 if g.mgr.on else g.free_count() - Game.Ime.calisan(g)
	free_badge.text = str(n)   # yazı görünmeden önce verilir: sonra verilirse kutu eski ende kalıyordu
	free_badge.visible = n > 0 and Game.ROLES.any(func(R): return g.want.get(R.k, 0) < g.slots(R.k))

## Gelişim'de şimdi yapılabilecek bir şey olan sekmeler
func gelisim_is() -> Dictionary:
	return {"tech": Game.TECH.any(func(x): return g.tech_avail(x) and g.kp >= x.cost),
		"trad": g.age >= 1 and (g.prep_why() == "" or Game.TRAD.keys().any(func(k): return g.trad_why(k) == "")),
		"ara": Game.Ara.hazir(g)}

var trad_hdr: Label
var trad_rows := {}

func render_tech() -> void:
	if g == null:
		return
	var trad_on: bool = g.age >= 1
	trad_hdr.visible = trad_on
	trad_hdr.text = "Gelenekler · kademe sınırı %d (çağ ilerledikçe artar)" % g.trad_max()
	for tk in Game.TRAD:
		var tr: Dictionary = trad_rows[tk]
		tr.row.visible = trad_on
		if not trad_on:
			continue
		var lv: int = g.trad_lv(tk)
		var c: Array = g.trad_cost(tk)
		var why: String = g.trad_why(tk)
		tr.n.text = "%s · %d/5" % [Game.TRAD[tk].n, lv]
		tr.d.text = (("Şimdi: " + Game.TRAD[tk].d % g.trad_pct(tk)) if lv > 0 else "Henüz alınmadı") + ("" if lv >= 5 else "\nSonraki kademe: %d bilgi, %d %s" % [c[0], c[2], "odun" if c[1] == "w" else "taş"]) + ("" if why == "" or why.ends_with("gerek") else " · " + why)
		tr.b.text = "Tamam" if lv >= 5 else "Geliştir"
		tr.b.disabled = why != ""
	kp_lbl.text = "Bilgi: %d · %s" % [g.kp, Game.AGES[g.age]]
	# öğrenilen buluşlar gizlenir, başlıkta sayısı yazar: alınabilecekler kaydırmadan görünsün
	var learned := {}
	for x in Game.TECH:
		if g.tech.has(x.k):
			learned[x.age] = int(learned.get(x.age, 0)) + 1
	for a in Game.AGES.size():
		var ln: String = (" · %d buluş öğrenildi" % learned[a]) if learned.has(a) else ""
		tech_rows["_hdr%d" % a].text = Game.AGES[a] + ((" · şimdiki çağ%s\nYaşam biçimi: %s. %s" % [ln, Game.ERA[a].n, Game.ERA[a].d]) if a == g.age else ((" · geçildi" + ln) if a < g.age else ln))
	for x in Game.TECH:
		var r: Dictionary = tech_rows[x.k]
		var done: bool = g.tech.has(x.k)
		var why := g.tech_why(x)
		var txt: String = x.d
		if not done and x.has("up") and x.up == g.age + 1:
			for q in g.age_reqs(x):
				txt += "\n• %s: %s" % [q[0], "tamam" if q[1] else "%d/%d" % [q[2], q[3]]]
		if not done and why != "" and why != "Köy henüz hazır değil":
			txt += "\n" + why
		r.d.text = txt
		r.b.text = "Öğrenildi" if done else "Öğren · %d" % x.cost
		r.b.disabled = done or why != "" or g.kp < x.cost
		r.row.modulate = Color(1, 1, 1, 0.5 if (why != "" and not done) else 1.0)
		r.row.visible = not done

var dokun_kare := -1    # son dokunuşun karesi (main._process sıfırlar): o karede çıkan haber basılan düğmenin cevabıdır
var cvp: Array = []     # bu karenin cevapları: [yazı, uyarı]
var ileti               # ileti.gd

## basılan düğmenin cevabı: sırada beklemez. Pencere ya da fotoğraf kipi açıkken bildirim kutusu görünmez, cevap
## pencerenin üstünde çıkar; düğme pencereyi kapattıysa olağan kutuya gider (karar karenin sonunda)
func show_toast(msg: String, warn: bool) -> void:
	if cvp.is_empty():
		_cevap.call_deferred()
	cvp.append([msg, warn])

func _cevap() -> void:
	var L := cvp
	cvp = []
	var ust: bool = modal_open() or main.foto_acik()
	var n := mini(L.size(), 2 if ust else 1)
	if ust:
		if ileti == null:
			ileti = preload("res://scripts/ileti.gd").new(self)
			main.add_child(ileti)
		ileti.yaz("\n".join(L.slice(0, n).map(func(q): return q[0])), L.slice(0, n).any(func(q): return q[1]))
	else:
		_haber_one(L[0][0], L[0][1])
	for q in L.slice(n):
		_haber_sira(q[0], q[1])

## cevap, sıradaki köy haberlerini beklemez: hemen görünür; yeni çıkmış haber sıranın başına döner
func _haber_one(msg: String, warn: bool) -> void:
	haber_q = haber_q.filter(func(h): return h.msg != msg)
	if not haber.is_empty() and haber.msg == msg:
		haber.t = minf(haber.t, 0.2)
		_haber_yaz()
		return
	if not haber.is_empty() and haber.t < 1.5 and not haber.get("cvp", false):
		haber.t = 0.0
		haber_q.push_front(haber)
	haber = {"msg": msg, "warn": warn, "kac": 1, "t": 0.0, "cvp": true}
	_haber_goster()

## köyden gelen haber. Dokunuşla aynı karede çıktıysa (iş verme, kurma, takas…) o dokunuşun cevabıdır
func haber_ver(msg: String, warn: bool) -> void:
	if dokun_kare == Engine.get_process_frames():
		show_toast(msg, warn)
	else:
		_haber_sira(msg, warn)

## sırayla, tek kutuda
func _haber_sira(msg: String, warn: bool) -> void:
	# önemsiz haberler yalnızca olay günlüğüne yazılır (Kabile paneli)
	if not warn and main.cfg.quiet and MINOR.any(func(m): return m in msg):
		return
	# hepsi tek kutuda: ekranda bir satır durur, bekleyenler "+3" diye sayılır; hepsi Kabile › Günlük'te de yazar
	if not haber.is_empty() and haber.msg == msg:
		haber.kac += 1
		haber.t = 0.0
		_haber_yaz()
		return
	for h in haber_q:
		if h.msg == msg:
			h.kac += 1
			return
	haber_q.append({"msg": msg, "warn": warn, "kac": 1, "t": 0.0})
	while haber_q.filter(func(h): return not h.warn).size() > 3:   # arka arkaya gelirse eskiler yalnız sayılır
		haber_q.erase(haber_q.filter(func(h): return not h.warn)[0])
		haber_gec += 1
	if haber.is_empty():
		_haber_sonraki()
	else:
		_haber_yaz()

var haber := {}          # ekrandaki bildirim: {msg, warn, kac, t: görünen süre}
var haber_q: Array = []  # sırada bekleyenler
var haber_gec := 0       # gösterilmeden günlüğe geçenler
var haber_p: Button
var haber_l: Label
var haber_n: Label

func _haber_kur() -> void:
	haber_p = Button.new()
	haber_p.focus_mode = Control.FOCUS_NONE
	haber_p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	haber_p.pressed.connect(func():
		haber_temizle()
		open_kabile("gunluk"))
	var r := HBoxContainer.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_constant_override("separation", 7)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.offset_left = 12
	r.offset_right = -8
	haber_p.add_child(r)
	haber_l = Label.new()
	haber_l.add_theme_font_size_override("font_size", 15)
	haber_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	haber_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	haber_l.max_lines_visible = 2
	haber_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	haber_l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	haber_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(haber_l)
	haber_n = Label.new()
	haber_n.add_theme_font_size_override("font_size", 14)
	haber_n.add_theme_color_override("font_color", Color(1.0, 0.82, 0.5))
	haber_n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	haber_n.size_flags_vertical = Control.SIZE_EXPAND_FILL
	haber_n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(haber_n)
	toasts.add_child(haber_p)
	haber_p.visible = false

func haber_temizle() -> void:
	haber = {}
	haber_q.clear()
	haber_gec = 0
	haber_p.visible = false

## sıradaki: önce uyarı
func _haber_sonraki() -> void:
	if haber_q.is_empty():
		haber_temizle()
		return
	var i := 0
	for k in haber_q.size():
		if haber_q[k].warn:
			i = k
			break
	haber = haber_q[i]
	haber_q.remove_at(i)
	_haber_goster()

func _haber_goster() -> void:
	var msg: String = haber.msg
	var good: bool = not haber.warn and (msg.contains("tamamlandı") or msg.contains("öğrenildi") or msg.contains("püskürtüldü") or msg.contains("+") or msg.contains("katıldı") or msg.contains("Yeni çağ"))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.27, 0.08, 0.04, 0.92) if haber.warn else Color(PANEL.r, PANEL.g, PANEL.b, 0.86)
	sb.corner_detail = 1
	sb.set_corner_radius_all(8)
	sb.border_color = Color(0.95, 0.42, 0.3) if haber.warn else (Color(0.55, 0.82, 0.45) if good else Color(FIRE, 0.8))
	sb.border_width_left = 4
	for q in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		haber_p.add_theme_stylebox_override(q, sb)
	haber_p.modulate.a = 0.0
	_haber_yaz()
	_toast_yer()

func _haber_yaz() -> void:
	haber_l.text = haber.msg if haber.kac < 2 else "%s ×%d" % [haber.msg, haber.kac]
	var n: int = haber_q.size() + haber_gec
	haber_n.visible = n > 0
	haber_n.text = "+%d" % n
	haber_l.max_lines_visible = 3 if haber.warn or yazi_boy.kat > 0 or int(main.cfg.get("serit", 0)) == 0 else 2
	if yazi_boy.kat == 2 or haber.warn:
		haber_l.max_lines_visible = 4
	haber_p.set_meta("msg", haber.msg)
	haber_en = 0.0

var haber_en := 0.0   # ölçünün hesaplandığı genişlik (0: yeniden hesapla)
## kutunun boyu yazıya göre: kısa haber dar, uzun haber birkaç satır; ona da sığmayan haber kesilmez, kutu genişler
func _haber_olc(en: float, genis: float) -> void:
	if haber_en == en + genis * 1000.0:
		return
	haber_en = en + genis * 1000.0
	var f := haber_l.get_theme_font("font")
	var fs := haber_l.get_theme_font_size("font_size")
	var nw: float = haber_n.get_minimum_size().x + 7.0 if haber_n.visible else 0.0
	var tam: float = f.get_string_size(tr(haber_l.text), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 3.0
	var tw: float = minf(tam, en - 22.0 - nw)
	var say := func(w: float) -> int: return ceili(f.get_multiline_string_size(tr(haber_l.text), HORIZONTAL_ALIGNMENT_LEFT, w, fs).y / f.get_height(fs) - 0.1)
	var satir: int = say.call(tw)
	if satir > haber_l.max_lines_visible:
		tw = minf(tam, genis - 22.0 - nw)
		satir = say.call(tw)
		haber_l.max_lines_visible = maxi(haber_l.max_lines_visible, satir)
	haber_l.custom_minimum_size.x = tw
	haber_p.custom_minimum_size = Vector2(tw + 22.0 + nw, maxf(30.0, satir * (f.get_height(fs) + haber_l.get_theme_constant("line_spacing")) + 7.0))

## her karede: görünen haberin süresi işler; bekleyen varsa kısalır, pencere açıkken durur
func haber_tik(dt: float) -> void:
	_toast_yer()
	if haber.is_empty() or not haber_p.visible:
		return
	haber.t += dt
	var sure: float = 2.6 + 0.022 * haber.msg.length() + (1.0 if haber.warn else 0.0)
	if not haber_q.is_empty() and not haber.get("cvp", false):
		sure *= 0.62
	haber_p.modulate.a = clampf(haber.t / 0.2, 0.0, 1.0) * clampf((sure + 0.4 - haber.t) / 0.4, 0.0, 1.0)
	if haber.t >= sure + 0.4:
		_haber_sonraki()

## iki pencere üst üste açıldıysa (yuvanın üstüne yaz sorusu gibi) alttaki de kararır: karartma en üsttekinin hemen altında
func _dim_yer() -> void:
	var ac := (modals.map(func(q): return q[0]) + [newg]).filter(func(p): return p != null and p.visible and p.get_parent() == dim.get_parent())
	var yer := 2
	if ac.size() > 1:
		yer = ac.map(func(p): return p.get_index()).max()
		yer -= 1 if dim.get_index() < yer else 0
	if dim.get_index() != yer:
		dim.get_parent().move_child(dim, yer)

## pencere açıkken bildirim bekler (altından taşıyordu); kart açıkken yalnız üstüne sığarsa görünür
func _toast_yer() -> void:
	var mo := modal_open()
	if dim != null:
		dim.visible = mo and not (tree != null and tree.visible)
		if mo:
			_dim_yer()
	mid_box.modulate.a = 0.0 if mo else 1.0
	if haber_p == null or haber.is_empty():
		return
	# "Büyük" arayüzde açık panel bildirimin üstüne biniyordu: kalan yere göre daralır
	var tam: float = 276.0 if int(main.cfg.get("serit", 0)) == 1 else 230.0 + 16.0 * yazi_boy.kat
	var yer: float = side.position.x - toasts.position.x - 16.0 if any_sheet() else INF
	_haber_olc(clampf(yer, 150.0, tam), clampf(yer, 150.0, tam * 1.5))
	var sag: float = toasts.position.x + maxf(270.0, haber_p.custom_minimum_size.x)
	# küçük haritanın altından başlar; harita yoksa yukarı çıkar, öğretici soldaysa onun altına iner
	var ust := sol_ust + 4.0
	if mini != null and mini.visible:
		ust = sol_ust + (88.0 if mini.acik else 38.0)
	for k: Control in [guide, ipu_box, hint]:   # öğretici ve ipucu kutusunun altına binmesin
		if k != null and k.is_visible_in_tree() and k.position.x + mid_box.position.x < sag + 8.0:
			ust = maxf(ust, mid_box.position.y + k.position.y + k.size.y + 6.0)
	if acik_box != null and acik_box.is_visible_in_tree() and acik_box.global_position.x < toasts.global_position.x + 280.0:   # sayının açıklama kutusu
		ust = maxf(ust, acik_box.position.y + acik_box.size.y + 6.0)
	toasts.position.y = ust
	toasts.custom_minimum_size.x = haber_p.custom_minimum_size.x
	toasts.size = haber_p.custom_minimum_size
	var alt: float = card.global_position.y - 6.0 if card.visible else INF
	haber_p.visible = not mo and not main.view.cizim() and toasts.global_position.y + haber_p.custom_minimum_size.y <= minf(alt, get_viewport().get_visible_rect().size.y - 4.0)

var ekin_row: HBoxContainer
var ekin_b := {}
var yik_row: HBoxContainer
var yik_b := {}

## haritada çizerken sol alttaki seçim düğmesi
func _sec_btn(olcu: Vector2) -> Button:
	var b := _button("")
	b.toggle_mode = true
	b.custom_minimum_size = olcu
	b.add_theme_font_size_override("font_size", 14)
	Stil.dar(b, [5, 4, 5, 6])
	b.add_theme_stylebox_override("hover", Stil.Kabart.yap([5, 4, 5, 6]))
	for q in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(q, Stil.Kabart.yap([5, 4, 5, 6], {"bg": Color(0.80, 0.47, 0.13), "kenar": Color(1, 0.88, 0.6, 0.9), "basili": true}))
	for q in ["font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(q, Color("fff3dc"))
	return b

## ekin düğmesi: olgun öbek resmi + ad ve eldeki tohum
func _ekin_btn(ek: String) -> Button:
	var b := _sec_btn(Vector2(94, 46))
	b.add_theme_font_size_override("font_size", 13)
	var tx := AtlasTexture.new()
	var en := "ek%d_0" % main.view.EKS[ek][3]
	var er: Array = Cizim.SP[en]
	tx.atlas = Cizim.SAYFA[en]
	tx.region = Rect2(er[0], er[1], er[2], er[3])
	b.icon = tx
	b.add_theme_constant_override("icon_max_width", 30)
	b.add_theme_constant_override("h_separation", 3)
	return b

func _ekin_btn_sync(b: Button, ek: String, on: bool) -> void:
	b.visible = g.ekin_known(ek)
	b.text = "%s\n%d tohum" % [Game.EKIN[ek].n, g.seeds(ek)]
	b.set_pressed_no_signal(on)
	b.modulate = Color.WHITE if on else Color(0.82, 0.8, 0.76)

## tarla kartı: bütün tarlanın boyu, getirisi ve şimdiki hâli
func _field_line(b: Dictionary) -> String:
	var u := g.field_sum(b.fg)
	var a := []
	var ek: String = b.get("cr", "arpa")
	var har: float = g.grain_k() * u.u * maxf(0.4, u.fert if u.done > 0 else 1.0) * Game.EKIN[ek].y
	a.append("%s (%d tohum)" % [Game.EKIN[ek].n, g.seeds(ek)])
	a.append("%d kare" % u.area)
	if har > 0.0:
		a.append("hasatta ~%d, yılda ~%d %s" % [roundi(har), roundi(har * g.field_turns(ek) / 10.0) * 10, "tahıl" if Game.EKIN[ek].get("ta", false) else "yiyecek"])
	if Game.EKIN[ek].has("lif"):
		var lf: float = float(Game.EKIN[ek].lif) * u.u * maxf(0.4, u.fert if u.done > 0 else 1.0)
		a.append("hasatta ~%d, yılda ~%d lif" % [roundi(lf), roundi(lf * g.field_turns(ek))])
	if Game.EKIN[ek].get("su", false) and u.wet * 2 <= u.area:
		a.append("SUSUZ: yavaş büyür, kuyu ya da su kenarı ister")
	if u.prog < 0.999:
		a.append("açılıyor %%%d" % int(u.prog * 100))
	if u.rest > 0 and u.rest == u.done: a.append("dinleniyor")
	elif u.ripe > 0: a.append("%d %s biçilmeyi bekliyor" % [roundi(u.food), "tahıl" if Game.EKIN[ek].get("ta", false) else "yiyecek"] if u.food >= 1.0 else "hasat bekliyor")
	elif u.growing > 0: a.append("ekin %%%d büyüdü" % int(u.g * 100))
	elif g.season() == 3 and not Game.EKIN[ek].get("ks", false): a.append("kış: ekim baharda")
	elif u.done > 0 and g.ekilecek(b) == "": a.append("TOHUM YOK: yabani ekin topla ya da tüccardan al")
	elif u.done > 0: a.append("ekim bekliyor" if g.vil.any(func(v): return v.role == "farm") else "ekim için çiftçi ata")
	if u.done > 0:
		a.append("toprak %%%d%s" % [roundi(u.fert * 100), ", sulanıyor" if u.wet * 2 > u.area else ""])
	return " · ".join(a)

func set_hint(t: String) -> void:
	hint.visible = t != ""
	hint_lbl.text = t
	ekin_row.visible = main.view.mode == "field" and t != ""
	yik_row.visible = main.view.mode == "yik" and t != ""
	for sr: Control in [ekin_row, yik_row]:   # dar ekranda İnşa düğmesinin üstüne çıkar
		var yk: float = -10.0 - (mainrow.size.y + 6.0 if sr.global_position.x + sr.get_combined_minimum_size().x > mainrow.global_position.x - 4.0 else 0.0)
		if absf(sr.offset_bottom - yk) > 0.5:
			sr.offset_bottom = yk
			sr.offset_top = yk - 46.0
	if yik_row.visible:
		for sz in yik_b:
			yik_b[sz].set_pressed_no_signal(sz == main.yik_suz)
			yik_b[sz].modulate = Color.WHITE if sz == main.yik_suz else Color(0.82, 0.8, 0.76)
		yik_b.geri.visible = g.bld.any(Game.Yik.isaretli)
	if ekin_row.visible:
		var dar := Game.EKIN.keys().filter(func(q): return g.ekin_known(q)).size() >= 6   # altı ekin alttaki ana düğmelere taşmasın
		ekin_row.add_theme_constant_override("separation", 2 if dar else 4)
		for ek in ekin_b:
			_ekin_btn_sync(ekin_b[ek], ek, ek == main.fekin)
			ekin_b[ek].custom_minimum_size.x = 78 if dar else 94
			ekin_b[ek].add_theme_constant_override("icon_max_width", 20 if dar else 30)
			ekin_b[ek].add_theme_font_size_override("font_size", 12 if dar else 13)
	hint.get_child(0).get_child(2).text = "Bitti" if "art arda" in t else "İptal"

func set_hint_ok(show: bool, ok: bool, ad := "Kur") -> void:
	hint_ok.visible = show
	hint_ok.disabled = not ok
	hint_ok.text = ad if ok or ad != "Kur" else "Olmaz"

## dar ekranda (çentik, büyük arayüz, dört haneli sayılar) üst şerit sıkışır, düğmeler ekran dışına çıkmaz
var ust_key := ""
var ust_ad := 0
var ust_rp: PanelContainer
var ust_tp: PanelContainer
var ust_tv: VBoxContainer
var sol_ust := UST      # soldaki harita ve bildirimin başladığı yer: şerit küçükse yukarı çıkar

## Ayarlar › Bilgi şeridi: 0 küçük (şerit, gün, görev ve bildirim az yer tutar), 1 büyük
func serit_uygula(kurulus := false) -> void:
	var b: bool = int(main.cfg.get("serit", 0)) == 1
	ust_rp.add_theme_stylebox_override("panel", Stil.Deri.yap([13, 8, 13, 8] if b else [9, 3, 9, 4], {"pah": 9 if b else 7, "dikis": b}))
	ust_tp.add_theme_stylebox_override("panel", Stil.Deri.yap([13, 8, 13, 8] if b else [7, 2, 8, 3], {"pah": 9 if b else 7, "dikis": b}))
	gok.custom_minimum_size = Vector2.ONE * (36 if b else 22)
	tday.add_theme_font_size_override("font_size", 16 if b else 13)
	tsea.add_theme_font_size_override("font_size", 14 if b else 12)
	ust_tv.add_theme_constant_override("separation", -4 if b else -3)
	for q in ust_c:
		ust_c[q].custom_minimum_size.y = 4.0 if b else 3.0
		(ust_c[q].get_parent() as Control).add_theme_constant_override("separation", -1 if b else -2)
	sol_ust = UST if b else 40.0
	mini.position.y = sol_ust + 2.0
	yazi_boy.ver(haber_l, 15 if b else 13)
	yazi_boy.ver(haber_n, 14 if b else 12)
	haber_l.add_theme_constant_override("line_spacing", 3 if b else -2)
	haber_en = 0.0
	(gorev.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_top = 7.0 if b else 3.0
	(gorev.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_bottom = 7.0 if b else 3.0
	yazi_boy.ver(gorev_l, 14 if b else 12)
	gorev_l.custom_minimum_size.x = GOREV_W if b else GOREV_K + 22.0 * maxi(0, yazi_boy.kat) + (0.0 if TranslationServer.get_locale() == "tr" else 26.0)
	for c in guide_h.get_children():   # satır yeni ölçüyle yeniden kurulur
		guide_h.remove_child(c)
		c.queue_free()
	yazi_boy.ver(guide_lbl, 14 if b else 13)
	guide_lbl.add_theme_constant_override("line_spacing", 3 if b else -1)
	_tut_en()
	yazi_boy.ver(peek_l, 15 if b else 13)
	ust_key = ""
	if not kurulus:
		_refresh()
		_toast_yer()
## gün yazısının en uzun hâli: 100. günden sonra "Sonbahar" kesiliyordu; mevsim değişince kutu oynamasın
func _gun_en(mevsimli: bool) -> float:
	var f := tday.get_theme_font("font")
	var boy := tday.get_theme_font_size("font_size")
	var en := 0.0
	for m in (Game.SEASONS if mevsimli else [""]):
		var y := "Gün %d · %s" % [g.day + 1, m] if mevsimli else "Gün %d" % (g.day + 1)
		en = maxf(en, f.get_string_size(tr(y), HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x)
	return ceilf(en) + 2.0

func _ust_sigdir() -> void:
	var yer: float = safe.size.x - safe.get_theme_constant("margin_left") - safe.get_theme_constant("margin_right")
	# yalnız yazı uzunluğu ya da ekran değişince ölçülür (her yenilemede yeniden dizilmesin)
	var key := "%d|%d" % [yer, tday.text.length()]
	for q in ust_c:
		key += "|%d" % lbl[q].text.length()
	if key == ust_key:
		if ust_ad >= 2:
			tday.text = "Gün %d" % (g.day + 1)
		return
	ust_key = key
	var b: bool = int(main.cfg.get("serit", 0)) == 1
	for ad in 5:   # 0 rahat, 1 sıkı, 2 mevsim adı yok, 3 gökyüzü resmi de yok, 4 yazı ve simgeler küçük
		ust_ad = ad
		ust_rh.add_theme_constant_override("separation", [7, 4, 3, 3, 1][ad])
		tday.custom_minimum_size.x = maxf(([150, 150, 72, 72, 72] if b else [118, 118, 58, 58, 58])[ad], _gun_en(ad < 2))
		if ad == 2:
			tday.text = "Gün %d" % (g.day + 1)
		gok.visible = ad < 3
		for q in ["f", "wa", "w", "yk", "s", "p", "h"]:
			ust_c[q].custom_minimum_size.x = [24, 20, 14, 14, 10][ad] if b else [18, 15, 12, 12, 9][ad]
			lbl[q].add_theme_font_size_override("font_size", (15 if ad == 4 else 18) if b else (12 if ad == 4 else 13))
			(lbl[q].get_parent().get_parent().get_child(0) as Control).custom_minimum_size = Vector2.ONE * ((18 if ad == 4 else 23) if b else (15 if ad == 4 else 17))
		if ust_bar.get_combined_minimum_size().x <= yer:
			return

var ref_us := 0
func refresh() -> void:
	if not g.imece.aday.is_empty() and not is_same(main.view.sel, g.imece.aday):
		g.imece.aday = {}   # yer önerisinin kartı kapandı
	var t0 := Time.get_ticks_usec()
	_refresh()
	ref_us = Time.get_ticks_usec() - t0

func _refresh() -> void:
	fit_modals()
	if main.kilitli() and not modal_open() and not acilis_acik():
		show_tam()
	if g.age_new >= 0:
		show_age(g.age_new)
		g.age_new = -1
	elif ilkkis_ac and Game.Ilk.var_mi(g) and not g.stats.ilk.son.gor and not modal_open() and not any_sheet() and g.event == null and main.view.mode == "" and not g.hostile_active():
		show_ilkkis()
	elif Game.Yollar.bekliyor(g) and not modal_open() and not any_sheet() and g.event == null and main.view.mode == "" and not g.hostile_active():
		show_yollar()
	if main.single_mode() or main.view.cizim():
		main._sync_ghost()   # yerleşim geçerliliği değişince "Kur/Olmaz" da güncellensin
	var st := g.st
	var pop := g.vil.size()
	var ah := roundi(g.avg_hap())
	lbl.w.text = str(int(st.w))
	lbl.s.text = str(int(st.s))
	lbl.f.text = str(g.sofra())
	lbl.p.text = "%d/%d" % [pop, g.cap()]
	lbl.h.text = str(ah)
	if alarm_btn != null:
		alarm_btn.visible = not any_sheet() and not modal_open() and (g.alarm or g.hostiles().any(func(w): return not w.leave and w.kind != "wolf") or g.wolves.size() >= 3)
		alarm_btn.text = "Silah başı: AÇIK" if g.alarm else "Silah başı!"
		var alt := -82.0   # seçim kartı sağa kadar uzanıyorsa düğme kartın üstüne çıkar
		var kr := card.get_global_rect()
		if card.visible and kr.end.x > alarm_btn.global_position.x and kr.end.y > alarm_btn.get_parent().size.y - 130.0:
			alt = minf(alt, kr.position.y - alarm_btn.get_parent().size.y - 6.0)
		alarm_btn.offset_top = alt - 48.0
		alarm_btn.offset_bottom = alt
	lbl.yk.text = str(int(st.yk))
	var yk_az: bool = Game.Odun.acil(g)
	lbl.yk.add_theme_color_override("font_color", Color("ff9b7a") if yk_az else (Color("ffd75e") if st.yk > 0 and st.yk >= Game.Odun.yer(g) else INK))
	lbl.wa.text = str(int(st.get("wa", 0)))
	lbl.wa.add_theme_color_override("font_color", Color("ff9b7a") if st.get("wa", 0) < g.water_need() else (Color("ffd75e") if st.get("wa", 0) >= g.wcap() else INK))
	var cp := g.scap()
	var FULL := Color("ffd75e")
	lbl.f.add_theme_color_override("font_color", Color("ff9b7a") if g.yiyecek() < pop * 2 * Game.GU else (FULL if g.sofra() >= cp else INK))
	lbl.w.add_theme_color_override("font_color", Color("ff9b7a") if yk_az and st.w < 10 else (FULL if st.w >= cp else INK))
	lbl.s.add_theme_color_override("font_color", FULL if st.s >= cp else INK)
	var danger := ""
	if g.horde_on:
		danger = "BÜYÜK AKIN!"
	elif not g.raiders.is_empty():
		danger = "Akın var!"
	elif g.horde_at > 0 and g.horde_at - g.day <= 5 and g.horde_at > g.day:
		danger = "Büyük akına %d gün" % (g.horde_at - g.day)
	elif g.bears.any(func(w): return not w.leave):
		danger = "Ayı yakında!"
	elif g.wolves_active():
		danger = "Kurtlar geldi!"
	elif not g.great.get("plan", {}).is_empty() and int(g.great.plan.at) - g.day <= 3:
		danger = "%s yakın" % Game.GREAT[g.great.plan.k].n
	elif g.sinav.k != "" and int(g.sinav.at) - g.day <= 3:
		danger = "%s: %s" % [Game.Sinav.T[g.sinav.k].n, Game.Sinav.kalan(g, g.sinav)]
	elif Game.Sel.seviye(g) > 0.05:
		danger = "Akarsu taştı"
	elif Game.Sel.kalan(g) >= 0:
		danger = "Taşkına %d gün" % Game.Sel.kalan(g)
	# ilk satır gün ve mevsim, ikinci satır tek önemli şey: tehlike, yoksa kışa kalan gün
	var fc := g.forecast()
	tday.text = "Gün %d · %s" % [g.day + 1, "gece" if g.is_night() else Game.SEASONS[g.season()]]
	tsea.text = danger if danger != "" else ("kışa %d gün" % fc.to_winter if fc.s < 3 else "bahara %d gün" % fc.winter_left)
	if danger == "" and g.weather != null:
		tsea.text += " · " + Game.WEATHER[g.weather.k].to_lower()
	tsea.add_theme_color_override("font_color", Color("ff8f6e") if danger != "" else (Color("ffb08f") if fc.s == 2 and not (fc.ok_food and fc.ok_wood) else Color(INK, 0.9)))
	_ust_sigdir()
	_acik_yaz()
	if sinav_box != null and sinav_box.visible:
		_sinav_yaz()
	if kab_sheet.visible:
		render_kab()
	_mini_gor()
	if build_sheet.visible:
		_render_build()
	if depo_box != null and depo_box.visible:
		render_depo()
	var IYI := Color("8fc653")
	var KOTU := Color("e5664a")
	for e in [["yk", st.yk, maxi(1, Game.Odun.yer(g)), yk_az], ["w", st.w, cp, yk_az and st.w < 10], ["s", st.s, cp, false], ["f", g.sofra(), cp, g.yiyecek() < pop * 2 * Game.GU], ["wa", st.get("wa", 0), g.wcap(), st.get("wa", 0) < g.water_need()], ["p", pop, maxi(1, g.cap()), false], ["h", ah, 100, ah < 35]]:
		ust_c[e[0]].renk_ver(KOTU if e[3] else (Color("ffd75e") if e[1] >= e[2] and e[0] != "h" else (IYI if e[0] != "h" or ah >= 60 else FIRE)))
		ust_c[e[0]].o = clampf(float(e[1]) / float(e[2]), 0.0, 1.0)
	gok.ver(g.day_frac(), g.season())
	kp_badge.text = str(g.kp)
	kp_badge.visible = gelisim_is().values().has(true)   # sayı yalnız harcanacak bir yer varken
	if tech_sheet.visible:
		render_tech()
	if tree != null and tree.visible:
		tree.refresh()
	if jobs_sheet.visible:
		render_jobs()
	else:
		_bos_rozet()
	if g.over and not over_box.visible and not newg.visible:
		over_don.visible = not main.Gecmis.liste().is_empty()
	over_box.visible = g.over and not newg.visible
	render_guide()
	render_event()
	render_win()
	if trade_sheet.visible:
		if g.trader == null:
			open_sheet(null)
		else:
			render_trade()
	if g.over:
		over_lbl.text = "%s %d gün yaşadı." % [g.kabile(), g.day]
	_card()

# ---------------- Depo penceresi: elimizdeki her şey, yeri ve sınırı ----------------
var depo_box: PanelContainer
var depo_v: VBoxContainer
var depo_s := []      # [mal, sayı yazısı, çubuk]
var depo_l: Label
const DEPO := [["Yiyecek", ["f", "et", "ke", "ta", "un", "fi", "tz", "bl"]], ["Yapı ve ocak", ["w", "s", "yk", "ot", "sm", "p"]], ["Malzeme", ["hd", "h", "b", "fl", "li", "km", "yu"]], ["Maden", ["cu", "sn", "bk", "tn"]], ["Köylülerin üstünde", ["t", "c", "kc", "ar", "ab", "ok"]]]

# ---------------- üst şeritteki değerlerin kısa açıklaması (dokununca altında açılır) ----------------
var acik_box: PanelContainer
var acik_t: Label
var acik_d: Label
var acik_b: Button
var acik_k := ""
var acik_ust: Control
var acik_son := 0      # bu andan sonra kendiliğinden kapanır (ms)
const ACIK_SN := 8

func _az(n: int, y: String) -> String:
	return "Kalmadı" if n <= 0 else y

## [başlık, ne işe yarar ve şimdiki durum, uyarı ("" yok)]
func acik_yazi(k: String) -> Array:
	var fc := g.forecast()
	var st := g.st
	var dolu := "Depo dolu, fazlası sığmaz: yeni depo kur."
	match k:
		"f":
			return ["Yiyecek %d/%d" % [g.sofra(), g.scap()], ("Köyün yemeği. Günde %d yenir, tahıl ve unla %d gün yeter." if int(st.ta) + int(st.un) > 0 else "Köyün yemeği. Günde %d yenir, %d gün yeter.") % [fc.eat_now, fc.food_days],
				_az(g.sofra(), "Az kaldı") + ": toplayıcı, avcı ya da çiftçi ata." if g.yiyecek() < g.vil.size() * 2 * Game.GU else (dolu if g.sofra() >= g.scap() else "")]
		"wa":
			return ["Su %d/%d" % [int(st.wa), g.wcap()], "Köylüler içer. Günde %d gider, sucular taşır." % g.water_need(),
				_az(st.wa, "Az kaldı") + ": sucu ata, uzaksa kuyu kur." if st.wa < g.water_need() else ("Kaplar dolu. Depo ve çömlek yeri artırır." if st.wa >= g.wcap() else "")]
		"w":
			return ["Odun %d/%d" % [int(st.w), g.scap()], "Yapı kurmaya ve yakacak yarmaya gider. Oduncular ağaç keser.",
				dolu if st.w >= g.scap() else (_az(st.w, "Azaldı") + ": oduncu ata." if st.w < 10 else "")]
		"yk":
			var yer: int = Game.Odun.yer(g)
			return ["Yakacak %d/%d" % [int(st.yk), yer] if yer > 0 else "Yakacak %d" % int(st.yk), "Ocağı yakar, kışın köyü ısıtır. Bugün %d gider, kış sonuna kadar %d gerek." % [Game.Odun.bugun(g), fc.winter_wood],
				"Odunluk kur: odun orada yarılıp yakacak olur." if yer == 0 else (_az(st.yk, "Az kaldı") + ": odun kes, baltacı ata." if Game.Odun.acil(g) else ("Odunluk dolu." if st.yk >= yer else ""))]
		"s":
			return ["Taş %d/%d" % [int(st.s), g.scap()], "Yapı ve alet için. Taşçılar kaya kırar.",
				dolu if st.s >= g.scap() else (_az(st.s, "Azaldı") + ": taşçı ata." if st.s < 5 else "")]
		"p":
			var ck := g.vil.filter(func(v): return v.child).size()
			return ["Köylü %d, yatacak yer %d" % [g.vil.size(), g.cap()], "%d yetişkin, %d çocuk. %d kişi işsiz." % [g.vil.size() - ck, ck, g.free_count() - Game.Ime.calisan(g)],
				"Yer kalmadı: kulübe kurarsan köy büyür." if g.vil.size() >= g.cap() else ""]
		"h":
			var ah := roundi(g.avg_hap())
			return ["Keyif %d/100" % ah, "Mutlu köylü hızlı, mutsuz köylü yavaş çalışır. %s" % Game.Key.ozet(g),
				"Düşük: mutsuz köylü köyden ayrılabilir." if ah < 35 else ""]
	return ["Yıl %d, gün %d" % [g.day / (Game.SDAYS * 4) + 1, g.day + 1], "%s. %s. %s" % [Game.SEASONS[g.season()], "%s %d gün daha sürer" % [Game.WEATHER[g.weather.k], maxi(1, int(g.weather.until) - g.day)] if g.weather != null else "Hava açık", ("Kışa %d gün." % fc.to_winter) if fc.s < 3 else ("Bahara %d gün." % fc.winter_left)],
		"" if fc.ok_food and fc.ok_wood else "Kış için %s yetmiyor." % (" ve ".join((["yiyecek"] if not fc.ok_food else []) + (["yakacak"] if not fc.ok_wood else [])))]

## aynı yere yeniden dokununca kapanır
func acikla(k: String, ust: Control) -> void:
	if modal_open():
		return
	if acik_box != null and acik_box.visible and acik_k == k:
		acik_box.visible = false
		return
	if acik_box == null:
		acik_box = _panel()
		acik_box.mouse_filter = Control.MOUSE_FILTER_STOP
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		acik_box.add_child(h)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 1)
		h.add_child(v)
		acik_t = Stil.yazi("", 16, FIRE)
		v.add_child(acik_t)
		acik_d = Stil.yazi("", 14, null, true)
		acik_d.custom_minimum_size = Vector2(250, 0)
		v.add_child(acik_d)
		acik_u = Stil.yazi("", 14, Color("ffb08f"), true)
		acik_u.custom_minimum_size = Vector2(250, 0)
		v.add_child(acik_u)
		acik_b = _button("")
		acik_b.custom_minimum_size = Vector2(64, 44)
		acik_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		acik_b.pressed.connect(func():
			acik_box.visible = false
			if acik_k == "p" or acik_k == "h":
				open_halk()
			else:
				show_depo())
		h.add_child(acik_b)
		ust_bar.get_parent().add_child(acik_box)
	acik_k = k
	acik_ust = ust
	acik_son = Time.get_ticks_msec() + ACIK_SN * 1000
	acik_b.visible = k != "gun"
	acik_b.text = "Halk" if k == "p" or k == "h" else "Depo"
	acik_box.visible = true
	_acik_yaz()

var acik_u: Label
func _acik_yaz() -> void:
	if acik_box == null or not acik_box.visible:
		return
	if modal_open() or Time.get_ticks_msec() > acik_son:
		acik_box.visible = false
		return
	var y := acik_yazi(acik_k)
	acik_t.text = y[0]
	acik_d.text = y[1]
	acik_u.text = y[2]
	acik_u.visible = y[2] != ""
	acik_box.reset_size()
	_acik_yer.call_deferred()

## değerin altında, ekranın içinde
func _acik_yer() -> void:
	acik_box.reset_size()
	var a: Control = acik_box.get_parent()
	var x := acik_ust.get_global_rect().get_center().x - a.global_position.x - acik_box.size.x * 0.5
	acik_box.position = Vector2(clampf(x, 0.0, maxf(0.0, a.size.x - acik_box.size.x)), ust_bar.position.y + ust_bar.size.y + 5.0)
	acik_box.get_parent().move_child(acik_box, -1)

func show_depo() -> void:
	if modal_open():
		return
	if depo_box == null:
		var m := _modal(560)
		depo_box = m[0]
		depo_v = m[1]
		root_ref().add_child(depo_box)
		m[2].text = "Depo"
		var nb := _button("Nasıl yapılır?")
		nb.add_theme_font_size_override("font_size", 14)
		nb.pressed.connect(func():
			depo_box.visible = false
			show_nasil())
		m[2].get_parent().add_child(nb)
		_modal_kapat(m[2], func(): depo_box.visible = false)
		depo_l = m[3]
		depo_v.add_theme_constant_override("separation", 5)
		for gr in DEPO:
			depo_v.add_child(Stil.baslik(gr[0]))
			var iz := GridContainer.new()
			iz.columns = 3
			iz.add_theme_constant_override("h_separation", 6)
			iz.add_theme_constant_override("v_separation", 4)
			depo_v.add_child(iz)
			for r in gr[1]:
				var k := Stil.kutu([7, 3, 7, 3])
				k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				k.custom_minimum_size = Vector2(186, 0)
				var h := HBoxContainer.new()
				h.add_theme_constant_override("separation", 6)
				k.add_child(h)
				h.add_child(Stil.resim(self, Stil.KAYNAK["f" if r == "f" else r], 24))
				var v := VBoxContainer.new()
				v.add_theme_constant_override("separation", 1)
				v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				h.add_child(v)
				var hh := HBoxContainer.new()
				v.add_child(hh)
				var ad := Stil.yazi({"f": "Hazır yiyecek", "t": "Alet", "ok": "Kule oku", "cu": "Bakır cevheri", "ab": "Bakır zırh", "ar": "Deri zırh", "p": "Çömlekler"}.get(r, Game.buyuk(Game.RESN.get(r, r))), 13, Color(INK, 0.85))
				ad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				hh.add_child(ad)
				var n := Stil.yazi("0", 15)
				hh.add_child(n)
				var c := Stil.cubuk(0.0, FIRE, 100, 4)
				c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				v.add_child(c)
				iz.add_child(k)
				depo_s.append([r, n, c, k])
		var kap := _button("Kapat")
		kap.custom_minimum_size.y = 44.0
		Stil.giydir(kap, "ana")
		kap.pressed.connect(func(): depo_box.visible = false)
		depo_v.add_child(kap)
	render_depo()
	depo_box.visible = true
	ustte(depo_box)

func _depo_yer(r: String) -> int:
	if Game.Yig.SOFRA.has(r) or r in ["w", "s", "ta", "fi"]:
		return g.scap()
	if Game.Yig.MAL.has(r):
		return Game.Yig.mal_yer(g)
	match r:
		"yk": return Game.Odun.yer(g)
		"ot": return Game.Sifa.yer(g)
		"sm": return Game.Agil.saman_yer(g)
		"un": return Game.Zin.UN_YER * g.count("ogut")
	return 0

func render_depo() -> void:
	var dl := Game.Yig.dolu(g)
	var sade: int = g.count("store") - g.count_lv("store", 2)
	var amb: int = g.count_lv("store", 2)
	depo_l.text = "%s · odun, taş, yiyecek ve tahılın her birine %d, öteki malların her birine %d yer.\n%s" % ["%d depo, %d ambar" % [sade, amb] if sade > 0 and amb > 0 else ("%d ambar" % amb if amb > 0 else "%d depo" % sade), g.scap(), Game.Yig.mal_yer(g), ("DOLU: %s. Yeni gelen yerde kalır: bir depo daha kur%s." % [", ".join(dl), " ya da ambara yükselt" if g.tech.has("ambar") else ""]) if not dl.is_empty() else "Bir mal dolunca yenisi yerde kalır; yer açmak için bir depo daha kur."]
	depo_l.add_theme_color_override("font_color", Color("ffab8c") if not dl.is_empty() else Color(INK, 0.85))
	for e in depo_s:
		var n := int(g.st.get(e[0], 0))
		var y := _depo_yer(e[0])
		e[1].text = "%d / %d" % [n, y] if y > 0 else str(n)
		var doluluk: float = 0.0 if y <= 0 else (float(g.sofra()) / y if Game.Yig.SOFRA.has(e[0]) and Game.Yig.bos(g, e[0]) <= 0 else float(n) / y)
		e[2].visible = y > 0
		e[2].o = clampf(doluluk, 0.0, 1.0)
		e[2].renk_ver(Color("ffd75e") if doluluk >= 1.0 else Color("8fc653"))
		e[3].modulate.a = 1.0 if n > 0 else 0.5

var card_sel = null
## köylünün şu an yaptığı iş (kart ve uzun basma balonu)
func task_of(v: Dictionary) -> String:
	var j = v.job
	var task := "Bekliyor"
	if j != null:
		match j.type:
			"gather": task = {"tree": "Odun kesiyor", "rock": "Taş kırıyor", "bush": "Meyve topluyor"}[j.node.k]
			"farm": task = "Hasat ediyor" if j.get("what", "") == "harvest" else ("Tohum ekiyor" if j.ph == "work" else "Tarlaya gidiyor")
			"carry": task = "Kaynak taşıyor"
			"build": task = "Söküyor" if j.b.get("yk", false) else ("Duvar güçlendiriyor" if j.b.get("dg", "") != "" else "İnşa ediyor")
			"zin": task = Game.Zin.Z[j.k].is if j.ph == "work" else Game.Zin.Z[j.k].yol
			"tasi": task = "Yerdeki malı taşımaya gidiyor" if j.ph == "go" else ("Avını yüzüyor" if j.ph == "yuz" else "Yükleniyor")
			"okt": task = "Kuleye ok taşıyor" if j.ph == "don" else "Kule için ok almaya gidiyor"
			"dik": task = "Fidan dikiyor" if j.ph == "work" else "Fidan dikmeye gidiyor"
			"kaz": task = Game.Mad.Y[j.sp.spk].is if j.ph == "work" else "Yatağa gidiyor: %s" % Game.SPECS[j.sp.spk].n.to_lower()
			"bakim": task = "Ağılda hayvanlara bakıyor"
			"yar": task = "Odun yarıyor" if j.ph == "work" else "Odunluğa gidiyor"
			"ot": task = "Şifalı ot topluyor (%s)" % Game.Sifa.AD[j.o.k].to_lower() if j.ph == "work" else "Şifalı ot aramaya gidiyor"
			"yemis": task = ("Fındık topluyor" if j.o.k == 0 else "Mantar topluyor") if j.ph == "work" else "Fındık ve mantar aramaya gidiyor"
			"sepet": task = "Balık sepetini boşaltıyor" if j.ph == "work" else "Balık sepetine gidiyor"
			"anma": task = "Mezar ziyaretine gidiyor" if j.ph == "go" else "Mezara çiçek bırakıyor"
			"imece": task = "Ata tapınağında çalışıyor" if j.ph == "work" else "Ata tapınağına gidiyor"
			"sleep": task = "Dinleniyor"
			"wander": task = "Dolaşıyor"
			"bos": task = Game.Bos.ad(v) if j.ph == "work" else "Arkadaşlarının yanına gidiyor" if Game.Bos.EN_AZ[j.k] > 1 else "Oturacak yer arıyor"
			"hunt": task = "Geyik avlıyor" if j.pt == "deer" else "%s avlıyor" % Game.buyuk(Game.WILDP[j.pt].name)
			"fight": task = {"bear": "Ayıyla savaşıyor", "raider": "Akıncılarla savaşıyor", "camper": "Akıncı kampında savaşıyor"}.get(j.wolf.kind, "Kurtla savaşıyor")
			"assault": task = "Akıncı kampına yürüyor"
			"flee": task = "Tehlikeden kaçıyor"
			"craft": task = "Kule için ok yapıyor" if j.has("okd") else ("%s %s" % ["Kalkan" if j.gr.k == "kalkan" else Game.Don.S[j.gr.k].k, "tamir ediyor" if j.gr.t else "yapıyor"]) if j.has("gr") else ("Alet yapıyor" if j.kind == "tool" else ("Zırh onarıyor" if j.get("item", "") == "tamir" else "Kışlık dikiyor" if j.get("item", "") == "kc" else "Zırh dikiyor" if j.get("item", "") == "ar" else "Giysi dikiyor"))
			"heal": task = ("Hastaya ot veriyor" if j.p.sick else "Yarayı otla sarıyor") if g.st.ot > 0 else "Hastaya bakıyor (ot yok)"
			"tame": task = "Hayvan evcilleştiriyor"
			"hide": task = "Saklanıyor"
			"goto": task = "Gönderildiği yere gidiyor"
			"watch": task = "Kulede nöbet tutuyor"
			"fish": task = "Buzu kırıyor" if j.ph == "kir" else ("Buzdaki delikten balık tutuyor" if j.has("buz") else "Balık tutuyor")
			"clay": task = "Çömlek yapıyor"
			"water": task = "Buzu kırıyor" if j.ph == "kir" else "Su taşıyor"
			"dance": task = "Şenlikte dans ediyor"
			"hearth": task = ("Ateşte fındık kavuruyor" if int(j.n) == 0 and Game.Yem.kavruluyor(g) else "Ateşin başında oturuyor") if j.ph == "sit" else "Ateşin başına gidiyor"
			"shaman": task = "Ritüel yapıyor" if j.rit != "" else "Tütsü yakıyor, ataları anıyor"
			"bury": task = "Ölüyü gömüyor"
			"douse": task = "Yangın söndürüyor"
			"saga": task = "Hikâye yolculuğunda: %s" % (Game.Saga.YER[g.saga.site.hk][0] if g.saga.site != null else "dönüyor")
			"scout": task = "Keşfe çıktı, bilinmeyen yerlere gidiyor"
			"paint": task = "Mağara duvarına resim yapıyor" if j.ph == "work" else "Mağaraya gidiyor"
			"rest": task = "Yoruldu, soluklanıyor"
			"visit":
				var vo = g.vil_by_id(int(j.o))
				task = ("%s görmeye gidiyor" % Game.ek(vo.name, "i")) if vo != null else "Birini görmeye gidiyor"
	if v.get("cr", "") != "":
		task = "Kriz: " + Game.CRISIS[v.cr].d
	elif int(v.get("insp", -1)) == g.day and task != "Bekliyor":
		task += " (ilham geldi!)"
	return task

var peek: PanelContainer
var peek_l: Label
var peek_t := 0.0
## p: dokunulan ekran noktası; balon parmağın üstünde durur (parmak kapatmasın)
## köylü kartının başlığı: "Alara · Usta Oduncu · 24 yaş". Unvan görevi zaten söylüyorsa görev yinelenmez
func _kim(v: Dictionary) -> String:
	var ti: String = Game.TITLES[v.ti] if v.get("ti", "") != "" else ""
	var is_ := _rn(v.role)
	return "%s%s%s%s · %d yaş" % [v.name, " · Reis" if int(v.id) == g.chief else "", (" · " + ti) if ti != "" else "", "" if ti.to_lower().ends_with(is_.to_lower()) else " · " + is_, int(v.age)]

func show_peek(txt: String, p: Vector2) -> void:
	peek_l.text = txt
	peek.reset_size()
	peek.visible = true
	peek_t = 3.5
	await get_tree().process_frame
	var vs := get_viewport().get_visible_rect().size
	var sz := peek.size
	# parmağın üstünde, olmazsa altında ya da yanında: görev kutusunu, haritayı, kartı örtmeyen ilk yer
	var alan := Rect2(6.0, 66.0, vs.x - 12.0, vs.y - 72.0)
	var engel := []
	for c: Control in [gorev, guide, ipu_box, mini, haber_p, card, mainrow, alarm_btn]:
		if c != null and c.is_visible_in_tree():
			engel.append(c.get_global_rect())
	var iyi := Vector2.ZERO
	var en_az := INF
	for q: Vector2 in [Vector2(-sz.x / 2.0, -sz.y - 54.0), Vector2(-sz.x / 2.0, 40.0), Vector2(-sz.x - 44.0, -sz.y / 2.0), Vector2(44.0, -sz.y / 2.0)]:
		var y := (p + q).clamp(alan.position, (alan.end - sz).max(alan.position))
		var r := Rect2(y, sz)
		var ceza := 0.0
		for e: Rect2 in engel:
			ceza += r.intersection(e).get_area()
		if r.grow(10.0).has_point(p):
			ceza += 4000.0   # parmağın altında kalmasın
		if ceza < en_az - 1.0:
			en_az = ceza
			iyi = y
	peek.position = iyi

func hide_peek() -> void:
	if peek != null:
		peek.visible = false

## başka bir köye geçildi (kayıt yüklendi, yeni kabile kuruldu): kurulu düğmeler ve satırlar eski köyün
## nesnelerine bağlı kalmasın, eski köyün bekleyen haberleri yeni köyde görünmesin
func yeni_koy() -> void:
	acts_key = ""
	halk_key = ""
	trade_key = ""
	tribe_key = ""
	log_key = ""
	card_sel = null
	del_b = null
	if ist_box != null:
		ist_box.key = ""
	if ime_box != null:
		ime_box.key = "?"
	yer_key = "?"
	DilPen.Ceviri.adlari_tani(g)
	if haber_p != null:
		haber_temizle()

func _card() -> void:
	var sel = main.view.sel
	if not is_same(sel, card_sel):   # başka bir şey seçildi: "İş ver" listesi açık kalmasın. (İçeriğe değil kimliğe bakılır: kayıt yüklenince aynı yapı yeni bir nesnedir)
		card_sel = sel
		card_t0 = Time.get_ticks_msec()
		acts_role = false
		acts_sil = false
		acts_key = ""
	if sel == null or main.view.mode != "" or any_sheet():
		card.visible = false
		acts_role = false
		return
	var t := ""
	var d := ""
	if sel.has("hunger"):
		var v: Dictionary = sel
		if not g.vil.has(v):
			main.view.sel = null
			card.visible = false
			return
		t = ("%s · çocuk · %d yaş" % [v.name, Game.Kisi.yas(v)] if Game.Kisi.yas(v) > 0 else "%s · bebek" % v.name) if v.child else _kim(v) + (" · yaşlı" if v.age >= Game.OLD_AGE else "")
		var task := task_of(v)
		if v.child:
			d = "%s · büyümesine %d gün · %s (%d)" % [task, Game.Kisi.buyume(g, v), Game.mood_word(v.hap), roundi(v.hap)]
		else:
			d = "%s · %s · en iyi: %s" % [task, Game.mood_word(v.hap), g.best_skill(v)]
			if Game.Don.savasci(v):
				d = Game.Don.ozet(g, v) + " · " + d
		var bk := g.blocked(v)
		if bk != "":
			d = "Takıldı: %s · %s" % [bk, d]
		if v.hp < 100:
			d += " · can %d" % v.hp
		if v.hunger > 0:
			d += " · aç (%d/3)" % v.hunger
		if v.sick:
			d += " · hasta"
		if v.cold:
			d += " · giysisi yok, üşüyor"
		var iq = Game.Ist.onun(g, v)
		if iq != null:
			d = "“%s” %d gün bekler." % [Game.Ist.soz(iq), Game.Ist.kalan(g, iq)] + ("" if Game.Ist.yeter(g, iq) or iq.b != "" else " %s." % Game.buyuk(Game.Ist.neden(g, iq)))
	elif sel.has("nm"):
		if not g.dogs.any(func(q): return is_same(q, sel)):
			main.view.sel = null
			card.visible = false
			return
		t = "%s · yavru köpek" % sel.nm if Game.Kpk.kucuk(g, sel) else "%s · köpek" % sel.nm
		d = Game.Kpk.ozet(g, sel)
	elif sel.has("spk"):
		var sp: Dictionary = sel
		t = Game.SPECS[sp.spk].n
		d = Game.SPECS[sp.spk].d
		if sp.spk == "cave":
			d += " Duvarlar resimli: her gün +2 kültür." if sp.done else " Duvarlar henüz boş."
		elif (sp.spk == "obsidian" or sp.spk == "copper") and g.want.get("stone", 0) == 0:
			d += " (Şu an taşçı yok.)"
	elif sel.has("hk"):
		if not Game.Saga.yerler(g).any(func(m): return is_same(m, sel)):
			main.view.sel = null
			card.visible = false
			return
		t = sel.get("ad", Game.Saga.YER[sel.hk][0])
		d = Game.Saga.kart_yazi(g, sel)
	elif sel.has("camp"):
		if g.camp != sel:
			main.view.sel = null
			card.visible = false
			return
		t = "Akıncı kampı"
		d = "Akınlar buradan geliyor (%s, köye %d kare). Saldırınca kamptakiler silaha sarılır: %d savunucu bekle. Dağıtırsan ganimet alırsın, akınlar uzun süre durur. Savaşçın: %d." % [g.dir_word(sel.x, sel.y), int(sqrt(Game.d2(sel.x, sel.y, g.fire().i, g.fire().j))), 3 + g.age + g.raid_size() / 2, g.fighters()]
		var sil: int = g.vil.filter(func(v): return Game.Don.savasci(v) and v.wp != "").size()
		if sil < g.fighters():
			d += " Yalnız %d tanesi silahlı: sopayla kamp dağıtılmaz, önce atölyede silah yaptır." % sil
		if sel.atk:
			d += " · SALDIRI SÜRÜYOR (%d savunucu kaldı)" % g.campers.size()
	elif sel.has("amt"):
		var o: Dictionary = sel
		t = {"tree": "Ağaç", "rock": "Kaya", "bush": "Meyve çalısı"}[o.k]
		if o.has("to"):
			t = "Yabani " + Game.EKIN[o.to].n.to_lower()
		if o.k == "tree":
			d = ("%d odun kaldı" % o.amt + (" · YANIYOR" if o.get("burn", 0.0) > 0 else "")) if o.amt > 0 else ("%s, yaklaşık %d gün sonra yeniden büyür%s" % ["Fidan" if o.has("fd") else "Yandı" if o.get("burnt", false) else "Kesildi", maxi(1, ceili((20 - o.rg) / float(Game.Orm.buyume(g, o)))), "" if o.has("fd") else " (ormancı hızlandırır)"])
		elif o.k == "rock":
			d = "%d taş kaldı" % o.amt
		else:
			d = ("%d tane · toplayınca tohum da gelir" if o.has("to") else "%d meyve · yenilenir") % o.amt
		if o.pri:
			d += " · öncelikli"
	else:
		var b: Dictionary = sel
		if not g.bld.has(b):
			main.view.sel = null
			card.visible = false
			return
		t = g.bname(b)
		if b.get("yk", false):
			var P := Game.Yik.parcalar(g, b)
			var dn := Game.Yik.ozet(g, [b])
			d = "Sökülecek%s%s%s" % [" · %%%d" % int(b.ykp / Game.Yik.emek(g, b) * 100) if b.ykp > 0.0 and P.size() == 1 else ": boştaki köylü bekleniyor", " · yerde kalacak: " + Game.Yik.bedel_s(dn) if dn.w + dn.s > 0 else "", " · öncelikli" if b.pri else ""]
		elif b.get("dg", "") != "":
			d = "Güçlendiriliyor: %s · %s%s" % [Game.BD[b.dg].name, "%%%d" % int(b.dgp / Game.BD[b.dg].work * 100) if b.dgp > 0.0 else "boştaki köylü bekleniyor", " · öncelikli" if b.pri else ""]
		elif b.up:
			d = "Yükseltiliyor: %s · %%%d" % [Game.UPG[b.k].name, int(b.uprog / Game.UPG[b.k].work * 100)]
		elif b.k == "field":
			d = _field_line(b)
		elif not b.done:
			d = "%s: %%%d%s" % ["Taşınıyor" if b.get("moved", false) else "İnşa ediliyor", mini(99, int(b.prog / g.work_of(b) * 100)), " · öncelikli" if b.pri else ""]
		elif b.k == "hut":
			var ot := Game.Ev.oturan(g, b)
			d = "%s%s" % [("Oturanlar (%d/%d): " % [ot.size(), Game.Ev.yatak(b)] + ", ".join(ot.map(func(v): return v.name))) if not ot.is_empty() else "%d kişilik, boş" % Game.Ev.yatak(b), "" if b.lv >= 2 else (" · Yerleşik yaşam ile uzun eve yükseltilebilir" if not g.tech.has("yerlesik") else " · uzun eve yükseltilebilir (5 kişi)")]
		elif b.k == "store":
			var dl := Game.Yig.dolu(g)
			d = "Bütün köyde yer: odun, taş, yiyecek %d; öteki mallar %d · %s%s" % [g.scap(), Game.Yig.mal_yer(g), "dolu: " + ", ".join(dl) if not dl.is_empty() else "yer var", " · 50 yiyeceği bozulmaktan korur" if b.lv >= 2 else ""]
		elif not b.done:
			d = "İnşa ediliyor: %%%d%s" % [mini(99, int(b.prog / g.work_of(b) * 100)), " · öncelikli" if b.pri else ""]
		elif b.k == "pottery":
			d = "%d çömlek · %d yiyecek korunuyor" % [g.st.p, roundi(g.st.p * 10 * Game.GU)]
		elif b.k == "workshop":
			d = "%d alet (%d yetişkin) · %s: ömrü %d gün · işler %%%d hızlı" % [g.st.t, g.adults().size(), g.alet_ad().to_lower(), int(Game.TOOL_OM[clampi(roundi(g.tq), 0, 3)]), roundi((g.tool_mult() - 1) * 100)]
			var ek := Game.Don.eksik(g)
			if not ek.is_empty():
				var ne: String = ek[0][2]
				d += " · sırada %s%s (%s): %s%s" % ["kalkan" if ne == "kalkan" else Game.Don.S[ne].k.to_lower(), " tamiri" if ek[0][3] else "", ek[0][0].name, Game.Don.bedel_yazi(g, ne, ek[0][3], ek[0][4] if ek[0].size() > 4 else 0), (", toplam %d parça" % ek.size()) if ek.size() > 1 else ""]
			if g.count("tower") > 0:
				d += " · %d kule oku hazır" % int(g.st.ok)
			if not g.gear.is_empty():
				d += " · yedekte %d parça" % g.gear.size()
		elif b.k == "tailor":
			d = Game.Giy.ozet(g) + " · giysi " + Game.bedel_yazi(Game.Giy.bedel(g, "c"))
			if g.tech.has("kislik"):
				d += ", kışlık " + Game.bedel_yazi(Game.Giy.bedel(g, "kc"))
			if g.tech.has("deri_zirh"):
				d += " · %d zırh (%d savaşçı)" % [Game.Don.zirh_n(g), g.fighters()]
		elif b.k == "ari" or b.k == "bahce":
			d = Game.Bah.ozet(g, b)
		elif b.k == "sepet":
			d = Game.Bal.ozet(g, b)
		elif b.k == "set":
			d = Game.Sel.ozet(g, b)
		elif b.k == "iskele":
			d = ("Kayık bağlı: balıkçı ilkbahardan sonbahara açılır." if g.tech.has("sal") else "Ucunda bir balıkçı çalışır. Sal buluşu kayık getirir.") + (" · balıkçı yok: İşçiler'den ata" if g.vil.all(func(v): return v.role != "fish") else "")
		elif b.k == "healer":
			d = "%d hasta, burada %d / %d yatıyor · %d şifacı · %s%s" % [g.vil.filter(func(v): return v.sick).size(), Game.Sifa.yatan(g, b), Game.Sifa.YATAK, g.vil.filter(func(v): return v.role == "heal").size(), Game.Sifa.ozet(g), "" if g.st.ot > 0 else ": otsuz bakım yarı yarıya tutar"]
		elif b.k == "ogut" or b.k == "firin":
			d = Game.Zin.ozet(g, b.k)
		elif b.k in ["gergi", "rack", "dokum", "tezgah"]:
			d = Game.Zin.ozet(g, {"gergi": "derici", "rack": "kurut", "dokum": "dokum", "tezgah": "doku"}[b.k])
		elif b.k == "forester":
			d = "%s · %d ormancı" % [Game.Orm.ozet(g, b), int(g.want.get("orman", 0))]
		elif b.k == "otcu":
			d = "%s · %d otçu%s" % [Game.Sifa.ozet(g), g.vil.filter(func(v): return v.role == "ot").size(), " · kışın ot yetişmez" if g.season() == 3 else " · her tedavi 1 ot"]
		elif b.k == "odunluk":
			var yn: int = g.vil.filter(func(v): return v.job != null and v.job.type == "yar").size()
			d = "%d / %d yakacak · kış sonuna %d gerek · %s · 1 odun = %d yakacak" % [g.st.yk, Game.Odun.yer(g), g.forecast().winter_wood, ("%d kişi yarıyor" % yn) if yn > 0 else ("istif yeterli" if g.st.yk >= Game.Odun.hedef(g) else ("yarılacak odun az" if not Game.Odun.gerek(g) else "baltacı bekliyor")), Game.Odun.KAT]
		elif b.k == "pen":
			d = Game.Agil.ozet(g, b)
		elif b.k == "tower":
			d = "%s · bekçi: %d · menzil 6 kare" % [Game.KuleOk.ozet(g, b) if int(b.ok) > 0 else "Oku bitti! " + Game.buyuk(Game.KuleOk.uyari(g).get_slice(": ", 1)),  g.vil.filter(func(v): return v.job != null and v.job.type == "watch" and v.job.b == b).size()]
		elif b.k == "fish":
			d = "%d balıkçı · %s" % [g.vil.filter(func(v): return v.role == "fish").size(), Game.Bal.soz(Game.Bal.ortalama(g))]
		elif b.k == "anit":
			d = "Kabilenin mirası tamamlandı. Mutluluk +6."
		elif b.k == "well" and b.done:
			d = "Kuyuda %d su kaldı · her gün %d dolar\nHastalık getirmez, yakın tarlaları sular" % [int(b.get("wy", 0)), g.well_yield()]
		elif b.k == "fire":
			d = "İstifte %d yakacak · bugün %d yanar\nKış sonuna kadar %d gerek%s" % [int(g.st.yk), Game.Odun.bugun(g), Game.Odun.ihtiyac(g), "" if g.count("odunluk") > 0 else ": Odunluk kur"]
		elif b.k == "totem":
			d = "Mutluluk +%d · %d günde bir bilgi verir" % [g.faith_bonus(), Game.gs(8)]
		else:
			d = Game.BD[b.k].desc.replace(" Art arda dokunarak çiz.", "")
	# ağaç, kaya, çalı: küçük tek satırlık kart, 5 sn dokunulmazsa kendiliğinden kapanır
	var compact: bool = sel.has("amt")
	if compact and Time.get_ticks_msec() - card_t0 > 5000:
		main.view.sel = null
		card.visible = false
		return
	card.custom_minimum_size = Vector2(320, 0) if compact else Vector2(clampf(mainrow.global_position.x - card.global_position.x - 8.0, 320.0, 440.0) if mainrow.is_visible_in_tree() else 440.0, 0)   # "Büyük" arayüzde İnşa düğmesine binmesin
	yazi_boy.ver(card_t, 14 if compact else 16)
	card_t.autowrap_mode = TextServer.AUTOWRAP_OFF if compact else TextServer.AUTOWRAP_WORD_SMART
	card_t.text = (t + " · " + d) if compact else t
	card_d.text = d
	card_d.visible = not compact and not (acts_role and sel.has("hunger"))   # iş listesi uzun: kart ekrandan taşmasın
	card_t.add_theme_color_override("font_color", INK if compact else FIRE)
	_card_resim(sel, compact)
	card.visible = true
	render_acts(sel)
	if compact:
		for c in acts.get_children():
			if c is Button:
				c.custom_minimum_size = Vector2(0, 30)
				yazi_boy.ver(c, 14)
	if card.size.x > card.get_combined_minimum_size().x + 1:
		card.size = Vector2(0, 0)   # büyük karttan küçüğe geçince eski genişlikte kalmasın

## kartın solundaki resim: köylünün yüzü ya da yapının kendisi
func _card_resim(sel, compact: bool) -> void:
	card_yuz.visible = sel.has("hunger")
	var ad := ""
	if sel.has("hunger"):
		if not is_same(card_yuz.v, sel) or str(card_yuz.get_meta("r", "")) != str(sel.role):
			card_yuz.v = sel
			card_yuz.set_meta("r", str(sel.role))
			card_yuz.queue_redraw()
	elif sel.has("nm"):
		ad = "dog_sit"
	elif sel.has("spk"):
		ad = "sp_" + str(sel.spk)
	elif sel.has("hk"):
		ad = "tp%d" % int(sel.get("ev", 0)) if sel.hk == "tapinak" else ("b_hut" if sel.hk == "yavru" else "ik_hikaye")
	elif sel.has("camp"):
		ad = "camp_tent"
	elif sel.has("amt"):
		ad = "@to_" + sel.to if sel.has("to") else {"tree": "ic_wood", "rock": "ic_stone", "bush": "ic_berry"}[sel.k]
	elif sel.has("k") and sel.k == "field":
		ad = "@tarla"
	elif sel.has("k"):
		ad = BIcon.ALT.get(sel.k, "")
		if ad == "":
			ad = main.view.age_sp(sel.k)
	card_im.visible = ad.begins_with("@") or ad != "" and main.view.SP.has(ad)
	card_im.ad = ad
	card_im.custom_minimum_size = Vector2(26, 46) if compact else Vector2(58, 54)   # küçük kartta başlık satırıyla ortalı

func _rn(r: String) -> String:
	return {"": "serbest", "wood": "oduncu", "stone": "taşçı", "yar": "baltacı", "ot": "otçu", "ogut": "öğütücü", "firin": "fırıncı", "derici": "derici", "orman": "ormancı", "kurut": "kurutucu", "doku": "dokumacı", "dokum": "dökümcü", "gather": "toplayıcı", "farm": "çiftçi", "hunt": "avcı", "fish": "balıkçı", "potter": "çömlekçi", "tool": "alet ustası", "tailor": "dikişçi", "heal": "şifacı", "herd": "çoban", "guard": "bekçi", "water": "sucu", "shaman": "şaman"}.get(r, r)


func _cost_s(c: Dictionary) -> String:
	var a := []
	if c.w > 0:
		a.append("%d odun" % c.w)
	if c.s > 0:
		a.append("%d taş" % c.s)
	if int(c.get("tn", 0)) > 0:
		a.append("%d tunç külçe" % c.tn)
	return ", ".join(a) if not a.is_empty() else "bedava"


# ---------------- 4. aşama: kart komutları, kabile paneli, küçük harita ----------------
var acts: HFlowContainer
var card_t0 := 0   # kartın açıldığı an (küçük kartlar kendiliğinden kapanır)
var acts_key := ""
var acts_role := false
var acts_sil := false   # köylü kartında silah seçimi açık
var del_t := 0
var del_b = null   # "Yık" onayı hangi bina için
var kab_sheet: PanelContainer
var durum_box: VBoxContainer   # göstergeler ve satırlar
var durum_rows := []
var gost := {}
var gost_row: HBoxContainer
var auto_rows := {}
var log_box: VBoxContainer
var log_key := ""
var mini: Mini

func _ready_p4(lay: Control, cv: VBoxContainer) -> void:
	acts = HFlowContainer.new()
	acts.add_theme_constant_override("h_separation", 6)
	acts.add_theme_constant_override("v_separation", 6)
	card_v.add_child(acts)
	# kabile paneli
	kab_sheet = _sheet("Kabile", "b_totem")
	var kb: VBoxContainer = kab_sheet.get_meta("body")
	durum_box = VBoxContainer.new()
	durum_box.add_theme_constant_override("separation", 3)
	kb.add_child(durum_box)
	durum_box.add_child(Stil.baslik("Ayrıntılar"))
	var gh2 := HBoxContainer.new()
	gh2.add_theme_constant_override("separation", 5)
	gost_row = gh2
	kb.add_child(gh2)   # göstergeler Durum sekmesinin en başında (_kab_tabs_build taşır)
	for e in [["f", "ic_berry", "yiyecek"], ["w", "ik_yak", "yakacak"], ["wa", "ic_drop", "su"], ["hap", "ic_happy", "keyif"]]:
		var gk := Stil.kutu([7, 4, 7, 5], null, true)
		var gv2 := VBoxContainer.new()
		gv2.add_theme_constant_override("separation", 1)
		gk.add_child(gv2)
		var gu := HBoxContainer.new()
		gu.add_theme_constant_override("separation", 5)
		gu.add_child(Stil.resim(self, e[1], 24))
		var gn := Stil.yazi("", 18)
		gu.add_child(gn)
		gv2.add_child(gu)
		var gc := Stil.cubuk(0.0, FIRE, 40, 7)
		gc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gv2.add_child(gc)
		var gl2 := Stil.sigdir(Stil.yazi(e[2], 13, Color(INK, 0.7)), 13)
		gv2.add_child(gl2)
		gh2.add_child(gk)
		gl2.set_meta("en_az", 9)
		gost[e[0]] = [gn, gc, gl2]
	kb.add_child(_hdr("Otomatik kurallar"))
	for e in [["wood", "Odun"], ["stone", "Taş"], ["food", "Yiyecek"], ["water", "Su"], ["winter", ""]]:
		var key: String = e[0]
		var r := HBoxContainer.new()
		r.add_child(Stil.resim(self, {"wood": "ic_wood", "stone": "ic_stone", "food": "ic_berry", "water": "ic_drop", "winter": "ic_snow"}[key], 24))
		var l := Stil.yazi("", 14, null, true)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(l)
		var row := {"l": l, "name": e[1]}
		if key != "winter":
			var mi := _button("−")
			mi.custom_minimum_size = Vector2(44, 44)
			mi.pressed.connect(func(): g.auto[key].thr = maxi(10, g.auto[key].thr - 10); render_kab())
			var pl := _button("+")
			pl.custom_minimum_size = Vector2(44, 44)
			pl.pressed.connect(func(): g.auto[key].thr = mini(300, g.auto[key].thr + 10); render_kab())
			r.add_child(mi)
			r.add_child(pl)
		var tg := Stil.Anahtar.new()
		tg.pressed.connect(func(): g.auto[key].on = tg.button_pressed; g.auto_t = 0.0; render_kab())
		r.add_child(tg)
		row.tg = tg
		var rk2 := Stil.kutu([8, 2, 5, 2])
		rk2.add_child(r)
		kb.add_child(rk2)
		auto_rows[key] = row
	kb.add_child(_hdr("Olaylar"))
	var kr := HBoxContainer.new()
	kr.add_theme_constant_override("separation", 6)
	_mbtn(kr, "Köyün öyküsü", func(): oyku_ac(), "ik_hikaye")
	ilk_b = _mbtn(kr, "İlk kışımız", func(): show_ilkkis(), "ic_snow")
	ad_dg = _mbtn(kr, "Köye ad ver", func(): koy_adi())
	kb.add_child(kr)
	kb.add_child(Stil.yazi("Kenarı turuncu olaya dokununca harita oraya gider.", 13, Color(INK, 0.7), true))
	log_box = VBoxContainer.new()
	log_box.add_theme_constant_override("separation", 3)
	kb.add_child(log_box)
	side.add_child(kab_sheet)
	side.move_child(kab_sheet, side.get_child_count() - 2)
	var kbn := _button("Kabile")
	kbn.custom_minimum_size = Vector2(0, 56)
	kbn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kbn.pressed.connect(func(): main.set_mode(""); open_sheet(kab_sheet); kab_seen = true; render_kab())
	mainrow.add_child(kbn)
	for b in mainrow.get_children():
		b.add_theme_font_size_override("font_size", 15)
	# ana düğmelerde üstte küçük simge, yazı altta
	var mks := ["build", "jobs", "tech", "kab"]
	for mi_k in mini(4, mainrow.get_child_count()):
		var e := [mainrow.get_child(mi_k), mks[mi_k]]
		var mb: Button = e[0]
		for stn in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			var sbx: StyleBox = mb.get_theme_stylebox(stn).duplicate()
			sbx.content_margin_top = 25
			sbx.content_margin_bottom = 2
			mb.add_theme_stylebox_override(stn, sbx)
		var mi := MIcon.new()
		mi.kind = e[1]
		mi.ui = self
		mi.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mi.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		mi.offset_top = 3
		mi.offset_bottom = 29
		mb.add_child(mi)
		mb.move_child(mi, 0)
	# küçük harita
	mini = Mini.new()
	mini.ui = self
	mini.position = Vector2(8, UST + 2)
	mini.size = Vector2(Mini.W, Mini.W / 2)
	mini.custom_minimum_size = mini.size
	lay.add_child(mini)

## ana düğme simgeleri: oyunun kendi resimlerinden
## başarım yıldızı (yazı tipinde yıldız yok): kazanılınca dolu altın, yoksa boş çizgi
class Yildiz extends Control:
	var dolu := false
	func _draw() -> void:
		var c := Vector2(size.x * 0.5, size.y * 0.5 + 0.5)
		var pts := PackedVector2Array()
		for q in 11:
			var r := 8.5 if q % 2 == 0 else 3.8
			pts.append(c + Vector2(0, -r).rotated(q * PI / 5.0))
		if dolu:
			draw_colored_polygon(pts.slice(0, 10), FIRE)
		draw_polyline(pts, FIRE if dolu else Color(0.55, 0.48, 0.4), 1.3, true)

class MIcon extends Control:
	var kind := ""
	var ui
	func _draw() -> void:
		var view = ui.main.view
		if view == null or view.SP.is_empty():
			return
		var n: String = {"build": "ic_cekic", "jobs": "ic_people", "tech": "b_fire_a1", "kab": "b_totem"}.get(kind, "")
		if not view.SP.has(n):
			return
		var s: Array = view.SP[n]
		var src := Rect2(s[0], s[1], s[2], s[3])
		if kind == "kab":
			src.size.y *= 0.34   # totemin kartal başı
		var k := minf(size.x / src.size.x, (size.y + 2.0) / src.size.y)
		var z := src.size * k
		var o := (size - z) * 0.5 + Vector2(0, 1)
		draw_texture_rect_region(view.sheet_of(n), Rect2(o + Vector2(0, 1.2), z), src, Color(0, 0, 0, 0.45))
		draw_texture_rect_region(view.sheet_of(n), Rect2(o, z), src)

func _geri_act(f: Callable) -> void:
	_act("‹", f).custom_minimum_size.x = 44.0

func _act(t: String, f: Callable, on := false) -> Button:
	var b := _button(t)
	b.custom_minimum_size = Vector2(0, 44)
	b.add_theme_font_size_override("font_size", 15)
	if on:
		b.toggle_mode = true
		b.button_pressed = true
	if t in ["Saldır!", "Emin misin?", "Herkes silah başına"]:
		Stil.giydir(b, "tehlike")
	elif t.begins_with("Yükselt"):
		Stil.giydir(b, "ana")
	b.pressed.connect(f)
	acts.add_child(b)
	return b

func silah_sec(v: Dictionary, k: String) -> void:
	v.wc = k
	acts_sil = false
	Game.Don.dagit(g)
	var ne: String = Game.Don.ister(g, v)
	if k == "":
		show_toast("%s silahını kendisi seçecek." % v.name, false)
	elif v.wp == ne:
		show_toast("%s: %s. %s" % [v.name, Game.Don.ad(v).to_lower(), Game.Don.S[k].d], false)
	else:
		show_toast("%s için %s atölyede yapılacak (%s). %s" % [v.name, Game.Don.S[k].k.to_lower(), Game.Don.bedel_yazi(g, k), Game.Don.S[k].d], false)

func _need_role(k: String) -> String:
	for R in Game.ROLES:
		if R.get("need", "") == k:
			return R.k
	return ""

func render_acts(sel) -> void:
	var key := ""
	if sel != null:
		# kimlik kararlı olmalı: hash(sel) köylü her adım yürüdükçe değişir, düğmeler basılırken yeniden kurulurdu
		var sid: int = sel.get_instance_id() if sel is Object else (int(sel.id) * 7919 if sel.has("hunger") and sel.has("id") else hash(sel.get("name", sel.get("nm", ""))) + int(sel.get("i", 0)) * 1000 + int(sel.get("j", 0)))
		key = "%d|%s|%s|%s|%s|%d" % [sid, sel.get("pri", false), main.view.follow == sel, str(sel.get("done", false)) + str(sel.get("lv", 0)) + str(sel.get("up", false)) + str(sel.get("rest", false)) + str(sel.get("yk", false)) + str(sel.get("dg", "")) + str(acts_sil) + str(sel.get("wc", "")) + str(sel.get("wp", "")), acts_role, 1 if Time.get_ticks_msec() - del_t < 3000 and is_same(del_b, sel) else 0]
		var sj = sel.get("job")
		if sel.has("hunger"):
			var iq = Game.Ist.onun(g, sel)
			key += "|i-" if iq == null else "|i%s%s" % [iq.k, Game.Ist.yeter(g, iq)]
		key += "|" + str(sel.get("role", "")) + "|" + str(g.free_count()) + "|" + str(sel.get("k", "")) + "|" + str(sel.get("atk", false)) + str(g.alarm) + "|" + str(sj is Dictionary and str(sj.get("type", "")) == "scout") + "|" + (g.saga.ph + str(Game.Saga.yolda(g)) + str(sel.get("ev", "")) + str(sel.get("on", "")) + str(sel.get("dur", "")) + (Game.Ime.tap_neden(g) if sel.hk == "tapinak" else "") if sel.has("hk") else "")
	if key == acts_key:
		return
	acts_key = key
	for c in acts.get_children():
		acts.remove_child(c)
		c.queue_free()
	if sel == null:
		return
	if sel.has("nm"):
		_act("Adını değiştir", func(): _oyk().sor("Köpeğin yeni adı", sel.nm, false, func(s: String):
			if not Game.Kpk.ad_ver(g, sel, s):
				show_toast("Bu adda bir köpek zaten var.", false)
			DilPen.Ceviri.adlari_tani(g)))
		return
	if sel.has("hunger"):
		var v: Dictionary = sel
		if acts_sil and Game.Don.savasci(v):
			_geri_act(func(): acts_sil = false)
			_act("Kendisi seçsin", func(): silah_sec(v, ""), v.wc == "")
			for sk in Game.Don.S:
				if g.tech.has(Game.Don.S[sk].tech):
					var k3: String = sk
					var sb := _act(Game.Don.S[sk].k, func(): silah_sec(v, k3), v.wc == sk)
					sb.icon = Stil.doku(main.view, Game.Don.simge(sk, Game.Don.kademe(g)))
					sb.add_theme_constant_override("icon_max_width", 24)
			return
		if acts_role:
			_geri_act(func(): acts_role = false)
			_act("Serbest", func(): g.set_role(v, ""); acts_role = false, v.role == "")
			for R in Game.ROLES:
				var rk: String = R.k
				if v.role == rk or g.want.get(rk, 0) < g.slots(rk):
					_act(R.name, func(): g.set_role(v, rk); acts_role = false, v.role == rk)
			for q in acts.get_children():   # yirmi iş sığsın: büyük yazıda da olağan boy
				q.set_meta("yz_sabit", true)
				q.custom_minimum_size.y = 40.0
			return
		var iq = Game.Ist.onun(g, v)
		if iq != null:   # istek bekleyen köylüde önce cevap düğmeleri; öteki işler günlükte ve cevaptan sonra
			for ib in preload("res://scripts/istek_pen.gd").dugmeler(self, iq):
				acts.add_child(ib)
			_act("Günlük", func(): render_vlog(v); vlog_box.visible = true)
			return
		_act("Takibi bırak" if main.view.follow == v else "Takip et", func(): main.view.follow = null if main.view.follow == v else v)
		_act("Günlük", func(): render_vlog(v); vlog_box.visible = true)
		if not v.child:
			_act("Gönder", func(): main.set_mode("goto"))
			_act("İş ver", func(): acts_role = true)
			if Game.Don.savasci(v) and g.tech.keys().any(func(q): return Game.Don.S.values().any(func(z): return z.tech == q)):
				_act("Silah ›", func(): acts_sil = true)
			_act("Keşfet", func():
				if not g.send_scout(v):
					show_toast("Gidilebilecek yerlerin hepsi biliniyor.", false), v.job != null and v.job.type == "scout")
	elif sel.has("spk"):
		var sp: Dictionary = sel
		if sp.spk == "cave" and not sp.done:
			_act("Duvar resmi yap", func(): show_toast(g.order_paint(sp), false))
	elif sel.has("hk") and sel.hk in ["tapinak", "yavru"]:
		_imece_act(sel)
	elif sel.has("hk"):
		if is_same(sel, g.saga.site) and g.saga.ph == "is" and g.saga.tk.get("t", "") == "yer":
			_act("Kafile yolda" if Game.Saga.yolda(g) > 0 else "Kafileyi yolla", saga_yolla, Game.Saga.yolda(g) > 0)
	elif sel.has("camp"):
		var cp: Dictionary = sel
		_act("Geri çağır" if cp.atk else "Saldır!", func(): g.camp_order(not cp.atk), cp.atk)
		_act("Herkes silah başına" if not g.alarm else "Silah başı açık", func(): g.alarm = not g.alarm, g.alarm)
	elif sel.has("amt"):
		var o: Dictionary = sel
		if o.amt > 0:
			_act("Öncelikli" if o.pri else "Öncelik ver", func():
				o.pri = not o.pri
				g._pri_t = -99.0, o.pri)
			_act("Çevredekiler de", func():
				var n := g.mark_area(o)
				show_toast("%d kaynak daha öncelikli." % n if n > 0 else "Çevrede başka yok.", false))
	else:
		var b: Dictionary = sel
		if b.k == "fire":
			return
		if not b.done or b.up or b.get("yk", false) or b.get("dg", "") != "":
			_act("Öncelikli" if b.pri else "Önce bunu yap", func():
				var on: bool = not b.pri
				for q in (g.field_group(b.fg) if b.k == "field" else [b]):
					q.pri = on, b.pri)
		if b.get("yk", false):
			_act("Sökmekten vazgeç", func():
				Game.Yik.vazgec(g, b)
				show_toast("%s yerinde kalıyor." % Game.BD[b.k].name, false))
			return
		var guc := Game.Yik.gucler(g, b)
		if acts_role and not guc.is_empty():
			_geri_act(func(): acts_role = false)
			var bit := Game.Yik.bitisik(g, b)
			for gk in guc:
				var gk2: String = gk
				var fk := Game.Yik.fark(g, b.k, gk2)
				for L in ([[b], bit] if bit.size() > 1 else [[b]]):
					_act("%s · %s (%s)" % [Game.BD[gk2].name, "bu parça" if L.size() == 1 else "bitişik %d parça" % L.size(), Game.Yik.bedel_s(fk, L.size())], func():
						var gn := Game.Yik.guclendir(g, L, gk2)
						acts_role = false
						show_toast("Malzeme yetmiyor: parça başına %s gerek." % Game.Yik.bedel_s(fk) if gn == 0 else (("%d parça %s olacak." % [gn, Game.BD[gk2].name.to_lower()]) if gn == L.size() else "Malzeme %d parçaya yetti (%d parçadan): %s olacak." % [gn, L.size(), Game.BD[gk2].name.to_lower()]), false))
			return
		if not guc.is_empty():
			_act("Güçlendir ›", func(): acts_role = true)
		if b.get("dg", "") != "":
			_act("Güçlendirmeyi bırak", func(): Game.Yik.guc_vazgec(g, b))
		if Game.UPG.has(b.k) and b.done and b.lv < 2 and not b.up and g.tech.has(Game.UPG[b.k].tech):   # buluş yoksa düğme yok (kartta yazıyor)
			_act("Yükselt: %s" % Game.UPG[b.k].name, func():
				var why := g.can_upgrade(b)
				if why == "ok":
					g.upgrade(b)
				else:
					show_toast("%s (%d odun, %d taş): %s" % [Game.UPG[b.k].name, Game.UPG[b.k].cost.w, Game.UPG[b.k].cost.s, why], false))
		if b.k == "field" and b.done:
			if acts_role:
				_geri_act(func(): acts_role = false)
				for ek in Game.EKIN:
					if g.ekin_known(ek):
						var key2: String = ek
						_act("%s · %d" % [Game.EKIN[ek].n, g.seeds(ek)], func():
							g.set_ekin(b.fg, key2)
							acts_role = false
							show_toast("Bundan sonra %s ekilecek. %s" % [Game.EKIN[key2].n.to_lower(), Game.EKIN[key2].d], false), b.cr == ek)
				return
			_act("Ekin ›", func(): acts_role = true)
			_act("Boyut", func(): main.grow_field(b))
			_act("Dinleniyor" if b.rest else "Dinlendir", func(): g.toggle_rest(b), b.rest)
		if b.k == "shaman" and b.done and not acts_role:
			_act("Törenler ›", func(): acts_role = true)
		if b.k == "shaman" and b.done and acts_role:
			# tören listesi ayrı sayfada: kart ekrana sığsın
			_geri_act(func(): acts_role = false)
			for rk2 in Game.RITUALS:
				var rkey: String = rk2
				if g.age < int(Game.RITUALS[rkey].get("age", 0)):
					continue
				_act("%s (%s)" % [Game.RITUALS[rkey].n, g.rit_cost_now(rkey)], func():
					var why := g.order_ritual(rkey)
					show_toast(("Şaman %s için hazırlanıyor: %s" % [Game.RITUALS[rkey].n.to_lower(), Game.RITUALS[rkey].d]) if why == "ok" else "%s: %s" % [Game.RITUALS[rkey].n, why], false))
			return
		var rk := _need_role(b.k)
		if b.done and rk != "":
			_act("+ İşçi", func(): g.add_worker(rk))
		if not Game.WALLS.has(b.k) and b.k != "road" and b.k != "field" and b.k != "kopru" and b.k != "iskele" and b.k != "sepet":
			_act("Taşı", func(): main.set_mode("move"))
		var armed := Time.get_ticks_msec() - del_t < 3000 and is_same(del_b, b)
		_act("Emin misin?" if armed else ("Yık" if b.done else "İptal et"), func():
			if Time.get_ticks_msec() - del_t < 3000 and is_same(del_b, b):
				del_t = 0
				del_b = null
				Game.Yik.isaret(g, b)   # bitmiş yapıyı köylüler söker; kurulmamışı hemen kalkar
				if not g.bld.any(func(q): return is_same(q, b)):
					main.view.sel = null
			else:
				del_t = Time.get_ticks_msec()
				del_b = b)

func _gosterge(k: String, n: String, o: float, alt: String) -> void:
	var e: Array = gost[k]
	e[0].text = n
	e[1].o = clampf(o, 0.0, 1.0)
	var c := Color("e5664a") if o < 0.45 else (FIRE if o < 0.95 else Color("8fc653"))
	if e[1].renk != c:
		e[1].renk = c
		e[1].queue_redraw()
	if e[2].text != alt:
		e[2].text = alt
		Stil.sig_ayar(e[2])

const DURUM_IC := {"Tohum": "ic_wheat", "Destan": "im_tac", "Hikâye": "ik_hikaye", "Senaryo": "im_rozet", "Mevsim": "ic_wheat", "Yiyecek": "ic_berry", "Kış hazırlığı": "ic_snow", "Bozulma": "ic_meat", "Depo yeri": "b_store", "Su": "ic_drop", "Giysi": "ik_c", "Sağlık": "ik_ot", "Yaşlar": "ic_people", "Malzeme": "ik_h",
	"Savaş": "ik_yay", "Hayvanlar": "goat_graze", "Tehlike": "im_unlem", "Gelişim": "ik_kp", "Kültür": "b_menhir", "Ölüler": "b_grave", "Akıncı kampı": "camp_tent", "Av baskısı": "deer_graze0", "Zorluk": "im_rozet", "Keyif": "ic_happy", "Evler": "b_hut", "Kule oku": "ik_okd"}

## "Ad: bilgi" satırları: simge, ad, bilgi. Satırlar bir kez kurulur, yazıları yerinde değişir
func _durum_yaz(rows: Array) -> void:
	while durum_rows.size() < rows.size():
		var k := Stil.kutu([7, 2, 8, 2], null, durum_rows.size() % 2 == 1)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 7)
		k.add_child(h)
		var im := Stil.resim(self, "", 20)
		h.add_child(im)
		var a := Stil.yazi("", 14, FIRE)
		a.custom_minimum_size = Vector2(104, 0)
		a.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(a)
		var b := Stil.yazi("", 14, null, true)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
		durum_box.add_child(k)
		durum_rows.append([k, im, a, b, false])
	for i in durum_rows.size():
		var r: Array = durum_rows[i]
		r[0].visible = i < rows.size()
		if i >= rows.size():
			continue
		var s: String = rows[i]
		var p := s.find(": ")
		var ad := s.left(p)
		var de := s.substr(p + 2)
		r[1].ad = DURUM_IC.get(ad, "im_rozet")
		r[2].text = ad.get_slice(" (", 0)
		r[3].text = Game.buyuk(de)
		var kotu: bool = "eksik" in de or "SIĞMAZ" in de or "yangın" in de or (ad == "Tehlike" and de != "yok")
		if kotu != r[4]:
			r[4] = kotu
			r[3].add_theme_color_override("font_color", Color("ffab8c") if kotu else INK)

func render_kab() -> void:
	if g == null or g.auto.is_empty():
		return
	if ist_box != null:
		ist_box.yaz()
	var fc := g.forecast()
	var pop := g.vil.size()
	var sick := g.vil.filter(func(v): return v.sick).size()
	var cold := g.vil.filter(func(v): return v.cold).size()
	var pens := g.wild.filter(func(a): return a.pen != null).size()
	var hz := []
	if not g.raiders.is_empty(): hz.append("akın")
	if g.bears.any(func(w): return not w.leave): hz.append("ayı")
	if g.wolves_active(): hz.append("kurtlar")
	var rows := [
		"Mevsim: %s · %s" % [Game.SEASONS[fc.s], ("kışa %d gün" % fc.to_winter) if fc.s < 3 else ("bahara %d gün" % fc.winter_left)],
		"Yiyecek: %d%s%s · günde %d yenir · %d gün yeter" % [g.sofra(), " (%s)" % ", ".join(([] if g.st.et <= 0 else ["%d çiğ et" % g.st.et]) + ([] if g.st.ke <= 0 else ["%d kuru et" % g.st.ke])) if g.st.et + g.st.ke > 0 else "", (" + %d tahıl ve un" % (g.st.ta + g.st.un)) if g.st.ta + g.st.un > 0 else "", fc.eat_now, fc.food_days],
		"Kış hazırlığı: %d yiyecek %s · %d yakacak %s" % [fc.need_food, "yeter" if fc.ok_food else "eksik", fc.winter_wood, "hazır" if g.st.yk >= fc.winter_wood else (("için %d odun yarılacak" % fc.wood_req) if fc.ok_wood else ("eksik (%d var)" % g.st.yk + ("" if g.count("odunluk") > 0 else (", Odunluk yapılıyor" if Game.Odun.bekliyor(g) else ", Odunluk kur"))))],
		"Bozulma: günde ~%d yiyecek · çömlek ve tuz korur, kuru et bozulmaz" % fc.spoil,
		("Depo yeri: %d · kışa %d gerekir, SIĞMAZ: depo ya da ambar kur" % [g.scap(), fc.store_need]) if fc.cap_short and fc.s < 3 else "Depo yeri: %d (odun, taş, yiyecek, tahıl) · öteki mallar %d%s" % [g.scap(), Game.Yig.mal_yer(g), "" if Game.Yig.dolu(g).is_empty() else " · eksik yer: " + ", ".join(Game.Yig.dolu(g).slice(0, 4))],
		"Su: %d / %d · günde %d içilir · %d kuyu%s" % [int(g.st.get("wa", 0)), g.wcap(), g.water_need(), g.count("well"), " · dere kışın donar" if g.count("well") == 0 else ""],
		"Giysi: %s · Alet: %d (%s)" % [Game.Giy.ozet(g), g.st.t, g.alet_ad()],
		"Sağlık: %d hasta · %d üşüyor · şifalı ot %d" % [sick, cold, g.st.ot],
		_ages_row(),
		Game.Key.satir(g),
		"Malzeme: ham deri %d · deri %d · kumaş %d · yün %d · kemik %d · çakmaktaşı %d%s" % [g.st.hd, g.st.h, g.st.km, g.st.yu, g.st.b, g.st.fl, (" · bakır %d · tunç %d" % [g.st.bk, g.st.tn]) if g.age >= 3 else ""],
		"Savaş: %s%s" % [Game.Don.kabile(g), " · yük hayvanları çalışıyor" if g.pack else ""],
		"Hayvanlar: %d ağılda%s · %d saman · %d köpek%s" % [pens, " (%d öküz)" % Game.Agil.okuz(g) if Game.Agil.okuz(g) > 0 else "", int(g.st.sm), g.dogs.size(), " (aç, dövüşmez)" if g.kopek_ac and not g.dogs.is_empty() else ""],
		"Evler: %d kişinin evi var · %d kişi ocak başında yatıyor" % [pop - Game.Ev.evsiz(g), Game.Ev.evsiz(g)],
		"Kule oku: %s" % ("kule yok" if g.count("tower") == 0 else "%d kulede %d ok · atölyede %d%s" % [g.count("tower"), Game.KuleOk.kuleler(g).reduce(func(a, b): return a + int(b.ok), 0), int(g.st.ok), " · %d kulede eksik!" % Game.KuleOk.biten(g) if Game.KuleOk.biten(g) > 0 else ""]),
		"Tehlike: %s" % (", ".join(hz) if not hz.is_empty() else "yok"),
		"Gelişim: %s · %d bilgi · %d buluş" % [Game.AGES[g.age], g.kp, g.tech.size()],
		"Kültür: %d / %d (Tunç Çağı'nda kültür zaferi) · İnanç: %s" % [int(g.cult), Game.CULT_WIN, (Game.FAITHS[g.faith].n + " (" + Game.FAITHS[g.faith].d + ")") if g.faith != "" else "henüz seçilmedi (Gelişim: Atalar ruhu)"],
		"Ölüler: %d gömülmeyi bekliyor · %d mezarlık" % [g.bodies.size(), g.count("grave")],
		"Akıncı kampı: %s%s · %d tuzak" % [("%s yönde (dokunup saldırabilirsin)" % g.dir_word(g.camp.x, g.camp.y)) if g.camp != null else "bilinmiyor", (" · büyük akına %d gün" % (g.horde_at - g.day)) if g.horde_at > 0 and g.horde_at - g.day <= Game.Sinav.akin_once(g) else "", g.count("trap")],
		"Av baskısı: %s · %d ormancı kulübesi%s" % [g.hunt_word(), g.count("forester"), " · yangın var!" if not g.burning.is_empty() or not g.bburn.is_empty() else ""],
	]
	var tl := []
	for ek in Game.EKIN:
		if g.ekin_known(ek):
			tl.append("%s %d" % [Game.EKIN[ek].n.to_lower(), g.seeds(ek)])
	rows.append("Tohum: " + " · ".join(tl))
	rows.append("Zorluk: %s · tehlike: %s" % [Game.DIFFN[g.diff], g.threat_word()])
	if g.epic_on():
		rows.push_front("Destan: %s · şan %d/%d · %d/%d büyük iş" % [g.epic_title(), int(g.epic.san), g.epic_max(), g.epic.done.size(), Game.EPIC.size()])
	if g.scen != "":
		var sp := g.scen_goal()
		rows.push_front("Senaryo: %s · %s (%d/%d)%s%s" % [Game.SCEN[g.scen].name, g.goal_text(), sp[0], sp[1], " · kazanıldı" if g.won else (" · süre doldu" if g.lost else ""), (" · %d gün kaldı" % maxi(0, g.time_limit() - g.day)) if g.time_limit() > 0 and not g.won and not g.lost else ""])
	kab_trade.visible = g.trader != null
	var seen_n := 0
	for q in g.seen:
		seen_n += q
	var bekleyen: bool = g.specs.any(func(sp): return not sp.found)
	var xt := "Harita: %s · %%%d keşfedildi" % [Game.MAPS[g.mtype].n, roundi(100.0 * seen_n / (Game.N * Game.N))]
	if bekleyen:
		xt += " · gizli yerler var"
	render_yerler()
	xt += "\n" + Game.Sef.satir(g)
	exped_lbl.text = xt
	adv_lbl.visible = adv_on
	if adv_on:
		adv_lbl.text = "\n".join(g.advice().map(func(a): return "• " + a))
	for k in exped_btns.size():
		var sw: String = g.exped_why(2)
		exped_btns[k].disabled = sw != "ok"
		exped_btns[k].text = "Uzak sefer hazırla" if sw == "ok" else ("Sefer yolda" if g.exped != null else "Uzak sefer: " + sw)
	render_tribes()
	if kab_tab == "halk":
		render_halk()
		render_soy()
	elif kab_tab == "kural":
		render_tore()
	if ime_box != null:
		kab_tbtns.imece.visible = Game.Ime.acik(g)
		if kab_tab == "imece":
			if Game.Ime.acik(g):
				ime_box.yaz()
			else:
				_kab_show("durum")   # başka kayıt açıldı, orada henüz yok
	ach_lbl.text = "%d / %d kazanıldı" % [main.meta.ach.size(), Game.ACH.size()]
	for a in Game.ACH:
		var al: Array = ach_rows[a.k]
		var var_mi: bool = main.meta.ach.has(a.k)
		al[0].dolu = var_mi
		al[0].queue_redraw()
		al[1].add_theme_color_override("font_color", FIRE if var_mi else Color(0.95, 0.9, 0.8))
	_gosterge("f", str(g.sofra()), float(g.yiyecek()) / maxf(1.0, fc.need_food), ("tahılla %d gün" if g.yiyecek() > g.sofra() else "%d gün yeter") % fc.food_days)   # sayı üst şeritle aynı
	_gosterge("w", str(int(g.st.yk)), float(g.st.yk) / maxf(1.0, fc.winter_wood), "%d gerek" % fc.winter_wood)
	_gosterge("wa", str(int(g.st.get("wa", 0))), float(g.st.get("wa", 0)) / maxf(1.0, g.water_need() * 2.0), "günde %d su" % g.water_need())
	_gosterge("hap", str(roundi(g.avg_hap())), g.avg_hap() / 100.0, Game.mood_word(g.avg_hap()))
	_durum_yaz(rows)
	render_goals()
	render_saga()
	var role_n := {"wood": "oduncu", "stone": "taşçı", "food": "yiyecek işçisi", "water": "sucu"}
	for key in auto_rows:
		var row: Dictionary = auto_rows[key]
		var on: bool = g.auto[key].on
		if key == "winter":
			row.l.text = "Sonbaharda kış için yiyecek ve odun işçisi ekle"
		else:
			row.l.text = "%s %d altına düşerse %s ekle" % [row.name, g.auto[key].thr, role_n[key]]
		row.tg.button_pressed = on
	ilk_b.visible = Game.Ilk.var_mi(g)
	ad_dg.text = "Köy adını değiştir" if g.ad != "" else "Köye ad ver"
	var lk := "%d|%s" % [g.elog.size(), "%s|%s" % [g.elog[-1].d, g.elog[-1].m] if not g.elog.is_empty() else ""]
	if lk != log_key:
		log_key = lk
		for c in log_box.get_children():
			log_box.remove_child(c)
			c.queue_free()
		if g.elog.is_empty():
			var l := Label.new()
			l.text = "Henüz olay yok."
			l.add_theme_font_size_override("font_size", 14)
			log_box.add_child(l)
		var n := 0
		for e in gunluk_satir(g.elog):
			var b := _button("Gün %d · %s" % [e.d + 1, e.m])
			b.add_theme_font_size_override("font_size", 14)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.custom_minimum_size = Vector2(0, 32)
			var ser := Color("e5664a") if e.w else (Color(FIRE, 0.75) if e.at != null else Color(INK, 0.22))
			for stn in ["normal", "hover", "disabled"]:
				b.add_theme_stylebox_override(stn, Stil.satir([10, 5, 8, 5], ser, stn == "hover"))
			if e.w:
				b.add_theme_color_override("font_color", Color("ffb08f"))
			var at = e.at
			if at != null:
				b.pressed.connect(func(): open_sheet(null); main.jump_to(at[0], at[1]))
			else:
				b.disabled = true
				b.add_theme_color_override("font_disabled_color", Color(INK, 0.75) if not e.w else Color("ffb08f"))
			log_box.add_child(b)
			n += 1
			if n >= 40:
				break


## günlüğün satırları, yeniden eskiye: aynı günün dostlukları ve gerçekleşen hayalleri tek satırda toplanır
## (şenlik akşamı on beş ayrı satır oluyor, asıl olaylar aşağıda kalıyordu)
static func gunluk_satir(elog: Array) -> Array:
	const DOST := " dost oldu."
	const HAYAL := " hayali gerçekleşti: "
	var out := []
	var yer := {}      # "gün|tür" -> [satır, adlar]
	for k in range(elog.size() - 1, -1, -1):
		var e: Dictionary = elog[k]
		var m := String(e.m)
		var tur := ""
		var ad := ""
		if m.ends_with(DOST) and " ile " in m:
			tur = "dost"
			ad = m.trim_suffix(DOST).replace(" ile ", " ve ")
		elif HAYAL in m:
			tur = m.get_slice(HAYAL, 1).trim_suffix(".")
			ad = m.get_slice(HAYAL, 0).get_slice("'", 0)
		if tur == "":
			out.append(e)
			continue
		var an := "%d|%s" % [e.d, tur]
		if not yer.has(an):
			var y := e.duplicate()
			out.append(y)
			yer[an] = [y, [ad]]
			continue
		var top: Array = yer[an][1]
		top.append(ad)
		var ilk: String = ", ".join(top.slice(0, 3))
		var kalan := top.size() - 3
		if tur == "dost":
			yer[an][0].m = "%d yeni dostluk: %s%s." % [top.size(), ilk, " ve %d çift daha" % kalan if kalan > 0 else ""]
		else:
			yer[an][0].m = "%d kişinin hayali gerçekleşti (%s): %s%s." % [top.size(), tur, ilk, " ve %d kişi daha" % kalan if kalan > 0 else ""]
	return out

class Mini extends Control:
	const W := 150.0
	var ui
	var tex: ImageTexture
	var built := -1
	var base_img: Image   # su, tepe, çiğnenmiş toprak (ağaçsız)
	var base_key := ""
	var yer: Control      # zemin (mini.gdshader); noktalar bunun üstüne çizilir
	var tum := false      # bütün harita mı, bakılan çevre mi (köşedeki düğme)
	const YAKIN := 72.0   # yakın görünümde kenar (kare)

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		tum = ui.main.cfg.get("mini_tum", false)
		acik = ui.main.cfg.get("mini_acik", true)
		yer = Control.new()
		yer.show_behind_parent = true
		yer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		yer.material = ShaderMaterial.new()
		yer.material.shader = load("res://scripts/mini.gdshader")
		yer.draw.connect(func():
			var h := W / 2
			yer.draw_colored_polygon(PackedVector2Array([Vector2(W / 2, -3), Vector2(W + 6, h / 2), Vector2(W / 2, h + 3), Vector2(-6, h / 2)]), Color.WHITE))
		add_child(yer)
		_yerlestir()

	## oyuncu haritayı sol alttaki tikle gizler; kapalıyken aynı yerde yalnız "Harita" kutusu kalır, bildirimler yukarı çıkar
	var acik := true
	const KAPALI := Vector2(88, 28)

	func _yerlestir() -> void:
		yer.visible = acik
		size = Vector2(W, W / 2) if acik else KAPALI
		custom_minimum_size = size
		ui._toast_yer()
		queue_redraw()

	func _tik_yer() -> Vector2:
		return Vector2(9, W / 2 - 4) if acik else Vector2(14, KAPALI.y / 2)

	func _tik(p: Vector2) -> void:
		Tik.kutu(self, p, acik)

	## zemin bilgisi: kare başına bir piksel (r su, g tepe, b ağaç, a toprak). Renkleri gölgelendirici verir:
	## gerçek haritayla aynı mevsim (vis_season, kar birikimi) ve aynı tonlar.
	func _build() -> void:
		var g: Game = ui.g
		var N := Game.N
		var bkey := "%d/%d/%d" % [N, g.tiles.size(), g.seed]
		if base_img == null or bkey != base_key:
			base_key = bkey
			base_img = Image.create(N, N, false, Image.FORMAT_RGBA8)
			var tl: Array = g.tiles
			for j in N:
				for i in N:
					var tt: Dictionary = tl[j * N + i]
					base_img.set_pixel(i, j, Color(1.0 if tt.t == "w" else 0.0, 1.0 if tt.get("hl", false) else 0.0, 0.0, 1.0 if tt.t == "d" else 0.0))
		var img: Image = base_img.duplicate()
		for o in g.res:
			if o.k == "tree" and o.amt > 0:
				var c := img.get_pixel(o.i, o.j)
				c.b = 1.0
				img.set_pixel(o.i, o.j, c)
		img.generate_mipmaps()
		if tex != null and tex.get_width() == N and tex.get_height() == N:
			tex.update(img)   # aynı boyda: dokuyu yeniden oluşturma
		else:
			tex = ImageTexture.create_from_image(img)
		yer.material.set_shader_parameter("dm", tex)
		yer.material.set_shader_parameter("n_tiles", float(N))
		yer.material.set_shader_parameter("w", W)

	# tarla ve yol dörtgenleri biriktirilip tek çizim komutunda gönderilir (parsel sayısı yüzü geçebilir)
	var dn := PackedVector2Array()
	var dc := PackedColorArray()
	var dx := PackedInt32Array()

	func _dort(i: float, j: float, bw: float, bh: float, c: Color) -> void:
		var n := dn.size()
		for q: Vector2 in [w2m(i, j), w2m(i + bw, j), w2m(i + bw, j + bh), w2m(i, j + bh)]:
			dn.append(q)
			dc.append(c)
		for q: int in [0, 1, 2, 0, 2, 3]:
			dx.append(n + q)

	func _dort_ciz() -> void:
		if not dx.is_empty():
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), dx, dn, dc)
		dn.clear()
		dc.clear()
		dx.clear()

	# hazır yuvarlak: her nokta bu resimden çizilir. draw_circle (yumuşak kenarlı) nokta başına birkaç çizim komutu
	# harcıyordu; 90 kişilik köyde küçük harita tek başına dünyadan üç kat çok komut istiyordu
	var yuv: ImageTexture
	const YUM := 1.25   # yumuşak kenarın eni

	func _yuvarlak() -> void:
		# yan yana iki daire: küçük noktalar için geniş, büyükler için dar yumuşak kenarlı
		var im := Image.create(32, 16, false, Image.FORMAT_RGBA8)
		for q in 2:
			var ic: float = [0.42, 0.7][q]
			for y in 16:
				for x in 16:
					var d := Vector2(x - 7.5, y - 7.5).length() / 7.0
					im.set_pixel(q * 16 + x, y, Color(1, 1, 1, clampf((1.0 - d) / (1.0 - ic), 0.0, 1.0)))
		yuv = ImageTexture.create_from_image(im)

	func daire(p: Vector2, r: float, c: Color) -> void:
		if yuv == null:
			_yuvarlak()
		var b := (r + YUM) * 8.0 / 7.0
		draw_texture_rect_region(yuv, Rect2(p.x - b, p.y - b, b * 2.0, b * 2.0), Rect2(0 if r < 1.7 else 16, 0, 16, 16), c)

	func nokta(p: Vector2, r: float, c: Color) -> void:
		daire(p, r + 0.9, Color(0.08, 0.05, 0.03, 0.85))
		daire(p, r, c)

	# haritanın gösterdiği kare bölge: sol üst köşe (a) ve kenar (en). Başta yalnız keşfedilen çevre büyük görünür,
	# keşfettikçe açılır; sonunda bütün harita
	var a := Vector2.ZERO
	var en := 0.0

	func w2m(x: float, y: float) -> Vector2:
		# kare koordinatı -> küçük harita noktası
		var k := W / (en * 2.0)
		return Vector2((x - a.x - y + a.y) * k + W / 2, (x - a.x + y - a.y) * k / 2)

	func icinde(x: float, y: float) -> bool:
		return x >= a.x and y >= a.y and x <= a.x + en and y <= a.y + en

	## yakın görünümde harita kamerayı izler (küçük haritada sürüklerken durur)
	func _izle() -> void:
		if tum or basili or gen <= YAKIN:
			return
		var N := Game.N
		en = minf(N, YAKIN)
		var cp: Vector2 = ui.main.cam.position
		var m := Vector2(cp.x / 32.0 + cp.y / 16.0, cp.y / 16.0 - cp.x / 32.0) * 0.5
		a = Vector2(clampf(m.x - en / 2.0, 0, N - en), clampf(m.y - en / 2.0, 0, N - en))

	var basili := false
	var gen := 0.0   # keşfedilen bölgenin kenarı

	func _alan() -> void:
		_kesif()
		gen = en
		_izle()

	func _kesif() -> void:
		var g: Game = ui.g
		var N := Game.N
		en = N
		a = Vector2.ZERO
		if g.seen.size() != N * N:
			return
		var x0 := N
		var y0 := N
		var x1 := 0
		var y1 := 0
		# ikişer atlayarak bakmak yeter
		for j in range(0, N, 2):
			for i in range(0, N, 2):
				if g.seen[j * N + i]:
					x0 = mini(x0, i); x1 = maxi(x1, i)
					y0 = mini(y0, j); y1 = maxi(y1, j)
		if x1 < x0:
			return
		# 8'lik adımlarla büyür: her keşifte kıpırdamasın
		var boy := maxi(x1 - x0, y1 - y0) + 8
		en = minf(N, maxf(32.0, ceilf(boy / 8.0) * 8.0))
		a = Vector2(clampf(roundf((x0 + x1 - en) / 2.0), 0, N - en), clampf(roundf((y0 + y1 - en) / 2.0), 0, N - en))

	var rd := 0.0
	var alan_t := 0.0
	var son := Vector2.ZERO

	func _process(dt: float) -> void:
		if ui.g == null or ui.g.tiles.is_empty() or not visible or not acik:
			return
		var key: int = ui.g.seed * 100000 + ui.g.day
		if key != built:   # sis değişince değil, günde bir (sis fog.gd'nin dokusundan çizilir)
			built = key
			_build()
			alan_t = 0.0
		alan_t -= dt
		if alan_t <= 0:
			alan_t = 4.0
			_alan()
		rd -= dt
		var cp: Vector2 = ui.main.cam.position
		if rd <= 0 or (rd < 0.11 and cp != son):
			son = cp
			rd = 0.15
			_izle()
			queue_redraw()

	func _draw() -> void:
		if not acik:
			var z := StyleBoxFlat.new()
			z.bg_color = Color(0.155, 0.105, 0.068, 0.92)
			z.border_color = Color(0.62, 0.45, 0.27, 0.7)
			z.set_border_width_all(1)
			z.set_corner_radius_all(6)
			draw_style_box(z, Rect2(Vector2.ZERO, KAPALI))
			_tik(_tik_yer())
			draw_string(get_theme_default_font(), Vector2(28, 19), tr("Harita"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, INK)
			return
		if tex == null or en <= 0:
			return
		var g: Game = ui.g
		var h := W / 2
		var km := W / (en * 2.0)
		var mt: ShaderMaterial = yer.material
		mt.set_shader_parameter("a0", a)
		mt.set_shader_parameter("en", en)
		var vs0 := g.vis_season()
		var ms := vs0 if vs0 < 3 else 2
		mt.set_shader_parameter("grass", [Vector3(0.385, 0.48, 0.14), Vector3(0.42, 0.47, 0.15), Vector3(0.53, 0.395, 0.16)][ms])
		mt.set_shader_parameter("tree", [Vector3(0.19, 0.28, 0.09), Vector3(0.17, 0.27, 0.08), Vector3(0.36, 0.2, 0.09)][ms])
		mt.set_shader_parameter("snow", smoothstep(0.1, 0.9, g.snow))
		var ft = ui.main.fog.tex if ui.main.fog != null else null
		mt.set_shader_parameter("has_fog", ft != null and g.seen.size() == Game.N * Game.N)
		if ft != null:
			mt.set_shader_parameter("fogm", ft)
		# tarlalar ve yollar gerçek yerinde ve boyunda; yapılar küçük çatı
		var kar := g.snow > 0.5
		for b in g.bld:
			if not icinde(b.i, b.j):
				continue
			if b.k == "field":
				var fc := Color("5e4028")
				if kar: fc = Color("a39a90")
				elif b.stage == "ripe": fc = Color("d8a63c")
				elif b.stage == "growing": fc = Color("6b8a2c") if b.g > Game.GROW * 0.3 else Color("66592b")
				_dort(b.i, b.j, b.w, b.h, fc if b.done else Color(fc, 0.5))
			elif b.k == "road":
				_dort(b.i, b.j, 1, 1, Color("a59c8c"))
			elif (b.k == "kopru" or b.k == "iskele"):
				_dort(b.i, b.j, b.w, b.h, Color("a8743c", 1.0 if b.done else 0.5))
		_dort_ciz()
		for b in g.bld:
			if b.k == "field" or b.k == "road" or (b.k == "kopru" or b.k == "iskele") or b.k == "fire" or not icinde(b.i, b.j):
				continue
			if Game.WALLS.has(b.k):
				daire(w2m(b.i + 0.5, b.j + 0.5), maxf(0.5, km * 0.5), Color("4a3622"))
				continue
			var bp := w2m(b.i + 0.5, b.j + 0.5)
			var br := maxf(1.3, km * 1.15)
			daire(bp, br + 0.7, Color(0.13, 0.08, 0.04, 0.9))
			daire(bp, br, Color("e2c48c"))
		var kucuk: bool = g.vil.size() > 30   # kalabalık köy küçük haritada beyaz bir leke olmasın
		for v in g.vil:
			if icinde(v.x, v.y):
				daire(w2m(v.x, v.y), 0.45 if kucuk else 0.8, Color(1, 1, 1, 0.75 if kucuk else 1.0))
		var fb = g.fire()
		if fb != null and icinde(fb.i, fb.j):
			nokta(w2m(fb.i + 0.5, fb.j + 0.5), 2.0, Color("ffb23f"))
		for arr in [g.wolves, g.bears, g.raiders]:
			for w in arr:
				if icinde(w.x, w.y):
					nokta(w2m(w.x, w.y), 1.5, Color("ff4a2a"))
		for sp in g.specs:
			if sp.found and icinde(sp.i, sp.j):
				nokta(w2m(sp.i + 0.5, sp.j + 0.5), 1.4, Color("c78bff"))
		for m in Game.Saga.yerler(g):
			if icinde(m.i, m.j):
				var suan: bool = is_same(m, g.saga.site) and g.saga.ph == "is"
				nokta(w2m(m.i + 0.5, m.j + 0.5), 2.8 if suan else 1.7, Color("e3b6ff") if suan else Color("c78bff"))
		if g.camp != null and g.is_seen(g.camp.x, g.camp.y) and icinde(g.camp.x, g.camp.y):
			nokta(w2m(g.camp.x, g.camp.y), 2.2, Color("d0342a"))
		for tb in g.tribes:
			if tb.found and icinde(tb.i, tb.j):
				var tp := w2m(tb.i + 0.5, tb.j + 0.5)
				nokta(tp, 2.6, Color(str(tb.col)))
		# kameranın gördüğü alan
		var cam: Camera2D = ui.main.cam
		var vs: Vector2 = get_viewport_rect().size / cam.zoom
		var k := W / (en * 2.0) / 32.0
		var c: Vector2 = Vector2(cam.position.x * k, cam.position.y * k) + w2m(0, 0)
		# yalnız baklavanın içinde kalan kenarları: uzaktan bakınca çerçevenin dışına taşıyordu
		var y0 := c - vs * k / 2
		var y1 := c + vs * k / 2
		var bak := PackedVector2Array([Vector2(W / 2, 0), Vector2(W, h / 2), Vector2(W / 2, h), Vector2(0, h / 2)])
		for q in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([y0, Vector2(y1.x, y0.y), y1, Vector2(y0.x, y1.y), y0]), bak):
			draw_polyline(q, Color(1, 1, 1, 0.8), 1.0)
		_dallar(h)
		# köşe düğmesi: bütün harita / yakın
		var dp := Vector2(W - 9, h - 4)
		draw_circle(dp, 11.0, Color("2a1a0e"), true, -1.0, true)
		draw_circle(dp, 9.5, Color("6b4527"), true, -1.0, true)
		draw_line(dp - Vector2(4.5, 0), dp + Vector2(4.5, 0), Color("ffe3b0"), 2.2, true)
		if tum:
			draw_line(dp - Vector2(0, 4.5), dp + Vector2(0, 4.5), Color("ffe3b0"), 2.2, true)
		_tik(_tik_yer())

	## panellerle aynı dal çerçeve: dört dal, köşelerde ip
	var cer: Texture2D
	func _dallar(h: float) -> void:
		if cer == null:
			cer = load("res://assets/cerceve.png")
		var ko := [Vector2(W / 2, -4), Vector2(W + 8, h / 2), Vector2(W / 2, h + 4), Vector2(-8, h / 2)]
		for q in [1, 2, 0, 3]:
			var p: Vector2 = ko[q]
			var d: Vector2 = ko[(q + 1) % 4] - p
			if absf(d.angle()) > PI / 2:   # ışık hep üstten gelsin
				p += d
				d = -d
			draw_set_transform(p, d.angle())
			draw_texture_rect_region(cer, Rect2(0, -4.5, d.length(), 9), Rect2(150 + q * 40, 40, d.length() * 4.6, 42))
		draw_set_transform(Vector2.ZERO)
		for p in ko:
			draw_texture_rect_region(cer, Rect2(p - Vector2(8, 8), Vector2(16, 16)), Rect2(27, 27, 66, 66))

	func _has_point(p: Vector2) -> bool:
		return Rect2(-6, -6, W + 18, W / 2 + 20).has_point(p) if acik else Rect2(-6, -6, KAPALI.x + 12, KAPALI.y + 14).has_point(p)

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed and (not acik or e.position.distance_to(_tik_yer()) < 24.0):
			acik = not acik
			basili = false
			ui.main.cfg_set("mini_acik", acik)
			_yerlestir()
			accept_event()
			return
		if not acik:
			return
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed and e.position.distance_to(Vector2(W - 9, W / 2 - 4)) < 24.0:
				tum = not tum
				ui.main.cfg_set("mini_tum", tum)
				_alan()
				queue_redraw()
				accept_event()
				return
			basili = e.pressed
		if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT):
			var k := W / (en * 2.0) / 32.0
			var cam: Camera2D = ui.main.cam
			ui.main.view.follow = null
			cam.position = (e.position - w2m(0, 0)) / k
			ui.main._clamp_cam()
			accept_event()


# ---------------- hedefler, öğretici, yeni oyun ----------------
var guide: PanelContainer
var guide_lbl: Label
var guide_h: VBoxContainer   # hedef satırları (halka, ad, çubuk, sayı, ödül)
var guide_ok: Button
var guide_skip: Button
var goal_box: VBoxContainer
var goal_rows := []
var newg: PanelContainer
var newg_diff := 1
var newg_btns := []
var newg_desc: Label
var newg_tut: Button
var newg_scroll: ScrollContainer
var kab_seen := false
const TUT := [
	"Altı kişi, tek ateş. Haritayı sürükle, iki parmakla yakınlaş. Sen başlayınca zaman akar.",
	"Büyümek için kulübe gerek. Sağ alttan İnşa'ya bas, Kulübe'yi seç, ocağa yakın bir yere kur.",
	"Kulübeyi köylüler kendisi yapar. İşçiler'i aç, + ile bir taşçı ekle.",
	"Yiyecek için bir tarla aç (İnşa, sonra Tarla). Tarla bitince İşçiler'den bir çiftçi ata.",
	"Ocak düz odunla yanmaz. İnşa'dan Odunluk kur: baltacı odunu yakacağa çevirir.",
	"Bir sucu yetmez. İşçiler'de %s − ile birini al, sucuya + ile ver.",
	"Bir köylüye dokun: ne yaptığını görür, işini değiştirebilirsin.",
	"Kışın yiyecek ve yakacak azalır, kurtlar gelir. Kabile'yi aç, neyin eksik olduğuna bak.",
	"Hedefler bilgi puanı kazandırır. Gelişim'den ilk buluşunu öğren: Şifalı otlar hastalığa iyi gelir.",
	"Son adım: ilk kışı atlat! Yiyecek ve yakacak biriktir, kulübeleri tamamla.",
]
## yanlış panel açıkken: önce onu kapat, sonra şunu yap
const TUT_K := ["", "İnşa'dan kulübe kur.", "İşçiler'den taşçı ekle.", "İnşa'dan tarla kur.", "İnşa'dan Odunluk kur.", "İşçiler'den sucu ekle.", "bir köylüye dokun.", "Kabile'yi aç.", "Gelişim'i aç.", ""]

# ---------------- ipuçları (ipucu.gd): zincir simgeleriyle, her biri bir kez ----------------
var ipu_box: PanelContainer
var ipu_v: VBoxContainer
var ipu_k := ""            # görünen ipucu
var ipu_t := 0.0           # ne zaman açıldı
var ipu_son := -99.0       # son kapanış (gerçek saniye)
var ipu_bak := 0.0
var ipu_acik := false      # açıklaması da görünüyor

func _ipu_kur(mid: VBoxContainer) -> void:
	ipu_box = _panel(Color(0.2, 0.13, 0.06, 0.95))
	ipu_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ipu_box.get_theme_stylebox("panel").border_color = FIRE
	ipu_box.visible = false
	ipu_v = VBoxContainer.new()
	ipu_v.add_theme_constant_override("separation", 3)
	ipu_box.add_child(ipu_v)
	ipu_box.mouse_filter = Control.MOUSE_FILTER_STOP
	ipu_box.gui_input.connect(func(e: InputEvent):   # küçük kutuya dokununca açıklaması açılır
		if ipu_k != "" and not ipu_acik and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
			ipu_goster.call_deferred(ipu_k, true))
	mid.add_child(ipu_box)
	mid.move_child(ipu_box, 0)

func _ipu_tick(busy: bool) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var uygun: bool = not busy and not any_sheet() and not modal_open() and main.cfg.get("ipucu", true) and main.ipucu_ac and not g.over and (g.tut < 0 or g.tut == TUT.size() - 1) and not g.hostile_active()
	ipu_box.visible = uygun and ipu_k != ""
	if ipu_k != "":
		if not ipu_box.visible or g.speed == 0:
			ipu_t += minf(0.3, now - ipu_bak)   # görünmezken ve oyun dururken süre işlemez
		elif now - ipu_t > Ipu.SURE:
			ipu_kapat()
		ipu_bak = now
		return
	if not uygun or now - ipu_bak < 1.0 or now - ipu_son < Ipu.ARA:
		return
	ipu_bak = now
	var gec := []
	var k := Ipu.sirada(g, main.meta.ipucu, gec)
	for q in gec:
		_ipu_okundu(q)
	if k != "":
		ipu_goster(k)

func _ipu_okundu(k: String) -> void:
	if not main.meta.ipucu.has(k):
		main.meta.ipucu.append(k)
		if not main.demo:
			main._meta_save()

func ipu_kapat() -> void:
	_ipu_okundu(ipu_k)
	ipu_k = ""
	ipu_box.visible = false
	ipu_son = Time.get_ticks_msec() / 1000.0

## önce iki satırlık küçük kutu (ad + zincir); dokununca adlar, açıklama ve düğmeyle büyür
func ipu_goster(k: String, acik := false) -> void:
	var yeni: bool = k != ipu_k
	ipu_k = k
	ipu_acik = acik
	ipu_t = Time.get_ticks_msec() / 1000.0
	ipu_bak = ipu_t
	for c in ipu_v.get_children():
		ipu_v.remove_child(c)
		c.queue_free()
	var I: Dictionary = Ipu.L[k]
	ipu_v.custom_minimum_size = Vector2(452 if acik else 0, 0)   # açıkken zincirdeki adlar okunur boyda sığsın
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ipu_v.add_child(h)
	var bas := Stil.yazi("İpucu · " + I.n, 14, FIRE)
	if acik:
		bas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(bas)
		if not Ipu.eksik(g, k).is_empty():
			var ks: String = I.kat
			var gb := _button("İnşa'yı aç")
			gb.add_theme_font_size_override("font_size", 14)
			gb.custom_minimum_size = Vector2(0, 44)
			gb.pressed.connect(func():
				ipu_kapat()
				main.view.sel = null
				if not build_sheet.visible:
					open_sheet(build_sheet)
				_set_bcat(ks))
			h.add_child(gb)
		ipu_v.add_child(Ipu.zincir(self, k))
		ipu_v.add_child(Stil.yazi(I.d, 14, Color(INK, 0.92), true))
	else:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 1)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(bas)
		v.add_child(Ipu.zincir_kisa(self, k))
		h.add_child(v)
	var x := _button("")
	Stil.kapat(x)
	x.custom_minimum_size = Vector2(44, 42)
	x.pressed.connect(ipu_kapat)
	h.add_child(x)
	ipu_box.visible = true
	ipu_box.reset_size()
	if yeni:
		ipu_box.modulate.a = 0.0
		ipu_box.create_tween().tween_property(ipu_box, "modulate:a", 1.0, 0.25)

# "Nasıl yapılır": bütün zincirler tek listede (Depo penceresinden ve menüden)
var nasil_box: PanelContainer
var nasil_v: VBoxContainer
func show_nasil() -> void:
	if nasil_box == null:
		var m := _modal(600)
		nasil_box = m[0]
		root_ref().add_child(nasil_box)
		m[2].text = "Nasıl yapılır"
		m[3].text = "Hangi mal nerede işlenir. Kırmızı adlı bina köyde yok; soluk satırın buluşu öğrenilmedi."
		_modal_kapat(m[2], func(): nasil_box.visible = false)
		nasil_v = VBoxContainer.new()
		nasil_v.add_theme_constant_override("separation", 5)
		m[1].add_child(nasil_v)
	for c in nasil_v.get_children():
		nasil_v.remove_child(c)
		c.queue_free()
	for tur in 2:   # önce bilinenler
		for k in Ipu.L:
			var bil := Ipu.bilir(g, k)
			if bil != (tur == 0):
				continue
			var I: Dictionary = Ipu.L[k]
			var kt := Stil.kutu([9, 5, 9, 6], FIRE if bil and not Ipu.eksik(g, k).is_empty() else null, bil)
			var v := VBoxContainer.new()
			v.add_theme_constant_override("separation", 2)
			kt.add_child(v)
			v.add_child(Stil.yazi(I.n + ("" if bil else " · Gelişim: " + g.tech_def(I.tech).name), 14, FIRE if bil else Color(INK, 0.8)))
			v.add_child(Ipu.zincir(self, k, 30.0))
			v.add_child(Stil.yazi(I.d, 14, Color(INK, 0.85), true))
			kt.modulate.a = 1.0 if bil else 0.6
			nasil_v.add_child(kt)
	nasil_box.visible = true
	ustte(nasil_box)

# ---------------- hakkında: yapımcılar, gizlilik, lisanslar (hakkinda.gd) ----------------
var hak
var hak_box: PanelContainer

const DilPen := preload("res://scripts/dil_pen.gd")
var dilp
func show_dil() -> void:
	if dilp == null:
		dilp = DilPen.new(self)
		root_ref().add_child(dilp.kutu)
	dilp.ac()

## dil değişti: etiketler kendiliğinden çevrilir, ölçülüp çizilen yerler yeniden kurulur
func dil_degisti() -> void:
	yeni_koy()
	serit_uygula()
	render_cfg.call_deferred()
	yazi_yenile(root_ref())

func yazi_yenile(n: Node) -> void:
	if n is Label and n.has_meta("sig"):
		Stil.sig_ayar(n)
	elif n is CanvasItem:
		n.queue_redraw()
	for c in n.get_children():
		yazi_yenile(c)

# ---------------- tam sürüm (satin.gd, tam_pen.gd) ----------------
var tamp
var tam_b: Button       # menüdeki düğme, yalnız deneme sürümünde

func show_tam(esik := false) -> void:
	if tamp == null:
		tamp = preload("res://scripts/tam_pen.gd").new(self)
		root_ref().add_child(tamp.kutu)
	if tree != null and tree.visible:
		tree.close()
	tamp.ac(esik)

## satın alma durumu ya da fiyat değişti
func tam_degisti() -> void:
	tam_b.visible = main.satin.sinir() < 99
	if tamp == null or not tamp.kutu.visible:
		return
	if main.satin.tam:
		tamp.kutu.visible = false
	else:
		tamp.yaz()

func show_hakkinda(k := "yapim") -> void:
	if hak == null:
		hak = Hakkinda.new(self)
		hak_box = hak.kutu
		root_ref().add_child(hak_box)
	hak.ac(k)

# ---------------- uzak sefer (sefer_pen.gd) ----------------
const SeferPen := preload("res://scripts/sefer_pen.gd")
var sef
var sef_box: PanelContainer

func show_sefer() -> void:
	if g.exped != null:
		return
	if sef == null:
		sef = SeferPen.new(self)
		sef_box = sef.kutu
		root_ref().add_child(sef_box)
	sef.ac()

# ---------------- yaklaşan sınav: hazırlık listesi (sinav.gd) ----------------
var sinav_box: PanelContainer
var sinav_v: VBoxContainer
var sinav_m: Array
var sinav_key := ""

func show_sinav() -> void:
	if modal_open() or Game.Sinav.simdi(g).is_empty():
		return
	if sinav_box == null:
		sinav_m = _modal(560)
		sinav_box = sinav_m[0]
		root_ref().add_child(sinav_box)
		_modal_kapat(sinav_m[2], func(): sinav_box.visible = false)
		sinav_v = VBoxContainer.new()
		sinav_v.add_theme_constant_override("separation", 6)
		sinav_m[1].add_child(sinav_v)
	sinav_key = ""
	sinav_box.visible = true
	ustte(sinav_box)
	_sinav_yaz()

func _sinav_yaz() -> void:
	var s: Dictionary = Game.Sinav.simdi(g)
	if s.is_empty():
		sinav_box.visible = false
		return
	var a: Array = Game.Sinav.isler(g, s.k)
	var key := str(s) + str(g.day) + str(a.map(func(q): return [q[1], q[2]]))
	if key == sinav_key:
		return
	sinav_key = key
	var kl: String = Game.Sinav.kalan(g, s)
	sinav_m[2].text = "%s · %s%s" % [Game.Sinav.T[s.k].n, kl, " kaldı" if kl.ends_with("gün") and kl != "bugün" else ""]
	sinav_m[3].text = "Hazır olan her satır kaybı azaltır. Akın hazırlıklı köye daha az kişiyle gelir." if s.k == "akin" else "Eksik kalan her satırın bedeli olur. Üçü de hazırsa köy kayıpsız atlatır ve ödül alır."
	for c in sinav_v.get_children():
		sinav_v.remove_child(c)
		c.queue_free()
	for q in a:
		var tm: bool = Game.Sinav.tamam(q)
		var kt := Stil.kutu([10, 6, 8, 6], Color("8fc653") if tm else FIRE, true)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		kt.add_child(h)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 1)
		h.add_child(v)
		var u := HBoxContainer.new()
		u.add_theme_constant_override("separation", 8)
		u.add_child(Stil.yazi(q[0], 16, INK))
		var cb := Stil.cubuk(clampf(float(q[1]) / maxf(1.0, q[2]), 0.0, 1.0), Color("8fc653") if tm else FIRE, 90, 7)
		cb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		u.add_child(cb)
		u.add_child(Stil.yazi("hazır" if tm else "%d/%d" % [q[1], q[2]], 15, Color("a9dd7c") if tm else Color("ffc79a")))
		v.add_child(u)
		if not tm:
			v.add_child(Stil.yazi("%s. %s" % [q[3], q[5]], 14, Color(INK, 0.88), true))
			var b := _button("İnşa" if q[4].begins_with("insa") else "İşçiler")
			b.custom_minimum_size = Vector2(84, 44)
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			b.pressed.connect(_sinav_git.bind(str(q[4])))
			h.add_child(b)
		sinav_v.add_child(kt)

func _sinav_git(nere: String) -> void:
	sinav_box.visible = false
	main.set_mode("")
	main.view.sel = null
	if nere.begins_with("insa:"):
		if not build_sheet.visible:
			open_sheet(build_sheet)
		_set_bcat(nere.substr(5))
	else:
		if not jobs_sheet.visible:
			open_sheet(jobs_sheet)
		render_jobs()

## pencere başlığının sağına çarpı
func _modal_kapat(bas: Label, f: Callable) -> void:
	var kx := _button("")
	Stil.kapat(kx)
	kx.pressed.connect(f)
	bas.get_parent().add_child(kx)

# ---------------- görevler: sağ üstte küçük kutu; başlığındaki tikle açılıp kapanır ----------------
var gorev: PanelContainer
var gorev_v: HBoxContainer
var gorev_l: Label            # senaryo hedefi
var gorev_t: Tik
const GOREV_W := 268.0
const GOREV_K := 214.0   # küçük bilgi şeridinde

## tikli başlık: dokununca açık/kapalı değişir (küçük haritanın tikiyle aynı görünüş)
class Tik extends Control:
	var acik := true
	var ad := ""
	signal degisti(a: bool)
	func _init(t: String) -> void:
		ad = t
		custom_minimum_size = Vector2(96, 26)
		mouse_filter = Control.MOUSE_FILTER_STOP
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
			acik = not acik
			queue_redraw()
			degisti.emit(acik)
			accept_event()
	func _has_point(p: Vector2) -> bool:   # parmak için geniş alan
		return Rect2(Vector2(-10, -8), size + Vector2(20, 14)).has_point(p)
	func _draw() -> void:
		Tik.kutu(self, Vector2(9, size.y * 0.5), acik)
		if not acik or ad != "Görevler":
			draw_string(get_theme_default_font(), Vector2(25, size.y * 0.5 + 5), tr(ad), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, INK)
	static func kutu(ci: Control, p: Vector2, dolu: bool) -> void:
		var k := StyleBoxFlat.new()
		k.bg_color = Color("6b4527") if dolu else Color("20140b")
		k.border_color = Color("ffe3b0") if dolu else Color("b08a5c")
		k.set_border_width_all(1)
		k.set_corner_radius_all(4)
		k.shadow_color = Color("2a1a0e")
		k.shadow_size = 2
		ci.draw_style_box(k, Rect2(p - Vector2(8.5, 8.5), Vector2(17, 17)))
		if dolu:
			ci.draw_polyline(PackedVector2Array([p + Vector2(-4.5, 0), p + Vector2(-1.3, 3.8), p + Vector2(5, -4.2)]), Color("ffe3b0"), 2.4, true)

func _gorev_kur(lay: Control) -> void:
	gorev = _panel(Color(0.2, 0.13, 0.06, 0.9))
	gorev.visible = false
	gorev.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	gorev.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	gorev.offset_left = 0
	gorev.offset_right = 0
	gorev.offset_top = UST + 2
	lay.add_child(gorev)
	gorev_v = HBoxContainer.new()
	gorev_v.add_theme_constant_override("separation", 4)
	gorev.add_child(gorev_v)
	gorev_t = Tik.new("Görevler")
	gorev_t.acik = main.cfg.get("gorev_acik", true)
	gorev_t.degisti.connect(func(a: bool):
		main.cfg_set("gorev_acik", a)
		render_guide())
	gorev_v.add_child(gorev_t)
	gorev_l = Stil.yazi("", 14, INK, true)
	gorev_l.custom_minimum_size = Vector2(GOREV_W, 0)
	gorev_v.add_child(gorev_l)

func _ready_p5(mid: VBoxContainer, kb: VBoxContainer) -> void:
	guide = _panel(Color(0.2, 0.13, 0.06, 0.94))
	guide.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var sb: StyleBoxFlat = guide.get_theme_stylebox("panel")
	sb.border_color = FIRE
	var gh := HBoxContainer.new()
	gh.add_theme_constant_override("separation", 10)   # Başla ile Atla parmakla karışmasın
	guide.add_child(gh)
	guide_lbl = Label.new()
	guide_lbl.add_theme_font_size_override("font_size", 14)
	guide_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide_lbl.custom_minimum_size = Vector2(310, 0)
	guide_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guide_lbl.mouse_filter = Control.MOUSE_FILTER_STOP
	guide_lbl.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and g.tut < 0:
			main.set_mode("")
			open_sheet(kab_sheet)
			render_kab())
	gh.add_child(guide_lbl)
	_gorev_kur(mid.get_parent())
	guide_h = VBoxContainer.new()
	guide_h.add_theme_constant_override("separation", 0)
	guide_h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	guide_h.mouse_filter = Control.MOUSE_FILTER_STOP
	guide_h.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and g.tut < 0:
			if Game.Sinav.simdi(g).is_empty():
				open_kabile("durum")
			else:
				show_sinav())
	gorev_v.add_child(guide_h)
	guide_ok = _button("Başla")
	Stil.giydir(guide_ok, "ana")
	guide_ok.add_theme_font_size_override("font_size", 14)
	guide_ok.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	guide_ok.custom_minimum_size = Vector2(70, 44)
	guide_ok.pressed.connect(func(): _tut_next())
	gh.add_child(guide_ok)
	guide_skip = _button("Atla")
	guide_skip.add_theme_font_size_override("font_size", 14)
	guide_skip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	guide_skip.custom_minimum_size = Vector2(54, 44)
	guide_skip.pressed.connect(func():
		onay("Öğretici kapansın mı?", "Sonra Menü › Nasıl yapılır'dan her işin yolunu bulabilirsin. Hedefler Kabile panelinde.", "Kapat", func():
			g.tut = -1
			render_guide(), "Öğretici sürsün"))
	gh.add_child(guide_skip)
	mid.add_child(guide)
	mid.move_child(guide, 0)
	_ipu_kur(mid)
	# kabile panelinde hedefler
	var hh := _hdr("Hedefler")
	kb.add_child(hh)
	kb.move_child(hh, 0)
	goal_box = VBoxContainer.new()
	goal_box.add_theme_constant_override("separation", 3)
	kb.add_child(goal_box)
	kb.move_child(goal_box, 1)
	yol_b = _mbtn(kb, "Üç yolu karşılaştır", func(): show_yollar())
	kb.move_child(yol_b, 2)
	_saga_kur(kb)
	# yeni oyun paneli
	newg = _cerceveli([19, 13, 17, 13])
	newg.visible = false
	newg.set_anchors_preset(Control.PRESET_CENTER)
	newg.grow_horizontal = Control.GROW_DIRECTION_BOTH
	newg.grow_vertical = Control.GROW_DIRECTION_BOTH
	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 8)
	nv.custom_minimum_size = Vector2(420, 0)
	nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	newg_scroll = ScrollContainer.new()
	newg_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# başlık ve Başla/Vazgeç hep görünür; yalnız ortası kayar
	var no := VBoxContainer.new()
	no.add_theme_constant_override("separation", 8)
	newg.add_child(no)
	var nt := Label.new()
	nt.text = "Yeni kabile"
	nt.add_theme_font_size_override("font_size", 22)
	Stil.tac(nt)
	nt.add_theme_color_override("font_color", FIRE)
	var nh := HBoxContainer.new()
	nh.add_theme_constant_override("separation", 10)
	nh.add_child(nt)
	var nc := Stil.Cizgi.new()
	nc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nh.add_child(nc)
	no.add_child(nh)
	no.add_child(newg_scroll)
	newg_scroll.add_child(nv)
	_harita_kur(nv)
	nv.add_child(Stil.baslik("Zorluk"))
	var nr := HBoxContainer.new()
	nr.add_theme_constant_override("separation", 6)
	nv.add_child(nr)
	for k in 3:
		var b := _button(Game.DIFFN[k])
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(0, 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var kk := k
		b.pressed.connect(func(): newg_diff = kk; _sync_newg())
		nr.add_child(b)
		newg_btns.append(b)
	newg_desc = Label.new()
	newg_desc.add_theme_font_size_override("font_size", 14)
	newg_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	newg_desc.modulate = Color(1, 1, 1, 0.8)
	nv.add_child(newg_desc)
	newg_tut = Stil.Anahtar.new()
	var tr := HBoxContainer.new()
	tr.add_theme_constant_override("separation", 8)
	var tk := Stil.kutu([10, 0, 6, 0])
	tk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var th := HBoxContainer.new()
	var tl := Stil.yazi("Öğretici", 15, INK)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	th.add_child(tl)
	th.add_child(newg_tut)
	tk.add_child(th)
	tr.add_child(tk)
	newg_adb = _button("")
	newg_adb.custom_minimum_size = Vector2(0, 44)
	newg_adb.pressed.connect(func(): _oyk().sor("Köyün adı", newg_ad, true, func(s: String):
		newg_ad = s
		newg_adb.text = "Köyün adı: " + s))
	tr.add_child(newg_adb)
	nv.add_child(tr)
	var nb := HBoxContainer.new()
	nb.add_theme_constant_override("separation", 8)
	no.add_child(nb)
	var cancel := _button("Vazgeç")
	cancel.custom_minimum_size = Vector2(0, 44)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(func(): newg.visible = false)
	var go := _button("Başla")
	Stil.giydir(go, "ana")
	go.custom_minimum_size = Vector2(0, 44)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.pressed.connect(func():
		newg.visible = false
		if acilis_acik():
			acilis.kapat(1)
		new_game.emit(newg_diff, newg_tut.button_pressed, newg_scen))
	nb.add_child(cancel)
	nb.add_child(go)
	over_box.get_parent().add_child(newg)
	over_box.get_parent().move_child(newg, over_box.get_index() + 1)
	tree = preload("res://scripts/tech_tree.gd").new()
	over_box.get_parent().add_child(tree)
	tree.setup(g, self)
	_ready_p6(over_box.get_parent(), kb, nv)

var ilk_box: PanelContainer
var ilk_m: Array
var ilk_v: VBoxContainer
var ilkkis_ac := true   # testler ve deneme sahneleri kapatabilir

## ilk bahar kartı: kışı kim atlattı, ateşi kim besledi (ilkkis.gd)
func show_ilkkis() -> void:
	g.stats.ilk.son.gor = true
	if ilk_box == null:
		ilk_m = _modal(500)
		ilk_box = ilk_m[0]
		ilk_m[2].text = "İlk kışımız"
		_modal_kapat(ilk_m[2], func(): ilk_box.visible = false)
		ilk_v = VBoxContainer.new()
		ilk_v.add_theme_constant_override("separation", 5)
		ilk_m[1].add_child(ilk_v)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		ilk_m[1].add_child(h)
		_mbtn(h, "Resmini yap", func(): ilk_box.visible = false; main.koy_karti(true), "kart")
		_mbtn(h, "Bahara başla", func(): ilk_box.visible = false, "", "ana")
		newg.get_parent().add_child(ilk_box)
	for c in ilk_v.get_children():
		ilk_v.remove_child(c)
		c.queue_free()
	ilk_m[3].text = Game.Ilk.ozet(g)
	var yz: Array = Game.Ilk.yuzler(g)
	var f := HBoxContainer.new()
	f.add_theme_constant_override("separation", 6)
	f.alignment = BoxContainer.ALIGNMENT_CENTER
	ilk_v.add_child(f)
	for v in yz.slice(0, 8):
		var q := VBoxContainer.new()
		q.add_theme_constant_override("separation", 0)
		var y := Stil.Yuz.new()
		y.ui = self
		y.v = v
		y.custom_minimum_size = Vector2(44, 44)
		y.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		q.add_child(y)
		var a := Stil.sigdir(Stil.yazi(v.name, 13), 13)
		a.custom_minimum_size = Vector2(54, 0)
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.add_child(a)
		f.add_child(q)
	for r in Game.Ilk.satirlar(g):
		var k := Stil.kutu([8, 4, 8, 4], null, true)
		var h2 := HBoxContainer.new()
		h2.add_theme_constant_override("separation", 8)
		h2.add_child(Stil.resim(self, r[0], 24))
		var l := Stil.yazi(r[1], 14, null, true)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h2.add_child(l)
		k.add_child(h2)
		ilk_v.add_child(k)
	ilk_box.visible = true

var yol_box: PanelContainer
var yol_m: Array
var yol_h: HBoxContainer
var yol_n: Label
var yol_b: Button   # Kabile › Durum'daki düğme

## kazanmanın üç yolu: ilk çağ geçişinde bir kez (yollar.gd), sonra Kabile › Durum'dan
func show_yollar() -> void:
	g.stats.yol = 1
	if yol_box == null:
		yol_m = _modal(560)
		yol_box = yol_m[0]
		yol_m[2].text = "Kazanmanın üç yolu"
		_modal_kapat(yol_m[2], func(): yol_box.visible = false)
		yol_h = HBoxContainer.new()
		yol_h.add_theme_constant_override("separation", 8)
		yol_m[1].add_child(yol_h)
		yol_n = Stil.yazi("", 14, Color(INK, 0.85), true)
		yol_n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		yol_m[1].add_child(yol_n)
		_mbtn(yol_m[1], "Anladım", func(): yol_box.visible = false, "", "ana")
		newg.get_parent().add_child(yol_box)
	yol_m[3].text = "Oyunu kazanmak için biri yeter." + ("" if g.age >= 4 else " Üçü de Tunç Çağı'nda tamamlanır.")
	for c in yol_h.get_children():
		yol_h.remove_child(c)
		c.queue_free()
	for y in Game.Yollar.yollar(g):
		var k := Stil.kutu([9, 7, 9, 8], null, true)
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		k.size_flags_stretch_ratio = 1.0
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		k.add_child(v)
		var r := BIcon.new()
		r.kind = y.b
		r.view = main.view
		r.custom_minimum_size = Vector2(84, 62)
		r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(r)
		var t := Stil.yazi(y.ad, 17, FIRE)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(t)
		var d := Stil.yazi(y.d, 14, null, true)
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		d.custom_minimum_size = Vector2(150, 0)
		d.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(d)
		v.add_child(Stil.cubuk(y.o, FIRE, 0, 7))
		var s := Stil.yazi(y.s, 13, Color(INK, 0.85), true)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(s)
		yol_h.add_child(k)
	yol_n.text = Game.Yollar.not_yazi(g)
	yol_box.visible = true

var age_box: PanelContainer
var age_art: Control
var age_t: Label
var age_d: Label
var age_n: Label
var age_f: HBoxContainer      # açılanların resimleri

## yeni çağ töreni: resim (sahne.gd), yaşam biçimi, açılanlar
func show_age(a: int) -> void:
	a = clampi(a, 1, Game.AGES.size() - 1)
	if age_box == null:
		var m := _modal(460)
		age_box = m[0]
		age_t = m[2]
		age_t.add_theme_font_size_override("font_size", 24)
		age_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		age_art = _sahne(92)
		m[1].add_child(age_art)
		m[1].move_child(age_art, 0)
		age_d = m[3]
		age_d.add_theme_font_size_override("font_size", 14)   # düğme kaydırmadan görünsün
		age_f = HBoxContainer.new()
		age_f.add_theme_constant_override("separation", 4)
		m[1].add_child(age_f)
		age_n = Stil.yazi("", 13, Color(INK, 0.8), true)
		age_n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		m[1].add_child(age_n)
		var b := _button("Yeni çağa adım at")
		Stil.giydir(b, "ana")
		b.custom_minimum_size = Vector2(0, 44)
		b.pressed.connect(func(): age_box.visible = false)
		m[1].add_child(b)
		newg.get_parent().add_child(age_box)
	age_art.ad = "cag%d" % a
	age_t.text = Game.AGES[a]
	# açılanlar: önce yapılar, sonra yapısı olmayan buluşlar; en çok altı resim, kalanı sayıyla
	var acilan := []   # [resim, ad]
	var bul := []
	for x in Game.TECH:
		if int(x.age) != a or x.has("up"):
			continue
		var yapi := Game.BD.keys().filter(func(k): return Game.BD[k].get("tech", "") == x.k)
		for k in yapi:
			acilan.append(["bina:" + k, Game.BD[k].name])
		if yapi.is_empty():
			bul.append([Stil.BULUS.get(x.k, "ik_kp"), x.name])
	acilan.append_array(bul)
	for c in age_f.get_children():
		age_f.remove_child(c)
		c.queue_free()
	for e in acilan.slice(0, 6):
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var r: Control
		if e[0].begins_with("bina:"):   # inşa kartındaki resim (duvar ve kule de doğru çıkar)
			r = BIcon.new()
			r.kind = e[0].substr(5)
			r.view = main.view
			r.custom_minimum_size = Vector2(52, 36)
		else:
			r = Stil.resim(self, e[0], 36)
		r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(r)
		var y := Stil.sar(Stil.yazi(e[1], 12, INK, true), 12)   # "Gözetleme kulesi" sözcük ortasından bölünmesin
		y.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		y.custom_minimum_size = Vector2(60, 0)
		v.add_child(y)
		age_f.add_child(v)
	age_d.text = "%d kişi, %d kış. Yeni yaşam: %s. %s" % [g.vil.size(), g.day / (Game.SDAYS * 4), Game.ERA[a].n.to_lower(), Game.ERA[a].d]
	var son := "%d yenilik daha Gelişim'de. " % (acilan.size() - 6) if acilan.size() > 6 else ""
	if a == 3:
		son += "Komşularla ticaret ve ittifak artık mümkün."
	if a == 4:
		son += "Son hedefler: taş anıt, %d kültür ya da bütün komşularla bir yıl süren birlik." % Game.CULT_WIN
	age_n.text = son.strip_edges()
	age_n.visible = son != ""
	age_box.visible = true


## ilk açılış (kayıt yok): oyunun adı, kısa tanıtım, öğreticiyle ya da kendi seçimiyle başlama
## açılış ekranı (acilis.gd). ilk: kayıt yok
func show_acilis(ilk: bool, not_ := "") -> void:
	if acilis == null:
		acilis = preload("res://scripts/acilis.gd").new()
		newg.get_parent().add_child(acilis)
		acilis.kur(self)
	if g.speed > 0:
		back_speed = g.speed
	g.speed = 0
	_sync_speed()
	ustte(acilis)
	ilk_acilis = ilk
	acilis.ac(ilk, not_)
	acilis_acik()

func acilis_acik() -> bool:
	return acilis != null and acilis.visible and not acilis.kapaniyor

## pencereyi açılış ekranının üstüne al ("telefonu çevir" uyarısı hep en üstte)
func ustte(c: Control) -> void:
	c.get_parent().move_child(c, -1)
	turn.get_parent().move_child(turn, -1)

# ---------------- harita: oynanacak haritanın resmi ve dökümü; "Başka harita" ile değişir (kullanıcı kararı: tür listesi yok) ----------------
var ilk_acilis := false       # kayıt yok: "şimdiki köyün" diye bir şey de yok
var newg_seed := 0            # önizlenen haritanın tohumu: Başla'ya basınca oyun bununla kurulur
var har                       # harita_on.gd
var har_sira := []            # sıradaki harita türleri: "Başka harita" her basışta başka türden bir yer getirir
var har_b                     # büyük resim
var har_kutu: HBoxContainer
var har_bas := []             # başlık ve resim: pencerenin en üstünde durur
var har_ad: Label
var scen_not: Label           # kilitli senaryolar nasıl açılır
var har_cub := []             # [satır, çubuk]
var har_yeni: Button

func _harita_kur(nv: VBoxContainer) -> void:
	var HO := preload("res://scripts/harita_on.gd")
	nv.add_child(Stil.baslik("Harita"))
	har_bas = [nv.get_child(nv.get_child_count() - 1)]
	har_kutu = HBoxContainer.new()
	har_bas.append(har_kutu)
	har_kutu.add_theme_constant_override("separation", 12)
	nv.add_child(har_kutu)
	har_b = HO.Resim.new(236.0)
	har_kutu.add_child(har_b)
	var sg := VBoxContainer.new()
	sg.add_theme_constant_override("separation", 4)
	sg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	har_kutu.add_child(sg)
	for e in [["ic_wood", "Odun"], ["ic_stone", "Taş"], ["ic_drop", "Su"], ["ic_berry", "Meyve"]]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		h.add_child(Stil.resim(self, e[0], 17))
		var l := Stil.yazi(e[1], 14, Color(INK, 0.85))
		l.custom_minimum_size = Vector2(44, 0)
		h.add_child(l)
		var c := Stil.cubuk(0.0, Color("8fc653"), 80, 6)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(c)
		sg.add_child(h)
		har_cub.append(c)
	har_yeni = _button("Başka harita")
	har_yeni.custom_minimum_size = Vector2(0, 44)
	har_yeni.add_theme_font_size_override("font_size", 14)
	har_yeni.pressed.connect(_harita_zar)
	sg.add_child(har_yeni)
	har_ad = Stil.yazi("", 14, Color(INK, 0.85), true)   # boydan boya: harita küçük kalsın, senaryo ilk bakışta görünsün
	nv.add_child(har_ad)
	har_bas.append(har_ad)

## yeni tohum ve sıradaki tür (resim karelere bölünerek çizilir, ekran donmaz)
func _harita_zar() -> void:
	newg_seed = randi() % 2147483000 + 1
	if har_sira.is_empty():
		har_sira = Game.MAPS.keys()
		har_sira.shuffle()
		if har_sira[-1] == newg_map:
			har_sira.reverse()
	newg_map = har_sira.pop_back()
	if har != null:
		har.iptal = true
	har = preload("res://scripts/harita_on.gd").new()
	var bu = har
	har.hazir.connect(func(_mt: String):
		if bu == har:
			_harita_goster())
	_harita_goster()
	har.uret(newg_seed, newg_map, get_tree(), true)

func _harita_goster() -> void:
	if har == null:
		return
	har_b.ver(har.im.get(newg_map))
	har_ad.text = "%s. %s" % [Game.MAPS[newg_map].n, Game.MAPS[newg_map].d]
	var dk: Array = har.dokum(newg_map)
	for k in har_cub.size():
		har_cub[k].o = clampf(dk[k][2], 0.04, 1.0) if k < dk.size() else 0.0

func open_newg() -> void:
	newg_diff = g.diff
	newg_scen = g.scen if main.goals_ever() >= Game.SCEN[g.scen].need and not tam_ister(g.scen) else ""
	newg_tut.button_pressed = g.day < 25 and g.tut >= 0
	for k in har_bas.size():
		har_bas[k].get_parent().move_child(har_bas[k], k)
	newg_scroll.scroll_vertical = 0
	_harita_zar()
	_sync_newg()
	newg_ad = Game.Oyku.ADLAR.filter(func(q): return q != g.ad).pick_random()
	newg_adb.text = "Köyün adı: " + newg_ad
	newg.visible = true

const SCEN_ALT := {"": "kendi hızında", "vadi": "sakin, akınsız", "kuzey": "hep sert kış", "mamut": "12 büyük av", "surgun": "3 kişi, 3 akın", "gunluk": "herkese aynı harita", "kosu": "20 günde çağ atla"}

## denemede kapalı kipler: çağ koşusu ve günlük meydan okuma
func tam_ister(k: String) -> bool:
	return g.cag_sinir < 99 and Game.SCEN[k].get("mode", false)

func _sync_newg() -> void:
	for k in 3:
		newg_btns[k].button_pressed = k == newg_diff
	if newg_scen == "vadi":
		newg_diff = 0
	elif newg_scen == "surgun":
		newg_diff = maxi(newg_diff, 1)   # Huzurlu'da akın yok, hedefi 3 akın
	for k in 3:
		newg_btns[k].button_pressed = k == newg_diff
		newg_btns[k].disabled = (newg_scen == "vadi" and k != 0) or (newg_scen == "surgun" and k == 0)
	scen_iz.columns = Stil.sutun(self, 540.0, 155.0, 3)
	for k in scen_btns:
		var lock: bool = main.goals_ever() < Game.SCEN[k].need
		scen_btns[k].button_pressed = k == newg_scen
		var tl: bool = tam_ister(k)
		scen_btns[k].text = Game.SCEN[k].name + "\n" + ("tam sürümde" if tl else ("%d hedefle açılır" % Game.SCEN[k].need if lock else SCEN_ALT[k]))
		lock = lock or tl
		scen_btns[k].modulate = Color(1, 1, 1, 0.5 if lock else 1.0)
		_scen_sig.call_deferred(scen_btns[k])
	scen_not.text = "Soluk senaryolar hedef tamamladıkça açılır (şimdi %d)." % main.goals_ever()
	scen_not.visible = Game.SCEN.values().any(func(x): return main.goals_ever() < x.need)
	var free_map := newg_scen == ""
	newg_desc.text = Game.SCEN[newg_scen].d + ("\n" + Game.DIFFD[newg_diff] if newg_scen != "vadi" else " Hastalık az.") + ("" if ilk_acilis and acilis_acik() else " Şimdiki köyün Kayıtlar'da kalır.")
	har_bas[0].visible = free_map
	har_ad.visible = free_map
	har_kutu.visible = free_map   # senaryo, koşu ve günlük kendi haritasını kurar
	if free_map:
		_harita_goster()
	if newg_scen == "gunluk":
		var dk := Time.get_date_string_from_system()
		var dg: Array = Game.DAILY[Game.daily_seed_for(dk) % Game.DAILY.size()]
		newg_desc.text = "Bugün (%s): %s, %d gün içinde.%s\nZorluk Normal. Şimdiki köyün Kayıtlar'da kalır." % [main._tarih(dk), dg[2], Game.KOSU_GUN, (" En iyin: %d gün." % int(main.meta.daily[dk])) if main.meta.daily.has(dk) else ""]
	perk_box.visible = newg_scen == "kosu"
	if perk_box.visible:
		var spent := 0
		for p in Game.PERKS:
			if newg_perks.has(p.k):
				spent += p.cost
		perk_lbl.text = "Miras puanı: %d (seçilen %d) · yalnız bu koşuda geçer" % [main.meta.legacy, spent]
		for p in Game.PERKS:
			var pb: Button = perk_btns[p.k]
			pb.button_pressed = newg_perks.has(p.k)
			pb.disabled = not newg_perks.has(p.k) and spent + p.cost > main.meta.legacy
	for k in 3:
		newg_btns[k].disabled = newg_btns[k].disabled or ((newg_scen == "gunluk" or newg_scen == "kosu") and k != 1)
	if newg_scen == "gunluk" or newg_scen == "kosu":
		newg_diff = 1
		for k in 3:
			newg_btns[k].button_pressed = k == 1
	_fit_newg.call_deferred()

## senaryo adı düğmeye sığmıyorsa yazısı küçülür (kesilmez)
func _scen_sig(b: Button) -> void:
	var bo := int(yazi_boy.boy(13))
	var en := b.size.x - b.get_theme_stylebox("normal").get_minimum_size().x
	if en < 40.0:
		return
	var f := b.get_theme_font("font")
	while bo > 10 and Array(tr(b.text).split("\n")).any(func(s): return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, bo).x > en):
		bo -= 1
	b.add_theme_font_size_override("font_size", bo)

func _fit_newg() -> void:
	var nv: Control = newg_scroll.get_child(0)
	newg_scroll.custom_minimum_size = Vector2(500, minf(nv.get_combined_minimum_size().y, newg.get_viewport_rect().size.y - 46 - 92))

## öğretici adımı bu kadar saniyedir açıksa (oyun zamanı) kendiliğinden geçer: dokunma adımında takılı kalmasın
var _tut_at := {}
func _tut_wait(sec: float) -> bool:
	if not _tut_at.has(g.tut):
		_tut_at[g.tut] = g.t
	return g.t - float(_tut_at[g.tut]) >= sec

## ilk adımda zaman durur: oyuncu okuyup haritaya bakarken gün geçmesin
func tut_bekle() -> bool:
	return g != null and g.tut == 0

## öğretici yazısının eni: küçük şeritte dar; panel açıkken iyice dar
func _tut_en() -> void:
	var dar: bool = any_sheet()
	guide_lbl.custom_minimum_size.x = 205.0 if dar else (310.0 if int(main.cfg.get("serit", 0)) == 1 else 252.0 + 28.0 * yazi_boy.kat)

func _tut_next() -> void:
	g.tut += 1
	_sync_speed()
	if g.tut >= TUT.size():
		g.tut = -1
		haber_ver("Öğretici bitti. Artık kabile senin! Hedefler Kabile panelinde.", false)
	else:
		haber_ver("Güzel!", false)

## sucuya kimin işi verilsin: genç toplayıcı, yoksa taşçı, oduncu… (yaşlı toplayıcı su taşıyamaz)
const SUCU_KIM := {"gather": "toplayıcıdan", "stone": "taşçıdan", "wood": "oduncudan", "farm": "çiftçiden", "yar": "baltacıdan"}
func _sucu_kim() -> String:
	for r in SUCU_KIM:
		if g.vil.any(func(v): return v.role == r and not v.child and not v.get("ol", false)):
			return r
	return "gather"

func _tut_yazi() -> String:
	if g.tut != 5:
		return TUT[g.tut]
	return TUT[5] % SUCU_KIM[_sucu_kim()] if g.bos_uygun("water").is_empty() else "Bir sucu yetmez. İşçiler'i aç, sucuya + ile bir kişi daha ver."

## doğru panel açıkken yalnız sıradaki dokunuş söylenir (panelin adını tekrar etmeden)
func _tut_kisa() -> String:
	var bd := func(k: String, ad: String) -> String: return "%s seç: %s." % [ad, _cost_s(Game.BD[k].cost)]
	if build_sheet.visible:
		match g.tut:
			1: return bd.call("hut", "Kulübe'yi")
			3: return "Tarla'yı seç: en küçüğü %s, büyüdükçe artar." % _cost_s(Game.BD.field.cost) if not g.bld.any(func(b): return b.k == "field") else ("Tarla tamam. Şimdi İşçiler'den bir çiftçi ata." if g.slots("farm") > 0 else "Tarla kuruluyor. Bitince İşçiler'den bir çiftçi ata.")
			4: return bd.call("odunluk", "Odunluk'u")
	elif jobs_sheet.visible:
		match g.tut:
			2: return "Taşçı satırında + düğmesine bas."
			3:
				if g.slots("farm") > 0:
					return "Çiftçi satırında + düğmesine bas."
				if g.bld.any(func(b): return b.k == "field"):
					return "Tarla kuruluyor. Bitince Çiftçi satırında + çıkar."
			5: return "Sucu satırında + düğmesine bas." if not g.bos_uygun("water").is_empty() else "Önce %s − ile birini al, sonra sucuya + ile ver." % SUCU_KIM[_sucu_kim()]
	if any_sheet() and TUT_K[g.tut] != "":
		return "Paneli kapat, " + TUT_K[g.tut]
	return ""

func _tut_done() -> bool:
	var vs = main.view.sel
	match g.tut:
		0: return any_sheet()   # oyuncu işe koyulmuş: selamlama beklemesin
		1: return g.bld.filter(func(b): return b.k == "hut").size() >= 2
		2: return g.want.get("stone", 0) >= 1
		3: return g.bld.any(func(b): return b.k == "field") and g.want.get("farm", 0) >= 1
		4: return g.bld.any(func(b): return b.k == "odunluk")
		5: return g.want.get("water", 0) >= 2 or g.mgr.on
		6: return (vs != null and vs.has("hunger")) or _tut_wait(80)
		7: return kab_seen or _tut_wait(90)
		8: return not g.tech.is_empty()
		9: return g.day >= 20
	return false

func render_guide() -> void:
	if g.tut >= 0 and g.tut < TUT.size() and _tut_done():
		_tut_next()
	var busy: bool = main.view.mode != "" or newg.visible
	_ipu_tick(busy)
	guide.visible = g.tut >= 0 and not busy and not ipu_box.visible
	gorev.visible = g.tut < 0 and not ipu_box.visible and not (any_sheet() or busy or modal_open()) and not g.hostile_active() and not (acik_box != null and acik_box.visible)   # saldırıda tek iş savunma
	if g.tut >= 0:
		var ks := _tut_kisa()
		guide_lbl.text = ks if ks != "" else "%d/%d · %s" % [g.tut + 1, TUT.size(), _tut_yazi()]
		guide_ok.visible = g.tut == 0
		guide_skip.visible = not any_sheet()   # panel açıkken yalnız yapılacak iş yazar: yer dar, yanlış dokunulmasın
		return
	if not gorev.visible:
		return
	var ac: bool = gorev_t.acik
	var sen: bool = g.scen != "" and not g.won
	gorev_l.visible = ac and sen
	guide_h.visible = ac and not sen
	if ac and sen:
		var sp := g.scen_goal()
		gorev_l.text = "%s · %s (%d/%d)%s" % [Game.SCEN[g.scen].name, g.goal_text(), sp[0], sp[1], (" · %d gün kaldı" % maxi(0, g.time_limit() - g.day)) if g.time_limit() > 0 else ""]
	elif ac:
		# yalnız sıradaki iş; kalanların sayısı yanında, hepsi dokununca açılan Kabile › Durum'da
		var gl := hedefler()
		if guide_h.get_child_count() == 0:
			var yh := hedef_satiri(["", 0, 1, ""])
			var bs: bool = int(main.cfg.get("serit", 0)) == 1
			yh.custom_minimum_size = Vector2(GOREV_W if bs else GOREV_K + 22.0 * maxi(0, yazi_boy.kat) + (0.0 if TranslationServer.get_locale() == "tr" else 26.0), 0)
			for q in [1, 3, 4]:
				yh.get_child(q).add_theme_font_size_override("font_size", 14 if bs else 12)
			guide_h.add_child(yh)
		var gr: Control = guide_h.get_child(0)
		gr.visible = not gl.is_empty()
		if gr.visible:
			hedef_yaz(gr, gl[0])
			gr.get_child(0).visible = false
			gr.get_child(2).visible = false
			gr.get_child(4).visible = gl.size() > 1
			gr.get_child(4).text = "· %d iş daha" % (gl.size() - 1)
	gorev_t.custom_minimum_size.x = 20.0 if ac else 96.0
	gorev.reset_size()
	gorev.position.x = (gorev.get_parent() as Control).size.x - gorev.size.x   # boy değişince sağ kenarda kalsın

## şeritteki hedefler: [ad, şimdi, gereken (0: sayısız), ödül]
func hedefler() -> Array:
	var out := []
	for q in g.istek.l:
		var qv = g.vil_by_id(int(q.v))
		if qv != null and Game.Ist.yeter(g, q):
			out.append(["%s istiyor: %s" % [qv.name, Game.Ist.ne(g, q).to_lower()], 0, 0, "Ver"])
	var sn: Dictionary = Game.Sinav.simdi(g)
	if not sn.is_empty():
		var sl: Array = Game.Sinav.isler(g, sn.k)
		out.append(["%s: %s" % [Game.Sinav.T[sn.k].n, Game.Sinav.kalan(g, sn)], sl.filter(func(q): return Game.Sinav.tamam(q)).size(), sl.size(), ""])
	var gw: String = g.great_warn()
	if gw != "":
		out.append([Game.buyuk(gw.replace(" yaklaşıyor", "")), 0, 0, ""])
	var x = g.next_goal()
	if g.count("odunluk") == 0 and g.forecast().to_winter <= 10 and (x == null or x.k != "odunluk") and Game.Odun.uyari(g) != "":
		out.append(["Odunluğu bitir" if Game.Odun.bekliyor(g) else "Odunluk kur", 0, 1, ""])
	if x != null:
		var pr := g.goal_prog(x.k)
		out.append([x.name, mini(pr[0], pr[1]), pr[1], "+2 bilgi"])
	var sg: Array = Game.Saga.satir(g)
	if not sg.is_empty():
		out.append(["Hikâye: %s" % sg[0], sg[1], sg[2], sg[3]])
	if g.epic_on():
		var en: Dictionary = g.epic_next()
		if not en.is_empty():
			var ep: Array = g.epic_prog(en.k)
			out.append(["Destan: %s" % en.n, mini(ep[0], ep[1]), ep[1], "+%d şan" % en.s])
	for q in g.quests:
		var qp := g.quest_prog(q)
		out.append([q.name, 0 if q.t == "nodeath" else qp[0], 0 if q.t == "nodeath" else qp[1], "+%d bilgi" % q.kp])
	for q in g.istek.l:
		var qv2 = g.vil_by_id(int(q.v))
		if qv2 != null and not Game.Ist.yeter(g, q):
			out.append(["%s istiyor: %s" % [qv2.name, Game.Ist.ne(g, q).to_lower()], mini(Game.Ist.elde(g, q), Game.Ist.gerek(q)), Game.Ist.gerek(q), "+1 bilgi"])
	return out

func goal_lines() -> Array:
	return hedefler().map(func(r): return "• %s%s%s" % [r[0], " (%d/%d)" % [r[1], r[2]] if r[2] > 0 else "", " · " + r[3] if r[3] not in ["", "Ver"] else ""])

# ---------------- hikâye: Durum'daki kutu ve Günlük'teki defter ----------------
var saga_box: PanelContainer
var saga_im: Control
var saga_t: Label
var saga_d: Label
var saga_is: HBoxContainer
var saga_btns: HBoxContainer
var saga_git: Button
var defter: Label

func _saga_kur(kb: VBoxContainer) -> void:
	var hd := _hdr("Hikâye")
	kb.add_child(hd)
	kb.move_child(hd, 0)
	saga_box = Stil.kutu([9, 7, 10, 8], Color("b48cff"))
	kb.add_child(saga_box)
	kb.move_child(saga_box, 1)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 9)
	saga_box.add_child(h)
	saga_im = Stil.resim(self, "ik_hikaye", 38)
	saga_im.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(saga_im)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 5)
	h.add_child(v)
	saga_t = Stil.yazi("", 15, FIRE)
	v.add_child(saga_t)
	saga_d = Stil.yazi("", 14, null, true)
	v.add_child(saga_d)
	saga_is = hedef_satiri(["", 0, 0, ""])
	v.add_child(saga_is)
	saga_btns = HBoxContainer.new()
	saga_btns.add_theme_constant_override("separation", 8)
	v.add_child(saga_btns)
	saga_git = _button("Kafileyi yolla")
	Stil.giydir(saga_git, "ana")
	saga_git.custom_minimum_size = Vector2(150, 44)
	saga_git.pressed.connect(saga_yolla)
	saga_btns.add_child(saga_git)
	var gor := _button("Haritada göster")
	gor.custom_minimum_size = Vector2(140, 44)
	gor.pressed.connect(func():
		var s = g.saga.site
		if s != null:
			main.set_mode("")
			open_sheet(null)
			main.cam.position = Game.iso(s.i + 0.5, s.j + 0.5)
			main.view.sel = s)
	saga_btns.add_child(gor)
	var dh := _hdr("Hikâye defteri")
	kb.add_child(dh)
	defter = Stil.yazi("", 14, null, true)
	kb.add_child(defter)

func saga_yolla() -> void:
	var w: String = Game.Saga.git(g)
	if w != "":
		show_toast("Kafile çıkamadı: %s." % w, false)
	render_kab()

func render_saga() -> void:
	var o: Array = Game.Saga.ozet(g)
	saga_t.text = o[0] if not o.is_empty() else ("Şimdilik sakin günler" if g.age >= 1 else "Hikâyeler Orta Taş Çağı'nda başlar")
	saga_is.visible = not o.is_empty() and not o[2].is_empty()
	var yer: bool = g.saga.ph == "is" and g.saga.tk.get("t", "") == "yer"
	saga_btns.visible = yer
	if yer:
		saga_git.disabled = Game.Saga.git_neden(g) != ""
		saga_git.text = "Kafile yolda" if Game.Saga.yolda(g) > 0 else "Kafileyi yolla"
	if saga_is.visible:
		hedef_yaz(saga_is, o[2])
	var ar := []
	for p in g.saga.perk:
		ar.append("%s: %s" % Game.Saga.PERK[p])
	saga_d.text = o[1] if not o.is_empty() else ("Kazanılanlar: " + " · ".join(ar) + "." if not ar.is_empty() else "Köyün başına yeni bir şey gelince burada göreceksin.")
	var sat := []
	var ad := ""
	for q in g.saga.book:
		if q[1] != ad:
			ad = q[1]
			sat.append(("\n" if not sat.is_empty() else "") + "— %s —" % ad)
		sat.append("Gün %d · %s" % [int(q[0]) + 1, q[2]])
	defter.text = "\n".join(sat) if not sat.is_empty() else "Henüz yazılmış bir hikâye yok."

func hedef_satiri(r: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var im := Onay.new()
	im.custom_minimum_size = Vector2(17, 18)
	h.add_child(im)
	var a := Stil.yazi("", 14)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if TranslationServer.get_locale() != "tr":
		a.set_meta("en_az", 9)
	h.add_child(Stil.sigdir(a, 14))   # uzun görev adı kesilmez, küçülür
	h.add_child(Stil.cubuk(0.0, FIRE, 38, 5))
	h.add_child(Stil.yazi("", 14, Color(INK, 0.85)))
	h.add_child(Stil.yazi("", 14, Color("a9dd7c")))
	hedef_yaz(h, r)
	return h

func hedef_yaz(h: Control, r: Array) -> void:
	h.get_child(1).text = r[0]
	Stil.sig_ayar(h.get_child(1))
	h.get_child(2).visible = r[2] > 0
	h.get_child(2).o = clampf(float(r[1]) / maxf(1.0, float(r[2])), 0.0, 1.0)
	h.get_child(3).visible = r[2] > 0
	h.get_child(3).text = "%d/%d" % [r[1], r[2]]
	h.get_child(4).visible = r[3] != ""
	h.get_child(4).text = r[3]

func render_goals() -> void:
	# [ad, şimdi, gereken, ödül]; gereken 0 = yalnız yazı, -1 = ara başlık
	var rows := []
	var biten := 0   # tamamlananlar tek satırda toplanır: büyük köyde yapılacaklar altta kalmasın
	if g.epic_on():
		rows.append(["Destan: %s · şan %d/%d" % [g.epic_title(), int(g.epic.san), g.epic_max()], 0, -1, ""])
		for e in Game.EPIC:
			if g.epic.done.has(e.k):
				biten += 1
				continue
			var ep: Array = g.epic_prog(e.k)
			rows.append([e.n, ep[0], ep[1], "+%d şan" % e.s])
		rows.append(["Köyün hedefleri", 0, -1, ""])
	for x in g.goal_list():
		if g.goals_done.has(x.k):
			biten += 1
			continue
		var pr: Array = g.goal_prog(x.k)
		if pr[0] >= pr[1]:
			pr = [pr[1], pr[1] + 1] if pr[1] <= 0 else [pr[1], pr[1]]
		rows.append([x.name, pr[0], pr[1], ""])
	if not g.quests.is_empty():
		rows.append(["Değişen hedefler (biri bitince yenisi gelir)", 0, -1, ""])
		for q in g.quests:
			var qp := g.quest_prog(q)
			if q.t == "nodeath":
				rows.append([q.name, 0, 0, "kış bitince"])
			else:
				rows.append([q.name, qp[0], qp[1], ""])
	if biten > 0:
		rows.append(["%d hedef tamamlandı" % biten, 1, 1, ""])
	var left := Game.GOALS.filter(func(x): return x.age > g.age).size()
	if left > 0:
		rows.append(["Yeni çağda %d hedef daha açılır." % left, 0, -1, ""])
	yol_b.visible = Game.Yollar.var_mi(g)
	if yol_b.visible:   # üç zafer yolu ve kalan süre
		rows.append(["Kazanmanın üç yolu", 0, -1, ""])
		rows.append(["Taş anıtı dik" if g.age >= 4 else "Taş anıtı dik (Tunç Çağı'nda)", mini(1, g.count("anit")), 1, ""])
		var kk := g.kultur_kalan()
		rows.append(["Kültürü %d'e çıkar%s%s" % [Game.CULT_WIN, "" if g.age >= 4 else " (Tunç Çağı'nda sayılır)", (" · bu hızla %d gün" % kk) if kk > 0 else ""], mini(int(g.cult), Game.CULT_WIN), Game.CULT_WIN, ""])
		var up := g.union_prog()
		var bk := g.birlik_kalan()
		rows.append(["Birlik zaferi tamam" if int(g.stats.get("uwin", 0)) == 1 else (("Bütün komşular müttefik · bozulmazsa %d gün kaldı" % bk) if bk >= 0 else "Bütün komşularla müttefik ol, bir yıl koru"), mini(up[0], up[1]), up[1], ""])
	while goal_rows.size() < rows.size():
		var k := Stil.kutu([6, 2, 8, 2])
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		k.add_child(h)
		var im := Onay.new()
		im.custom_minimum_size = Vector2(18, 18)
		im.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(im)
		var a := Stil.yazi("", 14, null, true)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		a.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(a)
		var c := Stil.cubuk(0.0, FIRE, 74, 7)
		h.add_child(c)
		var n := Stil.yazi("", 14, Color(INK, 0.85))
		n.custom_minimum_size = Vector2(58, 0)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(n)
		goal_box.add_child(k)
		goal_rows.append([k, im, a, c, n, -1])
	for i in goal_rows.size():
		var r: Array = goal_rows[i]
		r[0].visible = i < rows.size()
		if i >= rows.size():
			continue
		var w: Array = rows[i]
		var ara: bool = w[2] < 0
		var tamam: bool = w[2] > 0 and w[1] >= w[2]
		var tur := 0 if ara else (2 if tamam else 1)
		r[2].text = w[0]
		r[3].visible = w[2] > 0 and not tamam
		if w[2] > 0:
			r[3].o = clampf(float(w[1]) / float(w[2]), 0.0, 1.0)
		r[4].visible = not ara
		r[4].text = "tamam" if tamam else (w[3] if w[2] == 0 else "%d/%d" % [mini(w[1], w[2]), w[2]])
		if r[5] != tur:
			r[5] = tur
			r[0].add_theme_stylebox_override("panel", hedef_bos if ara else hedef_kutu)   # ara başlık hedef gibi kutulu durmasın
			r[1].visible = not ara
			r[1].dolu = tamam
			r[1].queue_redraw()
			r[2].add_theme_color_override("font_color", FIRE if ara else (Color(INK, 0.6) if tamam else INK))
			r[4].add_theme_color_override("font_color", Color("9be07a") if tamam else Color(INK, 0.85))

var hedef_kutu: StyleBox = Stil.satir([6, 2, 8, 2], null, false)
var hedef_bos: StyleBox = _bos_kutu(2, 5, 2, 0)

static func _bos_kutu(l: float, t: float, r: float, b: float) -> StyleBoxEmpty:
	var s := StyleBoxEmpty.new()
	s.content_margin_left = l
	s.content_margin_top = t
	s.content_margin_right = r
	s.content_margin_bottom = b
	return s

## hedef kutucuğu: boş halka ya da yeşil onay
class Onay extends Control:
	var dolu := false
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := size * 0.5
		if dolu:
			draw_circle(c, 7.5, Color(0.42, 0.66, 0.3), true, -1.0, true)
			draw_polyline(PackedVector2Array([c + Vector2(-3.6, 0.2), c + Vector2(-1, 2.9), c + Vector2(3.9, -2.7)]), Color("f6ffe9"), 1.9, true)
		else:
			draw_arc(c, 6.8, 0, TAU, 28, Color(0.86, 0.68, 0.44, 0.75), 1.5, true)

# ---------------- 2. kademe: olaylar, takas, zafer, dönüş özeti, kenar okları ----------------
var ev_box: PanelContainer
var ev_t: Label
var ev_alt: Label                 # hikâye kartında: "Kayıp ocak · bölüm 2/5"
var ev_d: Label
var ev_opts: VBoxContainer
var ev_shown = null
var back_box: PanelContainer
var back_lbl: Label
var win_box: PanelContainer
var win_t: Label
var win_lbl: Label
var trade_sheet: PanelContainer
var trade_rows: VBoxContainer
var scen_btns := {}
var scen_iz: GridContainer
var newg_scen := ""
var newg_map := "vadi"
var newg_perks: Array = []
var perk_box: VBoxContainer
var perk_lbl: Label
var perk_btns := {}
var ach_lbl: Label
var ach_rows := {}   # başarım -> [yıldız, ad]
var kab_trade: Button
var exped_lbl: Label
var yer_box: VBoxContainer
var yer_key := ""

## Kabile › Keşif: bulunan yerler, ne işe yaradıkları ve haritadaki yerleri
func render_yerler() -> void:
	var bul: Array = g.specs.filter(func(sp): return sp.found)
	var key := "|".join(bul.map(func(sp): return "%s%d,%d%s" % [sp.spk, sp.i, sp.j, sp.get("done", false)]))
	if key == yer_key and (bul.is_empty() or yer_box.get_child_count() > 0):
		return
	yer_key = key
	for c in yer_box.get_children():
		yer_box.remove_child(c)
		c.queue_free()
	if bul.is_empty():
		return
	yer_box.add_child(Stil.yazi("Bulunan yerler", 14, FIRE))
	for sp in bul:
		var k := Stil.kutu([8, 5, 6, 5])
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		k.add_child(h)
		var im := Stil.resim(self, "sp_" + str(sp.spk), 34)
		im.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(im)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", -1)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(v)
		v.add_child(Stil.yazi("%s · %s yönde" % [Game.SPECS[sp.spk].n, g.dir_word(sp.i + 0.5, sp.j + 0.5)], 14, null, true))
		v.add_child(Stil.yazi("Duvarları resimli: her gün kültür verir." if sp.spk == "cave" and sp.get("done", false) else Game.SPECS[sp.spk].d, 13, Color(INK, 0.75), true))
		var b := _button("Göster")
		b.add_theme_font_size_override("font_size", 13)
		b.custom_minimum_size = Vector2(62, 44)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func():
			open_sheet(null)
			main.view.sel = sp
			main.jump_to(sp.i + 0.5, sp.j + 0.5))
		h.add_child(b)
		yer_box.add_child(k)
var adv_lbl: Label
var adv_on := false
var exped_btns: Array = []
var tribe_box: VBoxContainer
var tribe_key := ""
var edges: Edges

var modals: Array = []   # [pencere, kaydırma, içerik]

## açık pencerelerin yüksekliğini içeriğe ve ekrana göre ayarla
func fit_modals() -> void:
	for m in modals:
		var p: PanelContainer = m[0]
		if not p.visible:
			continue
		var sc: ScrollContainer = m[1]
		var v: VBoxContainer = m[2]
		var room: float = (p.get_parent() as Control).size.y - 34.0
		# uzun metinli kartta seçenekler ekran dışında kalmasın: önce resim incelir, 46 pikselden aza düşerse kalkar
		# (kart ilk ölçülürken yazı daha sarılmamış, boyu yanlış olabiliyor)
		for art in [ev_art, win_art, age_art]:
			if art != null and art.get_parent() == v:
				if not art.has_meta("tam"):
					art.set_meta("tam", art.custom_minimum_size.y)
				var bos: float = room - (v.get_combined_minimum_size().y - (art.custom_minimum_size.y + 8.0 if art.visible else 0.0)) - 8.0
				var tam: float = art.get_meta("tam")
				var ay: float = tam if bos >= tam else floorf(bos)
				if ay >= 46.0 and absf(art.custom_minimum_size.y - ay) > 0.5:
					art.custom_minimum_size.y = ay
				art.visible = ay >= 46.0
		# birkaç piksel için kaydırma çubuğu çıkmasın: önce satır araları daralır
		var say := 0
		for c in v.get_children():
			if c is Control and c.visible:
				say += 1
		var ara0: int = v.get_meta("ara0", v.get_theme_constant("separation"))
		v.set_meta("ara0", ara0)
		var ara: int = v.get_theme_constant("separation")
		var fazla: float = v.get_combined_minimum_size().y + (ara0 - ara) * maxi(0, say - 1) - room
		var yeni: int = ara0
		if say > 1 and fazla > 0.0 and fazla <= (ara0 - 2) * (say - 1):
			yeni = ara0 - ceili(fazla / (say - 1))
		elif say > 1 and fazla > 0.0 and fazla < 42.0 and not p.has_meta("sik"):   # yetmezse iç aralıklar ve düğmeler biraz basılır (bir kez)
			p.set_meta("sik", true)
			yeni = 3
			for c in v.find_children("*", "Control", true, false):
				if c is GridContainer:
					c.add_theme_constant_override("v_separation", 3)
				elif c is Button and c.custom_minimum_size.y >= 44.0 and c.custom_minimum_size.y < 60.0:   # resimli büyük düğme basılmaz
					c.custom_minimum_size.y = 40.0
				elif c is Label and (c.autowrap_mode != TextServer.AUTOWRAP_OFF or "\n" in c.text):
					c.add_theme_constant_override("line_spacing", 0)
		elif p.has_meta("sik") and fazla > 0.0:
			yeni = 3
		if yeni != ara:
			v.add_theme_constant_override("separation", yeni)
		var want: float = minf(v.get_combined_minimum_size().y, maxf(120.0, room))
		if absf(sc.custom_minimum_size.y - want) > 0.5 or not p.has_meta("fit"):
			p.set_meta("fit", true)
			sc.custom_minimum_size = Vector2(v.custom_minimum_size.x, want)
			p.reset_size()
			# yeni boyla ortala (merkez çapası boyut değişince kendiliğinden ortalamaz)
			if p.has_meta("ust"):   # yazı girilen pencere: telefon klavyesinin üstünde kalsın
				p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 10)
			else:
				p.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)

## fare tekeri panellerde tık başına ~45 px kaydırıyordu (uzun listelerde çok yavaş): her tıka 48 px eklenir
func _wheel_boost(sc: ScrollContainer) -> void:
	if sc.has_meta("wb"):
		return
	sc.set_meta("wb", true)
	sc.scroll_deadzone = 10
	sc.gui_input.connect(func(e):
		if e is InputEventScreenTouch and not e.pressed:
			_stop_fling.call_deferred(sc)
		if e is InputEventMouseButton and e.pressed:
			if e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				sc.scroll_vertical += 48
			elif e.button_index == MOUSE_BUTTON_WHEEL_UP:
				sc.scroll_vertical -= 48)

# ---------------- dokunmatik kaydırma ----------------
# Godot'nun kaydırma kutusu parmak bir düğmenin üstünden başlayınca kaymıyor (düğme dokunuşu yutuyor) ve
# bırakınca savruluyordu. Dikey sürüklemeyi burada, arayüzden önce yakalarız: parmağın altındaki listeyi
# kaydırırız; sürükleme başlayınca düğmelere giden taklit fare olaylarını yutarız, böylece parmak
# kalkınca altındaki düğmeye basılmış sayılmaz. Dokunma olaylarının kendisine dokunulmaz (kamera/pinch).
var ts_sc: ScrollContainer = null
var ts_p0 := Vector2.ZERO
var ts_s0 := 0
var ts_on := false
var ts_idx := -1   # izlenen parmak (web'de dokunma numarası 0'dan başlamayabilir)

func _scroll_at(p: Vector2) -> ScrollContainer:
	var best: ScrollContainer = null
	var ba := 1e12
	for n in find_children("*", "ScrollContainer", true, false):
		var sc: ScrollContainer = n
		if not sc.is_visible_in_tree() or sc.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
			continue
		if tree != null and sc == tree.sc:
			continue   # ağaç kendi kaydırmasını yapar (yön kilitli)
		var r := sc.get_global_rect()
		if not r.has_point(p) or sc.get_v_scroll_bar().max_value <= sc.size.y + 1.0:
			continue
		var ar := r.size.x * r.size.y
		if ar < ba:
			ba = ar
			best = sc
	return best

func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton or e is InputEventScreenTouch or e is InputEventKey:
		dokun_kare = Engine.get_process_frames()   # bu karede çıkan haber bu dokunuşun cevabı (haber_ver)
	if acik_box != null and acik_box.visible and e is InputEventMouseButton and e.pressed and not acik_box.get_global_rect().has_point(e.position) and not ust_bar.get_global_rect().has_point(e.position):
		acik_box.visible = false   # başka yere dokununca kapanır
	if e is InputEventScreenTouch and (ts_idx < 0 or e.index == ts_idx):
		if e.pressed:
			if ts_idx >= 0:
				return
			ts_idx = e.index
			ts_sc = _scroll_at(e.position)
			ts_p0 = e.position
			ts_s0 = ts_sc.scroll_vertical if ts_sc != null else 0
			ts_on = false
		else:
			if ts_sc != null:
				_stop_fling.call_deferred(ts_sc)
			if ts_on:
				# düğme basılı kalmasın: parmak düğmenin dışına çıkmış ve orada bırakılmış say
				# (BaseButton bırakınca konuma bakmaz, son harekette içeride mi diye bakar)
				var mv := InputEventMouseMotion.new()
				mv.button_mask = MOUSE_BUTTON_MASK_LEFT
				mv.position = Vector2(-9999, -9999)
				mv.global_position = mv.position
				Input.parse_input_event.call_deferred(mv)
				var r := InputEventMouseButton.new()
				r.button_index = MOUSE_BUTTON_LEFT
				r.pressed = false
				r.position = Vector2(-9999, -9999)
				r.global_position = r.position
				Input.parse_input_event.call_deferred(r)
			ts_sc = null
			ts_on = false
			ts_idx = -1
	elif e is InputEventScreenDrag and e.index == ts_idx and ts_sc != null:
		var d: Vector2 = e.position - ts_p0
		if not ts_on and absf(d.y) > 12.0 and absf(d.y) > absf(d.x):
			ts_on = true
		if ts_on and is_instance_valid(ts_sc):
			ts_sc.scroll_vertical = int(ts_s0 - d.y)

	elif ts_on and (e is InputEventMouseMotion or e is InputEventMouseButton) and e.device == InputEvent.DEVICE_ID_EMULATION:
		get_viewport().set_input_as_handled()   # sürükleme sürerken düğmeler ve kaydırma kutusu fareyi görmesin

## dokunmatik kaydırmada parmak kalkınca liste kaymaya devam etmesin (kullanıcı "kayıp gidiyor" dedi)
func _stop_fling(sc: ScrollContainer) -> void:
	if is_instance_valid(sc):
		sc.set_physics_process_internal(false)
		sc.set_process_internal(false)

func _boost_wheels() -> void:
	for n in find_children("*", "ScrollContainer", true, false):
		_wheel_boost(n)

## yeni açılan pencerede yazı ancak bir iki karede sarılır: ilk karelerde yeniden ölçülür, yoksa boyu ve resmi göz önünde oynar
func _ilk_olcu(p: Control) -> void:
	for i in 4:
		if not is_instance_valid(p) or not p.is_visible_in_tree():
			return
		fit_modals()
		await get_tree().process_frame

func _modal(w: float) -> Array:
	var p := _cerceveli([19, 14, 19, 15])
	p.visible = false
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.custom_minimum_size = Vector2(w, 0)
	# içerik ekrandan uzunsa pencere ekran boyunda kalır, içi kaydırılır (telefonda 390 px)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.add_child(v)
	p.add_child(sc)
	_wheel_boost(sc)
	modals.append([p, sc, v])
	p.visibility_changed.connect(func(): _ilk_olcu.call_deferred(p))   # açılır açılmaz doğru boyda olsun
	var t := Label.new()
	t.add_theme_font_size_override("font_size", 22)
	Stil.tac(t)
	t.add_theme_color_override("font_color", FIRE)
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 10)
	th.add_child(t)
	var tc := Stil.Cizgi.new()
	tc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(tc)
	v.add_child(th)
	var d := Label.new()
	d.add_theme_font_size_override("font_size", 15)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	return [p, v, t, d]

func _ready_p6(root: Control, kb: VBoxContainer, nv: VBoxContainer) -> void:
	edges = Edges.new()
	edges.ui = self
	edges.set_anchors_preset(Control.PRESET_FULL_RECT)
	edges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(edges)
	root.move_child(edges, 1)
	# pencere açıkken arkadaki köy ve düğmeler hafif kararır
	dim = ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.01, 0.42)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP   # pencere açıkken arkadaki düğmeler basılmasın
	dim.visible = false
	root.add_child(dim)
	root.move_child(dim, 2)
	# olay
	var m := _modal(440)
	ev_box = m[0]
	ev_t = m[2]
	ev_d = m[3]
	ev_art = _sahne(84)
	m[1].add_child(ev_art)
	m[1].move_child(ev_art, 0)
	ev_alt = Stil.yazi("", 14, Color("d9bcff"))
	m[1].add_child(ev_alt)
	m[1].move_child(ev_alt, 1)
	ev_opts = VBoxContainer.new()
	ev_opts.add_theme_constant_override("separation", 6)
	m[1].add_child(ev_opts)
	root.add_child(ev_box)
	# dönüş özeti
	m = _modal(440)
	back_box = m[0]
	m[2].text = "Tekrar hoş geldin"
	back_lbl = m[3]
	back_lbl.add_theme_font_size_override("font_size", 14)
	var bb := _button("Devam")
	Stil.giydir(bb, "ana")
	bb.custom_minimum_size = Vector2(0, 44)
	bb.pressed.connect(func():
		back_box.visible = false
		if g.speed == 0:
			g.speed = back_speed
		_sync_speed())
	m[1].add_child(bb)
	root.add_child(back_box)
	# zafer
	m = _modal(460)
	win_box = m[0]
	win_t = m[2]
	win_lbl = m[3]
	win_art = _sahne(84)
	m[1].add_child(win_art)
	m[1].move_child(win_art, 0)
	var wh := HBoxContainer.new()
	wh.add_theme_constant_override("separation", 8)
	var wc := _button("Devam et")
	Stil.giydir(wc, "ana")
	wc.custom_minimum_size = Vector2(0, 44)
	wc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wc.pressed.connect(func(): g.stats.ack = 1; win_box.visible = false)
	var wn := _button("Yeni kabile")
	wn.custom_minimum_size = Vector2(0, 44)
	wn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wn.pressed.connect(func(): g.stats.ack = 1; win_box.visible = false; open_newg())
	wh.add_child(wc)
	wh.add_child(wn)
	m[1].add_child(wh)
	root.add_child(win_box)
	root.move_child(newg, root.get_child_count() - 1)
	root.move_child(turn, root.get_child_count() - 1)
	# takas paneli
	trade_sheet = _sheet("Tüccar", "ik_cu")
	trade_rows = trade_sheet.get_meta("body")
	side.add_child(trade_sheet)
	side.move_child(trade_sheet, side.get_child_count() - 2)
	# kabile paneli: tüccar düğmesi ve başarımlar
	kab_trade = _button("Tüccar burada: takas et")
	kab_trade.add_theme_font_size_override("font_size", 15)
	kab_trade.custom_minimum_size = Vector2(0, 44)
	Stil.giydir(kab_trade, "ana")
	kab_trade.pressed.connect(func(): open_trade())
	kb.add_child(kab_trade)
	kb.move_child(kab_trade, 0)
	var adv := _button("Şimdi ne yapmalıyım?")
	adv.add_theme_font_size_override("font_size", 15)
	adv.custom_minimum_size = Vector2(0, 44)
	adv.add_theme_color_override("font_color", FIRE)
	adv.pressed.connect(func():
		adv_on = true
		render_kab())
	kb.add_child(adv)
	kb.move_child(adv, 0)
	adv_lbl = Label.new()
	adv_lbl.add_theme_font_size_override("font_size", 14)
	adv_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	adv_lbl.visible = false
	kb.add_child(adv_lbl)
	kb.move_child(adv_lbl, 1)
	var xh := _hdr("Keşif")
	kb.add_child(xh)
	kb.move_child(xh, 3)
	exped_lbl = Label.new()
	exped_lbl.add_theme_font_size_override("font_size", 14)
	exped_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var xk2 := Stil.kutu([10, 7, 10, 7])
	xk2.add_child(exped_lbl)
	kb.add_child(xk2)
	kb.move_child(xk2, 4)
	var xr := HBoxContainer.new()
	xr.add_theme_constant_override("separation", 6)
	kb.add_child(xr)
	kb.move_child(xr, 5)
	for n in [2]:
		var eb := _button("Uzak sefer hazırla")
		eb.add_theme_font_size_override("font_size", 14)
		eb.clip_text = true
		eb.custom_minimum_size = Vector2(60, 44)
		eb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		eb.pressed.connect(show_sefer)
		xr.add_child(eb)
		exped_btns.append(eb)
	yer_box = VBoxContainer.new()
	yer_box.add_theme_constant_override("separation", 4)
	kb.add_child(yer_box)
	kb.move_child(yer_box, 6)
	tribe_box = VBoxContainer.new()
	tribe_box.add_theme_constant_override("separation", 4)
	kb.add_child(tribe_box)
	kb.move_child(tribe_box, 3)
	kb.add_child(_hdr("Başarımlar"))
	ach_lbl = Label.new()
	ach_lbl.add_theme_font_size_override("font_size", 14)
	ach_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	kb.add_child(ach_lbl)
	var ag := GridContainer.new()
	ag.columns = 2
	ag.add_theme_constant_override("h_separation", 5)
	ag.add_theme_constant_override("v_separation", 5)
	kb.add_child(ag)
	for a in Game.ACH:
		var ro := HBoxContainer.new()
		ro.add_theme_constant_override("separation", 8)
		var yl := Yildiz.new()
		yl.custom_minimum_size = Vector2(22, 22)
		ro.add_child(yl)
		var iv := VBoxContainer.new()
		iv.add_theme_constant_override("separation", -2)
		iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var al := Label.new()
		al.text = a.name
		al.add_theme_font_size_override("font_size", 14)
		iv.add_child(al)
		var dl := Label.new()
		dl.text = a.d
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.custom_minimum_size = Vector2(100, 0)
		dl.add_theme_font_size_override("font_size", 13)
		dl.add_theme_color_override("font_color", Color(0.72, 0.65, 0.56))
		iv.add_child(dl)
		ro.add_child(iv)
		var ak := Stil.kutu([6, 4, 6, 4])
		ak.add_child(ro)
		ag.add_child(ak)
		ach_rows[a.k] = [yl, al]
	_kab_tabs_build.call_deferred()
	# yeni oyun: senaryolar
	var sl := Stil.baslik("Senaryo")
	nv.add_child(sl)
	nv.move_child(sl, 0)
	var sf := GridContainer.new()   # eşit enli düğmeler: adı ve altında ne olduğu
	scen_iz = sf
	sf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sf.add_theme_constant_override("h_separation", 6)
	sf.add_theme_constant_override("v_separation", 6)
	nv.add_child(sf)
	nv.move_child(sf, 1)
	scen_not = Stil.yazi("", 13, Color(INK, 0.65), true)
	nv.add_child(scen_not)
	nv.move_child(scen_not, 2)
	for k in Game.SCEN:
		var b := _button(Game.SCEN[k].name)
		b.toggle_mode = true
		b.add_theme_font_size_override("font_size", 13)
		b.custom_minimum_size = Vector2(0, 46)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		var kk: String = k
		b.pressed.connect(func():
			if tam_ister(kk):
				b.button_pressed = false
				show_tam()
				return
			if main.goals_ever() < Game.SCEN[kk].need:
				b.button_pressed = false
				show_toast("%s için toplam %d hedef tamamla (şu an %d)." % [Game.SCEN[kk].name, Game.SCEN[kk].need, main.goals_ever()], false)
				return
			newg_scen = kk
			_sync_newg())
		b.resized.connect(func(): _scen_sig.call_deferred(b))
		sf.add_child(b)
		scen_btns[k] = b
	newg.custom_minimum_size = Vector2(540, 0)
	_ready_d(root)
	perk_box = VBoxContainer.new()
	perk_box.add_theme_constant_override("separation", 4)
	nv.add_child(perk_box)
	nv.move_child(perk_box, 2)
	perk_lbl = Label.new()
	perk_lbl.add_theme_font_size_override("font_size", 14)
	perk_lbl.add_theme_color_override("font_color", FIRE)
	perk_box.add_child(perk_lbl)
	var pf := HFlowContainer.new()
	pf.add_theme_constant_override("h_separation", 6)
	pf.add_theme_constant_override("v_separation", 6)
	perk_box.add_child(pf)
	for p in Game.PERKS:
		var b := _button("%s · %d" % [p.name, p.cost])
		b.toggle_mode = true
		b.tooltip_text = p.d
		b.add_theme_font_size_override("font_size", 14)
		b.custom_minimum_size = Vector2(0, 44)
		var pk: String = p.k
		b.pressed.connect(func():
			if newg_perks.has(pk):
				newg_perks.erase(pk)
			else:
				newg_perks.append(pk)
				show_toast("%s: %s" % [p.name, p.d], false)
			_sync_newg())
		pf.add_child(b)
		perk_btns[pk] = b
	perk_box.visible = false

## Kabile paneli sekmeleri: gövdedeki bölümler başlıklarına göre sekme kutularına taşınır
const KTABS := [["durum", "Durum", "ic_happy"], ["halk", "Halk", "ic_people"], ["komsu", "Komşu", "camp_tent"], ["imece", "İmece", "ic_cekic"], ["kesif", "Keşif", "sp_cave"], ["kural", "Kurallar", "b_menhir"], ["gunluk", "Günlük", "ik_takvim"], ["basari", "Başarı", "b_anit"]]
const KHDR := {"Hikâye": "durum", "Hikâye defteri": "gunluk", "Hedefler": "durum", "Keşif": "kesif", "Otomatik kurallar": "kural", "Olaylar": "gunluk", "Başarımlar": "basari"}
var kab_tab := "durum"

# ---------------- köyün öyküsü ve adlar (oyku.gd, oyku_pen.gd) ----------------
var oyk                       # ilk açılışta kurulur
var ad_dg: Button
var ilk_b: Button
var newg_ad := ""             # yeni köyün adı (boşsa haritadan gelir)
var newg_adb: Button
func _oyk() -> Object:
	if oyk == null:
		oyk = preload("res://scripts/oyku_pen.gd").new(self)
		over_box.get_parent().add_child(oyk.kutu)
	return oyk

func oyku_ac() -> void:
	_oyk().ac()

func koy_adi() -> void:
	_oyk().sor("Köyün adı", g.ad, true, func(s: String):
		g.ad = s
		show_toast("Köyün adı artık %s." % s, false)
		render_kab())

func kisi_adi(v: Dictionary) -> void:
	_oyk().sor("%s için yeni ad" % v.name, v.name, false, func(s: String):
		if not g.ad_ver(v, s):
			show_toast("Köyde bu adda biri var.", true)
		elif vlog_box.visible:
			render_vlog(v))

var kab_boxes := {}
var kab_tbtns := {}
var ime_box     # İmece sekmesi (imece_pen.gd)

## tapınak ya da yavru köy için haritada yer önerir; onay haritadaki karttan verilir
func imece_yer(tur: String) -> void:
	var w: String = Game.Ime.oner(g, tur)
	if w != "":
		show_toast(Game.buyuk(w) + ".", false)
		return
	imece_goster(g.imece.aday)

func imece_goster(m: Dictionary) -> void:
	open_sheet(null)
	main.jump_to(m.i + 0.5, m.j + 0.5)
	main.view.sel = m

func _imece_act(m: Dictionary) -> void:
	if is_same(m, g.imece.aday):
		var tp: bool = m.tip == "tapinak"
		Stil.giydir(_act("Burada başla" if tp else "Buraya göç et", func():
			var w: String = Game.Ime.tap_basla(g) if tp else Game.Ime.goc(g)
			if w != "":
				show_toast(Game.buyuk(w) + ".", false)
				return
			main.view.sel = g.imece.tap if tp else g.imece.koy[-1]), "ana")
		_act("Başka yer", func(): imece_yer(m.tip))
		_act("Vazgeç", func():
			g.imece.aday = {}
			main.view.sel = null)
		return
	if m.hk == "tapinak":
		if m.on:
			_act("Sürdür" if m.dur else "Ara ver", func(): m.dur = not m.dur)
		elif int(m.ev) < Game.Ime.TAP.size():
			var b := _act("Aşamayı başlat", func():
				var w: String = Game.Ime.tap_basla(g)
				if w != "":
					show_toast(Game.buyuk(w) + ".", false))
			Stil.giydir(b, "ana")
			b.disabled = Game.Ime.tap_neden(g) != ""
	else:
		_act("Kervan yolla", func():
			open_kab_tab("imece")
			ime_box.kh = "k%d" % g.imece.koy.find(m)
			ime_box.yenile())
		_act("Adını değiştir", func(): _oyk().sor("Köyün yeni adı", m.ad, false, func(s: String): m.ad = s))
	_act("İmece", func(): open_kab_tab("imece"))

var ist_box     # Durum'un başındaki "Köyün istekleri" (istek_pen.gd)

## köylünün isteğine cevap: karttaki, Durum'daki düğmeler
func istek_cevap(q: Dictionary, ver: bool) -> void:
	if ver:
		Game.Ist.karsila(g, q)
	else:
		Game.Ist.geri(g, q)
	acts_key = ""
	if kab_sheet.visible:
		render_kab()
	refresh()

## İnşa panelini bu yapının sekmesinde açar
func insa_ac(k: String) -> void:
	main.set_mode("")
	main.view.sel = null
	if not build_sheet.visible:
		open_sheet(build_sheet)
	for bk in BCAT:
		if k in BCAT[bk].k:
			_set_bcat(bk)
			return

func _kab_tabs_build() -> void:
	var kb: VBoxContainer = kab_sheet.get_meta("body")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	_sekme_basa(kab_sheet, row)
	for t in KTABS:
		var b := _button("")
		row.add_child(b)
		Stil.sekme_ic(self, b, t[2], t[1])
		(b.get_child(1) as Label).add_theme_font_size_override("font_size", 12)   # sekiz sekme yan yana
		var k: String = t[0]
		b.pressed.connect(func(): _kab_show(k))
		kab_tbtns[k] = b
	var kids := kb.get_children()
	for t in KTABS:
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		kb.add_child(box)
		kab_boxes[t[0]] = box
	var cur := "durum"
	for c in kids:
		if c.has_meta("hdr") and KHDR.has(c.get_meta("hdr")):
			cur = KHDR[c.get_meta("hdr")]
		var t: String = cur
		if c == tribe_box:
			t = "komsu"
		elif c == durum_box or c == gost_row:
			t = "durum"
		c.reparent(kab_boxes[t])
	kab_boxes["durum"].move_child(gost_row, 0)
	ist_box = preload("res://scripts/istek_pen.gd").new()
	ist_box.setup(self)
	kab_boxes["durum"].add_child(ist_box)
	kab_boxes["durum"].move_child(ist_box, 1)
	ime_box = preload("res://scripts/imece_pen.gd").new()
	ime_box.setup(self)
	kab_boxes["imece"].add_child(ime_box)
	_halk_build()
	_soy_build()
	_tore_build()
	_kab_show("durum")

# ---------------- Halk: bütün köylülerin listesi ----------------
var halk_f := "hepsi"
const HALK_AD := {"hepsi": "Hepsi", "cocuk": "Çocuk", "yetiskin": "Yetişkin", "yasli": "Yaşlı", "hasta": "Hasta"}
var halk_key := ""
var halk_sum: Label
var halk_list: GridContainer
var halk_bos: Label
var halk_p := []   # satır havuzu: her yenilemede baştan kurulmasın
var halk_fb := {}

func open_kabile(tab := "durum") -> void:
	main.set_mode("")
	if not kab_sheet.visible:
		open_sheet(kab_sheet)
	kab_seen = true
	if not kab_boxes.is_empty():
		_kab_show(tab)
	render_kab()

func open_halk() -> void:
	main.set_mode("")
	if not kab_sheet.visible:
		open_sheet(kab_sheet)
	kab_seen = true
	if not kab_boxes.is_empty():
		_kab_show("halk")
	render_kab()

## süzgeç adları sayısıyla birlikte tam görünsün: sığmayan varsa hepsi birlikte küçülür
func _halk_sekme() -> void:
	var boy := 14
	for b: Button in halk_fb.values():
		var f := b.get_theme_font("font")
		while boy > 10 and b.size.x > 20.0 and f.get_string_size(tr(b.text), HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x > b.size.x - 7.0:
			boy -= 1
	for b: Button in halk_fb.values():
		if b.get_theme_font_size("font_size") != boy:
			b.add_theme_font_size_override("font_size", boy)

func _adlar(a: Array) -> String:
	return ", ".join(a) if a.size() <= 8 else "%s ve %d kişi daha" % [", ".join(a.slice(0, 7)), a.size() - 7]

func _halk_build() -> void:
	var box: VBoxContainer = kab_boxes["halk"]
	halk_sum = Label.new()
	halk_sum.add_theme_font_size_override("font_size", 14)
	halk_sum.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(halk_sum)
	var fr := HBoxContainer.new()
	fr.add_theme_constant_override("separation", 4)
	box.add_child(fr)
	for e in HALK_AD.keys().map(func(q): return [q, HALK_AD[q]]):
		var b := _button(e[1])
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(0, 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 14)
		Stil.giydir(b, "sekme", [3, 5, 3, 7])
		b.clip_text = true
		b.resized.connect(_halk_sekme)   # "Hepsi 111" dar yerde "Hepsi 11" görünmesin
		var k: String = e[0]
		b.pressed.connect(func():
			halk_f = k
			halk_key = ""
			render_halk())
		fr.add_child(b)
		halk_fb[k] = b
	halk_bos = Stil.yazi("Bu grupta kimse yok.", 14, Color(INK, 0.7))
	box.add_child(halk_bos)
	halk_list = GridContainer.new()
	halk_list.columns = 2
	halk_list.add_theme_constant_override("h_separation", 5)
	halk_list.add_theme_constant_override("v_separation", 5)
	box.add_child(halk_list)

func render_halk() -> void:
	if halk_list == null or g == null:
		return
	var kids := 0
	var old := 0
	var f := 0
	var sick := 0
	for v in g.vil:
		if v.child:
			kids += 1
		elif v.age >= Game.OLD_AGE:
			old += 1
		if v.get("sx", "m") == "f":
			f += 1
		if v.sick:
			sick += 1
	var n: int = g.vil.size()
	halk_sum.text = "%d kişi · kulübelerde %d yer · %d kadın, %d erkek" % [n, g.cap(), f, n - f]
	var say := {"hepsi": n, "cocuk": kids, "yetiskin": n - kids - old, "yasli": old, "hasta": sick}
	for k in halk_fb:
		halk_fb[k].text = "%s %d" % [HALK_AD[k], say[k]]
		halk_fb[k].size_flags_stretch_ratio = tr(halk_fb[k].text).length() + 3.0   # "Yetişkin 109" kesilmesin
	_halk_sekme()
	for k in halk_fb:
		halk_fb[k].button_pressed = k == halk_f
	var list := g.vil.filter(func(v):
		match halk_f:
			"cocuk": return v.child
			"yetiskin": return not v.child and v.age < Game.OLD_AGE
			"yasli": return v.age >= Game.OLD_AGE
			"hasta": return v.sick
		return true)
	list.sort_custom(func(a, b): return a.age > b.age)
	var key := halk_f + "|"
	for v in list:
		key += "%d%s%d%d%d%s," % [v.id, v.role, int(v.age), int(v.hap / 20), (1 if v.sick else 0) + (2 if v.get("cold", false) else 0), v.get("cr", "")]
	key += str(g.chief)
	if key == halk_key:
		return
	halk_key = key
	halk_bos.visible = list.is_empty()
	while halk_p.size() < list.size():
		halk_p.append(_halk_satir())
	for i in halk_p.size():
		var r: Dictionary = halk_p[i]
		r.b.visible = i < list.size()
		if i >= list.size():
			continue
		var v: Dictionary = list[i]
		r.v = v
		r.yuz.v = v
		r.yuz.queue_redraw()
		r.ad.text = v.name
		Stil.sig_ayar(r.ad)
		r.ad.add_theme_color_override("font_color", FIRE if int(v.id) == g.chief else INK)
		var alt: String = "Reis · " if int(v.id) == g.chief else ""
		if alt != "" and TranslationServer.get_locale() != "tr":   # öteki dillerde sözler uzun: reisin işi kartında yazar
			alt += "%d yaş" % Game.Kisi.yas(v)
		else:
			alt += "bebek" if v.child and Game.Kisi.yas(v) < 1 else "%d yaş · %s" % [Game.Kisi.yas(v), "çocuk" if v.child else _rn(v.role)]
		if v.sick:   # sığsın diye: öteki dillerde hastanın, Türkçede hasta reisin işi yalnız kartında yazar
			if TranslationServer.get_locale() != "tr":
				alt = "%d yaş · hasta" % Game.Kisi.yas(v)
			elif int(v.id) == g.chief:
				alt = "Reis · %d yaş · hasta" % Game.Kisi.yas(v)
			else:
				alt += " · hasta"
		r.alt.text = alt
		Stil.sig_ayar(r.alt)
		r.alt.add_theme_color_override("font_color", Color("ffab8c") if v.sick else Color(INK, 0.72))
		r.hap.o = v.hap / 100.0
		r.hap.renk = Color("e5664a") if v.hap < 35 else (FIRE if v.hap < 65 else Color("8fc653"))
		r.hap.queue_redraw()
		# sağda tek simge: en önemli durum
		var im := ""
		if v.sick:
			im = "im_hasta"
		elif v.get("cr", "") != "":
			im = "im_bulut"
		elif v.get("cold", false):
			im = "im_usume"
		elif int(v.get("insp", -1)) == g.day:
			im = "im_ilham"
		elif int(v.id) == g.chief:
			im = "im_tac"
		elif v.get("ti", "") != "":
			im = "im_rozet"
		r.im.ad = im

func _halk_satir() -> Dictionary:
	var r := {"v": {}}
	var b := _button("")
	b.custom_minimum_size = Vector2(0, 48)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_stylebox_override("normal", Stil.satir())
	b.add_theme_stylebox_override("hover", Stil.satir([8, 5, 8, 5], null, true))
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 6
	h.offset_right = -6
	h.add_theme_constant_override("separation", 7)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	r.yuz = Stil.yuz(self, {}, 38)
	h.add_child(r.yuz)
	var w := VBoxContainer.new()
	w.add_theme_constant_override("separation", -2)
	w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(w)
	r.ad = Stil.yazi("", 15)
	r.alt = Stil.yazi("", 13)
	for l in [r.ad, r.alt]:
		if TranslationServer.get_locale() != "tr":
			l.set_meta("en_az", 9)
		w.add_child(Stil.sigdir(l, 15 if l == r.ad else 13))
	var ara := Control.new()
	ara.custom_minimum_size = Vector2(0, 4)
	ara.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_child(ara)
	r.hap = Stil.cubuk(0.5, FIRE, 40, 5)
	r.hap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w.add_child(r.hap)
	r.im = Stil.resim(self, "", 20)
	h.add_child(r.im)
	b.pressed.connect(func():
		var vv: Dictionary = r.v
		open_sheet(null)
		main.view.sel = vv
		main.jump_to(vv.x, vv.y))
	r.b = b
	halk_list.add_child(b)
	return r

func _kab_show(k: String) -> void:
	kab_tab = k
	if k == "halk":
		halk_key = ""
		render_halk()
	for t in kab_boxes:
		kab_boxes[t].visible = t == k
		kab_tbtns[t].button_pressed = t == k
	var sc: ScrollContainer = kab_sheet.get_meta("body").get_parent()
	sc.scroll_vertical = 0

func modal_open() -> bool:
	return (tamp != null and tamp.kutu.visible) or (dilp != null and dilp.kutu.visible) or (onay_box != null and onay_box.visible) or (ilk_box != null and ilk_box.visible) or (yol_box != null and yol_box.visible) or (oyk != null and (oyk.kutu.visible or (oyk.ad_kutu != null and oyk.ad_kutu.visible))) or (depo_box != null and depo_box.visible) or (hak_box != null and hak_box.visible) or (sef_box != null and sef_box.visible) or (nasil_box != null and nasil_box.visible) or (sinav_box != null and sinav_box.visible) or (tree != null and tree.visible) or acilis_acik() or (age_box != null and age_box.visible) or (ev_box != null and (ev_box.visible or back_box.visible or win_box.visible)) or (newg != null and newg.visible) or (menu_box != null and (menu_box.visible or slot_box.visible or bak_box.visible or cfg_box.visible or stat_box.visible or vlog_box.visible))

var back_speed := Game.HIZLI
func show_back(_head: String) -> void:
	if g.event != null or acilis_acik():
		return   # bekleyen olay penceresi açılacak ya da açılış ekranı zaten özetliyor; iki pencere üst üste binmesin
	if g.speed > 0:
		back_speed = g.speed
	g.speed = 0
	_sync_speed()
	var fc := g.forecast()
	var rows := []   # selam penceresinin başlığında zaten var
	rows.append("Gün %d · %s · %s" % [g.day + 1, Game.SEASONS[g.season()], ("kışa %d gün" % fc.to_winter) if fc.s < 3 else ("bahara %d gün" % fc.winter_left)])
	rows.append("%d köylü · yiyecek %d gün yeter · tehlike: %s" % [g.vil.size(), fc.food_days, g.threat_word()])
	if g.scen != "" and not g.won:
		var pr := g.scen_goal()
		rows.append("Senaryo hedefi: %s (%d/%d)" % [g.goal_text(), pr[0], pr[1]])
	else:
		var gl := goal_lines()
		if not gl.is_empty():
			rows.append("Hedefler:")
			rows.append_array(gl)
	# son olaylar: beceri artışı gibi önemsizler atlanır (yalnız onlar varsa bölüm hiç yazılmaz)
	var imp := g.elog.filter(func(e): return e.get("w", false) or not MINOR.any(func(m): return m in str(e.m)))
	if not imp.is_empty():
		rows.append("Son olaylar:")
		for e in imp.slice(-3 if get_viewport().get_visible_rect().size.y > 380.0 and yazi_boy.kat <= 0 else -2):
			rows.append("· Gün %d: %s" % [e.d + 1, e.m])
	back_lbl.text = "\n".join(rows)
	back_box.visible = true

var ev_tcol = null

const EV_LOCK := 0.6   # kart açılınca seçeneklerin kapalı kaldığı süre (sn)

func render_event() -> void:
	if g.event == null:
		ev_box.visible = false
		ev_shown = null
		return
	if ev_shown == g.event:
		return
	ev_shown = g.event
	if ev_tcol == null:
		ev_tcol = ev_t.get_theme_color("font_color")
	ev_t.text = ("Büyük olay · " + g.event.t) if g.event.get("big", false) else g.event.t
	ev_t.add_theme_color_override("font_color", Color("ffae5c") if g.event.get("big", false) else ev_tcol)
	ev_d.text = g.event.d
	ev_art.olay(str(g.event.get("sc", g.event.get("id", ""))))
	ev_alt.visible = g.event.has("alt")
	ev_alt.text = str(g.event.get("alt", ""))
	for c in ev_opts.get_children():
		ev_opts.remove_child(c)
		c.queue_free()
	var bs: Array = []
	for k in g.event.o.size():
		var b := _button(g.event.o[k])
		b.custom_minimum_size = Vector2(0, 44)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # uzun seçenek pencereyi genişletmesin
		var kk: int = k
		b.pressed.connect(func():
			var im: bool = str(g.event.id) == "imece_ilk" and kk == 0 if g.event != null else false
			g.resolve_event(kk)
			render_event()
			render_jobs()
			if im:
				open_kab_tab("imece"))   # ilk tanışma kartı: sekmeyi açar
		# kart açıldığı anda haritaya yapılan dokunuş seçenek sayılmasın: kısa bir süre kapalı
		b.disabled = true
		bs.append(b)
		ev_opts.add_child(b)
	ev_box.visible = true
	get_tree().create_timer(EV_LOCK, true, false, true).timeout.connect(func():
		for b in bs:
			if is_instance_valid(b):
				b.disabled = false)

func render_win() -> void:
	if not (g.won or g.lost) or g.stats.get("ack", 0) == 1 or win_box.visible:
		return
	win_art.ad = "zafer" if g.won else "son"
	win_t.text = "Kabilenin mirası" if g.scen == "" else ("%s kazanıldı!" % Game.SCEN[g.scen].name if g.won else "Süre doldu: %s" % Game.SCEN[g.scen].name)
	var st := g.stats
	win_lbl.text = "\n".join([
		"Köy %d gün yaşadı (%d. yıl) · %s" % [g.day + 1, g.day / (Game.SDAYS * 4) + 1, Game.DIFFN[g.diff]],   # üst çubuktaki "Gün" ile aynı sayı
		"Nüfus %d (en çok %d) · %s" % [g.vil.size(), maxi(int(st.get("maxpop", 0)), g.vil.size()), Game.AGES[g.age]],
		"%d hedef · %d buluş · %d büyük av · %d kültür%s" % [g.goals_done.size(), g.tech.size(), st.get("big", 0), int(g.cult), (" (kültür zaferi)" if st.get("cwin", 0) == 1 else "") + (" (birlik zaferi)" if int(st.get("uwin", 0)) == 1 else "")],
		"%d akın püskürtüldü · %d takas · %d göçmen · %d kayıp" % [st.get("raids", 0), st.get("trades", 0), st.get("imm", 0), st.get("deaths", 0)],
		("Destan başladı: %d büyük iş seni bekliyor. Her biri şan getirir ve kabilenin unvanını yükseltir. Hepsi Kabile › Durum'da." % Game.EPIC.size()) if g.epic_on() else "İstersen bu köyle oynamaya devam edebilirsin.",
	])
	if g.scen == "kosu":
		win_lbl.text += "\nMiras puanı: +%d (toplam %d). Yeni koşuda avantaj alabilirsin." % [g.legacy_gain(), main.meta.legacy + (0 if g.stats.get("legacy", -1) >= 0 else g.legacy_gain())]
	elif g.scen == "gunluk" and g.won:
		win_lbl.text += "\nBugünün hedefi %d günde tamamlandı. En iyin: %d gün." % [g.day + 1, int(main.meta.daily.get(g.daily_key, g.day + 1))]
	win_box.visible = true

func open_trade() -> void:
	main.set_mode("")
	if g.trader == null:
		show_toast("Şu an tüccar yok.", false)
		return
	if not trade_sheet.visible:
		open_sheet(trade_sheet)
	render_trade()

var trade_key := ""
var trade_ui := []   # teklif kartlarının değişen parçaları
func render_trade() -> void:
	# yalnız teklifler ya da stok değişince yeniden kur (düğme basılırken silinmesin)
	# satırlar yalnız teklif değişince kurulur; stok yazısı ve düğmenin açıklığı yerinde güncellenir
	var tk := ""
	if g.trader != null:
		# malların kendisi de: kalan günü ve teklif sayısı aynı olan sonraki tüccarda eskisinin malları görünmesin
		tk = "%d|%s" % [g.trader.until - g.day, g.trader.offers.map(func(o): return [o.give, o.gn, o.get, o.gt])]
	if tk == trade_key and trade_rows.get_child_count() == 1 + (g.trader.offers.size() if g.trader != null else 0):
		if g.trader != null:
			_trade_sync()
		return
	trade_key = tk
	for c in trade_rows.get_children():
		trade_rows.remove_child(c)
		c.queue_free()
	if g.trader == null:
		return
	trade_ui = []
	trade_rows.add_child(Stil.yazi("%d gün daha kalacak. Bakır cevheri ve yeni tohumlar burada." % maxi(1, g.trader.until - g.day), 14, Color(INK, 0.75), true))
	for k in g.trader.offers.size():
		var o: Dictionary = g.trader.offers[k]
		var kt := Stil.kutu([10, 5, 6, 5], null, true)
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 6)
		kt.add_child(r)
		var ver := _mal(o.give, o.gn)
		r.add_child(ver)
		r.add_child(Stil.simge("ok", 24, FIRE))
		r.add_child(_mal(o.get, o.gt))
		var b := _button("Takas")
		Stil.giydir(b, "ana")
		b.custom_minimum_size = Vector2(84, 44)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var kk: int = k
		b.pressed.connect(func(): if g.trade(kk): render_trade())   # stok yazısı yerinde güncellenir
		r.add_child(b)
		trade_rows.add_child(kt)
		trade_ui.append([ver.get_meta("alt"), b, r.get_child(2).get_meta("alt")])
	_trade_sync()

## takas kartında bir mal: büyük simge, miktar ve ad, altında küçük yazı
func _mal(res: String, n: int) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", 7)
	h.add_child(Stil.resim(self, Stil.KAYNAK.get(res, ""), 36))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	var a := Stil.yazi("%d %s" % [n, Game.RESN[res].trim_suffix(" tohumu")], 15)
	v.add_child(Stil.sigdir(a, 15))
	var b := Stil.sigdir(Stil.yazi("", 13, Color(INK, 0.7)), 13)
	v.add_child(b)
	h.set_meta("alt", b)
	return h

func _trade_sync() -> void:
	for k in mini(trade_ui.size(), g.trader.offers.size()):
		var o: Dictionary = g.trader.offers[k]
		var sende := int(g.eldeki(o.give))
		trade_ui[k][0].text = "sende %d" % sende
		trade_ui[k][0].add_theme_color_override("font_color", Color("ffab8c") if sende < int(o.gn) else Color(INK, 0.7))
		trade_ui[k][2].text = ("tohum · " if o.get.begins_with("to_") else "") + ("%d kez kaldı" % o.left if o.left > 0 else "tükendi")
		for q in [0, 2]:
			Stil.sig_ayar(trade_ui[k][q])
		trade_ui[k][1].disabled = not g.can_trade(o)

func edge_hit(p: Vector2):
	if not edges.is_visible_in_tree() or main.view.cizim():
		return null   # oklar gizliyken eski dokunma alanları çalışmasın
	return edges.hit(p)


class Edges extends Control:
	var ui
	var hits := []

	func _process(dt: float) -> void:
		ui.haber_tik(dt)
		queue_redraw()

	func hit(p: Vector2):
		for h in hits:
			if p.distance_to(h[0]) < 22:
				return h[1]
		return null

	var us := 0
	func _draw() -> void:
		if ui.main.view.cizim():
			return   # tarla çizerken köşe tutamaklarının üstüne binmesin
		var t0 := Time.get_ticks_usec()
		_d()
		us = Time.get_ticks_usec() - t0

	func _d() -> void:
		hits = []
		var g: Game = ui.g
		if g == null or g.vil.is_empty() or ui.modal_open():
			return
		var items := []
		for arr in [g.wolves, g.bears, g.raiders]:
			var act: Array = arr.filter(func(w): return not w.leave)
			if act.is_empty():
				continue
			var c := Vector2.ZERO
			for w in act:
				c += Vector2(w.x, w.y)
			items.append([c / act.size(), Color("e5481d"), "!"])
		if g.trader != null:
			items.append([Vector2(g.trader.x, g.trader.y), Color("e0b23a"), "T"])
		if g.saga.ph == "is" and g.saga.site != null and g.saga.tk.get("t", "") == "yer":
			items.append([Vector2(g.saga.site.i + 0.5, g.saga.site.j + 0.5), Color("c79bff"), "H"])
		var sick: Array = g.vil.filter(func(v): return v.sick)
		if not sick.is_empty():
			items.append([Vector2(sick[0].x, sick[0].y), Color("6fcf4a"), "+"])
		var xf := get_viewport().get_canvas_transform()
		var sz := size
		var ust := UST + 34.0
		var inner := Rect2(Vector2(32, ust), sz - Vector2(64, ust + 32.0))   # ekranın kenarı: ortada duran ok yön göstermiyordu
		var font := get_theme_default_font()
		# açık kart ve paneller: ok onların üstüne çizilmez (çarpı düğmesini ve yazıyı örtüyordu)
		var block := []
		for pn in [ui.card, ui.build_sheet, ui.jobs_sheet, ui.tech_sheet, ui.kab_sheet, ui.trade_sheet]:
			if pn != null and pn.is_visible_in_tree():
				block.append(Rect2(pn.global_position - global_position, pn.size).grow(18))
		# küçük harita ve bildirimler: işaret onların sağına kayar
		var yana := []
		for pn in [ui.mini, ui.hint, ui.guide, ui.ipu_box, ui.gorev] + ui.toasts.get_children():
			if pn != null and pn.is_visible_in_tree():
				yana.append(Rect2(pn.global_position - global_position, pn.size).grow(29))   # okun ucu da sığsın
		var alta := []   # alttaki düğmeler: işaret üstlerine çıkar
		for pn in [ui.mainrow, ui.alarm_btn]:
			if pn != null and pn.is_visible_in_tree():
				alta.append(Rect2(pn.global_position - global_position, pn.size).grow_individual(26, 34, 26, 40))
		for it in items:
			var sp: Vector2 = xf * Game.iso(it[0].x, it[0].y)
			if Rect2(Vector2.ZERO, sz).grow(-10).has_point(sp):
				continue
			var c := sz / 2
			var d := (sp - c)
			var t := 1.0
			if d.x != 0:
				t = minf(t, absf((inner.size.x / 2) / d.x))
			if d.y != 0:
				t = minf(t, absf((inner.size.y / 2) / d.y))
			var pos := inner.get_center() + d * t
			for h in hits:
				if pos.distance_to(h[0]) < 34:
					pos += Vector2(0, 36) if absf(d.x) * inner.size.y > absf(d.y) * inner.size.x else Vector2(36, 0)
			for r in yana:
				if r.has_point(pos):
					pos = Vector2(r.end.x + 1.0, pos.y) if r.position.x < 60.0 else Vector2(pos.x, r.end.y + 1.0)
			for r in alta:
				if r.has_point(pos):
					pos.y = r.position.y - 1.0
			# kaydırma iki işareti üst üste getirdiyse yana diz
			for q in hits.size():
				for h in hits:
					if pos.distance_to(h[0]) < 34:
						pos.x = h[0].x + 36.0
			if d.length() < 1.0 or block.any(func(r): return r.has_point(pos)):
				continue   # yönsüz ok bozuk üçgen olur; panelin üstündeki ok çizilmez
			var dir := d.normalized()
			var tip := pos + dir * 22
			var side := Vector2(-dir.y, dir.x) * 7
			# damla biçimi: uç daireye teğet birleşir
			var kop := Color(0.12, 0.08, 0.05)
			var dis := PackedVector2Array([tip + dir * 3.5, pos + dir * 7.0 + side * 1.9, pos + dir * 7.0 - side * 1.9])
			draw_colored_polygon(dis, kop)
			dis.append(dis[0])
			draw_polyline(dis, kop, 1.0, true)
			draw_circle(pos, 15, kop, true, -1.0, true)
			draw_colored_polygon(PackedVector2Array([tip - dir * 0.5, pos + dir * 6.5 + side * 1.5, pos + dir * 6.5 - side * 1.5]), it[1])
			draw_circle(pos, 12.5, it[1], true, -1.0, true)
			var im: String = {"T": "ic_pot", "+": "im_hasta", "H": "ik_hikaye"}.get(it[2], "")
			var vw = ui.main.view
			if im != "" and vw != null and vw.SP.has(im):
				draw_circle(pos, 10.5, Color(0.16, 0.11, 0.07), true, -1.0, true)
				var s: Array = vw.SP[im]
				var zk := 16.0 / maxf(s[2], s[3])
				draw_texture_rect_region(vw.sheet_of(im), Rect2(pos - Vector2(s[2], s[3]) * zk * 0.5, Vector2(s[2], s[3]) * zk), Rect2(s[0], s[1], s[2], s[3]))
			else:
				draw_string(font, pos + Vector2(-5, 6), it[2], HORIZONTAL_ALIGNMENT_CENTER, 10, 16, Color(0.1, 0.06, 0.03))
			hits.append([pos, it[0]])


# ---------------- menü, kayıt yuvaları, ayarlar, istatistik ----------------
var menu_box: PanelContainer
var slot_box: PanelContainer
var bak_box: PanelContainer

func backup_result(err: String) -> void:
	if err != "":
		onay("Geri yüklenemedi", err, "Tamam", Callable(), "")
		return
	bak_box.visible = false
	var kotu: bool = main.geri_rapor.any(func(r): return r[1])
	onay("Yedeğin bir kısmı geldi" if kotu else "Yedek geri yüklendi", "\n".join(main.geri_rapor.map(func(r): return r[0])) if not main.geri_rapor.is_empty() else "Ayarlar ve başarımlar geldi; yedekte köy yoktu.", "Tamam", Callable(), "")

# ---------------- onay penceresi ----------------
var onay_box: PanelContainer
var onay_m: Array
var onay_e: Button
var onay_h: Button
var onay_f := Callable()

## soru ya da sonuç: evet'e basınca f çağrılır; hayir boşsa tek düğme kalır
func onay(baslik: String, metin: String, evet: String, f: Callable, hayir := "Vazgeç") -> void:
	if onay_box == null:
		onay_m = _modal(440)
		onay_box = onay_m[0]
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		onay_m[1].add_child(h)
		onay_h = _mbtn(h, "", func(): onay_box.visible = false)
		onay_e = _mbtn(h, "", func():
			onay_box.visible = false
			if onay_f.is_valid():
				onay_f.call(), "", "ana")
		newg.get_parent().add_child(onay_box)
	onay_m[2].text = baslik
	onay_m[3].text = metin
	onay_e.text = evet
	onay_h.text = hayir
	onay_h.visible = hayir != ""
	onay_f = f
	onay_box.visible = true
	ustte(onay_box)

## şimdiki köy saklanamadı: oyuncu bilerek vazgeçmedikçe hiçbir şey silinmez
func sakla_sor(f: Callable) -> void:
	onay("Şimdiki köyün saklanamadı", "%s · gün %d · %d kişi\nTelefonda boş yer kalmamış olabilir. Sürdürürsen bu köy bir daha açılamaz." % [g.kabile(), g.day + 1, g.vil.size()], "Yine de sürdür", f)

## f(onaylı) → yüklendi mi. Şimdiki köy saklanamıyorsa önce sorar
func _yukle_dene(f: Callable, haber: String) -> void:
	var bitti := func():
		slot_box.visible = false
		if acilis_acik():
			acilis.kapat(1)
		show_toast(haber, false)
	if f.call(false):
		bitti.call()
	elif main.saklanmadi:
		sakla_sor(func():
			if f.call(true):
				bitti.call()
			else:
				show_toast("Bu kayıt açılamadı.", true))
	else:
		show_toast("Bu kayıt açılamadı.", true)
		render_slots.call_deferred()
var slot_rows: VBoxContainer
var slot_not: Label
var cfg_box: PanelContainer
var cfg_rows: GridContainer
var stat_box: PanelContainer
var vlog_box: PanelContainer
var alarm_btn: Button
var vlog_t: Label
var vlog_lbl: Label
var stat_lbl2: Label
var stat_graph: Graph

func _mbtn(parent: Control, t: String, f: Callable, simge := "", tur := "") -> Button:
	var b := _button(t)
	b.custom_minimum_size = Vector2(0, 46)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if tur != "":
		Stil.giydir(b, tur)
	if simge != "":
		Stil.simgeli(b, simge)
	b.pressed.connect(f)
	parent.add_child(b)
	return b

func _ready_d(root: Control) -> void:
	var m := _modal(420)
	menu_box = m[0]
	m[2].text = "Menü"
	m[3].visible = false
	# telefonda (390 px) 7 düğme alt alta sığmıyordu: "Devam et" boydan boya, ötekiler iki sütun
	_mbtn(m[1], "Devam et", func(): menu_box.visible = false, "", "ana")
	var mv := GridContainer.new()
	mv.columns = 2
	mv.add_theme_constant_override("h_separation", 6)
	mv.add_theme_constant_override("v_separation", 6)
	m[1].add_child(mv)
	_mbtn(mv, "Yeni kabile", func(): menu_box.visible = false; open_newg(), "yeni")
	_mbtn(mv, "Kayıtlar", func(): menu_box.visible = false; render_slots(); slot_box.visible = true, "kayit")
	_mbtn(mv, "Yedekleme", func(): menu_box.visible = false; bak_box.visible = true, "yedek")
	_mbtn(mv, "İstatistik", func(): menu_box.visible = false; render_stats(); stat_box.visible = true, "grafik")
	_mbtn(mv, "Nasıl yapılır", func(): menu_box.visible = false; show_nasil(), "bilgi")
	_mbtn(mv, "Ayarlar", func(): menu_box.visible = false; render_cfg(); cfg_box.visible = true, "ayar")
	_mbtn(mv, "Fotoğraf kipi", func(): menu_box.visible = false; main.photo_mode(true), "foto")
	_mbtn(mv, "Köy kartı", func(): menu_box.visible = false; main.koy_karti(), "kart")
	tam_b = _mbtn(m[1], "Tam sürüm", func(): menu_box.visible = false; show_tam(), "", "ana")
	tam_b.visible = false
	_mbtn(m[1], "Hakkında", func(): menu_box.visible = false; show_hakkinda(), "kisi")
	root.add_child(menu_box)
	# kayıt yuvaları
	m = _modal(460)
	slot_box = m[0]
	slot_not = m[3]
	_modal_kapat(m[2], func(): slot_box.visible = false)
	m[2].text = "Kayıtlar"
	slot_rows = VBoxContainer.new()
	slot_rows.add_theme_constant_override("separation", 6)
	m[1].add_child(slot_rows)
	root.add_child(slot_box)
	# yedek
	m = _modal(460)
	bak_box = m[0]
	m[2].text = "Yedekle / geri yükle"
	_modal_kapat(m[2], func(): bak_box.visible = false)
	m[3].text = "Uygulamayı silersen kayıtlar da silinir. Ara sıra yedek al: köyün, yuvaların, miras puanın ve başarımların tek bir koda sığar; panoya kopyalanır ve İndirilenler klasörüne yazılır. Tarayıcıdaki köyünü buraya taşımak için orada yedek al, kodu kopyala, burada \"Panodaki koddan geri yükle\"ye bas." if OS.has_feature("android") else "Telefon tarayıcısı uzun süre girilmeyen sitelerin kayıtlarını silebilir. Ara sıra yedek al: köyün, yuvaların, miras puanın ve başarımların tek bir dosyaya iner, aynı kod panoya da kopyalanır. Başka telefona geçerken de işe yarar."
	m[3].text += " Geçmiş mevsimler de girer; köyün çok büyükse onlar yalnız dosyada olur."
	_mbtn(m[1], "Yedek al (dosya indir)", func(): main.backup_export())
	_mbtn(m[1], "Dosyadan geri yükle", func(): main.backup_from_file())
	_mbtn(m[1], "Panodaki koddan geri yükle", func(): main.backup_from_clip())
	root.add_child(bak_box)
	# ayarlar
	m = _modal(560)
	cfg_box = m[0]
	m[2].text = "Ayarlar"
	_modal_kapat(m[2], func(): cfg_box.visible = false)
	m[3].visible = false
	cfg_rows = GridContainer.new()
	cfg_rows.columns = 2
	cfg_rows.add_theme_constant_override("h_separation", 7)
	cfg_rows.add_theme_constant_override("v_separation", 6)
	m[1].add_child(cfg_rows)
	root.add_child(cfg_box)
	# istatistik
	m = _modal(520)
	stat_box = m[0]
	m[2].text = "İstatistik"
	_modal_kapat(m[2], func(): stat_box.visible = false)
	stat_lbl2 = m[3]
	stat_lbl2.add_theme_font_size_override("font_size", 14)
	stat_graph = Graph.new()
	stat_graph.custom_minimum_size = Vector2(500, 150)
	m[1].add_child(stat_graph)
	m[1].move_child(stat_graph, 1)
	root.add_child(stat_box)
	m = _modal(480)
	vlog_box = m[0]
	vlog_t = m[2]
	m[3].visible = false
	var vsc := ScrollContainer.new()
	vsc.custom_minimum_size = Vector2(480, 210)
	vsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vlog_lbl = Label.new()
	vlog_lbl.add_theme_font_size_override("font_size", 14)
	vlog_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vlog_lbl.custom_minimum_size = Vector2(460, 0)
	vsc.add_child(vlog_lbl)
	m[1].add_child(vsc)
	var vr := HBoxContainer.new()
	vr.add_theme_constant_override("separation", 6)
	m[1].add_child(vr)
	_mbtn(vr, "Adını değiştir", func(): kisi_adi(vlog_v))
	_mbtn(vr, "Kapat", func(): vlog_box.visible = false)
	root.add_child(vlog_box)
	alarm_btn = _button("Silah başı!")
	Stil.giydir(alarm_btn, "tehlike")
	alarm_btn.add_theme_font_size_override("font_size", 15)
	# sağda, ana düğme sırasının üstünde (soldaki bilgi kartının üstüne binmesin)
	alarm_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	alarm_btn.offset_left = -190
	alarm_btn.offset_right = -12
	alarm_btn.offset_top = -130
	alarm_btn.offset_bottom = -82   # altındaki düğmelerin sayı rozetlerini örtmesin
	alarm_btn.visible = false
	alarm_btn.pressed.connect(func():
		g.alarm = not g.alarm
		show_toast("Herkes silah başına! İş durdu, köylüler savaşıyor." if g.alarm else "Köylüler işlerine döndü; yalnızca avcılar savaşıyor.", g.alarm))
	root.add_child(alarm_btn)
	for b in [menu_box, slot_box, bak_box, cfg_box, stat_box, vlog_box]:
		root.move_child(b, root.get_child_count() - 1)
	root.move_child(newg, root.get_child_count() - 1)
	root.move_child(turn, root.get_child_count() - 1)
	edges.visible = main.cfg.edges

## Android'de telefonun geri tuşu: en üstteki pencereyi ya da paneli kapatır; kapatacak bir şey yoksa false
func geri() -> bool:
	if ev_box != null and (ev_box.visible or win_box.visible):
		return true   # karar bekleyen kart geri tuşuyla geçilmez
	if newg != null and newg.visible:
		newg.visible = g.over   # kabile dağıldıysa yeni oyun penceresi kalır
		return true
	if tamp != null and tamp.kutu.visible and main.kilitli():
		return false
	for p in [tamp.kutu if tamp != null else null, dilp.kutu if dilp != null else null, onay_box, ilk_box, yol_box, oyk.ad_kutu if oyk != null else null, oyk.kutu if oyk != null else null, hak_box, sef_box, nasil_box, sinav_box, depo_box, age_box, slot_box, bak_box, cfg_box, stat_box, vlog_box, back_box, menu_box]:
		if p != null and p.visible:
			if p == back_box:
				g.speed = back_speed
				_sync_speed()
			p.visible = false
			return true
	if acilis_acik():
		return false
	if tree != null and tree.visible:
		tree.close()
		return true
	if any_sheet():
		open_sheet(null)
		return true
	if main.view.mode != "" or main.view.sel != null:
		main.set_mode("")
		main.view.sel = null
		return true
	return false

func open_menu() -> void:
	main.set_mode("")
	open_sheet(null)
	back_box.visible = false
	menu_box.visible = not menu_box.visible

var vlog_v := {}
func render_vlog(v: Dictionary) -> void:
	vlog_v = v
	vlog_t.text = "%s%s%s" % [v.name, " · Reis" if int(v.id) == g.chief else "", (" · " + Game.TITLES[v.ti]) if v.get("ti", "") != "" else ""]
	var ls: Array = []
	var head := "bebek" if v.child and Game.Kisi.yas(v) < 1 else "%s · %d yaşında%s" % ["çocuk" if v.child else _rn(v.role), Game.Kisi.yas(v), " · yaşlı" if v.age >= Game.OLD_AGE else ""]
	if v.get("tr", "") != "":
		head += " · %s (%s)" % [Game.TRAITS[v.tr].n, Game.TRAITS[v.tr].d]
	ls.append(head)
	# aile
	var fam := []
	var mt = g.mate_of(v)
	if mt != null:
		fam.append("eşi %s" % mt.name)
	for pid in v.get("pa", []):
		var pp = g.vil_by_id(int(pid))
		if pp != null:
			fam.append("%s %s" % ["annesi" if pp.sx == "f" else "babası", pp.name])
	var ks: Array = g.kids_of(v).map(func(o): return o.name)
	if not ks.is_empty():
		fam.append("çocukları " + ", ".join(ks))
	ls.append("Ailesi: %s" % (", ".join(fam) if not fam.is_empty() else "yok"))
	if not v.child:
		var cr: String = v.get("cr", "")
		ls.append("İç dünyası: %s%s" % [g.stress_word(v), (" · kriz: " + Game.CRISIS[cr].d.to_lower()) if cr != "" else ""])
		if v.get("dr", "") != "":
			ls.append("Hayali: %s" % Game.DREAMS[v.dr].to_lower())
	var mm: Array = v.get("mem", []).filter(func(m): return int(m[2]) >= g.day)
	if not mm.is_empty():
		mm.sort_custom(func(a, b): return absi(int(a[1])) > absi(int(b[1])))
		ls.append("Aklından geçenler: " + ", ".join(mm.map(func(m): return "%s (%s%d)" % [m[3], "+" if int(m[1]) > 0 else "", int(m[1])])))
	var fs: Array = g.friends_of(v).map(func(o): return o.name)
	var rs: Array = g.rivals_of(v).map(func(o): return o.name)
	ls.append("Dostları: %s" % _adlar(fs) if not fs.is_empty() else "Dostları: henüz yok")
	if not rs.is_empty():
		ls.append("Küs olduğu: %s (yakınında çalışınca işi yavaşlar)" % _adlar(rs))
	if v.get("sf", 1.0) > 1.0:
		ls.append("Şu an bir dostunun yanında çalışıyor: işi %10 hızlı.")
	ls.append("")
	var lg: Array = v.get("log", [])
	if lg.is_empty():
		ls.append("Günlüğü henüz boş.")
	for k in range(lg.size() - 1, -1, -1):
		ls.append("Gün %d: %s" % [lg[k][0] + 1, lg[k][1]])
	vlog_lbl.text = "\n".join(ls)

func render_slots() -> void:
	for c in slot_rows.get_children():
		slot_rows.remove_child(c)
		c.queue_free()
	slot_not.text = "Deneme: burada ilerleme kaydedilmez." if main.demo else "Köyün kendiliğinden kaydedilir. Yuvalar ayrı köyler içindir."
	if main.demo:
		var var_mi: bool = main.Kayit.var_mi(main.SAVE)
		_mbtn(slot_rows, "Kayıtlı köyüme dön" if var_mi else "Kayıtlı yeni oyun başlat", func():
			slot_box.visible = false
			if acilis_acik():
				acilis.kapat(1)
			main.demodan_don.call_deferred(), "kayit", "ana")
	for k in range(1, 4):
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 6)
		var no := Stil.yazi(str(k), 20, FIRE)
		no.custom_minimum_size = Vector2(20, 0)
		r.add_child(no)
		var l := Label.new()
		l.text = main.slot_info(k)
		l.add_theme_font_size_override("font_size", 14)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(l)
		var kk := k
		var sb := _button("Kaydet")
		sb.custom_minimum_size = Vector2(76, 44)
		sb.pressed.connect(func(): _yuvaya(kk))
		sb.visible = not main.demo and not main.baslamadi()   # açık harita da, daha seçilmemiş köy de kaydedilmez
		r.add_child(sb)
		var lb := _button("Yükle")
		lb.custom_minimum_size = Vector2(70, 44)
		lb.disabled = main.slot_info(k) == "Boş"
		lb.pressed.connect(func(): _yukle_dene(func(o): return main.slot_load(kk, o), "%d. yuva yüklendi." % kk))
		r.add_child(lb)
		var sk := Stil.kutu([10, 4, 6, 4], null, true)
		sk.add_child(r)
		sk.visible = not main.demo or not lb.disabled   # açık haritada boş yuvanın işi yok
		slot_rows.add_child(sk)
	_gecmis_satir()

## yuvaya kaydet: dolu yuvanın üstüne sormadan yazılmaz
func _yuvaya(k: int) -> void:
	var yaz := func():
		var ok: bool = main.slot_save(k)
		show_toast("%d. yuvaya kaydedildi." % k if ok else ("Kabile dağıldı: kaydedilecek köy yok." if g.over else "Kaydedilemedi! Telefonda boş yer kalmamış olabilir."), not ok)
		render_slots.call_deferred()   # basılan düğme kendi olayı bitmeden ağaçtan çıkmasın
	var b: String = main.slot_info(k)
	if b == "Boş":
		yaz.call()
	else:
		onay("%d. yuvanın üstüne yazılsın mı?" % k, "Yuvadaki köy silinir: %s\nYerine yazılacak: %s · gün %d · %d kişi" % [b, g.kabile(), g.day + 1, g.vil.size()], "Üstüne yaz", yaz)

## geçmişe dönüş: her mevsim başı kendiliğinden saklanır (gecmis.gd)
var gec_demo := []
func _gecmis_satir() -> void:
	var l: Array = gec_demo if not gec_demo.is_empty() else main.Gecmis.liste()
	slot_rows.add_child(Stil.baslik("Geçmişe dön"))
	var a := Stil.yazi("Her mevsim başı kendiliğinden saklanır. Dönersen şimdiki köyün de burada kalır." if not l.is_empty() else "Her mevsim başı kendiliğinden saklanır. İlk kayıt ilk mevsim dönümünde oluşur.", 13, Color(INK, 0.75), true)
	slot_rows.add_child(a)
	for e in l:
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 8)
		var gun := int(e.gun)
		var bas: String = "Bırakılan köy" if e.tur == "d" else "%s başı" % Game.SEASONS[(gun / Game.SDAYS) % 4]
		var q := Stil.yazi("%s · %s%d. yıl, gün %d · %d kişi" % [bas, (str(e.ad) + " · ") if str(e.ad) != "" else "", gun / (Game.SDAYS * 4) + 1, gun + 1, int(e.kisi)], 14, null, true)
		q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(q)
		var b := _button("Dön")
		b.custom_minimum_size = Vector2(70, 44)
		b.pressed.connect(func():
			_yukle_dene(func(o): return main.gecmis_don(int(e.f), o), "%s: geri dönüldü." % bas))
		r.add_child(b)
		var sk := Stil.kutu([10, 3, 6, 3], null, true)
		sk.add_child(r)
		slot_rows.add_child(sk)

func _cfg_row(t: String, opts: Array, cur: int, f: Callable) -> void:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 2)
	var l := Stil.yazi(t, 14)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(l)
	if opts.is_empty():
		# aç/kapa anahtarı
		var a := Stil.Anahtar.new()
		a.button_pressed = cur == 1
		a.pressed.connect(func(): f.call(a.button_pressed))
		r.add_child(a)
	else:
		var ara := Control.new()   # ad ile ilk seçenek arasında
		ara.custom_minimum_size = Vector2(6, 0)
		r.add_child(ara)
	for k in opts.size():
		var b := _button(opts[k])
		b.toggle_mode = true
		b.button_pressed = k == cur
		b.custom_minimum_size = Vector2(44, 44)
		b.add_theme_font_size_override("font_size", 14)
		Stil.giydir(b, "sekme", [7, 4, 7, 6] if opts.size() < 4 else [5, 4, 5, 6])   # dört seçenek adına yapışmasın
		var kk: int = k
		b.pressed.connect(func(): f.call(kk); render_cfg.call_deferred())   # basılan düğme kendi sinyali içinde silinmesin
		r.add_child(b)
	var kt := Stil.kutu([10, 2, 5, 2], null, true)
	kt.custom_minimum_size = Vector2(0, 44)
	kt.add_child(r)
	cfg_rows.add_child(kt)

func _cfg_dil() -> void:
	var r := HBoxContainer.new()
	var l := Stil.yazi("Dil", 14)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(l)
	var b := _button(DilPen.adi(DilPen.Ceviri.sec) + " ›")
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.custom_minimum_size = Vector2(120, 44)
	b.add_theme_font_size_override("font_size", 14)
	b.pressed.connect(show_dil)
	r.add_child(b)
	var kt := Stil.kutu([10, 2, 5, 2], null, true)
	kt.custom_minimum_size = Vector2(0, 44)
	kt.add_child(r)
	cfg_rows.add_child(kt)

func render_cfg() -> void:
	for c in cfg_rows.get_children():
		cfg_rows.remove_child(c)
		c.queue_free()
	var c: Dictionary = main.cfg
	_cfg_dil()
	_cfg_row("Arayüz", ["Ufak", "Normal", "Büyük"], int(c.ui), func(k): main.cfg_set("ui", k))
	_cfg_row("Yazı", ["Ufak", "Normal", "Büyük", "Çok büyük"], int(c.get("yazi", -1)) + 1, func(k): main.cfg_set("yazi", k - 1))
	_cfg_row("Bilgi şeridi", ["Ufak", "Büyük"], int(c.get("serit", 0)), func(k): main.cfg_set("serit", k))
	_cfg_row("Yalnız önemli bildirimler", [], 1 if c.quiet else 0, func(k): main.cfg_set("quiet", k))
	_cfg_row("Müzik", ["Kapalı", "Az", "Normal"], int(c.get("music", 2)), func(k): main.cfg_set("music", k))
	_cfg_row("Ekran kenarı okları", [], 1 if c.edges else 0, func(k): main.cfg_set("edges", k))
	_cfg_row("Sesler", ["Kapalı", "Az", "Normal"], int(c.get("sfx", 2)), func(k): main.cfg_set("sfx", k))
	_cfg_row("Çıkınca oyunu duraklat", [], 1 if c.pause_bg else 0, func(k): main.cfg_set("pause_bg", k))
	_cfg_row("Panelde ve tehlikede yavaşla", [], 1 if c.get("yavas", true) else 0, func(k): main.cfg_set("yavas", k))
	_cfg_row("Titreşim", [], 1 if c.get("titre", true) else 0, func(k): main.cfg_set("titre", k))
	_cfg_row("Pil tasarrufu (30 kare)", [], 1 if c.get("pil", false) else 0, func(k): main.cfg_set("pil", k))
	_cfg_row("Koyu gece", [], 1 if c.night else 0, func(k): main.cfg_set("night", k))
	_cfg_row("Görüntü efektleri", [], 1 if c.get("fx", true) else 0, func(k): main.cfg_set("fx", k))
	_cfg_row("İpuçları", [], 1 if c.get("ipucu", true) else 0, func(k):
		main.cfg_set("ipucu", k)
		if k:   # yeniden açılınca baştan gösterilir
			main.meta.ipucu = []
			if not main.demo:
				main._meta_save())
	_cfg_row("Uzun gölgeler", [], 1 if c.get("shad", true) else 0, func(k): main.cfg_set("shad", k))
	_cfg_row("Gündüz de ateş parlaması", [], 1 if c.get("glowfx", true) else 0, func(k): main.cfg_set("glowfx", k))
	_cfg_row("Kırmızı-yeşil renk yardımı", [], 1 if c.get("renk", false) else 0, func(k): main.cfg_set("renk", k))

func render_stats() -> void:
	var st: Dictionary = g.stats
	var rows := [
		"Gün %d · %s · en kalabalık %d kişi" % [g.day + 1, Game.AGES[g.age], maxi(int(st.get("maxpop", 0)), g.vil.size())],
		"%d buluş · %d hedef · %d büyük av · %d akın püskürtüldü · %d takas · %d göçmen" % [g.tech.size(), g.goals_done.size(), st.get("big", 0), st.get("raids", 0), st.get("trades", 0), st.get("imm", 0)],
	]
	var dc: Dictionary = st.get("dc", {})
	if st.get("deaths", 0) == 0:
		rows.append("Kayıp yok.")
	else:
		var parts := []
		for k in Game.DEATHN:
			if dc.get(k, 0) > 0:
				parts.append("%s %d" % [Game.DEATHN[k], dc[k]])
		rows.append("Kayıplar (%d): %s" % [st.get("deaths", 0), ", ".join(parts) if not parts.is_empty() else "kayıt öncesi"])
	stat_lbl2.text = "\n".join(rows)
	stat_graph.hist = g.hist
	stat_graph.queue_redraw()


## nüfus, yiyecek ve odunun günlere göre çizgisi
class Graph extends Control:
	var hist: Array = []
	const COLS := [Color("f2efe6"), Color("e8c547"), Color("6fb7e8")]   # odun mavi: yiyeceğin sarısıyla karışmasın
	const NAMES := ["Nüfus", "Yiyecek", "Odun"]

	func _draw() -> void:
		var r := Rect2(Vector2(0, 0), size)
		draw_rect(r, Color(0, 0, 0, 0.25))
		var font := get_theme_default_font()
		var lx := 8.0   # açıklamalar yan yana, her dilde kendi eni kadar
		for k in 3:
			var nm: String = NAMES[k]
			if hist.size() >= 2:
				var m0 := 0
				for e in hist:
					m0 = maxi(m0, int(e[k + 1]))
				nm += " (en çok %d)" % m0
			draw_rect(Rect2(lx, 6, 10, 10), COLS[k])
			draw_string(font, Vector2(lx + 14, 16), tr(nm), HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
			lx += maxf(150.0 if TranslationServer.get_locale() == "tr" else 0.0, 32.0 + font.get_string_size(tr(nm), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x)
		if hist.size() < 2:
			draw_string(font, Vector2(8, size.y / 2), tr("Grafik birkaç gün sonra görünür."), HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
			return
		var top := 24.0
		var h := size.y - top - 6
		for k in 3:
			var mx := 1.0
			for e in hist:
				mx = maxf(mx, float(e[k + 1]))
			var pts := PackedVector2Array()
			for i in hist.size():
				var x := 6 + (size.x - 12) * float(i) / float(hist.size() - 1)
				pts.append(Vector2(x, top + h - h * float(hist[i][k + 1]) / mx))
			draw_polyline(pts, COLS[k], 2.0, true)


# ---------------- komşular (Kabile paneli) ----------------
func render_tribes() -> void:
	tribe_box.visible = not g.tribes.is_empty()
	if g.tribes.is_empty():
		return
	var key := ""
	for tb in g.tribes:
		key += "%s%d%d%d%d%s%s|" % [tb.found, tb.rel, tb.pop, tb.gd, tb.ad, tb.get("tr", false), tb.get("al", false)]
	key += "%d%s%d" % [g.day, g.tech.has("ticaret"), g.count("market")]
	if key == tribe_key:
		return
	tribe_key = key
	for c in tribe_box.get_children():
		c.queue_free()
	tribe_box.add_child(Stil.baslik("Komşular"))
	var unk := 0
	for tb in g.tribes:
		if not tb.found:
			unk += 1
			continue
		var tc := Color(tb.col).lerp(INK, 0.35)
		var k := Stil.kutu([11, 6, 8, 7], tc, true)
		var kv := VBoxContainer.new()
		kv.add_theme_constant_override("separation", 3)
		k.add_child(kv)
		tribe_box.add_child(k)
		var h1 := HBoxContainer.new()
		h1.add_theme_constant_override("separation", 7)
		kv.add_child(h1)
		h1.add_child(Stil.yazi(tb.n, 16, tc))
		var ozet := Stil.yazi("%s · %d kişi · %s yönde" % [Game.TATT[tb.att].n, tb.pop, g.dir_word(tb.i + 0.5, tb.j + 0.5)], 14, Color(INK, 0.75))
		ozet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ozet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ozet.clip_text = true
		ozet.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		h1.add_child(ozet)
		if tb.get("al", false):
			h1.add_child(Stil.yazi("Müttefik", 14, Color("9be07a")))
		var h2 := HBoxContainer.new()
		h2.add_theme_constant_override("separation", 7)
		kv.add_child(h2)
		var rc := Color("e5664a") if tb.rel < -20 else (FIRE if tb.rel < Game.Zor.dost(g) else Color("8fc653"))
		h2.add_child(Stil.yazi("İlişki", 14, Color(INK, 0.7)))
		h2.add_child(Stil.cubuk((tb.rel + 100) / 200.0, rc, 90, 8))
		var rl := Stil.yazi("%s (%d)" % [g.tribe_rel_word(tb.rel), tb.rel], 14, rc.lerp(INK, 0.3))
		rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if TranslationServer.get_locale() != "tr":
			rl.set_meta("en_az", 9)
		h2.add_child(Stil.sigdir(rl, 14))
		var bz: int = g.tribe_str()
		var on: int = g.tribe_power(tb)
		h2.add_child(Stil.resim(self, "ik_yay", 18))
		h2.add_child(Stil.yazi("biz %d, onlar %d" % [bz, on], 14, Color("9be07a") if bz > on else Color("ffab8c")))
		if tb.get("tr", false):
			kv.add_child(Stil.yazi("Ticaret yolu açık: kervan %d gün sonra" % maxi(0, int(tb.get("cv", 0)) - g.day), 14, Color("e9c48c")))
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 5)
		kv.add_child(r)
		var bt: Array = [["Hediye: 20 yiyecek", "gift"]]
		if tb.rel < -20:
			bt.append(["Barış: 30 yiy, 10 deri", "peace"])
		if g.tech.has("ticaret") and not tb.get("tr", false):
			bt.append(["Ticaret yolu", "route"])
		if g.tech.has("ticaret") and not tb.get("al", false):
			bt.append(["İttifak", "ally"])
		if not tb.get("al", false):
			bt.append(["Emin misin?" if tribe_arm == int(tb.id) else "Saldır!", "atk"])
		for e in bt:
			var b := _button(e[0])
			b.add_theme_font_size_override("font_size", 13 if bt.size() < 4 else 11)
			Stil.dugme_sig(b, 13 if bt.size() < 4 else 11)
			b.custom_minimum_size = Vector2(60, 44)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.size_flags_stretch_ratio = 4.0 + tr(str(e[0])).length()
			Stil.dar(b, [5, 5, 5, 7])
			if e[1] == "atk" and (tribe_arm == int(tb.id) or tb.rel < 0):   # barıştaki komşuda kırmızı düğme "saldır" diye çağırmasın
				Stil.giydir(b, "tehlike", [5, 5, 5, 7])
			var act: String = e[1]
			var t: Dictionary = tb
			b.pressed.connect(func(): _tribe_act(t, act))
			r.add_child(b)
	var nl := Label.new()
	nl.add_theme_font_size_override("font_size", 14)
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nl.text = ("%d kabile henüz bulunmadı: haritanın köşelerine izci ya da sefer gönder." % unk) if unk > 0 else "Akınlar en düşman komşudan gelir; hepsi dostsa yalnız büyük akın gelir."
	if g.tech.has("ticaret"):
		var u: Array = g.union_prog()
		nl.text += "\nTicaret yolu: pazar yeri + 40 odun, 30 taş. İttifak: ilişki %d+, 40 yiyecek, 10 deri, 2 bakır cevheri. Birlik: %d/%d müttefik%s." % [Game.ALLY_REL, u[0], u[1], (" (birlik zaferine %d gün)" % g.birlik_kalan() if g.birlik_kalan() >= 0 else " (Tunç Çağı'nda hepsi bir yıl müttefik kalınca birlik zaferi)") if g.scen == "" and int(g.stats.get("uwin", 0)) == 0 else ""]
	tribe_box.add_child(nl)

var tribe_arm := -1

func _tribe_act(tb: Dictionary, act: String) -> void:
	if act == "atk":
		# iki dokunuş: önce "Emin misin?"
		if tribe_arm != int(tb.id):
			tribe_arm = int(tb.id)
			show_toast("%s kabilesine saldırmak için tekrar dokun. Kaybedersek bir iki savaşçı ölür." % tb.n, false)
			tribe_key = ""
			render_kab()
			return
		tribe_arm = -1
		var r0: String = g.tribe_attack(tb)
		if r0 != "":
			show_toast(r0, false)
		tribe_key = ""
		render_kab()
		return
	tribe_arm = -1
	var r := ""
	match act:
		"gift": r = g.tribe_gift(tb)
		"route": r = g.tribe_route(tb)
		"ally": r = g.tribe_ally(tb)
		_: r = g.tribe_peace(tb)
	if r != "":
		show_toast(r, false)
	tribe_key = ""
	render_kab()

func open_kab() -> void:
	main.set_mode("")
	open_sheet(kab_sheet)
	if not kab_boxes.is_empty():
		_kab_show("komsu")
	kab_seen = true
	tribe_key = ""
	render_kab()

func _ages_row() -> String:
	var ag: Array = g.age_groups()
	var old = null
	for v in g.vil:
		if not v.child and (old == null or v.age > old.age):
			old = v
	return "Yaşlar: %d çocuk · %d yetişkin · %d yaşlı%s" % [ag[0], ag[1], ag[2], (" · en yaşlı: %s (%d)" % [old.name, int(old.age)]) if old != null else ""]


# ---------------- Reis ve soy (Halk sekmesinin başı) ----------------
var soy_lbl: Label
var soy_yuz: Control

func _soy_build() -> void:
	var box: VBoxContainer = kab_boxes["halk"]
	var h := Stil.baslik("Reis ve soy")
	box.add_child(h)
	box.move_child(h, 0)
	soy_lbl = Label.new()
	soy_lbl.add_theme_font_size_override("font_size", 14)
	soy_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	soy_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	soy_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sk := Stil.kutu([8, 6, 10, 6], null, true)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 10)
	sk.add_child(sh)
	soy_yuz = Stil.yuz(self, {}, 46)
	sh.add_child(soy_yuz)
	sh.add_child(soy_lbl)
	box.add_child(sk)
	box.move_child(sk, 1)

func render_soy() -> void:
	if soy_lbl == null or g == null:
		return
	var cv = g.chief_v()
	var ls := []
	soy_yuz.visible = cv != null
	if cv != null and not is_same(soy_yuz.v, cv):
		soy_yuz.v = cv
		soy_yuz.queue_redraw()
	if cv != null:
		var tr: String = cv.get("tr", "")
		ls.append("Reis: %s, %d yaşında%s · %s" % [cv.name, int(cv.age), (" · " + Game.TRAITS[tr].n) if Game.TRAITS.has(tr) else "", g.chief_desc(cv)])
	elif g.succ:
		ls.append("Kabilenin reisi yok: yeni reis seçilecek.")
	else:
		ls.append("Reis seferde ya da henüz seçilmedi.")
	if g.chiefs.size() > 0:
		var sy := []
		for c in g.chiefs:
			sy.append(("%s (%d. günden beri)" % [c.n, int(c.d0) + 1]) if int(c.d1) < 0 else ("%s (%d–%d. gün)" % [c.n, int(c.d0) + 1, int(c.d1) + 1]))
		ls.append("Soy: " + " › ".join(sy))
	soy_lbl.text = "\n".join(ls)

# ---------------- Töreler (Kurallar sekmesinin başı) ----------------
var tore_info: Label
var tore_desc: Label
var tore_go: Button
var tore_sel := ""
var tore_btns := {}
var tore_row := {}          # töre → bulunduğu satır; ayrıntı kutusu seçilenin hemen altına gelir
var tore_acik: VBoxContainer

func _tore_build() -> void:
	var box: VBoxContainer = kab_boxes["kural"]
	var at := 0
	var h := Stil.baslik("Töreler")
	box.add_child(h)
	box.move_child(h, at)
	at += 1
	tore_info = Label.new()
	tore_info.add_theme_font_size_override("font_size", 14)
	tore_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(tore_info)
	box.move_child(tore_info, at)
	at += 1
	var done := {}
	for k in Game.TORE:
		if done.has(k):
			continue
		var x: String = Game.TORE[k].x
		done[k] = 1
		done[x] = 1
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		for kk in [k, x]:
			var b := _tore_btn(kk)
			row.add_child(b)
			tore_btns[kk] = b
			tore_row[kk] = row
		box.add_child(row)
		box.move_child(row, at)
		at += 1
	tore_acik = VBoxContainer.new()
	tore_acik.add_theme_constant_override("separation", 6)
	tore_desc = Label.new()
	tore_desc.add_theme_font_size_override("font_size", 14)
	tore_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var tk := Stil.kutu([10, 6, 10, 6], Color(FIRE, 0.8), true)
	tk.add_child(tore_desc)
	tore_acik.add_child(tk)
	tore_go = _button("Töreyi koy (geri alınmaz)")
	tore_go.custom_minimum_size = Vector2(0, 44)
	Stil.giydir(tore_go, "ana")
	tore_go.pressed.connect(func():
		if tore_sel == "":
			return
		var w: String = g.tore_set(tore_sel)
		if w != "":
			g.toast.emit(w, true)
		render_tore())
	tore_acik.add_child(tore_go)
	box.add_child(tore_acik)
	box.move_child(tore_acik, at)

## töre düğmesi: ad ve ne getirip ne götürdüğü düğmenin içinde yazar; boy yazıya göre uzar
func _tore_btn(k: String) -> Button:
	var b := _button("")
	b.toggle_mode = true
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_stretch_ratio = 1.0
	b.custom_minimum_size = Vector2(0, 56)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 8
	v.offset_right = -8
	v.offset_top = 3
	v.offset_bottom = -6
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var n := Stil.yazi(Game.TORE[k].n, 14)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(n)
	var e := Stil.yazi(Game.TORE[k].k, 12, Color(INK, 0.78))
	e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	e.add_theme_constant_override("line_spacing", -2)
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(e)
	b.set_meta("ad", n)
	b.set_meta("et", e)
	v.minimum_size_changed.connect(func(): b.custom_minimum_size.y = maxf(56.0, v.get_combined_minimum_size().y + 10.0))
	b.pressed.connect(func():
		tore_sel = "" if tore_sel == k else k
		render_tore()
		if tore_sel != "":
			_tore_goster.call_deferred())
	return b

## açılan ayrıntı ve "Töreyi koy" düğmesi ekranda kalsın
func _tore_goster() -> void:
	await get_tree().process_frame
	var s := tore_acik.get_parent()
	while s != null and not s is ScrollContainer:
		s = s.get_parent()
	if s != null and tore_acik.is_visible_in_tree():
		(s as ScrollContainer).ensure_control_visible(tore_acik)

func render_tore() -> void:
	if tore_info == null or g == null:
		return
	var nxt: String = "yeni töre konabilir" if g.day >= g.tore_next else ("yeni töreye %d gün" % (g.tore_next - g.day))
	tore_info.text = "Her çiftten biri seçilir, konan töre geri alınmaz. Konan %d / %d · %s." % [g.tore.size(), g.tore_max(), nxt if g.tore.size() < g.tore_max() else "çağ ilerleyince yeni yer açılır"]
	for k in tore_btns:
		var b: Button = tore_btns[k]
		b.set_pressed_no_signal(k == tore_sel)
		var on: bool = g.tore.has(k)
		var off: bool = g.tore.has(Game.TORE[k].x)
		var n: Label = b.get_meta("ad")
		n.text = Game.TORE[k].n + (" · töremiz" if on else "")
		var ko := Color("2a190c")   # seçili düğme turuncu: yazısı koyu
		n.add_theme_color_override("font_color", ko if k == tore_sel else (Color("9be07a") if on else INK))
		(b.get_meta("et") as Label).add_theme_color_override("font_color", ko if k == tore_sel else Color(INK, 0.78))
		b.modulate = Color(1, 1, 1, 0.45) if off else Color(1, 1, 1)
	tore_acik.visible = tore_sel != ""
	if tore_sel == "":
		return
	var kb: Node = tore_acik.get_parent()
	var yer: int = tore_row[tore_sel].get_index()
	kb.move_child(tore_acik, yer + (1 if tore_acik.get_index() > yer else 0))   # seçilen satırın hemen altı
	var w: String = g.tore_why(tore_sel)
	var st: String = ("Töremiz (%d. günden beri)." % (int(g.tore[tore_sel]) + 1)) if g.tore.has(tore_sel) else w
	tore_desc.text = Game.TORE[tore_sel].d + (("\n" + st) if st != "" else "")
	tore_go.visible = not g.tore.has(tore_sel) and not g.tore.has(Game.TORE[tore_sel].x)
	tore_go.disabled = w != ""

func open_kab_tab(k: String) -> void:
	main.set_mode("")
	open_sheet(kab_sheet)
	kab_seen = true
	if not kab_boxes.is_empty():
		_kab_show(k)
	render_kab()


## köylünün aklındaki en güçlü düşünce (kart için kısa)
func _top_thought(v: Dictionary) -> String:
	var best = null
	for m in v.get("mem", []):
		if int(m[2]) >= g.day and (best == null or absi(int(m[1])) > absi(int(best[1]))):
			best = m
	return "" if best == null else str(best[3])
