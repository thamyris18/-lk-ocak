extends Node2D
## Ana sahne: oyunu kurar, kamerayı ve dokunmatik girişi yönetir, gece-gündüz ışığını ve kaydı yapar.

const Kayit := preload("res://scripts/kayit.gd")
const SAVE := "user://ilk-ocak.json"
const CFG := "user://ilk-ocak-ayar.json"
const UIK := [1.15, 1.0, 0.87]      # arayüz: küçük, normal, büyük (taban yüksekliği çarpanı)
## bütün boylar en küçükten başlar (yazi -1, serit 0, ui 0): isteyen Ayarlar'dan büyütür. boy: bu kuraldan önceki ayar dosyası tanınsın
var cfg := {"boy": 1, "dil": "", "yazi": -1, "serit": 0, "mini_tum": false, "mini_acik": true, "gorev_acik": true, "ui": 0, "edges": true, "pause_bg": true, "quiet": true, "night": true, "fx": true, "shad": true, "glowfx": true, "ipucu": true, "music": 2, "sfx": 2, "pil": false, "titre": true, "renk": false, "yavas": true}
var audio: Node
var bg_paused := false
var g := Game.new()
var satin := preload("res://scripts/satin.gd").new()   # deneme / tam sürüm
var iz: MultiMeshInstance2D
var ground: Node2D
var fog: Node2D
var glow: Node2D
var photo: CanvasLayer
var view: Node2D
var ui: CanvasLayer
var cam: Camera2D
var light: CanvasModulate
var post: ColorRect
var post_mat: ShaderMaterial
var touches := {}
var pinch_d := 0.0
var pinch_z := 1.0
var pinch_w := Vector2.ZERO   # iki parmak arasındaki dünya noktası: yakınlaşırken parmakların altında kalır
var down_pos := Vector2.ZERO
var pressed := false
var moved := false
var down_t := 0.0        # basılı kalınan süre (sn): uzun basma için. Kare kare sayılır ki oyun bir an takılınca kısa dokunuş uzun sayılmasın
var lp_fired := false    # bu basışta bilgi balonu açıldı
var down_v = null        # basıldığı anda parmağın altındaki köylü: hızlı akışta parmak kalkana kadar uzaklaşır
var down_yazi := ""      # basıldığı anda orada olanın bilgi balonu
var last_tap_t := -1000  # çift dokunma
var last_tap_p := Vector2.ZERO
var z_anim := false      # yumuşak yakınlaşma: hedef zum ve sabit kalacak ekran noktası
var z_to := 1.0
var z_at := Vector2.ZERO
var save_t := 10.0
var hud_t := 0.0
var demo := false
var ipucu_ac := true            # deneme sahnelerinde kapalı ("ipucu" geçen adres dışında)
const META := "user://ilk-ocak-meta.json"
var meta := {"goals": [], "ach": [], "won": [], "legacy": 0, "daily": {}, "ipucu": []}
var meta_t := 2.0
var away_ms := 0

func _fit_ui() -> void:
	# bilgisayar ve tablette arayüz dev görünmesin: ekran yüksekliğine göre taban boyutu büyür
	var h := float(get_window().size.y) / maxf(1.0, get_window().content_scale_factor)
	if OS.has_feature("web"):
		h = float(JavaScriptBridge.eval("window.innerHeight", true))
	elif OS.has_feature("android"):   # pencere gerçek piksel verir (1080 gibi): ekran sıklığıyla telefon ölçüsüne çevrilir
		h = float(get_window().size.y) / maxf(1.0, DisplayServer.screen_get_dpi() / 160.0)
		_centik.call_deferred()
	var H := 390.0
	if h >= 560:
		H = clampf(h / 1.3, 390, 820)
	# telefonda taban 390; "Büyük" seçilirse 354 (her şey %10 iri). Daha aşağıda üst çubuk ve menü sığmaz
	H = maxf(354.0 if int(cfg.ui) == 2 else 390.0, H * UIK[clampi(int(cfg.ui), 0, 2)])
	base_h = H
	var want := Vector2i(roundi(H * 844.0 / 390.0), roundi(H))
	if get_window().content_scale_size != want:
		get_window().content_scale_size = want

## Android: çentik ve yuvarlak köşe payı kadar kenar boşluğu
func _centik() -> void:
	if ui == null or ui.safe == null:
		return
	var w := Vector2(get_window().size)
	if w.x < 1.0 or w.y > w.x:
		return
	var sa := Rect2(DisplayServer.get_display_safe_area())
	var k: float = ui.get_viewport().get_visible_rect().size.x / w.x
	ui.safe.add_theme_constant_override("margin_left", 10 + roundi(clampf(sa.position.x * k, 0.0, 60.0)))
	ui.safe.add_theme_constant_override("margin_right", 10 + roundi(clampf((w.x - sa.end.x) * k, 0.0, 60.0)))

## geri tuşu: önce açık pencere kapanır; hiçbir şey açık değilse iki basışta kaydedip çıkar
var geri_t := -9999
func _geri() -> void:
	if kart_k != null:
		_kart_kapat()
		return
	if photo != null and photo.visible:
		photo_mode(false)
	elif not ui.geri():
		if Time.get_ticks_msec() - geri_t < 2500:
			save_game()
			get_tree().quit()
		else:
			geri_t = Time.get_ticks_msec()
			ui.show_toast("Çıkmak için geri tuşuna bir daha bas. Oyun kaydediliyor.", false)

## Android'de telefonun ortak klasörüne (Resimler, İndirilenler) yazılacak yol
func _ortak(d: OS.SystemDir, ad: String) -> String:
	var k := OS.get_system_dir(d, true) if OS.has_feature("android") else ""
	return k.path_join(ad) if k != "" else ""

func _cfg_load() -> void:
	var d = Kayit.oku(CFG)
	if d != null:
		_cfg_al(d)

## ayar dosyasını ya da yedeği alır. Eski dosyada (boy yok) hiç değiştirilmemiş boylar yeni başlangıca, en küçüğe iner
func _cfg_al(d: Dictionary) -> void:
	for k in cfg:
		if d.has(k):
			cfg[k] = d[k]
	cfg.ui = int(cfg.ui)
	cfg.yazi = int(cfg.yazi)
	if not d.has("boy"):
		cfg.ui = 0 if cfg.ui == 1 else cfg.ui
		cfg.yazi = -1 if cfg.yazi == 0 else cfg.yazi
	cfg.boy = 1

const Ceviri := preload("res://scripts/ceviri.gd")
## seçilen dil; seçilmediyse telefonunki (sınamada DIL ortam değişkeni)
func _dil() -> String:
	return Ceviri.bul(OS.get_environment("DIL") if OS.has_environment("DIL") else str(cfg.dil))

func _exit_tree() -> void:
	Ceviri.kur("tr")   # çevirici motor kapanırken elde kalmasın

func cfg_set(k: String, v) -> void:
	cfg[k] = v
	Kayit.yaz(CFG, JSON.stringify(cfg))
	if k == "ui":
		_fit_ui()
	if k == "dil":
		Ceviri.kur(_dil())
		if ui != null:
			ui.dil_degisti()
	if k == "yazi" and ui != null:
		ui.yazi_boy.sec(v)
		ui.serit_uygula()
	if k == "serit" and ui != null:
		ui.serit_uygula()
	if k == "edges" and ui != null:
		ui.edges.visible = v
	if k == "fx" and post != null:
		post.visible = v
	if k == "shad" and view != null:
		view.long_shadows = v
		view.queue_redraw()
	if k == "pil":
		_kare()
	if k == "renk":
		_renk()
	if k == "titre" and v:
		titre(40)
	if k == "glowfx" and glow != null:
		glow.full = v
	if (k == "music" or k == "sfx") and audio != null:
		audio.apply_cfg()

## pil tasarrufu: saniyede 30 kare (benzetim 0.05 sn adımla yürür, köyün hızı değişmez)
func _kare() -> void:
	Engine.max_fps = 30 if cfg.get("pil", false) else 60

## kısa titreşim (Ayarlar'dan kapanır). Android'de tek izin budur; bilgisayarda ve iPhone tarayıcısında etkisiz
var titre_n := 0         # denetim için sayaç
func titre(ms: int) -> void:
	if cfg.get("titre", true) and not demo:
		titre_n += 1
		Input.vibrate_handheld(ms)

## kırmızı-yeşil renk yardımı: bütün ekranın üstünde süzgeç; kapalıyken hiç kurulmaz
var renk_l: CanvasLayer
func _renk() -> void:
	var ac: bool = cfg.get("renk", false)
	if ac and renk_l == null:
		renk_l = CanvasLayer.new()
		renk_l.layer = 4   # arayüzün üstünde
		var r := ColorRect.new()
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/renk.gdshader")
		r.material = m
		renk_l.add_child(r)
		add_child(renk_l)
	if renk_l != null:
		renk_l.visible = ac

