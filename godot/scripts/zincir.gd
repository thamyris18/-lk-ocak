extends RefCounted
## Üretim zincirleri: tahıl → un → ekmek ve ham deri → deri. Her halka bir bina + bir iş (rol adı = halka adı).
## Tahıl (st.ta), un (st.un), ham deri (st.hd); ekmek yiyeceğe (st.f) eklenir. Bütün işlevler `g` (Game) üstünde çalışır.
## Fırın yoksa tahıl lapa olarak yenir (1 tahıl = 1 yiyecek); fırında 4 un 6 yiyecek olur ve 1 yakacak gider.
## Yeni halka: buraya satır, Game.BD/ROLES, world_view.ZIN_ES (önündeki eşya) ve Stil.KAYNAK/IS.

const Z := {
	"ogut": {"b": "ogut", "al": {"ta": 4}, "ver": "un", "n": 4, "sn": 5.0, "is": "Tahıl öğütüyor", "yol": "Öğütme taşına gidiyor", "ilk": "ilk un öğütüldü"},
	"firin": {"b": "firin", "al": {"un": 4, "yk": 1}, "ver": "f", "n": 6, "sn": 6.0, "is": "Ekmek pişiriyor", "yol": "Fırına gidiyor", "ilk": "ilk ekmek pişti"},
	"derici": {"b": "gergi", "al": {"hd": 2}, "ver": "h", "n": 2, "sn": 6.0, "is": "Ham deriyi gerip kazıyor", "yol": "Deri germe yerine gidiyor", "ilk": "ilk deri gerildi"},
}
const UN_YER := 60     # öğütme taşı başına un
const KISI := 2        # bina başına çalışan

## çıkan malın üst sınırı: bundan çoğu yapılmaz
static func sinir(g, k: String) -> int:
	match k:
		"ogut": return UN_YER * g.count("ogut")
		"firin": return mini(g.scap() - 6, maxi(40, ceili(g.vil.size() * g.DK * (12.0 if g.season() == 3 else 8.0))))   # ekmek bozulur: ~8 günlük yiyecek yeter, tahıl depoda durur
		"derici": return 20 + g.vil.size()
	return 0

static func malzeme(g, k: String) -> bool:
	var al: Dictionary = Z[k].al
	for r in al:
		if int(g.st.get(r, 0)) < al[r]:
			return false
	return true

static func gerek(g, k: String) -> bool:
	if int(g.st[Z[k].ver]) >= sinir(g, k) or not malzeme(g, k):
		return false
	return k != "firin" or not g.Odun.acil(g)   # yakacak azsa ocak önce gelir

## işçi neden bekliyor ("" = olağan: malzeme gelince çalışır)
static func neden(g, k: String) -> String:
	if k == "firin" and int(g.st.un) >= 4 and (int(g.st.yk) < 1 or g.Odun.acil(g)):
		return "Fırına yakacak gerekli"
	if k == "firin" and int(g.st.un) < 4 and g.count("ogut") == 0:
		return "Un yok: Öğütme taşı kur"
	return ""

static func bos_kare(g, v: Dictionary, b: Dictionary) -> Variant:
	for y in g.Odun.YON:
		var i: int = b.i + y.x
		var j: int = b.j + y.y
		if not g.inb(i, j) or not g.walk(i, j) or g.bld_at[j * g.N + i] != null:
			continue
		if g.vil.any(func(o): return o.job != null and (o.job.type == "zin" or o.job.type == "yar") and o.job.i == i and o.job.j == j):
			continue
		if g.go_to(v, i, j):
			return Vector2i(i, j)
	return Vector2i(b.i, b.j) if g.go_to(v, b.i, b.j) else null   # çevresi kapalıysa içeride

static func dene(g, v: Dictionary, k: String, kisi := KISI) -> bool:
	if g.count(Z[k].b) == 0 or not gerek(g, k):
		return false
	var best = null
	var bd := 1e9
	for b in g.bld:
		if b.k != Z[k].b or not b.done:
			continue
		var n := 0
		for o in g.vil:
			if o.job != null and o.job.type == "zin" and is_same(o.job.b, b):
				n += 1
		var d: float = g.d2(b.i + 0.5, b.j + 0.5, v.x, v.y)
		if n < kisi and d < bd:
			bd = d
			best = b
	if best == null:
		return false
	var p = bos_kare(g, v, best)
	if p == null:
		return false
	v.job = {"type": "zin", "k": k, "b": best, "i": p.x, "j": p.y, "ph": "go"}
	return true

