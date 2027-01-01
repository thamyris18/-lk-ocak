extends SceneTree
## Bütün ekranların taraması: her pencere, sekme, kart ve olay açılır; taşan, kesilen, üst üste binen yazı ve düğme aranır.
## Koş: XDG_DATA_HOME=$(mktemp -d) godot --headless --path . -s tests/ekran_test.gd -- <en>x<boy> <arayüz 0-2> <yazı 0-2> [kayıt.json]
const Kayit := preload("res://scripts/kayit.gd")
var m
var ui
var g
var W := 844.0
var H := 390.0
var sorun := {}      # anahtar -> [ilk ekran, kaç ekranda]
var ekran := 0
var liste := false   # yalnız ekran adlarını yaz
## oyundaki en uzun haberler (yer tutucuları uzun adlarla)
const UZUN := [
	"Zanaatkâr Karatekin silahsız kaldı: taş uçlu mızrak kırıldı. Silahların ömrü var; atölyede alet ustası olursa eskiyenleri kırılmadan tamir eder.",
	"Atölyeden ilk silah çıktı: taş uçlu mızrak. Her avcı ve bekçi kendi silahını taşır; köylü kartında \"Silah\"tan seçebilirsin.",
	"Gözcüler haber getirdi: büyük bir akıncı ordusu 3 gün içinde burada olacak! Avcı, silah ve kule hazırla. Akıncılar kuzeydoğudan geliyor.",
	"Tarla az: 111 kişiye 180 kare tarla. Bu yıl 64 kare daha açılmazsa kışa yiyecek yetmeyebilir.",
	"BÜYÜK AKIN! Reisleriyle birlikte 22 savaşçı geliyor. Reis düşerse diğerleri kaçar.",
	"Yedek panoya kopyalandı ve İndirilenler'e yazıldı (ilk-ocak-yedek-gun1401.txt). Bir mesaja ya da nota yapıştırıp sakla.",
]

func bekle(n := 2) -> void:
	for i in n:
		await process_frame

func _init() -> void:
	if OS.get_environment("DIL") not in ["", "tr"]:   # Türkçenin yazım kuralları öteki dillerde aranmaz
		kotu = RegEx.create_from_string("%[ds]|<null>|\\bnull\\b|\\{[a-z0-9:|]*\\}|  \\S|\\(\\)|· ·")
	tara()

func not_et(tur: String, yazi: String, ad: String) -> void:
	var k := tur + " | " + yazi.replace("\n", "⏎").left(110)
	if sorun.has(k):
		sorun[k][1] += 1
	else:
		sorun[k] = [ad, 1]

func _ata(n: Node, tur: String) -> Node:
	var p := n.get_parent()
	while p != null and not (p.get_class() == tur):
		p = p.get_parent()
	return p

static func _yazi_eni(l: Control, t: String) -> float:
	var f: Font = l.get_theme_font("font")
	var e := 0.0
	for s in t.split("\n"):
		e = maxf(e, f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x)
	return e

## görünen dikdörtgen: kaydırma kutularının içinde kalan kısım
func _gorunen(c: Control) -> Rect2:
	var r := c.get_global_rect()
	var p := c.get_parent()
	while p != null:
		if p is Control and (p is ScrollContainer or p.clip_contents):
			r = r.intersection(p.get_global_rect())
		p = p.get_parent()
	return r

var kotu := RegEx.create_from_string("%[ds]|<null>|\\bnull\\b|\\d%|\\{[a-z]*\\}|  \\S|\\d\\.\\d{3}(?!\\d\\b)|\\b(er|ar)'|\\(0 |, ,|\\. ·| ,|\\(\\)|· ·|\\.\\.\\s| \\.[^.]|\\. ·")

func _alfa(c: Control) -> float:
	var a := 1.0
	var p: Node = c
	while p != null:
		if p is CanvasItem:
			a *= p.modulate.a
		p = p.get_parent()
	return a

