extends RefCounted
## Sınavlar: oturmuş köyün önüne ~15 günde bir gelen, 4–10 gün önceden duyurulan zor günler (Huzurlu'da yok).
## Her sınavın üç hazırlığı vardır, gereken sayı köyün boyuyla büyür. Tutmayan her hazırlığın kendi bedeli olur;
## üçü de tamamsa köy kayıpsız atlatır ve ödül alır. Büyük akın da (horde_at) aynı pencerede üç hazırlıkla görünür.
## Bütün işlevler `g` (Game) üstünde çalışır. Durum: g.sinav = {next, k, at, n: gelen, tam: eksiksiz atlatılan, son,
## ates: büyük akında yakılacak bina, hz: o akındaki eksik hazırlık, agir: salgının ölüm katı, agir_g: köyün toparlanacağı gün (doğum durur)}.

const AKIN_ONCE := 14 # büyük akın gs(bu) kadar gün kala listeye girer (kule ve silah yetişsin)
const UZAK := 10      # sınav en çok bu kadar gün önceden duyurulur (mevsim takvimi: kış, yaz ve sonbahar sınavı da sıraya girebilsin)
const NUFUS := 20     # sınavlar bu kadar kişi olunca başlar (Orta Taş Çağı ile)
const T := {
	"kis": {"n": "Zorlu kış", "i": "ic_snow", "sc": "g_buzul", "w": "Kuşlar erken göçtü, hayvanların kürkü kalın. Yaşlılar çok sert bir kış bekliyor.",
		"d": "Ayaz bastırdı, dere dondu. Bu kış ocak iki kat yakacak ister."},
	"kurak": {"n": "Büyük kuraklık", "i": "ic_drop", "sc": "g_kurak", "w": "Kar az yağdı, kaynaklar zayıf akıyor. Bu yaz büyük bir kuraklık bekleniyor.",
		"d": "Gökte tek bulut yok, dere ince bir çizgiye döndü. Kuraklık bütün yaz sürecek."},
	"salgin": {"n": "Salgın", "i": "b_healer", "sc": "salgin", "w": "Tüccarlar komşu köylerde bir hastalığın yayıldığını anlatıyor. Bize de uğrayacak.",
		"d": "Hastalık köye ulaştı. Öksürük geceleri kulübeden kulübeye dolaşıyor."},
	"fare": {"n": "Fare yılı", "i": "ic_berry", "sc": "cekirge", "w": "Kırlarda fareler çok üredi. Sonbaharda ambarlara inecekler.",
		"d": "Fareler sürüyle depolara indi. Gece boyunca kemirme sesi duyuluyor."},
	"akin": {"n": "Büyük akın", "i": "ik_yay", "sc": "", "w": "", "d": ""},
}
## kaybı yarıya indiren bedel: [mal, kişi başına, düğme yazısı]
const BEDEL := {
	"kis": ["w", 1.5, "Büyük ateşler yak: kayıp yarıya iner"],
	"kurak": ["f", 1.5, "Komşudan su taşıt: kayıp yarıya iner"],
	"salgin": ["f", 1.5, "Hastaları ayır ve iyi besle: kayıp yarıya iner"],
	"fare": ["w", 1.5, "Depoların tabanını yenile: kayıp yarıya iner"],
}

static func akin_once(g) -> int:
	return g.gs(AKIN_ONCE)

static func bos() -> Dictionary:
	return {"next": -1, "k": "", "at": 0, "n": 0, "tam": 0, "son": "", "ates": 0, "hz": -1, "agir": 0, "agir_g": -1}

static func yukle(d) -> Dictionary:
	var s := bos()
	if d is Dictionary:
		for a in ["next", "at", "n", "tam", "ates", "hz", "agir", "agir_g"]:
			s[a] = int(d.get(a, s[a]))
		s.k = str(d.get("k", ""))
		s.son = str(d.get("son", ""))
		if s.k != "" and (not T.has(s.k) or s.k == "akin"):
			s.k = ""
	return s

static func olur(g) -> bool:
	return g.diff > 0 and not (g.scen in ["kosu", "gunluk"]) and g.tut < 0

## sınavlar başladı mı (bir kez başlayınca köy küçülse de sürer)
static func acik(g) -> bool:
	return olur(g) and int(g.sinav.next) >= 0

