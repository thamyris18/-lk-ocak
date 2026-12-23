## Köprü: tek yapı, dere boyunca 1×n ya da n×1 su karesi kaplar (`w`/`h`, bld_at'ta bütün kareler). Oyuncu suya bir kez
## dokunur, iki kıyı arasını `bul` bulur. Bitince kareleri kara gibi geçilir (`Game.kuru`): köylü, kurt, akıncı.
## Kuran ve söken köylü kıyıda durur (`git`).
const COK := 8       # en çok bu kadar su karesi

static func _kiyi(g, i: int, j: int) -> bool:
	if not g.inb(i, j):
		return false
	var n = g.res_at[j * g.N + i]
	if n != null and n.k == "rock" and n.amt > 0:   # köprünün ucu kayaya dayanmasın
		return false
	return g.is_seen(i, j) and not g.is_water(i, j) and not g.T(i, j).get("hl", false) and g.walk(i, j)

static func _su(g, i: int, j: int) -> bool:
	var q: int = j * g.N + i
	return g.is_water(i, j) and g.is_seen(i, j) and g.bld_at[q] == null and not g.spec_at.has(q)

## iki kıyı yakından yürüyerek birleşiyor mu (kıyı boyunca uzanan, işe yaramaz köprü). Yalnız köprünün 3 kare çevresine bakar
static func _bosuna(g, a: Vector2i, b: Vector2i, n: int) -> bool:
	var kutu := Rect2i(mini(a.x, b.x), mini(a.y, b.y), absi(a.x - b.x) + 1, absi(a.y - b.y) + 1).grow(3)
	var adim := {a: 0}
	var sira := [a]
	var q := 0
	while q < sira.size():
		var c: Vector2i = sira[q]
		q += 1
		if c == b:
			return true
		if adim[c] >= n + 7:
			continue
		for d: Vector2i in g.DIRS4:
			var e := c + d
			if kutu.has_point(e) and not adim.has(e) and g.inb(e.x, e.y) and not g.is_water(e.x, e.y):
				adim[e] = adim[c] + 1
				sira.append(e)
	return false

## bu su karesinden geçen en kısa köprü: {i, j, w, h, yon, a, b (kıyı kareleri)} ya da {}. ham: boşuna olanlar da
static func _suda(g, i: int, j: int, ham := false) -> Dictionary:
	var iyi := {}
	for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
		var a := Vector2i(i, j)
		var b := Vector2i(i, j)
		var n := 1
		while n <= COK and _su(g, a.x - d.x, a.y - d.y):
			a -= d
			n += 1
		while n <= COK and _su(g, b.x + d.x, b.y + d.y):
			b += d
			n += 1
		if n > COK or not _kiyi(g, a.x - d.x, a.y - d.y) or not _kiyi(g, b.x + d.x, b.y + d.y):
			continue
		if not ham and _bosuna(g, a - d, b + d, n):
			continue
		if g.Saga.iz_yakin(g, i, j) or (not g.tribes.is_empty() and g.tribe_near(i, j)):
			continue
		if iyi.is_empty() or n < maxi(iyi.w, iyi.h):
			iyi = {"i": a.x, "j": a.y, "w": n if d.x else 1, "h": n if d.y else 1, "yon": d.y, "a": a - d, "b": b + d}
	return iyi

## dokunulan yer için köprü. Kıyıya dokunulduysa bitişik sudan denenir (parmak kalın, dere ince)
static func bul(g, i: int, j: int) -> Dictionary:
	if g.is_water(i, j):
		return _suda(g, i, j) if _su(g, i, j) else {}
	var iyi := {}
	for d: Vector2i in g.DIRS4:
		if g.inb(i + d.x, j + d.y) and _su(g, i + d.x, j + d.y):
			var k := _suda(g, i + d.x, j + d.y)
			if not k.is_empty() and (iyi.is_empty() or k.w + k.h < iyi.w + iyi.h):
				iyi = k
	return iyi

static func neden(g, i: int, j: int) -> String:
	if g.inb(i, j) and not g.is_seen(i, j):
		return "Burası henüz keşfedilmedi."
	if g.inb(i, j) and g.bld_at[j * g.N + i] != null and g.bld_at[j * g.N + i].k == "kopru":
		return "Burada zaten köprü var."
	if not g.is_water(i, j) and not g.DIRS4.any(func(d): return g.is_water(i + d.x, j + d.y)):
		return "Köprü suyun üstüne kurulur: derenin dar bir yerine dokun."
	if g.is_water(i, j) and _su(g, i, j) and not _suda(g, i, j, true).is_empty():
		return "Burada köprü işe yaramaz: iki yan zaten yürüyerek birleşiyor."
	return "Su burada çok geniş: köprü en çok %d kare uzanır, iki ucu da kayasız kıyıya basmalı." % COK

static func ekle(g, i: int, j: int, w: int, h: int, yon: int, done: bool) -> Dictionary:
	var b: Dictionary = g.add_bld("kopru", i, j, done)
	b.w = w
	b.h = h
	b.yon = yon   # 0: i ekseni boyunca, 1: j ekseni
	for c in g.bld_cells(b):
		g.bld_at[c.y * g.N + c.x] = b
	acildi(g, b)
	return b

## köprü bitti, kuruldu ya da kalktı: karelerin geçilebilirliği yenilenir
static func acildi(g, b: Dictionary) -> void:
	for c in g.bld_cells(b):
		g.cell_dirty(c.x, c.y)

## iki kıyı karesi
static func uclar(b: Dictionary) -> Array:
	if b.k == "iskele":   # tek ucu karada
		var kk := (Vector2i(0, 1) if int(b.yon) == 1 else Vector2i(1, 0)) * (1 if int(b.ky) == 0 else -1)
		var kr := Vector2i(b.i, b.j) - kk if int(b.ky) == 0 else Vector2i(b.i + b.w - 1, b.j + b.h - 1) - kk
		return [kr, kr]
	var d := Vector2i(0, 1) if int(b.yon) == 1 else Vector2i(1, 0)
	return [Vector2i(b.i, b.j) - d, Vector2i(b.i + b.w - 1, b.j + b.h - 1) + d]

static func kiyi(b: Dictionary) -> Vector2:
	return Vector2(uclar(b)[0]) + Vector2(0.5, 0.5)

## köylü ulaşabildiği yakın uca gider
static func git(g, v: Dictionary, b: Dictionary) -> bool:
	var u := uclar(b)
	u.sort_custom(func(p, q): return g.d2(p.x, p.y, v.x, v.y) < g.d2(q.x, q.y, v.x, v.y))
	return g.go_to(v, u[0].x, u[0].y) or g.go_to(v, u[1].x, u[1].y)

## köprü kalkarken üstündekiler kıyıya çekilir, üstündeki yük de
static func bosalt(g, b: Dictionary) -> void:
	var u := uclar(b)
	for L in [g.vil, g.raiders, g.wolves, g.bears, g.deer, g.wild, g.dogs, g.campers, g.bodies, g.yig, g.caravans]:
		for o in L:
			if o.get("x") == null or not g.is_water(floori(o.x), floori(o.y)):
				continue
			var c := Vector2i(floori(o.x), floori(o.y))
			if c.x < b.i or c.y < b.j or c.x >= b.i + b.w or c.y >= b.j + b.h:
				continue
			var e: Vector2i = u[0] if g.d2(u[0].x, u[0].y, c.x, c.y) <= g.d2(u[1].x, u[1].y, c.x, c.y) else u[1]
			o.x = e.x + 0.5
			o.y = e.y + 0.5
			if o.has("path"):
				o.path = []
			if o.has("wp"):
				o.wp = []
