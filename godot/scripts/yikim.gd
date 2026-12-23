extends RefCounted
## Yıkma, duvar güçlendirme ve tarla küçültme. Bütün işlevler `g` (Game) üstünde çalışır.
## Bitmiş yapı "yıkılacak" diye işaretlenir (b.yk), köylü gelip söker (iş "build", ilerleme b.ykp); malzemenin yarısı yerde
## yığın kalır, oradan taşınır. Sökülene dek vazgeçilir, yapı da çalışmayı sürdürür. Kurulmamış yapı hemen iptal olur.
## Güçlendirme: duvar yerinde kalır (b.dg yeni tür, ilerleme b.dgp); köylü bitirince türü değişir.

const SOK := 0.4          # sökme emeği, kurma emeğine göre
const DUR := 40           # sökülen odun ve taş yerde kaç gün kalır (çürümez, depo dolu diye yok olmasın)
const YAKIN := 6.0        # bu kadar yakındaki (kare uzaklık) yıkıntı tek yığında toplanır
## alan seçerken süzgeç düğmeleri ("geri": işaretlenmişleri kurtarır)
const SUZ := {"hepsi": "Hepsi", "duvar": "Çit, duvar", "yol": "Patika", "bina": "Binalar", "tarla": "Tarla", "geri": "İşaretli"}

static func isaretli(b: Dictionary) -> bool:
	return b.get("yk", false)

static func emek(g, b: Dictionary) -> float:
	return maxf(0.5, g.work_of(b) * SOK)

## yapının tamamı: tarlada bütün parseller
static func parcalar(g, b: Dictionary) -> Array:
	return g.field_group(b.fg) if b.k == "field" else [b]

## yıkılınca dönen malzeme (demolish ile aynı hesap)
static func donen(g, b: Dictionary) -> Dictionary:
	var half: bool = b.done or b.get("moved", false) or b.get("sprung", false)   # tetiklenmiş tuzak da kullanılmış sayılır
	var f := 0.5 if half else 1.0
	if b.k == "field":
		return {"w": floori(10.0 * b.u * f), "s": 0, "tn": 0, "half": half}
	var c: Dictionary = g.BD[b.k].cost
	var o := {"w": floori(c.w * f), "s": floori(c.s * f), "tn": floori(int(c.get("tn", 0)) * f), "half": half}
	if g.UPG.has(b.k) and (b.up or b.lv >= 2):
		var uc: Dictionary = g.UPG[b.k].cost
		var uf := 1.0 if b.up else 0.5
		o.w += floori(uc.w * uf)
		o.s += floori(uc.s * uf)
	if b.get("dg", "") != "":   # başlanmamış güçlendirmenin bedeli tam döner
		var fk := fark(g, b.k, b.dg)
		o.w += fk.w
		o.s += fk.s
	return o

## işaretle (true: köylüler sökecek ya da hemen kalktı)
static func isaret(g, b: Dictionary, sessiz := false) -> bool:
	if b.k == "fire" or not g.bld.any(func(q): return is_same(q, b)) or isaretli(b):
		return false
	guc_vazgec(g, b)
	var ad: String = g.BD[b.k].name
	var P := parcalar(g, b)
	if P.all(func(q): return not q.done):   # daha kurulmadı: iptal, malzeme hemen döner
		g.demolish(b)
		return true
	for q in P:
		if q.done:
			q.yk = true
			q.ykp = 0.0
			q.pri = false
		else:
			var d := donen(g, q)
			g.st.w += d.w
			g.remove_bld(q)
	if not sessiz:
		g.toast.emit("%s sökülecek: boştaki köylüler gelir." % ad, false)
	g.jobs_changed.emit()
	return true

static func vazgec(g, b: Dictionary) -> bool:
	var n := false
	for q in parcalar(g, b):
		if isaretli(q):
			q.yk = false
			q.ykp = 0.0
			n = true
	return n

## söken köylü (update_v, iş "build"); true: iş bitti
static func sok(g, v: Dictionary, b: Dictionary, dt: float) -> bool:
	b.ykp = float(b.get("ykp", 0.0)) + dt * g.mult(v, "build")
	if b.ykp < emek(g, b):
		return false
	g.xp_add(v, "build")
	kaldir(g, b)
	return true