func bak(ad: String) -> void:
	ekran += 1
	if liste:
		print("EKRAN ", ad)
	ui.refresh()
	await bekle(3)
	ui.fit_modals()
	await bekle(2)
	var yazilar := []
	var y := [ui]
	if ui.ileti != null:
		y.append(ui.ileti)   # pencere üstü ileti ayrı katmanda
	while not y.is_empty():
		var n: Node = y.pop_back()
		if n is CanvasItem and not n.visible:
			continue
		if n is CanvasLayer and not n.visible:
			continue
		y.append_array(n.get_children())
		if not (n is Control) or n.modulate.a < 0.02:
			continue
		var c: Control = n
		var r := c.get_global_rect()
		var gr := _gorunen(c)
		var t: String = (c.tr(c.text) if c.can_auto_translate() else c.text) if (c is Label or c is Button) else ""
		if c is PanelContainer and c.get_parent() is Control and r.size.x > 4 and _ata(c, "ScrollContainer") == null and _alfa(c) > 0.05:
			if r.position.x < -1.5 or r.end.x > W + 1.5 or r.position.y < -1.5 or r.end.y > H + 1.5:
				not_et("PENCERE TAŞAR", "%s %s" % [_adi(c), r], ad)
		if gr.size.x < 2 or gr.size.y < 2 or _alfa(c) < 0.05:
			continue
		if t.strip_edges() != "":
			if kotu.search(t) != null:
				not_et("METİN", t, ad)
			if r.position.x < -1 or r.end.x > W + 1:
				not_et("YAZI EKRAN DIŞI", t, ad)
			var sc := _ata(c, "ScrollContainer")
			if sc != null and r.end.x > sc.get_global_rect().end.x + 2 and sc.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
				not_et("YAZI PANELDEN TAŞAR", t, ad)
			var en := _yazi_eni(c, t)
			if c is Label:
				if c.autowrap_mode == TextServer.AUTOWRAP_OFF and en > r.size.x + 1.5:
					not_et("YAZI KESİK", t, ad)
				elif c.autowrap_mode != TextServer.AUTOWRAP_OFF:
					if c.get_line_count() > c.get_visible_line_count() and c.max_lines_visible > 0:
						not_et("SATIR KESİK", t, ad)
					if c.get_line_count() * c.get_line_height() > r.size.y + 6:
						not_et("SATIR SIĞMAZ", t, ad)
				# yanındaki düğmenin dar kutusundan taşan ad
				var bp := c.get_parent()
				if bp is Button and c.autowrap_mode == TextServer.AUTOWRAP_OFF and en > bp.size.x + 1:
					not_et("DÜĞME DAR", t, ad)
			elif c is Button:
				var sb: StyleBox = c.get_theme_stylebox("normal")
				if en > r.size.x - sb.get_minimum_size().x + 1.5 and c.icon == null and c.autowrap_mode == TextServer.AUTOWRAP_OFF:
					not_et("DÜĞME DAR", t, ad)
			yazilar.append([c, gr, t])
		if c is BaseButton and c.mouse_filter != Control.MOUSE_FILTER_IGNORE and not c.disabled and gr.size == r.size:
			if minf(r.size.x, r.size.y) < 29.0:
				not_et("KÜÇÜK DÜĞME", "%s %s" % [_adi(c), r.size.round()], ad)
	# üst üste binen yazılar
	for a in yazilar.size():
		for b in range(a + 1, yazilar.size()):
			var A: Array = yazilar[a]
			var B: Array = yazilar[b]
			if A[0].is_ancestor_of(B[0]) or B[0].is_ancestor_of(A[0]):
				continue
			var k: Rect2 = A[1].intersection(B[1])
			if k.size.x > 4 and k.size.y > 6:
				if _katman(A[0]) != _katman(B[0]):
					if ui.modal_open() or ui.tree.visible:
						continue   # pencere arkadakini zaten örter
				not_et("ÜST ÜSTE", "%s  ×  %s" % [A[2].left(40), B[2].left(40)], ad)
	# birkaç piksel için kayan pencere
	for md in ui.modals:
		if md[0].visible:
			var fark: float = md[2].get_combined_minimum_size().y - md[1].size.y
			if fark > 1 and fark < 34:
				not_et("AZICIK KAYAR", "%s %d" % [_adi(md[0]), fark], ad)

