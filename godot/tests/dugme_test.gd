extends SceneTree
## Sessiz düğme araması: her pencere, panel ve kart açılır, görünen bütün düğmelere tek tek basılır;
## ekranda hiçbir şey değişmiyorsa (yazı, düğme, pencere, kamera, kip, görünen bildirim) yazılır: oyuncu "basmadı mı?" der.
## Zaten seçili olan sekme ve seçenekler sayılmaz. SADECE="işçiler" ortam değişkeni tek ekranı dener.
## Koş: XDG_DATA_HOME=$(mktemp -d) godot --headless --path . -s tests/dugme_test.gd -- [kayıt.json] [parça/kaç]
const Kayit := preload("res://scripts/kayit.gd")
var m
var ui
var g
var sessiz := {}
var basilan := {}
var toplam := 0
var parca := 0
var kac := 1

func bekle(n := 2) -> void:
	for i in n:
		await process_frame

func _init() -> void:
	kos()

func _gorunur(c: Node) -> bool:
	return c is CanvasItem and c.is_visible_in_tree()

func _alfa(c: Node) -> float:
	var a := 1.0
	var p := c
	while p != null:
		if p is CanvasItem:
			a *= p.modulate.a
		p = p.get_parent()
	return a

## ekranda oyuncunun görebildiği her şeyin özeti
func ozet() -> String:
	var o := PackedStringArray()
	var y: Array = [m]
	while not y.is_empty():
		var n: Node = y.pop_back()
		if (n is CanvasItem or n is CanvasLayer) and not n.visible:
			continue
		if n is Control and n.modulate.a < 0.02:
			continue
		y.append_array(n.get_children())
		if not (n is Control):
			continue
		if n is Label or n is LineEdit:
			o.append("L" + n.text)
		elif n is Button:
			o.append("B%s%s%s" % [n.text, n.button_pressed, n.disabled])
		elif n is Range:
			o.append("R%s" % n.value)
		elif n is ScrollContainer:
			o.append("S%d" % n.scroll_vertical)
		elif n is PanelContainer or n is TextureRect or n is ColorRect:
			o.append(str(n.get_class()))
	o.sort()
	o.append(str([m.view.mode, m.cfg, m.cam.position.round() if m.get("cam") != null else 0, m.cam.zoom if m.get("cam") != null else 0, g.speed, m.view.temiz, ui.visible]))
	var s = m.view.sel
	o.append("sel" + (str(s.get("i", s.get("id", s.get("k", "")))) if s is Dictionary else str(s)))
	return "|".join(o)

func dugmeler() -> Array:
	var o := []
	var y: Array = [m]
	while not y.is_empty():
		var n: Node = y.pop_back()
		if (n is CanvasItem or n is CanvasLayer) and not n.visible:
			continue
		if n is Control and n.modulate.a < 0.02:
			continue
		y.append_array(n.get_children())
		if n is BaseButton and not n.disabled and n.mouse_filter != Control.MOUSE_FILTER_IGNORE and n.is_visible_in_tree():
			o.append(n)
	return o

func adi(c: Node) -> String:
	if c.get("text") is String and c.text != "":
		return c.text
	for l in c.find_children("*", "Label", true, false):
		if l.text != "":
			return "[%s]" % l.text.left(40)
	if c is Control and c.tooltip_text != "":
		return "<%s>" % c.tooltip_text.left(30)
	return "%s@%s" % [c.get_class(), c.get_global_rect().position.round()]

func yukle() -> void:
	m.slot_load(1, true)
	g = m.g
	g.speed = 0
	g.tut = -1
	kapat()

func kapat() -> void:
	ui.open_sheet(null)
	m.set_mode("")
	m.view.sel = null
	for md in ui.modals:
		md[0].visible = false
	ui.newg.visible = false
	ui.ipu_box.visible = false
	g.event = null
	if ui.acilis != null:
		ui.acilis.visible = false
	if ui.tree.visible:
		ui.tree.close()
	if m.kart_k != null:
		m.kart_k.queue_free()
		m.kart_k = null
	if m.photo != null and m.photo.visible:
		m.photo_mode(false)
	ui.visible = true
	ui.haber_temizle()