## yaklaşan sınav: {k, at}; yoksa boş. Büyük akın akin_once() gün kala görünür.
static func simdi(g) -> Dictionary:
	if not olur(g):
		return {}
	var akin: bool = g.horde_at > g.day and g.horde_at - g.day <= akin_once(g)
	if g.sinav.k != "" and not (akin and g.horde_at < int(g.sinav.at)):
		return {"k": g.sinav.k, "at": int(g.sinav.at)}
	return {"k": "akin", "at": g.horde_at} if akin else {}

static func kalan(g, s: Dictionary) -> String:
	var n := int(s.at) - int(g.day)
	return "bugün" if n <= 0 else ("yarın" if n == 1 else "%d gün" % n)

# ---------------- hazırlıklar ----------------
## [ad, elimizdeki, gereken, tutmazsa ne olur, nereden yapılır ("insa:<sekme>" ya da "isci"), kısa öğüt]
static func isler(g, k: String) -> Array:
	var a := _isler(g, k)
	for r in a:
		r[2] = g.Zor.ister(g, int(r[2]))
	return a

static func _isler(g, k: String) -> Array:
	var p: int = g.vil.size()
	match k:
		"kis":
			var fc: Dictionary = g.forecast()
			return [
				["Yakacak", int(g.st.yk) + (int(g.st.w) * g.Odun.KAT if g.count("odunluk") > 0 else 0), ceili(g.Odun.gunluk(g, false) * g.SDAYS * 2.0), "Odun ve yakacağın üçte biri ıslanır", "isci", "Oduncu ekle. Depodaki odun iki kat yakacak sayılır."],
				["Kışlık yiyecek", g.yiyecek(), _kis_yiyecek(g, fc), "Yiyeceğin üçte biri donar", "isci", "Çiftçi, balıkçı ya da avcı ekle; sığmıyorsa depo kur."],
				["Kışlık giysi", int(g.st.get("kc", 0)), ceili(p * 0.8), "Giysisizler hastalanır", "isci", "Dikimevinde kışlık diktir."]]
		"kurak":
			return [
				["Su", int(g.st.wa), _yaz_suyu(g) * 5, "Suyun yarısı kurur", "insa:koy", "Sucu ekle. Çömlek ve depo su kabı sayılır."],
				["Kuyu", g.count("well"), 1 + p / 18, "Bulanık dere suyu hasta eder", "insa:koy", "Kuyu kaz."],
				["Sulanan tarla", _sulu(g), ceili(_tarla(g) * 0.4), "Susuz tarlaların yarısı kurur", "insa:koy", "Tarlaların yanına kuyu kaz ya da su kıyısına tarla aç."]]
		"salgin":
			return [
				["Şifacı kulübesi", g.count("healer"), ceili(p / 22.0), "Daha çok kişi hastalanır", "insa:zan", "Şifacı kulübesi kur."],
				["Şifalı ot", int(g.st.ot), ceili(p * 0.8), "Daha çok kişi hastalanır", "insa:zan", "Otçu ekle; yer yetmezse otçu kulübesi kur."],
				["Boş yatak", maxi(0, g.cap() - p), 2 + p / 15, "Kalabalık kulübelerde hastalık yayılır", "insa:koy", "Kulübe kur ya da uzun eve yükselt."]]
		"fare":
			var a := [["Çömlek", int(g.st.p), ceili(p / 4.0), "Açıktaki tahılı fareler yer", "isci", "Çömlekçi ekle."]]
			if g.tech.has("ambar"):
				a.append(["Ambar", g.count_lv("store", 2), 1 + p / 40, "Yer depolarına fare girer", "insa:koy", "Depoya dokunup ambara yükselt."])
			else:
				a.append(["Depo", g.count("store"), 1 + p / 9, "Üst üste yığılan yiyecek küflenir", "insa:koy", "Depo kur."])
			if g.tech.has("kopek"):
				a.append(["Köpek", g.dogs.size(), 1 + p / 35, "Fareleri kovalayan olmaz", "insa:yiy", "Her av kulübesi bir köpek yetiştirir."])
			else:
				a.append(["Kuru et", int(g.st.ke), p * 2, "Çiğ yiyecek kemirilir", "isci", "Kurutucu ekle: kuru et asılı durur."])
			return a
		"akin":
			var sv: int = g.fighters()
			var silahsiz := {}
			for e in g.Don.eksik(g):
				if e[1] == "wp" and not e[3] and e[0].wp == "":
					silahsiz[e[0].id] = true
			return [
				["Savaşçı", sv, maxi(4, ceili(p / 9.0)), "Daha çok akıncı gelir, bir bina yakarlar", "isci", "Avcı ekle (yer yoksa av kulübesi kur) ya da kuleye bekçi ver."],
				["Silahlı savaşçı", maxi(0, sv - silahsiz.size()), maxi(3, ceili(p / 11.0)), "Daha çok akıncı gelir, bir bina yakarlar", "isci", "Alet ustası ekle: silahı o yapar."],
				["Gözetleme kulesi", g.count("tower"), 1 + p / 35, "Daha çok akıncı gelir, bir bina yakarlar", "insa:sav", "Kule kur, okçu bekçiler oradan atar."]]
	return []

