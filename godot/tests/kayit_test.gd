extends SceneTree
## Kayıt güvenliği. Gerçek kayıtlara dokunur: yalnız kayıt olmayan bir makinede çalışır.
## -s tests/kayit_test.gd            → açılış senaryoları
## -s tests/kayit_test.gd -- yaz     → durmadan yazar (dışarıdan öldürülür)
## -s tests/kayit_test.gd -- bak     → öldürüldükten sonra dosya sağlam mı
const Kayit := preload("res://scripts/kayit.gd")
const Game := preload("res://scripts/game.gd")
const S := "user://ilk-ocak.json"
const D := "user://oldur.json"
var ok := []
var m

func koy(p: String, s: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(s)
	f.close()

func temizle() -> void:
	Kayit.sil(S)
	for k in range(1, 4):
		Kayit.sil("user://ilk-ocak-yuva%d.json" % k)
	if FileAccess.file_exists(S + ".bozuk"):
		DirAccess.remove_absolute(S + ".bozuk")
	for k in 8:
		Kayit.sil("user://ilk-ocak-g%d.json" % k)
	Kayit.sil("user://ilk-ocak-gecmis.json")

func ac() -> void:
	if m != null:
		m.queue_free()
		await process_frame
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	await process_frame

func koy_metni(kp: int) -> String:
	var g = Game.new()
	g.fresh_game()
	g.tut = -1
	g.kp = kp
	return JSON.stringify(g.ser())

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if "yaz" in a:
		var i := 0
		while true:
			i += 1
			Kayit.yaz(D, JSON.stringify({"n": i, "dolgu": "x".repeat(400000), "son": i}))
	if "bak" in a:
		var d = Kayit.oku(D)
		print("SAĞLAM %d" % int(d.n) if d != null and d.n == d.son else "BOZUK", " asıl:", Kayit.coz(D) != null, " bak:", Kayit.coz(D + ".bak") != null)
		quit()
		return
	senaryo()

func senaryo() -> void:
	await process_frame
	if Kayit.var_mi(S):
		print("gerçek kayıt var, test çalışmadı")
		quit(1)
		return
	temizle()
	var s1 := koy_metni(111)
	var s2 := koy_metni(222)
	# yazma: bir önceki hali yedekte kalır
	Kayit.yaz(S, s1)
	Kayit.yaz(S, s2)
	ok.append(["yazınca önceki kayıt yedekte", Kayit.coz(S).kp == 222 and Kayit.coz(S + ".bak").kp == 111 and not FileAccess.file_exists(S + ".tmp")])
	# yazılamayan kayıt eskisine dokunmaz
	DirAccess.make_dir_absolute(S + ".tmp")
	ok.append(["yazılamazsa false döner, eski kayıt durur", not Kayit.yaz(S, s1) and Kayit.coz(S).kp == 222])
	await ac()
	m.g.speed = 1
	m.save_game()
	ok.append(["yazılamayınca oyuncu uyarılır", m.kayit_hata])
	DirAccess.remove_absolute(S + ".tmp")
	m.save_game()
	ok.append(["yer açılınca kayıt sürer", not m.kayit_hata and Kayit.coz(S).kp == 222])
	# yarım kalmış asıl dosya
	Kayit.sil(S); Kayit.yaz(S, s1); Kayit.yaz(S, s2)
	koy(S, s2.left(5000))
	await ac()
	ok.append(["yarım kayıt: önceki kayıttan açılır", m.g.kp == 111 and m.yedekten])
	m.save_game()
	ok.append(["yarım kayıttan sonra yedek de sağlam", Kayit.coz(S) != null and Kayit.coz(S + ".bak") != null])
	# boş dosya
	Kayit.sil(S); Kayit.yaz(S, s1); Kayit.yaz(S, s2)
	koy(S, "")
	await ac()
	ok.append(["boş dosya: önceki kayıttan açılır", m.g.kp == 111])
	# tam yer değiştirirken kapanmış
	Kayit.sil(S); koy(S + ".bak", s1); koy(S + ".tmp", s2)
	await ac()
	ok.append(["yer değiştirirken kapanmış: en yenisi açılır", m.g.kp == 222])
	# ikisi de yarım: yeni köy açılır ve kaydı kendiliğinden sürer
	temizle()
	koy(S, s1.left(3000)); koy(S + ".bak", s1.left(3000))
	await ac()
	m.ui.acilis.kapat(1)   # oyuncu yeni köyle başladı
	for q in 400:
		m._process(0.05)
	ok.append(["ikisi de yarım: yeni köyün kaydı sürer", Kayit.coz(S) != null and FileAccess.file_exists(S + ".bozuk")])
	# ilk açılış: oyuncu daha başlamadı. Beklemek, uygulamadan çıkmak, yedek almak arkadaki köyü kaydetmez
	temizle()
	await ac()
	for q in 400:
		m._process(0.05)
	m._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	m._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	ok.append(["başlanmayan köy kaydedilmez", m.baslamadi() and not Kayit.var_mi(S)])
	ok.append(["başlanmayan köy yedeğe girmez", m.yedek_coz(m.backup_code()).d.get("save") == null])
	await ac()
	ok.append(["yeniden açınca öğretici yine önerilir", m.ui.ilk_acilis and m.g.tut == 0])
	m.ui.acilis.kapat(1)
	m.save_game()
	ok.append(["başlayınca kaydedilir", Kayit.var_mi(S)])
	# hiçbiri okunmuyor: üstüne yazılmaz, saklanır
	temizle()
	var gelecek: Dictionary = Kayit.metin_coz(s2)
	gelecek.v = 99
	koy(S, JSON.stringify(gelecek))
	await ac()
	m.save_game()
	ok.append(["açılamayan kayıt silinmez, saklanır", Kayit.coz(S + ".bozuk") != null and Kayit.coz(S + ".bozuk").kp == 222 and m.g.kp != 222])
	ok.append(["oyuncuya söylenir", "açılamadı" in m.ui.acilis.alt_l.text])
	# güncelleme sonrası açılabilir oldu: boş yuvaya gelir
	koy(S + ".bozuk", s2)
	await ac()
	ok.append(["sonradan açılan kayıt boş yuvaya konur", Kayit.oku("user://ilk-ocak-yuva1.json").kp == 222 and not FileAccess.file_exists(S + ".bozuk")])
	ok.append(["yuvadan yüklenir", m.slot_load(1) and m.g.kp == 222])
	# eldeki köyü olmayan (kabilesi dağılmış) yedek, köyü ve yuvaları silmez
	var kod := {"io": 1, "save": null, "meta": null, "cfg": null, "slots": [null, "bozuk", null]}
	var h: String = m.BACKUP_PRE + Marshalls.raw_to_base64(JSON.stringify(kod).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))
	ok.append(["boş yedek eldeki köyü ve yuvayı silmez", m.backup_restore(h) == "" and Kayit.oku(S) != null and Kayit.oku("user://ilk-ocak-yuva1.json") != null])
	# tam yedek gidiş dönüş
	var tam: String = m.backup_code()
	temizle()
	ok.append(["yedek gidiş dönüş", m.backup_restore(tam) == "" and Kayit.oku(S).kp == 222 and Kayit.oku("user://ilk-ocak-yuva1.json").kp == 222])
	# fotoğraf: ortak klasöre yazılır, yazılamazsa söylenir
	var im := Image.create(4, 4, false, Image.FORMAT_RGB8)
	var fy := ProjectSettings.globalize_path("user://foto-dene.png")
	ok.append(["fotoğraf yazılınca söylenir", "kaydedildi" in m._foto_yaz(im, [fy]) and FileAccess.file_exists(fy)])
	DirAccess.remove_absolute(fy)
	ok.append(["fotoğraf ikinci klasöre düşer", "kaydedildi" in m._foto_yaz(im, ["/yok/olmaz.png", fy]) and FileAccess.file_exists(fy)])
	DirAccess.remove_absolute(fy)
	ok.append(["fotoğraf yazılamazsa oyuncuya söylenir", "kaydedilemedi" in m._foto_yaz(im, ["", "/yok/olmaz.png"])])
	# kabile dağıldı: kayıt ve yedeği gider, dirilmez
	m.g.over = true
	m.save_game()
	ok.append(["dağılan kabile dirilmez", not Kayit.var_mi(S)])
	temizle()
	await _gecmis()
	temizle()
	# uzun oyundan sonra yeni kabile ya da eski kayıt: önceki dünyanın arama hatırası kalmaz
	var g = Game.new()
	g.fresh_game()
	var ilk = JSON.parse_string(JSON.stringify(g.ser()))
	for yol in ["yeni kabile", "eski kaydı yükleme"]:
		var eski_oge: Dictionary = g.res_k.rock[0]
		g.t = 3000.0
		for k in ["bush", "tree", "rock"]:
			for c in range(-2, 40):
				g._fn_bos[k + str(c)] = 3004.0
				g._fn_bos[k + str([c])] = 3004.0
		g._pri_l = [eski_oge]
		g._pri_t = 3000.0
		g.fres = {5: eski_oge}
		g.fx = [{}]
		if yol == "yeni kabile":
			g.fresh_game()
		else:
			g.load_data(ilk)
		g.reveal(g.N / 2, g.N / 2, 60)
		var bulur := ["bush", "tree", "rock"].all(func(k): return g.find_node(g.vil[0], k) != null)
		ok.append([yol + ": köylü kaynağı hemen bulur", bulur and g.fres.is_empty() and g.fx.is_empty() and not g._pri_l.has(eski_oge)])
	var n := 0
	for o in ok:
		print("OK   " if o[1] else "HATA ", o[0])
		n += 1 if o[1] else 0
	print("sonuç: %d/%d" % [n, ok.size()])
	quit(0 if n == ok.size() else 1)

