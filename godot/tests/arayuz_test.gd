extends SceneTree
## Telefon ekranı denetimi: taşma, en küçük yazı, dokunma alanı, sade şerit.
## Kayıt dosyasına dokunur: XDG_DATA_HOME=/tmp/… ile koş (gerçek kayıt varsa çalışmaz).
const Kayit := preload("res://scripts/kayit.gd")
const Game := preload("res://scripts/game.gd")
var ok := []

func bekle(n := 3) -> void:
	for i in n:
		await process_frame

func _init() -> void:
	if not OS.has_environment("DIL"):
		OS.set_environment("DIL", "tr")   # bilgisayarın diline göre değişmesin
	senaryo()

func senaryo() -> void:
	await process_frame
	if Kayit.var_mi("user://ilk-ocak.json"):
		print("gerçek kayıt var, test çalışmadı")
		quit(1)
		return
	root.size = Vector2i(844, 390)
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await bekle()
	var ui = m.ui
	var g = m.g
	if ui.acilis != null:
		ui.acilis.visible = false
	g.tut = -1
	# 0: ilk açılışta bütün boylar en küçük; eski ayar dosyasında dokunulmamış boylar da oraya iner, seçilmişler kalır
	ok.append(["ilk açılışta boylar en küçük (arayüz %d, yazı %d, şerit %d)" % [m.cfg.ui, m.cfg.yazi, m.cfg.serit], m.cfg.ui == 0 and m.cfg.yazi == -1 and m.cfg.serit == 0 and ui.yazi_boy.kat == -1])
	var cf0: Dictionary = m.cfg.duplicate()
	m._cfg_al({"ui": 1.0, "yazi": 0.0, "music": 1})
	ok.append(["eski ayar dosyası: dokunulmamış boylar küçülür", m.cfg.ui == 0 and m.cfg.yazi == -1 and int(m.cfg.music) == 1])
	m._cfg_al({"ui": 2.0, "yazi": 1.0})
	ok.append(["eski ayar dosyası: büyütülmüş boylar kalır", m.cfg.ui == 2 and m.cfg.yazi == 1])
	m._cfg_al({"boy": 1, "ui": 1.0, "yazi": 0.0})
	ok.append(["yeni ayar dosyası: Normal seçilmişse Normal kalır", m.cfg.ui == 1 and m.cfg.yazi == 0])
	m.cfg = cf0
	var yl := Label.new()
	yl.add_theme_font_size_override("font_size", 14)
	ui.guide.add_child(yl)
	await bekle()
	var y1: int = yl.get_theme_font_size("font_size")
	ui.yazi_boy.sec(0)
	var y2: int = yl.get_theme_font_size("font_size")
	ui.yazi_boy.sec(2)
	var y3: int = yl.get_theme_font_size("font_size")
	ui.yazi_boy.sec(-1)
	ok.append(["yazı boyları: küçük %d, normal %d, çok büyük %d, yine %d" % [y1, y2, y3, yl.get_theme_font_size("font_size")], y1 == 13 and y2 == 14 and y3 == 18 and yl.get_theme_font_size("font_size") == 13])
	yl.free()
	# köşedeki sayı: gizlenip daha uzun bir sayıyla gelince kutusu yazıya uyar, iş yokken görünmez
	var kp0: int = g.kp
	var rz := []
	for kp in [999, 0, 999, 7]:
		g.kp = kp
		ui.refresh()
		await bekle()
		rz.append([ui.kp_badge.visible, ui.kp_badge.size.x >= ui.kp_badge.get_combined_minimum_size().x - 0.5])
	g.kp = kp0
	ui.refresh()
	ok.append(["köşedeki sayının kutusu yazıya uyar %s" % [rz], rz[0] == [true, true] and not rz[1][0] and rz[2] == [true, true]])
	# 1: üst şerit her genişlikte ekranda kalır (çentik 60+60, dört haneli sayılar, büyük arayüz)
	for e in [["olağan", 0, 0, 40, 1], ["bin üstü", 0, 0, 2480, 1], ["çentikli, bin üstü", 60, 60, 2480, 1], ["büyük arayüz", 0, 0, 240, 2], ["büyük, çentik, bin üstü", 60, 0, 2480, 2]]:
		m.cfg.ui = e[4]
		m._fit_ui()
		ui.safe.add_theme_constant_override("margin_left", 10 + e[1])
		ui.safe.add_theme_constant_override("margin_right", 10 + e[2])
		for k in ["f", "wa", "w", "yk", "s"]:
			g.st[k] = e[3]
		await bekle()
		ui.refresh()
		await bekle()
		ui.refresh()
		await bekle()
		var W: float = ui.safe.size.x
		var sag := 0.0
		for c in ui.ust_bar.get_children():
			sag = maxf(sag, c.global_position.x + c.size.x)
		ok.append(["üst şerit sığar: %s (%d / %d)" % [e[0], sag, W - 10 - e[2]], sag <= W - 9.0 - e[2]])
	m.cfg.ui = 1
	m._fit_ui()
	for s in ["left", "right"]:
		ui.safe.add_theme_constant_override("margin_" + s, 10)
	ui.refresh()
	await bekle()
	# 2: şerit tek satır, harita payı
	ok.append(["üst şerit en çok 54 birim (%d)" % ui.ust_bar.size.y, ui.ust_bar.size.y <= 54])
	# 3: yazı ve dokunma alanı
	var kucuk := {}
	var q: Array = [ui]
	while not q.is_empty():
		var n = q.pop_back()
		q.append_array(n.get_children())
		if (n is Label or n is Button) and n.get_theme_font_size("font_size") < 12:
			kucuk[n.text] = n.get_theme_font_size("font_size")
	ok.append(["12 birimden küçük yazı yok %s" % [kucuk], kucuk.is_empty()])
	for b in [ui.dur_b, ui.hiz_b] + ui.mainrow.get_children():
		if b.size.x < 48 or b.size.y < 48:
			ok.append(["dokunma alanı küçük: %s %s" % [b.text, b.size], false])
	# 4: hız
	g.speed = 1
	ui._sync_speed()
	var h := []
	for i in 3:
		ui.hiz_b.pressed.emit()
		h.append(g.speed)
	ok.append(["hız düğmesi 1× ile 3× arasında geçer %s" % [h], h == [3, 1, 3]])
	ui.dur_b.pressed.emit()
	var d0: int = g.speed
	ui.dur_b.pressed.emit()
	ok.append(["duraklat ve kaldığı hızla sürdür", d0 == 0 and g.speed == 3])
	# kendiliğinden yavaşlama: panel açıkken, yapı kurarken ve tehlikede 1×; bitince 3×
	g.wolves = []
	g.bears = []
	g.raiders = []
	g.bburn = []
	var yv := func(sn := 0.1) -> String:
		m._hiz_tick(sn)
		return "%s %s" % [m.yav, ui.hiz_b.text]
	var yvl := [yv.call(5.0)]
	ui.open_sheet(ui.build_sheet)
	yvl.append(yv.call())
	ui.hiz_b.pressed.emit()      # oyuncu "yine de hızlı" der
	yvl.append(yv.call())
	ui.open_sheet(null)
	yvl.append(yv.call())
	ui.open_sheet(ui.jobs_sheet)
	yvl.append(yv.call())
	ui.open_sheet(null)
	m.set_mode("hut")
	yvl.append(yv.call())
	m.set_mode("")
	yvl.append(yv.call())
	ok.append(["panel ve yapı kurma oyunu yavaşlatır, bitince hız geri gelir %s" % [yvl], yvl == [" 3×", "is 1×", " 3×", " 3×", "is 1×", "is 1×", " 3×"] and g.speed == 3])
	g.wolves = [{"kind": "wolf", "x": g.fire().i + 20.0, "y": g.fire().j + 20.0, "hp": 3, "path": [], "rt": 60.0, "bite": 9.0, "an": 0.0, "face": 1, "leave": false, "tgt": null, "ad": 0.0}]
	yvl = [yv.call()]
	ui.hiz_b.pressed.emit()
	yvl.append(yv.call())
	ui.open_sheet(ui.build_sheet)   # tehlikede hızlı seçilmişken panel açılırsa panel için yine yavaşlar
	yvl.append(yv.call())
	ui.open_sheet(null)
	g.wolves = []
	yvl.append(yv.call(0.1))
	yvl.append(yv.call(2.0))
	g.wolves = [{"kind": "wolf", "x": g.fire().i + 20.0, "y": g.fire().j + 20.0, "hp": 3, "path": [], "rt": 60.0, "bite": 9.0, "an": 0.0, "face": 1, "leave": false, "tgt": null, "ad": 0.0}]
	yvl.append(yv.call())
	g.wolves = []
	yvl.append(yv.call(0.1))
	yvl.append(yv.call(2.0))
	ok.append(["tehlike yavaşlatır, geçince kısa beklemeyle hızlanır %s" % [yvl], yvl == ["tehlike 1×", " 3×", "is 1×", " 3×", " 3×", "tehlike 1×", "tehlike 1×", " 3×"]])
	m.cfg.yavas = false
	ui.open_sheet(ui.build_sheet)
	var ky: String = yv.call()
	ui.open_sheet(null)
	m.cfg.yavas = true
	g.speed = 1
	ui._sync_speed()
	ui.open_sheet(ui.build_sheet)
	var k1: String = yv.call()
	ui.open_sheet(null)
	yv.call()
	g.speed = 3
	ui._sync_speed()
	ok.append(["ayar kapalıyken yavaşlamaz; oyuncunun seçtiği 1× olduğu gibi kalır", ky == " 3×" and k1 == " 1×"])
	# yavaşlamayı anlatan bildirim bir kez, ilk panelde çıkar
	await bekle()
	g.tut = -1
	m.ipucu_ac = true
	m.meta.ipucu.erase("yavas")
	ui.haber_temizle()
	ui.open_sheet(ui.build_sheet)
	await bekle()
	var an1: bool = "yavaşlar" in str(ui.haber.get("msg", "")) and ui.haber_p.visible
	ui.open_sheet(null)
	await bekle()
	ui.haber_temizle()
	ui.open_sheet(ui.build_sheet)
	await bekle()
	ok.append(["yavaşlama bir kez anlatılır", an1 and not "yavaşlar" in str(ui.haber.get("msg", "")) and m.meta.ipucu.has("yavas")])
	ui.open_sheet(null)
	await bekle()
	# 5: bildirimler tek kutuda; uyarı önce, ötekiler sayılır, aynısı ×N olur
	ui.haber_temizle()
	for i in 7:
		ui.haber_ver("Uyarı" if i == 3 else "Haber %d" % mini(i, 5), i == 3)
	ok.append(["tek bildirim kutusu, bekleyenler sayılır (%s, %s)" % [ui.haber_l.text, ui.haber_n.text], ui.toasts.get_child_count() == 1 and ui.haber_l.text == "Haber 0" and ui.haber_n.text == "+5" and ui.haber_q.size() == 4])
	ui._haber_sonraki()
	ok.append(["sırada uyarı öne geçer", ui.haber.msg == "Uyarı" and ui.haber.warn])
	ui.haber_ver("Uyarı", true)
	ok.append(["aynı bildirim ×2 yazılır", ui.haber_l.text == "Uyarı ×2"])
	ui._toast_yer()
	var hb: Rect2 = ui.haber_p.get_global_rect()
	ok.append(["bildirim kutusu dar ve haritanın altında (%d×%d)" % [hb.size.x, hb.size.y], ui.haber_p.visible and hb.size.x <= 280 and hb.size.y <= 60 and hb.position.y >= ui.mini.get_global_rect().end.y - 30])
	ui.haber_p.pressed.emit()
	await bekle()
	ok.append(["bildirime dokununca günlük açılır", ui.kab_sheet.visible and ui.haber.is_empty()])
	ui.open_sheet(null)
	await bekle()
	# uzun basınca çıkan bilgi görev kutusunu örtmez
	if ui.gorev.is_visible_in_tree():
		var gr: Rect2 = ui.gorev.get_global_rect()
		ui.show_peek("Kulübe\nOruç, Tamay, Ece", Vector2(gr.position.x + 40.0, gr.end.y + 20.0))
		await bekle()
		ok.append(["bilgi balonu görev kutusunu örtmez", not ui.peek.get_global_rect().intersects(gr)])
		ui.hide_peek()
	# 5b: bilgi şeridi: küçükte az yer tutar, Büyük seçilince eski boyuna döner; seçim oyun sırasında işler
	var olc := {}
	for k in [1, 0]:
		ui.main.cfg.serit = k
		ui.serit_uygula()
		await bekle(6)
		olc[k] = [ui.ust_rp.size.x * ui.ust_rp.size.y + ui.ust_tp.size.x * ui.ust_tp.size.y, ui.mini.position.y, ui.lbl["w"].get_theme_font_size("font_size"), ui.gorev.size.x, ui.haber_l.get_theme_font_size("font_size")]
	ok.append(["bilgi şeridi küçükte yarıya yakın yer tutar %s" % [olc], olc[0][0] < olc[1][0] * 0.62 and olc[0][1] < olc[1][1] and olc[0][2] == 13 and olc[1][2] == 18 and olc[0][3] < olc[1][3] and olc[0][4] < olc[1][4]])
	ok.append(["küçük şeritte de değerlere ve güne dokunulur", ui.ust_rp._has_point(Vector2(20, 41)) and ui.ust_tp._has_point(Vector2(20, 41)) and not ui.ust_rp._has_point(Vector2(20, 60))])
	# 6: panel açıkken alt düğmeler çekilir, kapanınca döner; panel ekranda
	for s in [ui.build_sheet, ui.jobs_sheet, ui.kab_sheet]:
		ui.open_sheet(s)
		await bekle()
		var r: Rect2 = s.get_global_rect()
		ok.append(["panel ekranda, alt düğmeler çekilir (%d×%d)" % [r.size.x, r.size.y], not ui.mainrow.visible and r.end.x <= 845 and r.end.y <= 391 and r.size.y >= 300])
		ui.open_sheet(null)
	await bekle()
	ok.append(["panel kapanınca düğmeler yerinde", ui.mainrow.visible and ui.mainrow.global_position.x + ui.mainrow.size.x <= 835])
	# 7: kilitli işler gizli, istenince görünür
	var say := func(): return ui.job_rows.values().filter(func(x): return x.row.visible).size()
	ui.render_jobs()
	var a0: int = say.call()
	ui.kilit_b.pressed.emit()
	ok.append(["işçiler: başta %d iş, açınca %d" % [a0, say.call()], a0 == 4 and say.call() == g.ROLES.size()])
	# 8: hakkında: menüden açılır, üç sekme de ekrana sığar, lisans metinleri dolu, geri tuşu kapatır
	var mb: Array = ui.menu_box.find_children("*", "Button", true, false).filter(func(b): return b.text == "Hakkında")
	mb[0].pressed.emit()
	var H = ui.hak
	for k in ["yapim", "gizli", "lisans"]:
		H.sekme[k].pressed.emit()
		await bekle(6)
		var r: Rect2 = H.kutu.get_global_rect()
		ok.append(["hakkında %s ekranda (%d×%d)" % [k, r.size.x, r.size.y], ui.modal_open() and r.position.x >= 0 and r.position.y >= 0 and r.end.x <= 845 and r.end.y <= 391 and H.govde.get_child_count() > 4])
	var uz := []
	for b in H.govde.get_children().filter(func(c): return c is Button):
		var ms := 0
		b.pressed.emit()
		var en := 0   # en uzun kare
		for i in 110:
			ms = Time.get_ticks_msec()
			await process_frame
			en = maxi(en, Time.get_ticks_msec() - ms)
		var kap: Node = b.get_parent().get_child(b.get_index() + 1)
		uz.append([kap.get_children().reduce(func(t, l): return t + l.text.length(), 0), en])
	ok.append(["lisans metinleri dolu [harf, en uzun kare ms] %s" % [uz], uz.size() == 4 and uz[0][0] > 1000 and uz[1][0] > 3000 and uz[2][0] > 5000 and uz[3][0] > 50000])
	# lisanslar her dilde asıl hâliyle; dil penceresini geri tuşu kapatır; oyuncunun koyduğu ad çevrilmez
	var Cv = ui.DilPen.Ceviri
	Cv.kur("en")
	await bekle()
	var lt: Array = H.govde.find_children("*", "Label", true, false).filter(func(l): return l.text.length() > 1000)
	ok.append(["lisans metinleri çevrilmez (%d)" % lt.size(), lt.size() > 10 and lt.all(func(l): return not l.can_auto_translate())])
	var ad0: String = g.vil[0].name
	g.vil[0].name = "Can"
	Cv.adlari_tani(g)
	var c1: String = ui.tr("Can")
	g.vil[0].name = ad0
	Cv.adlari_tani(g)
	ok.append(["oyuncunun koyduğu ad çevrilmez (%s)" % c1, c1 == "Can"])
	Cv.kur("tr")
	ui.show_dil()
	await bekle()
	ok.append(["geri tuşu dil penceresini kapatır", ui.dilp.kutu.visible and ui.modal_open() and ui.geri() and not ui.dilp.kutu.visible and H.kutu.visible])
	ok.append(["geri tuşu hakkında penceresini kapatır", ui.geri() and not H.kutu.visible and not ui.modal_open()])
	# 9: site ile oyundaki gizlilik metni aynı (değişince tests/gizlilik_yaz.gd koşulur)
	ok.append(["docs/gizlilik.html güncel", FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../docs/gizlilik.html")) == H.html()])
	# 10: çağ penceresi: dört çağda da düğme kaydırmadan görünür, resimler dolu
	for a in [1, 2, 3, 4]:
		ui.show_age(a)
		await bekle(6)
		var dg: Button = ui.age_box.find_children("*", "Button", true, false)[-1]
		var im: Array = ui.age_f.get_children()
		ok.append(["çağ %d penceresi sığar (düğme altı %d, %d resim)" % [a, dg.get_global_rect().end.y, im.size()], dg.get_global_rect().end.y <= 385 and im.size() >= 4 and im.size() <= 6])
		ui.age_box.visible = false
	# 11: pil, renk yardımı, titreşim
	m.cfg_set("pil", true)
	var f30 := Engine.max_fps
	m.cfg_set("pil", false)
	ok.append(["pil tasarrufu 30 kare, kapanınca 60", f30 == 30 and Engine.max_fps == 60])
	var r0: bool = m.renk_l == null
	m.cfg_set("renk", true)
	var r1: bool = m.renk_l != null and m.renk_l.visible and m.renk_l.layer > ui.layer
	m.cfg_set("renk", false)
	ok.append(["renk yardımı arayüzün üstünde açılır, kapanır", r0 and r1 and not m.renk_l.visible])
	# aynı yere düşen "+N"ler üst üste binmez, uzaktakine dokunulmaz
	var fx0: Array = m.g.fx
	var pf: Array = [["w", 60.0], ["s", 60.4], ["berry", 59.8], ["w", 80.0]].map(func(q): return {"k": "pop", "x": q[1], "y": 60.0, "r": q[0], "n": 1, "t": m.view.rt, "g": 0.0})
	m.g.fx = pf
	for e in pf:
		e.yk = m.view._pop_yer(e)
	var py: Array = pf.slice(0, 3).map(func(e): return Game.iso(e.x, e.y).y - float(e.yk))
	py.sort()
	ok.append(["üst üste gelen +N yazıları ayrılır %s" % [py], py[1] - py[0] >= 15.0 and py[2] - py[1] >= 15.0 and float(pf[3].yk) == 0.0])
	m.g.fx = fx0
	# netlik süzgeci: harita kayarken yumuşar, durunca netleşir; dört noktalı okuma yalnız hareketli sayfalarda (boyundan tanınır)
	var kp: Vector2 = m.cam.position
	m._netlik(0.016)
	for i in 12:
		m.cam.position += Vector2(6, 0)
		m._netlik(0.016)
	var yum: float = m.net_k
	m.cam.position = kp
	for i in 40:
		m._netlik(0.016)
	var cl: Vector2 = m.net.get_shader_parameter("canli")
	var ayni := {}
	for n in Cizim.SAYFA:
		if Cizim.SAYFA[n] != Cizim.SAYFA["pf00_head"] and Cizim.SAYFA[n].get_height() in [int(cl.x), int(cl.y)]:
			ayni[Cizim.SAYFA[n]] = n
	ok.append(["harita kayarken yumuşar (%.2f), durunca net (%.2f); yalnız hareketli sayfa dört noktalı %s" % [yum, m.net_k, ayni.values()], yum > -0.05 and is_equal_approx(m.net_k, -0.5) and is_equal_approx(float(m.net.get_shader_parameter("kay")), -0.5) and cl.x > 0 and cl.y > 0 and ayni.is_empty()])
	var t0: int = m.titre_n
	m.titre(10)
	m.cfg_set("titre", false)
	m.titre(10)
	ok.append(["titreşim ayardan kapanır", m.titre_n == t0 + 1])
	m.cfg_set("titre", true)
	# 12: müzik: her mevsim ve çağda parça var, dosyaları yüklü, art arda aynı parça gelmez
	var A = m.audio
	var eksik := []
	var tekrar := 0
	var duyulan := {}
	for cag in 5:
		for s in 4:
			for gece in [false, true]:
				for k in A.parcalar(s, gece, cag):
					if not A.S.has(k):
						eksik.append(k)
	g.age = 3
	for i in 40:
		g.day = i * 2
		var o: String = A.mus_k
		A._cal(A._sec(g), false)
		duyulan[A.mus_k] = 1
		tekrar += 1 if A.mus_k == o else 0
	ok.append(["müzik: eksik dosya %s, art arda tekrar %d, duyulan %d parça" % [eksik, tekrar, duyulan.size()], eksik.is_empty() and tekrar == 0 and duyulan.size() >= 6])
	g.fest_day = g.day
	g.raiders = []
	g.horde_on = false
	g.t = (g.day + 0.4) * g.DAY
	A._music(g, 0.1)
	var sm: String = A.mus_k
	g.horde_on = true
	A._music(g, 0.1)
	var tm: String = A.mus_k
	g.horde_on = false
	g.fest_day = -1
	A._music(g, 0.1)
	ok.append(["şenlik ve tehlike müziği hemen girer, bitince çıkar (%s, %s, %s)" % [sm, tm, A.mus_k], sm == "m_senlik" and tm == "m_tehlike" and not A.DONGU.has(A.mus_k)])
	await _oyku(m)
	for k in 6:
		Kayit.sil("user://ilk-ocak-g%d.json" % k)
	Kayit.sil("user://ilk-ocak-gecmis.json")
	Kayit.sil("user://ilk-ocak.json")
	var n := 0
	# düğmenin cevabı pencerenin üstünde görünür; pencere yokken olağan kutuya düşer
	ui.open_sheet(null)
	ui.haber_temizle()
	ui.bak_box.visible = true
	ui.show_toast("Pencere üstü cevap", false)
	await bekle()
	ok.append(["pencere açıkken cevap üstte", ui.ileti != null and ui.ileti.kutu.visible and ui.ileti.yazi.text == "Pencere üstü cevap" and ui.haber.get("msg", "") != "Pencere üstü cevap"])
	var ik: Rect2 = ui.ileti.kutu.get_global_rect()
	ok.append(["cevap kutusu ekranda ve dokunuşu tutmaz %s" % ik, root.get_visible_rect().encloses(ik) and ui.ileti.kutu.mouse_filter == Control.MOUSE_FILTER_IGNORE and ui.ileti.layer > 6])
	ui.show_toast("çok uzun bir cevap satırı ".repeat(5), true)
	await bekle()
	ik = ui.ileti.kutu.get_global_rect()
	ui.show_toast("Kısa", false)
	await bekle()
	ok.append(["uzun cevap sarılır, kısası küçülür (%d×%d → %d×%d)" % [ik.size.x, ik.size.y, ui.ileti.kutu.size.x, ui.ileti.kutu.size.y], root.get_visible_rect().encloses(ik) and ik.size.y > ui.ileti.kutu.size.y + 10 and ui.ileti.kutu.size.x < 120])
	ui.bak_box.visible = false
	ui.haber_temizle()
	ui.show_toast("Penceresiz cevap", false)
	await bekle()
	ok.append(["pencere yokken olağan kutuda (%s, pencere %s)" % [ui.haber, ui.modal_open()], ui.haber.get("msg", "") == "Penceresiz cevap"])
	# ses: hatlar doğru sırada (add_bus tarayıcıda oyunu sessiz bırakıyordu), uzun sesler akar, kapatılınca hiç çalışmaz
	var au = m.audio
	var kaynak := FileAccess.get_file_as_string("res://scripts/audio.gd")
	ok.append(["ses hatları doğru, uzun sesler akar", AudioServer.get_bus_index("Music") == 1 and AudioServer.get_bus_index("Sfx") == 2 and AudioServer.get_bus_send(1) == &"Master" and AudioServer.get_bus_send(2) == &"Master" and not "AudioServer.add_bus(" in kaynak
		and (au.mus + au.amb.values()).all(func(q): return q.playback_type == AudioServer.PLAYBACK_TYPE_STREAM) and au.amb.size() == au.AMB.size()])
	var eskim: int = m.cfg.get("music", 2)
	au._cal("m_yaz", false)
	var cald: bool = au.mus[au.mus_cur].playing
	m.cfg.music = 0
	au._process(0.05)
	var sustu: bool = not au.mus.any(func(q): return q.playing)
	m.cfg.music = eskim if eskim > 0 else 2
	au._process(0.05)
	ok.append(["müzik kapatılınca durur, açılınca hemen başlar (%s %s %s)" % [cald, sustu, au.mus[au.mus_cur].playing], cald and sustu and au.mus[au.mus_cur].playing])
	m.cfg.music = eskim
	# cevap sıradaki haberleri beklemez; dokunuşla aynı karede köyden gelen haber de cevaptır
	ui.haber_temizle()
	for i in 4:
		ui.haber_ver("Sıradan haber %d" % i, i == 2)
	ui.show_toast("Hemen görünen cevap", false)
	await bekle()
	ok.append(["cevap sırayı beklemez (%s, sırada %d)" % [ui.haber.get("msg", ""), ui.haber_q.size()], ui.haber.get("msg", "") == "Hemen görünen cevap" and ui.haber_q.any(func(h): return h.msg.begins_with("Sıradan haber"))])
	ui.haber_temizle()
	ui.bak_box.visible = true
	ui.dokun_kare = Engine.get_process_frames()
	g.toast.emit("Dokunuşun cevabı", false)
	g.toast.emit("İkinci satırı", false)
	await bekle()
	g.toast.emit("Köyden haber", false)
	await bekle()
	ok.append(["dokunuşla gelen haber pencerenin üstünde, köyün haberi sırada: %s / %s" % [ui.ileti.yazi.text.replace("\n", " + "), ui.haber.get("msg", "")], ui.ileti.yazi.text == "Dokunuşun cevabı\nİkinci satırı" and ([ui.haber] + ui.haber_q).any(func(h): return h.get("msg", "") == "Köyden haber")])
	ui.bak_box.visible = false
	ui.haber_temizle()
	# üst üste iki pencere: alttaki de kararır
	ui.slot_box.visible = true
	ui.onay("Soru?", "Alttaki pencere kararmalı.", "Evet", func(): pass)
	ui._toast_yer()
	ok.append(["üst üste pencerede karartma arada (%d < %d < %d)" % [ui.slot_box.get_index(), ui.dim.get_index(), ui.onay_box.get_index()], ui.dim.visible and ui.slot_box.get_index() < ui.dim.get_index() and ui.dim.get_index() < ui.onay_box.get_index()])
	ui.onay_box.visible = false
	ui._toast_yer()
	ok.append(["tek pencerede karartma onun altında", ui.dim.visible and ui.dim.get_index() < ui.slot_box.get_index()])
	ui.slot_box.visible = false
	# işçi satırları: kurulan yapının işi görünür, + düğmesi her zaman cevap verir
	for b in g.bld.duplicate():
		if b.k == "field":
			g.remove_bld(b)
	ui.open_sheet(ui.jobs_sheet)
	ui.kilit_ac = false
	ui.render_jobs()
	ok.append(["tarlasız çiftçi satırı gizli", not ui.job_rows.farm.row.visible])
	var fb = g.fire()
	var tarla = g.add_bld("field", fb.i + 4, fb.j + 4, false)
	ui.render_jobs()
	ok.append(["kurulan tarlanın işi görünür: %s" % ui.job_rows.farm.note.text, ui.job_rows.farm.row.visible and "kuruluyor" in ui.job_rows.farm.note.text])
	ok.append(["yeri olmayan işin nedeni: %s" % g.ise_al("farm"), "kuruluyor" in g.ise_al("farm")])
	g.remove_bld(tarla)
	for v in g.vil:
		if v.role == "":
			v.role = "gather"
	ui.render_jobs()
	ui.haber_temizle()
	ui.job_rows.wood.plus.pressed.emit()
	await bekle()
	ok.append(["boşta kimse yokken + nedenini söyler: %s" % ui.haber.get("msg", ""), not ui.job_rows.wood.plus.disabled and ui.haber.get("msg", "") != ""])
	ui.open_sheet(null)
	# sonraki tüccar: kalan günü ve teklif sayısı aynı olsa da kendi malları görünür
	g.spawn_trader()
	var mallar := func() -> String: return " ".join(ui.trade_rows.find_children("*", "Label", true, false).map(func(l): return l.text))
	g.trader.offers = [{"give": "w", "gn": 30, "get": "f", "gt": 20, "left": 2}]
	ui.open_trade()
	await bekle()
	var mal0: String = mallar.call()
	ui.open_sheet(null)
	g.trader = g.trader.duplicate(true)
	g.trader.offers = [{"give": "s", "gn": 12, "get": "f", "gt": 33, "left": 2}]
	ui.open_trade()
	await bekle()
	ok.append(["sonraki tüccarın kendi malları görünür", "30 odun" in mal0 and "12 taş" in mallar.call() and not "30 odun" in mallar.call()])
	ui.open_sheet(null)
	g.trader = null
	# kayıt yüklenince aynı yapının kartı yeni köyün yapısına bağlıdır (düğmeler eski nesnede iş görmesin)
	g.add_bld("hut", fb.i + 5, fb.j - 5, true)
	var sec := func():
		m.view.sel = g.bld.filter(func(q): return q.k == "hut" and q.i == fb.i + 5 and q.j == fb.j - 5)[0]
		ui.refresh()
	m.slot_save(1)
	sec.call()
	await bekle()
	m.slot_load(1, true)
	sec.call()
	await bekle()
	for yb in ui.acts.get_children().filter(func(x): return x.text == "Yık"):
		yb.pressed.emit()
	ui.refresh()
	ok.append(["yüklenen köyde karttaki düğme çalışır", ui.acts.get_children().any(func(x): return x.text == "Emin misin?")])
	m.view.sel = null
	# takılan karede kısa dokunuş uzun basma sayılmaz
	m.pressed = true
	m.moved = false
	m.lp_fired = false
	m.down_t = 0.0
	m._touch_tick(1.4)
	ok.append(["oyun takılınca kısa dokunuş uzun basma sayılmaz", not m.lp_fired])
	for i in 6:
		m._touch_tick(0.1)
	ok.append(["gerçekten basılı tutunca bilgi balonu", m.lp_fired])
	m.pressed = false
	ui.hide_peek()
	# dik ekran: yazı telefonda okunur boyda (gerçek piksele çevrilmiş)
	root.size = Vector2i(390, 844)
	await bekle()
	var dk: float = 390.0 / root.get_visible_rect().size.x
	ok.append(["dik ekran uyarısı okunur (%.0f ve %.0f piksel)" % [ui.turn.bas.get_theme_font_size("font_size") * dk, ui.turn.alt.get_theme_font_size("font_size") * dk], ui.turn.visible and ui.turn.bas.get_theme_font_size("font_size") * dk >= 24 and ui.turn.alt.get_theme_font_size("font_size") * dk >= 15])
	root.size = Vector2i(844, 390)
	await bekle()
	ok.append(["yan çevrilince kalkar", not ui.turn.visible])
	for o in ok:
		print("OK   " if o[1] else "HATA ", o[0])
		n += 1 if o[1] else 0
	print("sonuç: %d/%d" % [n, ok.size()])
	quit(0 if n == ok.size() else 1)

## köyün öyküsü, ad kutusu, gökyüzü
func _oyku(m) -> void:
	var g = m.g
	var ui = m.ui
	ui.open_sheet(null)
	for k in 90:
		g.Oyku.yaz(g, ["cag", "ilk", "savas", "yil"][k % 4], "Uzun bir olay metni, satıra sığmasın diye biraz daha uzun %d." % k)
	ui.oyku_ac()
	for q in 4:
		await process_frame
	var o = ui.oyk
	var az: int = o.govde.get_child_count()
	var ek := Vector2(m.get_viewport().get_visible_rect().size)
	var r: Rect2 = o.kutu.get_global_rect()
	ok.append(["öykü penceresi ekrana sığar %s" % r, o.kutu.visible and Rect2(Vector2.ZERO, ek).encloses(r) and ui.modal_open()])
	o.hepsi = true
	o.doldur()
	ok.append(["küçük anlar isteyince görünür (%d → %d)" % [az, o.govde.get_child_count()], o.govde.get_child_count() > az + 20])
	ok.append(["geri tuşu öyküyü kapatır", ui.geri() and not o.kutu.visible])
	var yeni := []
	o.sor("Köyün adı", "Eski", true, func(s): yeni.append(s))
	for q in 4:
		await process_frame
	r = o.ad_kutu.get_global_rect()
	ok.append(["ad kutusu klavyenin üstünde kalır %s" % r, o.ad_kutu.visible and r.position.y >= 0 and r.end.y < ek.y * 0.5])
	o.ad_yaz.text = "  Yeni   Köy "
	o._tamam()
	o.sor("Köyün adı", "", true, func(s): yeni.append(s))
	o._tamam()
	ok.append(["ad alınır, boş ad alınmaz %s" % [yeni], yeni == ["Yeni Köy"] and not o.ad_kutu.visible])
	# gökyüzü: yağmur bitince gökkuşağı, gece olunca söner; benzetimin rastgeleliğine dokunmaz
	var gk = m.gok
	var gor := {}
	seed(5)
	var bek := randi()
	seed(5)
	for k in 200:
		gk.yagdi = k % 2 == 0
		g.weather = null
		g.day = k * 5 % 20
		gk._gun(g)
		if gk.bekle != "":
			gor[gk.bekle + str(g.season() == 3)] = 1
	ok.append(["gökyüzü olayları mevsimine uyar %s" % [gor.keys()], randi() == bek and gor.has("kusakfalse") and gor.has("isiktrue") and not gor.has("kusaktrue") and not gor.has("isikfalse")])
	g.t = floorf(g.t / g.DAY) * g.DAY + g.DAY * 0.4
	gk.son_gun = g.day
	gk.basla("kusak")
	gk._process(3.0)
	var ac1: bool = gk.r.visible
	gk._process(30.0)
	gk._process(0.1)
	ok.append(["gökkuşağı belirir ve söner", ac1 and gk.k == "" and not gk.r.visible])
	# büyük yazı: başlık açıklamadan küçük kalmaz, işçi paneli sağdan taşmaz
	ui.open_sheet(ui.jobs_sheet)
	await bekle()
	var dar: float = ui.jobs_sheet.get_combined_minimum_size().x
	ui.yazi_boy.sec(2)
	await bekle()
	var gen: float = ui.jobs_sheet.get_combined_minimum_size().x
	ok.append(["çok büyük yazıda işçi paneli ekrana sığar (%d → %d)" % [dar, gen], ui.jobs_sheet.get_global_rect().end.x <= ek.x + 1])
	ui.open_sheet(null)
	m.view.sel = g.bld.filter(func(b): return b.k == "fire")[0]
	await bekle()
	ui._card()
	ok.append(["ocak kartı istifi söyler, başlığı açıklamadan küçük değil", "yakacak" in ui.card_d.text and ui.card_t.get_theme_font_size("font_size") >= ui.card_d.get_theme_font_size("font_size")])
	ui.yazi_boy.sec(-1)
	m.view.sel = null
	# bildirim açık panelin altında kalmaz ("Büyük" arayüzde kesiliyordu)
	var eski_ui: int = int(m.cfg.ui)
	m.cfg_set("ui", 2)
	await bekle()
	ui.open_sheet(ui.build_sheet)
	ui.haber_ver("Uyarı: " + "uzun bir haber satırı ".repeat(4), true)
	await bekle()
	ui._toast_yer()
	await bekle()
	var bs: float = ui.toasts.get_global_rect().end.x
	ok.append(["bildirim panele binmez (%d < %d)" % [bs, ui.build_sheet.global_position.x], bs <= ui.build_sheet.global_position.x + 1])
	ui.open_sheet(null)
	m.cfg_set("ui", eski_ui)
	# kazanma penceresi: resim telefonda da görünür
	g.won = true
	g.stats.erase("ack")
	ui.render_win()
	await bekle()
	ok.append(["zafer resmi ekrana sığar (%d)" % ui.win_art.custom_minimum_size.y, ui.win_box.visible and ui.win_art.visible])
	g.won = false
	ui.win_box.visible = false
	# hedefler: bitenler tek satır, yapılacaklar üstte
	g.goals_done = []
	for x in g.goal_list().slice(0, 5):
		g.goals_done.append(x.k)
	ui.render_goals()
	var hs: Array = ui.goal_rows.filter(func(w): return w[0].visible).map(func(w): return w[2].text)
	# zafer yolları ve tahmin: hız belli değilse gün yazılmaz
	var cg: Array = g.stats.get("cgun", [])
	var ck: float = g.cult
	var sc: String = g.scen
	g.scen = ""
	g.cult = 28000.0
	g.stats.cgun = [27000.0, 27050.0, 27100.0, 27150.0]
	ok.append(["kültür zaferine kalan gün %d" % g.kultur_kalan(), g.kultur_kalan() == 40])
	g.stats.cgun = [27000.0]
	ok.append(["hız bilinmiyorsa tahmin yok", g.kultur_kalan() == -1])
	g.stats.cgun = cg
	g.cult = ck
	g.scen = sc
	# Durum'daki yiyecek üst şeritle aynı sayı
	ui.render_kab()
	ok.append(["yiyecek iki yerde aynı: %s" % ui.lbl.f.text, ui.gost.f[0].text == str(g.sofra())])
	# üst şeritte bir değere dokununca kısa açıklaması çıkar; yeniden ya da başka yere dokununca kapanır
	ui.open_sheet(null)
	ui._refresh()
	await bekle()
	var dokun := func(p: Vector2):
		for bas in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = bas
			e.position = p
			e.global_position = p
			root.push_input(e, true)
	var eksik := []
	for k in [["f", "Yiyecek"], ["wa", "Su"], ["w", "Odun"], ["yk", "Yakacak"], ["s", "Taş"], ["p", "Köylü"], ["h", "Keyif"]]:
		dokun.call(ui.lbl[k[0]].get_global_rect().get_center())
		await bekle()
		if not ui.acik_box.visible or not ui.acik_t.text.begins_with(k[1]) or ui.acik_d.text == "" or not Rect2(Vector2.ZERO, root.get_visible_rect().size).encloses(ui.acik_box.get_global_rect()):
			eksik.append([k[1], ui.acik_t.text, ui.acik_box.get_global_rect()])
	ok.append(["üst şerit açıklamaları %s" % [eksik], eksik.is_empty()])
	dokun.call(ui.lbl.h.get_global_rect().get_center())
	ok.append(["yeniden dokununca kapanır", not ui.acik_box.visible])
	dokun.call(ui.tday.get_global_rect().get_center())
	ok.append(["gün açıklaması: %s" % ui.acik_d.text, ui.acik_box.visible and ui.acik_t.text.begins_with("Yıl") and not ui.acik_b.visible])
	dokun.call(Vector2(300, 300))
	ok.append(["başka yere dokununca kapanır", not ui.acik_box.visible])
	# 3× akışta koşan köylü: parmak az önce geçtiği yere iner, kalkana kadar o daha da uzaklaşır; yine o seçilir
	ui.open_sheet(null)
	m.set_mode("")
	var ko: Dictionary = g.vil.filter(func(v): return not v.child)[0]
	var gizli := []
	for v in g.vil:
		gizli.append(v.hidden)
		v.hidden = not is_same(v, ko)
	var hz0: int = g.speed
	g.speed = 0   # sınama sırasında köy durur, köylüyü biz yürütürüz
	var fk: Dictionary = g.fire()
	ko.x = fk.i + 3.5
	ko.y = fk.j + 3.5
	ko.path = [Vector2(ko.x + 6.0, ko.y)]
	m.cam.position = Game.iso(ko.x, ko.y)
	m.cam.force_update_scroll()
	await bekle()
	ko.x = fk.i + 3.5
	ko.y = fk.j + 3.5
	ko.path = [Vector2(ko.x + 6.0, ko.y)]
	var yerler := {}   # ötekiler rastlantıyla yanına düşüp seçilmesin
	for oq in g.vil:
		if not is_same(oq, ko):
			yerler[oq.id] = Vector2(oq.x, oq.y)
			oq.x = ko.x - 30.0
			oq.y = ko.y - 30.0
	var yn: Vector2 = (Game.iso(1.0, 0.0) - Game.iso(0.0, 0.0)).normalized()
	var ekr := func(geri: float) -> Vector2:   # köylünün geri piksel arkasının ekrandaki yeri
		return m.get_viewport().get_canvas_transform() * (m.view.vil_nerede(ko) - Vector2(0, 14) - yn * geri)
	var kim := []
	for q in [[3, 3.0, 60.0], [1, 1.0, 60.0], [1, 1.0, 40.0], [3, 3.0, 110.0], [3, 3.0, -35.0]]:
		g.speed = q[0]
		m.akis = q[1]
		kim.append(is_same(m._koylu_at(ekr.call(q[2]), 30.0, 22.0), ko))
	ok.append(["hızlı akışta koşan köylünün dokunma alanı arkasına uzar %s" % [kim], kim == [true, false, true, false, false]])
	g.speed = 3
	m.akis = 3.0
	m.view.sel = null
	var bsy: Vector2 = ekr.call(50.0)
	var fare := func(bas: bool):
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = bas
		e.position = bsy
		e.global_position = bsy
		m._unhandled_input(e)
	fare.call(true)
	var yz: String = m.down_yazi
	ko.x += 3.0
	fare.call(false)
	ok.append(["basıldığı anda oradaki köylü seçilir, uzun basınca da onu anlatır (%s; seçilen %s, kenar oku %s, tüccar %s)" % [yz.get_slice("\n", 0), str(m.view.sel).left(60), ui.edge_hit(bsy) != null, g.trader_hit(m._to_world(bsy))], is_same(m.view.sel, ko) and yz.begins_with(ko.name)])
	for oq in g.vil:
		if yerler.has(oq.id):
			oq.x = yerler[oq.id].x
			oq.y = yerler[oq.id].y
	m.view.sel = null
	m.last_tap_t = -1000
	fare.call(true)
	fare.call(false)
	ok.append(["köylünün artık olmadığı yere dokununca o seçilmez", not is_same(m.view.sel, ko)])
	m.view.sel = null
	ko.path = []
	g.speed = hz0
	for n in g.vil.size():
		g.vil[n].hidden = gizli[n]
	await bekle()
	# öğretici düğmeleri: parmak boyu ve aralık; Atla sormadan kapatmaz
	ui.open_sheet(null)
	g.tut = 1
	ui.render_guide()
	await bekle()
	var ga: Rect2 = ui.guide_ok.get_global_rect()
	var gb: Rect2 = ui.guide_skip.get_global_rect()
	ok.append(["öğretici düğmeleri %s %s" % [ga.size, gb.size], gb.size.y >= 44 and gb.size.x >= 54])
	ui.guide_skip.pressed.emit()
	ok.append(["Atla önce sorar", g.tut == 1 and ui.onay_box.visible])
	ui.onay_box.visible = false
	ui.open_sheet(ui.build_sheet)
	ui.render_guide()
	ui.open_sheet(ui.jobs_sheet)
	ui.render_guide()
	ok.append(["yanlış panelde kısa öğretici: %s" % ui.guide_lbl.text, ui.guide_lbl.text.begins_with("Paneli kapat, İnşa")])
	ui.open_sheet(ui.build_sheet)
	ui.render_guide()
	ok.append(["inşa açıkken kısa öğretici: %s" % ui.guide_lbl.text, ui.guide_lbl.text.begins_with("Kulübe'yi seç: 18 odun") and ui.guide_lbl.text.length() < 45])
	ui.open_sheet(null)
	g.tut = -1
	ui.render_guide()
	ok.append(["biten hedefler tek satırda toplanır", hs.count("5 hedef tamamlandı") == 1 and not hs.has(g.goal_list()[0].name)])