## yalnız kışın yiyeceği (bahar payı hariç), kış gelmeden önce de kış ortası gibi sayılır
static func _kis_yiyecek(g, fc: Dictionary) -> int:
	return ceili(float(fc.store_need) * 0.9)

static func _yaz_suyu(g) -> int:
	var c: int = g.vil.filter(func(v): return v.child).size()
	return ceili((g.vil.size() - c * 0.5) * 0.7 * g.DK * 1.4)

static func _tarla(g) -> int:
	return g.bld.filter(func(b): return b.k == "field" and b.done).size()

static func _sulu(g) -> int:
	return g.bld.filter(func(b): return b.k == "field" and b.done and b.wet).size()

static func tamam(r: Array) -> bool:
	return int(r[1]) >= int(r[2])

## tutmayan hazırlıkların sıra numaraları
static func eksik(g, k: String) -> Array:
	var a := isler(g, k)
	return range(a.size()).filter(func(q): return not tamam(a[q]))

## büyük akının boyu (reis hariç): hazır köyde az, her eksik hazırlıkta dörtte bir çok
static func akin_boyu(g) -> int:
	var n := clampf(3.0 + g.vil.size() / 12.0, 5.0, 15.0) + (2.0 if g.diff == 2 else 0.0)
	return mini(24, roundi(n * (1.0 + 0.25 * eksik(g, "akin").size())))

static func akin_basla(g) -> void:
	g.sinav.hz = eksik(g, "akin").size() if olur(g) else -1
	g.sinav.ates = maxi(0, int(g.sinav.hz))

## büyük akında akıncının vuruş katı: hazır köyün savaşçısı saf tutar, az yara alır (ölçüm: savaşa çıkan hazır köy saklanandan çok ölü veriyordu)
static func vurus(g) -> float:
	return 0.5 + 0.25 * int(g.sinav.hz) if g.horde_on and int(g.sinav.hz) >= 0 else 1.0

## hazır köyde üçte biri düşen büyük akın dağılır
static func bozgun(g) -> bool:
	return g.horde_on and int(g.sinav.hz) == 0 and g.raid_killed * 3 >= g.raid_on and not g.raiders.is_empty() and not g.raiders[0].leave

# ---------------- takvim ----------------
static func _mevsim(g, s: int, en_az: int) -> int:
	return g._season_start(s, g.day + en_az)

static func _gunu(g, k: String) -> int:
	match k:
		"kis":
			return _mevsim(g, 3, g.gs(7))
		"kurak":
			return _mevsim(g, 1, g.gs(7))
		"fare":
			return _mevsim(g, 2, g.gs(6)) + g.gs(2)
	return g.day + g.gs(9)