## boştaki köylü: işçisi atanmamış binada bir kişi çalışır
static func yardim(g, v: Dictionary) -> bool:
	for k in Z:
		if g.want.get(k, 0) == 0 and dene(g, v, k, 1):
			return true
	return false

static func isle(g, v: Dictionary, dt: float) -> void:
	var j: Dictionary = v.job
	if not g.bld.has(j.b):
		v.job = null
		return
	var z: Dictionary = Z[j.k]
	if j.ph == "go":
		if g.move(v, dt):
			j.ph = "work"
			v.timer = z.sn / g.mult(v, "craft")
			v.face = 1 if (j.b.i - j.b.j) - (j.i - j.j) >= 0 else -1
		return
	j.b.sicak = g.t   # çalışan fırının dumanı (yalnız görüntü)
	v.an += dt
	v.timer -= dt
	if v.timer > 0:
		return
	# malzeme iş bitince harcanır: yarıda kalan iş boşa gitmez
	if not gerek(g, j.k):
		v.job = null
		return
	for r in z.al:
		g.st[r] = int(g.st[r]) - z.al[r]
	g.st[z.ver] = int(g.st[z.ver]) + z.n
	g.stats["z_" + j.k] = int(g.stats.get("z_" + j.k, 0)) + z.n   # toplam üretim
	if j.k == "firin":
		g.food_today["ekmek"] = 1
	if g.fx.size() < 40:
		g.fx.append({"k": "pop", "x": v.x, "y": v.y, "r": "ek" if j.k == "firin" else z.ver, "n": z.n, "t": -1.0})
	g.xp_add(v, "craft")
	if not g.first.has("z_" + j.k):
		g.first["z_" + j.k] = 1
		g.gain_kp(1, z.ilk)
	if gerek(g, j.k) and not g.hearth_time() and not g.is_night() and float(v.get("fat", 0.0)) < 100.0:
		v.timer = z.sn / g.mult(v, "craft")
	else:
		v.job = null

# ---------------- sofra ----------------
## yenebilecek her şey: yiyecek + lapa olacak tahıl ve un
static func yiyecek(g) -> int:
	return int(g.st.f) + int(g.st.ta) + int(g.st.un)

## sofradan n yiyecek alır. Fırın yokken günün yarısı lapadır (tahıl), varken tahıl ancak yiyecek yetmezse yenir.
static func ye(g, n: int) -> void:
	var lapa := 0
	if g.count("firin") == 0:
		lapa = mini(int(g.st.ta), n / 2)
	var f := mini(int(g.st.f), n - lapa)
	g.st.f -= f
	n -= f + lapa
	g.st.ta -= lapa
	for r in ["ta", "un"]:
		var a := mini(int(g.st[r]), n)
		g.st[r] -= a
		n -= a
		lapa += a
	if lapa > 0:
		g.food_today["grain"] = 1

static func ozet(g, k: String) -> String:
	var n: int = g.vil.filter(func(v): return v.job != null and v.job.type == "zin" and v.job.k == k).size()
	var c := ("%d kişi çalışıyor" % n) if n > 0 else ""
	if c == "":
		if not malzeme(g, k):
			c = {"ogut": "tahıl bekliyor (hasatla gelir)", "firin": "yakacak bekliyor" if int(g.st.un) >= 4 else "un bekliyor", "derici": "ham deri bekliyor (avdan gelir)"}[k]
		elif not gerek(g, k):
			c = {"ogut": "un yeterli", "firin": "yiyecek yeterli, tahıl saklanıyor" if not g.Odun.acil(g) else "yakacak ocağa ayrıldı", "derici": "deri yeterli"}[k]
		else:
			c = "işçi bekliyor"
	match k:
		"ogut": return "%d tahıl · %d / %d un · %s" % [g.st.ta, g.st.un, sinir(g, k), c]
		"firin": return "%d un · 4 un + 1 yakacak = 6 yiyecek · %s" % [g.st.un, c]
	return "%d ham deri · %d deri · %s" % [g.st.hd, g.st.h, c]