## sökme bitti: yapı kalkar, malzemesi yerinde yığın olur
static func kaldir(g, b: Dictionary) -> void:
	var m: Vector2 = g.bld_mid(b)
	var son: bool = b.k != "field" or g.field_group(b.fg).size() == 1
	g.demolish(b, true)
	if son and not g.WALLS.has(b.k) and b.k != "road":
		g.say("%s söküldü, malzemesi yerde." % g.BD[b.k].name, false, m.x, m.y)

static func yigin(g, m: Vector2, d: Dictionary) -> void:
	g.Yig.birak(g, m.x, m.y, {"w": d.w, "s": d.s, "tn": d.tn}, DUR, YAKIN)

# ---------------- alan ----------------
static func suzulur(b: Dictionary, sz: String) -> bool:
	match sz:
		"duvar": return b.k in ["fence", "wall", "swall", "kapi"]
		"yol": return b.k in ["road", "kopru", "iskele"]
		"tarla": return b.k == "field"
		"bina": return not b.k in ["fence", "wall", "swall", "kapi", "road", "kopru", "iskele", "field"]
	return true

## çizilen alandaki yapılar (tarla bir kez). geri: işareti kaldırılacaklar
static func alan(g, r: Rect2i, sz: String) -> Array:
	var out := []
	var fg := {}
	for b in g.bld:
		if b.k == "fire" or not suzulur(b, sz) or isaretli(b) != (sz == "geri"):
			continue
		if not r.intersects(Rect2i(b.i, b.j, int(b.get("w", 1)), int(b.get("h", 1)))):
			continue
		if b.k == "field":
			if fg.has(b.fg):
				continue
			fg[b.fg] = 1
		out.append(b)
	return out

## seçilenlerin özeti: {n, w, s, ad: "3 çit, 2 kulübe"}
static func ozet(g, L: Array) -> Dictionary:
	var o := {"n": L.size(), "w": 0, "s": 0, "ad": ""}
	var say := {}
	for b in L:
		say[b.k] = int(say.get(b.k, 0)) + 1
		for q in parcalar(g, b):
			var d := donen(g, q)
			o.w += d.w
			o.s += d.s
	var K := say.keys()
	K.sort_custom(func(x, y): return say[x] > say[y])
	var a := []
	for k in K.slice(0, 4):
		a.append("%d %s" % [say[k], g.BD[k].name.to_lower()])
	if K.size() > 4:
		a.append("%d başka" % K.slice(4).reduce(func(t, k): return t + say[k], 0))
	o.ad = ", ".join(a)
	return o

static func alan_yap(g, r: Rect2i, sz: String) -> int:
	var L := alan(g, r, sz)
	for b in L:
		if sz == "geri":
			vazgec(g, b)
		else:
			isaret(g, b, true)
	return L.size()

# ---------------- duvarı yerinde güçlendirme ----------------
## bu duvarın çevrilebileceği türler
static func gucler(g, b: Dictionary) -> Array:
	var i: int = g.WALLS.find(b.k)
	if i < 0 or b.k == "kapi" or not b.done or isaretli(b) or b.get("dg", "") != "":
		return []
	return g.WALLS.slice(i + 1).filter(func(k): return k != "kapi" and g.tech.has(g.BD[k].tech))

## yalnız aradaki fark ödenir
static func fark(g, a: String, k: String) -> Dictionary:
	var c0: Dictionary = g.BD[a].cost
	var c1: Dictionary = g.BD[k].cost
	return {"w": maxi(0, c1.w - c0.w), "s": maxi(0, c1.s - c0.s)}

static func bedel_s(d: Dictionary, n := 1) -> String:
	var a := []
	if d.w > 0: a.append("%d odun" % (d.w * n))
	if d.s > 0: a.append("%d taş" % (d.s * n))
	return ", ".join(a)

## bu parçaya bitişik, aynı türden, çevrilebilir parçalar (yakından uzağa; kendisi başta)
static func bitisik(g, b: Dictionary) -> Array:
	var out := [b]
	var gor := {b.j * g.N + b.i: 1}
	var q := 0
	while q < out.size():
		var c: Dictionary = out[q]
		q += 1
		for dj in range(-1, 2):
			for di in range(-1, 2):
				var i: int = c.i + di
				var j: int = c.j + dj
				if not g.inb(i, j) or gor.has(j * g.N + i):
					continue
				gor[j * g.N + i] = 1
				var o = g.bld_at[j * g.N + i]
				if o != null and o.k == b.k and o.done and not isaretli(o) and o.get("dg", "") == "":
					out.append(o)
	return out

