## Uzak sefer: oyuncu yeri ve yola çıkacakları seçer; yolda bir iki kez haber gelir, karar ister; dönüşte sonuç kartı açılır.
## g.exped = {m: köylüler (vser), ret: dönüş günü, y: yer, ol: [kart günleri], gd: görülen kartlar, rs: tehlike eki, yk: yük katı, ks: yolda katılan, hd: hediyeler}.
## Eski kayıttaki sefer (yalnız m, ret, hunt) "yaban" sayılır. Bütün işlevler `g` (Game) üstünde çalışır.
const EN_COK := 5

## n ad, i resim, g gün (45 saniyelik; gunu() çevirir), az kişi başı azık, rs tehlike katı, age en erken çağ, h ne getirir (ağırlık)
const YER := {
	"yaban": {"n": "Bilinmeyen diyar", "i": "ik_sefer", "g": 4, "az": 6, "rs": 1.0, "d": "Kimsenin gitmediği topraklar. Yeni yerler, yeni insanlar, yeni bilgiler.", "h": {"bilgi": 28, "yer": 30, "gocmen": 22, "ganimet": 20}},
	"kuzey": {"n": "Buzlu kuzey", "i": "ic_snow", "g": 5, "az": 8, "rs": 1.6, "d": "Büyük sürülerin yurdu. Bol deri, kemik ve kuru et getirir ama tehlikelidir.", "h": {"av": 85, "bilgi": 15}},
	"dag": {"n": "Dağların ardı", "i": "ik_cu", "g": 4, "az": 6, "rs": 1.2, "age": 1, "d": "Çakmaktaşı, bakır, sonraları kalay. Yol dik, taş ağır.", "h": {"maden": 82, "bilgi": 10, "yer": 8}},
	"guney": {"n": "Sıcak güney", "i": "ic_wheat", "g": 5, "az": 8, "rs": 0.7, "age": 1, "d": "Tohum, şifalı ot ve bal. Yolu uzun ama güvenli.", "h": {"ot": 75, "gocmen": 15, "bilgi": 10}},
	"deniz": {"n": "Büyük su", "i": "ik_tz", "g": 6, "az": 10, "rs": 1.1, "age": 2, "d": "Tuz ve deniz kabuğu. Dönenlerin anlattıkları kültürü büyütür.", "h": {"deniz": 85, "bilgi": 15}},
}

