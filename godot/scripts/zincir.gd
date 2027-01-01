extends RefCounted
## Üretim zincirleri: tahıl → un → ekmek ve ham deri → deri. Her halka bir bina + bir iş (rol adı = halka adı).
## Tahıl (st.ta), un (st.un), ham deri (st.hd); ekmek yiyeceğe (st.f) eklenir. Bütün işlevler `g` (Game) üstünde çalışır.
## Fırın yoksa tahıl lapa olarak yenir (1 tahıl = 1 yiyecek); fırında 4 un 6 yiyecek olur ve 1 yakacak gider.
## Yeni halka: buraya satır, Game.BD/ROLES, world_view.ZIN_ES (önündeki eşya) ve Stil.KAYNAK/IS.

const Z := {
	"ogut": {"b": "ogut", "al": {"ta": 4}, "ver": "un", "n": 4, "sn": 5.0, "is": "Tahıl öğütüyor", "yol": "Öğütme taşına gidiyor", "ilk": "ilk un öğütüldü"},
	"firin": {"b": "firin", "al": {"un": 4, "yk": 1}, "ver": "f", "n": 6, "sn": 6.0, "is": "Ekmek pişiriyor", "yol": "Fırına gidiyor", "ilk": "ilk ekmek pişti"},
	"kurut": {"b": "rack", "al": {"et": 5}, "ver": "ke", "n": 4, "sn": 6.0, "is": "Et ve balık kurutuyor", "yol": "Kurutma çardağına gidiyor", "ilk": "ilk et kurutuldu"},
	"dokum": {"b": "dokum", "al": {"cu": 1, "yk": 2}, "ver": "bk", "n": 3, "sn": 8.0, "is": "Cevher eritip döküyor", "yol": "Döküm ocağına gidiyor", "ilk": "ilk külçe döküldü"},
	"doku": {"b": "tezgah", "al": {"li": 4}, "ver": "km", "n": 2, "sn": 7.0, "is": "Kumaş dokuyor", "yol": "Dokuma tezgâhına gidiyor", "ilk": "ilk kumaş dokundu"},
	"derici": {"b": "gergi", "al": {"hd": 2}, "ver": "h", "n": 2, "sn": 6.0, "is": "Ham deriyi gerip kazıyor", "yol": "Deri germe yerine gidiyor", "ilk": "ilk deri gerildi"},
}
const TUNC := {"al": {"cu": 1, "sn": 1, "yk": 3}, "ver": "tn", "n": 3}   # Tunç buluşuyla: bakır + kalay
const TUTSU := {"al": {"et": 5, "yk": 1}, "ver": "ke", "n": 5}             # tütsühanede et eksilmez, iki kat hızlı
const UN_YER := 60     # öğütme taşı başına un
const KISI := 2        # bina başına çalışan

## o binada şimdi yapılan iş: çoğu halkada Z satırı, döküm ocağında bakır ya da tunç, tütsühanede dumanla kurutma
static func tarif(g, k: String, b = null) -> Dictionary:
	if k == "dokum" and g.tech.has("tunc") and int(g.st.sn) >= 1 + int(sakla(g).sn) and int(g.st.tn) < _kulce(g, true):
		return TUNC
	if k == "kurut" and int(g.st.yk) >= 1 and not g.Odun.acil(g) and (b.lv >= 2 if b != null else g.count_lv("rack", 2) > 0):
		return TUTSU
	return Z[k]

## Buluş için saklanan cevher {cu, sn, ad}: bilgisi yeten ama cevheri eksik ya da öğrenilmeyi bekleyen buluşun bedeli
## erimez (ocak birer birer eritince 3–6 cevher hiç birikmiyordu). Çağ buluşunda bilgi değil köy şartı sayılır:
## yalnız kış kaldıysa ve KIS_KALA kış ya da azı varsa saklanmaya başlar.
const KIS_KALA := 10   # gs() ile
static func sakla(g) -> Dictionary:
	var out := {"cu": 0, "sn": 0, "ad": ""}
	for x in g.TECH:
		if not x.has("cu") or g.tech.has(x.k) or x.age > g.age or (x.has("req") and not g.tech.has(x.req)) or (x.has("need") and g._age_done(x.age) < x.need):
			continue
		if x.has("up"):
			if not g.age_reqs(x).all(func(r): return r[1] or (r[0] == "Kış atlat" and r[3] - r[2] <= g.gs(KIS_KALA))):
				continue
		elif g.kp < x.cost:
			continue
		if out.ad == "" or x.cu > out.cu:
			out.ad = x.name
		out.cu = maxi(out.cu, x.cu)
		out.sn = maxi(out.sn, x.get("sn", 0))
	return out

