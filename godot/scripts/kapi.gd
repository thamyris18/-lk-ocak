## Duvar kapısı: köylü yaklaşınca açılır, kurda ve akıncıya kapalıdır. Duvar parçasının üstüne dokununca o parça kapı olur.
## Köyde kapı varken köylüler duvarın içinden değil kapıdan geçer (`DUVAR_AG` yol ağırlığı); hiç kapı yoksa eskisi gibi.
const DUVAR_AG := 7.0

static func duvar(b) -> bool:
	return b != null and b.k in ["fence", "wall", "swall"]

## duvarın kapıya dönebileceği yer: iki yanı aynı doğrultuda duvar, köşe değil
static func donusur(g, i: int, j: int) -> bool:
	if not g.inb(i, j):
		return false
	var b = g.bld_at[j * g.N + i]
	return duvar(b) and b.done and not b.get("yk", false) and b.get("dg", "") == ""

## 0: i ekseni boyunca, 1: j ekseni
static func yon(g, i: int, j: int) -> int:
	var x := 0
	var y := 0
	for d in [-1, 1]:
		var a = g.bld_at[j * g.N + i + d] if g.inb(i + d, j) else null
		var c = g.bld_at[(j + d) * g.N + i] if g.inb(i, j + d) else null
		if a != null and g.WALLS.has(a.k):
			x += 1
		if c != null and g.WALLS.has(c.k):
			y += 1
	return 1 if y > x else 0

static func kur(g, i: int, j: int) -> Dictionary:
	if donusur(g, i, j):
		g.remove_bld(g.bld_at[j * g.N + i])
	var b: Dictionary = g.add_bld("kapi", i, j, false)
	if g.count("kapi") == 0:
		g._wdirty = true   # ilk kapı: duvarların ağırlığı değişir
	return b

static func var_mi(g) -> bool:
	return g.kapi_n > 0

static func say(g) -> void:
	var n: int = g.bld.filter(func(b): return b.k == "kapi" and b.done).size()
	if (n > 0) != (g.kapi_n > 0):
		g._wdirty = true
	g.kapi_n = n

## 0 kapalı – 1 açık (çizim)
static func acik(g, b: Dictionary) -> bool:
	for v in g.vil:
		if not v.hidden and absf(v.x - b.i - 0.5) < 1.15 and absf(v.y - b.j - 0.5) < 1.15:
			return true
	return false