## yoldaki kararlar. y: hangi yerlerde çıkar (boş = hepsi); seçenek: gun, rs, yk (yük katına ek), kp, cult, mood, ks (katılan kişi), st (dönüşte gelecek mal)
const KART := {
	"yarik": {"y": ["dag", "kuzey"], "t": "Kar köprüsü", "sc": "s_buz", "d": "Önlerine derin bir yarık çıktı, üstünde yalnız ince bir kar köprüsü var. {a} \"Tek tek geçersek tutar\" diyor.", "o": [
		{"o": "Tek tek geçsinler", "rs": 9, "yk": 0.3, "s": "Köprü tuttu, yolun kısasından gittiler."},
		{"o": "Çevresinden dolansınlar (+1 gün)", "gun": 1, "rs": -4, "s": "Yarığın çevresinden dolanıyorlar."}]},
	"yarali": {"y": [], "t": "Yolda bir yabancı", "sc": "h_yarali", "d": "{a} çalıların arasında ayağı kırık bir yabancı buldu. Günlerdir aç, dilini kimse bilmiyor.", "o": [
		{"o": "Sırtlayıp getirsinler (+1 gün)", "gun": 1, "ks": 1, "s": "Yabancıyı sırtlayıp yola devam ettiler."},
		{"o": "Yiyecek bırakıp geçsinler", "cult": 6, "s": "Yanına yiyecek ve su bırakıp yola devam ettiler."}]},
	"izler": {"y": ["kuzey", "yaban"], "t": "Büyük izler", "sc": "av", "d": "Karda kulübe kapısı kadar ayak izleri var. {a} yakında bir mamut sürüsü olduğundan emin.", "o": [
		{"o": "Peşine düşsünler", "rs": 11, "yk": 0.5, "s": "İzlerin peşine düştüler."},
		{"o": "Uzağından geçsinler", "rs": -5, "s": "Rüzgârı arkalarına alıp uzaktan geçtiler."}]},
	"ates": {"y": [], "t": "Uzakta bir ateş", "sc": "sefer_ates", "d": "Gece karşı yamaçta bir ateş gördüler. Başında oturanlar şarkı söylüyor. {a} yanlarına gitmek istiyor.", "o": [
		{"o": "Ateşlerine otursunlar", "rs": 4, "kp": 2, "s": "Yabancıların ateşinde yeni şeyler öğrendiler."},
		{"o": "Sessizce geçsinler", "rs": -4, "s": "Ateşi söndürüp karanlıkta sessizce geçtiler."}]},
	"irmak": {"y": ["guney", "deniz"], "t": "Geniş ırmak", "sc": "s_dere", "d": "Önlerini geniş, hızlı bir ırmak kesti. Geçit yok, karşı kıyı güçlükle görünüyor.", "o": [
		{"o": "Sal yapsınlar (+1 gün)", "gun": 1, "rs": -4, "s": "Kütükleri bağlayıp karşıya geçtiler."},
		{"o": "Yüzerek geçsinler", "rs": 9, "kp": 1, "s": "Suya girdiler, hepsi karşıya çıktı."}]},
	"magara": {"y": ["dag", "yaban"], "t": "Resimli mağara", "sc": "x_ruya", "d": "Fırtınadan kaçarken duvarları el izleriyle dolu bir mağaraya girdiler. İzlerin en eskisi atalarımızdan yaşlı.", "o": [
		{"o": "Kendi ellerini de bassınlar", "cult": 14, "s": "Duvara kabilemizin el izlerini bıraktılar."},
		{"o": "Resimleri iyice öğrensinler", "kp": 2, "s": "Duvardaki av resimlerini akıllarına yazdılar."}]},
	"arilar": {"y": ["guney"], "t": "Arı vadisi", "sc": "x_bal", "d": "Kayalıkların yüzü kovan dolu, bal aşağı damlıyor. {a} şimdiden ot topluyor, duman yapacak.", "o": [
		{"o": "Balı alsınlar", "rs": 6, "st": {"bl": 8}, "s": "Duman işe yaradı, kaplar balla doldu."},
		{"o": "Çevredeki otları toplasınlar", "st": {"ot": 5}, "s": "Arılara dokunmadan şifalı ot topladılar."}]},
	"kabuk": {"y": ["deniz"], "t": "Çekilen su", "sc": "sefer_kiyi", "d": "Büyük su bir anda geri çekildi, kumda parıldayan kabuklar kaldı. {a} suyun neden gittiğini soruyor.", "o": [
		{"o": "Koşup kabukları toplasınlar", "rs": 9, "cult": 18, "s": "Su dönmeden kucak dolusu kabuk topladılar."},
		{"o": "Yüksekten seyretsinler", "cult": 8, "kp": 1, "s": "Tepeye çıktılar; az sonra su dağ gibi geri geldi."}]},
	"tartisma": {"y": [], "t": "Yorgun yolcular", "sc": "kavga", "d": "Ayaklar yara içinde. {a} \"Yeter, dönelim\" diyor, ötekiler yolun sonunu görmek istiyor.", "o": [
		{"o": "Sonuna kadar gitsinler", "yk": 0.25, "rs": 3, "s": "Bir gece dinlenip yola devam ettiler."},
		{"o": "Bulduklarıyla dönsünler (az yük, az tehlike)", "gun": -1, "yk": -0.3, "rs": -5, "s": "Erken dönmeye karar verdiler."}]},
	"firtina": {"y": [], "t": "Dinmeyen fırtına", "sc": "g_buzul", "d": "Fırtına bastırdı, göz gözü görmüyor. Azığın yarısı ıslandı. {a} bir kaya kovuğu buldu.", "o": [
		{"o": "Fırtına dinene dek beklesinler (+1 gün)", "gun": 1, "rs": -3, "s": "Kovukta fırtınanın dinmesini bekliyorlar."},
		{"o": "Durmadan yürüsünler", "rs": 8, "yk": 0.15, "s": "Fırtınanın içinden yürüdüler."}]},
}

static func acik(g, y: String) -> bool:
	return g.age >= int(YER[y].get("age", 0))

## yolculuk kaç gün sürer
static func gunu(g, y: String) -> int:
	return g.gs(YER[y].g)

static func azik(y: String, n: int) -> int:
	return int(YER[y].az) * n

## yola çıkabilecekler: önce boştakiler ve temel işler
static func adaylar(g) -> Array:
	var on := ["", "gather", "wood", "stone", "water", "hunt"]
	var c: Array = g.adults().filter(func(v): return not v.sick and v.age < 60 and str(v.get("cr", "")) == "")
	c.sort_custom(func(a, b):
		var x: int = on.find(a.role) if on.has(a.role) else 9
		var y: int = on.find(b.role) if on.has(b.role) else 9
		return x < y if x != y else int(a.id) < int(b.id))
	return c

