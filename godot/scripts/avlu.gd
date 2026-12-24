## Ev çeşitleri ve avlular: yalnız görünüş, oyunu etkilemez. Resimler tools/koy_paketle.py (atlas4).
## Avlu: evin önündeki boş, az çiğnenen karede çit ve küçük eşya. Köylü oradan geçmeye başlarsa ertesi gün kalkar.
const ESYA := ["av_odun", "av_comlek", "av_bostan", "av_kurut"]
const COK := 12.0          # bundan çok çiğnenen karede avlu olmaz (25 patika)
const OLCEK := 0.92        # evler arasında toprak görünsün
const OLCEK_UZUN := 0.86

static func tohum(i: int, j: int) -> int:
	return absi((i * 92837111) ^ (j * 689287499)) >> 5

## 0–3: çatı rengi ve yönü (tek sayılar aynalı). Yan yana iki ev aynı olmaz.
static func cesit(i: int, j: int) -> int:
	return (i + j * 2 + (tohum(i >> 2, j >> 2) & 3)) & 3

static func bos(g, i: int, j: int, cok := COK) -> bool:
	return g.inb(i, j) and g.bld_at[j * g.N + i] == null and g.res_at[j * g.N + i] == null and g.walk(i, j) and g.wear[j * g.N + i] < cok

## [derinlik, ad, yer (iso), ölçek] listesi; bina kurulunca/yıkılınca ve günde bir yenilenir
static func liste(g) -> Array:
	var out := []
	var dolu := {}
	var oc: Dictionary = g.fire()
	for b in g.bld:
		if b.k != "hut" or not b.done or b.get("yk", false):
			continue
		var h := tohum(b.i, b.j)
		var dn := Vector2i(1, 0) if h & 8 else Vector2i(0, 1)
		var oldu := h % 5 == 4         # her evde avlu yok
		for q in 2:
			var d: Vector2i = dn if q == 0 else Vector2i(dn.y, dn.x)
			var t := Vector2i(b.i, b.j) + d
			if oldu or dolu.has(t) or not bos(g, t.x, t.y, 30.0) or (not oc.is_empty() and maxi(absi(oc.i - t.x), absi(oc.j - t.y)) < 4):
				continue
			dolu[t] = true
			oldu = true
			var c := Vector2(t) + Vector2(0.5, 0.5)
			_ekle(out, ESYA[(h >> 4) & 3], c - Vector2(d) * 0.06, 1.0)
			var u := t + d
			if bos(g, t.x, t.y) and g.inb(u.x, u.y) and g.bld_at[u.y * g.N + u.x] == null:   # sakin avlu; dış kenar: bütün çit, yanında yarım çit (ağız açık)
				_ekle(out, "cit_%s0" % ("y" if d.x else "x"), c + Vector2(d) * 0.5, 1.0)
				_ekle(out, "cit_%s1" % ("x" if d.x else "y"), c + Vector2(d) * 0.54 + Vector2(d.y, d.x) * 0.5 * (1 if h & 64 else -1), 1.0)
		if not oldu and h % 5 < 3:      # sıkışık köy: evin ön köşesine küçük bir öbek
			_ekle(out, ESYA[(h >> 4) & 1], Vector2(b.i, b.j) + Vector2(0.93, 0.93), 0.62)
	return out

static func _ekle(out: Array, ad: String, p: Vector2, k: float) -> void:
	out.append([p.x + p.y, ad, Game.iso(p.x, p.y), k])