static func gun(g) -> void:
	if not olur(g):
		return
	var s: Dictionary = g.sinav
	if int(s.next) < 0:
		if g.age >= 1 and g.vil.size() >= NUFUS:
			s.next = g.day + g.gs(5)
		return
	if s.k == "":
		if g.day < int(s.next) or g.struggling():
			return
		var h := []
		for k in ["kis", "kurak", "salgin", "fare"]:
			if k == s.son or (k == "kurak" and g.count("field") == 0):
				continue
			var at := _gunu(g, k)
			if at - g.day <= UZAK and not (g.horde_at > 0 and absi(g.horde_at - at) < g.gs(4)):   # büyük akınla üst üste gelmesin
				h.append([k, at])
		if h.is_empty():
			return
		var sec: Array = h[randi() % h.size()]
		s.k = sec[0]
		s.at = sec[1]
		g.toast.emit("%s (%s kaldı): %s Hazırlık listesi sağ üstte." % [T[s.k].n, kalan(g, {"at": s.at}), T[s.k].w], true)
		return
	if g.day == int(s.at) - g.gs(3):
		var e := eksik(g, s.k)
		if not e.is_empty():
			var a := isler(g, s.k)
			g.toast.emit("%s %d gün sonra. Eksik: %s." % [T[s.k].n, g.gs(3), ", ".join(e.map(func(q): return "%s %d/%d" % [a[q][0].to_lower(), a[q][1], a[q][2]]))], true)
	if g.day >= int(s.at) and g.event == null:
		g.event = kart(g)
		g.last_event = g.day

# ---------------- sınav günü ----------------
static func kart(g) -> Dictionary:
	var s: Dictionary = g.sinav
	var k: String = s.k
	var a := isler(g, k)
	var ek := eksik(g, k)
	if k == "kis":
		g.set_weather("harsh", g.SDAYS)
	elif k == "kurak":
		g.set_weather("drought", g.SDAYS)
	s.k = ""
	s.son = k
	s.next = g.day + g.Zor.sinav_ara(g)
	s.n = int(s.n) + 1
	var e := {"id": "sinav", "sk": k, "ek": ek, "big": true, "sc": T[k].sc, "t": T[k].n}
	var y := []
	for q in a.size():
		y.append(("Hazır: %s." % a[q][0].to_lower()) if not ek.has(q) else ("Eksik: %s (%d/%d). %s." % [a[q][0].to_lower(), a[q][1], a[q][2], a[q][3]]))
	e.d = T[k].d + "\n" + "\n".join(y)
	if ek.size() > 0:
		e.d += "\nKöy %d gün toparlanamaz, bebek doğmaz." % (g.gs(4) * ek.size())
	if ek.is_empty():
		e.t += ": hazırdık"
		e.o = ["Ocak başında kutlayalım (keyif artar)", "Bundan ders çıkaralım (+%d bilgi)" % _bilgi(g)]
	else:
		e.cost = ceili(g.vil.size() * BEDEL[k][1])
		e.o = ["Göğüs gerelim", "%s (%d %s)" % [BEDEL[k][2], e.cost, "odun" if BEDEL[k][0] == "w" else "yiyecek"]]
	return e

static func _bilgi(g) -> int:
	return 3 + int(g.age)

## kaybın katı: ilk sınavlar yumuşak, sonrakiler sertleşir; zor durumdaki köyde yarım
static func sert(g) -> float:
	return clampf(0.5 + 0.1 * int(g.sinav.n), 0.6, 1.2) * g.Zor.sert(g)

