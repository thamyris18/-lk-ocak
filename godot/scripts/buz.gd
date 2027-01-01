extends RefCounted
## Donmuş su: balıkçı (ve dereden su alan) önce önündeki buzu kırar, açtığı delikten tutar ya da doldurur.
## Delik bir süre açık kalır: dönen köylü yeniden kırmaz; kullanılmazsa üstü yavaşça buzlanıp kapanır.
## Game.delik: su karesi -> {i, j, t son kullanım, p 0–1 kırılma}. Kayda girmez. Bütün işlevler `g` (Game) üstünde çalışır.

const KIR := 4.5       # balıkçının delik açması (sn, ustalıkla kısalır)
const KIR_SU := 2.6    # sucununki (küçük delik)
const TUT := 8.0       # delikten bir balık (açık suda 5,5)
const SURE := 110.0    # kullanılmayan delik bu sürede kapanır
const KIYI := 0.4      # köylü kıyının ucuna bu kadar yaklaşır (kendi karesinden çıkmaz)

## buz tuttu mu: kar tamamen örtünce (su da o zaman buz çizilir, ground.gd)
static func dondu(g) -> bool:
	return g.season() == 3 and g.snow >= 0.999

static func kare(g, sp: Dictionary) -> int:
	return (int(sp.j) + int(sp.wb)) * g.N + int(sp.i) + int(sp.wa)

static func acik(g, sp: Dictionary) -> bool:
	var d = g.delik.get(kare(g, sp))
	return d != null and d.p >= 1.0 and g.t - d.t < SURE

## köylü kıyıya vardı: delik açıksa true, değilse kırmaya başlar (ph "kir")
static func hazir(g, v: Dictionary, j: Dictionary, sn: float) -> bool:
	j.buz = true
	v.face = 1 if j.spot.wa - j.spot.wb >= 0 else -1
	if acik(g, j.spot):
		return true
	for q in g.delik.keys():   # kapananlar unutulur
		if g.t - g.delik[q].t >= SURE:
			g.delik.erase(q)
	var k := kare(g, j.spot)
	g.delik[k] = {"i": int(j.spot.i) + int(j.spot.wa), "j": int(j.spot.j) + int(j.spot.wb), "t": g.t, "p": 0.0}
	j.ph = "kir"
	v.an = 0.0
	v.timer = sn
	j.sn = sn
	return false

## kıran köylü (true: delik açıldı)
static func kir(g, v: Dictionary, j: Dictionary, dt: float) -> bool:
	yana(v, j, dt)
	v.timer -= dt
	v.an += dt * g.an_k
	var d = g.delik.get(kare(g, j.spot))
	if d == null:   # yükleme ya da bahar: yeniden başla
		return true
	d.t = g.t
	d.p = maxf(d.p, clampf(1.0 - v.timer / j.sn, 0.0, 1.0))
	return v.timer <= 0.0

## delik başında: açık tutar
static func basinda(g, v: Dictionary, j: Dictionary, dt: float) -> void:
	yana(v, j, dt)
	var d = g.delik.get(kare(g, j.spot))
	if d != null:
		d.t = g.t

static func yana(v: Dictionary, j: Dictionary, dt: float) -> void:
	var u := 0.25 if j.has("isk") else KIYI
	v.x = move_toward(v.x, j.spot.i + 0.5 + j.spot.wa * u, dt * 0.9)
	v.y = move_toward(v.y, j.spot.j + 0.5 + j.spot.wb * u, dt * 0.9)

# ---------------- çizim ----------------
const KENAR := [1.0, 0.86, 1.06, 0.92, 1.1, 0.84, 0.98, 1.08, 0.88, 1.04, 0.9, 1.07, 0.85, 1.0]   # girintili çıkıntılı kıyı

static func _cevre(c: Vector2, r: float, h: int) -> PackedVector2Array:
	var a := PackedVector2Array()
	for k in 14:
		var b: float = TAU * (k + 0.5 * KENAR[(k * 5 + h) % 14]) / 14.0
		a.append(c + Vector2(cos(b), sin(b) * 0.5) * r * (0.4 + 0.6 * KENAR[(k + h) % 14]))
	return a

static func _dolu(ci: CanvasItem, a: PackedVector2Array, orta: Color, kenar: Color) -> void:
	var c := Vector2.ZERO
	for q in a:
		c += q
	c /= a.size()
	for k in a.size():
		ci.draw_polygon(PackedVector2Array([c, a[k], a[(k + 1) % a.size()]]), PackedColorArray([orta, kenar, kenar]))

static func _parca(ci: CanvasItem, c: Vector2, r: float, h: int, al: float) -> void:
	# kopan buz parçası: açık üst yüz, koyu yan yüz
	var u := PackedVector2Array([c + Vector2(-r, 0.1 * r), c + Vector2(-0.2 * r, -0.55 * r), c + Vector2(r, -0.25 * r), c + Vector2(0.35 * r, 0.45 * r)])
	if h % 2:
		for k in 4:
			u[k].x = 2.0 * c.x - u[k].x
	var y := PackedVector2Array([u[0], u[3], u[2], u[2] + Vector2(0, 0.55 * r), u[3] + Vector2(0, 0.6 * r), u[0] + Vector2(0, 0.5 * r)])
	ci.draw_colored_polygon(y, Color(0.47, 0.65, 0.76, al))
	ci.draw_colored_polygon(u, Color(0.90, 0.96, 0.99, al))

