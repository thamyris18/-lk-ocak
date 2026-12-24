## "İlk kışımız": birinci yılın gerçek anıları. Baharın ilk gününde bir kez kart olarak açılır (ui.show_ilkkis), sonra
## Kabile › Günlük'ten yeniden bakılır. Yalnız oyunun gerçekten yazdığı söylenir; yazılmayan satır çıkmaz.
## g.stats.ilk = {n0: başlangıç nüfusu, yk: {köylü no: yakacak}, f: {no: yiyecek}, ad: {no: ad}, olen: [adlar], sec: [başlık, seçim], son: kart}
const YIL := 20   # gün

static func basla(g) -> void:
	g.stats.ilk = {"n0": g.vil.size(), "yk": {}, "f": {}, "ad": {}, "olen": [], "sec": []}

static func acik(g) -> bool:
	return g.day < YIL and g.stats.has("ilk")

static func say(g, v: Dictionary, k: String, n: int) -> void:
	if not acik(g) or n <= 0:
		return
	var no := str(int(v.id))
	g.stats.ilk[k][no] = int(g.stats.ilk[k].get(no, 0)) + n
	g.stats.ilk.ad[no] = v.name

static func oldu(g, v: Dictionary) -> void:
	if acik(g):
		g.stats.ilk.olen.append(v.name)

## seçim metnindeki fiyat atılır: "Yiyecek ver, uğurla (10)" → "Yiyecek ver, uğurla"
static func secti(g, e, k: int) -> void:
	if acik(g) and e is Dictionary and e.get("o") is Array and k < e.o.size() and str(e.get("t", "")) != "":
		g.stats.ilk.sec = [str(e.t), str(e.o[k]).get_slice(" (", 0)]

static func _bir(o: Dictionary) -> Array:
	var iyi := ""
	for no in o:
		if iyi == "" or int(o[no]) > int(o[iyi]):
			iyi = no
	return [iyi, int(o[iyi])] if iyi != "" else []

## ilk baharın ilk günü: sayılar dondurulur
static func bahar(g) -> void:
	if g.day != YIL or not g.stats.has("ilk") or g.stats.ilk.has("son") or g.vil.is_empty():
		return
	g.stats.ilk.son = {"n": g.vil.size(), "yk": int(g.st.yk), "f": g.sofra(), "kim": g.vil.map(func(v): return int(v.id)), "gor": false}
	g.Oyku.yaz(g, "yil", "İlk kışı %d kişi atlattı." % g.vil.size())

static func var_mi(g) -> bool:
	return g.stats.has("ilk") and g.stats.ilk.has("son")

## kart satırları: [simge, metin]
static func satirlar(g) -> Array:
	var I: Dictionary = g.stats.ilk
	var out := []
	var y := _bir(I.yk)
	if not y.is_empty():
		out.append(["ik_yak", "Ateşi en çok %s besledi: %d yakacak hazırladı." % [g.ad_no(int(y[0]), str(I.ad[y[0]])), y[1]]])
	var f := _bir(I.f)
	if not f.is_empty():
		out.append(["ic_berry", "Sofraya en çok %s getirdi: %d yiyecek." % [g.ad_no(int(f[0]), str(I.ad[f[0]])), f[1]]])
	if I.olen.is_empty():
		out.append(["ic_happy", "Kimseyi kaybetmedik."])
	else:
		out.append(["b_grave", "Bahara çıkamayanlar: %s." % ", ".join(I.olen.slice(0, 4)) if I.olen.size() <= 4 else "Bahara çıkamayanlar: %s ve %d kişi daha." % [", ".join(I.olen.slice(0, 3)), I.olen.size() - 3]])
	if I.sec.size() == 2:
		out.append(["ik_hikaye", "Senin kararın · %s: “%s”" % [I.sec[0], I.sec[1]]])
	return out

static func ozet(g) -> String:
	var I: Dictionary = g.stats.ilk
	return "%d kişi başladık, bahara %d kişi çıktık." % [int(I.n0), int(I.son.n)]

## karttaki yüzler: kışı atlatanlardan hâlâ köyde olanlar
static func yuzler(g) -> Array:
	var kim: Array = g.stats.ilk.son.kim.map(func(q): return int(q))
	return g.vil.filter(func(v): return kim.has(int(v.id)))
