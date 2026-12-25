## Köy süsleri: meşale, çiçeklik, oturma kütüğü, kabile bayrağı, boynuzlu direk. İşçi istemez, yanmaz, depremde yıkılmaz.
## Etkisi bilerek küçük: her ayrı çeşit köyün keyfine biraz katar (en çok 3). Yorulan köylü yakındaki kütüğe oturur.
const K := ["mesale", "ciceklik", "kutuk", "flama", "kafatasi"]
const OTUR := 12.0      # kütük en çok bu kadar uzaktaysa gidilir

static func sus_mu(k: String) -> bool:
	return k in K

static func huzur(g) -> int:
	var n := 0
	for k in K:
		if g.count(k) > 0:
			n += 1
	return ceili(n * 0.6)

## yorulan köylü yakındaki boş kütüğe gider
static func otur(g, v: Dictionary) -> bool:
	if g.count("kutuk") == 0:
		return false
	var iyi = null
	var u := OTUR * OTUR
	var yer := 0
	for b in g.bld:
		if b.k != "kutuk" or not b.done or b.get("yk", false):
			continue
		var d: float = g.d2(b.i + 0.5, b.j + 0.5, v.x, v.y)
		if d >= u:
			continue
		var dolu := {}
		for o in g.vil:
			if o.job != null and o.job.type == "rest" and o.job.has("b") and is_same(o.job.b, b):
				dolu[int(o.job.n)] = 1
		if dolu.size() >= 2:
			continue
		iyi = b
		u = d
		yer = 1 if dolu.has(0) else 0
	if iyi == null or not g.go_to(v, iyi.i, iyi.j):
		return false
	v.job = {"type": "rest", "ph": "go", "b": iyi, "n": yer}
	v.timer = (7.0 + randf() * 5.0) * g.SF
	return true

## oturma yeri (kare biriminde): ekranda kütüğün sol ve sağ yarısı
static func yer(b: Dictionary, n: int) -> Vector2:
	var s := -0.165 if n == 0 else 0.165
	return Vector2(b.i + 0.5 + s + 0.03, b.j + 0.5 - s + 0.03)

static func oturan(v: Dictionary) -> bool:
	return v.job != null and v.job.type == "rest" and v.job.has("b") and v.job.ph == "sit"