func _ready() -> void:
	_cfg_load()
	Ceviri.kur(_dil())
	_kare()
	_renk()
	_fit_ui()
	get_window().size_changed.connect(_fit_ui)
	ground = Node2D.new()
	ground.set_script(load("res://scripts/ground.gd"))
	ground.g = g
	add_child(ground)
	iz = MultiMeshInstance2D.new()   # karda ayak izleri: zeminin üstünde, gölgelerin altında
	iz.set_script(load("res://scripts/iz.gd"))
	add_child(iz)
	iz.kur(g)
	view = Node2D.new()
	view.set_script(load("res://scripts/world_view.gd"))
	net = ShaderMaterial.new()
	net.shader = load("res://scripts/keskin.gdshader")
	Cizim.yukle()
	Props.silah_yukle()
	net.set_shader_parameter("canli", Vector2(Cizim.SAYFA["pf00_head"].get_height(), Props.sil.get_height()))
	view.material = net
	view.g = g
	add_child(view)
	fog = Node2D.new()
	fog.set_script(load("res://scripts/fog.gd"))
	fog.g = g
	add_child(fog)
	var gl := CanvasLayer.new()
	gl.layer = 1
	gl.follow_viewport_enabled = true
	glow = Node2D.new()
	glow.set_script(load("res://scripts/glow.gd"))
	glow.g = g
	gl.add_child(glow)
	add_child(gl)
	cam = Camera2D.new()
	add_child(cam)
	cam.make_current()
	glow.cam = cam
	glow.full = cfg.get("glowfx", true)
	view.long_shadows = cfg.get("shad", true)
	light = CanvasModulate.new()
	add_child(light)
	audio = Node.new()
	audio.set_script(load("res://scripts/audio.gd"))
	audio.main = self
	add_child(audio)
	var wl := CanvasLayer.new()
	wl.layer = 1
	var wx := Node2D.new()
	wx.set_script(load("res://scripts/weather.gd"))
	wx.g = g
	wx_node = wx
	wl.add_child(wx)
	add_child(wl)
	# renk ayarı / kenar koyulaşması / sabah sisi (arayüzün altında; Ayarlar'dan kapatılır)
	var pl := CanvasLayer.new()
	pl.layer = 1
	post = ColorRect.new()
	post.set_anchors_preset(Control.PRESET_FULL_RECT)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post_mat = ShaderMaterial.new()
	post_mat.shader = load("res://scripts/post.gdshader")
	post.material = post_mat
	post.visible = cfg.get("fx", true)
	pl.add_child(post)
	add_child(pl)
	gok = CanvasLayer.new()
	gok.set_script(load("res://scripts/gok.gd"))
	gok.main = self
	add_child(gok)
	ui = CanvasLayer.new()
	ui.set_script(load("res://scripts/ui.gd"))
	ui.layer = 2
	ui.g = g
	ui.main = self
	add_child(ui)
	g.toast.connect(ui.haber_ver)
	g.jobs_changed.connect(ui.render_jobs)
	ui.build_chosen.connect(func(k): set_mode(k); view.sel = null)
	ui.new_game.connect(new_game)
	_meta_load()
	if OS.has_feature("web"):   # tarayıcıdan kalıcı depolama iste (Safari'nin 7 günlük silmesine karşı)
		JavaScriptBridge.eval("try{navigator.storage&&navigator.storage.persist&&navigator.storage.persist()}catch(e){}", true)
		# telefona kurulan sürüm (PWA) önbellekten açılır: yeni sürüm inince açılışta hemen ona geçilir,
		# oyun ortasında gelirse sayfa kapanıp açılınca gelir
		JavaScriptBridge.pwa_update_available.connect(_pwa_update)
		if JavaScriptBridge.pwa_needs_update():
			_pwa_update.call_deferred()
	var hs := str(JavaScriptBridge.eval("decodeURIComponent(location.hash)")) if OS.has_feature("web") else OS.get_environment("ILKOCAK_DENEME")   # bilgisayarda deneme adresi ortam değişkeninden
	hs = hs.replace(" ", "").to_lower()   # "# demoharita", "#DemoHarita" de çalışsın
	_satin_kur(hs)
	if hs.begins_with("#acik"):
		# açık harita: yeni bir oyun, bütün harita görünür; kayıt yapılmaz (asıl kayda dokunmaz)
		demo = true
		_start_fresh(1, false)
		g.seen.fill(1)
		g.fog_full = true
		if hs == "#acikdeneme":
			# satış akışını görmek için: köy yeni çağın eşiğinde, ödeme gerçek değil
			g.age_free = true
			for k in ["kemik", "deri", "kurutma", "otlar", "ruhlar"]:
				g.tech[k] = 1
			g.kp = 40
			ui.show_acilis(true)
		if hs == "#acik":
			ui.show_acilis(false, "Açık harita: sis yok, oyun kaydedilmez.")   # deneme sahnelerini kapatmasın
		if hs.begins_with("#aciksenlik"):
			# şenlik dansı: kalabalık köy, öğle, şenlik günü
			var fc1 := g.fire()
			for q in 13:
				g.add_vil(fc1.i + 0.5 + (randf() - 0.5) * 8, fc1.j + 0.5 + (randf() - 0.5) * 8, q % 4 == 3)
			g.t = (g.day + 0.3) * Game.DAY
			g.weather = null
			g.fest_day = g.day
			if hs == "#aciksenlikkoy":
				# kalabalık köy: ocağın çevresine kulübeler (halka dönemez, herkes yerinde halay çeker)
				var nh := 0
				for q in 40:
					var a := TAU * q / 40.0 * 3.0
					var rr := 3.0 + q * 0.08
					var hi := floori(fc1.i + 0.5 + cos(a) * rr)
					var hj := floori(fc1.j + 0.5 + sin(a) * rr)
					if nh < 7 and g.can_place(hi, hj, "hut"):
						var hb := g.add_bld("hut", hi, hj, true)
						g.built(hb)
						nh += 1
			g.speed = 1
			cam.position = Game.iso(fc1.i + 0.5, fc1.j + 0.5) - Vector2(0, 10)
			cam.zoom = Vector2.ONE * 1.6
		if hs == "#acikates":
			# akşam ateş başı toplanması: gün batımına az kala, kalabalık köy
			var fc0 := g.fire()
			for q in 9:
				g.add_vil(fc0.i + 0.5 + (randf() - 0.5) * 8, fc0.j + 0.5 + (randf() - 0.5) * 8, q % 3 == 2)
			g.t = (g.day + 0.84) * Game.DAY
			g.weather = null
			g.speed = 1
			cam.position = Game.iso(fc0.i + 0.5, fc0.j + 0.5) - Vector2(0, 10)
			cam.zoom = Vector2.ONE * 1.6
	elif not _load():
		# ilk açılış: köy öğreticiyle hazır ama durur; karşılama penceresi seçtirir
		var okunamadi: bool = Kayit.var_mi(SAVE) and not hs.begins_with("#demo")
		if okunamadi:
			Kayit.ayir(SAVE)   # kayıt var ama açılmıyor: yeni köy üstüne yazmasın, dosya saklansın
		_start_fresh(1, true)
		if not hs.begins_with("#demo"):
			g.speed = 0
			ui.show_acilis(true, "Kayıtlı köyün açılamadı. Dosyası silinmedi, saklandı. Kayıt yuvandan ya da yedeğinden devam edebilirsin." if okunamadi else "")
	elif not hs.begins_with("#demo"):
		ui.show_acilis(false, "Son kayıt yarım kalmıştı; köyün bir önceki kayıttan açıldı." if yedekten else "")
	if not hs.begins_with("#"):
		_kurtar()
	perf_on = hs.contains("perf")
	if hs.begins_with("#demo"):
		ipucu_ac = hs.contains("ipucu")
		_demo()
		if hs.contains("ipucu-"):   # ör. #demozincirmadenkartipucu-ekmek
			ui.ipu_goster.call_deferred(hs.get_slice("ipucu-", 1))
		if hs.contains("nasil"):
			ui.show_nasil.call_deferred()
		g.age_new = -1   # deneme kurulumundaki buluşlar çağ töreni açmasın
		g.stats.erase("yol")
		if hs == "#demoev":
			g.event = g.make_event("gocmen")
		elif hs.begins_with("#democag") and hs.length() == 9:
			# çağa göre bina görünüşleri: #democag1, #democag2, #democag3
			g.age = clampi(int(hs.substr(8)), 0, 4)
			for b in g.bld:
				if (b.k == "hut" or b.k == "store") and b.done and randf() < 0.5 and g.age >= 2:
					b.lv = 2
		elif hs.begins_with("#demotore") and not hs.begins_with("#demotoren"):
			# töreler: iki töre konmuş, Kabile → Kurallar açık
			g.day = maxi(g.day, 16)
			g.tore = {"sofra": 3, "saygi": 9}
			g.tore_next = g.day
			g.chief_day()
			ui.tore_sel = "acik"
			ui.call_deferred("open_kab_tab", "kural")
		elif hs == "#demoreis" or hs == "#demosoy":
			# reis: #demoreis ardıl kartı, #demosoy Halk sekmesinde soy; kamera reiste
			g.chief_day()
			for q in 2:
				var cv = g.chief_v()
				if cv != null:
					g.chiefs[-1].d0 = q * 40
					g.kill_vil(cv, "yaşlılıktan öldü")
					g.event = g.make_event("reis")
					g.resolve_event(0)
			if hs == "#demoreis":
				g.kill_vil(g.chief_v(), "yaşlılıktan öldü")
				g.event = g.make_event("reis")
			else:
				ui.call_deferred("open_kab_tab", "halk")
				var cv2 = g.chief_v()
				var fc: Dictionary = g.fire()
				g.release(cv2)
				cv2.job = null
				cv2.hidden = false
				cv2.x = fc.i + 2.5
				cv2.y = fc.j + 0.5
				g.speed = 0
				cam.position = Game.iso(cv2.x, cv2.y)
				cam.zoom = Vector2.ONE * 2.2
				cam.position += Vector2(110, 0)
		elif hs == "#demoakil":
			# köylü aklı: biri krizde, biri ilhamlı, bir çift ve bebekleri; seçili köylünün kartında aklından geçenler
			g.chief_day()
			var ad: Array = g.adults()
			var fw = null
			var mw = null
			for q in ad:
				if q.sx == "f" and fw == null:
					fw = q
				elif q.sx == "m" and mw == null:
					mw = q
			if fw != null and mw != null:
				g.rel_set(fw, mw, 60)
				fw.mate = int(mw.id)
				mw.mate = int(fw.id)
				g.think(fw, "evlilik", 12, 6, "%s ile eş oldu" % mw.name)
				var bb := g.add_vil(fw.x, fw.y, true)
				g._birth_parents(bb)
				fw.dr = "usta"
			var others: Array = ad.filter(func(q): return q != fw and q != mw)
			if others.size() >= 2:
				others[0].hap = 10.0
				others[0].str = 100.0
				g.crisis_start(others[0])
				others[0].cr = "aglama"
				others[1].insp = g.day
			var fc: Dictionary = g.fire()
			if others.size() >= 2:
				for q in 2:
					var o: Dictionary = others[q]
					g.release(o)
					o.job = null
					o.path = []
					o.hidden = false
					o.x = fc.i + 1.5 + q * 1.2
					o.y = fc.j + 1.5
				g.speed = 0
			cam.position = Game.iso(fc.i + 1.5, fc.j + 1.0)
			cam.zoom = Vector2.ONE * 2.4
			if fw != null:
				view.sel = fw
		elif hs.begins_with("#demotoren"):
			# çağ töreni penceresi: #demotoren1..4
			g.age = clampi(int(hs.substr(10)), 1, 4)
			g.age_new = g.age
		elif hs.begins_with("#demotuccar"):
			# tüccar: tezgâh; #demotuccar1 gelirken, #demotuccar2 giderken, #demotuccar3 kışın, #demotuccar4 kurulurken
			g.won = true
			g.stats["ack"] = 1   # zafer penceresi açılmasın
			if hs.ends_with("3"):   # kışın
				g.day = Game.SDAYS * 3 + 1
				g.t = (g.day + 0.4) * Game.DAY
				g.snow = 1.0
			g.spawn_trader()
			if g.trader != null:
				if hs.ends_with("2"):
					g.trader_walk(g.trader, true)
					g.trader = null
				elif not hs.ends_with("1") and not hs.ends_with("4"):
					g.trw = null
				var tc: Vector2 = g.trw.at if g.trw != null else Vector2(g.trader.x, g.trader.y)
				if hs.ends_with("1") or hs.ends_with("2"):
					for q in 34:
						g.update_trw(0.1)
					if g.trw != null:
						tc = g.trw_at(1.2)
				elif g.trw != null:   # 4: varmak üzere (kurulma anı)
					while not g.trw.path.is_empty() and g.trw.path.size() > 2:
						g.update_trw(0.1)
				cam.position = Game.iso(tc.x, tc.y) - Vector2(0, 24)
				cam.zoom = Vector2.ONE * 2.4
		elif hs == "#demopazar":
			# geç oyun: pazar yeri, kervan, komşular paneli (ticaret ve ittifak)
			g.age = 3
			g.tech["ticaret"] = 1
			var fp: Dictionary = g.fire()
			var mk = g.add_bld("market", fp.i + 3, fp.j - 2, true)
			for tb in g.tribes:
				tb.found = true
				tb.met = true
			if not g.tribes.is_empty():
				g.tribes[0].rel = 70
				g.tribes[0].al = true
				g.tribes[1].tr = true
				g.tribes[1].rel = 30
				g.tribes[1].cv = g.day
				g.st.w = 200
				g.late_tribe_day(g.tribes[1])
				if not g.caravans.is_empty() and mk != null:
					var cv: Dictionary = g.caravans[0]
					while cv.path.size() > 3:
						cv.path.pop_front()
					cv.x = fp.i + 2.2   # pazarın önünde, ağaçsız yerde görünsün
					cv.y = fp.j + 0.9
			g.bodies.append({"x": fp.i + 1.9, "y": fp.j - 0.6, "name": "Deneme", "d": g.day, "cl": false})
			cam.position = Game.iso(fp.i + 2.5, fp.j + 0.5)
			cam.zoom = Vector2.ONE * 2.0
			g.speed = 0
		elif hs == "#demoyasli":
			# yaşlanma: üç köylü 56, biri 71 yaşında; ağır işi bırakırlar
			for k in mini(4, g.vil.size()):
				g.vil[k].age = 56.0 if k < 3 else 71.0
			g.age_day()
		elif hs.begins_with("#demohakkinda"):
			# hakkında penceresi: #demohakkinda-<yapim|gizli|lisans>
			g.tut = -1
			ui.show_hakkinda.call_deferred(hs.substr(14) if hs.length() > 14 else "yapim")
		elif hs == "#demooyku" or hs == "#demoad" or hs == "#demogecmis":
			g.tut = -1
			g.ad = "Kızıl Kaya"
			g.day = 43
			Game.Oyku.basla(g)
			g.oyku[0][0] = 0
			var y := Game.SDAYS * 4
			for e in [[2, "ilk", "İlk kulübe."], [6, "ilk", "İlk av."], [9, "cag", "Orta Taş Çağı başladı."], [12, "reis", "Bora reis oldu."], [y, "yil", "1. kış geride kaldı: 9 kişi, kayıp yok."], [y + 4, "savas", "Büyük akın püskürtüldü."], [y + 11, "gok", Game.GOK.kusak], [y + 14, "olum", "Reis Bora yaşlılıktan öldü."], [y + 14, "reis", "Ayla reis oldu."], [y * 2 - 2, "zor", "Dondurucu kış: köy hazırdı, kayıpsız atlatıldı."], [y * 2, "yil", "2. kış geride kaldı: 17 kişi, 1 kayıp."], [y * 2 + 3, "cag", "Cilalı Taş Çağı başladı."]]:
				g.oyku.append(e)
			if hs == "#demooyku":
				ui.oyku_ac.call_deferred()
			elif hs == "#demoad":
				ui.koy_adi.call_deferred()
			else:
				ui.gec_demo = [{"f": 0, "tur": "m", "gun": 35, "kisi": 17, "ad": "Kızıl Kaya", "cag": 1, "scen": ""}, {"f": 1, "tur": "m", "gun": 30, "kisi": 15, "ad": "Kızıl Kaya", "cag": 1, "scen": ""}, {"f": 2, "tur": "y", "gun": 20, "kisi": 9, "ad": "Kızıl Kaya", "cag": 1, "scen": ""}, {"f": 3, "tur": "d", "gun": 7, "kisi": 6, "ad": "Eski Pınar", "cag": 0, "scen": "vadi"}]
				(func(): ui.render_slots(); ui.slot_box.visible = true).call_deferred()
		elif hs.begins_with("#demokopru"):
			# köprü: #demokopru, #demokoprukis, #demokoprukur (yarım), #demokopruyer (yerleştirme)
			g.raiders = []
			g.bears = []
			g.wolves = []
			g.trader = null
			g.tut = -1
			g.seen.fill(1)
			var fk := g.fire()
			var kb := {}
			var iyi := 1e9
			for q in Game.N * Game.N:
				var qi := q % Game.N
				var qj := q / Game.N
				var uz := g.d2(qi, qj, fk.i, fk.j)
				if uz < iyi and g.is_water(qi, qj):
					var a0 := Game.Kop.bul(g, qi, qj)
					if not a0.is_empty() and maxi(a0.w, a0.h) >= 3:
						kb = a0
						iyi = uz
			if not kb.is_empty():
				var o := Vector2(kb.i + kb.w * 0.5, kb.j + kb.h * 0.5)
				if hs == "#demokopruyer":
					g.tech.kazik = 1
					g.st.merge({"w": 90, "s": 40}, true)
					set_mode.call_deferred("kopru")
					view.set_deferred("hover", Vector2i(kb.i, kb.j))
				else:
					var b := Game.Kop.ekle(g, kb.i, kb.j, kb.w, kb.h, kb.yon, hs != "#demokoprukur")
					if not b.done:
						b.prog = g.work_of(b) * 0.55
					for n in mini(5, g.vil.size()):
						var v = g.vil[n]
						var e := Vector2(kb.a).lerp(Vector2(kb.b), n / 4.0)
						if b.done or n == 0:
							v.x = e.x + 0.5
							v.y = e.y + 0.5
							v.path = []
							v.job = null
							if b.done:
								g.send_to(v, kb.b.x if n < 3 else kb.a.x, kb.b.y if n < 3 else kb.a.y)
							else:
								v.job = {"type": "build", "b": b, "ph": "work"}
				if hs == "#demokoprukis":
					g.day = Game.SDAYS * 3 + 1
					g.snow = 1.0
				cam.position = Game.iso(o.x, o.y)
				cam.zoom = Vector2(2.0, 2.0)
		elif hs.begins_with("#demooyun"):
			# çocuk oyun yeri: #demooyun, #demooyunkis, #demooyunkur
			g.raiders = []
			g.bears = []
			g.wolves = []
			g.trader = null
			g.tut = -1
			g.t = floorf(g.t / Game.DAY) * Game.DAY + Game.DAY * 0.4
			var fo := g.fire()
			var ob = null
			for r in range(3, 14):
				for di in range(-r, r + 1):
					for dj in range(-r, r + 1):
						if ob == null and g.can_place(fo.i + di, fo.j + dj, "oyun") and Game.Oyn._halka_bos(g, {"i": fo.i + di, "j": fo.j + dj}):
							ob = g.add_bld("oyun", fo.i + di, fo.j + dj, hs != "#demooyunkur")
			if ob != null:
				if hs == "#demooyunkis":
					g.day = Game.SDAYS * 3 + 1
					g.snow = 1.0
				for n in 6:
					var c := g.add_vil(ob.i + 0.5, ob.j + 0.5, true)
					c.lk = n + 5
					if ob.done:
						c.job = {"type": "oyun", "b": ob, "n": n, "ph": "work", "pt": 999.0, "a": n * 2.5}
				for q in g.res.size():   # önünü kapatan ağaçlar görünmesin
					if absf(g.res[q].i - ob.i) < 4 and absf(g.res[q].j - ob.j) < 4:
						g.res_at[g.res[q].j * Game.N + g.res[q].i] = null
				cam.position = Game.iso(ob.i + 0.5, ob.j + 0.5) + Vector2(0, -10)
				cam.zoom = Vector2(2.4, 2.4)
		elif hs == "#demoezgi":
			# ocak başında kaval ve davul
			g.raiders = []
			g.bears = []
			g.wolves = []
			g.trader = null
			g.tut = -1
			g.t = floorf(g.t / Game.DAY) * Game.DAY + Game.DAY * 0.86
			g.hearth_d = g.day
			var fe := g.fire()
			for n in 5:
				g.add_vil(fe.i + 0.5, fe.j + 2.5, n == 4)
			for v in g.vil:
				v.x = fe.i + 0.5
				v.y = fe.j + 2.5
				v.path = []
				v.job = null
				g.try_hearth(v)
				if v.job != null and not v.child:
					v.x = v.job.sx
					v.y = v.job.sy
					v.path = []
					v.job.ph = "sit"
			cam.position = Game.iso(fe.i + 0.5, fe.j + 0.5)
			var ez: Dictionary = Game.Ezgi.bak(g)
			if not ez.is_empty():   # kamera çalanların arasında
				var e0 = g.vil_by_id(int(ez.k))
				var e1 = g.vil_by_id(int(ez.d))
				cam.position = Game.iso((e0.x * 2 + e1.x) / 3.0, (e0.y * 2 + e1.y) / 3.0)
			cam.zoom = Vector2(2.4, 2.4)
		elif hs.begins_with("#demosus") or hs == "#demokoykart":
			# süsler: #demosus, #demosuskis, #demosusgece
			g.tut = -1
			g.raiders = []
			g.wolves = []
			g.bears = []
			g.trader = null
			g.t = floorf(g.t / Game.DAY) * Game.DAY + Game.DAY * (0.93 if hs == "#demosusgece" else 0.4)
			var fs := g.fire()
			var sb := []
			for k in Game.Sus.K + ["mesale", "ciceklik"]:
				for r in range(2, 9):
					if sb.size() >= Game.Sus.K.size() + 2 or (not sb.is_empty() and sb[-1].get("ds", "") == k + str(sb.size())):
						break
					for c in [[r, -1], [r, 1], [-1, r], [2, r], [r, 3]]:
						if g.can_place(fs.i + c[0], fs.j + c[1], k) and not sb.any(func(q): return absi(q.i - fs.i - c[0]) + absi(q.j - fs.j - c[1]) < 2):
							var b := g.add_bld(k, fs.i + c[0], fs.j + c[1], true)
							sb.append(b)
							b.ds = k + str(sb.size())
							break
			for b in sb:
				b.erase("ds")
				if b.k == "kutuk":
					for n in 2:
						var v = g.vil[n + 1]
						v.job = {"type": "rest", "ph": "sit", "b": b, "n": n}
						v.timer = 60.0
						v.path = []
						v.face = 1 - 2 * n
						v.x = Game.Sus.yer(b, n).x
						v.y = Game.Sus.yer(b, n).y
			g.faith = "toprak"
			g.faith_ask = false
			g.event = null
			if hs == "#demosuskis":
				g.day = Game.SDAYS * 3 + 1
				g.snow = 1.0
				g.t = g.day * Game.DAY + Game.DAY * 0.4
			cam.position = Game.iso(fs.i + 3.0, fs.j + 1.5)
			cam.zoom = Vector2(1.9, 1.9)
			if hs == "#demokoykart":
				koy_karti.call_deferred()
		elif hs.begins_with("#demobahce"):
			# elma ağaçları ve kovan: #demobahce[0-3] mevsim
			g.tut = -1
			g.raiders = []
			g.wolves = []
			g.bears = []
			g.trader = null
			g.faith = "toprak"
			g.faith_ask = false
			g.event = null
			var ms := int(hs.trim_prefix("#demobahce")) if hs.length() > 10 else 2
			g.day = Game.SDAYS * (8 + ms) + 1
			g.t = g.day * Game.DAY + Game.DAY * 0.4
			g.snow = 1.0 if ms == 3 else 0.0
			var fb := g.fire()
			var nb := 0
			for r in range(4, 14):
				for c in [[r, 0], [r, 2], [r, -2], [r - 1, 4], [r - 2, -4]]:
					if nb < 9 and g.can_place(fb.i + c[0], fb.j + c[1], "bahce") and (nb == 0 or not g.bld.any(func(b): return (b.k == "bahce" or b.k == "ari") and absi(b.i - fb.i - c[0]) + absi(b.j - fb.j - c[1]) < 2)):
						var b := g.add_bld("ari" if nb == 1 or nb == 5 else "bahce", fb.i + c[0], fb.j + c[1], true)
						b.dk = g.day - (4 if nb == 3 else (Game.SDAYS * 4 if nb == 4 else 60))
						if b.k == "ari":
							b.bal = 6.0
						elif ms == 2 and Game.Bah.evre(g, b) == 2:
							b.el = 12
							b.ey = g.day / (Game.SDAYS * 4)
						nb += 1
						cam.position = Game.iso(fb.i + 6.5, fb.j + 0.5)
			var tp := g.vil.filter(func(v): return not v.child)
			for n in mini(3, tp.size()):
				tp[n].role = "gather"
				tp[n].job = null
				tp[n].x = fb.i + 5.5
				tp[n].y = fb.j + 1.5
				if Game.Bah.dene(g, tp[n]):
					tp[n].x = tp[n].path[-1].x if not tp[n].path.is_empty() else tp[n].x
					tp[n].y = tp[n].path[-1].y if not tp[n].path.is_empty() else tp[n].y
					tp[n].path = []
			cam.zoom = Vector2(2.0, 2.0)
		elif hs.begins_with("#demoiskele"):
			# iskele ve kayık: #demoiskele, #demoiskelekis
			g.tut = -1
			g.raiders = []
			g.wolves = []
			g.bears = []
			g.trader = null
			g.faith = "toprak"
			g.faith_ask = false
			g.event = null
			g.tech["sal"] = true
			g.seen.fill(1)
			if hs.ends_with("kis"):
				g.day = Game.SDAYS * 3 + 1
				g.snow = 1.0
			g.t = g.day * Game.DAY + Game.DAY * 0.3
			var fi := g.fire()
			var ib := {}
			for r in range(3, 40):
				for n in 48:
					var a := TAU * n / 48.0
					if ib.is_empty():
						ib = Game.Isk.bul(g, fi.i + roundi(cos(a) * r), fi.j + roundi(sin(a) * r))
						if not ib.is_empty() and Game.Isk.yol(g, ib).size() < 5:
							ib = {}
			if not ib.is_empty():
				var b := Game.Isk.ekle(g, ib.i, ib.j, ib.w, ib.h, ib.yon, ib.ky, true)
				var ky := Game.Isk.kiyi(b)
				var bl := g.vil.filter(func(v): return not v.child)
				for n in 2:
					bl[n].role = "fish"
					bl[n].x = ky.x + 0.5
					bl[n].y = ky.y + 0.5
					bl[n].job = null
					if n == 0:
						Game.Isk.dene(g, bl[0])
				cam.position = Game.iso_v(Vector2(Game.Isk.uc(b)) + Vector2(Game.Isk.yonu(b)) * 1.5)
				cam.zoom = Vector2(2.4, 2.4)
		elif hs.begins_with("#demobuz"):
			# donmuş gölde balıkçılar: kimi buzu kırar, kimi delikten tutar; #demobuz, #demobuzgece
			g.tut = -1
			g.raiders = []
			g.wolves = []
			g.bears = []
			g.trader = null
			g.faith = "toprak"
			g.faith_ask = false
			g.event = null
			g.seen.fill(1)
			g.day = Game.SDAYS * 3 + 1
			g.snow = 1.0
			g.t = g.day * Game.DAY + Game.DAY * (0.05 if hs.ends_with("gece") else 0.3)
			var fb := g.fire()
			var sp := g.shore.filter(func(q): return g.bld_at[q.j * Game.N + q.i] == null and g.wd[(q.j + q.wb) * Game.N + q.i + q.wa] >= 1)
			sp.sort_custom(func(a, b): return g.d2(a.i, a.j, fb.i, fb.j) - (400.0 if a.wa + a.wb > 0 else 0.0) < g.d2(b.i, b.j, fb.i, fb.j) - (400.0 if b.wa + b.wb > 0 else 0.0))
			var sec := []
			for q in sp:   # aynı kıyıda, aralıklı altı yer
				if sec.size() < 6 and (sec.is_empty() or g.d2(q.i, q.j, sec[0].i, sec[0].j) < 50.0) and not sec.any(func(z): return g.d2(q.i, q.j, z.i, z.j) < 2.5):
					sec.append(q)
			var og := Vector2.ZERO
			for n in sec.size():
				while g.vil.filter(func(v): return not v.child).size() <= n:
					g.add_vil(fb.i + 1.5, fb.j + 1.5, false)
				var bv: Dictionary = g.vil.filter(func(v): return not v.child)[n]
				bv.role = "fish" if n < 5 else "water"
				bv.x = sec[n].i + 0.5
				bv.y = sec[n].j + 0.5
				bv.path = []
				bv.carry = null
				bv.job = {"type": "fish", "spot": sec[n], "ph": "go"} if n < 5 else {"type": "water", "spot": sec[n], "b": null, "ph": "go"}
				if n in [0, 3, 4]:   # delikleri açık
					g.delik[Game.Buz.kare(g, sec[n])] = {"i": sec[n].i + sec[n].wa, "j": sec[n].j + sec[n].wb, "t": g.t, "p": 1.0}
				og += Vector2(sec[n].i + 0.5, sec[n].j + 0.5) / sec.size()
			if not sec.is_empty():
				cam.position = Game.iso_v(og)
				cam.zoom = Vector2(2.8, 2.8)
			(func(): g.speed = 1).call_deferred()
		elif hs.begins_with("#demokapi"):
			# duvar kapısı: #demokapi (kazık), #demokapitas, #demokapikis
			g.tut = -1
			g.raiders = []
			g.wolves = []
			g.bears = []
			g.trader = null
			g.faith = "toprak"
			g.faith_ask = false
			g.event = null
			if hs.ends_with("kis"):
				g.day = Game.SDAYS * 3 + 1
				g.snow = 1.0
			g.t = g.day * Game.DAY + Game.DAY * 0.4
			var fk := g.fire()
			var dk: String = "swall" if hs.ends_with("tas") else "wall"
			var bk := Vector2i(fk.i + 9, fk.j + 3)
			for n in range(-4, 5):
				for c in [bk + Vector2i(n, 4), bk + Vector2i(4, n)]:
					if g.inb(c.x, c.y) and g.T(c.x, c.y).t != "w":
						if g.res_at[c.y * Game.N + c.x] != null:
							g.res_at[c.y * Game.N + c.x].amt = 0
							g.res_at[c.y * Game.N + c.x] = null
						if g.bld_at[c.y * Game.N + c.x] == null:
							g.add_bld(dk, c.x, c.y, true)
			for c in [bk + Vector2i(0, 4), bk + Vector2i(4, 0)]:
				if Game.Kapi.donusur(g, c.x, c.y):
					var kb := Game.Kapi.kur(g, c.x, c.y)
					kb.done = true
					kb.prog = Game.BD.kapi.work
			Game.Kapi.say(g)
			var kv := g.vil.filter(func(v): return not v.child)
			for b in g.bld:
				if b.k == "kapi":
					kv[0].x = b.i + 0.5
					kv[0].y = b.j + 0.5
					kv[0].job = {"type": "rest", "ph": "sit"}
					kv[0].timer = 30.0
					kv[0].path = []
			cam.position = Game.iso(bk.x + 2.5, bk.y + 2.5)
			cam.zoom = Vector2(2.0, 2.0)
		elif hs.begins_with("#demosel"):
			# bahar taşkını: "once" set kurma kipi, "set" setli kıyı, "sonra" kara çamur, yalın hâli setsiz
			g.tut = -1
			g.raiders = []
			g.wolves = []
			g.bears = []
			g.trader = null
			g.age = 2
			g.faith = "toprak"
			g.faith_ask = false
			g.event = null
			g.seen.fill(1)
			g.fog_full = true
			g.day = Game.SDAYS * 4 + 1
			g.t = (g.day + 0.3) * Game.DAY
			var fs := g.fire()
			var kb2 := {}
			var en2 := 9999.0
			var bl2 := Game.Sel.bolge(g)
			for q in bl2:      # köye en yakın, çevresi açık alçak kıyı
				var qi: int = q % Game.N
				var qj: int = q / Game.N
				var qd := Vector2(qi - fs.i, qj - fs.j).length()
				if qd < en2 and g.can_place(qi, qj, "hut"):
					en2 = qd
					kb2 = {"i": qi, "j": qj}
			for o in g.res.duplicate():
				if o.amt > 0 and absi(o.i - kb2.i) <= 6 and absi(o.j - kb2.j) <= 6:
					o.amt = 0
					g.res_at[o.j * Game.N + o.i] = null
					g.res.erase(o)
			for w in [["hut", 0, 0], ["store", 2, 1], ["hut", -2, 2], ["field", 1, 3], ["field", 2, 3], ["field", 1, 4], ["field", 2, 4], ["workshop", -2, -2], ["hut", 3, -1]]:
				if g.can_place(kb2.i + w[1], kb2.j + w[2], w[0]):
					var wb := g.add_bld(w[0], kb2.i + w[1], kb2.j + w[2], true)
					if w[0] == "field":
						wb.stage = "growing"
						wb.g = 0.6
			if hs.contains("set"):
				for q in bl2:
					if g.can_place(q % Game.N, q / Game.N, "set") and g.near_water(q % Game.N, q / Game.N) and Vector2(q % Game.N - kb2.i, q / Game.N - kb2.j).length() < 6 and not g.bld.any(func(b): return b.k == "set" and Vector2(b.i - q % Game.N, b.j - q / Game.N).length() < 3.0):
						g.add_bld("set", q % Game.N, q / Game.N, true)
			for v in g.vil:
				v.job = null
				v.path = []
				if int(v.id) % 2 == 0:
					v.x = kb2.i + 1.5
					v.y = kb2.j + 1.5
			if hs.contains("once"):
				(func(): set_mode("set")).call_deferred()
			else:
				g.sel = {"at": g.day - (4 if hs.contains("sonra") else 0), "z": false, "k": []}
				Game.Sel._tas(g)
				if hs.contains("sonra"):
					g.sel.z = true
					g.sel.erase("kr")
			g.upd_wet()
			cam.position = Game.iso(kb2.i + 0.5, kb2.j + 0.5)
			cam.zoom = Vector2(1.5, 1.5)
		elif hs.begins_with("#demosefer"):
			# "#demosefer" pencere · "#demosefer=yarik" yol kartı · "#demosefer=don" dönüş
			g.tut = -1
			g.age = 2
			g.raiders = []
			g.wolves = []
			g.bears = []
			g.trader = null
			g.faith = "toprak"
			g.faith_ask = false
			g.event = null
			g.st.f = 200
			var ft := g.fire()
			for n in 6:
				g.add_vil(ft.i + 1.5, ft.j + 2.5)
			g.vil[-1].role = "hunt"
			g.vil[-1].xp.hunt = 30
			g.assign_roles()
			if "=" in hs:
				g.start_exped(3, "dag")
				if hs.ends_with("don"):
					g.exped.ks = 1
					g.exped_return()
				elif Game.Sef.KART.has(hs.get_slice("=", 1)):
					g.event = Game.Sef.kart_yap(g, hs.get_slice("=", 1))
			else:
				(func(): ui.show_sefer()).call_deferred()
		elif hs == "#demodugun":
			g.tut = -1
			g.raiders = []
			g.wolves = []
			g.bears = []
			g.trader = null
			g.t = floorf(g.t / Game.DAY) * Game.DAY + Game.DAY * 0.86
			g.hearth_d = g.day
			g.faith = "toprak"
			g.faith_ask = false
			g.event = null
			var fd := g.fire()
			for n in 6:
				g.add_vil(fd.i + 0.5, fd.j + 2.5, n > 3)
			var dv := g.vil.filter(func(v): return not v.child)
			Game.Dug.basla(g, dv[-1], dv[-2])
			for v in g.vil:
				v.x = fd.i + 0.5
				v.y = fd.j + 2.5
				v.path = []
				v.job = null
				g.try_hearth(v)
				if v.job != null and not v.child:
					v.x = v.job.sx
					v.y = v.job.sy
					v.path = []
					v.job.ph = "sit"
			cam.position = Game.iso_v(Game.Dug.orta(g)) + Vector2(0, -20)
			cam.zoom = Vector2(2.4, 2.4)
		elif hs in ["#demokisoyun", "#demokartopu", "#demokizak"]:
			g.tut = -1
			g.raiders = []
			g.wolves = []
			g.bears = []
			g.trader = null
			g.day = Game.SDAYS * 3 + 1
			g.snow = 1.0
			g.faith = "toprak"
			g.faith_ask = false
			g.event = null
			g.t = g.day * Game.DAY + Game.DAY * 0.4
			var fw := g.fire()
			for n in 5:
				g.add_vil(fw.i + 0.5, fw.j + 2.5, true)
			var kc := g.vil.filter(func(v): return v.child)
			for q in 40:
				if Game.Kis._kiz(g, kc[0]):
					break
			for q in 40:
				if Game.Kis._top(g, kc[1]):
					break
			Game.Kis._top(g, kc[2])
			Game.Kis._kar(g, kc[3])
			Game.Kis._kar(g, kc[4])
			for k in kc:
				if k.job != null:
					k.x = k.path[-1].x if not k.path.is_empty() else k.x
					k.y = k.path[-1].y if not k.path.is_empty() else k.y
					k.path = []
					if k.job.has("pt"):
						k.job.pt = 200.0
			if not g.kardan.is_empty():
				g.kardan[0].p = 1.6
				g.kardan.append({"i": g.kardan[0].i + 1, "j": g.kardan[0].j - 2, "p": 3.0})
			cam.position = Game.iso_v(Vector2(kc[1].x + kc[3].x + kc[0].x, kc[1].y + kc[3].y + kc[0].y) / 3.0)
			cam.zoom = Vector2(1.7, 1.7)
			if hs != "#demokisoyun":
				cam.position = Game.iso(kc[1].x, kc[1].y) if hs == "#demokartopu" else Game.iso(kc[0].x + kc[0].job.d[0] * 2.0, kc[0].y + kc[0].job.d[1] * 2.0)
				cam.zoom = Vector2(2.8, 2.8)
		elif hs.begins_with("#demosuru"):
			# yürüyen hayvanlar yan yana: #demosuru, #demosurukis, #demosurugece (kurtlar), #demosurubuyuk (irileri, ayı)
			g.tut = -1
			g.raiders = []
			g.wolves = []
			g.bears = []
			g.wild = []
			g.deer = []
			g.t = floorf(g.t / Game.DAY) * Game.DAY + Game.DAY * (0.93 if hs == "#demosurugece" else 0.4)
			if hs == "#demosurukis":
				g.day = Game.SDAYS * 3 + 1
				g.snow = 1.0
				g.t = g.day * Game.DAY + Game.DAY * 0.4
			var fy := g.fire()
			var ym := Vector2(fy.i + 20.5, fy.j + 0.5)
			var eb := 9999
			for q0 in 200:   # su ve bina olmayan bir yer; ağaçları kaldırılır
				var yc := (Vector2.from_angle(q0 * 0.9) * (12.0 + q0 * 0.12) + Vector2(fy.i, fy.j)).floor()
				var kp := 0
				for k in range(-7, 8):
					for m in range(-5, 6):
						var i: int = int(yc.x) + k + floori(m / 2.0)
						var j: int = int(yc.y) - k + ceili(m / 2.0)
						if not g.inb(i, j) or g.T(i, j).t == "w" or g.bld_at[j * Game.N + i] != null:
							kp += 1
				if kp < eb:
					eb = kp
					ym = yc + Vector2(0.5, 0.5)
			for j in range(int(ym.y) - 9, int(ym.y) + 10):
				for i in range(int(ym.x) - 9, int(ym.x) + 10):
					if g.inb(i, j) and absi((i - int(ym.x)) + (j - int(ym.y))) < 6 and g.res_at[j * Game.N + i] != null:
						g._bury_res(j * Game.N + i)
			g.seen.fill(1)
			g.fog_full = true
			g.speed = 1
			if eb < 9999:
				var L := [["deer", -5, -3], ["deer", -2, -3], ["ibex", 1, -3], ["goat", -4, -1], ["goat", -1, -1], ["sheep", 1, -1], ["sheep", -5, 1], ["sheep", -3, 1], ["dog", 0, 1], ["wolf", -4, 3], ["wolf", -1, 3]]
				if hs == "#demosurubuyuk":
					L = [["mammoth", -6, -4], ["rhino", -1, -4], ["bison", 3, -4], ["horse", -6, 0], ["rein", -3, 0], ["mega", 0, 0], ["ox", 4, 0], ["boar", -6, 4], ["fox", -4, 4], ["ibex", -2, 4], ["bear", 1, 4]]
				for q in L:
					var x: float = ym.x + q[1] + q[2] / 2.0
					var y: float = ym.y - q[1] + q[2] / 2.0
					var a3: Dictionary
					if q[0] == "deer":
						a3 = g._deer(x, y, 0)
						g.deer.append(a3)
					elif q[0] in ["dog", "wolf", "bear"]:
						a3 = {"kind": "bear" if q[0] == "bear" else "wolf", "x": x, "y": y, "hp": 3, "path": [Vector2(x + 5.0, y - 5.0)], "rt": 60.0, "bite": 0.0, "an": 0.0, "face": 1, "leave": q[1] == -1, "life": 25.0, "tgt": null, "ag": 0.0, "ad": 0.0, "run": true}
						(g.dogs if q[0] == "dog" else g.bears if q[0] == "bear" else g.wolves).append(a3)
						continue
					else:
						a3 = g._wild(q[0], x, y)
						g.wild.append(a3)
					a3.tx = x + 5.0
					a3.ty = y - 5.0
					a3.wp = []
				cam.position = Game.iso(ym.x, ym.y)
				cam.zoom = Vector2(2.0, 2.0)
		elif hs.begins_with("#demogok-"):
			# gökyüzü: #demogok-<kusak|isik>
			g.tut = -1
			var gk := hs.substr(9)
			g.t = floorf(g.t / Game.DAY) * Game.DAY + Game.DAY * (0.32 if gk == "kusak" else 0.93)
			if gk == "isik":
				g.day = Game.SDAYS * 3 + 1
				g.snow = 1.0
			g.raiders = []
			gok.son_gun = g.day
			gok.basla.call_deferred(gk)
			gok.donuk = true
		elif hs.begins_with("#demosinav-"):
			# yaklaşan sınav: #demosinav-<kis|kurak|salgin|fare|akin>, sonuna "-kart" gün gelmiş kartı, "-liste" açık liste
			var sk := hs.substr(11).split("-")
			g.tut = -1
			g.diff = 1
			g.day = maxi(g.day, 90)
			g.age = maxi(g.age, 1)
			for k in 18:
				g.add_vil(g.fire().i + 1.0 + k % 6, g.fire().j + 2.0 + k / 6, false)
			if sk[0] == "akin":
				g.horde_at = g.day + 8
			else:
				g.sinav.next = g.day
				g.sinav.k = sk[0]
				g.sinav.at = g.day + 9
			if sk.size() > 1 and sk[1] == "kart":
				g.event = Game.Sinav.kart(g)
			elif sk.size() > 1:
				ui.show_sinav.call_deferred()
		elif hs.begins_with("#demobuyuk"):
			# büyük olay: #demobuyuk (deprem kartı), #demobuyukisaret (işaret ve danışman)
			g.day = maxi(g.day, 60)
			if hs == "#demobuyukisaret":
				g.great.next = g.day
				g.great.last = "g_savas"
				g.great_day()
			elif hs == "#demobuyuktutulma":
				g.event = g.make_event("g_tutulma")
			else:
				g.event = g.make_event("g_deprem")
		elif hs == "#demococuk":
			# eklemli köylüler yakından: çocuklar ve farklı görünüşler
			var fc := g.fire()
			for k in 5:
				var c := g.add_vil(fc.i + 1.5 + k * 0.7, fc.j + 2.5 + (k % 2) * 0.6, true)
				c.lk = k + 5   # 5–6 tombik, 7–9 son sayfa
			for k in g.vil.size():
				g.vil[k].lk = k + 12
			cam.position = Game.iso(fc.i + 2.0, fc.j + 2.5)
			cam.zoom = Vector2(3.2, 3.2)
			g.speed = 0
		elif hs == "#demokart":
			g.event = g.make_event("h_geyik")
		elif hs.begins_with("#demoolay_"):
			# olay kartı ve resmi: #demoolay_av, #demoolay_x_bal ...
			var oid := hs.substr(10)
			if oid.begins_with("hepsi"):
				ui.sahne_galeri(int(oid.substr(5)))
				return
			var oe: Dictionary = g.make_event(oid)
			g.event = oe if oe.has("t") else {"id": oid, "t": oid, "d": "Kartın resmini görmek için deneme.", "o": ["Tamam"]}
		elif hs == "#demoinsaat":
			# yapım aşamaları: ocağın çevresinde kule, taş anıt ve taş yol farklı ilerlemelerle
			var cc := Game.N / 2
			g.st.w = 900
			g.st.s = 900
			for e in [[-6, 2, "tower", 0.3], [-3, 6, "tower", 0.8], [3, 6, "anit", 0.3], [6, 3, "anit", 0.8], [7, -2, "tower", 1.0]]:
				var ib = null
				for r in range(0, 5):
					for dd in range(-r, r + 1):
						if ib == null and g.can_place(cc + e[0] + dd, cc + e[1] + r, e[2]):
							ib = g.place(e[2], cc + e[0] + dd, cc + e[1] + r)
				if ib != null:
					ib.prog = float(Game.BD[e[2]].work) * e[3]
					ib.done = e[3] >= 1.0
			cam.position = Game.iso(cc + 1, cc + 3)
		elif hs.begins_with("#demoodun"):
			# odunluk, otçu ve şifacı kulübesi yan yana, işçileri başında; "kis": kar altında; "odunkart", "otkart", "sifakart": kartları
			g.tech["otlar"] = true
			for lst in [g.wolves, g.bears, g.raiders, g.deer, g.wild, g.campers]:
				lst.clear()
			g.camp = null
			g.raid_on = 0
			g.trader = null
			for lst in [g.burning, g.bburn]:
				for o in lst:
					o.burn = 0.0
				lst.clear()
			g.bodies.clear()
			for b in g.bld.filter(func(q): return q.k == "anit"):
				g.remove_bld(b)   # zafer penceresi açılmasın
			(func(): ui.visible = hs.contains("kart")).call_deferred()
			var dc := Vector2i(Game.N / 2, Game.N / 2)
			for r in range(8, 40):   # suya ve yapılara uzak açık yer
				var bul := false
				for q in 24:
					var w := dc + Vector2i(roundi(cos(q * TAU / 24) * r), roundi(sin(q * TAU / 24) * r))
					var ok := true
					for y in range(-6, 8):
						for x in range(-7, 8):
							ok = ok and g.inb(w.x + x, w.y + y) and g.T(w.x + x, w.y + y).t == "g" and g.bld_at[(w.y + y) * Game.N + w.x + x] == null
					if ok:
						dc = w
						bul = true
						break
				if bul:
					break
			g.reveal(dc.x, dc.y, 16)
			for y in range(dc.y - 4, dc.y + 6):
				for x in range(dc.x - 5, dc.x + 6):
					var o = g.res_at[y * Game.N + x]
					if o != null:
						o.amt = 0
						g.res_at[y * Game.N + x] = null
						g.res.erase(o)
			for e in ([[-3, 0, "ogut", "ogutkart"], [0, 3, "firin", "firinkart"], [3, 0, "gergi", "gergikart"]] if hs.contains("ekmek") else [[-3, 0, "odunluk", "odunkart"], [0, 3, "otcu", "otkart"], [3, 0, "healer", "sifakart"]]):
				var bo = g.add_bld(e[2], dc.x + e[0], dc.y + e[1], true)
				if hs.contains(e[3]):
					view.sel = bo
			g.vil = g.vil.slice(0, 4)
			for q in 4:
				g.add_vil(dc.x, dc.y)
			for q in g.vil.size():
				g.vil[q].x = dc.x - 2.0 + q * 0.6
				g.vil[q].y = dc.y + 1.5
				g.vil[q].path = []
				g.vil[q].job = null
			g.Sifa.gun(g)
			for q in 9:
				g.otlar.append({"i": dc.x - 4 + q, "j": dc.y + 5 - absi(q - 4) % 3, "k": q % 3, "r": 0})
			g.st.w = 140
			g.st.yk = 14
			if hs.contains("sonuk"):   # yakacaksız kış: ocak söner
				g.st.yk = 0
				g.st.w = 0
				g.day = Game.SDAYS * 3 + 1
				g.snow = 1.0
				g.sonuk_d = g.day
			g.st.ot = 7
			g.mgr.on = false
			g.want = {"yar": 2, "ot": 2, "heal": 1}
			if hs.contains("ekmek"):   # ekmek ve deri zinciri
				g.tech["ekmek"] = true
				g.tech["deri"] = true
				g.st.ta = 90
				g.st.un = 24
				g.st.hd = 9
				g.st.f = 12
				g.st.yk = 60
				g.want = {"ogut": 2, "firin": 2, "derici": 2}
			g.assign_roles()
			if hs.contains("kis"):
				g.day = Game.SDAYS * 3 + 1
				g.snow = 1.0
			g.t = (g.day + 0.35) * Game.DAY
			if hs.contains("hasta"):
				for q in 2:
					var hv: Dictionary = g.vil.filter(func(o): return o.role == "")[q]
					hv.hp = 40
			g.speed = 1
			for q in 115 if not hs.ends_with("2") else 132:   # sonda 2: baltanın indiği an
				g.update(0.05)
			g.speed = 1 if hs.contains("canli") else 0
			cam.position = Game.iso(dc.x - 1.6, dc.y + 0.9) if not hs.contains("sonuk") and not hs.contains("ekmek") else Game.iso(dc.x + 0.5, dc.y + 1.2) if hs.contains("ekmek") else Game.iso(g.fire().i + 0.5, g.fire().j + 0.5)
			cam.zoom = Vector2.ONE * (2.2 if hs.contains("ekmek") else 3.0)
		elif hs.begins_with("#demodoga"):
			load("res://scripts/deneme.gd").doga(self, hs)
		elif hs.begins_with("#demozincir"):
			preload("res://scripts/deneme.gd").zincir(self, hs)
		elif hs.begins_with("#demokislik"):
			# sert kış: yarısı kışlıklı, biri giysisiz; "kart": dikimevinin kartı
			g.age = 3
			for k in ["deri", "kislik", "dokuma", "deri_zirh"]:
				g.tech[k] = true
			g.day = Game.SDAYS * 3 + 1
			g.t = (g.day + 0.4) * Game.DAY
			g.snow = 1.0
			g.st.kc = 3
			g.st.c = 1
			g.st.li = 7
			g.st.yu = 5
			g.Giy.dagit(g)
			for v in g.vil:
				v.cold = v.cold and not v.child
			var fk := g.fire()
			for k in g.vil.size():   # ateşin önünde yan yana
				g.vil[k].x = fk.i + 2.2 + k * 0.55
				g.vil[k].y = fk.j + 4.4 - k * 0.55
				g.vil[k].path = []
			cam.position = Game.iso(fk.i + 3.4, fk.j + 3.2)
			for y in range(fk.j, fk.j + 9):
				for x in range(fk.i, fk.i + 9):
					var o = g.res_at[y * Game.N + x]
					if o != null:
						o.amt = 0
						g.res_at[y * Game.N + x] = null
						g.res.erase(o)
			(func(): ui.visible = hs.contains("kart")).call_deferred()
			cam.zoom = Vector2.ONE * 3.4
			if hs.contains("kart"):
				for b in g.bld:
					if b.k == "tailor":
						view.sel = b
		elif hs.begins_with("#demosilah"):
			# silah duruşları büyük; "kart": bir avcının kartı açık; "sec": silah seçimi açık
			g.age = 4
			for k in ["kemik", "deri", "cakmak", "yay", "okucu", "kalkan", "deri_zirh"] + ([] if hs.contains("tas") else ["bakir_silah", "bakir_zirh"]) + (["tunc_silah"] if hs.contains("tunc") else []):
				g.tech[k] = true
			g.want.hunt = 4
			g.bld.append_array([])
			g.assign_roles()
			for v in g.vil:
				if not v.child:
					v.role = "hunt"
					v.wp = ["mizrak", "yay", "topuz", "sapan"][int(v.id) % 4]
					v.wl = Game.Don.kademe(g)
					v.ar = int(v.id) % 3 != 0
					v.sh = Game.Don.kalkanli(v.wp)
					v.wo = [0.62, 0.95, 0.18, 0.4][int(v.id) % 4]
					v.ao = 0.45
			if hs.contains("savas"):   # üç yanda dayanıklı akıncılar, oyun akar
				g.won = true
				g.stats.ack = 1
				g.raiders = []
				g.wolves = []
				var fo := g.fire()
				for q in 4:
					g.raiders.append({"kind": "raider", "x": fo.i + [10.5, 9.5, 11.5, 8.5][q], "y": fo.j + [7.5, 9.5, 9.5, 10.5][q], "hp": 60, "path": [], "rt": randf(), "bite": 0.0, "an": 0.0, "face": 1, "leave": false, "tgt": null, "loot": null, "brk": 0.0, "fz": null, "life": 90.0})
				for v in g.vil:
					v.x = fo.i + 7.5 + (int(v.id) % 3)
					v.y = fo.j + 7.5 + (int(v.id) % 2)
				cam.position = Game.iso(fo.i + 9, fo.j + 8)
				cam.zoom = Vector2.ONE * 2.0
				view.follow = g.vil[0]
				(func(): g.speed = 1; ui.visible = false).call_deferred()   # arayüz gizli: yalnız savaş görünsün
			elif hs.contains("kamp"):   # akıncı kampının kartı, avcıların yarısı silahsız
				if g.camp == null:
					g.make_camp()
				g.vil[0].wp = ""
				g.vil[1].wp = ""
				view.sel = g.camp
			elif hs.contains("atolye"):   # atölyenin kartı: sıradaki tamir
				for b in g.bld:
					if b.k == "workshop":
						view.sel = b
			elif hs.contains("kart") or hs.contains("sec"):
				view.sel = g.vil[0]
				ui.card_sel = view.sel
				ui.acts_sil = hs.contains("sec")
			else:
				view.silah_demo = true
				cam.zoom = Vector2.ONE * 3.2
		elif hs.begins_with("#demoyon"):   # köylüler önden, yandan, arkadan
			view.yon_demo = true
			view.giysi_demo = hs.trim_prefix("#demoyon")
			cam.zoom = Vector2.ONE * 2.2
			ui.visible = false
		elif hs == "#demorig":
			view.rig_demo = true
			for k in g.vil.size():
				g.vil[k].sx = "m" if k % 2 == 0 else "f"
		elif hs == "#demowin":
			g.won = true
			g.epic_start()
		elif hs.begins_with("#demohikaye"):
			# "#demohikaye" ilk kart · "#demohikaye=buz,2" o hikâyenin o bölümü · sonuna ",is" iş verilmiş, ",iz" bütün izler haritada
			g.age = 3
			g.tut = -1
			g.reveal(Game.N / 2.0, Game.N / 2.0, 40)
			var hp := (hs.get_slice("=", 1) if "=" in hs else "kardes,1").split(",")
			g.saga = Game.Saga.bos()
			g.saga.k = hp[0]
			g.saga.c = int(hp[1]) - 1
			g.saga.ph = "kart"
			g.event = Game.Saga.kart(g)
			if hp.size() > 2:
				if hp[2] == "iz":
					# dördüncü değer: kamera o ize bakar
					var hc := Game.N / 2
					var hx := [["halka", -9, -9], ["kamp", 9, -9], ["buz", -12, 4], ["sal", 4, 12], ["in", 12, 2], ["damar", 0, -14], ["ocakizi", -4, 12], ["iz", 13, 9], ["kazik", -14, -3], ["tasocak", 8, -15], ["elmagara", -16, 10], ["filiz", 0, 17], ["agilyeri", 17, -4], ["araba", 16, 3], ["haydut", -8, -17], ["dag", -18, 3]]
					g.event = null
					for h in hx:
						for o in g.res.duplicate():
							if o.amt > 0 and absi(o.i - hc - h[1]) <= 3 and absi(o.j - hc - h[2]) <= 3:
								o.amt = 0
								g.res_at[o.j * Game.N + o.i] = null
								g.res.erase(o)
						g.marks.append({"i": hc + h[1], "j": hc + h[2], "hk": h[0]})
						if hp.size() > 3 and hp[3] == h[0]:
							cam.position = Game.iso(hc + h[1] + 0.5, hc + h[2] + 0.5)
				else:
					g.resolve_event(0)
					if g.saga.site != null:
						cam.position = Game.iso(g.saga.site.i + 0.5, g.saga.site.j + 0.5)
		elif hs.begins_with("#demosahne"):
			# bütün kart sahneleri yan yana, sayfa başına 20
			var galeri := GridContainer.new()
			galeri.columns = 4
			galeri.z_index = 50
			ui.add_child(galeri)
			var sy := int(hs.get_slice("=", 1)) if "=" in hs else 0      # "=1": ikinci sayfa (0-4)
			var sl: Array = ui.ev_art.S.keys()
			for sk in sl.slice(sy * 20, sy * 20 + 20):
				if true:
					var sh: Control = ui._sahne(62)
					sh.custom_minimum_size = Vector2(207, 62)
					sh.ad = sk
					galeri.add_child(sh)
		elif hs.begins_with("#demotarla"):
			# tarlalar: değişik boy ve evreler; "ciz": çizim kipi, "kart": tarla kartı, "kis": kar
			var f0 := g.fire()
			var ox: int = f0.i + 14
			var oy: int = f0.j + 10
			var eb := 99999
			for q0 in 200:   # göl ve bina olmayan geniş bir yer
				var yc := Vector2.from_angle(q0 * 0.9) * (12.0 + q0 * 0.12)
				var ax := int(f0.i + yc.x)
				var ay := int(f0.j + yc.y)
				var kp := 0
				for j in range(ay - 6, ay + 10):
					for i in range(ax - 9, ax + 9):
						if not g.inb(i, j) or g.T(i, j).t == "w" or g.bld_at[j * Game.N + i] != null:
							kp += 1
				if kp < eb:
					eb = kp
					ox = ax
					oy = ay
			for j in range(oy - 8, oy + 14):
				for i in range(ox - 10, ox + 16):
					var q: int = j * Game.N + i
					if g.T(i, j).t == "w" or g.bld_at[q] != null:
						continue
					g.T(i, j).erase("hl")
					if (i * 7 + j * 5) % 9 != 0 and g.res_at[q] != null:
						g._bury_res(q)
			g.seen.fill(1)
			g.fog_full = true
			var nn := 0
			for e in [[-6, -5, 7, 5, "ripe"], [3, -5, 4, 5, "growing"], [-6, 2, 4, 4, "empty"], [0, 2, 8, 6, "mix"], [-8, 7, 5, 2, "growing"]]:
				var r := Rect2i(ox + e[0], oy + e[1], e[2], e[3])
				if not g.field_info(r).bad.is_empty():
					continue
				var fg: int = g.fg_next
				g._add_parcels(r, fg, true)
				for b in g.field_group(fg):
					nn += 1
					b.stage = e[4] if e[4] != "mix" else ["growing", "ripe", "empty", "growing"][nn % 4]
					b.g = Game.GROW * fmod(nn * 0.37, 1.0) if b.stage == "growing" else 0.0
					if b.stage == "empty":
						b.ns = nn % 2 == 0
					b.fert = [1.0, 0.95, 0.7, 1.1][nn % 4]
					b.cr = Game.EKIN.keys()[(fg + (4 if hs.contains("pamuk") else 0)) % 6]
					b.ck = b.cr
					if hs.contains("kart"):
						view.sel = b
			g.stats.tohum = {"arpa": 1, "bugday": 1, "mercimek": 1, "cavdar": 1, "keten": 1, "pamuk": 1}
			for ek in Game.EKIN:
				g.add_seed(ek, 7)
			g.want.farm = 6
			g.assign_roles()
			if hs.contains("kis"):
				g.day = Game.SDAYS * 3 + 1
				g.t = (g.day + 0.4) * Game.DAY
				g.snow = 1.0
				for b in g.bld:
					if b.k == "field":
						b.stage = "empty"
			cam.position = Game.iso(ox, oy + 1)
			cam.zoom = Vector2.ONE * 1.0
			if hs.contains("ciz"):
				set_mode.call_deferred("field")
			if hs.contains("yabani"):
				var yb := g.res.filter(func(o): return o.has("to") and o.amt > 0)
				yb.sort_custom(func(p, q): return Vector2(p.i - f0.i, p.j - f0.j).length() < Vector2(q.i - f0.i, q.j - f0.j).length())
				view.sel = yb[0]
				cam.position = Game.iso(yb[0].i, yb[0].j)
				cam.zoom = Vector2.ONE * 1.6
		elif hs == "#demodestan":
			# destan: zaferden sonra, birkaç iş bitmiş, Kabile paneli hedeflerde
			g.age = 4
			g.won = true
			g.epic_start()
			g.epic.done = ["zafer3", "reis10"]
			g.epic.san = 5
			g.cult = 31200.0
			g.stats.ack = 1   # zafer penceresi geçilmiş olsun
			ui.call_deferred("open_kabile")
		elif hs.begins_with("#demoharita") or hs == "#demotepe":
			# büyük harita: sis kalkar, kamera en yakın akarsu ile tepe arasına bakar ("#demoharitagece": gece)
			if hs.ends_with("gece"):
				g.t = (g.day + 0.95) * Game.DAY
			g.seen.fill(1)
			g.fog_full = true
			var c := Game.N / 2
			var bw := Vector2i(c, c)
			var bd := 1e9
			for q in Game.N * Game.N:
				var tt: Dictionary = g.tiles[q]
				if (tt.t == "w" and hs.begins_with("#demoharita")) or tt.get("hl", false):
					var dd := Vector2(q % Game.N - c, q / Game.N - c).length()
					if dd > 12 and dd < bd:
						bd = dd
						bw = Vector2i(q % Game.N, q / Game.N)
			cam.position = Game.iso(bw.x, bw.y)
			cam.zoom = Vector2.ONE * 0.5
		elif hs.begins_with("#demokomsu"):
			# komşu kabileler: hepsi bulunmuş, kamera ilk köyde; "#demokomsupanel" Kabile panelini açar
			g.seen.fill(1)
			g.fog_full = true
			for tb in g.tribes:
				tb.found = true
				tb.met = true
			if not g.tribes.is_empty():
				cam.position = Game.iso(g.tribes[0].i + 0.5, g.tribes[0].j + 0.5)
				cam.zoom = Vector2.ONE * 0.9
			if hs == "#demokomsupanel":
				ui.call_deferred("open_kab")
			elif hs == "#demokomsuev" and not g.tribes.is_empty():
				g.event = g.make_event("komsu_ilk", int(g.tribes[0].id))
		elif hs == "#demogece":
			g.t = (g.day + 0.95) * Game.DAY
			g.set_weather("rain", 1)
			g.wet = 0.9
		elif hs == "#demoyagmur":
			g.set_weather("rain", 1)
			g.wet = 0.9
		elif hs == "#demosonbahar":
			g.day = Game.SDAYS * 2 + 1
			g.t = (g.day + 0.4) * Game.DAY
		elif hs == "#demokis":
			g.day = Game.SDAYS * 3 + 1
			g.t = (g.day + 0.4) * Game.DAY
			g.snow = 1.0
		elif hs == "#demokar":
			g.snow = 0.6
		elif hs == "#demokosu":
			meta.legacy = maxi(meta.legacy, 12)
			ui.open_newg()
			ui.newg_scen = "kosu"
			ui._sync_newg()
		elif hs == "#demolost":
			g.scen = "kosu"
			g.lost = true
		elif hs.begins_with("#demokuyu"):
			for b in g.bld:
				if b.k == "well" and b.done:
					cam.position = Game.iso(b.i + 0.5, b.j + 1.5)
					cam.zoom = Vector2.ONE * 2.6
			if hs == "#demokuyukis":
				g.day = Game.SDAYS * 3 + 1
				g.t = (g.day + 0.4) * Game.DAY
				g.snow = 1.0
			elif hs == "#demokuyukurak":
				g.set_weather("drought", 3)
		elif hs == "#demoagac":
			# gelişim ağacı: Orta Taş, yeni buluşlar görünsün
			g.age = 1
			for k in ["kemik", "deri", "kurutma", "otlar", "ruhlar", "age1", "yay"]:
				g.tech[k] = 1
			g.kp = 40
			ui.tree.call_deferred("open")
		elif hs == "#demomasal":
			# Gelenekler sekmesi: Cilalı Taş, birikmiş bilgi, şaman hazır (masal ve çağ hazırlığı kartları başta)
			g.age_free = false
			g.age = 2
			g.kp = 150
			var fcm := g.fire()
			var shm = null
			for r in range(3, 14):
				for dx in range(-r, r + 1):
					if shm == null and g.can_place(fcm.i + dx, fcm.j + r, "shaman"):
						shm = g.add_bld("shaman", fcm.i + dx, fcm.j + r, true)
			g.want.shaman = 1
			g.assign_roles()
			ui.tree.call_deferred("open")
			ui.tree.call_deferred("set_tab", "trad")
		elif hs.begins_with("#demosaman"):
			# şaman kartı: Cilalı Taş törenleri görünsün
			g.age = 2
			var shb = null
			for b in g.bld:
				if b.k == "shaman":
					shb = b
			var fc := g.fire()
			for r in range(3, 14):
				if shb != null:
					break
				for dx in range(-r, r + 1):
					if shb == null and g.can_place(fc.i + dx, fc.j + r, "shaman"):
						shb = g.add_bld("shaman", fc.i + dx, fc.j + r, true)
			if shb != null:
				g.st.f = 200
				g.st.w = 300
				g.st.s = 300
				view.sel = shb
				ui.acts_role = hs.ends_with("2")
				cam.position = Game.iso(shb.i + 0.5, shb.j + 0.5)
				cam.zoom = Vector2.ONE * 1.6
		elif hs.begins_with("#demoduvar"):
			# duvar ve dikili taş resimleri: boş bir alana iki yönde duvarlar, ortada dikili taş
			if hs.contains("kis"):
				g.day = Game.SDAYS * 3 + 1
				g.t = (g.day + 0.4) * Game.DAY
				g.snow = 1.0
			for ch in hs:
				if ch >= "1" and ch <= "4":
					g.age = int(ch)
			var fc := g.fire()
			var spot := Vector2i(-1, -1)
			for r in range(6, 30):
				for dx in range(-r, r + 1, 2):
					if spot.x >= 0:
						break
					var ok := true
					for q in 36:
						var qi: int = fc.i + dx + q % 6
						var qj: int = fc.j + r + q / 6
						if not g.inb(qi, qj) or g.T(qi, qj).t == "w" or g.T(qi, qj).get("hl", false) or g.bld_at[qj * Game.N + qi] != null:
							ok = false
							break
					if ok:
						spot = Vector2i(fc.i + dx, fc.j + r)
			if spot.x >= 0:
				for q in 36:
					var qq: int = (spot.y + q / 6) * Game.N + spot.x + q % 6
					if g.res_at[qq] != null:
						g.res.erase(g.res_at[qq])
						g.res_at[qq] = null
				for d in 6:
					for e in [["fence", d, 0], ["fence", 0, d], ["wall", d, 5], ["swall", 5, d]]:
						if g.can_place(spot.x + e[1], spot.y + e[2], e[0]):
							var wb = g.place(e[0], spot.x + e[1], spot.y + e[2])
							if wb != null:
								wb.done = true
				g.add_bld("menhir", spot.x + 2, spot.y + 2, true)
				var mb2 = g.add_bld("menhir", spot.x + 3, spot.y + 3, false)
				mb2.prog = 2.0
				cam.position = Game.iso(spot.x + 3, spot.y + 3) - Vector2(0, 20)
				cam.zoom = Vector2.ONE * 2.0
		elif hs.begins_with("#demohayvan"):
			# yeni hayvanlar yakından: boş bir çayırda iki sıra (üstte büyükler, altta küçükler), oyun durur
			if hs.contains("kis"):
				g.day = Game.SDAYS * 3 + 1
				g.t = (g.day + 0.4) * Game.DAY
				g.snow = 1.0
			var fc := g.fire()
			var spot := Vector2i(-1, -1)
			for r in range(8, 40):
				for dx in range(-r, r + 1, 3):
					if spot.x >= 0:
						break
					var ok := true
					for q in 100:
						var qi: int = fc.i + dx + q % 10
						var qj: int = fc.j + r + q / 10
						if not g.inb(qi, qj) or g.T(qi, qj).t == "w" or g.T(qi, qj).get("hl", false) or g.bld_at[qj * Game.N + qi] != null or g.spec_at.has(qj * Game.N + qi):
							ok = false
							break
					if ok:
						spot = Vector2i(fc.i + dx, fc.j + r)
			if spot.x >= 0:
				for q in 100:
					var qq: int = (spot.y + q / 10) * Game.N + spot.x + q % 10
					if g.res_at[qq] != null:
						g.res.erase(g.res_at[qq])
						g.res_at[qq] = null
				# ekranda yatay sıra: x artarken y azalır
				var cx: float = spot.x + 5.0
				var cy: float = spot.y + 5.0
				var rows := [["horse", "bison", "rein", "mega"], ["ibex", "hare", "fox", "beaver"]]
				for ri in 2:
					for k in 4:
						for n in 2:
							var off: float = (k * 2 + n) * 0.85 - 3.0
							var a: Dictionary = g._wild(rows[ri][k], cx + off - 1.2 + ri * 2.2, cy - off - 1.2 + ri * 2.2)
							a.wait = 999.0
							a.fl = -999.0
							a.face = 1 if n == 0 else -1
							a.hx = a.x
							a.hy = a.y
							g.wild.append(a)
				g.reveal(cx, cy, 14)
				g.speed = 0
				cam.position = Game.iso(cx, cy) - Vector2(0, 26)
				cam.zoom = Vector2.ONE * 1.6
		elif hs == "#demoanit":
			for b in g.bld:
				if b.k == ("tower" if hs.ends_with("t") and false else "anit"):
					cam.position = Game.iso(b.i + 0.5, b.j + 0.5) - Vector2(0, 20)
					cam.zoom = Vector2.ONE * 2.2
					if b.k == "tower":
						break
	ui._sync_speed()
	ui.render_jobs()