## L içindekileri k türüne çevirmeye başla; malzeme yettiği kadar. Dönen: başlanan sayı
static func guclendir(g, L: Array, k: String) -> int:
	var n := 0
	for b in L:
		if not gucler(g, b).has(k):
			continue
		var d := fark(g, b.k, k)
		if g.st.w < d.w or g.st.s < d.s:
			break
		g.st.w -= d.w
		g.st.s -= d.s
		b.dg = k
		b.dgp = 0.0
		n += 1
	if n > 0:
		g.jobs_changed.emit()
	return n

static func guc_vazgec(g, b: Dictionary) -> bool:
	if b.get("dg", "") == "":
		return false
	var d := fark(g, b.k, b.dg)
	g.st.w += d.w
	g.st.s += d.s
	b.dg = ""
	b.dgp = 0.0
	return true

static func guc_isle(g, v: Dictionary, b: Dictionary, dt: float) -> bool:
	b.dgp = float(b.get("dgp", 0.0)) + dt * g.mult(v, "build")
	if b.dgp < float(g.BD[b.dg].work):
		return false
	var c0: Dictionary = g.BD[b.k].cost
	var c1: Dictionary = g.BD[b.dg].cost
	b.k = b.dg
	b.pri = false
	b.dg = ""
	b.dgp = 0.0
	b.prog = g.BD[b.k].work
	g.cell_dirty(b.i, b.j)
	g.xp_add(v, "build")
	# sökülen kazıkların yarısı (yeni duvarda kullanılmayan) yanında yığın kalır
	yigin(g, Vector2(b.i + 0.5, b.j + 0.5), {"w": maxi(0, c0.w - c1.w) / 2, "s": maxi(0, c0.s - c1.s) / 2, "tn": 0})
	if not g.bld.any(func(q): return q.get("dg", "") != ""):
		g.say("Duvar güçlendirildi: %s." % g.BD[b.k].name.to_lower(), false, b.i + 0.5, b.j + 0.5)
	return true

# ---------------- tarla küçültme ----------------
## r dışında kalan karelerden dönecek odun
static func kucul_odun(g, fg: int, r: Rect2i) -> int:
	var w := 0.0
	for b in g.field_group(fg):
		var q := Rect2i(b.i, b.j, b.w, b.h)
		var k := q.get_area() - q.intersection(r).get_area()
		w += k * 2.5 * (0.5 if b.done else 1.0)
	return floori(w)

## tarlayı r'ye indir: dışarıda kalan parseller kalkar, sınırdakiler kırpılır (ekin ve toprak verimi durur)
static func kucult(g, fg: int, r: Rect2i) -> int:
	var w := kucul_odun(g, fg, r)
	var m := Vector2.ZERO
	var mn := 0
	for b in g.field_group(fg):
		var q := Rect2i(b.i, b.j, b.w, b.h)
		var ic := q.intersection(r)
		if ic == q:
			continue
		for c in g.bld_cells(b):
			if not ic.has_point(c):
				m += Vector2(c) + Vector2(0.5, 0.5)
				mn += 1
		if ic.get_area() == 0:
			g.remove_bld(b)
			continue
		for v in g.vil:   # kenarda çalışan işini yeniden seçsin
			if v.job != null and is_same(v.job.get("b"), b):
				g.release(v)
				v.job = null
				v.path = []
		for c in g.bld_cells(b):
			if not ic.has_point(c):
				var k: int = c.y * g.N + c.x
				g.bld_at[k] = null
				g._unbury_res(k)
				g.cell_dirty(c.x, c.y)
		var o: float = b.prog / g.work_of(b)
		b.i = ic.position.x
		b.j = ic.position.y
		b.w = ic.size.x
		b.h = ic.size.y
		b.u = b.w * b.h / 4.0
		b.wk = g.BD["field"].work * b.u
		b.prog = b.wk if b.done else o * b.wk
	if mn > 0:
		g._fr_day = -1
		yigin(g, m / mn, {"w": w, "s": 0, "tn": 0})
		g.upd_wet()
		g.assign_roles()
		g.jobs_changed.emit()
	return w
