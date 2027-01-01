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
# resimler: bz_cat0-2 uzayan çatlak, bz_kir kırıklarla dolu delik, bz_acik açık su, bz_don üstü yeniden buz tutmuş (üçü aynı biçimde, üst üste erir)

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
		var f: bool = (h >> 1) % 2 == 1
		var v := str(h % 2)
		var p: float = d.p
		var al := clampf((1.0 - yas) * 4.0, 0.0, 1.0)   # kapanırken izi de silinir
		if p < 1.0:   # vurdukça uzayan çatlaklar, sonra çöken buz
			var q := p * 4.2
			for z in 3:
				var a := clampf(q - z, 0.0, 1.0) * (1.0 - smoothstep(0.72, 0.95, p))
				if a > 0.0:
					ci.spr("bz_cat%d" % z, c, 1.0, f, Color(1, 1, 1, a))
			var b := smoothstep(0.45, 0.95, p)
			if b > 0.0:
				ci.spr("bz_kir" + v, c, 0.55 + 0.45 * b, f, Color(1, 1, 1, minf(1.0, b * 3.0)))
			continue
		ci.spr("bz_acik" + v, c, 1.0, f, Color(1, 1, 1, al))
		if yas >= 0.05:
			ci.spr("bz_don" + v, c, 1.0, f, Color(1, 1, 1, al * smoothstep(0.05, 0.6, yas)))
		elif not lod:   # oltanın çevresinde halka halka kıpırtı
			for q in 2:
				var s := fmod(rt * 0.55 + q * 0.5, 1.0)
				var hl := PackedVector2Array()
				for z in 15:
					hl.append(c + Vector2(0, 1.9) + Vector2(cos(TAU * z / 14.0), sin(TAU * z / 14.0) * 0.5) * 6.2 * s)
				ci.draw_polyline(hl, Color(0.72, 0.88, 0.96, 0.42 * (1.0 - s) * minf(1.0, s * 5.0)), 0.3, true)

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
