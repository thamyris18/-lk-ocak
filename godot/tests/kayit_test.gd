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
	for k in 6:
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
	for q in 400:
		m._process(0.05)
	ok.append(["ikisi de yarım: yeni köyün kaydı sürer", Kayit.coz(S) != null and FileAccess.file_exists(S + ".bozuk")])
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
	l = M.liste()
	ok.append(["yeni kabile eski köyü geçmişe koyar", l[0].tur == "d" and str(l[0].ad) == "Deneme Köyü" and int(l[0].gun) == 64 and m.g.day == 0])
	m.ui.render_slots()
	ok.append(["liste pencerede", m.ui.slot_rows.get_child_count() == 3 + 2 + l.size()])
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