## düğmenin yeri: aynı düğmeyi yeniden açılan ekranda bulmak için
func anahtar(b: Node, ekran: String) -> String:
	var p := ""
	var n: Node = b
	var d := 0
	while n != null and n != m and d < 5:
		p += "%d." % n.get_index()
		n = n.get_parent()
		d += 1
	return ekran + "|" + adi(b).left(24) + "|" + p

func ekranda(ad: String, ac: Callable, en_cok := 60) -> void:
	toplam += 1
	if toplam % kac != parca:
		return
	var sad := OS.get_environment("SADECE")
	if sad != "" and not ad.begins_with(sad):
		return
	var n := 0
	while n < en_cok:
		yukle()
		await bekle(1)
		await ac.call()
		ui.refresh()
		await bekle(3)
		var b: BaseButton = null
		var an := ""
		for q in dugmeler():
			var a := anahtar(q, ad)
			if not basilan.has(a):
				b = q
				an = a
				break
		if b == null:
			return
		n += 1
		basilan[an] = 1
		var isim := adi(b)
		if b.toggle_mode and b.button_pressed and b.button_group == null and not (b.get_script() != null and b.get_script() == ui.Stil.Anahtar):
			continue   # açık sekme, seçili seçenek
		var o0 := ozet()
		if b.toggle_mode:
			b.button_pressed = not b.button_pressed
		ui.dokun_kare = Engine.get_process_frames()   # gerçek dokunuş gibi
		b.pressed.emit()
		await bekle(2)
		if is_instance_valid(ui):
			ui.refresh()
			await bekle(1)
		var ani := ozet()   # "Emin misin?" gibi kısa süren cevaplar
		if not is_instance_valid(m) or not is_instance_valid(ui):
			print("  oyun kapandı: ", ad, " / ", isim)
			return
		g = m.g
		ui.refresh()
		await bekle(14)
		var o1 := ozet()
		if o0 == o1 and o0 == ani:
			sessiz["%s  →  %s" % [ad, isim]] = 1
			print("SESSİZ  ", ad, "  →  ", isim)
			if OS.get_environment("SADECE") != "":
				print("    ", dugmeler().map(func(x): return adi(x)), " | ", str(o1).left(200))