## deneme kipi (adres sonuna #demo): kayıt yapılmaz, hayvanlar ve yeni binalar ocağın yanına konur
func _demo() -> void:
	demo = true
	_start_fresh(1, false)
	var c := Game.N / 2
	g.age_free = true   # deneme: çağlar köy şartı aranmadan açılsın
	g.kp = 60
	for k in ["kemik", "deri", "kurutma", "otlar", "ruhlar", "kopek", "age1", "evcil", "yay", "kazik", "cakmak", "age2"]:
		g.research(k)
	g.st.w = 400
	g.st.s = 200
	var spots := [[c - 3, c + 1, "workshop"], [c - 3, c - 2, "tailor"], [c + 1, c + 3, "rack"], [c - 1, c + 4, "healer"], [c + 4, c + 2, "totem"], [c + 3, c - 4, "pen"], [c + 5, c - 1, "lodge"]]
	for e in spots:
		for d in 4:
			if g.can_place(e[0] + d, e[1], e[2]):
				var b = g.place(e[2], e[0] + d, e[1])
				b.done = true
				g.built(b)
				break
	var x0 := c + 0.5
	var y0 := c + 0.5
	for e in [["mammoth", 6, 2], ["rhino", 2, 6], ["goat", -5, 3], ["sheep", -4, 5], ["boar", 4, -5]]:
		g.wild.append(g._wild(e[0], x0 + e[1], y0 + e[2]))
	g.spawn_bear()
	if not g.bears.is_empty():
		g.bears[0].x = x0 - 6
		g.bears[0].y = y0 - 2
	g.t = (g.day + 0.4) * Game.DAY
	g.spawn_raid()
	for k in g.raiders.size():
		g.raiders[k].x = x0 + 2 + k * 0.7
		g.raiders[k].y = y0 - 6 + k * 0.3
	for d in range(-4, 5):
		var rb = g.place("road", c + d, c + 2) if g.can_place(c + d, c + 2, "road") else null
		if rb != null:
			rb.done = true
	for d in range(1, 8):
		g.wear[(c - 1) * Game.N + c + d] = 60
	var tr = g.res.filter(func(o): return o.k == "tree" and o.amt > 0)
	tr.sort_custom(func(a, b): return g.d2(a.i, a.j, c, c) < g.d2(b.i, b.j, c, c))
	tr[0].pri = true
	g.st.cu += 4
	for e in [[-4, -3, "tower"], [3, 5, "anit"]]:
		var ok := false
		for r in range(0, 4):
			for dx in range(-r, r + 1):
				for dy in range(-r, r + 1):
					if not ok and g.can_place(c + e[0] + dx, c + e[1] + dy, e[2]):
						var b = g.place(e[2], c + e[0] + dx, c + e[1] + dy)
						if b != null:
							b.done = true
							g.built(b)
							ok = true
	for d in range(0, 5):
		for k in ["wall", "swall"]:
			var jj := c - 7 if k == "wall" else c - 8
			if g.can_place(c + d, jj, k):
				var wb = g.place(k, c + d, jj)
				wb.done = true
		# çit sağ-yukarı yönde (aynalanmış parça denensin)
		if g.can_place(c - 6, c - 2 - d, "fence"):
			var fb = g.place("fence", c - 6, c - 2 - d)
			if fb != null:
				fb.done = true
	g.spawn_trader()
	g.trw = null
	g.tech["kuyu"] = 1
	for e in [["grave", 4, 6], ["shaman", 6, 3], ["menhir", -6, 5]]:
		if g.can_place(c + e[1], c + e[2], e[0]):
			var nb = g.add_bld(e[0], c + e[1], c + e[2], true)
			nb.gn = 3
	g.bodies.append({"x": c + 3.5, "y": c + 4.5, "name": "Yaşlı Ata", "d": 0, "cl": false})
	for o in g.res:
		if o.k == "tree" and o.amt > 0 and absi(o.i - (c + 9)) <= 2 and absi(o.j - (c + 1)) <= 3:
			o.burn = 9999.0
			g.burning.append(o)
			break
	g.add_bld("forester", c - 8, c - 2, true) if g.can_place(c - 8, c - 2, "forester") else null
	g.camp = {"x": c + 14.5, "y": c - 6.5, "atk": false, "sp": false, "camp": true}
	g.reveal(c + 0.5, c + 0.5, 22)
	var cave := {"spk": "cave", "i": c - 10, "j": c + 6, "found": true, "done": false}
	g.specs.append(cave)
	g.spec_at[cave.j * Game.N + cave.i] = cave
	g.camp_ruin = {"x": c - 4.5, "y": c + 9.5, "until": g.day + 12}
	for e in [["ochre", c + 4, c + 9], ["copper", c - 9, c + 1], ["salt", c - 2, c + 10]]:
		var spx := {"spk": e[0], "i": e[1], "j": e[2], "found": true, "done": false}
		g.specs.append(spx)
		g.spec_at[spx.j * Game.N + spx.i] = spx
	if not g.raiders.is_empty():
		g.raiders[0].chief = true
		g.raiders[0].hp = 16
	g.add_zone("nocut", c - 12, c - 6, c - 7, c - 1)
	g.add_zone("gather", c + 6, c + 7, c + 11, c + 11)
	for e in [[c + 7, c + 4], [c + 8, c + 4]]:
		if g.can_place(e[0], e[1], "trap"):
			var tb = g.add_bld("trap", e[0], e[1], true)
			if e[0] == c + 8:
				tb.done = false
				tb.sprung = true
	g.vil[0].ti = "hunt"
	g.vlog(g.vil[0], "Bir mamut avladı.")
	var wspots: Array = []
	for dy in [2, 3, 1, 4, 5, -3, 6]:
		for dx in range(2, 10):
			wspots.append([c - dx, c + dy])
	for ws in wspots:
		if g.can_place(ws[0], ws[1], "well"):
			var wi: int = ws[0]
			var wj: int = ws[1]
			var wb = g.add_bld("well", wi, wj, true)
			wb.wy = 30
			# sucular: biri ip çekiyor, ikisi su taşıyor (omuzda / başta)
			var wv: Array = g.vil.filter(func(o): return not o.child)
			if wv.size() >= 4:
				wv[3].x = wi + 0.4; wv[3].y = wj + 1.4; wv[3].path = []; wv[3].face = 1
				wv[3].job = {"type": "water", "b": wb, "spot": null, "ph": "draw"}
				for q in 2:
					var o = wv[1 + q]
					o.x = wi - 0.6 + q * 1.4; o.y = wj + 2.6 + q * 0.4; o.path = []; o.job = null
					o.carry = {"r": "wa", "n": 3, "k": "well"}
			for e in [[wi - 2, wj + 2], [wi + 2, wj + 2], [wi - 2, wj], [wi, wj + 3]]:
				if g.can_place(e[0], e[1], "well"):
					var wb2 = g.add_bld("well", e[0], e[1], false)
					wb2.prog = 4.0
					break
			break
	g.vil[1].sick = 1
	g.vil[2].cold = true
	for b in g.bld:
		if b.k == "hut" and b.done:
			b.lv = 2
			break
	for b in g.bld:
		if b.k == "field":
			b.rest = true
			b.fert = 0.6
			break
	for i in 40:  # istatistik grafiği için örnek geçmiş
		g.hist.append([i + 1, 5 + i / 3, 30 + int(abs(sin(i * 0.3)) * 120) + i * 3, 20 + i * 4, i * 2])
	g.speed = 0
	cam.position = Game.iso(x0, y0)
	cam.zoom = Vector2.ONE * 1.1
	ground.refresh()