static func neden(g, n: int, y := "yaban") -> String:
	if g.exped != null:
		return "bir sefer zaten yolda"
	if not acik(g, y):
		return "%s gerek" % g.AGES[int(YER[y].age)]
	if g.sofra() < azik(y, n):
		return "%d yiyecek gerek" % azik(y, n)
	if g.adults().filter(func(v): return not v.sick).size() < n + 2:
		return "köyde en az 2 kişi kalmalı"
	if g.hostile_active():
		return "önce tehlike geçsin"
	return "ok"

## yolda ölüm ya da yara çıkma olasılığı (yüzde): avcının gözü yolu açar, kalabalık daha güvenlidir
static func tehlike(g, y: String, m: Array) -> int:
	var av := 0.0
	for v in m:
		av += g.lvl(v, "hunt") + (2.0 if v.role == "hunt" else 0.0)
	return clampi(roundi((17.0 * float(YER[y].rs) - minf(12.0, av * 1.6) - (m.size() - 2) * 1.5) * [0.6, 1.0, 1.3][g.diff]), 3, 45)

static func tehlike_ad(p: int) -> String:
	return "az" if p < 10 else ("orta" if p < 20 else "yüksek")

static func basla(g, y: String, kim: Array) -> String:
	var m := []
	for v in g.vil:
		if kim.has(int(v.id)) and not v.child and not v.sick:
			m.append(v)
	if m.size() < 2:
		return "en az 2 kişi gerek"
	var w := neden(g, m.size(), y)
	if w != "ok":
		return w
	var rs := tehlike(g, y, m)
	var av: bool = m.any(func(v): return v.role == "hunt")
	var kay := []
	for v in m:
		g.release(v)
		if v.role != "":
			g.want[v.role] = maxi(0, int(g.want.get(v.role, 0)) - 1)
		v.role = ""
		v.job = null
		v.carry = null
		g.vlog(v, "%s yolculuğuna çıktı." % YER[y].n)
		kay.append(g.vser(v))
		g.vil.erase(v)
	g.sofra_al(azik(y, m.size()))
	var d := gunu(g, y)
	g.exped = {"m": kay, "ret": g.day + d, "hunt": av, "y": y, "ol": [g.day + g.gs(1 + randi() % 2)] + ([g.day + g.gs(3)] if YER[y].g >= 5 else []), "gd": [], "rs": rs, "yk": 0.6 + 0.2 * m.size(), "ks": 0, "hd": {}}
	_yuru(g, false)
	g.assign_roles()
	g.jobs_changed.emit()
	g.toast.emit("%d kişi yola çıktı: %s. %d gün sonra dönecekler." % [m.size(), YER[y].n, d], false)
	return "ok"

## görsel: yolcular köyden uzaklaşır ya da uzaktan gelir (kervan çizimiyle)
static func _yuru(g, don: bool) -> void:
	var f: Dictionary = g.fire()
	for q in 10:
		var a := randf() * TAU
		var i: int = f.i + roundi(cos(a) * 22)
		var j: int = f.j + roundi(sin(a) * 22)
		if not g.inb(i, j) or not g.walk(i, j):
			continue
		var p = g.astar(i, j, f.i + 1, f.j + 1, 0, false, false) if don else g.astar(f.i + 1, f.j + 1, i, j, 0, false, false)
		if p != null and not p.is_empty() and p.size() < 90 and g.caravans.size() < 4:
			var s := Vector2(i, j) if don else Vector2(f.i + 1, f.j + 1)
			g.caravans.append({"x": s.x + 0.5, "y": s.y + 0.5, "path": p, "face": 1, "an": 0.0, "wait": 0.0, "col": "e8a33c"})
			return

# ---------------- yolda ----------------
static func sira(g) -> bool:
	if g.exped == null or not g.exped.has("ol") or g.exped.ol.is_empty():
		return false
	return g.day >= int(g.exped.ol[0]) and g.day < int(g.exped.ret) and not g.hostile_active()

static func _yer(g) -> Dictionary:
	return YER[str(g.exped.get("y", "yaban"))]