func kos() -> void:
	await process_frame
	var arg := OS.get_cmdline_user_args()
	if Kayit.var_mi("user://ilk-ocak.json"):
		print("gerçek kayıt var, test çalışmadı")
		quit(1)
		return
	root.size = Vector2i(844, 390)
	var yol: String = arg[0] if arg.size() > 0 else "res://tests/eski_kayit.json"
	if arg.size() > 1:
		parca = int(arg[1].split("/")[0])
		kac = int(arg[1].split("/")[1])
	Kayit.yaz("user://ilk-ocak.json", FileAccess.get_file_as_string(yol))
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await bekle(4)
	ui = m.ui
	g = m.g
	m.cfg_set("yazi", -1)
	m._fit_ui()
	g.speed = 0
	kapat()
	m.slot_save(1)
	await ekranda("ana", func(): pass)
	for bk in ui.BCAT:
		await ekranda("inşa " + bk, func(): ui.open_sheet(ui.build_sheet); ui._set_bcat(bk))
	await ekranda("işçiler", func(): ui.open_sheet(ui.jobs_sheet); ui.render_jobs(), 90)
	for kt in ui.KTABS:
		await ekranda("kabile " + kt[0], func(): ui.open_kabile(kt[0]), 50)
	for tb in ["tech", "trad", "ara"]:
		await ekranda("gelişim " + tb, func(): ui.tree.open(); await bekle(2); ui.tree.set_tab(tb); ui.tree.refresh(), 60)
	await ekranda("menü", func(): ui.open_menu(), 14)
	await ekranda("kayıtlar", func(): ui.render_slots(); ui.slot_box.visible = true, 14)
	await ekranda("yedek", func(): ui.bak_box.visible = true, 6)
	await ekranda("ayarlar", func(): ui.render_cfg(); ui.cfg_box.visible = true, 60)
	await ekranda("istatistik", func(): ui.render_stats(); ui.stat_box.visible = true, 14)
	await ekranda("nasıl", func(): ui.show_nasil(), 30)
	for hk in ["yapim", "gizli", "lisans"]:
		await ekranda("hakkında " + hk, func(): ui.show_hakkinda(hk), 12)
	await ekranda("tam sürüm", func(): m.satin.kur(true, true); m._satin_degisti(); ui.show_tam(true), 8)
	m.satin.kur(false)
	m._satin_degisti()
	await ekranda("öykü", func(): ui.oyku_ac(), 12)
	await ekranda("ad sor", func(): ui.koy_adi(), 8)
	await ekranda("yeni kabile", func(): ui.open_newg(), 50)
	await ekranda("açılış", func(): ui.show_acilis(true), 10)
	# köy kartı gerçek bir çizim bekler: ekransız koşuda atlanır (tarayıcıda elle denenir)
	await ekranda("köy kartı", func(): await m.koy_karti(), 0 if DisplayServer.get_name() == "headless" else 6)
	await ekranda("fotoğraf", func(): m.photo_mode(true), 6)
	await ekranda("tüccar", func():
		if g.trader == null:
			g.spawn_trader()
		ui.open_trade(), 40)
	await ekranda("sefer", func(): ui.show_sefer(), 30)
	await ekranda("sınav", func(): ui.show_sinav(), 10)
	await ekranda("depo", func(): ui.show_depo(), 14)
	await ekranda("ilk kış", func():
		if not g.Ilk.var_mi(g):   # anısı olmayan eski kayıtta oyun bu kartı açmaz: bir yıl yazılır
			var bugun: int = g.day
			g.day = 1
			g.Ilk.basla(g)
			g.Ilk.say(g, g.vil[0], "yk", 40)
			g.Ilk.say(g, g.vil[1], "f", 30)
			g.day = g.Ilk.YIL
			g.Ilk.bahar(g)
			g.day = bugun
		ui.show_ilkkis(), 10)
	await ekranda("kazanmanın üç yolu", func(): ui.show_yollar(), 10)
	var c0: Dictionary = g.bld.filter(func(b): return b.k == "fire")[0]
	for bk in Game.BD:
		await ekranda("yapı " + bk, func():
			var b = null
			for q in g.bld:
				if q.k == bk and q.done:
					b = q
					break
			if b == null and bk != "field" and not bk in ["kopru", "kapi", "iskele", "set"]:
				b = g.add_bld(bk, c0.i + 3, c0.j + 3, true)
			if b != null:
				m.view.sel = b
				ui._card(), 16)
	await ekranda("köylü", func(): m.view.sel = g.vil[0]; ui._card(), 20)
	await ekranda("köylü iş", func(): m.view.sel = g.vil[1]; ui.acts_role = true; ui.acts_key = ""; ui._card(), 30)
	await ekranda("ağaç", func():
		for o in g.res_at:
			if o != null and o.k == "tree" and o.amt > 0:
				m.view.sel = o
				break
		ui._card(), 14)
	await ekranda("taş", func():
		for o in g.res_at:
			if o != null and o.k == "rock" and o.amt > 0:
				m.view.sel = o
				break
		ui._card(), 14)
	for w in ["deer", "wolf", "boar", "mammoth", "goat", "sheep"]:
		await ekranda("hayvan " + w, func():
			for q in g.wild:
				if q.get("t", q.get("k", "")) == w:
					m.view.sel = q
					break
			ui._card(), 10)
	for bk in ["hut", "field", "wall", "road", "path"]:
		if Game.BD.has(bk):
			await ekranda("yerleştir " + bk, func(): m.set_mode(bk), 20)
	await ekranda("yıkım", func(): m.set_mode("yik"), 14)
	print("sonuç: %d ekran, %d düğme, %d sessiz" % [toplam, basilan.size(), sessiz.size()])
	quit(0 if sessiz.is_empty() else 1)
