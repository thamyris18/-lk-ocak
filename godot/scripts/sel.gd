## Bahar taşkını: bol karlı kıştan sonra akarsu kabarır, kıyısındaki alçak yerler iki gün su altında kalır.
## Kış bitmeden HABER gün önce duyurulur; "set" (toprak bent) çevresindeki yeri kuru tutar. Çekilen su kara çamur bırakır: orada tarla daha verimlidir.
## g.sel = {at: başladığı gün, k: [kareler], z: zarar yazıldı}; boşsa bu yıl taşkın yok. Bütün işlevler `g` (Game) üstünde çalışır.
const HABER := 4          # bu kadar gün önceden duyurulur
const SURE := 2.0         # gün
const YARICAP := 3.6      # setin koruduğu yer (kare)
const EN_COK := 46.0      # köyden bu kadar uzağa bakılır
const VERIM := 1.25
const CAMUR := 20         # toprağın verimli kaldığı gün

static func bos() -> Dictionary:
	return {}

static func yukle(d) -> Dictionary:
	if not (d is Dictionary) or not d.has("at"):
		return {}
	return {"at": int(d.at), "z": bool(d.get("z", false)), "k": d.get("k", []).map(func(q): return int(q))}

static func olur(g) -> bool:
	return not (g.scen in ["kosu", "gunluk"]) and g.tut < 0 and g.day >= g.SDAYS * 4 - 3

## alçak kıyının eni kareden kareye değişir (1,4–3,4)
static func _en(i: int, j: int) -> float:
	return 2.4 + sin(i * 0.47 + j * 0.31) * 0.6 + sin(i * 0.19 - j * 0.38) * 0.4

static func setler(g) -> Array:
	return g.bld.filter(func(b): return b.k == "set" and b.done)

static func korunur(ss: Array, i: int, j: int) -> bool:
	for s in ss:
		if (s.i - i) * (s.i - i) + (s.j - j) * (s.j - j) <= YARICAP * YARICAP:
			return true
	return false

## su altında kalacak kareler {sıra: true}; setsiz = true iken setler sayılmaz (inşa ederken gösterilir)
static func bolge(g, setsiz := false) -> Dictionary:
	var out := {}
	var f: Dictionary = g.fire()
	var ss: Array = [] if setsiz else setler(g)
	var N: int = g.N
	for j in range(maxi(0, int(f.j - EN_COK)), mini(N, int(f.j + EN_COK))):
		for i in range(maxi(0, int(f.i - EN_COK)), mini(N, int(f.i + EN_COK))):
			if not g.tiles[j * N + i].get("rv", false):
				continue
			for b in range(-3, 4):
				for a in range(-3, 4):
					var x := i + a
					var y := j + b
					if x < 0 or y < 0 or x >= N or y >= N or out.has(y * N + x):
						continue
					var t: Dictionary = g.tiles[y * N + x]
					if t.t == "w" or t.get("hl", false):
						continue
					var e := _en(x, y)
					if a * a + b * b <= e * e and not korunur(ss, x, y):
						out[y * N + x] = true
	return out

## bölgede kalan yapılar (kendisi suya dayananlar hariç)
static func yapilar(g, k: Dictionary) -> Array:
	return g.bld.filter(func(b): return b.done and k.has(b.j * g.N + b.i) and not b.k in ["fire", "road", "grave", "set", "kopru", "iskele", "sepet", "fish", "bahce", "well", "trap"] and not g.WALLS.has(b.k) and not g.Sus.sus_mu(b.k))

## yaklaşan taşkına kalan gün; yoksa -1
static func kalan(g) -> int:
	return int(g.sel.at) - g.day if not g.sel.is_empty() and int(g.sel.at) > g.day else -1

## suyun boyu 0..1
static func seviye(g) -> float:
	if g.sel.is_empty():
		return 0.0
	var x: float = g.t / g.DAY - float(g.sel.at)
	if x <= 0.0 or x >= SURE:
		return 0.0
	return smoothstep(0.0, 0.35, x) * (1.0 - smoothstep(SURE - 0.6, SURE, x))

## o kare şimdi su altında mı
static func suda(g, i: int, j: int) -> bool:
	return g.sel_k.has(j * g.N + i) and seviye(g) > 0.45

## taşkının bıraktığı kara toprak
static func verimli(g, i: int, j: int) -> bool:
	return g.sel_k.has(j * g.N + i) and g.day >= int(g.sel.at) + 1 and g.day - int(g.sel.at) < CAMUR

static func kur(g) -> void:      # kareleri hızlı aramaya hazırla (yükleyince ve başlayınca)
	g.sel_k = {}
	for q in g.sel.get("k", []):
		g.sel_k[q] = true
	g.sel_ver += 1