static func coz(g, e: Dictionary, c: int) -> void:
	var k: String = e.sk
	var ek: Array = e.ek.map(func(q): return int(q))
	if ek.is_empty():
		var s: Dictionary = g.sinav
		s.tam = int(s.tam) + 1
		g.cult += 15.0 * (1 + int(g.age))
		g.Oyku.yaz(g, "zor", "%s: köy hazırdı, kayıpsız atlatıldı." % T[k].n)
		if c == 0:
			g.add_mood(8, 6)
			g.toast.emit("%s köyü yıkamadı. Ocak başında sabaha kadar şarkı söylendi." % T[k].n, false)
		else:
			g.gain_kp(_bilgi(g), "%s kayıpsız atlatıldı" % T[k].n.to_lower())
		if k == "salgin":
			_hasta(g, 0.04)
		return
	var f := sert(g)
	if c == 1:
		var r: String = BEDEL[k][0]
		var n := int(e.cost)
		if (g.sofra() if r == "f" else int(g.st.w)) < n:
			g.toast.emit("Bunun için yeterli malımız yok: göğüs germek kaldı.", true)
		else:
			if r == "f":
				g.sofra_al(n)
			else:
				g.st.w -= n
			f *= 0.5
	var o := []   # olanlar
	for q in ek:
		match k + str(q):
			"kis0":
				var a := _azalt(g, ["w", "yk"], 0.4 * f)
				o.append("%d odun ve yakacak ıslandı" % a)
			"kis1":
				o.append("%d yiyecek dondu" % _azalt(g, ["f", "et", "ke", "ta", "un"], 0.35 * f))
			"kis2":
				o.append("%d kişi hastalandı" % _hasta(g, 0.2 * f))
			"kurak0":
				o.append("%d su kurudu" % _azalt(g, ["wa"], 0.5 * f))
			"kurak1":
				o.append("%d kişi hastalandı" % _hasta(g, 0.18 * f))
			"kurak2":
				o.append("%d tarla kurudu" % _tarla_kur(g, 0.5 * f))
			"salgin0", "salgin1", "salgin2":
				o.append("%d kişi hastalandı" % _hasta(g, 0.14 * f))
			"fare0", "fare1", "fare2":
				o.append("%d yiyecek gitti" % _azalt(g, ["f", "et", "ta", "un"], 0.2 * f))
	if k == "salgin":   # üç satır yerine tek toplam
		o = ["%d kişi hasta" % g.vil.filter(func(v): return v.sick).size()]
		g.sinav.agir = maxi(1, roundi(ek.size() * 2 * (0.5 if c == 1 and f < sert(g) else 1.0)))
	else:
		g.sinav.agir = 0
	g.sinav.agir_g = g.day + g.gs(4) * ek.size()   # köy toparlanana kadar bebek doğmaz
	g.add_mood(-6 * ek.size(), 6)
	g.toast.emit("%s: %s." % [T[k].n, ", ".join(o)], true)
	g.Oyku.yaz(g, "zor", "%s: %s." % [T[k].n, ", ".join(o)])
	g.jobs_changed.emit()

## ağır salgın: köy toparlanana kadar hastalık eksik hazırlık başına daha öldürücü
static func olum(g) -> float:
	return 1.0 + int(g.sinav.agir) if g.day <= int(g.sinav.agir_g) else 1.0

## hazırlıksız köyde büyük akının yağmacıları her eksik hazırlık için bir binayı ateşe verir (köylüler söndürebilir)
static func yak(g, w: Dictionary) -> void:
	if int(g.sinav.ates) <= 0:
		return
	var en = null
	var ed := 64.0
	for b in g.bld:
		if b.done and b.k in ["hut", "store", "odunluk", "workshop", "tailor", "lodge", "healer", "otcu", "pottery", "firin"] and b.get("burn", 0.0) <= 0.0:
			var d: float = g.d2(b.i + 0.5, b.j + 0.5, w.x, w.y)
			if d < ed:
				ed = d
				en = b
	if en == null:
		return
	g.sinav.ates = int(g.sinav.ates) - 1
	en.burn = 20.0
	g.bburn.append(en)
	g.say("Akıncılar ateş verdi: %s yanıyor! Söndürün!" % g.bname(en), true, en.i + 0.5, en.j + 0.5)

static func _azalt(g, rs: Array, o: float) -> int:
	var t := 0
	for r in rs:
		var n := floori(int(g.st.get(r, 0)) * minf(o, 0.6))
		g.st[r] = int(g.st.get(r, 0)) - n
		t += n
	return t

static func _hasta(g, o: float) -> int:
	var a: Array = g.vil.filter(func(v): return not v.sick and int(v.get("bag", -1)) < g.day)
	a.shuffle()
	var n := mini(a.size(), ceili(g.vil.size() * o))
	for q in n:
		a[q].sick = 1
		a[q].sick_d = 0
		g.vlog(a[q], "Zor günlerde hastalandı.")
	return n

static func _tarla_kur(g, o: float) -> int:
	var a: Array = g.bld.filter(func(b): return b.k == "field" and b.done and not b.wet and b.stage != "empty")
	a.shuffle()
	var n := ceili(a.size() * minf(o, 0.8))
	for q in n:
		var b: Dictionary = a[q]
		b.stage = "empty"
		b.g = 0.0
		for v in g.vil:   # kuruyan tarladan hasat alınmasın
			if v.job != null and v.job.type == "farm" and is_same(v.job.b, b):
				g.release(v)
				v.job = null
	return n