func _adi(c: Node) -> String:
	for k in ["text", "tooltip_text"]:
		if c.get(k) is String and c.get(k) != "":
			return c.get(k)
	var y := c.find_children("*", "Label", true, false)
	for l in y:
		if l.text != "":
			return "[%s]" % l.text.left(30)
	return str(c.get_class())

func _katman(c: Node) -> Node:
	var p := c
	var s: Node = c
	while p != null and p != ui:
		if p is PanelContainer:
			s = p
		p = p.get_parent()
	return s

func kapat() -> void:
	ui.open_sheet(null)
	m.set_mode("")
	m.view.sel = null
	for md in ui.modals:
		md[0].visible = false
	ui.newg.visible = false
	ui.ipu_box.visible = false
	g.event = null
	if ui.tree.visible:
		ui.tree.close()
	ui.haber_temizle()
	await bekle()

func kaydir(p: Control, ad: String) -> void:
	# uzun listelerin altını da gör
	for s: ScrollContainer in p.find_children("*", "ScrollContainer", true, false):
		if not s.is_visible_in_tree() or s.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
			continue
		var i := 1
		var son := -1
		while i < 14:
			s.scroll_vertical = int(i * s.size.y * 0.85)
			await bekle(1)
			if s.scroll_vertical == son:
				break
			son = s.scroll_vertical
			await bak(ad + " ↓%d" % i)
			i += 1
		s.scroll_vertical = 0

