extends SceneTree
## Telefon ekranı denetimi: taşma, en küçük yazı, dokunma alanı, sade şerit.
## Kayıt dosyasına dokunur: XDG_DATA_HOME=/tmp/… ile koş (gerçek kayıt varsa çalışmaz).
const Kayit := preload("res://scripts/kayit.gd")
var ok := []

func bekle(n := 3) -> void:
	for i in n:
		await process_frame

func _init() -> void:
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
	ok.append(["hız düğmesi 2, 4, 1 döner %s" % [h], h == [2, 4, 1]])
	ui.hiz_b.pressed.emit()
	ui.dur_b.pressed.emit()
	var d0: int = g.speed
	ui.dur_b.pressed.emit()
	ok.append(["duraklat ve kaldığı hızla sürdür", d0 == 0 and g.speed == 2])
	# 5: bildirim en çok iki; uyarı sıradan haberin altında kaybolmaz
	for i in 5:
		ui.show_toast("Uyarı" if i == 0 else "Haber %d" % i, i == 0)
	var ts: Array = ui.toasts.get_children().filter(func(c): return not c.is_queued_for_deletion()).map(func(c): return c.get_meta("msg"))
	ok.append(["en çok iki bildirim, uyarı kalır %s" % [ts], ts == ["Uyarı", "Haber 4"]])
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
	Kayit.sil("user://ilk-ocak.json")
	var n := 0
	for o in ok:
		print("OK   " if o[1] else "HATA ", o[0])
		n += 1 if o[1] else 0
	print("sonuç: %d/%d" % [n, ok.size()])
	quit(0 if n == ok.size() else 1)