func _start_fresh(diff := 1, tut := false, scen := "") -> void:
	var dk := Time.get_date_string_from_system()
	if scen == "gunluk":
		g.seed_override = Game.daily_seed_for(dk)
	g.mtype = ui.newg_map if scen == "" and ui.newg_map != "" else "vadi"
	if scen == "" and ui.newg_seed > 0:
		g.seed_override = ui.newg_seed   # pencerede görünen harita
	ui.newg_seed = 0
	g.fresh_game()
	g.diff = diff
	g.tut = 0 if tut else -1
	if tut and not demo:   # öğreticiyle başlayan yeni oyuncudur: ipuçları baştan
		meta.ipucu = []
	g.setup_scen(scen)
	if ui.newg_ad != "":
		g.ad = ui.newg_ad
		ui.newg_ad = ""
	Game.Oyku.basla(g)   # kişi sayısı görev kurulduktan sonra bellidir
	gec_gun = 0
	basla_t = g.t
	Game.Ilk.basla(g)   # göreve göre kişi sayısı burada belli
	if scen == "gunluk":
		g.daily_key = dk
	if scen == "kosu" and not demo:
		var pk: Array = ui.newg_perks.duplicate()
		var cost := 0
		for p in Game.PERKS:
			if pk.has(p.k):
				cost += p.cost
		if cost <= meta.legacy:
			meta.legacy -= cost
			g.apply_perks(pk)
			_meta_save()
		ui.newg_perks = []
	if ui != null:
		ui.yeni_koy()
	ground.refresh()
	cam.position = Game.iso(Game.N / 2.0, Game.N / 2.0) + Vector2(0, 16)
	cam.zoom = Vector2.ONE * 1.35 * clampf(base_h / 390.0 * 0.75, 1.0, 1.6)