func tara() -> void:
	await process_frame
	var arg := OS.get_cmdline_user_args()
	if Kayit.var_mi("user://ilk-ocak.json"):
		print("gerçek kayıt var, test çalışmadı")
		quit(1)
		return
	var bo: PackedStringArray = (arg[0] if arg.size() > 0 else "844x390").split("x")
	root.size = Vector2i(int(bo[0]), int(bo[1]))
	liste = arg.size() > 4
	var yol: String = arg[3] if arg.size() > 3 else "res://tests/eski_kayit.json"
	Kayit.yaz("user://ilk-ocak.json", FileAccess.get_file_as_string(yol))
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await bekle(4)
	ui = m.ui
	g = m.g
	m.cfg_set("ui", int(arg[1]) if arg.size() > 1 else 1)
	m._fit_ui()
	m.cfg_set("yazi", int(arg[2]) if arg.size() > 2 else 0)   # -1 küçük (ilk açılıştaki boy) … 2 çok büyük
	m.cfg_set("serit", int(OS.get_environment("SERIT")))   # SERIT=1: büyük bilgi şeridi
	await bekle(4)
	var vr: Rect2 = m.get_viewport().get_visible_rect()
	W = vr.size.x
	H = vr.size.y
	print("ekran %s → %d×%d, köy %d kişi gün %d çağ %d" % [bo, W, H, g.vil.size(), g.day, g.age])
	g.speed = 0
	await bak("açılış (kayıtlı)")
	ui.show_acilis(true)
	await bekle(4)
	await bak("açılış (ilk)")
	ui.open_newg()
	ui.ustte(ui.newg)
	for sk in Game.SCEN:
		ui.newg_scen = sk
		ui._sync_newg()
		await bak("yeni kabile " + sk)
	await kaydir(ui.newg, "yeni kabile")
	ui.acilis.visible = false
	await kapat()
	# ana ekran: öğretici, görevler, ipuçları, bildirim
	for t in ui.TUT.size():
		g.tut = t
		ui.refresh()
		await bak("öğretici %d" % (t + 1))
	for t in ui.TUT.size():
		for sy in [ui.build_sheet, ui.jobs_sheet]:
			g.tut = t
			ui.open_sheet(sy)
			g.tut = t   # panel açılınca selamlama kendiliğinden geçer
			ui.render_guide()
			if g.tut == t and ui._tut_kisa() != "":
				await bak("öğretici %d + panel" % (t + 1))
			await kapat()
	g.tut = -1
	await kapat()
	ui.refresh()
	await bak("ana ekran")
	ui.show_toast("Kabile bir ustasını yitirdi: çok uzun bir uyarı cümlesi iki satıra sarılır.", true)
	ui.show_toast("Başarım kazanıldı: Kapımız açık · 10 göçmen kabul et", false)
	await bekle(20)
	await bak("ana ekran + bildirim")
	for q in g._quest_pool():
		q.merge({"kp": 2, "exp": 9999})
		g.quests = [q]
		ui.render_guide()
		await bak("görev " + str(q.name))
	await kapat()
	# her yapının inşa listesinde düğmesi olsun (toprak set listede yoktu, hiç kurulamıyordu)
	var listede := {}
	for bk in ui.BCAT:
		for k in ui.BCAT[bk].k:
			listede[k] = 1
			if not ui.build_btns.has(k):
				not_et("DÜĞMESİ YOK", k, "inşa " + bk)
	for k in Game.BD:
		if k != "fire" and not listede.has(k):
			not_et("LİSTEDE YOK", k, "inşa")
	# paneller
	for bk in ui.BCAT:
		if not ui.build_sheet.visible:
			ui.open_sheet(ui.build_sheet)
		ui._set_bcat(bk)
		await bak("inşa " + bk)
		await kaydir(ui.build_sheet, "inşa " + bk)
	await kapat()
	ui.open_sheet(ui.jobs_sheet)
	ui.render_jobs()
	await bak("işçiler")
	ui.kilit_b.pressed.emit()
	await kaydir(ui.jobs_sheet, "işçiler")
	await kapat()
	for kt in ui.KTABS:
		ui.open_kabile(kt[0])
		await bak("kabile " + kt[0])
		await kaydir(ui.kab_sheet, "kabile " + kt[0])
	await kapat()
	# gelişim: her buluşun ayrıntısı, gelenekler
	var cag: int = g.age
	ui.tree.open()
	await bekle(3)
	for x in Game.TECH:
		ui.tree.sel = x.k
		ui.tree.key = ""
		ui.tree.refresh()
		await bak("buluş " + x.k)
	ui.tree.set_tab("trad")
	ui.tree.refresh()
	await bak("gelenekler")
	await kaydir(ui.tree, "gelenekler")
	# arayışlar: seçim (bütün yollar üçer üçer; alınabilir, bilgi yetmiyor, mal yetmiyor), süren iş, bütün yollar öğrenilmiş
	var ar0: Dictionary = g.arayis.duplicate(true)
	g.age = 0
	ui.tree.refresh()
	if not ui.tree.tabs.ara.disabled:
		not_et("SEKME AÇIK KALMIŞ", "Arayışlar", "Eski Taş")
	g.age = maxi(2, cag)
	ui.tree.set_tab("ara")
	var ar_kp: int = g.kp
	var ar_st: Dictionary = g.st.duplicate()
	var ayl := Game.Ara.T.keys()
	for q in range(0, ayl.size(), 3):
		g.arayis = Game.Ara.bos()
		g.arayis.sec = ayl.slice(q, q + 3)
		for hal in ["", "bilgi yok", "mal yok"]:
			g.kp = 0 if hal == "bilgi yok" else 999
			for mk in g.st:
				g.st[mk] = 0 if hal == "mal yok" else 9999
			ui.tree.key = ""
			ui.tree.refresh()
			ui.refresh()   # alttaki düğmenin sayısı da yeni bilgiyle ölçülsün
			await bekle(2)
			await bak("arayış seçimi %s %s" % [", ".join(g.arayis.sec), hal])
	g.kp = ar_kp
	g.st = ar_st
	for q in ayl.size():
		g.arayis.kad[ayl[q]] = 1 + q % Game.Ara.EN
	g.arayis.sec = []
	g.arayis.k = "kama"
	g.arayis.v = int(g.vil[0].id)
	g.arayis.bas = g.day - 2
	g.arayis.bit = g.day + 5
	ui.tree.refresh()
	await bak("arayış sürüyor")
	await kaydir(ui.tree, "arayış sürüyor")
	g.arayis = ar0
	g.age = cag
	ui.tree.set_tab("tech")
	await kapat()
	# köyün istekleri: Kabile › Durum kutusu ve isteyen köylünün kartı
	var is0: Dictionary = g.istek.duplicate(true)
	for ik in Game.Ist.MAL.keys() + Game.Ist.YAPI.keys():
		g.istek = Game.Ist.bos()
		if not Game.Ist.yeni(g, ik):
			not_et("İSTEK GELMİYOR", ik, "istekler")
			continue
		ui.open_kabile("durum")
		await bak("istek " + ik)
		await kapat()
		m.view.sel = g.vil_by_id(int(g.istek.l[0].v))
		ui._card()
		await bak("istek kartı " + ik)
		await kapat()
	g.istek = is0
	# töreler: her birinin ayrıntısı düğmenin altında açılır
	for tk in Game.TORE:
		ui.open_kabile("kural")
		ui.tore_sel = tk
		ui.render_tore()
		await bekle(3)
		await bak("töre " + tk)
	await kaydir(ui.kab_sheet, "töre ayrıntısı")
	ui.tore_sel = ""
	ui.render_tore()
	await kapat()
	# üst şerit açıklamaları: olağan, boş ve dolu hâl
	var es: Dictionary = g.st.duplicate()
	for hal in ["olağan", "boş", "dolu"]:
		for k in ["w", "s", "f", "wa", "yk"]:
			g.st[k] = es[k] if hal == "olağan" else (0 if hal == "boş" else 9999)
		for k in ["f", "wa", "w", "yk", "s", "p", "h", "gun"]:
			ui.acikla(k, ui.gok if k == "gun" else ui.lbl[k])
			await bak("açıklama %s %s" % [k, hal])
			ui.acik_box.visible = false
	for k in ["w", "s", "f", "wa", "yk"]:
		g.st[k] = es[k]
	await kapat()
	# pencereler
	ui.open_menu()
	await bak("menü")
	await kapat()
	for pn in [["kayıtlar", func(): ui.render_slots(); ui.slot_box.visible = true, "slot_box"], ["yedek", func(): ui.bak_box.visible = true, "bak_box"], ["ayarlar", func(): ui.render_cfg(); ui.cfg_box.visible = true, "cfg_box"], ["istatistik", func(): ui.render_stats(); ui.stat_box.visible = true, "stat_box"], ["depo", func(): ui.show_depo(), "depo_box"], ["nasıl", func(): ui.show_nasil(), "nasil_box"], ["sınav", func(): ui.show_sinav(), "sinav_box"], ["sefer", func(): ui.show_sefer(), "sef_box"], ["günlük kişi", func(): ui.render_vlog(g.vil[0]); ui.vlog_box.visible = true, "vlog_box"], ["dönüş", func(): ui.show_back("Hoş geldin"), "back_box"]]:
		pn[1].call()
		await bak(pn[0])
		if ui.get(pn[2]) != null:
			await kaydir(ui.get(pn[2]), pn[0])
		await kapat()
	for hk in ["yapim", "gizli", "lisans"]:
		ui.show_hakkinda(hk)
		await bak("hakkında " + hk)
		await kapat()
	# tam sürüm penceresi: denemede, çağ eşiğinde, kilitli köyde
	m.satin.kur(true, true)
	m.satin.fiyat = "1 149,99 TL"
	m._satin_degisti()
	ui.open_menu()
	await bak("menü deneme")
	await kapat()
	for esk in [false, true]:
		ui.show_tam(esk)
		await bak("tam sürüm " + ("eşik" if esk else "menü"))
		await kapat()
	ui.show_acilis(true)
	await bak("açılış deneme")
	ui.acilis.visible = false
	var cg: int = g.age
	g.age = 2
	ui.show_tam()
	await bak("tam sürüm kilitli")
	g.age = cg
	m.satin.kur(false)
	m._satin_degisti()
	await kapat()
	ui.oyku_ac()
	await bak("öykü")
	await kaydir(ui.oyk.kutu, "öykü")
	await kapat()
	ui._oyk().sor("Köyün adı", "Kızıl Kaya", true, func(_s): pass)
	await bak("ad sor")
	await kapat()
	# onay pencereleri, yedek özeti, açık haritanın Kayıtlar'ı, ilk kış kartı
	m.slot_save(1)
	ui.render_slots()
	ui.slot_box.visible = true
	ui._yuvaya(1)
	await bak("yuvanın üstüne yaz")
	await kapat()
	var yk: Dictionary = m.yedek_coz(m.backup_code())
	ui.onay("Yedeği geri yükle", m.yedek_ozet(yk.d), "Geri yükle", func(): pass)
	await bak("yedek özeti")
	await kapat()
	m.geri_rapor = [["Köy geri geldi: Kızıl Kaya · gün 210, 111 kişi", false], ["1. yuva yazılamadı (yer kalmamış olabilir), eldeki duruyor", true], ["2. yuva yedekte bozuk, boş kaldı", true]]
	ui.backup_result("")
	await bak("yedek sonucu")
	await kapat()
	ui.sakla_sor(func(): pass)
	await bak("köy saklanamadı")
	await kapat()
	m.demo = true
	ui.render_slots()
	ui.slot_box.visible = true
	await bak("kayıtlar (açık harita)")
	m.demo = false
	await kapat()
	var no: Array = g.vil.map(func(v): return str(int(v.id)))
	g.stats.ilk = {"n0": 5, "yk": {no[0]: 124}, "f": {no[1]: 310}, "ad": {no[0]: g.vil[0].name, no[1]: g.vil[1].name}, "olen": ["Bozkurt", "Yıldız", "Gökçe", "Alaz", "Umay"], "sec": ["Kuzeyden gelen göçmenler", "Kabileye katılsınlar"], "son": {"n": g.vil.size(), "yk": 12, "f": 40, "kim": g.vil.map(func(v): return int(v.id)), "gor": true}}
	ui.show_ilkkis()
	await bak("ilk kışımız")
	await kaydir(ui.ilk_box, "ilk kışımız")
	await kapat()
	var cag0: int = g.age
	for a in [1, 4]:
		g.age = a
		ui.show_yollar()
		await bak("kazanmanın üç yolu %d" % a)
		await kaydir(ui.yol_box, "kazanmanın üç yolu %d" % a)
		await kapat()
	g.age = cag0
	for a in [1, 2, 3, 4]:
		ui.show_age(a)
		await bak("çağ töreni %d" % a)
		await kapat()
	# olay kartları: kaynak koddaki bütün kimlikler
	var kod := FileAccess.get_file_as_string("res://scripts/game.gd")
	var ids := {}
	for q in RegEx.create_from_string("\\n\\t\\t\"([a-z]+_?[a-z_]*)\":\\n\\t\\t\\te").search_all(kod):
		ids[q.get_string(1)] = 1
	var bos := []
	var g0 := kod.find("func make_event(")
	for q in RegEx.create_from_string("\\n\\t\\t\"([a-z_]+)\"").search_all(kod.substr(g0, kod.find("func resolve_event(") - g0)):
		ids[q.get_string(1)] = 1
	var ti: int = int(g.tribes[0].id) if not g.tribes.is_empty() and g.tribes[0].has("id") else 0
	for id in ids:
		var e: Dictionary = g.make_event(id, ti)
		if e.is_empty() or not e.has("t"):
			bos.append(id)
			continue
		g.event = e
		ui.render_event()
		await bak("olay " + id)
		await kapat()
	await imece_kartlari()
	var Saga = load("res://scripts/saga.gd")
	var saga0: Dictionary = g.saga
	for s in Saga.SAGA:
		for bi in s.ch.size():
			for fl in [[]] + s.ch[bi].get("v", {}).keys().map(func(v): return [v]):
				g.saga = saga0.duplicate(true)
				g.saga.k = s.k
				g.saga.c = bi
				g.saga.ph = "kart"
				g.saga.fl = fl
				var e: Dictionary = Saga.kart(g)
				if e.is_empty():
					bos.append("%s %d" % [s.k, bi])
					continue
				g.event = e
				ui.render_event()
				await bak("hikâye %s %d %s" % [s.k, bi + 1, fl])
				await kapat()
	g.saga = saga0
	var Sef = load("res://scripts/sefer.gd")
	var ex0 = g.exped
	g.exped = {"m": g.vil.slice(0, 3), "y": "yaban", "gd": []}
	for sy in Sef.YER:
		g.exped.y = sy
		g.exped.yer = sy
		for sk in Sef.KART:
			g.event = Sef.kart_yap(g, sk)
			ui.render_event()
			await bak("sefer kartı " + sk)
			await kapat()
		break
	g.exped = ex0
	print("açılmayan kartlar: ", bos)
	# seçim kartları: her yapıdan biri, köylü, çocuk, hayvan, kaynak
	var gor := {}
	var c0: Dictionary = g.bld.filter(func(b): return b.k == "fire")[0]
	for bk in Game.BD:
		var b = null
		for q in g.bld:
			if q.k == bk and q.done:
				b = q
				break
		if b == null and bk != "field" and not bk in ["kopru", "kapi", "iskele", "set"]:
			b = g.add_bld(bk, c0.i + 3, c0.j + 3, true)
		if b == null:
			continue
		gor[bk] = b
		m.view.sel = b
		ui._card()
		await bak("kart " + bk)
		b.done = false
		ui._card()
		await bak("kart yarım " + bk)
		b.done = true
	for v in [g.vil[0], g.vil.filter(func(q): return q.age < 14 if q.has("age") else false).slice(0, 1), g.vil[-1]]:
		if v is Array:
			if v.is_empty():
				continue
			v = v[0]
		m.view.sel = v
		ui._card()
		await bak("kart köylü")
		ui.acts_role = true
		ui.acts_key = ""
		ui._card()
		await bak("kart iş ver")
		ui.acts_role = false
	for w in g.wild.slice(0, 40) + g.dogs.slice(0, 1):
		if gor.has("w" + str(w.get("k", ""))):
			continue
		gor["w" + str(w.get("k", ""))] = 1
		m.view.sel = w
		ui._card()
		await bak("kart hayvan " + str(w.get("k", "köpek")))
	while g.dogs.size() < 2:   # köpek ve yavru kartı
		g.dogs.append(Game.Kpk.kur(g, g.kopek_yap(c0.i + 2.0, c0.j + 2.0), not g.dogs.is_empty()))
	g.dogs[1].dg = g.day
	for w in g.dogs.slice(0, 2):
		m.view.sel = w
		ui._card()
		await bak("kart köpek " + w.nm)
	await kapat()
	# yerleştirme kutusu
	for bk in Game.BD:
		if bk == "fire":
			continue
		m.set_mode(bk)
		ui.refresh()
		await bak("yerleştir " + bk)
	m.set_mode("yik")
	await bak("yıkım")
	await kapat()
	# haberler: oyundaki en uzun yazılar olağan kutuda ve pencerenin üstünde kesilmeden sığmalı
	for uz in UZUN:
		for uyari in [false, true]:
			ui.haber_temizle()
			ui.haber_ver(uz, uyari)
			for i in 6:
				ui.haber_ver("Sıradaki haber %d" % i, false)
			await bak("haber " + uz.left(20))
			ui.haber_temizle()
			ui.bak_box.visible = true
			ui.show_toast(uz, uyari)
			await bekle()
			await bak("pencere iletisi " + uz.left(20))
			ui.ileti.kutu.hide()
			ui.bak_box.visible = false
	await kapat()
	# tüccar, akın düğmesi, zafer ve yenilgi
	if g.has_method("spawn_trader"):
		g.spawn_trader()
	if g.trader != null:
		ui.open_trade()
		await bak("tüccar")
		await kaydir(ui.trade_sheet, "tüccar")
		await kapat()
	else:
		print("tüccar açılamadı")
	for sk in Game.SCEN:
		g.scen = sk
		for kz in [true, false]:
			g.won = kz
			g.lost = not kz
			g.stats.erase("ack")
			ui.render_win()
			await bak("son %s %s" % [sk, kz])
			ui.win_box.visible = false
	g.won = false
	g.lost = false
	eksik_yaz()
	for k in sorun:
		print("SORUN ", k, "  (", sorun[k][0], ", ", sorun[k][1], " ekran)")
	print("sonuç: %d ekran, %d sorun" % [ekran, sorun.size()])
	quit(0)