static func _kulce(g, tunc: bool) -> int:
	return mini(g.Yig.mal_yer(g), 6 + g.fighters() + ((g.adults().size() / 3 + (0 if g.count("anit") > 0 else int(g.BD.anit.cost.tn))) if tunc else 0))   # anıt için de biriksin

## çıkan malın üst sınırı: bundan çoğu yapılmaz
static func sinir(g, k: String) -> int:
	match k:
		"kurut": return g.scap() / 2
		"dokum": return _kulce(g, tarif(g, k).ver == "tn")
		"doku": return mini(g.Yig.mal_yer(g), 4 + g.vil.size() / 2)
		"ogut": return UN_YER * g.count("ogut")
		"firin": return mini(g.scap() - 6, maxi(40, ceili(g.vil.size() * g.DK * (12.0 if g.season() == 3 else 8.0) / g.GU)))   # ekmek bozulur: birkaç günlük yiyecek yeter, tahıl depoda durur
		"derici": return mini(20 + g.vil.size(), g.Yig.mal_yer(g))
	return 0

static func malzeme(g, k: String, b = null) -> bool:
	var al: Dictionary = tarif(g, k, b).al
	for r in al:
		if int(g.st.get(r, 0)) < al[r]:
			return false
	return k != "dokum" or int(g.st.cu) >= al.cu + int(sakla(g).cu)

static func gerek(g, k: String, b = null) -> bool:
	if int(g.st[tarif(g, k, b).ver]) >= sinir(g, k) or not malzeme(g, k, b):
		return false
	if k == "kurut":   # günlük et sofraya kalır, artanı kurutulur; kurusu depoya sığmalı
		return int(g.st.et) >= 5 + g.vil.size() / 2
	if k == "dokum" and g.Odun.acil(g):
		return false
	return k != "firin" or not g.Odun.acil(g)   # yakacak azsa ocak önce gelir

## işçi neden bekliyor ("" = olağan: malzeme gelince çalışır)
static func neden(g, k: String) -> String:
	if k == "firin" and int(g.st.un) >= 4 and (int(g.st.yk) < 1 or g.Odun.acil(g)):
		return "Fırına yakacak gerekli"
	if k == "firin" and int(g.st.un) < 4 and g.count("ogut") == 0:
		return "Un yok: Öğütme taşı kur"
	if k == "dokum" and _saklaniyor(g) != "":
		return "Cevher " + _saklaniyor(g)
	if k == "dokum" and int(g.st.cu) >= 1 and (int(g.st.yk) < 2 or g.Odun.acil(g)):
		return "Döküm ocağına yakacak gerekli"
	return ""

## cevher bir buluşa saklandığı için ocak duruyorsa nedeni
static func _saklaniyor(g) -> String:
	if int(g.st.cu) < 1:
		return ""
	var s := sakla(g)
	return "%s buluşuna saklanıyor (%d/%d)" % [s.ad, mini(g.st.cu, s.cu), s.cu] if s.cu > 0 and int(g.st.cu) < 1 + s.cu else ""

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

## köyün ekmeğine yetecek kişi (yönetim): bir fırıncı günde ~80 yiyecek, bir öğütücü ~64 un çıkarır (45 saniyede 40 ve 32)
static func kac_kisi(g, k: String, gunluk: int) -> int:
	match k:
		"firin": return maxi(1, ceili(gunluk / (40.0 * g.GU)))
		"ogut": return maxi(1, ceili(gunluk * 0.67 / (32.0 * g.GU)))
	return 1

## kalabalık köyde ekmek yetmiyorsa kurulması gereken fırın sayısı (yoksa 0): 2 fırıncı 45 saniyede ~80 yiyecek
static func firin_az(g) -> int:
	if not g.tech.has("ekmek") or g.vil.size() < 30 or g.lapa < 0.5 or int(g.st.ta) < g.vil.size() * 4 * g.GU:
		return 0
	return maxi(0, ceili(g.forecast().eat_now / (80.0 * g.GU)) - g.count("firin"))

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
	var hiz: float = 2.0 if j.k == "kurut" and j.b.lv >= 2 else 1.0
	if j.ph == "go":
		if g.move(v, dt):
			j.ph = "work"
			v.timer = g.emek(v, z.sn / g.mult(v, "craft") / hiz)
			v.face = 1 if (j.b.i - j.b.j) - (j.i - j.j) >= 0 else -1
		return
	j.b.sicak = g.t   # çalışan fırının dumanı (yalnız görüntü)
	v.an += dt * g.an_k
	v.timer -= dt
	if v.timer > 0:
		return
	# malzeme iş bitince harcanır: yarıda kalan iş boşa gitmez
	if not gerek(g, j.k, j.b):
		v.job = null
		return
	var T := tarif(g, j.k, j.b)
	for r in T.al:
		g.st[r] = int(g.st[r]) - T.al[r]
	g.st[T.ver] = int(g.st[T.ver]) + T.n
	g.stats["z_" + j.k] = int(g.stats.get("z_" + j.k, 0)) + T.n   # toplam üretim
	if j.k == "firin":
		g.food_today["ekmek"] = 1
	g.pop(v.x, v.y, "ek" if j.k == "firin" else T.ver, int(T.n))
	g.xp_add(v, "craft")
	if not g.first.has("z_" + j.k):
		g.first["z_" + j.k] = 1
		g.gain_kp(1, z.ilk)
	if gerek(g, j.k, j.b) and not g.hearth_time() and not g.is_night() and float(v.get("fat", 0.0)) < 100.0:
		v.timer = g.emek(v, z.sn / g.mult(v, "craft") / hiz)
	else:
		v.job = null