## onayli: şimdiki köy saklanamadı ama oyuncu yine de sürdürdü
func new_game(diff := 1, tut := false, scen := "", onayli := false) -> void:
	if not demo:   # deneme kipinde gerçek kayıt silinmesin
		if not onayli and not sakla():   # yeni kabile kurulunca eski köy kaybolmasın
			ui.sakla_sor(func(): new_game(diff, tut, scen, true))
			return
		Kayit.sil(SAVE)
	ui.kab_seen = false
	ui.adv_on = false
	ui.win_box.visible = false   # eski zafer penceresi yeni oyunda kalmasın
	_start_fresh(diff, tut, scen)
	set_mode("")
	view.sel = null
	ui.open_sheet(null)
	ui._sync_speed()
	ui.show_toast("%s · %s. %s" % [Game.SCEN[scen].name, Game.DIFFN[g.diff], Game.SCEN[scen].d if scen != "gunluk" else "Bugünün hedefi: " + g.goal_text()], false)
	save_game()   # yeni köy ilk anından kayıtlı

var gok                  # gökyüzü olayları (gok.gd)
var mouse_hover := false

## tek kareye konan bina kipi (duvar/patika gibi art arda çizilenler değil)
func single_mode() -> bool:
	var k: String = view.mode
	return k != "" and k != "goto" and not Game.WALLS.has(k) and k != "road" and not k.begins_with("zone_")

func _sync_ghost() -> void:
	if view.cizim():
		_field_sync()
		return
	var hv: Vector2i = view.hover
	var ok := false
	if single_mode() and g.inb(hv.x, hv.y):
		if view.mode == "move":
			ok = view.sel != null and view.sel.has("k") and g.can_place(hv.x, hv.y, view.sel.k)
		else:
			ok = g.can_place(hv.x, hv.y, view.mode) and g.afford(view.mode)
	ui.set_hint_ok(single_mode() and not mouse_hover and g.inb(hv.x, hv.y), ok)

# ---------------- sürükleyerek yerleştirme (telefon) ----------------
var gdrag := false

# ---------------- tarla çizme: köşelerden çek, içinden sürükle ----------------
var fdrag := -1                  # sürüklenen köşe (0–3), 4: bütünü, -1: yok
var fgrab := Vector2i.ZERO       # bütünü sürüklerken tutulan kare (köşeye göre)
var fsize := Vector2i(4, 3)      # son çizilen boy
var fbas := Vector2i.ZERO        # bu sefer açılan boy (odun azsa fsize'dan küçük)
var grow_fg := -1                # büyütülecek tarla
var fyard := false               # köşeden çekmeyi öğrendi: yardım satırı kalkar
var fekin := "arpa"              # ekilecek ekin

func grow_field(b: Dictionary) -> void:
	grow_fg = b.fg
	set_mode("field")

func _field_start() -> void:
	view.fr_fg = grow_fg
	view.fr_old = g.field_rect(grow_fg) if grow_fg >= 0 else Rect2i()
	grow_fg = -1
	if view.fr_fg >= 0:
		view.fr = view.fr_old
		fekin = g.field_group(view.fr_fg)[0].cr
		_field_goster()
		return
	if not g.ekin_known(fekin):
		fekin = "arpa"
	# odun yetmiyorsa yeten boyda başlar: öğreticide ilk tarla "Olmaz" diye açılıyordu
	var boy := fsize
	while maxi(boy.x, boy.y) > 2 and Game.field_cost(boy.x * boy.y) > int(g.st.w):
		if boy.x >= boy.y:
			boy.x -= 1
		else:
			boy.y -= 1
	fbas = boy
	# ekran ortasına en yakın, engelsiz (yoksa engeli en az) yer
	var vs := get_viewport().get_visible_rect().size
	var c := _tile_at(vs * Vector2(0.5, 0.56) + Vector2((side_to - side_cur) * cam.zoom.x, 0))
	var best := Vector2i(floori(c.x), floori(c.y)) - boy / 2
	var bd := 1e12
	var f: Dictionary = g.fire()
	var xf := get_viewport().get_canvas_transform()
	for dj in range(-10, 11):
		for di in range(-10, 11):
			var o := Vector2i(floori(c.x) + di, floori(c.y) + dj) - boy / 2
			var sc := Vector2(di, dj).length()
			var m := Vector2(o) + Vector2(boy) * 0.5
			if absf(m.x - f.i) < boy.x * 0.5 + 3.0 and absf(m.y - f.j) < boy.y * 0.5 + 3.0:
				sc += 40.0   # ateş başı ve şenlik yeri boş kalsın
			var sp: Vector2 = xf * Game.iso_v(m) - Vector2((side_to - side_cur) * cam.zoom.x, 0)
			if sp.x < 230.0 or sp.x > vs.x - 150.0 or sp.y < 215.0 or sp.y > vs.y - 95.0:
				sc += 30.0   # yazıların, düğmelerin altında kalmasın
			if sc >= bd:
				continue
			for y in boy.y:
				for x in boy.x:
					if not g.field_ok(o.x + x, o.y + y):
						sc += 60.0
					elif g.res_at[(o.y + y) * Game.N + o.x + x] != null:
						sc += 0.7
			if sc < bd:
				bd = sc
				best = o
	view.fr = Rect2i(best, boy)
	_field_goster()

## çizilen tarla yazı kutusu ile alttaki ekin şeridi arasındaki boşluğa gelsin
func _field_goster() -> void:
	var vs := get_viewport().get_visible_rect().size
	var m := Game.iso_v(Vector2(view.fr.position) + Vector2(view.fr.size) * 0.5) + Vector2(side_to, 0)
	var to: Vector2 = m - Vector2(0.0, (0.63 - 0.5) * vs.y) / cam.zoom.x
	var from := cam.position
	view.follow = null
	var tw := create_tween()
	tw.tween_method(func(k: float):
		if fdrag < 0 and view.cizim():
			cam.position = from.lerp(to, k)
			_clamp_cam(), 0.0, 1.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _field_sync() -> void:
	if view.mode == "yik":
		_yik_sync()
		return
	var inf := g.field_info(view.fr, view.fr_old, fekin)
	view.fr_info = inf
	var why := g.field_why(view.fr, inf)
	var r: Rect2i = view.fr
	var ver := "~%d kişi doyurur · yılda ~%d %s" % [inf.feeds, inf.year, "tahıl" if Game.EKIN[fekin].get("ta", false) else "yiyecek"]
	if inf.lif > 0:
		ver = ("yılda ~%d kişiye giysi\nHasatta ~%d, yılda ~%d lif" % [inf.lif_y / 2, inf.lif, inf.lif_y]) + ("" if inf.harvest <= 0 else " · yılda ~%d yiyecek" % inf.year) + (" (sulanırsa)" if Game.EKIN[fekin].get("su", false) else "")
	var t := "Tarla %d×%d · %s\nBedel: %d odun, %d tohum · %d çiftçi" % [r.size.x, r.size.y, ver, inf.cost, inf.seed, inf.farmers]
	if inf.gone > 0:
		t = "Tarla %d×%d · %s\n%d kare kalkar, %d odun yerde kalır%s" % [r.size.x, r.size.y, ver, inf.gone, Game.Yik.kucul_odun(g, view.fr_fg, r), " · bedel %d odun" % inf.cost if inf.cost > 0 else ""]
	if inf.trees + inf.rocks > 0:
		t += " · " + ", ".join(([("%d ağaç/çalı" % inf.trees)] if inf.trees > 0 else []) + ([("%d kaya" % inf.rocks)] if inf.rocks > 0 else [])) + " temizlenir"
	if why != "":
		t += "\n" + why
	elif not fyard:
		t += "\nKöşeden çek: dışa büyür, içe küçülür." if view.fr_fg >= 0 else "\nKöşesinden çek: boyu. İçinden sürükle: yeri."
	elif g.seeds(fekin) < inf.seed:
		t += "\n%s tohumu az (%d): bir kısmı ekilir, hasatta tohum artar." % [Game.EKIN[fekin].n, g.seeds(fekin)]
	ui.set_hint(t)
	ui.set_hint_ok(true, why == "", "Kur" if view.fr_fg < 0 else "Tamam")

## basılan yerde ne tutuluyor: köşe (30 px), tarlanın içi (4) ya da hiçbiri
func _field_hit(p: Vector2) -> int:
	var xf := get_viewport().get_canvas_transform()
	var best := -1
	var bd := 34.0
	for q in 4:
		var d: float = (xf * view.fr_corner(q)).distance_to(p)
		if d < bd:
			bd = d
			best = q
	if best >= 0:
		return best
	var t := _tile_at(p)
	return 4 if view.fr_fg < 0 and Rect2(view.fr).has_point(t) else -1

func _field_drag(p: Vector2) -> void:
	var t := _tile_at(p)
	var r: Rect2i = view.fr
	if fdrag == 4:
		r.position = Vector2i(floori(t.x), floori(t.y)) - fgrab
	else:
		# tutulan köşe parmağı izler, karşı köşe yerinde kalır
		var u: Vector2i = view.FR_C[fdrag]
		var k := Vector2i(roundi(t.x), roundi(t.y))
		var a := r.position
		var e := r.end
		var ob: Rect2i = view.fr_old
		var enaz := 1 if view.mode == "yik" else Game.FIELD_MIN
		var encok := YIK_MAX if view.mode == "yik" else Game.FIELD_MAX
		for x in 2:   # boyutlandırılan tarla küçülebilir ama eskisinden en az iki sıra kalır
			if u[x] == 1:
				e[x] = clampi(k[x], maxi(a[x] + enaz, ob.position[x] + enaz if ob.size.x > 0 else 0), a[x] + encok)
			else:
				a[x] = clampi(k[x], e[x] - encok, mini(e[x] - enaz, ob.end[x] - enaz if ob.size.x > 0 else 1 << 20))
		r = Rect2i(a, e - a)
	if r != view.fr:
		view.fr = r
		fyard = true
		_field_sync()
	_edge_scroll(p)

# ---------------- alan çizip yıkma ----------------
const YIK_MAX := 40
var yik_suz := "hepsi"           # hangi yapılar seçilsin (Yik.SUZ)

func _yik_start() -> void:
	var vs := get_viewport().get_visible_rect().size
	var c := _tile_at(vs * Vector2(0.5, 0.56) + Vector2((side_to - side_cur) * cam.zoom.x, 0))
	view.fr = Rect2i(floori(c.x) - 2, floori(c.y) - 2, 4, 4)
	_field_goster()

func _yik_sync() -> void:
	if yik_suz == "geri" and not g.bld.any(Game.Yik.isaretli):
		yik_suz = "hepsi"
	view.yik_l = Game.Yik.alan(g, view.fr, yik_suz)
	var o := Game.Yik.ozet(g, view.yik_l)
	var t := "Alanı köşelerinden çek, içinden sürükleyip taşı."
	if yik_suz == "geri":
		t = ("Sökülmekten vazgeçilecek: %s" % o.ad if o.n > 0 else "Alanda sökülecek yapı yok.") + "\n" + t
	elif o.n > 0:
		var g2 := Game.Yik.bedel_s(o)
		t = "Yıkılacak: %s%s\n%s" % [o.ad, "\nGeri dönecek: " + g2 if g2 != "" else "", "Köylüler söker, malzemesini yerden taşır."]
	else:
		t = "Alanda yıkılacak yapı yok.\n" + t
	ui.set_hint(t)
	ui.set_hint_ok(true, o.n > 0, "Kaldır" if yik_suz == "geri" else "Yık")

func _yik_yap() -> void:
	var geri := yik_suz == "geri"
	var n := Game.Yik.alan_yap(g, view.fr, yik_suz)
	if n > 0:
		ui.show_toast(("%d yapı yerinde kalacak." if geri else "%d yapı sökülecek: boştaki köylüler gelir.") % n, false)
		yik_suz = "hepsi"
		set_mode("")

## yerleştirme başlayınca hayalet hemen görünsün: taşınan binanın yerinde ya da ekran ortasına en yakın uygun karede
func _ghost_start() -> void:
	if view.mode == "move" and view.sel != null and view.sel.has("k"):
		view.hover = Vector2i(view.sel.i, view.sel.j)
		return
	var vs := get_viewport().get_visible_rect().size
	var c := _tile_at(vs * 0.5 + Vector2((side_to - side_cur) * cam.zoom.x, 0))
	var ci := floori(c.x)
	var cj := floori(c.y)
	# ekran ortasına en yakın uygun kare; ama ekranda görünür olsun (ipucu kutusunun ya da düğmelerin altında kalmasın)
	# ve ocağın çevresi (akşam ateş halkası, şenlik dansı) boş kalsın
	var f: Dictionary = g.fire()
	var xf := get_viewport().get_canvas_transform()
	var sh := (side_to - side_cur) * cam.zoom.x   # kamera kayması sürüyorsa varacağı yer
	var best := Vector2i(ci, cj)
	var bd := 1e12
	for dj in range(-9, 10):
		for di in range(-9, 10):
			var ti := ci + di
			var tj := cj + dj
			if not g.can_place(ti, tj, view.mode):
				continue
			var sp: Vector2 = xf * Game.iso(ti + 0.5, tj + 0.5) - Vector2(sh, 0)
			var on := _acikta(sp, vs)
			var near_fire := Vector2(ti - f.i, tj - f.j).length() < 3.5
			var sc := sp.distance_to(vs * 0.5) + (0.0 if on else 4000.0) + (6000.0 if near_fire else 0.0)   # ocağın dibi en son çare: gerekirse kamera kayar
			if sc < bd:
				bd = sc
				best = Vector2i(ti, tj)
	view.hover = best
	# kalabalık köyde yakın boş yer kenarda ya da düğmelerin arkasında kalabiliyor: kamera oraya kayar
	var bp: Vector2 = xf * Game.iso(best.x + 0.5, best.y + 0.5) - Vector2(sh, 0)
	if not _acikta(bp, vs):
		var from := cam.position
		var to: Vector2 = Game.iso(best.x + 0.5, best.y + 0.5) + Vector2(side_to, 0) - Vector2(0.0, 0.12 * vs.y) / cam.zoom.x
		view.follow = null
		var tw := create_tween()
		tw.tween_method(func(k: float):
			if view.mode != "" and not gdrag:
				cam.position = from.lerp(to, k)
				_clamp_cam(), 0.0, 1.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## açıklamanın yerleştirirken yeten kısmı: ilk cümle, sığıyorsa sonrakiler (hepsi İnşa'da uzun basınca okunur)
static func _kisa(d: String) -> String:
	var o := ""
	for c in d.split(". ", false):
		if o != "" and o.length() + c.length() > 138:
			break
		o += ("" if o == "" else ". ") + c
	return o if o.ends_with(".") else o + "."

## yazı kutusunun ve alttaki düğmelerin dışında, parmakla rahat tutulacak yer mi
func _acikta(sp: Vector2, vs: Vector2) -> bool:
	return sp.y > 165.0 and sp.y < vs.y - (105.0 if sp.x > vs.x - 370.0 else 50.0) and sp.x > 90.0 and sp.x < vs.x - 110.0

func _ghost_screen() -> Vector2:
	var hv: Vector2i = view.hover
	return get_viewport().get_canvas_transform() * Game.iso(hv.x + 0.5, hv.y + 0.5)

## parmak hayaletin üstünde mi (kare + binanın yüksekliği kadar yukarısı)
func _near_ghost(p: Vector2) -> bool:
	if not g.inb(view.hover.x, view.hover.y):
		return false
	var gp := _ghost_screen()
	var z := cam.zoom.x
	return absf(p.x - gp.x) < 44.0 * z + 14.0 and p.y > gp.y - 60.0 * z - 14.0 and p.y < gp.y + 20.0 * z + 14.0

func _ghost_drag(p: Vector2) -> void:
	var t := _tile_at(p + Vector2(0, -26))   # parmak binayı örtmesin: biraz yukarısı
	var hv := Vector2i(floori(t.x), floori(t.y))
	if hv != view.hover and g.inb(hv.x, hv.y):
		view.hover = hv
		_sync_ghost()
	_edge_scroll(p)

## sürüklerken ekran kenarında harita kendiliğinden kayar
func _edge_scroll(p: Vector2) -> void:
	var vs := get_viewport().get_visible_rect().size
	var d := Vector2.ZERO
	if p.x < 50: d.x = -1
	elif p.x > vs.x - 50: d.x = 1
	if p.y < 70: d.y = -1
	elif p.y > vs.y - 50: d.y = 1
	if d != Vector2.ZERO:
		cam.position += d * 9.0 / cam.zoom.x
		_clamp_cam()

func confirm_place() -> void:
	if view.mode == "yik":
		_yik_yap()
		return
	if view.mode == "field":
		var fb = g.place_field(view.fr, view.fr_fg, fekin)
		if fb != null:
			titre(18)
			if view.fr_fg < 0:
				if view.fr.size != fbas:
					fsize = view.fr.size
			set_mode("")
			view.sel = fb
		return
	var hv: Vector2i = view.hover
	if g.inb(hv.x, hv.y):
		_tap_tile(hv.x, hv.y)

var _mouse_word := RegEx.create_from_string("\\bdokun\\b")

func set_mode(k: String) -> void:
	view.mode = k
	view.hover = Vector2i(-1, -1)
	view.zone_a = Vector2i(-1, -1)
	view.fr = Rect2i()
	view.fr_old = Rect2i()
	view.fr_fg = -1
	fdrag = -1
	view.yik_l = []
	if k == "field" or k == "yik":
		if k == "field":
			_field_start()
		else:
			_yik_start()
		_field_sync()
		return
	var h := ""
	if k == "zone_nocut" or k == "zone_gather":
		h = "%s: alanın bir köşesine, sonra karşı köşesine dokun" % ("Kesme yasağı (ağaç kesilmez)" if k == "zone_nocut" else "Toplama alanı (toplayıcılar önce buraya gider)")
	elif k == "zone_del":
		h = "Silinecek bölgenin içine dokun"
	elif k == "kapi":
		h = "Duvarın bir parçasına dokun: orası kapı olur"
	elif k == "iskele" or k == "sepet":
		h = "Suyun kıyısına dokun"
	elif k == "set":
		h = "Mavi yer su altında kalır, yeşil yer kuru kalır"
	elif Game.WALLS.has(k):
		h = "%s için karelere art arda dokun" % Game.BD[k].name
	elif k == "goto":
		h = "Gideceği yere dokun"
	elif k == "move":
		h = "Yeni yere dokun"
	elif k == "kopru":
		h = "Derenin dar bir yerine dokun"
	elif k == "road":
		h = "Patika için karelere art arda dokun"
	elif k == "fish":
		h = "Su kenarında bir kareye dokun"
	elif k == "fence":
		h = "Çit için karelere art arda dokun"
	elif k != "":
		h = "%s için bir kareye dokun" % Game.BD[k].name
	if Game.BD.has(k):
		# telefonda açıklama başka yerde görünmez: yerleştirirken göster
		h = _kisa(Game.BD[k].desc.replace(" Art arda dokunarak çiz.", "")) + "\n" + h
	if single_mode() and not mouse_hover:
		h = h.replace("%s için bir kareye dokun" % (Game.BD[k].name if Game.BD.has(k) else ""), "Parmağınla sürükle, sonra Kur").replace("Yeni yere dokun", "binayı sürükleyip yeni yerine götür, sonra Kur").replace("Su kenarında bir kareye dokun", "Su kenarına sürükle, sonra Kur")
		_ghost_start()
	elif mouse_hover:
		h = _mouse_word.sub(h, "tıkla", true)   # farede "dokun" değil "tıkla"
	ui.set_hint(h)
	_sync_ghost()

var perf_t := 0.0
var perf_on := false
var base_h := 390.0
var wx_node

func _process(dt: float) -> void:
	if perf_on:
		perf_t -= dt
		if perf_t <= 0:
			perf_t = 2.0
			print("PERF fps=%d proc=%.1fms world=%.1fms draws=%d objs=%d zoom=%.2f wx=%.1f edge=%.1f ref=%.1f resim=%.0fMB" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000, view.draw_us / 1000.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), cam.zoom.x, wx_node.us / 1000.0, ui.edges.us / 1000.0, ui.ref_us / 1000.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0])
	dt = minf(dt, 0.1)
	if ui != null:
		ui.dokun_kare = -1   # bundan sonraki haberler benzetimden gelir
	_hiz_tick(dt)
	if sim_running():
		var s := dt * akis
		var adim := 0.05 if akis < 2.0 else 0.1   # hızlı akışta seyrek adım: kalabalık köy telefonu yormasın
		while s > 0.0001:
			var h := minf(s, adim)
			g.update(h)
			s -= h
			if g.over:
				break
	_touch_tick(dt)
	_side_tick(dt)
	var f = view.follow
	if f != null:
		if g.vil.has(f):
			cam.position = cam.position.lerp(Game.iso(f.x, f.y) - Vector2(0, 14) + Vector2(side_cur, 0), minf(1.0, dt * 5))
		else:
			view.follow = null
	_big_fx(dt)
	_light()
	_netlik(dt)
	hud_t -= dt
	if hud_t <= 0:
		hud_t = 0.2
		ui.refresh()
	meta_t -= dt
	if meta_t <= 0:
		meta_t = 2.0
		_meta_tick()
	save_t -= dt
	if save_t <= 0:
		save_t = 10.0
		save_game()
	_gecmis_tick()