## DIL=en DIL_EKSIK=<dosya>: çevrilemeyen yazılar dosyaya
static func eksik_yaz() -> void:
	var o = load("res://scripts/ceviri.gd").o
	if o == null or not OS.has_environment("DIL_EKSIK"):
		return
	var f := FileAccess.open(OS.get_environment("DIL_EKSIK"), FileAccess.WRITE)
	for k in o.eksik:
		f.store_line(k.replace("\n", "\\n") + "\t" + str(o.eksik[k]).replace("\n", "\\n"))

## imece: sekmenin bütün hâlleri, haritadaki kartlar, olay kartları
func imece_kartlari() -> void:
	var I = load("res://scripts/imece.gd")
	var i0: Dictionary = g.imece
	var s0: Dictionary = g.st.duplicate()
	var c0: int = g.age
	var bul: Array = g.tribes.map(func(t): return t.found)
	g.age = 4
	for r in g.st:
		g.st[r] = maxi(int(g.st[r]), 6000)
	for t in g.tribes:
		t.found = true
	g.imece = I.bos()
	g.imece.tan = true
	await kapat()
	if I.oner(g, "tapinak") == "":
		ui.imece_goster(g.imece.aday)
		await bak("imece yer tapınak")
		I.tap_basla(g)
	for tp in I.TIP:
		if I.oner(g, tp) == "":
			ui.imece_goster(g.imece.aday)
			await bak("imece yer " + tp)
			g.imece.koy.append({"i": g.imece.aday.i, "j": g.imece.aday.j, "hk": "yavru", "tip": tp, "ad": I.TIP[tp].ad[1], "n": 34.0, "bag": 62.0, "sv": 3, "kur": g.day, "mal": g.day + 4, "kopuk": tp == "dag", "bas": "Karatekin"})
			ui.imece_goster(g.imece.koy[-1])
			await bak("imece köy " + tp)
	if g.imece.koy.size() > 3:
		g.imece.koy.pop_back()
	if not g.imece.tap.is_empty():
		for ev in 5:
			g.imece.tap.ev = ev
			for on in [true, false]:
				g.imece.tap.on = on and ev < 4
				ui.imece_goster(g.imece.tap)
				await bak("imece tapınak %d %s" % [ev, on])
				ui.open_kab_tab("imece")
				await bak("imece sekme %d %s" % [ev, on])
				if on:
					await kaydir(ui.kab_sheet, "imece sekme %d" % ev)
	for h in I.hedefler(g):
		for r in ["ta", "w", "s"]:
			for ni in I.NIYET:
				ui.ime_box.kh = h.h
				ui.ime_box.kr = r
				ui.ime_box.ki = ni
				ui.ime_box.kb = 2
				ui.ime_box.yenile()
				await bekle(1)
				await bak("imece kervan %s %s %s" % [h.n, r, ni])
	await kapat()
	var L := []
	for q in g.imece.koy:
		for k in I.IST:
			L.append(I.istek(g, q, k))
	g.imece.tan = false
	L.append(I.kart(g))
	for ev in range(4):
		g.event = null
		g.imece.tap.ev = ev
		g.imece.tap.on = true
		I._asama(g)
		L.append(g.event)
	for e in L:
		g.event = e
		ui.render_event()
		await bak("imece kart " + str(e.t))
	g.event = null
	ui.render_event()
	g.imece = i0
	g.st = s0
	g.age = c0
	for i in bul.size():
		g.tribes[i].found = bul[i]
	I.engel_kur(g)
	main_sel()

func main_sel() -> void:
	m.view.sel = null