# ---------------- sofra ----------------
## yenebilecek her şey: yiyecek, çiğ et, kuru et + lapa olacak tahıl ve un
static func yiyecek(g) -> int:
	return int(g.st.f) + int(g.st.et) + int(g.st.ke) + int(g.st.ta) + int(g.st.un) + int(g.st.fi)

## sofradan n yiyecek alır: önce et ve balık (çabuk kokar), en son kuru et. Fırın yokken günün yarısı lapadır (tahıl), varken tahıl ancak yiyecek yetmezse yenir.
static func ye(g, n: int) -> void:
	var top := n
	n = g.Yem.ye(g, n)   # kışın bir kısmı fındık
	var et := mini(int(g.st.et), n)
	g.st.et -= et
	n -= et
	var lapa := 0
	if g.count("firin") == 0:
		lapa = mini(int(g.st.ta), n / 2)
	var f := mini(int(g.st.f), n - lapa)
	g.st.f -= f
	n -= f + lapa
	g.st.ta -= lapa
	var ke := mini(int(g.st.ke), n)
	g.st.ke -= ke
	n -= ke
	if ke > 0:
		g.food_today["meat"] = 1
	for r in ["ta", "un", "fi"]:
		var a := mini(int(g.st[r]), n)
		g.st[r] -= a
		n -= a
		if r != "fi":
			lapa += a
	if lapa > 0:
		g.food_today["grain"] = 1
	g.lapa = 0.0 if top <= 0 else float(lapa) / top

static func ozet(g, k: String) -> String:
	var n: int = g.vil.filter(func(v): return v.job != null and v.job.type == "zin" and v.job.k == k).size()
	var c := ("%d kişi çalışıyor" % n) if n > 0 else ""
	if c == "":
		if not malzeme(g, k):
			c = {"ogut": "tahıl bekliyor (hasatla gelir)", "firin": "yakacak bekliyor" if int(g.st.un) >= 4 else "un bekliyor", "derici": "ham deri bekliyor (avdan gelir)", "kurut": "et ve balık bekliyor", "dokum": "bakır cevheri bekliyor (damardan ya da tüccardan)" if int(g.st.cu) < 1 else ("cevher " + _saklaniyor(g) if _saklaniyor(g) != "" else "yakacak bekliyor"), "doku": "lif bekliyor (keten ya da pamuk tarlası)"}[k]
		elif not gerek(g, k):
			c = {"ogut": "un yeterli", "firin": "yiyecek yeterli, tahıl saklanıyor" if not g.Odun.acil(g) else "yakacak ocağa ayrıldı", "derici": "deri yeterli", "kurut": "günlük et sofraya ayrıldı" if int(g.st.ke) < sinir(g, k) else "kuru et yeterli", "dokum": "külçe yeterli" if not g.Odun.acil(g) else "yakacak ocağa ayrıldı", "doku": "kumaş yeterli"}[k]
		else:
			c = "işçi bekliyor"
	match k:
		"ogut": return "%d tahıl · %d / %d un · %s" % [g.st.ta, g.st.un, sinir(g, k), c]
		"firin": return "%d un · 4 un + 1 yakacak = 6 yiyecek · %s" % [g.st.un, c]
		"kurut": return "%d çiğ et ve balık · %d kuru et (bozulmaz) · %s" % [g.st.et, g.st.ke, c]
		"dokum": return "%d bakır cevheri, %d kalay · %d bakır, %d tunç külçe · %s" % [g.st.cu, g.st.sn, g.st.bk, g.st.tn, c]
		"doku": return "%d lif · %d kumaş · %s" % [g.st.li, g.st.km, c]
	return "%d ham deri · %d deri · %s" % [g.st.hd, g.st.h, c]