static func kart(g) -> Dictionary:
	var x: Dictionary = g.exped
	x.ol.remove_at(0)
	var c := KART.keys().filter(func(k): return not x.gd.has(k) and (KART[k].y.is_empty() or KART[k].y.has(x.y)) and not (k == "tartisma" and x.gd.is_empty()))
	# o yere özgü kart önce gelir
	var oz := c.filter(func(k): return not KART[k].y.is_empty())
	var k: String = (oz if not oz.is_empty() and randf() < 0.65 else c).pick_random()
	return kart_yap(g, k)

static func kart_yap(g, k: String) -> Dictionary:
	var K: Dictionary = KART[k]
	g.exped.gd.append(k)
	return {"id": "sefer_k", "k": k, "sc": K.sc, "alt": "%s · yoldan haber" % _yer(g).n, "t": K.t, "d": K.d.format({"a": g.exped.m[randi() % g.exped.m.size()].name}), "o": K.o.map(func(o): return o.o)}

static func sec(g, e: Dictionary, n: int) -> void:
	if g.exped == null or not KART.has(str(e.get("k", ""))):
		return
	var x: Dictionary = g.exped
	var o: Dictionary = KART[e.k].o[clampi(n, 0, 1)]
	x.ret = maxi(g.day + 1, int(x.ret) + int(o.get("gun", 0)))
	x.rs = int(x.get("rs", 16)) + int(o.get("rs", 0))
	x.yk = maxf(0.4, float(x.get("yk", 1.0)) + float(o.get("yk", 0.0)))
	x.ks = int(x.get("ks", 0)) + int(o.get("ks", 0))
	for r in o.get("st", {}):
		x.hd[r] = int(x.hd.get(r, 0)) + int(o.st[r])
	if o.has("kp"):
		g.gain_kp(int(o.kp), "uzak sefer")
	g.cult += float(o.get("cult", 0))
	g.toast.emit(o.s + " %d gün sonra dönerler." % maxi(1, int(x.ret) - g.day), false)

# ---------------- dönüş ----------------
static func don(g) -> void:
	var x: Dictionary = g.exped
	g.exped = null
	var y: String = str(x.get("y", "yaban"))
	var k: float = float(x.get("yk", 1.0))
	var f: Dictionary = g.fire()
	var geri: Array = []
	for q in x.m:
		var v: Dictionary = g.vload(q)
		v.x = f.i + 0.5 + (randf() - 0.5) * 3
		v.y = f.j + 1.5 + randf()
		v.path = []
		v.job = null
		geri.append(v)
	var kotu: bool = randi() % 100 < int(x.get("rs", 8 if x.get("hunt", false) else 16))
	if kotu:
		k *= 0.5
	var msg := []
	var kazan := {}
	match _cek(YER[y].h):
		"bilgi":
			var n := roundi((4 + randi() % 4 + g.age * 2) * maxf(1.0, k))
			g.gain_kp(n, "uzak sefer")
			msg.append("Uzak bir kabilenin ateşinde yeni şeyler öğrendiler (+%d bilgi)." % n)
		"ganimet":
			kazan = {"ke": _n(20, 40, k), "h": _n(3, 6, k), "fl": _n(1, 3, k)}
		"av":
			kazan = {"ke": _n(24, 44, k), "h": _n(6, 11, k), "b": _n(6, 10, k)}
		"maden":
			kazan = {"cu": _n(2, 4, k) if g.age >= 2 else _n(1, 2, k), "fl": _n(3, 6, k)}
			if g.age >= 3:
				kazan.sn = _n(1, 3, k)
		"ot":
			kazan = {"ot": _n(6, 11, k), "bl": _n(3, 7, k)}
			var ek: String = g.EKIN.keys().pick_random()
			var tn := _n(4, 8, k)
			g.add_seed(ek, tn, "sefer")
			msg.append("%d avuç %s getirdiler." % [tn, g.RESN.get("to_" + ek, "tohum")])
		"deniz":
			kazan = {"tz": _n(6, 12, k)}
			var c := _n(18, 30, k)
			g.cult += c
			g.add_mood(4, 4)
			msg.append("Herkese deniz kabuğu dağıttılar (+%d kültür)." % c)
		"gocmen":
			x.ks = int(x.get("ks", 0)) + 1 + randi() % 2
		"yer":
			msg.append(_yer_bul(g))
	for r in x.get("hd", {}):
		kazan[r] = int(kazan.get(r, 0)) + int(x.hd[r])
	if not kazan.is_empty():
		var l := []
		for r in kazan:
			g.st[r] = int(g.st.get(r, 0)) + int(kazan[r])
			l.append("%d %s" % [kazan[r], g.RESN[r]])
		msg.append("Sırtlarında %s var." % ", ".join(l))
	for q in int(x.get("ks", 0)):
		var nv: Dictionary = g.Kisi.gelen(g, f.i + 0.5 + (randf() - 0.5) * 3, f.j + 1.8)
		g.vlog(nv, "Uzak seferden gelenlerle kabileye katıldı.")
	if int(x.get("ks", 0)) > 0:
		g.stats.imm = int(g.stats.get("imm", 0)) + int(x.ks)
		msg.append("Yolda tanıştıkları %d kişi de onlarla geldi." % int(x.ks))
	if kotu:
		msg.append(_kaza(g, geri))
	if msg.is_empty():
		msg.append("Uzak diyarları gezip sağ salim döndüler.")
	var m := " ".join(msg)
	for v in geri:
		g.xp_add(v, "hunt", 2)
		g.xp_add(v, "gather", 2)
		g.vlog(v, "%s yolculuğundan döndü." % YER[y].n)
	g.stats.exped = int(g.stats.get("exped", 0)) + 1
	g.Oyku.yaz(g, "olay", "%s seferi döndü. %s" % [YER[y].n, m])
	_yuru(g, true)
	g.assign_roles()
	g.jobs_changed.emit()
	if g.event == null and x.has("y") and not geri.is_empty():
		g.event = {"id": "sefer_d", "sc": "sefer_don", "alt": YER[y].n, "t": "Yolcular döndü", "d": m, "o": ["Hoş geldiniz!"]}
	else:
		g.toast.emit("Sefer döndü. " + m, kotu)