## geçmişe dönüş: mevsim başı kayıtları, dönüş, dönüşün geri alınması, dağılan ve bırakılan köy
func _gecmis() -> void:
	temizle()
	koy(S, koy_metni(7))
	await ac()
	var M = m.Gecmis
	m.g.speed = 0
	m._gecmis_tick()
	ok.append(["yeni açılışta geçmiş boş", M.liste().is_empty()])
	var gunler := []
	for gun in range(1, 61):   # 12 mevsim
		m.g.day = gun
		m.g.kp = gun
		m._gecmis_tick()
		m._gecmis_tick()
		if gun % 5 == 0:
			gunler.append(gun)
	var l: Array = M.liste()
	ok.append(["son 3 mevsim ve son 2 bahar saklanır: %s" % [l.map(func(e): return int(e.gun))], l.map(func(e): return int(e.gun)) == [60, 55, 50, 45, 40]])
	ok.append(["her kaydın dosyası ayrı ve içi doğru", l.all(func(e): return int(Kayit.oku(M.yol(int(e.f))).kp) == int(e.gun))])
	m.g.kp = 999
	m.g.day = 62
	var don: bool = m.gecmis_don(int(l[2].f))
	ok.append(["50. güne dönülür", don and m.g.day == 50 and m.g.kp == 50 and int(Kayit.oku(S).kp) == 50])
	l = M.liste()
	ok.append(["dönmeden önceki köy saklandı", l[0].tur == "d" and int(l[0].gun) == 62 and l.size() == 6])
	ok.append(["dönüş geri alınır", m.gecmis_don(int(l[0].f)) and m.g.day == 62 and m.g.kp == 999])
	ok.append(["geri alınan dönüş de geri alınır", int(M.liste()[0].gun) == 50])
	# bozuk kayıt listedeyse oyun bozulmaz
	var bz := int(M.liste()[1].f)
	koy(M.yol(bz), "{bozuk")
	Kayit.sil(M.yol(bz))
	koy(M.yol(bz), "{bozuk")
	ok.append(["bozuk geçmiş kaydı oyunu bozmaz", not m.gecmis_don(bz) and m.g.day == 62])
	# kabile dağıldı → geçmişten dönülür
	m.g.over = true
	m.save_game()
	ok.append(["dağılan köyden önceki mevsime dönülür", m.kayit_kaldi() and m.gecmis_don(int(M.liste()[0].f)) and not m.g.over and m.g.vil.size() > 0 and Kayit.var_mi(S)])
	# yeni kabile kurulunca eski köy "bırakılan köy" olur
	m.g.ad = "Deneme Köyü"
	m.g.day = 64
	m.new_game(1, false, "")
	ok.append(["yeni köy ilk anından kayıtlı", Kayit.oku(S) != null and int(Kayit.oku(S).day) == 0])
	l = M.liste()
	ok.append(["yeni kabile eski köyü geçmişe koyar", l[0].tur == "d" and str(l[0].ad) == "Deneme Köyü" and int(l[0].gun) == 64 and m.g.day == 0])
	m.ui.render_slots()
	ok.append(["liste pencerede", m.ui.slot_rows.get_child_count() == 3 + 2 + l.size()])
	# hiç oynanmamış köy geçmişi doldurmaz; ilk gün oynanan köy de saklanır
	var birak := func(): return M.liste().filter(func(e): return e.tur == "d").map(func(e): return [str(e.ad), int(e.gun)])
	var once: int = birak.call().size()
	m.new_game(1, false, "")
	ok.append(["dokunulmamış köy geçmişe yazılmaz", birak.call().size() == once])
	m.g.ad = "Birinci Gün"
	m.g.t += 30.0
	m.new_game(1, false, "")
	ok.append(["ilk gün bırakılan köy de saklanır", birak.call().has(["Birinci Gün", 0]) and birak.call().has(["Deneme Köyü", 64])])
	for k in 5:
		m.g.ad = "Kısa %d" % k
		m.g.t += 30.0
		m.new_game(1, false, "")
	ok.append(["kısa denemeler büyük köyü silmez: %s" % [birak.call()], birak.call().size() == 3 and birak.call().has(["Deneme Köyü", 64]) and birak.call().has(["Kısa 4", 0])])
	# saklanamıyorsa hiçbir şey silinmez, önce sorulur (geçmiş dosyalarının yerine klasör konur: yazma başarısız)
	m.g.ad = "Saklanamaz"
	m.g.day = 12
	m.save_game()
	var bak := []
	for f in M.DOSYA:
		for ek in ["", ".tmp", ".bak"]:
			var yol: String = ProjectSettings.globalize_path(M.yol(f) + ek)
			if FileAccess.file_exists(yol):
				DirAccess.rename_absolute(yol, yol + ".sakla")
				bak.append(yol)
			DirAccess.make_dir_recursive_absolute(yol + "/dolu")
	m.new_game(1, false, "")
	ok.append(["köy saklanamazsa yeni oyun başlamaz, sorulur", m.g.ad == "Saklanamaz" and m.ui.onay_box != null and m.ui.onay_box.visible and "Saklanamaz" in m.ui.onay_m[3].text and str(Kayit.oku(S).ad) == "Saklanamaz"])
	m.ui.onay_h.pressed.emit()
	m.slot_save(2)
	ok.append(["köy saklanamazsa yuva da yüklenmez", not m.slot_load(2) and m.saklanmadi and m.g.ad == "Saklanamaz"])
	var ykod: String = m.backup_code()
	ok.append(["köy saklanamazsa yedek de yüklenmez", "saklanamadı" in m.backup_restore(ykod) and m.g.ad == "Saklanamaz"])
	m.new_game(1, false, "")
	m.ui.onay_e.pressed.emit()
	ok.append(["bilerek sürdürünce yeni oyun başlar", m.g.ad != "Saklanamaz" and m.g.day == 0])
	for f in M.DOSYA:
		for ek in ["", ".tmp", ".bak"]:
			var yol: String = ProjectSettings.globalize_path(M.yol(f) + ek)
			DirAccess.remove_absolute(yol + "/dolu")
			DirAccess.remove_absolute(yol)
	for yol in bak:
		DirAccess.rename_absolute(yol + ".sakla", yol)
	# dolu yuvanın üstüne sormadan yazılmaz; boş yuva tek dokunuş
	Kayit.sil(m.slot_path(3))
	m.g.ad = "Yuvadaki"
	m.ui._yuvaya(3)
	m.g.ad = "Yenisi"
	m.ui._yuvaya(3)
	ok.append(["dolu yuva sormadan silinmez", str(Kayit.oku(m.slot_path(3)).ad) == "Yuvadaki" and m.ui.onay_box.visible and "Yuvadaki" in m.ui.onay_m[3].text])
	m.ui.onay_e.pressed.emit()
	ok.append(["onaylayınca üstüne yazılır", str(Kayit.oku(m.slot_path(3)).ad) == "Yenisi" and not m.ui.onay_box.visible])
	# yedek: ne geleceği söylenir, bozuk yuva saklanmaz haber verilir
	var ys: Dictionary = m.yedek_coz(m.backup_code()).d
	ys.slots[1] = "bozuk"
	var yk2: String = m.BACKUP_PRE + Marshalls.raw_to_base64(JSON.stringify(ys).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))
	ok.append(["yedeğin içi önceden söylenir", "Yenisi" in m.yedek_ozet(ys) and "3. yuva" in m.yedek_ozet(ys)])
	var yh: String = m.backup_restore(yk2)
	ok.append(["bozuk yuva saklanmadan söylenir: %s" % [m.geri_rapor], yh == "" and m.geri_rapor.any(func(r): return r[1] and "2. yuva" in r[0]) and Kayit.oku(m.slot_path(2)) != null])
	# geçmiş mevsimler yedekle gider gelir; eldeki geçmiş silinmez
	var sil := func():
		for f in M.DOSYA:
			Kayit.sil(M.yol(f))
		Kayit.sil(M.DIZIN)
	sil.call()
	var gun0: int = m.g.day
	for q in [[20, "y"], [25, "m"], [30, "m"], [40, "y"]]:
		m.g.day = q[0]
		M.yaz(m._ser(), q[1])
	m.g.day = gun0
	var gk: String = m.backup_code()
	ok.append(["yedek özetinde geçmiş yazar", "4 kayıt" in m.yedek_ozet(m.yedek_coz(gk).d) and not m.yedek_coz(m.backup_code(false)).d.has("gec")])
	var gec_gun := func(t: String) -> Array: return M.liste().filter(func(e): return e.tur == t).map(func(e): return int(e.gun))
	sil.call()
	var gh: String = m.backup_restore(gk)
	ok.append(["geçmiş yeni telefona gelir: %s" % [m.geri_rapor], gh == "" and gec_gun.call("y") == [40, 20] and gec_gun.call("m") == [30, 25] and m.geri_rapor.any(func(r): return "4 kayıt geldi" in r[0])])
	var gf: int = M.liste().filter(func(e): return e.tur == "y" and int(e.gun) == 20)[0].f
	ok.append(["gelen geçmişe dönülür", m.gecmis_don(gf) and m.g.day == 20])
	var gn: int = M.liste().size()
	m.backup_restore(gk)
	ok.append(["aynı yedek iki kez yüklenince geçmiş çoğalmaz", M.liste().size() == gn and m.geri_rapor.any(func(r): return "zaten burada" in r[0])])
	sil.call()
	for q in [[60, "y"], [80, "y"]]:
		m.g.day = q[0]
		M.yaz(m._ser(), q[1])
	var gd: Dictionary = m.yedek_coz(gk).d
	gd.gec[2].s = "bozuk"   # 25. gün (m)
	gd.gec.append({"tur": "olmayan", "s": "{}"})
	gd.gec.append(7)
	m.backup_restore(m.BACKUP_PRE + Marshalls.raw_to_base64(JSON.stringify(gd).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP)))
	ok.append(["yer yoksa eldeki geçmiş durur, bozuk olan söylenir: %s" % [m.geri_rapor], gec_gun.call("y") == [80, 60] and gec_gun.call("m") == [30] and m.geri_rapor.any(func(r): return "2 geçmiş kayda yer yoktu" in r[0]) and m.geri_rapor.any(func(r): return "3 geçmiş kayıt yedekte bozuk" in r[0])])
	gd.erase("gec")
	ok.append(["geçmişsiz eski yedek yüklenir", m.backup_restore(m.BACKUP_PRE + Marshalls.raw_to_base64(JSON.stringify(gd).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))) == "" and gec_gun.call("y") == [80, 60]])
	# açık harita: Kaydet yok, gerçek köye dönüş var, gerçek kayıt değişmez
	m.g.ad = "Gerçek Köy"
	m.save_game()
	m.demo = true
	m._start_fresh(1, false)
	m.g.ad = "Açık Harita"
	m.save_game()
	m.ui.render_slots()
	var dg: Array = m.ui.slot_rows.find_children("*", "Button", true, false).filter(func(b): return b.visible)
	ok.append(["açık haritada Kaydet yok, dönüş düğmesi var", not dg.any(func(b): return b.text == "Kaydet") and "Kayıtlı köyüme dön" in m.ui.slot_rows.find_children("*", "Button", true, false).map(func(b): return b.text) and "kaydedilmez" in m.ui.slot_not.text and str(Kayit.oku(S).ad) == "Gerçek Köy"])
	m.demodan_don()
	ok.append(["açık haritadan gerçek köye dönülür", not m.demo and m.g.ad == "Gerçek Köy" and str(Kayit.oku(S).ad) == "Gerçek Köy"])
	# ilk kış kartı: yalnız yazılanları söyler, kayıtla gider gelir
	m.new_game(1, false, "")
	var ig = m.g
	var a0: Dictionary = ig.vil[0]
	ig.Ilk.say(ig, a0, "yk", 40)
	ig.Ilk.say(ig, ig.vil[1], "yk", 9)
	ig.event = {"t": "Gezgin geldi", "o": ["Ağırla (10)", "Gönder"]}
	ig.Ilk.secti(ig, ig.event, 0)
	ig.event = null
	var kn: int = ig.vil.size() - 1   # kuruculardan biri kışı çıkaramıyor
	var ol: String = ig.vil[2].name
	ig.kill_vil(ig.vil[2], "soğuktan öldü")
	ig.day = 20
	ig.Ilk.bahar(ig)
	ig.load_data(JSON.parse_string(JSON.stringify(ig.ser())))
	var ks: String = " ".join(ig.Ilk.satirlar(ig).map(func(r): return r[1]))
	ok.append(["ilk kış kartı: %s" % ks, a0.name in ks and "40 yakacak" in ks and ol in ks and "“Ağırla”" in ks and not "yiyecek" in ks and ig.Ilk.yuzler(ig).size() == kn and "bahara %d kişi" % kn in ig.Ilk.ozet(ig)])
	m.ui.show_ilkkis()
	ok.append(["kart bir kez kendiliğinden açılır", m.ui.ilk_box.visible and ig.stats.ilk.son.gor])
	m.ui.ilk_box.visible = false
	# kazanmanın üç yolu: ilk çağ geçişinde bir kez; senaryoda ve eski kayıtta çıkmaz
	var Y = ig.Yollar
	ok.append(["eski kayıtta yollar kartı kendiliğinden çıkmaz", not Y.bekliyor(ig)])
	ig.age = 1
	ig.scen = "kuzey"
	Y.cag(ig)
	ok.append(["senaryoda yollar kartı yok", not Y.bekliyor(ig) and not Y.var_mi(ig)])
	ig.scen = ""
	Y.cag(ig)
	ig.load_data(JSON.parse_string(JSON.stringify(ig.ser())))
	ok.append(["ilk çağ geçişinde kart bekler (kayıttan sonra da)", Y.bekliyor(ig) and Y.yollar(ig).size() == 3])
	m.ui.show_yollar()
	ok.append(["yollar kartı bir kez açılır", m.ui.yol_box.visible and m.ui.modal_open() and not Y.bekliyor(ig)])
	m.ui.yol_box.visible = false
	# eski kayıtta ilk yıl bilgisi yoksa kart hiç çıkmaz
	ig.stats.erase("ilk")
	ig.day = 20
	ig.Ilk.bahar(ig)
	ok.append(["bilgi yoksa kart yok", not ig.Ilk.var_mi(ig)])
	# öykü ve ad kayıtla gider gelir; eski kayıtta öykü bilinenlerden kurulur
	var g = Game.new()
	g.fresh_game()
	var ilk_ad: String = g.ad
	g.gain_kp(1, "ilk av")
	g.ad = "Taş Ocak"
	g.gok_gor("kusak")
	g.gok_gor("kusak")
	var d = JSON.parse_string(JSON.stringify(g.ser()))
	var g2 = Game.new()
	g2.load_data(d)
	ok.append(["öykü ve ad kayıttan döner (%d an, ilk ad %s)" % [g2.oyku.size(), ilk_ad], g2.ad == "Taş Ocak" and str(g2.oyku) == str(g.oyku) and g.oyku.size() == 3 and ilk_ad != "" and g2.gok.has("kusak")])
	for k in ["ad", "oyku", "oyku_o", "gok"]:
		d.erase(k)
	d.day = 30
	d.chiefs = [{"id": 1, "n": "Bora", "sx": "m", "d0": 8, "d1": 20, "why": "öldü"}, {"id": 2, "n": "Ayla", "sx": "f", "d0": 21, "d1": -1}]
	g2.load_data(d)
	ok.append(["eski kayıtta öykü bilinenlerden kurulur: %s" % [g2.oyku.map(func(e): return e[0])], g2.oyku.map(func(e): return e[0]) == [0, 8, 20, 21, 30] and g2.kabile() == "Kabilemiz"])
	for k in 700:
		g2.Oyku.yaz(g2, "ilk" if k % 3 else "cag", str(k))
	ok.append(["öykü %d satırda durur, kuruluş kalır" % g2.oyku.size(), g2.oyku.size() <= g2.Oyku.COK and g2.oyku[0][1] == "kurulus"])
	var v: Dictionary = g2.vil[0]
	g2.chiefs.append({"id": int(v.id), "n": v.name})
	ok.append(["köylünün adı değişir, aynı ad ikinci kez verilmez", g2.ad_ver(v, "Emre") and v.name == "Emre" and g2.chiefs[-1].n == "Emre" and not g2.ad_ver(g2.vil[1], "Emre")])
	var P := preload("res://scripts/oyku_pen.gd")
	ok.append(["ad temizlenir", P.temiz("  <b>Çok   uzun bir köy adı yazıldı") == "bÇok uzun bir kö" and P.temiz(" \n\t ") == ""])