## bütün delikler (zemine yapışık; yalnız ekrandakiler)
static func ciz(ci: CanvasItem, g, vr: Rect2, lod: bool, rt: float) -> void:
	if g.delik.is_empty() or g.snow < 0.999:
		return
	for k in g.delik:
		var d: Dictionary = g.delik[k]
		var yas: float = (g.t - d.t) / SURE
		if yas >= 1.0:
			continue
		var c: Vector2 = g.iso(d.i + 0.5, d.j + 0.5)
		if not vr.has_point(c):
			continue
		var h: int = absi(int(d.i) * 7 + int(d.j) * 13)
		var p: float = d.p
		var al := clampf((1.0 - yas) * 4.0, 0.0, 1.0)   # kapanırken izi de silinir
		if lod:
			if p >= 1.0:
				ci.draw_colored_polygon(_cevre(c, 10.5, h), Color(0.95, 0.98, 1.0, 0.9))
				ci.draw_colored_polygon(_cevre(c, 8.0, h), Color(0.10, 0.24, 0.33, 0.9 * (1.0 - yas)))
			continue
		# çevresine serpilen kırık buz ve kar
		_dolu(ci, _cevre(c, 9.0 + 7.0 * p, h + 3), Color(0.96, 0.98, 1.0, 0.75 * minf(1.0, p * 2.0) * al), Color(0.96, 0.98, 1.0, 0.0))
		if p < 1.0:   # vurdukça uzayan çatlaklar
			for q in 7:
				var a: float = TAU * (q + 0.35 * KENAR[(q * 3 + h) % 14]) / 7.0
				var l: float = (5.0 + 13.0 * p) * KENAR[(q + h) % 14]
				var u := Vector2(cos(a), sin(a) * 0.5)
				var o := c + u * l * 0.55 + Vector2(-u.y, u.x * 0.5) * (2.2 if q % 2 else -2.2)
				ci.draw_polyline(PackedVector2Array([c, o, c + u * l]), Color(0.34, 0.52, 0.64, 0.75), 0.3, true)
		var r: float = 9.5 * smoothstep(0.35, 1.0, p)
		if r < 1.5:
			continue
		var w := _cevre(c, r, h)
		_dolu(ci, _cevre(c, r + 1.3, h), Color(0.80, 0.91, 0.96, al), Color(0.90, 0.96, 0.98, al))       # buzun kalın kenarı
		_dolu(ci, w, Color(0.36, 0.58, 0.68, al), Color(0.36, 0.58, 0.68, al))                              # deliğin iç duvarı
		var su := PackedVector2Array()
		for q in w:
			su.append(c + (q - c) * 0.9 + Vector2(0, 0.9))
		_dolu(ci, su, Color(0.06, 0.17, 0.25, al), Color(0.15, 0.35, 0.44, al))
		if p >= 1.0 and yas < 0.05:   # oltanın çevresinde halka halka kıpırtı
			for q in 2:
				var s := fmod(rt * 0.55 + q * 0.5, 1.0)
				var hl := PackedVector2Array()
				for z in 15:
					hl.append(c + Vector2(0, 0.9) + Vector2(cos(TAU * z / 14.0), sin(TAU * z / 14.0) * 0.5) * r * 0.75 * s)
				ci.draw_polyline(hl, Color(0.75, 0.90, 0.97, 0.5 * (1.0 - s)), 0.25, true)
		elif yas >= 0.05:             # üstü yeniden buz tutuyor
			_dolu(ci, _cevre(c + Vector2(0, 0.5), r + 0.7, h), Color(0.74, 0.85, 0.91, yas * al), Color(0.84, 0.92, 0.96, minf(1.0, yas * 1.6) * al))
		for q in 5:   # kenara yığılan parçalar
			var a2: float = TAU * (q + KENAR[(q * 5 + h) % 14] * 0.6) / 5.0
			_parca(ci, c + Vector2(cos(a2), sin(a2) * 0.5) * (r + 4.0 + q % 3), 1.5 + 0.9 * KENAR[(q + h) % 14] * (q % 2 + 1) * 0.7, q + h, al)

## vuruştan sıçrayan kırıntılar: çekiç indiği anda (Rig "mine" duruşunun 0,68'inde) deliğin ağzından
static func kirinti(ci: CanvasItem, c: Vector2, an: float) -> void:
	var u := fmod(an / 0.8, 1.0)
	if u < 0.64:
		return
	var s := (u - 0.64) / 0.36
	var n := int(an / 0.8)
	for q in 7:
		var a := float((n * 37 + q * 53) % 100) / 100.0
		var yon := Vector2((a - 0.5) * 26.0, -15.0 - 9.0 * fmod(a * 7.3, 1.0))
		var o := c + yon * s + Vector2(0, 26.0 * s * s)
		var b := 0.7 + 0.8 * fmod(a * 3.7, 1.0)
		ci.draw_colored_polygon(PackedVector2Array([o + Vector2(-b, 0), o + Vector2(0, -b), o + Vector2(b, 0.2), o + Vector2(0.1, b)]), Color(0.93, 0.98, 1.0, 1.0 - s * s))