static func _n(a: int, b: int, k: float) -> int:
	return maxi(1, roundi((a + randi() % (b - a + 1)) * k))

static func _cek(h: Dictionary) -> String:
	var tot := 0
	for k in h:
		tot += int(h[k])
	var r := randi() % tot
	for k in h:
		r -= int(h[k])
		if r < 0:
			return k
	return h.keys()[0]

static func _yer_bul(g) -> String:
	var hid: Array = g.specs.filter(func(sp): return not sp.found)
	var hkom: Array = g.tribes.filter(func(tb): return not tb.found)
	if not hkom.is_empty() and (hid.is_empty() or randf() < 0.5):
		var tb: Dictionary = hkom.pick_random()
		g.reveal(tb.i + 0.5, tb.j + 0.5, 6)
		return "Uzakta duman gördüler: %s kabilesinin köyünü haritaya işlediler." % tb.n
	if hid.is_empty():
		g.gain_kp(4, "uzak sefer")
		return "Gezdikleri yerleri bir bir anlattılar (+4 bilgi)."
	var sp: Dictionary = hid.pick_random()
	g.reveal(sp.i + 0.5, sp.j + 0.5, 6)
	return "Yeni bir yer buldular, haritaya işlediler: %s." % g.SPECS[sp.spk].n.to_lower()

static func _kaza(g, geri: Array) -> String:
	if randf() < [0.0, 0.35, 0.45][g.diff] and geri.size() > 1:   # Huzurlu'da yolda kimse ölmez
		var o: Dictionary = geri.pick_random()
		geri.erase(o)
		g.vil.erase(o)
		g.forget(str(o.get("id", 0)))
		g.stats.deaths = int(g.stats.get("deaths", 0)) + 1
		if not g.stats.has("dc"):
			g.stats.dc = {}
		g.stats.dc.sefer = int(g.stats.dc.get("sefer", 0)) + 1
		g.add_mood(-5, 3)
		return "Yolda bir ayıyla karşılaştılar; %s geri dönemedi." % o.name
	for v in geri:
		v.hp = mini(v.hp, 45)
	return "Dönüşte kurtlar yolu kesti: yükün yarısı kaldı, hepsi yaralı."

static func satir(g) -> String:
	if g.exped == null:
		return "Uzak diyarlara sefer yolla: yeri ve gidecekleri sen seçersin, yolda haber gelir."
	return "%s seferi yolda: %s. %d gün sonra dönecek." % [_yer(g).n, ", ".join(g.exped.m.map(func(v): return v.name)), maxi(0, int(g.exped.ret) - g.day)]

static func yukle(d):
	if not (d is Dictionary):
		return null
	d.ret = int(d.ret)
	if d.has("ol"):
		d.ol = d.ol.map(func(q): return int(q))
		d.rs = int(d.rs)
		d.ks = int(d.ks)
		if not YER.has(str(d.get("y", ""))):
			d.y = "yaban"
	return d