var net: ShaderMaterial          # dünya resimlerinin süzgeci (keskin.gdshader)
var net_k := -0.5
var net_y := Vector3.ZERO        # kameranın geçen karedeki yeri ve yakınlığı

## harita kayarken ya da yakınlaşırken resimler biraz yumuşar (kenarlar pırıldamasın), durunca netleşir
func _netlik(dt: float) -> void:
	var y := Vector3(cam.position.x, cam.position.y, cam.zoom.x * 200.0)
	var hiz := (y - net_y).length() * cam.zoom.x / maxf(dt, 0.001)
	net_y = y
	var k := move_toward(net_k, 0.0 if hiz > 15.0 else -0.5, dt * (6.0 if hiz > 15.0 else 2.0))
	if k != net_k:
		net_k = k
		net.set_shader_parameter("kay", k)

# ---------------- fotoğraf kipi ----------------
func photo_mode(on: bool) -> void:
	if photo == null:
		photo = CanvasLayer.new()
		photo.layer = 5
		var hb := HBoxContainer.new()
		hb.theme = ui.root_theme()
		hb.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		hb.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		hb.position += Vector2(-10, 10)
		hb.add_theme_constant_override("separation", 6)
		var sv: Button = ui._button("Kaydet")
		sv.pressed.connect(_photo_save)
		var cl: Button = ui._button("Kapat")
		cl.pressed.connect(func(): photo_mode(false))
		var kb: Button = ui._button("Köy kartı")
		kb.pressed.connect(koy_karti)
		hb.add_child(kb)
		hb.add_child(sv)
		hb.add_child(cl)
		photo.add_child(hb)
		add_child(photo)
	photo.visible = on
	if on:
		view.sel = null   # seçim halkası fotoğrafa girmesin
	view.temiz = on
	ui.visible = not on
	if on:
		view.sel = null
		set_mode("")

const Kart := preload("res://scripts/kart.gd")
var kart_im: Image
var kart_k: CanvasLayer
## köyün o anki görüntüsünden kart yapar, gösterir; oradan kaydedilir ya da paylaşılır
func koy_karti(ilk := false) -> void:
	if photo != null:
		photo.visible = false
	ui.visible = false
	view.sel = null
	if ui.ileti != null:
		ui.ileti.kutu.visible = false
	view.temiz = true   # görev noktaları, hastalık ve can işaretleri resme girmesin
	if renk_l != null:
		renk_l.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	view.temiz = photo != null and photo.visible
	_renk()
	kart_im = await Kart.yap(self, g, ui, img, ilk)
	if kart_k != null:
		kart_k.queue_free()
	kart_k = CanvasLayer.new()
	kart_k.layer = 6
	var ko := ColorRect.new()
	ko.color = Color(0.05, 0.03, 0.02, 0.88)
	ko.set_anchors_preset(Control.PRESET_FULL_RECT)
	kart_k.add_child(ko)
	var hb := HBoxContainer.new()
	hb.theme = ui.root_theme()
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 18)
	kart_k.add_child(hb)
	var tr := TextureRect.new()
	tr.texture = ImageTexture.create_from_image(kart_im)
	tr.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(tr)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 10)
	hb.add_child(v)
	var pay := OS.has_feature("web") and str(JavaScriptBridge.eval("(navigator.canShare&&/Mobi|Android|iPhone/i.test(navigator.userAgent))?'1':'0'", true)) == "1"
	for e in ([["Paylaş", _kart_paylas]] if pay else []) + [["Kaydet", _kart_kaydet], ["Kapat", _kart_kapat]]:
		var b: Button = ui._button(e[0])
		b.custom_minimum_size = Vector2(130, 46)
		b.pressed.connect(e[1])
		v.add_child(b)
	add_child(kart_k)

func _kart_kapat() -> void:
	if kart_k != null:
		kart_k.queue_free()
		kart_k = null
	ui.visible = photo == null or not photo.visible

func foto_acik() -> bool:
	return kart_k != null or (photo != null and photo.visible)

func _kart_ad() -> String:
	return "ilk-ocak-koy-%d.png" % (g.day + 1)

func _kart_kaydet() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(kart_im.save_png_to_buffer(), _kart_ad(), "image/png")
		ui.show_toast("Köy kartı indirildi.", false)
	else:
		var ad := "%d-%s" % [int(Time.get_unix_time_from_system()) % 100000, _kart_ad()]
		var y := [_ortak(OS.SYSTEM_DIR_PICTURES, ad), _ortak(OS.SYSTEM_DIR_DCIM, ad)] if OS.has_feature("android") else [OS.get_system_dir(OS.SYSTEM_DIR_PICTURES).path_join(ad), ProjectSettings.globalize_path("user://" + ad)]
		ui.show_toast(_foto_yaz(kart_im, y), false)
	_kart_kapat()

## web'de telefonun paylaşma penceresi (resim dosyası olarak)
func _kart_paylas() -> void:
	JavaScriptBridge.eval("(function(){var b=atob('%s'),a=new Uint8Array(b.length);for(var i=0;i<b.length;i++)a[i]=b.charCodeAt(i);var f=new File([a],'%s',{type:'image/png'});if(navigator.canShare&&navigator.canShare({files:[f]}))navigator.share({files:[f]}).catch(function(){});})()" % [Marshalls.raw_to_base64(kart_im.save_png_to_buffer()), _kart_ad()], true)

func _photo_save() -> void:
	photo.visible = false
	if ui.ileti != null:   # önceki fotoğrafın iletisi resme girmesin
		ui.ileti.kutu.visible = false
	if renk_l != null:   # süzgeç fotoğrafa girmesin
		renk_l.visible = false
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	photo.visible = true
	_renk()
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(img.save_png_to_buffer(), "ilk-ocak-gun%d.png" % (g.day + 1), "image/png")
		ui.show_toast("Fotoğraf indirildi.", false)
	else:
		var ad := "ilk-ocak-gun%d-%d.png" % [g.day + 1, int(Time.get_unix_time_from_system()) % 100000]
		if OS.has_feature("android"):
			ui.show_toast(_foto_yaz(img, [_ortak(OS.SYSTEM_DIR_PICTURES, ad), _ortak(OS.SYSTEM_DIR_DCIM, ad)]), false)
		else:
			ui.show_toast(_foto_yaz(img, [OS.get_system_dir(OS.SYSTEM_DIR_PICTURES).path_join(ad), ProjectSettings.globalize_path("user://" + ad)]), false)

## fotoğrafı ilk yazılabilen yere koyar, oyuncuya söylenecek sözü döner
func _foto_yaz(img: Image, yollar: Array) -> String:
	for y in yollar:
		if y != "" and img.save_png(y) == OK:
			return "Fotoğraf %s klasörüne kaydedildi." % {"Pictures": "Resimler", "DCIM": "Kamera (DCIM)"}.get(y.get_base_dir().get_file(), y.get_base_dir())
	return "Fotoğraf kaydedilemedi: telefon klasöre yazmaya izin vermedi. Ekran görüntüsü alabilirsin."

var fx_ev = null
var fx_shake := 0.0
var fx_ecl := 0.0

func _big_fx(dt: float) -> void:
	# büyük olay görsel etkileri: depremde sarsıntı, tutulmada kararma
	var ev = g.event
	if ev != null and ev != fx_ev and str(ev.get("id", "")) == "g_deprem":
		fx_shake = 1.6
	fx_ev = ev
	var ecl_on: bool = ev != null and str(ev.get("id", "")) == "g_tutulma"
	fx_ecl = move_toward(fx_ecl, 1.0 if ecl_on else 0.0, dt * (0.6 if ecl_on else 0.2))
	glow.ecl = fx_ecl
	if fx_shake > 0.0:
		fx_shake = maxf(0.0, fx_shake - dt)
		var a := 7.0 * minf(1.0, fx_shake)
		cam.offset = Vector2(randf_range(-a, a), randf_range(-a, a) * 0.6)
	elif cam.offset != Vector2.ZERO:
		cam.offset = Vector2.ZERO

func _light() -> void:
	var f := g.day_frac()
	var l := 0.5 - 0.5 * cos(f * TAU)
	var dark := clampf((0.3 - l) / 0.25, 0, 1)
	var c := Color.WHITE.lerp(Color(0.36, 0.4, 0.6), dark * 0.5)
	var gh := maxf(0, 1 - absf(f - 0.2) / 0.09) + maxf(0, 1 - absf(f - 0.79) / 0.09)
	if gh > 0:
		c = c.lerp(Color(1, 0.75, 0.55), 0.18 * minf(1, gh))
	light.color = c if cfg.night else Color.WHITE.lerp(c, 0.25)
	if fx_ecl > 0.0:
		light.color = light.color.lerp(Color(0.3, 0.3, 0.45), fx_ecl * 0.75)
	ground.wmat.set_shader_parameter("tint", Vector3(light.color.r, light.color.g, light.color.b))
	if post != null and post.visible:
		# sabah sisi (gün doğumundan sonra yavaşça dağılır; yağmurda ve kışın biraz daha)
		var hz := clampf(1.0 - absf(f - 0.22) / 0.08, 0.0, 1.0) * 0.55
		if g.wk() == "rain":
			hz = maxf(hz, 0.35)
		if g.season() == 3:
			hz = maxf(hz, 0.2)
		post_mat.set_shader_parameter("haze", hz)
		post_mat.set_shader_parameter("haze_col", Vector3(c.r, c.g, c.b).lerp(Vector3(0.9, 0.88, 0.84), 0.6))
		var vs := get_viewport().get_visible_rect().size
		post_mat.set_shader_parameter("aspect", vs.x / maxf(1.0, vs.y))
		post_mat.set_shader_parameter("vig", 0.32 if dark > 0.3 else 0.18)
		# bulut gölgeleri gündüz; yağmurda ve kurak olmayan havada daha belirgin
		var vs2 := get_viewport().get_visible_rect().size / cam.zoom
		post_mat.set_shader_parameter("cam_tl", cam.get_screen_center_position() - vs2 * 0.5)
		post_mat.set_shader_parameter("cam_sz", vs2)
		post_mat.set_shader_parameter("ctime", Time.get_ticks_msec() / 1000.0)
		var cl := (1.0 - dark) * (1.0 if g.wk() == "rain" else (0.25 if g.wk() == "drought" else 0.7))
		post_mat.set_shader_parameter("cloud", cl)