static func gun(g) -> void:
	var yd: int = g.day % (g.SDAYS * 4)
	if not g.sel.is_empty() and g.day > int(g.sel.at) and yd == g.SDAYS * 4 - 5:
		g.sel = {}
		kur(g)
	if g.sel.is_empty():
		if yd != g.SDAYS * 4 - 3 or not olur(g):
			return
		var o: float = [0.3, 0.5, 0.65][g.diff]
		if randf() >= o:
			return
		var k := bolge(g)
		if k.is_empty():
			return
		g.sel = {"at": g.day + HABER, "z": false, "k": []}
		var n := yapilar(g, k).size()
		g.toast.emit("Dağlarda kar çok: akarsu %d gün sonra taşacak. %s" % [HABER, "Kıyıdaki %d yapı su altında kalır; İnşa › Savunma'dan set kur." % n if n > 0 else "Kıyıda yapımız yok, köy güvende."], n > 0)
		return
	var kl := kalan(g)
	if kl == 1:
		var n := yapilar(g, bolge(g)).size()
		if n > 0:
			g.toast.emit("Akarsu yarın taşıyor! Setsiz kalan %d yapı var." % n, true)
	elif kl < 0 and g.sel.k.is_empty():
		_tas(g)

static func _tas(g) -> void:
	var tum := yapilar(g, bolge(g, true)).size()
	g.sel.k = bolge(g).keys()
	kur(g)
	g.sel.kr = tum - yapilar(g, g.sel_k).size()    # setlerin kuru tuttuğu yapı sayısı
	g._wdirty = true
	g.toast.emit("Akarsu taştı! Kıyılar iki gün su altında.", true)

## yarım saniyede bir (Game yangın adımıyla birlikte): su yükselince zarar bir kez yazılır, çekilince yollar düzelir
static func tik(g) -> void:
	if g.sel.is_empty() or g.sel_k.is_empty():
		return
	if not g.sel.z and seviye(g) > 0.9:
		g.sel.z = true
		_zarar(g)
	var x: float = g.t / g.DAY - float(g.sel.at)
	if x > SURE and g.sel.has("kr"):
		g.sel.erase("kr")
		g._wdirty = true
		g.toast.emit("Sular çekildi. Kıyıda kara çamur kaldı: buradaki tarlalar bu yıl daha çok verir.", false)

static func _zarar(g) -> void:
	var ys := yapilar(g, g.sel_k)
	var ekin := 0
	var depo := 0
	var ev := 0
	var oteki := 0
	for b in ys:
		if b.k == "field":
			b.fl = g.day
			b.fert = maxf(b.fert, VERIM)
			if b.stage != "empty":
				b.stage = "empty"
				b.g = 0.0
				ekin += 1
				for v in g.vil:
					if v.job != null and v.job.type == "farm" and v.job.b == b:
						g.release(v)
						v.job = null
		elif b.k == "store":
			depo += 1
		elif b.k in ["hut", "longhouse"]:
			ev += 1
		else:
			oteki += 1
	var o := []
	if ekin > 0:
		o.append("%d parselin ekini gitti" % ekin)
	if depo > 0:
		var n := 0
		for r in ["f", "ta", "un"]:
			var q := floori(int(g.st.get(r, 0)) * minf(0.3, 0.08 * depo))
			g.st[r] = int(g.st.get(r, 0)) - q
			n += q
		o.append("%d yiyecek ıslandı" % n)
	if ev > 0:
		g.add_mood(-mini(8, 2 + ev), 4)
		o.append("%d evin içi su doldu" % ev)
	if ev + depo + oteki > 0:
		var w := mini(int(g.st.w), (ev + depo + oteki) * 3)
		g.st.w -= w
		if w > 0:
			o.append("onarıma %d odun gitti" % w)
	if not o.is_empty():
		var m := "Taşkın: %s." % ", ".join(o)
		g.toast.emit(m, true)
		g.Oyku.yaz(g, "zor", m)
	elif int(g.sel.get("kr", 0)) > 0:
		g.add_mood(4, 4)
		g.gain_kp(2, "setler taşkını tuttu")
		g.toast.emit("Setler tuttu! %d yapı kuru kaldı." % int(g.sel.kr), false)
		g.Oyku.yaz(g, "zor", "Akarsu taştı, setler köyü kuru tuttu.")
	g.jobs_changed.emit()

## kart yazısı
static func ozet(g, b: Dictionary) -> String:
	var n: int = bolge(g, true).keys().filter(func(q): return korunur([b], q % g.N, q / g.N)).size()
	return "Çevresinde üç kareyi taşkından korur%s" % (" (%d alçak kare)" % n if n > 0 else ": ama burası zaten yüksek, akarsuya yakın kur")
