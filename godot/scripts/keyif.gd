extends RefCounted
## Köyün keyfi: mevsim, alışma ve "neden" listesi. Bütün işlevler durağan, `g` = Game; durum g.alis (kayda girer).
## Neden: oturmuş köyde sevinç kaynakları toplanıp keyfi 85–99'da donduruyordu; ne kayıp ne şenlik görünüyordu.
## Alışma: köy sürekli yaşadığı iyi güne alışır (kazancın çoğu zamanla olağan sayılır), YENİ olan sevindirir ya da üzer.

const MEVSIM := [3.0, 0.0, 2.0, -7.0]      # ilkbahar, yaz, sonbahar, kış
const MEVSIM_K := [0.5, 1.0, 1.35]         # zorluğa göre
const ESIK := [78.0, 70.0, 66.0]           # bundan iyisi zamanla olağan sayılır
const PAY := [0.5, 0.8, 0.85]              # esiğin üstünün ne kadarı olağanlaşır
const TABAN := 55.0                        # alışma tek başına keyfi bunun altına indirmez
const HIZ_ARTI := 0.09                     # günde ne kadar alışılır (gp ile)
const HIZ_EKSI := 0.05

static func mevsim(g) -> float:
	return MEVSIM[g.season()] * MEVSIM_K[g.diff]

## alışılmış iyi günün keyiften düşen payı
static func pay(g) -> float:
	return maxf(0.0, g.alis - ESIK[g.diff]) * PAY[g.diff]

## gün başı: köyün ham keyif ortalamasına yavaşça alışılır
static func gun(g, ham: float) -> void:
	if g.alis < 0.0:   # yeni köy ya da eski kayıt: keyif birden düşmesin, haftalar içinde alışsın
		g.alis = minf(ham, ESIK[g.diff])
	g.alis += (ham - g.alis) * g.gp(HIZ_ARTI if ham > g.alis else HIZ_EKSI)

static func hedef(g, ham: float, p: float) -> float:
	var x := ham - p
	return g.hap_hedef(x if x >= TABAN else minf(ham, TABAN))

## keyfi şu an en çok etkileyenler: [ad, puan], köy ortalaması; en etkili önce
static func neden(g) -> Array:
	var p := maxf(1.0, g.vil.size())
	var top := {"ac": 0.0, "su": 0.0, "ev": 0.0, "us": 0.0, "ha": 0.0, "an": 0.0}
	var acik: bool = g.vil.size() > g.cap()
	for v in g.vil:
		top.ac -= v.hunger * 15.0
		top.su -= v.th * 15.0
		top.ev += 8.0 if int(v.ev) >= 0 else (-12.0 if acik else 0.0)
		top.us -= 12.0 if v.cold else 0.0
		top.ha -= 10.0 if v.sick else 0.0
		top.an += g.mem_hap(v)
	var a := [["açlık", top.ac / p], ["susuzluk", top.su / p], ["evsizlik" if top.ev < 0.0 else "evler", top.ev / p], ["giysisizlik", top.us / p],
		["hastalık", top.ha / p], ["acı anılar" if top.an < 0.0 else "güzel anılar", top.an / p],
		["%d çeşit yemek" % g.cesit if g.cesit > 1 else "tek çeşit yemek", g.cesit_hap(g.cesit) - 12.0],
		["kış" if g.season() == 3 else ("ilkbahar" if g.season() == 0 else "hasat zamanı"), mevsim(g)],
		["son olaylar", float(g.mood_bonus())], ["inanç yapıları", float(g.faith_bonus())], ["süsler", float(g.Sus.huzur(g))],
		["sönük ocak", -15.0 if g.sonuk_d == g.day else 0.0],
		["gömülmeyen ölüler", -3.0 * mini(3, g.bodies.filter(func(b): return g.day - b.d >= g.gs(2)).size())]]
	a = a.filter(func(q): return absf(q[1]) >= 1.5)
	a.sort_custom(func(x, y): return absf(x[1]) > absf(y[1]))
	return a

## tek satır: önce üzenler, sonra sevindirenler
static func ozet(g) -> String:
	var a := neden(g)
	var ek := a.filter(func(q): return q[1] < 0.0).slice(0, 2).map(func(q): return q[0])
	var ar := a.filter(func(q): return q[1] > 0.0).slice(0, 2).map(func(q): return q[0])
	var s := []
	if not ek.is_empty():
		s.append("Üzen: %s." % ", ".join(ek))
	if not ar.is_empty():
		s.append("Sevindiren: %s." % ", ".join(ar))
	return " ".join(s)

## Kabile › Durum satırı
static func satir(g) -> String:
	var r := "Keyif: ortalama %d" % roundi(g.avg_hap())
	var o := ozet(g)
	if o != "":
		r += " · " + o
	if pay(g) >= 3.0:
		r += " Köy iyi güne alıştı (−%d): yeni bir şey sevindirir." % roundi(pay(g))
	return r