# ---------------- giriş ----------------
func _to_world(p: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * p

func _tile_at(p: Vector2) -> Vector2:
	var w := _to_world(p)
	return Vector2((w.x / 32.0 + w.y / 16.0) / 2.0, (w.y / 16.0 - w.x / 32.0) / 2.0)

## ekrandaki sp noktasının altındaki dünya noktası yerinde kalacak biçimde yakınlaştır
func _zoom_at(z: float, sp: Vector2) -> void:
	var c := get_viewport().get_visible_rect().size / 2.0
	var w := cam.position + (sp - c) / cam.zoom.x
	var nz := clampf(z, 0.45, 2.4)
	cam.zoom = Vector2(nz, nz)
	cam.position = w - (sp - c) / nz
	_clamp_cam()

func _zoom_smooth(z: float, sp: Vector2) -> void:
	z_to = clampf(z, 0.45, 2.4)
	z_at = sp
	z_anim = true
	view.follow = null

## her kare: yumuşak yakınlaşma, uzun basma (bilgi balonu), balonun süresi
func _touch_tick(dt: float) -> void:
	if z_anim:
		var nz := lerpf(cam.zoom.x, z_to, minf(1.0, dt * 12.0))
		if absf(nz - z_to) < 0.004:
			nz = z_to
			z_anim = false
		_zoom_at(nz, z_at)
	if pressed:
		down_t += minf(dt, 0.1)
	if pressed and not moved and not lp_fired and touches.size() < 2 and down_t > 0.48:
		lp_fired = true
		if view.mode == "" and not ui.modal_open() and not foto_acik() and ui.edge_hit(down_pos) == null:
			var txt := down_yazi
			if txt != "":
				moved = true   # bırakınca ayrıca dokunma sayılmasın
				titre(12)
				ui.show_peek(txt, down_pos)
	if ui.peek != null and ui.peek.visible:
		ui.peek_t -= dt
		if ui.peek_t <= 0:
			ui.hide_peek()

## ekrandaki noktada kim var. Yürüyene dokunan parmak onun az önceki yerine iner (hızlı akışta iyice geride kalır):
## son 0,3 saniyede geçtiği yol da onun sayılır. yr, dr: yürüyenin ve duranın dokunma alanı (dünya pikseli)
func _koylu_at(p: Vector2, yr: float, dr: float) -> Variant:
	var w := _to_world(p)
	var best = null
	var bd := 1.0
	for v in g.vil:
		if v.hidden:
			continue
		var q: Vector2 = view.vil_nerede(v) - Vector2(0, 14)
		var dn := q.distance_to(w) / dr
		if not v.path.is_empty():
			var yon: Vector2 = Game.iso(v.path[0].x, v.path[0].y) - Game.iso(v.x, v.y)
			var geri: float = 21.0 * maxf(1.0, akis) if sim_running() else 0.0   # yürüyüş saniyede yaklaşık 70 piksel
			var o := q - yon.normalized() * geri
			dn = Geometry2D.get_closest_point_to_segment(w, o, q).distance_to(w) / yr + 0.12 * q.distance_to(w) / (yr + geri)
		if dn < bd:
			bd = dn
			best = v
	return best

## uzun basınca: parmağın altındaki şeyin adı ve kısa durumu
func _peek(p: Vector2) -> String:
	var t := _tile_at(p)
	var i := floori(t.x)
	var j := floori(t.y)
	if not g.inb(i, j) or not g.is_seen(i, j):
		return "Bilinmeyen yer · izci gönderip keşfet"
	var w := _to_world(p)
	var best = _koylu_at(p, 20.0, 20.0)
	if best != null:
		var v: Dictionary = best
		var s := "%s · %s" % [v.name, "çocuk" if v.child else g.role_name(v.role) if v.role != "" else "boşta"]
		s += "\n" + ui.task_of(v)
		var bk := g.blocked(v)
		if bk != "":
			s += "\nTakıldı: " + bk
		elif v.sick:
			s += "\nHasta"
		elif v.hunger > 0:
			s += "\nAç"
		return s
	# komşu köy, akıncı kampı, tüccar ve özel yerler (_tap ile aynı uzaklıklar)
	for tb in g.tribes:
		if tb.found and (Game.iso(tb.i + 0.5, tb.j + 0.5) - Vector2(0, 14)).distance_to(w) < 70:
			return "%s kabilesi · %s · %d kişi\nİlişki: %s · dokun: Kabile paneli" % [tb.n, Game.TATT.get(tb.att, {}).get("n", ""), int(tb.pop), g.tribe_rel_word(int(tb.rel))]
	if g.camp != null and g.is_seen(g.camp.x, g.camp.y) and (Game.iso(g.camp.x, g.camp.y) - Vector2(0, 14)).distance_to(w) < 34:
		return "Akıncı kampı · tehlikeli\nDokun: saldırı ya da silah başı"
	if g.trader_hit(w):
		return "Gezgin tüccar · dokun: takas"
	for sp in g.specs:
		if sp.found and (Game.iso(sp.i + 0.5, sp.j + 0.5) - Vector2(0, 10)).distance_to(w) < 26:
			return "%s\n%s" % [Game.SPECS[sp.spk].n, Game.SPECS[sp.spk].d]
	# hayvanlar: en yakını (büyükler için daha geniş alan)
	var ab = null
	var ad := 1e9
	var lists := [[g.wild, "w"], [g.deer, "d"], [g.wolves, "k"], [g.bears, "k"], [g.raiders, "k"], [g.dogs, "c"]]
	for L in lists:
		for a in L[0]:
			if not g.is_seen(floori(a.x), floori(a.y)):
				continue
			var big: bool = L[1] == "w" and Game.WILDP[a.t].get("hp", 1) >= 6
			var q: Vector2 = Game.iso(a.x, a.y) - Vector2(0, 20 if big else 10)
			var lim := 34.0 if big else 22.0
			var d := q.distance_to(w)
			if d < lim and d < ad:
				ad = d
				ab = [a, L[1]]
	if ab != null:
		var a: Dictionary = ab[0]
		match ab[1]:
			"d":
				return "Geyik\nAvcıların sevdiği av: et ve deri verir"
			"c":
				return "%s\n%s" % [a.nm, Game.Kpk.ozet(g, a)] if a.has("nm") else "Köpek\nKöyü korur, kurtlara havlar"
			"k":
				match a.kind:
					"wolf": return "Kurt\nTehlikeli: köylülere saldırır. Avcılar ve kule korur"
					"bear": return "Ayı\nÇok tehlikeli: avcıları topla"
					_: return "Akıncı reisi" if a.get("chief", false) else "Akıncı\nKöyü yağmalamaya geldi: Silah başı!"
			_:
				var P: Dictionary = Game.WILDP[a.t]
				var nm: String = Game.buyuk(P.name)
				if a.get("pen") != null:
					return "%s\nEvcil: ağılda" % nm
				if not P.has("meat"):
					return "%s\nÇoban ağıla götürüp evcilleştirebilir" % nm
				var tags := []
				if P.get("fl", false):
					tags.append("ürkek, yaklaşınca kaçar")
				if P.get("dmg", 0) >= 12:
					tags.append("tehlikeli")
				if a.t == "bison":
					tags.append("2 avcı gerekir")
				tags.append("%d et" % P.meat)
				return "%s\n%s" % [nm, ", ".join(tags)]
	var b = g.bld_at[j * Game.N + i]
	if b != null:
		var bs: String = g.bname(b)
		if b.get("yk", false):
			return "%s\nSökülecek" % bs
		if b.get("dg", "") != "":
			return "%s\nGüçlendiriliyor: %s" % [bs, Game.BD[b.dg].name.to_lower()]
		if b.up:
			return "%s\nYükseltiliyor" % bs
		if not b.done:
			return "%s\nİnşa ediliyor: %%%d" % [bs, mini(99, int(b.prog / g.work_of(b) * 100))]
		# durum satırı: kuyuda bugün kalan su, tarlada ekin ve verim, ağılda hayvan sayısı
		var stl := ""
		if b.k == "well":
			stl = "\nBugün kalan su: %d / %d" % [int(b.get("wy", 0)), g.well_yield()]
		elif b.k == "odunluk":
			stl = "\nYakacak: %d / %d" % [int(g.st.yk), Game.Odun.yer(g)]
		elif b.k in ["ogut", "firin", "gergi", "rack", "dokum", "tezgah"]:
			return bs + "\n" + Game.Zin.ozet(g, {"gergi": "derici", "rack": "kurut", "tezgah": "doku"}.get(b.k, b.k))
		elif b.k == "tower":
			return bs + "\n" + Game.KuleOk.ozet(g, b)
		elif b.k == "forester":
			return bs + "\n" + Game.Orm.ozet(g, b)
		elif b.k == "hut":
			return bs + "\n" + ", ".join(Game.Ev.oturan(g, b).map(func(v): return v.name))
		elif b.k == "otcu" or b.k == "healer":
			stl = "\nŞifalı ot: " + Game.Sifa.ozet(g)
		elif b.k == "field":
			return bs + "\n" + ui._field_line(b)
		elif b.k == "pen":
			stl = "\n" + Game.Agil.ozet(g, b)
		elif b.k == "sepet":
			return bs + "\n" + Game.Bal.ozet(g, b)
		return bs + stl + ("\n" + Game.BD[b.k].desc if Game.BD.has(b.k) else "")
	for q in g.otlar:
		if q.i == i and q.j == j and Game.Sifa.hazir(g, q):
			return "Şifalı ot: %s\nOtçular toplar, şifacı hastalara verir" % Game.Sifa.AD[q.k].to_lower()
	for q in g.yemis:
		if q.i == i and q.j == j and (q.k == 0 or Game.Yem.hazir(g, q)):
			return Game.Yem.AD[q.k] + "\n" + (("Toplayıcılar toplar, kışa saklanır" if q.k == 0 else "Toplayıcılar toplar, hemen yenir") if Game.Yem.hazir(g, q) else "Sonbaharda fındık verir")
	var o = g.res_at[j * Game.N + i]
	if o != null:
		match o.k:
			"tree": return "Ağaç\n%d odun" % o.amt if o.amt > 0 else "Kesilmiş ağaç\nZamanla yeniden büyür"
			"rock": return "Kaya\n%d taş" % o.amt
			_: return ("Yabani %s\n%d tane · toplayınca tohum da gelir" % [Game.EKIN[o.to].n.to_lower(), o.amt]) if o.has("to") else "Meyve çalısı\n%d meyve" % o.amt
	var tt: Dictionary = g.T(i, j)
	if tt.t == "w" and g.bld_at[j * Game.N + i] == null:
		return ("Akarsu" if tt.get("rv", false) else "Göl") + "\n" + Game.buyuk(Game.Bal.soz(Game.Bal.pay(g, i, j)))
	if tt.get("fd", false):
		return "Sığ geçit\nAkarsuyun yürünerek geçilen yeri"
	if tt.get("hl", false):
		return "Kayalık tepe\nYürümek yavaş, bina kurulmaz, bol kaya"
	return "Çayır\nBina kurmaya uygun boş yer"

func _clamp_cam() -> void:
	var z := clampf(cam.zoom.x, 0.45, 2.4)
	cam.zoom = Vector2(z, z)
	cam.position.x = clampf(cam.position.x, -Game.N * 32, Game.N * 32)
	cam.position.y = clampf(cam.position.y, 0, Game.N * 32)

## parmak takibi _input içinde: arayüzün üstünden geçen ya da orada kalkan parmak da kaydedilir
## (eskiden _unhandled_input'taydı; düğme/şerit olayı yutunca parmak listede kalıyor, sonraki yakınlaştırmalar kayıyordu)
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		mouse_hover = false
		if e.pressed:
			touches[e.index] = e.position
		else:
			touches.erase(e.index)
		if touches.size() == 2:
			_pinch_begin()
	elif e is InputEventScreenDrag:
		if not touches.has(e.index):
			touches[e.index] = e.position
			if touches.size() == 2:
				_pinch_begin()
			return
		touches[e.index] = e.position
		if touches.size() == 2 and pinch_d > 0.0:
			# iki parmak: aradaki nokta parmakların altında kalır (yakınlaştırırken kayma olmaz, iki parmakla kaydırılabilir)
			var ps := touches.values()
			var nz := clampf(pinch_z * ps[0].distance_to(ps[1]) / pinch_d, 0.45, 2.4)
			var c := get_viewport().get_visible_rect().size / 2.0
			cam.zoom = Vector2(nz, nz)
			cam.position = pinch_w - ((ps[0] + ps[1]) / 2.0 - c) / nz
			_clamp_cam()
			get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion and e.button_mask == 0 and e.device != InputEvent.DEVICE_ID_EMULATION:
		mouse_hover = true   # fare yalnız düğmelerin üstünde gezse de fare kipi (yazılar "parmağınla" demesin)

# ---------------- hız: oyuncu 1× ya da 3× seçer; bakılması gereken anda oyun kendiliğinden 1× akar ----------------
const TEH_SN := 1.5      # tehlike geçince hemen hızlanmasın (gerçek saniye)
var yav := ""            # şu an neden yavaş: "" değil, "tehlike" ya da "is" (panel açık, yapı kuruluyor)
var yav_gec := {}        # oyuncunun hız düğmesiyle geçtiği nedenler; neden bitince unutulur
var teh_t := 0.0
var akis := 3.0          # oyunun şimdiki akışı (yumuşak geçer)

func _hiz_tick(dt: float) -> void:
	var ned := []
	if ui != null and g.speed > 1 and cfg.get("yavas", true):
		teh_t = TEH_SN if g.tehlike() else maxf(0.0, teh_t - dt)
		if teh_t > 0.0:
			ned.append("tehlike")
		if ui.any_sheet() or view.mode != "":
			ned.append("is")
	else:
		teh_t = 0.0
	for k in yav_gec.keys():
		if not ned.has(k):
			yav_gec.erase(k)
	var y := ""
	for k in ned:
		if not yav_gec.has(k):
			y = k
			break
	if y != yav:
		yav = y
		if ui != null:
			ui.hiz_degisti()
	var h := 1.0 if yav != "" else float(g.speed)
	akis = move_toward(akis, h, dt * 8.0) if sim_running() else h
	g.akis = akis
	g.an_k = 1.0 / (1.0 + 0.4 * maxf(0.0, akis - 1.0))   # 3× akışta iş devinimi 1,7 kat hızlanır (yürüyüş: Game.devir)

## hız düğmesi: duruyorsa sürdürür, kendiliğinden yavaşladıysa hemen eski hıza döner, yoksa 1× ile 3× arasında geçer
func hiz_bas(son: int) -> void:
	if g.speed == 0:
		g.speed = son
	elif yav != "":
		for k in ["tehlike", "is"]:
			yav_gec[k] = true
		yav = ""
	else:
		g.speed = 1 if g.speed > 1 else Game.HIZLI

## benzetim bu karede ilerliyor mu (sesler de buna bakar: pencere, olay, fotoğraf kipinde iş sesi çıkmasın)
func sim_running() -> bool:
	return not g.over and g.speed > 0 and not ui.turn.visible and g.event == null and not ui.modal_open() and not foto_acik() and not ui.tut_bekle()

func _pinch_begin() -> void:
	pinch_d = 0.0
	z_anim = false
	ui.hide_peek()
	if ui.modal_open():   # fotoğraf kipinde iki parmakla çerçeve ayarlanabilsin
		return
	var ps := touches.values()
	pinch_d = maxf(1, ps[0].distance_to(ps[1]))
	pinch_z = cam.zoom.x
	var c := get_viewport().get_visible_rect().size / 2.0
	pinch_w = cam.position + ((ps[0] + ps[1]) / 2.0 - c) / cam.zoom.x
	view.follow = null
	moved = true

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if view.cizim():
				if e.pressed and touches.size() < 2:
					fdrag = _field_hit(e.position)
					if fdrag >= 0:
						var ft := _tile_at(e.position)
						fgrab = Vector2i(floori(ft.x), floori(ft.y)) - view.fr.position
						view.follow = null
						return
				elif not e.pressed and fdrag >= 0:
					fdrag = -1
					pressed = false
					return
			if e.pressed and single_mode() and not mouse_hover and touches.size() < 2 and _near_ghost(e.position):
				gdrag = true   # hayaleti sürükle (harita kaymaz)
			if not e.pressed and gdrag:
				var was_moved := moved
				gdrag = false
				pressed = false
				if not was_moved:
					confirm_place()   # hayalete sürüklemeden dokunmak: kur
				return
			if e.pressed:
				pressed = true
				moved = touches.size() > 1
				down_pos = e.position
				down_t = 0.0
				lp_fired = false
				down_v = null
				down_yazi = ""
				if view.mode == "" and not ui.modal_open() and not foto_acik():
					down_v = _koylu_at(e.position, 30.0, 22.0)
					down_yazi = _peek(e.position)
				z_anim = false
				ui.hide_peek()
			else:
				if pressed and not moved:
					var now := Time.get_ticks_msec()
					if view.mode == "" and now - last_tap_t < 330 and last_tap_p.distance_to(e.position) < 36 and not ui.modal_open():
						# çift dokunma: o noktaya yumuşakça yakınlaş (çok yakındaysa uzaklaş)
						_zoom_smooth(minf(2.4, maxf(cam.zoom.x * 1.7, 1.5)) if cam.zoom.x < 2.15 else 1.1, e.position)
						last_tap_t = -1000
					else:
						_tap(e.position)
						last_tap_t = now
						last_tap_p = e.position
				pressed = false
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			_zoom_smooth((z_to if z_anim else cam.zoom.x) * 1.15, e.position)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			_zoom_smooth((z_to if z_anim else cam.zoom.x) / 1.15, e.position)
	elif e is InputEventMouseMotion:
		if e.button_mask == 0:
			mouse_hover = true
		if fdrag >= 0:
			if touches.size() < 2:
				_field_drag(e.position)
			return
		if view.mode != "" and not view.cizim() and (mouse_hover or not single_mode()):
			var t := _tile_at(e.position)
			view.hover = Vector2i(floori(t.x), floori(t.y))
		if gdrag and pressed and touches.size() < 2:
			if e.position.distance_to(down_pos) > 8:
				moved = true
			if moved:
				_ghost_drag(e.position)
			return
		if pressed and touches.size() < 2:
			if e.position.distance_to(down_pos) > 8:
				moved = true
			if moved:
				view.follow = null
				cam.position -= e.relative / cam.zoom
				_clamp_cam()

func _tap(p: Vector2) -> void:
	if ui.modal_open() or foto_acik():
		return   # açık pencerenin arkasındaki haritaya dokunulmasın
	if ui.any_sheet():
		ui.open_sheet(null)
		return
	var eh = ui.edge_hit(p)
	if eh != null:
		jump_to(eh.x, eh.y)
		return
	var t := _tile_at(p)
	var i := floori(t.x)
	var j := floori(t.y)
	if single_mode() and not mouse_hover:
		if view.hover != Vector2i(i, j):
			view.hover = Vector2i(i, j)
			_sync_ghost()
			return
	_tap_tile(i, j, p)

func _tap_tile(i: int, j: int, p = null) -> void:
	if ui.modal_open() or foto_acik():
		return
	if view.mode == "goto":
		if view.sel != null and view.sel.has("hunger") and g.vil.has(view.sel):
			g.send_to(view.sel, i, j)
		set_mode("")
		return
	if view.mode == "move":
		if view.sel == null or not g.bld.has(view.sel) or g.move_bld(view.sel, i, j):
			set_mode("")
		return
	if view.mode.begins_with("zone_"):
		if view.mode == "zone_del":
			ui.show_toast("Bölge silindi." if g.del_zone_at(i, j) else "Burada bölge yok.", false)
			set_mode("")
			return
		if not g.inb(i, j):
			return
		if view.zone_a.x < 0:
			view.zone_a = Vector2i(i, j)
			view.hover = Vector2i(i, j)
			ui.set_hint("Şimdi karşı köşeye dokun")
			return
		var z := g.add_zone("nocut" if view.mode == "zone_nocut" else "gather", view.zone_a.x, view.zone_a.y, i, j)
		ui.show_toast("%s çizildi (%d×%d)." % ["Kesme yasağı" if z.k == "nocut" else "Toplama alanı", z.i1 - z.i0 + 1, z.j1 - z.j0 + 1], false)
		set_mode("")
		return
	if view.cizim():
		if view.fr_fg < 0 and g.inb(i, j):   # boş yere dokununca tarla oraya gelir
			view.fr.position = Vector2i(i, j) - view.fr.size / 2
			_field_sync()
		return
	if view.mode != "":
		var b = g.place(view.mode, i, j)
		if b != null:
			titre(18)
		if view.mode != "kapi" and (Game.WALLS.has(view.mode) or view.mode == "road"):
			if not g.afford(view.mode):
				ui.show_toast("Malzeme bitti, çizim durdu.", false)
				set_mode("")
		elif b != null:
			view.sel = b
			set_mode("")
		return
	if p == null:
		return
	var w := _to_world(p)
	for q in g.istek.l:   # başındaki istek balonu: köylünün kartı, cevap düğmeleriyle açılır
		var iv = g.vil_by_id(int(q.v))
		if iv != null and view.istek_yeri(iv).distance_to(w) < 25.0 * view.istek_olcek():
			view.sel = iv
			return
	if view.mode == "" and g.trader_hit(w):
		ui.open_trade()
		return
	if g.camp != null and g.is_seen(g.camp.x, g.camp.y) and (Game.iso(g.camp.x, g.camp.y) - Vector2(0, 14)).distance_to(w) < 34:
		view.sel = g.camp
		return
	for tb in g.tribes:
		if tb.found and (Game.iso(tb.i + 0.5, tb.j + 0.5) - Vector2(0, 14)).distance_to(w) < 70:
			ui.open_kab()
			return
	for sp in g.specs:
		if sp.found and (Game.iso(sp.i + 0.5, sp.j + 0.5) - Vector2(0, 10)).distance_to(w) < 26:
			view.sel = sp
			return
	for m in Game.Saga.yerler(g):
		if (Game.iso(m.i + 0.5, m.j + 0.5) - Vector2(0, 12)).distance_to(w) < (62.0 if m.hk in ["tapinak", "yavru"] else 52.0 if m.hk in ["halka", "buz", "kamp"] else 32.0) and not g.vil.any(func(v): return not v.hidden and (view.vil_nerede(v) - Vector2(0, 14)).distance_to(w) < 14):
			view.sel = m
			return
	# köylü: parmak indiğinde orada olan (bırakana kadar uzaklaşmış olabilir)
	var best = down_v if pressed else _koylu_at(p, 30.0, 22.0)
	if best != null and g.vil.has(best) and not best.hidden:
		view.sel = best
		return
	for d in g.dogs:
		if d.has("nm") and (Game.iso(d.x, d.y) - Vector2(0, 8)).distance_to(w) < 16.0:
			view.sel = d
			return
	if g.inb(i, j) and g.is_seen(i, j):
		if g.bld_at[j * Game.N + i] != null:
			view.sel = g.bld_at[j * Game.N + i]
			return
		if g.res_at[j * Game.N + i] != null:
			view.sel = g.res_at[j * Game.N + i]
			return
	for o in g.res:
		if o.get("fld", false):
			continue
		var q := Game.iso(o.i + 0.5, o.j + 0.5)
		if absf(q.x - w.x) < 14 and w.y < q.y and w.y > q.y - 40 and g.is_seen(o.i, o.j):
			view.sel = o
			return
	view.sel = null

# ---------------- kayıt ----------------
func _pwa_update() -> void:
	if Time.get_ticks_msec() < 45000:
		save_game()
		JavaScriptBridge.pwa_update()
	else:
		ui.haber_ver("Oyunun yeni sürümü indi: sayfayı kapatıp açınca gelir.", false)

var kayit_hata := false   # son kayıt yazılamadı: uyarı bir kez çıkar, düzelince sıfırlanır
var yedekten := false     # son yükleme asıl dosyadan değil bir önceki kayıttan yapıldı

## kayda yazılacak hâl (kamerayla)
func _ser() -> Dictionary:
	var d := g.ser()
	d.cam = [cam.position.x - side_cur, cam.position.y, cam.zoom.x]
	return d

## ilk açılış ekranı duruyor: arkadaki köy daha seçilmedi. Kaydedilirse oyun bir sonraki açılışta "Devam et" der,
## öğreticiyi bir daha önermez
func baslamadi() -> bool:
	return ui != null and ui.ilk_acilis and ui.acilis_acik()

func save_game() -> void:
	if demo or baslamadi():
		return
	if g.over or g.vil.is_empty():
		if g.over and not demo:
			Kayit.sil(SAVE)   # kabile dağıldı: yeniden açınca dirilmesin
		return
	var ok: bool = Kayit.yaz(SAVE, JSON.stringify(_ser()))
	if not ok and not kayit_hata and ui != null:
		ui.haber_ver("Oyun kaydedilemedi! Telefonda boş yer kalmamış olabilir. Son sağlam kayıt duruyor.", true)
	kayit_hata = not ok

var bg_speed := 1

# ---------------- kayıt yuvaları ----------------
func slot_path(k: int) -> String:
	return "user://ilk-ocak-yuva%d.json" % k

## "2026-12-25 14:13" → "25.12.2026 14:13"
static func _tarih(t: String) -> String:
	var g3 := t.substr(0, 10).split("-")
	return "%s.%s.%s%s" % [g3[2], g3[1], g3[0], t.substr(10)] if g3.size() == 3 else t

func slot_info(k: int) -> String:
	if not Kayit.var_mi(slot_path(k)):
		return "Boş"
	var d = Kayit.oku(slot_path(k))
	if d == null:
		return "Bozuk kayıt"
	var sc: String = d.get("scen", "")
	return "%sGün %d · %d kişi · %s · %s" % [(str(d.ad) + " · ") if str(d.get("ad", "")) != "" else "", int(d.get("day", 0)) + 1, d.get("vil", []).size(), Game.SCEN.get(sc, Game.SCEN[""]).name, _tarih(str(d.get("saved_at", "")))]

func slot_save(k: int) -> bool:
	if demo or g.over or g.vil.is_empty():
		return false
	var d := _ser()
	d.saved_at = Time.get_datetime_string_from_system().replace("T", " ").substr(0, 16)
	return Kayit.yaz(slot_path(k), JSON.stringify(d))

## Önceki bir açılışta okunamayan kayıt sonradan (oyun güncellenince) açılabiliyorsa boş yuvaya konur
func _kurtar() -> void:
	var b := SAVE + ".bozuk"
	var d = Kayit.coz(b)
	if d == null or not _denenir(d):
		return
	for k in range(1, 4):
		if not Kayit.var_mi(slot_path(k)):
			if Kayit.yaz(slot_path(k), JSON.stringify(d)):
				DirAccess.remove_absolute(b)
				ui.haber_ver("Açılamayan eski köyün kurtarıldı: Kayıtlar, %d. yuva." % k, true)
			return

## kayıt gerçekten yükleniyor mu: ayrı bir oyunda denenir
func _denenir(d: Dictionary) -> bool:
	var n0 := Game.N   # Game.N bütün oyunlarca paylaşılır: deneme açık oyunun harita boyunu değiştirmesin
	var ok: bool = Game.new().load_data(d) == true
	Game.N = n0
	return ok

## her mevsim başında geçmişe bir kayıt (gecmis.gd); bahar başı ayrı ve daha uzun saklanır
const Gecmis := preload("res://scripts/gecmis.gd")
var gec_gun := -1
func _gecmis_tick() -> void:
	if g.day == gec_gun:
		return
	var yeni: bool = g.day == gec_gun + 1 and gec_gun >= 0 and g.day % Game.SDAYS == 0
	gec_gun = g.day
	if yeni:
		gecmis_yaz("y" if g.season() == 0 else "m")

## asıl kayıt yok ama dönülebilecek bir köy var mı (açılışta "Kayıtlar" düğmesi)
func kayit_kaldi() -> bool:
	return range(1, 4).any(func(k): return Kayit.var_mi(slot_path(k))) or not Gecmis.liste().is_empty()

func gecmis_yaz(tur: String) -> bool:
	if demo or g.over or g.lost or g.vil.is_empty():
		return false
	return Gecmis.yaz(_ser(), tur)

var basla_t := -1e9       # yeni kurulan köyün ilk anı: hiç oynanmamış köy geçmişe yazılmaz
var saklanmadi := false   # son yükleme, şimdiki köy saklanamadığı için durduruldu

## Şimdiki köy silinmeden ya da üstüne yazılmadan önce çağrılır: geçmişe ("bırakılan köy") koyar.
## true: güvende ya da saklanacak bir şey yok. Açık haritada asıl kayıttaki köyü saklar.
func sakla() -> bool:
	if demo:
		var d = Kayit.oku(SAVE)
		return d == null or Gecmis.yaz(d, "d")
	if g.over or g.lost or g.vil.is_empty() or (g.day == 0 and g.t - basla_t < 8.0):
		return true
	return gecmis_yaz("d")

## açık haritadan gerçek oyuna geçiş (kayıt yeniden işler)
func _demo_bitir() -> void:
	if not demo:
		return
	demo = false
	g.age_free = false
	view.rig_demo = false
	view.yon_demo = false
	if OS.has_feature("web"):   # sayfa yenilenince yine açık harita gelmesin
		JavaScriptBridge.eval("history.replaceState(null,'',location.pathname+location.search)")

func demodan_don() -> void:
	_demo_bitir()
	if _load():
		_yuklendi()
	else:
		if Kayit.var_mi(SAVE):
			Kayit.ayir(SAVE)   # açılmayan kayıt silinmez, saklanır
		new_game(1, true, "", true)

## geçmişteki bir kayda döner. Şimdiki köy de geçmişte saklanır ("d"): dönüş geri alınabilir
func gecmis_don(f: int, onayli := false) -> bool:
	saklanmadi = false
	var d = Kayit.oku(Gecmis.yol(f))
	if d == null or not _denenir(d):
		return false
	if not onayli and not sakla():
		saklanmadi = true
		return false
	if not Kayit.yaz(SAVE, JSON.stringify(d)) or not _load(SAVE):
		return false
	_yuklendi()
	return true

func slot_load(k: int, onayli := false) -> bool:
	saklanmadi = false
	if Kayit.var_mi(slot_path(k)) and not onayli and not sakla():
		saklanmadi = true
		return false
	if not _load(slot_path(k)):
		return false
	_yuklendi()
	return true

func _yuklendi() -> void:
	_demo_bitir()
	basla_t = -1e9
	gec_gun = g.day
	ui.win_box.visible = false
	ui.kab_seen = false
	ui.adv_on = false
	save_game()
	set_mode("")
	view.sel = null
	view.follow = null
	ui.open_sheet(null)
	ui._sync_speed()
	ui.render_jobs()

# ---------------- yedek (dışa/içe aktarma) ----------------
# Bütün kayıt (oyun, 3 yuva, miras/başarımlar, ayarlar) tek bir koda dönüşür: "IO1:" + base64(gzip(JSON)).
const BACKUP_PRE := "IO1:"
var _js_cb   # JavaScript geri çağrısı silinmesin diye tutulur

func _read_text(p: String):
	for q in Kayit.adaylar(p):   # asıl dosya bozuksa bir önceki kayıt
		if Kayit.coz(q) != null:
			return FileAccess.get_file_as_string(q)
	return null

const PANO := 400000   # Android panosu 1 MB'tan (yaklaşık 500 bin harf) uzun metni almaz

func backup_code(gecmis := true) -> String:
	save_game()
	# canlı köyden: son kayıt yazılamadıysa yedeğe eski hâli girmesin
	var koy = _read_text(SAVE) if demo or g.over or g.vil.is_empty() or baslamadi() else JSON.stringify(_ser())
	var d := {"io": 1, "save": koy, "meta": meta, "cfg": cfg, "slots": []}
	for k in range(1, 4):
		d.slots.append(_read_text(slot_path(k)))
	if gecmis:
		d.gec = Gecmis.paket()
	var raw := JSON.stringify(d).to_utf8_buffer()
	return BACKUP_PRE + Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_GZIP))

