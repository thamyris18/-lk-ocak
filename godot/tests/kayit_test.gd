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