func backup_export() -> void:
	if baslamadi() and not kayit_kaldi():
		ui.show_toast("Henüz yedeklenecek bir köyün yok.", false)
		return
	var code := backup_code()
	# uzun kod panoya sığmaz: panodaki kopya geçmiş mevsimlersiz olur, dosyada hepsi durur
	var kisa: bool = code.length() > PANO and not Gecmis.liste().is_empty()
	DisplayServer.clipboard_set(backup_code(false) if kisa else code)
	var name := "ilk-ocak-yedek-gun%d.txt" % (g.day + 1)
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(code.to_utf8_buffer(), name, "text/plain")
	else:
		var yol := _ortak(OS.SYSTEM_DIR_DOWNLOADS, name)
		var f: FileAccess = FileAccess.open(yol, FileAccess.WRITE) if yol != "" else null
		var ortak := f != null
		if f == null:
			f = FileAccess.open("user://" + name, FileAccess.WRITE)
		if f:
			f.store_string(code)
		if OS.has_feature("android"):
			ui.show_toast("Yedek panoya kopyalandı%s. Bir mesaja ya da nota yapıştırıp sakla." % (" ve İndirilenler'e yazıldı (%s)" % name if ortak else "") + ((" Geçmiş mevsimler yalnız dosyada." if ortak else " Geçmiş mevsimler sığmadı.") if kisa else ""), false)
			return
	ui.show_toast("Yedek indirildi ve panoya kopyalandı (%s). %s" % [name, "Geçmiş mevsimler yalnız dosyada; dosyayı sakla." if kisa else "Güvenli bir yerde sakla."], false)

## kodu çözer: {"d": yedek} ya da {"hata": neden}. Hiçbir şey yazmaz
func yedek_coz(code: String) -> Dictionary:
	code = code.strip_edges().replace("\n", "").replace(" ", "")
	var i := code.find(BACKUP_PRE)
	if i < 0:
		return {"hata": "Bu, bu oyunun yedeği değil."}
	var bytes := Marshalls.base64_to_raw(code.substr(i + BACKUP_PRE.length()))
	if bytes.size() < 20 or bytes[0] != 0x1f or bytes[1] != 0x8b:
		return {"hata": "Yedek kodu bozuk ya da eksik."}
	var raw := bytes.decompress_dynamic(64 * 1024 * 1024, FileAccess.COMPRESSION_GZIP)
	var js := JSON.new()
	if raw.is_empty() or js.parse(raw.get_string_from_utf8()) != OK:
		return {"hata": "Yedek kodu bozuk ya da eksik."}
	var d = js.data
	if typeof(d) != TYPE_DICTIONARY or int(d.get("io", 0)) != 1:
		return {"hata": "Yedek kodu bozuk ya da eksik."}
	return {"d": d}

func _yedek_koy(s) -> Variant:
	return Kayit.metin_coz(str(s)) if s != null else null

static func _koy_ozet(d: Dictionary) -> String:
	return "%sgün %d, %d kişi" % [(str(d.ad) + " · ") if str(d.get("ad", "")) != "" else "", int(d.get("day", 0)) + 1, d.get("vil", []).size()]

## geri yüklemeden önce sorulan: yedekte ne var, elde ne değişecek
func yedek_ozet(d: Dictionary) -> String:
	var o := []
	var a = _yedek_koy(d.get("save"))
	if a != null:
		o.append("Yedekteki köy: %s.%s" % [_koy_ozet(a), "" if ui.ilk_acilis and ui.acilis_acik() else " Şimdiki köyün Kayıtlar › Geçmişe dön'de saklanır."])
	var sl: Array = d.get("slots", []) if d.get("slots") is Array else []
	for k in range(1, 4):
		var y = _yedek_koy(sl[k - 1]) if sl.size() >= k else null
		if y != null:
			o.append("%d. yuva: %s%s" % [k, _koy_ozet(y), " (eldekinin yerine geçer)" if Kayit.var_mi(slot_path(k)) else ""])
	var gc: int = d.gec.size() if d.get("gec") is Array else 0
	if gc > 0:
		o.append("Geçmişe dön: %d kayıt (boş yerlere eklenir, eldekiler silinmez)" % gc)
	o.append("Miras puanı, başarımlar ve ayarlar da yedekteki gibi olur.")
	return "\n".join(o)

var geri_rapor := []   # son geri yüklemede neyin geldiği: [metin, sorun mu]

func backup_restore(code: String) -> String:
	geri_rapor = []
	var cz := yedek_coz(code)
	if cz.has("hata"):
		return cz.hata
	var d: Dictionary = cz.d
	# önce oyun kaydı gerçekten yükleniyor mu dene
	if d.get("save") != null:
		var gd = Kayit.metin_coz(str(d.save))
		if gd == null or not _denenir(gd):
			return "Yedekteki oyun kaydı okunamadı."
		if not sakla():
			return "Şimdiki köyün saklanamadı, telefonda boş yer kalmamış olabilir. Hiçbir şey değişmedi."
		geri_rapor.append(["Köy geri geldi: %s" % _koy_ozet(gd), false])
		if not Kayit.yaz(SAVE, str(d.save)):
			return "Yedek yazılamadı: telefonda boş yer kalmamış olabilir."
	# yedekte olmayan ya da okunamayan yuva, eldeki yuvayı silmez
	var sl: Array = d.get("slots", []) if d.get("slots") is Array else []
	for k in range(1, 4):
		var dolu: bool = sl.size() >= k and sl[k - 1] != null
		var yd = _yedek_koy(sl[k - 1]) if dolu else null
		var elde: String = "eldeki duruyor" if Kayit.var_mi(slot_path(k)) else "boş kaldı"
		if not dolu:
			if Kayit.var_mi(slot_path(k)):
				geri_rapor.append(["%d. yuva yedekte yoktu, %s" % [k, elde], false])
		elif yd == null or not _denenir(yd):
			geri_rapor.append(["%d. yuva yedekte bozuk, %s" % [k, elde], true])
		elif not Kayit.yaz(slot_path(k), str(sl[k - 1])):
			geri_rapor.append(["%d. yuva yazılamadı (yer kalmamış olabilir), %s" % [k, elde], true])
		else:
			geri_rapor.append(["%d. yuva geri geldi: %s" % [k, _koy_ozet(yd)], false])
	if d.get("gec") is Array and not d.gec.is_empty():
		_gec_rapor(Gecmis.ekle(d.gec))
	if typeof(d.get("meta")) == TYPE_DICTIONARY:
		for k in meta:
			meta[k] = d.meta.get(k, meta[k])
		meta.legacy = int(meta.legacy)
		_meta_save()
	if typeof(d.get("cfg")) == TYPE_DICTIONARY:
		_cfg_al(d.cfg)
		cfg_set("ui", cfg.ui)
		cfg_set("dil", cfg.dil)
		_fit_ui()
		if audio != null:
			audio.apply_cfg()   # geri yüklenen ses düzeyi hemen geçerli olsun
		ui.edges.visible = bool(cfg.get("edges", true))
	# deneme kipinden çıkış yalnız gerçek kayıt yüklenince: yoksa açık deneme dünyası asıl kayda yazılırdı
	if d.get("save") != null and _load():
		_demo_bitir()
		basla_t = -1e9
		gec_gun = g.day
		ui.win_box.visible = false
		ui.back_box.visible = false
		if ui.acilis_acik():
			ui.bak_box.visible = false
			ui.acilis.kapat(1)
		ui.kab_seen = false
		ui.adv_on = false
		set_mode("")
		view.sel = null
		view.follow = null
		ui.open_sheet(null)
		ui._sync_speed()
		ui.render_jobs()
	return ""

func _gec_rapor(n: Dictionary) -> void:
	if n.geldi > 0:
		geri_rapor.append(["Geçmişe dön: %d kayıt geldi" % n.geldi, false])
	elif n.vardi > 0 and n.yer + n.bozuk + n.yazilamadi == 0:
		geri_rapor.append(["Geçmişe dön: kayıtlar zaten burada", false])
	if n.yer > 0:
		geri_rapor.append(["%d geçmiş kayda yer yoktu, eldekiler duruyor" % n.yer, true])
	if n.bozuk > 0:
		geri_rapor.append(["%d geçmiş kayıt yedekte bozuk" % n.bozuk, true])
	if n.yazilamadi > 0:
		geri_rapor.append(["%d geçmiş kayıt yazılamadı (yer kalmamış olabilir)" % n.yazilamadi, true])

func _backup_done(code: String) -> void:
	var cz := yedek_coz(code)
	if cz.has("hata"):
		ui.backup_result(cz.hata)
	else:   # önce ne geleceği söylenir
		ui.onay("Yedeği geri yükle", yedek_ozet(cz.d), "Geri yükle", func(): ui.backup_result(backup_restore(code)))

func _on_js_text(args: Array) -> void:
	_backup_done(str(args[0]) if args.size() > 0 else "")

func backup_from_file() -> void:
	if not OS.has_feature("web"):
		if DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
			DisplayServer.file_dialog_show("Yedek dosyası", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, PackedStringArray(["*.txt"]),
				func(ok: bool, yol: PackedStringArray, _s: int):
					if ok and not yol.is_empty():
						_backup_done(FileAccess.get_file_as_string(yol[0])))
		else:
			ui.backup_result("Dosyayı açıp içindeki kodu kopyala, sonra \"Panodaki koddan geri yükle\"ye bas.")
		return
	_js_cb = JavaScriptBridge.create_callback(_on_js_text)
	JavaScriptBridge.get_interface("window").ioCb = _js_cb
	JavaScriptBridge.eval("(function(){var i=document.createElement('input');i.type='file';i.accept='.txt,text/plain';i.onchange=function(){var f=i.files&&i.files[0];if(!f)return;f.text().then(function(t){window.ioCb(t);});};i.click();})()", true)

func backup_from_clip() -> void:
	if not OS.has_feature("web"):
		_backup_done(DisplayServer.clipboard_get())
		return
	_js_cb = JavaScriptBridge.create_callback(_on_js_text)
	JavaScriptBridge.get_interface("window").ioCb = _js_cb
	JavaScriptBridge.eval("(function(){if(!navigator.clipboard||!navigator.clipboard.readText){window.ioCb('');return;}navigator.clipboard.readText().then(function(t){window.ioCb(t);}).catch(function(){window.ioCb('');});})()", true)

func _load(path := SAVE) -> bool:
	yedekten = false
	var eski = null
	for y in Kayit.adaylar(path):   # asıl dosya, olmazsa bir önceki kayıt
		var d = Kayit.coz(y)
		if d == null:
			continue
		if eski == null and not g.vil.is_empty():   # uygulama yeni açıldıysa geri dönülecek köy yok
			eski = g.ser()
		if not g.load_data(d):
			if eski != null:
				g.load_data(eski)   # açılmayan kayıt: eldeki oyun bozulmasın
			continue
		if y.ends_with(".bak"):
			yedekten = true
			Kayit.ayir(path)
		ground.refresh()
		if d.has("cam"):
			cam.position = Vector2(d.cam[0], d.cam[1])
			cam.zoom = Vector2.ONE * d.cam[2]
		else:   # kamerası yazılmamış kayıt haritanın boş köşesinde açılmasın
			cam.position = Game.iso(g.fire().i + 0.5, g.fire().j + 0.5) - Vector2(0, 10)
		if ui != null:
			ui.ilk_acilis = false   # gerçek bir köy var
			ui.yeni_koy()
		return true
	ground.refresh()
	return false

func _satin_kur(hs: String) -> void:
	add_child(satin)
	satin.haber.connect(func(t, u): ui.show_toast(t, u))
	satin.degisti.connect(_satin_degisti)
	satin.kur(OS.has_feature("satis"), hs == "#acikdeneme")
	g.tam_gerek.connect(func(): ui.show_tam(true))
	_satin_degisti()

func _satin_degisti() -> void:
	g.cag_sinir = satin.sinir()
	ui.tam_degisti()

## tam sürüm köyü ama satın alım yok (iade, başka hesap): köy durur, silinmez
func kilitli() -> bool:
	return g.age >= satin.sinir() and not g.over

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:
		satin.bak()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and ui != null:
		_geri()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		touches.clear()   # kaçırılan parmak kalkışı listede kalmasın
		pressed = false   # başka pencerede bırakılan fare: dönüşte kamera kaymasın, bilgi balonu açılmasın
		lp_fired = true
		z_anim = false
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		save_game()
		away_ms = Time.get_ticks_msec()
		if cfg.pause_bg and g.speed > 0 and not bg_paused:
			bg_paused = true
			bg_speed = g.speed
			g.speed = 0
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		var long_away: bool = away_ms > 0 and Time.get_ticks_msec() - away_ms > 30000
		if bg_paused:
			bg_paused = false
			if not long_away or g.event != null:
				g.speed = bg_speed   # olay kartı bekliyorsa dönüş özeti çıkmaz: hız geri verilir
			elif ui != null:
				ui.back_speed = bg_speed   # "Devam" eski hızla sürsün
			if ui != null:
				ui._sync_speed()
		if long_away and ui != null and not g.over:
			ui.show_back("Tekrar hoş geldin!")
		away_ms = 0


func jump_to(x: float, y: float) -> void:
	view.follow = null
	cam.position = Game.iso(x, y) + Vector2(side_cur, 0)   # kayma sürüyorsa _side_tick kalanını ekler: hedef, panel açıkken soldaki boş alanın, kapanınca ekranın ortasında durur
	_clamp_cam()

# ---------------- panel açıkken kamera kayar ----------------
# sağdaki panel (İnşa, İşçiler, Kabile) ekranın ortasını örtüyordu: köy panelin altında kalıyordu.
# Panel açılınca kamera panelin yarı genişliği kadar sağa kayar (dünya sola gelir), kapanınca geri döner.
var side_to := 0.0    # hedef kayma (dünya birimi)
var side_cur := 0.0   # şimdiki kayma

func set_side_shift(px: float) -> void:
	side_to = px / cam.zoom.x if px > 0.0 else 0.0

func _side_tick(dt: float) -> void:
	if is_equal_approx(side_cur, side_to):
		return
	var nv := lerpf(side_cur, side_to, minf(1.0, dt * 12.0))
	if absf(nv - side_to) < 0.5:
		nv = side_to
	cam.position.x += nv - side_cur
	side_cur = nv


# ---------------- başarımlar ve kilitler (oyunlar arası kayıt) ----------------
func _meta_load() -> void:
	var d = Kayit.oku(META)
	if d != null:
		for k in meta:
			meta[k] = d.get(k, meta[k])
		meta.legacy = int(meta.legacy)

func _meta_save() -> void:
	Kayit.yaz(META, JSON.stringify(meta))

func _meta_tick() -> void:
	if demo or (g.vil.is_empty() and not g.lost):
		return
	var ch := false
	for k in g.goals_done:
		if not meta.goals.has(k + "@" + g.scen):
			meta.goals.append(k + "@" + g.scen)
			ch = true
	if g.won and not meta.won.has(g.scen):
		meta.won.append(g.scen)
		ch = true
	if g.scen == "kosu" and (g.won or g.lost) and g.stats.get("legacy", -1) < 0:
		g.stats.legacy = g.legacy_gain()
		meta.legacy += g.stats.legacy
		ch = true
		save_game()   # puan iki kez verilmesin diye oyun kaydı da hemen yazılır
	if g.scen == "gunluk" and g.won and g.daily_key != "":
		var best: int = int(meta.daily.get(g.daily_key, 9999))
		if g.day + 1 < best:
			meta.daily[g.daily_key] = g.day + 1
			ch = true
	for a in Game.ACH:
		if not meta.ach.has(a.k) and g.ach_ok(a.k, meta):
			meta.ach.append(a.k)
			ch = true
			ui.haber_ver("Başarım kazanıldı: %s · %s" % [a.name, a.d], false)
	if ch:
		_meta_save()

func goals_ever() -> int:
	return meta.goals.size()
